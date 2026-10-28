-- Camper-owned presentation constants; no ZomBoy runtime dependency.
local T={green={.48,.82,.47},dim={.27,.48,.28},amber={.85,.55,.24},font=UIFont.Code or UIFont.Small}
function T.fit(value,width)
    value=tostring(value or "")
    if getTextManager():MeasureStringX(T.font,value)<=width then return value end
    while #value>0 and getTextManager():MeasureStringX(T.font,value.."...")>width do value=value:sub(1,-2) end
    return #value>0 and value.."..." or ""
end
function T.button(button,primary)
    button.font=T.font
    button.backgroundColor=primary and {r=.19,g=.13,b=.055,a=1} or {r=.06,g=.12,b=.07,a=1}
    button.backgroundColorMouseOver={r=.14,g=.27,b=.15,a=1}
    button.borderColor=primary and {r=.85,g=.55,b=.24,a=1} or {r=.36,g=.5,b=.29,a=1}
    button.textColor=primary and {r=.92,g=.66,b=.32,a=1} or {r=.48,g=.82,b=.47,a=1}
end
function T.frame(panel)
    panel:drawRect(0,0,panel.width,panel.height,1,.18,.20,.12)
    panel:drawRectBorder(0,0,panel.width,panel.height,1,.42,.45,.25)
    panel:drawRectBorder(3,3,panel.width-6,panel.height-6,1,.08,.10,.055)
    panel:drawRect(5,5,panel.width-10,2,1,.31,.34,.19)
    panel:drawRect(5,7,2,panel.height-12,1,.27,.3,.17)
    panel:drawRect(7,panel.height-7,panel.width-12,2,1,.07,.09,.045)
    panel:drawRect(panel.width-7,7,2,panel.height-14,1,.07,.09,.045)
    -- Stepped corners and vents scale with the case, without a chassis texture.
    for _,corner in ipairs({{0,0},{panel.width-8,0},{0,panel.height-8},{panel.width-8,panel.height-8}}) do
        panel:drawRect(corner[1],corner[2],8,8,1,.025,.045,.025)
    end
    for i=0,3 do panel:drawRect(panel.width-180+i*21,8,16,3,1,.035,.05,.025) end
    panel:drawRect(14,14,panel.width-28,64,1,.025,.055,.035)
    panel:drawRectBorder(14,14,panel.width-28,64,1,.27,.36,.2)
    for _,x in ipairs({7,panel.width-11}) do
        for _,y in ipairs({7,panel.height-11}) do
            panel:drawRect(x,y,4,4,1,.06,.075,.04)
            panel:drawRect(x+1,y+1,2,1,1,.45,.48,.3)
        end
    end
end
return T
