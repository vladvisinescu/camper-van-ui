"""Independently rasterize repacked UV triangle interiors to detect island overlap.
Background Blender T2_Atlased.blend --python THIS -- OUTPUT_JSON
"""
from pathlib import Path
import json,sys
import bpy
import numpy as np

out=Path(sys.argv[sys.argv.index('--')+1]).resolve()
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH' and 'T2UVIsland' in o.data.attributes)
mesh=obj.data;uv=mesh.uv_layers['GameUV'].data;islands=mesh.attributes['T2UVIsland'].data
size=4096;coverage=np.full((size,size),-1,dtype=np.int32);triangles=0;degenerate=0;collisions=[]
mesh.calc_loop_triangles()
for tri in mesh.loop_triangles:
    t=np.array([uv[li].uv[:] for li in tri.loops],dtype=np.float64)*size
    assert np.isfinite(t).all() and t.min()>=-.01 and t.max()<=size+.01
    lo=np.maximum(np.ceil(t.min(axis=0)-.5).astype(int),0)
    hi=np.minimum(np.floor(t.max(axis=0)-.5).astype(int),size-1)
    if np.any(hi<lo):continue
    a,b,c=t;den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if abs(den)<1e-10:degenerate+=1;continue
    xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5)
    u=((b[1]-c[1])*(xx-c[0])+(c[0]-b[0])*(yy-c[1]))/den
    v=((c[1]-a[1])*(xx-c[0])+(a[0]-c[0])*(yy-c[1]))/den;w=1-u-v
    inside=(u>1e-5)&(v>1e-5)&(w>1e-5)
    label=islands[tri.polygon_index].value
    block=coverage[lo[1]:hi[1]+1,lo[0]:hi[0]+1]
    overlap=inside&(block>=0)&(block!=label)
    if overlap.any():collisions.append(dict(face=tri.polygon_index,island=label,overlapping_pixels=int(overlap.sum())))
    block[inside]=label;triangles+=1
assert not collisions,collisions[:10]
report=dict(scope='Independent UV triangle-interior raster, not a game render',resolution=size,
            triangles_sampled=triangles,degenerate_uv_triangles=degenerate,
            occupied_pixels=int((coverage>=0).sum()),inter_island_overlap_pixels=0,finite_in_bounds=True)
out.write_text(json.dumps(report,indent=2)+'\n');print('UV_LAYOUT_PASS',json.dumps(report),flush=True)
