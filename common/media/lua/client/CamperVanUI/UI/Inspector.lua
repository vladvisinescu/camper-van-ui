-- Build rows/actions from the existing snapshot and validators. Never mutates equipment.
local Definitions=require "CamperVanUI/Definitions"
local Equipment=require "CamperVanUI/Equipment"
local Service=require "CamperVanUI/Service"
local Actions=require "CamperVanUI/Actions"
local Scene=require "CamperVanUI/Room/Scene"
local M={}
local definitions={}
for _,d in ipairs(Definitions.modules) do definitions[d.key]=d end
local function state(s,key) return s.equipment[key] or {} end
local function statusTone(st)
    if st.unconfigured or (st.installed and (st.condition or 0)<=0) then return "warning" end
    return st.installed and "status" or "muted"
end
local function row(s,key)
    local d=definitions[key]
    local st=state(s,key)
    return {key=key,target=key,title=d.name,detail=Scene.status(st),statusTone=statusTone(st),compact=true,inline=true}
end
function M.build(s,player,vehicle,view)
    view=view or "overview"
    local m={title="YOUR CAMPER",rows={},actions={},view=view}
    local reasons={}
    local function add(key,operation,label)
        local item,reason
        if operation=="sleep" then reason=Actions.sleepReason(player,vehicle)
        elseif operation=="inventory" then
            if not state(s,"microwave").installed then reason="Install a microwave first."
            elseif not Service.microwaveAccessible(player,vehicle) then reason="Park and access the camper door." end
        else
            item=Actions.item(player,key,operation)
            reason=Service.reason(player,vehicle,key,operation,item)
        end
        m.actions[#m.actions+1]={key=key,operation=operation,label=label,reason=reason,
            tooltip=reason or (item and item:getDisplayName() or label)}
        if reason then reasons[reason]=true end
    end
    if view=="overview" then
        m.rows={row(s,"bed"),{title="Power",target="group:Power",compact=true,inline=true,
            statusTone=s.source and s.source~="No power" and "status" or "muted",
            detail=s.source or "No power"},
            {title="Water",target="group:Water",compact=true,inline=true,
                statusTone=s.water and (s.water.clean and "status" or "warning") or "muted",detail=s.water and
                string.format("%.1f / %.0f L. %s",s.water.amount,s.water.capacity,s.water.clean and "Clean" or "Tainted") or "No tank installed"},
            {title="Cooking",target="microwave",compact=true,inline=true,
                statusTone=statusTone(state(s,"microwave")),detail=Scene.status(state(s,"microwave"))}}
        local sleepReason=Actions.sleepReason(player,vehicle)
        m.rows[1].detail=sleepReason or "Ready to sleep"
        m.rows[1].statusTone=sleepReason and "warning" or "status"
        if s.inside then add("bed","sleep","Sleep") end
    elseif view=="equipment" or view:sub(1,6)=="group:" then
        local section=view:sub(7)
        m.title=view=="equipment" and "EQUIPMENT" or section:upper()
        for _,d in ipairs(Definitions.modules) do
            if view=="equipment" or d.section==section then m.rows[#m.rows+1]=row(s,d.key) end
        end
    elseif definitions[view] then
        local key,d=view,definitions[view]
        local st=state(s,key)
        m.title=d.name:upper()
        local lines={Scene.status(st),d.detail}
        local spec=Equipment.modules[key]
        if s.recoveryOnly then
            lines={"Exterior-only vehicle. Existing equipment can be recovered; new facilities are disabled."}
            if st.installed or st.unconfigured then
                if not s.inside then add(key,"remove","Recover "..d.name) end
                if key=="water" then add(key,"draw","Drain tank into empty bottle") end
                if key=="microwave" then add(key,"inventory","Recover food inventory") end
            else lines[#lines+1]="No equipment to recover." end
        elseif not st.installed and not st.unconfigured then
            if key=="bed" and s.nativeBeds then lines[#lines+1]="Install original beds through vehicle mechanics."
            else
                lines[#lines+1]="Item: "..spec.name..". Tool: Screwdriver."
                lines[#lines+1]="Cargo reservation: "..spec.cost.." units."
                if spec.mechanics then lines[#lines+1]="Requires Mechanics "..spec.mechanics.."." end
                lines[#lines+1]="Install outside beside the parked camper."
                add(key,"install","Install "..d.name)
            end
        elseif st.unconfigured then
            lines[#lines+1]="Remove and reinstall outside to finish setup."
            add(key,"remove","Remove "..d.name)
        else
            lines[#lines+1]=string.format("Condition: %.0f%%",st.conditionPercent or st.condition or 0)
            if key=="generator" then
                lines[#lines+1]=string.format("Vehicle fuel %.1f L. Reserve %.1f L.",s.tankFuel or 0,s.reserveFuel or 0)
            elseif st.charge then lines[#lines+1]=string.format("Charge: %.0f%%",st.charge*100)
            elseif key=="water" and s.water then
                lines[#lines+1]=string.format("%.1f / %.0f L. %s.",s.water.amount,s.water.capacity,s.water.clean and "Clean" or "Tainted")
            elseif key=="microwave" then
                lines[#lines+1]="Power: "..(s.source or "No power")
                if st.active then lines[#lines+1]=string.format("%.1f minutes remaining",st.remaining or 0) end
            elseif key=="rain" then
                lines[#lines+1]=st.reason or "Fixed roof collection kit."
                lines[#lines+1]="Rainwater contaminates clean tank water."
            elseif st.reason then lines[#lines+1]=st.reason end
            if not s.inside and not (key=="bed" and s.nativeBeds) then
                add(key,"remove","Remove "..d.name)
                if (st.conditionPercent or st.condition or 0)<100 then add(key,"repair","Repair "..d.name) end
            end
            if key=="bed" and s.inside then add(key,"sleep","Sleep") end
            if key=="generator" then
                if s.inside then add(key,st.active and "stop" or "start",st.active and "Stop generator" or "Start generator")
                else add(key,"refuel","Refuel generator") end
            elseif key=="microwave" then
                add(key,st.active and "stop" or "start",st.active and "Stop microwave" or "Start 10-minute cycle")
                add(key,"inventory","Food inventory")
            elseif key=="water" and s.inside then
                add(key,"fill","Fill tank");add(key,"draw","Fill empty bottle");add(key,"wash","Wash yourself")
            elseif key=="rain" and s.inside then
                add(key,s.rainEnabled and "disable" or "enable",s.rainEnabled and "Disable rain collection" or "Enable rain collection")
            end
        end
        m.rows[1]={key=key,title=d.name,detailLines=lines,statusTone=statusTone(st),compact=true}
    end
    -- Disabled buttons are accompanied by readable reasons, not tooltip-only state.
    local blocked={}
    for reason in pairs(reasons) do blocked[#blocked+1]=reason end
    table.sort(blocked)
    if #blocked>0 then m.rows[#m.rows+1]={title="Action requirements",detailLines=blocked,tone="warning",compact=true} end
    return m
end
return M
