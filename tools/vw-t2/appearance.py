"""Restrained PZ albedo treatment. No UV, alpha, lamp or geometry changes."""
import gzip,hashlib,json
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFilter


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def load_inputs(source, lock_path, ao_path, size=2048, ao_filter=Image.Resampling.LANCZOS):
    lock=json.loads(Path(lock_path).read_text())
    assert lock['scope']=='T2 restrained contact shading and material readability'
    for name,key in [('T2_Game_Source_READY.blend','ready_sha256'),('textures/T2_Albedo_4k.png','albedo_sha256'),('textures/T2_SemanticID_4k.png','semantic_sha256')]:
        assert digest(source/name)==lock[key],name
    assert digest(ao_path)==lock['ao_sha256'],'Contact AO differs from reviewed input'
    with Image.open(ao_path) as image:
        assert image.size==(4096,4096)
        ao=np.array(image.convert('RGB').resize((size,size),ao_filter),dtype=np.float32)[...,0]/255
    with Image.open(source/'textures/T2_SemanticID_4k.png') as image:
        semantic=np.array(image.convert('RGB').resize((size,size),Image.Resampling.NEAREST))
    palette=json.loads((source/'atlas.json').read_text())['palette']
    guard_mask=None
    if 'guard_gray' in lock['settings']:
        ownership=json.load(gzip.open(source/'uv-ownership.json.gz'))
        prefixes=tuple(lock['settings']['guard_owner_prefixes'])
        selected={i for i,row in enumerate(ownership['owners'])
                  if row['source'].startswith(prefixes) and 'bolt' not in row['source'].lower()}
        assert selected,'No front/rear guard owners matched'
        mask=Image.new('L',(size,size));draw=ImageDraw.Draw(mask)
        for part,owner,region,triangle in ownership['triangles']:
            if owner in selected:
                draw.polygon([(u*(size-1),(1-v)*(size-1)) for u,v in triangle],fill=255)
        guard_mask=np.array(mask.filter(ImageFilter.MaxFilter(3)))>0
    return lock,semantic,ao,palette,guard_mask


def enhance(base,semantic,ao,palette,settings,guard_mask=None):
    original=np.asarray(base,dtype=np.uint8);out=original.copy()
    rgb=original[...,:3].astype(np.float32)/255
    roles={name:np.all(np.abs(semantic.astype(np.int16)-np.array(value))<=1,axis=2) for name,value in palette.items()}
    report={}
    # Only close-range occlusion is multiplied into surfaces. The stored alpha
    # and every optical/lamp role are carried through byte-for-byte.
    for name,strength in settings['ao_strength'].items():
        selected=roles[name]
        factor=1-float(strength)*(1-np.clip(ao,.25,1))
        linear=np.where(rgb<=.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)
        linear*=factor[...,None]
        treated=np.where(linear<=.0031308,linear*12.92,1.055*np.maximum(linear,0)**(1/2.4)-.055)
        rgb[selected]=treated[selected]
        report[name]=dict(pixels=int(selected.sum()),mean_ao=float(ao[selected].mean()) if selected.any() else 1.)
    # Give bright paint headroom instead of exporting large near-white areas.
    luma=rgb[...,0]*.2126+rgb[...,1]*.7152+rgb[...,2]*.0722
    paint=roles['Paint'];white=np.clip((luma-.62)/.26,0,1)
    rgb[paint]*=(1-settings['white_paint_rolloff']*white[paint,None])
    armor=roles['Armor'];luma=rgb[...,0]*.2126+rgb[...,1]*.7152+rgb[...,2]*.0722
    contrast=np.clip(1+settings['armor_contrast']*(luma-.25)/.25,.94,1.06)
    rgb[armor]*=contrast[armor,None]
    metal=roles['Metal']
    rgb[metal]+=settings['metal_lift']*(1-rgb[metal])
    glass=roles['Glass'];weight=settings['glass_tone_mix']
    rgb[glass]=rgb[glass]*(1-weight)+np.array(settings['glass_tone'])*weight
    if 'guard_gray' in settings:
        assert guard_mask is not None
        selected=guard_mask & roles['Metal']
        assert selected.any()
        # Preserve small material/shading variations around a graphite base,
        # with a lower bound that keeps the metal distinguishable from black.
        luma=rgb[...,0]*.2126+rgb[...,1]*.7152+rgb[...,2]*.0722
        variation=np.clip((np.maximum(luma,.01)/.40)**.4,.75,1.20)
        rgb[selected]=np.array(settings['guard_gray'])*variation[selected,None]
        report['front_rear_graphite']=dict(pixels=int(selected.sum()),
            mean_rgb=list(map(float,rgb[selected].mean(axis=0)*255)))
    assert np.isfinite(rgb).all(),'Material treatment produced non-finite colors'
    out[...,:3]=np.rint(np.clip(rgb,0,1)*255).astype(np.uint8)
    untouched=np.ones(ao.shape,dtype=bool)
    for name in [*settings['ao_strength'],'Glass']:untouched &= ~roles[name]
    assert np.array_equal(out[...,3],original[...,3]),'Alpha must be unchanged'
    assert np.array_equal(out[untouched],original[untouched]),'Lamps, wheels and decals must be unchanged'
    report.update(alpha_unchanged=True,non_target_pixels_unchanged=True,
        mean_rgb_change=float(np.abs(out[...,:3].astype(float)-original[...,:3]).mean()),
        maximum_rgb_change=int(np.abs(out[...,:3].astype(np.int16)-original[...,:3]).max()))
    return Image.fromarray(out),report
