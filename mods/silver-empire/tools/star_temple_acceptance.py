"""Audit v012 and produce standalone assembly LODs via an async DSH job."""
import hashlib
import json
import math
import struct
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / 'tools'))
from star_temple_palace_common import audit, bounds, render

ROOT = PROJECT / 'models/star-temple'
SOURCE = ROOT / 'blender/star-temple-assembly-wip-v012.blend'
OUT = ROOT / 'inspection/acceptance-v013'
WORKING = ROOT / 'blender/star-temple-assembly-wip-v013.blend'
EXPORTS = [ROOT / f'exports/star-temple-assembly-v013-lod{i}.glb' for i in range(3)]
EXPECTED = {'hull': 3042, 'garden': 1936, 'palace': 4388, 'engine': 492}
BUDGET = ({'hull': 1700, 'garden': 1100, 'palace': 2850, 'engine': 225},
          {'hull': 640, 'garden': 330, 'palace': 670, 'engine': 60})
assert Path(bpy.data.filepath).resolve() == SOURCE.resolve()
assert all(not path.exists() for path in [WORKING, *EXPORTS])
OUT.mkdir(parents=True, exist_ok=True)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def part(obj):
    return obj.name.split('-')[1]


def envelope(objects):
    pairs = [bounds(o) for o in objects]
    return [[fn(p[i][axis] for p in pairs) for axis in range(3)]
            for i, fn in enumerate((min, max))]


def triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def discard_collapsed_islands(mesh):
    # Blender can collapse a detached 3D detail into two coincident faces.
    # After mesh.validate removes the duplicate, discard only the isolated open remnant.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    remnants = [f for f in bm.faces if all(e.is_boundary for e in f.edges)
                and all(len(v.link_faces) == 1 for v in f.verts)]
    if remnants:
        bmesh.ops.delete(bm, geom=remnants, context='FACES')
        bm.to_mesh(mesh)
    bm.free()
    return len(remnants)


source_objects = sorted((o for o in bpy.context.scene.objects if o.type == 'MESH'), key=lambda obj: obj.name)
source_hash = sha(SOURCE)
assert source_hash == 'a265647773975f56a661433d5bfe2997c108c23ad24b84fb88766e25addacfc5'
assert len(source_objects) == 9
original = {o.name: audit(o) for o in source_objects}
zero_keys = ('boundary_edges', 'nonmanifold_edges', 'inconsistent_manifold_edges',
             'zero_area_faces', 'loose_vertices', 'loose_edges')
trees = {}
for obj in source_objects:
    row = original[obj.name]
    assert row['tris'] == EXPECTED[part(obj)], row
    assert all(row[key] == 0 for key in zero_keys), row
    assert row['signed_volume_local'] > 0 and row['uv_layers']
    assert all(math.isfinite(c) for uv in obj.data.uv_layers for loop in uv.data for c in loop.uv)
    assert row['materials'] and all(m['image_nodes'] for m in row['materials'])
    assert all(n['packed'] and n['size'] == [2048, 2048] for m in row['materials'] for n in m['image_nodes'])
    trees[obj.name] = BVHTree.FromPolygons([obj.matrix_world @ v.co for v in obj.data.vertices],
                                          [list(t.vertices) for t in obj.data.loop_triangles], all_triangles=True)
engines = [o for o in source_objects if part(o) == 'engine']
assert len(engines) == 6 and len({o.data.as_pointer() for o in engines}) == 1
contacts = []
for index, first in enumerate(source_objects):
    for second in source_objects[index + 1:]:
        count = len(trees[first.name].overlap(trees[second.name]))
        if not count:
            continue
        assert 'GEO-hull' in (first.name, second.name), (first.name, second.name)
        contacts.append([first.name, second.name, count])
assert len(contacts) == 8, contacts

scene = bpy.context.scene
source_collection = bpy.data.collections.new('LOD0 - source assembly')
scene.collection.children.link(source_collection)
for obj in source_objects:
    for collection in list(obj.users_collection):
        collection.objects.unlink(obj)
    source_collection.objects.link(obj)

