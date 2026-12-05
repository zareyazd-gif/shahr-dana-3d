-- Shahr Dana educational pilot. Does not change Glitch mechanics.
local mt = minetest
local modpath = mt.get_modpath(mt.get_current_modname())
local file = assert(io.open(modpath .. "/questions.json", "r"))
local questions = assert(mt.parse_json(file:read("*a")))
file:close()
assert(type(questions) == "table" and #questions > 0)
local seen = {}
for _, q in ipairs(questions) do
    assert(type(q.id) == "string" and not seen[q.id])
    assert(type(q.options) == "table" and #q.options == 4)
    assert(type(q.correct) == "number" and q.correct >= 1 and q.correct <= 4 and q.correct % 1 == 0)
    seen[q.id] = true
end
-- Local integration API: callers may open practice without changing Glitch mechanics.
-- Event hooks must be wired and verified separately against upstream Glitch.
local sessions = {}
local challenges = {}
local event_titles = {treasure = "گنج دانایی", gate = "دروازه دانایی", loss = "تلاش دوباره", stage = "مرحله آموزشی", round = "چالش شخصی"}
local lands = dofile(modpath .. "/lands.lua")
local dana_ui = dofile(modpath .. "/dana_ui.lua")
local function show_form(name,form,body)
    mt.show_formspec(name,form,dana_ui.theme(body))
end
local guide_audio = dofile(modpath .. "/guide_audio.lua").new(mt,modpath)
local stage_count = #lands * 4
local function reward_key(kind, id)
    if not event_titles[kind] or type(id) ~= "string" or #id > 80 or not id:match("^[a-zA-Z0-9_%-]+$") then return nil end
    return "dana_education:reward:" .. kind .. ":" .. id
end
local pilot_batch = 3
-- Only the forward exits on this pilot route have question requirements.
local pilot_route = {
    void = {gate=0, limit=20},
    hub = {gate=3, limit=40},
}
local function unfinished_pilot(player)
    if not mt.is_singleplayer or not mt.is_singleplayer() or not glitch_levels
        or type(glitch_levels.get_current_level) ~= "function" then return nil end
    local stage = pilot_route[glitch_levels.get_current_level(player)]
    if stage and player:get_meta():get_int("dana_education:next") <= stage.limit then
        return stage
    end
end
local serial = 0
local formname = "dana_education:practice"
local function esc(value)
    return mt.formspec_escape(dana_ui.fa_digits(value))
end
local reminders = dofile(modpath .. "/prayer_reminder.lua")
local function draw(player, message, batch, limit)
    local name = player:get_player_name()
    local meta = player:get_meta()
    local challenge = challenges[name]
    local i = challenge and challenge.index or meta:get_int("dana_education:next")
    if i < 1 then i = 1 end
    if i > #questions then
        sessions[name] = nil
        challenges[name] = nil
        show_form(name, formname,
            "formspec_version[4]size[11,6.5]label[0.6,0.9;" .. esc("آفرین! تمرین‌های موجود تمام شد.") ..
            "]label[0.6,2;" .. esc("امتیاز: " .. meta:get_int("dana_education:points")) ..
            "]textarea[0.6,2.7;9.8,1.5;;;" .. esc(message or "") ..
            "]button_exit[3,4.8;5,1;close;بازگشت]")
        return
    end
    local q = questions[i]
    serial = serial + 1
    local token = i .. ":" .. serial
    sessions[name] = {index = i, token = token, batch = batch, limit = limit}
    local form = "formspec_version[4]size[12,9]box[0.35,0.28;11.3,0.65;#25495F]label[0.65,0.62;" ..
        esc(challenge and challenge.kind == "round" and ("چالش شخصی | " .. challenge.step .. " از " .. math.min(5,#questions)) or ((challenge and event_titles[challenge.kind] or "دانا | تمرین") .. " " .. i .. " از " .. (limit or #questions))) ..
        "]box[0.45,1.05;11.1,1.75;#203B50]textarea[0.7,1.18;10.6,1.45;;;" .. esc(q.prompt) .. "]"
    for j = 1, 4 do
        form = form .. "button[" .. (0.65 + ((j-1)%2)*5.45) .. "," ..
            (3 + math.floor((j-1)/2)*1.3) .. ";5.2,1.15;a" .. j .. ";" .. esc(tostring(q.options[j])) .. "]"
    end
    form = form .. "textarea[0.5,5.9;11,1.35;;;" .. esc(message or "") ..
        "]button_exit[3.5,7.6;5,0.9;close;بازگشت]"
    show_form(name, formname .. ":" .. token, form)
end
local function open_practice(player)
    if not player or not player.get_player_name then return false end
    if dana_education and dana_education.clear_menu then dana_education.clear_menu(player) end
    challenges[player:get_player_name()] = nil
    local stage = unfinished_pilot(player)
    draw(player, nil, stage and pilot_batch, stage and stage.limit)
    return true
end
dana_education = {
    open_practice = open_practice,
    get_progress = function(player)
        local meta = player:get_meta()
        return {answered = math.min(#questions, math.max(0, meta:get_int("dana_education:next") - 1)),
                total = #questions, points = meta:get_int("dana_education:points")}
    end,
}
-- The pilot gates still require the original collected electrons.
-- If the profile has not finished its pilot questions, offer a short batch.
function dana_education.can_use_pilot_gate(player, level, gate)
    local stage = pilot_route[level]
    if not stage or gate ~= stage.gate or stage ~= unfinished_pilot(player) then return true end
    local current = sessions[player:get_player_name()]
    if not current or current.limit ~= stage.limit then open_practice(player) end
    return false
end

-- Called by the audited upstream opening-dialogue completion adapter only.
-- Never use a join timer: it can cover dialogue or a returning player's UI.
function dana_education.on_intro_completed(player)
    if not player or not player.get_meta or not player.get_player_name then return false end
    local meta = player:get_meta()
    local key = "dana_education:intro_question_offered"
    if meta:get_int(key) ~= 0 or dana_education.get_progress(player).answered > 0 then return false end
    local name = player:get_player_name()
    if sessions[name] then return false end
    if not open_practice(player) then return false end
    meta:set_int(key, 1)
    return true
end
-- Event adapters can query a local one-time award without changing upstream mechanics.
function dana_education.has_event_reward(player, kind, id)
    local key = reward_key(kind, id)
    return key ~= nil and player ~= nil and player:get_meta():get_int(key) == 1
end
function dana_education.open_event(player, kind, id)
    local key = reward_key(kind, id)
    if not key or kind == "stage" or kind == "round" or not player or not player.get_player_name then return false, "invalid" end
    if dana_education.has_event_reward(player, kind, id) then return false, "already_awarded" end
    if math.max(1, player:get_meta():get_int("dana_education:next")) > #questions then return false, "bank_complete" end
    local name = player:get_player_name()
    if dana_education.clear_menu then dana_education.clear_menu(player) end
    challenges[name] = {kind = kind, key = key}
    draw(player)
    return true
end
-- Nonblocking invitations from real game events. One pending invitation per
-- event type keeps storage bounded, avoids interrupting motion/dialogs, and
-- survives restart. Original game rewards and gateways remain independent.
local offered_kinds = {"loss", "treasure", "gate"}
local function event_id(raw)
    if type(raw) ~= "string" or raw == "" or #raw > 40 then return nil end
    return (raw:gsub(".",function(c) return string.format("%02x",c:byte()) end))
end
local function offer_key(kind) return "dana_education:offer:"..kind end
function dana_education.offer_event(player,kind,raw)
    if kind~="loss" and kind~="treasure" and kind~="gate" then return false end
    if not player or not player.get_meta then return false end
    local id=event_id(raw)
    if not id or dana_education.has_event_reward(player,kind,id) then return false end
    local meta=player:get_meta()
    if meta:get_string(offer_key(kind))~="" then return false end
    meta:set_string(offer_key(kind),id)
    return true
end
function dana_education.pending_event(player)
    local meta=player:get_meta()
    for _,kind in ipairs(offered_kinds) do
        local id=meta:get_string(offer_key(kind))
        if id~="" and not dana_education.has_event_reward(player,kind,id) then
            return kind,id
        end
    end
end
function dana_education.open_pending_event(player)
    local kind,id=dana_education.pending_event(player)
    if not kind then return false end
    return dana_education.open_event(player,kind,id)
end
-- The learning map is linked to real Glitch level IDs. The original sequential
-- practice path remains available, including for previously saved profiles.
function dana_education.get_stage_progress(player)
    local completed,next_stage=0,nil
    for i=1,stage_count do
        if dana_education.has_event_reward(player,"stage",tostring(i)) then
            completed=completed+1
        elseif not next_stage then
            next_stage=i
        end
    end
    local land=next_stage and math.floor((next_stage-1)/4)+1 or #lands
    return {completed=completed,total=stage_count,next_stage=next_stage,
        land=land,land_name=lands[land].name}
end
function dana_education.get_current_land(player)
    if not glitch_levels or type(glitch_levels.get_current_level)~="function" then return nil end
    local index=lands.find(glitch_levels.get_current_level(player))
    if not index then return nil end
    local completed,next_stage=0,nil
    for i=(index-1)*4+1,index*4 do
        if dana_education.has_event_reward(player,"stage",tostring(i)) then
            completed=completed+1
        elseif not next_stage then next_stage=i end
    end
    return {land=index,name=lands[index].name,completed=completed,next_stage=next_stage}
end
local function open_stage(player,index)
    if not index or index<1 or index>stage_count then return false,"complete" end
    local name=player:get_player_name()
    if dana_education.clear_menu then dana_education.clear_menu(player) end
    challenges[name]={kind="stage",key=reward_key("stage",tostring(index)),
        index=(index-1)%#questions+1,stage=index}
    draw(player)
    return true
end
function dana_education.open_next_stage(player)
    if not player or not player.get_player_name then return false,"invalid" end
    return open_stage(player,dana_education.get_stage_progress(player).next_stage)
end
function dana_education.open_current_land_stage(player)
    if not player or not player.get_player_name then return false,"invalid" end
    local land=dana_education.get_current_land(player)
    if not land then return false,"unknown_land" end
    return open_stage(player,land.next_stage)
end
-- Untimed private practice challenge; no public ranking, prizes of monetary value,
-- personal data sharing, or changes to ordinary progress.
local round_length = math.min(5, #questions)
function dana_education.get_personal_best(player)
    return math.max(0, math.min(round_length, player:get_meta():get_int("dana_education:round_best")))
end
function dana_education.open_round(player)
    if not player or not player.get_player_name then return false end
    local name=player:get_player_name()
    if dana_education.clear_menu then dana_education.clear_menu(player) end
    local offset=math.max(0, player:get_meta():get_int("dana_education:round_offset")) % #questions
    challenges[name]={kind="round", index=offset+1, offset=offset, step=1, score=0, retried=false}
    draw(player)
    return true
end
-- Milestone badges are derived from existing local progress. No extra points,
-- new personal data, random rewards, expiration, or duplicate claims.
function dana_education.get_badges(player)
    local p=dana_education.get_progress(player)
    local s=dana_education.get_stage_progress(player)
    local b=dana_education.get_personal_best(player)
    return {
        {id="practice10", title="گام اول", goal="ده پاسخ درست", earned=p.answered>=10},
        {id="practice25", title="دانش‌دوست", goal="بیست‌وپنج پاسخ درست", earned=p.answered>=25},
        {id="practice50", title="ستاره دانایی", goal="پنجاه پاسخ درست", earned=p.answered>=50},
        {id="stage4", title="کاشف کوچک", goal="چهار مرحله آموزشی", earned=s.completed>=4},
        {id="stage16", title="ماجراجوی دانا", goal="شانزده مرحله آموزشی", earned=s.completed>=16},
        {id="stage32", title="قهرمان یادگیری", goal="سی‌ودو مرحله آموزشی", earned=s.completed>=32},
        {id="round5", title="تمرکز و دقت", goal="پنج پاسخ درست در تلاش اول چالش", earned=round_length==5 and b>=5},
    }
end
-- Local educational menu, accessible without typing a chat command through
-- future Glitch UI adapters. Does not replace upstream inventory.
local menu_form = "dana_education:menu"
local menu_sessions = {}
local function open_menu(player)
    if not player or not player.get_player_name then return false end
    guide_audio.stop(player:get_player_name())
    sessions[player:get_player_name()] = nil
    challenges[player:get_player_name()] = nil
    local progress = dana_education.get_progress(player)
    local stages = dana_education.get_stage_progress(player)
    local pending = dana_education.pending_event(player)
    local here = dana_education.get_current_land(player)
    serial = serial + 1
    local name = player:get_player_name()
    menu_sessions[name] = menu_form .. ":" .. serial
    local form = "formspec_version[4]size[15,9]" ..
        "box[0.35,0.35;14.3,1;#25495F]" ..
        "label[0.65,0.8;شهر دانا | آموزش]" ..
        "label[7.1,0.8;نسخه آزمایشی]" ..
        "button[10.9,0.43;3.5,0.8;dana_quran;تلاوت قرآن]" ..
        "box[0.4,1.65;6.7,2.15;#16384D]" ..
        "label[0.75,2.05;" .. esc("پاسخ درست: " .. progress.answered .. " از " .. progress.total) .. "]" ..
        "label[0.75,2.7;" .. esc("ستاره: " .. progress.points) .. "]" ..
        "label[0.75,3.35;" .. esc("مرحله آموزشی: " .. stages.completed .. " از " .. stages.total) .. "]" ..
        "box[7.45,1.65;7.1,2.15;#16384D]" ..
        (here and ("label[7.8,2.1;" .. esc(here.name .. " | " .. here.completed .. " از 4") .. "]" ..
            (here.next_stage and "button[7.8,2.65;6.4,0.85;dana_land_stage;تمرین همین سرزمین]" or
            "label[7.8,3.1;تمرین‌های این سرزمین کامل شد]")) or
            "label[7.8,2.4;ماجراجویی و یادگیری]") ..
        "button[0.4,4.1;6.9,0.95;dana_start;شروع یا ادامه تمرین]" ..
        (stages.next_stage and "button[7.65,4.1;6.9,0.95;dana_stage;ادامه مرحله آموزشی]" or
            "label[7.9,4.55;همه مراحل آموزشی کامل شد]") ..
        "button[0.4,5.25;6.9,0.95;dana_guide;روبات راهنمای دانا]" ..
        "button[7.65,5.25;6.9,0.95;dana_badges;نشان‌های من]" ..
        "button[0.4,6.4;6.9,0.95;dana_round;چالش پنج سؤال]" ..
        (mt.settings and "button[7.65,6.4;6.9,0.95;dana_reminders;تنظیم یادآوری نماز]" or "") ..
        (pending and progress.answered < progress.total and "button[0.4,7.55;6.9,0.95;dana_pending;تمرین ماجراجویی]" or "") ..
        "button_exit[7.65,7.55;6.9,0.95;close;بازگشت به بازی]"
    show_form(name, menu_sessions[name], form)
    return true
end
-- Offline, deterministic guidance. No recording, network, or unlicensed audio.
local function open_guide(player)
    if not player or not player.get_player_name then return false end
    local name = player:get_player_name()
    guide_audio.stop(name)
    sessions[name] = nil
    challenges[name] = nil
    local p = dana_education.get_progress(player)
    local s = dana_education.get_stage_progress(player)
    local message
    if s.next_stage then
        message = "تا اینجا " .. s.completed .. " مرحله را گذرانده‌ای. مرحله بعدی " ..
            s.next_stage .. " است. از منوی آموزش، ادامه مرحله آموزشی را بزن."
    elseif p.answered < p.total then
        message = "آفرین! همه مراحل آموزشی را گذرانده‌ای. می‌توانی تمرین درس‌ها را ادامه بدهی."
    else
        message = "آفرین! همه تمرین‌ها و مراحل موجود را تمام کرده‌ای. وقت استراحت و بازی‌های دیگر است."
    end
    serial = serial + 1
    menu_sessions[name] = menu_form .. ":guide:" .. serial
    local here = dana_education.get_current_land(player)
    local next_button = here and here.next_stage and "تمرین همین سرزمین" or "مرحله بعدی"
    local form = "formspec_version[4]size[15,8.5]" ..
        "box[0.4,0.4;14.2,0.9;#25495F]" ..
        "label[0.7,0.85;روبات راهنمای دانا]" ..
        "box[0.4,1.55;4.15,5.15;#16384D]" ..
        dana_ui.robot(1.02,1.85) ..
        (guide_audio.available() and "button[0.8,6.1;3.35,0.55;dana_guide_speak;پخش راهنمای صوتی]" or "label[1.1,6.3;دوست دانای تو]") ..
        "box[4.8,1.55;9.8,5.15;#203B50]" ..
        "label[5.15,2;سلام دوست دانا!]" ..
        "textarea[5.15,2.4;9.1,2.1;;; " .. esc(message) .. "]" ..
        "textarea[5.15,4.75;9.1,1.6;;;" ..
            esc("سؤال را با دقت بخوان. اگر پاسخ درست نبود، دوباره تلاش کن.") .. "]" ..
        "button[0.4,7.1;4.45,0.95;dana_guide_back;منوی آموزش]" ..
        (s.next_stage and ("button[5.05,7.1;4.8,0.95;dana_guide_next;" .. esc(next_button) .. "]") or "") ..
        "button_exit[10.05,7.1;4.55,0.95;close;بازگشت به بازی]"
    show_form(name, menu_sessions[name], form)
    return true
end
-- Separate listening screen, no points or autoplay. Missing assets are explicit.
local function open_quran(player)
    if not player or not player.get_player_name then return false end
    local name=player:get_player_name()
    guide_audio.stop(name)
    sessions[name]=nil
    challenges[name]=nil
    serial=serial+1
    menu_sessions[name]=menu_form..":quran:"..serial
    local form="formspec_version[4]size[13,7.5]" ..
        "box[0.4,0.4;12.2,0.9;#25495F]label[0.7,0.85;تلاوت قرآن]" ..
        "label[0.7,1.8;قاری: عاقب عزیز | روایت حفص از عاصم]" ..
        "label[0.7,2.4;فقط برای شنیدن و تمرین؛ بدون امتیاز و زمان‌سنج مسابقه]" ..
        (guide_audio.available("dana_quran_fatiha") and "button[0.7,3;5.5,1;dana_fatiha;پخش سوره حمد]" or "label[0.7,3.5;صوت حمد موجود نیست]") ..
        (guide_audio.available("dana_quran_ikhlas") and "button[6.7,3;5.5,1;dana_ikhlas;پخش سوره توحید]" or "label[6.7,3.5;صوت توحید موجود نیست]") ..
        "button[3.8,4.35;5.4,0.9;dana_quran_stop;توقف صدا]" ..
        "button[0.7,5.75;5.5,0.95;dana_quran_back;منوی آموزش]" ..
        "button_exit[6.7,5.75;5.5,0.95;close;بازگشت به بازی]"
    show_form(name,menu_sessions[name],form)
    return true
end
local function open_reminders(player, message)
    if not mt.settings then return false end
    local name=player:get_player_name()
    sessions[name]=nil
    challenges[name]=nil
    serial=serial+1
    menu_sessions[name]=menu_form..":reminders:"..serial
    show_form(name,menu_sessions[name],
        "formspec_version[4]size[11,7]label[0.6,0.6;یادآوری نماز]" ..
        "textarea[0.6,1.3;9.8,1.7;;;" .. esc("با کمک بزرگ‌تر، ساعت‌های محلی یادآوری را وارد کن. این ساعت‌ها اوقات شرعی محاسبه‌شده نیستند. حداکثر پنج ساعت، با ویرگول انگلیسی جدا شوند.") .. "]" ..
        "field[0.8,3.55;9.4,0.9;dana_times;مانند 12:30,18:15;" ..
            mt.formspec_escape(mt.settings:get("dana_prayer_times") or "") .. "]" ..
        "field_close_on_enter[dana_times;false]" ..
        "label[0.8,4.05;" .. esc(message or "برای خاموش کردن، کادر را خالی ذخیره کن.") .. "]" ..
        "button[0.8,4.8;4.5,0.9;dana_reminder_save;ذخیره]" ..
        "button[5.7,4.8;4.5,0.9;dana_reminder_back;بازگشت]")
    return true
end
local function open_badges(player)
    if not player or not player.get_player_name then return false end
    local name=player:get_player_name()
    sessions[name]=nil
    challenges[name]=nil
    serial=serial+1
    menu_sessions[name]=menu_form..":badges:"..serial
    local badges=dana_education.get_badges(player)
    local earned=0
    local form="formspec_version[4]size[12,11]label[0.6,0.55;نشان‌های دانایی]"
    for i,b in ipairs(badges) do
        if b.earned then earned=earned+1 end
        local y=1.65+(i-1)*1.03
        form=form.."box[0.6,"..y..";10.8,0.93;"..(b.earned and "#285D46" or "#344554").."]"..
            "label[0.85,"..(y+0.22)..";"..esc(b.title.." | "..(b.earned and "دریافت شد" or "هدف بعدی")).."]"..
            "label[0.85,"..(y+0.65)..";"..esc(b.goal).."]"
    end
    form=form.."label[0.6,1.05;"..esc("نشان‌های دریافت‌شده: "..earned.." از "..#badges).."]"..
        "button[1,9.3;4.7,0.9;dana_badges_back;منوی آموزش]"..
        "button_exit[6.1,9.3;4.9,0.9;close;بازگشت به بازی]"
    show_form(name,menu_sessions[name],form)
    return true
end
dana_education.open_badges = open_badges
dana_education.open_guide = open_guide
dana_education.open_menu = open_menu
dana_education.clear_menu = function(player)
    local name=player:get_player_name()
    guide_audio.stop(name)
    menu_sessions[name] = nil
end
-- Direct guide access for device troubleshooting and the future visible robot button.
mt.register_chatcommand("dana_guide", {
    description = "روبات راهنمای دانا",
    func = function(name) return open_guide(mt.get_player_by_name(name)) end,
})
mt.register_chatcommand("dana_menu", {
    description = "منوی آموزشی دانا",
    func = function(name) return open_menu(mt.get_player_by_name(name)) end,
})
mt.register_chatcommand("dana", {
    description = "تمرین آموزشی دانا",
    func = function(name)
        local player = mt.get_player_by_name(name)
        if not player then return false, "بازیکن در دسترس نیست" end
        return open_practice(player)
    end,
})
mt.register_on_player_receive_fields(function(player, form, fields)
    if form == menu_form or form:sub(1, #menu_form + 1) == menu_form .. ":" then
        local name = player:get_player_name()
        if menu_sessions[name] ~= form then return true end
        if fields.quit or fields.close then guide_audio.stop(name); menu_sessions[name] = nil
        elseif form:sub(1, #menu_form + 7) == menu_form .. ":quran:" then
            if fields.dana_quran_back then open_menu(player)
            elseif fields.dana_quran_stop then guide_audio.stop(name)
            elseif fields.dana_fatiha then guide_audio.play(name,"dana_quran_fatiha")
            elseif fields.dana_ikhlas then guide_audio.play(name,"dana_quran_ikhlas") end
        elseif form:sub(1, #menu_form + 8) == menu_form .. ":badges:" then
            if fields.dana_badges_back then open_menu(player) end
        elseif form:sub(1, #menu_form + 11) == menu_form .. ":reminders:" then
            if fields.dana_reminder_back then open_menu(player)
            elseif fields.dana_reminder_save then
                local times, normalized=reminders.parse(fields.dana_times)
                if not times then open_reminders(player,"ساعت نامعتبر است؛ دوباره بررسی کن.")
                else
                    mt.settings:set("dana_prayer_times",normalized)
                    open_reminders(player,"یادآوری ذخیره شد.")
                end
            end
        elseif form:sub(1, #menu_form + 7) == menu_form .. ":guide:" then
            if fields.dana_guide_back then open_menu(player)
            elseif fields.dana_guide_speak then guide_audio.play(name)
            elseif fields.dana_guide_next then
                local here = dana_education.get_current_land(player)
                if here and here.next_stage then dana_education.open_current_land_stage(player)
                else dana_education.open_next_stage(player) end
            end
        elseif fields.dana_start then open_practice(player)
        elseif fields.dana_stage then dana_education.open_next_stage(player)
        elseif fields.dana_guide then open_guide(player)
        elseif fields.dana_quran then open_quran(player)
        elseif fields.dana_reminders then open_reminders(player)
        elseif fields.dana_round then dana_education.open_round(player)
        elseif fields.dana_badges then open_badges(player)
        elseif fields.dana_pending then dana_education.open_pending_event(player)
        elseif fields.dana_land_stage then dana_education.open_current_land_stage(player) end
        return true
    end
    if form == "" and fields.dana_robot then
        open_practice(player)
        return true
    end
    if form == "" and fields.dana_practice then
        open_menu(player)
        return true
    end
    if form == formname then return true end
    if form:sub(1, #formname + 1) ~= formname .. ":" then return false end
    local name = player:get_player_name()
    local session = sessions[name]
    if not session or form ~= formname .. ":" .. session.token then return true end
    if fields.quit or fields.close then sessions[name] = nil; challenges[name] = nil; return true end
    local i = session.index
    if not i or not questions[i] then return true end
    local meta = player:get_meta()
    local active = challenges[name]
    local next_i = active and active.index or math.max(1, meta:get_int("dana_education:next"))
    if i ~= next_i then sessions[name] = nil; challenges[name] = nil; return true end
    local selected
    for j = 1, 4 do
        if fields["a" .. j] then
            if selected then return true end
            selected = j
        end
    end
    if not selected then return true end
    local q = questions[i]
    if selected == q.correct then
        local praise = (i - 1) % 3 + 1
        guide_audio.play(name, "dana_praise_" .. praise)
    end
    if active and active.kind == "round" then
        if selected ~= q.correct then
            active.retried=true
            draw(player,"دوباره امتحان کن. به گزینه‌ها دقت کن.")
            return true
        end
        if not active.retried then active.score=active.score+1 end
        if active.step < round_length then
            active.step=active.step+1
            active.index=(active.offset+active.step-1)%#questions+1
            active.retried=false
            draw(player,"آفرین! " .. q.explanation)
        else
            local best=math.max(dana_education.get_personal_best(player),active.score)
            meta:set_int("dana_education:round_best",best)
            meta:set_int("dana_education:round_offset",(active.offset+round_length)%#questions)
            sessions[name]=nil
            challenges[name]=nil
            show_form(name,formname,
                "formspec_version[4]size[11,7]label[0.6,0.8;آفرین! چالش تمام شد.]" ..
                "label[0.6,1.65;" .. esc("پاسخ درست در تلاش اول: " .. active.score .. " از " .. round_length) .. "]" ..
                "label[0.6,2.4;" .. esc("بهترین رکورد شخصی: " .. best .. " از " .. round_length) .. "]" ..
                "textarea[0.6,3;9.8,1.7;;;" .. esc(q.explanation) .. "]" ..
                "button_exit[3,5.2;5,0.9;close;بازگشت]")
        end
        return true
    end
    if selected == q.correct then
        local challenge = challenges[name]
        if not challenge or challenge.kind ~= "stage" then
            meta:set_int("dana_education:next", i + 1)
            meta:set_int("dana_education:points", meta:get_int("dana_education:points") + 1)
        end
        if challenge then
            -- Mark a reward once per event and per local player/world.
            meta:set_int(challenge.key, 1)
            local pending_id=meta:get_string(offer_key(challenge.kind))
            if pending_id~="" and reward_key(challenge.kind,pending_id)==challenge.key then
                meta:set_string(offer_key(challenge.kind),"")
            end
            challenges[name] = nil
            sessions[name] = nil
            show_form(name, formname,
                "formspec_version[4]size[11,6.5]label[0.6,0.9;" .. esc("آفرین! نشان دانایی به دست آوردی.") ..
                "]textarea[0.6,2;9.8,2;;;" .. esc(q.explanation) ..
                "]button_exit[3,4.8;5,1;close;بازگشت]")
        else
            if session.batch and (session.batch == 1 or i == session.limit) then
                sessions[name] = nil
                local message = i == session.limit and "آفرین عزیزم! حالا به دروازه برگرد." or
                    "آفرین عزیزم! می‌تونی به بازی برگردی و بعد دوباره روی من بزنی."
                show_form(name,formname,
                    "formspec_version[4]size[11,6.5]textarea[0.6,0.8;9.8,1.3;;;" .. esc(message) ..
                    "]textarea[0.6,2.4;9.8,1.5;;;" .. esc(q.explanation) ..
                    "]button_exit[3,4.8;5,1;close;برگشت به بازی]")
            else
                draw(player, "آفرین! " .. q.explanation, session.batch and session.batch - 1, session.limit)
            end
        end
    else
        if session.batch then guide_audio.play(name, "dana_retry") end
        local message = session.batch and "اشکالی نداره عزیزم. بیا یک بار دیگه امتحان کنیم." or
            "دوباره امتحان کن. به گزینه‌ها دقت کن."
        draw(player, message, session.batch, session.limit)
    end
    return true
end)
-- A loss opens optional educational recovery practice; original respawn remains untouched.
if mt.register_on_respawnplayer then
    mt.register_on_respawnplayer(function(player)
        open_menu(player)
        return false
    end)
end
mt.register_on_leaveplayer(function(player)
    guide_audio.stop(player:get_player_name())
    sessions[player:get_player_name()] = nil
    menu_sessions[player:get_player_name()] = nil
    challenges[player:get_player_name()] = nil
end)

-- Only enable the local budget on the real singleplayer engine.
if mt.is_singleplayer and mt.is_singleplayer() then
    if mt.register_entity and mt.add_entity and mt.get_connected_players and mt.get_node_or_nil and mt.register_on_shutdown then
        dofile(modpath .. "/robot_companion.lua").install(mt,open_practice)
    end
    assert(loadfile(modpath .. "/budget_runtime.lua"))(mt, dofile(modpath .. "/budget.lua"))
    if mt.settings and mt.chat_send_player then reminders.install(mt) end
end
