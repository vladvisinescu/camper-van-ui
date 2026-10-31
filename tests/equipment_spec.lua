package.path = 'common/media/lua/shared/?.lua;' .. package.path
local Equipment = require 'CamperVanUI/Equipment'
local Service = require 'CamperVanUI/Service'
local client = false
isClient = function() return client end
isServer = function() return false end
sendRemoveItemFromContainer = function() end
sendAddItemToContainer = function() end
addSound = function() end
local age = 100
getGameTime = function() return {getWorldAgeHours=function() return age end} end
local function approx(a,b) assert(math.abs(a-b)<0.000001, tostring(a)..' ~= '..tostring(b)) end
local function container(capacity, initialWeight)
    local o={capacity=capacity, weight=initialWeight or 0, items={}}
    function o:getCapacityWeight() return self.weight end
    function o:isEmpty() return self.weight==0 end
    function o:hasRoomFor(_,item) return self.weight+item.weight<=self.capacity end
    function o:getItems()
        return {size=function() return #self.items end,get=function(_,i) return self.items[i+1] end}
    end
    function o:AddItem(item) self.items[#self.items+1]=item;self.weight=self.weight+item.weight;item.container=self end
    function o:DoRemoveItem(item)
        for i,v in ipairs(self.items) do if v==item then table.remove(self.items,i);self.weight=self.weight-item.weight;item.container=nil;return end end
        error('item not present')
    end
    function o:getFirstTypeRecurse(fullType)
        for _,v in ipairs(self.items) do if v.fullType==fullType then return v end end
    end
    function o:containsTypeRecurse(fullType) return self:getFirstTypeRecurse(fullType)~=nil end
    function o:setType(value) self.type=value end
    function o:setCustomTemperature(value) self.temperature=value end
    function o:getCustomTemperature() return self.temperature end
    function o:addItemsToProcessItems() self.processing=true end
    return o
end
local function item(fullType,weight)
    local o={fullType=fullType,weight=weight,condition=100,md={}}
    function o:getFullType() return self.fullType end
    function o:getActualWeight() return self.weight end
    function o:getWeight() return self.weight end
    function o:getCondition() return self.condition end
    function o:getConditionMax() return 100 end
    function o:setCondition(value) self.condition=value end
    function o:getModData() return self.md end
    function o:getContainer() return self.container end
    return o
end
local function part(original, contents)
    local o={item=original,container=contents,md={CamperVanUIInstalled=true},amount=0}
    function o:getLastUpdated() return self.updated or 0 end
    function o:setLastUpdated(value) self.updated=value end
    function o:getInventoryItem() return self.item end
    function o:setInventoryItem(value) self.item=value end
    function o:getItemContainer() return self.container end
    function o:getContainerCapacity() return self.container.capacity end
    function o:setContainerCapacity(value) self.container.capacity=value end
    function o:getModData() return self.md end
    function o:getContainerContentAmount() return self.amount end
    function o:setContainerContentAmount(value) self.amount=value end
    function o:setCondition(value) self.condition=value end
    return o
end
local function world()
    local inventory=container(100)
    inventory:AddItem(item('Base.Screwdriver',1))
    local cargo=container(130)
    local parts={CH76Trunk=part(item('damnCraft.Trunk',1),cargo),CVUIBed=part(),
        CVUIMicrowave=part(nil,container(5)),CVUIGenerator=part(),GasTank=part(item('Base.Tank',1))}
    local vehicle={parts=parts,stopped=true,near=true}
    function vehicle:getScript() return {getFullName=function() return 'Base.76chevyK20brickingIt' end} end
    function vehicle:getPartById(id) return parts[id] end
    function vehicle:needPartsUpdate() return self.updates==true end
    function vehicle:setNeedPartsUpdate(value) self.updates=value end
    function vehicle:isStopped() return self.stopped end
    function vehicle:isInArea() return self.near end
    function vehicle:transmitPartModData() end
    function vehicle:transmitPartItem() end
    function vehicle:transmitPartCondition() end
    function vehicle:updateTotalMass() end
    function vehicle:getSquare() return nil end
    function vehicle:getX() return 0 end
    function vehicle:getY() return 0 end
    function vehicle:getZ() return 0 end
    local player={}
    function player:getZ() return self.z or 0 end
    function player:isDead() return false end
    function player:getInventory() return inventory end
    function player:getVehicle() return self.vehicle end
    function player:removeFromHands() end
    return player,vehicle,inventory,cargo,parts
end
local p,v,inv,cargo,parts=world()
local bed=item('Base.Mattress',8);bed.md.custom='preserve me';bed.condition=75
inv:AddItem(bed)
cargo.weight=106
assert(not Service.apply(p,v,'bed','install',bed))
assert(inv:getFirstTypeRecurse('Base.Mattress')==bed and not parts.CVUIBed.item)
cargo.weight=105
assert(Service.apply(p,v,'bed','install',bed))
assert(cargo.capacity==105 and parts.CVUIBed.item==bed)
assert(not Service.apply(p,v,'bed','install',bed), 'duplicate install rejected')
for _=1,20 do Service.reconcile(v) end
assert(cargo.capacity==105,'no capacity drift')
cargo.capacity=130 -- engine recreates original capacity on load
Service.reconcile(v)
assert(cargo.capacity==105,'load restores reservation once')
assert(Service.apply(p,v,'bed','remove'))
assert(cargo.capacity==130 and inv:getFirstTypeRecurse('Base.Mattress')==bed)
assert(bed.condition==75 and bed.md.custom=='preserve me')
assert(not Service.apply(p,v,'bed','remove'),'duplicate removal rejected')
v.stopped=false
assert(not Service.apply(p,v,'bed','install',bed),'movement invalidates completion')
v.stopped=true;v.near=false
assert(not Service.apply(p,v,'bed','install',bed),'distance invalidates completion')
v.near=true;p.vehicle=v
assert(not Service.apply(p,v,'bed','install',bed),'inside installation rejected')
p.vehicle=nil;client=true
assert(not Service.apply(p,v,'bed','install',bed),'client may not mutate')
client=false
-- An item in a different container is not consumed through a forged reference.
local stolen=item('Base.Mattress',8)
assert(not Service.apply(p,v,'bed','install',stolen))

p,v,inv,cargo,parts=world()
local gen=item('Base.Generator',40);gen.md.fuel=2
inv:AddItem(gen)
assert(Service.apply(p,v,'generator','install',gen))
assert(cargo.capacity==90)
inv.capacity=10 -- heavy removal falls back to cargo without spilling anything
assert(Service.apply(p,v,'generator','remove'))
assert(cargo:getFirstTypeRecurse('Base.Generator')==gen and cargo.capacity==130)
assert(gen.md.fuel==2)

p,v,inv,cargo,parts=world()
gen=item('Base.Generator',40);gen.md.fuel=2
local microwave=item('Base.Mov_Microwave',5)
inv:AddItem(gen);inv:AddItem(microwave)
assert(Service.apply(p,v,'generator','install',gen))
assert(Service.apply(p,v,'microwave','install',microwave))
assert(cargo.capacity==75)
p.vehicle=v
assert(not Service.apply(p,v,'microwave','start'),'microwave requires power')
assert(Service.apply(p,v,'generator','start'))
assert(not Service.apply(p,v,'microwave','start'),'microwave requires food')
parts.CVUIMicrowave.container.weight=1
assert(Service.apply(p,v,'microwave','start'))
assert(parts.CVUIMicrowave.container.temperature==1.6)
assert(parts.CVUIMicrowave.container.processing, 'wake native food processing')
parts.GasTank.amount=1
Service.update(v,parts.CVUIGenerator,1)
approx(parts.GasTank.amount,1-0.5/60)
approx(gen.md.fuel,2)
parts.GasTank.amount=0.001
Service.update(v,parts.CVUIGenerator,1)
approx(parts.GasTank.amount,0)
approx(gen.md.fuel,2-(0.5/60-0.001))
parts.GasTank.amount=0;gen.md.fuel=0.001
Service.update(v,parts.CVUIGenerator,1)
assert(not parts.CVUIGenerator.md.active and not parts.CVUIMicrowave.md.active)
assert(parts.CVUIMicrowave.container.temperature==1)
assert(gen.md.fuel==0)
parts.GasTank.amount=2
assert(Service.apply(p,v,'generator','start'))
assert(Service.apply(p,v,'microwave','start'))
assert(Service.apply(p,v,'generator','stop'))
assert(not parts.CVUIMicrowave.md.active)
assert(parts.CVUIMicrowave.container.temperature==1)
assert(Service.apply(p,v,'generator','start'))
assert(Service.apply(p,v,'microwave','start'))
for _=1,10 do Service.update(v,parts.CVUIGenerator,1) end
assert(not parts.CVUIMicrowave.md.active,'timer must stop heating')
assert(Service.apply(p,v,'microwave','start'))
v.stopped=false
Service.update(v,parts.CVUIGenerator,0.01)
assert(not parts.CVUIGenerator.md.active and not parts.CVUIMicrowave.md.active)
v.stopped=true
assert(Service.apply(p,v,'generator','start'))
local before=parts.GasTank.amount
Service.update(v,parts.CVUIGenerator,60)
assert(not parts.CVUIGenerator.md.active and parts.GasTank.amount==before,'no offline catch-up')
p.vehicle=nil
assert(Service.microwaveAccessible(p,v),'outside microwave accessible at truck bed')
parts.TrunkDoor={getInventoryItem=function() return {} end,getDoor=function()
    return {isLocked=function() return true end}
end}
assert(not Service.microwaveAccessible(p,v),'locked rear compartment blocks outside access')
assert(not Service.apply(p,v,'microwave','start'),'server rejects operation at locked compartment')
parts.TrunkDoor=nil
v.near=false
assert(not Service.apply(p,v,'microwave','start'),'server rejects remote outside operation')
v.near=true
assert(Service.apply(p,v,'generator','start')==false,'generator still requires inside operation')
assert(not Service.apply(p,v,'microwave','remove'),'must empty microwave before removal')
parts.CVUIMicrowave.container.weight=0
assert(Service.apply(p,v,'microwave','remove'))
assert(inv:getFirstTypeRecurse('Base.Mov_Microwave')==microwave)
-- Server updates can change reservations while a client still has old capacity.
client=true
cargo.capacity=75
parts.CH76Trunk.md.CamperVanUI={base=130,reserved=40,applied=90}
Service.reconcile(v)
assert(cargo.capacity==90,'client must apply authoritative capacity without subtracting again')
client=false
local a,b,c=Equipment.consumeFuel(0.1,0.2,1)
approx(a,0);approx(b,0);approx(c,0.3)
print('equipment_spec: passed (installation, preservation, capacity, authority, fuel, timer and shutdown)')

-- Native fluid/battery boundaries are doubles. These checks exercise our
-- authority, accounting and lifecycle, not the game's mixture implementation.
local Power = require 'CamperVanUI/Power'
local Fluids = require 'CamperVanUI/Fluids'
local Cargo = require 'CamperVanUI/Cargo'
Fluid = {Water='Water',TaintedWater='TaintedWater',Petrol='Petrol'}
Perks = {Mechanics='Mechanics'}
sendItemStats=function() end
local function fluid(cap, mixture)
    local fc={capacity=cap,mixture=mixture or {}}
    function fc:getAmount() local n=0;for _,v in pairs(self.mixture) do n=n+v end;return n end
    function fc:getCapacity() return self.capacity end
    function fc:isEmpty() return self:getAmount()<0.000001 end
    function fc:getSpecificFluidAmount(name) return self.mixture[name] or 0 end
    function fc:isPoisonous() return self.poison or false end
    function fc:isPureFluid(name) return not self:isEmpty() and self:getSpecificFluidAmount(name)==self:getAmount() end
    function fc:createFluidSample()
        local fluids = {}
        for name, amount in pairs(self.mixture) do if amount > 0 then fluids[#fluids+1]=name end end
        return {size=function() return #fluids end, getFluid=function(_,i) return fluids[i+1] end,
            release=function() end}
    end
    function fc:addFluid(name,n) self.mixture[name]=(self.mixture[name] or 0)+math.min(n,self.capacity-self:getAmount()) end
    function fc:removeFluid(n)
        local total=self:getAmount();if total<=0 then return end
        for name,value in pairs(self.mixture) do self.mixture[name]=value*(1-math.min(1,n/total)) end
    end
    return fc
end
FluidContainer={CanTransfer=function(from,to) return not from:isEmpty() and to:getAmount()<to:getCapacity() end,
 Transfer=function(from,to,n)
    n=math.min(n,from:getAmount(),to:getCapacity()-to:getAmount())
    local total=from:getAmount()
    for name,value in pairs(from.mixture) do to:addFluid(name,n*value/total) end
    from:removeFluid(n)
 end}
local function vessel(name,cap,mixture)
    local it=item(name,8);it.fc=fluid(cap,mixture)
    function it:getFluidContainer() return self.fc end
    function it:setWeight(w) self.mountedWeight=w end
    return it
end
p,v,inv,cargo,parts=world()
p.getPerkLevel=function() return 2 end
parts.CVUIWater=part();parts.CVUIBattery=part();parts.CVUIBattery2=part();parts.CVUISolar=part();parts.CVUIRain=part()
local tank=vessel('CamperVanUI.WaterTank',40)
inv:AddItem(tank)
p.getPerkLevel=function() return 1 end
assert(not Service.apply(p,v,'water','install',tank),'Mechanics requirement enforced')
p.getPerkLevel=function() return 2 end
assert(Service.apply(p,v,'water','install',tank))
assert(cargo.capacity==130, "underbody tank reserves no cargo")
local bottle=vessel('Base.WaterBottle',2,{Water=2});inv:AddItem(bottle)
p.vehicle=v
assert(Service.apply(p,v,'water','fill',bottle))
approx(tank.fc:getAmount(),2);assert(bottle.fc:isEmpty());assert(Fluids.clean(tank.fc))
assert(tank.mountedWeight==10,'mounted tank mass includes water once')
p.vehicle=nil
assert(not Service.apply(p,v,'water','remove'),'full tank cannot be removed')
p.vehicle=v
bottle.fc:addFluid(Fluid.TaintedWater,1)
assert(Service.apply(p,v,'water','fill',bottle));assert(not Fluids.clean(tank.fc),'taint survives native transfer')
assert(Service.apply(p,v,'water','draw',bottle));approx(bottle.fc:getAmount(),2);approx(tank.fc:getAmount(),1)
assert(not Service.apply(p,v,'water','draw',bottle),'nonempty destination blocked')
bottle.fc:removeFluid(2);bottle.fc:addFluid(Fluid.Petrol,1)
assert(not Service.apply(p,v,'water','fill',bottle),'petrol rejected by water tank')
local before=tank.fc:getAmount()
client=true;assert(not Service.apply(p,v,'water','fill',bottle));client=false
approx(tank.fc:getAmount(),before,'client cannot mutate tank')
bottle.fc:removeFluid(1)
assert(Service.apply(p,v,'water','draw',bottle))
p.vehicle=nil
assert(Service.apply(p,v,'water','remove'));assert(inv:getFirstTypeRecurse('CamperVanUI.WaterTank')==tank)
assert(cargo.capacity==130 and tank.mountedWeight==8,'empty removal restores capacity and dry weight')
-- Refuelling preserves litres and refuses a running generator or missing source.
local gen=item('Base.Generator',20);gen.md.fuel=9.5;parts.CVUIGenerator.item=gen
bottle.fc:removeFluid(2);bottle.fc:addFluid(Fluid.Petrol,2)
assert(Service.apply(p,v,'generator','refuel',bottle));approx(gen.md.fuel,10);approx(bottle.fc:getAmount(),1.5)
assert(not Service.apply(p,v,'generator','refuel',bottle))
gen.md.fuel=0;parts.CVUIGenerator.md.active=true
assert(not Service.apply(p,v,'generator','refuel',bottle));parts.CVUIGenerator.md.active=false
-- Battery-only microwave, sequential discharge and no consumption while moving.
local function battery(charge)
    local it=item('Base.CarBattery1',5);it.charge=charge
    function it:getCurrentUsesFloat() return self.charge end
    function it:setUsedDelta(n) self.charge=n end
    return it
end
parts.CVUIBattery.item=battery(0.001);parts.CVUIBattery2.item=battery(0.8)
parts.CVUIMicrowave.item=item('Base.Mov_Microwave',2);parts.CVUIMicrowave.container.weight=1
p.vehicle=v
assert(Service.apply(p,v,'microwave','start'))
Service.update(v,parts.CVUIGenerator,1)
approx(Power.charge(v),0.796);assert(parts.CVUIMicrowave.md.active)
approx(parts.CVUIBattery.item.charge,0)
v.stopped=false;local charge=Power.charge(v)
Service.update(v,parts.CVUIGenerator,1)
approx(Power.charge(v),charge);assert(not parts.CVUIMicrowave.md.active)
v.stopped=true
-- Solar/rain only while loaded, parked and outside. Rain is always tainted.
parts.CVUIWater.item=tank;parts.CVUIWater.md.CamperVanUIInstalled=true;parts.CVUISolar.item=item('PSR.SolarPanel',5)
parts.CVUIRain.item=item('CamperVanUI.RainCollector',2)
local outdoors, raining = true, 1
v.getSquare=function() return {isOutside=function() return outdoors end} end
local Rain = require 'CamperVanUI/Rain'
assert(not Service.apply(p,v,'rain','deploy'), 'obsolete commands rejected')
assert(not Service.apply(p,v,'rain','stow'))
assert(Service.apply(p,v,'rain','enable'))
getClimateManager=function() return {getDayLightStrength=function() return 1 end} end
RainManager={getRainIntensity=function() return raining end}
Service.update(v,parts.CVUIGenerator,0)
Service.update(v,parts.CVUIGenerator,3)
approx(Power.charge(v),charge+0.005);approx(tank.fc:getAmount(),0.5)
assert(not Fluids.clean(tank.fc))
local amount=tank.fc:getAmount();charge=Power.charge(v)
Service.update(v,parts.CVUIGenerator,120)
approx(tank.fc:getAmount(),amount);approx(Power.charge(v),charge)
assert(Rain.enabled(v),'long gap retains opt-in without offline production')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),amount,'first sample after gap cannot collect')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),amount+0.5)
-- Collection needs neither a generator item nor battery power.
parts.CVUIGenerator.item=nil
amount=tank.fc:getAmount()
v.stopped=false
assert(Rain.status(v)=='Paused: moving')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),amount)
assert(Rain.enabled(v),'movement pauses without disabling')
v.stopped=true
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),amount,'parking does not credit moving interval')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),amount+0.5)
outdoors=false
assert(Rain.status(v)=='Blocked: indoors')
Service.update(v,parts.CVUIGenerator,3)
outdoors=true;raining=0
assert(Rain.status(v)=='Waiting for rain')
Service.update(v,parts.CVUIGenerator,3)
raining=1
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),amount+0.5,'shelter and dry time produce no water')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),amount+1)
-- Native fluid boundary preserves clean water and adds tainted water, capped.
tank.fc.mixture={Water=39.9}
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),40);approx(tank.fc:getSpecificFluidAmount(Fluid.Water),39.9)
approx(tank.fc:getSpecificFluidAmount(Fluid.TaintedWater),0.1)
assert(not Fluids.clean(tank.fc) and tank.mountedWeight==48)
assert(Rain.status(v)=='Tank full')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),40)
-- Broken equipment, missing tanks and unconfigured items cannot produce.
tank.fc.mixture={}
parts.CVUIRain.item.condition=0
assert(Rain.status(v)=='Damaged')
Service.update(v,parts.CVUIGenerator,3)
assert(Service.apply(p,v,'rain','disable'),'can disable damaged collection kit')
assert(not Service.apply(p,v,'rain','enable'))
parts.CVUIRain.item.condition=100
assert(Rain.status(v)=='Disabled')
local originalTank=parts.CVUIWater.item
parts.CVUIWater.item=nil
assert(not Service.apply(p,v,'rain','enable'))
parts.CVUIWater.item=originalTank
outdoors=false
assert(Service.apply(p,v,'rain','enable'),'can opt in indoors and wait for rain outside')
assert(Rain.status(v)=='Blocked: indoors')
outdoors=true
parts.CVUIWater.item.condition=0
assert(Rain.status(v)=='Blocked: tank damaged')
Service.update(v,parts.CVUIGenerator,3)
parts.CVUIWater.item.condition=100
parts.CVUIRain.md.CamperVanUIInstalled=false
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),0)
assert(not Service.apply(p,v,'rain','enable'))
parts.CVUIRain.md.CamperVanUIInstalled=true
-- Authority and action completion revalidate occupants and stationary state.
client=true
assert(not Service.apply(p,v,'rain','disable'))
Service.update(v,parts.CVUIGenerator,3)
assert(Rain.enabled(v));client=false
p.vehicle=nil
assert(not Service.apply(p,v,'rain','disable'))
p.vehicle=v;v.stopped=false
assert(not Service.apply(p,v,'rain','disable'))
v.stopped=true
assert(not Service.apply(p,v,'water','enable'))
-- Actual part initialization migrates old flags once and discards saved timing.
Events={OnGameBoot={Add=function() end}}
dofile('common/media/lua/shared/CamperVanUI_Parts.lua')
local originalCollector=parts.CVUIRain.item
originalCollector.md.custom='keep collector metadata'
parts.CVUIRain.md.CamperVanUIRain=nil;parts.CVUIRain.md.deployed=true
local reserved=Equipment.reserved(v)
CamperVanUIParts.init(v,parts.CVUIRain)
assert(Rain.enabled(v) and parts.CVUIRain.md.deployed==nil)
assert(parts.CVUIRain.item==originalCollector and originalCollector.md.custom=='keep collector metadata')
assert(Equipment.reserved(v)==reserved,'migration cannot change cargo accounting')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),0,'first callback after reload produces nothing')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),0.5)
CamperVanUIParts.init(v,parts.CVUIRain)
assert(Rain.enabled(v),'new opt-in survives reload')
Service.update(v,parts.CVUIGenerator,3)
approx(tank.fc:getAmount(),0.5)
assert(Service.apply(p,v,'rain','disable'))
parts.CVUIRain.md.deployed=true
CamperVanUIParts.init(v,parts.CVUIRain)
assert(not Rain.enabled(v),'obsolete flag cannot override migrated preference')
parts.CVUIRain.md.CamperVanUIRain=nil;parts.CVUIRain.md.deployed=false
CamperVanUIParts.init(v,parts.CVUIRain)
assert(not Rain.enabled(v),'stowed legacy kit stays disabled')
-- Independent vehicles, no stale fractions after disable, and no generator need.
local p2,v2,inv2,cargo2,parts2=world()
parts2.CVUIRain=part(item('CamperVanUI.RainCollector',2))
parts2.CVUIWater=part(vessel('CamperVanUI.WaterTank',40))
p2.vehicle=v2;v2.getSquare=v.getSquare
assert(Service.apply(p2,v2,'rain','enable'))
assert(not Rain.enabled(v) and Rain.enabled(v2))
Service.update(v2,parts2.CVUIGenerator,0)
for _=1,10 do Service.update(v2,parts2.CVUIGenerator,0.02) end
approx(parts2.CVUIWater.item.fc:getAmount(),10*0.2/60)
assert(Service.apply(p2,v2,'rain','disable'))
local secondAmount=parts2.CVUIWater.item.fc:getAmount()
Service.update(v2,parts2.CVUIGenerator,3)
approx(parts2.CVUIWater.item.fc:getAmount(),secondAmount)
-- Removal returns the actual kit, releases only its reservation and clears opt-in.
p.vehicle=nil
local beforeRemoval=cargo.capacity
assert(Service.apply(p,v,'rain','remove'))
assert(inv:getFirstTypeRecurse('CamperVanUI.RainCollector')==originalCollector)
assert(cargo.capacity==beforeRemoval+5 and not Rain.enabled(v))
assert(Service.apply(p,v,'rain','install',originalCollector))
assert(cargo.capacity==beforeRemoval and not Rain.enabled(v),'reinstall requires explicit opt-in')
assert(originalCollector.md.custom=='keep collector metadata')
p.vehicle=v
print('rain collection: passed (migration, pause/resume, fresh intervals, authority, taint, capacity and independence)')
-- Independent native storage and beds preserve furnished baseline.
local profileName='Base.Trailer87Scamp16'
v.getScript=function() return {getFullName=function() return profileName end} end
for id,cap in pairs({KI5CRFloor=50,KI5CRCabsBottom=45,KI5CRCabsSide=40,KI5CRCabsTop=25}) do parts[id]=part(item('damnCraft.Trunk',1),container(cap)) end
parts.DAMNBedOne=part(item('Base.KI5CamperBed0',8));parts.DAMNBedTwo=part(item('Base.KI5CamperBed0',8))
parts.CVUIGenerator.item=nil;parts.CVUIBattery.item=nil;parts.CVUIBattery2.item=nil;parts.CVUIWater.item=nil;parts.CVUISolar.item=nil;parts.CVUIRain.item=nil
Service.reconcile(v)
assert(parts.KI5CRFloor.container.capacity==50,'existing beds not charged twice')
assert(parts.KI5CRCabsBottom.container.capacity==30,'microwave uses bottom cupboard')
parts.DAMNBedTwo.item=nil;Service.reconcile(v)
assert(parts.KI5CRFloor.container.capacity==75,'removed original bed releases its space')
parts.KI5CRFloor.container.weight=60
assert(not Cargo.canReserve(v,'bed',25),'native bed reinstall must reject insufficient space')
for _=1,10 do Service.reconcile(v) end
assert(parts.KI5CRFloor.container.capacity==75,'native bed credits cannot drift')
print('living facilities: passed (water, fuel, batteries, solar, rain, authority and camper cargo)')
-- Washing revalidates water and cleans body visuals only, on the authority.
profileName='Base.76chevyK20brickingIt'
parts.CVUIWater.item=tank
BloodBodyPartType={MAX={index=function() return 3 end},FromIndex=function(n) return n end}
local dirt,blood={[0]=1,[1]=0,[2]=1},{[0]=0,[1]=1,[2]=0}
local visual={getDirt=function(_,i) return dirt[i] end,getBlood=function(_,i) return blood[i] end,
 setDirt=function(_,i,n) dirt[i]=n end,setBlood=function(_,i,n) blood[i]=n end}
