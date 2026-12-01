-- Isolated regression for event challenges; no actual Glitch map modifications.
local dir = "education/mods/dana_education"
local cjson = require("cjson")
local f = assert(io.open(dir.."/questions.json"))
local q = cjson.decode(f:read("*a")); f:close()
local forms, bodies, receive, leave = {}, {}
local function make_player(name)
    local values = {}
    local meta = {
        get_int = function(_, k) return values[k] or 0 end,
        set_int = function(_, k, v) values[k] = v end,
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
