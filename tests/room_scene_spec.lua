package.path='common/media/lua/client/?.lua;'..package.path
local Scene=require 'CamperVanUI/Room/Scene'
local Layouts=require 'CamperVanUI/Room/Layouts'
local Modules=require 'CamperVanUI/Room/Modules'
local function snapshot(installed)
    local s={equipment={}}
    for _,slot in ipairs(Layouts.compact.slots) do s.equipment[slot.key]={installed=installed,condition=100} end
    return s
end
local function check(scene)
    assert(#scene.nodes==8)
    for _,c in ipairs(scene.commands) do
        assert(Scene.colors[c.color], 'every primitive has a known palette entry')
        assert(c.w>=0 and c.h>=0 and c.x>=0 and c.y>=0)
        assert(c.x+c.w<=scene.width+.001 and c.y+c.h<=scene.height+.001, 'art stays within the logical scene')
    end
    for _,n in ipairs(scene.nodes) do
        local at=Scene.hit(scene,n.x+n.w/2,n.y+n.h/2)
        assert(at and at.key==n.key, 'every object has a matching selection target')
        assert(not Scene.hit(scene,-1,n.y))
    end
end
local s=snapshot(true)
local awake=Scene.build(s);check(awake)
s.sleepingInBed=true
local sleeping=Scene.build(s);check(sleeping)
assert(#sleeping.commands>#awake.commands, 'sleeping adds the separate character layer')
s.equipment.bed.installed=false
local missing=Scene.build(s);check(missing)
for _,c in ipairs(missing.commands) do assert(c.color~='skin','missing bed cannot host an occupant') end
s.equipment.bed.installed=true;s.equipment.bed.condition=0
for _,c in ipairs(Scene.build(s).commands) do assert(c.color~='skin','broken bed cannot host an occupant') end
s.equipment.microwave.unconfigured=true;s.equipment.microwave.installed=false
local setup=Scene.build(s)
for _,n in ipairs(setup.nodes) do if n.key=='microwave' then assert(n.status=='Needs setup' and not n.installed) end end
local empty=Scene.build(snapshot(false));check(empty)
for _,n in ipairs(empty.nodes) do assert(not n.installed and n.status=='Not installed') end
for _,c in ipairs(empty.commands) do assert(c.color~='skin' and c.color~='blanket','empty layout draws slots, not appliances') end
local reversed=Scene.build(snapshot(true),Layouts.reversed);check(reversed)
assert(reversed.nodes[1].x~=awake.nodes[1].x and reversed.nodes[1].section=='Sleep')
for _,n in ipairs(reversed.nodes) do assert(Modules[n.key]) end
for _,width in ipairs({280,400,616}) do
    for _,height in ipairs({180,320,530}) do
        local v=Scene.viewport(awake,width,height)
        assert(v.scale>0 and v.x>=0 and v.y>=0)
        for _,n in ipairs(awake.nodes) do
            local px=v.x+(n.x+n.w/2)*v.scale
            local py=v.y+(n.y+n.h/2)*v.scale
            assert(px<=width and py<=height)
            assert(Scene.hit(awake,(px-v.x)/v.scale,(py-v.y)/v.scale).key==n.key)
        end
    end
end
-- The renderer boundary uses the same commands and viewport as hit testing.
local Base={}
function Base:derive() local child={};child.__index=child;return setmetatable(child,{__index=self}) end
function Base:drawRect(x,y,w,h) assert(x>=0 and y>=0 and w>=0 and h>=0 and x+w<=self.width+.01 and y+h<=self.height+.01) end
Base.drawRectBorder=Base.drawRect
function Base:drawText(t,x,y) assert(x>=0 and y>=0 and x+#t*7<=self.width and y+16<=self.height) end
ISPanel=Base;package.loaded['ISUI/ISPanel']=true
UIFont={Small=1};getTextManager=function() return {MeasureStringX=function(_,_,t) return #t*7 end} end
local Panel=require 'CamperVanUI/Room/Panel'
for _,width in ipairs({280,400,616}) do
    for _,height in ipairs({180,320,530}) do
        local p=setmetatable({width=width,height=height},{__index=Panel})
        p:setSnapshot(snapshot(true));p.selectedKey='bed';p:prerender()
        local v=p:viewport();local n=p.scene.nodes[1]
        local x,y=v.x+(n.x+n.w/2)*v.scale,v.y+(n.y+n.h/2)*v.scale
        local selected;p.onSelect=function(key) selected=key end
        p:onMouseDown(x,y);p:onMouseUp(x+400,y+400);assert(not selected,'drag-out cancels selection')
        p:onMouseDown(x,y);p:onMouseUpOutside();p:onMouseUp(x,y);assert(not selected)
        p:onMouseDown(x,y)
        p:setSnapshot(snapshot(false)) -- Equipment removed while the mouse is held.
        p:onMouseUp(x,y);assert(selected=='bed','stale click only inspects the current slot')
        assert(not p.scene.nodes[1].installed)
    end
end
print('room_scene_spec: passed (state-bound art, character gating, reusable layouts, scaled hits and safe selection)')
