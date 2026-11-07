"""Conservative refinement of the approved old T2, for Blender review only.

The original vehicle supplies the real body surfaces and retained equipment.
Overlay plate meshes are removed, not stacked on or moved toward another skin.
"""
from pathlib import Path
from collections import defaultdict
import bpy, bmesh, hashlib, json, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-original-refinement-20261106'
EVIDENCE=ROOT/'docs/evidence/t2-original-refinement-20261106'
OUT.mkdir(parents=True,exist_ok=True);EVIDENCE.mkdir(parents=True,exist_ok=True)
assert bpy.app.background
scene=bpy.context.scene;scene.frame_set(1);bpy.context.view_layer.update()
source_path=Path(bpy.data.filepath)
assert source_path.name=='T2_Reviewed_Source.blend'
source=next(o for o in scene.objects if o.get('source_creator')=='TheoClarke')
inventory=json.loads((ROOT/'.local/vw-t2-source/game-source-inspection.json').read_text())
regions={p:r['id'] for r in inventory['uv_regions'] for p in r['faces']}
PAINT={16809,22905,13563,29119,28711,33069,23829,23845}
protected={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()
           for p in [source_path,*(ROOT/'packages/VolkswagenT2').rglob('*')] if p.is_file()}
(OUT/'protected-before.json').write_text(json.dumps(protected,indent=2))

def digest(o):
    return hashlib.sha256(repr(([(tuple(v.co)) for v in o.data.vertices],
        [tuple(p.vertices) for p in o.data.polygons],list(map(tuple,o.matrix_world)))).encode()).hexdigest()
guard_names=['Front bumper guard | continuous welded frame','Rear engine guard | continuous welded frame']
guard_before={n:digest(bpy.data.objects[n]) for n in guard_names}
def costs():
    deps=bpy.context.evaluated_depsgraph_get();rows={}
    for o in scene.objects:
        if o.type!='MESH' or any(c.name.startswith('90 |') for c in o.users_collection):continue
        eo=o.evaluated_get(deps);me=eo.to_mesh();me.calc_loop_triangles();rows[o.name]=len(me.loop_triangles);eo.to_mesh_clear()
    return rows
before=costs()

# Snapshot the original mesh and custom normals before separating its paint skin.
old=source.data;old.calc_loop_triangles();world=source.matrix_world.copy()
nm=world.inverted().transposed().to_3x3()
ref_tris=[];ref_normals=[]
for t in old.loop_triangles:
    ref_tris.append([world@old.vertices[i].co for i in t.vertices])
    ref_normals.append([(nm@old.corner_normals[i].vector).normalized() for i in t.loops])
flat=[p for tri in ref_tris for p in tri]
original_tree=BVHTree.FromPolygons(flat,[tuple(range(i*3,i*3+3)) for i in range(len(ref_tris))],all_triangles=True)

def restore_normals(obj):
    normals=[];maximum=0
    for poly in obj.data.polygons:
        for li in poly.loop_indices:
            p=obj.matrix_world@obj.data.vertices[obj.data.loops[li].vertex_index].co
            hit,n,idx,d=original_tree.find_nearest(p);maximum=max(maximum,d)
            value=barycentric_transform(hit,*ref_tris[idx],*ref_normals[idx]).normalized()
            normals.append((obj.matrix_world.transposed().to_3x3()@value).normalized())
    for p in obj.data.polygons:p.use_smooth=True
    obj.data.normals_split_custom_set(normals)
    return maximum

def subset_original(ids):
    verts=[];faces=[];normals=[];uvs=[[] for _ in old.uv_layers];lookup={};mats=[]
    for index in ids:
        p=old.polygons[index];face=[];mats.append(p.material_index)
        for li in p.loop_indices:
            vi=old.loops[li].vertex_index
            if vi not in lookup:lookup[vi]=len(verts);verts.append(old.vertices[vi].co.copy())
            face.append(lookup[vi]);normals.append(old.corner_normals[li].vector.copy())
            for j,layer in enumerate(old.uv_layers):uvs[j].append(layer.data[li].uv.copy())
        faces.append(face)
    me=bpy.data.meshes.new('Retained original roof glass wheels trim');me.from_pydata(verts,[],faces);me.update()
    for mat in old.materials:me.materials.append(mat)
    for p,mi in zip(me.polygons,mats):p.material_index=mi;p.use_smooth=True
    for j,values in enumerate(uvs):
        uv=me.uv_layers.new(name=old.uv_layers[j].name)
        for a,b in zip(uv.data,values):a.uv=b
    me.normals_split_custom_set(normals)
    return me

