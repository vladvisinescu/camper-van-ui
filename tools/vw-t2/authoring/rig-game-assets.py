"""Partition the shared-atlas mesh, center wheels and bake portable rigid/cloth rigs.

Background Blender T2_Atlased.blend --python THIS -- ASSET_DIRECTORY
Only standard bone weights and keyed transforms survive into the prepared source.
"""
from pathlib import Path
from collections import defaultdict
import json,math,sys
import bpy
from mathutils import Matrix,Quaternion,Vector
from mathutils.bvhtree import BVHTree

out=Path(sys.argv[sys.argv.index('--')+1]).resolve();assert not (out/'T2_Game_Source.blend').exists()
prep=json.loads((out/'preparation.json').read_text());atlas=json.loads((out/'atlas.json').read_text())
for role in ('DoorFrontLeft','DoorFrontRight'):prep['door_pivots_m'][role][1]=-1.75
stage=bpy.data.scenes['T2 | prepared asset source'];source_scene=bpy.data.scenes['Accepted reference | read only']
bpy.context.window.scene=stage
combined=bpy.data.objects['T2 | shared-atlas bake mesh'];me=combined.data;world=combined.matrix_world.copy()
owner_attr=me.attributes['T2Owner'].data
owner_by_face=[v.value for v in owner_attr];owners=atlas['owners']
cloth_owner=next(i for i,r in enumerate(owners) if r['motion']=='AwningCloth')
cloth_data=next(iter(prep['deformation'].values()))
deployed={tuple(round(v,6) for v in p):Vector(q) for p,q in zip(cloth_data['deployed'],cloth_data['stowed'])}
cloth_ids={v for p in me.polygons if owner_by_face[p.index]==cloth_owner for v in p.vertices}
for vi in cloth_ids:
    key=tuple(round(v,6) for v in world@me.vertices[vi].co)
    assert key in deployed,key
    me.vertices[vi].co=world.inverted()@deployed[key]
me.update()

def group_for(owner):
    part,motion,name=owner['part'],owner['motion'],owner['source']
    if part=='Awning':return 'T2_Awning'
    if part.startswith('Glass'):return 'T2_'+part
    if part.startswith('Wheel'):return 'T2_'+part
    if motion in prep['door_pivots_m']:return 'T2_'+motion
    if part=='Body':return 'T2_Body'
    roof=any(name.startswith(p) for p in ('Rack |','Generator |','Jerrycan |','LPG |','Case |',
                'Custom cooler','Compact antenna |','Cargo ratchet |','Awning | fixed','Awning | cassette',
                'Awning | source-contacting','Work light |'))
    if name.startswith(('portable_generator','metal_jerrycan','small_lpg')):roof=True
    return 'T2_RoofEquipment' if roof else 'T2_ExteriorEquipment'
source=next(o for o in source_scene.objects if o.get('source_creator')=='TheoClarke')
inventory=json.loads((out.parent/'game-source-inspection.json').read_text())
regions={pi:r['id'] for r in inventory['uv_regions'] for pi in r['faces']}
source_tree=BVHTree.FromPolygons([source.matrix_world@v.co for v in source.data.vertices],
                               [tuple(p.vertices) for p in source.data.polygons])
def clip(poly,axis,value,above):
    result=[]
    for a,b in zip(poly,poly[1:]+poly[:1]):
        ia=a[0][axis]>=value if above else a[0][axis]<=value
        ib=b[0][axis]>=value if above else b[0][axis]<=value
        if ia:result.append(a)
        if ia!=ib:
            t=(value-a[0][axis])/(b[0][axis]-a[0][axis])
            normal=a[1].lerp(b[1],t)
            if normal.length<.5:normal=a[1].copy()
            result.append((a[0].lerp(b[0],t),normal.normalized(),a[2].lerp(b[2],t)))
    return result
def corner(li,fallback):
    loop=me.loops[li]
    normal=(world.inverted().transposed().to_3x3()@me.corner_normals[li].vector)
    if normal.length<.5:normal=fallback.copy()
    return (world@me.vertices[loop.vertex_index].co,
            normal.normalized(),
            me.uv_layers['GameUV'].data[li].uv.copy())
