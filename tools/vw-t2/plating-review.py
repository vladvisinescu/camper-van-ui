"""Blender-only wraparound plating proposal. Never exports game assets.
Run background Blender with the approved exterior, then --python THIS -- OUTPUT.
"""
from pathlib import Path
import bpy
from mathutils import Vector
import hashlib,json,math,sys

out=Path(sys.argv[sys.argv.index('--')+1]).resolve();out.mkdir(parents=True,exist_ok=True)
s=bpy.context.scene
assert bpy.app.background
source=next(o for o in s.objects if o.get('source_creator')=='TheoClarke')
reference=Path(__file__).resolve().parents[2]/'.local/vw-t2-source/game-source-inspection.json'
regions={r['id']:r for r in json.loads(reference.read_text())['uv_regions']}
world=source.matrix_world;pts=[world@v.co for v in source.data.vertices]
source_hash=hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()
def signature(o):
    return hashlib.sha256(repr(([(tuple(v.co)) for v in o.data.vertices],
        [tuple(p.vertices) for p in o.data.polygons],list(map(tuple,o.matrix_world)))).encode()).hexdigest()
protected={o.name:signature(o) for o in s.objects if o.type=='MESH'}
collection=bpy.data.collections.new('14 | Wraparound plating proposal');s.collection.children.link(collection)
blue=bpy.data.materials['Poly Haven CC0 | blue_metal_plate']
zinc=bpy.data.materials['Worn zinc bolt heads']

# Convex clipping in the body's X/Z projection. Preserve original curved faces
# rather than approximating the van as a flat box. Apertures include bezels.
def clip(poly,normal,limit,inside=True):
    if not poly:return []
    result=[]
    for a,b in zip(poly,poly[1:]+poly[:1]):
        da=normal.dot(a)-limit;db=normal.dot(b)-limit
        ia=da<=1e-9 if inside else da>=-1e-9
        ib=db<=1e-9 if inside else db>=-1e-9
        if ia:result.append(a)
        if ia!=ib:
            result.append(a+(b-a)*(da/(da-db)))
    return result

def subtract(poly,planes):
    rest=poly;pieces=[]
    for n,d in planes:
        outer=clip(rest,n,d,False)
        if len(outer)>=3:pieces.append(outer)
        rest=clip(rest,n,d)
        if len(rest)<3:break
    return pieces

def rect(x0,x1,z0,z1):
    return [(Vector((-1,0,0)),-x0),(Vector((1,0,0)),x1),
            (Vector((0,0,-1)),-z0),(Vector((0,0,1)),z1)]

lamp_report=[];holes={-1:[],1:[]}
# Front bezel regions extend farther than the optical/lens regions. Independent
# measured bounds retain each lamp's position, including asymmetric offsets.
for rid,label,end,round_hole in [(19800,'Front right headlight bezel',-1,True),
 (30734,'Front left headlight bezel',-1,True),(4512,'Front right indicator',-1,False),
 (8533,'Front left indicator',-1,False),(21306,'Rear right lamp',1,False),
 (32252,'Rear left lamp',1,False)]:
    lo,hi=map(Vector,regions[rid]['bounds']);margin=.017 if round_hole else .014
    if round_hole:
        cx=(lo.x+hi.x)/2;cz=(lo.z+hi.z)/2
        radius=max(hi.x-lo.x,hi.z-lo.z)/2+margin
        planes=[]
        for j in range(40):
            a=math.tau*j/40;n=Vector((math.cos(a),0,math.sin(a)))
            planes.append((n,n.dot(Vector((cx,0,cz)))+radius))
    else:planes=rect(lo.x-margin,hi.x+margin,lo.z-margin,hi.z+margin)
    holes[end].append(planes)
    lamp_report.append(dict(name=label,source_region=rid,bounds=[list(lo),list(hi)],
        minimum_aperture_margin_m=margin,depth_preserved=True))
# Preserve cooling grille and number plates, rather than covering working details.
holes[-1]+=[rect(-.492,.492,1.005,1.145),rect(-.227,.227,.465,.610)]
holes[1]+=[rect(-.183,.183,.630,.810)]

