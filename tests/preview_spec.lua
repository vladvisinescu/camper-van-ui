package.path = 'common/media/lua/shared/?.lua;common/media/lua/client/?.lua;' .. package.path
local Snapshot = require 'CamperVanUI/VehicleSnapshot'
isClient = function() return false end
local name = 'Base.76chevyK20brickingIt'
local capacity, used, capacityMultiplier = 97, 23.5, 1
local container = {getCapacityWeight = function() return used end,
    getEffectiveCapacity=function(_, player) assert(player); return capacity * capacityMultiplier end}
local part = {
    getId = function() return 'CH76Trunk' end,
    getItemContainer = function() return container end,
    getContainerCapacity = function(_, player) assert(player); return capacity end,
    getCondition = function() return 74 end,
}
local vehicle = {
    getScript = function() return {getFullName = function() return name end} end,
    getCurrentSpeedKmHour = function() return -12 end,
    getPartById = function(_, id) if id == 'CH76Trunk' then return part end end,
    isInArea = function() return false end,
    getPartCount = function() return 3 end,
    getPartByIndex = function(_,index) return {
        getCategory=function() return index==2 and 'nodisplay' or 'bodywork' end,
        getCondition=function() return ({80,40,0})[index+1] end,
    } end,
}
vehicle.getZ = function() return 0 end
local current = vehicle
local player = {
    getVehicle = function() return current end,
    isDead = function() return false end,
    getPlayerNum = function() return 0 end,
}
player.getZ = function() return 0 end
local Service = require 'CamperVanUI/Service'
local reconcile,temperature=Service.reconcile,Service.temperature
Service.reconcile=function() error('public read reconciled cargo') end
Service.temperature=function() error('public read changed temperature') end
isClient=function() return true end
assert(Snapshot.read(player,vehicle,true))
isClient=function() return false end
Service.reconcile,Service.temperature=reconcile,temperature
local data = assert(Snapshot.read(player, vehicle))
assert(data.generalCondition==60, "general condition matches mechanics and excludes hidden camper mounts")
assert(data.used == 23.5 and data.capacity == 97 and data.moving)
capacity = 80
assert(Snapshot.read(player, vehicle).capacity == 80, 'must read live capacity')
capacity=130;capacityMultiplier=1.3
local organized=Snapshot.read(player, vehicle)
assert(organized.capacity==169 and organized.storage[1].capacity==169, 'match inventory effective capacity, including traits')
container = nil
assert(Snapshot.read(player, vehicle).capacity == nil, 'missing cargo is not zero capacity')
current = nil
assert(Snapshot.read(player, vehicle) == nil, 'close when player exits')
current = vehicle
name = 'Base.UnknownTruck'
assert(Snapshot.read(player, vehicle) == nil, 'do not support arbitrary vehicles')
name = 'Base.76chevyK20brickingIt'