me.calc_loop_triangles();triangles=defaultdict(list)
for tri in me.loop_triangles:
    if tri.area>1e-12:triangles[tri.polygon_index].append((list(tri.loops),tri.normal.copy()))
groups=defaultdict(list);clean_cut_pieces=0
def add_piece(group,index,poly):
    for j in range(1,len(poly)-1):
        tri=[poly[0],poly[j],poly[j+1]]
        if (tri[1][0]-tri[0][0]).cross(tri[2][0]-tri[0][0]).length>2e-12:
            groups[group].append((index,tri))
def add_cab(group,fixed,index,poly):
    # The front quarter and the low wheel arch stay fixed; only the upper cab
    # skin opens. This avoids swinging a fender/side marker with the door.
    add_piece(fixed,index,clip(poly,1,-1.75,False))
    rear=clip(poly,1,-1.75,True)
    add_piece(fixed,index,clip(rear,2,.68,False))
    add_piece(group,index,clip(rear,2,.68,True))
for p in me.polygons:
    owner=owners[owner_by_face[p.index]];group=group_for(owner)
    region=None
    if owner['name'].startswith('T2 source |') and owner['part'] in {'Body','DoorFrontLeft','DoorFrontRight','SlidingRight','RearHatch'}:
        region=me.attributes['SourceUVRegion'].data[p.index].value
    if region in {16809,22905,13563,29119} or owner['part']=='RearHatch':
        for loops,normal in triangles[p.index]:
            poly=[corner(li,normal) for li in loops]
            if owner['part']=='RearHatch':
                pieces=[('T2_Body',clip(poly,0,-.71,False)),
                        ('T2_RearHatch',clip(clip(poly,0,-.71,True),0,.71,False)),
                        ('T2_Body',clip(poly,0,.71,True))]
            else:
                side=1 if sum(c[0].x for c in poly)>0 else -1
                front='T2_DoorFrontLeft' if side>0 else 'T2_DoorFrontRight'
                pieces=[(front,clip(poly,1,-.74,False))]
                rest=clip(poly,1,-.74,True)
                if side<0:
                    pieces += [('T2_SlidingRight',clip(rest,1,.495,False)),('T2_Body',clip(rest,1,.495,True))]
                else:pieces.append(('T2_Body',rest))
            for part,piece in pieces:
                if len(piece)>=3:
                    # Remove coincident corners introduced by a cut on a vertex.
                    cleaned=[]
                    for c in piece:
                        if not cleaned or (c[0]-cleaned[-1][0]).length>1e-7:cleaned.append(c)
                    if len(cleaned)>2 and (cleaned[0][0]-cleaned[-1][0]).length<1e-7:cleaned.pop()
                    if len(cleaned)>=3:
                        if part in {'T2_DoorFrontLeft','T2_DoorFrontRight'}:add_cab(part,'T2_Body',p.index,cleaned)
                        else:add_piece(part,p.index,cleaned)
                        clean_cut_pieces+=1
    else:
        for loops,normal in triangles[p.index]:
            poly=[corner(li,normal) for li in loops]
            if group in {'T2_DoorFrontLeft','T2_DoorFrontRight'}:
                name=owner['source'];skin=owner['name'].startswith('T2 source |')
                plate=any(name.startswith(s) for s in ('Side ','Side plating |','Finish | armor','Finish | sparse rust'))
                if plate:add_cab(group,'T2_ExteriorEquipment',p.index,poly)
                elif skin and (sum(c[0].y for c in poly)/3<-1.75 or sum(c[0].z for c in poly)/3<.68):add_piece('T2_Body',p.index,poly)
                else:add_piece(group,p.index,poly)
            else:add_piece(group,p.index,poly)