p.getHumanVisual=function() return visual end;p.resetModelNextFrame=function() end
sendHumanVisual=function() end
assert(not Service.apply(p,v,'water','wash'),'insufficient water blocks washing')
tank.fc:addFluid(Fluid.Water,5)
local waterBefore=tank.fc:getAmount()
assert(Service.apply(p,v,'water','wash'));approx(tank.fc:getAmount(),waterBefore-3)
assert(Fluids.dirtyParts(p)==0)
assert(not Service.apply(p,v,'water','wash'),'already clean consumes nothing')
assert(not Service.apply(p,v,'microwave','wash'),'mismatched action rejected')
print('washing: passed (amount, body visuals, authority validation and no repeat debit)')
-- Spawned or legacy items are not proof of a camper installation. Keep older
-- items recoverable; discard auto-filled items only on mounts known to be empty.
local np,nv,ni,nc,nparts=world()
local rawPanel=item('PSR.SolarPanel',5)
nparts.CVUISolar=part(rawPanel);nparts.CVUISolar.md={}
assert(not Equipment.installed(nv,'solar'))
assert(not Service.apply(np,nv,'solar','start'))
Events={OnGameBoot={Add=function() end}}
dofile('common/media/lua/shared/CamperVanUI_Parts.lua')
CamperVanUIParts.init(nv,nparts.CVUISolar)
assert(nparts.CVUISolar.item==rawPanel,'legacy item preserved, not silently deleted')
assert(Service.apply(np,nv,'solar','remove'))
np.getPerkLevel=function() return 2 end
assert(Service.apply(np,nv,'solar','install',rawPanel))
assert(Equipment.installed(nv,'solar')==rawPanel)
CamperVanUIParts.init(nv,nparts.CVUISolar)
assert(Equipment.installed(nv,'solar')==rawPanel,'legitimate installation survives init')
local generated=part()
CamperVanUIParts.create(nv,generated)
generated.item=item('Base.Mov_Microwave',2)
CamperVanUIParts.init(nv,generated)
assert(not generated.item,'spawn/repair cannot populate a known-empty camper mount')
assert(not Equipment.accepts('solar',item('CamperVanUI.SolarCharger',5)),'invented legacy charger is not a panel')
print('installation provenance: passed (spawn defaults, legacy preservation, real panels and reinstall)')
assert(Power.solarStatus(nv)=='Idle','panel without usable batteries is not Ready')
nparts.CVUIBattery=part(battery(0.5))
assert(Power.solarStatus(nv)=='Blocked','sheltered panel cannot charge')
nv.getSquare=function() return {isOutside=function() return true end} end
getClimateManager=function() return {getDayLightStrength=function() return 0 end} end
assert(Power.solarStatus(nv)=='Idle','nighttime panel is idle')
getClimateManager=function() return {getDayLightStrength=function() return 1 end} end
assert(Power.solarStatus(nv)=='Charging')

