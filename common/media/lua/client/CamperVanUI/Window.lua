require "ISUI/ISPanelJoypad"
require "ISUI/ISButton"
local Content=require "CamperVanUI/Content"
local Snapshot=require "CamperVanUI/VehicleSnapshot"
local Actions=require "CamperVanUI/Actions"
local RoomPanel=require "CamperVanUI/Room/Panel"
local SleepView=require "CamperVanUI/Room/SleepView"
local Inspector=require "CamperVanUI/UI/Inspector"
local Theme=require "CamperVanUI/UI/Theme"
local Window=ISPanelJoypad:derive("CamperVanUIWindow")
Window.instances={}
function Window:new(player,vehicle)
    local n=player:getPlayerNum()
    local w=math.min(1000,getPlayerScreenWidth(n)-32)
    local h=math.min(700,getPlayerScreenHeight(n)-32)
    local o=ISPanelJoypad.new(self,getPlayerScreenLeft(n)+(getPlayerScreenWidth(n)-w)/2,
        getPlayerScreenTop(n)+(getPlayerScreenHeight(n)-h)/2,w,h)
    o.player,o.vehicle,o.playerNum=player,vehicle,n
    o.view,o.moveWithMouse="overview",true
    o.backgroundColor={r=.18,g=.20,b=.12,a=.98}
    return o
end
local function button(self,x,y,w,h,label,callback)
    local b=ISButton:new(x,y,w,h,label,self,callback)
    b:initialise();Theme.button(b);self:addChild(b);return b
end
function Window:createChildren()
    ISPanelJoypad.createChildren(self)
    local sidebar=self.width>=850 and 300 or self.width-48
    local bx=self.width-sidebar-24
    self.body=Content:new(bx,126,sidebar,self.height-220)
    if self.width>=850 then
        self.roomPanel=RoomPanel:new(24,96,bx-40,self.height-144)
        self.roomPanel:initialise();self.roomPanel.onSelect=function(key) self:onRoom(key) end
        self:addChild(self.roomPanel)
    end
    self.body:initialise();self:addChild(self.body)
    self.body.onTile=function(i) self:onTile(i) end
    self.backButton=button(self,bx,88,110,28,"< OVERVIEW",Window.overview)
    self.closeButton=button(self,self.width-54,25,28,28,"X",Window.close)
    self.equipmentButton=button(self,bx,self.height-66,sidebar,30,"EQUIPMENT & MAINTENANCE",Window.equipment)
    self.actionButtons={}
    for i=1,6 do self.actionButtons[i]=button(self,bx,0,sidebar,30,"",Window.onAction) end
    self.focusArea=self.roomPanel and "room" or "rows"
    self.selectedAction=1
    self:refresh();self:setWantKeyEvents(true)
end
function Window:refresh()
    local s=Snapshot.read(self.player,self.vehicle)
    if not s then self:close();return end
    self.snapshot=s
    self.model=Inspector.build(s,self.player,self.vehicle,self.view)
    self.vehicleName=s.name
    local used,capacity=0,0
    for _,c in ipairs(s.storage or {{used=s.used,capacity=s.capacity}}) do
        if c.used and c.capacity then used=used+c.used;capacity=capacity+c.capacity end
    end
    self.storageText=capacity>0 and string.format("Cargo %.1f / %.0f",used,capacity) or "Cargo unavailable"
    self.backButton:setVisible(self.view~="overview")
    self.tileRows=self.model.rows
    if self.focusedTile and self.focusedTile>#self.tileRows then self.focusedTile=nil end
    self.actionCount=#self.model.actions
    self.selectedAction=math.min(self.selectedAction or 1,math.max(1,self.actionCount))
    local top=self.equipmentButton.y-10-self.actionCount*36
    for i,b in ipairs(self.actionButtons) do
        local a=self.model.actions[i]
        b:setVisible(a~=nil)
        b.operation,b.key=a and a.operation,a and a.key
        if a then
            b:setY(top+(i-1)*36);b:setTitle(Theme.fit(a.label,b.width-20))
            b:setEnable(a.reason==nil);b.tooltip=a.tooltip
            Theme.button(b,self.view=="overview" and a.operation=="sleep")
        end
    end
    self.body:setHeight(math.max(60,top-self.body.y-10))
    self.body:setRows(self.model.rows,1)
    self.body.selectedTile=self.focusedTile
    if self.roomPanel then self.roomPanel:setSnapshot(s) end
    self.nextRefresh=getTimestampMs()+1000
