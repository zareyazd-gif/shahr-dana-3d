local worlds = {}
local available = true
local started, closed, created = 0,0,0
core = {
 get_worlds=function() return worlds end,
 create_world=function(name,id,settings) created=created+1; worlds={{name=name,gameid=id}} end,
 settings={set=function() end,set_bool=function(_,k,v) assert(k=="enable_server" and not v) end},
 start=function() started=started+1 end,
 close=function() closed=closed+1 end,
 formspec_escape=function(s) return s end,
}
pkgmgr={find_by_gameid=function(id) if available then return {id=id} end end}
gamedata={}
local tab=dofile("education/launcher/tab_dana.lua")
assert(tab.cbf_button_handler(nil,{dana_play=true}))
assert(started==1 and created==1 and gamedata.selected_world==1 and gamedata.singleplayer)
assert(tab.cbf_button_handler(nil,{dana_play=true}))
assert(started==2 and created==1)
available=false
assert(tab.cbf_button_handler(nil,{dana_play=true}))
assert(started==2)
assert(tab.cbf_button_handler(nil,{dana_exit=true}) and closed==1)
print("PASS: create, resume, missing game, exit")
