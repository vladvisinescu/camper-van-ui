local start,definition,reads= nil,nil,0
Events={OnGameStart={Add=function(callback) start=callback end}}
dofile("examples/CamperStatus/42/media/lua/client/CamperStatus.lua")
start() -- missing optional providers must be harmless
CamperVanUIAPI={hasCapability=function() return true end,getTelemetry=function()
    reads=reads+1;return {moving=false,equipment={battery={charge=.5},battery2={charge=.1}},
        reserveFuel=2,water={amount=5,capacity=40,clean=false},used=20,capacity=80} end}
ZomBoyAPI={hasCapability=function() return true end,
    registerTerminalPage=function(id,value) assert(id=="CamperStatus.overview");definition=value end}
start()
assert(definition and reads==0, "registering the optional app adds no telemetry work")
local context={player={},x=20,y=10,width=460,height=400,green={r=0,g=1,b=0}}
UIFont={CodeSmall=1}
local lines={}
local panel={drawText=function(_,line,x,y)
    assert(x>=context.x and y>=context.y and y<context.y+context.height);lines[#lines+1]=line end}
definition.onOpen(context)
for _=1,100 do definition.render(panel,context) end
assert(reads==1 and #lines==600, "rendering only presents a historical sample")
assert(lines[3]:find("50%%") and lines[5]:find("TAINTED"))
definition.actions[1].onActivate(context)
assert(reads==2 and #definition.actions==1)
print("optional camper app: public API only, missing providers, bounded samples and compact terminal rows passed")
