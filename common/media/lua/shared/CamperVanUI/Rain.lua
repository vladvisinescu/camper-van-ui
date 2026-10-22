local Equipment = require "CamperVanUI/Equipment"
local Fluids = require "CamperVanUI/Fluids"
local Rain = {}
-- Provisional balance: litres per game hour at full rain intensity.
Rain.litresPerHour = 10

function Rain.enabled(vehicle)
    local part = Equipment.part(vehicle, "rain")
    local data = part and part:getModData().CamperVanUIRain
    return data ~= nil and data.version == 1 and data.enabled == true
end

function Rain.reset(vehicle)
    local part = Equipment.part(vehicle, "rain")
    local data = part and part:getModData().CamperVanUIRain
    if data then
        data.previousRate = nil
        data.pendingMinutes = 0
        data.pendingLitres = 0
    end
end

function Rain.init(vehicle)
    if isClient() then return end
    local part = Equipment.part(vehicle, "rain")
    if not part then return end
    local md = part:getModData()
    if not md.CamperVanUIRain then
        -- Preserve the old opt-in once, without replacing any inventory item.
        md.CamperVanUIRain = {version = 1,
            enabled = Equipment.installed(vehicle, "rain") ~= nil and md.deployed == true}
    end
    md.deployed = nil
    Rain.reset(vehicle)
    vehicle:transmitPartModData(part)
end

function Rain.setEnabled(vehicle, enabled)
    local part = Equipment.part(vehicle, "rain")
    part:getModData().CamperVanUIRain = {version = 1, enabled = enabled == true}
    part:getModData().deployed = nil
    Rain.reset(vehicle)
end

function Rain.reason(vehicle, operation)
    local collector = Equipment.installed(vehicle, "rain")
    if not collector then return "Install a rain collection kit first." end
    -- Disabling is always possible with an installed kit, even if damaged.
    if operation == "disable" then return end
    if collector:getCondition() <= 0 then return "Repair the rain collection kit first." end
    local tank = Equipment.installed(vehicle, "water")
    if not tank or not tank:getFluidContainer() then return "Install a usable water tank first." end
    if tank:getCondition() <= 0 then return "Repair the water tank first." end
end

function Rain.status(vehicle)
    local collector = Equipment.installed(vehicle, "rain")
    if not collector then return "Not installed", "Install a rain collection kit.", 0 end
    if collector:getCondition() <= 0 then return "Damaged", "Repair the rain collection kit.", 0 end
    if not Rain.enabled(vehicle) then return "Disabled", "Enable rain collection from inside the camper.", 0 end
    if not vehicle:isStopped() then return "Paused: moving", "Collection resumes after parking outdoors.", 0 end
    local tank = Equipment.installed(vehicle, "water")
    local container = tank and tank:getFluidContainer()
    if not container then return "Blocked: no tank", "Install a usable water tank.", 0 end
    if tank:getCondition() <= 0 then return "Blocked: tank damaged", "Repair the water tank.", 0 end
    local square = vehicle:getSquare()
    if not square then return "Paused: unavailable", "Waiting for a loaded vehicle square.", 0 end
    if not square:isOutside() then return "Blocked: indoors", "Park outdoors to collect rain.", 0 end
    if container:getAmount() >= container:getCapacity() then return "Tank full", "Make room in the tank to collect more rain.", 0 end
    local intensity = math.max(0, math.min(1, RainManager.getRainIntensity()))
    if intensity <= 0 then return "Waiting for rain", "Collection is enabled; waiting for rainfall.", 0 end
    local rate = intensity * Rain.litresPerHour
    return "Collecting", string.format("Collecting tainted rainwater at %.1f L/hour.", rate), rate
end

function Rain.update(vehicle, elapsedMinutes)
    if isClient() then return end
    local part = Equipment.part(vehicle, "rain")
    local data = part and part:getModData().CamperVanUIRain
    if not data or data.version ~= 1 or not data.enabled then return end
    -- Never use saved elapsed time or bridge a simulation gap. The first sample
    -- after init, enabling or interruption only establishes current conditions.
    if elapsedMinutes < 0 or elapsedMinutes > 5 then Rain.reset(vehicle); return end
    local _, _, rate = Rain.status(vehicle)
    local previousRate = data.previousRate
    data.previousRate = rate
    if not previousRate or previousRate <= 0 or rate <= 0 then
        data.pendingMinutes, data.pendingLitres = 0, 0
        return
    end
    data.pendingMinutes = (data.pendingMinutes or 0) + elapsedMinutes
    data.pendingLitres = (data.pendingLitres or 0) + math.min(previousRate, rate) * elapsedMinutes / 60
    if data.pendingMinutes < 0.1 then return end
    local tank = Fluids.container(vehicle)
    local amount = math.min(tank:getCapacity() - tank:getAmount(), data.pendingLitres)
    data.pendingMinutes, data.pendingLitres = 0, 0
    if amount > 0 then
        tank:addFluid(Fluid.TaintedWater, amount)
        Fluids.sync(vehicle)
    end
end

return Rain
