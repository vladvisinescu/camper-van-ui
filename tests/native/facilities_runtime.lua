-- Manual integration checks for the disposable PZ Testing save only.
-- Copy to UserData/Lua/CVUIFacilitiesRuntime.lua; load with reloadLuaFile using
-- its absolute sandbox path from the debug console (UserData is not require-path).
-- These use real Java items/fluids/vehicles, but inject edge-case fixtures and
-- elapsed samples. They do not replace full UI, streaming or multiplayer tests.
local previousVehicle = CVUIFacilitiesTest and CVUIFacilitiesTest.v
CVUIFacilitiesTest = {}
local T = CVUIFacilitiesTest
T.E = require "CamperVanUI/Equipment"
T.R = require "CamperVanUI/Rain"
T.F = require "CamperVanUI/Fluids"
T.S = require "CamperVanUI/Service"
T.p = getPlayer()
T.v = T.p:getVehicle() or T.p:getNearVehicle() or previousVehicle
if not T.v then
    local iterator, best = getCell():getVehicles():iterator(), 100
    while iterator:hasNext() do
        local v = iterator:next()
        local distance = (v:getX() - T.p:getX())^2 + (v:getY() - T.p:getY())^2
        if v:getScript():getFullName() == "Base.76chevyK20brickingIt" and distance < best then
            T.v, best = v, distance
        end
    end
