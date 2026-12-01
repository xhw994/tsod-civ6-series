"""Write the rebuilt Amber as one skinned CN6 mesh on her own skeleton, plus gloss and metal maps.

Run from models/amber:

    blender --background body-v2/amber-body.blend --python tools/export_mesh.py -- \
        civ6/_local/Scout_Root.cn6 body-v2/game

Writes <out>/TSOD_CE_Amber.cn6 (Scout skeleton with the moved joints), and
<out>/gloss.png and <out>/metal.png laid out like the colour atlas.
"""

import math
from pathlib import Path
import shlex
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bind_scout import ASSET, TO_GAME, UNIT_SCALE, export_cn6, quantize, scout_skeleton, matrix

MAP_SIZE = 512
# (gloss, metalness) in 0..255. Vanilla units are mostly matte.
SKIN, CLOTH, HAIR, LEATHER_COAT = (34, 0), (70, 0), (88, 0), (138, 0)
GEAR, METAL, GLASS = (96, 0), (150, 170), (185, 0)


def new_skeleton(host, rig):
    """The host's skeleton rows with each moved joint's position and inverse bind rewritten."""
    lines = host.read_text(encoding='utf-8').split('meshes:', 1)[0].splitlines()
    rows = [shlex.split(line) for line in lines[2:] if line]
    worlds, moved = [], []
    for row in rows:
        name, parent, raw = row[1], int(row[2]), row[3:]
        world = matrix([float(v) for v in raw[7:23]]).inverted()
        bone = rig.data.bones[name]
        target = TO_GAME.to_3x3() @ (bone.head_local * UNIT_SCALE)
        if (target - world.translation).length > .01:
            moved.append(name)
            world = world.copy()
            world.translation = target
        worlds.append(world)
    out = [lines[1]]
    for index, row in enumerate(rows):
        number, name, parent, raw = row[0], row[1], int(row[2]), row[3:]
        local = worlds[parent].inverted() @ worlds[index] if parent >= 0 else worlds[index]
        changed = name in moved or (parent >= 0 and rows[parent][1] in moved)
        if changed:
            inverse = worlds[index].inverted().transposed()
            values = ['%.8f' % v for v in local.translation] + raw[3:7] + ['%.8f' % v for line in inverse for v in line]
        else:
            # Untouched rows are copied as they are; check the maths reproduces them.
            assert (local.translation - Vector(map(float, raw[:3]))).length < .002, name
            values = raw
        out.append(' '.join([number, f'"{name}"', str(parent), *values]))
    return out, moved


def join_parts():
    """One triangulated mesh of everything she wears, in the bind pose."""
    scene = bpy.context.scene
    sources = [bpy.data.objects['GEO-Amber-Body'], bpy.data.objects['GEO-Amber-Head']]
    sources += sorted((o for o in bpy.data.objects if o.name.startswith('CLO-')), key=lambda o: o.name)
    copies = []
    for source in sources:
        obj = source.copy()
        obj.data = source.data.copy()
        scene.collection.objects.link(obj)
        obj.parent = None
        obj.modifiers.clear()
        if obj.data.shape_keys:
            obj.shape_key_clear()
        obj.data.uv_layers.active.name = 'UVMap'
        for polygon in obj.data.polygons:
            polygon.use_smooth = True
        if source.name.startswith('CLO-'):
            obj.data.set_sharp_from_angle(angle=math.radians(42))  # boxes and belts keep their edges
        copies.append((source.name, obj))
    part = []
    for index, (_, obj) in enumerate(copies):
        attribute = obj.data.attributes.new('part', 'INT', 'FACE')
        attribute.data.foreach_set('value', [index] * len(obj.data.polygons))
    for obj in bpy.context.view_layer.objects:
        obj.select_set(False)
    for _, obj in copies:
        obj.hide_set(False)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = copies[0][1]
    names = [name for name, _ in copies]
    bpy.ops.object.join()
    joined = copies[0][1]
    joined.name, joined.data.name = ASSET, ASSET
    bm = bmesh.new()
    bm.from_mesh(joined.data)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
    bm.to_mesh(joined.data)
    bm.free()
    joined.data.update()
    return joined, names