-- Underbody tanks coexist with a bed even when every remaining cargo unit is used.
do
    local player, vehicle, inventory, storage, mounts = world()
    player.getPerkLevel=function() return 2 end
    mounts.CVUIWater=part()
    local mattress=item('Base.Mattress',8)
    inventory:AddItem(mattress)
    assert(Service.apply(player,vehicle,'bed','install',mattress))
    storage.weight=storage.capacity
    local underbody=vessel('CamperVanUI.WaterTank',40)
    inventory:AddItem(underbody)
    assert(Service.apply(player,vehicle,'water','install',underbody))
    assert(storage.capacity==105 and storage.weight==105)
    assert(Equipment.reserved(vehicle)==25)
    -- Simulate the persisted pre-update 30-unit tank reservation.
    storage.weight=75;storage.capacity=75
    mounts.CH76Trunk.md.CamperVanUI={version=2,base=130,reserved=55,applied=75}
    Cargo.reconcile(vehicle)
    assert(storage.capacity==105 and mounts.CVUIWater.item==underbody)
    Cargo.reconcile(vehicle)
    assert(storage.capacity==105, 'migration does not repeatedly add space')
    assert(Service.apply(player,vehicle,'water','remove'))
    assert(storage.capacity==105 and mounts.CVUIBed.item==mattress)
