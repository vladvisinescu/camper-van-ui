"""Blender-only material review using shipped T2 textures and a local KI5 reference.

No game launch, integration changes, installation or deployment. Workshop assets
are read-only; this file is a private visual comparison, not a redistributed mod.
"""
from pathlib import Path
from collections import defaultdict
import bpy,json,hashlib,math
from mathutils import Vector,Matrix

assert bpy.app.background
ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-material-review-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-material-review-20261106'
OUT.mkdir(parents=True,exist_ok=True);EVIDENCE.mkdir(parents=True,exist_ok=True)
KI5=Path('/Users/visinescu/Library/Application Support/Steam/steamapps/workshop/content/108600/3346905070/mods/77firebird')
ASSETS=ROOT/'.local/t2-game-20261106/assets'
source=Path(bpy.data.filepath)
assert source.name=='T2_Game_Source_READY.blend'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
protected={str(p):sha(p) for p in [source,*list((ROOT/'packages/VolkswagenT2').rglob('*'))] if p.is_file()}
for p in KI5.rglob('*'):
 if p.is_file() and (p.suffix.lower() in {'.fbx','.png','.txt'}):protected[str(p)]=sha(p)
rigs=json.loads((ASSETS/'rigs.json').read_text());owners=json.loads((ASSETS/'atlas.json').read_text())['owners']
scene=bpy.context.scene;scene.frame_set(51);scene.view_layers[0].update()
frozen=[]
for row in rigs['parts']:
 obj=scene.objects[row['name']];e=obj.evaluated_get(scene.view_layers[0].depsgraph)
 mesh=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=scene.view_layers[0].depsgraph)
 mesh.transform(e.matrix_world)
 frozen.append((row['name'],mesh,rigs['vertex_owners'][row['name']]))
for old in list(bpy.data.scenes):
 if old!=scene:bpy.data.scenes.remove(old)
for obj in list(scene.objects):bpy.data.objects.remove(obj,do_unlink=True)
scene.name='01 | T2 material candidate'

def image(path):
 im=bpy.data.images.load(str(path),check_existing=True);im.colorspace_settings.name='sRGB';return im
runtime=image(OUT/'T2_Current_Runtime_Standard.png')

def material(name,base=None,texture=None,roughness=.65,metallic=.08):
 mat=bpy.data.materials.new(name);mat.use_nodes=True
 n,l=mat.node_tree.nodes,mat.node_tree.links;p=next(x for x in n if x.type=='BSDF_PRINCIPLED')
 p.inputs['Roughness'].default_value=roughness;p.inputs['Metallic'].default_value=metallic
 if base:p.inputs['Base Color'].default_value=(*base,1)
 tex=None
 if texture:
  uv=n.new('ShaderNodeUVMap');uv.uv_map='GameUV'
  tex=n.new('ShaderNodeTexImage');tex.image=texture;tex.interpolation='Linear'
  l.new(uv.outputs['UV'],tex.inputs['Vector']);l.new(tex.outputs['Color'],p.inputs['Base Color'])
 return mat,p,tex

current,_,_=material('Current shipped T2 albedo',texture=runtime)
body,p,tex=material('Review | petrol with legible paint patina',texture=runtime,roughness=.68,metallic=.12)
n,l=body.node_tree.nodes,body.node_tree.links
anchor=bpy.data.objects.new('T2 review | material coordinates',None);scene.collection.objects.link(anchor)
coords=n.new('ShaderNodeTexCoord');coords.object=anchor
def noise(nodes,links,vector,scale,detail=3):
 node=nodes.new('ShaderNodeTexNoise');node.inputs['Scale'].default_value=scale;node.inputs['Detail'].default_value=detail;links.new(vector,node.inputs['Vector']);return node.outputs['Fac']
def remap(nodes,links,value,a,b,c,d):
 node=nodes.new('ShaderNodeMapRange');links.new(value,node.inputs['Value'])
 for k,v in [('From Min',a),('From Max',b),('To Min',c),('To Max',d)]:node.inputs[k].default_value=v
 node.clamp=True;return node.outputs[0]
