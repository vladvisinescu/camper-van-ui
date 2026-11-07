"""Bake one shared atlas for the derived T2 while retaining semantic ownership.

Background Blender T2_Prepared_Bake.blend --python THIS -- ASSET_DIRECTORY
Unlit albedo, alpha, roughness, metallic, tangent normals and semantic IDs.
"""
from pathlib import Path
import json,math,sys
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

out=Path(sys.argv[sys.argv.index('--')+1]).resolve()
assert not (out/'T2_Atlased.blend').exists()
scene=bpy.data.scenes['T2 | prepared asset source'];bpy.context.window.scene=scene
collection=bpy.data.collections['T2 | prepared parts'];objects=list(collection.objects)
source_scene=bpy.data.scenes['Accepted reference | read only']
source=next(o for o in source_scene.objects if o.get('source_creator')=='TheoClarke')
inventory=json.loads((out.parent/'game-source-inspection.json').read_text())
regions={i:r['id'] for r in inventory['uv_regions'] for i in r['faces']}
tree=BVHTree.FromPolygons([source.matrix_world@v.co for v in source.data.vertices],
                         [tuple(p.vertices) for p in source.data.polygons])
palette={'Paint':(32,32,32),'Armor':(64,64,64),'Metal':(96,96,96),
 'Rubber':(128,128,128),'Cloth':(160,160,160),'Glass':(32,160,224),
 'Wheel':(32,224,96),'HeadlightLeft':(224,224,32),'HeadlightRight':(192,192,32),
 'FrontSignalLeft':(224,128,32),'FrontSignalRight':(192,96,32),
 'RearLampLeft':(224,32,32),'RearLampRight':(192,32,64),
 'Equipment':(160,96,192),'Decal':(96,48,16)}
lamp_regions={9115:'HeadlightLeft',5490:'HeadlightRight',8533:'FrontSignalLeft',
              4512:'FrontSignalRight',32252:'RearLampLeft',21306:'RearLampRight'}
def surface(obj,p):
    if obj['part'].startswith('Glass'):return 'Glass'
    if obj['part'].startswith('Wheel'):return 'Wheel'
    mat=obj.data.materials[p.material_index]
    old=mat.get('source_material','')
    if 'TheoClarke' in old:
        region=obj.data.attributes['SourceUVRegion'].data[p.index].value
        return lamp_regions.get(region,'Paint')
    if 'localized coarse rust' in old:return 'Decal'
    if 'blue_metal_plate' in old:return 'Armor'
    if any(word in old.lower() for word in ('rubber','seal')):return 'Rubber'
    if any(word in old.lower() for word in ('webbing','woven','fabric')):return 'Cloth'
    if any(word in old.lower() for word in ('steel','zinc','reflector')):return 'Metal'
    return 'Equipment'

owners=[];parts=sorted(set(o['part'] for o in objects));motions=sorted(set(o['motion'] for o in objects))
for oi,obj in enumerate(objects):
    owners.append(dict(name=obj.name,source=obj['source_object'],part=obj['part'],motion=obj['motion'],
                       matrix=[list(r) for r in obj.matrix_world]))
    me=obj.data
    for name,value in [('T2Owner',oi),('T2Part',parts.index(obj['part'])),('T2Motion',motions.index(obj['motion']))]:
        a=me.attributes.new(name,'INT','FACE')
        for item in a.data:item.value=value
    a=me.color_attributes.new(name='T2SurfaceRole',type='FLOAT_COLOR',domain='CORNER')
    for p in me.polygons:
        color=palette[surface(obj,p)]
        for li in p.loop_indices:a.data[li].color=(*[v/255 for v in color],1)
    if not me.uv_layers:me.uv_layers.new(name='SourceUV')
    # Force all old UV lookups to the preserved chart before adding a bake chart.
    for mat in me.materials:
        if not mat or not mat.use_nodes:continue
        nodes,links=mat.node_tree.nodes,mat.node_tree.links
        uv=nodes.new('ShaderNodeUVMap');uv.uv_map='SourceUV'
        for node in list(nodes):
            if node.type=='UVMAP':node.uv_map='SourceUV'
            if node.type=='TEX_COORD':
                for link in list(node.outputs['UV'].links):links.new(uv.outputs[0],link.to_socket)
    obj.select_set(True)
