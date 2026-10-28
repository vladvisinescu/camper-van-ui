local T2 = require "CVUIT2/Vehicle"
require "CVUIT2_Parts"
CVUIT2Awning = CVUIT2Awning or {}
local moving = setmetatable({}, {__mode = "k"})

local function publish(vehicle, part, open)
    vehicle:transmitPartDoor(part)
    vehicle:transmitPartModData(part)
    vehicle:playPartAnim(part, open and "Open" or "Close")
    if isServer() then
        sendServerCommand("CVUIT2", "awning", {vehicle = vehicle:getId(), open = open})
    end
end

local function setTarget(vehicle, part, open)
    part:getDoor():setOpen(open)
    part:getModData().CVUIT2AwningMoving = true
    moving[vehicle] = getTimestampMs() + 2200
    publish(vehicle, part, open)
end

function CVUIT2Awning.apply(player, vehicle, open)
    if isClient() then return false, "Authority required." end
    local reason = T2.reason(player, vehicle, open)
    if reason then return false, reason end
    setTarget(vehicle, T2.part(vehicle), open)
    return true
end

local function command(module, name, player, args)
    if module ~= "CVUIT2" or name ~= "awning" or type(args) ~= "table" then return end
    local id = args.vehicle
    if type(id) ~= "number" or id ~= id or id < 0 or id > 2147483647 or id ~= math.floor(id)
        or type(args.open) ~= "boolean" then return end
    local vehicle = getVehicleById(id)
    -- The session ID resolves only the current object; script, proximity,
    -- occupancy, locks, motion and towing are revalidated on that object.
    local ok, reason = CVUIT2Awning.apply(player, vehicle, args.open)
    if not ok and isServer() and player then
        sendServerCommand(player, "CVUIT2", "rejected", {reason = reason})
    end
end
Events.OnClientCommand.Add(command)

local ticks = 0
Events.OnTick.Add(function()
    ticks = ticks + 1
    if ticks % 15 ~= 0 then return end
    local now = getTimestampMs()
    for vehicle in pairs(CVUIT2Parts.tracked()) do
        local part = T2.part(vehicle)
        if not part or not vehicle:getSquare() then
            if part then part:getModData().CVUIT2AwningMoving = false end
            moving[vehicle] = nil
            CVUIT2Parts.tracked()[vehicle] = nil
        else
            -- Towing/external movement cannot leave a deployed canopy behind.
            if part:getDoor():isOpen() and (not vehicle:isStopped()
                or math.abs(vehicle:getCurrentSpeedKmHour()) > 0.1
                or vehicle:getVehicleTowedBy() or vehicle:getVehicleTowing()) then
                setTarget(vehicle, part, false)
            end
            if moving[vehicle] and now >= moving[vehicle] then
                moving[vehicle] = nil
                part:getModData().CVUIT2AwningMoving = false
                vehicle:transmitPartModData(part)
            end
        end
    end
end)