end
print('underbody tank: passed (full cargo, bed coexistence, saved reservation recovery and removal)')

-- Native Moveable.load rewrites appliance item types to their sprite identity.
do
    local oldInstanceof, oldGetSprite = instanceof, getSprite
    instanceof=function(it, class) return class=='Moveable' and it.moveable==true end
    local spriteTypes={appliances_cooking_01_24='microwave', appliances_cooking_01_28='microwave', oven='stove'}
    getSprite=function(name)
        if spriteTypes[name] then
            return {getProperties=function() return {get=function(_,key)
                assert(key=='container');return spriteTypes[name]
            end} end}
        end
    end
    local player, vehicle, inventory, storage, mounts = world()
    local microwave=item('Moveables.appliances_cooking_01_24',5)
    microwave.moveable=true;microwave.sprite='appliances_cooking_01_24'
    function microwave:getWorldSprite() return self.sprite end
    microwave.md.custom='preserve';microwave.condition=83
    inventory:AddItem(microwave)
    assert(Equipment.findItem(player,'microwave')==microwave)
    assert(Service.apply(player,vehicle,'microwave','install',microwave))
    assert(Equipment.installed(vehicle,'microwave')==microwave)
    assert(storage.capacity==115)
    microwave.fullType='Base.appliances_cooking_01_24' -- alternate module on load
    assert(Equipment.installed(vehicle,'microwave')==microwave)
    assert(Service.apply(player,vehicle,'microwave','remove'))
    assert(Service.apply(player,vehicle,'microwave','install',microwave))
    assert(microwave.condition==83 and microwave.md.custom=='preserve')
    assert(storage.capacity==115, 'reinstall reserves capacity once')
    mounts.CVUIMicrowave.md.CamperVanUIInstalled=nil
    assert(not Equipment.installed(vehicle,'microwave'), 'recognition must not grant installation provenance')
    microwave.sprite='appliances_cooking_01_28'
    assert(Equipment.accepts('microwave',microwave))
    microwave.sprite='oven';assert(not Equipment.accepts('microwave',microwave))
    microwave.sprite='missing';assert(not Equipment.accepts('microwave',microwave))
    microwave.sprite='appliances_cooking_01_24';microwave.moveable=false
    assert(not Equipment.accepts('microwave',microwave))
    instanceof,getSprite=oldInstanceof,oldGetSprite
