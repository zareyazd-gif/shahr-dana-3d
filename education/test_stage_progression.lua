local progression = dofile("education/mods/dana_education/stage_progression.lua")
local snapshots = {}
local codec = {
    encode=function(state)
        local copy={index=state.index, answered={}}
        for id, value in pairs(state.answered) do copy.answered[id]=value end
        snapshots[#snapshots+1]=copy
        return tostring(#snapshots)
    end,
    decode=function(key)
        local state=assert(snapshots[tonumber(key)])
        local copy={index=state.index, answered={}}
        for id, value in pairs(state.answered) do copy.answered[id]=value end
        return copy
    end,
}
local function profile()
    return {
        saved="",
        get_string=function(self) return self.saved end,
        set_string=function(self, _, value) self.saved=value end,
    }
end
local stages = {}
for _, name in ipairs({"forest", "coast", "falls"}) do
    local questions={}
    for i=1,10 do questions[i]={id=name..i, correct=2} end
    stages[#stages+1]={id=name, exit_gate=name.."-exit", questions=questions}
end
local first, second = profile(), profile()
local campaign=progression.new(stages,codec)
assert(campaign.exit(first,"forest","wrong")=="stale")
assert(campaign.exit(first,"forest","forest-exit")=="advanced")
assert(campaign.progress(first).question.id=="coast1")
assert(campaign.progress(second).question.id=="forest1")
assert(campaign.answer(second,"forest","forest1",1)=="retry")
assert(second.saved=="")
for i=1,10 do
    local before = campaign.progress(second)
    assert(before.correct_count==i-1 and before.question.id=="forest"..i)
    local status, next_id=campaign.answer(second,"forest","forest"..i,2)
    if i<10 then assert(status=="correct") else assert(status=="advanced" and next_id=="coast") end
    assert(campaign.answer(second,"forest","forest"..i,2)=="stale")
    campaign=progression.new(stages,codec)
end
assert(campaign.progress(second).question.id=="coast1")
assert(campaign.exit(second,"forest","forest-exit")=="stale")
assert(campaign.answer(second,"coast","coast1",2)=="correct")
assert(campaign.exit(second,"coast","coast-exit")=="advanced")
assert(campaign.progress(second).question.id=="falls1")
assert(campaign.exit(second,"falls","falls-exit")=="complete")
assert(campaign.progress(second).complete)
assert(campaign.progress(first).question.id=="coast1")
stages[2].questions[1].id=stages[1].questions[1].id
assert(not pcall(progression.new,stages,codec))
print("PASS: both exits, next-stage question sets, resume, isolation, duplicate rejection")
