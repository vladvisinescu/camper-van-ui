"""Read-only KI5 FBX import audit in a fresh background Blender scene."""
from pathlib import Path
import bpy,json,hashlib,re,math
from mathutils import Vector
assert bpy.app.background
root=Path(__file__).resolve().parents[3]
out=root/'.local/t2-material-review-20261106';out.mkdir(parents=True,exist_ok=True)
source=Path('/Users/visinescu/Library/Application Support/Steam/steamapps/workshop/content/108600/3346905070/mods/77firebird')
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
paths=[source/'media/models_X/vehicles'/n for n in ['Vehicles_77firebird_Body.fbx','Vehicles_77firebird_Wheels.fbx']]
before={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
for path in paths:
 if path.read_bytes().startswith(b'Kaydara FBX Binary'):bpy.ops.import_scene.fbx(filepath=str(path),use_anim=False)
 else:
  # The installed wheel is a single ASCII FBX mesh. Preserve its indexed UVs
  # and authored corner normals; Blender's FBX addon supports binary only.
  text=path.read_text()
  def array(name):
   m=re.search(r'\b'+name+r':\s*\*\d+\s*\{\s*a:\s*([^}]+)',text)
   assert m,name
   return [float(v) for v in m.group(1).split(',') if v.strip()]
  verts=array('Vertices');indices=list(map(int,array('PolygonVertexIndex')))
  uv=array('UV');uv_ids=list(map(int,array('UVIndex')));ns=array('Normals')
  faces=[];current=[]
  for i in indices:
   current.append(i if i>=0 else -i-1)
   if i<0:faces.append(current);current=[]
  assert not current and len(ns)==len(indices)*3
  # FBX declares Y-up and 0.1 centimetre units. Match the binary importer.
  vertices=[(verts[i]*.001,-verts[i+2]*.001,verts[i+1]*.001) for i in range(0,len(verts),3)]
  name=re.search(r'Model:\s*\d+,\s*"Model::([^"]+)"',text).group(1)
  mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.update()
  layer=mesh.uv_layers.new(name='UVMap')
  for li,j in enumerate(uv_ids):layer.data[li].uv=(uv[j*2],uv[j*2+1])
  for p in mesh.polygons:p.use_smooth=True
  mesh.normals_split_custom_set([(ns[i],-ns[i+2],ns[i+1]) for i in range(0,len(ns),3)])
  obj=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(obj)
rows=[]
for o in bpy.context.scene.objects:
 if o.type!='MESH':continue
 points=[o.matrix_world@Vector(p) for p in o.bound_box];o.data.calc_loop_triangles()
 rows.append(dict(name=o.name,vertices=len(o.data.vertices),triangles=len(o.data.loop_triangles),
  parent=o.parent.name if o.parent else None,bounds=[[min(p[i] for p in points) for i in range(3)],[max(p[i] for p in points) for i in range(3)]],
  matrix=[list(r) for r in o.matrix_world],uvs=list(o.data.uv_layers.keys()),materials=[m.name if m else None for m in o.data.materials]))
(out/'ki5-import-inspection.json').write_text(json.dumps(dict(source=str(source),files=before,objects=rows),indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(out/'KI5_Pontiac_Imported_Inspection.blend'))
assert all(hashlib.sha256(Path(p).read_bytes()).hexdigest()==h for p,h in before.items())
print('KI5_REFERENCE_IMPORTED',len(rows),sum(r['triangles'] for r in rows),flush=True)
