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
H.width,H.height=1280,800;w=open();w:inspect('bed')
local view=w.view
w:onAction(w.actionButtons[1]);assert(not Window.instances[0] and H.modal)
local Sleep=require 'CamperVanUI/Room/SleepView'
Sleep.instances[0]:update();assert(not Window.instances[0],'confirmation has input ownership')
H.modal=nil;Sleep.instances[0]:update()
assert(Window.instances[0] and Window.instances[0].view==view,'cancel restores same inspector')
w=Window.instances[0];H.accessible=false;w:update();assert(not Window.instances[0])
print('window_spec: passed (microwave request/state path, all modules, keyboard/controller boundaries, narrow layout and sleep return)')
