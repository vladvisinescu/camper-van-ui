package.path='common/media/lua/shared/?.lua;common/media/lua/client/?.lua;'..package.path
package.loaded['ISUI/LootWindow/ISLootWindowContainerControls']=true
package.loaded['ISUI/LootWindow/ISLootWindowObjectControlHandler']=true
package.loaded['ISUI/ISToolTip']=true
local base={}
function base:derive(name) local o={Type=name};o.__index=o;return setmetatable(o,{__index=self}) end
function base:new() return setmetatable({},{__index=self}) end
function base:getButtonControl(title)
 self.control=self.control or {setEnable=function(self,value) self.enable=value end}
 self.control.title=title;return self.control
end
function base:addJoypadContextMenuOption(context,title) local o={title=title};context[#context+1]=o;return o end
ISLootWindowObjectControlHandler=base
ISToolTip={new=function() return {initialise=function() end} end}
local registered
ISLootWindowContainerControls={AddHandler=function(handler,right) assert(right);registered=handler end}
local active, installed, blocked=false,true,'Start the installed generator first.'
local vehicle,container={},{}
local part={getInventoryItem=function() return installed and {} or nil end,
 getItemContainer=function() return container end,getModData=function() return {active=active} end}
function vehicle:getPartById(id) if id=='CVUIMicrowave' then return part end end
function container:getVehicle() return vehicle end
function vehicle:getScript() return {getFullName=function() return 'Base.76chevyK20brickingIt' end} end
local current=vehicle
local player={getVehicle=function() return current end}
player.isDead=function() return false end
local near=true
vehicle.isStopped=function() return true end
vehicle.isInArea=function() return near end
vehicle.getZ=function() return 0 end
player.getZ=function() return 0 end
local realService=require 'CamperVanUI/Service'
local calls={}
package.loaded['CamperVanUI/Service']={microwaveAccessible=realService.microwaveAccessible,reason=function(_,_,key,op)
 assert(key=='microwave');return op=='start' and blocked or nil
end}
package.loaded['CamperVanUI/Actions']={run=function(p,v,key,op)
 calls[#calls+1]={p,v,key,op}
end}
getText=function(key) return key end
dofile('common/media/lua/client/CamperVanUI_MicrowaveControls.lua')
local handler=registered:new()
handler.container,handler.playerObj=container,player
assert(handler:shouldBeVisible())
local button=handler:getControl()
assert(button.title=='ContextMenu_Turn_On' and not button.enable and button.tooltip==blocked)
local context={};handler:handleJoypadContextMenu(context)
assert(context[1].notAvailable and context[1].toolTip.description==blocked)
blocked=nil
assert(handler:getControl().enable)
handler:perform();assert(calls[1][4]=='start' and calls[1][2]==vehicle)
active=true
button=handler:getControl()
assert(handler:shouldBeVisible() and button.title=='ContextMenu_Turn_Off' and button.enable)
handler:perform();assert(calls[2][4]=='stop')
-- A cargo container in the same vehicle must not get microwave controls.
handler.container={getVehicle=function() return vehicle end}
assert(not handler:shouldBeVisible());handler:perform();assert(#calls==2)
handler.container=container;current=nil;near=false
assert(not handler:shouldBeVisible());handler:perform();assert(#calls==2)
near=true
assert(handler:shouldBeVisible(),'outside at the truck bed is supported')
handler:perform();assert(calls[3][4]=='stop')
current=vehicle;installed=false
assert(not handler:shouldBeVisible())
-- Native container access must keep the running microwave visible.
local init
Events={OnGameBoot={Add=function(fn) init=fn end}}
package.loaded['CamperVanUI/Service']={microwaveAccessible=realService.microwaveAccessible}
dofile('common/media/lua/shared/CamperVanUI_Parts.lua')
vehicle.isStopped=function() return true end
installed=true
assert(CamperVanUIParts.access(vehicle,part,player))
current=nil;assert(CamperVanUIParts.access(vehicle,part,player))
near=false;assert(not CamperVanUIParts.access(vehicle,part,player))
print('microwave_controls_spec: passed (inventory controls, blocked states, controller options and active access)')