bpy.context.view_layer.objects.active=objects[0]
bpy.ops.object.join();obj=bpy.context.object;obj.name='T2 | shared-atlas bake mesh'
# Joining retains the attributes and coordinate proxies of each source owner.
assert {'T2Owner','T2Part','T2Motion','T2SurfaceRole'}<=set(obj.data.attributes.keys())
for layer in list(obj.data.uv_layers):
    if layer.name!='SourceUV':obj.data.uv_layers.remove(layer)
game_uv=obj.data.uv_layers.new(name='GameUV');obj.data.uv_layers.active=game_uv
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0015,area_weight=1.0,
                         correct_aspect=True,scale_to_bounds=True)
bpy.ops.object.mode_set(mode='OBJECT')
# Edit-mode packing rebuilds CustomData; reacquire the RNA layer by name.
# A retained UV pointer can alias an unrelated attribute after the mode switch.
game_uv=obj.data.uv_layers['GameUV']
game_uv.active_render=True
assert all(-1e-5<=c<=1.00001 for item in game_uv.data for c in item.uv)

if '--uv-repack' in sys.argv:
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
    from atlas_repack import repack
    config_path=Path(sys.argv[sys.argv.index('--uv-repack')+1]).resolve()
    repack(obj,owners,config_path,out)
    game_uv=obj.data.uv_layers['GameUV'];game_uv.active_render=True
    for mat in obj.data.materials:
        for node in mat.node_tree.nodes:
            if node.type=='NORMAL_MAP':node.uv_map='SourceUV'

materials=list(obj.data.materials);sources={};outputs={};targets={}
for mat in materials:
    nodes,links=mat.node_tree.nodes,mat.node_tree.links
    bs=next((n for n in nodes if n.type=='BSDF_PRINCIPLED'),None)
    assert bs,mat.name
    output=next(n for n in nodes if n.type=='OUTPUT_MATERIAL')
    sources[mat.name]=bs;outputs[mat.name]=output
    target=nodes.new('ShaderNodeTexImage');target.name='T2 atlas bake target';targets[mat.name]=target
    nodes.active=target
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=1
scene.render.bake.margin=8;scene.render.bake.use_clear=True;scene.render.bake.use_selected_to_active=False
scene.render.bake.normal_space='TANGENT'
paths={};temporary=[]
for channel,socket in [('Albedo','Base Color'),('Roughness','Roughness'),('Metallic','Metallic'),('Opacity','Alpha'),('SemanticID',None),('Normal',None)]:
    path=out/'textures'/('T2_'+channel+'_4k.png')
    image=bpy.data.images.new('T2 atlas | '+channel,width=4096,height=4096,alpha=True,is_data=channel!='Albedo')
    image.generated_color=(0,0,0,0)
    for mat in materials:
        nodes,links=mat.node_tree.nodes,mat.node_tree.links;bs=sources[mat.name];output=outputs[mat.name]
        target=targets[mat.name];target.image=image;nodes.active=target
        if channel=='Normal':links.new(bs.outputs['BSDF'],output.inputs['Surface'])
        else:
            emission=nodes.new('ShaderNodeEmission');temporary.append((mat,emission))
            if channel=='SemanticID':
                attribute=nodes.new('ShaderNodeVertexColor');attribute.layer_name='T2SurfaceRole'
                temporary.append((mat,attribute));links.new(attribute.outputs['Color'],emission.inputs['Color'])
            else:
                value=bs.inputs[socket]
                if value.is_linked:links.new(value.links[0].from_socket,emission.inputs['Color'])
                else:
                    data=value.default_value
                    emission.inputs['Color'].default_value=data if socket=='Base Color' else (data,data,data,1)
            links.new(emission.outputs[0],output.inputs['Surface'])
    print('BAKE_BEGIN',channel,flush=True)
    bpy.ops.object.bake(type='NORMAL' if channel=='Normal' else 'EMIT')
    image.filepath_raw=str(path);image.file_format='PNG';image.save();image.pack()
    paths[channel]=str(path)
    for mat,node in temporary:mat.node_tree.nodes.remove(node)
    temporary=[]
    print('BAKE_DONE',channel,flush=True)
