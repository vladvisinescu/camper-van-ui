"""Reproject existing low-frequency contact AO after a geometry-preserving UV pack.

Usage: python remap-contact-ao.py OLD_CORNERS NEW_CORNERS OLD_AO OLD_READY NEW_READY OUTPUT
Fresh color/PBR/material-ID bakes remain separate. This transports scalar shading
only, and rejects changed topology, positions, normals or corner correspondence.
"""
from pathlib import Path
import hashlib,json,sys
import numpy as np
from PIL import Image

old_path,new_path,old_ao,old_ready,new_ready,out=map(Path,sys.argv[1:])
old=np.load(old_path);new=np.load(new_path)
assert json.loads(str(old['geometry']))==json.loads(str(new['geometry'])),'Geometry changed: AO must be rebaked'
assert np.array_equal(old['triangles'],new['triangles']),'Triangle corner correspondence changed'
assert old['uv'].shape==new['uv'].shape
size=4096
with Image.open(old_ao) as im:
    assert im.size==(size,size)
    source=np.array(im.convert('RGB'),dtype=np.float32)[...,0]/255
def pixel_uv(data):
    uv=data['uv'].astype(np.float64).copy();uv[:,0]=104/4096+uv[:,0]*(4096-104)/4096
    uv[:,1]=1-uv[:,1]
    return uv*size
old_uv,new_uv=pixel_uv(old),pixel_uv(new)
result=np.ones((size,size),dtype=np.float32);covered=np.zeros((size,size),dtype=bool)
def sample(xy):
    x=np.clip(xy[...,0]-.5,0,size-1);y=np.clip(xy[...,1]-.5,0,size-1)
    x0=x.astype(int);y0=y.astype(int);x1=np.minimum(x0+1,size-1);y1=np.minimum(y0+1,size-1)
    tx=x-x0;ty=y-y0
    return ((1-tx)*(1-ty)*source[y0,x0]+tx*(1-ty)*source[y0,x1]+
            (1-tx)*ty*source[y1,x0]+tx*ty*source[y1,x1])
for indices in new['triangles']:
    t=new_uv[indices];o=old_uv[indices]
    lo=np.maximum(np.ceil(t.min(axis=0)-.5).astype(int),0);hi=np.minimum(np.floor(t.max(axis=0)-.5).astype(int),size-1)
    if np.any(hi<lo):continue
    a,b,c=t;den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if abs(den)<1e-10:continue
    xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5)
    u=((b[1]-c[1])*(xx-c[0])+(c[0]-b[0])*(yy-c[1]))/den
    v=((c[1]-a[1])*(xx-c[0])+(a[0]-c[0])*(yy-c[1]))/den;w=1-u-v
    inside=(u>=-1e-6)&(v>=-1e-6)&(w>=-1e-6)
    coords=u[...,None]*o[0]+v[...,None]*o[1]+w[...,None]*o[2]
    block=result[lo[1]:hi[1]+1,lo[0]:hi[0]+1];mask=covered[lo[1]:hi[1]+1,lo[0]:hi[0]+1]
    values=sample(coords);block[inside]=values[inside];mask[inside]=True
surface_pixels=int(covered.sum())
# Fill only empty padding texels; valid surface samples remain untouched.
for _ in range(4):
    total=np.zeros_like(result);count=np.zeros_like(result)
    for dy,dx in [(-1,0),(1,0),(0,-1),(0,1)]:
        values=np.roll(result,(dy,dx),(0,1));valid=np.roll(covered,(dy,dx),(0,1))
        if dy<0:valid[-1]=False
        if dy>0:valid[0]=False
        if dx<0:valid[:,-1]=False
        if dx>0:valid[:,0]=False
        total+=values*valid;count+=valid
    fill=(~covered)&(count>0);result[fill]=total[fill]/count[fill];covered[fill]=True
out.mkdir(parents=True,exist_ok=False)
Image.fromarray(np.rint(np.clip(result,0,1)*255).astype(np.uint8)).convert('RGBA').save(out/'T2_ContactAO_4k.png')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
report=dict(scope='Exact-corner transport of verified contact AO; not a new ray trace',
    source_ready_sha256=sha(new_ready),original_ready_sha256=sha(old_ready),original_ao_sha256=sha(old_ao),
    geometry_and_normals_identical=True,triangle_correspondence_exact=True,size=size,
    sampled_surface_pixels=surface_pixels,padding_pixels=4,distance_m=.12,lighting_baked=False)
(out/'ao-bake.json').write_text(json.dumps(report,indent=2)+'\n');print('CONTACT_AO_REMAP_PASS',surface_pixels,flush=True)
