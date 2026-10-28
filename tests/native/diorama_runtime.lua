-- Private disposable-world fixture. Never deploy with common/42.
require 'ISUI/ISPanel'
local Window=require 'CamperVanUI/Window'
local Sleep=require 'CamperVanUI/Room/SleepView'
local Equipment=require 'CamperVanUI/Equipment'
local Service=require 'CamperVanUI/Service'
local Cargo=require 'CamperVanUI/Cargo'
local Access=require 'CamperVanUI/Access'
local T={world='CVUIDiorama_20261028_Run2',sequence='',callbacks=0}
local originalUpdate=CamperVanUIParts.update
function CamperVanUIParts.update(v,part,minutes)
    T.callbacks=T.callbacks+1;T.callbackMinutes=minutes
    return originalUpdate(v,part,minutes)
end
local function log(text) print('[CVUI Diorama Native] '..text) end
local function status()
    local p,v=T.player,T.vehicle
    local active=Equipment.part(v,'microwave'):getModData().active==true
    if T.wasActive and not active then setGameSpeed(0);log('Automatic cutoff observed; paused for evidence') end
    T.wasActive=active
    local part=Equipment.part(v,'microwave')
    local item=part:getInventoryItem()
    local cargo=Cargo.part(v)
    local queue=ISTimedActionQueue.getTimedActionQueue(p).queue
    local w=Window.instances[0]
    local container=part:getItemContainer()
    local food=container and not container:isEmpty() and container:getItems():get(0)
    local text='window='..tostring(w~=nil)..' view='..tostring(w and w.view)
        ..' inside='..tostring(p:getVehicle()==v)..' access='..tostring(Access.outsideReason(p,v) or 'OK')
        ..' microwave='..tostring(Equipment.installed(v,'microwave')~=nil)
        ..' itemId='..tostring(item and item:getID())..' cargo='..tostring(cargo:getContainerCapacity())
        ..' base='..tostring(Cargo.base(cargo))..' reserved='..tostring(Cargo.reserved(v,cargo))
        ..' carriedMicrowave='..tostring(Equipment.findItem(p,'microwave')~=nil)
        ..' playerMatch='..tostring(p==getSpecificPlayer(0))
        ..' pos='..tostring(p:getX())..','..tostring(p:getY())
        ..' hours='..tostring(p:getHoursSurvived())..' lastSleep='..tostring(p:getLastHourSleeped())
        ..' queue='..tostring(#queue)..' active='..tostring(part:getModData().active)
        ..' callback='..tostring(Equipment.part(v,'generator'):getLuaFunction('update'))
        ..' needsUpdate='..tostring(v:needPartsUpdate())
        ..' callbacks='..tostring(T.callbacks)..' callbackMinutes='..tostring(T.callbackMinutes)
        ..' age='..tostring(getGameTime():getWorldAgeHours())
        ..' remaining='..tostring(part:getModData().remaining)
        ..' temperature='..tostring(container and container:getCustomTemperature())
        ..' battery='..tostring(Equipment.installed(v,'battery'):getCurrentUsesFloat())
        ..' translation='..tostring(getText('IGUI_VehiclePartmicrowave'))
        ..' food='..tostring(food and food:getFullType())..' heat='..tostring(food and food:getHeat())
        ..' asleep='..tostring(p:isAsleep())..' modal='..tostring(getPlayerData(0).vehicleSleepModal~=nil)
        ..' sleepView='..tostring(Sleep.instances[0] and Sleep.instances[0].showing==true)
    local writer=getFileWriter('CVUIDiorama-response.txt',true,false)
    if writer then writer:write(text..'\n');writer:close() end
    if T.last~=text then
        T.last=text;log(text)
        local journal=getFileWriter('CVUIDiorama-evidence.txt',true,true)
        if journal then journal:write(tostring(getTimestampMs())..' '..text..'\n');journal:close() end
    end
end
local function show(view)
    if not Window.instances[0] then Window.toggle(T.player,T.vehicle) end
    local w=assert(Window.instances[0]);w:inspect(view or 'overview');return w
end
local function inside()
    local p,v=T.player,T.vehicle
    if p:getVehicle() then p:getVehicle():exit(p) end
    local rear=v:getScript():getPassengerIndex('CVUICamperRear')
    assert(v:enter(rear,p));p:setVehicle(v)
    show()
end
local function prepare()
    T.player=getPlayer();local p=T.player
    p:setGodMod(false);p:setGhostMode(true)
    p:getStats():set(CharacterStat.FATIGUE,.8)
    local v=p:getVehicle()
    if not v then
        -- B42.21 returns java.util.Set, despite the older installed Lua example.
        local iterator=getCell():getVehicles():iterator()
        while iterator:hasNext() do
            local candidate=iterator:next()
            local script=candidate and candidate:getScript()
            if script and script:getFullName()=='Base.76chevyK20brickingIt'
                and math.abs(candidate:getX()-p:getX())+math.abs(candidate:getY()-p:getY())<30 then v=candidate;break end
        end
    end
    -- Loaded vehicles arrive after the first UI update when reloading outside.
    if not v or v:getScript():getFullName()~='Base.76chevyK20brickingIt' then return end
    T.vehicle=v
    if not v:getModData().CVUIDioramaFixture then
        for _,key in ipairs(Equipment.order) do
            local part=assert(Equipment.part(v,key))
            part:setInventoryItem(nil);part:getModData().CamperVanUIInstalled=false
            part:getModData().active=false
        end
        for key,fullType in pairs({bed='Base.Mattress',battery='Base.CarBattery3'}) do
            local part=Equipment.part(v,key);local item=assert(instanceItem(fullType))
            if key=='battery' then item:setUsedDelta(1) end
            part:setInventoryItem(item);part:getModData().CamperVanUIInstalled=true
        end
        p:getInventory():AddItem('Base.Mov_Microwave');p:getInventory():AddItem('Base.Screwdriver')
        local door=v:getPartById('TrunkDoor')
        if door and door:getDoor() then door:getDoor():setLocked(false) end
        Service.reconcile(v)
        v:getModData().CVUIDioramaFixture=true
        log('Prepared bed/battery/items only; microwave must use ordinary UI timed install')
    else log('Reopened existing fixture without resetting equipment or capacity') end
    inside();setGameSpeed(0);T.started=true;status()
end
local commands={}
function commands.overview() show() end
function commands.microwave() show('microwave') end
function commands.bed() show('bed') end
function commands.equipment() show('equipment') end
function commands.inside() inside() end
function commands.outside()
    local p,v=T.player,T.vehicle
    if p:getVehicle() then p:getVehicle():exit(p) end
    p:setVehicle(nil)
    local center=assert(v:getAreaCenter('TruckBed'))
    p:teleportTo(center:getX(),center:getY(),v:getZ())
    -- B42 teleportTo floors x/y; preserve the actual narrow access-area center.
    p:setX(center:getX());p:setY(center:getY())
    p:setLastX(center:getX());p:setLastY(center:getY())
    show('microwave')
end
function commands.supplies()
    local inventory=T.player:getInventory()
    if not Equipment.findItem(T.player,'microwave') and not Equipment.installed(T.vehicle,'microwave') then
        assert(inventory:AddItem(assert(instanceItem('Base.Mov_Microwave'))))
    end
    if not inventory:containsTypeRecurse('Base.Screwdriver') then
        assert(inventory:AddItem(assert(instanceItem('Base.Screwdriver'))))
    end
    log('supplies: main inventory item count='..inventory:getItems():size())
end
function commands.run() setGameSpeed(1) end
function commands.pause() setGameSpeed(0) end
function commands.clearspace()
    local container=Cargo.part(T.vehicle):getItemContainer()
    while not container:isEmpty() and container:getCapacityWeight()>65 do
        local item=container:getItems():get(0)
        container:DoRemoveItem(item);T.player:getInventory():AddItem(item)
    end
    log('Moved fixture cargo into main inventory; no item deletion')
    show('microwave')
end
function commands.sleeptime() T.waitSleep=true;setGameSpeed(4) end
function commands.food()
    local part=Equipment.part(T.vehicle,'microwave')
    assert(Equipment.installed(T.vehicle,'microwave'),'Install microwave first')
    local container=assert(part:getItemContainer())
    if container:isEmpty() then container:AddItem('Base.Apple') end
    show('microwave')
end
function commands.emptyfood()
    local container=Equipment.part(T.vehicle,'microwave'):getItemContainer()
    assert(not Equipment.part(T.vehicle,'microwave'):getModData().active,'Stop first')
    while container and not container:isEmpty() do
        local item=container:getItems():get(0);container:DoRemoveItem(item);T.player:getInventory():AddItem(item)
    end
    show('microwave')
end
function commands.wake() T.player:setAsleep(false);UIManager.FadeIn(0,1);setGameSpeed(0) end
function commands.status() end
Events.OnGameStart.Add(function()
    if getWorld():getWorld()~=T.world then return end
    local panel=ISPanel:new(0,0,1,1);panel.background=false
    function panel:update()
        if self.failed then return end
        if self.nextPoll and getTimestampMs()<self.nextPoll then return end
        self.nextPoll=getTimestampMs()+250
        if not self.readyAfter then self.readyAfter=getTimestampMs()+2000;return end
        if getTimestampMs()<self.readyAfter then return end
        local ok,err=pcall(function()
            if not T.started then prepare() end
            if not T.started then return end
            local reader=getFileReader('CVUIDiorama-request.txt',true)
            local request=reader and reader:readLine();if reader then reader:close() end
            if request and request~=T.sequence then
                T.sequence=request
                local command=request:match('^%d+:(%a+)$')
                assert(commands[command],'Unknown fixed command');commands[command]()
            end
            if T.waitSleep and T.player:getHoursSurvived()-T.player:getLastHourSleeped()>1.05 then
                T.waitSleep=false;T.player:getStats():set(CharacterStat.FATIGUE,.8)
                T.player:getStats():set(CharacterStat.PANIC,0)
                setGameSpeed(0);log('Native sleep cooldown elapsed; paused for confirmation check')
            end
            status()
        end)
        if not ok then self.failed=true;log('FAILED '..tostring(err));self:removeFromUIManager() end
    end
    panel:initialise();panel:addToUIManager()
    panel.javaObject:setConsumeMouseEvents(false);panel.javaObject:setIgnoreLossControl(true)
end)
