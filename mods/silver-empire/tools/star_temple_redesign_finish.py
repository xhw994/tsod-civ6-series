"""Fit the deck landscaping and export three portable Star Temple LODs."""
import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils.bvhtree import BVHTree

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / 'tools'))
from star_temple_palace_common import audit, bounds, render

ROOT = PROJECT / 'models/star-temple'
DEST = ROOT / 'blender/star-temple-assembly-wip-v017.blend'
OUT = ROOT / 'redesign-v01/assembly-v017'
ZERO_KEYS = ('boundary_edges', 'nonmanifold_edges', 'inconsistent_manifold_edges',
             'zero_area_faces', 'loose_edges', 'loose_vertices')
assert Path(bpy.data.filepath).stem.endswith('v016') and not DEST.exists()
OUT.mkdir(exist_ok=True)
scene = bpy.context.scene
source = [obj for obj in scene.objects if obj.type == 'MESH']
beds = [obj for obj in source if obj.name.endswith('oval bed')]
for obj in source:
    if obj.name.startswith(('Port ', 'Starboard ')):
        obj.location.z -= .008
bpy.context.view_layer.update()


def prism(name, loops, mats):
    n = len(loops[0])
    mesh = bpy.data.meshes.new(name)
    faces = [tuple(reversed(range(n)))]
    for layer in range(len(loops) - 1):
        start = n * layer
        faces.extend((start + i, start + (i+1)%n, start + n + (i+1)%n, start + n + i)
                     for i in range(n))
    faces.append(tuple(range(n * (len(loops)-1), n * len(loops))))
    mesh.from_pydata([v for loop in loops for v in loop], [], faces)
    for mat in mats:
        mesh.materials.append(mat)
    for face in list(mesh.polygons)[-n-1:]:
        face.material_index = len(mats) - 1
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    source.append(obj)
    return obj


armor = bpy.data.materials['Redesign ivory armor']
paving = bpy.data.materials['Redesign light ivory paving']
green = beds[0].data.materials[beds[0].data.polygons[-1].material_index]
garden_plinth = prism('GEO-aft garden support', [
    [(rx*math.cos(i*math.tau/24), .359+ry*math.sin(i*math.tau/24), z) for i in range(24)]
    for rx, ry, z in ((.095, .144, .130), (.108, .172, .169), (.105, .167, .179))
], [armor, paving])
for sign in (-1, 1):
    shape = [(sign*x,y) for x,y in ((.228,-.157),(.252,-.145),(.269,-.075),(.275,.008),
                                     (.264,.101),(.243,.144),(.222,.143),(.240,.052),(.241,-.039))]
    if sign < 0:
        shape.reverse()
    cx = sum(x for x,y in shape) / len(shape)
    prism(f'Deck planting verge {sign:+d}', [
        [(cx+(x-cx)*scale, y*scale, z) for x,y in shape]
        for scale,z in ((1,.151),(1,.160),(.81,.162),(.77,.163))
    ], [armor, green])
bpy.context.view_layer.update()


def tree(obj):
    mesh = obj.data
    mesh.calc_loop_triangles()
    return BVHTree.FromPolygons([obj.matrix_world @ v.co for v in mesh.vertices],
                                [tuple(t.vertices) for t in mesh.loop_triangles], all_triangles=True)


def contact(a, b):
    return len(tree(a).overlap(tree(b)))


contacts = {}
for a, b in [
    *((obj, bpy.data.objects['F06 Forecourt platform']) for obj in beds),
    (garden_plinth, bpy.data.objects['GEO-hull']),
    (garden_plinth, bpy.data.objects['GEO-garden']),
    *((obj, bpy.data.objects['GEO-hull']) for obj in source
      if obj.name.startswith(('Deck planting', 'GEO-engine-', 'GEO-palace'))),
]:
    count = contact(a, b)
    assert count, (a.name, b.name)
    contacts[f'{a.name} / {b.name}'] = count

levels = [source[:]]
collections = []
for level in range(3):
    collection = bpy.data.collections.new(f'Star Temple LOD{level}')
    scene.collection.children.link(collection)
    collections.append(collection)
