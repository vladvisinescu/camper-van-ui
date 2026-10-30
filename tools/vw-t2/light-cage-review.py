"""Add sparse, substantial lamp guards to a separate Blender review copy.
Usage: background Blender PLATING.blend --python THIS -- OUTPUT_DIRECTORY.
No game payload changes. All lamp coordinates are read from the source mesh.
"""
from pathlib import Path
import bpy,hashlib,json,math,sys
from mathutils import Vector

assert bpy.app.background
out=Path(sys.argv[sys.argv.index('--')+1]).resolve();out.mkdir(parents=True,exist_ok=True)
s=bpy.context.scene
source=next(o for o in s.objects if o.get('source_creator')=='TheoClarke')
reference=Path(__file__).resolve().parents[2]/'.local/vw-t2-source/game-source-inspection.json'
regions={r['id']:r for r in json.loads(reference.read_text())['uv_regions']}
points=[source.matrix_world@v.co for v in source.data.vertices]
source_path=Path(bpy.data.filepath)
def signature(o):
    return hashlib.sha256(repr(([tuple(v.co) for v in o.data.vertices],
        [tuple(p.vertices) for p in o.data.polygons],list(map(tuple,o.matrix_world)))).encode()).hexdigest()
protected={o.name:signature(o) for o in s.objects if o.type=='MESH'}
collection=bpy.data.collections.new('15 | Sparse light cages | no wire mesh');s.collection.children.link(collection)
steel=bpy.data.materials['Blackened rack steel'];zinc=bpy.data.materials['Worn zinc bolt heads']

def tube(name,path,radius,material=steel,closed=False):
    path=list(map(Vector,path));verts=[];faces=[];sides=10
    for i,p in enumerate(path):
        before=path[(i-1)%len(path)] if closed or i else path[0]
        after=path[(i+1)%len(path)] if closed or i<len(path)-1 else path[-1]
        tangent=(after-before).normalized();ref=Vector((0,0,1))
        if abs(tangent.dot(ref))>.95:ref=Vector((1,0,0))
        u=tangent.cross(ref).normalized();v=tangent.cross(u).normalized()
        for j in range(sides):
            angle=math.tau*j/sides;verts.append(p+radius*(math.cos(angle)*u+math.sin(angle)*v))
    for i in range(len(path) if closed else len(path)-1):
        k=(i+1)%len(path)
        for j in range(sides):faces.append((i*sides+j,i*sides+(j+1)%sides,k*sides+(j+1)%sides,k*sides+j))
    if not closed:faces += [tuple(reversed(range(sides))),tuple((len(path)-1)*sides+j for j in range(sides))]
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.materials.append(material);me.update()
    obj=bpy.data.objects.new(name,me);collection.objects.link(obj)
    for p in me.polygons:p.use_smooth=len(p.vertices)==4
    return obj

