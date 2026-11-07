"""Host-only priority packing of existing T2 UV islands, followed by fresh baking.

This changes GameUV only. SourceUV, mesh topology, source shader coordinates,
owner/part/motion labels and native mask semantics remain independent.
"""
from collections import defaultdict
import hashlib
import json
from pathlib import Path

import bpy
import numpy as np


def island_faces(mesh):
    """Connected face components across edges with identical corner UVs."""
    parent=list(range(len(mesh.polygons)))
    def find(i):
        while parent[i]!=i:
            parent[i]=parent[parent[i]];i=parent[i]
        return i
    uv=mesh.uv_layers['GameUV'].data;seen={}
    for p in mesh.polygons:
        loops=list(p.loop_indices)
        for a,b in zip(loops,loops[1:]+loops[:1]):
            va,vb=mesh.loops[a].vertex_index,mesh.loops[b].vertex_index
            ua,ub=tuple(uv[a].uv),tuple(uv[b].uv)
            if va>vb:va,vb,ua,ub=vb,va,ub,ua
            key=(va,vb,ua,ub)
            if key in seen:
                x,y=find(p.index),find(seen[key])
                if x!=y:parent[max(x,y)]=min(x,y)
            else:seen[key]=p.index
    groups=defaultdict(list)
    for p in mesh.polygons:groups[find(p.index)].append(p.index)
    return sorted(groups.values(),key=lambda ids:ids[0])


def geometry_hash(mesh):
    co=np.empty(len(mesh.vertices)*3,dtype=np.float32);mesh.vertices.foreach_get('co',co)
    normals=np.empty(len(mesh.loops)*3,dtype=np.float32);mesh.corner_normals.foreach_get('vector',normals)
    return dict(positions=hashlib.sha256(co.tobytes()).hexdigest(),
                normals=hashlib.sha256(normals.tobytes()).hexdigest(),
                topology=hashlib.sha256(str([tuple(p.vertices) for p in mesh.polygons]).encode()).hexdigest())


def face_priority(obj,p,owners,config):
    mesh=obj.data;owner=owners[mesh.attributes['T2Owner'].data[p.index].value]
    role=tuple(round(c*255) for c in mesh.color_attributes['T2SurfaceRole'].data[p.loop_start].color[:3])
    name=owner['source'];density=config['density_weights']
    # Exact inspected source regions select both license plates and their rims.
    # A world-space box also caught large connected bumper/body islands.
    region=mesh.attributes['SourceUVRegion'].data[p.index].value
    if owner['name'].startswith('T2 source |') and region in config['license_source_regions']:
        return 'license',density['license']
    if role==(64,64,64):return 'armor',density['armor']
    if role==(32,32,32):return 'body_paint',density['body_paint']
    if role==(32,224,96):return 'wheels',density['wheels']
    if role==(32,160,224):return 'glass',density['glass']
    if role==(160,160,160):return 'cloth',density['cloth']
    if role==(128,128,128):return 'rubber',density['rubber']
    if role==(96,96,96) and (
        'continuous welded' in name or 'continuous fitted guard' in name or
        name.startswith('Work light | protective bar')):
        return 'structural_metal',density['structural_metal']
    if name.startswith(('portable_generator','metal_jerrycan','small_lpg','Custom cooler','medical_box')):
        return 'roof_props',density['roof_props']
    if role in {(224,224,32),(192,192,32),(224,128,32),(192,96,32),(224,32,32),(192,32,64)}:
        return 'optics',density['optics']
    return 'hardware',density['hardware']


def measurements(mesh,groups,priorities):
    uv=mesh.uv_layers['GameUV'].data;mesh.calc_loop_triangles()
    area=np.zeros(len(mesh.polygons));uv_area=np.zeros(len(mesh.polygons))
    for t in mesh.loop_triangles:
        area[t.polygon_index]+=t.area
        a,b,c=[uv[li].uv for li in t.loops]
        uv_area[t.polygon_index]+=abs((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x))*.5
    records=[]
    for ids,(role,weight) in zip(groups,priorities):
        wa=float(area[ids].sum());ua=float(uv_area[ids].sum())
        records.append(dict(role=role,weight=weight,faces=len(ids),first_face=ids[0],world_area=wa,uv_area=ua,
                            density_2k=2048*(ua/wa)**.5 if wa>1e-12 else 0))
    return records


