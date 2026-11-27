"""Write the custom rigid unit mesh in CivNexus6 format using the verified host skeleton."""
import json
import os
import re
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(r'C:\Users\xegna\Documents\Workspace\TSODSilverEmpire') / 'models/star-temple'
OUT = ROOT / 'inspection/acceptance-v013/civ6'
redesign = Path(bpy.data.filepath).stem.endswith('v017')
if redesign:
    OUT = ROOT / 'redesign-v01/assembly-v017/civ6'
version = 'v017' if redesign else 'v013'
HOST_CN6 = Path(os.environ['TEMP']) / 'TSOD-StarTemple-host-v013/host-gdr.cn6'
names = {kind: f'StarTemple_{kind.title()}' for kind in ('hull', 'garden', 'palace', 'engine')}
header = HOST_CN6.read_text(encoding='utf-8').split('meshes:', 1)[0].splitlines()
assert any(re.match(r'0 "Root" -1 ', line) for line in header)
assert len(header[2:]) == 160, len(header[2:])

parts = {kind: [] for kind in names}
source = bpy.data.collections['Star Temple LOD0'].objects if redesign else bpy.context.scene.objects
for obj in source:
    if obj.type != 'MESH':
        continue
    kind = next((key for key in ('garden', 'palace', 'engine') if obj.name.startswith(f'GEO-{key}')), 'hull')
    parts[kind].append(obj)
assert [len(parts[kind]) for kind in ('garden','palace','engine')] == [1,1,6]
points = [obj.matrix_world @ v.co for objs in parts.values() for obj in objs for v in obj.data.vertices]
ymin, ymax = min(v.y for v in points), max(v.y for v in points)
zmin = min(v.z for v in points)
scale = 420 / (ymax - ymin)
# Lowest point above the ground in host units. This is what makes the temple float: ArtDef FlyingHeight does nothing for a land unit.
HOVER = 165
center_y = (ymin + ymax) / 2


def orient(vec):
    # Host Z is up, +X forward (the negative-X normal on the back of the head).
    # The wide, open deck end is chosen as forward for this isolated candidate.
    return Vector((-vec.y, vec.x, vec.z))


def trace(socket, index=0):
    if not socket.is_linked:
        return {'value': socket.default_value}
    link = socket.links[0]
    node = link.from_node
    if node.type == 'TEX_IMAGE':
        image = node.image
        packed = image.packed_file
        assert packed and tuple(image.size) == (2048, 2048)
        content = bytes(packed.data)
        extension = 'png' if content.startswith(b'\x89PNG') else 'jpg'
        path = OUT / 'source-textures' / f'{kind}-{image.name}.{extension}'
        path.write_bytes(content)
        return {'image': path.name, 'channel': index}
    if node.type in {'SEPARATE_RGB', 'SEPARATE_COLOR'}:
        return trace(node.inputs[0], list(node.outputs).index(link.from_socket))
    if node.type == 'NORMAL_MAP':
        return trace(node.inputs['Color'])
    raise ValueError(f'Unhandled material connection: {socket.name} from {node.type}')


def swatch(mat):
    shader = next(node for node in mat.node_tree.nodes if node.type == 'BSDF_PRINCIPLED')
    assert all(not shader.inputs[key].is_linked for key in ('Base Color','Metallic','Roughness'))
    return {'rgb_linear': list(shader.inputs['Base Color'].default_value[:3]),
            'metallic': shader.inputs['Metallic'].default_value,
            'roughness': shader.inputs['Roughness'].default_value}


def fallback_tangent(normal):
    axis = Vector((0,0,1)) if abs(normal.z) < .9 else Vector((0,1,0))
    return normal.cross(axis).normalized()


