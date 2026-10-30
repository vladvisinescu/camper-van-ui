"""Create a separate optimized T2 source scene from the accepted master.

Background Blender APPROVED.blend --python THIS -- INSPECTION.json FRESH_OUTPUT
No game code, installation, or master writes. Stage 1 of the offline asset pack.
"""
from pathlib import Path
from collections import defaultdict
import hashlib,json,math,sys
import bpy,bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

inspection,out=map(Path,sys.argv[sys.argv.index('--')+1:]);out=out.resolve()
assert bpy.app.background and not out.exists();out.mkdir(parents=True)
for name in ('textures','models','reference'): (out/name).mkdir()
master=Path(bpy.data.filepath);master_sha=hashlib.sha256(master.read_bytes()).hexdigest()
assert master_sha=='8fb14c8af29d02ad91f640d76c02752d6062f877b1ba7619447af6bcd331b539'
inventory=json.loads(inspection.read_text());source_scene=bpy.context.scene
source_scene.name='Accepted reference | read only';source_scene.frame_set(1);bpy.context.view_layer.update()
source=next(o for o in source_scene.objects if o.get('source_creator')=='TheoClarke')
stage=bpy.data.scenes.new('T2 | prepared asset source')
stage.world=source_scene.world
prepared=bpy.data.collections.new('T2 | prepared parts');stage.collection.children.link(prepared)
for o in source_scene.objects:
    if o.type in {'LIGHT','CAMERA'} or o.name=='Studio floor':
        copy=o.copy();stage.collection.objects.link(copy)
stage.camera=next(o for o in stage.objects if o.type=='CAMERA' and o.name.startswith('Camp side | rear overall'))
stage.render.engine=source_scene.render.engine
stage.render.resolution_x=1500;stage.render.resolution_y=1100;stage.render.resolution_percentage=100
stage.cycles.samples=24;stage.cycles.use_denoising=True
stage.view_settings.view_transform=source_scene.view_settings.view_transform
stage.view_settings.look=source_scene.view_settings.look
stage.view_settings.exposure=source_scene.view_settings.exposure
stage.view_settings.gamma=source_scene.view_settings.gamma
regions={p:r['id'] for r in inventory['uv_regions'] for p in r['faces']}
islands={p:i for i,r in enumerate(inventory['geometry_islands']) for p in r['faces']}
wheel_islands={}
for i,r in enumerate(inventory['geometry_islands']):
    lo,hi=r['bounds']
    if hi[2]<.7 and lo[2]<.01 and hi[0]-lo[0]<.3 and hi[1]-lo[1]>.6:
        side='Left' if lo[0]>0 else 'Right';axle='Rear' if lo[1]>0 else 'Front'
        wheel_islands[i]='Wheel'+axle+side
assert len(wheel_islands)==4
glass_roles={22877:('GlassFrontLeft','DoorFrontLeft'),14301:('GlassFrontRight','DoorFrontRight'),
  25441:('GlassMiddleLeft','Fixed'),14479:('GlassMiddleRight','SlidingRight'),
  23383:('GlassRearLeft','Fixed'),14251:('GlassRearRight','Fixed'),
  18373:('GlassWindshield','Fixed'),16545:('GlassRearHatch','RearHatch')}
explicit={14723:'DoorFrontRight',25681:'DoorFrontLeft',14871:'SlidingRight'}
side_regions={16809:-1,22905:1,13563:-1,29119:1}
source_points=[source.matrix_world@v.co for v in source.data.vertices]

def source_role(poly):
    region=regions[poly.index]
    if islands[poly.index] in wheel_islands:return wheel_islands[islands[poly.index]],'Wheel'
    if region in glass_roles:return glass_roles[region][0],glass_roles[region][1]
    if region in explicit:return explicit[region],explicit[region]
    pts=[source_points[i] for i in poly.vertices];center=sum(pts,Vector())/len(pts)
    if region in side_regions:
        side=side_regions[region]
        if center.y<-.74:return ('DoorFrontLeft' if side>0 else 'DoorFrontRight',)*2
        if side<0 and center.y<.495:return 'SlidingRight','SlidingRight'
    if region==23845:return 'RearHatch','RearHatch'
    if islands[poly.index]!=23 and abs(center.x)>.82 and -1.94<center.y<-.74 and center.z>.4:
        role='DoorFrontLeft' if center.x>0 else 'DoorFrontRight';return role,role
    if center.x<-.82 and -.70<center.y<.49 and .98<center.z<1.13:return 'SlidingRight','SlidingRight'
    return 'Body','Fixed'