objects={};owner_vertices={};corner_normals=me.corner_normals
for name,ids in groups.items():
    verts=[];faces=[];uvs=[];normals=[];lookup={};vowners={};indices=[];semantic_regions=[]
    for pi,corners in ids:
        p=me.polygons[pi];face=[];oi=owner_by_face[pi]
        for position,normal,uv in corners:
            key=(oi,tuple(round(v,7) for v in position))
            if key not in lookup:
                lookup[key]=len(verts);verts.append(position);vowners[lookup[key]]=oi
            face.append(lookup[key]);uvs.append(uv);normals.append(normal)
        if len(set(face))<3:
            del uvs[-len(corners):];del normals[-len(corners):];continue
        faces.append(face);indices.append(p.material_index)
        semantic_regions.append(me.attributes['SourceUVRegion'].data[pi].value)
    data=bpy.data.meshes.new(name);data.from_pydata(verts,[],faces);data.update()
    attr=data.attributes.new('SourceUVRegion','INT','FACE')
    for item,value in zip(attr.data,semantic_regions):item.value=value
    uv=data.uv_layers.new(name='GameUV')
    for item,value in zip(uv.data,uvs):item.uv=value
    for mat in me.materials:data.materials.append(mat)
    for p,index in zip(data.polygons,indices):p.use_smooth=True;p.material_index=index
    data.normals_split_custom_set(normals)
    obj=bpy.data.objects.new(name,data);stage.collection.objects.link(obj)
    objects[name]=obj;owner_vertices[name]=vowners
bpy.data.objects.remove(combined,do_unlink=True)

# Reserve a left-hand strip for dark structural door returns. Scale both the
# bitmap and UVs together rather than overwriting a densely packed existing island.
import numpy as np
strip_width=104
for channel in ['Albedo','Roughness','Metallic','Opacity','Normal','SemanticID']:
    name='T2 atlas | '+channel
    if name not in bpy.data.images:
        image=bpy.data.images.load(str(out/'textures'/('T2_'+channel+'_4k.png')),check_existing=False)
        image.name=name;image.colorspace_settings.name='sRGB' if channel=='Albedo' else 'Non-Color'
for obj in objects.values():
    for item in obj.data.uv_layers['GameUV'].data:item.uv.x=strip_width/4096+item.uv.x*(4096-strip_width)/4096
for channel in ['Albedo','Roughness','Metallic','Opacity','Normal','SemanticID']:
    image=bpy.data.images['T2 atlas | '+channel];image.scale(4096-strip_width,4096)
    raw=np.empty(4096*(4096-strip_width)*4,dtype=np.float32);image.pixels.foreach_get(raw)
    data=np.zeros((4096,4096,4),dtype=np.float32)
    data[:,strip_width:,:]=raw.reshape((4096,4096-strip_width,4))
    image.scale(4096,4096);image.pixels.foreach_set(data.ravel())
px,py=32,32;return_uv=((px+8)/4096,(py+8)/4096)
role=bpy.data.images['T2 atlas | SemanticID'];mask=np.empty(4096*4096*4,dtype=np.float32)
role.pixels.foreach_get(mask);mask=mask.reshape((4096,4096,4))
cloth=np.all(np.abs(mask[:,:,:3]-160/255)<.008,axis=2)
for channel,value in [('Albedo',(.035,.041,.040,1)),('Roughness',(.9,.9,.9,1)),('Opacity',(1,1,1,1)),
                      ('Metallic',(.05,.05,.05,1)),('Normal',(.5,.5,1,1)),
                      ('SemanticID',(64/255,96/255,128/255,1))]:
    image=bpy.data.images['T2 atlas | '+channel];data=np.empty(4096*4096*4,dtype=np.float32)
    image.pixels.foreach_get(data);data=data.reshape((4096,4096,4))
    data[py:py+16,px:px+16,:]=value
    if channel=='Roughness':data[cloth,:3]=np.maximum(data[cloth,:3],.85)
    if channel=='Normal':
        # Fine weave should remain matte at normal viewing distance.
        data[cloth,:3]=data[cloth,:3]*.15+np.array([.5,.5,1])*.85
    image.pixels.foreach_set(data.ravel());image.filepath_raw=str(out/'textures'/('T2_'+channel+'_4k.png'));image.save();image.pack()
    small=image.copy();small.scale(2048,2048);small.filepath_raw=str(out/'textures'/('T2_'+channel+'_2k.png'));small.save()
