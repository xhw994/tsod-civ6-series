"""Render independently simplified copies of the same head under fixed cameras."""

import json
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from inspect_amber import point_bounds
from polish_tripo_head import clean_cutout, tone_material


VIEWS = (('front', 'minus-y'), ('angle', 'three-quarter'), ('side', 'plus-x'))


def count_triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def clay_material():
    clay = bpy.data.materials.new('Clay comparison')
    clay.diffuse_color = (.30, .30, .30, 1)
    clay.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value = clay.diffuse_color
    return clay


def render_head(scene, directory, tag, clay):
    for material_override, mode in ((None, 'color'), (clay, 'clay')):
        scene.view_layers[0].material_override = material_override
        for view, camera in VIEWS:
            scene.camera = bpy.data.objects[camera]
            scene.render.filepath = str(directory / f'{tag}-{view}-{mode}.png')
            bpy.ops.render.render(write_still=True)
    scene.view_layers[0].material_override = None


def run(directory):
    directory.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    original, = (obj for obj in scene.objects if obj.type == 'MESH')
    count = count_triangles(original)
    report = {'original': count}
    scene.render.resolution_x = scene.render.resolution_y = 920
    clay = clay_material()
    render_head(scene, directory, 'original', clay)
    original.hide_render = original.hide_viewport = True
    welded = original.data.copy()
    bm = bmesh.new()
    bm.from_mesh(welded)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.000001)
    bm.to_mesh(welded)
    bm.free()
    for target in (64000, 32000, 16000, 8000, 4000):
        tag = f'{target // 1000}k'
        head = original.copy()
        head.data = welded.copy()
        head.name = f'Amber · {tag}'
        scene.collection.objects.link(head)
        head.hide_render = head.hide_viewport = False
        bpy.context.view_layer.objects.active = head
        reduce = head.modifiers.new('Triangle reduction', 'DECIMATE')
        reduce.ratio = target / count_triangles(head)
        bpy.ops.object.modifier_apply(modifier=reduce.name)
        report[tag] = count_triangles(head)
        render_head(scene, directory, tag, clay)
        head.hide_render = head.hide_viewport = True
    bpy.data.meshes.remove(welded)
    scene.camera = bpy.data.objects['three-quarter']
    chosen = bpy.data.objects['Amber · 32k']
    chosen.hide_render = chosen.hide_viewport = False
    bpy.context.view_layer.objects.active = chosen
    scene.render.filepath = '//32k-angle-color.png'
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(directory / 'amber-head-density.blend'))
    (directory / 'counts.json').write_text(json.dumps(report, indent=2), encoding='utf-8')


def add_smart(directory, source):
    scene = bpy.context.scene
    previous = [obj for obj in scene.objects if obj.type == 'MESH' and not obj.hide_render]
    for obj in previous:
        obj.hide_render = obj.hide_viewport = True
    known = set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(source))
    head, = (obj for obj in scene.objects if obj.type == 'MESH' and obj not in known)
    head.name = 'Amber · Smart Mesh'
    original_bounds = json.loads((directory.parent / 'review/tripo-inventory.json').read_text(encoding='utf-8'))
    ref_min, ref_max = (Vector(original_bounds[key]) for key in ('minimum', 'maximum'))
    low, high = point_bounds([head])
    scale = (ref_max.z - ref_min.z) / (high.z - low.z)
    offset = (ref_min + ref_max - (low + high) * scale) / 2
    transform = head.matrix_world.copy()
    for axis in range(3):
        for column in range(3):
            transform[axis][column] *= scale
    transform.translation = transform.translation * scale + offset
    head.matrix_world = transform
    bpy.context.view_layer.update()
    imported_count = count_triangles(head)
    clean_cutout(head)
    for material in head.data.materials:
        shader = material.node_tree.nodes.get('Principled BSDF')
        if shader and shader.inputs['Base Color'].is_linked:
            tone_material(material)
    render_head(scene, directory, 'smart', clay_material())
    head.hide_render = head.hide_viewport = True
    for obj in previous:
        obj.hide_render = obj.hide_viewport = False
    scene.camera = bpy.data.objects['three-quarter']
    scene.render.filepath = '//32k-angle-color.png'
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(directory / 'amber-head-density.blend'))
    path = directory / 'counts.json'
    report = json.loads(path.read_text(encoding='utf-8'))
    report.update(smart=count_triangles(head), smart_export=imported_count)
    path.write_text(json.dumps(report, indent=2), encoding='utf-8')


if __name__ == '__main__':
    output, *source = (Path(arg).resolve() for arg in sys.argv[sys.argv.index('--') + 1:])
    if source:
        add_smart(output, source[0])
    else:
        run(output)