def mesh_subset(name,original,ids):
    m=original.data;verts=[];faces=[];normals=[];uvs=[[] for _ in m.uv_layers];lookup={}
    rotation=original.matrix_world.inverted().transposed().to_3x3()
    for index in ids:
        p=m.polygons[index];face=[]
        for li in p.loop_indices:
            vi=m.loops[li].vertex_index
            if vi not in lookup:lookup[vi]=len(verts);verts.append(original.matrix_world@m.vertices[vi].co)
            face.append(lookup[vi]);normals.append((rotation@m.corner_normals[li].vector).normalized())
            for j,layer in enumerate(m.uv_layers):uvs[j].append(layer.data[li].uv.copy())
        faces.append(face)
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    semantic=me.attributes.new('SourceUVRegion','INT','FACE')
    for item,index in zip(semantic.data,ids):item.value=regions[index]
    for j,values in enumerate(uvs):
        uv=me.uv_layers.new(name='SourceUV' if j==0 else 'OriginalLightmap')
        for item,value in zip(uv.data,values):item.uv=value
    for p in me.polygons:p.use_smooth=True
    me.normals_split_custom_set(normals)
    me.materials.append(m.materials[0]);obj=bpy.data.objects.new(name,me);prepared.objects.link(obj)
    return obj

source_parts=defaultdict(list)
for p in source.data.polygons:source_parts[source_role(p)].append(p.index)
ownership=[]
for (part,motion),ids in source_parts.items():
    obj=mesh_subset('T2 source | '+part,source,ids)
    obj['part']=part;obj['motion']=motion;obj['source_object']=source.name
    obj['source_faces']=ids
    ownership.append(dict(part=part,motion=motion,faces=ids))
assert sum(len(r['faces']) for r in ownership)==len(source.data.polygons)
assert len(set(i for r in ownership for i in r['faces']))==len(source.data.polygons)

def boxcenter(o):
    return sum((o.matrix_world@Vector(p) for p in o.bound_box),Vector())/8
def attachment_role(o):
    c=boxcenter(o);side=1 if c.x>0 else -1;n=o.name
    if n.startswith('Side ') and o.get('side_only'):
        if 'section 1' in n:return 'DoorFrontLeft' if side>0 else 'DoorFrontRight'
        if side<0 and 'section 2' in n:return 'SlidingRight'
    if n.startswith('Window ') and n.split()[1].isdigit():
        rid=int(n.split()[1])
        if rid in glass_roles:
            return glass_roles[rid][1]
    if n.startswith('Window guard |') and c.x<0 and -.70<c.y<.49:
        return 'SlidingRight'
    if any(k in n for k in ('Side plating |','Finish | armor fastener','Finish | sparse rust')):
        return 'SplitFixings'
    return 'Fixed'

object_records=[];deformation={};source_scene.frame_set(1);bpy.context.view_layer.update()
for original in list(source_scene.objects):
    if original.type!='MESH' or original==source or any(c.name.startswith('90 |') for c in original.users_collection):continue
    # Only cloth needs its deployed area for useful texture resolution.
    cloth=original.name=='Awning | unrolling woven canopy'
    if cloth:source_scene.frame_set(50);bpy.context.view_layer.update()
    dep=bpy.context.evaluated_depsgraph_get();e=original.evaluated_get(dep)
    me=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=dep)
    obj=bpy.data.objects.new('T2 kit | '+original.name,me);prepared.objects.link(obj)
    obj.matrix_world=e.matrix_world.copy()
    for j,layer in enumerate(me.uv_layers):layer.name='SourceUV' if j==0 else 'OriginalUV'+str(j)
    role=attachment_role(original)
    obj['part']='Kit' if role in ('Fixed','SplitFixings') else role+'Kit'
    obj['motion']=role;obj['source_object']=original.name
    if original.name.startswith('Awning detail |') or original.name in {
      'Awning | outer roll bar','Awning | hanging outer hem'}:obj['motion']='AwningRail';obj['part']='Awning'
    if original.name.startswith('Awning |') and (' arm ' in original.name or 'hinge cap' in original.name):
        obj['motion']='AwningRigid';obj['part']='Awning'
    if cloth:obj['motion']='AwningCloth';obj['part']='Awning';deformation[obj.name]=dict(deployed=[list(v.co) for v in me.vertices])
    object_records.append(dict(name=obj.name,source=original.name,motion=obj['motion']))
    if cloth:
        source_scene.frame_set(1);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get()
        e=original.evaluated_get(dep);rest=e.to_mesh()
        assert len(rest.vertices)==len(me.vertices)
        deformation[obj.name]['stowed']=[list(v.co) for v in rest.vertices];e.to_mesh_clear()

