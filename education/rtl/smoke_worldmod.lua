-- CI-only worldmod. Never bundle into the shipped game.
local mt=minetest
local function marker(s)
    local f=assert(io.open(mt.get_worldpath().."/"..s,"w"))
    f:write("PASS\n")
    f:close()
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
                marker("dana-smoke-pass")
                mt.request_shutdown("Dana desktop smoke completed",false,0)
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
    -- Real GUI walkthrough in a disposable local world.
    mt.after(8,check,p:get_player_name(),1)
end)