-- Exercise the actual radial wrapper with vanilla-style open/close behavior.
package.loaded['Vehicles/ISUI/ISVehicleMenu'] = true
package.loaded['CamperVanUI/Window'] = {toggle = function() end}
package.loaded['CamperVanUI/Actions'] = {inventory = function() end}
package.loaded['CamperVanUI/RearEntry'] = {enter = function() end}
local visible, paused, slices = false, false, {}
local sliceTextures = {}
local pendingOpen = false
local menu = {
    isReallyVisible = function() return visible end,
    addSlice = function(_, label, texture)
        slices[#slices + 1] = label
        sliceTextures[label] = texture
    end,
}
getPlayerRadialMenu = function() return menu end
getTexture = function(path) return path end
UIManager = {getSpeedControls = function()
    return {getCurrentGameSpeed = function() return paused and 0 or 1 end}
end}
ISVehicleMenu = {showRadialMenu = function()
    if paused then return 'original' end
    slices = {}
    if visible then
        visible = false
    else
        pendingOpen = true
        slices[1] = 'Vanilla entry'
    end
    return 'original'
end}
dofile('common/media/lua/client/CamperVanUI_Radial.lua')
assert(ISVehicleMenu.showRadialMenu(player) == 'original')
assert(#slices == 2 and slices[1] == 'Vanilla entry' and slices[2] == 'Camper Van UI')
assert(sliceTextures['Camper Van UI'] == 'media/textures/CamperVanUI/Menu/camper.png')
assert(not visible and pendingOpen, 'entry must be added before queued UI becomes visible')
visible, pendingOpen = true, false
ISVehicleMenu.showRadialMenu(player)
assert(not visible and #slices == 0, 'closing must not add a slice')
name = 'Base.UnknownTruck'
ISVehicleMenu.showRadialMenu(player)
assert(#slices == 1, 'unsupported vehicle retains only original entries')
paused = true
name = 'Base.76chevyK20brickingIt'
ISVehicleMenu.showRadialMenu(player)
assert(#slices == 1, 'paused call must not append entries')
local wrapped = ISVehicleMenu.showRadialMenu
dofile('common/media/lua/client/CamperVanUI_Radial.lua')
assert(ISVehicleMenu.showRadialMenu == wrapped, 'wrapper installs once')
-- Outside menu follows the same deferred-display / close semantics.
current = nil
vehicle.isInArea = function() return true end
paused, visible, pendingOpen = false, false, false
ISVehicleMenu.getVehicleToInteractWith = function() return vehicle end
-- Install a fresh outside implementation, as the stub was absent at first load.
ISVehicleMenu.CamperVanUIOutsideWrapped = nil
ISVehicleMenu.showRadialMenuOutside = function()
    slices = {}
    if visible then visible = false else pendingOpen = true; slices[1] = 'Mechanics' end
end
dofile('common/media/lua/client/CamperVanUI_Radial.lua')
ISVehicleMenu.showRadialMenuOutside(player)
assert(#slices == 3 and slices[2] == 'Enter camper' and slices[3] == 'Camper equipment')
assert(sliceTextures['Enter camper'] == 'media/textures/CamperVanUI/Menu/enter.png')
assert(sliceTextures['Camper equipment'] == 'media/textures/CamperVanUI/Menu/equipment.png')
visible, pendingOpen = true, false
ISVehicleMenu.showRadialMenuOutside(player)
assert(#slices == 0, 'outside close must not append equipment')
local originalParts = vehicle.getPartById
vehicle.isStopped = function() return true end
vehicle.getPartById = function(self, id)
    if id == 'CVUIMicrowave' then return {getModData=function() return {CamperVanUIInstalled=true} end, getInventoryItem = function() return {getFullType=function() return 'Base.Mov_Microwave' end} end} end
    return originalParts(self, id)
end
ISVehicleMenu.showRadialMenuOutside(player)
assert(#slices == 4 and slices[4] == 'Microwave', 'installed microwave gets an outside shortcut')
assert(sliceTextures['Microwave'] == 'media/textures/CamperVanUI/Menu/microwave.png')
vehicle.isStopped = function() return false end
ISVehicleMenu.showRadialMenuOutside(player)
assert(#slices == 3, 'no microwave access while moving')
print('preview_spec: passed (live snapshot and radial integration)')

local profile=require('CamperVanUI/Definitions').getProfile(name)
profile.recoveryOnly=true
vehicle.isStopped=function() return true end
visible=false
ISVehicleMenu.showRadialMenuOutside(player)
assert(#slices==3 and slices[2]=='Recover equipment' and slices[3]=='Recover food')
vehicle.getPartById=originalParts
ISVehicleMenu.showRadialMenuOutside(player)
assert(#slices==1,'empty exterior-only vehicles expose no camper entry or equipment menu')
profile.recoveryOnly=nil
print('recovery radial: empty exterior-only vehicle stays native; existing equipment has recovery-only shortcuts')
