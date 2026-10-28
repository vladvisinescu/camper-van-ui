-- Server files load after the early shared OnGameBoot script-patching phase.
require "Vehicles/Vehicles"
local Updates = require "CamperVanUI/Updates"
Updates.installEngineHook()
