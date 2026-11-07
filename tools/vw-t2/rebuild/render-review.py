"""Render saved Blender review; no game access or runtime packaging."""
from pathlib import Path
import bpy
import json
import sys
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-rebuild-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-rebuild-20261106'
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
draft='--draft' in args
names=[a for a in args if not a.startswith('--')]
scene=bpy.context.scene
camera=scene.camera
views={
    'front-overall':dict(frame=1,location=(-5,-7,3.7),target=(0,0,1.23),scale=6.65),
    'rear-extended':dict(frame=61,location=(5,7,4.0),target=(-.38,.1,1.23),scale=7.05),
    'fastener-detail':dict(frame=1,location=(-3.5,-1.8,1.55),target=(-.858,-.742,1.16),scale=.57),
    'doors-open':dict(frame=31,location=(-5,-6,3.3),target=(-.15,0,1.1),scale=6.65),
    'front-shade':dict(frame=1,location=(-5,-7,3.7),target=(0,0,1.23),scale=6.65),
}
if not names:names=['front-overall','rear-extended','fastener-detail','front-shade']
lights={o.name:o.data.energy for o in scene.objects if o.type=='LIGHT'}
world_bg=next(n for n in scene.world.node_tree.nodes if n.type=='BACKGROUND')
world_strength=world_bg.inputs['Strength'].default_value
records=[]
for name in names:
    v=views[name];scene.frame_set(v['frame']);bpy.context.view_layer.update()
    camera.location=v['location'];camera.rotation_euler=(Vector(v['target'])-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.ortho_scale=v['scale']
    for o in scene.objects:
        if o.type=='LIGHT':o.data.energy=lights[o.name]
    world_bg.inputs['Strength'].default_value=world_strength
    if name=='front-shade':
        for o in scene.objects:
            if o.type=='LIGHT':o.data.energy*=.20 if 'key' in o.name else .42
        world_bg.inputs['Strength'].default_value=.24
    scene.cycles.samples=8 if draft else 48
    scene.render.resolution_x=1000 if draft else 1800
    scene.render.resolution_y=700 if draft else 1260
    destination=OUT if draft else EVIDENCE
    path=destination/((name+'-draft.png') if draft else (name+'.png'))
    scene.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)
    records.append(dict(view=name,path=str(path),frame=v['frame'],type='Blender Cycles render',draft=draft))
    print('RENDER_COMPLETE',name,str(path),flush=True)
(OUT/('draft-renders.json' if draft else 'final-renders.json')).write_text(json.dumps(records,indent=2))
