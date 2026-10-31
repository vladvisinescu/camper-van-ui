-- Only copied to a new private profile. Never ship with runtime payloads.
require 'ISUI/ISPanel'
local API=require 'CamperVanUI_APIClient'
local E=require 'CamperVanUI/Equipment'
local S=require 'CamperVanUI/Service'
local A=require 'CamperVanUI/Access'
local D=require 'CamperVanUI/Definitions'
local C=require 'CamperVanUI/Cargo'
local function log(s)
    print('[CVUI Closeout] '..s)
    local w=getFileWriter('CVUI-closeout-results.txt',true,true);w:write(s..'\n');w:close()
end
local function eq(a,b) assert(math.abs(a-b)<.0001,tostring(a)..' ~= '..tostring(b)) end
local function near(p,v)
    if p:getVehicle() then p:getVehicle():exit(p);p:setVehicle(nil) end
    local q=assert(v:getAreaCenter('TruckBed'))
    p:teleportTo(q:getX(),q:getY(),v:getZ());p:setX(q:getX());p:setY(q:getY());p:setZ(v:getZ())
    p:setLastX(q:getX());p:setLastY(q:getY())
end
local function run()
    local p=getPlayer();assert(p)
    p:setGodMod(true);p:setGhostMode(true)
    local v
    local vehicles=getCell():getVehicles():iterator()
    while vehicles:hasNext() do
        local candidate=vehicles:next()
        if candidate:getModData().CVUICloseout then v=candidate;break end
    end
    if v then
        near(p,v)
        local b=assert(E.installed(v,'battery'));local t=assert(E.installed(v,'water'))
        local originalZ=p:getZ();local capacity=C.part(v):getContainerCapacity()
        for _,height in ipairs({math.floor(v:getZ())+1,math.floor(v:getZ())-1}) do
            p:setZ(height)
            assert(not A.near(p,v) and not S.microwaveAccessible(p,v))
            assert(not S.apply(p,v,'battery','remove') and E.installed(v,'battery')==b)
            assert(C.part(v):getContainerCapacity()==capacity and not API.getTelemetry(p,v))
        end
        p:setZ(math.floor(v:getZ())+.8);assert(A.near(p,v),'same-floor fractional access rejected')
        p:setZ(originalZ)
        log('PASS COD-209 native floors above/below, fractional same-floor access and mutation-free removal rejection')
        assert(b:getFullType()=='CVUICloseout.Battery' and t:getFullType()=='CVUICloseout.Tank')
        local establishing = not v:getModData().closeoutBatteryId
        if establishing then
            -- A failed observation after the completed round trip is not replayed.
            v:getModData().closeoutBatteryId=b:getID();v:getModData().closeoutTankId=t:getID()
            log('CHECKPOINT prior observed installation/removal retained; preparing explicit identity baseline without replay')
        end
        assert(b:getID()==v:getModData().closeoutBatteryId,'battery ID changed across native save')
        assert(t:getID()==v:getModData().closeoutTankId,'tank ID changed across native save')
        assert(b:getCondition()==63 and t:getCondition()==72);eq(b:getCurrentUsesFloat(),.37);eq(t:getWeight(),17)
        eq(t:getFluidContainer():getSpecificFluidAmount(Fluid.TaintedWater),3)
        local snapshot=assert(API.getTelemetry(p,v));eq(snapshot.water.amount,3)
        assert(not snapshot.water.clean);eq(snapshot.charge,.37)
        log('PASS native save/reload: registered condition/charge/tainted fluid, dry mass and VanSeats cargo retained')
        if establishing then log('PENDING cross-boot item IDs: baseline established this boot')
        else log('PASS native save/reload: original registered battery and tank IDs retained') end
        log('OBSERVE loaded membership='..tostring(getCell():getVehicles():contains(v))..' movingObjectIndex='..tostring(v:getMovingObjectIndex()))
        return
    end
    local q
    for dx=7,25,3 do
        local sq=getCell():getGridSquare(math.floor(p:getX())+dx,math.floor(p:getY()),0)
        if sq and sq:isOutside() and sq:isFree(false) then q=sq;break end
    end
    assert(q,'No loaded outdoor fixture square')
    v=assert(addVehicleDebug('Base.VanSeats',IsoDirections.N,0,q));v:repair();v:getModData().CVUICloseout=true
    for i=0,v:getPartCount()-1 do local part=v:getPartByIndex(i);if part:getDoor() then part:getDoor():setLocked(false);part:getDoor():setOpen(false) end end
    assert(D.profile(v),'registered profile missing native contract')
    assert(v:getScript():getPassengerIndex('FrontLeft')==0 and v:getScript():getPassengerIndex('RearRight')==3 and v:getScript():getPassengerIndex('MiddleRight')==5)
    for _,key in ipairs(E.order) do local part=assert(E.part(v,key));part:setInventoryItem(nil);part:getModData().CamperVanUIInstalled=false;part:getModData().active=false end
    C.reconcile(v);near(p,v)
    p:getInventory():AddItem('Base.Screwdriver')
    p:getXp():AddXP(Perks.Mechanics,10000)
    local battery=p:getInventory():AddItem('CVUICloseout.Battery');battery:setCondition(63);battery:setUsedDelta(.37)
    local filled=p:getInventory():AddItem('CVUICloseout.Tank');filled:getFluidContainer():addFluid(Fluid.Water,1)
    local empty=p:getInventory():AddItem('CVUICloseout.Tank');empty:setCondition(72)
    assert(E.findItem(p,'water')~=filled,'filled tank selected')
    -- Use an empty inventory fixture tank after verifying the actual selector rejects filled tanks.
    assert(E.accepts('water',empty) and empty:getFluidContainer():isEmpty())
    local before=C.part(v):getContainerCapacity()
    local z=p:getZ();p:setZ(z+1)
    assert(A.outsideReason(p,v) and not S.microwaveAccessible(p,v))
    assert(not S.apply(p,v,'battery','install',battery))
    assert(battery:getContainer()==p:getInventory() and C.part(v):getContainerCapacity()==before)
    assert(not API.getTelemetry(p,v));p:setZ(z)
    log('PASS COD-209 native cross-floor access/telemetry/install rejection without item/cargo changes')
    local reason=S.reason(p,v,'battery','install',battery);assert(not reason,tostring(reason))
    assert(S.apply(p,v,'battery','install',battery));assert(E.installed(v,'battery')==battery)
    assert(S.apply(p,v,'water','install',empty));assert(E.installed(v,'water')==empty)
    assert(filled:getFluidContainer():getAmount()==1)
    log('PASS COD-209 filled-tank bypass; compatible native battery/tank installation retains objects and condition')
    assert(S.apply(p,v,'battery','remove'));assert(battery:getContainer()==p:getInventory() or battery:getContainer()==C.part(v):getItemContainer())
    eq(battery:getCurrentUsesFloat(),.37);assert(battery:getCondition()==63)
    if battery:getContainer()~=p:getInventory() then battery:getContainer():DoRemoveItem(battery);p:getInventory():AddItem(battery) end
    assert(S.apply(p,v,'battery','install',battery))
    eq(empty:getWeight(),14)
    empty:getFluidContainer():addFluid(Fluid.TaintedWater,3);require('CamperVanUI/Fluids').sync(v);eq(empty:getWeight(),17)
    assert(not S.apply(p,v,'water','remove'),'filled installed tank removed')
    local s=assert(API.getTelemetry(p,v));eq(s.charge,.37);eq(s.water.amount,3);assert(not s.water.clean)
    v:getModData().closeoutBatteryId=battery:getID();v:getModData().closeoutTankId=empty:getID()
    log('PASS registered item removal/reinstall, battery charge, tainted fluid and filled-removal rejection; awaiting native save/reload')
end
Events.OnGameStart.Add(function()
    if getWorld():getWorld()~='CVUI_Closeout_20261031' then return end
    local panel=ISPanel:new(0,0,1,1)
    function panel:update()
        if self.done then return end
        if not self.at then self.at=getTimestampMs()+3000;return end
        if getTimestampMs()<self.at then return end
        self.done=true
        local ok,err=pcall(run)
        if not ok then log('FAIL '..tostring(err)) end
        setGameSpeed(0)
    end
    panel:initialise();panel:addToUIManager();panel.javaObject:setConsumeMouseEvents(false);panel.javaObject:setIgnoreLossControl(true)
end)
