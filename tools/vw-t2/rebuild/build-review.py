"""Newly authored T2 review geometry. Offline Blender only; never packages a mod.

Run using a separate factory-startup background Blender process. The retained
model supplies measurements, never meshes, materials, UVs or animation data.
"""
from pathlib import Path
import bpy
import bmesh
import json
import math
import re
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / '.local/t2-rebuild-20261106'
EVIDENCE = ROOT / 'docs/evidence/t2-rebuild-20261106'
OUT.mkdir(parents=True, exist_ok=True)
EVIDENCE.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.unit_settings.scale_length = 1
scene.render.fps = 30
scene.frame_end = 121
scene['Scope'] = 'Blender review only. No native export, game, installation or deployment.'
scene['Construction'] = 'All review geometry authored afresh; former plating is the outer body.'
scene['Awning extension'] = 0.0
collections = {}
for name in ['01 Body panels', '02 Roof and trim', '03 Glazing', '04 Wheels and chassis',
             '05 Guards', '06 Roof cargo', '07 Awning', '08 Fittings', '09 Fasteners', 'Studio']:
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    collections[name] = c

def safe_name(name):
    # Blender's numeric name suffix parser can overflow on unrounded float text.
    return re.sub(r'-?\d+\.\d{6,}', lambda m: f'{float(m.group()):.4f}', name)

def link(obj, category):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    collections[category].objects.link(obj)
    return obj

def material(name, color, rough=.55, metal=0, weather=False):
    name=safe_name(name)
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color,1)
    m.use_nodes = True
    n = m.node_tree.nodes
    l = m.node_tree.links
    p = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
    p.inputs['Base Color'].default_value = (*color,1)
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    if weather:
        geo = n.new('ShaderNodeTexCoord')
        noise = n.new('ShaderNodeTexNoise'); noise.inputs['Scale'].default_value=42
        noise.inputs['Detail'].default_value=3.2; noise.inputs['Roughness'].default_value=.72
        l.new(geo.outputs['Object'],noise.inputs['Vector'])
        ramp=n.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position=.20
        ramp.color_ramp.elements[0].color=(*[v*.72 for v in color],1)
        ramp.color_ramp.elements[1].position=.80
        ramp.color_ramp.elements[1].color=(*[v*1.10 for v in color],1)
        l.new(noise.outputs['Fac'],ramp.inputs[0]); l.new(ramp.outputs[0],p.inputs['Base Color'])
        bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.13
        bump.inputs['Distance'].default_value=.00022
        l.new(noise.outputs['Fac'],bump.inputs['Height']);l.new(bump.outputs[0],p.inputs['Normal'])
    return m

paint=material('T2 | slightly lighter petrol enamel',(.043,.126,.153),.52,.12,True)
beige=material('T2 | warm darker beige roof',(.235,.190,.125),.58,.08,True)
charcoal=material('T2 | charcoal painted guards',(.027,.033,.036),.64,.18,True)
zinc=material('T2 | worn zinc fasteners',(.30,.32,.29),.45,.65)
steel=material('T2 | exposed satin steel',(.22,.25,.255),.38,.65)
rubber=material('T2 | rubber and seals',(.012,.015,.016),.85)
glass=material('T2 | smoked blue glazing',(.105,.18,.205),.23,.18)
dark=material('T2 | interior charcoal',(.018,.022,.024),.87)
taupe=material('T2 | taupe enamel chest',(.215,.177,.126),.63,.12,True)
brown=material('T2 | brown webbing',(.115,.065,.028),.9,0,True)
olive=material('T2 | olive jerrycan and medical box',(.11,.145,.075),.68,.12,True)
red=material('T2 | faded oxide red',(.29,.048,.024),.65,.18,True)
yellow=material('T2 | aged generator yellow',(.53,.315,.055),.65,.12,True)
cloth=material('T2 | warm woven canopy',(.44,.43,.325),.9,0,True)
white=material('T2 | old ivory trim and hubcaps',(.62,.60,.49),.43,.25,True)
lamp=material('T2 | unlit headlamp optic',(.57,.60,.53),.28,.32)
amber=material('T2 | amber optic',(.57,.175,.023),.32,.15)
tailred=material('T2 | red rear optic',(.33,.017,.012),.32,.12)
rust=material('T2 | local seam oxide',(.12,.047,.018),.88)

# Native-editable material construction: localized wear follows authored panel UV
# edges. It is not floating decal geometry and does not require the old atlas.
def add_panel_wear(mat):
    n=mat.node_tree.nodes;l=mat.node_tree.links
    p=next(x for x in n if x.type=='BSDF_PRINCIPLED')
    existing=p.inputs['Base Color'].links[0].from_socket
    tc=n.new('ShaderNodeTexCoord');sep=n.new('ShaderNodeSeparateXYZ');l.new(tc.outputs['UV'],sep.inputs[0])
    def mathnode(op,a,b):
        o=n.new('ShaderNodeMath');o.operation=op
        for index,val in enumerate((a,b)):
            if isinstance(val,(int,float)):o.inputs[index].default_value=val
            else:l.new(val,o.inputs[index])
        return o.outputs[0]
    edge=mathnode('MINIMUM',mathnode('MINIMUM',sep.outputs['X'],mathnode('SUBTRACT',1,sep.outputs['X'])),
                  mathnode('MINIMUM',sep.outputs['Y'],mathnode('SUBTRACT',1,sep.outputs['Y'])))
    grain=n.new('ShaderNodeTexNoise');grain.inputs['Scale'].default_value=155;grain.inputs['Detail'].default_value=2.7
    l.new(tc.outputs['Object'],grain.inputs[0])
    varying_width=mathnode('ADD',mathnode('MULTIPLY',grain.outputs['Fac'],.024),.002)
    chips=mathnode('MULTIPLY',mathnode('LESS_THAN',edge,varying_width),mathnode('GREATER_THAN',grain.outputs['Fac'],.52))
    mix=n.new('ShaderNodeMixRGB');mix.blend_type='MIX';l.new(chips,mix.inputs[0]);l.new(existing,mix.inputs[1])
    mix.inputs[2].default_value=(.13,.055,.023,1);l.new(mix.outputs[0],p.inputs['Base Color'])
    mat['wear']='Broken paint and local oxide restricted to authored panel boundaries'
add_panel_wear(paint)

