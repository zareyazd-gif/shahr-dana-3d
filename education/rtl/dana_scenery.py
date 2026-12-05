"""Draw original low-resolution panorama textures for two scenic sectors."""
import math
import struct
import zlib

SIZE = 192
SKY = (82, 156, 207)
GROUND = (23, 60, 59)


def png(path, rows):
    def chunk(kind, data):
        return (struct.pack(">I", len(data)) + kind + data
                + struct.pack(">I", zlib.crc32(kind + data)))
    raw = b"".join(b"\0" + bytes(row) for row in rows)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" +
                     chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)) +
                     chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def mix(first, second, ratio):
    return tuple(round(a + (b - a) * ratio) for a, b in zip(first, second))


def ridge(x, center, width, height):
    return max(0, 1 - abs(x - center) / width) * height


def landscape(x, y, mountains):
    # Mirror edges so adjacent faces join without a change of color or height.
    edge = min(x, 1 - x)
    color = mix(SKY, (202, 231, 234), min(y / 0.6, 1))
    far = 0.59 - 0.38 * ridge(edge, 0.32, 0.21, 1) - 0.20 * ridge(edge, 0.12, 0.10, 1)
    if y > far:
        color = (106, 149, 166)
        if mountains and y < 0.34 and far < 0.34:
            color = (224, 239, 238)
    middle = 0.69 - 0.19 * ridge(edge, 0.19, 0.24, 1)
    if y > middle:
        color = (63, 117, 121)
    if not mountains:
        grove = 0.72 + 0.025 * math.sin(edge * math.tau * 3)
        tips = ridge((edge * 16) % 1, 0.5, 0.45, 0.16)
        if y > grove - tips:
            color = (34, 91, 73)
    if y > 0.79:
        color = mix(color, GROUND, min((y - 0.79) / 0.19, 1))
    return color


def framed_pixel(col, row, mountains):
    margin = min(col, row, SIZE - 1 - col, SIZE - 1 - row)
    if margin < 3:
        return (21, 43, 62)
    if margin < 7:
        return (68, 154, 168)
    if margin < 9:
        return (255, 215, 121)
    span = SIZE - 19
    return landscape((col - 9) / span, (row - 9) / span, mountains)


def apply(game):
    textures = game / "mods/glitch_sky/textures"
    for name in ("forest", "mountains"):
        rows = ([channel for col in range(SIZE)
                 for channel in landscape(col / (SIZE - 1), row / (SIZE - 1),
                                          name == "mountains")] for row in range(SIZE))
        png(textures / f"dana_scenery_{name}.png", rows)
        framed = ([channel for col in range(SIZE)
                   for channel in framed_pixel(col, row, name == "mountains")]
                  for row in range(SIZE))
        png(textures / f"dana_scenery_{name}_frame.png", framed)
    for name, color in (("sky", SKY), ("ground", GROUND)):
        png(textures / f"dana_scenery_{name}.png", [color * SIZE] * SIZE)

    sky = game / "mods/glitch_sky/init.lua"
    source = sky.read_text(encoding="utf-8")
    anchor = "glitch_sky.set_sky = function(player, skyname)"
    assert source.count(anchor) == 1
    source = source.replace(anchor, "local show_scenery\n" + anchor, 1)
    anchor = "\tlocal sky = skies[skyname]"
    assert source.count(anchor) == 1
    sky.write_text(source.replace(anchor,
        "\tshow_scenery(player, skyname)\n" + anchor, 1), encoding="utf-8")
    with sky.open("a", encoding="utf-8") as file:
        file.write("""
-- Keep a scenic view visible in enclosed sectors, without touching map nodes.
local views, pending = {}, {}
local entity_id = "glitch_sky:dana_view"
minetest.register_entity(entity_id, {
    initial_properties = {
        visual = "upright_sprite",
        textures = {"dana_scenery_forest.png", "dana_scenery_forest.png"},
        physical = false, collide_with_objects = false, pointable = false,
        static_save = false, glow = 8,
    },
})
local function clear_view(name)
    pending[name] = nil
    if views[name] then views[name]:remove(); views[name] = nil end
end
minetest.register_on_leaveplayer(function(player)
    clear_view(player:get_player_name())
end)
show_scenery = function(player, skyname)
    local name = player:get_player_name()
    clear_view(name)
    if skyname ~= "dana_forest" and skyname ~= "dana_mountains" then return end
    local ticket = {}
    pending[name] = ticket
    minetest.after(0.6,function()
        if pending[name] ~= ticket or minetest.get_player_by_name(name) ~= player then return end
        local pos = player:get_pos()
        if not pos then return end
        local eye = vector.add(pos,vector.new(0,player:get_properties().eye_height or 1.625,0))
        local yaw = player:get_look_horizontal() + 0.25
        local dir = vector.new(-math.sin(yaw),0,math.cos(yaw))
        local target = vector.add(eye,vector.multiply(dir,18))
        local hit = minetest.raycast(eye,target,false,false):next()
        if not hit then return end
        local distance = vector.distance(hit.intersection_point,eye)
        -- A distant wall still leaves room for a view; keep it clear of the wall.
        if distance < 0.9 then return end
        local view_pos = vector.add(eye,vector.multiply(dir,distance-0.18))
        local object = minetest.add_entity(view_pos,entity_id)
        if not object then return end
        local texture = skyname:gsub("^dana_","dana_scenery_").."_frame.png"
        object:set_properties({textures={texture,texture},
            visual_size={x=math.min(5,distance*0.52),y=math.min(3,distance*0.34)}})
        object:set_yaw(yaw)
        views[name] = object
    end)
end

-- Preserve the outdoor sky when the sector has a clear sightline.
for _, name in ipairs({"forest", "mountains"}) do
    local side = "dana_scenery_"..name..".png"
    glitch_sky.register_sky("dana_"..name, {
        sky = {
            type = "skybox", base_color = "#528CC1", clouds = false,
            textures = {"dana_scenery_sky.png", "dana_scenery_ground.png",
                side, side, side, side},
            auto_dim_skybox = false,
        },
        sun = {visible=false, sunrise_visible=false},
        moon = {visible=false},
        stars = {visible=false},
        day_night_ratio = 1,
    })
end
""")
    levels = game / "mods/glitch_levels/levels.lua"
    source = levels.read_text(encoding="utf-8")
    for level, old, name in (("hub", "glitchworld_gray", "forest"),
                             ("farlands", "glitchworld_green", "mountains")):
        start = source.index(f'glitch_levels.add_level("{level}", {{')
        stop = source.index("\n})", start)
        part = source[start:stop]
        anchor = f'sky = "{old}"'
        assert part.count(anchor) == 1, level
        source = source[:start] + part.replace(anchor, f'sky = "dana_{name}"') + source[stop:]
    levels.write_text(source, encoding="utf-8")
