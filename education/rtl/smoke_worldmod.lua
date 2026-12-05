-- CI-only worldmod. Never bundle into the shipped game.
local mt=minetest
local function marker(s)
    local f=assert(io.open(mt.get_worldpath().."/"..s,"w"))
    f:write("PASS\n")
    f:close()
end

local practice_form
local function test_gateway(player, level, gate, destination, first, last, tag, done)
    local name=player:get_player_name()
    assert(glitch_levels.get_current_level(player)==level)
    local origin=glitch_levels.get_level_bounds(level)
    local schematic=assert(mt.read_schematic(
        mt.get_modpath("glitch_levels").."/schems/glitch_levels_"..level..".mts",
        {write_yslice_prob="none"}))
    local position
    for index,node in ipairs(schematic.data) do
        if node.name=="glitch_nodes:gateway" and node.param2==gate then
            local offset=index-1
            local size=schematic.size
            position=vector.add(origin,{
                x=offset%size.x,
                y=math.floor(offset/size.x)%size.y+1,
                z=math.floor(offset/(size.x*size.y)),
            })
            break
        end
    end
    assert(position,"physical gate not found: "..level)
    local node_pos=vector.subtract(position,{x=0,y=1,z=0})
    mt.load_area(node_pos,position)
    assert(mt.get_node(node_pos).name=="glitch_nodes:gateway","original gate node is missing")
    -- Only the disposable test world skips collecting the existing electrons.
    assert(mt.registered_chatcommands.unlock_gateways.func(name,"on"))
    local function stand_at_gate()
        mt.close_formspec(name,"")
        player:set_pos(position)
        local on_gate,number=glitch_levels.is_on_gateway(player)
        assert(on_gate and number==gate,"not on the original gate")
    end
    stand_at_gate()
    practice_form=nil
    marker("dana-"..tag.."-blocked-ready")

    local function wait_for(check, done, remaining, failure)
        if check() then done(); return end
        assert(remaining>0,failure)
        mt.after(0.25,wait_for,check,done,remaining-1,failure)
    end
    wait_for(function() return practice_form~=nil end,function()
        assert(glitch_levels.get_current_level(player)==level,"unfinished player passed the gate")
        assert(practice_form:find(":"..first..":",1,true),"wrong starting question")
        marker("dana-"..tag.."-blocked")
        local file=assert(io.open(mt.get_modpath("dana_education").."/questions.json","rb"))
        local questions=assert(mt.parse_json(file:read("*a")))
        file:close()
        local callbacks=mt.registered_on_player_receive_fields
        local function answer(index)
            local form=assert(practice_form)
            practice_form=nil
            for _,receive in ipairs(callbacks) do
                if receive(player,form,{["a"..questions[index].correct]=true}) then break end
            end
            assert(dana_education.get_progress(player).answered==index,"answer not stored")
        end
        for index=first,last do
            answer(index)
            if (index-first+1)%3==0 and index<last then
                assert(not practice_form,"batch did not stop at three")
                assert(not dana_education.can_use_pilot_gate(player,level,gate),"gate allowed incomplete work")
                assert(practice_form,"next batch did not open")
            end
        end
        assert(dana_education.can_use_pilot_gate(player,level,gate),"completed learner was blocked")
        stand_at_gate()
        marker("dana-"..tag.."-pass-ready")
        wait_for(function() return glitch_levels.get_current_level(player)==destination end,function()
            marker("dana-"..tag.."-passed")
            done()
        end,48,"physical gate did not send the completed learner to "..destination)
    end,48,"physical gate did not offer the pending questions")
end

local function test_route(player)
    local name=player:get_player_name()
    local function view(texture, tag)
        assert(player:get_sky(true).textures[3]==texture,"expected backdrop missing")
        mt.close_formspec(name,"")
        player:set_look_vertical(-0.07)
        mt.after(1,marker,tag)
    end
    test_gateway(player,"void",0,"hub",1,20,"gate-one",function()
        assert(dana_education.can_use_pilot_gate(player,"hub",5),"return gate was changed")
        view("dana_scenery_forest.png","dana-forest-ready")
        mt.after(5,function()
            test_gateway(player,"hub",3,"powerslide_temple",21,40,"gate-two",function()
                -- This test checks mountain rendering without traversing unrelated levels.
                glitch_levels.move_to_level(player,"farlands",2)
                view("dana_scenery_mountains.png","dana-mountains-ready")
                mt.after(5,function()
                    marker("dana-smoke-pass")
                    mt.request_shutdown("Dana desktop smoke completed",false,0)
                end)
            end)
        end)
    end)
end

