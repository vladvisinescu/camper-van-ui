"""Check actual runtime atlas hardware colors independently of the treatment math.
Usage: python check-metal-materials.py SOURCE_DIRECTORY RUNTIME_PNG OUTPUT_JSON
Reads authoring UV ownership and the delivered native-origin PNG. No writes to assets.
"""
from pathlib import Path
import gzip,json,sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
source,runtime,output=map(Path,sys.argv[1:])
rows=json.load(gzip.open(source/'uv-ownership.json.gz','rt'))
with Image.open(runtime) as image:
    pixels=np.asarray(image.convert('RGBA'))[::-1].copy()
height,width=pixels.shape[:2]
checks={
    'Front bumper guard | continuous welded frame':'dark',
    'Rear engine guard | continuous welded frame':'dark',
    'Rack | continuous welded skeleton':'dark',
    'Awning | fixed cassette':'silver',
    'Wrap plating | zinc hex fastener*':'zinc',
    'Side plating | visible fastener*':'zinc',
}
for owner in rows['owners']:
    name=owner['source']
    if name.startswith('Window ') and 'continuous fitted guard' in name:checks[name]='dark'
    if name.startswith(('Headlight ','Indicator ','Rear lamp ')) and 'continuous welded cage' in name:checks[name]='dark'
masks={}
for name in checks:
    indices={i for i,o in enumerate(rows['owners']) if
             (o['source'].startswith(name[:-1]) if name.endswith('*') else o['source']==name)}
    assert indices,(name,'No matching source owner')
    mask=Image.new('L',(width,height));draw=ImageDraw.Draw(mask)
    for part,owner,region,triangle in rows['triangles']:
        if owner in indices:draw.polygon([(u*(width-1),(1-v)*(height-1)) for u,v in triangle],fill=255)
    selected=np.asarray(mask.filter(ImageFilter.MinFilter(3)))>0
    if selected.sum()<=15:selected=np.asarray(mask)>0
    assert selected.any(),(name,'No runtime UV coverage')
    masks[name]=selected

def inspect(data):
    result=[]
    for name,kind in checks.items():
        color=data[masks[name]]
        median=np.median(color[:,:3],axis=0)
        assert float(np.median(color[:,3]))==255 and np.min(color[:,3])>=200,(name,'Transparent hardware interior')
        if kind=='dark':
            assert 25<float(median.mean())<120,(name,'Graphite hardware is pale or crushed to black',median.tolist())
            assert float(median.max()-median.min())<35,(name,'Unexpected hardware color cast',median.tolist())
        elif kind=='zinc':
            assert 90<float(median.mean())<235,(name,'Fastener metal color was lost in the UV allocation',median.tolist())
            assert float(median.max()-median.min())<35,(name,'Unexpected zinc color cast',median.tolist())
        else:assert float(median.mean())>120,(name,'Aluminium lost its lighter finish',median.tolist())
        result.append(dict(owner=name,finish=kind,interior_pixels=int(masks[name].sum()),median_rgb=median.tolist(),minimum_alpha=int(color[:,3].min())))
    return result
result=inspect(pixels)
bad=pixels.copy();bad[masks['Front bumper guard | continuous welded frame'],:3]=255
try:inspect(bad)
except AssertionError:rejected=True
else:raise AssertionError('White-hardware corruption was not rejected')
bad=pixels.copy();bad[masks['Wrap plating | zinc hex fastener*'],:3]=0
try:inspect(bad)
except AssertionError:black_fasteners_rejected=True
else:raise AssertionError('Black-fastener corruption was not rejected')
output.write_text(json.dumps(dict(scope='Runtime atlas color/alpha check, not in-game rendering',owners=result,
    white_hardware_control_rejected=rejected,black_fastener_control_rejected=black_fasteners_rejected),indent=2)+'\n')
print('T2_METAL_MATERIALS_PASS',len(result),'hardware groups; white-hardware and black-fastener corruption rejected')
