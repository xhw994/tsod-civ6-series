"""Shared Blender scene helpers: the game mesh rebuilt from the FGX readback, with its source textures."""
import bpy
from mathutils import Vector


def read_readback(path):
    lines = path.read_text(encoding='utf-8').splitlines()
    start = next(i for i, line in enumerate(lines) if line.startswith('meshes:'))
    meshes, section = {}, None
    for line in lines[start + 1:]:
        line = line.strip()
        if line.startswith('mesh:'):
            mesh = meshes[line[6:-1]] = {'vertices': [], 'triangles': []}
        elif line in ('materials', 'vertices', 'triangles'):
            section = line
        elif line and line != 'end' and section != 'materials':
            mesh[section].append([float(v) for v in line.split()] if section == 'vertices'
                                 else [int(v) for v in line.split()[:3]])
    return meshes


def textured_material(name, folder, maps):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    tree = material.node_tree
    shader = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')

    def image(channel, color):
        node = tree.nodes.new('ShaderNodeTexImage')
        node.image = bpy.data.images.load(str(folder / maps[channel]), check_existing=True)
        if not color:
            node.image.colorspace_settings.name = 'Non-Color'
        return node

    tree.links.new(image('BaseColor', True).outputs['Color'], shader.inputs['Base Color'])
    tree.links.new(image('Metallic', False).outputs['Color'], shader.inputs['Metallic'])
    tree.links.new(image('Roughness', False).outputs['Color'], shader.inputs['Roughness'])
    normal = tree.nodes.new('ShaderNodeNormalMap')
    tree.links.new(image('Normal', False).outputs['Color'], normal.inputs['Color'])
    tree.links.new(normal.outputs['Normal'], shader.inputs['Normal'])
    tree.links.new(image('Emission', True).outputs['Color'], shader.inputs['Emission Color'])
    shader.inputs['Emission Strength'].default_value = 1.4
    return material


def build_game_mesh(out):
    """Objects in host units (Z up, +X forward) with the FGX corner normals and UVs."""
    import json
    summary = json.loads((out / 'civ6/cn6-source.json').read_text(encoding='utf-8'))['meshes']
    objects = []
    for name, data in read_readback(out / 'civ6/fgx-readback.cn6').items():
        rows, faces = data['vertices'], data['triangles']
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([row[:3] for row in rows], [], faces)
        assert len(mesh.polygons) == len(faces), name
        layer = mesh.uv_layers.new(name='UVMap')
        normals = []
        for polygon, face in zip(mesh.polygons, faces):
            polygon.use_smooth = True
            for loop, index in zip(polygon.loop_indices, face):
                layer.data[loop].uv = (rows[index][12], 1 - rows[index][13])
                normals.append(Vector(rows[index][3:6]))
        mesh.normals_split_custom_set(normals)
        mesh.materials.append(textured_material(name, out / 'civ6/source-textures', summary[name]['maps']))
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        objects.append(obj)
    return objects


def add_light(world=0.55, sun=3.2):
    scene = bpy.context.scene
    scene.world = scene.world or bpy.data.worlds.new('world')
    scene.world.use_nodes = True
    background = next(n for n in scene.world.node_tree.nodes if n.type == 'BACKGROUND')
    background.inputs['Color'].default_value = (0.75, 0.8, 0.9, 1)
    background.inputs['Strength'].default_value = world
    for energy, rotation in ((sun, (0.75, -0.55, 0.2)), (sun * 0.3, (1.05, 0.9, 1.6))):
        light = bpy.data.lights.new('sun', 'SUN')
        light.energy = energy
        light.angle = 0.05
        obj = bpy.data.objects.new('sun', light)
        obj.rotation_euler = rotation
        scene.collection.objects.link(obj)
    scene.render.engine = 'BLENDER_EEVEE'
    scene.view_settings.view_transform = 'Standard'


def make_camera(location, target, lens=70, ortho=None):
    camera = bpy.data.cameras.new('camera')
    camera.lens = lens
    camera.clip_end = 20000
    if ortho:
        camera.type = 'ORTHO'
        camera.ortho_scale = ortho
    obj = bpy.data.objects.new('camera', camera)
    obj.location = location
    obj.rotation_euler = (Vector(target) - Vector(location)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.scene.camera = obj
    return obj
