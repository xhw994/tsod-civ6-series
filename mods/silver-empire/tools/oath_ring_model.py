"""Turn the v03 Oath Ring scene into Civ VI FBX files and render its previews. Headless Blender only.

blender -b <oath-ring-v03-final.blend> --python tools/oath_ring_model.py -- dump <work>
blender -b <oath-ring-v03-final.blend> --python tools/oath_ring_model.py -- export <work>
blender -b --factory-startup --python tools/oath_ring_model.py -- render <work> [<oath-ring-v03-final.blend>]

With the source scene `render` also draws it beside the atlas model; without it only the previews,
the strategic sprite and the icon are drawn.

The source scene is opened read-only: nothing is ever saved over it.
"""

import json
from math import cos, pi, radians, sin
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


MATERIAL = 'TSOD_OathRing'
SOURCES = ('TSOD_OathRingTile', 'TSOD_OathRingMovie')
# One FGX mesh holds at most 65535 vertices (16 bit indices), so the tile ring is cut by material.
# mesh name: (source object, source materials or None for all)
MESHES = {
    'TSOD_OathRingTile': ('TSOD_OathRingTile', ('TSOD_OathRing_ArchMat', 'TSOD_OathRing_ArchwayMat',
                                              'TSOD_OathRing_ChairMat', 'TSOD_OathRing_BannersMat')),
    'TSOD_OathRingColumns': ('TSOD_OathRingTile', ('TSOD_OathRing_ColumnMat', 'TSOD_OathRing_IvyMat')),
    'TSOD_OathRingMovie': ('TSOD_OathRingMovie', None),
}
# Hex apothem of the exported ring, in game units. The official district tile outline
# (DIS_SimpleHexOB) has apothem 220.8, so 210.6 leaves the stone edge inside the tile.
FOOTPRINT = 210.6
# The game culls back faces and the source renders do not. Triangles that can be seen from behind
# from any of these directions (azimuth, elevation) get a reversed copy, pushed back by this much.
VIEWS = [(a, e) for a in range(0, 360, 45) for e in (30, 50, 70)]
BACK_OFFSET = .004


def triangulated(source):
    """Triangulate a copy of a source object, keeping its split normals and corner UVs."""
    obj = bpy.data.objects.new(source+'_triangles', bpy.data.objects[source].data.copy())
    bpy.context.scene.collection.objects.link(obj)
    obj.matrix_world = bpy.data.objects[source].matrix_world.copy()
    modifier = obj.modifiers.new('Triangulate', 'TRIANGULATE')
    if hasattr(modifier, 'keep_custom_normals'):
        modifier.keep_custom_normals = True
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    assert all(len(p.vertices) == 3 for p in obj.data.polygons)
    return obj


def read(collection, attribute, width, dtype=np.float32):
    data = np.empty(len(collection)*width, dtype)
    collection.foreach_get(attribute, data)
    return data.reshape(-1, width) if width > 1 else data


def corners(mesh):
    """Per triangle corner positions, normals and UVs."""
    vertex = read(mesh.loops, 'vertex_index', 1, np.int32)
    position = read(mesh.vertices, 'co', 3)[vertex]
    normal = read(mesh.corner_normals, 'vector', 3)
    uv = read(mesh.uv_layers.active.data, 'uv', 2)
    return position.reshape(-1, 3, 3), normal.reshape(-1, 3, 3), uv.reshape(-1, 3, 2)


def material_spec(material):
    nodes = material.node_tree.nodes
    shader = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')

    def texture(socket):
        links = shader.inputs[socket].links
        return links[0].from_node if links else None

    spec = {}
    for key, socket in (('BaseColor', 'Base Color'), ('Roughness', 'Roughness'), ('Metallic', 'Metallic'),
                        ('Emission', 'Emission Color')):
        node = texture(socket)
        spec[key] = node.image.name if node else None
    bump = texture('Normal')
    spec['Normal'] = bump.inputs['Color'].links[0].from_node.image.name
    spec['normal_strength'] = round(bump.inputs['Strength'].default_value, 4)
    spec['emission_strength'] = round(shader.inputs['Emission Strength'].default_value, 4) if spec['Emission'] else 0
    return spec


