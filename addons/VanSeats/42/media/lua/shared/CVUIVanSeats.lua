local API = require "CamperVanUI_API"
Events.OnGameBoot.Add(function()
    local ok, reason = API.registerProfile("CamperVanUI.VanSeats", "Base.VanSeats", {
        name = "Passenger Van", cargoPart = "TruckBed", area = "TruckBed",
        door = "DoorRear", rear = {"MiddleLeft", "MiddleRight"},
    })
    if not ok then print("[CamperVanUI] VanSeats unavailable: " .. tostring(reason)) end
end)
