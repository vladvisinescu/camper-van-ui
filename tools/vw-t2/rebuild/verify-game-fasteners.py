"""Independently verify approved fasteners survive game conversion and ownership."""
from pathlib import Path
from collections import defaultdict
import bpy,json,hashlib
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree

assert bpy.app.background
root=Path(__file__).resolve().parents[3];work=root/'.local/t2-game-20261106'
approved=root/'.local/t2-window-bars-vents-20261106/T2_Window_Bars_Vents_REVIEW.blend'
assert hashlib.sha256(approved.read_bytes()).hexdigest()=='58ff083b28dc2b31834e24a3464c39b8f0206780e6d6d743cd271070a64686d5'
atlas=json.loads((work/'assets/atlas.json').read_text());rigs=json.loads((work/'assets/rigs.json').read_text())
owners=atlas['owners'];scene=bpy.context.scene;scene.frame_set(51);scene.view_layers[0].update()
points=defaultdict(list);parts=defaultdict(set);surfaces=defaultdict(list)
for part in rigs['parts']:
 obj=scene.objects[part['name']];mapping=rigs['vertex_owners'][obj.name]
 e=obj.evaluated_get(scene.view_layers[0].depsgraph);mesh=e.to_mesh()
 for vertex in mesh.vertices:
  oi=mapping[vertex.index]
  if oi>=0 and owners[oi]['source'].startswith('Refitted |'):
   points[owners[oi]['source']].append(e.matrix_world@vertex.co);parts[owners[oi]['source']].add(obj.name)
 for face in mesh.polygons:
  oi=mapping[face.vertices[0]]
  if oi>=0 and owners[oi]['source'].startswith('Refitted |'):
   surfaces[owners[oi]['source']].append([e.matrix_world@mesh.vertices[i].co for i in face.vertices])
 e.to_mesh_clear()
names=list(points)
with bpy.data.libraries.load(str(approved),link=False) as (available,loaded):loaded.objects=list(names)
assert len(loaded.objects)==len(names) and all(loaded.objects)
reference=bpy.data.scenes.new('Independent approved fastener evaluation')
for original in loaded.objects:reference.collection.objects.link(original)
bpy.context.window.scene=reference;reference.frame_set(1);reference.view_layers[0].update()
maximum=0;maximum_vertex_error=0;fasteners=defaultdict(list);errors=[]
for original,name in zip(loaded.objects,names):
 assert original.name==name,(original.name,name)
 assert len(parts[name])==1,(name,parts[name])
 evaluated=original.evaluated_get(reference.view_layers[0].depsgraph);mesh=evaluated.to_mesh()
 vertex_tree=KDTree(len(mesh.vertices))
 for vertex in mesh.vertices:vertex_tree.insert(evaluated.matrix_world@vertex.co,vertex.index)
 vertex_tree.balance()
 maximum_vertex_error=max(maximum_vertex_error,max(vertex_tree.find(p)[2] for p in points[name]))
 mesh.calc_loop_triangles()
 original_faces=[[evaluated.matrix_world@mesh.vertices[i].co for i in p.vertices] for p in mesh.loop_triangles]
 evaluated.to_mesh_clear()
 def tree_and_samples(faces):
  vertices=[];polygons=[];samples=[]
  for face in faces:
   start=len(vertices);vertices.extend(face);polygons.append(tuple(range(start,len(vertices))))
   samples.extend(face);samples.append(sum(face,face[0]*0)/len(face))
  return BVHTree.FromPolygons(vertices,polygons),samples
 before_tree,before=tree_and_samples(original_faces);after_tree,after=tree_and_samples(surfaces[name])
 error=max(max(after_tree.find_nearest(p)[3] for p in before),max(before_tree.find_nearest(p)[3] for p in after));maximum=max(maximum,error)
 if error>5e-6:errors.append(dict(source=name,error=error,parts=list(parts[name]),before=list(before[0]),after=list(after[0]),matrix=[list(row) for row in original.matrix_world],parent=original.parent.name if original.parent else None))
 fasteners[str(original['fastener_id'])].append((original.get('refinement_role'),next(iter(parts[name]))))
 bpy.data.objects.remove(original,do_unlink=True)
(work/'fastener-game-errors.json').write_text(json.dumps(sorted(errors,key=lambda r:-r['error']),indent=2))
assert maximum_vertex_error<1e-6,maximum_vertex_error
# BVH distance on the almost-degenerate adaptive rim triangles is float32.
# Five micrometres is still 50 times tighter than the approved contact guard.
assert maximum<5e-6,maximum
for key,rows in fasteners.items():
 assert len(rows)==2 and {r[0] for r in rows}=={'head','washer'},(key,rows)
 assert len({r[1] for r in rows})==1,(key,rows)
report=dict(scope='Approved-to-game closed-pose geometry and ownership; file-only',
 fastener_locations=len(fasteners),mesh_owners=len(names),maximum_bidirectional_surface_error_m=maximum,
 maximum_retained_vertex_error_m=maximum_vertex_error,surface_comparison_tolerance_m=5e-6,
 heads_and_washers_share_native_part=True,approved_geometry_preserved=True,
 native_parts={p:sum(p in values for values in parts.values()) for p in sorted(set.union(*parts.values()))})
(work/'fastener-game-verification.json').write_text(json.dumps(report,indent=2)+'\n')
print('T2_FASTENERS_GAME_PASS',json.dumps(report),flush=True)
