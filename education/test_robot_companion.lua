local defs,step,leave,shutdown,spawned,opened = {},nil,nil,nil,0,0
local objects={}
local clear=true
local blocked=nil
local players={}
local function player(name)
    local p={pos={x=0,y=0,z=0},dir={x=0,y=0,z=1}}
    function p:get_player_name() return name end
    function p:is_player() return true end
    function p:get_pos() return self.pos end
    function p:get_look_dir() return self.dir end
    return p
end
local p=player("one"); local other=player("two"); players={p}
local mt={
    register_entity=function(id,d) defs[id]=d end,
    register_globalstep=function(f) step=f end,
    register_on_leaveplayer=function(f) leave=f end,
    register_on_shutdown=function(f) shutdown=f end,
    get_connected_players=function() return players end,
    get_player_by_name=function(n) for _,v in ipairs(players) do if v:get_player_name()==n then return v end end end,
    get_node_or_nil=function(q)
        if blocked and blocked(q) then return {name="stone"} end
        return clear and {name="air"} or {name="stone"}
    end,
    dir_to_yaw=function() return 0 end,
}
mt.add_entity=function(pos,id,owner)
    spawned=spawned+1
    local obj={pos=pos}
    function obj:get_pos() return self.pos end
    function obj:set_pos(v) self.pos=v end
    function obj:set_yaw(v) self.yaw=v end
    function obj:remove() self.pos=nil end
    obj.entity={object=obj}
    defs[id].on_activate(obj.entity,owner)
    objects[#objects+1]=obj
    return obj
end
dofile("education/mods/dana_education/robot_companion.lua").install(mt,function(who) assert(who==p); opened=opened+1 end)
local d=defs["dana_education:robot"]
assert(d.initial_properties.physical==false and d.initial_properties.collide_with_objects==false)
assert(d.initial_properties.static_save==false)
assert(d.initial_properties.nametag=="دانا")
step(0.1); assert(spawned==0)
step(0.7); assert(spawned==1 and objects[1]:get_pos())
step(0.7); assert(spawned==1)
-- A wall next to the right-hand candidate blocks its edge, not its center.
blocked=function(q) return q.x>1.5 end
step(0.7); assert(objects[1]:get_pos().x<0)
blocked=nil
-- Moving a moderate distance triggers gradual following without a new entity.
p.pos={x=2,y=0,z=0}
local previous=objects[1]:get_pos().x
step(0.7); assert(spawned==1 and objects[1]:get_pos().x>previous)
d.on_rightclick(objects[1].entity,other); assert(opened==0)
d.on_rightclick(objects[1].entity,p); assert(opened==1)
d.on_punch(objects[1].entity,other); assert(opened==1)
d.on_punch(objects[1].entity,p); assert(opened==2)
p.pos={x=100,y=0,z=100}; step(0.7)
assert(spawned==1 and objects[1]:get_pos().x>95)
clear=false; step(0.7); assert(not objects[1]:get_pos())
clear=true; step(0.7); assert(spawned==2)
leave(p); assert(not objects[2]:get_pos())
step(0.7); assert(spawned==3)
shutdown(); assert(not objects[3]:get_pos())
print("PASS: non-solid companion, owner interaction, no duplicates, teleport, blocked space and cleanup")
