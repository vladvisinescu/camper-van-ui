"""Inspect retained window-frame construction without touching any scene files."""
from pathlib import Path
import bpy,json
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[3]
path=ROOT/'.local/vw-t2-source/survival-review-v13/T2_Exterior_APPROVED_20261028.blend'
with bpy.data.libraries.load(str(path),link=False) as (src,dst):
    names=[n for n in src.objects if n.startswith('Window ') and ('perimeter' in n or 'horizontal bar' in n)]
    dst.objects=[n for n in names if 'perimeter' in n]
print('TEMPLATE_NAMES',json.dumps(names),flush=True)
for o in dst.objects:
    pts=[o.matrix_world@v.co for v in o.data.vertices]
    print('TEMPLATE',o.name,len(pts),'properties',dict(o.items()),flush=True)
    if len(pts)%12==0:
        path=[sum(pts[i:i+12],Vector())/12 for i in range(0,len(pts),12)]
        radius=sum((p-path[0]).length for p in pts[:12])/12
        print('PATH',len(path),'radius',radius,'points',[list(v) for v in path[:4]],flush=True)
