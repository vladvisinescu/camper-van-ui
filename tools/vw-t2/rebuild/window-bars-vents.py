"""Thicker window perimeters and subtle bilateral rear-vent contrast.

Derived Blender review only. Retains the existing horizontal bar vertices and
does not touch native assets, the game, or the user's live Blender scene.
"""
from pathlib import Path
import bpy,bmesh,json,hashlib,math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-window-bars-vents-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-window-bars-vents-20261106'
OUT.mkdir(parents=True,exist_ok=True);EVIDENCE.mkdir(parents=True,exist_ok=True)
assert bpy.app.background
scene=bpy.context.scene;scene.frame_set(1);bpy.context.view_layer.update()
source_path=Path(bpy.data.filepath)
assert source_path.name=='T2_Original_Refined_REVIEW.blend'
old_path=ROOT/'.local/vw-t2-source/survival-review-v13/T2_Exterior_APPROVED_20261028.blend'
original_path=ROOT/'.local/t2-petrol-beige-20261103/T2_Reviewed_Source.blend'
protected={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()
 for p in [source_path,old_path,original_path,*(ROOT/'packages/VolkswagenT2').rglob('*')] if p.is_file()}
(OUT/'protected-before.json').write_text(json.dumps(protected,indent=2))

def geometry_signature(o):
 return hashlib.sha256(repr(([(tuple(v.co)) for v in o.data.vertices],
  [tuple(p.vertices) for p in o.data.polygons],list(map(tuple,o.matrix_world)))).encode()).hexdigest()
baseline={o.name:geometry_signature(o) for o in scene.objects if o.type=='MESH'}

with bpy.data.libraries.load(str(old_path),link=False) as (src,dst):
 dst.objects=[n for n in src.objects if n.startswith('Window ') and 'perimeter' in n]
templates={}
for o in dst.objects:
 rid=int(o.name.split()[1]);K=int(o.get('ring_sides',12))
 pts=[o.matrix_world@v.co for v in o.data.vertices]
 assert len(pts)%K==0
 path=[sum(pts[i:i+K],Vector())/K for i in range(0,len(pts),K)]
 radius=sum((p-path[0]).length for p in pts[:K])/K
 templates[rid]=(path,radius)
 bpy.data.objects.remove(o,do_unlink=True)
assert len(templates)==8

def closest_path(p,path):
 best=None;distance=float('inf')
 for a,b in zip(path,path[1:]+path[:1]):
  d=b-a
  t=max(0,min(1,(p-a).dot(d)/d.length_squared)) if d.length_squared else 0
  q=a+d*t;ds=(p-q).length_squared
  if ds<distance:distance=ds;best=q
 return best,math.sqrt(distance)

frame_records=[];changed=set();SCALE=1.48
for rid,(path,radius) in templates.items():
 obj=bpy.data.objects[f'Window {rid} | continuous fitted guard']
 original=[v.co.copy() for v in obj.data.vertices]
 mw=obj.matrix_world.copy();inv=mw.inverted();new_radius=radius*SCALE
 # Vertices well inside the horizontal bars cannot belong to the perimeter.
 # Their exact positions are retained and independently checked after mutation.
 core=[];moved=[]
 for i,vertex in enumerate(obj.data.vertices):
  p=mw@vertex.co;q,d=closest_path(p,path)
  if d>new_radius+.003:core.append(i)
  if .000001<d<radius+.0005:
   vertex.co=inv@(q+(p-q)*SCALE);moved.append(i)
 obj.data.update()
 # Boolean intersections have tiny triangles at the welded joints. Revert any
 # local displacement that would invert a triangle, retaining safe joint volume.
 reverted=set()
 for iteration in range(12):
  bad=set()
  for poly in obj.data.polygons:
   ids=list(poly.vertices)
   if len(ids)!=3:continue
   a,b,c=[original[i] for i in ids];n0=(b-a).cross(c-a)
   a,b,c=[obj.data.vertices[i].co for i in ids];n1=(b-a).cross(c-a)
   if n0.length>1e-12 and (n1.length<1e-12 or n0.dot(n1)<0):bad.update(ids)
  bad-=reverted
  if not bad:break
  for i in bad:obj.data.vertices[i].co=original[i]
  reverted.update(bad);obj.data.update()
 assert all((obj.data.vertices[i].co-original[i]).length==0 for i in core)
 bm=bmesh.new();bm.from_mesh(obj.data)
 nonmanifold=sum(not e.is_manifold for e in bm.edges);bm.free()
 assert nonmanifold==0,(obj.name,nonmanifold)
 obj['outer_frame_diameter_m']=2*new_radius;obj['inner_horizontal_bars']='Original visible core vertices unchanged'
 changed.add(obj.name)
 core_hash=hashlib.sha256(repr([(i,tuple(original[i])) for i in core]).encode()).hexdigest()
 frame_records.append(dict(object=obj.name,source_diameter_m=2*radius,target_diameter_m=2*new_radius,
  perimeter_vertices_moved=len(set(moved)-reverted),preserved_inner_core_vertices=len(core),
  preserved_inner_core_sha256=core_hash,safe_weld_vertices_retained=len(reverted),nonmanifold_edges=nonmanifold,
  vertex_count_before=len(original),vertex_count_after=len(obj.data.vertices),
  inner_core_indices=core,inner_core_positions=[list(original[i]) for i in core]))
 frame_records[-1]['perimeter_path_m']=[list(p) for p in path]

