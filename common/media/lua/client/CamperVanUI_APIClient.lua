local API = require "CamperVanUI_API"
local Snapshot = require "CamperVanUI/VehicleSnapshot"
local function copy(value,depth)
    depth=depth or 0
    if depth>6 then return nil end
    local kind=type(value)
    if kind=="string" then return value:sub(1,160) end
    if kind=="number" then return value==value and math.abs(value)<math.huge and value or nil end
    if kind=="boolean" then return value end
    if kind~="table" then return nil end
    local out={};local count=0
    for key,item in pairs(value) do
        count=count+1;if count>128 then break end
        if type(key)=="string" or type(key)=="number" then out[key]=copy(item,depth+1) end
    end
    return out
end
local function available(player,vehicle)
    return vehicle and vehicle:getSquare()
        -- Test loaded membership directly; a square alone can outlive removal.
        -- Moving-object indices are not the public telemetry boundary.
        and getCell():getVehicles():contains(vehicle)
        and Snapshot.profile(vehicle) and Snapshot.accessible(player,vehicle)
end
function API.getTelemetry(player,vehicle)
    vehicle=vehicle or (player and player:getVehicle())
    if not available(player,vehicle) then return nil,"unavailable_or_inaccessible" end
    local ok,snapshot=pcall(Snapshot.read,player,vehicle,true)
    if not ok or not snapshot then return nil,"telemetry_unavailable" end
    local result=copy(snapshot)
    result.vehicleId=vehicle:getId()
    result.scriptName=vehicle:getScript():getFullName()
    result.freshness="loaded"
    result.sampledAt=getTimestampMs()
    return result
end
function API.canOpenDashboard(player,vehicle)
    vehicle=vehicle or (player and player:getVehicle())
    if not available(player,vehicle) then return false,"unavailable_or_inaccessible" end
    return true
end
function API.openDashboard(player,vehicle)
    vehicle=vehicle or (player and player:getVehicle())
    if not API.canOpenDashboard(player,vehicle) then return false,"unavailable_or_inaccessible" end
    local ok,Window=pcall(require,"CamperVanUI/Window")
    if not ok then return false,"ui_unavailable" end
    local existing=Window.instances[player:getPlayerNum()]
    if existing and existing.vehicle==vehicle then return true end
    if existing then existing:close() end
    Window.toggle(player,vehicle)
    return Window.instances[player:getPlayerNum()]~=nil
end
API._enableClient()
return API
