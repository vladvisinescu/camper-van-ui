package.path='common/media/lua/shared/?.lua;common/media/lua/client/?.lua;'..package.path
package.loaded['TimedActions/ISCamperEquipment']=true
package.loaded['TimedActions/ISTimedActionQueue']=true
package.loaded['Vehicles/ISUI/ISVehicleMenu']=true
local client,allowed,needed=false,true,true
isClient=function() return client end
getServerOptions=function() return {getBoolean=function(_,key) return key=='SleepAllowed' and allowed or key=='SleepNeeded' and needed end} end
getText=function(key) return key end
CharacterStat={FATIGUE='fatigue'}
MoodleType={PAIN='pain',PANIC='panic'}
local condition=100
local vehicle={isStopped=function(self) return not self.moving end,
 getPartById=function() return {getModData=function() return {CamperVanUIInstalled=true} end,getInventoryItem=function() return {getFullType=function() return 'Base.Mattress' end,getCondition=function() return condition end} end} end}
function vehicle:getScript() return {getFullName=function() return 'Base.76chevyK20brickingIt' end} end
local fatigue,zombies,pain,panic,hours,pills=0.5,0,0,0,5,0
local player={
 getVehicle=function() return vehicle end,
 getStats=function() return {get=function() return fatigue end,getNumVisibleZombies=function() return zombies end,
 getNumChasingZombies=function() return 0 end,getNumVeryCloseZombies=function() return 0 end} end,
 getHoursSurvived=function() return hours end,getLastHourSleeped=function() return 0 end,
 getSleepingTabletEffect=function() return pills end,
 getMoodles=function() return {getMoodleLevel=function(_,key) return key=='pain' and pain or panic end} end,
}
local Actions=require 'CamperVanUI/Actions'
assert(not Actions.sleepReason(player,vehicle))
fatigue=0.1;assert(Actions.sleepReason(player,vehicle));fatigue=0.5
zombies=1;assert(Actions.sleepReason(player,vehicle));zombies=0
hours=0.5;assert(Actions.sleepReason(player,vehicle));hours=5
pain=2;assert(Actions.sleepReason(player,vehicle));pain=0
panic=1;assert(Actions.sleepReason(player,vehicle));panic=0
vehicle.moving=true;assert(Actions.sleepReason(player,vehicle));vehicle.moving=false
condition=0;assert(Actions.sleepReason(player,vehicle));condition=100
client=true;allowed=false;assert(Actions.sleepReason(player,vehicle))
allowed=true;needed=false;fatigue=0
assert(not Actions.sleepReason(player,vehicle),'respect server optional sleep setting')
print('sleep_spec: passed (vanilla eligibility and server settings)')
local bedPart={getInventoryItem=function() return {getCondition=function() return 100 end} end}
vehicle.getScript=function() return {getFullName=function() return 'Base.Trailer61Astrodome' end} end
vehicle.getPartById=function(_,id) if id=='DAMNBedOne' then return bedPart end end
vehicle.getSeat=function() return 2 end
local onNativeBed=false
vehicle.getPartForSeatContainer=function(_,seat) assert(seat==2);return onNativeBed and bedPart or nil end
assert(Actions.sleepReason(player,vehicle),'native camper sleep requires bed occupancy')
onNativeBed=true
assert(not Actions.sleepReason(player,vehicle),'uses the actual B42 seat-container API')
