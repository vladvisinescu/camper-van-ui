local Definitions = require "CamperVanUI/Definitions"
local Equipment = require "CamperVanUI/Equipment"
local Cargo = require "CamperVanUI/Cargo"
local Fluids = require "CamperVanUI/Fluids"
local Service = require "CamperVanUI/Service"
local Rain = require "CamperVanUI/Rain"
local Updates = require "CamperVanUI/Updates"
CamperVanUIParts = CamperVanUIParts or {}

function CamperVanUIParts.create(vehicle, part)
    -- New and existing trucks start with empty mounting slots, never free items.
    part:setInventoryItem(nil)
    part:setCondition(100)
    part:getModData().CamperVanUIInstalled = false
end

function CamperVanUIParts.init(vehicle, part)
    if part:getItemContainer() then part:getItemContainer():setExplored(true) end
    if not isClient() then
        -- A spawn/repair helper may populate every declared itemType. A mount
        -- explicitly created empty stays empty unless our installation ran.
        -- Missing markers in older saves are ambiguous: retain those items.
        if part:getModData().CamperVanUIInstalled == false and part:getInventoryItem() then
            part:setInventoryItem(nil)
            vehicle:transmitPartItem(part)
            vehicle:updateTotalMass()
        end
        if part == Equipment.part(vehicle, "rain") then Rain.init(vehicle) end
        Rain.reset(vehicle)
        part:getModData().active = false
        part:getModData().pendingMinutes = 0
        vehicle:transmitPartModData(part)
    end
    if not isClient() then Fluids.sync(vehicle) end
    Service.reconcile(vehicle)
    Service.temperature(vehicle)
    Service.publish(vehicle)
    Updates.wake(vehicle)
end

function CamperVanUIParts.access(vehicle, part, player)
    return part:getInventoryItem() ~= nil
        and Service.microwaveAccessible(player, vehicle)
end

function CamperVanUIParts.update(vehicle, part, minutes)
    Service.update(vehicle, part, minutes)
end

function CamperVanUIParts.panelOnly() return false end

function CamperVanUIParts.bedInstall(vehicle, part, player)
    return vehicle:isStopped() and not player:getVehicle()
        and Cargo.canReserve(vehicle, "bed", Equipment.modules.bed.cost)
        and Vehicles.InstallTest.Default(vehicle, part, player)
end

local function patchScripts()
    for scriptName, profile in pairs(Definitions.profiles) do
        local script = getScriptManager():getVehicle(scriptName)
        if script and script:getModel() then
            for _, key in ipairs(Equipment.order) do
                local def = Equipment.modules[key]
                if not (key == "bed" and profile.nativeBeds) and not script:getPartById(def.part) then
                    local container = key == "microwave" and
                        "container { capacity = " .. Equipment.microwaveCapacity .. ", test = CamperVanUIParts.access, }" or ""
                    local itemTypes = table.concat(def.items, ";")
                    if key == "solar" and not getScriptManager():FindItem("PSR.SolarPanel") then
                        -- Retain a nonempty type for native part persistence, but
                        -- no functional panel is supplied without its source mod.
                        itemTypes = "CamperVanUI.SolarCharger"
                    end
                    local update = key == "generator" and "update = CamperVanUIParts.update," or ""
                    script:Load(script:getName(), "{ part " .. def.part .. " { category = nodisplay, area = " .. profile.area .. ", "
                        .. "itemType = " .. itemTypes .. ", " .. container
                        .. " table install { test = CamperVanUIParts.panelOnly, } table uninstall { test = CamperVanUIParts.panelOnly, } "
                        .. " lua { create = CamperVanUIParts.create, init = CamperVanUIParts.init, " .. update .. " } } }")
                end
            end
            for _, id in ipairs(profile.nativeBeds or {}) do
                script:Load(script:getName(), "{ part " .. id .. " { table install { test = CamperVanUIParts.bedInstall, } } }")
            end
            print("[CamperVanUI] Equipment slots added to " .. scriptName)
        end
    end
end
Events.OnGameBoot.Add(patchScripts)
