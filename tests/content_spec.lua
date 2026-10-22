package.path = 'common/media/lua/client/?.lua;' .. package.path
-- Exercise actual content layout with a drawing boundary, not a native renderer.
local Panel={}
function Panel:derive()
    local child={};child.__index=child
    return setmetatable(child,{__index=self})
end
function Panel:new(x,y,width,height)
    return setmetatable({x=x,y=y,width=width,height=height},{__index=self})
end
function Panel:initialise() end
function Panel:setHeight(v) self.height=v end
function Panel:drawRect(x,y,w,h)
    assert(x>=0 and y>=0 and w>=0 and x+w<=self.width and y+h<=self.height)
end
Panel.drawRectBorder=Panel.drawRect
function Panel:drawText(text,x,y)
    assert(x>=0 and y>=0 and x+#text*7<=self.width and y+16<=self.height)
end
ISPanel=Panel
NIScrollView=Panel:derive()
function NIScrollView:createChildren() end
function NIScrollView:addScrollChild() end
function NIScrollView:setScrollHeight(v) self.scrollHeight=v end
function NIScrollView:updateScroll() end
function NIScrollView:getScrollHeight() return self.scrollHeight end
function NIScrollView:getYScroll() return self.scroll or 0 end
function NIScrollView:setYScroll(v) self.scroll=v end
package.loaded['ISUI/ISPanel']=true
package.loaded['neatui_framework/scrollview/niscrollbar']=true
package.loaded['neatui_framework/scrollview/niscrollview']=true
UIFont={Small=1}
getTextManager=function() return {
    getFontHeight=function() return 16 end,
    MeasureStringX=function(_,_,text) return #text*7 end,
} end
local Content=require 'CamperVanUI/Content'
for _,width in ipairs({600,724}) do
    local body=Content:new(18,128,width,250);body:createChildren()
    body:setRows({
        {title='Water tank', detail=string.rep('Water remains tainted. ',12), fraction=0.5},
        {title='Solar panel', detail='Not installed / 10 cargo', missing=true},
        {title='Battery', detail='100% charged', fraction=1, missing=false},
    })
    assert(body.scrollHeight==body.canvas.height)
    assert(body.scrollHeight>body.height, 'overflow is scrollable')
    assert(body.canvas.rows[1].y==body.canvas.rows[2].y and body.canvas.rows[2].y==body.canvas.rows[3].y)
    assert(body.canvas.rows[1].height==body.canvas.rows[3].height, 'row height accommodates wrapped details')
    local tile=body.canvas.rows[2]
    local clicked
    body.onTile=function(index) clicked=index end
    body.canvas:onMouseDown(tile.x+2,tile.y+2)
    body.canvas:onMouseUp(tile.x+2,tile.y+2)
    assert(clicked==2, 'tile hit test selects exact equipment')
    assert(not body.canvas:tileAt(tile.x-5, tile.y+2), 'gaps cannot trigger installations')
    body:selectTile(2)
    assert(body.selectedTile==2 and body:getYScroll()<=0)
    body.canvas:prerender()
end
print('content_spec: passed (tile grid, wrapping, click targeting, focus and progress drawing bounds)')