def mix(nodes,links,blend,a,b,factor=1):
 node=nodes.new('ShaderNodeMixRGB');node.blend_type=blend
 if isinstance(factor,(int,float)):node.inputs[0].default_value=factor
 else:links.new(factor,node.inputs[0])
 if hasattr(a,'node'):links.new(a,node.inputs[1])
 else:node.inputs[1].default_value=(*a,1)
 if hasattr(b,'node'):links.new(b,node.inputs[2])
 else:node.inputs[2].default_value=(*b,1)
 return node.outputs[0]
broad=remap(n,l,noise(n,l,coords.outputs['Object'],3.4),.25,.75,.89,1.12)
grain=remap(n,l,noise(n,l,coords.outputs['Object'],28,3.8),.2,.8,.82,1.14)
color=mix(n,l,'MULTIPLY',tex.outputs['Color'],broad)
color=mix(n,l,'MULTIPLY',color,grain)
# Short, irregular scuffs in the paint. They are color variation, not raised
# armor patches or geometry. Their millimetre scale remains restrained.
mapping=n.new('ShaderNodeVectorMath');mapping.operation='MULTIPLY';mapping.inputs[1].default_value=(1,2.4,30)
l.new(coords.outputs['Object'],mapping.inputs[0])
scuffs=remap(n,l,noise(n,l,mapping.outputs[0],7,2),.73,.84,0,.12)
color=mix(n,l,'MIX',color,(.18,.235,.245),scuffs);l.new(color,p.inputs['Base Color'])
bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.10;bump.inputs['Distance'].default_value=.00012
l.new(noise(n,l,coords.outputs['Object'],115),bump.inputs['Height']);l.new(bump.outputs['Normal'],p.inputs['Normal'])

guard,p,_=material('Review | graphite guards with visible round shading',base=(.065,.077,.087),roughness=.52,metallic=.5)
n,l=guard.node_tree.nodes,guard.node_tree.links;c=n.new('ShaderNodeTexCoord');c.object=anchor
variation=remap(n,l,noise(n,l,c.outputs['Object'],65),.2,.8,.88,1.12)
l.new(mix(n,l,'MULTIPLY',(.065,.077,.087),variation),p.inputs['Base Color'])

rubber,p,_=material('Review | shared charcoal rubber on all four wheels',base=(.025,.029,.032),roughness=.88,metallic=0)
n,l=rubber.node_tree.nodes,rubber.node_tree.links;c=n.new('ShaderNodeTexCoord')
value=remap(n,l,noise(n,l,c.outputs['Generated'],95),.2,.8,.84,1.16)
l.new(mix(n,l,'MULTIPLY',(.025,.029,.032),value),p.inputs['Base Color'])
hub,_,_=material('Review | shared satin steel hubcaps',base=(.20,.22,.225),roughness=.38,metallic=.65)
wheel_materials={}
for row in rigs['wheels']:
 mat,p,_=material('Review | matched radial wheel palette | '+row['name'],roughness=.65,metallic=.08)
 n,l=mat.node_tree.nodes,mat.node_tree.links;geo=n.new('ShaderNodeNewGeometry')
 offset=n.new('ShaderNodeVectorMath');offset.operation='SUBTRACT';offset.inputs[1].default_value=row['center_source_m'];l.new(geo.outputs['Position'],offset.inputs[0])
 radial=n.new('ShaderNodeVectorMath');radial.operation='MULTIPLY';radial.inputs[1].default_value=(0,1,1);l.new(offset.outputs[0],radial.inputs[0])
 length=n.new('ShaderNodeVectorMath');length.operation='LENGTH';l.new(radial.outputs[0],length.inputs[0])
 factor=remap(n,l,length.outputs['Value'],.195,.23,0,1)
 l.new(mix(n,l,'MIX',(.20,.22,.225),(.025,.029,.032),factor),p.inputs['Base Color'])
 wheel_materials[row['name']]=mat

glass_materials={}
for part,mesh,_ in frozen:
 if not part.startswith('T2_Glass'):continue
 zs=[v.co.z for v in mesh.vertices];low,high=min(zs),max(zs)
 mat,p,_=material('Review | blue-grey reflected glass | '+part,roughness=.26,metallic=.25)
 n,l=mat.node_tree.nodes,mat.node_tree.links;geo=n.new('ShaderNodeNewGeometry');sep=n.new('ShaderNodeSeparateXYZ');l.new(geo.outputs['Position'],sep.inputs[0])
 gradient=remap(n,l,sep.outputs['Z'],low,high,0,1)
 color=mix(n,l,'MIX',(.065,.11,.145),(.24,.32,.36),gradient)
 l.new(color,p.inputs['Base Color']);glass_materials[part]=mat