lod_objects = [source_objects]
lod_collections = [source_collection]
for level, budget in enumerate(BUDGET, 1):
    collection = bpy.data.collections.new(f'LOD{level} - reduced assembly')
    scene.collection.children.link(collection)
    lod_collections.append(collection)
    objects = []
    shared_meshes = {}
    for src in source_objects:
        kind = part(src)
        obj = src.copy()
        obj.name = f'{src.name}-lod{level}'
        collection.objects.link(obj)
        objects.append(obj)
        if kind in shared_meshes:
            obj.data = shared_meshes[kind]
            continue
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        nearest = KDTree(len(src.data.vertices))
        for vertex in src.data.vertices:
            nearest.insert(vertex.co, vertex.index)
        nearest.balance()
        protected = set()
        for adjustment in (0, -2, -4, -6, -8, -12, -20, -32, 20, 40, -64, -96, 80, -128):
            obj.data = src.data.copy()
            mod = obj.modifiers.new(f'LOD{level} reduction', 'DECIMATE')
            mod.decimate_type = 'COLLAPSE'
            mod.ratio = (budget[kind] + adjustment) / EXPECTED[kind]
            mod.use_collapse_triangulate = True
            if protected:
                group = obj.vertex_groups.new(name='LOD protected topology')
                group.add(sorted(set(range(len(src.data.vertices))) - protected), 1.0, 'REPLACE')
                mod.vertex_group = group.name
            bpy.ops.object.modifier_apply(modifier=mod.name)
            evaluated = obj.data
            seen_faces = set()
            for polygon in evaluated.polygons:
                key = tuple(sorted(polygon.vertices))
                if key in seen_faces:
                    for index in key:
                        protected.update(i for _, i, _ in nearest.find_n(evaluated.vertices[index].co, 12))
                seen_faces.add(key)
            evaluated.validate(verbose=(adjustment == 0), clean_customdata=False)
            removed = discard_collapsed_islands(evaluated)
            if removed:
                print(f'{obj.name}: removed {removed} collapsed one-face islands', flush=True)
            evaluated.update()
            stats = audit(obj)
            if all(stats[key] == 0 for key in zero_keys):
                break
            print(obj.name, budget[kind] + adjustment, {key: stats[key] for key in zero_keys}, flush=True)
            obj.data = src.data
            bpy.data.meshes.remove(evaluated)
        else:
            raise RuntimeError(f'No valid decimation near {budget[kind]} triangles for {obj.name}')
        group = obj.vertex_groups.get('LOD protected topology')
        if group:
            obj.vertex_groups.remove(group)
        obj.data.name = f'{kind}-lod{level}'
        shared_meshes[kind] = obj.data
    lod_objects.append(objects)


def show(level):
    for index, collection in enumerate(lod_collections):
        collection.hide_render = collection.hide_viewport = index != level
    bpy.context.view_layer.update()
    for obj in bpy.context.view_layer.objects:
        obj.select_set(False)
    for obj in lod_objects[level]:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = lod_objects[level][-1]


records = []
for level, (objects, path) in enumerate(zip(lod_objects, EXPORTS)):
    show(level)
    counts = {obj.name: triangles(obj) for obj in objects}
    total = sum(counts.values())
    # The garden retains closed thin islands, placing a higher floor on LOD2.
    assert 0 < total <= (12318, 7200, 2500)[level], counts
    reduced_audits = {obj.name: {key: value for key, value in audit(obj).items() if key in zero_keys}
                      for obj in objects}
    assert all(value == 0 for row in reduced_audits.values() for value in row.values()), reduced_audits
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True, export_yup=True)
    blob = path.read_bytes()
    length, chunk_type = struct.unpack_from('<II', blob, 12)
    assert chunk_type == 0x4E4F534A
    gltf = json.loads(blob[20:20 + length])
    assert len(gltf['meshes']) == 4 and sum('mesh' in node for node in gltf['nodes']) == 9
    assert gltf['images'] and all('bufferView' in image and 'uri' not in image for image in gltf['images'])
    rendered = 0
    for node in gltf['nodes']:
        if 'mesh' in node:
            rendered += sum(gltf['accessors'][prim['indices']]['count'] // 3
                            for prim in gltf['meshes'][node['mesh']]['primitives'])
    assert rendered == total, (path.name, rendered, total)
    records.append({'level': level, 'tris': total, 'per_object': counts, 'envelope': envelope(objects),
                    'mesh_objects': 9, 'unique_meshes': 4, 'materials': len(gltf['materials']),
                    'embedded_images': len(gltf['images']), 'topology': reduced_audits,
                    'glb': path.name, 'sha256': sha(path)})

show(0)
for obj in source_objects:
    obj.select_set(False)
assert sha(SOURCE) == source_hash
bpy.ops.wm.save_as_mainfile(filepath=str(WORKING))
report = {'status': 'passed', 'source': SOURCE.name, 'source_sha256': source_hash,
          'closed_components': 9, 'source_objects': original, 'intended_hull_contacts': contacts,
          'working_file': WORKING.name, 'levels': records}
(OUT / 'assembly-audit.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
lo, hi = records[0]['envelope']
target = [(a + b) / 2 for a, b in zip(lo, hi)]
scale = 1.33 * max(b - a for a, b in zip(lo, hi))
for level, objects in enumerate(lod_objects):
    show(level)
    render(objects, OUT, f'lod{level}', views=('upper', 'bottom'), scale=scale, target=target)
print('HEADLESS ' + json.dumps({'status': 'passed', 'triangles': [row['tris'] for row in records]}))
