local Service = require "CamperVanUI/Service"
local Equipment = require "CamperVanUI/Equipment"

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= "CamperVanUI" or command ~= "state" then return end
    local vehicle = getVehicleById(args.vehicle)
    if not vehicle then return end
    for id, capacity in pairs(args.capacities or {}) do
        local part = vehicle:getPartById(id)
        if part then part:setContainerCapacity(capacity) end
    end
    local cargo = Service.cargo(vehicle)
    if cargo then cargo:setContainerCapacity(args.capacity) end
    local part = Equipment.part(vehicle, "microwave")
    if part and part:getItemContainer() then
        Service.setTemperature(part:getItemContainer(), args.heating)
    end
end)

-- Also apply native part snapshots after streaming a vehicle into view, without
-- polling every vehicle or requiring that the camper dashboard be open.
Events.OnRefreshInventoryWindowContainers.Add(function(page, stage)
    if not isClient() or stage ~= "buttonsAdded" then return end
    local seen = {}
    for _, button in ipairs(page.backpacks) do
        local vehicle = button.inventory and button.inventory:getVehicle()
        if vehicle and not seen[vehicle] and Service.cargo(vehicle) then
            seen[vehicle] = true
            Service.reconcile(vehicle)
            Service.temperature(vehicle)
                end
    end
end)
