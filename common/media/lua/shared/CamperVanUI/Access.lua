local Definitions = require "CamperVanUI/Definitions"
local Access = {}
function Access.near(player, vehicle)
    local profile = Definitions.profile(vehicle)
    -- Native isInArea checks X/Y only; exterior work must also be on this floor.
    return profile and player and math.floor(player:getZ()) == math.floor(vehicle:getZ())
        and vehicle:isInArea(profile.area or "TruckBed", player)
end
function Access.outsideReason(player, vehicle)
    if player:getVehicle() then return "Get out and work beside the camper." end
    if not Access.near(player, vehicle) then return "Stand beside the camper access door." end
    local profile = Definitions.profile(vehicle)
    local part = vehicle:getPartById(profile.door or "TrunkDoor")
    local door = part and part:getInventoryItem() and part:getDoor()
    if door and door:isLocked() then return "Unlock the camper access door." end
    if door and profile.openDoorOutside and not door:isOpen() then return "Open the camper access door." end
end
return Access
