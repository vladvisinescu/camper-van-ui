package.path='common/media/lua/shared/?.lua;common/media/lua/client/?.lua;'..package.path
local installed,condition,asleep,inside,rear,currentBed=true,100,true,true,true,nil
local item={getCondition=function() return condition end}
package.loaded['CamperVanUI/Equipment']={installed=function() return installed and item or nil end}
package.loaded['CamperVanUI/Rear']={occupiedBy=function() return rear end}
for _,name in ipairs({'Service','Access','Cargo','Fluids','Power','Rain'}) do package.loaded['CamperVanUI/'..name]={} end
local vehicle={getSeat=function() return 2 end,getPartForSeatContainer=function() return currentBed end}
local bed={getInventoryItem=function() return installed and item or nil end}
function vehicle:getPartById(id) return id=='Bed1' and bed or nil end
local player={getVehicle=function() return inside and vehicle or nil end,isAsleep=function() return asleep end}
local Snapshot=require 'CamperVanUI/VehicleSnapshot'
assert(Snapshot.sleepingInBed(player,vehicle,{})==true)
rear=false;assert(not Snapshot.sleepingInBed(player,vehicle,{}),'front-seat sleep must not appear on the camper bed');rear=true
inside=false;assert(not Snapshot.sleepingInBed(player,vehicle,{}));inside=true
asleep=false;assert(not Snapshot.sleepingInBed(player,vehicle,{}));asleep=true
condition=0;assert(not Snapshot.sleepingInBed(player,vehicle,{}));condition=100
installed=false;assert(not Snapshot.sleepingInBed(player,vehicle,{}));installed=true
local profile={nativeBeds={'Bed1','Bed2'}}
assert(not Snapshot.sleepingInBed(player,vehicle,profile),'a different native seat cannot own the drawn sleeper')
currentBed=bed;assert(Snapshot.sleepingInBed(player,vehicle,profile))
installed=false;assert(not Snapshot.sleepingInBed(player,vehicle,profile))
print('room_occupant_spec: passed (actual sleep, camper-seat identity and installed usable bed required)')
