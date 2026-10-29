"""Append a small dark cabin/floor to the derived static body FBX.

Preserve all authored property bytes and arrays as prefixes; never re-export
the exterior, change source files, add animation bones or alter physics.
Coordinates are FBX decimetres (native import negates Z).
"""
import math
import struct
import zlib
from fbx_normals import _array


def add_interior(blob):
    assert blob.startswith(b'Kaydara FBX Binary  \x00\x1a\x00')
    version = struct.unpack_from('<I', blob, 23)[0]
    header, size = ('<QQQB', 25) if version >= 7500 else ('<IIIB', 13)

    def parse(pos):
        end, count, length, nlen = struct.unpack_from(header, blob, pos)
        if not end:
            return None, pos + size
        pos += size
        name = blob[pos:pos+nlen]; pos += nlen
        props = blob[pos:pos+length]; pos += length
        children = []
        while pos < end-size:
            child, pos = parse(pos)
            if child is not None:
                children.append(child)
        return dict(name=name, count=count, props=props, children=children, tail=blob[pos:end]), end

    tree, pos = [], 27
    while True:
        node, end = parse(pos)
        if node is None:
            break
        tree.append(node); pos = end
    footer = blob[pos:]

    def walk(nodes):
        for node in nodes:
            yield node
            yield from walk(node['children'])

    geometries = [n for n in walk(tree) if n['name'] == b'Geometry']
    assert len(geometries) == 1
    fields = {n['name']: n for n in geometries[0]['children']}
    normal_fields = {n['name']: n for n in fields[b'LayerElementNormal']['children']}
    uv_fields = {n['name']: n for n in fields[b'LayerElementUV']['children']}
    assert normal_fields[b'ReferenceInformationType']['props'].endswith(b'Direct')
    material_fields = {n['name']: n for n in fields[b'LayerElementMaterial']['children']}
    assert material_fields[b'MappingInformationType']['props'].endswith(b'AllSame')
    vertices = list(_array(fields[b'Vertices']['props']))
    indices = list(_array(fields[b'PolygonVertexIndex']['props']))
    normals = list(_array(normal_fields[b'Normals']['props']))
    uv = list(_array(uv_fields[b'UV']['props']))
    uv_indices = list(_array(uv_fields[b'UVIndex']['props']))
    assert len(normals) == len(indices)*3 and len(uv_indices) == len(indices)
    base, uv_index = len(vertices)//3, len(uv)//2
    # Inset from the authored exterior; the top tapers inside the roof and
    # windscreen. The bottom is the actual visible floor, 0.534m above ground.
    points = [(-7.4,2.,-18.8),(7.4,2.,-18.8),(7.4,2.,19.8),(-7.4,2.,19.8),
              (-6.5,12.8,-17.5),(6.5,12.8,-17.5),(6.5,12.8,18.5),(-6.5,12.8,18.5)]
    faces = [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    # Both sides render through windows/open doors; no double coplanar surface
    # is visible from a given side because the native renderer culls backfaces.
    triangles = []
    for a,b,c,d in faces:
        for tri in ((a,b,c),(a,c,d)):
            triangles.extend((tri, tuple(reversed(tri))))
    vertices.extend(c for p in points for c in p)
    # Stable black atlas padding, centred on the first texel in native UVs.
    u, v = .5/2048, 1-.5/2048
    uv.extend((u,v))
    corners = []
    for tri in triangles:
        a,b,c = [points[i] for i in tri]
        ab = [b[i]-a[i] for i in range(3)]; ac = [c[i]-a[i] for i in range(3)]
        n = [ab[1]*ac[2]-ab[2]*ac[1],ab[2]*ac[0]-ab[0]*ac[2],ab[0]*ac[1]-ab[1]*ac[0]]
        length = math.sqrt(sum(x*x for x in n)); n = [x/length for x in n]
        indices.extend((base+tri[0],base+tri[1],-(base+tri[2])-1))
        normals.extend(n*3); uv_indices.extend([uv_index]*3)
        corners.append([a[0],a[1],-a[2],u,1-v,n[0],n[1],-n[2]])

    def replace(node, values):
        kind = chr(node['props'][0])
        compressed = zlib.compress(struct.pack('<'+str(len(values))+kind, *values))
        node['props'] = kind.encode()+struct.pack('<III',len(values),1,len(compressed))+compressed

    for node, values in ((fields[b'Vertices'],vertices),(fields[b'PolygonVertexIndex'],indices),
                         (normal_fields[b'Normals'],normals),(uv_fields[b'UV'],uv),(uv_fields[b'UVIndex'],uv_indices)):
        replace(node, values)

    def encode(node, pos):
        offset = pos+size+len(node['name'])+len(node['props']); children = []
        for child in node['children']:
            encoded = encode(child,offset); children.append(encoded); offset += len(encoded)
        content = node['props']+b''.join(children)+node['tail']
        return struct.pack(header,pos+size+len(node['name'])+len(content),node['count'],len(node['props']),len(node['name']))+node['name']+content

    output, offset = [blob[:27]], 27
    for node in tree:
        encoded = encode(node,offset); output.append(encoded); offset += len(encoded)
    return b''.join(output)+footer, dict(added_triangles=len(triangles), added_vertices=len(points),
        native_corners=corners, native_floor_y_m=.2, source_floor_z_m=.5335569202899933,
        scope='Inset visual floor and blackout shell only; no collision, storage or interior map')
