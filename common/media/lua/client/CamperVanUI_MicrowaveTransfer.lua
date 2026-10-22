require "TimedActions/ISInventoryTransferAction"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"

local function mount(container)
    local vehicle = container and container:getVehicle()
    local part = vehicle and Equipment.part(vehicle, "microwave")
    if part and part:getItemContainer() == container then return part, vehicle end
end

local function blocked(action)
    for _, container in pairs({action.srcContainer, action.destContainer}) do
        local part, vehicle = mount(container)
        if part then
            if not Equipment.installed(vehicle, "microwave") or not Service.microwaveAccessible(action.character, vehicle) then
                return "Park and access the installed camper microwave."
            end
            if part:getModData().active then return "Switch off the camper microwave before moving items." end
        end
    end
end

if not ISInventoryTransferAction.CamperVanUIMicrowaveWrapped then
    ISInventoryTransferAction.CamperVanUIMicrowaveWrapped = true
    local originalValid = ISInventoryTransferAction.isValid
    function ISInventoryTransferAction:isValid()
        local reason = blocked(self)
        if reason then
            if not self.CamperVanUITransferWarning then
                self.CamperVanUITransferWarning = true
                HaloTextHelper.addBadText(self.character, reason)
            end
            return false
        end
        return originalValid(self)
    end

    local originalStart = ISInventoryTransferAction.start
    function ISInventoryTransferAction:start()
        local containers, hasCamperMicrowave = {}, false
        for _, container in pairs({self.srcContainer, self.destContainer}) do
            if mount(container) and container:getType() == "microwave" then
                containers[container] = container:getType()
                hasCamperMicrowave = true
            end
        end
        if not hasCamperMicrowave then return originalStart(self) end
        local reason = blocked(self)
        if reason then
            HaloTextHelper.addBadText(self.character, reason)
            self:forceStop()
            return
        end
        -- Vanilla start calls IsoStove.Activated() on every microwave parent.
        -- Ours is a BaseVehicle. Suppress only that type-specific branch for
        -- this synchronous call; retain actual Java containers for transactions.
        -- Restore even if another wrapper/native callback raises an error.
        for container in pairs(containers) do container:setType("CamperVanUITransfer") end
        local ok, result = pcall(originalStart, self)
        for container, originalType in pairs(containers) do container:setType(originalType) end
        if not ok then error(result) end
        return result
    end
end
