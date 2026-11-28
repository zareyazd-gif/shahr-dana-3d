-- Dedicated offline launcher, using upstream menu APIs.
local message = ""
local function find_world()
    for i,w in ipairs(core.get_worlds()) do
        if w.gameid == "glitch" then return i end
    end
end
local function play()
    local game = pkgmgr.find_by_gameid("glitch")
    if not game then message = "فایل بازی پیدا نشد"; return true end
    local i = find_world()
    if not i then
        local err = core.create_world("Dana", game.id, {})
        if err then message = "ساخت مرحله ناموفق بود"; core.log("error", tostring(err)); return true end
        i = find_world()
    end
    if not i then message = "مرحله پیدا نشد"; return true end
    core.settings:set("menu_last_game", game.id)
    core.settings:set_bool("enable_server", false)
    gamedata.selected_world = i
    gamedata.singleplayer = true
    core.start()
    return true
end
return {
    name = "dana",
    caption = "شهر دانا",
    cbf_formspec = function()
        return "box[0.4,0.3;14.7,6.2;#16384DDD]" ..
            "label[5.6,1;شهر دانا سه‌بعدی]" ..
            "button[4.5,2;6.5,1.3;dana_play;شروع یا ادامه بازی]" ..
            "button[4.5,3.7;6.5,1.1;dana_exit;خروج]" ..
            "label[1,5.5;" .. core.formspec_escape(message) .. "]"
    end,
    cbf_button_handler = function(_,fields)
        if fields.dana_play then return play() end
        if fields.dana_exit then core.close(); return true end
        return false
    end,
    on_change = function(event)
        if event == "ENTER" then
            local game = pkgmgr.find_by_gameid("glitch")
            if game then mm_game_theme.set_game(game) else mm_game_theme.set_engine(true) end
        end
    end,
}
