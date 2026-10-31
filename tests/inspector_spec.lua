local H=dofile('tests/support/ui_boundary.lua')
local Model=require 'CamperVanUI/UI/Inspector'
local E=require 'CamperVanUI/Equipment'
local function model(key) return Model.build(H.snapshot,H.player,H.vehicle,key) end
local function operations(m)
    local result={}
    for _,a in ipairs(m.actions) do result[a.operation]=a end
    return result
end
for _,key in ipairs(E.order) do
    local st=H.snapshot.equipment[key]
    st.installed=false;H.snapshot.inside=true
    local m=model(key);assert(m.title and #m.rows>=1)
    local op=operations(m)
    assert(op.install and op.install.reason,'inside sees requirements but cannot install')
    assert(not op.start and not op.inventory and not op.fill,'absent equipment exposes no use action')
    H.snapshot.inside=false;m=model(key);op=operations(m)
    assert(op.install and not op.install.reason,'same native outside eligibility drives action')
    st.installed=true;st.condition=0;st.conditionPercent=0
    m=model(key);op=operations(m)
    assert(op.remove and op.repair,'outside installed equipment retains maintenance')
    st.condition=100;st.conditionPercent=100
    m=model(key);op=operations(m);assert(op.remove and not op.repair)
end
H.snapshot.inside=true
local m=model('water');local op=operations(m)
assert(op.fill and op.draw and op.wash and not op.remove)
m=model('rain');op=operations(m);assert(op.enable and not op.fill)
H.snapshot.rainEnabled=true;op=operations(model('rain'));assert(op.disable and not op.enable)
H.snapshot.equipment.generator.active=false;op=operations(model('generator'));assert(op.start)
H.snapshot.equipment.generator.active=true;op=operations(model('generator'));assert(op.stop and not op.start)
H.snapshot.source='No power';op=operations(model('microwave'))
assert(op.start.reason and op.inventory and not op.inventory.reason,'container access is separate from heating power')
H.snapshot.equipment.microwave.unconfigured=true;H.snapshot.equipment.microwave.installed=false
op=operations(model('microwave'));assert(op.remove and not op.install and not op.inventory)
H.snapshot.nativeBeds={'NativeBed'};H.snapshot.equipment.bed.installed=false
op=operations(model('bed'));assert(not op.install,'native beds stay in native mechanics')
assert(#H.requests==0,'all model construction is presentation-only')
print('inspector_spec: passed (all eight modules, operation contexts, native beds, independent water/rain, blocked controls)')
H.snapshot.recoveryOnly=true;H.snapshot.inside=false
for _,key in ipairs(E.order) do
    H.snapshot.equipment[key].installed=true;H.snapshot.equipment[key].unconfigured=false
    local op=operations(model(key))
    assert(op.remove and not op.install and not op.repair and not op.start and not op.stop and not op.sleep)
    assert(not op.fill and not op.wash and not op.enable and not op.disable and not op.refuel)
end
assert(operations(model('water')).draw,'recovery drain must be reachable outside')
assert(operations(model('microwave')).inventory,'food must be recoverable before removing microwave')
H.snapshot.equipment.bed.installed=false
assert(#model('bed').actions==0,'missing equipment offers no new install in recovery mode')
print('recovery inspector: only original-item removal, native draining and food retrieval exposed')
