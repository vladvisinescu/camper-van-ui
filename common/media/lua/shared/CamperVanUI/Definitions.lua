local Definitions = {}
Definitions.profiles = {
    ["Base.76chevyK20brickingIt"] = {
        name = "Chevrolet K20 / Bricking It", cargoPart = "CH76Trunk",
        area = "TruckBed", door = "TrunkDoor", rear = {"CVUICamperRear"},
    },
    ["Base.83gmcG1500lwb"] = {
        name = "GMC G-Series LWB", cargoPart = "GMC83Trunk",
        area = "TruckBed", door = "TrunkDoor", rear = {"RearLeft", "RearRight"},
    },
    ["Base.83gmcG1500aTeam"] = {
        name = "GMC G-Series A-Team", cargoPart = "GMC83Trunk",
        cargoParts = {"GMC83Trunk", "GMC83LeftRack", "GMC83RightRack"},
        area = "TruckBed", door = "TrunkDoor", rear = {"RearLeft", "RearRight"},
    },
}
local campers = {
    {"Trailer87Scamp13", "Scamp 13", {"FrontL", "FrontR", "BackL", "BackR"}},
    {"Trailer87Scamp16", "Scamp 16", {"FrontL", "FrontR", "RearL", "RearR", "BackL", "BackR"}},
    {"Trailer61Bambi16", "Bambi 16", {"FrontB", "SideB", "RearL", "RearR"}},
    {"Trailer54FlyingCloud22", "Flying Cloud 22", {"FrontB", "SideB", "FrontL", "FrontR", "RearL", "RearR"}},
    {"Trailer61Airflyte", "Airflyte", {"FrontL", "FrontR", "RearL", "RearR", "BackL", "BackR"}},
    {"Trailer61Astrodome", "Astrodome", {"FrontL", "FrontR", "RearL", "RearR", "BackL", "BackR", "FrontTop"}},
}
for _, row in ipairs(campers) do
    Definitions.profiles["Base." .. row[1]] = {
        name = row[2], cargoPart = "KI5CRFloor",
        cargoParts = {"KI5CRFloor", "KI5CRCabsSide", "KI5CRCabsTop", "KI5CRCabsBottom"},
        moduleCargo = {microwave = "KI5CRCabsBottom", battery = "KI5CRCabsSide",
            battery2 = "KI5CRCabsSide", water = "KI5CRCabsSide", solar = "KI5CRCabsTop", rain = "KI5CRCabsTop"},
        area = "SeatFrontRight", door = "DoorFrontRight", openDoorOutside = true,
        rear = row[3], nativeBeds = row[1] == "Trailer61Astrodome" and
            {"DAMNBedOne", "DAMNBedTwo", "DAMNBedThree"} or {"DAMNBedOne", "DAMNBedTwo"},
    }
end
function Definitions.profile(vehicle)
    local script = vehicle and vehicle:getScript()
    local profile = script and Definitions.profiles[script:getFullName()]
    if profile and profile.externalAPI then
        for _,id in ipairs(profile.cargoParts) do
            local part=vehicle:getPartById(id)
            if not part or not part:getItemContainer() then return nil end
        end
        local door=vehicle:getPartById(profile.door)
        if not door or not door:getDoor() then return nil end
        local rearSeats={}
        for _,id in ipairs(profile.rear) do rearSeats[script:getPassengerIndex(id)]=true end
        for _,id in ipairs(profile.nativeBeds or {}) do
            local bed=vehicle:getPartById(id)
            if not bed or not rearSeats[bed:getContainerSeatNumber()] then return nil end
        end
        local equipment=require "CamperVanUI/Equipment"
        for _,key in ipairs(equipment.order) do
            if not (key=="bed" and profile.nativeBeds) then
                local mount=vehicle:getPartById(equipment.modules[key].part)
                if not mount or mount:getLuaFunction("create")~="CamperVanUIParts.create"
                    or mount:getLuaFunction("init")~="CamperVanUIParts.init"
                    or (key=="generator" and mount:getLuaFunction("update")~="CamperVanUIParts.update") then
                    return nil
                end
            end
        end
    end
    return profile
end

Definitions.sections = {
    {name = "Overview", icon = "media/ui/vehicles/vehicle_mechanics.png"},
    {name = "Power", icon = "media/ui/vehicles/vehicle_ignitionON.png"},
    {name = "Water", icon = "Item_WaterDrop"},
    {name = "Cooking", icon = "media/ui/vehicles/vehicle_heaterON.png"},
    {name = "Sleep", icon = "media/ui/vehicles/vehicle_sleep.png"},
}

-- Equipment state comes from real vehicle parts.
Definitions.modules = {
    {key = "generator", name = "Generator", section = "Power", detail = "Vehicle petrol first, then a 10 L generator reserve. Also charges camper batteries."},
    {key = "battery", name = "Camper battery 1", section = "Power", detail = "Removable car battery. Independent of the starter battery."},
    {key = "battery2", name = "Camper battery 2", section = "Power", detail = "Second removable battery; powers cooking when the generator is off."},
    {key = "solar", name = "Solar panel", section = "Power", detail = "Requires a real PSR.SolarPanel from optional Plysken Solar Revolution. No vanilla panel recipe. Charges camper batteries while parked outdoors in daylight."},
    {key = "water", name = "Water tank", section = "Water", detail = "Craft with Welding 3; install with Mechanics 2. Underbody 40 L tank; uses no cargo space. Empty before removal."},
    {key = "rain", name = "Rain collection kit", section = "Water", detail = "Fixed roof gutters and tank inlet. Craft from a tarp, pipes and tape; install with Mechanics 1. Enable inside; collects while parked outdoors. Rainwater contaminates clean tank water."},
    {key = "microwave", name = "Microwave", section = "Cooking", detail = "Native food heating; generator or camper batteries. Real 5-unit food compartment."},
    {key = "bed", name = "Bed", section = "Sleep", detail = "Reserves cargo space permanently. Existing Campers! beds retain their native mechanics and occupancy."},
}

function Definitions.getProfile(scriptName)
    return Definitions.profiles[scriptName]
end

return Definitions
