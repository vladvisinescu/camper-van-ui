"""Prepare the reviewed material/bar/roof derivative using retained authoring tools.
Background only. Original sources are read-only; outputs must be fresh.
No game launch, install, enablement or Deck deployment.
"""
from pathlib import Path
import hashlib,sys
import bpy
assert bpy.app.background
stage,dest,expected,*extra=sys.argv[sys.argv.index('--')+1:]
assert not extra or (stage=='bake' and len(extra)==2 and extra[0]=='--uv-repack'),extra
authoring=Path(__file__).resolve().parent/'authoring'
root=Path(__file__).resolve().parents[2]
inventory=root/'.local/vw-t2-source/game-source-inspection.json'
if stage=='prepare':
    assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()==expected
    # Expose the purchased shader groups in the disposable authoring copy so
    # established coordinate freezing and channel baking see their real nodes.
    area=next(a for a in bpy.context.screen.areas if a.type=='VIEW_3D')
    area.type='NODE_EDITOR';area.ui_type='ShaderNodeTree'
    for mat in list(bpy.data.materials):
        if not mat.use_nodes or not mat.name.startswith('T2 | Style Mat'):continue
        owner=next((o for o in bpy.context.scene.objects if o.type=='MESH' and mat in o.data.materials[:]),None)
        if owner is None:continue  # Replaced finishes may remain as unused datablocks.
        bpy.context.view_layer.objects.active=owner
        owner.active_material_index=list(owner.data.materials).index(mat)
        space=area.spaces.active;space.shader_type='OBJECT';space.pin=True
        space.path.clear();space.path.start(mat.node_tree)
        region=next(r for r in area.regions if r.type=='WINDOW')
        for iteration in range(30):
            groups=[n for n in mat.node_tree.nodes if n.type=='GROUP']
            if not groups:break
            for n in mat.node_tree.nodes:n.select=False
            mat.node_tree.nodes.active=groups[0];groups[0].select=True
            with bpy.context.temp_override(area=area,region=region):
                result=bpy.ops.node.group_ungroup()
            print('UNGROUP',mat.name,iteration,result,space.edit_tree.name if space.edit_tree else None,len(mat.node_tree.nodes),flush=True)
        # Asset libraries may retain an unused default Principled node. The
        # channel baker must see the connected shader, never that white stub.
        output=next(n for n in mat.node_tree.nodes if n.type=='OUTPUT_MATERIAL' and n.is_active_output)
        reachable=set();pending=[output]
        while pending:
            node=pending.pop()
            if node in reachable:continue
            reachable.add(node)
            for socket in node.inputs:
                pending.extend(link.from_node for link in socket.links)
        for node in list(mat.node_tree.nodes):
            if node not in reachable:mat.node_tree.nodes.remove(node)
        assert sum(n.type=='BSDF_PRINCIPLED' for n in mat.node_tree.nodes)==1,mat.name
        assert not any(n.type=='GROUP' for n in mat.node_tree.nodes),mat.name
        assert any(n.type=='BSDF_PRINCIPLED' for n in mat.node_tree.nodes),mat.name
        print('FLATTENED_SHADER',mat.name,flush=True)
    area.type='VIEW_3D'
    script=authoring/'prepare-game-assets.py';code=script.read_text()
    pin="assert master_sha=='8fb14c8af29d02ad91f640d76c02752d6062f877b1ba7619447af6bcd331b539'"
    assert pin in code;code=code.replace(pin,f'assert master_sha=={expected!r}')
    needle="    if n.startswith('Side ') and o.get('side_only'):"
    code=code.replace(needle,"    if n == 'Rear | fitted plate 2.2' or (n.startswith('Wrap plating |') and c.y>1.8 and c.z>1.208 and abs(c.x)<.71):return 'RearHatch'\n"+needle)
    # The relocated canopy has a non-identity parent transform. Deformation
    # correspondence must use world coordinates, matching the joined bake mesh.
    assert 'deployed=[list(v.co) for v in me.vertices]' in code
    code=code.replace('deployed=[list(v.co) for v in me.vertices]','deployed=[list(obj.matrix_world@v.co) for v in me.vertices]')
    code=code.replace("['stowed']=[list(v.co) for v in rest.vertices]","['stowed']=[list(obj.matrix_world@v.co) for v in rest.vertices]")
elif stage in {'bake','rig','export','roof','corners','verify'}:
    script=authoring/{'bake':'bake-game-atlas.py','rig':'rig-game-assets.py','export':'export-game-assets.py','roof':'split-roof-accessories.py','corners':'make-native-corner-reference.py','verify':'check-game-source.py'}[stage]
    code=script.read_text()
    if stage in {'bake','rig'}:code=code.replace("out.parent/'game-source-inspection.json'",'Path('+repr(str(inventory))+')')
    if stage=='bake':
        code=code.replace("('steel','zinc','reflector')","('steel','zinc','reflector','aluminium')")
    if stage=='rig':
        needle="    if part=='Body':return 'T2_Body'"
        assert needle in code;code=code.replace(needle,"    if name.startswith(('Front | fitted plate','Rear | fitted plate')):return 'T2_Body'\n"+needle)
        # Balance fixed geometry across existing static parts; preserve UVs,
        # normals, source ownership and all moving-part assignments.
        code=code.replace("    if part=='Body':return 'T2_Body'","    if name in {'Front bumper guard | continuous welded frame','Rear engine guard | continuous welded frame','Rear lamp right | continuous welded cage','Rear lamp left | continuous welded cage'}:return 'T2_Body'\n    if part=='Body':return 'T2_Body'")
        code=code.replace("    assert len(splits)<65000,(name,len(splits))","    print('NATIVE_SPLITS',name,len(splits),flush=True)\n    assert len(splits)<65000,(name,len(splits))")
        # Whole awning assembly moved +100 mm X / -55 mm Z. Keep the same
        # cloth lattice coordinates, weights and targets in the shifted frame.
        assert code.count('-.94')>=3 and code.count('2.075')>=3
        code=code.replace('-.94','-.84').replace('2.075','2.020')
else:raise ValueError(stage)
sys.argv=[str(script),'--',str(inventory),dest] if stage=='prepare' else [str(script),'--',dest,*extra]
exec(compile(code,str(script),'exec'),dict(__name__='__main__',__file__=str(script)))