atlas['palette']['CabInner']=[64,96,128]
atlas['final_uv_remap']={'u_offset':strip_width/4096,'u_scale':(4096-strip_width)/4096,'v_scale':1}
(out/'atlas.json').write_text(json.dumps(atlas,indent=2)+'\n')

# Thin inner skins/edge returns close the moving leaves without furnishing an interior.
source=next(o for o in source_scene.objects if o.get('source_creator')=='TheoClarke')
inventory=json.loads((out.parent/'game-source-inspection.json').read_text())
regions={pi:r['id'] for r in inventory['uv_regions'] for pi in r['faces']}
tree=BVHTree.FromPolygons([source.matrix_world@v.co for v in source.data.vertices],
                         [tuple(p.vertices) for p in source.data.polygons])
returns=[]
for name in ['T2_DoorFrontLeft','T2_DoorFrontRight','T2_SlidingRight']:
    obj=objects[name];old=obj.data;vowner=owner_vertices[name];selected=[]
    for p in old.polygons:
        oi=vowner[p.vertices[0]]
        if not owners[oi]['name'].startswith('T2 source |'):continue
        if old.attributes['SourceUVRegion'].data[p.index].value in {16809,22905,13563,29119}:selected.append(p)
    verts=[v.co.copy() for v in old.vertices];faces=[tuple(p.vertices) for p in old.polygons]
    uvs=[[old.uv_layers['GameUV'].data[li].uv.copy() for li in p.loop_indices] for p in old.polygons]
    normals=[[old.corner_normals[li].vector.copy() for li in p.loop_indices] for p in old.polygons]
    mats=[p.material_index for p in old.polygons];mapping={};edges=defaultdict(int)
    inward=Vector((-.018 if 'Left' in name else .018,0,0))
    for p in selected:
        for vi in p.vertices:
            if vi not in mapping:mapping[vi]=len(verts);verts.append(old.vertices[vi].co+inward)
        ids=list(p.vertices)
        faces.append(tuple(mapping[i] for i in reversed(ids)));uvs.append([return_uv]*len(ids))
        normals.append([-old.corner_normals[li].vector for li in reversed(list(p.loop_indices))]);mats.append(0)
        for a,b in zip(ids,ids[1:]+ids[:1]):edges[tuple(sorted((a,b)))]+=1
    for (a,b),count in edges.items():
        if count!=1:continue
        face=(a,b,mapping[b],mapping[a]);normal=(verts[b]-verts[a]).cross(inward).normalized()
        if normal.length<.5:continue
        faces.append(face);uvs.append([return_uv]*4);normals.append([normal]*4);mats.append(0)
    data=bpy.data.meshes.new(name+' | inner returns');data.from_pydata(verts,[],faces);data.update()
    attr=data.attributes.new('SourceUVRegion','INT','FACE')
    for i,item in enumerate(attr.data):item.value=old.attributes['SourceUVRegion'].data[i].value if i<len(old.polygons) else -1
    uv=data.uv_layers.new(name='GameUV');flat=[]
    for p,values,ns,mat in zip(data.polygons,uvs,normals,mats):
        p.use_smooth=True;p.material_index=mat
        for li,value in zip(p.loop_indices,values):uv.data[li].uv=value
        flat+=ns
    for mat in old.materials:data.materials.append(mat)
    data.normals_split_custom_set(flat);obj.data=data
    for vi in range(len(old.vertices),len(data.vertices)):vowner[vi]=-1
    returns.append(dict(part=name,new_vertices=len(data.vertices)-len(old.vertices),depth_m=.018))

