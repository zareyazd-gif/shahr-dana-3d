local receive
local mt={register_on_player_receive_fields=function(f) receive=f end,register_on_leaveplayer=function() end,formspec_escape=tostring}
local shown
mt.show_formspec=function(_,id) shown=id end
mt.close_formspec=function() shown=nil end
local function player(name)
 local data=""
 local meta={get_string=function() return data end,set_string=function(_,_,v) data=v end}
 return {get_player_name=function() return name end,get_meta=function() return meta end}
end
local copies={}
local codec={encode=function(v) copies[#copies+1]=v;return tostring(#copies) end,decode=function(k) return copies[tonumber(k)] end}
local list={}
for _,id in ipairs({"forest","coast"}) do
 local questions={}
 for i=1,10 do questions[i]={id=id..i, correct=1, subject="علوم",prompt="سؤال",options={"۱","۲","۳","۴"},explanation="خوب"} end
 list[#list+1]={id=id,title=id,exit_gate=id.."-exit",questions=questions}
end
local progress=dofile("education/mods/dana_education/stage_progression.lua").new(list,codec)
local entries,praises={},0
local run=dofile("education/mods/dana_education/campaign_runtime.lua").install(mt,{fa_digits=tostring,theme=function(v)return v end},progress,list,function(p,id) entries[p:get_player_name()]=id end,function()praises=praises+1 end)
local first, second=player("one"),player("two")
assert(run.open(first))
local stale=shown
receive(first,shown,{a2=true})
assert(praises==0 and progress.progress(first:get_meta()).correct_count==0)
receive(first,stale,{a1=true})
assert(praises==0)
for i=1,10 do receive(first,shown,{a1=true}) end
assert(entries.one=="coast" and praises==10 and not shown)
assert(not run.exit(second,"forest","bad"))
assert(run.exit(second,"forest","forest-exit"))
assert(entries.two=="coast" and progress.progress(second:get_meta()).correct_count==0)
print("PASS: real form handlers, stale clicks, retry, praise and both advance routes")