def dump(work):
    data, specs = {}, {}
    for source in SOURCES:
        mesh = triangulated(source).data
        position, normal, uv = corners(mesh)
        data[source+'_pos'], data[source+'_n'], data[source+'_uv'] = position, normal, uv
        data[source+'_mat'] = read(mesh.polygons, 'material_index', 1, np.int32)
        data[source+'_matnames'] = np.array([m.name for m in mesh.materials])
        for material in mesh.materials:
            specs[material.name] = material_spec(material)
    work.mkdir(parents=True, exist_ok=True)
    np.savez_compressed(work/'mesh.npz', **data)
    (work/'materials.json').write_text(json.dumps(specs, indent=2)+'\n', encoding='utf-8')
    print('dumped', {s: len(data[s+'_mat']) for s in SOURCES}, flush=True)


def atlas_material(textures):
    material = bpy.data.materials.new(MATERIAL)
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
    for row, kind in enumerate('BNG'):
        node = nodes.new('ShaderNodeTexImage')
        node.location = (-600, 320-row*300)
        node.image = bpy.data.images.load(str(textures/f'{MATERIAL}_{kind}.png'))
        if kind != 'B':
            node.image.colorspace_settings.name = 'Non-Color'
        node.image.pack()
        if kind == 'B':
            links.new(node.outputs['Color'], shader.inputs['Base Color'])
        elif kind == 'N':
            bump = nodes.new('ShaderNodeNormalMap')
            links.new(node.outputs['Color'], bump.inputs['Color'])
            links.new(bump.outputs['Normal'], shader.inputs['Normal'])
        else:
            invert = nodes.new('ShaderNodeMath')
            invert.operation = 'SUBTRACT'
            invert.inputs[0].default_value = 1
            links.new(node.outputs['Color'], invert.inputs[1])
            links.new(invert.outputs[0], shader.inputs['Roughness'])
    return material


def footprint(points):
    return max(float(np.abs(points[:, 0]*cos(i*pi/3)+points[:, 1]*sin(i*pi/3)).max()) for i in range(3))


def seen_from_behind(positions):
    """Which triangles show their back to one of VIEWS with no front face in between."""
    flat = positions.reshape(-1, 3)
    tree = BVHTree.FromPolygons([Vector(p) for p in flat], [(i, i+1, i+2) for i in range(0, len(flat), 3)],
                                all_triangles=True)
    normal = np.cross(positions[:, 1]-positions[:, 0], positions[:, 2]-positions[:, 0])
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-12)
    directions = [look(a, e) for a, e in VIEWS]
    facing = normal @ np.array(directions).T

    def open_to(index, point, k):
        direction = directions[k]
        origin = point+direction*1e-3
        for _ in range(40):
            hit, _, other, _ = tree.ray_cast(origin, direction)
            if hit is None:
                return True
            if other != index and facing[other, k] > 0:
                return False
            origin = hit+direction*1e-3
        return False

    result = np.zeros(len(positions), bool)
    for index, triangle in enumerate(positions):
        centre = triangle.mean(0)
        points = [Vector(centre)]+[Vector(centre*.4+triangle[k]*.6) for k in range(3)]
        result[index] = any(open_to(index, point, k) for k in np.flatnonzero(facing[index] < -.02) for point in points)
    return result


def part(name, position, normal, uv, material, collection):
    """A mesh with exactly these triangle corners: positions, split normals and atlas UVs."""
    mesh = bpy.data.meshes.new(name+'_part')
    count = len(position)
    # Shared positions are shared vertices, so normals and tangents stay smooth across faces.
    points, index = np.unique(position.reshape(-1, 3), axis=0, return_inverse=True)
    faces = index.reshape(count, 3)
    flat = (faces[:, 0] == faces[:, 1]) | (faces[:, 1] == faces[:, 2]) | (faces[:, 0] == faces[:, 2])
    extra = position[flat].reshape(-1, 3)
    faces[flat] = np.arange(len(points), len(points)+len(extra)).reshape(-1, 3)
    mesh.from_pydata(np.concatenate([points, extra]).tolist(), [], faces.tolist())
    mesh.uv_layers.new(name='UVMap').data.foreach_set('uv', np.ascontiguousarray(uv, np.float32).ravel())
    mesh.materials.append(material)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    mesh.normals_split_custom_set(normal.reshape(-1, 3).tolist())
    mesh.update()
    assert len(mesh.polygons) == count
    kept = read(mesh.corner_normals, 'vector', 3)
    wanted = normal.reshape(-1, 3)/np.linalg.norm(normal.reshape(-1, 3), axis=1, keepdims=True)
    worst = float(np.degrees(np.arccos(np.clip((kept*wanted).sum(1), -1, 1))).max())
    assert worst < 1, (name, 'split normals drifted', worst)
    obj = bpy.data.objects.new(name+'_part', mesh)
    collection.objects.link(obj)
    return obj