# Export triangles explicitly and drop zero-area slivers. Collinear corners in
# large dissolved n-gons can yield zero custom normals or crash Blender's setter.
discarded=0;repaired=0
for obj in objects.values():
    old=obj.data;old.calc_loop_triangles();triangles=[];values=[];normals=[];indices=[];region_ids=[]
    for tri in old.loop_triangles:
        if tri.area<1e-12:discarded+=1;continue
        triangles.append(tuple(tri.vertices));values.append([old.uv_layers[0].data[li].uv.copy() for li in tri.loops])
        row=[]
        for li in tri.loops:
            n=old.corner_normals[li].vector.copy()
            if n.length<.5:n=tri.normal.copy();repaired+=1
            row.append(n.normalized())
        normals.append(row);indices.append(old.polygons[tri.polygon_index].material_index)
        region_ids.append(old.attributes['SourceUVRegion'].data[tri.polygon_index].value)
    data=bpy.data.meshes.new(obj.name+' | export triangles')
    data.from_pydata([v.co for v in old.vertices],[],triangles);data.update()
    uv=data.uv_layers.new(name='GameUV');attr=data.attributes.new('SourceUVRegion','INT','FACE');flat=[]
    for p,coords,ns,index,rid in zip(data.polygons,values,normals,indices,region_ids):
        p.use_smooth=True;p.material_index=index;attr.data[p.index].value=rid
        for li,value in zip(p.loop_indices,coords):uv.data[li].uv=value
        flat+=ns
    for mat in old.materials:data.materials.append(mat)
    data.normals_split_custom_set(flat);obj.data=data
    assert all(n.vector.length>.99 for n in data.corner_normals),obj.name

wheel_records=[]
for row in prep['wheels']:
    obj=objects['T2_'+row['role']];lo,hi=map(Vector,row['bounds']);center=(lo+hi)/2
    for v in obj.data.vertices:v.co-=center
    obj.location=center
    wheel_records.append(dict(name=obj.name,center_source_m=list(center),radius_m=(hi.z-lo.z)/2,
                              width_m=hi.x-lo.x,rolling_axis_source=[1,0,0]))
axle_height=sum(r['center_source_m'][2] for r in wheel_records)/4

def rig(name,specs):
    ar=bpy.data.armatures.new(name);obj=bpy.data.objects.new(name,ar);stage.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj;obj.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    root=ar.edit_bones.new('VehicleRoot');root.head=(0,0,0);root.tail=(0,0,.1)
    for bone,head,axis in specs:
        b=ar.edit_bones.new(bone);b.head=head;b.tail=Vector(head)+Vector(axis)*.1;b.parent=root
    bpy.ops.object.mode_set(mode='OBJECT');obj.select_set(False)
    return obj
def skin(obj,arm,weights):
    for bone,rows in weights.items():
        group=obj.vertex_groups.new(name=bone)
        for ids,value in rows:group.add(ids,value,'REPLACE')
    modifier=obj.modifiers.new('Portable baked vehicle rig','ARMATURE');modifier.object=arm
    obj.parent=arm
def key_matrix(pose,matrix,frame):
    # Every keyed bone is a direct child of a fixed root. Compute its basis
    # explicitly; reading a stale parent pose during cross-scene bakes is unsafe.
    basis=pose.bone.matrix_local.inverted()@matrix
    location,rotation,scale=basis.decompose()
    pose.rotation_mode='QUATERNION';pose.location=location;pose.rotation_quaternion=rotation;pose.scale=scale
    for path in ('location','rotation_quaternion','scale'):pose.keyframe_insert(data_path=path,frame=frame)
def linear(action):
    # Blender 5 action curves live in channelbags rather than action.fcurves.
    for layer in action.layers:
        for strip in layer.strips:
            for slot in action.slots:
                bag=strip.channelbag(slot)
                if bag:
                    for curve in bag.fcurves:
                        for key in curve.keyframe_points:key.interpolation='LINEAR'

