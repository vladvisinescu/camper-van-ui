package.path = 'common/media/lua/shared/?.lua;common/media/lua/client/?.lua;' .. package.path
-- A small UI boundary double: tests lifecycle and controls, not PZ rendering.
local Panel = {}
function Panel:derive()
    local child = {}
    child.__index = child
    return setmetatable(child, {__index = self})
end
function Panel:new(x, y, width, height)
    return setmetatable({x=x, y=y, width=width, height=height, children={}}, {__index=self})
end
function Panel:initialise() end
function Panel:setX(v) self.x=v end
function Panel:setY(v) self.y=v end
function Panel:setWidth(v) self.width=v end
function Panel:setHeight(v) self.height=v end
function Panel:createChildren() end
function Panel:addChild(child) self.children[#self.children+1] = child end
function Panel:addToUIManager() self:createChildren(); self.visible=true end
function Panel:removeFromUIManager() self.removed=true end
function Panel:setVisible(value) self.visible=value end
function Panel:update() end
function Panel:setWantKeyEvents() end
ISPanelJoypad = Panel
ISPanel = Panel
package.loaded['ISUI/ISPanel'] = true
ISButton = Panel:derive()
function ISButton:setTitle(value) self.title=value end
function ISButton:setEnable(value) self.enable=value end
package.loaded['ISUI/ISButton'] = true
local requested
package.loaded['CamperVanUI/Actions'] = {sleepReason=function() return 'not installed' end,item=function() end,
    run=function(_,_,key,operation) requested={key=key,operation=operation} end}
local Equipment=require 'CamperVanUI/Equipment'
package.loaded['CamperVanUI/Service']={reason=function() return 'Not installed' end,microwaveAccessible=function() return true end}
ISRichTextPanel = Panel:derive()
function ISRichTextPanel:ignoreHeightChange() end
function ISRichTextPanel:addScrollBars() end
function ISRichTextPanel:paginate() self.scrollHeight=900 end
function ISRichTextPanel:setYScroll(value) self.scroll=value end
function ISRichTextPanel:getYScroll() return self.scroll or 0 end
function ISRichTextPanel:getScrollHeight() return self.scrollHeight end
local Content = ISRichTextPanel:derive()
function Content:resetScroll() self:setYScroll(0) end
function Content:setRows(rows,columns) self.rows=rows; self.columns=columns; self.scrollHeight=900 end
function Content:selectTile(index) self.selectedTile=index end
package.loaded['CamperVanUI/Content'] = Content
UIFont={Small=1}
getTextManager=function() return {MeasureStringX=function(_, _, text) return #text*7 end} end
NI_SquareButton = Panel:derive()
function NI_SquareButton:setActive(value) self.active=value end
package.loaded['ISUI/ISPanelJoypad'] = true
package.loaded['ISUI/ISRichTextPanel'] = true
package.loaded['neatui_framework/ui/ni_squarebutton'] = true
getPlayerScreenWidth = function() return 1280 end
getPlayerScreenHeight = function() return 800 end
getPlayerScreenLeft = function() return 0 end
getPlayerScreenTop = function() return 0 end
getTimestampMs = function() return 1000 end
getTexture = function(path) return path end
JoypadState = {players={true}}
Joypad = {BButton=1, LBumper=2, RBumper=3}
Keyboard = {KEY_ESCAPE=1, KEY_LEFT=2, KEY_RIGHT=3, KEY_UP=4, KEY_DOWN=5}
local focus
setJoypadFocus = function(_, window)
    focus=window
    if window then window.joyfocus={} end
end
local equipment={}
for _,key in ipairs(Equipment.order) do equipment[key]={installed=false,active=false,remaining=0} end
local inside, rainEnabled = true, false
local vehicle = {}
local current=vehicle
local player = {
    getVehicle=function() return current end,
    getPlayerNum=function() return 0 end,
    isDead=function() return false end,
}
package.loaded['CamperVanUI/VehicleSnapshot'] = {
    profile=function(value) return value == vehicle end,
    accessible=function() return current == vehicle end,
    read=function() return {name='Test K20', used=20, capacity=100, condition=90, inside=inside,
        generalCondition=72, reserved=0, reserveFuel=0, tankFuel=0, equipment=equipment,
        rainEnabled=rainEnabled} end,
}
local Window = require 'CamperVanUI/Window'
Window.toggle(player)
local window = assert(Window.instances[0])
assert(focus == window and window.width <= 1280 and window.height <= 800)
for _,mode in ipairs({true,false}) do
    inside=mode
    for section=1,5 do
        window.section=section;window:refresh()
        assert(window.actionCount<=#window.actionButtons)
        for _,button in ipairs(window.actionButtons) do
            if button.visible then
                assert(button.x+button.width<=window.width and button.y+button.height<window.height-30)
                assert(button.y >= window.body.y + window.body.height + 10, 'actions stay below scrolling content')
            end
        end
    end
end
inside=false;window.section=2;window:refresh()
local outsideHeight=window.body.height
inside=true;window:refresh()
assert(window.body.height>outsideHeight, 'unused action rows return space to content')
window.section=1;window:refresh()
local checks=0
for _, row in ipairs(window.body.rows) do
    if row.missing then checks=checks+1 end
end
assert(checks==0, 'overview has no missing equipment tiles')
assert(#window.body.rows==2, 'overview contains only vehicle condition and compact installed list')
assert(window.body.rows[1].fraction==0.72 and window.body.rows[2].detailLines[1]=='None installed')
assert(window.storageText=='Storage: 80.0 free / 100 total')
equipment.bed.installed=true;equipment.bed.condition=100
window:refresh()
assert(#window.body.rows==2, 'installed equipment stays in the discreet list')
assert(window.body.rows[2].detailLines[1]=='Bed  /  100')
for _, row in ipairs(window.body.rows) do assert(row.title~='Bed') end
window.section=5;window:refresh()
assert(window.storageText=='Storage: 80.0 free / 100 total', 'storage persists on facility tabs')
equipment.bed.installed=false

window.section=3;window:refresh()
assert(window.actionButtons[4].operation=='enable')
assert(window.actionButtons[4].title:find('Enable rain collection',1,true))
rainEnabled=true
equipment.rain.installed=true;equipment.rain.condition=100
equipment.rain.status='Paused: moving';equipment.rain.reason='Collection resumes after parking outdoors.'
window:refresh()
assert(window.actionButtons[4].operation=='disable')
assert(window.tileRows[2].detail:find('Paused: moving',1,true))
assert(window.tileRows[2].detail:find('Rainwater contaminates clean tank water.',1,true))
equipment.rain.installed=false;rainEnabled=false

window.section=2;window:refresh()
assert(window.body.columns==1 and window.roomPanel, 'wide view preserves room and facility details together')
assert(window.tileRows[1].key=='generator' and window.tileRows[2].key=='battery' and window.tileRows[3].key=='battery2')
window:onTile(2)
assert(requested.key=='battery' and requested.operation=='install', 'click dispatches the specific tile installation')
window:cycleTile(1);window:activateSelection()
assert(requested.key=='battery2', 'controller activation dispatches selected tile')
window:cycleAction();assert(window.focusedTile==nil, 'action focus exits tile focus')
inside=true;window.section=1
window:onJoypadDirLeft()
assert(window.section == 5, 'section navigation wraps')
window:onJoypadDown(Joypad.RBumper)
assert(window.section == 1)
window:onJoypadDirDown()
assert(window.focusedTile==nil and window.focusedRoom==1, 'overview navigates scene slots')
requested=nil
window:activateSelection()
assert(window.section==5 and window.focusedTile==1, 'room inspect selects existing facility controls')
assert(not requested, 'inspecting even a missing bed never installs or sleeps')
window:onRoom('not-a-module')
assert(not requested, 'unknown scene identifiers remain inert')
window:onRoom('microwave')
assert(window.section==4 and not requested, 'microwave uses the existing Cooking section')
-- Compact/split-screen layouts retain the original scrollable controls.
getPlayerScreenWidth=function() return 800 end
Window.toggle(player)
Window.toggle(player)
window=Window.instances[0]
assert(not window.roomPanel and window.body.x==18, 'narrow view keeps all facility controls')
window.section=2;window:refresh()
assert(window.body.columns==3)
window:onKeyRelease(Keyboard.KEY_ESCAPE)
assert(not Window.instances[0] and not focus and window.removed)
Window.toggle(player)
window = Window.instances[0]
current=nil
window:update()
assert(not Window.instances[0] and window.removed, 'exiting closes the panel')
print('window_spec: passed (lifecycle, keyboard and controller boundary checks)')
