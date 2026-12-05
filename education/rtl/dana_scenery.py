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


def apply(game):
    textures = game / "mods/glitch_sky/textures"
    for name in ("forest", "mountains"):
        rows = ([channel for col in range(SIZE)
                 for channel in landscape(col / (SIZE - 1), row / (SIZE - 1),
                                          name == "mountains")] for row in range(SIZE))
        png(textures / f"dana_scenery_{name}.png", rows)
    for name, color in (("sky", SKY), ("ground", GROUND)):
        png(textures / f"dana_scenery_{name}.png", [color * SIZE] * SIZE)

    sky = game / "mods/glitch_sky/init.lua"
    with sky.open("a", encoding="utf-8") as file:
        file.write("""
-- A visual backdrop only. The level map and its lighting ratio are independent.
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
