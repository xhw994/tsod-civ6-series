"""Build the editable Amber modeling scene from the original Tripo export."""

from collections import Counter
import json
import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from inspect_amber import camera, point_bounds, setup_preview
from face_detail import restore_face


PREVIEW_HEIGHT = 1.65
TRIANGLE_TARGET = 34000
REFERENCE_FILES = {
    'Front': 'ChatGPT Image Jun 2, 2026, 06_43_55 PM.png',
    'Left': 'ChatGPT Image Jun 2, 2026, 06_43_50 PM.png',
    'Back': 'ChatGPT Image Jun 2, 2026, 06_43_58 PM.png',
}


def smoothstep(value, start, end):
    t = max(0.0, min(1.0, (value - start) / (end - start)))
    return t * t * (3 - 2 * t)


def make_collection(name, visible=True):
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    collection.hide_render = not visible
    collection.hide_viewport = not visible
    return collection


def geometry_copy(source, name, collection):
    obj = bpy.data.objects.new(name, source.data.copy())
    obj.data.name = name
    collection.objects.link(obj)
    return obj


def inspect_mesh(mesh):
    bm = bmesh.new()
    bm.from_mesh(mesh)
    edge_faces = Counter(len(edge.link_faces) for edge in bm.edges)
    unvisited = set(bm.verts)
    components = 0
    while unvisited:
        queue = [unvisited.pop()]
        components += 1
        for vertex in queue:
            for edge in vertex.link_edges:
                neighbor = edge.other_vert(vertex)
                if neighbor in unvisited:
                    unvisited.remove(neighbor)
                    queue.append(neighbor)
    mesh.calc_loop_triangles()
    result = {
        'vertices': len(mesh.vertices),
        'triangles': len(mesh.loop_triangles),
        'components': components,
        'boundary_edges': edge_faces[1],
        'non_manifold_edges': sum(n for k, n in edge_faces.items() if k != 2),
        'loose_vertices': sum(not v.link_edges for v in bm.verts),
        'non_contiguous_shared_edges': sum(e.is_manifold and not e.is_contiguous for e in bm.edges),
        'degenerate_faces': sum(face.calc_area() <= 1e-11 for face in bm.faces),
        'signed_volume': round(bm.calc_volume(signed=True), 8),
        'uv_layers': list(mesh.uv_layers.keys()),
    }
    bm.free()
    return result


def normalize_source(obj):
    low, high = point_bounds([obj])
    height = high.z - low.z
    origin = Vector(((high.x + low.x) / 2, .053 * height + (high.y + low.y) / 2, low.z))
    matrix = Matrix.Scale(PREVIEW_HEIGHT / height, 4) @ Matrix.Translation(-origin) @ obj.matrix_world
    obj.data.transform(matrix)
    obj.parent = None
    obj.matrix_world = Matrix.Identity(4)
    obj.data.update()


def weld_uv_seams(mesh):
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=PREVIEW_HEIGHT * 2e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def fit_tails(obj):
    obj.shape_key_add(name='Basis')
    fit = obj.shape_key_add(name='Reference fit - coat tails')
    fit.value = 1
    for point in fit.data:
        x, y, z = point.co / PREVIEW_HEIGHT
        outer_tail = smoothstep(abs(x), .088, .156) * smoothstep(y, .025, .080)
        free_hem = smoothstep(z, .30, .38) * (1 - smoothstep(z, .40, .50))
        point.co.x -= math.copysign(.021 * PREVIEW_HEIGHT * outer_tail * free_hem, x)


