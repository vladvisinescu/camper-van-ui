local Definitions = require "CamperVanUI/Definitions"
local Equipment = require "CamperVanUI/Equipment"
CamperVanUIAPI = CamperVanUIAPI or {}
local API = CamperVanUIAPI
API.API_VERSION = "1.0.0"
local ids, total, closed = {}, 0, false
local capabilities = {["profiles.register"]=true,["items.register"]=true}
local function idValid(id)
    return type(id)=="string" and #id<=80 and id:match("^[%w][%w_.%-]+%.[%w_.%-]+$") ~= nil
end
local function word(value)
    return type(value)=="string" and #value>0 and #value<=100 and value:match("^[%w_.%- ]+$") ~= nil
end
local function copy(value)
    if type(value)~="table" then return value end
    local result={};for k,v in pairs(value) do result[k]=copy(v) end;return result
end
local function array(source, maximum)
    if type(source)~="table" or #source<1 or #source>maximum then return nil end
    local entries=0
    for key in pairs(source) do
        if type(key)~="number" or key<1 or key>#source or key~=math.floor(key) then return nil end
        entries=entries+1
    end
    if entries~=#source then return nil end
    local result,seen={},{}
    for _,value in ipairs(source) do
        if not word(value) or seen[value] then return nil end
        result[#result+1]=value;seen[value]=true
    end
    return result
end
function API.getVersion() return API.API_VERSION end
function API.hasCapability(name) return capabilities[name]==true end
function API.getCapabilities() return copy(capabilities) end
function API.registerProfile(id, scriptName, definition)
    if closed then return false,"registration_closed" end
    if not idValid(id) or ids[id] or total>=64 or not word(scriptName)
        or Definitions.getProfile(scriptName) or type(definition)~="table" then return false,"invalid_or_duplicate" end
    local d=definition
    if not word(d.name) or not word(d.cargoPart) or not word(d.area) or not word(d.door) then return false,"invalid_profile" end
    local profile={name=d.name,cargoPart=d.cargoPart,area=d.area,door=d.door,
        openDoorOutside=d.openDoorOutside==true,rear=array(d.rear,16)}
    if not profile.rear then return false,"invalid_rear" end
    profile.cargoParts=d.cargoParts and array(d.cargoParts,16) or {d.cargoPart}
    profile.nativeBeds=d.nativeBeds and array(d.nativeBeds,8) or nil
    if not profile.cargoParts or (d.nativeBeds and not profile.nativeBeds) then return false,"invalid_parts" end
    local cargoSet={};for _,part in ipairs(profile.cargoParts) do cargoSet[part]=true end
    if not cargoSet[profile.cargoPart] then return false,"main_cargo_missing" end
    if d.moduleCargo then
        if type(d.moduleCargo)~="table" then return false,"invalid_module_cargo" end
        profile.moduleCargo={}
        for key,part in pairs(d.moduleCargo) do
            if not Equipment.modules[key] or not cargoSet[part] then return false,"invalid_module_cargo" end
            profile.moduleCargo[key]=part
        end
    end
    local script=getScriptManager():getVehicle(scriptName)
    if not script or not script:getModel() then return false,"missing_vehicle_asset" end
    if not script:getAreaById(profile.area) or not script:getPartById(profile.door) then return false,"missing_access_asset" end
    for _,part in ipairs(profile.cargoParts) do if not script:getPartById(part) then return false,"missing_cargo_asset" end end
    for _,part in ipairs(profile.nativeBeds or {}) do if not script:getPartById(part) then return false,"missing_bed_asset" end end
    for _,seatId in ipairs(profile.rear) do
        local seat=script:getPassengerIndex(seatId)
        local passenger=seat and seat>0 and script:getPassenger(seat)
        if not passenger or not passenger:getPositionById("inside") or not passenger:getPositionById("outside") then
            return false,"missing_rear_asset"
        end
    end
    for _,key in ipairs(Equipment.order) do
        if not (key=="bed" and profile.nativeBeds) and not script:getPartById(Equipment.modules[key].part) then
            return false,"missing_equipment_asset"
        end
    end
    -- Live objects must also prove that cargo really is storage and access a door.
    profile.externalAPI=true
    Definitions.profiles[scriptName]=profile
    ids[id]=true;total=total+1
    return true
end
function API.registerCompatibleItem(id,key,fullType)
    if closed then return false,"registration_closed" end
    local module=Equipment.modules[key]
    if not idValid(id) or ids[id] or total>=64 or not module or not word(fullType) then return false,"invalid_or_duplicate" end
    for _,existing in ipairs(module.items) do if existing==fullType then return false,"duplicate_item" end end
    local manager=getScriptManager()
    local template=manager:FindItem(fullType)
    local reference=manager:FindItem(module.items[1])
    if not template or not reference or template:getItemType()~=reference:getItemType()
        or template:getConditionMax()<=0 then return false,"incompatible_item_script" end
    -- Native instances are validation-only and are never retained or installed.
    local ok,item=pcall(instanceItem,fullType)
    if not ok or not item then return false,"item_unavailable" end
    if module.battery and (not instanceof(item,"DrainableComboItem") or not item.getCurrentUsesFloat) then
        return false,"incompatible_battery"
    end
    if key=="water" then
        local fluid=item:getFluidContainer()
        if not fluid or fluid:getCapacity()~=40 or not fluid:isEmpty() then return false,"incompatible_water_tank" end
    end
    module.items[#module.items+1]=fullType
    ids[id]=true;total=total+1
    return true
end
-- Only internal client installation adds client capabilities; no UI require on servers.
function API._enableClient() capabilities["telemetry.read"]=true;capabilities["dashboard.open"]=true end
if Events then
    local function close() closed=true end
    if Events.OnGameStart then Events.OnGameStart.Add(close) end
    if Events.OnInitGlobalModData then Events.OnInitGlobalModData.Add(close) end
end
return API
