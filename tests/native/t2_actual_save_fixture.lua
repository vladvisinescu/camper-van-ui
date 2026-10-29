-- Temporary utility enabled only in the explicitly requested duplicate save.
local TARGET='2026-10-28_00-59-23_T2_Test_20261029'
local SCRIPT='Base.CVUIVWT2'
local STATE='CVUIT2ActualSaveFixture20261029'
local RESULT='CVUIT2-ActualSave-20261029-result.txt'
local Equipment=require 'CamperVanUI/Equipment'
local Cargo=require 'CamperVanUI/Cargo'
local ticks,attempts=0,0
local function report(status,v)
    local text=TARGET..' | '..status
    if v then text=text..' | '..SCRIPT..' | id='..v:getId()..' | x='..v:getX()..' y='..v:getY()..' z='..v:getZ() end
    print('[CVUIT2 Save Copy] '..text)
    local writer=getFileWriter(RESULT,true,false)
    if writer then writer:write(text..'\n');writer:close() end
end
local function vehicles() return getCell():getVehicles():iterator() end
local function existing()
    local list=vehicles()
    while list:hasNext() do
        local v=list:next()
        if v:getModData().CVUIT2ActualSaveCopy==TARGET then return v end
    end
end
local function clear(x,y)
    -- Conservative 5x7 tile footprint: no buildings, solid obstacles or cars.
    for dx=-2,2 do for dy=-3,3 do
        local sq=getCell():getGridSquare(x+dx,y+dy,0)
        if not sq or not sq:isOutside() or not sq:isFree(false) then return false end
    end end
    local list=vehicles()
    while list:hasNext() do
        local v=list:next()
        if v:getZ()==0 and math.abs(v:getX()-x)<8 and math.abs(v:getY()-y)<8 then return false end
    end
    return true
end
local function placement(p)
    local x,y=math.floor(p:getX()),math.floor(p:getY())
    for r=5,24 do
        for d=-r,r,3 do
            for _,offset in ipairs({{d,-r},{d,r},{-r,d},{r,d}}) do
                local sx,sy=x+offset[1],y+offset[2]
                if clear(sx,sy) then return getCell():getGridSquare(sx,sy,0) end
            end
        end
    end
end
local tick
local function stop() Events.OnTick.Remove(tick) end
tick=function()
    if isClient() or isServer() then stop();return end
    if not getWorld() or getWorld():getWorld()~=TARGET then stop();return end
    local p=getPlayer();if not p or not p:getSquare() then return end
    ticks=ticks+1;if ticks%60~=0 then return end
    local state=ModData.getOrCreate(STATE)
    if state.done then stop();return end
    local old=existing()
    if old then state.done=true;report('existing marked T2 recovered; no duplicate',old);stop();return end
    attempts=attempts+1
    local square=placement(p)
    if not square then
        if attempts>=12 then report('no clear loaded 5x7 area within 24 tiles; no vehicle placed');stop() end
        return
    end
    local v=addVehicleDebug(SCRIPT,IsoDirections.N,0,square)
    if not v then report('native spawn returned nil; stopped to avoid duplicate attempts');stop();return end
    v:getModData().CVUIT2ActualSaveCopy=TARGET
    -- Durable marker is recorded before optional preparation; retry never spawns twice.
    state.done=true
    local ok,err=pcall(function()
        v:repair()
        for _,key in ipairs(Equipment.order) do
            local part=Equipment.part(v,key)
            if part then
                part:setInventoryItem(nil)
                local data=part:getModData();data.CamperVanUIInstalled=false;data.active=false
            end
        end
        for i=0,v:getPartCount()-1 do
            local part=v:getPartByIndex(i)
            if part:getDoor() then part:getDoor():setLocked(false);part:getDoor():setOpen(false) end
        end
        Cargo.reconcile(v)
        local key=v:createVehicleKey()
        if key then p:getInventory():AddItem(key) end
    end)
    report(ok and 'placed once; healthy, fuelled, unlocked; key given; camper mounts empty'
        or ('placed once; preparation incomplete: '..tostring(err)),v)
    stop()
end
Events.OnGameStart.Add(function()
    if not isClient() and not isServer() and getWorld() and getWorld():getWorld()==TARGET then
        Events.OnTick.Add(tick)
    end
end)