# Each body face retains its original UV region while planes split real panel seams.
bm=bmesh.new();bm.from_mesh(old);bm.faces.ensure_lookup_table()
tag=bm.faces.layers.int.new('OriginalBodyRegion')
for f in bm.faces:f[tag]=regions[f.index]
bmesh.ops.delete(bm,geom=[f for f in bm.faces if f[tag] not in PAINT],context='FACES')
bmesh.ops.transform(bm,matrix=world,verts=list(bm.verts))
for point,normal in [((0,0,1.274),(0,0,1)),((0,0,1.208),(0,0,1)),
                     ((0,-.74,0),(0,1,0)),((0,.495,0),(0,1,0)),
                     ((-.37,0,0),(1,0,0)),((.37,0,0),(1,0,0)),
                     ((-.68,0,0),(1,0,0)),((.68,0,0),(1,0,0))]:
    bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
        dist=1e-7,plane_co=point,plane_no=normal,clear_inner=False,clear_outer=False)
skin_collection=bpy.data.collections.new('Refinement | actual original body skin');scene.collection.children.link(skin_collection)
groups=defaultdict(list)
bm.faces.ensure_lookup_table()
bm.faces.index_update()
for f in bm.faces:
    c=f.calc_center_median();rid=f[tag]
    if c.z>1.274-1e-7:key='Warm ivory window band'
    elif rid in {16809,13563,22905,29119}:
        key=('Left' if rid in {22905,29119} else 'Right')+' '+('cab door' if c.y<-.74 else ('middle panel' if c.y<.495 else 'rear quarter'))
    elif rid in {28711,33069}:key='Front '+('left' if c.x>.37 else ('right' if c.x<-.37 else 'center'))
    else:key='Rear '+('upper hatch' if c.z>1.208 else ('left' if c.x>.68 else ('right' if c.x<-.68 else 'engine panel')))
    groups[key].append(f.index)
skin_mesh=bpy.data.meshes.new('Original body paint working copy');bm.to_mesh(skin_mesh);bm.free()
source.data=subset_original([p.index for p in old.polygons if regions[p.index] not in PAINT])
source['refinement']='Original roof/glass/wheels/trim retained; original paint surfaces separated into actual body panels.'

# Retire floating overlay plates and their old freestanding rust/washer batches.
old_fasteners=[];removed=[]
for o in list(scene.objects):
    n=o.name
    if n.startswith(('Side plating |','Wrap plating |')):
        old_fasteners.append((n,sum((o.matrix_world@Vector(v) for v in o.bound_box),Vector())/8))
    if ((n.startswith('Side ') and 'continuous steel section' in n)
        or n.startswith(('Front | fitted plate','Rear | fitted plate','Side plating |','Wrap plating |'))
        or n in {'Finish | armor fastener backing washers','Finish | sparse rust at armor fixings'}):
        removed.append(n);bpy.data.objects.remove(o,do_unlink=True)

anchor=bpy.data.objects.new('Refinement | world material coordinates',None);skin_collection.objects.link(anchor)
def math_node(nodes,links,op,a,b=0):
    m=nodes.new('ShaderNodeMath');m.operation=op
    for i,val in enumerate((a,b)):
        if isinstance(val,(float,int)):m.inputs[i].default_value=val
        else:links.new(val,m.inputs[i])
    return m.outputs[0]

