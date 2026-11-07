"""Render the window perimeter / rear vent art revision only."""
from pathlib import Path
import bpy,json,sys
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-window-bars-vents-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-window-bars-vents-20261106'
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
draft='--draft' in args
views=[a for a in args if not a.startswith('--')] or ['front','rear','vent-left','vent-right']
scene=bpy.context.scene;scene.frame_set(1);bpy.context.view_layer.update()
cam=bpy.data.objects.new('Window review camera',bpy.data.cameras.new('Window review camera'));scene.collection.objects.link(cam)
cam.data.type='ORTHO';scene.camera=cam
settings={
 'front':((-5,-7,3.7),(0,0,1.23),6.65),
 'rear':((5,7,3.8),(0,.1,1.25),6.7),
 'vent-left':((3.8,4.8,2.7),(.78,1.67,1.51),1.45),
 'vent-right':((-3.8,4.8,2.7),(-.78,1.67,1.51),1.45),
}
records=[]
for name in views:
 loc,target,scale=settings[name];cam.location=loc;cam.data.ortho_scale=scale
 cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
 scene.cycles.samples=12 if draft else 40
 scene.render.resolution_x=1100 if draft else 1800
 scene.render.resolution_y=825 if draft else 1350
 scene.render.resolution_percentage=100
 path=(OUT if draft else EVIDENCE)/(name+('-draft' if draft else '')+'.png')
 scene.render.filepath=str(path);bpy.ops.render.render(write_still=True)
 records.append(dict(view=name,path=str(path),type='Blender Cycles render'))
 print('WINDOW_REVIEW_RENDERED',name,flush=True)
(OUT/('draft-renders.json' if draft else 'renders.json')).write_text(json.dumps(records,indent=2))
