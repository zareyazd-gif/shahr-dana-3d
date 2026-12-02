-- Daily device-local play budget shared across singleplayer worlds when
-- Luanti provides its world-independent mod data directory.
local mt, budget = ...
local storage = mt.get_mod_storage()
local state = {day=storage:get_string("budget_day"),used=storage:get_float("budget_used")}
local shared_path
if mt.get_mod_data_path and mt.safe_file_write then
    local dir = mt.get_mod_data_path()
    if dir and dir ~= "" then shared_path = dir .. "/daily_budget.txt" end
end
local function day() return os.date("%Y-%m-%d") end
local function read_shared(today)
    if not shared_path then return end
    local f = io.open(shared_path, "r")
    if not f then return end
    local date, seconds = f:read("*l"), f:read("*l")
    f:close()
    local used = tonumber(seconds)
    if date == today and used and used >= 0 and used <= budget.limit then
        if state.day ~= today then state.day, state.used = today, 0 end
        state.used = math.max(state.used, used)
    end
end
local function save()
    -- Merge a more recent shared value before writing; never rewind a same-day ledger.
    read_shared(day())
    storage:set_string("budget_day",state.day)
    storage:set_float("budget_used",state.used)
    if shared_path then
        local ok = mt.safe_file_write(shared_path, state.day .. "\n" .. tostring(state.used) .. "\n")
        if not ok then
            if mt.log then mt.log("error", "[dana_education] Unable to persist shared daily play budget") end
            return false
        end
    end
    return true
end
local stopped = false
local function stop(message)
    if stopped then return end
    stopped = true
    save()
    mt.request_shutdown(message or "زمان بازی امروز تمام شد. فردا دوباره بازی کن.", false, 0)
end
local pending = 0
local joined = false
mt.register_on_joinplayer(function()
    if stopped then return end
    joined = true
    local today = day()
    read_shared(today)
    if budget.advance(state,today,0) then stop(); return end
    if not save() then stop("ذخیره زمان بازی ممکن نیست. دوباره برنامه را باز کن.") end
end)
mt.register_globalstep(function(dt)
    if stopped or not joined or #mt.get_connected_players()==0 then return end
    local today = day()
    if state.day ~= today then
        read_shared(today)
        pending = 1
    end
    local previous = state.day == today and state.used or 0
    if budget.advance(state,today,dt) then stop(); return end
    if previous < budget.limit / 2 and state.used >= budget.limit / 2 and mt.chat_send_player then
        for _,p in ipairs(mt.get_connected_players()) do
            mt.chat_send_player(p:get_player_name(), "نیمی از زمان بازی امروز گذشت. چند دقیقه به چشم‌هایت استراحت بده.")
        end
    end
    pending = pending + math.max(0,dt)
    -- Avoid writing to flash on every rendered frame. Normal shutdown saves
    -- the exact elapsed value; abrupt termination may lose under one second.
    if pending >= 1 then
        pending = 0
        if not save() then stop("ذخیره زمان بازی ممکن نیست. دوباره برنامه را باز کن.") end
    end
end)
mt.register_on_shutdown(function()
    -- A world opened and closed before a player joins must not overwrite
    -- the shared device ledger with stale world-local metadata.
    if joined then save() end
end)
