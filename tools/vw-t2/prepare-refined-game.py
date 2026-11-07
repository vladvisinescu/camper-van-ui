"""Adapt the approved original-body refinement to the proven native pipeline.

Run only in a background Blender copy. Original face indices are deliberately
reconstructed from exact geometry; removed overlay/body faces cannot inherit the
old index-based ownership. Existing authoring scripts remain the default path.
"""
from pathlib import Path
from collections import defaultdict
import hashlib,json,sys
import bpy
from mathutils import Vector

assert bpy.app.background
stage,dest,expected,*extra=sys.argv[sys.argv.index('--')+1:]
out=Path(dest).resolve();root=Path(__file__).resolve().parents[2]
authoring=Path(__file__).resolve().parent/'authoring'
inventory=out.parent/'game-source-inspection.json'

def replace_once(code,old,new):
    assert code.count(old)==1,(stage,old,code.count(old))
    return code.replace(old,new)

if stage=='prepare':
    assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()==expected
    source=next(o for o in bpy.context.scene.objects if o.get('source_creator')=='TheoClarke')
    old_inventory=json.loads((root/'.local/vw-t2-source/game-source-inspection.json').read_text())
    original_path=root/'.local/t2-petrol-beige-20261103/T2_Reviewed_Source.blend'
    with bpy.data.libraries.load(str(original_path),link=False) as (src,dst):dst.objects=[source.name]
    original=dst.objects[0]
    def key(mesh,poly):
        return tuple(sorted(tuple(round(c,8) for c in mesh.vertices[i].co) for i in poly.vertices))
    old_faces={key(original.data,p):p.index for p in original.data.polygons}
    mapping={p.index:old_faces[key(source.data,p)] for p in source.data.polygons}
    assert len(mapping)==len(source.data.polygons)
    new_index=defaultdict(list)
    for current,old in mapping.items():new_index[old].append(current)
    for field in ('uv_regions','geometry_islands'):
        for record in old_inventory[field]:record['faces']=[j for i in record['faces'] for j in new_index[i]]
    old_inventory['source']=str(Path(bpy.data.filepath))
    old_inventory['reindexed_from_original_geometry']=True
    inventory.parent.mkdir(parents=True,exist_ok=True)
    inventory.write_text(json.dumps(old_inventory))
    bpy.data.objects.remove(original,do_unlink=True)

    # Ungroup only shaders actually used by the approved scene, in this copy.
    area=next(a for a in bpy.context.screen.areas if a.type=='VIEW_3D')
    area.type='NODE_EDITOR';area.ui_type='ShaderNodeTree'
    used={m for o in bpy.context.scene.objects if o.type=='MESH' for m in o.data.materials if m}
    for mat in used:
        if not mat.use_nodes:continue
        if 'gently faded lighter petrol' in mat.name or 'ivory' in mat.name.lower():mat['cvui_surface_role']='Paint'
        if 'rear vents muted' in mat.name:mat['cvui_surface_role']='Metal'
        owner=next(o for o in bpy.context.scene.objects if o.type=='MESH' and mat in o.data.materials[:])
        bpy.context.view_layer.objects.active=owner
        owner.active_material_index=list(owner.data.materials).index(mat)
        space=area.spaces.active;space.shader_type='OBJECT';space.pin=True
        space.path.clear();space.path.start(mat.node_tree)
        region=next(r for r in area.regions if r.type=='WINDOW')
        for iteration in range(40):
            groups=[n for n in mat.node_tree.nodes if n.type=='GROUP']
            if not groups:break
            for n in mat.node_tree.nodes:n.select=False
            mat.node_tree.nodes.active=groups[0];groups[0].select=True
            with bpy.context.temp_override(area=area,region=region):bpy.ops.node.group_ungroup()
        output=next(n for n in mat.node_tree.nodes if n.type=='OUTPUT_MATERIAL' and n.is_active_output)
        reachable=set();pending=[output]
        while pending:
            node=pending.pop()
            if node in reachable:continue
            reachable.add(node)
            for socket in node.inputs:pending.extend(link.from_node for link in socket.links)
        for node in list(mat.node_tree.nodes):
            if node not in reachable:mat.node_tree.nodes.remove(node)
        assert sum(n.type=='BSDF_PRINCIPLED' for n in mat.node_tree.nodes)==1,mat.name
        assert not any(n.type=='GROUP' for n in mat.node_tree.nodes),mat.name
    area.type='VIEW_3D'
    script=authoring/'prepare-game-assets.py';code=script.read_text()
    code=replace_once(code,"assert master_sha=='8fb14c8af29d02ad91f640d76c02752d6062f877b1ba7619447af6bcd331b539'",f'assert master_sha=={expected!r}')
    # Preserve all material slots, original-region semantics and the point field
    # used for millimetre-scale edge rust through the evaluated inward shell.
    start=code.index('def mesh_subset(');end=code.index('\nsource_parts=',start)
    code=code[:start]+'''def mesh_subset(name,original,ids):
    m=original.data;verts=[];faces=[];normals=[];uvs=[[] for _ in m.uv_layers];lookup={};indices=[]
    rotation=original.matrix_world.inverted().transposed().to_3x3()
    for index in ids:
        p=m.polygons[index];face=[];indices.append(p.material_index)
        for li in p.loop_indices:
            vi=m.loops[li].vertex_index
            if vi not in lookup:lookup[vi]=len(verts);verts.append(original.matrix_world@m.vertices[vi].co)
            face.append(lookup[vi]);normals.append((rotation@m.corner_normals[li].vector).normalized())
            for j,layer in enumerate(m.uv_layers):uvs[j].append(layer.data[li].uv.copy())
        faces.append(face)
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    semantic=me.attributes.new('SourceUVRegion','INT','FACE')
    field=m.attributes.get('OriginalBodyRegion')
    for item,index in zip(semantic.data,ids):item.value=field.data[index].value if field else regions[index]
    for attr in m.attributes:
        if attr.name=='RefinedEdgeDistance':
            target=me.attributes.new(attr.name,'FLOAT','POINT')
            for vi,j in lookup.items():target.data[j].value=attr.data[vi].value
    for j,values in enumerate(uvs):
        uv=me.uv_layers.new(name='SourceUV' if j==0 else 'OriginalLightmap')
        for item,value in zip(uv.data,values):item.uv=value
    for mat in m.materials:me.materials.append(mat)
    for p,index in zip(me.polygons,indices):p.use_smooth=True;p.material_index=index
    me.normals_split_custom_set(normals)
    obj=bpy.data.objects.new(name,me);prepared.objects.link(obj)
    return obj
''' +code[end:]
    needle="    if n.startswith('Side ') and o.get('side_only'):"
    code=replace_once(code,needle,"""    if n.startswith('Refitted |'):
        if c.y>1.8 and c.z>1.208 and abs(c.x)<.71:return 'RearHatch'
        if abs(c.x)>.75 and -1.75<c.y<-.74 and c.z>.68:return 'DoorFrontLeft' if c.x>0 else 'DoorFrontRight'
        if c.x<-.75 and -.74<=c.y<.495:return 'SlidingRight'
        return 'Fixed'
"""+needle)
    code=replace_once(code,"    if original.type!='MESH' or original==source or any(c.name.startswith('90 |') for c in original.users_collection):continue", "    if original.type!='MESH' or original==source or original.name.startswith('Body refinement |') or any(c.name.startswith('90 |') for c in original.users_collection):continue")
    code=replace_once(code,'deployed=[list(v.co) for v in me.vertices]','deployed=[list(obj.matrix_world@v.co) for v in me.vertices]')
    code=replace_once(code,"['stowed']=[list(v.co) for v in rest.vertices]","['stowed']=[list(obj.matrix_world@v.co) for v in rest.vertices]")
    needle='# Split batched washers/rust/side fixings by each polygon\'s semantic location.'
    code=replace_once(code,needle,"""# The approved skins replace the old painted surfaces, and are not kit overlays.
source_scene.frame_set(1);bpy.context.view_layer.update()
for original in list(source_scene.objects):
    if not original.name.startswith('Body refinement |'):continue
    dep=bpy.context.evaluated_depsgraph_get();e=original.evaluated_get(dep)
    mesh=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=dep)
    temporary=bpy.data.objects.new('Refined skin evaluation',mesh);temporary.matrix_world=e.matrix_world.copy()
    fields=mesh.attributes['OriginalBodyRegion'].data;groups=defaultdict(list)
    for p in mesh.polygons:
        rid=fields[p.index].value;c=temporary.matrix_world@p.center;part='Body';motion='Fixed'
        if rid in side_regions:
            side=side_regions[rid]
            if c.y<-.74:part=motion='DoorFrontLeft' if side>0 else 'DoorFrontRight'
            elif side<0 and c.y<.495:part=motion='SlidingRight'
        if rid==23845:part=motion='RearHatch'
        groups[(part,motion)].append(p.index)
    for (part,motion),ids in groups.items():
        obj=mesh_subset('T2 source | '+original.name+' | '+part,temporary,ids)
        obj['part']=part;obj['motion']=motion;obj['source_object']=original.name
        obj['approved_refined_skin']=True
    bpy.data.objects.remove(temporary,do_unlink=True)
"""+needle)
    code=replace_once(code,"    if obj.get('motion')=='AwningCloth' or before<80:return dict(before=before,after=before,error_m=0)","    if obj.get('approved_refined_skin') or obj.get('source_object','').startswith('Refitted |') or obj.get('motion')=='AwningCloth' or before<80:return dict(before=before,after=before,error_m=0)")
    code=replace_once(code,"ratio=.45 if original_name=='small_lpg_tank' else (.65 if original_name=='portable_generator' else 1)","ratio=1 # Approved props were already reduced, measured and visually reviewed")
