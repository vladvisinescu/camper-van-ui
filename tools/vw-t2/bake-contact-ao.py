"""Bake short-range AO to the existing T2 UV layout, without changing meshes.
Background Blender READY.blend --python THIS -- OUTPUT_DIRECTORY.
Rigid/moving parts are isolated to avoid baking closed-door shadows onto the body.
"""
from pathlib import Path
import bpy,json,sys,hashlib
assert bpy.app.background
out=Path(sys.argv[sys.argv.index('--')+1]).resolve();out.mkdir(parents=True,exist_ok=True)
s=bpy.context.scene;s.frame_set(51);s.view_layers[0].update()
meshes=[o for o in s.objects if o.type=='MESH' and o.name.startswith('T2_')]
assert len(meshes)==20
image=bpy.data.images.new('T2 short-range contact AO',width=4096,height=4096,alpha=True,is_data=True)
image.generated_color=(1,1,1,1)
s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=32;s.render.bake.margin=4
s.render.bake.use_clear=False;s.render.bake.use_selected_to_active=False
# AO is purely local contact shading; it excludes studio lighting and large
# directional cast shadows. The sole runtime output is the optional texture.
materials={m for obj in meshes for m in obj.data.materials}
for material in materials:
    nodes,links=material.node_tree.nodes,material.node_tree.links
    output=next(n for n in nodes if n.type=='OUTPUT_MATERIAL')
    ao=nodes.new('ShaderNodeAmbientOcclusion');ao.samples=32;ao.inside=False;ao.only_local=False
    ao.inputs['Distance'].default_value=.12
    emission=nodes.new('ShaderNodeEmission');links.new(ao.outputs['Color'],emission.inputs['Color']);links.new(emission.outputs[0],output.inputs['Surface'])
    target=nodes.new('ShaderNodeTexImage');target.image=image;nodes.active=target
for obj in meshes:
    obj.data.uv_layers.active=obj.data.uv_layers['GameUV'];obj.data.uv_layers['GameUV'].active_render=True
static=['T2_Body','T2_ExteriorEquipment','T2_RoofEquipment']
groups=[static]+[[o.name] for o in meshes if o.name not in static and not o.name.startswith('T2_Glass')]
groups=[g for g in groups if not g[0].startswith(('T2_Wheel','T2_Awning'))]
for obj in s.objects:
    if obj.type=='MESH' and obj not in meshes:obj.hide_render=True
for group in groups:
    for obj in meshes:obj.hide_render=obj.name not in group;obj.select_set(obj.name in group)
    bpy.context.view_layer.objects.active=bpy.data.objects[group[0]]
    print('AO_GROUP',group,flush=True)
    bpy.ops.object.bake(type='EMIT')
image.filepath_raw=str(out/'T2_ContactAO_4k.png');image.file_format='PNG';image.save()
(out/'ao-bake.json').write_text(json.dumps(dict(source_ready_sha256=hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),
    distance_m=.12,samples=32,size=4096,groups=groups,glass_excluded=True,
    cross_motion_shadows=False,geometry_modified=False,lighting_baked=False),indent=2)+'\n')
print('AO_BAKE_COMPLETE',image.filepath_raw,flush=True)
