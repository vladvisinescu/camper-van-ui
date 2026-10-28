-- Diagnostic UI fixture ONLY. Installed by prepare-room.py into its private
-- copied mod, never the canonical common/42 payload. Fixed commands, no eval.
require "ISUI/ISPanel"
local Window=require "CamperVanUI/Window"
local SleepView=require "CamperVanUI/Room/SleepView"
local Equipment=require "CamperVanUI/Equipment"
local Service=require "CamperVanUI/Service"
local Snapshot=require "CamperVanUI/VehicleSnapshot"
local T={sequence="",started=false}
local function log(s) print("[CVUI Room Native] "..s) end
local function status()
    local w=Window.instances[0]
    local view=SleepView.instances[0]
    local modal=getPlayerData(0).vehicleSleepModal
    local text="window="..tostring(w~=nil).." section="..tostring(w and w.section)
        .." modal="..tostring(modal~=nil).." asleep="..tostring(T.player:isAsleep())
        .." sleepView="..tostring(view and view.showing==true)
        .." scene="..tostring(view and view.scene~=nil)
        .." seat="..tostring(T.vehicle:getSeat(T.player))
    local writer=getFileWriter("CVUIRoom-response.txt",true,false)
    if writer then writer:write(text.."\n");writer:close() end
    log(text)
end
local function prepare()
    T.player=getPlayer()
    local p=T.player
    p:setGodMod(false);p:setGhostMode(true)
    p:getStats():set(CharacterStat.FATIGUE,.8)
    local v=p:getVehicle()
    if not v or v:getScript():getFullName()~="Base.76chevyK20brickingIt" then
        if v then v:exit(p) end
        local square
        for dx=5,12 do
            local s=getCell():getGridSquare(math.floor(p:getX())+dx,math.floor(p:getY()),0)
            if s and s:isOutside() and s:isFree(false) then square=s;break end
        end
        assert(square,"No free fixture square")
        v=assert(addVehicleDebug("Base.76chevyK20brickingIt",IsoDirections.N,nil,square))
    end
    T.vehicle=v
    local rear=v:getScript():getPassengerIndex("CVUICamperRear")
    assert(rear and rear>0,"Camper rear marker not loaded")
    for _,key in ipairs(Equipment.order) do
        local part=Equipment.part(v,key)
        assert(part,"Missing fixture mount "..key)
        part:setInventoryItem(nil);part:getModData().CamperVanUIInstalled=false
    end
    for key,fullType in pairs({bed="Base.Mattress",microwave="Base.Mov_Microwave"}) do
        local part=Equipment.part(v,key)
        part:setInventoryItem(assert(instanceItem(fullType)))
        part:getModData().CamperVanUIInstalled=true
    end
    Service.reconcile(v)
    if p:getVehicle() then v:exit(p) end
    -- Fixture placement only; ordinary native entry is a separate acceptance.
    assert(v:enter(rear,p));p:setVehicle(v)
    log("Fixture prepared with native items; direct rear-seat placement is not entry-path acceptance")
    if not Window.instances[0] then Window.toggle(p,v) end
    setGameSpeed(0)
    T.started=true;status()
end
local commands={}
function commands.overview()
    if not Window.instances[0] then Window.toggle(T.player,T.vehicle) end
    local w=assert(Window.instances[0]);w.section=1;w:refresh()
end
function commands.bed()
    commands.overview();Window.instances[0]:onRoom("bed")
end
function commands.wake()
    T.player:setAsleep(false)
    UIManager.FadeIn(0,1);setGameSpeed(0)
end
function commands.empty()
    for _,key in ipairs({"bed","microwave"}) do Equipment.part(T.vehicle,key):setInventoryItem(nil) end
    if Window.instances[0] then Window.instances[0]:refresh() end
end
function commands.close()
    if Window.instances[0] then Window.instances[0]:close() end
end
function commands.status() end
Events.OnGameStart.Add(function()
    if getWorld():getWorld()~="CVUIRoom_20261028_Run1" then return end
    local panel=ISPanel:new(0,0,1,1)
    panel.background=false
    function panel:update()
        if self.nextPoll and getTimestampMs()<self.nextPoll then return end
        self.nextPoll=getTimestampMs()+250
        if not T.started then
            local ok,err=pcall(prepare)
            if not ok then log("PREPARE FAILED "..tostring(err));self:removeFromUIManager();return end
        end
        local reader=getFileReader("CVUIRoom-request.txt",true)
        local request=reader and reader:readLine();if reader then reader:close() end
        if request and request~=T.sequence then
            T.sequence=request
            local command=request:match("^%d+:(%a+)$")
            local ok,err=pcall(function() assert(commands[command],"Unknown fixed command");commands[command]();status() end)
            if not ok then log("COMMAND FAILED "..tostring(err)) end
        end
    end
    panel:initialise();panel:addToUIManager()
    panel.javaObject:setConsumeMouseEvents(false)
    panel.javaObject:setIgnoreLossControl(true)
end)
