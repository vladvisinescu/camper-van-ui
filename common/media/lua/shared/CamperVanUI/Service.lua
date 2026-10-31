local Definitions = require "CamperVanUI/Definitions"
local Equipment = require "CamperVanUI/Equipment"
local Cargo = require "CamperVanUI/Cargo"
local Access = require "CamperVanUI/Access"
local Fluids = require "CamperVanUI/Fluids"
local Power = require "CamperVanUI/Power"
local Rain = require "CamperVanUI/Rain"
local Updates = require "CamperVanUI/Updates"
local Service = {}

function Service.microwaveAccessible(player, vehicle)
    if not player or player:isDead() or not vehicle or not vehicle:isStopped() then return false end
    if player:getVehicle() == vehicle then return true end
    return Access.outsideReason(player, vehicle) == nil
end

function Service.publish(vehicle)
    if not isServer() then return end
    local cargo = Service.cargo(vehicle)
    local microwave = Equipment.part(vehicle, "microwave")
    local capacities = {}
    for _, part in ipairs(Cargo.parts(vehicle)) do capacities[part:getId()] = part:getContainerCapacity() end
    sendServerCommand("CamperVanUI", "state", {vehicle = vehicle:getId(), capacities = capacities,
        capacity = cargo and cargo:getContainerCapacity() or 0,
        heating = microwave and microwave:getInventoryItem() ~= nil and microwave:getModData().active == true})
end

function Service.cargo(vehicle, key) return Cargo.part(vehicle, key) end
function Service.baseCapacity(cargo) return Cargo.base(cargo) end
function Service.reconcile(vehicle) Cargo.reconcile(vehicle) end
function Service.removalContainer(player, vehicle, key)
    local mount = Equipment.part(vehicle, key)
    local item = mount and mount:getInventoryItem()
    if not item then return nil end
    if player:getInventory():hasRoomFor(player, item) then return player:getInventory() end
    local cargo = Cargo.part(vehicle, key)
    if cargo and cargo:getItemContainer() then
        local restored = Cargo.base(cargo) - Cargo.reserved(vehicle, cargo) + Equipment.modules[key].cost
        if cargo:getItemContainer():getCapacityWeight() + item:getActualWeight() <= restored then return cargo:getItemContainer() end
    end
end