# Split batched washers/rust/side fixings by each polygon's semantic location.
for obj in list(prepared.objects):
    if obj.get('motion')!='SplitFixings':continue
    groups=defaultdict(list)
    for p in obj.data.polygons:
        c=obj.matrix_world@p.center
        if c.y<-.74:role='DoorFrontLeft' if c.x>0 else 'DoorFrontRight'
        elif c.x<0 and c.y<.495:role='SlidingRight'
        else:role='Fixed'
        groups[role].append(p.index)
    # Subsets retain every custom attribute (notably decal alpha) via BMesh.
    for role,ids in groups.items():
        bm=bmesh.new();bm.from_mesh(obj.data);bm.faces.ensure_lookup_table()
        keep=set(ids);bmesh.ops.delete(bm,geom=[p for p in bm.faces if p.index not in keep],context='FACES')
        me=bpy.data.meshes.new(obj.name+' '+role);bm.to_mesh(me);bm.free();me.update()
        for mat in obj.data.materials:me.materials.append(mat)
        child=bpy.data.objects.new(obj.name+' | '+role,me);prepared.objects.link(child);child.matrix_world=obj.matrix_world.copy()
        child['part']='Kit' if role=='Fixed' else role+'Kit';child['motion']=role;child['source_object']=obj['source_object']
    bpy.data.objects.remove(obj,do_unlink=True)

def reduce(obj):
    old=obj.data;old.calc_loop_triangles();before=len(old.loop_triangles)
    if obj.get('motion')=='AwningCloth' or before<80:return dict(before=before,after=before,error_m=0)
    # Preserve UV/paint boundaries and original custom-normal field.
    tris=list(old.loop_triangles)
    tree=BVHTree.FromPolygons([v.co for v in old.vertices],[tuple(t.vertices) for t in tris],all_triangles=True)
    reference=[([old.vertices[i].co.copy() for i in t.vertices],
                [old.corner_normals[li].vector.copy() for li in t.loops]) for t in tris]
    me=old.copy();obj.data=me
    bm=bmesh.new();bm.from_mesh(me)
    angle=.25 if obj.get('source_object')==source.name else 2
    bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(angle),use_dissolve_boundaries=False,
                            verts=list(bm.verts),edges=list(bm.edges),delimit={'UV','MATERIAL','SHARP'})
    bm.to_mesh(me);bm.free();me.update()
    if original_name:=obj.get('source_object'):
        ratio=.45 if original_name=='small_lpg_tank' else (.65 if original_name=='portable_generator' else 1)
        if ratio<1:
            modifier=obj.modifiers.new('Derived prop detail reduction','DECIMATE');modifier.ratio=ratio
            modifier.use_collapse_triangulate=True
            bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get()
            e=obj.evaluated_get(dep);new=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=dep)
            obj.modifiers.clear();obj.data=new;me=new
    normals=[];maximum=0
    for p in me.polygons:
        for li in p.loop_indices:
            point=me.vertices[me.loops[li].vertex_index].co
            query=point.lerp(p.center,.00001)
            hit,normal,index,distance=tree.find_nearest(query)
            maximum=max(maximum,distance)
            positions,ns=reference[index]
            value=barycentric_transform(hit,*positions,*ns)
            normals.append(value.normalized() if value.length>.5 else normal)
    for p in me.polygons:p.use_smooth=True
    me.normals_split_custom_set(normals);me.calc_loop_triangles()
    error_limit=.008 if obj.get('source_object') in ('small_lpg_tank','portable_generator') else .001
    assert maximum<error_limit,(obj.name,maximum)
    return dict(before=before,after=len(me.loop_triangles),error_m=maximum)

