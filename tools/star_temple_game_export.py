"""Export the Star Temple game model: three GLB levels and the LOD0 CN6 for CivNexus6.

Run: blender -b <p9b.blend> --python tools/star_temple_game_export.py
Outputs go to models/star-temple/game-p9b/ (lod/ and civ6/).
"""
import json
import re
import shutil
from pathlib import Path

import bpy
from mathutils import Vector

PROJECT = Path(__file__).resolve().parent.parent
MODELS = PROJECT / 'models/star-temple'
SOURCE = MODELS / 'redesign-v02/retopo10k-clean-p9b-tripo'
OUT = MODELS / 'game-p9b'
HOST_CN6 = MODELS / 'toolchain/host/host-gdr.cn6'

LENGTH = 420
# Lowest point above the ground in host units. This is what makes the temple float: ArtDef FlyingHeight does nothing for a land unit.
HOVER = 165
# Static in every GDR clip bound by the asset; only the custom death clip moves it.
BONE = 'GDR_Root'
LOD_RATIOS = (1.0, 0.45, 0.16)
# Game mesh -> (material instance, texture prefix of the P9B maps)
PARTS = {'StarTemple_Deck': ('StarTemple_Deck', 'StarTemple'),
         'StarTemple_Keel': ('StarTemple_Keel', 'LowerHull_Tripo')}
KEEL_MATERIAL = 'MAT_StarTemple_LowerHull_Tripo'

assert bpy.data.filepath.endswith('star-temple-retopo10k-clean-p9b-tripo.blend'), bpy.data.filepath
objects = sorted(bpy.data.collections['Star Temple LOD0'].objects, key=lambda o: o.name)
assert [o.name for o in objects] == ['GEO-garden', 'GEO-hull', 'GEO-palace']
for obj in objects:
    assert obj.matrix_world.is_identity, obj.name


def triangles(mesh):
    mesh.calc_loop_triangles()
    return len(mesh.loop_triangles)


def export_glb(level, ratio):
    bpy.ops.object.select_all(action='DESELECT')
    copies = []
    for obj in objects:
        copy = obj.copy()
        copy.data = obj.data.copy()
        copy.name = f'{obj.name}-lod{level}'
        bpy.context.scene.collection.objects.link(copy)
        if ratio < 1:
            mod = copy.modifiers.new('lod', 'DECIMATE')
            mod.ratio = ratio
            mod.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = copy
            bpy.ops.object.modifier_apply(modifier=mod.name)
        copy.select_set(True)
        copies.append(copy)
    path = OUT / 'lod' / f'star-temple-p9b-lod{level}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True, export_apply=True)
    counts = {c.name.split('-lod')[0]: triangles(c.data) for c in copies}
    for copy in copies:
        data = copy.data
        bpy.data.objects.remove(copy)
        bpy.data.meshes.remove(data)
    return {'file': path.name, 'triangles': sum(counts.values()), 'objects': counts, 'bytes': path.stat().st_size}


