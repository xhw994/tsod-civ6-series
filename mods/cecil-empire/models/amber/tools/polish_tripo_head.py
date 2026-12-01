"""Tame the Tripo head materials and remove remnants of the scarf cutout."""

from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from inspect_amber import point_at


def clean_cutout(mesh):
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    world = mesh.matrix_world
    basis = world.to_3x3()
    discard = []
    for face in bm.faces:
        center = world @ face.calc_center_median()
        vertical = abs((basis @ face.normal).normalized().z)
        below_chin = center.z < .095 and center.y < .405
        flat_wing = (center.z < .178 and center.y < .365 and abs(center.x) > .188
                     and (vertical > .45 or abs(center.x) > .28))
        if below_chin or flat_wing:
            discard.append(face)
    bmesh.ops.delete(bm, geom=discard, context='FACES')
    low_fragments = {v for v in bm.verts if (world @ v.co).z < .115}
    loose = []
    while low_fragments:
        island = [low_fragments.pop()]
        connected = False
        for vertex in island:
            for edge in vertex.link_edges:
                other = edge.other_vert(vertex)
                if other in low_fragments:
                    low_fragments.remove(other)
                    island.append(other)
                connected |= (world @ other.co).z >= .115
        if not connected and len(island) < 400:
            loose.extend(island)
    bmesh.ops.delete(bm, geom=loose, context='VERTS')
    bm.to_mesh(mesh.data)
    bm.free()
    mesh.data.update()
    return len(discard)


def tone_material(material):
    tree = material.node_tree
    shader = next(node for node in tree.nodes if node.type == 'BSDF_PRINCIPLED')
    pigment = shader.inputs['Base Color'].links[0].from_socket

    lightness = tree.nodes.new('ShaderNodeRGBToBW')
    tree.links.new(pigment, lightness.inputs[0])
    tone = tree.nodes.new('ShaderNodeValToRGB')
    tone.color_ramp.elements[0].position = .025
    tone.color_ramp.elements[0].color = (.57, .53, .49, 1)
    tone.color_ramp.elements[1].position = .30
    tone.color_ramp.elements[1].color = (1., .82, .72, 1)
    tree.links.new(lightness.outputs[0], tone.inputs['Fac'])
    colored = tree.nodes.new('ShaderNodeMixRGB')
    colored.blend_type = 'MULTIPLY'
    colored.inputs[0].default_value = 1.
    tree.links.new(pigment, colored.inputs[1])
    tree.links.new(tone.outputs[0], colored.inputs[2])
    tree.links.new(colored.outputs[0], shader.inputs['Base Color'])
    tree.links.new(colored.outputs[0], shader.inputs['Emission Color'])
    shader.inputs['Emission Strength'].default_value = .17

    for input_name, value in (('Metallic', 0.), ('Roughness', .72), ('Specular IOR Level', .14)):
        socket = shader.inputs[input_name]
        for link in list(socket.links):
            tree.links.remove(link)
        socket.default_value = value
    if shader.inputs['Normal'].is_linked:
        normal_map = shader.inputs['Normal'].links[0].from_node
        if normal_map.type == 'NORMAL_MAP':
            normal_map.inputs['Strength'].default_value = .30


def run(output):
    scene = bpy.context.scene
    head, = (obj for obj in scene.objects if obj.type == 'MESH')
    head.name = 'Amber — Tripo head'
    removed = clean_cutout(head)
    for material in head.data.materials:
        tone_material(material)
    scene.view_settings.exposure = -1.13
    for light in (obj for obj in scene.objects if obj.type == 'LIGHT'):
        light.data.size *= 1.25
        if light.name == 'Rim':
            light.data.energy *= .54
        elif light.name == 'Key':
            light.location.x *= .45
            point_at(light, Vector((0, 0, .42)))
        light.data.color = (1., .96, .91)
    scene.camera = bpy.data.objects['three-quarter']
    scene.render.filepath = '//review/polished-three-quarter.png'
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output / 'amber-head-blender.blend'))
    for name, camera in (('front', 'minus-y'), ('left', 'plus-x'), ('back', 'plus-y'), ('three-quarter', 'three-quarter')):
        scene.camera = bpy.data.objects[camera]
        scene.render.filepath = str(output / 'review' / f'polished-{name}.png')
        bpy.ops.render.render(write_still=True)
    print(f'Removed {removed:,} triangles from the lower scarf remnants')


if __name__ == '__main__':
    run(Path(sys.argv[-1]).resolve())