animations=[];rigs={};door_sweeps={}
for role,pivot in prep['door_pivots_m'].items():
    name='T2_'+role;bone='T2_'+role+'Hinge'
    axis=(1,0,0) if role=='RearHatch' else (0,0,1)
    arm=rig('T2Rig_'+role,[(bone,pivot,axis)]);rigs[role]=arm
    related=[obj for key,obj in objects.items() if key==name or
             (role=='DoorFrontLeft' and key=='T2_GlassFrontLeft') or
             (role=='DoorFrontRight' and key=='T2_GlassFrontRight') or
             (role=='SlidingRight' and key=='T2_GlassMiddleRight') or
             (role=='RearHatch' and key=='T2_GlassRearHatch')]
    assert related,name
    for obj in related:skin(obj,arm,{bone:[(list(range(len(obj.data.vertices))),1.0)]})
    angle={'DoorFrontLeft':-65,'DoorFrontRight':65,'RearHatch':80}.get(role,0)
    for direction in ('Opening','Closing'):
        arm.animation_data_clear()
        for frame in range(1,32):
            e=(frame-1)/30
            if direction=='Closing':e=1-e
            if role=='SlidingRight':
                # Open: pop out, then slide aft; close reverses that path.
                delta=Vector((-.095*min(e*5,1),.94*max(0,(e-.2)/.8),0))
                transform=Matrix.Translation(delta)
            else:
                q=Quaternion(Vector(axis),math.radians(angle)*e)
                transform=Matrix.Translation(pivot)@q.to_matrix().to_4x4()@Matrix.Translation(-Vector(pivot))
            key_matrix(arm.pose.bones[bone],transform@arm.data.bones[bone].matrix_local,frame)
        action=arm.animation_data.action;action.name='T2'+role+direction;action.use_fake_user=True;linear(action)
        animations.append(dict(rig=arm.name,action=action.name,frames=[1,31],direction=direction,
            pivot_source_m=pivot,axis_source=list(axis),open_degrees=angle,
            translation_source_m=[-.095,.94,0] if role=='SlidingRight' else None,
            objects=[o.name for o in related],native_bound=False))
    door_sweeps[role]=dict(angle=angle,axis=list(axis),pivot=pivot)

# A 9 x 5 translation lattice approximates the canopy sag with <64 total bones.
awning=objects['T2_Awning'];vowners=owner_vertices[awning.name]
specs=[];lattice=[]
for i in range(9):
    u=i/8
    for j in range(5):
        v=j/4;point=Vector((-.94-.045*u,-1.25+2.7*v,2.075))
        name=f'T2Cloth_{i}_{j}';specs.append((name,point,(0,0,1)));lattice.append((name,u,v))
rigid_owners=sorted(set(vowners.values())-{cloth_owner})
for oi in rigid_owners:
    matrix=Matrix(owners[oi]['matrix'])
    specs.append(('T2Awning_'+str(oi),matrix.translation,(0,0,1)))
arm=rig('T2Rig_Awning',specs);rigs['Awning']=arm
assert len(arm.data.bones)<=64,len(arm.data.bones)
weights=defaultdict(list)
for vi,oi in vowners.items():
    if oi!=cloth_owner:weights['T2Awning_'+str(oi)].append(([vi],1.0));continue
    point=awning.data.vertices[vi].co
    u=max(0,min(1,(-point.x-.94)/.045));v=max(0,min(1,(point.y+1.25)/2.7))
    ui=min(7,int(u*8));vj=min(3,int(v*4));fu=u*8-ui;fv=v*4-vj
    for di,dj,w in [(0,0,(1-fu)*(1-fv)),(1,0,fu*(1-fv)),(0,1,(1-fu)*fv),(1,1,fu*fv)]:
        if w>1e-7:weights[f'T2Cloth_{ui+di}_{vj+dj}'].append(([vi],w))
