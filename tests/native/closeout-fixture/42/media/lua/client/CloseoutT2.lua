-- World-gated, fixed commands only. Never part of a delivered payload.
require 'ISUI/ISPanel'
local T2=require 'CVUIT2/Vehicle'
local E=require 'CamperVanUI/Equipment'
local S=require 'CamperVanUI/Service'
local F=require 'CamperVanUI/Fluids'
local D=require 'CamperVanUI/Definitions'
local state={}
local function log(s)
    print('[CVUI T2 Closeout] '..s)
    local w=getFileWriter('CVUI-t2-closeout.txt',true,true);w:write(s..'\n');w:close()
end
local function near(v)
    local p=getPlayer();if p:getVehicle() then p:getVehicle():exit(p);p:setVehicle(nil) end
    local q=assert(v:getAreaCenter('SeatRearRight'))
    p:teleportTo(q:getX(),q:getY(),v:getZ());p:setX(q:getX());p:setY(q:getY());p:setZ(v:getZ());p:setLastX(q:getX());p:setLastY(q:getY())
    return p
end
local function target()
    if state.v then return state.v end
    local it=getCell():getVehicles():iterator()
    while it:hasNext() do local v=it:next();if v:getModData().CVUICloseoutT2 then state.v=v;return v end end
end
local commands={}
function commands.prepare()
    assert(not target(),'T2 fixture already exists; do not replay creation')
    local p=getPlayer();local q
    for dx=12,28,4 do
        local sq=getCell():getGridSquare(math.floor(p:getX())+dx,math.floor(p:getY())+9,0)
        if sq and sq:isOutside() and sq:isFree(false) then q=sq;break end
    end
    assert(q,'No loaded outdoor T2 square')
    local v=assert(addVehicleDebug(T2.scriptName,IsoDirections.N,0,q));state.v=v;v:repair();v:getModData().CVUICloseoutT2=true
    for i=0,v:getPartCount()-1 do local part=v:getPartByIndex(i);if part:getDoor() then part:getDoor():setLocked(false);part:getDoor():setOpen(false) end end
    for _,key in ipairs(E.order) do local part=assert(E.part(v,key));part:setInventoryItem(nil);part:getModData().CamperVanUIInstalled=false;part:getModData().active=false end
    assert(D.profile(v).recoveryOnly)
    for _,id in ipairs(T2.glass) do assert(v:getPartById(id):getWindow(),'missing native pane '..id) end
    assert(v:getScript():getPassengerIndex('FrontLeft')==0 and v:getScript():getPassengerCount()==3)
    local battery=assert(instanceItem('CVUICloseout.Battery'));battery:setCondition(61);battery:setUsedDelta(.41)
    local mount=E.part(v,'battery');mount:setInventoryItem(battery);mount:getModData().CamperVanUIInstalled=true
    local tank=assert(instanceItem('CVUICloseout.Tank'));tank:setCondition(0);tank:getFluidContainer():addFluid(Fluid.TaintedWater,2)
    mount=E.part(v,'water');mount:setInventoryItem(tank);mount:getModData().CamperVanUIInstalled=true;mount:getModData().CamperVanUIWaterDryWeight=14;F.sync(v)
    local generator=E.part(v,'generator');generator:getModData().active=true
    local microwave=E.part(v,'microwave');microwave:getModData().active=true;microwave:getModData().remaining=5
    p=near(v)
    local supply=p:getInventory():AddItem('Base.Mattress')
    assert(not S.apply(p,v,'bed','install',supply),'exterior-only T2 allowed new facilities')
    S.update(v,generator,1)
    assert(not generator:getModData().active and not microwave:getModData().active)
    assert(math.abs(battery:getCurrentUsesFloat()-.41)<.00001 and tank:getFluidContainer():getAmount()==2)
    assert(not S.apply(p,v,'water','remove'))
    log('PASS native exterior-only new-install rejection and no fuel/charge/water simulation')
    commands.recover()
end
function commands.recover()
    local v=assert(target());local p=near(v)
    local tank=assert(E.installed(v,'water'));local battery=assert(E.installed(v,'battery'))
    local fluid=tank:getFluidContainer();local remaining=fluid:getAmount()
    -- Native bottles hold less than this tank: preserve all fluid across as
    -- many real containers as needed; never discard contents to pass removal.
    for i=1,10 do
        if fluid:isEmpty() then break end
        local bottle=p:getInventory():AddItem('Base.WaterBottle')
        local fc=assert(bottle:getFluidContainer());fc:removeFluid(fc:getAmount())
        local before=fluid:getAmount()
        assert(S.apply(p,v,'water','draw',bottle),'damaged saved tank could not drain')
        assert(fluid:getAmount()<before and fc:getAmount()>0,'no native fluid transfer')
    end
    assert(fluid:isEmpty(),'not enough recovery containers')
    assert(S.apply(p,v,'water','remove') and tank:getWeight()==14)
    assert(S.apply(p,v,'battery','remove') and battery:getCondition()==61 and math.abs(battery:getCurrentUsesFloat()-.41)<.00001)
    assert(E.installed(v,'battery')==nil and E.installed(v,'water')==nil)
    log('PASS native damaged-tank fluid recovery ('..remaining..' L remaining) and original battery/tank removal')
    assert(CVUIT2Awning.apply(p,v,true))
    state.phase='extended';state.at=getTimestampMs()+3000;setGameSpeed(1)