def export_fbx(obj, path):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    mesh = obj.data
    assert not mesh.validate() and len(mesh.uv_layers) == len(mesh.materials) == 1
    mesh.calc_tangents()
    position, normal, uv = corners(mesh)
    tangent = read(mesh.loops, 'tangent', 3).reshape(-1, 3, 3)
    sign = read(mesh.loops, 'bitangent_sign', 1)
    bitangent = np.cross(normal.reshape(-1, 3), tangent.reshape(-1, 3))*sign[:, None]
    data = {'pos': position.copy(), 'n': normal.copy(), 'uv': uv.copy(), 't': tangent.copy(),
            'b': bitangent.reshape(-1, 3, 3)}
    bpy.ops.export_scene.fbx(filepath=str(path), use_selection=True, object_types={'MESH'},
                             axis_forward='Y', axis_up='Z', global_scale=1, apply_unit_scale=True,
                             apply_scale_options='FBX_SCALE_UNITS', mesh_smooth_type='FACE', use_tspace=True,
                             bake_anim=False, path_mode='AUTO', embed_textures=False)
    points = position.reshape(-1, 3)
    check = {'triangles': len(mesh.polygons),
             'bounds_min': points.min(0).round(4).tolist(), 'bounds_max': points.max(0).round(4).tolist(),
             'hex_apothem': round(footprint(points), 4)}
    before = set(bpy.context.scene.objects)
    name = obj.name
    obj.name = name+'_authoring'
    bpy.ops.import_scene.fbx(filepath=str(path))
    reloaded, = set(bpy.context.scene.objects)-before
    back = np.array([reloaded.matrix_world @ v.co for v in reloaded.data.vertices])
    assert np.allclose(back.min(0), check['bounds_min'], atol=1e-3) and np.allclose(back.max(0), check['bounds_max'], atol=1e-3)
    assert len(reloaded.data.polygons) == check['triangles'] and len(reloaded.data.uv_layers) == 1
    check['fbx_round_trip'] = 'PASS'
    bpy.data.objects.remove(reloaded, do_unlink=True)
    obj.name = name
    return data, check


