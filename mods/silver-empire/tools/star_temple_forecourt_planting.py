"""Seat editable low-poly planting on the received F06 deck and render a review."""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / 'tools'))
from star_temple_palace_common import audit, render

ROOT = PROJECT / 'models/star-temple/redesign-v01'
OUT = ROOT / 'forecourt-planting-v01'
DEST = OUT / 'star-temple-forecourt-planting-v01.blend'
if Path(bpy.data.filepath).resolve() == DEST.resolve():
    scene = bpy.context.scene
    scene.world = scene.world or bpy.data.worlds.new('F06 Preview World')
    render([o for o in scene.objects if o.type == 'MESH'], OUT, 'preview', views=('top', 'upper'), scale=1.32)
    print('HEADLESS ' + json.dumps({'saved': str(DEST), 'rendered': True}))
    raise SystemExit(0)
assert not DEST.exists()
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.world = bpy.data.worlds.new('F06 Preview World')
bpy.ops.import_scene.gltf(filepath=str(ROOT / 'tripo-received/star-temple-forecourt-tripo-raw-v01.glb'))
deck, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
deck.name = 'F06 Forecourt – received geometry'
mesh = deck.data
bpy.context.view_layer.update()
mesh.calc_loop_triangles()
tree = BVHTree.FromPolygons([deck.matrix_world @ v.co for v in mesh.vertices],
                            [tuple(t.vertices) for t in mesh.loop_triangles], all_triangles=True)


def deck_height(x, y):
    location, normal, _, _ = tree.ray_cast(Vector((x, y, 1)), Vector((0, 0, -1)))
    return None if location is None or normal.z < 0.7 else location.z


def mat(name, color):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Roughness'].default_value = 0.78
    return material


ivory = mat('F06 Ivory – preview', (0.65, 0.59, 0.49))
turf = mat('F06 Turf', (0.105, 0.17, 0.040))
dark = mat('F06 Cypress evergreen', (0.039, 0.082, 0.018))
light = mat('F06 Cypress sunlit', (0.063, 0.127, 0.027))
mesh.materials.clear()
mesh.materials.append(ivory)
plants = bpy.data.collections.new('F06 Planting – editable')
bpy.context.scene.collection.children.link(plants)


def rings(name, x, y, levels, n, palette, band_materials):
    verts = [(x + rx * math.cos(2 * math.pi * i / n), y + ry * math.sin(2 * math.pi * i / n), z)
             for rx, ry, z in levels for i in range(n)]
    faces = [tuple(reversed(range(n)))]
    for index in range(len(levels) - 1):
        a = index * n
        faces.extend((a+i, a+(i+1)%n, a+n+(i+1)%n, a+n+i) for i in range(n))
    faces.append(tuple(range(len(verts) - n, len(verts))))
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    for material in palette:
        data.materials.append(material)
    for poly in data.polygons:
        if poly.index == len(faces) - 1:
            poly.material_index = band_materials[-1]
        elif poly.index:
            poly.material_index = band_materials[(poly.index - 1) // n]
    result = bpy.data.objects.new(name, data)
    plants.objects.link(result)
    return result


def bed_support(x, y, rx, ry):
    result = [deck_height(x, y)]
    for i in range(20):
        a = i * math.tau / 20
        result.append(deck_height(x + rx*math.cos(a), y + ry*math.sin(a)))
    return result


options = []
for x in (0.174, 0.155, 0.14, 0.125):
    for y in (0.035, -0.025, 0.1):
        for rx in (0.091, 0.077, 0.062):
            for ry in (0.26, 0.23, 0.19):
                left, right = (bed_support(sign*x, y, rx, ry) for sign in (-1, 1))
                if None not in left+right and max(left+right) - min(left+right) < 0.034:
                    options.append((rx*ry, x, y, rx, ry, left, right))
assert options, 'No matching flat mounting patches on the received forecourt'
_, center_x, y, rx, ry, left, right = max(options)
support = []
for side, x, heights in [('Port', -center_x, left), ('Starboard', center_x, right)]:
    z = max(heights)
    assert max(heights) - min(heights) < 0.04, heights
    support.append({'side':side, 'support_min':min(heights), 'support_max':z})
    rings(side+' oval bed', x, y, [(rx,ry,min(heights)-0.008),(rx,ry,z+0.012),
          (rx-.009,ry-.012,z+0.018),(rx-.015,ry-.019,z+0.012)], 16, [ivory,turf], [0,0,0,1])
    for index, (offset, height) in enumerate([(-ry*.60,0.070),(0,0.101),(ry*.60,0.077)], 1):
        base = z + 0.01
        radius = height * 0.30
        rings(f'{side} cypress {index}', x, y+offset, [(radius*.55,radius*.55,base),
              (radius,radius,base+height*.25),(radius*.57,radius*.57,base+height*.70),
              (radius*.06,radius*.06,base+height)], 7, [dark,light], [0,1,1,1])

all_objects = [deck, *plants.objects]
added = sum(audit(o)['tris'] for o in plants.objects)
assert len(plants.objects) == 8 and added <= 560
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
(OUT / 'measurements.json').write_text(json.dumps({'added_tris': added, 'deck_tris': 1650,
    'support_samples': support, 'source_mesh_preserved': True}, indent=2), encoding='utf-8')
render(all_objects, OUT, 'preview', views=('top','upper'), scale=1.32)
print('HEADLESS ' + json.dumps({'added_tris': added, 'saved': str(DEST)}))