def vertex_rows(obj):
    names = [group.name for group in obj.vertex_groups]
    rows = []
    for vertex in obj.data.vertices:
        weights = {names[g.group]: g.weight for g in vertex.groups if g.weight > 0}
        assert weights, ('unweighted vertex', vertex.index)
        rows.append(quantize(weights))
    return rows


def surface_values(name, centre, colour):
    if name == 'GEO-Amber-Body':
        light = colour.sum()
        return SKIN if light > 1.25 and colour[0] > colour[2] + .08 else CLOTH
    if name == 'GEO-Amber-Head':
        return SKIN if colour.sum() > .9 else HAIR
    part = name[len('CLO-Amber-'):]
    if part == 'CoatTails':
        return LEATHER_COAT
    if part.startswith(('GarterTip', 'DaggerGuard', 'DaggerPommel')):
        return METAL
    if part.startswith(('Vial', 'VialCap')):
        return GLASS
    if part.startswith(('Pouch', 'Belt', 'Dagger', 'Pauldron', 'Knee', 'Heel')):
        return GEAR
    return CLOTH


def surface_maps(obj, names, atlas_path):
    """Gloss and metalness painted into the atlas layout, one value per triangle."""
    atlas = bpy.data.images.load(str(atlas_path))
    atlas.scale(MAP_SIZE, MAP_SIZE)
    pixels = np.empty(MAP_SIZE * MAP_SIZE * 4, dtype=np.float32)
    atlas.pixels.foreach_get(pixels)
    pixels = pixels.reshape(MAP_SIZE, MAP_SIZE, 4)
    gloss = np.full((MAP_SIZE, MAP_SIZE), CLOTH[0], dtype=np.uint8)
    metal = np.zeros((MAP_SIZE, MAP_SIZE), dtype=np.uint8)
    mesh = obj.data
    layer = mesh.uv_layers['UVMap'].uv
    part = mesh.attributes['part'].data
    for polygon in mesh.polygons:
        a, b, c = (np.array(layer[i].vector) * MAP_SIZE for i in polygon.loop_indices)
        middle = (a + b + c) / 3
        colour = pixels[int(min(MAP_SIZE - 1, max(0, middle[1]))), int(min(MAP_SIZE - 1, max(0, middle[0]))), :3]
        shine, metalness = surface_values(names[part[polygon.index].value], polygon.center, colour)
        low = np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int).clip(0, MAP_SIZE - 1)
        high = np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int).clip(0, MAP_SIZE - 1)
        x, y = np.meshgrid(np.arange(low[0], high[0] + 1) + .5, np.arange(low[1], high[1] + 1) + .5)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9:
            continue
        u = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
        v = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
        inside = (u >= -.08) & (v >= -.08) & (u + v <= 1.08)
        gloss[low[1]:high[1] + 1, low[0]:high[0] + 1][inside] = shine
        metal[low[1]:high[1] + 1, low[0]:high[0] + 1][inside] = metalness
    return gloss, metal


def save_grey(values, path):
    image = bpy.data.images.new(path.stem, MAP_SIZE, MAP_SIZE, alpha=True)
    rgba = np.ones((MAP_SIZE, MAP_SIZE, 4), dtype=np.float32)
    rgba[..., :3] = (values.astype(np.float32) / 255)[..., None]
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = str(path)
    image.file_format = 'PNG'
    image.save()


def run(host, output):
    output.mkdir(parents=True, exist_ok=True)
    rig = bpy.data.objects['RIG-Amber-Scout']
    rig.hide_set(False)
    rig.data.pose_position = 'REST'
    header, moved = new_skeleton(host, rig)
    _, skeleton = scout_skeleton(host)
    obj, names = join_parts()
    weights = vertex_rows(obj)
    info = export_cn6(obj, header, skeleton, weights, output / f'{ASSET}.cn6')
    gloss, metal = surface_maps(obj, names, Path(bpy.data.filepath).parent / 'amber-atlas.png')
    save_grey(gloss, output / 'gloss.png')
    save_grey(metal, output / 'metal.png')
    print('moved joints', len(moved), moved)
    print('exported', info['vertices'], 'vertices', info['triangles'], 'triangles',
          len(info['deform_bones']), 'weighted bones')


if __name__ == '__main__':
    run(*(Path(arg).resolve() for arg in sys.argv[sys.argv.index('--') + 1:]))