def body_material(name,base,faded,wear=True):
    mat=bpy.data.materials.new(name);mat.use_nodes=True;mat.diffuse_color=(*base,1)
    n=mat.node_tree.nodes;l=mat.node_tree.links;p=next(x for x in n if x.type=='BSDF_PRINCIPLED')
    p.inputs['Roughness'].default_value=.63;p.inputs['Metallic'].default_value=.12
    coord=n.new('ShaderNodeTexCoord');coord.object=anchor
    broad=n.new('ShaderNodeTexNoise');broad.inputs['Scale'].default_value=1.6;broad.inputs['Detail'].default_value=3
    l.new(coord.outputs['Object'],broad.inputs[0])
    amount=math_node(n,l,'ADD',math_node(n,l,'MULTIPLY',broad.outputs['Fac'],.35),.14)
    fade=n.new('ShaderNodeMixRGB');l.new(amount,fade.inputs[0]);fade.inputs[1].default_value=(*base,1);fade.inputs[2].default_value=(*faded,1)
    fade.label='Subtle patchy sun fading, in stable original-body coordinates'
    color=fade.outputs[0]
    grain=n.new('ShaderNodeTexNoise');grain.inputs['Scale'].default_value=54;grain.inputs['Detail'].default_value=3.5
    l.new(coord.outputs['Object'],grain.inputs[0])
    grain_amount=math_node(n,l,'ADD',math_node(n,l,'MULTIPLY',grain.outputs['Fac'],.18),.84)
    patina=n.new('ShaderNodeMixRGB');patina.blend_type='MULTIPLY';patina.inputs[0].default_value=1
    l.new(color,patina.inputs[1]);l.new(grain_amount,patina.inputs[2]);color=patina.outputs[0]
    patina.label='Restrained aged paint variation; no floating dirt geometry'
    if wear:
        edge=n.new('ShaderNodeAttribute');edge.attribute_name='RefinedEdgeDistance';edge.label='Metres from actual panel boundary'
        micro=n.new('ShaderNodeTexNoise');micro.inputs['Scale'].default_value=235;micro.inputs['Detail'].default_value=2.8
        l.new(coord.outputs['Object'],micro.inputs[0])
        width=math_node(n,l,'ADD',math_node(n,l,'MULTIPLY',micro.outputs['Fac'],.007),.0008)
        patch=n.new('ShaderNodeTexNoise');patch.inputs['Scale'].default_value=19;patch.inputs['Detail'].default_value=3
        l.new(coord.outputs['Object'],patch.inputs[0])
        distance_ratio=math_node(n,l,'DIVIDE',edge.outputs['Fac'],width)
        feather=n.new('ShaderNodeMapRange');feather.clamp=True;feather.interpolation_type='SMOOTHSTEP'
        l.new(distance_ratio,feather.inputs['Value']);feather.inputs['From Min'].default_value=.15
        feather.inputs['From Max'].default_value=1;feather.inputs['To Min'].default_value=1;feather.inputs['To Max'].default_value=0
        chips=math_node(n,l,'MULTIPLY',feather.outputs[0],math_node(n,l,'GREATER_THAN',patch.outputs['Fac'],.51))
        oxide=n.new('ShaderNodeValToRGB');oxide.color_ramp.elements[0].position=.25
        oxide.color_ramp.elements[0].color=(.048,.017,.005,1);oxide.color_ramp.elements[1].position=.75
        oxide.color_ramp.elements[1].color=(.19,.073,.018,1);l.new(micro.outputs['Fac'],oxide.inputs[0])
        rustmix=n.new('ShaderNodeMixRGB');l.new(chips,rustmix.inputs[0]);l.new(color,rustmix.inputs[1]);l.new(oxide.outputs[0],rustmix.inputs[2])
        rustmix.label='Broken local oxide follows true body seams and wheel-arch edges'
        color=rustmix.outputs[0]
        bump=n.new('ShaderNodeBump');bump.inputs['Distance'].default_value=.00015;bump.inputs['Strength'].default_value=.2
        l.new(chips,bump.inputs['Height']);l.new(bump.outputs[0],p.inputs['Normal'])
        original_normal=next((im for im in bpy.data.images if im.name=='VWvan_N2.tga.png'),None)
        if original_normal:
            tex=n.new('ShaderNodeTexImage');tex.image=original_normal
            original_uv=n.new('ShaderNodeUVMap');original_uv.uv_map='map1';l.new(original_uv.outputs[0],tex.inputs['Vector'])
            normal=n.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.18
            l.new(tex.outputs['Color'],normal.inputs['Color']);l.new(normal.outputs[0],bump.inputs['Normal'])
    l.new(color,p.inputs['Base Color'])
    mat['coordinates']='Stable world-space metric field; no repeated UV-square edge mask'
    return mat
