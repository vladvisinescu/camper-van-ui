package.path = "packages/VolkswagenT2/common/media/lua/shared/?.lua;" .. package.path
local events = {}
Events = setmetatable({}, {__index = function(t, key)
    local event = {Add = function(fn) events[key] = fn end}; rawset(t, key, event); return event
end})
local client, server, now = false, false, 1000
function isClient() return client end
function isServer() return server end
function getTimestampMs() return now end
function sendServerCommand() end
local T2 = require "CVUIT2/Vehicle"
local open, data, animations, transmissions = false, {}, {}, 0
local door = {isOpen=function() return open end, setOpen=function(_, v) open=v end}
local part = {getDoor=function() return door end, getModData=function() return data end,
    getId=function() return T2.awningPart end}
local locked, stopped, speed, towing, present, scriptName, near = false, true, 0, nil, true, T2.scriptName, true
local access = {getInventoryItem=function() return {} end,
    getDoor=function() return {isLocked=function() return locked end} end}
local vehicle = {
    getScript=function() return {getFullName=function() return scriptName end} end,
    getPartById=function(_, id) if id==T2.awningPart then return part elseif id=="DoorMiddleRight" then return access end end,
    isStopped=function() return stopped end, getCurrentSpeedKmHour=function() return speed end,
    getVehicleTowedBy=function() return towing end, getVehicleTowing=function() return nil end,
    isInArea=function() return near end, getZ=function() return .01 end,
    getSquare=function() return present and {} or nil end, getId=function() return 42 end,
    transmitPartDoor=function() transmissions=transmissions+1 end,
    transmitPartModData=function() transmissions=transmissions+1 end,
    playPartAnim=function(_, _, anim) animations[#animations+1]=anim end,
}
local dead, occupant, playerZ = false, nil, 0
local player = {isDead=function() return dead end, getVehicle=function() return occupant end,
    getZ=function() return playerZ end}
function getVehicleById(id) return id==42 and vehicle or nil end
dofile("packages/VolkswagenT2/common/media/lua/server/CVUIT2_Awning.lua")
CVUIT2Parts.createAwning(vehicle, part)
events.OnGameBoot() -- The standalone package must boot without CamperVanUI.
local marker, sends = nil, 0
function instanceItem(kind) assert(kind == "VWT2.CamperSpace"); return {} end
local seat = {
    getInventoryItem = function() return marker end,
    setInventoryItem = function(_, item) marker = item end,
    getItemContainer = function() return nil end,
}
local van = {transmitPartItem = function() sends = sends + 1 end}
CVUIT2Parts.initPlace(van, seat)
CVUIT2Parts.initPlace(van, seat)
assert(marker and sends == 1 and not CVUIT2Parts.noStorage())
local function reject()
    local count=transmissions
    assert(not CVUIT2Awning.apply(player, vehicle, true))
    assert(not open and count==transmissions)
end
dead=true; reject(); dead=false
near=false; reject(); near=true
locked=true; reject(); locked=false
playerZ=1; reject(); playerZ=0
occupant={}; reject(); occupant=nil
scriptName="Base.Van"; reject(); scriptName=T2.scriptName
stopped=false; reject(); stopped=true
speed=1; reject(); speed=0
towing={}; reject(); towing=nil
assert(not CVUIT2Awning.apply(player, vehicle, "true"))
client=true; reject(); client=false
local count=transmissions
for _, args in ipairs({{}, {vehicle=0/0,open=true}, {vehicle=-1,open=true},
    {vehicle=42.5,open=true}, {vehicle=42,open="true"}, {vehicle=99,open=true}}) do
    events.OnClientCommand("CVUIT2", "awning", player, args)
end
assert(transmissions==count and not open)
assert(CVUIT2Awning.apply(player, vehicle, true))
assert(open and data.CVUIT2AwningMoving and animations[#animations]=="Open")
assert(not T2.canOperate(vehicle, part))
assert(not CVUIT2Awning.apply(player, vehicle, false))
local function tick() for _=1,15 do events.OnTick() end end
now=3300; tick(); assert(not data.CVUIT2AwningMoving and open)
assert(not T2.canOperate(vehicle, part))
assert(CVUIT2Awning.apply(player, vehicle, false))
assert(not open and not T2.canOperate(vehicle, part))
now=5600; tick(); assert(T2.canOperate(vehicle, part))
occupant=vehicle; near=false; locked=true
assert(CVUIT2Awning.apply(player, vehicle, true)) -- native occupant may control it
now=7900; tick(); towing={}; tick()
assert(not open and data.CVUIT2AwningMoving and animations[#animations]=="Close")
towing=nil; now=10200; tick(); assert(T2.canOperate(vehicle, part))
near=true; locked=false; occupant=nil
assert(CVUIT2Awning.apply(player, vehicle, true))
CVUIT2Parts.init(vehicle, part) -- reload retains the target; clears transient motion
assert(open and not data.CVUIT2AwningMoving)
present=false; tick(); assert(CVUIT2Parts.tracked()[vehicle]==nil)
print("t2_awning_spec: authority, access, motion, towing, endpoints and reload passed")
