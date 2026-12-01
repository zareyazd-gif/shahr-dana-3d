-- Optional manually configured local-clock reminders, NOT calculated prayer times.
-- No geolocation, network, audio or background service.
local M = {}
function M.parse(raw)
    if type(raw) ~= "string" or #raw > 64 then return nil end
    raw = raw:match("^%s*(.-)%s*$")
    if raw == "" then return {}, "" end
    local times, seen = {}, {}
    for part in (raw .. ","):gmatch("(.-),") do
        part = part:match("^%s*(.-)%s*$")
        local h,m = part:match("^(%d%d):(%d%d)$")
        if not h or tonumber(h)>23 or tonumber(m)>59 or seen[part] or #times>=5 then return nil end
        times[#times+1]=part
        seen[part]=true
    end
    table.sort(times)
    return times, table.concat(times,",")
end
function M.check(player, today, minute, times, send)
    local meta=player:get_meta()
    if meta:get_string("dana_education:prayer_day") ~= today then
        meta:set_string("dana_education:prayer_day",today)
        meta:set_string("dana_education:prayer_sent","")
    end
    local sent=meta:get_string("dana_education:prayer_sent")
    for _,t in ipairs(times) do
        if t==minute and not sent:find("|"..t.."|",1,true) then
            sent=sent.."|"..t.."|"
            meta:set_string("dana_education:prayer_sent",sent)
            send(player:get_player_name(),"یادآوری نماز: اگر وقت نماز رسیده، بازی را کنار بگذار و نماز بخوان.")
        end
    end
end
function M.install(mt)
    local elapsed=0
    mt.register_globalstep(function(dt)
        elapsed=elapsed+math.max(0,dt)
        if elapsed<5 then return end
        elapsed=0
        local times=M.parse(mt.settings:get("dana_prayer_times") or "")
        if not times or #times==0 then return end
        local today,minute=os.date("%Y-%m-%d"),os.date("%H:%M")
        for _,p in ipairs(mt.get_connected_players()) do
            M.check(p,today,minute,times,mt.chat_send_player)
        end
    end)
end
return M