for mat in materials:
    mat.node_tree.links.new(sources[mat.name].outputs['BSDF'],outputs[mat.name].inputs['Surface'])
import numpy as np
albedo=bpy.data.images['T2 atlas | Albedo'];opacity=bpy.data.images['T2 atlas | Opacity']
color=np.empty(4096*4096*4,dtype=np.float32);alpha=np.empty_like(color)
albedo.pixels.foreach_get(color);opacity.pixels.foreach_get(alpha)
color[3::4]=alpha[0::4]
albedo.pixels.foreach_set(color);albedo.save();albedo.pack()
# A downsampled albedo is supplied as a separate optional runtime quality tier.
for channel in ['Albedo','Normal','Roughness','Metallic','SemanticID']:
    original=bpy.data.images['T2 atlas | '+channel]
    small=original.copy();small.scale(2048,2048)
    small.filepath_raw=str(out/'textures'/('T2_'+channel+'_2k.png'));small.file_format='PNG';small.save();small.pack()
    small.name='T2 optional 2k | '+channel

def atlas_material(alpha):
    mat=bpy.data.materials.new('T2 atlas | '+('weathering alpha' if alpha else 'opaque PBR'))
    mat.use_nodes=True;nodes,links=mat.node_tree.nodes,mat.node_tree.links
    bs=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    uv=nodes.new('ShaderNodeUVMap');uv.uv_map='GameUV'
    for channel,socket in [('Albedo','Base Color'),('Roughness','Roughness'),('Metallic','Metallic'),('Normal',None)]:
        tex=nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images['T2 atlas | '+channel]
        links.new(uv.outputs['UV'],tex.inputs['Vector'])
        if socket:links.new(tex.outputs['Color'],bs.inputs[socket])
        else:
            normal=nodes.new('ShaderNodeNormalMap');normal.uv_map='GameUV'
            links.new(tex.outputs['Color'],normal.inputs['Color']);links.new(normal.outputs['Normal'],bs.inputs['Normal'])
        if channel=='Albedo' and alpha:links.new(tex.outputs['Alpha'],bs.inputs['Alpha'])
    return mat
new_mats=[atlas_material(False),atlas_material(True)]
old_alpha={i for i,m in enumerate(materials) if m.get('surface_kind')=='alpha'}
indices=[1 if p.material_index in old_alpha else 0 for p in obj.data.polygons]
obj.data.materials.clear()
for mat in new_mats:obj.data.materials.append(mat)
for p,index in zip(obj.data.polygons,indices):p.material_index=index
obj.data.uv_layers.active=obj.data.uv_layers['GameUV'];obj.data.uv_layers['GameUV'].active_render=True
record=dict(scope='Shared authoring PBR and semantic atlases; engine-specific masks still require code-side mapping',
            size=4096,optional_size=2048,paths=paths,owners=owners,parts=parts,motions=motions,
            palette=palette,all_owners_retained=True,uv_layer='GameUV',source_uv_layer='SourceUV',
            alpha_material_index=1,basecolor_has_no_baked_lighting=True)
(out/'atlas.json').write_text(json.dumps(record,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'T2_Atlased.blend'))
print('ATLAS_COMPLETE',len(owners),len(obj.data.polygons),flush=True)
