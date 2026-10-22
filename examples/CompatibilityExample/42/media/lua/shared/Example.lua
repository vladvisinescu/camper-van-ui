-- Contract example: a companion vehicle mod must supply these exact assets.
-- Missing assets reject registration; this example does not invent a vehicle.
local api = require "CamperVanUI_API"
Events.OnGameBoot.Add(function()
    if api.hasCapability("profiles.register") then
        local ok,reason=api.registerProfile("CompatibilityExample.camper","Example.Camper",{
            name="Example Camper",cargoPart="Trunk",area="TruckBed",door="TrunkDoor",rear={"RearLeft"},
        })
        if not ok then print("[CompatibilityExample] Profile unavailable: "..tostring(reason)) end
    end
    if api.hasCapability("items.register") then
        local ok,reason=api.registerCompatibleItem("CompatibilityExample.panel","solar","Example.SolarPanel")
        if not ok then print("[CompatibilityExample] Item unavailable: "..tostring(reason)) end
    end
end)
