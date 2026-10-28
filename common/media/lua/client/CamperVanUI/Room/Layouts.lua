-- Internal scene definitions, in logical drawing units. No saved vehicle data.
-- Moving a slot also moves its art, hit area and character anchor.
local Layouts = {}
Layouts.compact = {
    width=640, height=440,
    slots={
        {key="bed", x=44,y=112,w=188,h=188},
        {key="microwave", x=414,y=112,w=178,h=92},
        {key="generator", x=408,y=238,w=86,h=62},
        {key="battery", x=508,y=238,w=36,h=62},
        {key="battery2", x=556,y=238,w=36,h=62},
        {key="water", x=44,y=362,w=188,h=48},
        {key="solar", x=272,y=16,w=144,h=48},
        {key="rain", x=432,y=16,w=160,h=48},
    },
}
-- A second composition deliberately reuses every facility definition.
Layouts.reversed = {width=640,height=440,slots={}}
for _, slot in ipairs(Layouts.compact.slots) do
    Layouts.reversed.slots[#Layouts.reversed.slots+1] = {
        key=slot.key,x=640-slot.x-slot.w,y=slot.y,w=slot.w,h=slot.h,
    }
end
return Layouts
