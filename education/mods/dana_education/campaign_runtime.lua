-- Form and gate handlers shared by the campaign world integration.
local M = {}

function M.install(mt, ui, progress, stages, enter_stage, praise)
    local titles, forms = {}, {}
    local prefix = "dana_education:campaign:"
    local serial = 0
    for _, stage in ipairs(stages) do titles[stage.id] = stage.title end
    local function esc(value)
        return mt.formspec_escape(ui.fa_digits(value))
    end
    local function close(name)
        local form = forms[name]
        forms[name] = nil
        if form then mt.close_formspec(name, form.id) end
    end
    local function open(player, feedback)
        local name = player:get_player_name()
        local state = progress.progress(player:get_meta())
        local question = state.question
        if not question then return false end
        serial = serial + 1
        local id = prefix .. serial
        forms[name] = {id=id, stage=state.stage_id, question=question.id}
        local body = "formspec_version[4]size[12,9]label[0.6,0.65;" ..
            esc(titles[state.stage_id] .. " | " .. question.subject .. " | " ..
                state.correct_count .. " از " .. state.total) ..
            "]textarea[0.6,1.1;10.8,1.7;;;" .. esc(question.prompt) .. "]"
        for index, option in ipairs(question.options) do
            local x = 0.6 + ((index-1)%2)*5.45
            local y = 3 + math.floor((index-1)/2)*1.25
            body = body .. ("button[%s,%s;5.25,1.05;a%d;%s]"):format(x,y,index,esc(option))
        end
        body = body .. "textarea[0.6,5.65;10.8,1.4;;;" .. esc(feedback or "") ..
            "]button_exit[3.5,7.55;5,0.9;close;برگشت به بازی]"
        mt.show_formspec(name,id,ui.theme(body))
        return true
    end

    local function transition(player, status, next_id)
        if status == "advanced" or status == "complete" then
            close(player:get_player_name())
            enter_stage(player, next_id)
            return true
        end
        return false
    end

    mt.register_on_player_receive_fields(function(player, id, fields)
        if id:sub(1,#prefix) ~= prefix then return false end
        local name = player:get_player_name()
        local form = forms[name]
        if not form or form.id ~= id then return true end
        if fields.quit or fields.close then forms[name] = nil; return true end
        local selected
        for index=1,4 do
            if fields["a"..index] then
                if selected then return true end
                selected = index
            end
        end
        if not selected then return true end
        local meta = player:get_meta()
        local state = progress.progress(meta)
        local status, next_id = progress.answer(meta,form.stage,form.question,selected)
        if status == "retry" then
            open(player, "یِک بار دیگِه اِمتِحان کُن!")
        elseif status == "correct" or status == "advanced" or status == "complete" then
            if praise then praise(player,state.correct_count+1) end
            if not transition(player,status,next_id) then open(player,"آفرین! " .. state.question.explanation) end
        else
            close(name)
        end
        return true
    end)
    mt.register_on_leaveplayer(function(player) forms[player:get_player_name()] = nil end)

    return {
        open=open,
        exit=function(player, stage_id, gate_id)
            return transition(player, progress.exit(player:get_meta(), stage_id, gate_id))
        end,
    }
end

return M
