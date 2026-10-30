"""Relocate the complete antenna assembly onto the rear work-light housing.
Background Blender latest review file --python THIS -- OUTPUT.
"""
from pathlib import Path
import bpy,hashlib,json,sys
from mathutils import Vector
assert bpy.app.background
out=Path(sys.argv[sys.argv.index('--')+1]).resolve();out.mkdir(parents=True,exist_ok=True)
s=bpy.context.scene
assembly=[o for o in s.objects if o.name.startswith('Compact antenna |')]
assert len(assembly)==7
base=bpy.data.objects['Compact antenna | square base'];visor=bpy.data.objects['Work light | top protective visor']
def bounds(o):
 p=[o.matrix_world@Vector(v) for v in o.bound_box]
 return Vector([min(v[i] for v in p) for i in range(3)]),Vector([max(v[i] for v in p) for i in range(3)])
lo,hi=bounds(visor);bottom,top=bounds(base)
old_center=(bottom+top)/2;target=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,hi.z+.008))
delta=target-Vector((old_center.x,old_center.y,bottom.z))
old={o.name:o.matrix_world.copy() for o in s.objects if o not in assembly}
for o in assembly:
 m=o.matrix_world.copy();m.translation+=delta;o.matrix_world=m
# A broad saddle spreads the antenna foot over the lamp's protective visor.
bpy.ops.mesh.primitive_cube_add(size=1,location=(target.x,target.y,hi.z+.004))
saddle=bpy.context.object;saddle.name='Compact antenna | work-light mounting saddle';saddle.dimensions=(.14,.13,.008)
bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
saddle.data.materials.append(bpy.data.materials['Blackened rack steel'])
bevel=saddle.modifiers.new('Saddle edge bevel','BEVEL');bevel.width=.002;bevel.segments=2
for name,m in old.items():assert all(abs(a-b)<1e-6 for row1,row2 in zip(bpy.data.objects[name].matrix_world,m) for a,b in zip(row1,row2)),name
s['antenna_location']='Centered on rear work-light protective visor, with 8mm mounting saddle.'
bpy.ops.file.pack_all();s.camera=bpy.data.objects['Camp side | rear overall']
project=out/'T2_Plating_Cages_Antenna_REVIEW.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(project))
(out/'antenna-relocation.json').write_text(json.dumps(dict(translation_m=list(delta),
 target_foot_m=list(target),antenna_meshes_moved=len(assembly),other_object_transforms_unchanged=len(old),
 source=str(project),game_testing=False),indent=2)+'\n')
s.render.resolution_x=1600;s.render.resolution_y=1200;s.render.resolution_percentage=100;s.cycles.samples=32
s.render.filepath=str(out/'rear-antenna-overall.png');bpy.ops.render.render(write_still=True)
cam=bpy.data.objects.new('Review | work-light antenna detail',bpy.data.cameras.new('Review | work-light antenna detail'));s.collection.objects.link(cam)
cam.location=(2.6,4.5,3.4);look=Vector((0,1.70,2.39));cam.rotation_euler=(look-Vector(cam.location)).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=1.30;s.camera=cam
s.render.resolution_x=1200;s.render.resolution_y=1000;s.render.filepath=str(out/'antenna-worklight-detail.png');bpy.ops.render.render(write_still=True)
print('ANTENNA_REVIEW_READY',project,flush=True)
