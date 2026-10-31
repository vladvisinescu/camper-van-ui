local Equipment = require "CamperVanUI/Equipment"
local Rain = require "CamperVanUI/Rain"
local Updates = {}
local hooked = false

function Updates.needed(vehicle)
    if isClient() then return false end
    local profile = require("CamperVanUI/Definitions").profile(vehicle)
    if profile and profile.recoveryOnly then return false end
    -- Most engine callbacks belong to vehicles without camper mounts.
    local generator = Equipment.part(vehicle, "generator")
    if not generator then return false end
    local microwave = Equipment.part(vehicle, "microwave")
    if generator:getModData().active or (microwave and microwave:getModData().active) then return true end
    local solar = Equipment.installed(vehicle, "solar")
    return Rain.enabled(vehicle) or (solar ~= nil and solar:getCondition() > 0)
end

function Updates.wake(vehicle)
    if not Updates.needed(vehicle) then return end
    if not vehicle:needPartsUpdate() then
        -- The native clock may be hours old after vanilla parked the engine.
        -- Wake from now, without charging for an interval we never simulated.
        local generator = Equipment.part(vehicle, "generator")
        generator:setLastUpdated(getGameTime():getWorldAgeHours())
        generator:getModData().pendingMinutes = 0
        Rain.reset(vehicle)
    end
    vehicle:setNeedPartsUpdate(true)
end

function Updates.installEngineHook()
    if hooked then return end
    hooked = true
    local previous = Vehicles.Update.Engine
    Vehicles.Update.Engine = function(vehicle, part, minutes)
        local result = previous(vehicle, part, minutes)
        -- Vanilla sleeps part updates when its engine is cold and driverless.
        -- Preserve that behavior unless this vehicle still has camper work.
        if Updates.needed(vehicle) then vehicle:setNeedPartsUpdate(true) end
        return result
    end
end

return Updates