end
print('movable microwave: passed (sprite identity, reload, reinstall, preservation and unrelated furniture rejection)')

-- Native parked-engine scheduling must not starve camper callbacks.
do
    local player, vehicle, inventory, storage, mounts=world()
    player.vehicle=vehicle
    mounts.CVUIBattery=part(battery(1))
    mounts.CVUIMicrowave.item=item('Base.Mov_Microwave',5)
    mounts.CVUIMicrowave.container.weight=1
    mounts.CVUIGenerator.updated=age-30 -- stale clock from a cold parked vehicle
    assert(not vehicle:needPartsUpdate())
    assert(Service.apply(player,vehicle,'microwave','start'))
    assert(vehicle:needPartsUpdate(),'starting a camper must wake native part callbacks')
    approx(mounts.CVUIGenerator.updated,age)
    local Updates=require 'CamperVanUI/Updates'
    local calls=0
    Vehicles={Update={Engine=function(v) calls=calls+1;v:setNeedPartsUpdate(false);return 'preserved' end}}
    local original=Vehicles.Update.Engine
    package.loaded['Vehicles/Vehicles']=true
    dofile('common/media/lua/server/CamperVanUI_Updates.lua')
    local wrapper=Vehicles.Update.Engine
    Updates.installEngineHook();assert(wrapper==Vehicles.Update.Engine,'hook installs once')
    for _=1,10 do
        assert(vehicle:needPartsUpdate(),'cold engine cannot starve the next camper minute')
        assert(Vehicles.Update.Engine(vehicle,mounts.Engine,1)=='preserved')
        Service.update(vehicle,mounts.CVUIGenerator,1)
    end
    assert(calls==10 and not mounts.CVUIMicrowave.md.active)
    approx(mounts.CVUIMicrowave.md.remaining,0)
    approx(mounts.CVUIBattery.item:getCurrentUsesFloat(),.95)
    approx(mounts.CVUIMicrowave.container.temperature,1)
    Vehicles.Update.Engine(vehicle,nil,1)
    assert(not vehicle:needPartsUpdate(),'idle camper must allow vanilla engine sleep')
    -- Empty vehicles retain vanilla behavior; opt-in rain and solar stay awake.
    mounts.CVUIRain=part(item('CamperVanUI.RainCollector',2))
    mounts.CVUIRain.md.CamperVanUIRain={version=1,enabled=true}
    Vehicles.Update.Engine(vehicle,nil,1);assert(vehicle:needPartsUpdate())
    mounts.CVUIRain.md.CamperVanUIRain.enabled=false
    mounts.CVUISolar=part(item('PSR.SolarPanel',5))
    Vehicles.Update.Engine(vehicle,nil,1);assert(vehicle:needPartsUpdate())
    mounts.CVUISolar.item=nil
    Vehicles.Update.Engine(vehicle,nil,1);assert(not vehicle:needPartsUpdate())
    client=true;mounts.CVUIMicrowave.md.active=true
    Vehicles.Update.Engine(vehicle,nil,1);assert(not vehicle:needPartsUpdate(),'clients cannot own scheduling')
    client=false
    Vehicles.Update.Engine=original
    -- The final partial minute consumes only the remaining cooking duration.
    mounts.CVUIMicrowave.md.active=true;mounts.CVUIMicrowave.md.remaining=.25
    local charge=mounts.CVUIBattery.item:getCurrentUsesFloat()
    Service.update(vehicle,mounts.CVUIGenerator,1)
    approx(charge-mounts.CVUIBattery.item:getCurrentUsesFloat(),.30*.25/60)
    assert(not mounts.CVUIMicrowave.md.active)
    assert(Service.apply(player,vehicle,'microwave','start'))
    assert(Service.apply(player,vehicle,'microwave','stop'))
    assert(mounts.CVUIMicrowave.md.remaining==0,'manual stop clears the cycle')
