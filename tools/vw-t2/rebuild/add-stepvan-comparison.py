"""Append the vanilla postal Step Van to a private review in background Blender.

The live MCP safe-mode variant receives the parsed mesh arrays as JSON instead
of reading files. This script keeps the equivalent offline import reproducible.
"""
from pathlib import Path
import bpy, re, math, json, hashlib
from mathutils import Vector

ROOT = Path('/Users/visinescu/Zomboid/mods/CamperVanUI')
MEDIA = Path('/Users/visinescu/Library/Application Support/Steam/steamapps/common/ProjectZomboid/Project Zomboid.app/Contents/Java/media')
OUT = ROOT / '.local/t2-material-review-20261106'
scene = bpy.context.scene
assert scene.name.startswith('03 |')
assert not bpy.data.collections.get('Reference | vanilla Step Van')
collection = bpy.data.collections.new('Reference | vanilla Step Van')
scene.collection.children.link(collection)
sources = [MEDIA / p for p in ['models_X/vehicles/Vehicle_StepVan.fbx', 'models/Vehicles_Wheel.txt', 'textures/Vehicles/vehicle_stepvanmailshell.png', 'textures/Vehicles/vehicle_wheel.png']]
hashes = {str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in sources}

def material(name, path):
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Roughness'].default_value = .65
    shader.inputs['Metallic'].default_value = .08
    image = bpy.data.images.load(str(path), check_existing=True)
    image.colorspace_settings.name = 'sRGB'; image.pack()
    tex = nodes.new('ShaderNodeTexImage'); tex.image = image
    links.new(tex.outputs['Color'], shader.inputs['Base Color'])
    return mat

text = sources[0].read_text()
def array(label, source=text):
    match = re.search(r'\b' + label + r':\s*\*\d+\s*\{\s*a:\s*([^}]+)', source)
    assert match, label
    return [float(v) for v in match[1].split(',') if v.strip()]

raw = array('Vertices'); indices = list(map(int, array('PolygonVertexIndex')))
faces, face = [], []
for i in indices:
    face.append(i if i >= 0 else -i - 1)
    if i < 0: faces.append(face); face = []
assert not face
# The FBX mesh is authored Z-up with a -90 X pre-rotation for its Y-up
# container. Return to Z-up and apply the installed model/vehicle scales.
scale = .008 * 1.82
verts = [(-raw[i] * scale, -raw[i+1] * scale, raw[i+2] * scale) for i in range(0, len(raw), 3)]
mesh = bpy.data.meshes.new('Step Van | original body mesh')
mesh.from_pydata(verts, [], faces); mesh.update()
uv = array('UV'); ids = list(map(int, array('UVIndex')))
layer = mesh.uv_layers.new(name='GameUV')
for li, i in enumerate(ids): layer.data[li].uv = (uv[2*i], uv[2*i+1])
normals = array('Normals')
for p in mesh.polygons: p.use_smooth = True
mesh.normals_split_custom_set([(-normals[i], -normals[i+1], normals[i+2]) for i in range(0, len(normals), 3)])
body = bpy.data.objects.new('Step Van | vanilla body and original skin', mesh)
collection.objects.link(body)
mesh.materials.append(material('Step Van | original postal livery', sources[2]))
body['source_reference'] = str(sources[0])

lines = sources[1].read_text().splitlines()
start = lines.index('# Vertex Buffer:') + 1
count = int(lines[lines.index('# Vertex Count:') + 1])
parse = lambda s: tuple(float(v) for v in s.split(','))
wverts = [parse(lines[start+3*i]) for i in range(count)]
wnormals = [parse(lines[start+3*i+1]) for i in range(count)]
wuvs = [parse(lines[start+3*i+2]) for i in range(count)]
start = lines.index('# Face Data:') + 1
num = int(lines[lines.index('# Number of Faces:') + 1])
wfaces = [tuple(int(v) for v in lines[start+i].split(',')) for i in range(num)]
wheelmesh = bpy.data.meshes.new('Step Van | original shared vanilla wheel')
wheelmesh.from_pydata([tuple(v*1.82 for v in co) for co in wverts], [], wfaces); wheelmesh.update()
layer = wheelmesh.uv_layers.new(name='GameUV')
for loop in wheelmesh.loops:
    u, v = wuvs[loop.vertex_index]; layer.data[loop.index].uv = (u, 1-v)
for p in wheelmesh.polygons: p.use_smooth = True
wheelmesh.normals_split_custom_set([wnormals[l.vertex_index] for l in wheelmesh.loops])
wheelmesh.materials.append(material('Step Van | original vanilla wheel texture', sources[3]))
objects = [body]
for axle, y in [('front', -.7637*1.82), ('rear', .5604*1.82)]:
    for side, x in [('left', -.3681*1.82), ('right', .3681*1.82)]:
        obj = bpy.data.objects.new('Step Van | '+axle+' '+side+' wheel', wheelmesh)
        collection.objects.link(obj); obj.location = (x, y, -.489*1.82)
        objects.append(obj)
scene.view_layers[0].update()
min_z = min((o.matrix_world @ Vector(co)).z for o in objects for co in o.bound_box)
for obj in objects: obj.location += Vector((7, 0, -min_z))

# Preserve the existing review camera and create a wider comparison view.
data = bpy.data.cameras.new('Three vehicle comparison camera')
camera = bpy.data.objects.new(data.name, data); scene.collection.objects.link(camera)
camera.location = (-3, -16, 10)
camera.rotation_euler = (Vector((2.3, 0, 1)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
data.type = 'ORTHO'; data.ortho_scale = 16
scene.camera = camera
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.region_3d.view_perspective = 'CAMERA'
        area.spaces.active.region_3d.view_camera_zoom = 0
        area.spaces.active.region_3d.view_camera_offset = (0, 0)
        area.spaces.active.overlay.show_overlays = False
        area.spaces.active.shading.type = 'MATERIAL'
for obj in scene.objects: obj.select_set(False)
body.select_set(True); bpy.context.view_layer.objects.active = body
assert all(hashlib.sha256(Path(p).read_bytes()).hexdigest() == h for p, h in hashes.items())
mesh.calc_loop_triangles(); wheelmesh.calc_loop_triangles()
report = dict(sources=hashes, unchanged=True, body_triangles=len(mesh.loop_triangles),
              all_wheels_triangles=4*len(wheelmesh.loop_triangles), scope='Private Blender reference only; no game activity')
(OUT / 'stepvan-reference.json').write_text(json.dumps(report, indent=2))
destination = OUT / 'T2_KI5_StepVan_Comparison_REVIEW.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(destination))
print('STEPVAN_ADDED', report, str(destination))
