-- CI-only worldmod. Never bundle into the shipped game.
local mt=minetest
local function marker(s)
    local f=assert(io.open(mt.get_worldpath().."/"..s,"w"))
    f:write("PASS\n")
    f:close()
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
    assert(dana_education.open_practice(p),"practice API failed")
    marker("dana-question-ready")
    mt.after(5,function()
        assert(dana_education.open_guide(p),"guide API failed")
        marker("dana-guide-ready")
        mt.after(5,function()
            marker("dana-smoke-pass")
            mt.request_shutdown("Dana desktop smoke completed",false,0)
        end)
    end)
end
mt.register_on_joinplayer(function(p)
    -- Controlled test of real formspec APIs, NOT a natural intro completion test.
    mt.after(8,check,p:get_player_name(),1)
end)
