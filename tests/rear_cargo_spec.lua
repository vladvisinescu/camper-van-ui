package.path = 'common/media/lua/shared/?.lua;' .. package.path

local boot, start
Events = {OnGameBoot = {Add = function(fn) boot = fn end},
    OnGameStart = {Add = function(fn) start = fn end}}
local originalCalls, originalResult = 0, false
local original = function()
    originalCalls = originalCalls + 1
    return originalResult
end
Vehicles = nil
dofile('common/media/lua/shared/CamperVanUI_CargoAccess.lua')
boot()
Vehicles = {ContainerAccess = {TruckBed = original}}
assert(Vehicles.ContainerAccess.TruckBed == original, 'wrap only after game scripts load')
start()
local access = Vehicles.ContainerAccess.TruckBed
boot()
assert(Vehicles.ContainerAccess.TruckBed == access, 'boot must not stack wrappers')

local name, seat = 'Base.76chevyK20brickingIt', 2
local vehicle = {
    getScript = function() return {
        getFullName = function() return name end,
        getPassengerIndex = function() return 2 end,
    } end,
    getSeat = function() return seat end,
}
local current = vehicle
local player = {getVehicle = function() return current end}
local id = 'CH76Trunk'
local part = {getId = function() return id end}

-- With no microwave installed the native rear-seat loot list previously had
-- zero entries. Only the existing main cargo must become reachable.
local candidates = {'CH76Trunk', 'TruckBed', 'CH76Roofrack', 'CH76TruckBedExtras'}
local visible = {}
for _, candidate in ipairs(candidates) do
    id = candidate
    if access(vehicle, part, player) then visible[#visible + 1] = candidate end
end
assert(#visible == 1 and visible[1] == 'CH76Trunk')
id = 'CH76Trunk'
for _, cab in ipairs({0, 1}) do
    seat = cab
    assert(not access(vehicle, part, player), 'preserve cab access restrictions')
end
seat = 2
current = nil
assert(not access(vehicle, part, player), 'preserve closed-door exterior restriction')
originalResult = true
assert(access(vehicle, part, player), 'preserve native open-door exterior access')
originalResult = false
current = {}
assert(not access(vehicle, part, player), 'do not reach cargo from another vehicle')
current = vehicle
name = 'Base.OtherTruck'
assert(not access(vehicle, part, player), 'do not change other vehicle profiles')
originalResult = true
assert(access(vehicle, part, player), 'chain the existing callback for other mods')
assert(originalCalls > 0)
print('rear_cargo_spec: passed (empty rear loot list, existing cargo only, cab/exterior isolation and callback chaining)')