end
print('native scheduling: passed (cold engine, battery-only cutoff, idle/client isolation, rain/solar and partial-minute debit)')

-- isInArea deliberately ignores height, matching the native X/Y-only API.
do
    local player,vehicle,inventory,storage,mounts=world()
    local Access=require 'CamperVanUI/Access'
    local mattress=item('Base.Mattress',8);inventory:AddItem(mattress)
    for _,z in ipairs({1,-1}) do
        player.z=z
        assert(not Access.near(player,vehicle),'another floor cannot reach the access area')
        assert(not Service.microwaveAccessible(player,vehicle),'another floor cannot access the microwave')
        assert(not Service.apply(player,vehicle,'bed','install',mattress),'completion rechecks height')
        assert(mattress:getContainer()==inventory and not mounts.CVUIBed.item)
        assert(storage.capacity==130,'rejected completion preserves cargo')
    end
    player.z=0.8
    assert(Service.apply(player,vehicle,'bed','install',mattress),'same floor allows fractional height')
    player.z=1
    assert(not Service.apply(player,vehicle,'bed','remove'),'cannot remove equipment from upstairs')
    assert(mounts.CVUIBed.item==mattress and storage.capacity==105)
    player.z=0
    assert(Service.apply(player,vehicle,'bed','remove'))
