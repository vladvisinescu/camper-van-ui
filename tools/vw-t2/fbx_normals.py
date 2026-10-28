"""Normalize single-mesh Blender FBX normals for PZ's bundled Assimp.

That importer silently drops ByVertice/IndexToDirect normals. Expand the exact
same vectors to ByPolygonVertex/Direct, preserving every other property byte and
all geometry/UV arrays. This runs on fresh exported files only, never masters.
"""
from pathlib import Path
import struct
import math
import zlib


def _array(props):
    kind = chr(props[0])
    assert kind in 'dfi', 'Unexpected FBX normal/index array type'
    count, encoding, length = struct.unpack_from('<III', props, 1)
    raw = props[13:13 + length]
    assert encoding in (0, 1)
    if encoding:
        raw = zlib.decompress(raw)
    return struct.unpack('<' + str(count) + kind, raw)


def _string(value):
    return b'S' + struct.pack('<I', len(value)) + value


def native_normal_bytes(blob, direct_normals=None):
    """Return native-compatible normals, optionally restoring exact corner vectors.

    direct_normals is used by derived rigid parts after Blender custom-normal
    storage; all other raw FBX properties remain byte-for-byte unchanged.
    """
    assert blob.startswith(b'Kaydara FBX Binary  \x00\x1a\x00')
    version = struct.unpack_from('<I', blob, 23)[0]
    header, size = ('<QQQB', 25) if version >= 7500 else ('<IIIB', 13)

    def parse(pos):
        end, count, length, nlen = struct.unpack_from(header, blob, pos)
        if not end:
            return None, pos + size
        assert pos < end <= len(blob)
        pos += size
        name = blob[pos:pos + nlen]
        pos += nlen
        props = blob[pos:pos + length]
        pos += length
        children = []
        while pos < end - size:
            child, pos = parse(pos)
            if child is not None:
                children.append(child)
        return dict(name=name, count=count, props=props, children=children,
                    tail=blob[pos:end]), end

    tree, pos = [], 27
    while True:
        node, end = parse(pos)
        if node is None:
            break
        tree.append(node)
        pos = end
    footer = blob[pos:]

    def walk(nodes):
        for node in nodes:
            yield node
            yield from walk(node['children'])

    geometries = [n for n in walk(tree) if n['name'] == b'Geometry']
    assert len(geometries) == 1, 'Cortado exports exactly one mesh per FBX'
    geometry = geometries[0]
    normals = [n for n in geometry['children'] if n['name'] == b'LayerElementNormal']
    assert len(normals) == 1, 'Expected one authored normal layer'
    layer = normals[0]
    fields = {n['name']: n for n in layer['children']}
    if (fields[b'MappingInformationType']['props'] == _string(b'ByPolygonVertex')
            and fields[b'ReferenceInformationType']['props'] == _string(b'Direct')):
        if direct_normals is None:
            return blob
    polygons = _array(next(n for n in geometry['children']
                          if n['name'] == b'PolygonVertexIndex')['props'])
    if direct_normals is not None:
        expanded = list(direct_normals)
        assert len(expanded) == len(polygons) * 3, 'One exact normal per FBX corner'
        assert all(math.isfinite(x) for x in expanded), 'Finite normal vectors required'
        assert all(abs(sum(x*x for x in expanded[i:i+3])-1) < .0001
                   for i in range(0,len(expanded),3)), 'Unit normal vectors required'
    else:
        mapping = fields[b'MappingInformationType']['props']
        assert mapping in (_string(b'ByVertice'), _string(b'ByPolygonVertex'))
        assert fields[b'ReferenceInformationType']['props'] == _string(b'IndexToDirect')
        vectors = _array(fields[b'Normals']['props'])
        indices = _array(fields[b'NormalsIndex']['props'])
        expanded = []
        for corner, raw in enumerate(polygons):
            vertex = raw if raw >= 0 else -raw - 1
            normal = indices[corner if mapping == _string(b'ByPolygonVertex') else vertex]
            expanded.extend(vectors[normal * 3:normal * 3 + 3])
        assert len(expanded) == len(polygons) * 3
    kind = chr(fields[b'Normals']['props'][0])
    packed = zlib.compress(struct.pack('<' + str(len(expanded)) + kind, *expanded))
    fields[b'Normals']['props'] = (kind.encode() +
        struct.pack('<III', len(expanded), 1, len(packed)) + packed)
    fields[b'MappingInformationType']['props'] = _string(b'ByPolygonVertex')
    fields[b'ReferenceInformationType']['props'] = _string(b'Direct')
    layer['children'] = [n for n in layer['children'] if n['name'] != b'NormalsIndex']

    def encode(node, pos):
        offset = pos + size + len(node['name']) + len(node['props'])
        parts = []
        for child in node['children']:
            encoded = encode(child, offset)
            parts.append(encoded)
            offset += len(encoded)
        content = node['props'] + b''.join(parts) + node['tail']
        end = pos + size + len(node['name']) + len(content)
        return (struct.pack(header, end, node['count'], len(node['props']),
                            len(node['name'])) + node['name'] + content)

    output, offset = [blob[:27]], 27
    for node in tree:
        encoded = encode(node, offset)
        output.append(encoded)
        offset += len(encoded)
    return b''.join(output) + footer


def normalize_native_normals(path, direct_normals=None):
    path = Path(path)
    path.write_bytes(native_normal_bytes(path.read_bytes(), direct_normals))