petrol=body_material('Refinement | gently faded lighter petrol',(.020,.057,.073),(.046,.108,.126))
ivory=body_material('Refinement | restored warm ivory window band',(.43,.405,.335),(.56,.525,.43),False)

panels=[];correspondence=[];edge_reports=[]
for key,ids in groups.items():
    sub=bmesh.new();sub.from_mesh(skin_mesh);sub.faces.ensure_lookup_table();keep=set(ids)
    bmesh.ops.delete(sub,geom=[f for f in sub.faces if f.index not in keep],context='FACES')
    # Discard unused edges/vertices from the other body groups.
    bmesh.ops.delete(sub,geom=[v for v in sub.verts if not v.link_faces],context='VERTS')
    me=bpy.data.meshes.new('Original body surface | '+key);sub.to_mesh(me);sub.free();me.update()
    obj=bpy.data.objects.new('Body refinement | '+key,me);skin_collection.objects.link(obj)
    obj['construction']='Actual original curved outer body; overlay plating removed'
    obj['panel_role']=key;obj['source_model']='Approved T2 original body'
    obj.data.materials.clear();obj.data.materials.append(ivory if 'window band' in key else petrol)
    for f in obj.data.polygons:f.material_index=0
    bm2=bmesh.new();bm2.from_mesh(me)
    edges=[(e.verts[0].co.copy(),e.verts[1].co.copy()) for e in bm2.edges if len(e.link_faces)==1]
    bm2.free()
    if 'window band' not in key:
        # Thin triangles provide an efficient exact-nearest-edge BVH; metric
        # distances replace the previous rectangular UV rust approximation.
        v=[];f=[]
        for a,b in edges:
            delta=b-a;axis=Vector((0,0,1)) if abs(delta.normalized().z)<.9 else Vector((1,0,0))
            eps=delta.cross(axis).normalized()*1e-7;i=len(v);v.extend([a,b,b+eps]);f.append((i,i+1,i+2))
        tree=BVHTree.FromPolygons(v,f,all_triangles=True)
        # Add interior points only where a coarse source face would incorrectly
        # interpolate edge wear across its entire surface.
        for iteration in range(3):
            bm2=bmesh.new();bm2.from_mesh(me)
            ds={v:tree.find_nearest(v.co)[3] for v in bm2.verts}
            bad=[face for face in bm2.faces if face.calc_area()>.0002 and all(ds[v]<.008 for v in face.verts)]
            if not bad:bm2.free();break
            edges_to_split=set(e for face in bad for e in face.edges)
            bmesh.ops.subdivide_edges(bm2,edges=list(edges_to_split),cuts=2,use_grid_fill=True)
            bm2.to_mesh(me);bm2.free();me.update()
        field=me.attributes.new('RefinedEdgeDistance','FLOAT','POINT')
        for value,vertex in zip(field.data,me.vertices):value.value=tree.find_nearest(vertex.co)[3]
        edge_reports.append(dict(panel=key,boundary_segments=len(edges),max_distance_m=max(a.value for a in field.data)))
    maximum=restore_normals(obj);correspondence.append(dict(panel=key,max_original_surface_error_m=maximum))
    solid=obj.modifiers.new('Actual body thickness inward','SOLIDIFY');solid.thickness=.003;solid.offset=-1
    obj['body_standoff_m']=0.0
    if 'window band' not in key:panels.append(obj)

print('ORIGINAL_BODY_INTEGRATED',len(panels),'panels',len(removed),'overlay objects removed',flush=True)

# Replace the old body fasteners at their old design locations, seated on the
# now-exposed actual body. Guards and all other detailed equipment stay original.
zinc=bpy.data.materials['Worn zinc bolt heads']
fasteners=bpy.data.collections.new('Refinement | reseated original body fasteners');scene.collection.children.link(fasteners)
points=[];polys=[];owners=[]
for o in panels:
    offset=len(points);points.extend([v.co.copy() for v in o.data.vertices])
    for p in o.data.polygons:polys.append(tuple(offset+i for i in p.vertices));owners.append(o.name)