elif stage in {'bake','rig','export','roof','corners','verify'}:
    script=authoring/{'bake':'bake-game-atlas.py','rig':'rig-game-assets.py','export':'export-game-assets.py','roof':'split-roof-accessories.py','corners':'make-native-corner-reference.py','verify':'check-game-source.py'}[stage]
    code=script.read_text()
    if stage=='bake':
        code=replace_once(code,"    old=mat.get('source_material','')","    if mat.get('cvui_surface_role'):return mat['cvui_surface_role']\n    old=mat.get('source_material','')")
        code=code.replace("('steel','zinc','reflector')","('steel','zinc','reflector','aluminium')")
    if stage=='rig':
        # Floating-point intersections with the inward rim can leave sub-micron
        # slivers. Reject those cut fragments before constructing smooth fans.
        code=replace_once(code,"        if (tri[1][0]-tri[0][0]).cross(tri[2][0]-tri[0][0]).length>2e-12:", """        cross=(tri[1][0]-tri[0][0]).cross(tri[2][0]-tri[0][0]).length
        refined=owners[owner_by_face[index]]['source'].startswith('Body refinement |')
        if cross>2e-12 and (not refined or (cross>2e-9 and min((tri[j][0]-tri[(j+1)%3][0]).length for j in range(3))>1e-6)):
""".rstrip())
        # New skins already have their reviewed 3 mm inward solidify shell.
        # Do not add the legacy 18 mm duplicate inner skin to those owners.
        code=replace_once(code,"        if not owners[oi]['name'].startswith('T2 source |'):continue", "        if not owners[oi]['name'].startswith('T2 source |') or owners[oi]['source'].startswith('Body refinement |'):continue")
        needle="    if part=='Body':return 'T2_Body'"
        code=replace_once(code,needle,"    if name in {'Front bumper guard | continuous welded frame','Rear engine guard | continuous welded frame','Rear lamp right | continuous welded cage','Rear lamp left | continuous welded cage','Window 14251 | continuous fitted guard','Window 23383 | continuous fitted guard'}:return 'T2_Body'\n"+needle)
        code=replace_once(code,"    roof=any(name.startswith(p) for p in", "    if name in {'Window 18373 | continuous fitted guard','Headlight left | continuous welded cage','Headlight right | continuous welded cage','Indicator left | continuous welded cage','Indicator right | continuous welded cage'}:return 'T2_RoofEquipment'\n    roof=any(name.startswith(p) for p in")
        code=replace_once(code,"    assert len(splits)<65000,(name,len(splits))","    print('NATIVE_SPLITS',name,len(splits),flush=True)")
        code=replace_once(code,"report=dict(scope='Offline authored partitions and baked rigs; no native binding/game acceptance',", "assert all(r['split_vertices']<65000 for r in records),[(r['name'],r['split_vertices']) for r in records if r['split_vertices']>=65000]\nreport=dict(scope='Offline authored partitions and baked rigs; no native binding/game acceptance',")
        assert code.count('-.94')>=3 and code.count('2.075')>=3
        code=code.replace('-.94','-.84').replace('2.075','2.020')
        code=replace_once(code,"    assert all(n.vector.length>.99 for n in data.corner_normals),obj.name", """    invalid=[i for i,n in enumerate(data.corner_normals) if n.vector.length<.99]
    # Solidified edge returns can put opposing faces in one smooth normal fan.
    # Mark the affected return edges sharp, preserving the supplied vectors.
    if invalid:
        vertices={data.loops[i].vertex_index for i in invalid}
        for edge in data.edges:
            if any(i in vertices for i in edge.vertices):edge.use_edge_sharp=True
        data.normals_split_custom_set(flat)
        print('RETURN_NORMAL_FANS_REPAIRED',obj.name,len(invalid),flush=True)
    invalid=[i for i,n in enumerate(data.corner_normals) if n.vector.length<.99]
    if invalid:
        details=[dict(face=p.index,area=p.area,normal=list(p.normal),positions=[list(data.vertices[i].co) for i in p.vertices],owner=owners[owner_vertices[obj.name][p.vertices[0]]]['source']) for p in data.polygons if any(i in invalid for i in p.loop_indices)]
        (out.parent/'invalid-normals.json').write_text(json.dumps(details,indent=2))
    assert not invalid,obj.name""")
else:raise ValueError(stage)
sys.argv=[str(script),'--',str(inventory),dest] if stage=='prepare' else [str(script),'--',dest,*extra]
exec(compile(code,str(script),'exec'),dict(__name__='__main__',__file__=str(script)))
