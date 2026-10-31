package.path="common/media/lua/shared/?.lua;common/media/lua/client/?.lua;"..package.path
local events={}
Events={OnGameStart={Add=function(fn) events.close=fn end}}
local API=require "CamperVanUI_API"
local Definitions=require "CamperVanUI/Definitions"
local Equipment=require "CamperVanUI/Equipment"
local missing,container,door=false,true,true
local hooks,nativeSeat=true,2
local script={getModel=function() return {} end,getAreaById=function() return {} end,
    getPartById=function(_,id) return not (missing and id=="CVUIWater") and {} or nil end,
    getPassengerIndex=function(_,id) return id=="Back" and 2 or -1 end,
    getPassenger=function() return {getPositionById=function() return {} end} end,
    getFullName=function() return "Example.Camper" end}
local itemType={}
local template={getItemType=function() return itemType end,getConditionMax=function() return 100 end}
getScriptManager=function() return {getVehicle=function(_,name) return (name=="Example.Camper" or name=="Example.BedCamper") and script end,
    FindItem=function(_,name) return name~="Missing.Item" and template or nil end} end
local definition={name="Example Camper",cargoPart="Trunk",area="Back",door="RearDoor",rear={"Back"}}
missing=true
assert(not API.registerProfile("Example.profile","Example.Camper",definition))
assert(Definitions.getProfile("Example.Camper")==nil, "invalid registration must be atomic")
missing=false
assert(API.registerProfile("Example.profile","Example.Camper",definition))
assert(not API.registerProfile("Example.again","Example.Camper",definition))
definition.rear[1]="Driver"
assert(Definitions.getProfile("Example.Camper").rear[1]=="Back", "copy registration inputs")
local vehicle={getScript=function() return script end,
    getPartById=function() return {getItemContainer=function() return container and {} end,
        getDoor=function() return door and {} end,
        getContainerSeatNumber=function() return nativeSeat end,
        getLuaFunction=function(_,name) return hooks and "CamperVanUIParts."..name or "Unwired" end} end,
    getSquare=function() return {} end,getId=function() return 8 end}
assert(Definitions.profile(vehicle))
container=false
assert(not Definitions.profile(vehicle), "a named cargo part alone is not storage")
container,door=true,false
assert(not Definitions.profile(vehicle), "a named door part alone is not a real access door")
door=true
hooks=false
assert(not Definitions.profile(vehicle), "named mounts without owning lifecycle hooks cannot enable a vehicle")
hooks=true
assert(Definitions.profile(vehicle))
local bedDefinition={name="Example Bed Camper",cargoPart="Trunk",area="Back",door="RearDoor",rear={"Back"},nativeBeds={"BedOne"}}
assert(API.registerProfile("Example.bedProfile","Example.BedCamper",bedDefinition))
script.getFullName=function() return "Example.BedCamper" end
nativeSeat=0
assert(not Definitions.profile(vehicle), "a bed cannot use the driver or an undeclared passenger")
nativeSeat=2
assert(Definitions.profile(vehicle))
script.getFullName=function() return "Example.Camper" end
instanceItem=function() return {getCurrentUsesFloat=function() return 1 end} end
instanceof=function(_,kind) return kind=="DrainableComboItem" end
assert(not API.registerCompatibleItem("Example.missing","solar","Missing.Item"))
assert(API.registerCompatibleItem("Example.battery","battery","Example.Battery"))
assert(Equipment.accepts("battery", {getFullType=function() return "Example.Battery" end}))
assert(not API.registerCompatibleItem("Example.battery2","battery","Example.Battery"))
instanceItem=function() return {getFluidContainer=function() return {getCapacity=function() return 99 end} end} end
assert(not API.registerCompatibleItem("Example.water","water","Example.Water"))
local writes=0
local source={equipment={battery={charge=.7}},nativeBeds={"BedOne"},bad=function() end}
package.loaded["CamperVanUI/VehicleSnapshot"]={profile=function() return true end,
    accessible=function(player) return not player.dead end,
    read=function(_,_,readOnly) assert(readOnly);return source end}
local removed=false
getCell=function() return {getVehicles=function() return {contains=function(_,v) return v==vehicle and not removed end} end} end
local player={getVehicle=function() return vehicle end,getPlayerNum=function() return 0 end}
local opened=0
local window={instances={},toggle=function(who,target) assert(who==player and target==vehicle);opened=opened+1 end}
window.toggle=function(who,target) assert(who==player and target==vehicle);opened=opened+1;window.instances[0]={vehicle=vehicle} end
package.loaded["CamperVanUI/Window"]=window
getTimestampMs=function() return 100 end
require "CamperVanUI_APIClient"
assert(API.hasCapability("telemetry.read"))
local snapshot=assert(API.getTelemetry(player))
assert(snapshot.freshness=="loaded" and snapshot.sampledAt==100 and snapshot.bad==nil)
snapshot.equipment.battery.charge=0;snapshot.nativeBeds[1]="changed"
assert(API.getTelemetry(player).equipment.battery.charge==.7 and source.nativeBeds[1]=="BedOne")
assert(API.openDashboard(player) and API.openDashboard(player) and opened==1, "opening is idempotent")
player.dead=true
assert(not API.getTelemetry(player) and not API.openDashboard(player))
player.dead=false
vehicle.getMovingObjectIndex=function() return -1 end
assert(API.getTelemetry(player), "synthetic index -1 does not override actual loaded-set membership")
removed=true
assert(not API.getTelemetry(player), "a removed vehicle with an old square is unavailable")
removed=false
vehicle.getSquare=function() return nil end
assert(not API.getTelemetry(player), "unloaded telemetry must not fabricate last-known or live data")
events.close()
assert(not API.registerCompatibleItem("Example.late","solar","Example.Panel"))
print("camper API: atomic asset validation, copied profiles/telemetry, compatible items, access, unloaded state and dashboard lifecycle passed")
