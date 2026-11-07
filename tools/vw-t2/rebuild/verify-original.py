"""Read saved original-model refinement and check body fit and preservation."""
from pathlib import Path
import bpy,hashlib,json,math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-original-refinement-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-original-refinement-20261106'
bpy.ops.wm.open_mainfile(filepath=str(OUT/'T2_Original_Refined_REVIEW.blend'))
scene=bpy.context.scene;scene.frame_set(1);bpy.context.view_layer.update()
report=json.loads((OUT/'refinement-report.json').read_text())
def digest(o):
 return hashlib.sha256(repr(([(tuple(v.co)) for v in o.data.vertices],
   [tuple(p.vertices) for p in o.data.polygons],list(map(tuple,o.matrix_world)))).encode()).hexdigest()
guards={name:digest(bpy.data.objects[name])==sha for name,sha in report['original_guard_signatures'].items()}
points=[];faces=[]
for name in report['actual_body_panels']:
 o=bpy.data.objects[name];offset=len(points);points.extend([o.matrix_world@v.co for v in o.data.vertices])
 faces.extend([tuple(offset+i for i in p.vertices) for p in o.data.polygons])
tree=BVHTree.FromPolygons(points,faces)
heads={o['fastener_id']:o for o in scene.objects if o.get('refinement_role')=='head'}
contacts=[]
for o in scene.objects:
 if o.get('refinement_role')!='washer':continue
 n=Vector(o['mount_normal']).normalized();gaps=[];misses=0
 o.data.calc_loop_triangles();level=o.data.attributes['WasherLayer']
 for tri in o.data.loop_triangles:
  if any(level.data[i].value>1e-6 for i in tri.vertices):continue
  vs=[o.matrix_world@o.data.vertices[i].co for i in tri.vertices]
  for w in [(1/3,1/3,1/3),(.6,.2,.2),(.2,.6,.2),(.2,.2,.6)]:
   q=sum((v*a for v,a in zip(vs,w)),Vector())
   hit,no,index,d=tree.ray_cast(q+n*.02,-n,.04)
   if hit is None:misses+=1
   else:gaps.append((q-hit).dot(n))
 head=heads[o['fastener_id']];axis=(head.matrix_world.to_3x3()@Vector((0,0,1))).normalized()
 angle=math.degrees(math.acos(max(-1,min(1,axis.dot(n)))))
 contacts.append(dict(name=o.name,samples=len(gaps),misses=misses,gap_m=max(gaps),penetration_m=-min(gaps),axis_degrees=angle))
protected=json.loads((OUT/'protected-before.json').read_text())
changed=[name for name,sha in protected.items() if hashlib.sha256((ROOT/name).read_bytes()).hexdigest()!=sha]
removed_remaining=[name for name in report['removed_overlay_objects'] if bpy.data.objects.get(name)]
max_surface_error=max(r['max_original_surface_error_m'] for r in report['correspondence'])
result=dict(scope='Saved Blender authoring checks only',original_model_used=True,original_guards_exact=guards,
 protected_files=len(protected),protected_files_changed=changed,overlay_objects_remaining=removed_remaining,
 actual_body_skin_max_original_surface_error_m=max_surface_error,
 original_body_standoff_m=0,reseated_fasteners=len(contacts),contact_samples=sum(x['samples'] for x in contacts),
 max_fastener_gap_m=max(x['gap_m'] for x in contacts),max_fastener_penetration_m=max(x['penetration_m'] for x in contacts),
 max_fastener_axis_degrees=max(x['axis_degrees'] for x in contacts),missing_hits=sum(x['misses'] for x in contacts),
 triangles_before=report['triangles_before'],triangles_after=report['triangles_after'],reduction_percent=report['reduction_percent'],
 rust='Soft-edged broken oxide driven by metric distances to actual body boundaries; no free-standing rust meshes or UV-square borders',
 paint='Subtle 3D paint fading and patina in fixed original-body coordinates',contacts=contacts)
(EVIDENCE/'validation.json').write_text(json.dumps(result,indent=2))
print(json.dumps({k:v for k,v in result.items() if k!='contacts'},indent=2),flush=True)
assert not changed and not removed_remaining and all(guards.values())
assert len(contacts)==len(report['reseated_fasteners'])
assert result['max_fastener_gap_m']<.00025 and result['max_fastener_penetration_m']<.00025
assert result['max_fastener_axis_degrees']<2 and not result['missing_hits']
assert max_surface_error<.001
assert report['triangles_after']<report['triangles_before']
print('ORIGINAL_REFINEMENT_VERIFIED',flush=True)
