-- Dedicated offline launcher. Each local slot has its own Glitch world.
-- Never use a child's display name as a filesystem path or network identity.
local message = ""
local slot = tonumber(core.settings:get("dana_profile_slot")) or 1
if slot % 1 ~= 0 or slot < 1 or slot > 3 then slot = 1 end
local function slot_key(i)
    return i == 1 and "Dana" or ("Dana-profile-" .. i)
end
local function display_name(i)
    local n = core.settings:get("dana_profile_name_" .. i)
    if n and n ~= "" then return n end
    return "بازیکن " .. i
end
local function find_world()
    local wanted = slot_key(slot)
    local fallback, count
    count = 0
    for i,w in ipairs(core.get_worlds()) do
        if w.gameid == "glitch" then
            if w.name == wanted then return i end
            if slot == 1 and w.name ~= slot_key(2) and w.name ~= slot_key(3) then
                fallback = i
                count = count + 1
            end
        end
    end
    -- Preserve the old single-world installation, but never mix profiles.
    if slot == 1 and count == 1 then return fallback end
end
local function play()
    local game = pkgmgr.find_by_gameid("glitch")
    if not game then message = "فایل بازی پیدا نشد"; return true end
    local i = find_world()
    if not i then
        local err = core.create_world(slot_key(slot), game.id, {})
        if err then message = "ساخت مرحله ناموفق بود"; core.log("error", tostring(err)); return true end
        i = find_world()
    end
    if not i then message = "مرحله پیدا نشد"; return true end
    core.settings:set("menu_last_game", game.id)
    core.settings:set("dana_profile_slot", tostring(slot))
    core.settings:set_bool("enable_server", false)
    gamedata.selected_world = i
    gamedata.singleplayer = true
    core.start()
    return true
end
local function save_name(raw)
    if type(raw) ~= "string" then return false end
    local n = raw:match("^%s*(.-)%s*$")
    if #n == 0 or #n > 80 or n:find("%c") then
        message = "نام کوتاه و معتبر وارد کن"
        return true
    end
    core.settings:set("dana_profile_name_" .. slot, n)
    message = "نام ذخیره شد"
    return true
end
return {
    name = "dana",
    caption = "شهر دانا",
    cbf_formspec = function()
        local esc = core.formspec_escape
        local form = "style_type[button;bgcolor=#254C65;textcolor=#FFFFFF]" ..
            "style[dana_play;bgcolor=#237A52;textcolor=#FFFFFF]" ..
            "box[0.4,0.3;14.7,6.2;#102D42F5]" ..
            "box[0.6,0.5;14.3,1.0;#1C5367]" ..
            "label[5.6,0.85;شهر دانا سه‌بعدی]" ..
            "label[0.85,1.35;انتخاب بازیکن]"
        if defaulttexturedir then
            form = form .. "image[13.3,0.55;0.85,0.85;" .. esc(defaulttexturedir .. DIR_DELIM .. "dana_robot_face.png") .. "]"
        end
        form = form .. "style[dana_slot_" .. slot .. ";bgcolor=#217B86;textcolor=#FFFFFF]"
        for i = 1,3 do
            local label = (slot == i and "● " or "") .. display_name(i)
            form = form .. "button[" .. (0.85 + (i-1)*4.65) ..
                ",1.8;4.35,0.9;dana_slot_" .. i .. ";" .. esc(label) .. "]"
        end
        return form ..
            "field[1,3.15;8.5,0.85;dana_name;نام بازیکن;" .. esc(display_name(slot)) .. "]" ..
            "field_close_on_enter[dana_name;false]" ..
            "button[10,2.85;3.5,0.9;dana_save_name;ذخیره نام]" ..
            "button[3,4;9.5,1.1;dana_play;شروع یا ادامه ماجراجویی]" ..
            "button[5,5.25;5.5,0.85;dana_exit;خروج]" ..
            "label[0.85,6.15;" .. esc(message) .. "]"
    end,
    cbf_button_handler = function(_,fields)
        for i = 1,3 do
            if fields["dana_slot_" .. i] then
                slot = i
                core.settings:set("dana_profile_slot", tostring(slot))
                message = ""
                return true
            end
        end
        if fields.dana_save_name then return save_name(fields.dana_name) end
        if fields.dana_play then return play() end
        if fields.dana_exit then core.close(); return true end
        return false
    end,
    on_change = function(event)
        if event == "ENTER" then
            local game = pkgmgr.find_by_gameid("glitch")
            if game then
                mm_game_theme.set_game(game)
                -- Keep game music/background, but hide upstream branding in this launcher.
                mm_game_theme.clear_single("header")
                mm_game_theme.clear_single("footer")
                core.set_topleft_text("")
                if defaulttexturedir then
                    core.set_background("background", defaulttexturedir .. DIR_DELIM .. "dana_menu_background.png")
                    mm_game_theme.clear_single("overlay")
                    core.set_clouds(false)
                end
            else
                mm_game_theme.set_engine(true)
            end
        end
    end,
}