def guard_owner(name):
 return ('continuous' in name and ('guard' in name or 'cage' in name or name.startswith('Window '))) or name.startswith('Work light | protective bar')
candidate=[];counts=defaultdict(int);normal_audit={}
for part,mesh,mapping in frozen:
 obj=bpy.data.objects.new(part,mesh);scene.collection.objects.link(obj);candidate.append(obj)
 materials=[current,body,guard,rubber,hub,*glass_materials.values(),*wheel_materials.values()]
 mesh.materials.clear()
 for m in materials:mesh.materials.append(m)
 for face in mesh.polygons:
  owner_index=mapping[face.vertices[0]];name=owners[owner_index]['source'] if owner_index>=0 else ''
  index=0
  if part.startswith('T2_Glass'):index=materials.index(glass_materials[part]);role='glass'
  elif part.startswith('T2_Wheel'):
   # Per-surface radius avoids classifying a large triangulated hubcap by its
   # rim vertices, which otherwise produces a jagged material boundary.
   index=materials.index(wheel_materials[part]);role='matched_wheel'
  elif name.startswith('Body refinement |') and 'Warm ivory' not in name:index=1;role='petrol'
  elif guard_owner(name):index=2;role='guard'
  else:role='retained'
  face.material_index=index;counts[role]+=1
 mesh.calc_loop_triangles();dots=[]
 for tri in mesh.loop_triangles:
  if tri.area<1e-10:continue
  dots.extend(tri.normal.dot(mesh.corner_normals[li].vector) for li in tri.loops)
 normal_audit[part]=dict(corners=len(dots),opposed_fraction=sum(d<0 for d in dots)/len(dots))

# Bake the material changes to the EXISTING game UVs. This preview therefore
# does not rely on a bump map or studio-only roughness to show paint variation.
bpy.ops.object.select_all(action='DESELECT')
for obj in candidate:obj.select_set(True)
bpy.context.view_layer.objects.active=candidate[0];bpy.ops.object.join()
combined=bpy.context.object;combined.name='T2 | proposed material review | same game geometry'
assert list(combined.data.uv_layers.keys())==['GameUV']
combined.data.uv_layers.active=combined.data.uv_layers['GameUV'];combined.data.uv_layers['GameUV'].active_render=True
baked=bpy.data.images.new('T2 review | proposed albedo | 2K',width=2048,height=2048,alpha=True)
baked.generated_color=(0,0,0,1);baked.colorspace_settings.name='sRGB'
saved=[]
for mat in combined.data.materials:
 n,l=mat.node_tree.nodes,mat.node_tree.links;p=next(n for n in n if n.type=='BSDF_PRINCIPLED');output=next(n for n in n if n.type=='OUTPUT_MATERIAL')
 target=n.new('ShaderNodeTexImage');target.image=baked;n.active=target
 emission=n.new('ShaderNodeEmission');value=p.inputs['Base Color']
 if value.is_linked:l.new(value.links[0].from_socket,emission.inputs['Color'])
 else:emission.inputs['Color'].default_value=value.default_value
 l.new(emission.outputs[0],output.inputs['Surface']);saved.append((mat,p,output,emission))
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=1
scene.render.bake.margin=4;scene.render.bake.use_clear=True;scene.render.bake.use_selected_to_active=False
bpy.ops.object.bake(type='EMIT')
baked.filepath_raw=str(OUT/'T2_Proposed_Albedo_2k.png');baked.file_format='PNG';baked.save();baked.pack()
for mat,p,output,emission in saved:mat.node_tree.links.new(p.outputs[0],output.inputs['Surface']);mat.node_tree.nodes.remove(emission)
proposed,_,_=material('T2 | proposed 2K color bake | matched diffuse',texture=baked,roughness=.65,metallic=.08)
combined.data.materials.clear();combined.data.materials.append(proposed)
for face in combined.data.polygons:face.material_index=0