body_tree=BVHTree.FromPolygons(points,polys)
contacts=[]
for name,oldpos in old_fasteners:
    hit,n,idx,d=body_tree.find_nearest(oldpos)
    if d>.13:continue
    n=n.normalized();u=n.cross(Vector((0,0,1)) if abs(n.z)<.9 else Vector((1,0,0))).normalized();v=n.cross(u)
    verts=[];faces=[];S=10
    for height,radius in [(0,.010),(.0013,.010),(.0013,.0042),(0,.0042)]:
        for j in range(S):
            q=hit+radius*(math.cos(j*math.tau/S)*u+math.sin(j*math.tau/S)*v)
            support,no,ii,dd=body_tree.ray_cast(q+n*.025,-n,.05)
            if support is None:support=body_tree.find_nearest(q)[0]
            verts.append(support+n*height)
    for ring in range(4):
        for j in range(S):faces.append((ring*S+j,ring*S+(j+1)%S,((ring+1)%4)*S+(j+1)%S,((ring+1)%4)*S+j))
    me=bpy.data.meshes.new('Seated washer mesh');me.from_pydata(verts,[],faces);me.materials.append(zinc)
    layer=me.attributes.new('WasherLayer','FLOAT','POINT')
    for i,value in enumerate(layer.data):value.value=1 if S<=i<3*S else 0
    # Refine only washer contact faces that bridge a tight body curve. Keep a
    # coarse washer where it already seats correctly, saving unnecessary faces.
    for iteration in range(4):
        me.calc_loop_triangles();level=me.attributes['WasherLayer'];bad=set()
        for tri in me.loop_triangles:
            if any(level.data[i].value>1e-6 for i in tri.vertices):continue
            vs=[me.vertices[i].co for i in tri.vertices]
            for weights in [(1/3,1/3,1/3),(.6,.2,.2),(.2,.6,.2),(.2,.2,.6)]:
                q=sum((v*a for v,a in zip(vs,weights)),Vector())
                surface,no,ii,dd=body_tree.ray_cast(q+n*.02,-n,.04)
                if surface is None or abs((q-surface).dot(n))>.00016:bad.add(tri.polygon_index)
        if not bad:break
        bmwash=bmesh.new();bmwash.from_mesh(me);bmwash.faces.ensure_lookup_table()
        edges_to_split=set(e for index in bad for e in bmwash.faces[index].edges)
        bmesh.ops.subdivide_edges(bmwash,edges=list(edges_to_split),cuts=1,use_grid_fill=True)
        bmwash.to_mesh(me);bmwash.free();me.update()
        level=me.attributes['WasherLayer']
        for vertex,value in zip(me.vertices,level.data):
            q=vertex.co-n*(value.value*.0013)
            surface,no,ii,dd=body_tree.ray_cast(q+n*.025,-n,.05)
            if surface is not None:vertex.co=surface+n*(value.value*.0013)
    washer=bpy.data.objects.new('Refitted | '+name+' washer',me);fasteners.objects.link(washer)
    bpy.ops.mesh.primitive_cylinder_add(vertices=6,radius=.0085,depth=.006,location=hit+n*.0043)
    head=bpy.context.object;head.name='Refitted | '+name+' head';head.rotation_mode='QUATERNION';head.rotation_quaternion=Vector((0,0,1)).rotation_difference(n)
    for c in list(head.users_collection):c.objects.unlink(head)
    fasteners.objects.link(head);head.data.materials.append(zinc)
    bevel=head.modifiers.new('Soft zinc head edge','BEVEL');bevel.width=.0005;bevel.segments=1
    for o in [head,washer]:o['mount_target']=owners[idx];o['mount_anchor']=list(hit);o['mount_normal']=list(n)
    washer['refinement_role']='washer';head['refinement_role']='head'
    washer['fastener_id']=name;head['fastener_id']=name
    contacts.append(dict(original=name,target=owners[idx],old_to_actual_body_m=d,center_gap_m=body_tree.find_nearest(hit)[3]))

