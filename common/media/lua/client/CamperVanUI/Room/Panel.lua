require "ISUI/ISPanel"
local Scene=require "CamperVanUI/Room/Scene"
local Panel=ISPanel:derive("CamperVanUIRoomPanel")
local textures={}
local retryAfter={}
function Panel:setSnapshot(snapshot)
    self.scene=Scene.build(snapshot)
    self.sleepingInBed=snapshot.sleepingInBed
end
function Panel:viewport()
    if not self.scene then return end
    local v=Scene.viewport(self.scene,self.width,math.max(0,self.height-(self.heading and 28 or 0)))
    if self.heading then v.y=v.y+28 end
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
function Panel:prerender()
    self:drawRect(0,0,self.width,self.height,1,.025,.055,.035)
    self:drawRectBorder(0,0,self.width,self.height,1,.27,.36,.2)
    if not self.scene then return end
    if self.heading then self:drawText(self.heading,12,5,.48,.82,.47,1,UIFont.Small) end
    local v=self:viewport()
    local missing=false
    -- Clip low-alpha sprite margins too, preserving the frame gutter.
    self:setStencilRect(2,2,math.max(0,self.width-4),math.max(0,self.height-4))
    for _,c in ipairs(self.scene.commands) do
        if c.kind=="image" then
            if not textures[c.path] and getTimestampMs()>=(retryAfter[c.path] or 0) then
                textures[c.path]=getTexture(c.path)
                retryAfter[c.path]=getTimestampMs()+1000
            end
            if textures[c.path] then
                if c.shearY then
                    -- The native quad overload takes screen coordinates.
                    local x=self:getAbsoluteX()+v.x+c.x*v.scale
                    local y=self:getAbsoluteY()+v.y+c.y*v.scale
                    local left=c.shearY*(c.x-c.anchorX)*v.scale
                    local right=c.shearY*(c.x+c.w-c.anchorX)*v.scale
                    local w,h=c.w*v.scale,c.h*v.scale
                    self:drawTextureAllPoint(textures[c.path],x,y+left,x+w,y+right,
                        x+w,y+h+right,x,y+h+left,1,1,1,1)
                else
                    self:drawTextureScaled(textures[c.path],v.x+c.x*v.scale,v.y+c.y*v.scale,
                        c.w*v.scale,c.h*v.scale,1,1,1,1)
                end
            else missing=true end
        else
            local color=Scene.colors[c.color]
            self:drawLine(nil,v.x+c.x*v.scale,v.y+c.y*v.scale,v.x+c.x2*v.scale,v.y+c.y2*v.scale,
                1,1,color[1],color[2],color[3])
        end
    end
    for _,n in ipairs(self.scene.nodes) do
        if n.key==(self.hovered or self.selectedKey) then
            for i,p in ipairs(n.polygon) do
                local q=n.polygon[i%#n.polygon+1]
                self:drawLine(nil,v.x+p[1]*v.scale,v.y+p[2]*v.scale,v.x+q[1]*v.scale,v.y+q[2]*v.scale,1,1,.85,.55,.24)
            end
        end
    end
    self:clearStencilRect()
    if missing then self:drawText("Artwork loading...",12,self.height-24,.48,.82,.47,1,UIFont.Small) end
end
return Panel
