-- Local, non-solid floating guide. Never changes the map or original NPCs.
local M = {}
function M.install(mt, open)
    local id = "dana_education:robot"
    local robots, elapsed = {}, 0
    local function remove(name)
        local obj = robots[name]
        robots[name] = nil
        if obj and obj:get_pos() then obj:remove() end
    end
    -- Check the volume of the guide, not just its center, and avoid unloaded nodes.
    local function clear_at(q)
        for _,offset in ipairs({
            {0,0,0}, {0.32,0,0}, {-0.32,0,0}, {0,0.32,0},
            {0,-0.32,0}, {0,0,0.32}, {0,0,-0.32}
        }) do
            local node=mt.get_node_or_nil({x=q.x+offset[1],y=q.y+offset[2],z=q.z+offset[3]})
            if not node or node.name~="air" then return false end
        end
        return true
    end
    local function target(player)
        local p, d = player:get_pos(), player:get_look_dir()
        if not p or not d then return end
        local len = math.sqrt(d.x*d.x+d.z*d.z)
        if len < 0.001 then d = {x=0,z=1}; len=1 end
        local x,z = d.x/len,d.z/len
        -- Off-center so the guide does not obstruct the normal reticle.
        for _,side in ipairs({1,-1}) do
            local q = {x=p.x+x*2.0+z*1.25*side,y=p.y+0.9,z=p.z+z*2.0-x*1.25*side}
            if clear_at(q) then return q end
        end
    end
    local function interact(self, player)
        if player and player:is_player() and player:get_player_name()==self.owner then
            open(player)
        end
    end
    mt.register_entity(id, {
        initial_properties = {
            physical=false, collide_with_objects=false, pointable=true,
            static_save=false, visual="cube", visual_size={x=0.65,y=0.65},
            selectionbox={-0.33,-0.33,-0.33,0.33,0.33,0.33},
            textures={"dana_robot_side.png","dana_robot_side.png","dana_robot_side.png",
                "dana_robot_side.png","dana_robot_face.png","dana_robot_face.png"},
            glow=4, nametag="دانا", nametag_color="#A9F5FF"
        },
        on_activate=function(self, owner)
            self.owner=owner
            if owner=="" or not mt.get_player_by_name(owner) then self.object:remove() end
        end,
        on_rightclick=interact,
        on_punch=function(self, player)
            interact(self, player)
            return true
        end,
    })
    mt.register_globalstep(function(dt)
        elapsed=elapsed+dt
        if elapsed<0.7 then return end
        elapsed=0
        for _,player in ipairs(mt.get_connected_players()) do
            local name=player:get_player_name()
            local q=target(player)
            local obj=robots[name]
            local old=obj and obj:get_pos()
            if not q then remove(name)
            else
                if not old then
                    obj=mt.add_entity(q,id,name)
                    robots[name]=obj
                else
                    local p=player:get_pos()
                    local distance=(old.x-p.x)^2+(old.y-p.y)^2+(old.z-p.z)^2
                    local dot=(old.x-p.x)*player:get_look_dir().x+(old.z-p.z)*player:get_look_dir().z
                    if distance>16 or distance<0.8 or dot<0 or not clear_at(old) then
                        obj:set_pos(q)
                    elseif distance>8 then
                        -- Follow gradually on open ground; never push the player.
                        local nextpos={x=old.x+(q.x-old.x)*0.45,y=old.y+(q.y-old.y)*0.45,z=old.z+(q.z-old.z)*0.45}
                        if clear_at(nextpos) then obj:set_pos(nextpos) end
                    end
                end
                if obj then
                    local p=player:get_pos()
                    local o=obj:get_pos()
                    if o then obj:set_yaw(mt.dir_to_yaw({x=p.x-o.x,y=0,z=p.z-o.z})) end
                end
            end
        end
    end)
    mt.register_on_leaveplayer(function(player) remove(player:get_player_name()) end)
    mt.register_on_shutdown(function()
        for name in pairs(robots) do remove(name) end
    end)
end
return M