function Service.reason(player, vehicle, key, operation, item)
    if not player or player:isDead() or not vehicle or not Service.cargo(vehicle) then
        return "Unsupported or unavailable vehicle."
    end
    if not vehicle:isStopped() then return "Park the truck first." end
    local part = Equipment.part(vehicle, key)
    if not part then return "Equipment slots unavailable; restart the game after updating." end
    local installed = part:getInventoryItem()
    local profile = Definitions.profile(vehicle)
    local recoveryDraw = profile and profile.recoveryOnly and key == "water" and operation == "draw"
    if profile and profile.recoveryOnly and operation ~= "remove" and not recoveryDraw then
        return "This vehicle is exterior-only. Recover existing equipment; new facilities are disabled."
    end
    if key == "bed" and profile.nativeBeds then return "Use vehicle mechanics for the original camper beds." end
    local fluidAction = operation == "fill" or operation == "draw" or operation == "wash" or operation == "refuel"
    local outside = operation == "install" or operation == "remove" or operation == "repair" or operation == "refuel"
    if outside or recoveryDraw then
        local reason = Access.outsideReason(player, vehicle)
        if reason then return reason end
        if not recoveryDraw and operation ~= "refuel" and not player:getInventory():containsTypeRecurse("Base.Screwdriver") then
            return "Requires a screwdriver."
        end
    elseif key == "microwave" and not Service.microwaveAccessible(player, vehicle) then
        return "Park and get inside, or stand beside the unlocked truck bed."
    elseif key ~= "microwave" and player:getVehicle() ~= vehicle then
        return "Operate camper equipment from inside this truck."
    end
    if installed and not Equipment.installed(vehicle, key) and operation ~= "remove" and operation ~= "install" then
        return "Unconfigured equipment: remove it, then install a supported item through this panel."
    end
    if fluidAction then
        if (operation == "refuel" and key ~= "generator") or (operation ~= "refuel" and key ~= "water") then return "Invalid facility for this action." end
        return Fluids.reason(player, vehicle, operation, item)
    end
    if operation == "enable" or operation == "disable" then
        if key ~= "rain" then return "Invalid facility for this action." end
        return Rain.reason(vehicle, operation)
    end
    if operation == "install" then
        local level = Equipment.modules[key].mechanics
        if level and player:getPerkLevel(Perks.Mechanics) < level then return "Requires Mechanics " .. level .. "." end
        if installed then return "Already installed." end
        if not Equipment.accepts(key, item) or item:getCondition() <= 0
            or item:getContainer() ~= player:getInventory() then
            return "Carry a usable " .. Equipment.modules[key].name .. " in your main inventory."
        end
        if key == "water" and not item:getFluidContainer():isEmpty() then return "Empty the tank before installation." end
        if Equipment.modules[key].cost > 0 and not Cargo.canReserve(vehicle, key, Equipment.modules[key].cost) then return "Clear space in the mounting compartment first." end
    elseif not installed then
        return "Not installed."
    elseif operation == "remove" then
        if key == "water" and not installed:getFluidContainer():isEmpty() then return "Empty the water tank into containers first." end
        if (key == "battery" or key == "battery2") then
            local microwave = Equipment.part(vehicle, "microwave")
            if microwave and microwave:getModData().active then return "Switch off the microwave first." end
        end
        if part:getModData().active then return "Switch the equipment off first." end
        if key == "generator" then
            local microwave = Equipment.part(vehicle, "microwave")
            if microwave and microwave:getModData().active then return "Switch the microwave off first." end
        end
        if part:getItemContainer() and not part:getItemContainer():isEmpty() then return "Empty the microwave first." end
        if not Service.removalContainer(player, vehicle, key) then return "Make room in your inventory or truck for the removed equipment." end
    elseif operation == "repair" then
        if part:getModData().active then return "Switch the equipment off first." end
        if installed:getCondition() >= installed:getConditionMax() then return "No repair needed." end
        local material = Equipment.repairMaterial(key)
        if not player:getInventory():containsTypeRecurse(material) then return "Requires " .. material .. "." end
    elseif operation == "start" then
        if part:getModData().active then return "Already running." end
        if installed:getCondition() <= 0 then return "Repair the equipment first." end
        if key == "generator" then
            local tank = vehicle:getPartById("GasTank")
            local fuel = tank and tank:getInventoryItem() and tank:getContainerContentAmount() or 0
            if fuel + (tonumber(installed:getModData().fuel) or 0) <= 0 then return "No vehicle or generator fuel." end
        elseif key == "microwave" then
            if not Power.available(vehicle) then return "Start the generator or install a charged camper battery." end
            if not part:getItemContainer() or part:getItemContainer():isEmpty() then return "Put food in the microwave first." end
        else return "This equipment cannot be switched on." end
    elseif operation == "stop" then
        if key ~= "generator" and key ~= "microwave" then return "Invalid operation." end
    else
        return "Invalid operation."
    end
end

function Service.setTemperature(container, heating)
    container:setType("microwave")
    local temperature = heating and 1.6 or 1.0
    if container:getCustomTemperature() ~= temperature then
        container:setCustomTemperature(temperature)
        -- Food already at ambient temperature may have left the processing
        -- list. Wake native food processing when heating or cooling changes.
        container:addItemsToProcessItems()
    end
end

