-- Finite commands for a marked copy of the registered disposable Mac world.
-- Never included in either delivered payload or a personal save.
require 'ISUI/ISPanel'
local WORLD='PZDevBridge_FixtureSmoke'
local MARK='CVUIT2Art20261106'
local S={sequence=''}
local function write(name,s,append)
 local w=assert(getFileWriter(name,true,append or false));w:write(s..'\n');w:close()
end
local function log(s) print('[T2 Art] '..s);write('T2Art-events.txt',s,true) end
local function status()
 if not S.v then return end
 local v=S.v;local fields={'id='..v:getId(),'script='..v:getScript():getFullName(),'seat='..v:getSeat(getPlayer()),'case='..tostring(S.case)}
 for _,id in ipairs({'DoorFrontLeft','DoorFrontRight','DoorMiddleRight','DoorRear','CVUIT2Awning'}) do
  local p=assert(v:getPartById(id));fields[#fields+1]=id..'='..tostring(p:getDoor():isOpen())
 end
 local cargo=assert(v:getPartById('TruckBed')):getItemContainer()
 fields[#fields+1]='cargo='..cargo:getCapacity()
 local markers=0;local items=cargo:getItems()
 for i=0,items:size()-1 do if items:get(i):getName()=='T2 art persistence marker' then markers=markers+1 end end
 fields[#fields+1]='cargoMarkers='..markers
 write('T2Art-status.txt',table.concat(fields,' | '))
end
local function clear(x,y)
 for dx=-4,4 do for dy=-4,4 do
  local q=getCell():getGridSquare(x+dx,y+dy,0)
  if not q or not q:isOutside() or not q:isFree(false) then return false end
 end end
 local it=getCell():getVehicles():iterator()
 while it:hasNext() do local v=it:next();if math.abs(v:getX()-x)<9 and math.abs(v:getY()-y)<9 then return false end end
 return true
end
local function site()
 local p=getPlayer();local x,y=math.floor(p:getX()),math.floor(p:getY())
 for r=7,32 do for d=-r,r,3 do for _,o in ipairs({{d,-r},{d,r},{-r,d},{r,d}}) do
  if clear(x+o[1],y+o[2]) then return x+o[1],y+o[2] end
 end end end
 error('No clear loaded exterior art test site')
end
local function setup(name,dir)
 local p=getPlayer()
 if p:getVehicle() then p:getVehicle():exit(p);p:setVehicle(nil) end
 if S.v then assert(S.v:getModData()[MARK]);S.v:permanentlyRemove() end
 local x,y=site();local q=assert(getCell():getGridSquare(x,y,0))
 local v=assert(addVehicleDebug('Base.CVUIVWT2',dir,0,q));v:getModData()[MARK]=true;v:repair();v:setRust(0);S.v=v;S.case=name
 for i=0,v:getPartCount()-1 do local part=v:getPartByIndex(i);if part:getDoor() then part:getDoor():setLocked(false);part:getDoor():setOpen(false) end end
 p:setGodMod(true);p:setGhostMode(true);p:setInvisible(true)
 local a=assert(v:getAreaCenter('SeatFrontLeft'));p:teleportTo(a:getX(),a:getY(),0);p:setX(a:getX());p:setY(a:getY());p:setLastX(a:getX());p:setLastY(a:getY())
 assert(v:enter(0,p));getGameTime():setTimeOfDay(12);setGameSpeed(1)
 local item=assert(instanceItem('Base.Bandage'));item:setName('T2 art persistence marker');v:getPartById('TruckBed'):getItemContainer():AddItem(item)
 log('SETUP '..name..' id='..v:getId()..' seat0 entered; cargo marker added');status()
end
local function doors(open)
 assert(S.v and S.v:getModData()[MARK])
 for _,id in ipairs({'DoorFrontLeft','DoorFrontRight','DoorMiddleRight','DoorRear'}) do
  local p=assert(S.v:getPartById(id));p:getDoor():setOpen(open);S.v:playPartAnim(p,open and 'Open' or 'Close')
 end
 log('DOORS '..tostring(open));status()
end
local commands={}
function commands.front() setup('front',IsoDirections.N) end
function commands.rear() setup('rear',IsoDirections.S) end
function commands.open() doors(true) end
function commands.close() doors(false) end
function commands.extend() local ok,reason=CVUIT2Awning.apply(getPlayer(),assert(S.v),true);assert(ok,reason);log('AWNING extend via production authority');status() end
function commands.stow() local ok,reason=CVUIT2Awning.apply(getPlayer(),assert(S.v),false);assert(ok,reason);log('AWNING stow via production authority');status() end
function commands.glass()
 local p=assert(S.v:getPartById('CVUIT2WindowMiddleRight'));assert(p:getInventoryItem());S.glass=p:getInventoryItem();p:setInventoryItem(nil);S.v:transmitPartItem(p);log('GLASS sliding pane removed; guard must remain');status()
end
function commands.restoreglass()
 local p=assert(S.v:getPartById('CVUIT2WindowMiddleRight'));assert(S.glass);p:setInventoryItem(S.glass);S.glass=nil;S.v:transmitPartItem(p);log('GLASS restored');status()
end
function commands.status() status() end
function commands.exit()
 local p=getPlayer();assert(S.v and p:getVehicle()==S.v);S.v:exit(p);p:setVehicle(nil);log('EXIT driver');status()
end
function commands.enter()
 local p=getPlayer();assert(S.v and not p:getVehicle());local a=assert(S.v:getAreaCenter('SeatFrontLeft'));p:teleportTo(a:getX(),a:getY(),0);p:setX(a:getX());p:setY(a:getY());p:setLastX(a:getX());p:setLastY(a:getY());assert(S.v:enter(0,p));log('ENTER native driver seat0');status()
end
Events.OnGameStart.Add(function()
 if isClient() or isServer() or not isDebugEnabled() or getWorld():getWorld()~=WORLD then return end
 assert(getActivatedMods():contains('CVUIT2ArtFixture'))
 local it=getCell():getVehicles():iterator()
 while it:hasNext() do local v=it:next();if v:getModData()[MARK] then assert(not S.v,'Duplicate art fixture vehicle');S.v=v;S.case='reloaded';log('RELOAD recovered marked vehicle id='..v:getId());status() end end
 local panel=ISPanel:new(0,0,1,1);panel.background=false
 function panel:update()
  if self.failed or self.next and getTimestampMs()<self.next then return end
  self.next=getTimestampMs()+100
  local ok,err=pcall(function()
   local r=getFileReader('T2Art-request.txt',true);local request=r and r:readLine();if r then r:close() end
   if request and request~='' and request~=S.sequence then
    local name=request:match('^%d+:(%a+)$');assert(commands[name],'Unknown fixed art command');S.sequence=request;commands[name]()
   end
  end)
  if not ok then self.failed=true;log('FAILED '..tostring(err));write('T2Art-status.txt','FAILED '..tostring(err));setGameSpeed(0) end
 end
 panel:initialise();panel:addToUIManager();S.panel=panel
 log('READY disposable refined art fixture; waiting for finite command')
end)
