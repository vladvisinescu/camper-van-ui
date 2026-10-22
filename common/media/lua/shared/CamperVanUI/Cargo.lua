local Definitions = require "CamperVanUI/Definitions"
local Equipment = require "CamperVanUI/Equipment"
local Cargo = {}
function Cargo.part(vehicle, key)
    local p = Definitions.profile(vehicle)
    local id = p and ((p.moduleCargo and p.moduleCargo[key]) or p.cargoPart)
    return id and vehicle:getPartById(id)
end
function Cargo.parts(vehicle)
    local p, out = Definitions.profile(vehicle), {}
    if p then
        for _, id in ipairs(p.cargoParts or {p.cargoPart}) do
            local part = vehicle:getPartById(id)
            if part then out[#out + 1] = part end
        end
    end
    return out
end
function Cargo.base(part)
    local current = part:getContainerCapacity()
    local data = part:getModData().CamperVanUI
    return data and current == data.applied and data.base or current
end
function Cargo.reserved(vehicle, cargo)
    local p, reserved = Definitions.profile(vehicle), 0
    for _, key in ipairs(Equipment.order) do
        if not (key == "bed" and p.nativeBeds) and Cargo.part(vehicle, key) == cargo and Equipment.part(vehicle, key) and Equipment.part(vehicle, key):getInventoryItem() then
            reserved = reserved + Equipment.modules[key].cost
        end
    end
    -- Original Campers! capacities are the furnished baseline. Empty original
    -- bed mounts release space; reinstalling takes that same allowance back.
    if p.nativeBeds and Cargo.part(vehicle) == cargo then
        for _, id in ipairs(p.nativeBeds) do
            local bed = vehicle:getPartById(id)
            if bed and not bed:getInventoryItem() then reserved = reserved - Equipment.modules.bed.cost end
        end
    end
    return reserved
end
function Cargo.canReserve(vehicle, key, cost)
    local part = Cargo.part(vehicle, key)
    if not part or not part:getInventoryItem() or not part:getItemContainer() then return false end
    return Cargo.base(part) - Cargo.reserved(vehicle, part) - cost >= part:getItemContainer():getCapacityWeight()
end
function Cargo.reconcile(vehicle)
    for _, part in ipairs(Cargo.parts(vehicle)) do
        if part:getItemContainer() then
            local old = part:getModData().CamperVanUI
            if isClient() then
                if old then part:setContainerCapacity(old.applied) end
            else
                local base, reserved = Cargo.base(part), Cargo.reserved(vehicle, part)
                local applied = math.max(0, base - reserved)
                if not old or old.base ~= base or old.reserved ~= reserved or part:getContainerCapacity() ~= applied then
                    -- A capacity change by another mod must not silently overfill
                    -- cargo. New installations are rejected separately.
                    applied = math.max(applied, part:getItemContainer():getCapacityWeight())
                    part:getModData().CamperVanUI = {version = 2, base = base, reserved = reserved, applied = applied}
                    part:setContainerCapacity(applied)
                    vehicle:transmitPartModData(part)
                end
            end
        end
    end
end
return Cargo