for obj in source:
    for coll in list(obj.users_collection):
        coll.objects.unlink(obj)
    collections[0].objects.link(obj)

names = tuple(f'{kind}-lod{i}' for i in (1,2) for kind in ('palace','engine','garden'))
with bpy.data.libraries.load(str(ROOT / 'blender/star-temple-assembly-wip-v013.blend')) as (lib, append):
    assert all(name in lib.meshes for name in names), lib.meshes
    append.meshes = list(names)
old = dict(zip(names, append.meshes))


def simplified_hull(obj, level):
    src = obj.data
    count, rings = (36, list(range(17))) if level == 1 else (16, [0,2,4,6,7,8,9,10,13,16])
    samples = [i*88//count for i in range(count)]
    mesh = bpy.data.meshes.new(f'Redesign hull LOD{level}')
    faces = [tuple(reversed(range(count)))]
    for index in range(len(rings)-1):
        a = index*count
        faces.extend((a+i,a+(i+1)%count,a+count+(i+1)%count,a+count+i) for i in range(count))
    faces.append(tuple(range((len(rings)-1)*count,len(rings)*count)))
    mesh.from_pydata([src.vertices[ring*88+i].co for ring in rings for i in samples], [], faces)
    for mat in src.materials:
        mesh.materials.append(mat)
    mesh.polygons[-1].material_index = 4
    for index, ring in enumerate(rings[:-1]):
        for face in list(mesh.polygons)[1+index*count:1+(index+1)*count]:
            face.material_index = src.polygons[1+ring*88].material_index
            face.use_smooth = True
    return mesh


def kind(obj):
    return next((name for name in ('palace','engine','garden') if obj.name.startswith(f'GEO-{name}')), None)


for level in (1,2):
    objects = []
    for src in source:
        if level == 2 and src.name.startswith(('F06 Arcade','F06 Arrival','GEO-hull rib','GEO-bow crest')):
            continue
        obj = src.copy()
        obj.name = f'{src.name}-lod{level}'
        collections[level].objects.link(obj)
        part = kind(src)
        if part:
            obj.data = old[f'{part}-lod{level}']
        elif src.name == 'GEO-hull':
            obj.data = simplified_hull(src, level)
        elif (src.name.startswith(('F06 Arcade','GEO-hull rib')) or
              (level == 2 and 'cypress' in src.name)):
            obj.data = src.data.copy()
            bpy.context.view_layer.objects.active = obj
            mod = obj.modifiers.new('LOD collapse', 'DECIMATE')
            mod.ratio = .35
            mod.use_collapse_triangulate = True
            bpy.ops.object.modifier_apply(modifier=mod.name)
            stats = audit(obj)
            if any(stats[key] for key in ZERO_KEYS) or stats['signed_volume_local'] <= 0:
                obj.data = src.data
        objects.append(obj)
    levels.append(objects)


def show(level):
    for index, collection in enumerate(collections):
        collection.hide_viewport = collection.hide_render = index != level
    bpy.context.view_layer.update()
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in levels[level]:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = levels[level][0]


rows = []
for level, objects in enumerate(levels):
    show(level)
    per_mesh = {}
    for obj in objects:
        stats = audit(obj)
        assert not any(stats[key] for key in ZERO_KEYS), (obj.name, stats)
        assert stats['signed_volume_local'] > 0, (obj.name, stats)
        per_mesh[obj.name] = stats['tris']
    glb = OUT / f'star-temple-redesign-v017-lod{level}.glb'
    bpy.ops.export_scene.gltf(filepath=str(glb), export_format='GLB', use_selection=True)
    rows.append({'level':level,'triangles':sum(per_mesh.values()),'objects':len(objects),
                 'per_object':per_mesh,'glb':glb.name})
show(0)
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
(OUT/'assembly-audit.json').write_text(json.dumps({'levels':rows,'contacts':contacts},indent=2), encoding='utf-8')
summary = [row['triangles'] for row in rows]
print('HEADLESS '+json.dumps({'triangles':summary}), flush=True)
for level, objects in enumerate(levels):
    show(level)
    render(objects, OUT, f'lod{level}', views=('upper','top','side','bottom') if level == 0 else ('upper',))