# Extend the inner ends of existing support blocks where removal of the overlay
# exposes a gap. Keep the outer contact and the original equipment positions.
supports=[]
for o in scene.objects:
    if o.type!='MESH' or not any(k in o.name for k in ['contacting box stand-off','contacting side bracket','contacting conduit clip mount']):continue
    mw=o.matrix_world.copy();inv=mw.inverted();coords=[mw@v.co for v in o.data.vertices]
    sign=1 if sum(p.x for p in coords)>0 else -1
    inner=min(p.x*sign for p in coords)
    for vert,p in zip(o.data.vertices,coords):
        if abs(p.x*sign-inner)>.0001:continue
        hit,n,idx,d=body_tree.ray_cast(Vector((sign*1.5,p.y,p.z)),Vector((-sign,0,0)),1.3)
        if hit is not None:vert.co=inv@hit
    supports.append(o.name)

# Optional savings are selective. Preserve body, windows, wheels, guards and
# articulated awning; reduce only dense props with a bounded silhouette error.
reductions=[]
for o in list(scene.objects):
    if o.type!='MESH':continue
    ratio=.52 if o.name=='portable_generator' else (.48 if o.name=='small_lpg_tank' else (.62 if o.name.startswith('metal_jerrycan_green_') else None))
    if ratio is None:continue
    o.data.calc_loop_triangles();count=len(o.data.loop_triangles)
    if count<400:continue
    tree=BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[tuple(t.vertices) for t in o.data.loop_triangles],all_triangles=True)
    mod=o.modifiers.new('Conservative prop-only reduction','DECIMATE');mod.use_collapse_triangulate=True
    accepted=False
    for candidate in [ratio,max(ratio,.72),max(ratio,.86)]:
        mod.ratio=candidate;bpy.context.view_layer.update()
        eo=o.evaluated_get(bpy.context.evaluated_depsgraph_get());test=eo.to_mesh();test.calc_loop_triangles()
        errors=[tree.find_nearest(o.matrix_world@v.co)[3] for v in test.vertices]
        maximum=max(errors) if errors else 0;aftercount=len(test.loop_triangles);eo.to_mesh_clear()
        if maximum<=.002:
            accepted=True;break
    if not accepted:o.modifiers.remove(mod);continue
    reductions.append(dict(object=o.name,before=count,after=aftercount,ratio=candidate,maximum_vertex_surface_error_m=maximum))

assert all(digest(bpy.data.objects[n])==h for n,h in guard_before.items())
scene['review_direction']='Refine the approved old model. Restore warm ivory window band; retain beefy rounded guards; actual body skin replaces overlay plating.'
scene['scope']='Blender review only. No native export, game, installed data or Deck access.'
bpy.context.view_layer.update();after=costs()
report=dict(scope=scene['scope'],source=str(source_path),source_sha256=protected[str(source_path.relative_to(ROOT))],
    original_model_used=True,original_front_rear_guards_unchanged=guard_names,
    original_guard_signatures=guard_before,
    removed_overlay_objects=removed,actual_body_panels=[o.name for o in panels],
    correspondence=correspondence,edge_fields=edge_reports,reseated_fasteners=contacts,
    refitted_supports=supports,selective_reductions=reductions,
    triangles_before=sum(before.values()),triangles_after=sum(after.values()),
    costs_before=before,costs_after=after,
    reduction_percent=100*(1-sum(after.values())/sum(before.values())))
(OUT/'refinement-report.json').write_text(json.dumps(report,indent=2))
(EVIDENCE/'refinement-summary.json').write_text(json.dumps({k:v for k,v in report.items() if k not in {'reseated_fasteners','edge_fields','removed_overlay_objects','costs_before','costs_after'}},indent=2))
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=32;scene.cycles.use_denoising=True
scene.render.resolution_x=1600;scene.render.resolution_y=1200;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.frame_set(1);bpy.context.view_layer.update()
scene.camera=bpy.data.objects.get('Front | survival overall') or scene.camera
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'T2_Original_Refined_REVIEW.blend'))
print('ORIGINAL_REFINEMENT_SAVED',report['triangles_before'],report['triangles_after'],report['reduction_percent'],flush=True)
