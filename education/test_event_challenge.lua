-- Isolated regression for event challenges; no actual Glitch map modifications.
local dir = "education/mods/dana_education"
local ui=dofile(dir.."/dana_ui.lua")
assert(ui.fa_digits("0123456789")=="۰۱۲۳۴۵۶۷۸۹")
assert(ui.fa_digits("تمرین 1 از 50")=="تمرین ۱ از ۵۰")
local cjson = require("cjson")
local f = assert(io.open(dir.."/questions.json"))
local q = cjson.decode(f:read("*a")); f:close()
local forms, bodies, receive, leave = {}, {}
local function make_player(name)
    local values = {}
    local meta = {
        get_int = function(_, k) return values[k] or 0 end,
        set_int = function(_, k, v) values[k] = v end,
        get_string = function(_, k) return values[k] or "" end,
        set_string = function(_, k, v) values[k] = v end,
    }
    return {get_player_name=function() return name end, get_meta=function() return meta end}
end
minetest = {
    get_modpath = function() return dir end,
    get_current_modname = function() return "dana_education" end,
    parse_json = cjson.decode,
    formspec_escape = function(s) return s end,
    show_formspec = function(name, id, body) forms[name]=id; bodies[name]=body end,
    register_chatcommand = function() end,
    register_on_player_receive_fields = function(cb) receive=cb end,
    register_on_leaveplayer = function(cb) leave=cb end,
}
dofile(dir.."/init.lua")
local a,b=make_player("a"),make_player("b")
local api=dana_education
assert(not api.open_event(a,"unknown","one"))
assert(not api.open_event(a,"gate","bad:id"))
assert(not api.open_event(nil,"gate","one"))
assert(api.open_event(a,"treasure","one"))
local old=forms.a
assert(bodies.a:find("گنج دانایی",1,true))
assert(receive(a,old,{["a"..(q[1].correct%4+1)]=true}))
assert(not api.has_event_reward(a,"treasure","one"))
assert(forms.a ~= old)
assert(receive(a,old,{["a"..q[1].correct]=true}))
assert(not api.has_event_reward(a,"treasure","one"))
assert(receive(a,forms.a,{["a"..q[1].correct]=true}))
assert(api.has_event_reward(a,"treasure","one"))
assert(not api.has_event_reward(b,"treasure","one"))
assert(api.get_progress(a).points==1)
assert(bodies.a:find("نشان دانایی",1,true))
assert(not api.open_event(a,"treasure","one"))
assert(api.open_event(a,"gate","one"))
local cancelled=forms.a
receive(a,cancelled,{quit=true})
assert(receive(a,cancelled,{["a"..q[2].correct]=true}))
assert(not api.has_event_reward(a,"gate","one"))
assert(api.open_event(a,"gate","one"))
leave(a)
assert(receive(a,forms.a,{["a"..q[2].correct]=true}))
assert(not api.has_event_reward(a,"gate","one"))
assert(api.open_event(a,"gate","one"))
assert(api.open_practice(a))
assert(receive(a,forms.a,{["a"..q[2].correct]=true}))
assert(not api.has_event_reward(a,"gate","one"))
assert(api.open_event(a,"gate","one"))
assert(receive(a,forms.a,{["a"..q[3].correct]=true}))
assert(api.has_event_reward(a,"gate","one"))
assert(api.get_progress(a).points==3)
a:get_meta():set_int("dana_education:next",#q+1)
local ok,why=api.open_event(a,"gate","two")
assert(not ok and why=="bank_complete")
print("PASS: isolated event challenge, retry, cancellation, local one-time reward and exhausted bank")

-- Complete the educational overlay independently of an exhausted ordinary bank.
assert(api.get_stage_progress(a).completed==0)
assert(not api.open_event(a,"stage","32"))
assert(api.open_menu(a))
assert(bodies.a:find("ادامه مرحله آموزشی",1,true))
assert(receive(a,forms.a,{dana_stage=true}))
local stage_form=forms.a
assert(receive(a,stage_form,{["a"..(q[1].correct%4+1)]=true}))
assert(api.get_stage_progress(a).completed==0)
assert(receive(a,stage_form,{["a"..q[1].correct]=true}))
assert(api.get_stage_progress(a).completed==0)
assert(receive(a,forms.a,{["a"..q[1].correct]=true}))
assert(api.get_stage_progress(a).completed==1)
assert(api.get_stage_progress(b).completed==0)
assert(api.open_next_stage(a))
leave(a)
assert(receive(a,forms.a,{["a"..q[2].correct]=true}))
assert(api.get_stage_progress(a).completed==1)
for i=2,32 do
    assert(api.open_next_stage(a))
    assert(receive(a,forms.a,{["a"..q[(i-1)%#q+1].correct]=true}))
    assert(api.get_stage_progress(a).completed==i)
    if i==4 then assert(api.get_stage_progress(a).land==2) end
end
assert(api.get_stage_progress(a).next_stage==nil)
assert(not api.open_next_stage(a))
assert(api.get_progress(a).points==3)
assert(api.open_menu(a))
assert(bodies.a:find("همه مراحل آموزشی کامل شد",1,true))
print("PASS: 32 sequential educational stages, 8 groups, persistence, no duplicate points")

-- Guide is a local read-only menu; stale forms and forged actions cannot earn progress.
assert(api.open_menu(b))
local before_guide=forms.b
assert(receive(b,before_guide,{dana_guide=true}))
local guide=forms.b
assert(bodies.b:find("روبات راهنمای دانا",1,true))
assert(bodies.b:find("مرحله بعدی ۱",1,true))
assert(receive(b,before_guide,{dana_stage=true}))
assert(forms.b==guide)
assert(receive(b,guide,{dana_stage=true}))
assert(forms.b==guide)
assert(api.get_stage_progress(b).completed==0)
assert(receive(b,guide,{dana_guide_back=true}))
assert(forms.b~=guide)
assert(receive(b,guide,{dana_guide_back=true}))
assert(api.get_progress(b).points==0)
assert(api.open_guide(a))
assert(bodies.a:find("همه تمرین‌ها و مراحل موجود را تمام کرده‌ای",1,true))
leave(a)
local closed=forms.a
assert(receive(a,closed,{dana_guide_back=true}))
assert(forms.a==closed)
print("PASS: offline Persian guide, progress context, stale form rejection and back navigation")

-- Private challenge: retries teach, only first attempts count, no ordinary points.
assert(api.open_menu(b))
assert(receive(b,forms.b,{dana_round=true}))
local rfirst=forms.b
assert(bodies.b:find("چالش شخصی",1,true))
assert(receive(b,rfirst,{["a"..(q[1].correct%4+1)]=true}))
assert(receive(b,rfirst,{["a"..q[1].correct]=true}))
for i=1,5 do
    assert(receive(b,forms.b,{["a"..q[i].correct]=true}))
end
assert(api.get_personal_best(b)==4)
assert(api.get_personal_best(a)==0)
assert(api.get_progress(b).points==0)
assert(api.get_stage_progress(b).completed==0)
assert(bodies.b:find("بهترین رکورد شخصی",1,true))
assert(api.open_round(b))
assert(bodies.b:find(ui.fa_digits(q[6].prompt),1,true))
local cancelled_round=forms.b
receive(b,cancelled_round,{quit=true})
assert(receive(b,cancelled_round,{["a"..q[6].correct]=true}))
assert(api.get_personal_best(b)==4)
assert(api.open_round(b))
for i=6,10 do
    assert(receive(b,forms.b,{["a"..q[i].correct]=true}))
end
assert(api.get_personal_best(b)==5)
assert(api.get_progress(b).points==0)
assert(not api.open_event(b,"round","fake"))
print("PASS: private untimed challenge, first-attempt scoring, rotation, cancellation, profile isolation")

-- Milestone badges use local progress and have no claim or spend operation.
local function badge_count(p)
    local seen,n={},0
    for _,badge in ipairs(api.get_badges(p)) do
        assert(not seen[badge.id])
        seen[badge.id]=true
        if badge.earned then n=n+1 end
    end
    return n
end
assert(badge_count(a)==6) -- fifty answers and all thirty-two stages
assert(badge_count(b)==1) -- personal best only
local c=make_player("c")
assert(badge_count(c)==0)
assert(api.open_menu(b))
local before_badges=forms.b
assert(receive(b,before_badges,{dana_badges=true}))
local badge_form=forms.b
assert(bodies.b:find("نشان‌های دانایی",1,true))
assert(bodies.b:find("تمرکز و دقت",1,true))
assert(receive(b,before_badges,{dana_round=true}))
assert(forms.b==badge_form)
assert(receive(b,badge_form,{dana_round=true}))
assert(forms.b==badge_form)
assert(receive(b,badge_form,{dana_badges_back=true}))
assert(forms.b~=badge_form)
assert(api.get_progress(b).points==0)
assert(badge_count(b)==1)
assert(api.open_badges(c))
leave(c)
local stale_badges=forms.c
assert(receive(c,stale_badges,{dana_badges_back=true}))
assert(forms.c==stale_badges)
assert(badge_count(c)==0)
print("PASS: seven deterministic local milestones, read-only awards, private progress and safe navigation")

-- Upstream invitations are local and optional; no forms interrupt the event.
assert(api.offer_event(c,"treasure","hub,1,2,3"))
assert(not api.offer_event(c,"treasure","hub,9,9,9"))
assert(api.offer_event(c,"gate","hub,0"))
assert(api.offer_event(c,"loss","hub"))
assert(not api.offer_event(c,"round","fake"))
assert(not api.offer_event(c,"gate",string.rep("x",41)))
local kind,id=api.pending_event(c)
assert(kind=="loss" and id=="687562")
assert(not api.pending_event(b))
assert(api.open_menu(c))
assert(bodies.c:find("تمرین ماجراجویی",1,true))
assert(receive(c,forms.c,{dana_pending=true}))
assert(bodies.c:find("تلاش دوباره",1,true))
receive(c,forms.c,{quit=true})
assert(api.pending_event(c)=="loss")
assert(api.open_pending_event(c))
assert(receive(c,forms.c,{["a"..q[1].correct]=true}))
assert(api.pending_event(c)=="treasure")
assert(not api.offer_event(c,"loss","hub"))
assert(api.open_pending_event(c))
assert(receive(c,forms.c,{["a"..q[2].correct]=true}))
assert(api.pending_event(c)=="gate")
assert(api.open_pending_event(c))
assert(receive(c,forms.c,{["a"..q[3].correct]=true}))
assert(not api.pending_event(c))
assert(api.get_progress(c).points==3)
print("PASS: optional persistent event offers, per-kind bounds, deduplication and cancellation")

-- Current-land stage selection uses real Glitch IDs, keeps prior keys and
-- allows out-of-order region completion without hiding earned badges.
local levels={}
glitch_levels={get_current_level=function(p)return levels[p:get_player_name()] end}
local d=make_player("d")
levels.d="hub"
assert(api.get_current_land(d).land==2)
assert(api.get_current_land(d).next_stage==5)
assert(api.open_menu(d))
assert(bodies.d:find("تمرین همین سرزمین",1,true))
assert(receive(d,forms.d,{dana_land_stage=true}))
assert(receive(d,forms.d,{["a"..q[5].correct]=true}))
assert(api.get_stage_progress(d).completed==1)
assert(api.get_stage_progress(d).next_stage==1)
assert(api.get_current_land(d).completed==1)
assert(api.get_current_land(d).next_stage==6)
for i=6,8 do
    assert(api.open_current_land_stage(d))
    assert(receive(d,forms.d,{["a"..q[i].correct]=true}))
end
assert(not api.open_current_land_stage(d))
assert(api.get_current_land(d).completed==4)
assert(api.get_progress(d).points==0)
assert(api.get_stage_progress(c).completed==0)
levels.d="outro_system"
assert(not api.get_current_land(d))
assert(not api.open_current_land_stage(d))
assert(api.open_next_stage(d))
assert(receive(d,forms.d,{["a"..q[1].correct]=true}))
assert(api.get_stage_progress(d).completed==5)
print("PASS: optional map-linked region progress, preserved sequential stage keys and unknown-level fallback")

-- Landscape-friendly menu and original local robot; navigation remains token-bound.
local e=make_player("e")
levels.e="hub"
assert(api.open_menu(e))
assert(bodies.e:find("size[15,9]",1,true))
assert(bodies.e:find("نسخه آزمایشی",1,true))
assert(receive(e,forms.e,{dana_guide=true}))
local portrait=forms.e
assert(bodies.e:find("size[15,8.5]",1,true))
assert(bodies.e:find("#FFD36B",1,true))
assert(bodies.e:find("dana_guide_next",1,true))
assert(receive(e,portrait,{dana_guide_next=true}))
local opened=forms.e
assert(opened~=portrait)
assert(receive(e,portrait,{dana_guide_next=true}))
assert(forms.e==opened)
assert(receive(e,opened,{["a"..q[5].correct]=true}))
assert(api.get_current_land(e).completed==1)
assert(api.get_progress(e).points==0)
print("PASS: original robot, compact landscape education menu, context-bound guide shortcut and unchanged scores")

-- Speech is opt-in and local; replay stops prior handle; stale forms cannot play.
local plays,stops=0,0
minetest.sound_play=function(clip, spec)
    assert(clip=="dana_guide_fa" and spec.to_player=="e" and not spec.loop)
    plays=plays+1
    return plays
end
minetest.sound_stop=function(h) assert(h>=1);stops=stops+1 end
assert(api.open_guide(e))
local speech_form=forms.e
assert(bodies.e:find("dana_guide_speak",1,true))
assert(plays==0)
assert(receive(e,speech_form,{dana_guide_speak=true}))
assert(plays==1)
assert(receive(e,speech_form,{dana_guide_speak=true}))
assert(plays==2 and stops==1)
assert(receive(e,speech_form,{dana_guide_back=true}))
assert(stops==2)
assert(receive(e,speech_form,{dana_guide_speak=true}))
assert(plays==2)
assert(api.open_guide(e))
assert(receive(e,forms.e,{dana_guide_speak=true}))
leave(e)
assert(plays==3 and stops==3)
print("PASS: optional local Persian speech, replay cleanup, leave and stale-form safety")

-- Listening does not alter points and stale/forged forms cannot start other modes.
local clips={}
minetest.sound_play=function(clip,spec)
    assert(spec.to_player=="e" and not spec.loop)
    clips[#clips+1]=clip
    return #clips
end
assert(api.open_menu(e))
assert(receive(e,forms.e,{dana_quran=true}))
local listening=forms.e
assert(bodies.e:find("تلاوت قرآن",1,true))
assert(bodies.e:find("dana_fatiha",1,true))
assert(bodies.e:find("dana_ikhlas",1,true))
assert(#clips==0)
assert(receive(e,listening,{dana_fatiha=true}))
assert(clips[1]=="dana_quran_fatiha")
assert(receive(e,listening,{dana_ikhlas=true}))
assert(clips[2]=="dana_quran_ikhlas")
assert(receive(e,listening,{dana_quran_stop=true}))
assert(receive(e,listening,{dana_start=true}))
assert(forms.e==listening)
assert(receive(e,listening,{dana_quran_back=true}))
assert(receive(e,listening,{dana_fatiha=true}))
assert(#clips==2 and api.get_progress(e).points==0)
print("PASS: optional Quran listening, exclusive playback, stop, stale form and no score change")

-- The first question is offered only on explicit dialogue completion, once per
-- profile. Joining or leaving never creates a new question or loses progress.
local intro_a, intro_b = make_player("intro_a"), make_player("intro_b")
assert(not api.on_intro_completed(nil))
assert(forms.intro_a == nil and forms.intro_b == nil)
assert(api.on_intro_completed(intro_a))
assert(bodies.intro_a:find(ui.fa_digits(q[1].prompt),1,true))
assert(bodies.intro_a:find("تمرین ۱ از ۵۰",1,true))
assert(bodies.intro_a:find(";a1;",1,true))
local intro_form = forms.intro_a
assert(not api.on_intro_completed(intro_a))
assert(forms.intro_a == intro_form)
assert(receive(intro_a,intro_form,{["a"..(q[1].correct%4+1)]=true}))
assert(api.get_progress(intro_a).points == 0)
assert(receive(intro_a,forms.intro_a,{["a"..q[1].correct]=true}))
assert(api.get_progress(intro_a).points == 1)
leave(intro_a)
assert(not api.on_intro_completed(intro_a))
assert(api.open_practice(intro_a))
assert(bodies.intro_a:find(ui.fa_digits(q[2].prompt),1,true))
assert(api.on_intro_completed(intro_b))
assert(bodies.intro_b:find(ui.fa_digits(q[1].prompt),1,true))
receive(intro_b,forms.intro_b,{quit=true})
leave(intro_b)
assert(not api.on_intro_completed(intro_b))
assert(api.get_progress(intro_b).points == 0)
assert(api.open_practice(intro_b))
assert(bodies.intro_b:find(ui.fa_digits(q[1].prompt),1,true))
local returning=make_player("returning")
returning:get_meta():set_int("dana_education:next",2)
assert(not api.on_intro_completed(returning))
assert(forms.returning == nil)
print("PASS: explicit first-question offer, profile isolation, restart, retry and existing progress")

-- Every educational screen opts out of Glitch's original neon formspec theme.
assert(bodies.e:find("no_prepend[]",1,true))
assert(bodies.e:find("textcolor=#F3F8FC",1,true))
assert(bodies.e:find("bgcolor=#142D42",1,true) or bodies.e:find("bgcolor[#142D42",1,true))
print("PASS: education-only color theme and preserved formspec routing")
