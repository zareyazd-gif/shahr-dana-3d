local budget=dofile("education/mods/dana_education/budget.lua")
local data, step, join, shutdown = {},nil,nil,nil
local stops=0
local storage={get_string=function(_,k)return data[k] or "" end,get_float=function(_,k)return data[k] or 0 end,set_string=function(_,k,v)data[k]=v end,set_float=function(_,k,v)data[k]=v end}
local mt={get_mod_storage=function()return storage end,register_on_joinplayer=function(f)join=f end,register_globalstep=function(f)step=f end,register_on_shutdown=function(f)shutdown=f end,get_connected_players=function()return {true} end,request_shutdown=function()stops=stops+1 end}
local function boot() assert(loadfile("education/mods/dana_education/budget_runtime.lua"))(mt,budget);join() end
boot();step(2399);assert(stops==0);shutdown();boot();step(1);assert(stops==1);step(1);assert(stops==1);boot();assert(stops==2)
print("PASS: persisted budget, restart and shutdown")

-- Shared mod data simulates switching between two worlds with separate storage.
local shared = os.tmpname()
os.remove(shared)
local worlds = {{}, {}}
local active = 1
local shared_stops = 0
local writes = 0
local real_open = io.open
local real_remove = os.remove
local shared_step, shared_join, shared_shutdown
local smt = {
    get_mod_data_path=function() return "mock-device" end,
    safe_file_write=function(path, body)
        assert(path=="mock-device/daily_budget.txt")
        local f=assert(real_open(shared,"w"))
        f:write(body); f:close(); writes=writes+1
        return true
    end,
    get_mod_storage=function()
        local w=worlds[active]
        return {get_string=function(_,k)return w[k] or "" end,
            get_float=function(_,k)return w[k] or 0 end,
            set_string=function(_,k,v)w[k]=v end,
            set_float=function(_,k,v)w[k]=v end}
    end,
    register_on_joinplayer=function(f)shared_join=f end,
    register_globalstep=function(f)shared_step=f end,
    register_on_shutdown=function(f)shared_shutdown=f end,
    get_connected_players=function()return {true} end,
    request_shutdown=function()shared_stops=shared_stops+1 end,
}
io.open=function(path,mode)
    if path=="mock-device/daily_budget.txt" then return real_open(shared,mode) end
    return real_open(path,mode)
end
local function sboot(i)
    active=i
    assert(loadfile("education/mods/dana_education/budget_runtime.lua"))(smt,budget)
    shared_join()
end
sboot(1)
local initial=writes
shared_step(0.25); shared_step(0.25)
assert(writes==initial)
shared_step(1199.5)
assert(worlds[1].budget_used==1200)
shared_shutdown()
sboot(2)
assert(worlds[2].budget_used==1200)
shared_step(1199)
assert(shared_stops==0)
shared_shutdown()
sboot(1)
assert(worlds[1].budget_used==2399)
shared_step(1)
assert(shared_stops==1)
sboot(2)
assert(shared_stops==2)
-- Loading a third, unused world and shutting down before joining cannot
-- replace the ledger or consume time; simulate a fresh world.
worlds[3]={}
active=3
local before=writes
assert(loadfile("education/mods/dana_education/budget_runtime.lua"))(smt,budget)
shared_step(50)
shared_shutdown()
assert(writes==before and not worlds[3].budget_used)
sboot(3)
assert(shared_stops==3)
io.open=real_open
real_remove(shared)
print("PASS: shared device budget across two worlds, restart, and throttled writes")

-- Nonblocking rest reminder fires once when crossing the midpoint.
local notifications=0
data={}
mt.get_connected_players=function()return {{get_player_name=function()return "child" end}}end
mt.chat_send_player=function(name,msg)assert(name=="child" and msg:find("استراحت",1,true));notifications=notifications+1 end
boot()
step(1199);assert(notifications==0)
step(1);step(1);assert(notifications==1)
shutdown();boot();step(1);assert(notifications==1)
print("PASS: rest reminder at the daily midpoint without duplicate messages")
