package.path='common/media/lua/client/?.lua;'..package.path
local Scene=require 'CamperVanUI/Room/Scene'
local Assets=require 'CamperVanUI/Room/Assets'
local function snapshot(mask)
    local s={equipment={}}
    for i,k in ipairs({'bed','microwave','generator','battery','battery2','water','solar','rain'}) do
        s.equipment[k]={installed=math.floor(mask/2^(i-1))%2==1,condition=100}
    end
    return s
end
local function images(scene)
    local a={}
    for _,c in ipairs(scene.commands) do if c.kind=='image' then a[c.key or 'shell']=c.asset end end
    return a
end
for mask=0,255 do
    local s=snapshot(mask);local scene=Scene.build(s);local art=images(scene)
    assert(#scene.nodes==4 and art.shell=='shell')
    for _,key in ipairs({'bed','microwave','generator','rain'}) do
        assert((art[key]~=nil)==s.equipment[key].installed,'art must follow its actual installation owner')
    end
    for _,c in ipairs(scene.commands) do
        if c.kind=='image' then
            assert(Assets[c.asset] and c.w>0 and c.h>0)
            local b=c.bounds
            assert(b[1]>=0 and b[2]>=0 and b[1]+b[3]<=scene.width and b[2]+b[4]<=scene.height)
        else assert(Scene.colors[c.color] and c.x>=0 and c.y>=0 and c.x2<=scene.width and c.y2<=scene.height) end
    end
end
local s=snapshot(255)
s.sleepingInBed=true
assert(images(Scene.build(s)).bed=='bed-asleep')
s.equipment.bed.condition=0
assert(images(Scene.build(s)).bed=='bed-awake','damaged bed cannot host occupant')
s.equipment.bed.installed=false
assert(not images(Scene.build(s)).bed,'missing bed cannot host occupant')
s.equipment.microwave.installed=false;s.equipment.microwave.unconfigured=true
assert(not images(Scene.build(s)).microwave,'unconfigured item is not installed art')
s=snapshot(255);s.equipment.generator.active=false
assert(images(Scene.build(s)).generator=='generator-controls','off equipment remains solid')
s.equipment.water.installed=false
assert(images(Scene.build(s)).rain=='water-dispenser','roof visual and separate tank state are not conflated')
local samples={microwave={490,520},generator={855,265},rain={1260,260},bed={890,650}}
local scene=Scene.build(s)
for key,p in pairs(samples) do assert(Scene.hit(scene,p[1],p[2]).key==key) end
assert(not Scene.hit(scene,20,20) and not Scene.hit(scene,-1,0))
for _,size in ipairs({{620,550},{280,220},{500,350},{60,60}}) do
    local v=Scene.viewport(scene,size[1],size[2])
    assert(v.scale>0 and v.x>=v.padding and v.y>=v.padding)
    assert(v.x+scene.width*v.scale<=size[1]-v.padding+.001)
    assert(v.y+scene.height*v.scale<=size[2]-v.padding+.001)
    for key,p in pairs(samples) do
        local px,py=v.x+p[1]*v.scale,v.y+p[2]*v.scale
        assert(Scene.hit(scene,(px-v.x)/v.scale,(py-v.y)/v.scale).key==key)
    end
end
local H=dofile('tests/support/ui_boundary.lua')
local Panel=require 'CamperVanUI/Room/Panel'
local p=Panel:new(0,0,620,550);p:initialise();p:setSnapshot(H.snapshot)
local v=p:viewport();local hit=samples.microwave
local x,y=v.x+hit[1]*v.scale,v.y+hit[2]*v.scale
local selected
p.onSelect=function(key) selected=key end
p:onMouseDown(x,y);p:onMouseUpOutside();p:onMouseUp(x,y);assert(not selected)
p:onMouseDown(x,y);p:onMouseUp(x,y);assert(selected=='microwave')
H.render(p)
assert(#H.commands>10 and H.clip[1]==0,'stencil scope restored')
H.snapshot.equipment.microwave.installed=true
p:setX(80);p:setY(45);p:setSnapshot(H.snapshot)
H.render(p)
local quad,appliance
for _,c in ipairs(H.commands) do if c.op=='quad' then quad=c end end
for _,c in ipairs(p.scene.commands) do if c.key=='microwave' then appliance=c end end
assert(quad and appliance,'installed microwave uses the perspective-correct quad')
v=p:viewport()
assert(math.abs(quad.x-(v.x+appliance.x*v.scale))<.001,'screen-space API applies the panel origin exactly once')
assert(math.abs((quad.y2-quad.y)-appliance.shearY*appliance.w*v.scale)<.001,'quad preserves the room edge slope')
assert(math.abs(quad.x3-quad.x2)<.001 and math.abs(quad.x4-quad.x)<.001,'appliance verticals stay upright')
local attempts,ready=0,false
local previous=getTexture
getTexture=function(path)
    if path=='fixture-unready.png' then attempts=attempts+1;return ready and path or nil end
    return previous(path)
end
p.scene.commands[1].path='fixture-unready.png'
H.render(p);assert(attempts==1)
H.clock=H.clock+500;H.render(p);assert(attempts==1,'failed textures are not retried per frame')
ready=true;H.clock=H.clock+500;H.render(p);assert(attempts==2,'transient texture failures recover')
for _,c in ipairs(H.commands) do assert(c.text~='Artwork loading...') end
print('room_scene_spec: passed (256 loadouts, layer ownership, bed gating, polygon hits, frame gutters, safe clicks)')