function Service.temperature(vehicle)
    local part = Equipment.part(vehicle, "microwave")
    local container = part and part:getItemContainer()
    if container then
        local profile = Definitions.profile(vehicle)
        Service.setTemperature(container, not (profile and profile.recoveryOnly) and Equipment.installed(vehicle, "microwave") and part:getModData().active)
    end
end

function Service.apply(player, vehicle, key, operation, item)
    if isClient() then return false end
    if Service.reason(player, vehicle, key, operation, item) then return false end
    local part = Equipment.part(vehicle, key)
    if operation == "fill" or operation == "draw" or operation == "wash" or operation == "refuel" then
        Fluids.apply(player, vehicle, operation, item)
    elseif operation == "enable" or operation == "disable" then
        Rain.setEnabled(vehicle, operation == "enable")
    elseif operation == "install" then
        if key == "water" then part:getModData().CamperVanUIWaterDryWeight = item:getWeight() end
        player:removeFromHands(item)
        player:getInventory():DoRemoveItem(item)
        sendRemoveItemFromContainer(player:getInventory(), item)
        part:setInventoryItem(item)
        part:getModData().CamperVanUIInstalled = true
        part:getModData().active = false
        if key == "rain" then Rain.setEnabled(vehicle, false) end
        vehicle:transmitPartItem(part)
        vehicle:updateTotalMass()
    elseif operation == "remove" then
        local original = part:getInventoryItem()
        local destination = Service.removalContainer(player, vehicle, key)
        if key == "water" then
            original:setWeight(Fluids.dryWeight(vehicle))
            part:getModData().CamperVanUIWaterDryWeight = nil
        end
        part:setInventoryItem(nil)
        part:getModData().CamperVanUIInstalled = false
        if key == "rain" then Rain.setEnabled(vehicle, false) end
        destination:AddItem(original)
        sendAddItemToContainer(destination, original)
        part:getModData().active = false
        vehicle:transmitPartItem(part)
        vehicle:updateTotalMass()
    elseif operation == "repair" then
        local material = Equipment.repairMaterial(key)
        local supply = player:getInventory():getFirstTypeRecurse(material)
        if not supply then return false end
        local container = supply:getContainer()
        container:DoRemoveItem(supply)
        sendRemoveItemFromContainer(container, supply)
        local original = part:getInventoryItem()
        original:setCondition(math.min(original:getConditionMax(), original:getCondition() + 10))
        part:setCondition(original:getCondition())
        vehicle:transmitPartItem(part)
        vehicle:transmitPartCondition(part)
    else
        part:getModData().active = operation == "start"
        if key == "microwave" then
            part:getModData().remaining = operation == "start" and Equipment.microwaveMinutes or 0
        end
        if key == "generator" and operation == "stop" then
            local microwave = Equipment.part(vehicle, "microwave")
            if microwave and Power.charge(vehicle) <= 0 then
                microwave:getModData().active = false
                vehicle:transmitPartModData(microwave)
            end
        end
    end
    if key == "rain" or key == "water" then Rain.reset(vehicle) end
    vehicle:transmitPartModData(part)
    Service.reconcile(vehicle)
    Service.temperature(vehicle)
    Service.publish(vehicle)
    Updates.wake(vehicle)
    return true
end

