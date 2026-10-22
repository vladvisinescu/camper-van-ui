local Equipment = require "CamperVanUI/Equipment"
local Power = {}
Power.batteries = {"battery", "battery2"}
Power.cookingChargePerHour = 0.30
Power.generatorChargePerHour = 0.25
Power.solarChargePerHour = 0.10
function Power.charge(vehicle)
    local total = 0
    for _, key in ipairs(Power.batteries) do
        local item = Equipment.installed(vehicle, key)
        if item and item:getCondition() > 0 then total = total + math.max(0, item:getCurrentUsesFloat()) end
    end
    return total
end
function Power.generator(vehicle)
    local part = Equipment.part(vehicle, "generator")
    local item = Equipment.installed(vehicle, "generator")
    return item and item:getCondition() > 0 and part:getModData().active
end
function Power.available(vehicle)
    return Power.generator(vehicle) or Power.charge(vehicle) > 0
end
function Power.adjust(vehicle, delta)
    local remaining = math.abs(delta)
    for _, key in ipairs(Power.batteries) do
        local part = Equipment.part(vehicle, key)
        local item = Equipment.installed(vehicle, key)
        if item and item:getCondition() > 0 then
            local charge = math.max(0, math.min(1, item:getCurrentUsesFloat()))
            local change = math.min(remaining, delta > 0 and (1 - charge) or charge)
            if change > 0 then
                item:setUsedDelta(charge + (delta > 0 and change or -change))
                vehicle:transmitPartItem(part)
                remaining = remaining - change
            end
        end
    end
    return math.abs(delta) - remaining
end
function Power.room(vehicle)
    local room = 0
    for _, key in ipairs(Power.batteries) do
        local item = Equipment.installed(vehicle, key)
        if item and item:getCondition() > 0 then room = room + math.max(0, 1 - item:getCurrentUsesFloat()) end
    end
    return room
end
function Power.solarStatus(vehicle)
    local item = Equipment.installed(vehicle, "solar")
    if not item then return "Not installed" end
    if item:getCondition() <= 0 then return "Damaged", "Repair the panel." end
    if not vehicle:isStopped() then return "Blocked", "Park the vehicle." end
    if Power.room(vehicle) <= 0 then
        return "Idle", Power.charge(vehicle) > 0 and "Camper batteries are full." or "Install a usable camper battery."
    end
    local square = vehicle:getSquare()
    if not square or not square:isOutside() then return "Blocked", "Park outdoors." end
    if getClimateManager():getDayLightStrength() <= 0 then return "Idle", "Waiting for daylight." end
    return "Charging", "Charging camper batteries from daylight."
end
return Power
