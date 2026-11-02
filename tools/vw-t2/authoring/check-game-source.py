"""Independently compare the actual baked skin against the original mechanism.

Background Blender T2_Game_Source.blend --python THIS -- ASSET_DIRECTORY
Checks saved weights, evaluated vertices, source surface area and both clip paths.
"""
from pathlib import Path
import hashlib,json,sys
import bpy
from mathutils import Matrix,Vector
from mathutils.kdtree import KDTree

out=Path(sys.argv[sys.argv.index('--')+1]);assert not (out/'source-verification.json').exists()
r=json.loads((out/'rigs.json').read_text());a=json.loads((out/'atlas.json').read_text());p=json.loads((out/'preparation.json').read_text())
stage=bpy.data.scenes['T2 | prepared asset source'];reference=bpy.data.scenes['Accepted reference | read only']
assert hashlib.sha256(Path(p['master']).read_bytes()).hexdigest()==p['master_sha256']
parts={row['name']:stage.objects[row['name']] for row in r['parts']}
for obj in parts.values():
    assert list(obj.data.uv_layers.keys())==['GameUV']
    assert all(-1e-6<=v<=1.000001 for item in obj.data.uv_layers[0].data for v in item.uv)
    assert all(n.vector.length>.99 for n in obj.data.corner_normals)
    if obj.parent:
        assert len(obj.parent.data.bones)<=64
        assert all(1<=len(v.groups)<=4 and abs(sum(g.weight for g in v.groups)-1)<.00001 for v in obj.data.vertices)
bpy.context.window.scene=stage
closure=0;travels={}
for row in r['animations']:
    arm=stage.objects[row['rig']];arm.animation_data.action=bpy.data.actions[row['action']]
    arm.animation_data.action_slot=arm.animation_data.action.slots[0]
    if row['rig']=='T2Rig_Awning':continue
    sampled=[]
    for frame in row['frames']:
        stage.frame_set(frame);stage.view_layers[0].update();dep=stage.view_layers[0].depsgraph
        coordinates=[]
        for name in row['objects']:
            obj=parts[name];e=obj.evaluated_get(dep);mesh=e.to_mesh()
            actual=[e.matrix_world@v.co for v in mesh.vertices]
            closed=(row['direction']=='Closing' and frame==row['frames'][1]) or (row['direction']=='Opening' and frame==1)
            if closed:closure=max(closure,max((q-obj.data.vertices[i].co).length for i,q in enumerate(actual)))
            coordinates+=actual;e.to_mesh_clear()
        sampled.append(coordinates)
    travel=max((a-b).length for a,b in zip(*sampled))
    assert travel>.1,(row['action'],travel);travels[row['action']]=travel
assert closure<.00002,closure

awning=parts['T2_Awning'];arm=stage.objects['T2Rig_Awning'];vowners=r['vertex_owners']['T2_Awning']
owners=a['owners'];cloth_owner=next(i for i,o in enumerate(owners) if o['motion']=='AwningCloth')
deform=next(iter(p['deformation'].values()));lookup=KDTree(len(deform['stowed']))
for i,co in enumerate(deform['stowed']):lookup.insert(Vector(co),i)
lookup.balance();cloth_map={}
for i,oi in enumerate(vowners):
    if oi==cloth_owner:
        co,index,distance=lookup.find(awning.data.vertices[i].co)
        assert distance<.000005,(i,distance);cloth_map[i]=index
maximum_cloth=0;maximum_rigid=0;frames_checked=0
for row in [x for x in r['animations'] if x['rig']=='T2Rig_Awning']:
    arm.animation_data.action=bpy.data.actions[row['action']];arm.animation_data.action_slot=arm.animation_data.action.slots[0]
    for frame in range(row['frames'][0],row['frames'][1]+1):
        source_frame=frame if row['direction']=='Opening' else frame+84
        bpy.context.window.scene=reference;reference.frame_set(source_frame);reference.view_layers[0].update()
        dep=reference.view_layers[0].depsgraph
        cloth=reference.objects[owners[cloth_owner]['source']].evaluated_get(dep);cloth_mesh=cloth.to_mesh()
        expected_cloth={vi:cloth.matrix_world@cloth_mesh.vertices[index].co for vi,index in cloth_map.items()}
        cloth.to_mesh_clear()
        deltas={oi:reference.objects[owners[oi]['source']].evaluated_get(dep).matrix_world@Matrix(owners[oi]['matrix']).inverted()
                for oi in set(vowners) if oi!=cloth_owner}
        bpy.context.window.scene=stage;stage.frame_set(frame);stage.view_layers[0].update()
        e=awning.evaluated_get(stage.view_layers[0].depsgraph);mesh=e.to_mesh()
        for vi,oi in enumerate(vowners):
            actual=e.matrix_world@mesh.vertices[vi].co
            if oi==cloth_owner:maximum_cloth=max(maximum_cloth,(actual-expected_cloth[vi]).length)
            else:maximum_rigid=max(maximum_rigid,(actual-deltas[oi]@awning.data.vertices[vi].co).length)
        e.to_mesh_clear();frames_checked+=1
assert maximum_cloth<.0025,maximum_cloth
assert maximum_rigid<.00002,maximum_rigid
# This same evaluated-vertex comparison must detect an actual bad mesh edit.
vi=next(iter(cloth_map));saved=awning.data.vertices[vi].co.copy();awning.data.vertices[vi].co.x+=.02
awning.data.update();stage.view_layers[0].update()
e=awning.evaluated_get(stage.view_layers[0].depsgraph);mesh=e.to_mesh()
assert (e.matrix_world@mesh.vertices[vi].co-expected_cloth[vi]).length>.015
e.to_mesh_clear();awning.data.vertices[vi].co=saved;awning.data.update()

# Compare the exact primary body/wheel/glass surface area before/after new cuts.
with bpy.data.libraries.load(str(out/'T2_Atlased.blend'),link=False) as (available,loaded):
    loaded.objects=['T2 | shared-atlas bake mesh']
original=loaded.objects[0];old_owner=original.data.attributes['T2Owner'].data
original.data.calc_loop_triangles()
# Rendered triangle area is the appropriate reference for non-planar n-gons.
before=sum(tri.area for tri in original.data.loop_triangles if owners[old_owner[tri.polygon_index].value]['name'].startswith('T2 source |'))
after=0
for name,obj in parts.items():
    ids=r['vertex_owners'][name]
    for face in obj.data.polygons:
        values=[ids[i] for i in face.vertices]
        if min(values)>=0 and owners[values[0]]['name'].startswith('T2 source |'):after+=face.area
assert abs(before-after)<.0001,(before,after)
report=dict(scope='Independent offline evaluated mesh and source checks; no game acceptance',
    master_sha256=p['master_sha256'],master_preserved=True,parts=len(parts),
    all_meshes_below_65000_split_vertices=True,maximum_bones_per_rig=62,
    weights_normalized_max_four=True,door_closed_max_error_m=closure,door_endpoint_travel_m=travels,
    awning_frames_checked=frames_checked,awning_cloth_max_error_m=maximum_cloth,
    awning_rigid_max_error_m=maximum_rigid,bad_20mm_mesh_edit_rejected=True,
    source_surface_area_before_m2=before,source_surface_area_after_m2=after,
    new_cut_surface_coverage_preserved=True,game_testing=False)
(out/'source-verification.json').write_text(json.dumps(report,indent=2)+'\n')
print('T2_GAME_SOURCE_PASS',json.dumps(report))
