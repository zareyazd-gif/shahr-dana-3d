-- Progress for the new campaign. Existing practice uses separate metadata.
local M = {}
local KEY = "dana_education:campaign_v1"
local REQUIRED = 10

function M.new(stages, codec)
    local stage_ids, question_ids = {}, {}
    for _, stage in ipairs(stages) do
        assert(type(stage.id) == "string" and stage.id ~= "" and not stage_ids[stage.id])
        assert(type(stage.exit_gate) == "string" and stage.exit_gate ~= "")
        assert(#stage.questions == REQUIRED)
        stage_ids[stage.id] = true
        for _, question in ipairs(stage.questions) do
            assert(type(question.id) == "string" and question.id ~= "" and not question_ids[question.id])
            assert(type(question.correct) == "number" and question.correct % 1 == 0
                and question.correct >= 1 and question.correct <= 4)
            question_ids[question.id] = true
        end
    end
    assert(#stages > 0)

    local function read(meta)
        local data = meta:get_string(KEY)
        if data == "" then return {index=1, answered={}} end
        local state = codec.decode(data)
        assert(type(state) == "table" and type(state.index) == "number"
            and state.index % 1 == 0 and state.index >= 1 and state.index <= #stages + 1
            and type(state.answered) == "table", "Invalid campaign save")
        return state
    end

    local function current(state)
        local stage = stages[state.index]
        if not stage then return nil end
        local next_question, count = nil, 0
        for _, question in ipairs(stage.questions) do
            if state.answered[question.id] then
                count = count + 1
            elseif not next_question then
                next_question = question
            end
        end
        return stage, next_question, count
    end

    local function write(meta, state)
        local data = codec.encode(state)
        assert(type(data) == "string" and data ~= "", "Could not encode campaign save")
        meta:set_string(KEY, data)
    end

    local function advance(meta, state)
        state.index = state.index + 1
        write(meta, state)
        local stage = stages[state.index]
        return stage and "advanced" or "complete", stage and stage.id
    end

    local campaign = {}
    function campaign.progress(meta)
        local stage, question, count = current(read(meta))
        if not stage then return {complete=true} end
        return {stage_id=stage.id, question=question, correct_count=count, total=REQUIRED}
    end

    function campaign.answer(meta, stage_id, question_id, selected)
        local state = read(meta)
        local stage, question, count = current(state)
        if not stage or stage.id ~= stage_id or not question or question.id ~= question_id then
            return "stale"
        end
        if selected ~= question.correct then return "retry" end
        state.answered[question.id] = true
        if count + 1 == REQUIRED then return advance(meta, state) end
        write(meta, state)
        return "correct"
    end

    function campaign.exit(meta, stage_id, gate_id)
        local state = read(meta)
        local stage = stages[state.index]
        if not stage or stage.id ~= stage_id or gate_id ~= stage.exit_gate then return "stale" end
        return advance(meta, state)
    end
    return campaign
end

return M