def tailor_material(obj):
    material = obj.data.materials[0].copy()
    material.name = 'Amber - charcoal leather and teal glass'
    obj.data.materials[0] = material
    nodes, links = material.node_tree.nodes, material.node_tree.links
    bsdf = next(node for node in nodes if node.type == 'BSDF_PRINCIPLED')
    base = bsdf.inputs['Base Color'].links[0].from_socket
    bsdf.inputs['Specular IOR Level'].default_value = .22
    normal = next(node for node in nodes if node.type == 'NORMAL_MAP')
    normal.inputs['Strength'].default_value = .68
    source_roughness = bsdf.inputs['Roughness'].links[0].from_socket
    roughness = nodes.new('ShaderNodeMath')
    roughness.name, roughness.label = 'Leather roughness', 'Softer leather highlights'
    roughness.operation = 'MULTIPLY_ADD'
    roughness.inputs[1].default_value = .70
    roughness.inputs[2].default_value = .23
    roughness.location = (-280, 160)
    links.new(source_roughness, roughness.inputs[0])
    links.new(roughness.outputs[0], bsdf.inputs['Roughness'])

    color = nodes.new('ShaderNodeSeparateColor')
    color.label = 'Glass color channels'
    color.location = (-700, -650)
    links.new(base, color.inputs[0])
    cyan = nodes.new('ShaderNodeMath')
    cyan.operation = 'MINIMUM'
    cyan.location = (-510, -650)
    links.new(color.outputs['Green'], cyan.inputs[0])
    links.new(color.outputs['Blue'], cyan.inputs[1])
    chroma = nodes.new('ShaderNodeMath')
    chroma.operation = 'SUBTRACT'
    chroma.location = (-340, -650)
    links.new(cyan.outputs[0], chroma.inputs[0])
    links.new(color.outputs['Red'], chroma.inputs[1])
    glow = nodes.new('ShaderNodeMapRange')
    glow.label = 'Small teal glass accent'
    glow.location = (-160, -650)
    glow.inputs['From Min'].default_value = .033
    glow.inputs['From Max'].default_value = .16
    glow.inputs['To Max'].default_value = .30
    links.new(chroma.outputs[0], glow.inputs['Value'])
    links.new(glow.outputs['Result'], bsdf.inputs['Emission Strength'])
    links.new(base, bsdf.inputs['Emission Color'])
    nodes.active = base.node


def prepare_reduced_mesh(high, collection):
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated_mesh = bpy.data.meshes.new_from_object(high.evaluated_get(depsgraph), depsgraph=depsgraph)
    reduced = bpy.data.objects.new('GEO-Amber-Unit', evaluated_mesh)
    evaluated_mesh.name = reduced.name
    collection.objects.link(reduced)
    body = reduced.vertex_groups.new(name='Decimate body, preserve head')
    body.add(list(range(len(evaluated_mesh.vertices))), 1.0, 'REPLACE')
    for vertex in evaluated_mesh.vertices:
        weight = 1.0 - smoothstep(vertex.co.z / PREVIEW_HEIGHT, .793, .814)
        if weight < 1.0:
            body.add([vertex.index], weight, 'REPLACE')
    modifier = reduced.modifiers.new('Unit mesh triangle budget', 'DECIMATE')
    modifier.ratio = TRIANGLE_TARGET / len(evaluated_mesh.polygons)
    modifier.use_collapse_triangulate = True
    modifier.vertex_group = body.name
    modifier.vertex_group_factor = 2
    bpy.context.view_layer.objects.active = reduced
    reduced.select_set(True)
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    body_group = reduced.vertex_groups.get('Decimate body, preserve head')
    if body_group is not None:
        reduced.vertex_groups.remove(body_group)
    return reduced