def reimport_triangles(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    new = [o for o in bpy.data.objects if o not in before]
    total = sum(triangles(o.data) for o in new if o.type == 'MESH')
    for o in new:
        bpy.data.objects.remove(o)
    return total


points = [v.co for o in objects for v in o.data.vertices]
ymin, ymax = min(v.y for v in points), max(v.y for v in points)
zmin = min(v.z for v in points)
scale = LENGTH / (ymax - ymin)
center_y = (ymin + ymax) / 2


def orient(vec):
    # Host Z is up and +X is forward; the pointed open-deck prow (Blender -Y) leads.
    return Vector((-vec.y, vec.x, vec.z))


def part_of(obj, material_index):
    name = obj.data.materials[material_index].name
    return 'StarTemple_Keel' if name == KEEL_MATERIAL else 'StarTemple_Deck'


header = HOST_CN6.read_text(encoding='utf-8').split('meshes:', 1)[0].splitlines()
bones = [line for line in header if re.match(r'\d+ "', line)]
assert len(bones) == 160, len(bones)
bone_index = next(int(line.split()[0]) for line in bones if line.split()[1] == f'"{BONE}"')

(OUT / 'lod').mkdir(parents=True, exist_ok=True)
(OUT / 'civ6/source-textures').mkdir(parents=True, exist_ok=True)

meshes = {name: {'rows': [], 'lookup': {}, 'tris': [], 'tangent_fallback': 0} for name in PARTS}
for obj in objects:
    mesh = obj.data
    mesh.calc_tangents(uvmap=mesh.uv_layers.active.name)
    mesh.calc_loop_triangles()
    uvs = mesh.uv_layers.active.data
    normals = mesh.corner_normals
    for tri in mesh.loop_triangles:
        part = meshes[part_of(obj, tri.material_index)]
        ids = []
        for corner in tri.loops:
            loop = mesh.loops[corner]
            p = mesh.vertices[loop.vertex_index].co
            pos = orient(Vector((p.x, p.y - center_y, p.z - zmin))) * scale
            pos.z += HOVER
            normal = orient(Vector(normals[corner].vector)).normalized()
            tangent = orient(Vector(loop.tangent))
            tangent -= normal * tangent.dot(normal)
            if tangent.length < 0.1:
                axis = Vector((0, 0, 1)) if abs(normal.z) < .9 else Vector((0, 1, 0))
                tangent = normal.cross(axis)
                part['tangent_fallback'] += 1
            tangent.normalize()
            bitangent = (normal.cross(tangent) * (loop.bitangent_sign or 1)).normalized()
            uv = (uvs[corner].uv.x, 1 - uvs[corner].uv.y)
            # UV2 and UV3 repeat UV1, as on the host GDR meshes (AO and emissive channels).
            row = tuple(round(float(v), 8) for v in (*pos, *normal, *tangent, *bitangent, *uv, *uv, *uv))
            if row not in part['lookup']:
                part['lookup'][row] = len(part['rows'])
                part['rows'].append(row)
            ids.append(part['lookup'][row])
        part['tris'].append(ids)

# Row: pos(3) normal(3) tangent(3) binormal(3) uv1(2) uv2(2) uv3(2), then bone indices(8) and weights(8)
tail = f' {bone_index}' + ' 0' * 7 + ' 255' + ' 0' * 7
data = ['// Star Temple P9B, rigid unit geometry', *header[1:], f'meshes:{len(meshes)}']
summary = {}
for name, part in meshes.items():
    material, prefix = PARTS[name]
    data.extend([f'mesh:"{name}"', 'materials', f'"{material}"', 'vertices',
                 *(' '.join(f'{v:.8f}' for v in row) + tail for row in part['rows']),
                 'triangles', *(' '.join(map(str, (*ids, 0))) for ids in part['tris'])])
    maps = {}
    for channel in ('BaseColor', 'Normal', 'Metallic', 'Roughness', 'Emission'):
        source = SOURCE / 'textures' / f'{prefix}_{channel}.png'
        shutil.copy2(source, OUT / 'civ6/source-textures' / source.name)
        maps[channel] = source.name
    summary[name] = {'material': material, 'triangles': len(part['tris']), 'vertices': len(part['rows']),
                     'tangent_fallback_corners': part['tangent_fallback'], 'maps': maps}
total = sum(row['triangles'] for row in summary.values())
expected = sum(triangles(o.data) for o in objects)
assert total == expected, (total, expected)
assert all(row['vertices'] < 65536 for row in summary.values()), summary
(OUT / 'civ6/star-temple-p9b.cn6').write_text('\n'.join([*data, 'end', '']), encoding='ascii')

levels = [export_glb(level, ratio) for level, ratio in enumerate(LOD_RATIOS)]
for level in levels:
    level['reimported_triangles'] = reimport_triangles(OUT / 'lod' / level['file'])
    assert level['reimported_triangles'] == level['triangles'], level

report = {'source_blend': str(Path(bpy.data.filepath).relative_to(PROJECT)).replace('\\', '/'),
          'bone': BONE, 'bone_index': bone_index, 'host_bones': len(bones),
          'game_space': '(-Y, X, Z), Z up, +X forward (pointed prow)', 'scale': scale,
          'length_host_units': LENGTH, 'hover_host_units': HOVER,
          'bbox_host': [[min(r[i] for p in meshes.values() for r in p['rows']),
                         max(r[i] for p in meshes.values() for r in p['rows'])] for i in range(3)],
          'meshes': summary, 'levels': levels}
(OUT / 'civ6/cn6-source.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
print('RESULT ' + json.dumps({'cn6_triangles': total, 'bbox_host': report['bbox_host'],
                              'meshes': {k: (v['triangles'], v['vertices'], v['tangent_fallback_corners']) for k, v in summary.items()},
                              'levels': [(l['triangles'], l['bytes']) for l in levels]}))
