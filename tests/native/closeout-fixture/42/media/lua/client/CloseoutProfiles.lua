-- Disposable native asset/cargo contract check, not normal mechanics acceptance.
require 'ISUI/ISPanel'
local D=require 'CamperVanUI/Definitions'
local E=require 'CamperVanUI/Equipment'
local C=require 'CamperVanUI/Cargo'
local scripts={'Base.83gmcG1500lwb','Base.83gmcG1500aTeam','Base.Trailer87Scamp13','Base.Trailer87Scamp16',
    'Base.Trailer61Bambi16','Base.Trailer54FlyingCloud22','Base.Trailer61Airflyte','Base.Trailer61Astrodome'}
local function log(s)
    print('[CVUI Profiles] '..s)
    local w=getFileWriter('CVUI-profile-results.txt',true,true);w:write(s..'\n');w:close()
end
local function run()
    local p=getPlayer();local square
    for dx=16,28,3 do
        local q=getCell():getGridSquare(math.floor(p:getX())+dx,math.floor(p:getY())-8,0)
        if q and q:isOutside() and q:isFree(false) then square=q;break end
    end
    assert(square,'No loaded outdoor profile fixture square')
    for _,name in ipairs(scripts) do
        local v=assert(addVehicleDebug(name,IsoDirections.N,0,square),name)
        local ok,err=pcall(function()
            v:repair();local profile=assert(D.profile(v),name..' profile unavailable')
            for _,key in ipairs(E.order) do
                if not (key=='bed' and profile.nativeBeds) then
                    local part=assert(E.part(v,key),name..' missing '..key)
                    part:setInventoryItem(nil);part:getModData().CamperVanUIInstalled=false
                end
            end
            assert(v:getPartById(profile.door):getDoor(),name..' door missing')
            for _,cargo in ipairs(C.parts(v)) do assert(cargo:getItemContainer(),name..' non-container cargo') end
            C.reconcile(v)
            local cargo=assert(C.part(v));local baseline=cargo:getContainerCapacity()
            for i=1,10 do C.reconcile(v);assert(cargo:getContainerCapacity()==baseline,'capacity drift') end
            if profile.nativeBeds then
                for _,id in ipairs(profile.nativeBeds) do
                    local bed=assert(v:getPartById(id));local original=assert(bed:getInventoryItem(),'repair fixture did not furnish native bed')
                    local rear=false
                    for _,seat in ipairs(profile.rear) do if v:getScript():getPassengerIndex(seat)==bed:getContainerSeatNumber() then rear=true end end
                    assert(rear,name..' native bed maps outside camper passengers')
                    bed:setInventoryItem(nil);C.reconcile(v)
                    assert(cargo:getContainerCapacity()==baseline+25,name..' missing bed did not release 25')
                    bed:setInventoryItem(original);C.reconcile(v)
                    assert(cargo:getContainerCapacity()==baseline,name..' restored bed capacity drift')
                end
            end
            log('PASS '..name..' native cargo/access/mounts and stable furnished-bed release/restore; baseline='..baseline)
        end)
        v:permanentlyRemove()
        assert(ok,err)
    end
end
Events.OnGameStart.Add(function()
    if getWorld():getWorld()~='CVUI_Closeout_20261031' then return end
    local panel=ISPanel:new(0,0,1,1)
    function panel:update()
        if self.done then return end
        local r=getFileReader('CVUI-profile-request.txt',true);local request=r and r:readLine();if r then r:close() end
        if request=='1:run' then
            self.done=true;local ok,err=pcall(run)
            if not ok then log('FAIL '..tostring(err)) end
            setGameSpeed(0)
        end
    end
    panel:initialise();panel:addToUIManager();panel.javaObject:setConsumeMouseEvents(false);panel.javaObject:setIgnoreLossControl(true)
end)