records=[]
for rid,label,shape,end in [(19800,'Headlight right','round',-1),(30734,'Headlight left','round',-1),
 (4512,'Indicator right','indicator',-1),(8533,'Indicator left','indicator',-1),
 (21306,'Rear lamp right','rear',1),(32252,'Rear lamp left','rear',1)]:
    r=regions[rid];lo,hi=map(Vector,r['bounds']);center=(lo+hi)/2
    sign=1 if center.x>0 else -1
    # Rear lenses wrap around the corner. Align cages to that slope rather
    # than placing all guards on one global plane across the vehicle's end.
    normal=Vector((sign*.42,1,0)).normalized() if end>0 else Vector((0,-1,0))
    right=Vector((normal.y,-normal.x,0)).normalized()
    up=Vector((0,0,1))
    actual=[points[v] for f in r['faces'] for v in source.data.polygons[f].vertices]
    face_depth=max(normal.dot(v) for v in actual)
    radius=.0075 if shape!='indicator' else .006
    clearance=.030
    center+=normal*(face_depth+clearance+radius-normal.dot(center))
    def p(x,z):return center+right*x+up*z
    mounts=[]
    if shape=='round':
        extent=max(hi.x-lo.x,hi.z-lo.z)/2+.018
        ring=[p(extent*math.cos(math.tau*j/48),extent*math.sin(math.tau*j/48)) for j in range(48)]
        tube(label+' | circular perimeter',ring,.008,closed=True)
        # Three broad bars, never a close-spaced grid.
        for z in [-extent*.35,extent*.35]:
            x=math.sqrt(extent*extent-z*z)
            tube(label+' | broad horizontal bar',[p(-x,z),p(x,z)],radius)
        tube(label+' | central vertical bar',[p(0,-extent),p(0,extent)],radius)
        mounts=[p(signx*extent*.84,signz*extent*.54) for signx,signz in [(-1,-1),(1,-1),(-1,1),(1,1)]]
        bar_count=3
    else:
        projected=[right.dot(v-center) for v in actual]
        half_width=(max(projected)-min(projected))/2+.014
        half_height=(hi.z-lo.z)/2+.013
        ring=[p(-half_width,-half_height),p(half_width,-half_height),
              p(half_width,half_height),p(-half_width,half_height)]
        tube(label+' | open perimeter',ring,radius,closed=True)
        if shape=='rear':
            for z in [-half_height/3,half_height/3]:
                tube(label+' | spaced crossbar',[p(-half_width,z),p(half_width,z)],radius)
            tube(label+' | vertical protector',[p(0,-half_height),p(0,half_height)],radius)
            bar_count=3
        else:
            tube(label+' | single protective bar',[p(-half_width,0),p(half_width,0)],radius)
            bar_count=1
        mounts=ring
    for i,mount in enumerate(mounts):
        # Brackets anchor to the original body at the rim, outside the lens.
        inv=source.matrix_world.inverted()
        ok,hit,n,f=source.ray_cast(inv@(mount+normal*.002),(inv.to_3x3()@(-normal)).normalized())
        assert ok,(label,'missing body anchor')
        anchor=source.matrix_world@hit
        tube(label+' | stand-off bracket '+str(i+1),[anchor,mount],.009)
        tube(label+' | mounting bolt '+str(i+1),[anchor+normal*.020,anchor+normal*.027],.011,zinc)
    measured=normal.dot(center)-radius-face_depth
    assert measured>=clearance-1e-6
    records.append(dict(lamp=label,internal_bars=bar_count,bar_diameter_m=2*radius,
        minimum_lens_plane_clearance_m=measured,normal=list(normal),wire_mesh=False))

for name,digest in protected.items():assert signature(bpy.data.objects[name])==digest,name
s['light_guards']='Sparse 12–15mm bars; 30mm minimum front-plane lens stand-off; corner-aligned rear cages; no wire mesh.'
s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.use_denoising=True
s.render.resolution_x=1600;s.render.resolution_y=1200;s.render.resolution_percentage=100
# A little closer than the previous whole-van renders for easier lamp review.
for camera in [bpy.data.objects['Front | survival overall'],bpy.data.objects['Camp side | rear overall']]:
    if camera.data.type=='ORTHO':camera.data.ortho_scale*=.88
s.camera=bpy.data.objects['Front | survival overall']
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out/'T2_Sparse_Light_Cages_REVIEW.blend'))
report=dict(scope='Blender visual review only',source_file=str(source_path),
    source_sha256=hashlib.sha256(source_path.read_bytes()).hexdigest(),
    protected_meshes_unchanged=len(protected),cages=records)
(out/'light-cage-review.json').write_text(json.dumps(report,indent=2)+'\n')
for camera,filename in [('Front | survival overall','front-light-cages.png'),('Camp side | rear overall','rear-light-cages.png')]:
    s.camera=bpy.data.objects[camera];s.render.filepath=str(out/filename);bpy.ops.render.render(write_still=True)
print('LIGHT_CAGES_COMPLETE',json.dumps(report),flush=True)