-- CI-only measurement of actual player motion from client keyboard input.
-- Use the original start area; no teleport, velocity or physics override.
local function test_jump(name)
    local p=assert(mt.get_player_by_name(name))
    mt.close_formspec(name,"")
    local previous,stable,elapsed,base,max_y,saw_key= nil,0,0,nil,nil,false
    local function step(dt)
        elapsed=elapsed+dt
        local player=assert(mt.get_player_by_name(name))
        local pos=player:get_pos()
        if not base then
            if previous and vector.distance(previous,pos)<0.02 then
                stable=stable+dt
            else
                stable=0
            end
            previous=pos
            if stable>=1.2 then
                base=pos
                max_y=pos.y
                marker("dana-jump-input-ready")
            end
        else
            local control=player:get_player_control()
            saw_key=saw_key or control.jump
            max_y=math.max(max_y,pos.y)
            if saw_key and max_y-base.y>=0.18 and
                    math.abs(pos.y-base.y)<0.12 and
                    math.abs(pos.x-base.x)<0.5 and math.abs(pos.z-base.z)<0.5 then
                local f=assert(io.open(mt.get_worldpath().."/dana-jump-motion.txt","w"))
                f:write(("initial_y=%.4f\npeak_y=%.4f\nlanded_y=%.4f\n"):format(base.y,max_y,pos.y))
                f:close()
                marker("dana-jump-motion-pass")
                test_route(player)
                return
            end
        end
        assert(elapsed<22,("jump input/motion failed: input=%s base=%s peak=%s"):format(tostring(saw_key),base and tostring(base.y) or "unstable",tostring(max_y)))
        mt.after(0.05,step,0.05)
    end
    mt.after(0.05,step,0.05)
end

-- Observe actual emitted forms, never call a story callback directly.
local original_show=mt.show_formspec
local seen={}
mt.show_formspec=function(name,form,body)
    original_show(name,form,body)
    -- close_formspec calls show_formspec with an empty body; that is not a new speech.
    if body=="" then return end
    local step=form:match("^glitch_dialog:speech|glitch:after_dump|__n(%d+)$")
    if step then
        local n=tonumber(step)
        local next_label=n==7 and "تمرین اول" or "ادامه داستان"
        assert(body:find(";dialog_continue;"..next_label.."]",1,true),"opening continue is not Persian")
        assert(body:find("no_prepend[]",1,true),"story theme missing")
        if n==1 then assert(body:find("راهنمای تو",1,true),"opening narration text missing") end
        assert(n>=1 and n<=7,"unexpected opening speech")
        assert(body:find("روبات دانا",1,true) and body:find(";dana_skip;شروع بازی]",1,true),
            "missing Dana narrator or skip button")
        if n>1 then assert(seen[n-1],"opening speech skipped") end
        seen[n]=true
        marker("dana-intro-step-"..n)
    elseif form:match("^dana_education:practice:") then
        assert(seen[7],"question shown before natural final speech")
        assert(body:find("no_prepend[]",1,true),"question theme missing")
        practice_form=form
        marker("dana-question-emitted")
    end
end

local function check(name,attempt)
    local p=mt.get_player_by_name(name)
    assert(p,"smoke player missing")
    local found=false
    for _,obj in ipairs(mt.get_objects_inside_radius(p:get_pos(),8)) do
        local entity=obj:get_luaentity()
        if entity and entity.name=="dana_education:robot" and entity.owner==name then
            found=true
        end
    end
    if not found and attempt<25 then
        mt.after(1,check,name,attempt+1)
        return
    end
    assert(found,"Dana robot not found near actual player")
    assert(dana_education.get_progress(p).total==50,"active bank changed")
    local factor=playerphysics.get_physics_factor(p,"jump","disable_jump")
    assert(type(factor)=="number" and math.abs(factor-0.65)<0.001,"base jump factor not applied")
    marker("dana-jump-factor-pass")
    local key="dana_education:intro_question_offered"
    local function verify_intro(n)
        local player=assert(mt.get_player_by_name(name))
        if player:get_meta():get_int(key)~=1 and n<65 then
            mt.after(1,verify_intro,n+1)
            return
        end
        assert(player:get_meta():get_int(key)==1,"actual logo callback did not offer first question")
        for i=1,7 do assert(seen[i],"missing opening speech "..i) end
        local f=io.open(mt.get_worldpath().."/dana-question-emitted","r")
        assert(f,"no actual question form emitted"); f:close()
        assert(not dana_education.on_intro_completed(player),"intro question offered twice")
        assert(dana_education.get_progress(player).answered==0,"opening changed progress")
        marker("dana-intro-callback-pass")
        mt.after(2,function()
            marker("dana-question-ready")
            mt.after(7,function()
                assert(dana_education.open_guide(player),"guide API failed")
                mt.after(2,function()
                    marker("dana-guide-ready")
                    mt.after(7,function()
                        test_jump(name)
                    end)
                end)
            end)
        end)
    end
    -- Wait for the natural UI button sequence from the client.
    -- The GUI may have already finished by the time the robot check completes.
    -- The emitted-question observer above verifies ordering regardless of timing.
    if p:get_meta():get_int(key)==1 then
        assert(seen[7],"question opened before user finished intro")
    end
    mt.after(1,verify_intro,1)
end
mt.register_on_joinplayer(function(p)
    local proof=io.open(mt.get_worldpath().."/dana-smoke-pass","r")
    if proof then
        proof:close()
        mt.after(2,function()
            assert(dana_education.get_progress(p).answered==40,"saved answers lost after client restart")
            marker("dana-restart-progress-pass")
            mt.request_shutdown("Dana save/reload smoke completed",false,0)
        end)
        return
    end
    -- Real GUI walkthrough in a disposable local world.
    mt.after(8,check,p:get_player_name(),1)
end)