end
-- Selection must find an empty usable tank regardless of inventory order.
do
    local player,vehicle,inventory,_,mounts=world()
    player.getPerkLevel=function() return 2 end
    mounts.CVUIWater=part()
    local filled=vessel('CamperVanUI.WaterTank',40,{Water=5})
    local damaged=vessel('CamperVanUI.WaterTank',40);damaged.condition=0
    local empty=vessel('CamperVanUI.WaterTank',40)
    inventory:AddItem(filled);inventory:AddItem(damaged);inventory:AddItem(empty)
    assert(Equipment.findItem(player,'water')==empty)
    assert(Service.apply(player,vehicle,'water','install',Equipment.findItem(player,'water')))
    assert(mounts.CVUIWater.item==empty and filled:getContainer()==inventory)
    assert(filled.fc:getAmount()==5,'selection preserves the filled tank')
    assert(not Equipment.findItem(player,'water'),'filled and damaged tanks are not candidates')
end
print('review regressions: passed (floor validation, authoritative rejection and empty-tank selection)')

-- Exterior-only profiles preserve mounted items for recovery, never run facilities.
do
    local player,vehicle,inventory,storage,mounts=world()
    local profile=require('CamperVanUI/Definitions').getProfile('Base.76chevyK20brickingIt')
    profile.recoveryOnly=true
    local b=battery(.45);b.condition=64;mounts.CVUIBattery=part(b)
    local tank=vessel('CamperVanUI.WaterTank',40,{Water=2});mounts.CVUIWater=part(tank)
    mounts.CVUIMicrowave.item=item('Base.Mov_Microwave',5)
    mounts.CVUIMicrowave.md.active=true;mounts.CVUIMicrowave.md.remaining=8
    mounts.CVUIGenerator.item=item('Base.Generator',40);mounts.CVUIGenerator.item.md.fuel=4
    mounts.CVUIGenerator.md.active=true
    local supply=item('Base.Mattress',8);inventory:AddItem(supply)
    for _,op in ipairs({'install','repair','start','stop','enable','fill','wash','refuel'}) do
        assert(not Service.apply(player,vehicle,'bed',op,supply),'recovery profile allowed '..op)
    end
    assert(not require('CamperVanUI/Updates').needed(vehicle),'recovery must not keep engine awake')
    Service.update(vehicle,mounts.CVUIGenerator,1)
    approx(b:getCurrentUsesFloat(),.45);approx(mounts.CVUIGenerator.item.md.fuel,4)
    approx(tank.fc:getAmount(),2);assert(not mounts.CVUIGenerator.md.active)
    assert(not mounts.CVUIMicrowave.md.active and mounts.CVUIMicrowave.md.remaining==0)
    approx(mounts.CVUIMicrowave.container.temperature,1)
    assert(not Service.apply(player,vehicle,'water','remove'),'filled recovery tank must be drained safely')
    tank.condition=0 -- damaged saved tanks must still allow safe fluid recovery
    local bottle=vessel('Base.Bottle',3);inventory:AddItem(bottle)
    assert(Service.apply(player,vehicle,'water','draw',bottle),'outside recovery must allow native fluid transfer')
    approx(bottle.fc:getAmount(),2)
    assert(Service.apply(player,vehicle,'water','remove'))
    assert(Service.apply(player,vehicle,'battery','remove'))
    assert(inventory:getFirstTypeRecurse(b.fullType)==b and b.condition==64)
    approx(b:getCurrentUsesFloat(),.45)
    profile.recoveryOnly=nil
