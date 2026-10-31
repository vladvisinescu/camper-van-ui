local Definitions = require "CamperVanUI/Definitions"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"
local Access = require "CamperVanUI/Access"
local Cargo = require "CamperVanUI/Cargo"
local Fluids = require "CamperVanUI/Fluids"
local Power = require "CamperVanUI/Power"
local Rain = require "CamperVanUI/Rain"
local Rear = require "CamperVanUI/Rear"
local Snapshot = {}

function Snapshot.sleepingInBed(player, vehicle, profile)
    if profile.recoveryOnly then return false end
    if player:getVehicle() ~= vehicle or not player.isAsleep or not player:isAsleep() then return false end
    if profile.nativeBeds then
        local occupied = vehicle:getPartForSeatContainer(vehicle:getSeat(player))
        for _,id in ipairs(profile.nativeBeds) do
            local part = vehicle:getPartById(id)
            local item = part and part:getInventoryItem()
            if occupied == part and item and item:getCondition() > 0 then return true end
        end
        return false
    end
    local item = Equipment.installed(vehicle, "bed")
    return item ~= nil and item:getCondition() > 0 and Rear.occupiedBy(player) == true
end

function Snapshot.profile(vehicle)
    local script = vehicle and vehicle:getScript()
    return script and Definitions.profile(vehicle) or nil
end

function Snapshot.accessible(player, vehicle)
    return player and vehicle and not player:isDead() and
        (player:getVehicle() == vehicle or (not player:getVehicle() and Access.near(player, vehicle)))
end

function Snapshot.read(player, vehicle, readOnly)
    if not Snapshot.accessible(player, vehicle) then
        return nil
    end
    local profile = Snapshot.profile(vehicle)
    if not profile then return nil end

    local result = {
        name = profile.name,
        recoveryOnly = profile.recoveryOnly == true,
        moving = math.abs(vehicle:getCurrentSpeedKmHour()) > 0.1,
        inside = player:getVehicle() == vehicle,
        equipment = {},
        sleepingInBed = Snapshot.sleepingInBed(player, vehicle, profile),
        reserved = Equipment.reserved(vehicle),
    }
    -- Match the vanilla mechanics screen: average all non-hidden parts.
    local total, count = 0, 0
    for index = 0, vehicle:getPartCount() - 1 do
        local vehiclePart = vehicle:getPartByIndex(index)
        if vehiclePart:getCategory() ~= "nodisplay" then
            total = total + vehiclePart:getCondition()
            count = count + 1
        end
    end
    result.generalCondition = count > 0 and total / count or nil
    -- Client presentation applies server-published capacity/temperature only.
    if not readOnly and isClient() then Service.reconcile(vehicle); Service.temperature(vehicle) end
    for _, key in ipairs(Equipment.order) do
        local equipmentPart = Equipment.part(vehicle, key)
        local item = equipmentPart and equipmentPart:getInventoryItem()
        result.equipment[key] = {
            installed = Equipment.installed(vehicle, key) ~= nil,
            unconfigured = item ~= nil and Equipment.installed(vehicle, key) == nil,
            condition = item and item:getCondition() or 0,
            conditionPercent = item and item:getConditionMax() > 0 and
                100 * item:getCondition() / item:getConditionMax() or nil,
            active = equipmentPart and equipmentPart:getModData().active or false,
            remaining = equipmentPart and equipmentPart:getModData().remaining or 0,
        }
        if (key == "battery" or key == "battery2") and result.equipment[key].installed then
            result.equipment[key].charge = math.max(0, math.min(1, item:getCurrentUsesFloat()))
        end
        if key == "generator" then result.reserveFuel = item and (tonumber(item:getModData().fuel) or 0) or 0 end
    end
    if result.equipment.solar.installed then
        result.equipment.solar.status, result.equipment.solar.reason = Power.solarStatus(vehicle)
    end
    result.equipment.rain.status, result.equipment.rain.reason = Rain.status(vehicle)
    result.rainEnabled = Rain.enabled(vehicle)
    if profile.recoveryOnly then
        for _, key in ipairs({"rain", "solar"}) do
            result.equipment[key].status = "Recovery only"
            result.equipment[key].reason = "Facilities are disabled on this exterior-only vehicle."
        end
    end
    local tank = vehicle:getPartById("GasTank")
    result.tankFuel = tank and tank:getInventoryItem() and tank:getContainerContentAmount() or 0
    result.nativeBeds = profile.nativeBeds
    result.charge = Power.charge(vehicle)
    result.source = profile.recoveryOnly and "Facilities disabled" or Power.generator(vehicle) and "Generator" or result.charge > 0 and "Camper batteries" or "No power"
    result.storage = {}
    for _, cargo in ipairs(Cargo.parts(vehicle)) do
        if cargo:getItemContainer() then
            result.storage[#result.storage + 1] = {id = cargo:getId(), used = cargo:getItemContainer():getCapacityWeight(), capacity = cargo:getItemContainer():getEffectiveCapacity(player)}
        end
    end
    local water = Fluids.container(vehicle)
    result.water = water and {amount = water:getAmount(), capacity = water:getCapacity(), clean = Fluids.clean(water)}
    local part = vehicle:getPartById(profile.cargoPart)
    local container = part and part:getItemContainer()
    if container then
        -- Match the inventory window, including the player's capacity traits.
        -- Reservation/accounting continues to use the underlying part capacity.
        result.used = container:getCapacityWeight()
        result.capacity = container:getEffectiveCapacity(player)
        result.condition = part:getCondition()
    end
    return result
end

return Snapshot
