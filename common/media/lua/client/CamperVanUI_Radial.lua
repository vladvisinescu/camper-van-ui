require "Vehicles/ISUI/ISVehicleMenu"
local Snapshot = require "CamperVanUI/VehicleSnapshot"
local Window = require "CamperVanUI/Window"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"
local Actions = require "CamperVanUI/Actions"
local Access = require "CamperVanUI/Access"
local RearEntry = require "CamperVanUI/RearEntry"

local function hasRecovery(vehicle, profile)
    if not profile then return false end
    if not profile.recoveryOnly then return true end
    for _, key in ipairs(Equipment.order) do
        local part = Equipment.part(vehicle, key)
        if part and part:getInventoryItem() then return true end
    end
    return false
end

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
        if not wasVisible and hasRecovery(vehicle, profile) then
            menu:addSlice(profile.recoveryOnly and "Recover equipment" or "Camper Van UI", getTexture("media/textures/CamperVanUI/Menu/camper.png"), Window.toggle, player)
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
        local profile = Snapshot.profile(vehicle)
        if not wasVisible and not player:getVehicle() and hasRecovery(vehicle, profile) and Access.near(player, vehicle) then
            if not profile.recoveryOnly then menu:addSlice("Enter camper", getTexture("media/textures/CamperVanUI/Menu/enter.png"),
                RearEntry.enter, player, vehicle) end
            getPlayerRadialMenu(player:getPlayerNum()):addSlice(profile.recoveryOnly and "Recover equipment" or "Camper equipment",
                getTexture("media/textures/CamperVanUI/Menu/equipment.png"), Window.toggle, player, vehicle)
            if Equipment.installed(vehicle, "microwave") and Service.microwaveAccessible(player, vehicle) then
                menu:addSlice(profile.recoveryOnly and "Recover food" or "Microwave", getTexture("media/textures/CamperVanUI/Menu/microwave.png"),
                    Actions.inventory, player, vehicle)
            end
        end
        return result
    end
end
