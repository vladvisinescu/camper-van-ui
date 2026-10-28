#!/usr/bin/env python3
"""Read-only source asset checks; does not repaint, crop or rewrite PNG pixels."""
from pathlib import Path
import hashlib
import json
import re
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]
meta=json.loads((ROOT/'docs/diorama-assets.json').read_text())
spec=(ROOT/'common/media/lua/client/CamperVanUI/Room/Assets.lua').read_text()
report={}
for name,d in meta.items():
    path=ROOT/'common/media/textures/CamperVanUI/Room'/f'{name}.png'
    with Image.open(path) as im:
        assert im.mode=='RGBA' and im.size==(d['width'],d['height']),name
        a=im.getchannel('A');assert a.getextrema()[0]==0 and a.getextrema()[1]>=200,name
        bounds=a.point(lambda v:255 if v>=200 else 0).getbbox()
        assert tuple(d['bounds'])==bounds,name
        x,y,r,b=bounds
        expected=f'width={im.width},height={im.height},bounds={{{x},{y},{r-x},{b-y}}}'
        assert expected in spec and f'Room/{name}.png' in spec,name
    report[name]={'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size}
print(json.dumps({'assets':report,'totalBytes':sum(v['bytes'] for v in report.values()),'passed':True},indent=2))