def mesh_obj(name, verts, faces, mat, cat, role='', motion='Body', uvs=None):
    name=safe_name(name)
    me=bpy.data.meshes.new(name+' mesh');me.from_pydata(verts,[],faces);me.update()
    obj=bpy.data.objects.new(name,me);collections[cat].objects.link(obj)
    me.materials.append(mat)
    obj['role']=role or cat;obj['motion_group']=motion;obj['newly_authored']=True
    if uvs is not None:
        uv=me.uv_layers.new(name='ReviewUV')
        for poly in me.polygons:
            for li in poly.loop_indices:uv.data[li].uv=uvs[me.loops[li].vertex_index]
    return obj

def bevel(obj, width=.005, segments=2):
    m=obj.modifiers.new('Small manufactured edge bevel','BEVEL');m.width=width;m.segments=segments
    m=obj.modifiers.new('Weighted corner normals','WEIGHTED_NORMAL');m.keep_sharp=True;m.weight=30
    return obj

def box(name, center, size, mat, cat, radius=.004, motion='Body'):
    name=safe_name(name)
    bpy.ops.mesh.primitive_cube_add(size=1,location=center)
    o=bpy.context.object;o.name=name;o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    link(o,cat);o.data.materials.append(mat)
    o['role']=cat;o['motion_group']=motion;o['newly_authored']=True
    if radius:bevel(o,min(radius,min(size)*.35),1)
    return o

def cylinder(name, a, b, radius, mat, cat, sides=12, motion='Body', bevel_width=0):
    name=safe_name(name)
    a,b=Vector(a),Vector(b);d=b-a
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=radius,depth=d.length,location=(a+b)/2)
    o=bpy.context.object;o.name=name;o.rotation_mode='QUATERNION'
    o.rotation_quaternion=Vector((0,0,1)).rotation_difference(d.normalized())
    link(o,cat);o.data.materials.append(mat)
    o['role']=cat;o['motion_group']=motion;o['newly_authored']=True
    for p in o.data.polygons:p.use_smooth=len(p.vertices)==4
    if bevel_width:bevel(o,bevel_width,1)
    return o

