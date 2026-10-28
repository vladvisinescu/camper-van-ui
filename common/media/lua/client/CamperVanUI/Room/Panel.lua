require "ISUI/ISPanel"
local Scene=require "CamperVanUI/Room/Scene"
local Panel=ISPanel:derive("CamperVanUIRoomPanel")
function Panel:setSnapshot(snapshot)
    self.scene=Scene.build(snapshot)
    self.sleepingInBed=snapshot.sleepingInBed
end
function Panel:viewport()
    if not self.scene then return end
    local v=Scene.viewport(self.scene,self.width,math.max(0,self.height-92))
    v.y=v.y+24
    return v
end
function Panel:nodeAt(x,y)
    local v=self:viewport()
    if not v or v.scale<=0 then return end
    return Scene.hit(self.scene,(x-v.x)/v.scale,(y-v.y)/v.scale)
end
function Panel:onMouseDown(x,y)
    local node=self:nodeAt(x,y)
    self.pressed=node and node.key
    return node~=nil
end
function Panel:onMouseUp(x,y)
    local node=self:nodeAt(x,y)
    local pressed=self.pressed;self.pressed=nil
    if node and pressed==node.key and self.onSelect then self.onSelect(node.key) end
    return node~=nil
end
function Panel:onMouseDownOutside() self.pressed=nil end
function Panel:onMouseUpOutside() self.pressed=nil end
function Panel:onMouseMove()
    local node=self:nodeAt(self:getMouseX(),self:getMouseY())
    self.hovered=node and node.key
end
function Panel:onMouseMoveOutside() self.hovered=nil end
local function text(panel,value,x,y,width,color)
    while #value>0 and getTextManager():MeasureStringX(UIFont.Small,value)>width do value=value:sub(1,-2) end
    panel:drawText(value,x,y,color[1],color[2],color[3],1,UIFont.Small)
end
function Panel:prerender()
    if not self.scene then return end
    local v=self:viewport()
    self:drawRect(0,0,self.width,self.height,1,.075,.086,.085)
    text(self,self.heading or "YOUR CAMPER",12,3,self.width-24,{.85,.82,.73})
    for _,c in ipairs(self.scene.commands) do
        local color=Scene.colors[c.color]
        -- Native UI primitives quantize thin lines; preserve empty-slot dashes
        -- and artwork strokes when the room is scaled below its logical size.
        self:drawRect(v.x+c.x*v.scale,v.y+c.y*v.scale,math.max(1,c.w*v.scale),math.max(1,c.h*v.scale),
            1,color[1],color[2],color[3])
    end
    local selected
    for _,n in ipairs(self.scene.nodes) do
        local active=n.key==(self.hovered or self.selectedKey)
        if active then
            self:drawRectBorder(v.x+n.x*v.scale-2,v.y+n.y*v.scale-2,n.w*v.scale+4,n.h*v.scale+4,
                1,.91,.64,.31)
            selected=n
        end
    end
    local y=self.height-59
    text(self,selected and selected.name.." / "..selected.status or "Choose a facility to inspect it.",12,y,self.width-24,{.9,.86,.76})
    text(self,self.instruction or "Dashed slots: not installed",12,y+19,self.width-24,{.64,.68,.62})
    text(self,"Concept layout / live equipment",12,y+38,self.width-24,{.53,.58,.52})
end
return Panel
