"""Run the established offline T2 art preparation on a reviewed derivative.
Uses upstream tools read-only; keeps the original accepted master immutable.
Usage in background Blender REVIEW.blend: --python THIS -- STAGE OUTPUT REVIEW_SHA256
"""
from pathlib import Path
import hashlib,sys
import bpy
stage,dest,expected=sys.argv[sys.argv.index('--')+1:]
upstream=Path(__file__).resolve().parent/'authoring'
inspection=Path(__file__).resolve().parents[2]/'.local/vw-t2-source/game-source-inspection.json'
if stage=='prepare':
    assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()==expected
    script=upstream/'prepare-game-assets.py';code=script.read_text()
    code=code.replace("assert master_sha=='8fb14c8af29d02ad91f640d76c02752d6062f877b1ba7619447af6bcd331b539'",f"assert master_sha=={expected!r}")
    # The central new upper trim and its fasteners belong to the upper hatch.
    needle="    if n.startswith('Side ') and o.get('side_only'):"
    replacement="    if n == 'Rear | fitted plate 2.2' or (n.startswith('Wrap plating |') and c.y>1.8 and c.z>1.208 and abs(c.x)<.71):return 'RearHatch'\n"+needle
    assert needle in code;code=code.replace(needle,replacement)
    sys.argv=[str(script),'--',str(inspection),dest]
elif stage in {'bake','rig','export','roof','corners'}:
    script=upstream/{'bake':'bake-game-atlas.py','rig':'rig-game-assets.py','export':'export-game-assets.py',
                     'roof':'split-roof-accessories.py','corners':'make-native-corner-reference.py'}[stage]
    code=script.read_text();sys.argv=[str(script),'--',dest]
    if stage in {'bake','rig'}:
        # The measured original body is unchanged. Inventory remains read-only.
        code=code.replace("out.parent/'game-source-inspection.json'","Path("+repr(str(inspection))+")")
    if stage=='rig':
        needle="    if part=='Body':return 'T2_Body'"
        assert needle in code
        code=code.replace(needle,"    if name.startswith(('Front | fitted plate','Rear | fitted plate')):return 'T2_Body'\n"+needle)
else:raise ValueError(stage)
exec(compile(code,str(script),'exec'),dict(__name__='__main__',__file__=str(script)))
