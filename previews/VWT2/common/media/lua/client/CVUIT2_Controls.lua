require "Vehicles/ISUI/ISVehicleMenu"
require "CVUIT2_Parts"
local T2 = require "CVUIT2/Vehicle"

local function request(player, vehicle, open)
    local reason = T2.reason(player, vehicle, open)
    if reason then player:Say(reason); return end
    if isClient() then
        sendClientCommand(player, "CVUIT2", "awning", {vehicle = vehicle:getId(), open = open})
    elseif CVUIT2Awning then
        local ok, message = CVUIT2Awning.apply(player, vehicle, open)
        if not ok then player:Say(message) end
    end
end

local function add(player, vehicle)
    local part = T2.part(vehicle)
    if not part then return end
    if not player:getVehicle() and not vehicle:isInArea("SeatRearRight", player) then return end
    local open = not part:getDoor():isOpen()
    local label = open and "Extend awning" or "Stow awning"
    local reason = T2.reason(player, vehicle, open)
    if reason then label = label .. "\n" .. reason end
    getPlayerRadialMenu(player:getPlayerNum()):addSlice(label,
        getTexture("media/ui/vehicles/vehicle_changeseats.png"), request, player, vehicle, open)
end

if not ISVehicleMenu.CVUIT2Wrapped then
    ISVehicleMenu.CVUIT2Wrapped = true
    local previousInside = ISVehicleMenu.showRadialMenu
    ISVehicleMenu.showRadialMenu = function(player, ...)
        local menu = getPlayerRadialMenu(player:getPlayerNum())
        local visible = menu:isReallyVisible()
        local result = previousInside(player, ...)
        local speed = UIManager.getSpeedControls()
        if not visible and (not speed or speed:getCurrentGameSpeed() ~= 0) then add(player, player:getVehicle()) end
        return result
    end
    local previousOutside = ISVehicleMenu.showRadialMenuOutside
    ISVehicleMenu.showRadialMenuOutside = function(player, ...)
        local menu = getPlayerRadialMenu(player:getPlayerNum())
        local visible = menu:isReallyVisible()
        local result = previousOutside(player, ...)
        local speed = UIManager.getSpeedControls()
        if not visible and not player:getVehicle() and (not speed or speed:getCurrentGameSpeed() ~= 0) then
            add(player, ISVehicleMenu.getVehicleToInteractWith(player))
        end
        return result
    end
end

Events.OnServerCommand.Add(function(module, name, args)
    if module ~= "CVUIT2" or type(args) ~= "table" then return end
    if name == "awning" and type(args.vehicle) == "number" and type(args.open) == "boolean" then
        local vehicle = getVehicleById(args.vehicle)
        local part = T2.part(vehicle)
        if part then vehicle:playPartAnim(part, args.open and "Open" or "Close") end
    elseif name == "rejected" and type(args.reason) == "string" then
        local player = getPlayer()
        if player then player:Say(args.reason) end
    end
end)

-- Only already-loaded T2 instances are tracked by native part init callbacks.
-- Check four times per second at 60fps; issue model changes only on transitions.
local ticks, cache = 0, setmetatable({}, {__mode = "k"})
Events.OnTick.Add(function()
    ticks = ticks + 1
    if ticks % 15 ~= 0 then return end
    for vehicle in pairs(CVUIT2Parts.tracked()) do
        if not vehicle:getSquare() then
            cache[vehicle] = nil
            CVUIT2Parts.tracked()[vehicle] = nil
        else
            local state = cache[vehicle] or {}
            cache[vehicle] = state
            for _, id in ipairs(T2.glass) do
                local part = vehicle:getPartById(id)
                if part then
                    local window = part:getWindow()
                    local visible = part:getInventoryItem() ~= nil and part:getCondition() > 0
                        and window ~= nil and not window:isDestroyed() and not window:isOpen()
                    if state[id] ~= visible then
                        part:setModelVisible("Default", visible)
                        state[id] = visible
                    end
                end
            end
        end
    end
end)