def bake_albedo(obj, path):
    material = obj.data.materials[0].copy()
    material.name = 'Amber - unit material with baked 4K albedo'
    obj.data.materials[0] = material
    tree = material.node_tree
    nodes, links = tree.nodes, tree.links
    bsdf = next(node for node in nodes if node.type == 'BSDF_PRINCIPLED')
    output = next(node for node in nodes if node.type == 'OUTPUT_MATERIAL')
    original_surface = output.inputs['Surface'].links[0].from_socket
    projected_color = bsdf.inputs['Base Color'].links[0].from_socket
    emission = nodes.new('ShaderNodeEmission')
    links.new(projected_color, emission.inputs['Color'])
    links.new(emission.outputs[0], output.inputs['Surface'])
    image = bpy.data.images.new('Amber - baked albedo 4K', 4096, 4096, alpha=True)
    image.colorspace_settings.name = 'sRGB'
    tex = nodes.new('ShaderNodeTexImage')
    tex.name, tex.label = 'Amber Baked Albedo', '4K game albedo with repaired face'
    tex.image = image
    tex.location = (-430, 345)
    nodes.active = tex
    scene = bpy.context.scene
    previous_engine = scene.render.engine
    try:
        scene.render.engine = 'CYCLES'
        scene.cycles.samples = 1
        scene.cycles.device = 'CPU'
        bpy.ops.object.bake(type='EMIT', uv_layer='UVMap', margin=12)
    finally:
        scene.render.engine = previous_engine
        links.new(original_surface, output.inputs['Surface'])
        nodes.remove(emission)
    image.filepath_raw = str(path)
    image.file_format = 'PNG'
    image.save()
    image.pack()
    links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    links.new(tex.outputs['Color'], nodes['Face Ambient Fill'].inputs['Color'])


def add_reference_planes(path, cameras):
    collection = make_collection('COL_Reference', visible=False)
    for name, filename in REFERENCE_FILES.items():
        image = bpy.data.images.load(str(path / filename))
        image.name = 'Reference - ' + name
        image.pack()
        ref = bpy.data.objects.new('REF-Amber-' + name, None)
        ref.empty_display_type, ref.data = 'IMAGE', image
        ref.empty_display_size = PREVIEW_HEIGHT * 1.26
        ref.color[3] = .65
        ref.empty_image_depth = 'BACK'
        ref.show_empty_image_perspective = False
        ref.location = (0, 0, PREVIEW_HEIGHT * .51)
        ref.rotation_euler = cameras[name.lower()].rotation_euler
        collection.objects.link(ref)


def shape_report(obj):
    mesh = obj.data
    points = mesh.shape_keys.key_blocks['Reference fit - coat tails'].data if mesh.shape_keys else mesh.vertices
    low, high = (Vector([fn(point.co[i] for point in points) for i in range(3)]) for fn in (min, max))
    span = high - low
    counts = inspect_mesh(mesh)
    counts['head_region_triangles'] = sum(
        all(points[index].co.z >= PREVIEW_HEIGHT * .814 for index in tri.vertices)
        for tri in mesh.loop_triangles
    )
    return {
        **counts,
        'bounds_min': list(low),
        'bounds_max': list(high),
        'arm_span_over_height': round(span.x / span.z, 4),
        'side_span_over_height': round(span.y / span.z, 4),
    }