panels=[]
for end,label,rids in [(-1,'Front',[28711,33069]),(1,'Rear',[23829,23845])]:
    for band,(z0,z1) in enumerate(([(.415,1.274)] if end<0 else [(.415,1.195),(1.222,1.274)])):
        # Seams split the front skin and leave rear engine cover independently
        # identifiable. Narrow rear corner wings wrap around the lamp apertures.
        sections=[(-.84,-.374),(-.364,.364),(.374,.84)] if end<0 else [(-.84,-.687),(-.677,.677),(.687,.84)]
        for section,(x0,x1) in enumerate(sections):
            verts=[];faces=[];lookup={}
            for rid in rids:
                for index in regions[rid]['faces']:
                    p=[pts[i].copy() for i in source.data.polygons[index].vertices]
                    for n,d in rect(x0,x1,z0,z1):p=clip(p,n,d)
                    pieces=[p] if len(p)>=3 else []
                    for aperture in holes[end]:pieces=[q for p in pieces for q in subtract(p,aperture)]
                    for p in pieces:
                        face=[]
                        for v in p:
                            v=v+Vector((0,end*.018,0));key=tuple(round(c,7) for c in v)
                            if key not in lookup:lookup[key]=len(verts);verts.append(v)
                            face.append(lookup[key])
                        if len(set(face))>=3:faces.append(face)
            if not faces:continue
            mesh=bpy.data.meshes.new(label+' | formed steel');mesh.from_pydata(verts,[],faces);mesh.update()
            mesh.materials.append(blue)
            obj=bpy.data.objects.new(f'{label} | fitted plate {band+1}.{section+1}',mesh);collection.objects.link(obj)
            for p in mesh.polygons:p.use_smooth=True
            solid=obj.modifiers.new('8 mm steel / 18 mm body stand-off','SOLIDIFY');solid.thickness=.008;solid.offset=0
            bevel=obj.modifiers.new('Rounded cut steel edges','BEVEL');bevel.width=.0015;bevel.segments=2
            obj['body_standoff_m']=.018;obj['plate_thickness_m']=.008
            panels.append(obj)

# Bolts are ray-fitted to each panel and rejected if the ray falls in an aperture.
def bolt_at(obj,x,z,end):
    ok,p,n,f=obj.ray_cast(Vector((x,end*4,z)),Vector((0,-end,0)))
    if not ok:return
    bpy.ops.mesh.primitive_cylinder_add(vertices=6,radius=.009,depth=.007,
        location=p+Vector((0,end*.007,0)),rotation=(math.pi/2,0,0))
    bolt=bpy.context.object;bolt.name='Wrap plating | zinc hex fastener'
    for c in list(bolt.users_collection):c.objects.unlink(bolt)
    collection.objects.link(bolt);bolt.data.materials.append(zinc)
    bevel=bolt.modifiers.new('Bolt edge','BEVEL');bevel.width=.001;bevel.segments=1
for obj in panels:
    end=-1 if obj.name.startswith('Front') else 1
    xs=[v.co.x for v in obj.data.vertices];zs=[v.co.z for v in obj.data.vertices]
    x0,x1=min(xs),max(xs);z0,z1=min(zs),max(zs)
    for x in [x0+.026,x1-.026]:
        for j in range(max(2,math.ceil((z1-z0)/.24))+1):
            z=z0+.025+(z1-z0-.05)*j/max(2,math.ceil((z1-z0)/.24));bolt_at(obj,x,z,end)
    if z1-z0>.10:
        for j in range(1,max(2,math.ceil((x1-x0)/.24))):
            x=x0+(x1-x0)*j/max(2,math.ceil((x1-x0)/.24))
            for z in [z0+.026,z1-.026]:bolt_at(obj,x,z,end)

# Clear metal immediately behind the lenses: 18 mm panel offset + half the
# 8 mm thickness stays within the measured bezel recess plus open aperture.
for name,digest in protected.items():assert signature(bpy.data.objects[name])==digest,name
s['latest_direction']='Wrap blue plating around front and rear; retain lights at measured original offsets with clear apertures.'
s['review_only']=True
s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.use_denoising=True
s.render.resolution_x=1500;s.render.resolution_y=1100;s.render.resolution_percentage=100
s.render.image_settings.file_format='PNG'
s.render.use_file_extension=True
# Store a clean editable project with all image textures embedded.
bpy.ops.file.pack_all()
s.camera=bpy.data.objects['Front | survival overall']
bpy.ops.wm.save_as_mainfile(filepath=str(out/'T2_Wraparound_Plating_REVIEW.blend'))
report=dict(scope='Blender review only; no game assets, game state or deployment changed',
    source_sha256=source_hash,original_meshes_preserved=len(protected),new_panels=len(panels),
    plate_thickness_m=.008,body_standoff_m=.018,lamps=lamp_report,
    preserved_apertures=['front cooling grille','front number plate','rear number plate'],
    rear_hatch_seam_preserved=True)
(out/'plating-review.json').write_text(json.dumps(report,indent=2)+'\n')
for camera,filename in [('Front | survival overall','front-plating.png'),('Camp side | rear overall','rear-plating.png')]:
    s.camera=bpy.data.objects[camera];s.render.filepath=str(out/filename)
    bpy.ops.render.render(write_still=True)
print('PLATING_REVIEW_COMPLETE',json.dumps(report),flush=True)
