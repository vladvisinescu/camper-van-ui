"""Read approved exterior details before a conservative original-model refinement."""
from pathlib import Path
import bpy, json
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'.local/t2-original-refinement-20261106'
OUT.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene;scene.frame_set(1);bpy.context.view_layer.update()
rows=[]
for o in scene.objects:
    if o.type!='MESH':continue
    o.data.calc_loop_triangles()
    pts=[o.matrix_world@Vector(v) for v in o.bound_box]
    lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
    row=dict(name=o.name,triangles=len(o.data.loop_triangles),lo=lo,hi=hi,
        materials=[m.name if m else None for m in o.data.materials],
        modifiers=[dict(name=m.name,type=m.type,thickness=getattr(m,'thickness',None),offset=getattr(m,'offset',None)) for m in o.modifiers],
        attrs=[dict(name=a.name,domain=a.domain,type=a.data_type) for a in o.data.attributes],
        parent=o.parent.name if o.parent else None)
    rows.append(row)
    if o.get('source_creator') or o.name.startswith(('Side ','Front | fitted','Rear | fitted','Front bumper','Rear engine')):
        print('OBJECT',json.dumps(row),flush=True)
materials=[]
for m in bpy.data.materials:
    if not m.use_nodes or not m.users:continue
    if any(k in m.name for k in ['PETROL','blue_metal_plate','taupe','beige']):
        row=dict(name=m.name,nodes=[])
        for n in m.node_tree.nodes:
            row['nodes'].append(dict(name=n.name,type=n.type,label=n.label,
                image=n.image.name if n.type=='TEX_IMAGE' and n.image else None,
                attribute=getattr(n,'attribute_name',None),
                inputs=[dict(name=i.name,value=str(i.default_value),linked=i.is_linked) for i in n.inputs if hasattr(i,'default_value')],
                links=[dict(output=l.from_socket.name,to=l.to_node.name,input=l.to_socket.name) for s in n.outputs for l in s.links]))
        materials.append(row)
(OUT/'source-inspection.json').write_text(json.dumps(dict(objects=rows,materials=materials),indent=2))
print('ORIGINAL_INSPECTION_READY',len(rows),flush=True)