end
print('exterior-only recovery: passed (reject operations, no fuel/charge/water simulation, stop heating, drain/remove original items)')

-- Registered tanks can differ in dry mass while retaining the 40 L contract.
do
    local player,vehicle,inventory,_,mounts=world()
    player.getPerkLevel=function() return 2 end
    mounts.CVUIWater=part()
    Equipment.modules.water.items[#Equipment.modules.water.items+1]='Addon.HeavyTank'
    local tank=vessel('Addon.HeavyTank',40);tank.weight=14;inventory:AddItem(tank)
    assert(Service.apply(player,vehicle,'water','install',tank))
    approx(tank:getWeight(),14)
    assert(mounts.CVUIWater.md.CamperVanUIWaterDryWeight==14)
    tank.fc:addFluid(Fluid.Water,3);Fluids.sync(vehicle);approx(tank.mountedWeight,17)
    -- Native part ModData survives reload; repeated mass sync must not compound.
    Fluids.sync(vehicle);approx(tank.mountedWeight,17)
    tank.fc:removeFluid(3)
    assert(Service.apply(player,vehicle,'water','remove'))
    approx(tank.mountedWeight,14)
    assert(inventory:getFirstTypeRecurse('Addon.HeavyTank')==tank)
end
print('compatible tank mass: original dry weight retained through mount, fluid changes, repeated sync and removal')