bpy.context.window.scene=stage;bpy.context.view_layer.update()
reductions=[]
for obj in prepared.objects:
    row=reduce(obj);reductions.append(dict(name=obj.name,**row))
    print('REDUCED',obj.name,row,flush=True)

# Freeze material coordinates explicitly before later part joins/atlas creation.
proxies=bpy.data.collections.new('T2 | bake coordinate references');stage.collection.children.link(proxies)
for obj in prepared.objects:
    proxy=bpy.data.objects.new('Bake coordinates | '+obj.name,None);proxies.objects.link(proxy);proxy.matrix_world=obj.matrix_world.copy()
    lo=Vector([min(v.co[i] for v in obj.data.vertices) for i in range(3)])
    hi=Vector([max(v.co[i] for v in obj.data.vertices) for i in range(3)])
    for index,old in enumerate(list(obj.data.materials)):
        if not old:continue
        mat=old.copy();mat.name='Bake | '+obj.name+' | '+str(index);obj.data.materials[index]=mat
        nodes,links=mat.node_tree.nodes,mat.node_tree.links
        uv=nodes.new('ShaderNodeUVMap');uv.uv_map='SourceUV'
        coords=nodes.new('ShaderNodeTexCoord');coords.object=proxy
        normalize=nodes.new('ShaderNodeVectorMath');normalize.operation='SUBTRACT';normalize.inputs[1].default_value=lo
        scale=nodes.new('ShaderNodeVectorMath');scale.operation='MULTIPLY'
        scale.inputs[1].default_value=[1/max(hi[i]-lo[i],.000001) for i in range(3)]
        links.new(coords.outputs['Object'],normalize.inputs[0]);links.new(normalize.outputs[0],scale.inputs[0])
        for node in list(nodes):
            if node.type=='TEX_COORD' and node!=coords:
                for link in list(node.outputs['Object'].links):links.new(coords.outputs['Object'],link.to_socket)
                for link in list(node.outputs['Generated'].links):links.new(scale.outputs[0],link.to_socket)
                for link in list(node.outputs['UV'].links):links.new(uv.outputs['UV'],link.to_socket)
            elif node.type=='UVMAP':node.uv_map='SourceUV'
            elif node.type=='TEX_IMAGE' and not node.inputs['Vector'].is_linked:
                links.new(uv.outputs['UV'],node.inputs['Vector'])
            elif node.type in ('TEX_NOISE','TEX_VORONOI') and not node.inputs['Vector'].is_linked:
                links.new(scale.outputs[0],node.inputs['Vector'])
            elif node.type=='NORMAL_MAP':node.uv_map='SourceUV'
        mat['source_material']=old.name
        mat['surface_kind']='alpha' if 'localized coarse rust' in old.name else 'opaque'
    obj['bake_uv_ready']=True

source_scene.frame_set(1);stage.frame_set(1)
report=dict(scope='Derived offline asset preparation, not installed/native accepted',master=str(master),master_sha256=master_sha,
            source_face_partitions=ownership,wheels=[dict(role=role,bounds=inventory['geometry_islands'][i]['bounds']) for i,role in wheel_islands.items()],
            glass=[dict(region=k,part=v[0],motion=v[1]) for k,v in glass_roles.items()],
            reductions=reductions,before_triangles=sum(r['before'] for r in reductions),
            after_triangles=sum(r['after'] for r in reductions),deformation=deformation,
            door_pivots_m={'DoorFrontLeft':[.865,-1.75,1.1],'DoorFrontRight':[-.865,-1.75,1.1],
                           'SlidingRight':[-.85,-.12,1.0],'RearHatch':[0,1.96,1.74]})
(out/'preparation.json').write_text(json.dumps(report,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'T2_Prepared_Bake.blend'))
assert hashlib.sha256(master.read_bytes()).hexdigest()==master_sha
print('PREPARED',report['before_triangles'],report['after_triangles'])
