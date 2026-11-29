-- Per-world local daily budget. No network or changes to movement.
local mt, budget = ...
local storage = mt.get_mod_storage()
local state = {day=storage:get_string("budget_day"),used=storage:get_float("budget_used")}
local function save()
    storage:set_string("budget_day",state.day)
    storage:set_float("budget_used",state.used)
end
local function day() return os.date("%Y-%m-%d") end
local function stop()
    save()
    mt.request_shutdown("زمان بازی امروز تمام شد. فردا دوباره بازی کن.", false, 0)
end
local stopped = false
mt.register_on_joinplayer(function()
    if budget.advance(state,day(),0) and not stopped then stopped=true; stop() end
end)
mt.register_globalstep(function(dt)
    if stopped or #mt.get_connected_players()==0 then return end
    if budget.advance(state,day(),dt) then stopped=true; stop(); return end
    save()
end)
mt.register_on_shutdown(save)
