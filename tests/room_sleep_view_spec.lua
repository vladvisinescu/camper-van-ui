package.path='common/media/lua/client/?.lua;'..package.path
local Base={}
function Base:derive() local child={};child.__index=child;return setmetatable(child,{__index=self}) end
function Base:new(x,y,w,h) return setmetatable({x=x,y=y,width=w,height=h},{__index=self}) end
function Base:initialise() end
function Base:addToUIManager()
    self.added=true
    self.javaObject={setConsumeMouseEvents=function(_,v) self.consume=v end,
        setIgnoreLossControl=function(_,v) self.ignoreLossControl=v end}
end
function Base:setRenderThisPlayerOnly(n) self.renderPlayer=n end
function Base:removeFromUIManager() self.removed=true end
function Base:setVisible(v) self.visible=v end
function Base:setX(v) self.x=v end
function Base:setY(v) self.y=v end
function Base:setWidth(v) self.width=v end
function Base:setHeight(v) self.height=v end
function Base:setSnapshot(s) self.snapshot=s;self.samples=(self.samples or 0)+1 end
package.loaded['CamperVanUI/Room/Panel']=Base
local vehicle,asleep,dead,identity,modal,eligible,time={},false,false,nil,{},true,0
local players={}
local function player(n)
    local p={getPlayerNum=function() return n end,getVehicle=function() return vehicle end,
        isDead=function() return dead end,isAsleep=function() return asleep end}
    players[n]=p;return p
end
local p=player(0)
getSpecificPlayer=function(n) return players[n] end
getPlayerData=function() return {vehicleSleepModal=modal} end
getTimestampMs=function() return time end
getPlayerScreenWidth=function() return 1280 end
getPlayerScreenHeight=function() return 800 end
getPlayerScreenLeft=function(n) return n*1280 end
getPlayerScreenTop=function() return 0 end
package.loaded['CamperVanUI/VehicleSnapshot']={
    profile=function() return {} end,
    sleepingInBed=function() return eligible end,
    read=function(_,_,readOnly) assert(readOnly,'sleep presentation must not reconcile gameplay');return {sleepingInBed=true} end,
}
local View=require 'CamperVanUI/Room/SleepView'
local restored=0
local function watch(p) return View.watch(p,vehicle,function() restored=restored+1 end) end
local view=watch(p)
assert(view.width==1 and view.ignoreLossControl and view.consume==false and view.renderPlayer==0)
view:update();assert(not view.showing and restored==0,'confirmation is not sleep')
modal=nil;view:update();assert(view.removed and restored==1 and not View.instances[0],'cancel restores control view once')
view:update();assert(restored==1)
modal={};view=watch(p);asleep=true;modal=nil
view:update();assert(view.showing and view.snapshot.sleepingInBed and view.samples==1)
assert(view.width<=1280/2 and view.height<800,'native clock retains the other side of the viewport')
view:update();assert(view.samples==1,'snapshot work is not per frame')
time=1000;view:update();assert(view.samples==2)
assert(not view:onMouseDown() and not view:onMouseUp() and not view:onMouseWheel())
asleep=false;view:update();assert(view.removed and restored==2,'wake restores the camper panel')
modal={};view=watch(p);asleep=true;eligible=false;view:update()
assert(view.removed and restored==2,'wrong bed/seat cannot acquire a sleeping room');eligible=true;asleep=false
modal={};view=watch(p);dead=true;view:update();assert(view.removed and restored==2);dead=false
view=watch(p);players[0]={};view:update();assert(view.removed and restored==2,'old world/player cannot reopen UI');players[0]=p
local other=player(1)
local a,b=watch(p),watch(other)
assert(View.instances[0]==a and View.instances[1]==b,'players own independent views')
a:finish(false);assert(View.instances[1]==b)
b:finish(false)
print('room_sleep_view_spec: passed (confirmation, cancel/wake restoration, readonly sampling, player identity and input isolation)')
