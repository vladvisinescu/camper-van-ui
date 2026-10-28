-- Original code-drawn room art. Each artist receives a local rectangle helper;
-- neither a vehicle object nor a gameplay operation is available here.
local Modules = {}
local function rect(draw, x,y,w,h,color) draw(x,y,w,h,color) end
Modules.bed = {name="Bed",section="Sleep",draw=function(d)
    rect(d,0,0,1,1,"wood"); rect(d,.04,.04,.92,.92,"linen")
    rect(d,.1,.08,.8,.19,"pillow");rect(d,.12,.11,.76,.12,"cream")
    rect(d,.06,.34,.88,.59,"blanket");rect(d,.06,.34,.88,.055,"sageLight")
    for i=1,4 do rect(d,.1,.4+i*.09,.8,.012,"sageLight") end
    rect(d,0,.94,1,.06,"woodDark")
end}
Modules.microwave = {name="Microwave",section="Cooking",draw=function(d,state)
    rect(d,0,0,1,1,"wood");rect(d,.02,.05,.96,.9,"cream")
    rect(d,.07,.15,.65,.66,"charcoal");rect(d,.11,.21,.55,.5,"glass")
    rect(d,.16,.49,.43,.035,"metal");rect(d,.75,.18,.16,.13,state.active and "amber" or "sage")
    rect(d,.78,.42,.1,.1,"charcoal");rect(d,.78,.64,.1,.1,"charcoal")
end}
Modules.generator = {name="Generator",section="Power",draw=function(d,state)
    rect(d,.02,.06,.96,.88,"charcoal");rect(d,.07,.13,.86,.72,"ochre")
    rect(d,.24,.02,.5,.08,"metal");rect(d,.14,.29,.45,.4,"woodDark")
    for i=1,3 do rect(d,.17,.28+i*.1,.38,.025,"metal") end
    rect(d,.72,.32,.13,.16,state.active and "amber" or "charcoal")
end}
local function battery(d,state)
    rect(d,.13,.02,.22,.09,"metal");rect(d,.65,.02,.22,.09,"amber")
    rect(d,.02,.13,.96,.84,"charcoal");rect(d,.12,.24,.76,.6,"sage")
    rect(d,.28,.37,.44,.09,"linen");rect(d,.45,.26,.1,.31,"linen")
    rect(d,.12,.88,.76,.04,"metal")
end
Modules.battery={name="Battery 1",section="Power",draw=battery}
Modules.battery2={name="Battery 2",section="Power",draw=battery}
Modules.water = {name="Underbody water tank",section="Water",draw=function(d)
    rect(d,.02,.08,.96,.84,"metal");rect(d,.08,.2,.82,.56,"water")
    rect(d,.24,0,.07,1,"woodDark");rect(d,.69,0,.07,1,"woodDark")
    rect(d,.94,.34,.06,.3,"charcoal")
end}
Modules.solar = {name="Roof solar panel",section="Power",draw=function(d)
    rect(d,0,0,1,1,"metal");rect(d,.04,.08,.92,.84,"solar")
    for i=1,5 do rect(d,.04+i*.15,.1,.008,.8,"blueLight") end
    rect(d,.04,.48,.92,.02,"blueLight")
end}
Modules.rain = {name="Roof rain collection",section="Water",draw=function(d)
    rect(d,.03,.35,.94,.3,"metal");rect(d,.06,.4,.88,.12,"water")
    rect(d,.87,.48,.06,.44,"metal");rect(d,.82,.87,.11,.08,"water")
end}
return Modules