skin(awning,arm,weights)
assert all(abs(sum(g.weight for g in v.groups)-1)<1e-5 for v in awning.data.vertices)
reference_rigid={oi:Matrix(owners[oi]['matrix']) for oi in rigid_owners}
for direction in ('Opening','Closing'):
    arm.animation_data_clear()
    length=50 if direction=='Opening' else 51
    for frame in range(1,length+1):
        source_frame=frame if direction=='Opening' else frame+84
        bpy.context.window.scene=source_scene
        source_scene.frame_set(source_frame);source_scene.view_layers[0].update()
        dep=source_scene.view_layers[0].depsgraph
        control=source_scene.objects['AWNING | CONTROL | Extension 0 to 1']
        e=control.evaluated_get(dep)['extension']
        matrices={oi:source_scene.objects[owners[oi]['source']].evaluated_get(dep).matrix_world.copy() for oi in rigid_owners}
        if source_frame in (50,85):assert e>.999,('Source extension not evaluated',source_frame,e)
        bpy.context.window.scene=stage
        stage.frame_set(frame)
        for name,u,v in lattice:
            rest=Vector((-.94-.045*u,-1.25+2.7*v,2.075))
            target=Vector((-.94-(.045+1.655*e)*u,rest.y,
                           2.075-.11*e*u-.018*e*math.sin(math.pi*u)*math.sin(math.pi*v)))
            bone=arm.pose.bones[name]
            key_matrix(bone,Matrix.Translation(target-rest)@bone.bone.matrix_local,frame)
        for oi in rigid_owners:
            matrix=matrices[oi]@reference_rigid[oi].inverted()
            bone=arm.pose.bones['T2Awning_'+str(oi)]
            key_matrix(bone,matrix@bone.bone.matrix_local,frame)
    action=arm.animation_data.action;action.name='T2Awning'+direction;action.use_fake_user=True;linear(action)
    animations.append(dict(rig=arm.name,action=action.name,frames=[1,length],direction=direction,
                           objects=[awning.name],bones=len(arm.data.bones),native_bound=False))

source_scene.frame_set(1);stage.frame_start=1;stage.frame_end=51;stage.render.fps=30
stage.frame_set(51);bpy.context.view_layer.update()
# Place markers for the integration chat; these are measurements, not script code.
for row in wheel_records:
    marker=bpy.data.objects.new('Mount | '+row['name'],None);stage.collection.objects.link(marker)
    marker.location=row['center_source_m'];marker['radius_m']=row['radius_m']
for name,point in prep['door_pivots_m'].items():
    marker=bpy.data.objects.new('Pivot | '+name,None);stage.collection.objects.link(marker);marker.location=point
stage['asset_scope']='Separate offline model source; exterior only. No game code or native binding.'
stage['default_closed_frame']=51
records=[]
for name,obj in objects.items():
    obj.data.calc_loop_triangles()
    splits={(li.vertex_index,tuple(obj.data.uv_layers['GameUV'].data[li.index].uv),
             tuple(round(v,5) for v in obj.data.corner_normals[li.index].vector)) for li in obj.data.loops}
    assert len(splits)<65000,(name,len(splits))
    records.append(dict(name=name,vertices=len(obj.data.vertices),triangles=len(obj.data.loop_triangles),
                        split_vertices=len(splits),rig=obj.parent.name if obj.parent else None))
report=dict(scope='Offline authored partitions and baked rigs; no native binding/game acceptance',
            default_closed_frame=51,parts=records,wheels=wheel_records,axle_origin_z_m=axle_height,
            animations=animations,awning_bones=len(arm.data.bones),door_sweeps=door_sweeps,
            vertex_owners={name:[rows[i] for i in range(len(objects[name].data.vertices))] for name,rows in owner_vertices.items()},
            structural_door_returns=returns,return_swatch_uv=return_uv,
            clean_boundary_pieces=clean_cut_pieces,
            discarded_zero_area_triangles=discarded,repaired_zero_corner_normals=repaired,
            animation_approximation='9 x 5 cloth lattice; measure against source before delivery')
(out/'rigs.json').write_text(json.dumps(report,indent=2)+'\n')
# Retain the reference scene only in this audit checkpoint; final export can remove it.
bpy.ops.wm.save_as_mainfile(filepath=str(out/'T2_Game_Source.blend'))
for frame,filename in [(51,'prepared-closed.png'),(1,'prepared-open.png')]:
    stage.frame_set(frame);stage.render.filepath=str(out/filename);bpy.ops.render.render(write_still=True)
print('RIGS_COMPLETE',len(records),len(animations),len(arm.data.bones),flush=True)
