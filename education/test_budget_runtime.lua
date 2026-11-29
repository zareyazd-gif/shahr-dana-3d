local budget=dofile("education/mods/dana_education/budget.lua")
local data, step, join, shutdown = {},nil,nil,nil
local stops=0
local storage={get_string=function(_,k)return data[k] or "" end,get_float=function(_,k)return data[k] or 0 end,set_string=function(_,k,v)data[k]=v end,set_float=function(_,k,v)data[k]=v end}
local mt={get_mod_storage=function()return storage end,register_on_joinplayer=function(f)join=f end,register_globalstep=function(f)step=f end,register_on_shutdown=function(f)shutdown=f end,get_connected_players=function()return {true} end,request_shutdown=function()stops=stops+1 end}
local function boot() assert(loadfile("education/mods/dana_education/budget_runtime.lua"))(mt,budget);join() end
boot();step(2399);assert(stops==0);shutdown();boot();step(1);assert(stops==1);step(1);assert(stops==1);boot();assert(stops==2)
print("PASS: persisted budget, restart and shutdown")
