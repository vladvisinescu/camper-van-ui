require "Vehicles/ISUI/ISVehicleMenu"
local Snapshot = require "CamperVanUI/VehicleSnapshot"
local Window = require "CamperVanUI/Window"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"
local Actions = require "CamperVanUI/Actions"
local Access = require "CamperVanUI/Access"
local RearEntry = require "CamperVanUI/RearEntry"

-- Chain the installed implementation so vanilla and previously loaded mod
-- entries remain intact. Do not bind V directly: remapped controls still work.
if not ISVehicleMenu.CamperVanUIWrapped then
    ISVehicleMenu.CamperVanUIWrapped = true
    local previous = ISVehicleMenu.showRadialMenu
    local reportedVehicles = {}
    ISVehicleMenu.showRadialMenu = function(player, ...)
        local controls = UIManager.getSpeedControls()
        if controls and controls:getCurrentGameSpeed() == 0 then
            return previous(player, ...)
        end
        local menu = getPlayerRadialMenu(player:getPlayerNum())
        -- Vanilla decides whether to open or close from visibility BEFORE its
        -- call. AddUI can queue a menu for the next UI update, so checking
        -- isReallyVisible immediately after it returns can miss an opening.
        local wasVisible = menu:isReallyVisible()
        local result = previous(player, ...)
        local vehicle = player:getVehicle()
        local profile = Snapshot.profile(vehicle)
        if not wasVisible and profile then
            menu:addSlice("Camper Van UI", getTexture("media/ui/vehicles/vehicle_sleep.png"), Window.toggle, player)
        end
        if vehicle then
            local scriptName = vehicle:getScript():getFullName()
            if not reportedVehicles[scriptName] then
                reportedVehicles[scriptName] = true
                print("[CamperVanUI] Vehicle menu: " .. scriptName
                    .. "; supported=" .. tostring(profile ~= nil))
            end
        end
        return result
    end
    print("[CamperVanUI] Vehicle radial hook loaded")
end

if not ISVehicleMenu.CamperVanUIOutsideWrapped then
    ISVehicleMenu.CamperVanUIOutsideWrapped = true
    local previous = ISVehicleMenu.showRadialMenuOutside
    ISVehicleMenu.showRadialMenuOutside = function(player, ...)
        local menu = getPlayerRadialMenu(player:getPlayerNum())
        local wasVisible = menu:isReallyVisible()
        local result = previous(player, ...)
        local vehicle = ISVehicleMenu.getVehicleToInteractWith(player)
        if not wasVisible and not player:getVehicle() and Snapshot.profile(vehicle) and Access.near(player, vehicle) then
            menu:addSlice("Enter camper", getTexture("media/ui/vehicles/vehicle_changeseats.png"),
                RearEntry.enter, player, vehicle)
            getPlayerRadialMenu(player:getPlayerNum()):addSlice("Camper equipment",
                getTexture("media/ui/vehicles/vehicle_repair.png"), Window.toggle, player, vehicle)
            if Equipment.installed(vehicle, "microwave") and Service.microwaveAccessible(player, vehicle) then
                menu:addSlice("Microwave", getTexture("Item_Mov_Microwave") or getTexture("media/ui/vehicles/vehicle_heaterON.png"),
                    Actions.inventory, player, vehicle)
            end
        end
        return result
    end
end
