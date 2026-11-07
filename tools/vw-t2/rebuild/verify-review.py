"""Independent saved-scene geometry/contact QA. No game or native loader access."""
from pathlib import Path
import bpy
import hashlib
import json
import math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-rebuild-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-rebuild-20261106'
bpy.ops.wm.open_mainfile(filepath=str(OUT/'T2_Rebuilt_Review.blend'))
scene=bpy.context.scene
records=[]
for frame in [1,31,61,121]:
    scene.frame_set(frame);bpy.context.view_layer.update()
    trees={}
    heads={o['fastener_id']:o for o in scene.objects if o.get('fastener_role')=='head'}
    for washer in [o for o in scene.objects if o.get('fastener_role')=='washer']:
        target=bpy.data.objects[washer['mount_target']]
        if target.name not in trees:
            trees[target.name]=BVHTree.FromPolygons([target.matrix_world@v.co for v in target.data.vertices],
                [list(p.vertices) for p in target.data.polygons])
        tree=trees[target.name]
        n=(target.matrix_world.to_3x3()@Vector(washer['mount_normal'])).normalized()
        # Sample all underside triangles across faces, rather than only fitted vertices.
        gaps=[];misses=0
        for poly in washer.data.polygons:
            if not all(i in list(range(8))+list(range(24,32)) for i in poly.vertices):continue
            verts=[washer.matrix_world@washer.data.vertices[i].co for i in poly.vertices]
            for tri in [(verts[0],verts[1],verts[2]),(verts[0],verts[2],verts[3])]:
                for w in [(1/3,1/3,1/3),(.6,.2,.2),(.2,.6,.2),(.2,.2,.6)]:
                    point=sum((v*a for v,a in zip(tri,w)),Vector())
                    hit,normal,index,distance=tree.ray_cast(point+n*.01,-n,.02)
                    if hit is None:misses+=1
                    else:gaps.append((point-hit).dot(n))
        head=heads[washer['fastener_id']]
        axis=(head.matrix_world.to_3x3()@Vector((0,0,1))).normalized()
        angle=math.degrees(math.acos(max(-1,min(1,axis.dot(n)))))
        records.append(dict(frame=frame,washer=washer.name,target=target.name,samples=len(gaps),misses=misses,
                            maximum_gap_m=max(gaps),maximum_penetration_m=-min(gaps),axis_error_degrees=angle))
report=dict(scope='Saved Blender review only; surface samples are not structural/native acceptance',
            frames=[1,31,61,121],fasteners_per_frame=len(records)//4,contact_samples=sum(r['samples'] for r in records),
            max_gap_m=max(r['maximum_gap_m'] for r in records),
            max_penetration_m=max(r['maximum_penetration_m'] for r in records),
            max_axis_error_degrees=max(r['axis_error_degrees'] for r in records),
            missing_hits=sum(r['misses'] for r in records),records=records)
protected=json.loads((OUT/'protected-before.json').read_text())
changed=[p for p,h in protected.items() if hashlib.sha256((ROOT/p).read_bytes()).hexdigest()!=h]
report['protected_files']=len(protected);report['protected_files_changed']=changed
report['panes']=[o.name for o in bpy.data.collections['03 Glazing'].objects]
report['duplicate_legacy_shell_objects']=[o.name for o in scene.objects if o.type=='MESH' and not o.get('newly_authored') and o.name!='Studio floor']
(EVIDENCE/'review-validation.json').write_text(json.dumps(report,indent=2))
print(json.dumps({k:v for k,v in report.items() if k!='records'},indent=2),flush=True)
assert report['max_gap_m']<=.00025,('Fastener gap',report['max_gap_m'])
assert report['max_penetration_m']<=.00025,('Fastener penetration',report['max_penetration_m'])
assert report['max_axis_error_degrees']<=2
assert report['fasteners_per_frame']==len(json.loads((OUT/'build-report.json').read_text())['fastener_contacts'])
assert not report['missing_hits'] and not changed and not report['duplicate_legacy_shell_objects']
assert len(report['panes'])==8
scene.frame_set(1)
print('SAVED_REVIEW_CHECKS_PASSED',flush=True)
