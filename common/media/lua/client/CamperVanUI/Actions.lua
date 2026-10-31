require "TimedActions/ISCamperEquipment"
require "TimedActions/ISTimedActionQueue"
require "Vehicles/ISUI/ISVehicleMenu"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"
local Fluids = require "CamperVanUI/Fluids"
local Definitions = require "CamperVanUI/Definitions"
local Actions = {}

function Actions.item(player, key, operation)
    if operation == "install" then return Equipment.findItem(player, key) end
    if operation == "fill" or operation == "draw" or operation == "refuel" then return Fluids.findItem(player, operation) end
end
function Actions.run(player, vehicle, key, operation)
    local item = Actions.item(player, key, operation)
    local reason = Service.reason(player, vehicle, key, operation, item)
    if reason then HaloTextHelper.addBadText(player, reason); return false end
    ISTimedActionQueue.add(ISCamperEquipment:new(player, vehicle, key, operation, item))
    return true
end

-- Same eligibility checks as the installed B42.20 ISVehicleMenu. Calling
-- onSleep alone bypasses these checks because vanilla checks them in the menu.
function Actions.sleepReason(player, vehicle)
    local recovery = Definitions.profile(vehicle)
    if recovery and recovery.recoveryOnly then return "This vehicle is exterior-only; camper sleep is disabled." end
    if player:getVehicle() ~= vehicle or not vehicle:isStopped() then return "Park and get inside the truck." end
    local bed = Equipment.installed(vehicle, "bed")
    if not bed or bed:getCondition() <= 0 then return "Install a usable bed first." end
    local profile = Definitions.profile(vehicle)
    if profile and profile.nativeBeds then
        local onBed = false
        for _, id in ipairs(profile.nativeBeds) do
            local part = vehicle:getPartById(id)
            if part and part:getInventoryItem() and part:getInventoryItem():getCondition() > 0
                and vehicle:getPartForSeatContainer(vehicle:getSeat(player)) == part then onBed = true end
        end
        if not onBed then return "Use the vehicle seat menu to move onto an installed bed first." end
    end
    if isClient() and not getServerOptions():getBoolean("SleepAllowed") then return "Sleeping is disabled on this server." end
    local needed = not isClient() or getServerOptions():getBoolean("SleepNeeded")
    local stats = player:getStats()
    local fatigue = stats:get(CharacterStat.FATIGUE)
    if needed and fatigue <= 0.3 then return getText("IGUI_Sleep_NotTiredEnough") end
    if needed and (stats:getNumVisibleZombies() > 0 or stats:getNumChasingZombies() > 0
        or stats:getNumVeryCloseZombies() > 0) then return getText("IGUI_Sleep_NotSafe") end
    if needed and player:getHoursSurvived() - player:getLastHourSleeped() <= 1 then
        return getText("ContextMenu_NoSleepTooEarly")
    end
    if player:getSleepingTabletEffect() < 2000 then
        if player:getMoodles():getMoodleLevel(MoodleType.PAIN) >= 2 and fatigue <= 0.85 then
            return getText("ContextMenu_PainNoSleep")
        end
        if player:getMoodles():getMoodleLevel(MoodleType.PANIC) >= 1 then return getText("ContextMenu_PanicNoSleep") end
    end
end

function Actions.sleep(player, vehicle)
    local reason = Actions.sleepReason(player, vehicle)
    if reason then HaloTextHelper.addBadText(player, reason); return false end
    ISVehicleMenu.onSleep(player, vehicle)
    return true
end

function Actions.inventory(player, vehicle)
    local part = Equipment.part(vehicle, "microwave")
    if not part or not part:getInventoryItem() or not part:getItemContainer() then return false end
    if not Service.microwaveAccessible(player, vehicle) then
        HaloTextHelper.addBadText(player, "Park and get inside, or stand beside the unlocked truck bed.")
        return false
    end
    local loot = getPlayerLoot(player:getPlayerNum())
    loot:setVisible(true)
    loot:refreshBackpacks()
    loot:setForceSelectedContainer(part:getItemContainer(), 3000)
    loot:selectButtonForContainer(part:getItemContainer())
    if JoypadState.players[player:getPlayerNum() + 1] then setJoypadFocus(player:getPlayerNum(), loot) end
    return true
end

return Actions
