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

-- Retain the shipped mounts/profile for lossless recovery of saved equipment.
-- New facility installation and operation are deliberately disabled.
local Definitions = require "CamperVanUI/Definitions"
Definitions.profiles[T2.scriptName] = {
    name = "Volkswagen T2 equipment recovery", cargoPart = "TruckBed", recoveryOnly = true,
    area = "SeatRearRight", door = "DoorMiddleRight", rear = {"CVUICamperRear"},
}
