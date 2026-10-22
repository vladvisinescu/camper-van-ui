require "TimedActions/ISBaseTimedAction"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"
ISCamperEquipment = ISBaseTimedAction:derive("ISCamperEquipment")

function ISCamperEquipment:isValid()
    return Service.reason(self.character, self.vehicle, self.key, self.operation, self.item) == nil
end
function ISCamperEquipment:waitToStart()
    if self.character:getVehicle() then return false end
    self.character:faceThisObject(self.vehicle)
    return self.character:shouldBeTurning()
end
function ISCamperEquipment:start()
    if self.operation == "wash" then self:setActionAnim("WashFace")
    elseif self.operation == "fill" or self.operation == "draw" or self.operation == "refuel" then self:setActionAnim("MixFluids")
    elseif not self.character:getVehicle() then self:setActionAnim("VehicleWorkOnMid") end
end
function ISCamperEquipment:update()
    if not self.character:getVehicle() then self.character:faceThisObject(self.vehicle) end
end
function ISCamperEquipment:perform()
    ISBaseTimedAction.perform(self)
end
function ISCamperEquipment:complete()
    -- B42 invokes complete on the authoritative side. Revalidate everything,
    -- including cargo, possession, position and competing installs, at completion.
    return Service.apply(self.character, self.vehicle, self.key, self.operation, self.item)
end
function ISCamperEquipment:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    if self.operation == "wash" then return 600 end
    return (self.operation == "start" or self.operation == "stop"
        or self.operation == "enable" or self.operation == "disable") and 30 or 150
end
function ISCamperEquipment:new(character, vehicle, key, operation, item)
    local o = ISBaseTimedAction.new(self, character)
    o.vehicle, o.key, o.operation, o.item = vehicle, key, operation, item
    o.maxTime = o:getDuration()
    o.stopOnWalk, o.stopOnRun = true, true
    o.jobType = operation .. " " .. Equipment.modules[key].name
    return o
end
