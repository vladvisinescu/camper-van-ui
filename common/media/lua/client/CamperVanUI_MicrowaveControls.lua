require "ISUI/LootWindow/ISLootWindowContainerControls"
require "ISUI/LootWindow/ISLootWindowObjectControlHandler"
require "ISUI/ISToolTip"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"
local Actions = require "CamperVanUI/Actions"

ISLootWindowObjectControlHandler_CamperMicrowave =
    ISLootWindowObjectControlHandler:derive("ISLootWindowObjectControlHandler_CamperMicrowave")
local Handler = ISLootWindowObjectControlHandler_CamperMicrowave

function Handler:getMicrowave()
    local vehicle = self.container and self.container:getVehicle()
    local part = vehicle and Equipment.part(vehicle, "microwave")
    if part and part:getInventoryItem() and part:getItemContainer() == self.container
        and Service.microwaveAccessible(self.playerObj, vehicle) then
        return vehicle, part
    end
end

function Handler:shouldBeVisible()
    return self:getMicrowave() ~= nil
end

function Handler:getState()
    local vehicle, part = self:getMicrowave()
    if not part then return nil end
    local operation = part:getModData().active and "stop" or "start"
    local title = getText(operation == "stop" and "ContextMenu_Turn_Off" or "ContextMenu_Turn_On")
    return vehicle, operation, title, Service.reason(self.playerObj, vehicle, "microwave", operation)
end

function Handler:getControl()
    local _, _, title, reason = self:getState()
    local control = self:getButtonControl(title or getText("ContextMenu_Turn_On"))
    control:setEnable(title ~= nil and reason == nil)
    control.tooltip = reason
    return control
end

function Handler:handleJoypadContextMenu(context)
    local _, _, title, reason = self:getState()
    if not title then return end
    local option = self:addJoypadContextMenuOption(context, title)
    option.notAvailable = reason ~= nil
    if reason then
        option.toolTip = ISToolTip:new()
        option.toolTip:initialise()
        option.toolTip.description = reason
    end
end

function Handler:perform()
    -- Resolve the selected container again: never act on a stale button target.
    local vehicle, operation = self:getState()
    if vehicle then Actions.run(self.playerObj, vehicle, "microwave", operation) end
end

function Handler:new()
    local o = ISLootWindowObjectControlHandler.new(self)
    o.altColor = true
    return o
end

-- Native B42 and CleanUI both use this additive handler registry.
ISLootWindowContainerControls.AddHandler(Handler, true)
