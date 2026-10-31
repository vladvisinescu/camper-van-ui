-- Copy only into a private loopback test server. Real native players/items/actions.
local E=require 'CamperVanUI/Equipment'
local S=require 'CamperVanUI/Service'
local C=require 'CamperVanUI/Cargo'
local F=require 'CamperVanUI/Fluids'
local function log(s)
    print('[CVUI MP Closeout] '..s)
    local w=getFileWriter('CVUI-mp-server.txt',true,true);w:write(s..'\n');w:close()
end
local T2=require 'CVUIT2/Vehicle'
local function t2vehicle()
    local it=getCell():getVehicles():iterator()
    while it:hasNext() do local v=it:next();if v:getModData().CVUICloseoutMPT2 then return v end end
end
local function vehicle()
    local it=getCell():getVehicles():iterator()
    while it:hasNext() do local v=it:next();if v:getModData().CVUICloseoutMP then return v end end
end
local function reply(p,name,args) sendServerCommand(p,'CVUICloseoutMP',name,args or {}) end
local function supply(p,fullType,condition,charge)
    local item=p:getInventory():AddItem(fullType)
    if condition then item:setCondition(condition) end
    if charge then item:setUsedDelta(charge) end
    sendAddItemToContainer(p:getInventory(),item)
    return item
end
Events.OnClientCommand.Add(function(module,name,p,args)
    if module~='CVUICloseoutMP' then return end
    local username=p:getUsername()
    if username~='closeoutA' and username~='closeoutB' then return end
    local ok,err=pcall(function()
        local state=ModData.getOrCreate('CVUICloseoutMP')
        if name=='seed' then
            p:setGodMod(true);p:setInvisible(true);p:getBodyDamage():RestoreToFullHealth()
            local v=vehicle()
            if not v then
                assert(not state.spawned,'saved fixture not loaded; do not duplicate')
                assert(username=='closeoutA','primary fixture not prepared yet')
                local q=getCell():getGridSquare(math.floor(p:getX())+8,math.floor(p:getY()),0)
                assert(q,'no loaded server fixture square')
                v=assert(addVehicleDebug('Base.VanSeats',IsoDirections.N,0,q));v:repair();v:getModData().CVUICloseoutMP=true
                state.spawned=true
                for i=0,v:getPartCount()-1 do local part=v:getPartByIndex(i);if part:getDoor() then part:getDoor():setLocked(false) end end
                for _,key in ipairs(E.order) do local part=assert(E.part(v,key));part:setInventoryItem(nil);part:getModData().CamperVanUIInstalled=false;part:getModData().active=false;v:transmitPartItem(part);v:transmitPartModData(part) end
                C.reconcile(v)
                supply(p,'Base.Screwdriver');supply(p,'CVUICloseout.Battery',63,.37);supply(p,'CVUICloseout.Tank',72)
                addXp(p,Perks.Mechanics,10000)
                log('PREPARED real VanSeats/native compatible items for '..username)
            end
            local q=assert(v:getAreaCenter('TruckBed'))
            reply(p,'prepared',{vehicle=v:getId(),x=q:getX(),y=q:getY(),z=v:getZ(),persisted=state.complete==true})
        elseif name=='t2seed' then
            local v=t2vehicle()
            if not v then
                if username~='closeoutA' then reply(p,'t2wait');return end
                assert(not state.t2spawned,'saved T2 not loaded; do not duplicate')
                local van=assert(vehicle());local q=assert(getCell():getGridSquare(math.floor(van:getX())+10,math.floor(van:getY())+6,0))
                v=assert(addVehicleDebug(T2.scriptName,IsoDirections.N,0,q));v:repair();v:getModData().CVUICloseoutMPT2=true;state.t2spawned=true
                for i=0,v:getPartCount()-1 do local part=v:getPartByIndex(i);if part:getDoor() then part:getDoor():setLocked(false) end end
            end
            local q=assert(v:getAreaCenter('SeatRearRight'))
            reply(p,'t2prepared',{vehicle=v:getId(),x=q:getX(),y=q:getY(),z=v:getZ()})
        elseif name=='t2verify' then
            local v=assert(t2vehicle());local part=T2.part(v)
            assert(part:getDoor():isOpen()==args.open and not part:getModData().CVUIT2AwningMoving)
            assert(T2.canOperate(v,part)==not args.open)
            local z=p:getZ();p:setZ(math.floor(v:getZ())+1)
            local rejected=not CVUIT2Awning.apply(p,v,not args.open);p:setZ(z)
            assert(rejected and part:getDoor():isOpen()==args.open,'cross-floor awning mutation')
            assert(not S.apply(p,v,'battery','install',nil),'T2 facility install allowed')
            log('PASS T2 server '..username..' open='..tostring(args.open)..' native door/movement/operate guard and cross-floor/facility rejection')
            reply(p,'t2verified',{open=args.open})
            if username=='closeoutB' and args.open then sendServerCommand('CVUICloseoutMP','t2peerOpen',{}) end
        elseif name=='installed' then
            local v=assert(vehicle());local b=assert(E.installed(v,'battery'));local t=assert(E.installed(v,'water'))
            assert(b:getCondition()==63 and math.abs(b:getCurrentUsesFloat()-.37)<.00001)
            assert(t:getCondition()==72 and t:getFullType()=='CVUICloseout.Tank')
            local base=C.part(v):getContainerCapacity();local z=p:getZ()
            p:setZ(math.floor(v:getZ())+1)
            assert(not S.apply(p,v,'battery','remove') and E.installed(v,'battery')==b)
            assert(C.part(v):getContainerCapacity()==base);p:setZ(z)
            if not state.batteryId then state.batteryId=b:getID();state.tankId=t:getID() end
            assert(state.batteryId==b:getID() and state.tankId==t:getID(),'server native item IDs changed')
            if t:getFluidContainer():isEmpty() then t:getFluidContainer():addFluid(Fluid.TaintedWater,3);F.sync(v) end
            assert(t:getFluidContainer():getAmount()==3 and t:getWeight()==17)
            state.complete=true
            log('PASS server real timed-action install, condition/charge/fluid/dry mass and cross-floor rejection; item IDs '..b:getID()..'/'..t:getID())
            reply(p,'verified',{vehicle=v:getId()})
        elseif name=='peer' then
            local v=assert(vehicle());local b=assert(E.installed(v,'battery'));local charge=b:getCurrentUsesFloat()
            assert(username=='closeoutB')
            assert(not S.apply(p,v,'battery2','install',b),'peer installed another mounted item')
            assert(E.installed(v,'battery')==b and b:getCurrentUsesFloat()==charge and not E.installed(v,'battery2'))
            log('PASS real peer item-ownership rejection preserves both camper batteries')
            reply(p,'peerVerified',{vehicle=v:getId()})
        elseif name=='roundtrip' then
            local v=assert(vehicle());local b=assert(E.installed(v,'battery'))
            assert(state.batteryId==b:getID() and b:getCondition()==63 and math.abs(b:getCurrentUsesFloat()-.37)<.00001)
            log('PASS server native timed-action battery removal/reinstall retains original ID/condition/charge')
            reply(p,'roundtripVerified',{vehicle=v:getId()})
        end
    end)
    if not ok then log('FAIL '..tostring(err));reply(p,'failed',{reason=tostring(err)}) end
end)
