local Definitions = require "CamperVanUI/Definitions"
local Access = require "CamperVanUI/Access"
local Rear = {}
Rear.passengerId = "CVUICamperRear"
function Rear.seat(vehicle)
    local profile = Definitions.profile(vehicle)
    if not profile or profile.recoveryOnly then return nil end
    local fallback
    for _, id in ipairs(profile.rear) do
        local index = vehicle:getScript():getPassengerIndex(id)
        if index and index > 0 then
            fallback = fallback or index
            if vehicle:isSeatInstalled(index) and not vehicle:isSeatOccupied(index) then return index end
        end
    end
    return fallback
end
function Rear.occupiedBy(player)
    local vehicle = player and player:getVehicle()
    local profile = Definitions.profile(vehicle)
    if not profile or profile.recoveryOnly then return false end
    local current = vehicle:getSeat(player)
    for _, id in ipairs(profile.rear) do
        local seat = vehicle:getScript():getPassengerIndex(id)
        if seat > 0 and current == seat then return true end
    end
    return false
end
function Rear.reason(player, vehicle)
    if not player or player:isDead() or player:getVehicle() then return "Get out before entering the camper." end
    if not vehicle or not vehicle:isStopped() then return "Park the vehicle first." end
    local access = Access.outsideReason(player, vehicle)
    if access then return access end
    local seat = Rear.seat(vehicle)
    if not seat or not vehicle:isSeatInstalled(seat) then return "Install a rear seat or camper bed using vehicle mechanics." end
    if vehicle:isSeatOccupied(seat) then return "All usable camper positions are occupied." end
end
return Rear
