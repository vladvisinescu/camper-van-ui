local T2 = require "CVUIT2/Vehicle"
CVUIT2Parts = CVUIT2Parts or {}

-- The dedicated Window models use neutral masks. Visibility follows each real
-- window independently, including the two panes beyond vanilla's six mask slots.
local tracked = setmetatable({}, {__mode = "k"})
function CVUIT2Parts.track(vehicle)
    if T2.matches(vehicle) then tracked[vehicle] = true end
end
function CVUIT2Parts.init(vehicle, part)
    CVUIT2Parts.track(vehicle)
    if not isClient() and part:getId() == T2.awningPart then
        part:getModData().CVUIT2AwningMoving = false
        vehicle:transmitPartModData(part)
    end
end

function CVUIT2Parts.createAwning(vehicle, part)
    if not isClient() then part:getDoor():setOpen(false) end
    CVUIT2Parts.init(vehicle, part)
end

function CVUIT2Parts.checkOperate(vehicle, part) return T2.canOperate(vehicle, part) end

-- Shared tracking is exposed only to our client/server bootstraps. No global
-- vehicle scan, serialized Java object, or public registration surface.
function CVUIT2Parts.tracked() return tracked end
Events.OnSpawnVehicleEnd.Add(CVUIT2Parts.track)

-- The native rear position needs an installed marker, even with no camper UI.
function CVUIT2Parts.noStorage() return false end

function CVUIT2Parts.initPlace(vehicle, part)
    if not isClient() and not part:getInventoryItem() then
        part:setInventoryItem(instanceItem("VWT2.CamperSpace"))
        vehicle:transmitPartItem(part)
    end
    if part:getItemContainer() then
        part:getItemContainer():setExplored(true)
        part:setContainerCapacity(0)
    end
end

-- CamperVanUI recovery remains available when that mod is also loaded.
Events.OnGameBoot.Add(function()
    if not CamperVanUIRear then return end
    local definitions = require "CamperVanUI/Definitions"
    definitions.profiles[T2.scriptName] = {
        name = "Volkswagen T2 equipment recovery", cargoPart = "TruckBed", recoveryOnly = true,
        area = "SeatRearRight", door = "DoorMiddleRight", rear = {"CVUICamperRear"},
    }
end)
