require "Vehicles/ISUI/ISVehicleMenu"
local Rear = require "CamperVanUI/Rear"
local Window = require "CamperVanUI/Window"
local Entry = {}

function Entry.enter(player, vehicle)
    local reason = Rear.reason(player, vehicle)
    if reason then HaloTextHelper.addBadText(player, reason); return end
    -- Native pathfinding, door actions, occupancy, animation and networking.
    ISVehicleMenu.processEnter(player, vehicle, Rear.seat(vehicle))
end

function Entry.onEntered(player)
    if not player or not player:isLocalPlayer() or not Rear.occupiedBy(player) then return end
    local window = Window.instances[player:getPlayerNum()]
    if window and window.vehicle == player:getVehicle() then
        window:refresh()
        return
    end
    if window then window:close() end
    Window.toggle(player)
end

return Entry
