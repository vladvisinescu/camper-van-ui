local T2 = {}
T2.scriptName = "Base.CVUIVWT2"
T2.awningPart = "CVUIT2Awning"
T2.glass = {"Windshield", "WindshieldRear", "WindowFrontLeft", "WindowFrontRight",
    "WindowRearLeft", "WindowRearRight", "CVUIT2WindowMiddleLeft", "CVUIT2WindowMiddleRight"}
T2.models = {
    {"DoorFrontLeft", "Default", "item"}, {"DoorFrontRight", "Default", "item"},
    {"DoorMiddleRight", "Default", "item"}, {"DoorRear", "Default", "item"},
    {"CVUIT2_ExteriorEquipment", "Default", "fixed"}, {"CVUIT2_RoofEquipment", "Default", "fixed"},
    {T2.awningPart, "Default", "fixed"},
    {"TireFrontLeft", "InflatedTirePlusWheel", "item"}, {"TireFrontRight", "InflatedTirePlusWheel", "item"},
    {"TireRearLeft", "InflatedTirePlusWheel", "item"}, {"TireRearRight", "InflatedTirePlusWheel", "item"},
}
for _,id in ipairs(T2.glass) do T2.models[#T2.models+1]={id,"Default","window"} end

function T2.matches(vehicle)
    local script = vehicle and vehicle:getScript()
    return script and script:getFullName() == T2.scriptName
end

function T2.part(vehicle)
    return T2.matches(vehicle) and vehicle:getPartById(T2.awningPart) or nil
end

function T2.reason(player, vehicle, open)
    if type(open) ~= "boolean" or not player or player:isDead() or not T2.matches(vehicle) then
        return "Unavailable T2 or invalid request."
    end
    local part = T2.part(vehicle)
    if not part or not part:getDoor() then return "Awning unavailable; restart after updating." end
    if part:getModData().CVUIT2AwningMoving then return "Wait for the awning to finish moving." end
    if not vehicle:isStopped() or math.abs(vehicle:getCurrentSpeedKmHour()) > 0.1 then
        return "Park the T2 before operating the awning."
    end
    if vehicle:getVehicleTowedBy() or vehicle:getVehicleTowing() then
        return "Disconnect towing before operating the awning."
    end
    if player:getVehicle() then
        if player:getVehicle() ~= vehicle then return "Get inside this T2 or stand beside its sliding door." end
    else
        if math.floor(player:getZ()) ~= math.floor(vehicle:getZ()) or not vehicle:isInArea("SeatRearRight", player) then
            return "Stand beside the sliding door."
        end
        local door = vehicle:getPartById("DoorMiddleRight")
        if not door or not door:getDoor() then return "Sliding door unavailable." end
        if door:getInventoryItem() and door:getDoor():isLocked() then return "Unlock the sliding door first." end
    end
    if part:getDoor():isOpen() == open then return "Awning is already in that position." end
end

function T2.canOperate(vehicle, part)
    return not part:getDoor():isOpen() and not part:getModData().CVUIT2AwningMoving
end

return T2