# Keep perimeter mounting heads at the outer surface of the larger tube.
bolt_records=[]
for obj in scene.objects:
 if obj.type!='MESH' or not (obj.name.startswith('Window guard | frame bolt') or
    (obj.name.startswith('Window ') and 'bracket bolt' in obj.name)):continue
 p=sum((obj.matrix_world@Vector(c) for c in obj.bound_box),Vector())/8
 choices=[]
 for rid,(path,r) in templates.items():
  q,d=closest_path(p,path);choices.append((d,rid,q,r))
 d,rid,q,r=min(choices,key=lambda v:v[0])
 if d>.045 or d<1e-8:continue
 delta=(p-q).normalized()*(r*(SCALE-1))
 matrix=obj.matrix_world.copy();matrix.translation+=delta;obj.matrix_world=matrix
 changed.add(obj.name);bolt_records.append(dict(object=obj.name,frame_region=rid,translation_m=list(delta)))

# The vents are native geometry inside the retained body mesh. Identify their
# exact original UV-region ownership, never a broad box that includes windows.
inventory=json.loads((ROOT/'.local/vw-t2-source/game-source-inspection.json').read_text())
vent_regions=set()
for r in inventory['uv_regions']:
 lo,hi=r['bounds']
 if lo[1]>1.65 and hi[1]<1.915 and lo[2]>1.29 and hi[2]<1.712 and min(abs(lo[0]),abs(hi[0]))>.70:
  vent_regions.add(r['id'])
regions={p:r['id'] for r in inventory['uv_regions'] for p in r['faces']}
source_name='TheoClarke | T2 original body and wheels | preserved'
with bpy.data.libraries.load(str(original_path),link=False) as (src,dst):dst.objects=[source_name]
reference=dst.objects[0]
def face_key(mesh,poly):return tuple(sorted(tuple(round(c,8) for c in mesh.vertices[i].co) for i in poly.vertices))
lookup={face_key(reference.data,p):regions[p.index] for p in reference.data.polygons}
body=bpy.data.objects[source_name]
assert body!=reference
grey=bpy.data.materials.new('Refinement | rear vents muted warm grey');grey.use_nodes=True
grey.diffuse_color=(.21,.215,.195,1)
bsdf=next(n for n in grey.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
bsdf.inputs['Base Color'].default_value=(.21,.215,.195,1)
bsdf.inputs['Roughness'].default_value=.62;bsdf.inputs['Metallic'].default_value=.06
slot=len(body.data.materials);body.data.materials.append(grey)
vent_faces=[];counts={'left':0,'right':0};untouched=[]
for p in body.data.polygons:
 rid=lookup[face_key(body.data,p)]
 if rid in vent_regions:
  p.material_index=slot;side='left' if (body.matrix_world@p.center).x>0 else 'right';counts[side]+=1
  vent_faces.append(dict(index=p.index,original_region=rid,side=side))
 else:untouched.append((p.index,p.material_index))
bpy.data.objects.remove(reference,do_unlink=True)
assert counts['left']>0 and counts['left']==counts['right'],counts
assert geometry_signature(body)==baseline[body.name]

for name,digest in baseline.items():
 if name not in changed:assert geometry_signature(bpy.data.objects[name])==digest,name
bpy.context.view_layer.update()
report=dict(scope='Blender-only review; no game, native export or deployment',input=str(source_path),
 outer_frame_scale=SCALE,frames=frame_records,frame_bolts=bolt_records,
 vent_faces=vent_faces,vent_faces_per_side=counts,vent_material=grey.name,
 vent_linear_rgb=[.21,.215,.195],body_geometry_unchanged=True,
 nonvent_material_indices_sha256=hashlib.sha256(repr(untouched).encode()).hexdigest(),
 unchanged_mesh_objects=len(baseline)-len(changed),protected_files=len(protected))
(OUT/'window-bars-vents-report.json').write_text(json.dumps(report,indent=2))
(EVIDENCE/'summary.json').write_text(json.dumps({k:v for k,v in report.items() if k not in {'vent_faces','frames'}},indent=2))
scene['latest_refinement']='Window outer perimeters 48% thicker; original inner horizontal cores preserved. Bilateral rear vents muted warm grey.'
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'T2_Window_Bars_Vents_REVIEW.blend'))
assert all(hashlib.sha256((ROOT/n).read_bytes()).hexdigest()==h for n,h in protected.items())
print('WINDOW_BARS_VENTS_SAVED',counts,'frames',len(frame_records),flush=True)
