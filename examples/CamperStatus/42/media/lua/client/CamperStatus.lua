-- Optional addon. The core mods do not require each other.
Events.OnGameStart.Add(function()
    local camper,zb=CamperVanUIAPI,ZomBoyAPI
    if not camper or not zb or not camper.hasCapability("telemetry.read")
        or not camper.hasCapability("dashboard.open") or not zb.hasCapability("terminal.pageActions") then return end
    local snapshot
    local function refresh(context) snapshot=camper.getTelemetry(context.player) end
    zb.registerTerminalPage("CamperStatus.overview",{
        title="CAMPER STATUS",order=40,onOpen=refresh,
        render=function(panel,context)
            local lines={"CAMPER LINK // LAST SAMPLE", "NO LOADED CAMPER // REFRESH INSIDE"}
            if snapshot then
                lines={"CAMPER LINK // LAST SAMPLE", snapshot.moving and "MOVING" or "PARKED",
                    string.format("CAMPER POWER %.0f%% + %.0f%%",
                        (snapshot.equipment.battery.charge or 0)*100,(snapshot.equipment.battery2.charge or 0)*100),
                    string.format("GENERATOR FUEL %.1f L",snapshot.reserveFuel or 0),
                    snapshot.water and string.format("WATER %.1f / %.0f L // %s", snapshot.water.amount,
                        snapshot.water.capacity,snapshot.water.clean and "CLEAN" or "TAINTED") or "NO WATER TANK",
                    string.format("CARGO %.1f / %.0f", snapshot.used or 0,snapshot.capacity or 0)}
            end
            for index,line in ipairs(lines) do
                panel:drawText(line,context.x,context.y+(index-1)*28,
                    context.green.r,context.green.g,context.green.b,1,UIFont.CodeSmall)
            end
        end,
        actions={
            {id="CamperStatus.refresh",title="REFRESH SAMPLE",onActivate=refresh},

        },
    })
end)