end
function Window:inspect(view)
    self.view=view or "overview"
    self.focusedTile=nil;self.selectedAction=1
    self.body:resetScroll()
    if self.roomPanel then
        self.roomPanel.selectedKey=(self.view=="bed" or self.view=="microwave" or self.view=="generator" or self.view=="rain") and self.view or nil
    end
    self:refresh()
end
function Window:overview() self:inspect("overview");self.focusArea=self.roomPanel and "room" or "rows" end
function Window:equipment() self:inspect("equipment");self.focusArea="rows" end
function Window:onRoom(key)
    -- Inspection never installs/uses equipment, including an outside click.
    self:inspect(key);self.focusArea=self.actionCount>0 and "actions" or "rows"
end
function Window:onTile(index)
    local row=self.tileRows and self.tileRows[index]
    if row and row.target then self:inspect(row.target);self.focusArea=self.actionCount>0 and "actions" or "rows" end
end
function Window:update()
    ISPanelJoypad.update(self)
    if not Snapshot.accessible(self.player,self.vehicle) then self:close()
    elseif not self.nextRefresh or getTimestampMs()>=self.nextRefresh then self:refresh() end
end
function Window:prerender()
    Theme.frame(self)
    self:drawRect(self.body.x-10,84,self.body.width+20,self.height-116,1,.025,.055,.035)
    self:drawRectBorder(self.body.x-10,84,self.body.width+20,self.height-116,1,.27,.36,.2)
    self:drawText("CAMPER VAN UI",24,22,.48,.82,.47,1,Theme.font)
    self:drawText(Theme.fit(self.vehicleName or "",self.width*.54),24,52,.27,.48,.28,1,Theme.font)
    self:drawTextRight(self.snapshot and (self.snapshot.moving and "MOVING" or "PARKED").." // "..
        (self.snapshot.inside and "INSIDE" or "OUTSIDE") or "",self.width-70,24,.27,.48,.28,1,Theme.font)
    self:drawTextRight(self.storageText or "",self.width-24,52,.48,.82,.47,1,Theme.font)
    if self.view=="overview" then
        self:drawText(self.model and self.model.title or "YOUR CAMPER",self.body.x,92,.48,.82,.47,1,Theme.font)
    end
    local hint="Tab: focus  E: equipment  Enter/A: inspect/use  Esc/B: back"
    self:drawText(Theme.fit(hint,self.width-48),24,self.height-28,.27,.48,.28,1,Theme.font)
    if self.focusArea=="actions" and self.actionCount>0 then
        local b=self.actionButtons[self.selectedAction]
        self:drawRectBorder(b.x-2,b.y-2,b.width+4,b.height+4,1,.85,.55,.24)
    end
end
function Window:onAction(b)
    if not b or not b.operation or not b.enable then return end
    if b.operation=="sleep" then
        local view=self.view
        self:close()
        if Actions.sleep(self.player,self.vehicle) then
            SleepView.watch(self.player,self.vehicle,function()
                if not Window.instances[self.playerNum] and Snapshot.accessible(self.player,self.vehicle) then
                    Window.toggle(self.player,self.vehicle)
                    if Window.instances[self.playerNum] then Window.instances[self.playerNum]:inspect(view) end
                end
            end)
        end
    elseif b.operation=="inventory" then self:close();Actions.inventory(self.player,self.vehicle)
    else Actions.run(self.player,self.vehicle,b.key,b.operation);self:refresh() end
end
function Window:back()
    if self.view~="overview" then self:overview() else self:close() end
