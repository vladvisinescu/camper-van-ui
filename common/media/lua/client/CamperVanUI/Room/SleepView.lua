local RoomPanel = require "CamperVanUI/Room/Panel"
local Snapshot = require "CamperVanUI/VehicleSnapshot"
local SleepView = RoomPanel:derive("CamperVanUISleepView")
SleepView.instances = {}

function SleepView:finish(restore)
    if self.finished then return end
    self.finished = true
    self:setVisible(false)
    self:removeFromUIManager()
    if SleepView.instances[self.playerNum] == self then SleepView.instances[self.playerNum] = nil end
    if restore and self.onReturn then self.onReturn() end
end

function SleepView:update()
    -- Object identity prevents a previous world's view from following a new player.
    if self.player ~= getSpecificPlayer(self.playerNum) or self.player:isDead()
        or self.player:getVehicle() ~= self.vehicle then self:finish(false); return end
    if self.player:isAsleep() then
        local profile = Snapshot.profile(self.vehicle)
        if not profile or not Snapshot.sleepingInBed(self.player,self.vehicle,profile) then
            self:finish(false); return
        end
        if not self.showing then
            self.showing = true
            -- Leave the native sleep clock and its controls unobstructed.
            self:setX(getPlayerScreenLeft(self.playerNum) + 16)
            self:setY(getPlayerScreenTop(self.playerNum) + 48)
            local width = math.min(520, getPlayerScreenWidth(self.playerNum) * .41)
            self:setWidth(width)
            self:setHeight(math.min(460, getPlayerScreenHeight(self.playerNum) - 96))
        end
        if not self.nextSample or getTimestampMs() >= self.nextSample then
            local snapshot = Snapshot.read(self.player,self.vehicle,true)
            if not snapshot then self:finish(false); return end
            self:setSnapshot(snapshot)
            self.nextSample = getTimestampMs() + 1000
        end
    elseif self.showing or not getPlayerData(self.playerNum).vehicleSleepModal then
        -- Vanilla removes its modal after either YES or NO; YES sets asleep
        -- synchronously. Observe it without wrapping or replacing its callback.
        self:finish(true)
    end
end

function SleepView:prerender()
    if self.showing then RoomPanel.prerender(self) end
end

-- The native sleep clock keeps input ownership. This view is display-only.
function SleepView:onMouseDown() return false end
function SleepView:onMouseUp() return false end
function SleepView:onMouseMove() return false end
function SleepView:onMouseWheel() return false end
function SleepView:onMouseDownOutside() return false end
function SleepView:onMouseUpOutside() return false end
function SleepView:onMouseMoveOutside() return false end

function SleepView.watch(player,vehicle,onReturn)
    local number = player:getPlayerNum()
    if SleepView.instances[number] then SleepView.instances[number]:finish(false) end
    local view = SleepView:new(0,0,1,1)
    view.player,view.vehicle,view.playerNum = player,vehicle,number
    view.onReturn,view.selectedKey = onReturn,"bed"
    view.heading = "SLEEPING IN YOUR CAMPER"
    view.instruction = "Native sleep controls remain active"
    view:initialise()
    view:addToUIManager()
    view:setRenderThisPlayerOnly(number)
    view.javaObject:setConsumeMouseEvents(false)
    view.javaObject:setIgnoreLossControl(true)
    SleepView.instances[number] = view
    return view
end

return SleepView
