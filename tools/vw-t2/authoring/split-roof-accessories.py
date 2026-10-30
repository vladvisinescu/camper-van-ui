"""Optional individual roof models and UV ownership for code-side equipment masks.

Background Blender READY.blend --python THIS -- ASSET_DIRECTORY
Alternatives to the merged roof model; never draw both sets together.
"""
from pathlib import Path
from collections import defaultdict
import gzip,hashlib,json,sys
import bpy
from mathutils import Matrix,Vector

out=Path(sys.argv[sys.argv.index('--')+1]).resolve();assert not (out/'accessories.json').exists()
sys.path.insert(0,str(Path(__file__).resolve().parent.parent))
from fbx_normals import normalize_native_normals
rigs=json.loads((out/'rigs.json').read_text());atlas=json.loads((out/'atlas.json').read_text())
owners=atlas['owners'];roof=bpy.data.objects['T2_RoofEquipment'];mapping=rigs['vertex_owners'][roof.name]
centers={}
for oi in set(mapping):
    points=[v.co for v in roof.data.vertices if mapping[v.index]==oi]
    centers[oi]=sum(points,Vector())/len(points)
def classify(oi):
    name=owners[oi]['source']
    if name.startswith(('Generator |','portable_generator')):return 'T2_Generator'
    if name.startswith(('Jerrycan |','metal_jerrycan')):return 'T2_Jerrycan'
    if name.startswith(('LPG |','small_lpg')):return 'T2_LPG'
    if name.startswith(('Case |','Custom cooler')):return 'T2_Stowage'
    if name.startswith('Compact antenna |'):return 'T2_Antenna'
    if name.startswith('Work light |'):return 'T2_WorkLight'
    if name.startswith('Cargo ratchet |'):return 'T2_Jerrycan' if centers[oi].y>1 else 'T2_Stowage'
    return 'T2_RoofRack'
groups=defaultdict(list)
for face in roof.data.polygons:groups[classify(mapping[face.vertices[0]])].append(face.index)
height=rigs['axle_origin_z_m'];A=Matrix(((-10,0,0,0),(0,-10,0,0),(0,0,10,-height*10),(0,0,0,1)))
scene=bpy.data.scenes.new('T2 optional roof export');bpy.context.window.scene=scene;records=[]
for name,indices in groups.items():
    vertices=[];faces=[];uvs=[];normals=[];lookup={}
    for index in indices:
        p=roof.data.polygons[index];face=[]
        for li in p.loop_indices:
            vi=roof.data.loops[li].vertex_index
            if vi not in lookup:lookup[vi]=len(vertices);vertices.append(A@roof.data.vertices[vi].co)
            face.append(lookup[vi]);uv=roof.data.uv_layers[0].data[li].uv;uvs.append((uv.x,1-uv.y))
            n=roof.data.corner_normals[li].vector;normals.extend((-n.x,n.z,n.y))
        faces.append(face)
    me=bpy.data.meshes.new(name);me.from_pydata(vertices,[],faces);me.update();uv=me.uv_layers.new(name='GameUV')
    for item,value in zip(uv.data,uvs):item.uv=value
    for p in me.polygons:p.use_smooth=True
    me.materials.append(bpy.data.materials['T2 atlas | opaque PBR'])
    obj=bpy.data.objects.new(name,me);scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj;obj.select_set(True)
    path=out/'models'/(name+'.fbx')
    bpy.ops.export_scene.fbx(filepath=str(path),use_selection=True,object_types={'MESH'},global_scale=.01,
        apply_unit_scale=False,apply_scale_options='FBX_SCALE_NONE',bake_space_transform=True,
        axis_forward='-Z',axis_up='Y',add_leaf_bones=False,bake_anim=False)
    normalize_native_normals(path,normals);me.calc_loop_triangles()
    records.append(dict(name=name,path=str(path.relative_to(out)),sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
        triangles=len(me.loop_triangles),source_part=roof.name,animation=None,texture='textures/T2_Albedo_4k.png',
        replaces_merged_roof=True,source_owners=sorted({owners[mapping[roof.data.polygons[i].vertices[0]]]['source'] for i in indices})))
    bpy.data.objects.remove(obj,do_unlink=True)
assert sum(r['triangles'] for r in records)==next(r['triangles'] for r in rigs['parts'] if r['name']==roof.name)
report=dict(scope='Optional non-overlapping roof alternatives; use all seven OR merged T2_RoofEquipment',
            parts=records,merged_replaced='T2_RoofEquipment',same_total_triangles=True)
(out/'accessories.json').write_text(json.dumps(report,indent=2)+'\n')
exports=json.loads((out/'exports.json').read_text());exports['assets']+=records
exports['optional_roof_parts']=[r['name'] for r in records]
(out/'exports.json').write_text(json.dumps(exports,indent=2)+'\n')
# Exact prepared UV triangles enable shader-mask authoring without reopening Blender.
uv_records=[]
for part in rigs['parts']:
    obj=bpy.data.objects[part['name']];ids=rigs['vertex_owners'][part['name']]
    for face in obj.data.polygons:
        oi=ids[face.vertices[0]]
        uv_records.append([part['name'],oi,obj.data.attributes['SourceUVRegion'].data[face.index].value,
                           [[round(v,8) for v in obj.data.uv_layers[0].data[li].uv] for li in face.loop_indices]])
with gzip.open(out/'uv-ownership.json.gz','wt') as f:
    json.dump(dict(uv_space='standard Blender/PNG UV; native FBX V is preflipped',
        row_fields=['part','owner_index','original_uv_region','uv_triangle'],owners=owners,triangles=uv_records),f,separators=(',',':'))
print('OPTIONAL_ROOF_PARTS',len(records),'UV triangles',len(uv_records))
