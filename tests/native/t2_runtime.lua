-- Disposable T2 fixture only. Never package/deploy with the vehicle payload.
require 'ISUI/ISPanel'
local T2=require 'CVUIT2/Vehicle'
local Equipment=require 'CamperVanUI/Equipment'
local Cargo=require 'CamperVanUI/Cargo'
local Service=require 'CamperVanUI/Service'
local Window=require 'CamperVanUI/Window'
local T={world='CVUIT2_20261029_Run1',sequence=''}
local function log(s) print('[CVUIT2 Native] '..s) end
local function write(name,text,append)
    local w=getFileWriter(name,true,append or false)
    if w then w:write(text..'\n');w:close() end
end
local function near(area)
    local p,v=T.player,T.vehicle
    if p:getVehicle() then p:getVehicle():exit(p);p:setVehicle(nil) end
    local center=assert(v:getAreaCenter(area))
    p:teleportTo(center:getX(),center:getY(),v:getZ())
    p:setX(center:getX());p:setY(center:getY());p:setLastX(center:getX());p:setLastY(center:getY())
end
local function show(view)
    if not Window.instances[0] then Window.toggle(T.player,T.vehicle) end
    local w=assert(Window.instances[0]);w:inspect(view or 'overview')
end
local function prepare()
    local p=getPlayer();if not p then return end
    T.player=p
    local vehicles=getCell():getVehicles():iterator()
    while vehicles:hasNext() do
        local candidate=vehicles:next()
        if T2.matches(candidate) and candidate:getModData().CVUIT2NativeWorld==T.world then T.vehicle=candidate;break end
    end
    local state=ModData.getOrCreate('CVUIT2NativeFixture')
    if not T.vehicle and state.spawned then return end
    if not T.vehicle then
        if p:getVehicle() then p:getVehicle():exit(p);p:setVehicle(nil) end
        local square=getCell():getGridSquare(math.floor(p:getX())+7,math.floor(p:getY()),0)
        assert(square and square:isOutside(),'Expected loaded outdoor fixture square')
        local v=assert(addVehicleDebug(T2.scriptName,IsoDirections.N,0,square),'Native vehicle spawn failed')
        T.vehicle=v;v:getModData().CVUIT2NativeWorld=T.world;state.spawned=true
        v:repair()
        for _,key in ipairs(Equipment.order) do
            local part=assert(Equipment.part(v,key),'Camper mount missing: '..key)
            part:setInventoryItem(nil);part:getModData().CamperVanUIInstalled=false
            part:getModData().active=false
        end
        for i=0,v:getPartCount()-1 do
            local part=v:getPartByIndex(i)
            if part:getDoor() then part:getDoor():setLocked(false);part:getDoor():setOpen(false) end
        end
        Cargo.reconcile(v)
        local key=v:createVehicleKey();if key then p:getInventory():AddItem(key) end
        log('SPAWNED '..T2.scriptName..' x='..v:getX()..' y='..v:getY())
    end
    p:setGodMod(true);p:setGhostMode(true)
    if not state.prepared then
        near('SeatFrontLeft');getGameTime():setTimeOfDay(12);state.prepared=true
    end
    T.ready=true;setGameSpeed(0);log('READY exact disposable world '..T.world)
