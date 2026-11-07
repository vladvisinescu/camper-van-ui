"""Render the conservatively refined original model. No game access."""
from pathlib import Path
import bpy,json,sys
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-original-refinement-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-original-refinement-20261106'
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
draft='--draft' in args
views=[a for a in args if not a.startswith('--')] or ['front','rear','detail','shade']
scene=bpy.context.scene;scene.frame_set(1);bpy.context.view_layer.update()
camera=bpy.data.objects.new('Refinement | review camera',bpy.data.cameras.new('Refinement | review camera'))
scene.collection.objects.link(camera);camera.data.type='ORTHO'
lights={o.name:o.data.energy for o in scene.objects if o.type=='LIGHT'}
viewdata={
 'front':((-5,-7,3.7),(0,0,1.23),6.65),
 'rear':((5,7,3.8),(0,.1,1.25),6.7),
 'detail':((-3.5,-2.4,1.62),(-.835,-.74,1.20),.82),
 'shade':((-5,-7,3.7),(0,0,1.23),6.65),
}
records=[]
for name in views:
 loc,target,scale=viewdata[name];camera.location=loc;camera.data.ortho_scale=scale
 camera.rotation_euler=(Vector(target)-camera.location).to_track_quat('-Z','Y').to_euler();scene.camera=camera
 for o in scene.objects:
  if o.type=='LIGHT':o.data.energy=lights[o.name]*(.4 if name=='shade' else 1)
 scene.cycles.samples=12 if draft else 40;scene.cycles.use_denoising=True
 scene.render.resolution_x=1100 if draft else 1800
 scene.render.resolution_y=825 if draft else 1350
 scene.render.resolution_percentage=100
 destination=OUT if draft else EVIDENCE
 path=destination/(name+('-draft' if draft else '')+'.png')
 scene.render.filepath=str(path);bpy.ops.render.render(write_still=True)
 records.append(dict(view=name,path=str(path),kind='Blender Cycles render of refined original model'))
 print('ORIGINAL_RENDER_READY',name,flush=True)
(OUT/('draft-renders.json' if draft else 'final-renders.json')).write_text(json.dumps(records,indent=2))
