-- Optional host integration with the installed NeatUI scroll implementation.
-- Supply its niscrollview.lua path. Does not start PZ or prove Java/Kahlua behavior.
local path=assert(arg[1], 'Usage: lua tools/room-preview/check-framework.lua /path/to/niscrollview.lua')
dofile('tests/support/ui_boundary.lua')
ISUIElement=ISPanel
function ISUIElement:getX() return self.x end
function ISUIElement:getY() return self.y end
function ISUIElement:getWidth() return self.width end
function ISUIElement:getHeight() return self.height end
function ISUIElement:getXScroll() return self.xscroll or 0 end
function ISUIElement:getYScroll() return self.yscroll or 0 end
function ISUIElement:setXScroll(value) self.xscroll=value end
function ISUIElement:setYScroll(value) self.yscroll=value end
package.loaded['ISUI/ISUIElement']=true
dofile(path)
local Content=require 'CamperVanUI/Content'
local body=Content:new(0,0,300,92)
body.canvas=ISPanel:new(0,0,286,1)
body:addScrollChild(body.canvas)
local rows={{title='Microwave',detailLines={'Ready','Power unavailable','Work beside the camper'},compact=true},
    {title='Next module',detail='Ready',compact=true}}
body:setRows(rows,1)
body:selectTile(1)
assert(body.canvas.y==0 and body:getYScroll()==0,'first title starts at viewport top')
local count=0
while body:scrollTile(1) do
    assert(body.canvas.y==body:getYScroll(),'framework moves child exactly once')
    local before=body.canvas.y
    body:setRows(rows,1) -- Window refreshes the same presentation every second.
    assert(body.canvas.y==before,'refresh must preserve the scroll offset')
    count=count+1;assert(count<20)
end
assert(count>0 and rows[1].y+rows[1].height+body.canvas.y==body.height)
body:selectTile(2)
assert(rows[2].y+body.canvas.y>=0 and rows[2].y+rows[2].height+body.canvas.y<=body.height)
body:selectTile(1,true)
assert(rows[1].y+rows[1].height+body.canvas.y==body.height)
while body:scrollTile(-1) do assert(body.canvas.y==body:getYScroll()) end
assert(body.canvas.y==0)
body:resetScroll();assert(body.canvas.y==0)
print('check-framework: passed (installed NeatUI scroll deltas, tall-row reading, refresh stability, forward/back navigation)')
