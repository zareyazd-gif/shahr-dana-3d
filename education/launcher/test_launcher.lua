local worlds = {}
local available = true
local started, closed, created = 0,0,0
local values = {}
core = {
 get_worlds=function() return worlds end,
 create_world=function(name,id,settings)
    for _,w in ipairs(worlds) do assert(w.name~=name) end
    created=created+1
    worlds[#worlds+1]={name=name,gameid=id}
 end,
 settings={
    get=function(_,k) return values[k] end,
    set=function(_,k,v) values[k]=v end,
    set_bool=function(_,k,v) assert(k=="enable_server" and not v) end
 },
 start=function() started=started+1 end,
 close=function() closed=closed+1 end,
 formspec_escape=function(s) return (s:gsub("%]", "\\]"):gsub(";", "\\;")) end,
}
pkgmgr={find_by_gameid=function(id) if available then return {id=id} end end}
gamedata={}
local tab=dofile("education/launcher/tab_dana.lua")
local function click(fields) assert(tab.cbf_button_handler(nil,fields)) end
click({dana_play=true})
assert(started==1 and created==1 and gamedata.selected_world==1 and gamedata.singleplayer)
assert(worlds[1].name=="Dana")
click({dana_play=true})
assert(started==2 and created==1)
click({dana_slot_2=true})
click({dana_save_name=true,dana_name="  آزمایشی  "})
assert(values.dana_profile_name_2=="آزمایشی" and values.dana_profile_name_1==nil)
click({dana_save_name=true,dana_name="bad\nname"})
assert(values.dana_profile_name_2=="آزمایشی")
click({dana_play=true})
assert(worlds[2].name=="Dana-profile-2" and gamedata.selected_world==2 and created==2)
click({dana_slot_3=true})
click({dana_play=true})
assert(worlds[3].name=="Dana-profile-3" and gamedata.selected_world==3 and created==3)
tab=dofile("education/launcher/tab_dana.lua")
click({dana_play=true})
assert(gamedata.selected_world==3 and created==3)
click({dana_slot_1=true})
click({dana_play=true})
assert(gamedata.selected_world==1 and created==3)
available=false
local previous=started
click({dana_play=true})
assert(started==previous)
click({dana_exit=true})
assert(closed==1)
-- Legacy installation: one existing Glitch world must continue unchanged.
available=true
worlds={{name="Old World",gameid="glitch"},{name="Dana-profile-2",gameid="glitch"}}
click({dana_play=true})
assert(gamedata.selected_world==1 and created==3)
print("PASS: profile isolation, local names, persisted slot, resume, legacy migration, missing game, exit")
