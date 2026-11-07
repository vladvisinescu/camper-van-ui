"""Independent saved-scene comparison for the narrow bars/vents revision."""
from pathlib import Path
import bpy,bmesh,json,hashlib
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-window-bars-vents-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-window-bars-vents-20261106'
bpy.ops.wm.open_mainfile(filepath=str(OUT/'T2_Window_Bars_Vents_REVIEW.blend'))
report=json.loads((OUT/'window-bars-vents-report.json').read_text())
body_name='TheoClarke | T2 original body and wheels | preserved'
names=[f['object'] for f in report['frames']]+[body_name]
current={name:bpy.data.objects[name] for name in names}
with bpy.data.libraries.load(report['input'],link=False) as (src,dst):dst.objects=list(names)
previous=dict(zip(names,dst.objects))
checks=[]
for row in report['frames']:
 now=current[row['object']];old=previous[row['object']]
 assert len(now.data.vertices)==len(old.data.vertices)
 assert [tuple(p.vertices) for p in now.data.polygons]==[tuple(p.vertices) for p in old.data.polygons]
 maximum=max((now.data.vertices[i].co-Vector(p)).length for i,p in zip(row['inner_core_indices'],row['inner_core_positions']))
 inverted=0
 for poly in now.data.polygons:
  ids=list(poly.vertices)
  if len(ids)!=3:continue
  a,b,c=[old.data.vertices[i].co for i in ids];n0=(b-a).cross(c-a)
  a,b,c=[now.data.vertices[i].co for i in ids];n1=(b-a).cross(c-a)
  if n0.length>1e-12 and (n1.length<1e-12 or n0.dot(n1)<0):inverted+=1
 bm=bmesh.new();bm.from_mesh(now.data);nonmanifold=sum(not e.is_manifold for e in bm.edges);bm.free()
 assert maximum==0 and not inverted and not nonmanifold
 checks.append(dict(object=now.name,visible_inner_core_vertices_unchanged=len(row['inner_core_indices']),
   maximum_inner_core_displacement_m=maximum,inverted_triangles=inverted,nonmanifold_edges=nonmanifold,
   topology_unchanged=True))
now=current[body_name];old=previous[body_name]
assert [tuple(v.co) for v in now.data.vertices]==[tuple(v.co) for v in old.data.vertices]
assert [tuple(p.vertices) for p in now.data.polygons]==[tuple(p.vertices) for p in old.data.polygons]
selected={p['index'] for p in report['vent_faces']}
changed={a.index for a,b in zip(now.data.polygons,old.data.polygons) if a.material_index!=b.material_index}
assert selected==changed
protected=json.loads((OUT/'protected-before.json').read_text())
changed_files=[name for name,sha in protected.items() if hashlib.sha256((ROOT/name).read_bytes()).hexdigest()!=sha]
assert not changed_files
result=dict(scope='Offline Blender source checks only',frames=checks,frame_count=len(checks),
 visible_inner_core_vertices_unchanged=sum(c['visible_inner_core_vertices_unchanged'] for c in checks),
 vent_faces_per_side=report['vent_faces_per_side'],only_vent_material_indices_changed=True,
 body_geometry_unchanged=True,frame_topology_unchanged=True,extra_frame_triangles=0,
 protected_files=len(protected),protected_files_changed=changed_files)
(EVIDENCE/'validation.json').write_text(json.dumps(result,indent=2))
for o in dst.objects:bpy.data.objects.remove(o,do_unlink=True)
print('WINDOW_BARS_VENTS_VERIFIED',json.dumps(result),flush=True)
