-- Manual diagnostic helper for the isolated PZ Testing installation only.
-- Copy to that installation's UserData/Lua and load from its debug console.
-- Never include this file in the mod payload or run it in a gameplay save.
CVUIRainTest = {}
local T = CVUIRainTest
T.E = require "CamperVanUI/Equipment"
T.R = require "CamperVanUI/Rain"
T.F = require "CamperVanUI/Fluids"
T.S = require "CamperVanUI/Service"
T.p = getPlayer()
function T.find()
    T.v = T.p:getVehicle() or T.p:getNearVehicle()
    return T.v
end
function T.spawn()
    assert(T.p:getSquare():isOutside(), "Walk outside before spawning the test truck")
    T.v = assert(addVehicle("Base.76chevyK20brickingIt", T.p:getX(), T.p:getY(), T.p:getZ()))
    T.v:repair()
    T.p:getInventory():AddItem(T.v:createVehicleKey())
    print("[CVUI Test] spawned " .. T.v:getScript():getFullName())
end
function T.mount(key)
    assert(T.v and not T.p:getVehicle(), "Stand outside the test truck")
    require "Vehicles/TimedActions/ISPathFindAction"
    require "TimedActions/ISCamperEquipment"
    require "TimedActions/ISTimedActionQueue"
    local item = assert(T.E.findItem(T.p, key), "Missing installation item")
    ISTimedActionQueue.add(ISPathFindAction:pathToVehicleArea(T.p, T.v, "TruckBed"))
    ISTimedActionQueue.add(ISCamperEquipment:new(T.p, T.v, key, "install", item))
end
function T.enter()
    require "Vehicles/ISUI/ISVehicleMenu"
    ISVehicleMenu.processEnter(T.p, T.v, 0)
end
function T.supplies()
    T.p:setGodMod(true)
    for _, id in ipairs({"Base.Screwdriver", "CamperVanUI.WaterTank", "CamperVanUI.RainCollector"}) do
        if not T.p:getInventory():containsTypeRecurse(id) then T.p:getInventory():AddItem(id) end
    end
    if T.p:getPerkLevel(Perks.Mechanics) < 2 then T.p:getXp():AddXP(Perks.Mechanics, 1000) end
    print("[CVUI Test] Mechanics=" .. T.p:getPerkLevel(Perks.Mechanics))
end
function T.weather(intensity)
    local c = getClimateManager()
    local rain = c:getClimateFloat(ClimateManager.FLOAT_PRECIPITATION_INTENSITY)
    rain:setAdminValue(intensity)
    rain:setEnableAdmin(true)
    local snow = c:getClimateBool(ClimateManager.BOOL_IS_SNOW)
    snow:setAdminValue(false)
    snow:setEnableAdmin(true)
end
function T.report()
    local v = assert(T.v or T.find(), "No marked test vehicle loaded")
    local item = T.E.installed(v, "water")
    local fc = item and item:getFluidContainer()
    print("[CVUI Test] status=" .. T.R.status(v) .. " enabled=" .. tostring(T.R.enabled(v))
        .. " outside=" .. tostring(v:getSquare() and v:getSquare():isOutside())
        .. " speed=" .. tostring(v:getCurrentSpeedKmHour()) .. " rain=" .. tostring(RainManager.getRainIntensity())
        .. " age=" .. tostring(getGameTime():getWorldAgeHours())
        .. " litres=" .. tostring(fc and fc:getAmount()) .. " clean=" .. tostring(fc and T.F.clean(fc))
        .. " tankWeight=" .. tostring(item and item:getWeight()) .. " reserved=" .. T.E.reserved(v))
end
function T.observe()
    if not T.v or not T.E.installed(T.v, "water") then return end
    T.report()
end
function T.watch()
    Events.EveryOneMinute.Remove(T.observe)
    Events.EveryOneMinute.Add(T.observe)
end
function T.stop()
    Events.EveryOneMinute.Remove(T.observe)
    local c = getClimateManager()
    c:getClimateFloat(ClimateManager.FLOAT_PRECIPITATION_INTENSITY):setEnableAdmin(false)
    c:getClimateBool(ClimateManager.BOOL_IS_SNOW):setEnableAdmin(false)
end
T.find()
print("[CVUI Test] native rain helper loaded")
