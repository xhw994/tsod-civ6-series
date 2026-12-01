"""Fit the redesign parts to the v012 assembly and render their first joint review."""
import json
import statistics
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / 'tools'))
from star_temple_palace_common import audit, bounds, render

ROOT = PROJECT / 'models/star-temple'
DESIGN = ROOT / 'redesign-v01'
OUT = DESIGN / 'assembly-v014'
DEST = ROOT / 'blender/star-temple-assembly-wip-v014.blend'
assert not DEST.exists()
assert Path(bpy.data.filepath).name == 'star-temple-assembly-wip-v012.blend'
OUT.mkdir(exist_ok=True)
old_hull = bpy.data.objects['GEO-hull']
palace = bpy.data.objects['GEO-palace']
garden = bpy.data.objects['GEO-garden']
engines = sorted((obj for obj in bpy.context.scene.objects if obj.name.startswith('GEO-engine-')), key=lambda obj: obj.name)

before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(DESIGN / 'tripo-received/star-temple-redesign-hull-tripo-2k-v01.glb'), merge_vertices=True)
hull, = [obj for obj in set(bpy.data.objects) - before if obj.type == 'MESH']
bpy.context.view_layer.update()
hull_audit = audit(hull)
crest = max((hull.matrix_world @ vert.co for vert in hull.data.vertices if abs(vert.co.x) < .055), key=lambda v: v.z)
bow = 1 if crest.y > 0 else -1
assert abs(crest.y) > .25, list(crest)
hull.matrix_world = Matrix.Diagonal((float(-bow), float(-bow), 1.0, 1.0)) @ hull.matrix_world
bpy.context.view_layer.update()


def tree_for(obj):
    mesh = obj.data
    mesh.calc_loop_triangles()
    return BVHTree.FromPolygons([obj.matrix_world @ v.co for v in mesh.vertices],
                                [tuple(t.vertices) for t in mesh.loop_triangles], all_triangles=True)


tree = tree_for(hull)


def height(x, y, from_top=True):
    sign = 1 if from_top else -1
    p, n, i, _ = tree.ray_cast(Vector((x, y, sign)), Vector((0, 0, -sign)))
    return None if p is None else p.z


def deck_grid(x_values, y_values):
    zs = [height(x,y) for x in x_values for y in y_values]
    assert None not in zs, zs
    return {'min': min(zs), 'max': max(zs), 'median': statistics.median(zs)}


bpy.data.objects.remove(old_hull, do_unlink=True)
hull.name = 'GEO-hull'
mounts = {}
for obj, xs, ys in [(palace,(-.17,0,.17),(-.16,0,.16)),(garden,(-.07,0,.07),(.25,.32,.39,.45))]:
    lo, _ = bounds(obj)
    samples = deck_grid(xs, ys)
    offset = samples['median'] - lo[2] - (.014 if obj == garden else .003)
    obj.location.z += offset
    mounts[obj.name] = {**samples, 'z_offset': offset}

for engine in engines:
    samples = [height(engine.location.x + x, engine.location.y + y, False)
               for x,y in [(0,0),(.052,0),(-.052,0),(0,.052),(0,-.052)]]
    assert None not in samples, (engine.name, samples)
    engine.location.z = min(samples) + .009
    mounts[engine.name] = {'bottom_samples':samples, 'mount_z':engine.location.z}

with bpy.data.libraries.load(str(DESIGN / 'forecourt-planting-v01/star-temple-forecourt-planting-v01.blend'), link=False) as (source, loaded):
    loaded.objects = [name for name in source.objects if name.startswith(('F06 Forecourt', 'Port ', 'Starboard '))]
assert len(loaded.objects) == 9
fore_collection = bpy.data.collections.new('F06 Forecourt and planting')
bpy.context.scene.collection.children.link(fore_collection)
# Imported forecourt faces +Y. The capital-facing end therefore points +Y after turning the forecourt.
fit = Matrix.Translation((0,-.342,0)) @ Matrix.Diagonal((-.48,-.268,.31,1))
measured = deck_grid((-.12,0,.12),(-.410,-.355,-.294,-.246))
fit.translation.z = measured['median'] - .004
mounts['F06'] = {**measured, 'matrix': [list(row) for row in fit]}
for obj in loaded.objects:
    fore_collection.objects.link(obj)
    obj.matrix_world = fit @ obj.matrix_world

bpy.context.view_layer.update()
objects = [o for o in bpy.context.scene.objects if o.type == 'MESH']
rows = {}
for obj in objects:
    row = audit(obj)
    rows[obj.name] = {key:row[key] for key in ['tris','dimensions','bbox_min','bbox_max','boundary_edges','nonmanifold_edges','zero_area_faces']}

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
(OUT/'assembly-fit.json').write_text(json.dumps({'tris':sum(row['tris'] for row in rows.values()),
    'hull_input_crest':list(crest),'hull_input_boundary_edges':hull_audit['boundary_edges'],'mounts':mounts,
    'parts':rows}, indent=2),encoding='utf-8')
render(objects, OUT, 'assembly', views=('upper','side','top','bottom'))
print('HEADLESS ' + json.dumps({'saved':str(DEST),'tris':sum(row['tris'] for row in rows.values())}))