def studio(scene):
 scene.world=bpy.data.worlds.new(scene.name+' neutral world');scene.world.use_nodes=True
 bg=next(n for n in scene.world.node_tree.nodes if n.type=='BACKGROUND');bg.inputs['Color'].default_value=(.32,.35,.39,1);bg.inputs['Strength'].default_value=.65
 for name,pos,power,size in [('large key',(-4,-5,7),1000,5),('soft fill',(4,0,5),650,4),('rim',(0,5,6),850,3)]:
  data=bpy.data.lights.new(scene.name+' '+name,'AREA');data.energy=power;data.shape='DISK';data.size=size
  light=bpy.data.objects.new(data.name,data);scene.collection.objects.link(light);light.location=pos;light.rotation_euler=(Vector((0,0,1))-light.location).to_track_quat('-Z','Y').to_euler()
 floor=bpy.data.meshes.new(scene.name+' ground');floor.from_pydata([(-100,-100,-.005),(100,-100,-.005),(100,100,-.005),(-100,100,-.005)],[],[(0,1,2,3)]);floor.update()
 obj=bpy.data.objects.new(scene.name+' ground',floor);scene.collection.objects.link(obj);mat,_,_=material(scene.name+' ground matte',base=(.145,.16,.18),roughness=.92,metallic=0);floor.materials.append(mat)
 data=bpy.data.cameras.new(scene.name+' camera');cam=bpy.data.objects.new(data.name,data);scene.collection.objects.link(cam);scene.camera=cam;data.type='ORTHO'
 scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=32;scene.cycles.use_denoising=True
 scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=0;scene.view_settings.gamma=1
 scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
 return cam

cam=studio(scene)
def render(scene,name,location,target,scale,width=1600,height=1100):
 bpy.context.window.scene=scene;cam=scene.camera;cam.location=location;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
 scene.render.resolution_x=width;scene.render.resolution_y=height;scene.render.filepath=str(EVIDENCE/(name+'.png'));bpy.ops.render.render(write_still=True);print('MATERIAL_REVIEW_RENDER',name,flush=True)
render(scene,'t2-proposed-front',(-5,-7,3.6),(0,0,1.15),6.6)
render(scene,'t2-proposed-detail',(-4,-6,2.8),(-.4,-1.3,1.15),3.45)

# Original KI5 materials/geometry are kept separate. Select one coherent stock
# Firebird with Trans Am hood/spoiler, omitting optional armor and duplicate roofs.
reference=bpy.data.scenes.new('02 | KI5 Pontiac reference')
with bpy.data.libraries.load(str(OUT/'KI5_Pontiac_Imported_Inspection.blend'),link=False) as (available,loaded):loaded.objects=list(available.objects)
all_objects={o.name:o for o in loaded.objects if o and o.type=='MESH'}
ki_matrices={r['name']:Matrix(r['matrix']) for r in json.loads((OUT/'ki5-import-inspection.json').read_text())['objects']}
selected={'trans77_body','trans77_door_fl','trans77_door_fr','trans77_window_fl','trans77_window_fr','trans77_windshield','trans77_windshield_rear',
 'trans77_hood1','trans77_shaker','trans77_trunkLid','trans77_roof_cut','trans77_roof_panels','trans77_spoiler',
 'trans77_interior','trans77_seat_fl','trans77_seat_rl','trans77_bumper_front0','trans77_bumper_rear0','trans77_muff1'}
shell=image(KI5/'media/textures/Vehicles/Vehicles_77firebird_Shell_martiniqueBlue.png')
inside=image(KI5/'media/textures/Vehicles/Vehicles_77firebird_Interior.png')
wheel=image(KI5/'media/textures/Vehicles/Vehicles_77firebirdTA_Wheel.png')
ki_mat,_,_=material('KI5 | original Martinique Blue shell',texture=shell)
in_mat,_,_=material('KI5 | original interior atlas',texture=inside)
wh_mat,_,_=material('KI5 | original shared Trans Am wheel atlas',texture=wheel)
ki=[];rotation=Matrix.Rotation(math.pi,4,'Z')
for name in selected:
 obj=all_objects[name];matrix=ki_matrices[name];obj.parent=None;obj.matrix_world=Matrix.Identity(4)
 obj.data.transform(rotation@Matrix.Scale(90,4)@matrix)
 for layer in obj.data.uv_layers:layer.name='GameUV'
 obj.data.materials.clear();obj.data.materials.append(in_mat if name in {'trans77_interior','trans77_seat_fl','trans77_seat_rl','trans77_muff1'} else ki_mat)
 for p in obj.data.polygons:p.material_index=0
 obj.name='KI5 reference | '+name;reference.collection.objects.link(obj);ki.append(obj)
