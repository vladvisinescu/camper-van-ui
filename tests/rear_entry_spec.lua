package.path='common/media/lua/shared/?.lua;common/media/lua/client/?.lua;'..package.path
-- Native LoadPassenger appends new IDs and merges existing IDs in place.
-- Exercise both script-body orders: the driver must retain index zero.
local payload=assert(io.open('common/media/scripts/vehicles/camper_rear.txt','r'))
local body=payload:read('*a');payload:close()
local added={}
for id in body:gmatch('passenger%s+([%w_]+)%s*{') do added[#added+1]=id end
for _,bodies in ipairs({{added,{'FrontLeft','FrontRight'}},{{'FrontLeft','FrontRight'},added}}) do
 local order,seen={},{}
 for _,ids in ipairs(bodies) do
  for _,id in ipairs(ids) do
   if not seen[id] then order[#order+1]=id;seen[id]=true end
  end
 end
 assert(#order==3 and order[1]=='FrontLeft' and order[2]=='FrontRight' and order[3]=='CVUICamperRear',
  'native driver/passenger indices must survive either script-body load order')
end
local Rear=require 'CamperVanUI/Rear'
local current,seat=nil,2
local stopped,near,locked,occupied,installed=true,true,false,false,true
local script={getFullName=function() return 'Base.76chevyK20brickingIt' end,
 getPassengerIndex=function(_,id) assert(id=='CVUICamperRear');return seat end}
local vehicle={getScript=function() return script end,getSeat=function() return seat end,
 isStopped=function() return stopped end,isInArea=function() return near end,
 isSeatInstalled=function(_,n) assert(n==2);return installed end,
 isSeatOccupied=function() return occupied end,
 getPartById=function() return {getInventoryItem=function() return {} end,
 getDoor=function() return {isLocked=function() return locked end} end} end}
local localPlayer=true
local player={getVehicle=function() return current end,isDead=function() return false end,
 getPlayerNum=function() return 0 end,isLocalPlayer=function() return localPlayer end}
vehicle.getZ=function() return 0 end
player.getZ=function() return 0 end
assert(Rear.seat(vehicle)==2 and not Rear.reason(player,vehicle))
locked=true;assert(Rear.reason(player,vehicle));locked=false
stopped=false;assert(Rear.reason(player,vehicle));stopped=true
near=false;assert(Rear.reason(player,vehicle));near=true
occupied=true;assert(Rear.reason(player,vehicle));occupied=false
installed=false;assert(Rear.reason(player,vehicle));installed=true
local calls,opened=0,0
package.loaded['Vehicles/ISUI/ISVehicleMenu']=true
ISVehicleMenu={processEnter=function(p,v,n) assert(p==player and v==vehicle and n==2);calls=calls+1 end}
local Window={instances={},toggle=function() opened=opened+1 end}
package.loaded['CamperVanUI/Window']=Window
HaloTextHelper={addBadText=function() end}
local Entry=require 'CamperVanUI/RearEntry'
Entry.enter(player,vehicle)
assert(calls==1 and opened==0,'do not open before native entry completes')
occupied=true;Entry.enter(player,vehicle);assert(calls==1);occupied=false
current=vehicle
assert(Rear.occupiedBy(player))
Entry.onEntered(player);assert(opened==1)
local refreshed=0
Window.instances[0]={vehicle=vehicle,refresh=function() refreshed=refreshed+1 end}
Entry.onEntered(player);assert(opened==1 and refreshed==1,'entry must not toggle an existing panel closed')
vehicle.getSeat=function() return 0 end
Entry.onEntered(player);assert(opened==1 and refreshed==1,'cab entry must not trigger UI')
vehicle.getSeat=function() return 2 end
localPlayer=false;Entry.onEntered(player);assert(refreshed==1,'remote occupants must not open local UI')
seat=-1;assert(not Rear.seat(vehicle))
-- Structural marker is idempotent, carries no extra storage, and is never
-- created on a multiplayer client.
local client=false
isClient=function() return client end
local created=0
instanceItem=function(fullType) assert(fullType=='CamperVanUI.CamperSpace');created=created+1;return {} end
local marker
local part={getInventoryItem=function() return marker end,setInventoryItem=function(_,item) marker=item end,
 getItemContainer=function() return {setExplored=function() end} end,setContainerCapacity=function(_,cap) assert(cap==0) end}
vehicle.transmitPartItem=function() end
dofile('common/media/lua/shared/CamperVanUI_RearPlace.lua')
CamperVanUIRear.initPlace(vehicle,part);CamperVanUIRear.initPlace(vehicle,part)
assert(created==1)
marker=nil;client=true;CamperVanUIRear.initPlace(vehicle,part);assert(created==1)
assert(not CamperVanUIRear.noStorage())
print('rear_entry_spec: passed (eligibility, native dispatch, event opening and fixed marker)')
