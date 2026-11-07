package.path = "packages/VolkswagenT2/common/media/lua/shared/?.lua;common/media/lua/shared/?.lua;" .. package.path
local events = {}
Events = setmetatable({}, {__index = function(t, key)
    local event = {Add=function(fn) events[key]=fn end};rawset(t,key,event);return event
end})
function isClient() return true end
package.preload["Vehicles/ISUI/ISVehicleMenu"] = function() return {} end
ISVehicleMenu = {showRadialMenu=function() end,showRadialMenuOutside=function() end}
local T2 = require "CVUIT2/Vehicle"
local parts, calls = {}, {}
for _, id in ipairs(T2.glass) do
    local p = {condition=100,item={},broken=false,open=false}
    function p:getInventoryItem() return self.item end
    function p:getCondition() return self.condition end
    function p:getId() return id end
    function p:getWindow()
        return {isDestroyed=function() return self.broken end,isOpen=function() return self.open end}
    end
    function p:setModelVisible(model,visible)
        assert(model=="Default");self.visible=visible;calls[#calls+1]={id=id,visible=visible}
    end
    parts[id]=p
end
local present = true
local vehicle = {getScript=function() return {getFullName=function() return T2.scriptName end} end,
    getPartById=function(_,id) return parts[id] end,getSquare=function() return present and {} or nil end}
require "CVUIT2_Parts"
for _,p in pairs(parts) do CVUIT2Parts.init(vehicle,p) end
dofile("packages/VolkswagenT2/common/media/lua/client/CVUIT2_Controls.lua")
local function tick() for _=1,15 do events.OnTick() end end
tick();assert(#calls==8)
tick();assert(#calls==16)
parts.Windshield.visible=false;tick();assert(#calls==24 and parts.Windshield.visible)
for _,id in ipairs(T2.glass) do
    local before=#calls
    parts[id].broken=true;tick()
    assert(#calls==before+8 and not parts[id].visible)
    parts[id].broken=false;parts[id].condition=0;tick();assert(#calls==before+16 and not parts[id].visible)
    parts[id].condition=100;tick();assert(#calls==before+24 and parts[id].visible)
    parts[id].item=nil;tick();assert(not parts[id].visible)
    parts[id].item={};tick();assert(parts[id].visible)
end
local before=#calls
present=false;tick();assert(#calls==before and CVUIT2Parts.tracked()[vehicle]==nil)
print("t2_glass_spec: eight independent panes, removal/repair, bounded public setters and unload passed")
