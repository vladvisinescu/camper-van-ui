-- Offline ISUI/NeatUI boundary. Executes real camper layout/controllers, not the game renderer.
local H={width=1280,height=800,commands={},requests={},clock=1000}
package.path='common/media/lua/shared/?.lua;common/media/lua/client/?.lua;'..package.path
local P={}
function P:derive() local c={};c.__index=c;return setmetatable(c,{__index=self}) end
function P:new(x,y,w,h) return setmetatable({x=x,y=y,width=w,height=h,children={},visible=true},{__index=self}) end
function P:initialise()
    if not self.created then self.created=true;self:createChildren() end
end
function P:createChildren() end
function P:addChild(c) self.children[#self.children+1]=c;c.parent=self end
function P:addToUIManager()
    self:initialise();self.visible=true
    self.javaObject={setConsumeMouseEvents=function(_,v) self.consume=v end,setIgnoreLossControl=function(_,v) self.ignore=v end}
end
function P:removeFromUIManager() self.removed=true end
function P:setVisible(v) self.visible=v end
function P:setX(v) self.x=v end
function P:setY(v) self.y=v end
function P:setWidth(v) self.width=v end
function P:setHeight(v) self.height=v end
function P:setWantKeyEvents() end
function P:setRenderThisPlayerOnly(v) self.renderPlayer=v end
function P:update() end
function P:getAbsoluteX() return self.x+(self.parent and self.parent:getAbsoluteX() or 0) end
function P:getAbsoluteY() return self.y+(self.parent and self.parent:getAbsoluteY() or 0) end
function P:getMouseX() return self.mouseX or 0 end
function P:getMouseY() return self.mouseY or 0 end
local function record(self,op,data)
    data.op=op;data.ox=self:getAbsoluteX();data.oy=self:getAbsoluteY();data.clip=H.clip
    H.commands[#H.commands+1]=data
end
function P:drawRect(x,y,w,h,a,r,g,b) record(self,'rect',{x=x,y=y,w=w,h=h,a=a,r=r,g=g,b=b}) end
function P:drawRectBorder(x,y,w,h,a,r,g,b) record(self,'border',{x=x,y=y,w=w,h=h,a=a,r=r,g=g,b=b}) end
function P:drawLine(texture,x,y,x2,y2,thickness,a,r,g,b)
    assert(texture==nil and thickness==1)
    record(self,'line',{x=x,y=y,x2=x2,y2=y2,a=a,r=r,g=g,b=b})
end
function P:drawText(text,x,y,r,g,b,a) record(self,'text',{text=tostring(text),x=x,y=y,a=a,r=r,g=g,b=b}) end
function P:drawTextRight(text,x,y,r,g,b,a) self:drawText(text,x-#tostring(text)*7,y,r,g,b,a) end
function P:drawTextureScaled(path,x,y,w,h,a,r,g,b) record(self,'image',{path=path,x=x,y=y,w=w,h=h,a=a,r=r,g=g,b=b}) end
function P:drawTextureAllPoint(path,x,y,x2,y2,x3,y3,x4,y4,r,g,b,a)
    local ox,oy=self:getAbsoluteX(),self:getAbsoluteY()
    record(self,'quad',{path=path,x=x-ox,y=y-oy,x2=x2-ox,y2=y2-oy,
        x3=x3-ox,y3=y3-oy,x4=x4-ox,y4=y4-oy,a=a,r=r,g=g,b=b})
end
local function intersect(a,b)
    if not a then return b end
    local l,t=math.max(a[1],b[1]),math.max(a[2],b[2])
    return {l,t,math.max(l,math.min(a[3],b[3])),math.max(t,math.min(a[4],b[4]))}
end
function P:setStencilRect(x,y,w,h)
    self.oldClip=H.clip
    H.clip=intersect(H.clip,{self:getAbsoluteX()+x,self:getAbsoluteY()+y,self:getAbsoluteX()+x+w,self:getAbsoluteY()+y+h})
end
function P:clearStencilRect() H.clip=self.oldClip end
ISPanel=P;ISPanelJoypad=P
ISButton=P:derive()
function ISButton:new(x,y,w,h,title,target,callback)
    local o=P.new(self,x,y,w,h);o.title,o.target,o.callback=title,target,callback;o.enable=true;o.isButton=true;return o
end
function ISButton:setTitle(t) self.title=t end
function ISButton:setEnable(v) self.enable=v end
function ISButton:prerender()
    local c=self.backgroundColor or {r=.06,g=.12,b=.07}
    self:drawRect(0,0,self.width,self.height,1,c.r,c.g,c.b)
    local b=self.borderColor or {r=.36,g=.5,b=.29}
    self:drawRectBorder(0,0,self.width,self.height,1,b.r,b.g,b.b)
    local t=self.textColor or {r=.48,g=.82,b=.47}
    local brightness=self.enable and 1 or .45
    self:drawText(self.title or '',math.max(5,(self.width-#(self.title or '')*7)/2),7,t.r*brightness,t.g*brightness,t.b*brightness,1)
end
NIScrollView=P:derive()
function NIScrollView:createChildren() end
function NIScrollView:addScrollChild(c) self:addChild(c) end
function NIScrollView:setScrollHeight(v) self.scrollHeight=v end
function NIScrollView:getScrollHeight() return self.scrollHeight or 0 end
function NIScrollView:updateScroll() end
function NIScrollView:resetScroll() self:setYScroll(0) end
function NIScrollView:getYScroll() return self.scroll or 0 end
function NIScrollView:setYScroll(v) self.scroll=v;if self.canvas then self.canvas.y=v end end
for _,name in ipairs({'ISUI/ISPanel','ISUI/ISPanelJoypad','ISUI/ISButton','neatui_framework/scrollview/niscrollbar','neatui_framework/scrollview/niscrollview'}) do package.loaded[name]=true end
UIFont={Small=1,Medium=2,Code=3}
getTextManager=function() return {getFontHeight=function() return 16 end,MeasureStringX=function(_,_,t) return #t*7 end} end
getTexture=function(path) return path end
getPlayerScreenWidth=function() return H.width end
getPlayerScreenHeight=function() return H.height end
getPlayerScreenLeft=function() return 0 end
getPlayerScreenTop=function() return 0 end
getTimestampMs=function() return H.clock end
JoypadState={players={}}
Joypad={AButton=1,BButton=2,XButton=3,LBumper=4,RBumper=5}
Keyboard={KEY_ESCAPE=1,KEY_LEFT=2,KEY_RIGHT=3,KEY_UP=4,KEY_DOWN=5,KEY_TAB=6,KEY_RETURN=7,KEY_E=8}
setJoypadFocus=function(_,w) H.focus=w;if w then w.joyfocus={} end end
H.vehicle={}
H.player={getPlayerNum=function() return 0 end,getVehicle=function() return H.inVehicle and H.vehicle end,isDead=function() return H.dead or false end,isAsleep=function() return H.asleep or false end}
H.inVehicle=true
getSpecificPlayer=function() return H.player end
H.modal=nil
getPlayerData=function() return {vehicleSleepModal=H.modal} end
H.snapshot={name='K20 / Camper fixture',inside=true,moving=false,used=18,capacity=130,generalCondition=97,equipment={},tankFuel=8,reserveFuel=4,source='No power'}
local Equipment=require 'CamperVanUI/Equipment'
for _,k in ipairs(Equipment.order) do H.snapshot.equipment[k]={installed=false,condition=100,conditionPercent=100,active=false} end
H.snapshot.equipment.bed.installed=true
package.loaded['CamperVanUI/VehicleSnapshot']={profile=function(v) return v==H.vehicle and {} end,
    accessible=function() return H.accessible~=false end,read=function() return H.accessible~=false and H.snapshot or nil end,
    sleepingInBed=function() return H.snapshot.sleepingInBed end}
H.item={getDisplayName=function() return 'Fixture item' end}
H.hasItem=true
H.reason=function(_,_,key,op)
    local s=H.snapshot.equipment[key]
    if op=='install' then
        if H.snapshot.inside then return 'Get out and work beside the camper.' end
        if not H.hasItem then return 'Carry a usable '..Equipment.modules[key].name..' in your main inventory.' end
        if s.installed then return 'Already installed.' end
    elseif not s.installed then return 'Not installed.'
    elseif op=='start' and key=='microwave' and H.snapshot.source=='No power' then return 'Start the generator or install a charged camper battery.' end
end
package.loaded['CamperVanUI/Service']={reason=function(...) return H.reason(...) end,microwaveAccessible=function() return H.accessible~=false end}
package.loaded['CamperVanUI/Actions']={item=function() return H.hasItem and H.item end,
    sleepReason=function() return H.sleepReason end,
    sleep=function() H.modal={};return true end,
    inventory=function() H.inventoryOpened=true end,
    run=function(_,_,key,op) H.requests[#H.requests+1]={key=key,operation=op} end}
function H.render(root)
    H.commands={};H.clip={0,0,H.width,H.height}
    local function visit(p)
        if p.visible==false or p.removed then return end
        local old=H.clip
        if p.canvas then H.clip=intersect(H.clip,{p:getAbsoluteX(),p:getAbsoluteY(),p:getAbsoluteX()+p.width,p:getAbsoluteY()+p.height}) end
        if p.prerender then p:prerender() end
        for _,c in ipairs(p.children or {}) do visit(c) end
        H.clip=old
    end
    visit(root);return H.commands
end
function H.json(v)
    local t=type(v)
    if t=='string' then return '"'..v:gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n'):gsub('\r','\\r'):gsub('\t','\\t')..'"' end
    if t=='number' or t=='boolean' then return tostring(v) end
    if t=='nil' then return 'null' end
    local out={}
    if #v>0 then for _,x in ipairs(v) do out[#out+1]=H.json(x) end;return '['..table.concat(out,',')..']' end
    for k,x in pairs(v) do out[#out+1]=H.json(k)..':'..H.json(x) end
    return '{'..table.concat(out,',')..'}'
end
return H
