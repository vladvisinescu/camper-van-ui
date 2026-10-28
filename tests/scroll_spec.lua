local H=dofile('tests/support/ui_boundary.lua')
local Content=require 'CamperVanUI/Content'
local body=Content:new(10,20,300,92)
body:initialise();body:instantiate()
local rows={{title='Microwave',detailLines={'Ready','Power unavailable','Work beside the camper','Keep the vehicle parked','Check the controls'},compact=true},
    {title='Next module',detail='Ready',compact=true}}
body:setRows(rows,1)
assert(body.canvas.y==0 and body.scrollChildren and body.canvas.scrollWithParent)
assert(body.scrollbar.scrollWithParent==false and body.scrollbar.visible)
body:selectTile(1)
local steps=0
while body:scrollTile(1) do
    local offset=body:getYScroll()
    assert(body.canvas.y==0,'native scrolling must not also change canvas layout position')
    assert(body.canvas:getAbsoluteY()==body.y+offset,'apply the scroll transform once')
    assert(body.scrollbar:getAbsoluteY()==body.y,'scrollbar stays fixed')
    body:setRows(rows,1)
    assert(body:getYScroll()==offset,'periodic refresh must preserve reading position')
    steps=steps+1;assert(steps<20)
end
assert(steps>0 and rows[1].y+rows[1].height+body:getYScroll()==body.height)
body:selectTile(2)
assert(rows[2].y+body:getYScroll()>=0 and rows[2].y+rows[2].height+body:getYScroll()<=body.height)
body:selectTile(1,true)
assert(rows[1].y+rows[1].height+body:getYScroll()==body.height)
while body:scrollTile(-1) do assert(body.canvas.y==0) end
assert(body:getYScroll()==0)

-- Events arrive in the scrolled child's local coordinates, not screen coordinates.
body:selectTile(2)
local clicked
body.onTile=function(i) clicked=i end
local y=body.y+body.height-5-body.canvas:getAbsoluteY()
body.canvas:onMouseDown(12,y);body.canvas:onMouseUp(12,y)
assert(clicked==2,'click the visible row at a nonzero offset')
assert(not body.canvas:tileAt(12,-body:getYScroll()-1),'clipped row above cannot receive a click')
assert(not body.canvas:tileAt(12,body.height-body:getYScroll()),'dock area cannot click through to clipped rows')
clicked=nil
body.canvas:onMouseDown(12,y);body.canvas:onMouseUpOutside();body.canvas:onMouseUp(12,y)
assert(not clicked,'release outside cancels activation')
body.canvas:onMouseDown(12,y);body:resetScroll();body.canvas:onMouseUp(12,y)
assert(not clicked and body:getYScroll()==0,'view reset cancels a pending row click')

-- Wheel and pointer capture reach the full extent, including dragging outside.
body.canvas:onMouseWheel(1);assert(body:getYScroll()==-32)
body.scrollbar:onMouseWheel(-1);assert(body:getYScroll()==0)
local bar=body.scrollbar
local top,height=bar:thumb()
assert(bar:onMouseDown(7,top+height/2) and bar:getIsCaptured())
bar.mouseY=1000;bar:onMouseMoveOutside()
assert(body:getYScroll()==body.height-body:getScrollHeight())
bar.mouseY=-1000;bar:onMouseMoveOutside();assert(body:getYScroll()==0)
bar:onMouseUpOutside();assert(not bar:getIsCaptured() and not bar.grabY)
bar:onMouseDown(7,bar.height-1);bar:onMouseUp()
assert(body:getYScroll()<0,'track click moves toward its clicked position')

-- Extent/viewport changes clamp without discarding a valid offset or selection.
body:setYScroll(-20);body:selectTile(1);body:setYScroll(-20)
body:setRows(rows,1);assert(body:getYScroll()==-20 and body.selectedTile==1)
body:setWidth(220)
assert(body.canvas.width==206 and body.scrollbar.x==206 and body.canvas.rows[1].width==206)
assert(body:getYScroll()==-20 and body.selectedTile==1)
body.width=240;body:onResize()
assert(body.canvas.width==226 and body.canvas.rows[1].width==226 and body.scrollbar.x==226)
body:setYScroll(-10000);body:setHeight(body:getScrollHeight()-10)
assert(body:getYScroll()==-10 and bar.height==body.height)
body:setHeight(body:getScrollHeight())
assert(body:getYScroll()==0 and not bar.visible,'exact fit resets offset and hides thumb')
body:setHeight(92);body:setRows(rows,1)
top,height=bar:thumb();bar:onMouseDown(7,top+height/2)
body:setRows({},1)
assert(body:getScrollHeight()==0 and body:getYScroll()==0 and not bar.visible and not bar:getIsCaptured())

-- Real stencil calls surround child rendering and cannot clip sibling controls.
body:setRows(rows,1);body:setYScroll(-32)
local root=H.Panel:new(0,0,500,400);root:initialise();root:addChild(body)
local sibling=H.Panel:new(0,200,100,30)
function sibling:prerender() self:drawRect(0,0,100,30,1,1,1,1) end
root:addChild(sibling)
local commands=H.render(root)
local sawCanvas,sawSibling=false,false
for _,c in ipairs(commands) do
    if c.ox==body.canvas:getAbsoluteX() and c.oy==body.canvas:getAbsoluteY() then
        sawCanvas=true
        assert(c.clip[2]==body:getAbsoluteY() and c.clip[4]==body:getAbsoluteY()+body.height)
    elseif c.oy==200 then sawSibling=true;assert(c.clip[2]==0 and c.clip[4]==H.height) end
end
assert(sawCanvas and sawSibling and #H.stencils==0)
body:setHeight(12)
assert(not bar:onMouseDown(7,3),'tiny tracks cannot divide by zero or capture an unusable thumb')
body:onMouseWheel(1);assert(body:getYScroll()<0,'tiny viewports remain wheel-scrollable')
assert(not NIScrollView and not package.loaded['neatui_framework/scrollview/niscrollview'])
print('scroll_spec: passed (tall rows, refresh, single transform, clipped input, wheel/drag/track, resize, empty and stencil lifetime)')
