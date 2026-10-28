-- Presentation-only scene. Positions, hit areas and state layers share one canvas.
local Assets = require "CamperVanUI/Room/Assets"
local Scene = {}
Scene.colors={wire={.63,.74,.79},selected={.85,.55,.24},damaged={.82,.37,.22}}
Scene.slots={
    {key="bed",name="Bed",section="Sleep",asset="bed-awake",box={465,410,820,455},
        polygon={{465,750},{1060,410},{1285,525},{690,865}}},
    {key="microwave",name="Microwave",section="Cooking",asset="microwave",box={356,465,200,160},shearY=-.10,
        polygon={{357,516},{511,449},{555,472},{555,553},{406,619},{357,593}}},
    {key="generator",name="Generator",section="Power",asset="generator-controls",box={740,185,155,155},
        polygon={{740,290},{810,250},{810,210},{875,185},{895,198},{895,305},{830,340}}},
    -- The dispenser illustrates the roof kit; tank usability stays separate.
    {key="rain",name="Rain collection kit",section="Water",asset="water-dispenser",box={1195,90,120,310},
        polygon={{1195,90},{1260,105},{1315,200},{1315,385},{1230,400},{1195,275}}},
}
local function status(state)
    if state.unconfigured then return "Needs setup" end
    if not state.installed then return "Not installed" end
    if (state.condition or 0)<=0 then return "Damaged" end
    return state.status or (state.active and "Running" or "Ready")
end
Scene.status=status
local function image(scene,name,box,key,shearY)
    local a=assert(Assets[name],"Missing sprite definition: "..name)
    local x,y,w,h=box[1],box[2],box[3],box[4]
    local b=a.bounds
    local sx,sy=w/b[3],h/b[4]
    scene.commands[#scene.commands+1]={kind="image",asset=name,path=a.path,key=key,
        x=x-b[1]*sx,y=y-b[2]*sy,w=a.width*sx,h=a.height*sy,bounds=box,
        shearY=shearY,anchorX=x}
end
local function line(scene,x,y,x2,y2,color,dashed)
    local dx,dy=x2-x,y2-y
    local length=math.sqrt(dx*dx+dy*dy)
    if length==0 then return end
    local step=dashed and 24 or length
    local stroke=dashed and 14 or length
    for offset=0,length-.001,step do
        local finish=math.min(length,offset+stroke)
        scene.commands[#scene.commands+1]={kind="line",x=x+dx*offset/length,y=y+dy*offset/length,
            x2=x+dx*finish/length,y2=y+dy*finish/length,color=color}
    end
