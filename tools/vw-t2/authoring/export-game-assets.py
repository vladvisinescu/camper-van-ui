"""Export the derived T2 parts/clips using the proven offline FBX convention.

Background Blender T2_Game_Source.blend --python THIS -- ASSET_DIRECTORY
No game scripts, installations or launches. Export-space skeletons are derived.
"""
from pathlib import Path
import hashlib,json,math,sys
import bpy
from mathutils import Matrix,Vector

out=Path(sys.argv[sys.argv.index('--')+1]).resolve()
assert not (out/'exports.json').exists()
sys.path.insert(0,str(Path(__file__).resolve().parent.parent))
from fbx_normals import normalize_native_normals
record=json.loads((out/'rigs.json').read_text());stage=bpy.data.scenes['T2 | prepared asset source']
bpy.context.window.scene=stage;stage.frame_set(51);stage.view_layers[0].update()
height=record['axle_origin_z_m']
A=Matrix(((-10,0,0,0),(0,-10,0,0),(0,0,10,-height*10),(0,0,0,1)))
wheelA=Matrix(((-10,0,0,0),(0,-10,0,0),(0,0,10,0),(0,0,0,1)))
cache={}
for row in record['animations']:
    source=stage.objects[row['rig']]
    source.animation_data.action=bpy.data.actions[row['action']]
    source.animation_data.action_slot=source.animation_data.action.slots[0]
    samples=[]
    for frame in range(row['frames'][0],row['frames'][1]+1):
        stage.frame_set(frame);stage.view_layers[0].update()
        e=source.evaluated_get(stage.view_layers[0].depsgraph)
        samples.append((frame,{p.name:p.matrix.copy() for p in e.pose.bones}))
    cache[row['action']]=samples

def key(pose,matrix,frame):
    basis=pose.bone.matrix_local.inverted()@matrix
    loc,rot,scale=basis.decompose();pose.location=loc;pose.rotation_mode='QUATERNION';pose.rotation_quaternion=rot;pose.scale=scale
    for field in ('location','rotation_quaternion','scale'):pose.keyframe_insert(data_path=field,frame=frame)
