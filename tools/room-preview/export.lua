-- Offline renderer boundary. Executes the actual room panel's drawing path.
package.path='common/media/lua/client/?.lua;'..package.path
local output={}
local function escape(s) return '"'..s:gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n')..'"' end
local function emit(row)
    local fields={}
    for _,v in ipairs(row) do fields[#fields+1]=type(v)=='string' and escape(v) or tostring(v) end
    output[#output+1]='['..table.concat(fields,',')..']'
end
ISPanel={}
function ISPanel:derive() local child={};child.__index=child;return setmetatable(child,{__index=self}) end
function ISPanel:drawRect(x,y,w,h,a,r,g,b) emit({'rect',x,y,w,h,a,r,g,b}) end
function ISPanel:drawRectBorder(x,y,w,h,a,r,g,b) emit({'border',x,y,w,h,a,r,g,b}) end
function ISPanel:drawText(t,x,y,r,g,b,a) emit({'text',x,y,t,a,r,g,b}) end
package.loaded['ISUI/ISPanel']=true
UIFont={Small=1}
getTextManager=function() return {MeasureStringX=function(_,_,t) return #t*7 end} end
local Panel=require 'CamperVanUI/Room/Panel'
local Scene=require 'CamperVanUI/Room/Scene'
local Layouts=require 'CamperVanUI/Room/Layouts'
local mode=arg[1] or 'installed'
local snapshot={equipment={},sleepingInBed=mode=='sleeping'}
for _,n in ipairs(Layouts.compact.slots) do
    snapshot.equipment[n.key]={installed=mode~='empty',condition=100,active=n.key=='generator'}
end
local layout=mode=='reversed' and Layouts.reversed or Layouts.compact
if mode=='fridge-study' then
    -- Deliberately tool-only: there is no fridge equipment in the live mod.
    local Modules=require 'CamperVanUI/Room/Modules'
    Modules.fridge={name='Fridge study (design only)',section='Design',draw=function(d)
        d(0,0,1,1,'wood');d(.03,.04,.94,.92,'cream')
        d(.08,.13,.84,.24,'linen');d(.08,.4,.84,.48,'linen')
        d(.78,.2,.05,.1,'charcoal');d(.78,.48,.05,.18,'charcoal')
    end}
    layout={width=640,height=440,slots={}}
    for _,n in ipairs(Layouts.compact.slots) do
        layout.slots[#layout.slots+1]={key=n.key=='microwave' and 'fridge' or n.key,x=n.x,y=n.y,w=n.w,h=n.h}
    end
    snapshot.equipment.fridge={installed=true,condition=100}
end
local panel=setmetatable({width=616,height=530,selectedKey=mode=='fridge-study' and 'fridge' or 'bed'},{__index=Panel})
panel:setSnapshot(snapshot)
panel.scene=Scene.build(snapshot,layout)
panel:prerender()
io.write('{"mode":'..escape(mode)..',"width":616,"height":530,"commands":['..table.concat(output,',')..']}\n')