end
assert(T.v, "Stand beside/in the test camper")
local function copy(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for key, entry in pairs(value) do out[key] = copy(entry) end
    return out
end
local function close(a, b) return math.abs(a - b) < 0.0001 end
function T.log(message) print("[CVUI Native] " .. message) end
function T.rainEdges()
    local v, E, R, F = T.v, T.E, T.R, T.F
    local rp, wp = E.part(v, "rain"), E.part(v, "water")
    local kit, tank = assert(E.installed(v, "rain")), assert(E.installed(v, "water"))
    local fc = tank:getFluidContainer()
    assert(F.waterOnly(fc) or fc:isEmpty(), "Use a water-only fixture")
    local water, tainted = fc:getSpecificFluidAmount(Fluid.Water), fc:getSpecificFluidAmount(Fluid.TaintedWater)
    local kitCondition, tankCondition = kit:getCondition(), tank:getCondition()
    local saved = copy(rp:getModData())
    local function waterAt(amount)
        fc:removeFluid(fc:getAmount()); fc:addFluid(Fluid.Water, amount); F.sync(v)
    end
    local function unchanged()
        local before = fc:getAmount()
        R.update(v, 1); R.update(v, 1)
        assert(close(before, fc:getAmount()), "Blocked equipment produced water")
    end
    local ok, failure = pcall(function()
        waterAt(10); R.setEnabled(v, true)
        kit:setCondition(0)
        assert(R.status(v) == "Damaged"); unchanged()
        assert(T.S.apply(T.p, v, "rain", "disable"), "Cannot disable broken kit")
        kit:setCondition(kitCondition); R.setEnabled(v, true)
        tank:setCondition(0)
        assert(R.status(v) == "Blocked: tank damaged"); unchanged()
        assert(T.S.apply(T.p, v, "rain", "disable"), "Cannot disable with broken tank")
        tank:setCondition(tankCondition); R.setEnabled(v, true)
        wp:setInventoryItem(nil)
        assert(R.status(v) == "Blocked: no tank"); unchanged()
        assert(T.S.apply(T.p, v, "rain", "disable"), "Cannot disable with missing tank")
        wp:setInventoryItem(tank)
        T.log("PASS broken kit/tank, missing tank, safe disable")
        for _, legacy in ipairs({true, false}) do
            rp:getModData().CamperVanUIRain = nil; rp:getModData().deployed = legacy
            R.init(v)
            assert(R.enabled(v) == legacy and rp:getModData().deployed == nil)
            assert(rp:getInventoryItem() == kit and E.reserved(v) == 5)
            R.setEnabled(v, not legacy); rp:getModData().deployed = legacy; R.init(v)
            assert(R.enabled(v) == not legacy, "Legacy state was reapplied")
        end
        T.log("PASS legacy deployed/stowed migration preserves kit/reservation and runs once")
        R.setEnabled(v, true)
        local data = rp:getModData().CamperVanUIRain
        data.previousRate, data.pendingMinutes, data.pendingLitres = 10, 0.09, 0.015
        local before = fc:getAmount()
        R.update(v, 360)
        assert(close(before, fc:getAmount()) and data.previousRate == nil and data.pendingLitres == 0)
        R.update(v, 1)
        assert(close(before, fc:getAmount()), "First post-gap sample produced water")
        assert(R.enabled(v), "Gap cleared opt-in")
        T.log("PASS injected six-hour gap discarded production and pending fraction; first sample fresh")
    end)
    wp:setInventoryItem(tank); kit:setCondition(kitCondition); tank:setCondition(tankCondition)
    for key in pairs(rp:getModData()) do rp:getModData()[key] = nil end
    for key, value in pairs(saved) do rp:getModData()[key] = value end
    fc:removeFluid(fc:getAmount())
    if water > 0 then fc:addFluid(Fluid.Water, water) end
    if tainted > 0 then fc:addFluid(Fluid.TaintedWater, tainted) end
    R.reset(v); F.sync(v)
    assert(ok, failure)
end
function T.waterTransfers()
    local fc = assert(T.F.container(T.v))
    assert(T.F.waterOnly(fc) or fc:isEmpty())
    local water, tainted = fc:getSpecificFluidAmount(Fluid.Water), fc:getSpecificFluidAmount(Fluid.TaintedWater)
    local item = assert(T.p:getInventory():AddItem("Base.WaterBottle"))
    local bottle = assert(item:getFluidContainer())
    local function fill(fluid, amount)
        bottle:removeFluid(bottle:getAmount()); bottle:addFluid(fluid, amount)
    end
    local ok, failure = pcall(function()
        fc:removeFluid(fc:getAmount())
        fill(Fluid.Water, 0.5)
        assert(T.S.apply(T.p, T.v, "water", "fill", item))
        assert(close(fc:getAmount(), 0.5) and bottle:isEmpty() and T.F.clean(fc))
        fill(Fluid.TaintedWater, 0.5)
        assert(T.S.apply(T.p, T.v, "water", "fill", item))
        assert(close(fc:getAmount(), 1) and not T.F.clean(fc))
        assert(T.S.apply(T.p, T.v, "water", "draw", item))
        assert(not T.F.clean(bottle) and close(fc:getAmount() + bottle:getAmount(), 1))
        assert(close(T.E.installed(T.v, "water"):getWeight(), 8 + fc:getAmount()))
        fill(Fluid.Petrol, 0.5)
        local before = fc:getAmount()
        assert(not T.S.apply(T.p, T.v, "water", "fill", item))
        assert(close(fc:getAmount(), before) and close(bottle:getAmount(), 0.5))
        fill(Fluid.Water, 0.9); bottle:addFluid(Fluid.PoisonPotent, 0.00001)
        assert(bottle:contains(Fluid.PoisonPotent), "Poison fixture missing")
        assert(not T.S.apply(T.p, T.v, "water", "fill", item))
        assert(close(fc:getAmount(), before))
        T.log("PASS native clean/tainted transfers both ways, volume conservation, mounted mass, petrol and trace-poison rejection")
    end)
    T.p:getInventory():DoRemoveItem(item)
    fc:removeFluid(fc:getAmount())
    if water > 0 then fc:addFluid(Fluid.Water, water) end
    if tainted > 0 then fc:addFluid(Fluid.TaintedWater, tainted) end
    T.F.sync(T.v)
    assert(ok, failure)
end
function T.washPrepare()
    require "TimedActions/ISCamperEquipment"
    require "TimedActions/ISTimedActionQueue"
    local visual = T.p:getHumanVisual()
    T.washSaved = {body = {}, clothes = {}, water = T.F.container(T.v):copy(), enabled = T.R.enabled(T.v)}
    for i = 0, BloodBodyPartType.MAX:index() - 1 do
        local part = BloodBodyPartType.FromIndex(i)
        T.washSaved.body[i] = {blood = visual:getBlood(part), dirt = visual:getDirt(part)}
        visual:setBlood(part, 0); visual:setDirt(part, 0)
    end
    visual:setDirt(BloodBodyPartType.FromIndex(0), 0.8)
    visual:setBlood(BloodBodyPartType.FromIndex(1), 0.8)
    local worn = T.p:getWornItems()
    for i = 0, worn:size() - 1 do
        local item = worn:get(i):getItem()
        local iv = item:getVisual()
        local entry = {item = item, visual = {}}
        if iv then for j = 0, BloodBodyPartType.MAX:index() - 1 do
            local part = BloodBodyPartType.FromIndex(j)
            entry.visual[j] = {blood = iv:getBlood(part), dirt = iv:getDirt(part)}
        end end
        T.washSaved.clothes[#T.washSaved.clothes + 1] = entry
    end
    local fc = T.F.container(T.v)
    fc:Empty(); fc:addFluid(Fluid.TaintedWater, 1)
    assert(not T.S.apply(T.p, T.v, "water", "wash"), "Insufficient wash succeeded")
    assert(close(fc:getAmount(), 1) and T.F.dirtyParts(T.p) == 2)
    fc:Empty(); fc:addFluid(Fluid.TaintedWater, 10); T.F.sync(T.v)
    T.R.setEnabled(T.v, false)
    T.log("PASS insufficient water leaves both water and skin unchanged; timed wash ready")
end
function T.washQueue()
    assert(T.washSaved, "Prepare the wash fixture first")
    assert(not T.S.reason(T.p, T.v, "water", "wash"))
    ISTimedActionQueue.add(ISCamperEquipment:new(T.p, T.v, "water", "wash"))
    T.log("queued ordinary wash action; instant=" .. tostring(T.p:isTimedActionInstant()))
end
function T.washInterrupt()
    T.washPrepare(); T.washQueue()
    local ticks, callback = 0, nil
    callback = function()
        ticks = ticks + 1
        if ticks == 30 then
            Events.OnTick.Remove(callback)
            setGameSpeed(0)
            T.washCancelled(); T.washRestore()
        end
    end
    Events.OnTick.Add(callback)
    setGameSpeed(1)
end
function T.washCancelled()
    ISTimedActionQueue.clear(T.p)
    assert(close(T.F.container(T.v):getAmount(), 10) and T.F.dirtyParts(T.p) == 2)
    T.log("PASS cancelled timed wash debited no water and cleaned no skin")
end
function T.washFinished()
    assert(close(T.F.container(T.v):getAmount(), 8) and T.F.dirtyParts(T.p) == 0)
    for _, entry in ipairs(T.washSaved.clothes) do
        assert(T.p:getWornItems():contains(entry.item), "Worn item was removed")
        local iv = entry.item:getVisual()
        for i, state in pairs(entry.visual) do
            local part = BloodBodyPartType.FromIndex(i)
            assert(iv:getBlood(part) == state.blood and iv:getDirt(part) == state.dirt)
        end
    end
    assert(not T.S.apply(T.p, T.v, "water", "wash"), "Repeated clean wash was accepted")
    T.log("PASS native timed wash consumed exactly 2 L tainted water; skin clean, worn visuals/items unchanged")
    T.washRestore()
end
function T.washRestore()
    if not T.washSaved then return end
    ISTimedActionQueue.clear(T.p)
    local visual = T.p:getHumanVisual()
    for i, state in pairs(T.washSaved.body) do
        local part = BloodBodyPartType.FromIndex(i)
        visual:setBlood(part, state.blood); visual:setDirt(part, state.dirt)
    end
    T.F.container(T.v):copyFluidsFrom(T.washSaved.water)
    FluidContainer.DisposeContainer(T.washSaved.water)
    T.R.setEnabled(T.v, T.washSaved.enabled)
    T.F.sync(T.v); T.p:resetModelNextFrame(); T.washSaved = nil
end
function T.shelterCandidates()
    local x, y = math.floor(T.v:getX()), math.floor(T.v:getY())
    local room, overhang, roomScore, overhangScore = nil, nil, -1, -1
    for dx = -45, 45 do for dy = -45, 45 do
        local sq = getCell():getGridSquare(x + dx, y + dy, 0)
        if sq and not sq:isOutside() then
            local score = 0
            for xx = -2, 2 do for yy = -3, 3 do
                local near = getCell():getGridSquare(x + dx + xx, y + dy + yy, 0)
                if near and not near:isOutside() and near:isFree(false) then score = score + 1 end
            end end
            if sq:getRoom() and score > roomScore then room, roomScore = sq, score end
            if not sq:getRoom() and score > overhangScore then overhang, overhangScore = sq, score end
        end
    end end
    T.room, T.overhang = room, overhang
    for name, sq in pairs({room = room, overhang = overhang}) do
        T.log(name .. " square=" .. sq:getX() .. "," .. sq:getY() .. " outside=" .. tostring(sq:isOutside()))
    end
end
function T.kitPrepare()
    assert(not T.p:getVehicle(), "Exit before testing outside work")
    require "Vehicles/TimedActions/ISPathFindAction"
    require "TimedActions/ISCamperEquipment"
    require "TimedActions/ISTimedActionQueue"
    T.kitOriginal = assert(T.E.installed(T.v, "rain"))
    T.kitCapacity = T.S.cargo(T.v):getContainerCapacity()
    T.kitCondition = T.kitOriginal:getCondition()
    T.kitOriginal:getModData().CVUINativeTest = "preserve me"
    T.kitOriginal:setCondition(83)
    T.R.setEnabled(T.v, true)
end
function T.kitQueue(operation)
    local item = operation == "install" and T.kitOriginal or nil
    ISTimedActionQueue.add(ISPathFindAction:pathToVehicleArea(T.p, T.v, "TruckBed"))
    ISTimedActionQueue.add(ISCamperEquipment:new(T.p, T.v, "rain", operation, item))
    setGameSpeed(1)
end
function T.kitRemoved()
    assert(not T.E.installed(T.v, "rain") and not T.R.enabled(T.v))
    assert(T.kitOriginal:getContainer() and T.kitOriginal:getCondition() == 83)
    assert(T.S.cargo(T.v):getContainerCapacity() == T.kitCapacity + 5)
    assert(not T.S.apply(T.p, T.v, "rain", "remove"))
    T.log("PASS native timed removal returns original kit once, releases 5 cargo and clears opt-in")
end
function T.fullCargo()
    local cargo = T.S.cargo(T.v):getItemContainer()
    local logs = {}
    while cargo:getCapacityWeight() <= T.kitCapacity do
        assert(#logs < 20, "Unexpected cargo fixture weight")
        logs[#logs + 1] = assert(cargo:AddItem("Base.Log"))
    end
    local contents = cargo:getCapacityWeight()
    local refused = not T.S.apply(T.p, T.v, "rain", "install", T.kitOriginal)
    local unchanged = close(contents, cargo:getCapacityWeight()) and not T.E.installed(T.v, "rain")
        and T.kitOriginal:getContainer() == T.p:getInventory()
    for _, item in ipairs(logs) do cargo:DoRemoveItem(item) end
    assert(refused and unchanged, "Full-cargo install changed equipment or contents")
    T.log("PASS native full-cargo install rejected without consuming kit or moving cargo")
end
function T.kitReinstalled()
    assert(T.E.installed(T.v, "rain") == T.kitOriginal and not T.R.enabled(T.v))
    assert(T.kitOriginal:getCondition() == 83 and T.kitOriginal:getModData().CVUINativeTest == "preserve me")
    for i = 1, 20 do T.S.reconcile(T.v) end
    assert(T.S.cargo(T.v):getContainerCapacity() == T.kitCapacity)
    assert(not T.S.apply(T.p, T.v, "rain", "install", T.kitOriginal))
    T.kitOriginal:getModData().CVUINativeTest = nil
    T.kitOriginal:setCondition(T.kitCondition)
    T.E.part(T.v, "rain"):setCondition(T.kitCondition)
    T.log("PASS native timed reinstall preserves item/condition/metadata, reserves once, starts disabled")
end
function T.streamStart()
    assert(not T.p:getVehicle(), "Exit before the streaming fixture")
    assert(T.E.installed(T.v, "rain") and T.F.container(T.v))
    local sq = T.v:getSquare()
    local state = {phase = "leaving", x = sq:getX(), y = sq:getY(), z = sq:getZ(),
        homeX = T.p:getX(), homeY = T.p:getY(), homeZ = T.p:getZ(),
        enabled = T.R.enabled(T.v), ticks = 0}
    T.stream = state
    T.v:getModData().CVUINativeStreamTest = true
    T.R.setEnabled(T.v, true)
    local climate = getClimateManager()
    climate:getClimateFloat(ClimateManager.FLOAT_PRECIPITATION_INTENSITY):setAdminValue(1)
    climate:getClimateFloat(ClimateManager.FLOAT_PRECIPITATION_INTENSITY):setEnableAdmin(true)
    climate:getClimateBool(ClimateManager.BOOL_IS_SNOW):setAdminValue(false)
    climate:getClimateBool(ClimateManager.BOOL_IS_SNOW):setEnableAdmin(true)
    state.callback = function()
        state.ticks = state.ticks + 1
        if state.ticks % 30 ~= 0 then return end
        if state.phase == "leaving" and not getCell():getGridSquare(state.x, state.y, state.z) then
            state.amount = T.F.container(T.v):getAmount()
            state.age = getGameTime():getWorldAgeHours()
            state.phase = "away"
            T.log("stream unloaded; amount=" .. state.amount .. " rain=" .. RainManager.getRainIntensity())
        elseif state.phase == "away" and getGameTime():getWorldAgeHours() - state.age >= 0.15 then
            state.phase = "returning"
            T.p:teleportTo(state.homeX, state.homeY, state.homeZ)
        elseif state.phase == "returning" then
            local iterator = getCell():getVehicles():iterator()
            while iterator:hasNext() do
                local v = iterator:next()
                if v:getModData().CVUINativeStreamTest and v:getSquare() then
                    Events.OnTick.Remove(state.callback); setGameSpeed(0)
                    local amount, enabled = T.F.container(v):getAmount(), T.R.enabled(v)
                    v:getModData().CVUINativeStreamTest = nil
                    T.v = v; T.R.setEnabled(v, state.enabled)
                    T.streamWeatherStop()
                    T.log("stream returned; amount=" .. amount .. " gapMinutes="
                        .. ((getGameTime():getWorldAgeHours() - state.age) * 60))
                    assert(close(amount, state.amount) and enabled, "Streaming credited offline rain or lost opt-in")
                    T.log("PASS actual vehicle unload/reload preserves litres and opt-in without catch-up")
                    return
                end
            end
        end
        if state.ticks >= 3600 then
            Events.OnTick.Remove(state.callback); setGameSpeed(0); T.streamWeatherStop()
            T.log("stream fixture timed out in phase " .. state.phase .. "; check manually")
        end
    end
    Events.OnTick.Add(state.callback)
    T.p:teleportTo(state.homeX + 500, state.homeY + 500, state.homeZ)
    setGameSpeed(4)
end
function T.streamWeatherStop()
    local climate = getClimateManager()
    climate:getClimateFloat(ClimateManager.FLOAT_PRECIPITATION_INTENSITY):setEnableAdmin(false)
    climate:getClimateBool(ClimateManager.BOOL_IS_SNOW):setEnableAdmin(false)
end
T.log("facilities helper ready; diagnostic fixtures only")
