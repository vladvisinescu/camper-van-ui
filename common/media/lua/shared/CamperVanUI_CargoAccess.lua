local Rear = require "CamperVanUI/Rear"

-- The added K20 rear position cannot reach the two cab seats or glovebox.
-- Let its occupant reach the existing covered cargo compartment. Otherwise
-- B42.21 builds an empty loot-button list and errors on every inventory update.
-- Install before native container callbacks are first resolved/cached.
local installed = false
local function install()
    if installed or not Vehicles or not Vehicles.ContainerAccess then return end
    local previous = Vehicles.ContainerAccess.TruckBed
    if not previous then return end
    installed = true
    Vehicles.ContainerAccess.TruckBed = function(vehicle, part, player)
        local script = vehicle and vehicle:getScript()
        if script and script:getFullName() == "Base.76chevyK20brickingIt"
            and part and part:getId() == "CH76Trunk"
            and player and player:getVehicle() == vehicle and Rear.occupiedBy(player) then
            -- Native seat storage remains accessible during movement, too.
            -- Facility mutations retain their separate parked-only validation.
            return true
        end
        return previous(vehicle, part, player)
    end
end

Events.OnGameBoot.Add(install)
-- In single-player, server Vehicles.lua is loaded when opening a save, after
-- the main-menu boot event. Install before the first gameplay UI update too.
Events.OnGameStart.Add(install)
