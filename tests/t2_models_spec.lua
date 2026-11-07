package.path = "packages/VolkswagenT2/common/media/lua/shared/?.lua;common/media/lua/shared/?.lua;" .. package.path
local events={}
Events=setmetatable({},{__index=function(t,key)
    local e={Add=function(f) events[key]=f end};rawset(t,key,e);return e
end})
function isClient() return true end
package.preload["Vehicles/ISUI/ISVehicleMenu"]=function() return {} end
ISVehicleMenu={showRadialMenu=function() end,showRadialMenuOutside=function() end}
local T2=require 'CVUIT2/Vehicle'
local parts,calls={},0
for _,entry in ipairs(T2.models) do
    local id,model,kind=entry[1],entry[2],entry[3]
    local p={item=kind~='fixed' and {} or nil,visible=false,kind=kind}
    function p:getInventoryItem() return self.item end
    function p:getCondition() return 100 end
    function p:getId() return id end
    function p:getWindow() return {isDestroyed=function() return false end,isOpen=function() return false end} end
    function p:setModelVisible(m,v) assert(m==model);self.visible=v;calls=calls+1 end
    parts[id]=p
end
local vehicle={getScript=function() return {getFullName=function() return T2.scriptName end} end,
    getSquare=function() return {} end,getPartById=function(_,id) return parts[id] end}
require 'CVUIT2_Parts'
events.OnSpawnVehicleEnd(vehicle)
dofile('packages/VolkswagenT2/common/media/lua/client/CVUIT2_Controls.lua')
local function tick() for _=1,15 do events.OnTick() end end
tick();assert(calls==19)
tick();assert(calls==38) -- reassert after an asynchronous native rebuild
for id,p in pairs(parts) do
    if p.kind=='item' then
        local before=calls;p.item=nil;tick();assert(not p.visible and calls==before+19,id)
        p.item={};tick();assert(p.visible and calls==before+38,id)
    end
end
parts.CVUIT2_RoofEquipment.visible=false;tick();assert(parts.CVUIT2_RoofEquipment.visible)
local before=calls;tick();assert(calls==before+19)
print('t2_models_spec: async registration, fixed hardware, door/tire install state and rebuild recovery passed')
