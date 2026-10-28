local Layouts = require "CamperVanUI/Room/Layouts"
local Modules = require "CamperVanUI/Room/Modules"
local Character = require "CamperVanUI/Room/Character"
local Scene = {}
Scene.colors={
    background={.075,.086,.085},floor={.34,.28,.21},floorLine={.39,.32,.24},
    wall={.76,.72,.62},wallDark={.32,.35,.31},wood={.52,.37,.23},woodDark={.23,.19,.15},
    linen={.83,.81,.72},pillow={.65,.66,.59},cream={.9,.87,.76},blanket={.32,.43,.34},
    sage={.33,.43,.37},sageLight={.48,.58,.46},charcoal={.13,.16,.16},
    glass={.22,.29,.28},metal={.48,.51,.48},amber={.91,.64,.31},ochre={.64,.44,.23},
    water={.32,.48,.53},solar={.17,.27,.35},blueLight={.4,.51,.58},
    skin={.73,.54,.39},hair={.22,.17,.13},shirt={.47,.54,.42},trousers={.23,.28,.29},
    empty={.18,.21,.19},danger={.77,.35,.28},muted={.43,.46,.41},
}
function Scene.build(snapshot, layout)
    layout = layout or Layouts.compact
    local scene={width=layout.width,height=layout.height,nodes={},commands={}}
    local function add(kind,x,y,w,h,color)
        scene.commands[#scene.commands+1]={kind=kind,x=x,y=y,w=w,h=h,color=color}
    end
    add("rect",0,0,640,440,"background")
    add("rect",26,86,588,244,"wallDark")
    add("rect",32,92,576,230,"wall")
    add("rect",38,100,564,214,"floor")
    for i=1,10 do add("rect",38,100+i*19,564,1,"floorLine") end
    -- Windows and the real-world access side are decorative layout cues only.
    for _,x in ipairs({74,268,462}) do
        add("rect",x,86,106,8,"metal");add("rect",x+5,87,96,4,"glass")
    end
    add("rect",266,308,102,22,"charcoal");add("rect",276,310,82,5,"metal")
    add("rect",256,142,132,128,"woodDark");add("rect",260,146,124,120,"sage")
    for i=1,5 do add("rect",267,151+i*17,110,2,"sageLight") end
    for _,slot in ipairs(layout.slots) do
        local module=assert(Modules[slot.key],"Unknown room module: "..tostring(slot.key))
        local state=(snapshot.equipment or {})[slot.key] or {}
        local status=state.unconfigured and "Needs setup" or not state.installed and "Not installed"
            or (state.condition or 0)<=0 and "Damaged" or state.status or state.active and "Running" or "Ready"
        if slot.key=="bed" and state.installed and (state.condition or 0)>0 and snapshot.sleepingInBed==true then
            status="Sleeping"
        end
        local node={key=slot.key,name=module.name,section=module.section,status=status,
            x=slot.x,y=slot.y,w=slot.w,h=slot.h,installed=state.installed==true}
        scene.nodes[#scene.nodes+1]=node
        local function draw(x,y,w,h,color)
            add("rect",slot.x+x*slot.w,slot.y+y*slot.h,w*slot.w,h*slot.h,color)
        end
        if node.installed then
            module.draw(draw,state)
            if slot.key=="bed" and (state.condition or 0)>0 and snapshot.sleepingInBed==true then Character.draw(draw) end
            if (state.condition or 0)<=0 then
                draw(0,0,1,.045,"danger");draw(0,.955,1,.045,"danger")
            end
        else
            add("rect",slot.x,slot.y,slot.w,slot.h,"empty")
            -- Dashed edges distinguish a vacant mounting spot from equipment.
            for x=0,slot.w-5,12 do
                add("rect",slot.x+x,slot.y,math.min(6,slot.w-x),1,"muted")
                add("rect",slot.x+x,slot.y+slot.h-1,math.min(6,slot.w-x),1,"muted")
            end
            for y=0,slot.h-5,12 do
                add("rect",slot.x,slot.y+y,1,math.min(6,slot.h-y),"muted")
                add("rect",slot.x+slot.w-1,slot.y+y,1,math.min(6,slot.h-y),"muted")
            end
            draw(.45,.43,.1,.14,"muted");draw(.4,.47,.2,.045,"muted")
        end
    end
    return scene
end
function Scene.hit(scene,x,y)
    -- Reverse order matches painter's order for future overlapping layouts.
    for i=#scene.nodes,1,-1 do
        local n=scene.nodes[i]
        if x>=n.x and y>=n.y and x<n.x+n.w and y<n.y+n.h then return n,i end
    end
end
function Scene.viewport(scene,width,height)
    local scale=math.max(0,math.min(width/scene.width,height/scene.height))
    return {scale=scale,x=(width-scene.width*scale)/2,y=(height-scene.height*scale)/2}
end
return Scene