end
function commands.stow()
    local v=assert(target());assert(not state.phase)
    assert(CVUIT2Awning.apply(near(v),v,false));state.phase='stowed';state.at=getTimestampMs()+3000;setGameSpeed(1)
end
function commands.glass()
    local v=assert(target());state.glass={}
    for _,id in ipairs(T2.glass) do local part=v:getPartById(id);state.glass[id]=part:getInventoryItem();part:setInventoryItem(nil) end
    for _,id in ipairs({'DoorFrontLeft','DoorFrontRight','DoorMiddleRight','DoorRear'}) do
        local part=v:getPartById(id);part:getDoor():setOpen(true);v:playPartAnim(part,'Open')
    end
    state.phase='glass-removed-doors-open';state.at=getTimestampMs()+3000;setGameSpeed(1)
end
function commands.restore()
    local v=assert(target())
    for _,id in ipairs(T2.glass) do
        local part=v:getPartById(id)
        if state.glass then part:setInventoryItem(state.glass[id]) end
        part:getWindow():setSmashed(false);part:getWindow():setHealth(100);part:setCondition(100)
    end
    for _,id in ipairs({'DoorFrontLeft','DoorFrontRight','DoorMiddleRight','DoorRear'}) do
        local part=v:getPartById(id);part:getDoor():setOpen(false);v:playPartAnim(part,'Close')
    end
    state.phase='glass-restored-doors-closed';state.at=getTimestampMs()+3000;setGameSpeed(1)
end
function commands.panes()
    local p=getPlayer()
    local q=assert(getCell():getGridSquare(math.floor(p:getX())+8,math.floor(p:getY())+8,0))
    local v=assert(addVehicleDebug(T2.scriptName,IsoDirections.N,0,q));v:repair()
    for _,id in ipairs(T2.glass) do
        local part=assert(v:getPartById(id));assert(part:getInventoryItem(),'missing real glass item '..id)
        assert(part:getWindow() and not part:getWindow():isDestroyed(),'unusable fresh glass '..id)
    end
    for _,id in ipairs(T2.glass) do
        local part=v:getPartById(id);local original=part:getInventoryItem();part:setInventoryItem(nil)
        for _,other in ipairs(T2.glass) do if other~=id then assert(v:getPartById(other):getInventoryItem(),'pane removal affected '..other) end end
        part:setInventoryItem(original);part:setCondition(100)
    end
    state.v=v;near(v)
    log('PASS fresh native T2: all eight real glass items independently removable/restorable')
    state.phase='eight-panes-restored';state.at=getTimestampMs()+3000;setGameSpeed(1)
end
Events.OnGameStart.Add(function()
    if getWorld():getWorld()~='CVUI_Closeout_20261031' then return end
    local panel=ISPanel:new(0,0,1,1)
    function panel:update()
        if self.at and getTimestampMs()<self.at then return end
        self.at=getTimestampMs()+250
        local ok,err=pcall(function()
            if state.phase and getTimestampMs()>=state.at then
                local v=assert(target());local part=T2.part(v)
                if state.phase=='extended' then assert(part:getDoor():isOpen() and not part:getModData().CVUIT2AwningMoving and not T2.canOperate(v,part))
                elseif state.phase=='stowed' then assert(not part:getDoor():isOpen() and not part:getModData().CVUIT2AwningMoving and T2.canOperate(v,part)) end
                log('PASS native phase '..state.phase..'; visual observation separate');state.phase=nil;setGameSpeed(0)
            end
            local reader=getFileReader('CVUI-t2-request.txt',true);local request=reader and reader:readLine();if reader then reader:close() end
            if request and request~=self.last then
                self.last=request;local name=request:match('^%d+:(%a+)$');assert(commands[name],'unknown fixed command')
                commands[name]()
            end
        end)
        if not ok then log('FAIL '..tostring(err));self.at=math.huge;setGameSpeed(0) end
    end
    panel:initialise();panel:addToUIManager();panel.javaObject:setConsumeMouseEvents(false);panel.javaObject:setIgnoreLossControl(true)
end)
