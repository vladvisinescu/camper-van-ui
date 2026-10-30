local Equipment = {}
-- Initial balance values. Reservation includes the microwave's food compartment.
Equipment.order = {"bed", "microwave", "generator", "battery", "battery2", "water", "solar", "rain"}
Equipment.modules = {
    bed = {part = "CVUIBed", name = "Bed", cost = 25, items = {"Base.Mattress"}},
    microwave = {part = "CVUIMicrowave", name = "Microwave", cost = 15,
        items = {"Base.Mov_Microwave", "Base.Mov_Microwave2"}},
    battery = {part = "CVUIBattery", name = "Camper battery 1", cost = 10, battery = true, items = {"Base.CarBattery1", "Base.CarBattery2", "Base.CarBattery3"}},
    battery2 = {part = "CVUIBattery2", name = "Camper battery 2", cost = 10, battery = true, items = {"Base.CarBattery1", "Base.CarBattery2", "Base.CarBattery3"}},
    water = {part = "CVUIWater", name = "Water tank", cost = 0, mechanics = 2, repair = "Base.SmallSheetMetal", items = {"CamperVanUI.WaterTank"}},
    solar = {part = "CVUISolar", name = "Solar charger", cost = 10, mechanics = 2, items = {"PSR.SolarPanel"}},
    rain = {part = "CVUIRain", name = "Rain collection kit", cost = 5, mechanics = 1, repair = "Base.DuctTape", items = {"CamperVanUI.RainCollector"}},
    generator = {part = "CVUIGenerator", name = "Generator", cost = 40,
        items = {"Base.Generator", "Base.Generator_Yellow", "Base.Generator_Blue", "Base.Generator_Old"}},
}
Equipment.idleLitresPerHour = 0.25
Equipment.cookingLitresPerHour = 0.5
Equipment.microwaveCapacity = 5
Equipment.microwaveMinutes = 10

function Equipment.accepts(key, item)
    local definition = Equipment.modules[key]
    if not definition or not item then return false end
    for _, fullType in ipairs(definition.items) do
        if item:getFullType() == fullType then return true end
    end
    -- Picked-up furniture uses Moveables.<sprite>, and Moveable.load can
    -- replace the original script type with that sprite-based identity.
    -- Read the native container property, never a translated display name.
    if key == "microwave" and instanceof and instanceof(item, "Moveable") then
        local spriteName = item:getWorldSprite()
        local sprite = spriteName and getSprite(spriteName)
        local properties = sprite and sprite:getProperties()
        return properties ~= nil and properties:get("container") == "microwave"
    end
    return false
end

function Equipment.findItem(player, key)
    local items = player:getInventory():getItems()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if Equipment.accepts(key, item) and item:getCondition() > 0 then
            local fluid = key == "water" and item:getFluidContainer()
            if key ~= "water" or (fluid and fluid:isEmpty()) then return item end
        end
    end
end

function Equipment.part(vehicle, key)
    local profile = require("CamperVanUI/Definitions").profile(vehicle)
    if key == "bed" and profile and profile.nativeBeds then
        local damaged
        for _, id in ipairs(profile.nativeBeds) do
            local part = vehicle:getPartById(id)
            if part and part:getInventoryItem() then
                if part:getInventoryItem():getCondition() > 0 then return part end
                damaged = damaged or part
            end
        end
        return damaged or vehicle:getPartById(profile.nativeBeds[1])
    end
    local definition = Equipment.modules[key]
    return definition and vehicle:getPartById(definition.part) or nil
end

function Equipment.installed(vehicle, key)
    local part = Equipment.part(vehicle, key)
    local item = part and part:getInventoryItem()
    local profile = require("CamperVanUI/Definitions").profile(vehicle)
    if key == "bed" and profile and profile.nativeBeds then return item end
    if item and part:getModData().CamperVanUIInstalled == true and Equipment.accepts(key, item) then return item end
end

function Equipment.repairMaterial(key)
    return Equipment.modules[key].repair or (key == "bed" and "Base.RippedSheets" or "Base.ElectronicsScrap")
end

function Equipment.reserved(vehicle)
    local total = 0
    local profile = require("CamperVanUI/Definitions").profile(vehicle)
    for _, key in ipairs(Equipment.order) do
        if key == "bed" and profile and profile.nativeBeds then
            for _, id in ipairs(profile.nativeBeds) do
                local part = vehicle:getPartById(id)
                if part and part:getInventoryItem() then total = total + Equipment.modules.bed.cost end
            end
        elseif Equipment.part(vehicle, key) and Equipment.part(vehicle, key):getInventoryItem() then total = total + Equipment.modules[key].cost end
    end
    return total
end

-- Pure fuel accounting. Native B42 generator item ModData.fuel and vehicle
-- tank content both store litres; do not treat generator fuel as a percentage.
function Equipment.consumeFuel(tank, reserve, demand)
    tank, reserve, demand = math.max(0, tank), math.max(0, reserve), math.max(0, demand)
    local fromTank = math.min(tank, demand)
    local fromReserve = math.min(reserve, demand - fromTank)
    return tank - fromTank, reserve - fromReserve, fromTank + fromReserve
end

return Equipment