def export(work):
    uv = np.load(work/'atlas_uv.npz')
    material = atlas_material(work/'textures')
    material.name = MATERIAL
    scene = bpy.context.scene
    collection = bpy.data.collections.new('Oath Ring | Civ VI')
    scene.collection.children.link(collection)
    sources = {}
    for source in SOURCES:
        obj = triangulated(source)
        mesh = obj.data
        position, normal, _ = corners(mesh)
        sources[source] = {'pos': position.astype(float), 'n': normal.astype(float), 'uv': uv[source],
                           'mat': read(mesh.polygons, 'material_index', 1, np.int32),
                           'names': [m.name for m in mesh.materials]}
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.meshes.remove(mesh)
    apothem = footprint(sources['TSOD_OathRingTile']['pos'].reshape(-1, 3))
    scale = FOOTPRINT/apothem
    behind = seen_from_behind(np.concatenate([sources[s]['pos'] for s in SOURCES]))
    behind = dict(zip(SOURCES, np.split(behind, [len(sources[SOURCES[0]]['pos'])])))
    fbx = work/'fbx'
    fbx.mkdir(exist_ok=True)
    report = {'blender': bpy.app.version_string, 'axis_forward': 'Y', 'axis_up': 'Z', 'source_front': '-Y',
              'source_hex_apothem': round(apothem, 4), 'scale_applied': round(scale, 6), 'meshes': {}}
    # The FBX node, mesh and material names are what the importer writes: free them from the sources first.
    for source in SOURCES:
        bpy.data.meshes.remove(bpy.data.objects[source].data)
    stored, kept = {}, []
    for name, (source, materials) in MESHES.items():
        data = sources[source]
        chosen = (np.ones(len(data['mat']), bool) if materials is None
                  else np.isin(data['mat'], [data['names'].index(m) for m in materials]))
        position, normal, coords = data['pos'][chosen], data['n'][chosen], data['uv'][chosen]
        back = behind[source][chosen]
        face = np.cross(position[:, 1]-position[:, 0], position[:, 2]-position[:, 0])
        face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-12)
        turn = [0, 2, 1]
        position = np.concatenate([position, position[back][:, turn]-face[back][:, None]*BACK_OFFSET])
        normal = np.concatenate([normal, -normal[back][:, turn]])
        coords = np.concatenate([coords, coords[back][:, turn]])
        obj = part(name, position*scale, normal, coords, material, collection)
        obj.name = obj.data.name = name
        assert obj.name == obj.data.name == name
        result, check = export_fbx(obj, fbx/f'{name}.fbx')
        check.update(source_triangles=int(chosen.sum()), reversed_copies=int(back.sum()))
        assert check['triangles'] == check['source_triangles']+check['reversed_copies']
        report['meshes'][name] = check
        for key, value in result.items():
            stored[f'{name}_{key}'] = value
        kept.append(obj)
    for source in SOURCES:
        mine = [report['meshes'][m] for m, (s, _) in MESHES.items() if s == source]
        assert sum(m['source_triangles'] for m in mine) == len(sources[source]['mat'])
        assert abs(min(m['bounds_min'][2] for m in mine)) < .15, source
    np.savez_compressed(work/'corners.npz', **stored)
    (work/'mesh-check.json').write_text(json.dumps(report, indent=2)+'\n', encoding='utf-8')
    for obj in list(bpy.data.objects):
        if obj not in kept:
            bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(work/'oath-ring-v03-atlas.blend'), compress=True)
    print(json.dumps(report), flush=True)


def look(direction_azimuth, elevation):
    a, e = radians(direction_azimuth), radians(elevation)
    return Vector((cos(a)*cos(e), sin(a)*cos(e), sin(e)))


def gpu(scene):
    """Render on an OptiX or CUDA card when there is one; CPU otherwise."""
    preferences = bpy.context.preferences.addons['cycles'].preferences
    for kind in ('OPTIX', 'CUDA'):
        try:
            preferences.compute_device_type = kind
        except TypeError:
            continue
        preferences.refresh_devices()
        cards = [d for d in preferences.devices if d.type == kind]
        if cards:
            for device in preferences.devices:
                device.use = device.type == kind
            scene.cycles.device = 'GPU'
            return


def studio(scene, key_from, strength=1.0):
    """Sun key, sky fill and a soft world: independent of the model scale."""
    scene.render.engine = 'CYCLES'
    gpu(scene)
    scene.cycles.samples = 64
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    world = bpy.data.worlds.new('Preview sky')
    world.use_nodes = True
    background = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
    background.inputs[0].default_value = (.55, .64, .78, 1)
    background.inputs[1].default_value = .55*strength
    scene.world = world
    for name, direction, energy, color in (('Key', key_from, 2.6, (1.0, .93, .80)),
                                           ('Fill', Vector((-key_from.x, key_from.y, .6)), .7, (.78, .86, 1.0))):
        light = bpy.data.lights.new(name, 'SUN')
        light.energy = energy*strength
        light.color = color
        light.angle = radians(8)
        lamp = bpy.data.objects.new(name, light)
        lamp.rotation_euler = direction.normalized().to_track_quat('Z', 'Y').to_euler()
        scene.collection.objects.link(lamp)


