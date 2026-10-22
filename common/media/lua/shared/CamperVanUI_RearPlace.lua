CamperVanUIRear = CamperVanUIRear or {}

function CamperVanUIRear.noStorage() return false end

function CamperVanUIRear.initPlace(vehicle, part)
    -- Native seating requires a backing inventory item. This fixed, zero-mass
    -- marker represents the existing floor space: it is not a lootable seat,
    -- bed, extra cargo container or installable camper facility.
    if not isClient() and not part:getInventoryItem() then
        part:setInventoryItem(instanceItem("CamperVanUI.CamperSpace"))
        vehicle:transmitPartItem(part)
    end
    if part:getItemContainer() then
        part:getItemContainer():setExplored(true)
        part:setContainerCapacity(0)
    end
end

CamperVanUIRear.createPlace = CamperVanUIRear.initPlace
