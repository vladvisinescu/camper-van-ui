local Equipment = require "CamperVanUI/Equipment"
local Fluids = {}
function Fluids.container(vehicle)
    local item = Equipment.installed(vehicle, "water")
    return item and item:getFluidContainer()
end
function Fluids.waterOnly(fc)
    if not fc or fc:isEmpty() then return false end
    -- Native TaintedWater is itself poisonous. Check the constituents instead
    -- so rainwater remains usable without admitting diluted petrol/poison.
    local sample, waterOnly = fc:createFluidSample(), true
    for i = 0, sample:size() - 1 do
        local fluid = sample:getFluid(i)
        if fluid ~= Fluid.Water and fluid ~= Fluid.TaintedWater then waterOnly = false; break end
    end
    sample:release()
    return waterOnly
end
function Fluids.clean(fc)
    return Fluids.waterOnly(fc) and fc:getSpecificFluidAmount(Fluid.TaintedWater) <= 0
end
function Fluids.findItem(player, operation)
    local items = player:getInventory():getItems()
    local function matches(item)
        local fc = item and item:getFluidContainer()
        if not fc then return false end
        if operation == "fill" then return Fluids.waterOnly(fc) end
        if operation == "refuel" then return fc:isPureFluid(Fluid.Petrol) and fc:getAmount() > 0 end
        return operation == "draw" and fc:isEmpty()
    end
    local hand = player:getPrimaryHandItem()
    if matches(hand) and hand:getContainer() == player:getInventory() then return hand end
    for i = 0, items:size() - 1 do if matches(items:get(i)) then return items:get(i) end end
end
function Fluids.reason(player, vehicle, operation, item)
    if operation == "refuel" then
        local generator = Equipment.part(vehicle, "generator")
        if not generator or not generator:getInventoryItem() then return "Install a generator first." end
        if generator:getModData().active then return "Stop the generator before refuelling." end
        if (generator:getInventoryItem():getModData().fuel or 0) >= 10 then return "Generator reserve is full." end
    else
        local tank = Equipment.installed(vehicle, "water")
        local profile = require("CamperVanUI/Definitions").profile(vehicle)
        local recoveryDraw = operation == "draw" and profile and profile.recoveryOnly
        if not tank or (tank:getCondition() <= 0 and not recoveryDraw) then return "Install a usable water tank first." end
        local fc = tank:getFluidContainer()
        if operation == "fill" and fc:getAmount() >= fc:getCapacity() then return "Water tank is full." end
        if operation ~= "fill" and fc:isEmpty() then return "Water tank is empty." end
        if operation == "wash" then
            if not Fluids.waterOnly(fc) then return "The tank must contain only water for washing." end
            if Fluids.dirtyParts(player) == 0 then return "Your skin is already clean." end
            if fc:getAmount() < Fluids.dirtyParts(player) then return "Requires one litre per dirty body part." end
            return
        end
    end
    if not item or item:getContainer() ~= player:getInventory() then return "Carry a suitable fluid container in your main inventory." end
    local source = item:getFluidContainer()
    if not source then return "That item has no fluid container." end
    if operation == "fill" and not Fluids.waterOnly(source) then return "Use a container of clean or tainted water only." end
    if operation == "refuel" and (not source:isPureFluid(Fluid.Petrol) or source:isEmpty()) then return "Carry pure petrol." end
    if operation == "draw" and not source:isEmpty() then return "Use an empty fluid container." end
    if operation == "fill" or operation == "draw" then
        local tank = Fluids.container(vehicle)
        local from, to = operation == "fill" and source or tank, operation == "fill" and tank or source
        if not FluidContainer.CanTransfer(from, to) then return "These containers cannot transfer this fluid." end
    end
end
function Fluids.dirtyParts(player)
    local count, visual = 0, player:getHumanVisual()
    for i = 0, BloodBodyPartType.MAX:index() - 1 do
        local body = BloodBodyPartType.FromIndex(i)
        if visual:getBlood(body) + visual:getDirt(body) > 0 then count = count + 1 end
    end
    return count
end
function Fluids.dryWeight(vehicle)
    local part = Equipment.part(vehicle, "water")
    local item = part and part:getInventoryItem()
    local weight = part and part:getModData().CamperVanUIWaterDryWeight
    if type(weight) == "number" and weight == weight and weight > 0 and weight < math.huge then return weight end
    -- Legacy mounts predate the saved dry weight. Their real script is the
    -- recovery baseline; do not subtract fluid from an unknown mounted value.
    local script = item and item.getScriptItem and item:getScriptItem()
    return script and script:getActualWeight() or 8
end
function Fluids.sync(vehicle)
    local part = Equipment.part(vehicle, "water")
    local item = part and part:getInventoryItem()
    if item then
        -- BaseVehicle.updateTotalMass reads mounted item.getWeight, not its
        -- fluid component. Keep that mounted-only weight equal to dry + litres.
        item:setWeight(Fluids.dryWeight(vehicle) + item:getFluidContainer():getAmount())
        vehicle:transmitPartItem(part)
        vehicle:updateTotalMass()
    end
end
function Fluids.apply(player, vehicle, operation, item)
    if operation == "refuel" then
        local part = Equipment.part(vehicle, "generator")
        local generator, fc = part:getInventoryItem(), item:getFluidContainer()
        local before = tonumber(generator:getModData().fuel) or 0
        local amount = math.min(10 - before, fc:getAmount())
        fc:removeFluid(amount)
        generator:getModData().fuel = before + amount
        sendItemStats(item)
        vehicle:transmitPartItem(part)
    elseif operation == "wash" then
        local fc, visual = Fluids.container(vehicle), player:getHumanVisual()
        fc:removeFluid(Fluids.dirtyParts(player))
        for i = 0, BloodBodyPartType.MAX:index() - 1 do
            local body = BloodBodyPartType.FromIndex(i)
            visual:setBlood(body, 0); visual:setDirt(body, 0)
        end
        sendHumanVisual(player)
        player:resetModelNextFrame()
        Fluids.sync(vehicle)
    else
        local tank, bottle = Fluids.container(vehicle), item:getFluidContainer()
        local from, to = operation == "fill" and bottle or tank, operation == "fill" and tank or bottle
        FluidContainer.Transfer(from, to, math.min(from:getAmount(), to:getCapacity() - to:getAmount()))
        sendItemStats(item)
        Fluids.sync(vehicle)
    end
end
return Fluids