end
function Scene.outline(scene,points,color,dashed)
    for i,p in ipairs(points) do
        local q=points[i%#points+1]
        line(scene,p[1],p[2],q[1],q[2],color,dashed)
    end
end
local function wire(scene,slot)
    if slot.key~="rain" then Scene.outline(scene,slot.polygon,"wire",true) end
    local b=slot.box
    local function point(x,y)
        return {b[1]+x*b[3],b[2]+y*b[4]+(slot.shearY or 0)*x*b[3]}
    end
    local function poly(points)
        local out={}
        for _,p in ipairs(points) do out[#out+1]=point(p[1],p[2]) end
        Scene.outline(scene,out,"wire",true)
    end
    if slot.key=="microwave" then
        poly({{.32,.55},{.79,.34},{.79,.75},{.32,.94}})
        local a,z=point(.9,.22),point(.9,.75)
        line(scene,a[1],a[2],z[1],z[2],"wire",true)
    elseif slot.key=="generator" then
        poly({{.53,.25},{.88,.13},{.88,.35},{.53,.47}})
        poly({{.55,.58},{.88,.47},{.88,.75},{.55,.86}})
    elseif slot.key=="rain" then
        -- Cylindrical reservoir/cup and a roof hose, not a generic bounding box.
        local function ellipse(cx,cy,rx,ry)
            local points={}
            for i=0,11 do
                local angle=i*math.pi/6
                points[#points+1]={cx+math.cos(angle)*rx,cy+math.sin(angle)*ry}
            end
            poly(points)
        end
        ellipse(.56,.36,.28,.04);ellipse(.56,.73,.28,.04)
        line(scene,b[1]+.28*b[3],b[2]+.36*b[4],b[1]+.28*b[3],b[2]+.73*b[4],"wire",true)
        line(scene,b[1]+.84*b[3],b[2]+.36*b[4],b[1]+.84*b[3],b[2]+.73*b[4],"wire",true)
        poly({{.27,.66},{.08,.68},{.08,.73},{.27,.72}})
        ellipse(.5,.83,.22,.03);ellipse(.5,.97,.22,.03)
        line(scene,b[1]+.28*b[3],b[2]+.83*b[4],b[1]+.28*b[3],b[2]+.97*b[4],"wire",true)
        line(scene,b[1]+.72*b[3],b[2]+.83*b[4],b[1]+.72*b[3],b[2]+.97*b[4],"wire",true)
        line(scene,b[1]+.48*b[3],b[2]+.32*b[4],b[1]+.15*b[3],b[2]+.12*b[4],"wire",true)
        line(scene,b[1]+.15*b[3],b[2]+.12*b[4],b[1]+.26*b[3],b[2],"wire",true)
    elseif slot.key=="bed" then
        poly({{.72,.06},{.96,.3},{.8,.46},{.56,.21}})
    end
end
function Scene.build(snapshot)
    local scene={width=1492,height=1054,nodes={},commands={}}
    image(scene,"shell",{90,19,1311,996})
    -- The foreground bed is last in painter order.
    for _,index in ipairs({2,3,4,1}) do
        local slot=Scene.slots[index]
        local state=(snapshot.equipment or {})[slot.key] or {}
        local node={key=slot.key,name=slot.name,section=slot.section,status=status(state),
            installed=state.installed==true and not state.unconfigured,polygon=slot.polygon,
            x=slot.box[1],y=slot.box[2],w=slot.box[3],h=slot.box[4]}
        scene.nodes[#scene.nodes+1]=node
        if node.installed then
            local asleep=slot.key=="bed" and (state.condition or 0)>0 and snapshot.sleepingInBed==true
            image(scene,asleep and "bed-asleep" or slot.asset,slot.box,slot.key,slot.shearY)
            if asleep then node.status="Sleeping" end
            if (state.condition or 0)<=0 then Scene.outline(scene,slot.polygon,"damaged",false) end
        else wire(scene,slot) end
    end
    return scene
end
local function inside(points,x,y)
    local hit=false
    for i,p in ipairs(points) do
        local q=points[i%#points+1]
        local dx,dy=q[1]-p[1],q[2]-p[2]
        local cross=(x-p[1])*dy-(y-p[2])*dx
        if math.abs(cross)<.001 and x>=math.min(p[1],q[1]) and x<=math.max(p[1],q[1])
            and y>=math.min(p[2],q[2]) and y<=math.max(p[2],q[2]) then return true end
        if (p[2]>y)~=(q[2]>y) and x<(q[1]-p[1])*(y-p[2])/(q[2]-p[2])+p[1] then hit=not hit end
    end
    return hit
end
function Scene.hit(scene,x,y)
    for i=#scene.nodes,1,-1 do
        local n=scene.nodes[i]
        if inside(n.polygon,x,y) then return n,i end
    end
end
function Scene.viewport(scene,width,height,padding)
    local p=math.min(padding or 28,math.max(0,math.min(width,height)/4))
    local scale=math.max(0,math.min((width-p*2)/scene.width,(height-p*2)/scene.height))
    return {x=(width-scene.width*scale)/2,y=(height-scene.height*scale)/2,scale=scale,padding=p}
end
return Scene
