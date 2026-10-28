local H=dofile('tests/support/ui_boundary.lua')
local Window=require 'CamperVanUI/Window'
local function open()
    if Window.instances[0] then Window.instances[0]:close() end
    Window.toggle(H.player,H.vehicle);return assert(Window.instances[0])
end
local w=open()
assert(not w.tabs and w.roomPanel and w.view=='overview')
w:onRoom('microwave')
assert(w.view=='microwave' and #H.requests==0,'wireframe selection only inspects')
assert(w.actionButtons[1].operation=='install' and not w.actionButtons[1].enable)
w:onAction(w.actionButtons[1]);assert(#H.requests==0,'disabled inside installation stays blocked')
H.snapshot.inside=false;H.hasItem=false;w:refresh()
assert(not w.actionButtons[1].enable and w.actionButtons[1].tooltip:find('Carry',1,true))
H.hasItem=true;w:refresh();assert(w.actionButtons[1].enable)
w:onAction(w.actionButtons[1])
assert(#H.requests==1 and H.requests[1].key=='microwave' and H.requests[1].operation=='install')
assert(not w.snapshot.equipment.microwave.installed,'request must not optimistically install art')
H.snapshot.equipment.microwave.installed=true;H.snapshot.source='Camper batteries';w:refresh()
assert(w.actionButtons[1].operation=='remove')
local art
for _,c in ipairs(w.roomPanel.scene.commands) do if c.key=='microwave' then art=c.asset end end
assert(art=='microwave','fresh published state swaps in installed sprite')
H.snapshot.inside=true;w:refresh()
assert(w.actionButtons[1].operation=='start' and w.actionButtons[2].operation=='inventory')
w:onAction(w.actionButtons[1]);assert(H.requests[#H.requests].operation=='start')
w:equipment();assert(#w.tileRows==8,'all equipment is reachable without tabs')
local last=w.tileRows[8]
assert(last.y+last.height<=w.body.height,'compact equipment rows show all eight modules at 1280x800')
for _,row in ipairs(w.tileRows) do assert(row.inlineStatus,'summary status shares a line when it fits') end
local found={}
for _,r in ipairs(w.tileRows) do found[r.key]=true end
assert(found.battery and found.battery2 and found.solar and found.water and found.rain)
local old=#H.requests
w:onTile(1);assert(#H.requests==old,'equipment-list selection also only inspects')
w:back();assert(w.view=='overview')
w:cycleTile(1);w:activateSelection();assert(w.view~='overview' and #H.requests==old)
w:onKeyRelease(Keyboard.KEY_ESCAPE);assert(w.view=='overview' and Window.instances[0])
w:onJoypadDown(Joypad.XButton);assert(w.view=='equipment')
w:onJoypadDown(Joypad.BButton);assert(w.view=='overview')
-- Periodic action-count changes resize only the viewport, preserving row focus.
H.snapshot.inside=true;w:inspect('microwave');w.focusArea='rows';w:cycleTile(1)
w.body:setYScroll(-20)
local offset=w.body:getYScroll()
H.clock=H.clock+1001;w:update()
assert(w.focusedTile==1 and w.focusArea=='rows' and w.body:getYScroll()==offset)
H.snapshot.equipment.microwave.active=true;w:refresh()
assert(w.body.y+w.body.height+10<=w.actionButtons[1].y and w.focusedTile==1)
H.snapshot.equipment.microwave.active=false
for _,size in ipairs({{1280,800},{1024,768},{800,600},{640,480}}) do
    H.width,H.height=size[1],size[2];w=open()
    assert(w.width<=H.width and w.height<=H.height)
    for _,view in ipairs({'overview','equipment','group:Power','water','rain','microwave','bed','generator'}) do
        w:inspect(view)
        assert(w.body.y+w.body.height<=w.equipmentButton.y)
        for _,b in ipairs(w.actionButtons) do if b.visible then
            assert(b.x>=24 and b.x+b.width<=w.width-24)
            assert(b.y>=w.body.y+w.body.height+10-.001 and b.y+b.height<w.equipmentButton.y)
        end end
        H.render(w)
    end
    assert((w.roomPanel~=nil)==(w.width>=850),'narrow fallback retains controls')
end
-- Long inspector rows must be fully readable using only arrows / D-pad.
H.snapshot.inside=false;H.snapshot.source='No power'
H.snapshot.equipment.microwave.condition=50
H.snapshot.equipment.microwave.conditionPercent=50
H.width,H.height=640,480;w=open();w:inspect('microwave');w.focusArea='rows'
w:onKeyRelease(Keyboard.KEY_DOWN)
local first=w.body.canvas.rows[1]
assert(first.height>w.body.height,'fixture must overflow the compact inspector')
assert(first.y+w.body:getYScroll()==0,'enter a tall row at its title, not its footer')
local visited,previous=1,w.body:getYScroll()
while first.y+first.height+w.body:getYScroll()>w.body.height do
    w:onJoypadDirDown()
    assert(w.focusedTile==1,'read the rest of a tall row before moving to the next')
    local current=w.body:getYScroll()
    assert(current<previous and previous-current<=48,'bounded reading step without skipped text')
    previous=current;visited=visited+1
    assert(visited<30,'navigation must make progress')
end
w:onJoypadDirDown();assert(w.focusedTile==2,'continue to the requirements after reading details')
w:onJoypadDirUp();assert(w.focusedTile==1)
assert(first.y+first.height+w.body:getYScroll()==w.body.height,'enter a tall row from below at its footer')
while first.y+w.body:getYScroll()<0 do
    previous=w.body:getYScroll();w:onKeyRelease(Keyboard.KEY_UP)
    assert(w.focusedTile==1 and w.body:getYScroll()>previous,'up reads back toward the title')
end
H.snapshot.inside=true
-- Closing releases scrollbar capture as well as window/controller ownership.
w:equipment()
local top,thumb=w.body.scrollbar:thumb()
assert(top and w.body.scrollbar:onMouseDown(7,top+thumb/2))
w:close();assert(not w.body.scrollbar:getIsCaptured())
H.width,H.height=1280,800;w=open();w:inspect('bed')
local view=w.view
w:onAction(w.actionButtons[1]);assert(not Window.instances[0] and H.modal)
local Sleep=require 'CamperVanUI/Room/SleepView'
Sleep.instances[0]:update();assert(not Window.instances[0],'confirmation has input ownership')
H.modal=nil;Sleep.instances[0]:update()
assert(Window.instances[0] and Window.instances[0].view==view,'cancel restores same inspector')
w=Window.instances[0];H.accessible=false;w:update();assert(not Window.instances[0])
print('window_spec: passed (microwave request/state path, all modules, keyboard/controller boundaries, narrow layout and sleep return)')