end
function Window:cycleTile(delta)
    if self.focusArea=="room" and self.roomPanel then
        local nodes=self.roomPanel.scene.nodes
        self.focusedRoom=((self.focusedRoom or (delta>0 and 0 or #nodes+1))-1+delta)%#nodes+1
        self.roomPanel.selectedKey=nodes[self.focusedRoom].key
    elseif self.focusArea=="actions" then
        if self.actionCount>0 then self.selectedAction=((self.selectedAction-1+delta)%self.actionCount)+1 end
    else
        if self.focusedTile and self.body:scrollTile(delta) then return end
        local count=#self.tileRows
        if count>0 then
            self.focusedTile=((self.focusedTile or (delta>0 and 0 or count+1))-1+delta)%count+1
            self.body:selectTile(self.focusedTile,delta<0)
        end
    end
end
function Window:activateSelection()
    if self.focusArea=="room" and self.roomPanel then
        local n=self.roomPanel.scene.nodes[self.focusedRoom or 1]
        if n then self:onRoom(n.key) end
    elseif self.focusArea=="rows" then self:onTile(self.focusedTile or 1)
    elseif self.focusArea=="actions" then self:onAction(self.actionButtons[self.selectedAction]) end
end
function Window:cycleAction()
    if self.focusArea=="room" then self.focusArea="rows"
    elseif self.focusArea=="rows" and self.actionCount>0 then self.focusArea="actions"
    else self.focusArea=self.roomPanel and "room" or "rows" end
end
function Window:scroll(delta)
    self.body.smoothScrollY,self.body.smoothScrollTargetY=nil,nil
    local minimum=math.min(0,self.body.height-self.body:getScrollHeight())
    self.body:setYScroll(math.max(minimum,math.min(0,self.body:getYScroll()+delta)))
end
function Window:isKeyConsumed(k)
    return k==Keyboard.KEY_ESCAPE or k==Keyboard.KEY_LEFT or k==Keyboard.KEY_RIGHT or k==Keyboard.KEY_UP
        or k==Keyboard.KEY_DOWN or k==Keyboard.KEY_TAB or k==Keyboard.KEY_RETURN or k==Keyboard.KEY_E
end
function Window:onKeyRelease(k)
    if k==Keyboard.KEY_ESCAPE then self:back()
    elseif k==Keyboard.KEY_LEFT then self.focusArea=self.roomPanel and "room" or "rows"
    elseif k==Keyboard.KEY_RIGHT then self.focusArea="rows"
    elseif k==Keyboard.KEY_UP then self:cycleTile(-1)
    elseif k==Keyboard.KEY_DOWN then self:cycleTile(1)
    elseif k==Keyboard.KEY_TAB then self:cycleAction()
    elseif k==Keyboard.KEY_RETURN then self:activateSelection()
    elseif k==Keyboard.KEY_E then self:equipment() end
end
function Window:onJoypadDown(b)
    if b==Joypad.BButton then self:back()
    elseif b==Joypad.AButton then self:activateSelection()
    elseif b==Joypad.XButton then self:equipment()
    elseif b==Joypad.LBumper then self:overview()
    elseif b==Joypad.RBumper then self:cycleAction() end
end
function Window:onJoypadDirLeft() self.focusArea=self.roomPanel and "room" or "rows" end
function Window:onJoypadDirRight() self.focusArea="rows" end
function Window:onJoypadDirUp() self:cycleTile(-1) end
function Window:onJoypadDirDown() self:cycleTile(1) end
function Window:close()
    self:setVisible(false);self:removeFromUIManager()
    if self.joyfocus then setJoypadFocus(self.playerNum,nil) end
    if Window.instances[self.playerNum]==self then Window.instances[self.playerNum]=nil end
end
function Window.toggle(player,target)
    local n=player:getPlayerNum()
    if SleepView.instances[n] then return end
    if Window.instances[n] then Window.instances[n]:close();return end
    local vehicle=target or player:getVehicle()
    if not Snapshot.profile(vehicle) then return end
    local w=Window:new(player,vehicle);w:initialise();w:addToUIManager();Window.instances[n]=w
    if JoypadState.players[n+1] then setJoypadFocus(n,w) end
end
return Window
