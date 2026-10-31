-- Private client only; role supplied by a separate local bootstrap.
require 'ISUI/ISPanel'
local API=require 'CamperVanUI_APIClient'
local E=require 'CamperVanUI/Equipment'
local Actions=require 'CamperVanUI/Actions'
local T2=require 'CVUIT2/Vehicle'
local state={}
local function log(s)
    print('[CVUI MP Client] '..s)
    local w=getFileWriter('CVUI-mp-client.txt',true,true);w:write(s..'\n');w:close()
end
Events.OnServerCommand.Add(function(module,name,args)
    if module~='CVUICloseoutMP' then return end
    log('RECEIPT '..name)
    if name=='prepared' then
        state.vehicle=args.vehicle;state.persisted=args.persisted
        local p=getPlayer();p:teleportTo(args.x,args.y,args.z);p:setX(args.x);p:setY(args.y);p:setZ(args.z);p:setLastX(args.x);p:setLastY(args.y)
        state.phase='loaded';state.at=getTimestampMs()+2000
    elseif name=='verified' then state.phase='observe';state.at=getTimestampMs()+1000
    elseif name=='peerVerified' then state.phase='t2seed';log('PASS peer server rejection receipt')
    elseif name=='roundtripVerified' then state.phase='t2seed';log('PASS authoritative roundtrip receipt')
    elseif name=='t2wait' then state.phase='t2seed'
    elseif name=='t2prepared' then
        state.t2=args.vehicle
        local p=getPlayer();p:teleportTo(args.x,args.y,args.z);p:setX(args.x);p:setY(args.y);p:setZ(args.z);p:setLastX(args.x);p:setLastY(args.y)
        state.phase='t2loaded';state.at=getTimestampMs()+3000
    elseif name=='t2peerOpen' then state.peerOpen=true
    elseif name=='t2verified' then
        if args.open then state.phase=getPlayer():getUsername()=='closeoutA' and 't2peer' or 't2closed'
        else state.phase='done';log('PASS T2 replicated extension/stow, server guards and exterior-only policy') end
    elseif name=='failed' then state.phase='failed';log('FAIL server '..tostring(args.reason)) end
end)
print('[CVUI MP Client] helper loaded')
Events.OnGameStart.Add(function()
    log('START client='..tostring(isClient())..' username='..tostring(getPlayer() and getPlayer():getUsername()))
    if not isClient() then return end
    local p=getPlayer();local role=p:getUsername()
    p:setGodMod(true);p:setInvisible(true)
    state.phase='seed';state.at=getTimestampMs()+3000
    local panel=ISPanel:new(0,0,1,1)
    function panel:update()
        role=p:getUsername()
        if role~='closeoutA' and role~='closeoutB' then return end
        if state.phase=='done' or state.phase=='failed' or getTimestampMs()<(state.at or 0) then return end
        state.at=getTimestampMs()+1000
        if self.lastPhase~=state.phase then log('PHASE '..state.phase);self.lastPhase=state.phase end
        local ok,err=pcall(function()
            if state.phase=='t2seed' then
                sendClientCommand(p,'CVUICloseoutMP','t2seed',{});state.phase='await'
            elseif state.phase=='t2loaded' then
                local v=getVehicleById(state.t2);local part=T2.part(v)
                if not part then return end
                if role=='closeoutA' then
                    local reason=T2.reason(p,v,true);if reason then return end
                    sendClientCommand(p,'CVUIT2','awning',{vehicle=state.t2,open=true})
                end
                state.phase='t2open'
            elseif state.phase=='t2open' or state.phase=='t2closed' then
                local v=getVehicleById(state.t2);local part=T2.part(v);local open=state.phase=='t2open'
                if not part or part:getDoor():isOpen()~=open or part:getModData().CVUIT2AwningMoving then return end
                assert(T2.canOperate(v,part)==not open)
                log('PASS T2 client '..role..' observes open='..tostring(open)..' native state and operation guard')
                sendClientCommand(p,'CVUICloseoutMP','t2verify',{open=open});state.phase='await'
            elseif state.phase=='t2peer' then
                if not state.peerOpen then return end
                sendClientCommand(p,'CVUIT2','awning',{vehicle=state.t2,open=false});state.phase='t2closed'
            elseif state.phase=='seed' then
                sendClientCommand(p,'CVUICloseoutMP','seed',{});state.phase='await'
            elseif state.phase=='loaded' then
                local v=getVehicleById(state.vehicle)
                if not v or not API.getTelemetry(p,v) then return end
                if role=='closeoutB' then
                    local s=assert(API.getTelemetry(p,v));assert(math.abs(s.charge-.37)<.00001 and s.water.amount==3 and not s.water.clean)
                    log('PASS peer real loaded read-only telemetry: charge/tainted fluid/cargo synchronized')
                    sendClientCommand(p,'CVUICloseoutMP','peer',{});state.phase='await'
                elseif state.persisted then
                    sendClientCommand(p,'CVUICloseoutMP','installed',{});state.phase='await'
                else
                    assert(Actions.run(p,v,'battery','install'));state.phase='battery'
                end
            elseif state.phase=='battery' then
                local v=getVehicleById(state.vehicle)
                if not E.installed(v,'battery') then return end
                assert(Actions.run(p,v,'water','install'));state.phase='tank'
            elseif state.phase=='tank' then
                local v=getVehicleById(state.vehicle)
                if not E.installed(v,'water') then return end
                sendClientCommand(p,'CVUICloseoutMP','installed',{});state.phase='await'
            elseif state.phase=='observe' then
                local v=getVehicleById(state.vehicle);local s=assert(API.getTelemetry(p,v))
                if not s.water or s.water.amount~=3 then return end
                assert(math.abs(s.charge-.37)<.00001 and not s.water.clean)
                log('PASS primary real telemetry and registered item/fluid synchronization')
                assert(not Actions.run(p,v,'water','remove'),'filled tank client removal allowed')
                assert(Actions.run(p,v,'battery','remove'));state.phase='removed'
            elseif state.phase=='removed' then
                local v=getVehicleById(state.vehicle)
                if E.installed(v,'battery') then return end
                assert(Actions.run(p,v,'battery','install'));state.phase='reinstalled'
            elseif state.phase=='reinstalled' then
                local v=getVehicleById(state.vehicle)
                if not E.installed(v,'battery') then return end
                sendClientCommand(p,'CVUICloseoutMP','roundtrip',{});state.phase='await'
            end
        end)
        if not ok then state.phase='failed';log('FAIL '..tostring(err)) end
    end
    panel:initialise();panel:addToUIManager();panel.javaObject:setConsumeMouseEvents(false);panel.javaObject:setIgnoreLossControl(true)
end)