end
local function status()
    local p,v=T.player,T.vehicle
    local parts={}
    for _,id in ipairs({'Engine','Battery','DoorFrontLeft','DoorFrontRight','DoorMiddleRight','DoorRear',T2.awningPart,
        'Windshield','WindowFrontLeft','CVUIT2WindowMiddleRight','CVUIBed','CVUIMicrowave','CVUIBattery'}) do
        local part=v:getPartById(id)
        local item=part and part:getInventoryItem()
        parts[#parts+1]=id..'='..tostring(item and item:getFullType())..':'..tostring(part and part:getCondition())
            ..':'..tostring(part and part:getDoor() and part:getDoor():isOpen())
    end
    local microwave=Equipment.part(v,'microwave')
    local battery=Equipment.installed(v,'battery')
    local container=microwave and microwave:getItemContainer()
    local food=container and not container:isEmpty() and container:getItems():get(0)
    local w=Window.instances[0]
    local s='sequence='..T.sequence..' vehicle='..v:getId()..' x='..v:getX()..' y='..v:getY()
        ..' player='..p:getX()..','..p:getY()..' seat='..v:getSeat(p)
        ..' speed='..v:getCurrentSpeedKmHour()..' engine='..tostring(v:isEngineRunning())
        ..' operational='..tostring(v:isOperational())..' view='..tostring(w and w.view)
        ..' cargo='..tostring(Cargo.part(v):getContainerCapacity())..' reserved='..Equipment.reserved(v)
        ..' heating='..tostring(microwave and microwave:getModData().active)
        ..' remaining='..tostring(microwave and microwave:getModData().remaining)
        ..' battery='..tostring(battery and battery:getCurrentUsesFloat())
        ..' foodHeat='..tostring(food and food:getHeat())..' asleep='..tostring(p:isAsleep())
        ..' parts='..table.concat(parts,';')
    write('CVUIT2-response.txt',s)
    if s~=T.last then T.last=s;write('CVUIT2-evidence.txt',tostring(getTimestampMs())..' '..s,true);log(s) end
end
local commands={}
function commands.run() setGameSpeed(1) end
function commands.pause() setGameSpeed(0) end
function commands.status() end
function commands.driver() near('SeatFrontLeft');ISVehicleMenu.onEnter(T.player,T.vehicle,0);setGameSpeed(1) end
function commands.passenger() near('SeatFrontRight');ISVehicleMenu.onEnter(T.player,T.vehicle,1);setGameSpeed(1) end
function commands.camper() near('SeatRearRight');ISVehicleMenu.onEnter(T.player,T.vehicle,2);setGameSpeed(1) end
function commands.radial() ISVehicleMenu.showRadialMenuOutside(T.player) end
function commands.left() near('SeatFrontLeft') end
function commands.right() near('SeatFrontRight') end
function commands.rear() near('SeatRearRight') end
function commands.cargo() near('TruckBed') end
function commands.overview() show() end
function commands.bed() show('bed') end
function commands.microwave() show('microwave') end
function commands.battery() show('battery') end
function commands.equipment() show('equipment') end
function commands.supplies()
    local inventory=T.player:getInventory()
    for _,id in ipairs({'Base.Mattress','Base.Mov_Microwave','Base.CarBattery3','Base.Screwdriver','Base.RippedSheets'}) do
        if not inventory:containsTypeRecurse(id) then inventory:AddItem(assert(instanceItem(id))) end
    end
    local item=Equipment.findItem(T.player,'battery');if item then item:setUsedDelta(1) end
end
function commands.food()
    local container=assert(Equipment.part(T.vehicle,'microwave'):getItemContainer())
    if container:isEmpty() then container:AddItem('Base.Apple') end
end
function commands.sleepy()
    local p=T.player;p:getStats():set(CharacterStat.FATIGUE,.9);p:getStats():set(CharacterStat.PANIC,0)
    p:setLastHourSleeped(p:getHoursSurvived()-3)
end
function commands.wake() T.player:setAsleep(false);UIManager.FadeIn(0,1);setGameSpeed(0) end
function commands.fast() setGameSpeed(4) end
function commands.day() getGameTime():setTimeOfDay(12) end
function commands.night() getGameTime():setTimeOfDay(23) end
function commands.lights() T.vehicle:setHeadlightsOn(not T.vehicle:getHeadlightsOn()) end
function commands.openall()
    for _,id in ipairs({'DoorFrontLeft','DoorFrontRight','DoorMiddleRight','DoorRear'}) do
        local part=T.vehicle:getPartById(id);part:getDoor():setOpen(true);T.vehicle:playPartAnim(part,'Open')
    end
    setGameSpeed(1)
end
function commands.closeall()
    for _,id in ipairs({'DoorFrontLeft','DoorFrontRight','DoorMiddleRight','DoorRear'}) do
        local part=T.vehicle:getPartById(id);part:getDoor():setOpen(false);T.vehicle:playPartAnim(part,'Close')
    end
    setGameSpeed(1)
end
function commands.breakglass()
    local part=T.vehicle:getPartById('WindowFrontLeft');T.glassItem=part:getInventoryItem();part:setCondition(0)
end
function commands.restoreglass()
    local part=T.vehicle:getPartById('WindowFrontLeft')
    if T.glassItem then part:setInventoryItem(T.glassItem);part:setCondition(100) end
end
function commands.extend() assert(CVUIT2Awning.apply(T.player,T.vehicle,true));setGameSpeed(1) end
function commands.stow() assert(CVUIT2Awning.apply(T.player,T.vehicle,false));setGameSpeed(1) end
function commands.diagnose()
    local v=T.vehicle
    log('DIAG skin='..v:getSkinIndex()..' skinCount='..v:getScript():getSkinCount()
        ..' tracked='..tostring(CVUIT2Parts.tracked()[v]))
    for _,entry in ipairs(T2.models) do
        local part=v:getPartById(entry[1])
        log('MODEL '..entry[1]..' item='..tostring(part:getInventoryItem()))
    end
end
function commands.showmodels()
    local v=T.vehicle
    for i=0,v:getPartCount()-1 do v:getPartByIndex(i):setAllModelsVisible(true) end
end
Events.OnGameStart.Add(function()
    if getWorld():getWorld()~=T.world then return end
    local panel=ISPanel:new(0,0,1,1);panel.background=false
    function panel:update()
        if self.failed or self.nextPoll and getTimestampMs()<self.nextPoll then return end
        self.nextPoll=getTimestampMs()+500
        if not self.waitUntil then self.waitUntil=getTimestampMs()+3000;return end
        if getTimestampMs()<self.waitUntil then return end
        local ok,err=pcall(function()
            if not T.ready then prepare() end
            if not T.ready then return end
            local r=getFileReader('CVUIT2-request.txt',true)
            local request=r and r:readLine();if r then r:close() end
            if request and request~=T.sequence then
                T.sequence=request
                local name=request:match('^%d+:(%a+)$');assert(commands[name],'Unknown fixed fixture command')
                commands[name]()
            end
            status()
        end)
        if not ok then self.failed=true;log('FAILED '..tostring(err));write('CVUIT2-response.txt','FAILED '..tostring(err));setGameSpeed(0) end
    end
    panel:initialise();panel:addToUIManager()
    panel.javaObject:setConsumeMouseEvents(false);panel.javaObject:setIgnoreLossControl(true)
end)
