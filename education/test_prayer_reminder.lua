local M=dofile("education/mods/dana_education/prayer_reminder.lua")
local times,normal=M.parse("18:15, 05:30,12:00")
assert(#times==3 and normal=="05:30,12:00,18:15")
for _,bad in ipairs({"24:00","12:60","9:00","12:00,","12:00,12:00","12:00,,13:00","00:00,01:00,02:00,03:00,04:00,05:00"}) do
    assert(not M.parse(bad),bad)
end
assert(#M.parse("")==0)
local values={}
local p={get_player_name=function()return "child" end,get_meta=function()return {
    get_string=function(_,k)return values[k] or "" end,set_string=function(_,k,v)values[k]=v end} end}
local count=0
local function send(n,msg) assert(n=="child" and msg:find("نماز",1,true));count=count+1 end
M.check(p,"2026-12-01","05:29",times,send)
assert(count==0)
M.check(p,"2026-12-01","05:30",times,send)
M.check(p,"2026-12-01","05:30",times,send)
assert(count==1)
M.check(p,"2026-12-01","12:00",times,send)
assert(count==2)
M.check(p,"2026-12-02","05:30",times,send)
assert(count==3)
print("PASS: optional manual local prayer reminders, validation and daily deduplication")
