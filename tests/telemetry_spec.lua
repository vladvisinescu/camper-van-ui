-- Exercise the public API through the actual snapshot/services, not a fake snapshot.
package.path='common/media/lua/shared/?.lua;common/media/lua/client/?.lua;'..package.path
local API=require 'CamperVanUI_APIClient'
local E=require 'CamperVanUI/Equipment'
local Service=require 'CamperVanUI/Service'
local mutations=0
local function forbidden() mutations=mutations+1;error('telemetry mutated gameplay') end
Service.reconcile,Service.temperature,Service.update=forbidden,forbidden,forbidden
isClient=function() return true end
getTimestampMs=function() return 125 end
Fluid={Water={},TaintedWater={}}
local fluid={amount=9,tainted=2,getAmount=function(s) return s.amount end,getCapacity=function() return 40 end,
    isEmpty=function(s) return s.amount==0 end,getSpecificFluidAmount=function(s) return s.tainted end,
    createFluidSample=function() return {size=function() return 2 end,getFluid=function(_,i) return i==0 and Fluid.Water or Fluid.TaintedWater end,release=function() end} end,
    addFluid=forbidden,removeFluid=forbidden}
local function item(fullType,condition)
    return {getFullType=function() return fullType end,getCondition=function() return condition end,
        getConditionMax=function() return 100 end,getCurrentUsesFloat=function() return .37 end,
        getFluidContainer=function() return fluid end,getModData=function() return {fuel=2.5} end,
        setUsedDelta=forbidden,setWeight=forbidden,setCondition=forbidden}
end
local parts={}
for _,key in ipairs({'battery','water','generator'}) do
    local obj=item(E.modules[key].items[1],71)
    local md={CamperVanUIInstalled=true,active=false,remaining=3}
    parts[E.modules[key].part]={getInventoryItem=function() return obj end,getModData=function() return md end,
        setInventoryItem=forbidden,getItemContainer=function() return nil end}
end
local cargo={getCapacityWeight=function() return 12 end,getEffectiveCapacity=function() return 60 end}
parts.CH76Trunk={getInventoryItem=function() end,getItemContainer=function() return cargo end,
    getCondition=function() return 90 end,getId=function() return 'CH76Trunk' end}
local loaded,removed,inside,dead,z=true,false,true,false,0
local vehicle={getScript=function() return {getFullName=function() return 'Base.76chevyK20brickingIt' end} end,
    getSquare=function() return loaded and {} end,getMovingObjectIndex=function() return removed and -1 or 0 end,
    getPartById=function(_,id) return parts[id] end,getCurrentSpeedKmHour=function() return 0 end,
    getPartCount=function() return 0 end,getId=function() return 25 end,getZ=function() return 0 end,
    isInArea=function() return true end,transmitPartItem=forbidden,transmitPartModData=forbidden}
getCell=function() return {getVehicles=function() return {contains=function(_,v) return v==vehicle and not removed end} end} end
local player={getVehicle=function() return inside and vehicle end,isDead=function() return dead end,
    getZ=function() return z end,getPlayerNum=function() return 0 end}
local first=assert(API.getTelemetry(player))
assert(first.charge==.37 and first.equipment.battery.charge==.37)
assert(first.equipment.battery.condition==71 and first.reserved==50)
assert(first.water.amount==9 and first.water.clean==false and first.reserveFuel==2.5)
assert(first.used==12 and first.capacity==60 and first.freshness=='loaded')
first.water.amount=500;first.equipment.battery.condition=0
fluid.amount=4
local next=assert(API.getTelemetry(player))
assert(next.water.amount==4 and next.equipment.battery.condition==71,'live independent snapshots')
assert(mutations==0)
inside=false;z=1
assert(not API.getTelemetry(player,vehicle),'cross-floor access denied by actual Access path')
z=0;dead=true
assert(not API.getTelemetry(player,vehicle))
dead=false;inside=true;removed=true
assert(not API.getTelemetry(player,vehicle))
removed=false;loaded=false
assert(not API.getTelemetry(player,vehicle),'no cached telemetry for unloaded target')
assert(mutations==0)
print('telemetry_spec: actual public snapshot path, live charge/condition/fluids/cargo, copies, no writes, floor/dead/unload rejection passed')