def tube(name, pts, radius, mat, cat, sides=8, closed=False, motion='Body'):
    pts=[Vector(p) for p in pts];verts=[]
    for i,p in enumerate(pts):
        t=(pts[(i+1)%len(pts)]-pts[(i-1)%len(pts)] if closed else
           pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
        axis=Vector((0,0,1)) if abs(t.z)<.9 else Vector((1,0,0))
        u=t.cross(axis).normalized();v=t.cross(u).normalized()
        for j in range(sides):verts.append(p+radius*(math.cos(j*math.tau/sides)*u+math.sin(j*math.tau/sides)*v))
    faces=[]
    for i in range(len(pts) if closed else len(pts)-1):
        for j in range(sides):faces.append((i*sides+j,i*sides+(j+1)%sides,((i+1)%len(pts))*sides+(j+1)%sides,((i+1)%len(pts))*sides+j))
    if not closed:
        faces.extend([tuple(reversed(range(sides))),tuple((len(pts)-1)*sides+j for j in range(sides))])
    o=mesh_obj(name,verts,faces,mat,cat,motion=motion)
    for p in o.data.polygons:p.use_smooth=len(p.vertices)==4
    return o

def tupper(z):return max(0,min(1,(z-1.28)/.48))
def width(z):
    t=tupper(z)
    return .862-.125*t-.014*max(0,(.78-z)/.42)
def side_pos(sign,q,z):
    t=tupper(z);f=(q+1.86)/3.82
    return Vector((sign*width(z),q+t*(.26*(1-f)-.10*f),z))
def front_pos(u,z):
    t=tupper(z)
    return Vector((width(z)*u,-1.86+.26*t-(.23-.08*t)*math.sqrt(max(0,1-u*u)),z))
def rear_pos(u,z):
    t=tupper(z)
    return Vector((width(z)*u,1.96-.10*t+.16*math.sqrt(max(0,1-u*u)),z))
def sample_normal(fn,u,z,outward):
    du=fn(u+.00001,z)-fn(u-.00001,z)
    dz=fn(u,z+.00001)-fn(u,z-.00001)
    n=du.cross(dz).normalized()
    if n.dot(Vector(outward))<0:n=-n
    return n

body_panels=[]
def patch(name, fn, us, zs, mat, outward, motion='Body', bottom=None, category='01 Body panels', thickness=.003):
    verts=[];uv=[]
    for j,tz in enumerate(zs):
        for i,u in enumerate(us):
            z=tz if bottom is None else bottom(u)+(tz-zs[0])/(zs[-1]-zs[0])*(zs[-1]-bottom(u))
            verts.append(fn(u,z));uv.append((i/(len(us)-1),j/(len(zs)-1)))
    faces=[]
    for j in range(len(zs)-1):
        for i in range(len(us)-1):
            a=j*len(us)+i;f=(a,a+1,a+1+len(us),a+len(us))
            n=(verts[f[1]]-verts[f[0]]).cross(verts[f[2]]-verts[f[0]])
            faces.append(f if n.dot(Vector(outward))>0 else tuple(reversed(f)))
    o=mesh_obj(name,verts,faces,mat,category,'Integrated body skin' if category=='01 Body panels' else category,motion,uv)
    if thickness:
        m=o.modifiers.new('Body thickness inward only','SOLIDIFY');m.thickness=thickness;m.offset=-1;m.use_even_offset=True
    for p in o.data.polygons:p.use_smooth=True
    o['outer_skin']=category=='01 Body panels';o['no_legacy_shell']=True
    if o['outer_skin']:body_panels.append(o)
    return o

def seq(a,b,n):return [a+(b-a)*i/n for i in range(n+1)]
def arch_bottom(q):
    z=.365
    for c in [-1.13432419,1.23986065]:
        d=q-c;r=.383
        if abs(d)<r:z=max(z,.33356+math.sqrt(r*r-d*d))
    return z

side_surfaces={}
for sign,label in [(-1,'Right'),(1,'Left')]:
    fn=lambda q,z,s=sign:side_pos(s,q,z)
    ranges=[(-1.86,-.746,'Cab door','DoorFront'+label),(-.742,.496,'Middle panel','DoorMiddleRight' if sign==-1 else 'Body'),(.500,1.96,'Rear quarter','Body')]
    for a,b,name,motion in ranges:
        us=seq(a,b,max(12,round((b-a)/.045)))
        o=patch(f'Body | {label} {name}',fn,us,seq(.365,1.28,8),paint,(sign,0,0),motion,arch_bottom)
        side_surfaces[(sign,name)]=o
    columns=[-1.86,-1.73,-.78,-.64,.43,.57,1.72,1.96]
    windows=[(-1.73,-.78,'Front'+label,'DoorFront'+label),(-.64,.43,'Middle'+label,'DoorMiddleRight' if sign==-1 else 'Body'),(.57,1.72,'Rear'+label,'Body')]
    for i,(a,b) in enumerate(zip(columns,columns[1:])):
        is_window=i in [1,3,5]
        motion='DoorFront'+label if i<=1 else ('DoorMiddleRight' if sign==-1 and i<=3 else 'Body')
        if is_window:
            for za,zb in [(1.28,1.305),(1.695,1.76)]:
                patch(f'Body | {label} window sill {i} {za}',fn,seq(a,b,7),seq(za,zb,1),paint,(sign,0,0),motion)
        else:patch(f'Body | {label} pillar {i}',fn,seq(a,b,2),seq(1.28,1.76,6),paint,(sign,0,0),motion)
    for a,b,name,motion in windows:
        # Glazing occupies an actual aperture; there is no solid skin behind it.
        glassfn=lambda q,z,f=fn,s=sign:f(q,z)-Vector((s*.003,0,0))
        g=patch('Glass | '+name,glassfn,seq(a+.011,b-.011,6),seq(1.316,1.684,3),glass,(sign,0,0),motion,category='03 Glazing',thickness=.003)
        border=[fn(a+.006,1.310),fn(b-.006,1.310),fn(b-.006,1.690),fn(a+.006,1.690)]
        tube('Seal | '+name,border,.010,rubber,'02 Roof and trim',8,True,motion)
        guard=lambda q,z,f=fn,s=sign:f(q,z)+Vector((s*.027,0,0))
        frame=[guard(a+.014,1.318),guard(b-.014,1.318),guard(b-.014,1.682),guard(a+.014,1.682)]
        tube('Guard | '+name+' perimeter',frame,.010,charcoal,'05 Guards',8,True,motion)
        for z in [1.397,1.492,1.587]:
            tube('Guard | '+name+' crossbar '+str(z),[guard(q,z) for q in seq(a+.014,b-.014,8)],.008,charcoal,'05 Guards',8,False,motion)
        # Small integral bridges connect the offset guard to the supported perimeter.
        for q in [a+.017,b-.017]:
            for z in [1.322,1.678]:cylinder('Guard | '+name+' seated bridge',fn(q,z),guard(q,z),.012,charcoal,'05 Guards',8,motion)

print('BUILD_STAGE side body and windows complete',flush=True)
# Nose/rear lower body, one skin with seams rather than shells stacked above it.
for fn,label,outward,parts in [(front_pos,'Front',(0,-1,0),[(-1,-.43),(-.427,.427),(.43,1)]),(rear_pos,'Rear',(0,1,0),[(-1,-.79),(-.787,.787),(.79,1)])]:
    for i,(a,b) in enumerate(parts):
        end_z=1.208 if label=='Rear' and i==1 else 1.28
        patch(f'Body | {label} integrated panel {i+1}',fn,seq(a,b,16),seq(.365,end_z,9),paint,outward,'Body')
        if label=='Rear' and i==1:
            patch('Body | Rear hatch lower return',fn,seq(a,b,16),seq(1.212,1.28,2),paint,outward,'DoorRear')
    for a,b in [(-1,-.80),(.80,1)]:patch('Body | '+label+' corner pillar '+str(a),fn,seq(a,b,8),seq(1.28,1.76,10),paint,outward,'Body')
    for za,zb in [(1.28,1.31),(1.69,1.76)]:patch('Body | '+label+' window return '+str(za),fn,seq(-.80,.80,28),seq(za,zb,2),paint,outward,'DoorRear' if label=='Rear' else 'Body')
    motion='DoorRear' if label=='Rear' else 'Body'
    window_name='Windshield' if label=='Front' else 'RearHatch'
    inward=Vector(outward)*-.004
    patch('Glass | '+window_name,lambda u,z,f=fn,i=inward:f(u,z)+i,seq(-.787,.787,16),seq(1.322,1.678,4),glass,outward,motion,category='03 Glazing')
    contour=[fn(u,1.315) for u in seq(-.794,.794,28)]+[fn(.794,z) for z in seq(1.315,1.685,5)[1:]]+[fn(u,1.685) for u in seq(.794,-.794,28)[1:]]+[fn(-.794,z) for z in seq(1.685,1.315,5)[1:-1]]
    tube('Seal | '+window_name,contour,.010,rubber,'02 Roof and trim',8,True,motion)
    offset=Vector(outward)*.035
    tube('Guard | '+window_name+' perimeter',[p+offset for p in contour],.011,charcoal,'05 Guards',8,True,motion)
    for z in [1.39,1.485,1.58]:tube('Guard | '+window_name+' crossbar '+str(z),[fn(u,z)+offset for u in seq(-.79,.79,24)],.009,charcoal,'05 Guards',8,False,motion)
    for u in [-.79,.79]:
        for z in [1.33,1.67]:cylinder('Guard | '+window_name+' bridge',fn(u,z),fn(u,z)+offset,.013,charcoal,'05 Guards',8,motion)

# Closed new roof, constructed with shaped perimeter rings and an inner flat top.
perimeter=[front_pos(u,1.76) for u in seq(-1,1,24)]+[side_pos(1,q,1.76) for q in seq(-1.86,1.96,18)[1:]]+[rear_pos(u,1.76) for u in seq(1,-1,24)[1:]]+[side_pos(-1,q,1.76) for q in seq(1.96,-1.86,18)[1:-1]]
verts=[];N=len(perimeter)
for inset,z in [(0,1.76),(.008,1.795),(.025,1.835),(.055,1.88),(.10,1.917),(.16,1.939)]:
    for p in perimeter:
        x=p.x*(.737-inset)/.737
        y=.15+(p.y-.15)*(1-inset/1.9)
        verts.append((x,y,z))
faces=[]
for k in range(5):
    for i in range(N):faces.append((k*N+i,k*N+(i+1)%N,(k+1)*N+(i+1)%N,(k+1)*N+i))
faces.append(tuple(5*N+i for i in range(N)))
roof=mesh_obj('Roof | formed beige outer skin',verts,faces,beige,'02 Roof and trim','Roof outer skin')
bm=bmesh.new();bm.from_mesh(roof.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(roof.data);bm.free()
for p in roof.data.polygons:p.use_smooth=True
m=roof.modifiers.new('Roof thickness inward','SOLIDIFY');m.thickness=.004;m.offset=-1
roof['outer_skin']=True;roof['no_legacy_shell']=True
tube('Roof | continuous gutter',[p+Vector((0,0,.023)) for p in perimeter],.012,beige,'02 Roof and trim',8,True)
box('Cab | enclosed floor',(0,.08,.42),(1.63,3.80,.065),dark,'04 Wheels and chassis',.008)
box('Cab | dark dashboard',(0,-1.66,1.15),(1.40,.24,.15),dark,'04 Wheels and chassis',.025)
for x in [-.42,.42]:
    box('Cab | simple seat cushion '+str(x),(x,-1.13,.79),(.45,.47,.15),dark,'04 Wheels and chassis',.035)
    box('Cab | simple seat back '+str(x),(x,-.91,1.04),(.45,.13,.49),dark,'04 Wheels and chassis',.035)
cylinder('Cab | steering rim support',(.42,-1.65,1.0),(.42,-1.45,1.17),.018,charcoal,'04 Wheels and chassis')

# Four newly authored tire profiles, rolled around the native source X axis.
for sign,label in [(-1,'Right'),(1,'Left')]:
    for y,axle in [(-1.13432419,'Front'),(1.23986065,'Rear')]:
        cx=sign*.715213;cz=.33356
        profile=[(-.110,.210),(-.118,.258),(-.111,.299),(-.090,.326),(-.062,.337),(.062,.337),(.090,.326),(.111,.299),(.118,.258),(.110,.210)]
        vs=[];fs=[];S=48
        for dx,r in profile:
            for i in range(S):
                th=i*math.tau/S;vs.append((cx+sign*dx,y+r*math.sin(th),cz+r*math.cos(th)))
        for j in range(len(profile)):
            for i in range(S):fs.append((j*S+i,j*S+(i+1)%S,((j+1)%len(profile))*S+(i+1)%S,((j+1)%len(profile))*S+i))
        o=mesh_obj('Wheel | '+axle+label+' tire',vs,fs,rubber,'04 Wheels and chassis','Tire','Wheel'+axle+label)
        for p in o.data.polygons:p.use_smooth=True
        # Small tread blocks are silhouette-sized, not fine geometry from a source scan.
        for i in range(40):
            th=i*math.tau/40
            ob=box('Wheel | '+axle+label+' tread '+str(i),(cx,y+.337*math.sin(th),cz+.337*math.cos(th)),(.135,.018,.008),rubber,'04 Wheels and chassis',0,'Wheel'+axle+label)
            ob.rotation_euler.x=-th
        start=Vector((cx+sign*.103,y,cz));end=Vector((cx+sign*.126,y,cz))
        cylinder('Wheel | '+axle+label+' pressed rim',start,end,.212,charcoal,'04 Wheels and chassis',32,'Wheel'+axle+label)
        cylinder('Wheel | '+axle+label+' ivory hubcap',end,end+Vector((sign*.016,0,0)),.160,white,'04 Wheels and chassis',32,'Wheel'+axle+label,.003)
        cylinder('Wheel | '+axle+label+' center cap',end+Vector((sign*.017,0,0)),end+Vector((sign*.022,0,0)),.045,steel,'04 Wheels and chassis',20,'Wheel'+axle+label)
for y in [-1.13432419,1.23986065]:cylinder('Chassis | axle '+str(y),(-.72,y,.33356),(.72,y,.33356),.045,charcoal,'04 Wheels and chassis',12)

# Front and rear bumpers and connected guards follow the same compact design.
for y,label in [(-2.13,'Front'),(2.15,'Rear')]:
    tube('Bumper | '+label,[(-.87,y*.96,.405),(-.73,y,.405),(.73,y,.405),(.87,y*.96,.405)],.040,white,'05 Guards',12)
    gy=y+(-.075 if y<0 else .075)
    tube('Guard | '+label+' connected frame',[(-.73,gy,.42),(-.73,gy,1.12),(.73,gy,1.12),(.73,gy,.42)],.025,charcoal,'05 Guards',10)
    for z in [.45,.73]:tube('Guard | '+label+' horizontal '+str(z),[(-.73,gy,z),(.73,gy,z)],.022,charcoal,'05 Guards',10)
    for x in [-.25,.25]:cylinder('Guard | '+label+' upright',(x,gy,.45),(x,gy,1.12),.020,charcoal,'05 Guards',10)
    for x in [-.61,.61]:
        cylinder('Guard | '+label+' body bracket',(x,y,.46),(x,gy,.46),.026,charcoal,'05 Guards',10)
    if label=='Front':
        for x in [-.52,.52]:
            box('Recovery | mount',(x,gy,.39),(.022,.11,.06),charcoal,'05 Guards',.003)
            pts=[(x+.043*math.cos(a),gy-.04,.335+.052*math.sin(a)) for a in seq(0,math.tau,20)[:-1]]
            tube('Recovery | faded red shackle',pts,.011,red,'05 Guards',8,True)

for x in [-.58,.58]:
    u=x/width(.94);p=front_pos(u,.94);normal=sample_normal(front_pos,u,.94,(0,-1,0))
    cylinder('Lamp | headlight rubber seat',p-normal*.002,p+normal*.012,.116,rubber,'08 Fittings',32)
    cylinder('Lamp | ivory headlight rim',p+normal*.012,p+normal*.024,.110,white,'08 Fittings',32)
    cylinder('Lamp | headlight lens',p+normal*.024,p+normal*.027,.094,lamp,'08 Fittings',32)
    for dz in [-.065,0,.065]:
        cylinder('Lamp | optical flute',(x-.071,p.y-.030,.94+dz),(x+.071,p.y-.030,.94+dz),.0018,steel,'08 Fittings',6)
    circle=[p+normal*.047+Vector((.126*math.cos(a),0,.126*math.sin(a))) for a in seq(0,math.tau,24)[:-1]]
    tube('Lamp | connected headlight cage',circle,.008,charcoal,'05 Guards',8,True)
    cylinder('Lamp | headlight cage cross',(x-.12,p.y-.052,.94),(x+.12,p.y-.052,.94),.007,charcoal,'05 Guards',8)
    cylinder('Lamp | headlight cage upright',(x,p.y-.052,.82),(x,p.y-.052,1.06),.007,charcoal,'05 Guards',8)
    for a in [0,math.pi/2,math.pi,3*math.pi/2]:
        endpoint=p+normal*.047+Vector((.126*math.cos(a),0,.126*math.sin(a)))
        support=front_pos(endpoint.x/width(endpoint.z),endpoint.z)
        cylinder('Lamp | headlight cage seated support',support,endpoint,.008,charcoal,'05 Guards',8)
    p2=front_pos(x/width(.665),.665)
    box('Lamp | front indicator',(x,p2.y-.012,.665),(.145,.027,.054),amber,'08 Fittings',.009)
    pr=rear_pos(x/width(.71),.71)
    box('Lamp | rear vertical optic',(x,pr.y+.016,.71),(.075,.025,.23),tailred,'08 Fittings',.012)
for z in [1.16,1.185,1.21]:
    tube('Nose | recessed air vent '+str(z),[front_pos(u,z)+Vector((0,-.001,0)) for u in seq(-.28,.28,16)],.003,dark,'08 Fittings',6)

# Original newly drawn registration artwork, not pixels copied from the old atlas.
for y,rot,label in [(-2.119,(math.pi/2,0,0),'Front'),(2.140,(math.pi/2,0,math.pi),'Rear')]:
    box('Plate | '+label+' ivory backing',(0,y,.53),(.32,.008,.09),white,'08 Fittings',.004)
    cu=bpy.data.curves.new('Registration lettering','FONT');cu.body='TMC 194';cu.align_x='CENTER';cu.size=.057;cu.extrude=.0002;cu.resolution_u=3
    o=bpy.data.objects.new('Plate | '+label+' lettering',cu);collections['08 Fittings'].objects.link(o)
    o.location=(0,y+(-.005 if y<0 else .005),.511);o.rotation_euler=rot;cu.materials.append(paint)

print('BUILD_STAGE body wheels guards complete',flush=True)
# Panel fasteners: bind to the newly built outer surface and record real footprint checks.
contacts=[]
def washer(name,p,n,tree,ro=.007,ri=.0034,h=.0013):
    u=n.cross(Vector((0,0,1)) if abs(n.z)<.9 else Vector((1,0,0))).normalized();v=n.cross(u)
    vs=[];F=[];S=8
    for z,r in [(0,ro),(h,ro),(h,ri),(0,ri)]:
        for i in range(S):
            q=p+(u*math.cos(i*math.tau/S)+v*math.sin(i*math.tau/S))*r
            hit,nr,idx,d=tree.ray_cast(q+n*.02,-n,.04)
            assert hit is not None,('Washer contact misses support',name)
            vs.append(hit+n*z)
    for k in range(4):
        for i in range(S):F.append((k*S+i,k*S+(i+1)%S,((k+1)%4)*S+(i+1)%S,((k+1)%4)*S+i))
    return mesh_obj(name,vs,F,zinc,'09 Fasteners','Seated washer')

def fixing(name,target,fn,u,z,outward):
    p=fn(u,z);n=sample_normal(fn,u,z,outward)
    # Contact is measured against actual authored surface triangles, not only the formula.
    tree=BVHTree.FromPolygons([v.co for v in target.data.vertices],[list(p.vertices) for p in target.data.polygons])
    hit,normal,index,d=tree.find_nearest(p)
    if normal.dot(Vector(outward))<0:normal=-normal
    p=hit;n=normal.normalized()
    w=washer(name+' washer',p,n,tree)
    w['motion_group']=target['motion_group']
    head=cylinder(name+' hex head',p+n*.0013,p+n*.0045,.006,zinc,'09 Fasteners',6,target['motion_group'])
    for o in [w,head]:o['mount_target']=target.name;o['mount_normal']=list(n);o['mount_anchor']=list(p)
    w['fastener_id']=name;w['fastener_role']='washer'
    head['fastener_id']=name;head['fastener_role']='head'
    head['shaft_embed_m']=.006
    tang=n.cross(Vector((0,0,1)) if abs(n.z)<.9 else Vector((1,0,0))).normalized();other=n.cross(tang)
    gaps=[]
    for i in range(12):
        q=p+.0068*(math.cos(i*math.tau/12)*tang+math.sin(i*math.tau/12)*other)
        loc,nr,idx,dist=tree.ray_cast(q+n*.02,-n,.04)
        if loc is not None:gaps.append((q-loc).dot(n))
    actual_gaps=[]
    for v in w.data.vertices:
        # Outer/inner underside rings are vertices 0..7 and 24..31.
        if v.index not in list(range(8))+list(range(24,32)):continue
        loc,nr,idx,dist=tree.find_nearest(v.co)
        actual_gaps.append(dist)
    contacts.append(dict(name=name,target=target.name,anchor=list(p),normal=list(n),center_gap_m=tree.find_nearest(p)[3],
                         washer='Surface-fitted underside, uniform thickness',
                         footprint_samples=len(actual_gaps),max_footprint_gap_m=max(actual_gaps),
                         nominal_flat_washer_gap_m=max(gaps) if gaps else None))

for (sign,name),target in side_surfaces.items():
    fn=lambda q,z,s=sign:side_pos(s,q,z)
    a=min(v.co.y for v in target.data.vertices);b=max(v.co.y for v in target.data.vertices)
    for q in seq(a+.045,b-.045,max(3,round((b-a)/.24))):
        for z in [1.24,.409]:
            if z>arch_bottom(q)+.026:fixing('Fixing | '+target.name+f' {q:.3f} {z}',target,fn,q,z,(sign,0,0))
    for q in [a+.034,b-.034]:
        for z in [.64,.88,1.07]:
            if z>arch_bottom(q)+.025:fixing('Fixing | '+target.name+f' seam {q:.3f} {z}',target,fn,q,z,(sign,0,0))
for target in body_panels:
    if not target.name.startswith(('Body | Front integrated','Body | Rear integrated')):continue
    fn=front_pos if 'Front' in target.name else rear_pos;out=(0,-1,0) if 'Front' in target.name else (0,1,0)
    us=[v.co.x/width(v.co.z) for v in target.data.vertices];a=min(us);b=max(us)
    upper=min(1.24,max(v.co.z for v in target.data.vertices)-.04)
    for u in seq(a+.045,b-.045,max(2,round((b-a)*4))):
        for z in [.415,upper]:fixing('Fixing | '+target.name+f' {u:.3f} {z}',target,fn,u,z,out)

print('BUILD_STAGE fasteners complete',len(contacts),flush=True)
# Simple flush handles, mirrors and small body fittings, all newly authored.
for sign,label in [(-1,'Right'),(1,'Left')]:
    for q,z,motion in [(-.86,1.11,'DoorFront'+label),(.32,1.13,'DoorMiddleRight' if sign==-1 else 'Body')]:
        p=side_pos(sign,q,z);p.x+=sign*.009
        box('Handle | '+label+str(q),p,(.018,.105,.019),charcoal,'08 Fittings',.005,motion)
    a=side_pos(sign,-1.67,1.35);b=a+Vector((sign*.16,-.03,.03))
    cylinder('Mirror | '+label+' stem',a,b,.008,charcoal,'08 Fittings',8,'DoorFront'+label)
    box('Mirror | '+label+' housing',b+Vector((0,0,.055)),(.035,.085,.13),charcoal,'08 Fittings',.014,'DoorFront'+label)
    box('Mirror | '+label+' face',b+Vector((sign*.019,0,.055)),(.004,.070,.112),steel,'08 Fittings',.009,'DoorFront'+label)

# Rack with pads seated on its new roof; final base height follows roof top.
roof_tree=BVHTree.FromPolygons([v.co for v in roof.data.vertices],[list(p.vertices) for p in roof.data.polygons])
def roof_pad(x,q):
    base=[]
    for yy in seq(q-.05,q+.05,2):
        for xx in seq(x-.06,x+.06,2):
            hit,n,idx,d=roof_tree.ray_cast(Vector((xx,yy,3)),Vector((0,0,-1)),2)
            assert hit is not None
            base.append(hit)
    top=max(v.z for v in base)+.009
    vs=base+[Vector((p.x,p.y,top)) for p in base]
    fs=[]
    for i in [0,1,3,4]:
        fs.extend([(i,i+3,i+4,i+1),(i+9,i+10,i+13,i+12)])
    edge=[0,1,2,5,8,7,6,3]
    for a,b in zip(edge,edge[1:]+edge[:1]):fs.append((a,b,b+9,a+9))
    o=mesh_obj('Rack | surface fitted roof pad',vs,fs,rubber,'06 Roof cargo','Fitted roof support')
    o['mount_target']=roof.name;o['contact_vertices']=list(range(9))
    return top
for x in [-.59,.59]:
    for q in [-.25,.55,1.48]:
        top=roof_pad(x,q)
        box('Rack | foot',(x,q,(top+2.012)/2),(.035,.04,2.012-top),charcoal,'06 Roof cargo',.003)
for z in [2.012,2.145]:
    tube('Rack | welded perimeter '+str(z),[(-.63,-.35,z),(.63,-.35,z),(.63,1.65,z),(-.63,1.65,z)],.017,charcoal,'06 Roof cargo',8,True)
for x in [-.63,.63]:
    for y in [-.35,.10,.65,1.2,1.65]:cylinder('Rack | upright',(x,y,2.012),(x,y,2.145),.015,charcoal,'06 Roof cargo',8)
for y in seq(-.31,1.61,11):box('Rack | deck slat '+str(y),(0,y,2.020),(1.24,.032,.020),charcoal,'06 Roof cargo',.002)

box('Chest | taupe body',(0,.35,2.190),(1.05,.57,.29),taupe,'06 Roof cargo',.027)
box('Chest | lid',(0,.35,2.356),(1.08,.60,.055),taupe,'06 Roof cargo',.018)
for x in [-.34,.34]:
    box('Chest | webbing top',(x,.35,2.387),(.033,.61,.008),brown,'06 Roof cargo',.002)
    for y in [.047,.653]:
        box('Chest | webbing down',(x,y,2.217),(.033,.008,.335),brown,'06 Roof cargo',.002)
        box('Chest | ratchet frame',(x,y+(-.012 if y<.1 else .012),2.27),(.050,.015,.060),charcoal,'06 Roof cargo',.003)
        box('Chest | ratchet lever',(x,y+(-.022 if y<.1 else .022),2.279),(.028,.012,.037),zinc,'06 Roof cargo',.002)
for x in [-.45,.45]:box('Chest | corner reinforcement',(x,.055,2.18),(.105,.013,.15),charcoal,'06 Roof cargo',.003)

# New compact generator, preserving the measured yellow frame/engine arrangement.
box('Generator | base',(.32,1.14,2.064),(.47,.66,.040),charcoal,'06 Roof cargo',.007)
for x in [.10,.54]:
    tube('Generator | tubular frame '+str(x),[(x,.83,2.07),(x,.83,2.49),(x,1.45,2.49),(x,1.45,2.07)],.015,yellow,'06 Roof cargo',10)
box('Generator | yellow tank',(.32,1.14,2.447),(.39,.44,.10),yellow,'06 Roof cargo',.025)
cylinder('Generator | fuel cap',(.32,1.12,2.496),(.32,1.12,2.512),.029,charcoal,'06 Roof cargo',16)
box('Generator | engine',(.23,1.14,2.24),(.22,.34,.28),steel,'06 Roof cargo',.022)
box('Generator | alternator',(.44,1.16,2.24),(.18,.35,.25),charcoal,'06 Roof cargo',.025)
for z in seq(2.13,2.33,8):box('Generator | cooling fin '+str(z),(.17,1.14,z),(.27,.33,.010),steel,'06 Roof cargo',.002)
cylinder('Generator | recoil case',(.23,.955,2.24),(.23,.925,2.24),.098,charcoal,'06 Roof cargo',24)
cylinder('Generator | recoil face',(.23,.923,2.24),(.23,.915,2.24),.075,steel,'06 Roof cargo',24)
for a in seq(0,math.tau,12)[:-1]:
    x=.23+.054*math.cos(a);z=2.24+.054*math.sin(a)
    cylinder('Generator | recoil vent',(x,.914,z),(x,.910,z),.007,charcoal,'06 Roof cargo',6)
box('Generator | outlets',(.49,.966,2.26),(.12,.015,.14),yellow,'06 Roof cargo',.006)
for z in [2.225,2.29]:cylinder('Generator | socket',(.49,.956,z),(.49,.950,z),.018,rubber,'06 Roof cargo',12)

# LPG cylinder is a lathed profile, not a tessellated source prop.
def lathe(name, center, profile, mat,cat,S=24):
    vs=[];fs=[]
    for r,z in profile:
        for i in range(S):vs.append((center[0]+r*math.cos(i*math.tau/S),center[1]+r*math.sin(i*math.tau/S),z))
    for k in range(len(profile)-1):
        for i in range(S):fs.append((k*S+i,k*S+(i+1)%S,(k+1)*S+(i+1)%S,(k+1)*S+i))
    fs.extend([tuple(reversed(range(S))),tuple((len(profile)-1)*S+i for i in range(S))])
    o=mesh_obj(name,vs,fs,mat,cat)
    for p in o.data.polygons:p.use_smooth=True
    return o
lathe('LPG | shaped bottle',(-.34,.89),[(.074,2.055),(.10,2.075),(.132,2.13),(.137,2.30),(.123,2.37),(.075,2.405),(.023,2.413)],red,'06 Roof cargo',28)
lathe('LPG | foot ring',(-.34,.89),[(.105,2.045),(.109,2.075),(.10,2.085)],charcoal,'06 Roof cargo',24)
cylinder('LPG | brass valve',(-.34,.89,2.412),(-.34,.89,2.451),.016,zinc,'06 Roof cargo',12)
tube('LPG | protective collar',[(-.44,.89,2.40),(-.44,.89,2.49),(-.24,.89,2.49),(-.24,.89,2.40)],.009,red,'06 Roof cargo',8)
for z in [2.15,2.32]:tube('LPG | retaining band '+str(z),[(-.34+.139*math.cos(a),.89+.139*math.sin(a),z) for a in seq(0,math.tau,28)[:-1]],.006,brown,'06 Roof cargo',6,True)

box('Jerrycan | pressed body',(-.40,1.31,2.278),(.17,.34,.43),olive,'06 Roof cargo',.025)
box('Jerrycan | upper shoulder',(-.40,1.31,2.485),(.16,.29,.075),olive,'06 Roof cargo',.026)
for x in [-.45,-.40,-.35]:tube('Jerrycan | handle '+str(x),[(x,1.25,2.49),(x,1.25,2.55),(x,1.40,2.55),(x,1.40,2.49)],.009,olive,'06 Roof cargo',8)
cylinder('Jerrycan | filler',(-.40,1.16,2.49),(-.40,1.16,2.515),.025,charcoal,'06 Roof cargo',16)
for x in [-.489,-.311]:
    tube('Jerrycan | pressed diagonal A '+str(x),[(x,1.19,2.15),(x,1.43,2.40)],.006,olive,'06 Roof cargo',6)
    tube('Jerrycan | pressed diagonal B '+str(x),[(x,1.19,2.40),(x,1.43,2.15)],.006,olive,'06 Roof cargo',6)
for z in [2.11,2.32]:box('Jerrycan | retaining belt '+str(z),(-.40,1.132,z),(.18,.012,.025),brown,'06 Roof cargo',.002)

# Body-side electrical/medical details rebuilt with new primitive geometry.
for q,z,size in [(.225,1.045,(.10,.15,.15)),(.70,.97,(.13,.20,.36))]:
    p=side_pos(1,q,z)
    box('Electrical | seated backing',p+Vector((.008,0,0)),(.016,size[1]+.035,size[2]+.025),charcoal,'08 Fittings',.006)
    box('Electrical | enclosure',p+Vector((size[0]/2+.013,0,0)),size,olive,'08 Fittings',.008)
    box('Electrical | cover',p+Vector((size[0]+.015,0,0)),(.013,size[1]-.014,size[2]-.014),charcoal,'08 Fittings',.004)
    for dy in [-size[1]/3,size[1]/3]:
        tube('Electrical | conduit',[(p.x+size[0]*.5,q+dy,z-size[2]/2),(p.x+size[0]*.5,q+dy,.53)],.009,charcoal,'08 Fittings',8)
p=side_pos(1,1.31,1.02)
box('Medical | fitted mount',p+Vector((.012,0,0)),(.024,.44,.29),charcoal,'08 Fittings',.009)
box('Medical | original new box',p+Vector((.065,0,0)),(.10,.47,.31),olive,'08 Fittings',.014)
for size in [(.004,.15,.045),(.004,.045,.15)]:box('Medical | ivory cross',p+Vector((.117,0,0)),size,white,'08 Fittings',.001)
for dy in [-.16,.16]:box('Medical | clasp',p+Vector((.122,dy,.12)),(.016,.035,.07),zinc,'08 Fittings',.002)
p=side_pos(-1,.85,1.075)
cylinder('Filler | seated water cap flange',p,p+Vector((-.009,0,0)),.045,steel,'08 Fittings',24)
cylinder('Filler | petrol cap',p+Vector((-.009,0,0)),p+Vector((-.017,0,0)),.034,paint,'08 Fittings',24)

print('BUILD_STAGE survival equipment complete',flush=True)
# Articulated awning: all motion is authored in this scene, independently of old rigs.
awning_objects=[]
box('Awning | roof flashing',(-.748,.10,1.815),(.056,2.70,.026),charcoal,'07 Awning',.005)
cylinder('Awning | cassette',(-.81,-1.25,1.975),(-.81,1.45,1.975),.063,steel,'07 Awning',24)
for y in [-1.26,1.46]:cylinder('Awning | end cap',(-.81,y-.009,1.975),(-.81,y+.009,1.975),.067,charcoal,'07 Awning',20)
for y in [-1.15,.10,1.35]:
    tube('Awning | fitted fixed bracket '+str(y),[(-.66,y,1.85),(-.77,y,1.95),(-.81,y,1.975)],.012,charcoal,'07 Awning',8)
rail=cylinder('Awning | moving outer rail',(-.89,-1.25,2.02),(-.89,1.45,2.02),.024,steel,'07 Awning',20,motion='Awning')
rail0=rail.location.copy()
arms=[]
for q,direction in [(-.90,1),(1.10,-1)]:
    for i in range(2):
        o=box('Awning | '+str(q)+' folding arm '+str(i),(0,0,0),(.025,.025,1),charcoal,'07 Awning',.003,'Awning')
        o.rotation_mode='QUATERNION';arms.append((q,direction,i,o))
canopy_verts=[];canopy_faces=[];canopy_uv=[];NX=20;NY=16
for i in range(NX+1):
    for j in range(NY+1):
        a=i/NX;b=j/NY
        canopy_verts.append((-.81-.08*a,-1.25+2.7*b,2.015+.005*a))
        canopy_uv.append((a,b))
for i in range(NX):
    for j in range(NY):
        a=i*(NY+1)+j;canopy_faces.append((a,a+NY+1,a+NY+2,a+1))
canopy=mesh_obj('Awning | continuous woven canopy',canopy_verts,canopy_faces,cloth,'07 Awning','Canopy','Awning',canopy_uv)
canopy.shape_key_add(name='Stowed')
key=canopy.shape_key_add(name='Extended')
for i,v in enumerate(key.data):
    a=i//(NY+1)/NX;b=i%(NY+1)/NY
    v.co=(-.81-1.73*a,-1.25+2.7*b,2.015-.105*a-.035*math.sin(math.pi*a)*(1-.12*math.cos(4*math.pi*b)))
m=canopy.modifiers.new('Cloth thickness','SOLIDIFY');m.thickness=.0015
hem=box('Awning | moving outer hem',(-.89,.10,1.985),(.003,2.70,.07),cloth,'07 Awning',0,'Awning')
hem0=hem.location.copy()
for frame in range(1,122,2):
    ext=(frame-1)/60 if frame<=61 else (121-frame)/60
    scene['Awning extension']=ext;scene.keyframe_insert(data_path='["Awning extension"]',frame=frame)
    dx=-1.65*ext;dz=-.11*ext
    rail.location=rail0+Vector((dx,0,dz));rail.keyframe_insert('location',frame=frame)
    hem.location=hem0+Vector((dx,0,dz));hem.keyframe_insert('location',frame=frame)
    key.value=ext;key.keyframe_insert('value',frame=frame)
    for q,dr,i,o in arms:
        A=Vector((-.81,q,1.97));B=Vector((-.89+dx,q,1.97+dz))
        mid=(A+B)/2;mid.y+=dr*math.sqrt(max(.0001,.86**2-((B-A).length/2)**2))
        a,b=(A,mid) if i==0 else (mid,B)
        o.location=(a+b)/2;o.rotation_quaternion=Vector((0,0,1)).rotation_difference((b-a).normalized());o.scale.z=(b-a).length
        o.keyframe_insert('location',frame=frame);o.keyframe_insert('rotation_quaternion',frame=frame);o.keyframe_insert('scale',frame=frame)

# Rear work light/antenna retain their decorative role.
box('Worklight | rear bracket',(0,1.66,2.155),(.055,.10,.05),charcoal,'06 Roof cargo',.005)
box('Worklight | housing',(0,1.735,2.19),(.22,.07,.105),charcoal,'06 Roof cargo',.012)
box('Worklight | unlit face',(0,1.774,2.19),(.19,.006,.077),lamp,'06 Roof cargo',.004)
for x in [-.067,-.022,.022,.067]:
    for z in [2.17,2.21]:box('Worklight | optic',(x,1.779,z),(.028,.004,.022),white,'06 Roof cargo',.003)
cylinder('Antenna | mount',(0,1.63,2.15),(0,1.63,2.26),.017,charcoal,'06 Roof cargo',12)
cylinder('Antenna | whip',(0,1.63,2.26),(0,1.63,2.77),.0035,charcoal,'06 Roof cargo',8)

# Door sources are independent assemblies, with native identities kept as metadata.
bpy.context.view_layer.update()
for group,pivot,axis,angle in [('DoorFrontLeft',(.865,-1.75,1.1),'Z',-65),('DoorFrontRight',(-.865,-1.75,1.1),'Z',65),('DoorRear',(0,1.96,1.74),'X',80),('DoorMiddleRight',(-.85,-.12,1.0),'SLIDE',0)]:
    empty=bpy.data.objects.new('Motion | '+group,None);collections['01 Body panels'].objects.link(empty);empty.location=pivot
    empty['native_part']=group
    bpy.context.view_layer.update()
    for o in list(scene.objects):
        if o==empty or o.get('motion_group')!=group:continue
        o.parent=empty;o.matrix_parent_inverse=empty.matrix_world.inverted()
    for frame,amount in [(1,0),(31,1),(61,0),(121,0)]:
        if axis=='SLIDE':empty.location=Vector(pivot)+Vector((-.095,.94,0))*amount;empty.keyframe_insert('location',frame=frame)
        else:
            empty.rotation_euler['XYZ'.index(axis)]=math.radians(angle)*amount;empty.keyframe_insert('rotation_euler',frame=frame)

scene.frame_set(1);bpy.context.view_layer.update()
# Studio is intentionally separate from all vehicle cost/health measurements.
floor=box('Studio floor',(0,0,-.064),(200,200,.1),material('Studio | neutral warm grey',(.145,.157,.162),.92),'Studio',0)
world=bpy.data.worlds.new('Soft overcast studio');world.use_nodes=True
next(n for n in world.node_tree.nodes if n.type=='BACKGROUND').inputs['Color'].default_value=(.64,.70,.76,1)
next(n for n in world.node_tree.nodes if n.type=='BACKGROUND').inputs['Strength'].default_value=.38
scene.world=world
def area(name,loc,power,size,color):
    data=bpy.data.lights.new(name,'AREA');data.energy=power;data.shape='DISK';data.size=size;data.color=color
    obj=bpy.data.objects.new(name,data);collections['Studio'].objects.link(obj);obj.location=loc
    obj.rotation_euler=(Vector((0,0,1))-obj.location).to_track_quat('-Z','Y').to_euler()
    return obj
area('Studio | broad warm key',(-3.8,-4.5,6.5),650,5,(1,.91,.79))
area('Studio | cool fill',(4,-1.5,3.9),400,4,(.78,.87,1))
area('Studio | roof rim',(1,4.0,5.7),800,3,(1,.95,.86))
camdata=bpy.data.cameras.new('Review camera');cam=bpy.data.objects.new('Review camera',camdata);collections['Studio'].objects.link(cam)
scene.camera=cam;camdata.type='ORTHO';camdata.ortho_scale=6.8
cam.location=(-5,-7,3.7);cam.rotation_euler=(Vector((0,0,1.2))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=32;scene.cycles.use_denoising=True
scene.render.resolution_x=1600;scene.render.resolution_y=1100;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=0
scene.render.film_transparent=False

# Actual evaluated cost excludes camera/lights/studio and hidden sources (none exist).
stats=[];depsgraph=bpy.context.evaluated_depsgraph_get()
for obj in scene.objects:
    if obj.type not in {'MESH','FONT'} or obj in collections['Studio'].objects.values():continue
    eo=obj.evaluated_get(depsgraph);me=eo.to_mesh();me.calc_loop_triangles()
    stats.append(dict(name=obj.name,triangles=len(me.loop_triangles),vertices=len(me.vertices),category=obj.get('role','Text')))
    eo.to_mesh_clear()
report=dict(scope='New Blender review only; no native export or game acceptance',new_geometry=True,
            original_geometry_reused=False,triangle_count=sum(x['triangles'] for x in stats),objects=stats,
            body_panels=[x.name for x in body_panels],panes=[o.name for o in collections['03 Glazing'].objects],
            fastener_contacts=contacts,paint_linear_rgb=list(paint.diffuse_color[:3]),
            frames=dict(stowed=1,doors_open=31,awning_extended=61),
            rig='Editable object motion and canopy shape keys; native skeletal export remains future work')
(OUT/'build-report.json').write_text(json.dumps(report,indent=2))
(EVIDENCE/'build-summary.json').write_text(json.dumps({k:v for k,v in report.items() if k not in {'objects','fastener_contacts'}},indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'T2_Rebuilt_Review.blend'))
print('NEW_T2_REVIEW_SAVED',report['triangle_count'],'triangles',len(stats),'mesh objects',len(contacts),'fastener contacts',flush=True)