assets=[]
for part in record['parts']:
    source=stage.objects[part['name']]
    rows=[r for r in record['animations'] if part['rig'] and r['rig']==part['rig']]
    if not rows:rows=[None]
    for animation in rows:
        name=part['name']+('_'+animation['direction'] if animation else '')
        scene=bpy.data.scenes.new(name);bpy.context.window.scene=scene;scene.render.fps=30
        transform=wheelA if part['name'].startswith('T2_Wheel') else A
        data=source.data.copy();data.name=name
        old_normals=[n.vector.copy() for n in data.corner_normals]
        # Both native ImportedStaticMesh and ImportedSkinnedMesh apply 1-V.
        # Preflip the FBX chart; keep the Blender/PNG atlas in standard UV space.
        for item in data.uv_layers['GameUV'].data:item.uv.y=1-item.uv.y
        for v in data.vertices:v.co=transform@v.co
        data.update()
        rotation=transform.inverted().transposed().to_3x3()
        data.normals_split_custom_set([(rotation@n).normalized() for n in old_normals])
        data.materials.clear();data.materials.append(bpy.data.materials['T2 atlas | opaque PBR'])
        for p in data.polygons:p.material_index=0
        obj=bpy.data.objects.new(name,data);scene.collection.objects.link(obj)
        selected=[obj];rig=None
        if animation:
            source_rig=stage.objects[part['rig']]
            ar=bpy.data.armatures.new('VehicleSkeleton');rig=bpy.data.objects.new('VehicleSkeleton',ar);scene.collection.objects.link(rig)
            bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
            for bone in source_rig.data.bones:
                b=ar.edit_bones.new(bone.name);b.head=A@bone.head_local;b.tail=A@bone.tail_local
                if bone.parent:b.parent=ar.edit_bones[bone.parent.name]
            bpy.ops.object.mode_set(mode='OBJECT')
            for group in source.vertex_groups:obj.vertex_groups.new(name=group.name)
            for v in source.data.vertices:
                for g in v.groups:obj.vertex_groups[g.group].add([v.index],g.weight,'REPLACE')
            modifier=obj.modifiers.new('Portable rigid and canopy skin','ARMATURE');modifier.object=rig;obj.parent=rig
            for frame,poses in cache[animation['action']]:
                for bone in source_rig.data.bones:
                    if bone.name=='VehicleRoot':continue
                    delta=A@poses[bone.name]@bone.matrix_local.inverted()@A.inverted()
                    key(rig.pose.bones[bone.name],delta@ar.bones[bone.name].matrix_local,frame)
            rig.animation_data.action.name=animation['action']
            scene.frame_start=animation['frames'][0];scene.frame_end=animation['frames'][1]
            scene.frame_set(scene.frame_end if animation['direction']=='Closing' else scene.frame_start)
            selected.append(rig)
        bpy.context.view_layer.objects.active=obj
        for o in selected:o.select_set(True)
        path=out/'models'/(name+'.fbx')
        bpy.ops.export_scene.fbx(filepath=str(path),use_selection=True,
            object_types={'MESH','ARMATURE'} if rig else {'MESH'},global_scale=.01,
            apply_unit_scale=False,apply_scale_options='FBX_SCALE_NONE',bake_space_transform=True,
            axis_forward='-Z',axis_up='Y',add_leaf_bones=False,bake_anim=bool(rig),
            bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0,bake_anim_step=1)
        # Restore the exact transformed source corner vectors after export;
        # Blender's custom-normal cone quantization can zero a few rotated corners.
        direct=[]
        for n in old_normals:
            value=(rotation@n).normalized();direct.extend((value.x,value.z,-value.y))
        normalize_native_normals(path,direct)
        data.calc_loop_triangles()
        assets.append(dict(name=name,source_part=part['name'],path=str(path.relative_to(out)),
            sha256=hashlib.sha256(path.read_bytes()).hexdigest(),triangles=len(data.loop_triangles),
            skeleton_bones=len(rig.data.bones) if rig else 0,
            animation=animation['action'] if animation else None,
            frames=animation['frames'] if animation else None,texture='textures/T2_Albedo_4k.png'))
        print('FBX_PART',name,len(data.loop_triangles),flush=True)
        bpy.data.scenes.remove(scene);bpy.context.window.scene=stage
        for o in selected:bpy.data.objects.remove(o,do_unlink=True)

# Restore a clean closed source and remove the audit reference only in the final copy.
for row in record['animations']:
    if row['direction']=='Closing':
        arm=stage.objects[row['rig']];arm.animation_data.action=bpy.data.actions[row['action']]
        arm.animation_data.action_slot=arm.animation_data.action.slots[0]
stage.frame_set(51);stage.view_layers[0].update()
for other in list(bpy.data.scenes):
    if other!=stage:bpy.data.scenes.remove(other)
for c in list(stage.collection.children):
    if c.name.startswith('T2 | bake coordinate'):bpy.data.collections.remove(c)
bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
for image in bpy.data.images:
    if image.name.startswith('T2 atlas |') and image.packed_file:
        image.filepath='//textures/T2_'+image.name.split(' | ')[1]+'_4k.png'
stage.name='T2 | GAME ASSET SOURCE | offline prepared'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'T2_Game_Source_READY.blend'))
manifest=dict(scope='Staged offline asset export, not installed or game accepted',
    assets=assets,source_blend='T2_Game_Source_READY.blend',source_coordinates='metres, front -Y, left +X, up +Z',
    fbx_raw_point_formula=['-source_x*10','(source_z-axle_origin_z)*10','source_y*10'],
    wheel_fbx_raw_point_formula=['-local_x*10','local_z*10','local_y*10'],
    axle_origin_z_m=height,model_scale_hint=.1,model_scale_requires_integration_verification=True,
    native_mesh_limit=65000,albedo_quality_options=[4096,2048],game_testing=False)
manifest['fbx_uv_v']='1-source_v; compensates actual B42 static/skinned 1-V conversion'
(out/'exports.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('EXPORT_COMPLETE',len(assets),flush=True)
