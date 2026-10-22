require "Vehicles/ISUI/ISVehicleDashboard"
local Entry = require "CamperVanUI/RearEntry"
Events.OnEnterVehicle.Add(Entry.onEntered)
Events.OnSwitchVehicleSeat.Add(Entry.onEntered)
