"""Check actual runtime texture invariants against the previously delivered payload.
Usage: python check-appearance.py SOURCE OLD_MANIFEST OLD_NATIVE_PNG OUTPUT_JSON
"""
from pathlib import Path
import hashlib,json,sys
import numpy as np
from PIL import Image
source,old_manifest,before_path,out=map(Path,sys.argv[1:])
root=Path(__file__).resolve().parents[2];preview=root/'packages/VolkswagenT2'
old=json.loads(old_manifest.read_text());new=json.loads((preview/'asset-manifest.json').read_text())
assert old['models']==new['models'],'Mesh, rig or animation data changed'
assert old['texture_rgba8_bytes_before_mipmaps']==new['texture_rgba8_bytes_before_mipmaps']
assert [n for n,h in new['textures'].items() if h!=old['textures'][n]]==['CVUIT2.png']
before=np.array(Image.open(before_path).convert('RGBA'));after=np.array(Image.open(preview/'common/media/textures/Vehicles/CVUIT2.png').convert('RGBA'))
semantic=np.array(Image.open(source/'textures/T2_SemanticID_4k.png').convert('RGB').resize((2048,2048),Image.Resampling.NEAREST))[::-1]
palette=json.loads((source/'atlas.json').read_text())['palette']
protected=np.zeros((2048,2048),dtype=bool)
for role in ['HeadlightLeft','HeadlightRight','FrontSignalLeft','FrontSignalRight','RearLampLeft','RearLampRight','Wheel','Cloth','Decal']:
 protected|=np.all(np.abs(semantic.astype(int)-palette[role])<=1,axis=2)
def optical_and_alpha(candidate):
 assert np.array_equal(before[...,3],candidate[...,3]),'Runtime alpha changed'
 assert np.array_equal(before[protected],candidate[protected]),'Optical/wheel/cloth/decal pixels changed'
optical_and_alpha(after)
assert np.array_equal(before[:8,:8],after[:8,:8]),'Blackout shell texel changed'
# Deliberately damaged artifacts must fail the actual output guards.
for label in ['alpha','lamp']:
 bad=after.copy()
 if label=='alpha':bad[100,100,3]^=1
 else:
  selector=np.all(np.abs(semantic.astype(int)-palette['HeadlightLeft'])<=1,axis=2)
  y,x=np.argwhere(selector)[0];bad[y,x,0]^=1
 try:optical_and_alpha(bad)
 except AssertionError:pass
 else:raise AssertionError('Corrupt '+label+' passed')
for row in new['models']:
 actual=preview/'common/media/models_X/vehicles/CVUIT2'/row['file']
 assert hashlib.sha256(actual.read_bytes()).hexdigest()==row['sha256']
report=dict(geometry_and_animation_hashes_unchanged=20,only_changed_runtime_texture='CVUIT2.png',
 decoded_texture_bytes_unchanged=new['texture_rgba8_bytes_before_mipmaps'],alpha_unchanged=True,
 optics_wheels_cloth_decals_unchanged=True,protected_pixels=int(protected.sum()),
 blackout_texel_unchanged=True,negative_controls=['changed alpha','changed headlight texel'],native_game=False)
out.write_text(json.dumps(report,indent=2)+'\n');print('APPEARANCE_INVARIANTS_PASS',json.dumps(report))