# Mirror the two authored left seat shells as the native definitions do.
for name in ['trans77_seat_fl','trans77_seat_rl']:
 old=next(o for o in ki if o.name.endswith(name));obj=old.copy();obj.data=old.data.copy();obj.name=old.name+' | mirrored right'
 obj.data.transform(Matrix.Diagonal((-1,1,1,1)));reference.collection.objects.link(obj);ki.append(obj)
template=all_objects['trans77_tire0']
for axle,y in [('Front',-1.6444*.9),('Rear',1.0778*.9)]:
 for side,x in [('Left',.7556*.9),('Right',-.7556*.9)]:
  mesh=template.data.copy();mesh.transform(Matrix.Scale(90,4));obj=bpy.data.objects.new('KI5 reference | '+axle+side+' wheel',mesh);reference.collection.objects.link(obj)
  obj.location=(x,y,-.2444*.9)
  if side=='Right':obj.rotation_euler.z=math.pi
  mesh.materials.clear();mesh.materials.append(wh_mat)
  for layer in mesh.uv_layers:layer.name='GameUV'
  ki.append(obj)
reference.view_layers[0].update()
bottom=min((o.matrix_world@Vector(p)).z for o in ki for p in o.bound_box)
for obj in ki:obj.location.z-=bottom
for obj in loaded.objects:
 if obj and obj not in ki:bpy.data.objects.remove(obj,do_unlink=True)
studio(reference)
render(reference,'ki5-pontiac-reference',(-5,-7,3.6),(0,0,.72),6.25)

comparison=bpy.data.scenes.new('03 | matched T2 and KI5 comparison');studio(comparison)
copy=combined.copy();copy.data=combined.data;comparison.collection.objects.link(copy);copy.location.x=-2.4
for original in ki:
 copy=original.copy();copy.data=original.data;comparison.collection.objects.link(copy);copy.location+=Vector((2.5,-.55,0))
render(comparison,'t2-and-ki5-comparison',(7,-12,7),(0,0,1),12.5,1900,1200)

# Before/after comparison uses the same geometry, camera and lighting.
before=bpy.data.scenes.new('04 | previously shipped T2 material');studio(before)
copy=combined.copy();copy.data=combined.data.copy();before.collection.objects.link(copy);copy.data.materials.clear();copy.data.materials.append(current)
for face in copy.data.polygons:face.material_index=0
render(before,'t2-current-front',(-5,-7,3.6),(0,0,1.15),6.6)

bpy.context.window.scene=comparison
comparison['review_scope']='Blender-only texture/geometry comparison, not a PZ shader or game verification. No installed files changed.'
comparison['ki5_reference']='Local KI5 1977 Pontiac Firebird, original geometry/textures, private read-only comparison.'
for s in bpy.data.scenes:
 for area in bpy.context.screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.shading.type='MATERIAL'
# FBXs carry unused authoring PSD paths from the creator's workstation. Purge
# unreferenced import materials/images before packing the actual local PNGs.
bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'T2_KI5_Material_Comparison_REVIEW.blend'))
assert all(sha(Path(p))==h for p,h in protected.items())
report=dict(scope='Blender-only review; no game test or deployment',ki5_source=str(KI5),ki5_reference_parts=len(ki),
 candidate_face_roles=dict(counts),normal_audit=normal_audit,protected_files=len(protected),protected_files_unchanged=True,
 source_ready_sha256=protected[str(source)],candidate_albedo_sha256=sha(OUT/'T2_Proposed_Albedo_2k.png'),
 material_changes=['Blue-grey gradient glazing','Lighter graphite guards','One shared procedural tire/hub palette for all axles','Baked multiscale paint patina and restrained scuffing'],
 render_method='Identical Standard color management and diffuse/PBR studio for T2 and KI5. Candidate color variation baked into existing 2K UVs; no added geometry.',
 limitations=['Cannot certify native glass visibility or lighting from Blender renders','KI5 custom damn_vehicle_shader is not executed in Blender'])
(EVIDENCE/'review.json').write_text(json.dumps(report,indent=2)+'\n')
print('BLENDER_MATERIAL_COMPARISON_COMPLETE',flush=True)
