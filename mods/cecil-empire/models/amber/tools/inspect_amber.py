"""Import the original Tripo mesh and render fixed cameras for shape review."""

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def point_at(obj, point):
    obj.rotation_euler = (Vector(point) - obj.location).to_track_quat('-Z', 'Y').to_euler()


def area(name, location, center, power, size, color):
    data = bpy.data.lights.new(name, 'AREA')
    data.energy, data.shape, data.size, data.color = power, 'DISK', size, color
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    point_at(obj, center)


def setup_preview(center, height, width=820, height_px=820):
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x, scene.render.resolution_y = width, height_px
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.exposure = .32
    if scene.world is None:
        scene.world = bpy.data.worlds.new('Amber Preview World')
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get('Background').inputs[0].default_value = (.32, .34, .37, 1)
    scene.world.node_tree.nodes.get('Background').inputs[1].default_value = .45
    for name, offset, power, size, color in (
        ('Key', (-1.5, -2., 1.6), 410, 2.2, (1., .89, .78)),
        ('Fill', (1.8, -1.0, .75), 260, 2.5, (.76, .87, 1.)),
        ('Rim', (-.8, 1.5, 1.5), 430, 1.7, (.80, .88, 1.)),
        ('Back Fill', (1.2, 1.25, .1), 185, 2.2, (1., .94, .85)),
    ):
        area(name, center + Vector(offset) * height, center, power * height**2, size * height, color)
    return scene


def camera(name, center, direction, height, scale=1.10):
    data = bpy.data.cameras.new(name)
    data.type, data.ortho_scale = 'ORTHO', height * scale
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = center + Vector(direction).normalized() * height * 3
    point_at(obj, center)
    return obj


def point_bounds(objects):
    corners = [obj.matrix_world @ Vector(co) for obj in objects for co in obj.bound_box]
    return tuple(Vector([fn(v[i] for v in corners) for i in range(3)]) for fn in (min, max))


def inspect(source, output, head_only=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']
    if not meshes:
        raise ValueError(f'No meshes in {source}')
    low, high = point_bounds(meshes)
    span = high - low
    center = (high + low) / 2
    resolution = 1000 if head_only else 580
    scene = setup_preview(center, span.z, width=resolution, height_px=resolution)
    if head_only:
        scene.view_settings.exposure = -.70
    report = {
        'source': source.name,
        'blender': bpy.app.version_string,
        'minimum': list(low),
        'maximum': list(high),
        'dimensions': list(span),
        'meshes': [],
    }
    for obj in meshes:
        mesh = obj.data
        mesh.calc_loop_triangles()
        report['meshes'].append({
            'name': obj.name,
            'vertices': len(mesh.vertices),
            'faces': len(mesh.polygons),
            'triangles': len(mesh.loop_triangles),
            'uv_maps': list(mesh.uv_layers.keys()),
            'materials': [material.name for material in mesh.materials],
        })
    report['textures'] = [{'name': img.name, 'size': list(img.size)} for img in bpy.data.images]
    output.mkdir(parents=True, exist_ok=True)
    (output / 'tripo-inventory.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    views = {}
    for name, angle in (('minus-y', 0), ('plus-x', 90), ('plus-y', 180), ('minus-x', 270), ('three-quarter', 35)):
        azimuth = math.radians(angle)
        elevation = (.08 if head_only else .42) if name == 'three-quarter' else 0
        direction = (math.sin(azimuth), -math.cos(azimuth), elevation)
        views[name] = camera(name, center, direction, max(span) if head_only else max(span.z, span.x))
    scene.camera = views['minus-y']
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output / 'amber-tripo-inspection.blend'))
    for name, view in views.items():
        scene.camera = view
        scene.render.filepath = str(output / f'raw-{name}.png')
        bpy.ops.render.render(write_still=True)
    if head_only:
        scene.view_layers[0].material_override = bpy.data.materials.new('Amber head — clay preview')
        for name in ('minus-y', 'plus-x', 'three-quarter'):
            scene.camera = views[name]
            scene.render.filepath = str(output / f'clay-{name}.png')
            bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    source, output, *options = sys.argv[sys.argv.index('--') + 1:]
    inspect(Path(source).resolve(), Path(output).resolve(), head_only='--head' in options)
