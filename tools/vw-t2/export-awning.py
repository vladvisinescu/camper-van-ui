"""Background Blender only: derive a <=60-bone awning without changing motion.

Open the handoff READY file, then --python THIS -- FRESH_OUTPUT.
Never saves the input or touches the user's live Blender. Export/normal conventions
follow RVInteriorRepair/tools/vw-t2/export-game-assets.py (dc4b889).
"""
from pathlib import Path
import hashlib
import json
import sys
import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fbx_normals import normalize_native_normals

out = Path(sys.argv[sys.argv.index('--') + 1]).resolve()
out.mkdir(parents=True, exist_ok=False)
source = Path(bpy.data.filepath)
source_hash = hashlib.sha256(source.read_bytes()).hexdigest()
scene = bpy.context.scene
rig = scene.objects['T2Rig_Awning']
mesh = scene.objects['T2_Awning']
actions = [bpy.data.actions['T2Awning' + d] for d in ('Opening', 'Closing')]
reference, motion = {}, {b.name: 0.0 for b in rig.data.bones}
for action in actions:
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    for frame in range(1, 51 if action.name.endswith('Opening') else 52):
        scene.frame_set(frame)
        scene.view_layers[0].update()
        evaluated = mesh.evaluated_get(scene.view_layers[0].depsgraph).to_mesh()
        reference[action.name, frame] = [v.co.copy() for v in evaluated.vertices]
        mesh.evaluated_get(scene.view_layers[0].depsgraph).to_mesh_clear()
        for bone in rig.pose.bones:
            delta = bone.matrix @ bone.bone.matrix_local.inverted()
            motion[bone.name] = max(motion[bone.name], max(
                abs(delta[i][j] - (i == j)) for i in range(4) for j in range(4)))

stationary = [name for name, error in motion.items()
              if name != 'VehicleRoot' and error < 1e-7]
assert len(stationary) >= 3, 'Need stationary bones; never approximate moving bones'
root = mesh.vertex_groups.get('VehicleRoot') or mesh.vertex_groups.new(name='VehicleRoot')
indices = {mesh.vertex_groups[name].index for name in stationary}
for vertex in mesh.data.vertices:
    weight = sum(g.weight for g in vertex.groups if g.group in indices or g.group == root.index)
    if weight:
        root.add([vertex.index], weight, 'REPLACE')
for name in stationary:
    mesh.vertex_groups.remove(mesh.vertex_groups[name])
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name in stationary:
    assert not rig.data.edit_bones[name].children
    rig.data.edit_bones.remove(rig.data.edit_bones[name])
bpy.ops.object.mode_set(mode='OBJECT')
assert len(rig.data.bones) <= 60

maximum = 0.0
for action in actions:
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    for frame in range(1, 51 if action.name.endswith('Opening') else 52):
        scene.frame_set(frame)
        scene.view_layers[0].update()
        evaluated = mesh.evaluated_get(scene.view_layers[0].depsgraph).to_mesh()
        expected = reference[action.name, frame]
        maximum = max(maximum, max((v.co - p).length for v, p in zip(evaluated.vertices, expected)))
        mesh.evaluated_get(scene.view_layers[0].depsgraph).to_mesh_clear()
assert maximum < 1e-6, maximum

rig.animation_data.action = actions[1]
rig.animation_data.action_slot = actions[1].slots[0]
scene.frame_set(51)
scene.view_layers[0].update()
poses = []
for frame in range(1, 52):
    scene.frame_set(frame)
    scene.view_layers[0].update()
    poses.append((frame, {b.name: b.matrix.copy() for b in rig.pose.bones}))

scene.frame_set(51)
bpy.ops.wm.save_as_mainfile(filepath=str(out / 'T2_Native_Source.blend'))
height = 0.3335569202899933
A = Matrix(((-10, 0, 0, 0), (0, -10, 0, 0), (0, 0, 10, -height * 10), (0, 0, 0, 1)))
stage = bpy.data.scenes.new('Native awning export')
stage.render.fps = 30
bpy.context.window.scene = stage
data = mesh.data.copy()
normals = [n.vector.copy() for n in data.corner_normals]
for uv in data.uv_layers['GameUV'].data:
    uv.uv.y = 1 - uv.uv.y
for v in data.vertices:
    v.co = A @ v.co
rotation = A.inverted().transposed().to_3x3()
data.update()
data.normals_split_custom_set([(rotation @ n).normalized() for n in normals])
data.materials.clear()
data.materials.append(bpy.data.materials['T2 atlas | opaque PBR'])
for polygon in data.polygons:
    polygon.material_index = 0
name = 'CVUIT2_Awning_Closing'
obj = bpy.data.objects.new(name, data)
stage.collection.objects.link(obj)
armature = bpy.data.armatures.new('VehicleSkeleton')
arm = bpy.data.objects.new('VehicleSkeleton', armature)
stage.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for bone in rig.data.bones:
    new = armature.edit_bones.new(bone.name)
    new.head, new.tail = A @ bone.head_local, A @ bone.tail_local
    if bone.parent:
        new.parent = armature.edit_bones[bone.parent.name]
bpy.ops.object.mode_set(mode='OBJECT')
for group in mesh.vertex_groups:
    obj.vertex_groups.new(name=group.name)
for v in mesh.data.vertices:
    for g in v.groups:
        obj.vertex_groups[g.group].add([v.index], g.weight, 'REPLACE')
obj.modifiers.new('Native awning skin', 'ARMATURE').object = arm
obj.parent = arm
for frame, matrices in poses:
    for bone in rig.data.bones:
        if bone.name == 'VehicleRoot':
            continue
        delta = A @ matrices[bone.name] @ bone.matrix_local.inverted() @ A.inverted()
        pose = arm.pose.bones[bone.name]
        basis = pose.bone.matrix_local.inverted() @ delta @ pose.bone.matrix_local
        pose.location, pose.rotation_quaternion, pose.scale = basis.decompose()
        pose.rotation_mode = 'QUATERNION'
        for field in ('location', 'rotation_quaternion', 'scale'):
            pose.keyframe_insert(data_path=field, frame=frame)
stage.frame_start, stage.frame_end = 1, 51
stage.frame_set(51)
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
fbx = out / (name + '.fbx')
bpy.ops.export_scene.fbx(filepath=str(fbx), use_selection=True,
    object_types={'MESH', 'ARMATURE'}, global_scale=.01, apply_unit_scale=False,
    apply_scale_options='FBX_SCALE_NONE', bake_space_transform=True,
    axis_forward='-Z', axis_up='Y', add_leaf_bones=False, bake_anim=True,
    bake_anim_use_all_actions=False, bake_anim_use_nla_strips=False,
    bake_anim_simplify_factor=0, bake_anim_step=1)
direct = []
for normal in normals:
    n = (rotation @ normal).normalized()
    direct.extend((n.x, n.z, -n.y))
normalize_native_normals(fbx, direct)
assert hashlib.sha256(source.read_bytes()).hexdigest() == source_hash
report = dict(source_sha256=source_hash, original_bones=len(motion),
    native_bones=len(rig.data.bones), merged_stationary_bones=stationary,
    sampled_frames=len(reference), maximum_deformation_change_m=maximum,
    fbx_sha256=hashlib.sha256(fbx.read_bytes()).hexdigest(), game_testing=False)
(out / 'awning-reduction.json').write_text(json.dumps(report, indent=2) + '\n')
print('T2_AWNING_NATIVE_PASS', json.dumps(report))