function Service.update(vehicle, part, elapsedMinutes)
    local profile = Definitions.profile(vehicle)
    if profile and profile.recoveryOnly then
        if not isClient() then
            for _, key in ipairs(Equipment.order) do
                local mount = Equipment.part(vehicle, key)
                if mount then
                    local md = mount:getModData()
                    if md.active or (md.remaining or 0) ~= 0 then
                        md.active, md.remaining = false, 0
                        vehicle:transmitPartModData(mount)
                    end
                end
            end
            Rain.reset(vehicle)
        end
        Service.temperature(vehicle)
        return
    end
    if isClient() then Service.temperature(vehicle); return end
    Rain.update(vehicle, elapsedMinutes)
    Service.reconcile(vehicle)
    local data = part:getModData()
    local wasActive = data.active
    local generator = Equipment.installed(vehicle, "generator")
    local microwave = Equipment.part(vehicle, "microwave")
    local cooking = microwave and microwave:getModData().active
    local safe = elapsedMinutes >= 0 and elapsedMinutes <= 5 and vehicle:isStopped()
    if not safe then
        if microwave then microwave:getModData().active = false end
    end
    -- Unloaded time is not simulated. An unexpectedly large gap safely stops
    -- appliances instead of charging fuel for food that was never simulated.
    if elapsedMinutes > 5 or not vehicle:isStopped() or not generator or generator:getCondition() <= 0 then
        data.active = false
    end
    data.pendingMinutes = (data.pendingMinutes or 0) + math.max(0, math.min(5, elapsedMinutes))
    if safe and data.pendingMinutes < 0.1 then return end
    elapsedMinutes = data.pendingMinutes
    data.pendingMinutes = 0
    if data.active and elapsedMinutes > 0 then
        local tank = vehicle:getPartById("GasTank")
        local tankFuel = tank and tank:getInventoryItem() and tank:getContainerContentAmount() or 0
        local reserve = tonumber(generator:getModData().fuel) or 0
        local rate = (cooking or Power.room(vehicle) > 0) and Equipment.cookingLitresPerHour or Equipment.idleLitresPerHour
        local demand = rate * elapsedMinutes / 60
        local afterTank, afterReserve, supplied = Equipment.consumeFuel(tankFuel, reserve, demand)
        if tank and afterTank ~= tankFuel then
            tank:setContainerContentAmount(afterTank)
            vehicle:transmitPartModData(tank)
        end
        if afterReserve ~= reserve then
            generator:getModData().fuel = afterReserve
            vehicle:transmitPartItem(part)
        end
        if supplied < demand or afterTank + afterReserve <= 0 then data.active = false end
        data.wear = (data.wear or 0) + elapsedMinutes / 60
        if data.wear >= 1 then
            generator:setCondition(math.max(0, generator:getCondition() - math.floor(data.wear)))
            data.wear = data.wear % 1
            part:setCondition(generator:getCondition())
            vehicle:transmitPartItem(part)
            vehicle:transmitPartCondition(part)
            if generator:getCondition() <= 0 then data.active = false end
        end
        if data.active then Power.adjust(vehicle, Power.generatorChargePerHour * elapsedMinutes / 60) end
        addSound(vehicle, vehicle:getX(), vehicle:getY(), vehicle:getZ(), 20, 10)
    end
    if safe then
        local square = vehicle:getSquare()
        if square and square:isOutside() then
            local solar = Equipment.installed(vehicle, "solar")
            if solar and solar:getCondition() > 0 then
                Power.adjust(vehicle, Power.solarChargePerHour * math.max(0, getClimateManager():getDayLightStrength()) * elapsedMinutes / 60)
            end
        end
    end
    if microwave then
        local md = microwave:getModData()
        if not safe or not Equipment.installed(vehicle, "microwave") or microwave:getInventoryItem():getCondition() <= 0 then md.active = false end
        if md.active and not data.active then
            local cookingMinutes = math.min(elapsedMinutes, math.max(0, md.remaining or 0))
            local demand = Power.cookingChargePerHour * cookingMinutes / 60
            if Power.adjust(vehicle, -demand) + 0.000001 < demand or Power.charge(vehicle) <= 0 then md.active = false end
        end
        if md.active and elapsedMinutes > 0 then
            md.remaining = math.max(0, (md.remaining or 0) - elapsedMinutes)
            if md.remaining <= 0 then md.active = false end
        end
        if cooking or md.active then vehicle:transmitPartModData(microwave) end
    end
    if data.active or wasActive then vehicle:transmitPartModData(part) end
    Service.temperature(vehicle)
    if data.active or wasActive or cooking then Service.publish(vehicle) end
end

return Service
