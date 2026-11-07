"""Read the retained review in background Blender; write measurements only."""
from pathlib import Path
import bpy
import hashlib
import json
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / '.local/t2-rebuild-20261106'
OUT.mkdir(parents=True, exist_ok=True)
source = ROOT / '.local/t2-petrol-beige-20261103/T2_Reviewed_Source.blend'
protected = list((ROOT / 'packages/VolkswagenT2').rglob('*')) + [
    source,
    ROOT / '.local/vw-t2-source/survival-review-v13/T2_Exterior_APPROVED_20261028.blend',
    ROOT / '.local/t2-uv-repack-20261103/assets/T2_Game_Source_READY.blend',
]
hashes = {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
          for p in protected if p.is_file()}
(OUT / 'protected-before.json').write_text(json.dumps(hashes, indent=2))
bpy.ops.wm.open_mainfile(filepath=str(source))
scene = bpy.context.scene
scene.frame_set(1)
rows = []
for obj in scene.objects:
    if obj.type != 'MESH':
        continue
    points = [obj.matrix_world @ Vector(p) for p in obj.bound_box]
    lo = [min(p[i] for p in points) for i in range(3)]
    hi = [max(p[i] for p in points) for i in range(3)]
    obj.data.calc_loop_triangles()
    rows.append(dict(name=obj.name, lo=lo, hi=hi,
                     center=[(a+b)/2 for a,b in zip(lo, hi)],
                     size=[b-a for a,b in zip(lo,hi)],
                     vertices=len(obj.data.vertices), triangles=len(obj.data.loop_triangles),
                     materials=[m.name if m else None for m in obj.data.materials],
                     parent=obj.parent.name if obj.parent else None,
                     properties={k: str(v) for k,v in obj.items()},
                     modifiers=[m.type for m in obj.modifiers]))
materials = []
for mat in bpy.data.materials:
    bsdf = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None) if mat.use_nodes else None
    materials.append(dict(name=mat.name, users=mat.users,
                          color=list(bsdf.inputs['Base Color'].default_value) if bsdf else list(mat.diffuse_color)))
report = dict(source=str(source), frame=scene.frame_current, meshes=rows,
              materials=materials, total_triangles=sum(r['triangles'] for r in rows))
(OUT / 'reference-measurements.json').write_text(json.dumps(report, indent=2))
print('MEASUREMENTS', len(rows), 'objects', report['total_triangles'], 'triangles', flush=True)
for r in rows:
    if r['triangles'] > 10000 or any(k in r['name'] for k in ('fitted plate', 'Body', 'Window', 'Rack |', 'Electrical', 'Awning')):
        print(r['name'], 'center', [round(v,3) for v in r['center']], 'size', [round(v,3) for v in r['size']], 'tris',r['triangles'], flush=True)
