package.path='common/media/lua/shared/?.lua;common/media/lua/client/?.lua;'..package.path
package.loaded['TimedActions/ISInventoryTransferAction']=true
local accessible=true
package.loaded['CamperVanUI/Service']={microwaveAccessible=function() return accessible end}
local mounted, vehicle={},{}
package.loaded['CamperVanUI/Equipment']={
    part=function(v) return v==vehicle and mounted end,
    installed=function() return mounted.item end,
}
local active=false
mounted.item={}
function mounted:getModData() return {active=active} end
local function container(kind, v, parent)
    return {kind=kind,getType=function(self) return self.kind end,setType=function(self,t) self.kind=t end,
        getVehicle=function() return v end,getParent=function() return parent end}
end
local microwave=container('microwave',vehicle,{}) -- BaseVehicle has no Activated().
function mounted:getItemContainer() return microwave end
local inventory=container('inventory')
local warnings=0
HaloTextHelper={addBadText=function() warnings=warnings+1 end}
isClient=function() return false end
ISInventoryTransferAction={isValid=function(self) return not self.invalid end,putSound=1}
-- Exercise the installed game's actual failing method, not a reimplementation.
local root=os.getenv('PZ_JAVA_ROOT') or '/Users/visinescu/Library/Application Support/Steam/steamapps/common/ProjectZomboid/Project Zomboid.app/Contents/Java'
local file=assert(io.open(root..'/media/lua/client/TimedActions/ISInventoryTransferAction.lua'))
local source=file:read('*a'):gsub('\r\n','\n');file:close()
local first=assert(source:find('function ISInventoryTransferAction:start()',1,true))
local last=assert(source:find('\nfunction ISInventoryTransferAction:',first+1,true))
assert(load(source:sub(first,last-1),'vanilla transfer start'))()
local function action(src,dest)
    return setmetatable({srcContainer=src,destContainer=dest,maxTime=10,
        character={isPlayerMoving=function() return false end,getEmitter=function() return {
            isPlaying=function() return true end,playSound=function() return 1 end,
        } end}, item={getType=function() return 'Food' end},
        isAlreadyTransferred=function() return false end,
        playSourceContainerOpenSound=function() end,playDestContainerOpenSound=function() end,
        startActionAnim=function() end,forceStop=function(self) self.stopped=true end,
    },{__index=ISInventoryTransferAction})
end
assert(not pcall(function() action(inventory,microwave):start() end), 'reproduce native parent Activated exception')
-- Kahlua exports pairs/ipairs but not the standalone Lua next() global.
local hostNext = next
next = nil
dofile('common/media/lua/client/CamperVanUI_MicrowaveTransfer.lua')
for _,pair in ipairs({{inventory,microwave},{microwave,inventory}}) do
    local a=action(pair[1],pair[2]);assert(a:isValid());a:start()
    assert(a.started and microwave:getType()=='microwave', 'both transfer directions work and preserve cooking type')
    a.invalid=true;assert(not a:isValid(), 'native validation remains authoritative')
end
local a=action(inventory,microwave)
a.startActionAnim=function() error('unrelated error') end
assert(not pcall(function() a:start() end));assert(microwave:getType()=='microwave','restore on exception')
active=true;a=action(inventory,microwave)
assert(not a:isValid());assert(warnings==1);a:start();assert(a.stopped and not a.started)
active=false;accessible=false;assert(not action(inventory,microwave):isValid());accessible=true
local stove={active=true,Activated=function(self) return self.active end,setActivated=function(self,v) self.active=v end}
a=action(inventory,container('microwave',nil,stove));a:start()
assert(a.started and not stove.active,'ordinary world microwave retains native shutoff')
local wrapped=ISInventoryTransferAction.start
dofile('common/media/lua/client/CamperVanUI_MicrowaveTransfer.lua');assert(ISInventoryTransferAction.start==wrapped)
next = hostNext
print('microwave_transfer_spec: passed (native crash reproduction, transfers, restoration, validation and world appliances)')
