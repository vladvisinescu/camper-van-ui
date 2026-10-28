local H=dofile('tests/support/ui_boundary.lua')
-- Exercise production layout and drawing against the native ISUI boundary.
local Content=require 'CamperVanUI/Content'
for _,width in ipairs({600,724}) do
    local body=Content:new(18,128,width,140);body:initialise();body:instantiate()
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
    for _,c in ipairs(H.render(body)) do
        if c.ox==body.canvas:getAbsoluteX() then
            assert(c.x>=0 and c.y>=0)
            if c.op=='text' then
                assert(c.x+#c.text*7<=body.canvas.width and c.y+16<=body.canvas.height)
            else assert(c.x+c.w<=body.canvas.width and c.y+c.h<=body.canvas.height) end
        end
    end
end
print('content_spec: passed (tile grid, wrapping, click targeting, focus and progress drawing bounds)')