def repack(obj,owners,config_path,out):
    config=json.loads(Path(config_path).read_text())
    assert config['version']==1 and config['scope']=='T2 visible-surface 2K UV repack'
    assert all(np.isfinite(v) and v>0 for v in config['density_weights'].values())
    assert 0<config['margin_4k_px']<32
    mesh=obj.data;before_geometry=geometry_hash(mesh)
    groups=island_faces(mesh)
    priorities=[max((face_priority(obj,mesh.polygons[i],owners,config) for i in ids),key=lambda r:r[1]) for ids in groups]
    before=measurements(mesh,groups,priorities)
    uv=mesh.uv_layers['GameUV'].data
    for ids,row in zip(groups,before):
        if row['density_2k']<=1e-6:continue
        # Start at a common world-area density, then apply the semantic budget.
        scale=row['weight']/row['density_2k']
        loops=[li for pi in ids for li in mesh.polygons[pi].loop_indices]
        center=sum((uv[li].uv.copy() for li in loops),uv[loops[0]].uv.copy()*0)/len(loops)
        points=np.array([uv[li].uv[:] for li in loops],dtype=np.float64)
        extent=float(np.ptp(points,axis=0).max())
        minimum=config.get('minimum_island_extent_2k_before_pack',0)/2048
        if extent>1e-12:scale=max(scale,minimum/extent)
        for li in loops:uv[li].uv=center+(uv[li].uv-center)*scale
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.select_all(action='SELECT')
    print('UV_PRIORITY_PACK_BEGIN',len(groups),flush=True)
    bpy.ops.uv.pack_islands(rotate=True,rotate_method='CARDINAL',scale=True,
        margin_method='FRACTION',margin=config['margin_4k_px']/4096,
        merge_overlap=False,shape_method='CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')
    # Editing can rebuild CustomData. Never retain an RNA layer handle across it.
    uv=mesh.uv_layers['GameUV'];uv.active_render=True
    assert all(-1e-6<=v<=1.000001 for d in uv.data for v in d.uv)
    after_geometry=geometry_hash(mesh)
    assert before_geometry==after_geometry,'UV packing modified geometry or custom normals'
    after=measurements(mesh,groups,priorities)
    attr=mesh.attributes.new(name='T2UVIsland',type='INT',domain='FACE')
    for index,ids in enumerate(groups):
        for pi in ids:attr.data[pi].value=index
    summary={}
    for role in sorted(set(p[0] for p in priorities)):
        rows=[a for a in after if a['role']==role and a['world_area']>1e-9]
        if not rows:continue
        world=sum(a['world_area'] for a in rows);chart=sum(a['uv_area'] for a in rows)
        summary[role]=dict(islands=len(rows),world_area=world,uv_area=chart,density_2k=2048*(chart/world)**.5)
    report=dict(scope=config['scope'],config=config,islands=len(groups),geometry_unchanged=True,
        geometry_hashes=after_geometry,summary=summary,before=before,after=after,
        blender_version=bpy.app.version_string,normal_maps_require_rebake=True)
    mesh.calc_loop_triangles()
    corners=np.empty(len(mesh.loops)*2,dtype=np.float32)
    mesh.uv_layers['GameUV'].data.foreach_get('uv',corners)
    np.savez_compressed(Path(out)/'uv-repack-corners.npz',uv=corners.reshape(-1,2),
                        triangles=np.array([t.loops[:] for t in mesh.loop_triangles],dtype=np.int32),
                        geometry=np.array(json.dumps(after_geometry)))
    (Path(out)/'uv-repack.json').write_text(json.dumps(report,indent=2)+'\n')
    print('UV_PRIORITY_PACK_DONE',json.dumps(summary),flush=True)
    return report
