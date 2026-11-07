-- Fixed, world-gated disposable collision fixture. Never included in delivery.
require 'ISUI/ISPanel'
local WORLD='PZDevBridge_FixtureSmoke'
local MARK='CVUIT2Collision20261103'
local S={sequence='',serial=0,rows=0}
local function write(name,s,append)
 local w=assert(getFileWriter(name,true,append or false));w:write(s..'\n');w:close()
end
local function log(s) print('[T2 Collision] '..s);write('T2Collision-events.txt',s,true) end
local function polygon(v)
 local result={}
 for _,c in ipairs({{-.925,-2.2},{.925,-2.2},{.925,2.2},{-.925,2.2}}) do
  local q=v:getWorldPos(c[1],0,c[2],Vector3f.new());result[#result+1]={q:x(),q:y()}
 end
 return result
end
local function gap(a,b)
 local best=-1000
 for _,p in ipairs({a,b}) do for i=1,4 do
  local j=i%4+1;local nx,ny=-(p[j][2]-p[i][2]),p[j][1]-p[i][1];local n=math.sqrt(nx*nx+ny*ny);nx,ny=nx/n,ny/n
  local amin,amax,bmin,bmax=1e9,-1e9,1e9,-1e9
  for k=1,4 do local av=a[k][1]*nx+a[k][2]*ny;local bv=b[k][1]*nx+b[k][2]*ny;amin=math.min(amin,av);amax=math.max(amax,av);bmin=math.min(bmin,bv);bmax=math.max(bmax,bv) end
  best=math.max(best,amin-bmax,bmin-amax)
 end end
 return best
end
local function row()
 if not S.a then return end
 local a,b=S.a,S.b;local pa,pb=polygon(a),polygon(b);local g=gap(pa,pb)
 local speed=math.abs(a:getCurrentSpeedKmHour());S.peak=math.max(S.peak or 0,speed);S.minGap=math.min(S.minGap or 1e9,g)
 local fields={getTimestampMs(),S.case,a:getX(),a:getY(),a:getZ(),a:getAngleZ(),a:getCurrentSpeedKmHour(),b:getX(),b:getY(),b:getZ(),b:getAngleZ(),b:getCurrentSpeedKmHour(),g,tostring(a:isEngineRunning()),tostring(a:getSeat(getPlayer()))}
 for _,p in ipairs({pa,pb}) do for _,q in ipairs(p) do fields[#fields+1]=q[1];fields[#fields+1]=q[2] end end
 write('T2Collision-samples.txt',table.concat(fields,','),true)
 write('T2Collision-status.txt','case='..S.case..' gap='..g..' minGap='..S.minGap..' peak='..S.peak..' engine='..tostring(a:isEngineRunning())..' seat='..a:getSeat(getPlayer())..' driver='..a:getX()..','..a:getY()..' target='..b:getX()..','..b:getY()..' sequence='..S.sequence)
end
local function findsite()
 local p=getPlayer();local px,py=math.floor(p:getX()),math.floor(p:getY())
 for r=10,40,5 do for dx=-r,r,5 do for dy=-r,r,5 do
  local x,y=px+dx,py+dy;local good=true
  for xx=-7,7 do for yy=-7,7 do local q=getCell():getGridSquare(x+xx,y+yy,0);if not q or not q:isOutside() or not q:isFree(false) then good=false;break end end;if not good then break end end
  if good then
   local it=getCell():getVehicles():iterator();while it:hasNext() do local v=it:next();if math.abs(v:getX()-x)<13 and math.abs(v:getY()-y)<13 then good=false end end
  end
  if good then return x,y end
 end end end
 error('No clear loaded 15x15 collision test area')
end
local function spawn(x,y,dir)
 local q=assert(getCell():getGridSquare(math.floor(x),math.floor(y),0));local v=assert(addVehicleDebug('Base.CVUIVWT2',dir,0,q))
 v:getModData()[MARK]=true;v:repair()
 for i=0,v:getPartCount()-1 do local p=v:getPartByIndex(i);if p:getDoor() then p:getDoor():setLocked(false);p:getDoor():setOpen(false) end end
 return v
end
local commands={}
local function setup(case)
 assert(case=='front' or case=='rear' or case=='side')
 local p=getPlayer();if p:getVehicle() then p:getVehicle():exit(p);p:setVehicle(nil) end
 for _,v in ipairs({S.a,S.b}) do if v then assert(v:getModData()[MARK]);v:permanentlyRemove() end end
 local x,y=findsite();S.a=spawn(x,y,IsoDirections.N)
 local f=S.a:getForwardVector(Vector3f.new());local distance=case=='side' and 4.5 or 6.0
 local dir=case=='front' and IsoDirections.S or (case=='side' and IsoDirections.E or IsoDirections.N)
 S.b=spawn(x+f:x()*distance,y+f:z()*distance,dir)
 S.case=case;S.peak=0;S.minGap=1e9
 p:setGodMod(true);p:setGhostMode(true);p:setInvisible(true)
 local key=S.a:createVehicleKey();if key then p:getInventory():AddItem(key) end
 local q=assert(S.a:getAreaCenter('SeatFrontLeft'));p:teleportTo(q:getX(),q:getY(),0);p:setX(q:getX());p:setY(q:getY());p:setLastX(q:getX());p:setLastY(q:getY())
 assert(S.a:enter(0,p));S.a:tryStartEngine(true)
 getGameTime():setTimeOfDay(12);setGameSpeed(1)
 log('SETUP '..case..' driver='..S.a:getId()..' target='..S.b:getId()..' forward='..f:x()..','..f:z()..' scale='..S.a:getScript():getModelScale()..' customShapes='..S.a:getScript():getPhysicsShapeCount())
 row()
end
function commands.front() setup('front') end
function commands.rear() setup('rear') end
function commands.side() setup('side') end
function commands.pause() setGameSpeed(0);row();log('PAUSE '..tostring(S.case)..' peak='..tostring(S.peak)..' minGap='..tostring(S.minGap)) end
function commands.run() setGameSpeed(1) end
function commands.status() row() end
function commands.stop() if S.a then S.a:setForceBrake() end;setGameSpeed(1) end
function commands.exit()
 local p=getPlayer();if p:getVehicle() then p:getVehicle():exit(p);p:setVehicle(nil) end
end
Events.OnGameStart.Add(function()
 if isClient() or isServer() or not isDebugEnabled() or getWorld():getWorld()~=WORLD then return end
 assert(getActivatedMods():contains('CVUIT2CollisionFixture'))
 local panel=ISPanel:new(0,0,1,1);panel.background=false
 function panel:update()
  if self.failed or self.next and getTimestampMs()<self.next then return end
  self.next=getTimestampMs()+100
  local ok,err=pcall(function()
   local r=getFileReader('T2Collision-request.txt',true);local request=r and r:readLine();if r then r:close() end
   if request and request~='' and request~=S.sequence then
    local name=request:match('^%d+:(%a+)$');assert(commands[name],'Unknown fixed collision command');S.sequence=request;commands[name]()
   end
   row()
  end)
  if not ok then self.failed=true;log('FAILED '..tostring(err));write('T2Collision-status.txt','FAILED '..tostring(err));setGameSpeed(0) end
 end
 panel:initialise();panel:addToUIManager();S.panel=panel
 log('READY disposable collision fixture; waiting for explicit fixed command')
end)