def shoot(scene, objects, path, azimuth, elevation, size, margin=1.04, focus=None, transparent=True):
    toward = look(azimuth, elevation)
    camera_data = bpy.data.cameras.new('Preview')
    camera_data.type = 'ORTHO'
    camera = bpy.data.objects.new('Preview', camera_data)
    scene.collection.objects.link(camera)
    rotation = toward.to_track_quat('Z', 'Y')
    camera.rotation_euler = rotation.to_euler()
    right = rotation @ Vector((1, 0, 0))
    up = rotation @ Vector((0, 1, 0))
    points = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in objects])
    u, v, w = points @ np.array(right), points @ np.array(up), points @ np.array(toward)
    centre_u, centre_v = (u.min()+u.max())/2, (v.min()+v.max())/2
    width, height = u.max()-u.min(), v.max()-v.min()
    reach = max(float(np.abs(points).max()), 1)
    camera.location = right*centre_u+up*centre_v+toward*(float(w.max())+reach)
    camera_data.clip_end = reach*20
    aspect = size[0]/size[1]
    camera_data.ortho_scale = max(width, height*aspect)*margin if aspect >= 1 else max(width/aspect, height)*margin
    if focus:
        spot, span = focus
        spot = np.array(spot)
        camera.location = right*float(spot @ np.array(right))+up*float(spot @ np.array(up))+toward*(float(w.max())+reach)
        camera_data.ortho_scale = span
    scene.camera = camera
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.film_transparent = transparent
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera, do_unlink=True)


# name: (azimuth, elevation, close-up as (centre in source units, width in source units) or None)
COMPARE = {'front': (-108, 34, None), 'back': (62, 34, None), 'top': (-90, 89.9, None),
           'gate': (-112, 22, ((0.0, -5.1, 1.7), 5.6)), 'inside': (-90, 30, ((0.0, 4.3, 1.5), 6.0))}


def plain(material):
    """Reduce a source material to what BaseColor, Normal and Gloss can carry."""
    shader = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    for socket, value in (('Metallic', 0.0), ('Emission Strength', 0.0)):
        for link in list(shader.inputs[socket].links):
            material.node_tree.links.remove(link)
        shader.inputs[socket].default_value = value


def render(work, source_blend):
    views = work/'compare'
    views.mkdir(exist_ok=True)
    scale = json.loads((work/'mesh-check.json').read_text(encoding='utf-8'))['scale_applied']
    passes = [('atlas', work/'oath-ring-v03-atlas.blend', scale)]
    if source_blend:
        passes = [('source', source_blend, 1.0), ('source-plain', source_blend, 1.0)]+passes
    for label, path, factor in passes:
        bpy.ops.wm.open_mainfile(filepath=str(path))
        scene = bpy.context.scene
        objects = [o for o in scene.objects if o.type == 'MESH']
        if label == 'source-plain':
            for material in {m for o in objects for m in o.data.materials}:
                plain(material)
        studio(scene, look(-150, 48))
        for view, (azimuth, elevation, focus) in COMPARE.items() if source_blend else ():
            if focus:
                focus = (tuple(c*factor for c in focus[0]), focus[1]*factor)
            shoot(scene, objects, views/f'{label}-{view}.png', azimuth, elevation, (1200, 800), focus=focus)
        if label != 'atlas':
            continue
        out = work/'views'
        out.mkdir(exist_ok=True)
        # Strategic sprite: the steep angle of the sprite it replaces.
        shoot(scene, objects, out/'strategic.png', -61, 57, (512, 512), margin=1.05)
        # Wonder icon: light from the upper left of the picture, no ground.
        for lamp in [o for o in scene.objects if o.type == 'LIGHT']:
            bpy.data.objects.remove(lamp, do_unlink=True)
        studio(scene, look(-165, 46), strength=1.05)
        shoot(scene, objects, out/'icon.png', -106, 40, (1536, 1536), margin=1.0)
        for view, (azimuth, elevation) in (('hero', (-108, 34)), ('front', (-90, 8)), ('side', (0, 8)),
                                           ('top', (-90, 89.9))):
            shoot(scene, objects, out/f'{view}.png', azimuth, elevation, (1200, 800), transparent=False)
    print('rendered', flush=True)


def main():
    step, work, *rest = sys.argv[sys.argv.index('--')+1:]
    work = Path(work).resolve()
    if step == 'dump':
        dump(work)
    elif step == 'export':
        export(work)
    elif step == 'render':
        render(work, Path(rest[0]).resolve() if rest else None)
    else:
        raise SystemExit(f'unknown step {step}')


if __name__ == '__main__':
    main()
