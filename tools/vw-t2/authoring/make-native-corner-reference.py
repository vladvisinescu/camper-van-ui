"""Sample exact source corners for independent native XYZ/normal/UV comparison."""
from pathlib import Path
import json,sys
import bpy

out=Path(sys.argv[sys.argv.index('--')+1]);assert not (out/'native-corners.tsv').exists()
exports=json.loads((out/'exports.json').read_text());rigs=json.loads((out/'rigs.json').read_text())
atlas=json.loads((out/'atlas.json').read_text());height=rigs['axle_origin_z_m'];lines=[]
for asset in exports['assets']:
    obj=bpy.data.objects[asset['source_part']];faces=list(obj.data.polygons)
    if asset.get('replaces_merged_roof'):
        allowed=set(asset['source_owners']);ids=rigs['vertex_owners'][obj.name]
        faces=[p for p in faces if atlas['owners'][ids[p.vertices[0]]]['source'] in allowed]
    loops=[li for p in faces for li in p.loop_indices];stride=max(1,len(loops)//64)
    for li in loops[::stride][:64]:
        p=obj.data.vertices[obj.data.loops[li].vertex_index].co;n=obj.data.corner_normals[li].vector
        uv=obj.data.uv_layers['GameUV'].data[li].uv
        z0=0 if obj.name.startswith('T2_Wheel') else height
        values=[-p.x*10,(p.z-z0)*10,-p.y*10,uv.x,uv.y,-n.x,n.z,-n.y]
        lines.append(Path(asset['path']).name+'\t'+'\t'.join(format(v,'.10g') for v in values))
(out/'native-corners.tsv').write_text('\n'.join(lines)+'\n')
print('NATIVE_CORNER_REFERENCE',len(lines),'corners',len(exports['assets']),'files')
