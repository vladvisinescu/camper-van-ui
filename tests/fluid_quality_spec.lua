package.path = 'common/media/lua/shared/?.lua;' .. package.path
local Fluids = require 'CamperVanUI/Fluids'
Fluid = {Water={}, TaintedWater={}, Petrol={}, PoisonPotent={}, Bleach={}}
local released = 0
local function container(fluids)
    return {
        isEmpty=function() return #fluids == 0 end,
        -- B42 tainted water can report poisonous even without added toxins.
        isPoisonous=function() return true end,
        getSpecificFluidAmount=function(_, fluid)
            for _, entry in ipairs(fluids) do if entry == fluid then return 1 end end
            return 0
        end,
        createFluidSample=function()
            return {size=function() return #fluids end,
                getFluid=function(_, index) return fluids[index+1] end,
                release=function() released=released+1 end}
        end,
    }
end
assert(not Fluids.waterOnly(nil))
assert(not Fluids.waterOnly(container({})))
assert(Fluids.clean(container({Fluid.Water})))
assert(Fluids.waterOnly(container({Fluid.TaintedWater})))
assert(not Fluids.clean(container({Fluid.TaintedWater})))
assert(Fluids.waterOnly(container({Fluid.Water, Fluid.TaintedWater})))
for _, contaminant in ipairs({Fluid.Petrol, Fluid.PoisonPotent, Fluid.Bleach}) do
    assert(not Fluids.waterOnly(container({contaminant})))
    assert(not Fluids.waterOnly(container({Fluid.Water, Fluid.TaintedWater, contaminant})))
end
assert(released == 10, 'native sample returned to pool on accepted and rejected mixtures')
print('fluid_quality_spec: passed (native poisonous taint accepted; every non-water constituent rejected)')