OUT.mkdir(parents=True, exist_ok=True)
(OUT / 'source-textures').mkdir(exist_ok=True)
summary = {}
data = [f'// Star Temple {version}, rigid unit geometry', *header[1:], 'meshes:4']
for kind, objects in parts.items():
    name = names[kind]
    vertex_rows = []
    vertex_lookup = {}
    triangle_rows = []
    atlas = {}
    if redesign and kind == 'hull':
        mats = sorted({mat for obj in objects for mat in obj.data.materials}, key=lambda mat: mat.name)
        assert len(mats) <= 16
        atlas = {mat.name: {'slot': i, **swatch(mat)} for i, mat in enumerate(mats)}
        images = {}
    else:
        source_mat = objects[0].data.materials[0]
        principled = next(node for node in source_mat.node_tree.nodes if node.type == 'BSDF_PRINCIPLED')
        images = {channel: trace(principled.inputs[channel]) for channel in ('Base Color', 'Normal', 'Metallic', 'Roughness')}
    for obj in sorted(objects, key=lambda o: o.name):
        matrix = obj.matrix_world
        mesh = obj.data
        if not atlas:
            mesh.calc_tangents(uvmap=mesh.uv_layers.active.name)
        mesh.calc_loop_triangles()
        uvs = None if atlas else mesh.uv_layers.active.data
        normals = mesh.corner_normals
        direction = matrix.to_3x3()
        assert direction.determinant() > 0
        normal_matrix = direction.inverted().transposed()
        for tri in mesh.loop_triangles:
            ids = []
            for index, corner in enumerate(tri.loops):
                loop = mesh.loops[corner]
                p = matrix @ mesh.vertices[loop.vertex_index].co
                pos = orient(Vector((p.x, p.y - center_y, p.z - zmin))) * scale
                pos.z += HOVER
                normal = orient(normal_matrix @ normals[corner].vector).normalized()
                if atlas:
                    tangent = fallback_tangent(normal)
                    bitangent = normal.cross(tangent).normalized()
                    slot = atlas[mesh.materials[tri.material_index].name]['slot']
                    du, dv = ((-.09,-.07), (.09,-.07), (0,.09))[index]
                    uv = ((slot % 4 + .5 + du) / 4, (slot // 4 + .5 + dv) / 4)
                else:
                    tangent = orient(direction @ loop.tangent).normalized()
                    if tangent.length < 0.1 or abs(tangent.dot(normal)) > 1e-3:
                        tangent = fallback_tangent(normal)
                    bitangent = (normal.cross(tangent) * (loop.bitangent_sign or 1)).normalized()
                    src_uv = uvs[corner].uv
                    uv = (src_uv.x, 1 - src_uv.y)
                row = tuple(round(float(value), 8) for value in (*pos, *normal, *tangent, *bitangent, *uv))
                if row not in vertex_lookup:
                    vertex_lookup[row] = len(vertex_rows)
                    vertex_rows.append(' '.join(f'{v:.8f}' for v in row) + ' 0 0 0 0' + ' 0' * 8 + ' 255' + ' 0' * 7)
                ids.append(vertex_lookup[row])
            triangle_rows.append(' '.join(map(str, (*ids, 0))))
    data.extend([f'mesh:"{name}"', 'materials', f'"{name}"', 'vertices', *vertex_rows, 'triangles', *triangle_rows])
    summary[name] = {'triangles': len(triangle_rows), 'vertices': len(vertex_rows), 'material_maps': images}
    if atlas:
        summary[name]['atlas'] = atlas
triangles = sum(row['triangles'] for row in summary.values())
expected = json.loads((OUT.parent / 'assembly-audit.json').read_text())['levels'][0]['triangles'] if redesign else 12318
assert triangles == expected
(OUT / f'star-temple-{version}.cn6').write_text('\n'.join([*data, 'end', '']), encoding='ascii')
(OUT / 'cn6-source.json').write_text(json.dumps({'binding': 'Root', 'weight': 255, 'host_bones': len(header[2:]),
    'game_space': '(-Y, X, Z), Z-up, wide open deck end forward', 'normal_units_scale': scale,
    'length_model_units': 420, 'minimum_height_model_units': HOVER, 'meshes': summary}, indent=2), encoding='utf-8')
print('HEADLESS ' + json.dumps({'triangles': triangles, 'meshes': len(summary), 'bone': 'Root'}))
