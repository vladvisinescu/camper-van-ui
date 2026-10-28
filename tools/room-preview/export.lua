-- Run the production window/scene/inspector against an explicit offline ISUI boundary.
local H=dofile('tests/support/ui_boundary.lua')
local mode=arg[1] or 'home'
local s=H.snapshot
if mode=='installed' or mode=='running' or mode=='equipment' then
    for _,st in pairs(s.equipment) do st.installed=true end
    s.equipment.battery.charge=.84;s.equipment.battery2.charge=.65
    s.water={amount=12,capacity=40,clean=false}
    s.source='Camper batteries'
end
if mode=='outside' then s.inside=false end
if mode=='empty' then s.equipment.bed.installed=false end
if mode=='running' then s.equipment.microwave.active=true;s.equipment.microwave.remaining=6.5 end
if mode=='narrow' then H.width,H.height=800,600 end
if mode=='compact-details' or mode=='compact-scrolled' then
    H.width,H.height=640,480;s.inside=false
    s.equipment.microwave.installed=true
    s.equipment.microwave.condition=50;s.equipment.microwave.conditionPercent=50
end
if mode=='sleeping' then
    H.asleep=true;s.sleepingInBed=true
    local Sleep=require 'CamperVanUI/Room/SleepView'
    local panel=Sleep.watch(H.player,H.vehicle)
    panel:update()
    io.write(H.json({mode=mode,width=H.width,height=H.height,commands=H.render(panel)})..'\n')
    return
end
local Window=require 'CamperVanUI/Window'
Window.toggle(H.player,H.vehicle)
local w=Window.instances[0]
if mode=='missing' or mode=='outside' or mode=='installed' or mode=='running' then w:onRoom('microwave') end
if mode=='equipment' then w:equipment() end
if mode=='compact-details' or mode=='compact-scrolled' then
    w:inspect('microwave');w.focusArea='rows';w:onJoypadDirDown()
    if mode=='compact-scrolled' then w:onJoypadDirDown() end
end
io.write(H.json({mode=mode,width=H.width,height=H.height,commands=H.render(w)})..'\n')
