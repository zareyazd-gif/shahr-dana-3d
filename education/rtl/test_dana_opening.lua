local receive, shown, playing
local logos, questions, ambience = 0, 0, 0
local player = {
    get_player_name=function() return "pilot" end,
    is_player=function() return true end,
}
function string.split(value, sep)
    local result = {}
    for part in value:gmatch("[^"..sep.."]+") do result[#result+1] = part end
    return result
end
local function identity(value) return value end
minetest = {
    get_translator=function() return identity end,
    formspec_escape=identity,
    get_translated_string=function(_, value) return value end,
    is_singleplayer=function() return true end,
    settings={get_bool=function(_, _, default) return default end},
    register_on_player_receive_fields=function(fn) receive=fn end,
    register_on_leaveplayer=function() end,
    show_formspec=function(_, name, body)
        assert(body:find("روبات دانا",1,true))
        assert(body:find(";dana_skip;شروع بازی]",1,true))
        shown=name
    end,
    close_formspec=function(_, name) assert(shown==name); shown=nil end,
    sound_play=function(clip) assert(not playing); playing=clip; return clip end,
    sound_stop=function(handle) assert(playing==handle); playing=nil end,
    log=function() end,
}
glitch_ambience={set_ambience=function() ambience=ambience+1 end}
glitch_logo={show_logo=function(_, after) logos=logos+1; after() end}
dana_education={on_intro_completed=function() questions=questions+1 end}
local path=arg[1].."/mods/glitch_dialog/"
dofile(path.."api.lua")
dofile(path.."register.lua")

local opening="glitch:after_dump"
glitch_dialog.show_dialogtree(player,opening)
local first=shown
assert(playing=="dana_intro_1")
receive(player,shown,{dialog_continue=true})
assert(playing=="dana_intro_2")
receive(player,first,{dana_skip=true})
assert(playing=="dana_intro_2")
receive(player,shown,{dana_skip=true})
assert(not shown and not playing and logos==0 and questions==0 and ambience==1)

glitch_dialog.show_dialogtree(player,opening)
for i=1,7 do
    assert(playing=="dana_intro_"..i)
    receive(player,shown,{dialog_continue=true})
end
assert(not shown and not playing and logos==1 and questions==1 and ambience==2)
print("PASS: opening voice, stale click rejection, immediate skip and normal first question")