def run(original, output, reference):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(original))
    source, = (obj for obj in bpy.context.scene.objects if obj.type == 'MESH')
    source.name, source.data.name = 'GEO-Amber-Tripo-Source', 'Tripo original mesh'
    normalize_source(source)
    source_collection = make_collection('COL_Tripo_Original', visible=False)
    for collection in list(source.users_collection):
        collection.objects.unlink(source)
    source_collection.objects.link(source)

    high_collection = make_collection('COL_High_Editable')
    high = geometry_copy(source, 'GEO-Amber-High', high_collection)
    weld_uv_seams(high.data)
    if high.data.has_custom_normals:
        bpy.context.view_layer.objects.active = high
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    fit_tails(high)
    tailor_material(high)
    center = Vector((0, 0, PREVIEW_HEIGHT / 2))
    scene = setup_preview(center, PREVIEW_HEIGHT, width=880, height_px=880)
    scene.unit_settings.system = 'METRIC'
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.exposure = -.84
    for light in bpy.data.lights:
        light.energy *= .43
    cameras = {
        name: camera('CAM-' + name, center, direction, PREVIEW_HEIGHT)
        for name, direction in {
            'front': (0, -1, 0), 'left': (1, 0, 0), 'back': (0, 1, 0),
            'hero': (.42, -1, .10), 'map': (.72, -1, 1.15),
        }.items()
    }
    head_center = Vector((0, -.035, PREVIEW_HEIGHT * .92))
    cameras['face'] = camera('CAM-face', head_center, (0, -1, .03), PREVIEW_HEIGHT, scale=.255)
    cameras['face-oblique'] = camera('CAM-face-oblique', head_center, (.57, -1, .05),
                                     PREVIEW_HEIGHT, scale=.255)
    cameras['face-profile'] = camera('CAM-face-profile', head_center + Vector((0, .04, 0)),
                                     (1, 0, .03), PREVIEW_HEIGHT, scale=.29)
    evidence = restore_face(high, cameras['face'], output / 'review')
    reduced = prepare_reduced_mesh(high, make_collection('COL_Geo'))
    high_collection.hide_render = high_collection.hide_viewport = True
    bpy.context.view_layer.update()
    output.mkdir(parents=True, exist_ok=True)
    bake_albedo(reduced, output / 'amber-albedo-4k.png')
    add_reference_planes(reference, cameras)
    scene.camera = cameras['hero']
    scene.render.filepath = '//amber-render.png'
    reduced['Asset'] = 'UNIT_TSOD_SCOUT_AMBER'
    reduced['Stage'] = 'Static modeling candidate, T-pose, facing -Y; ready for fitting to the Scout bind pose.'
    reduced['Preview scale'] = '1.65 m authoring height; game scale requires the Scout skeleton and Asset Editor.'
    notes = bpy.data.texts.new('Amber - scene guide')
    notes.write('COL_Geo: reduced body with high-density head, a preserved source UV, a face projection UV and packed maps.\n'
                'COL_High_Editable: welded high mesh with reversible coat-tail and cheek surface shape keys.\n'
                'The working albedo is baked at 4096 x 4096 in UVMap. The high mesh keeps the editable face projection.\n'
                'COL_Tripo_Original: normalized but geometrically unaltered Tripo import.\n'
                'COL_Reference: packed front, left and back images. The left image disagrees with the others on the shoulder.\n'
                'Front is -Y. +Z is up. The 1.65 m height is a Blender authoring assumption.\n'
                'Static mesh: Scout skeleton fitting, skinning, animation and cooking are separate work.\n')

    report = {
        'source': original.name,
        'blender_version': bpy.app.version_string,
        'authoring_height_m': PREVIEW_HEIGHT,
        'working_triangle_target': TRIANGLE_TARGET,
        'face_restoration': evidence,
        'import': shape_report(source),
        'welded_high': shape_report(high),
        'working': shape_report(reduced),
        'packed_images': [img.name for img in bpy.data.images if img.packed_file],
    }
    output.mkdir(parents=True, exist_ok=True)
    review = output / 'review'
    review.mkdir(exist_ok=True)
    (review / 'mesh-check.json').write_text(json.dumps(report, indent=2), encoding='utf-8')

    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                view = area.spaces.active
                view.overlay.show_extras = False
                view.overlay.show_floor = False
                view.overlay.show_axis_x = view.overlay.show_axis_y = False
                view.shading.type = 'MATERIAL'
                view.region_3d.view_distance = 2.6
                view.region_3d.view_location = center
                view.region_3d.view_rotation = Quaternion(cameras['hero'].rotation_euler.to_quaternion())
                view.region_3d.view_perspective = 'ORTHO'
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output / 'amber-working.blend'))

    for name, view in cameras.items():
        scene.camera = view
        scene.render.filepath = str(review / f'{name}.png')
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    run(*(Path(arg).resolve() for arg in sys.argv[sys.argv.index('--') + 1:]))
