-- Optional integration with installed vanilla Lua; Java and drawing are simulated.
-- Does not start PZ, load saves, or establish native input/render acceptance.
local path=assert(arg[1],'Usage: lua tools/room-preview/check-native-scroll.lua /path/to/ISUI')
package.path='common/media/lua/client/?.lua;'..package.path
for _,name in ipairs({'ISBaseObject','ISUI/ISUITextureGetter','ISUI/Style/ISStyle',
    'ISUI/Style/UIHorizontalAlignment','ISUI/Layout/ISDock','ISUI/Layout/ISBounds','luautils'}) do
    package.loaded[name]=true
end
ISBaseObject={}
function ISBaseObject:derive()
    local c={};c.__index=c;return setmetatable(c,{__index=self})
end
ISDock={None=0};UIHorizontalAlignment={Left=0}
getISUIStackTrace=function() return 'host integration' end
UIFont={Small=1,Code=3}
getTextManager=function() return {getFontHeight=function() return 16 end,
    MeasureStringX=function(_,_,text) return #text*7 end} end
local Java={}
for _,field in ipairs({'X','Y','Width','Height','AnchorLeft','AnchorRight','AnchorTop','AnchorBottom',
    'WantKeyEvents','ConsumeMouseEvents','WantExtraMouseEvents','ForceCursorVisible',
    'ScrollChildren','ScrollWithParent','ScrollHeight','YScroll','Visible','Capture'}) do
    Java['set'..field]=function(self,v) self[field]=v end
    Java['get'..field]=function(self) return self[field] end
end
function Java:AddChild(c) c.parent=self end
function Java:getAbsoluteX() return self.X+(self.parent and self.parent:getAbsoluteX() or 0) end
function Java:getAbsoluteY()
    local p=self.parent
    return self.Y+(p and p:getAbsoluteY() or 0)+(p and p.ScrollChildren and self.ScrollWithParent and p.YScroll or 0)
end
function Java:isCapture() return self.Capture end
function Java:isVisible() return self.Visible~=false end
local stencils=0
function Java:setStencilRect() stencils=stencils+1 end
function Java:clearStencilRect() stencils=stencils-1;assert(stencils>=0) end
UIElement={new=function() return setmetatable({YScroll=0,ScrollHeight=0}, {__index=Java}) end}
dofile(path..'/Layout/ISBounds.lua')
dofile(path..'/ISUIElement.lua');package.loaded['ISUI/ISUIElement']=true
dofile(path..'/ISPanel.lua');package.loaded['ISUI/ISPanel']=true
local Content=require 'CamperVanUI/Content'
local body=Content:new(10,20,300,92)
body:initialise()
assert(not body.javaObject and not body.canvas,'vanilla initialise does not create children')
body:instantiate()
assert(body.javaObject.ScrollChildren and body.canvas.javaObject.ScrollWithParent)
assert(body.scrollbar.javaObject.ScrollWithParent==false)
local rows={{title='Microwave',detail=string.rep('Power unavailable. ',8),compact=true},
    {title='Next module',detail='Ready',compact=true}}
body:setRows(rows,1);body:selectTile(1)
local count=0
while body:scrollTile(1) do
    local offset=body:getYScroll()
    assert(body.canvas.y==0 and body.canvas:getAbsoluteY()==body.y+offset)
    assert(body.scrollbar:getAbsoluteY()==body.y)
    body:setRows(rows,1);assert(body:getYScroll()==offset)
    count=count+1;assert(count<30)
end
assert(count>0 and rows[1].height+body:getYScroll()==body.height)
body:selectTile(2)
assert(rows[2].y+body:getYScroll()>=0)
local clicked
body.onTile=function(i) clicked=i end
body.canvas:onMouseDown(12,rows[2].y+3);body.canvas:onMouseUp(12,rows[2].y+3)
assert(clicked==2)
local top,height=body.scrollbar:thumb()
body.scrollbar:onMouseDown(7,top+height/2)
assert(body.scrollbar:getIsCaptured())
getMouseY=function() return -1000 end
body.scrollbar:onMouseMoveOutside();assert(body:getYScroll()==0)
body:resetScroll();assert(not body.scrollbar:getIsCaptured())
body:onMouseWheel(10000)
assert(body:getYScroll()==body.height-body:getScrollHeight())
body:setHeight(body:getScrollHeight());assert(body:getYScroll()==0)
body:setWidth(250);assert(body.canvas.width==236 and body.canvas.rows[1].width==236)
body.javaObject:setWidth(270);body:onResize()
assert(body.width==270 and body.canvas.width==256 and body.canvas.rows[1].width==256)
body:setRows({},1);assert(body:getYScroll()==0 and not body.scrollbar.javaObject.Visible)
body:prerender();assert(stencils==1);body:render();assert(stencils==0)
print('check-native-scroll: passed (installed ISUI lifecycle, clamping, resize, tall-row reading, refresh, capture and stencil calls; Java simulated)')
