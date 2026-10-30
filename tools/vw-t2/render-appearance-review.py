"""Texture-focused Blender comparison at Deck resolution; not a game capture.
READY.blend --python THIS -- OUTPUT BEFORE_STANDARD_PNG AFTER_STANDARD_PNG
Uses stepped diffuse lighting, with studio reflections and PBR detail disabled.
"""
from pathlib import Path
import bpy,sys,math
from mathutils import Vector
out,before,after=map(Path,sys.argv[sys.argv.index('--')+1:]);out.mkdir(parents=True,exist_ok=True)
s=bpy.context.scene;s.frame_set(51);s.view_layers[0].update()
objects=[o for o in s.objects if o.type=='MESH' and o.name.startswith('T2_')]
material=bpy.data.materials.new('Review | stepped diffuse texture only');material.use_nodes=True
n=material.node_tree.nodes;l=material.node_tree.links;n.clear()
output=n.new('ShaderNodeOutputMaterial');emit=n.new('ShaderNodeEmission');l.new(emit.outputs[0],output.inputs['Surface'])
uv=n.new('ShaderNodeUVMap');uv.uv_map='GameUV';tex=n.new('ShaderNodeTexImage');tex.interpolation='Linear';l.new(uv.outputs[0],tex.inputs['Vector'])
geo=n.new('ShaderNodeNewGeometry');dot=n.new('ShaderNodeVectorMath');dot.operation='DOT_PRODUCT';dot.inputs[1].default_value=Vector((-.4,-.6,.8)).normalized();l.new(geo.outputs['Normal'],dot.inputs[0])
def math_node(operation,value,other=None):
 node=n.new('ShaderNodeMath');node.operation=operation;l.new(value,node.inputs[0])
 if other is not None:node.inputs[1].default_value=other
 return node.outputs[0]
light=math_node('MAXIMUM',dot.outputs['Value'],0);light=math_node('MULTIPLY',light,3)
light=math_node('CEIL',light);light=math_node('DIVIDE',light,3)
light=math_node('MULTIPLY',light,.55);light=math_node('ADD',light,.45)
mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1
l.new(tex.outputs['Color'],mix.inputs[1]);l.new(light,mix.inputs[2]);l.new(mix.outputs[0],emit.inputs['Color'])
for obj in objects:
 obj.data.materials.clear();obj.data.materials.append(material)
 for p in obj.data.polygons:p.material_index=0
for obj in s.objects:
 if obj.type=='MESH' and obj not in objects:obj.hide_render=True
s.world=bpy.data.worlds.new('Review neutral background');s.world.use_nodes=True
s.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.16,.17,.18,1)
s.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.7
s.camera=next(o for o in s.objects if o.type=='CAMERA')
s.camera.location=(-6,7,4.4)
s.camera.rotation_euler=(Vector((0,0,1.25))-s.camera.location).to_track_quat('-Z','Y').to_euler()
s.camera.data.type='ORTHO';s.camera.data.ortho_scale=8.0
s.view_settings.view_transform='Standard';s.view_settings.look='None';s.view_settings.exposure=0;s.view_settings.gamma=1
s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=8;s.cycles.use_denoising=False
s.render.resolution_x=1280;s.render.resolution_y=800;s.render.resolution_percentage=100;s.render.film_transparent=False
for name,path in [('before',before),('after',after)]:
 image=bpy.data.images.load(str(path.resolve()),check_existing=False);image.colorspace_settings.name='sRGB';tex.image=image
 s.render.filepath=str(out/(name+'-stepped-preview.png'));bpy.ops.render.render(write_still=True)
print('TEXTURE_PREVIEWS_READY',out,flush=True)
