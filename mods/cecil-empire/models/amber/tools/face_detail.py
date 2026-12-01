"""Restore the cheek surface and attach the registered face projection."""

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree


SIZE = 880
CHEEKS = ((305, 420, 491, 585), (452, 589, 490, 586))


class Projection:
    def __init__(self, camera):
        self.origin = camera.location.copy()
        self.rotation = camera.rotation_euler.to_matrix()
        self.right = self.rotation.col[0].copy()
        self.up = self.rotation.col[1].copy()
        self.direction = -self.rotation.col[2]
        self.scale = camera.data.ortho_scale
        self.axis_transform = np.asarray(self.rotation.transposed())

    def coordinates(self, positions):
        local = (positions - np.asarray(self.origin)) @ self.axis_transform.T
        return np.column_stack(((local[:, 0] / self.scale + .5) * SIZE,
                                (.5 - local[:, 1] / self.scale) * SIZE,
                                -local[:, 2]))

    def ray(self, x, y):
        return (self.origin + self.right * ((x / SIZE - .5) * self.scale)
                + self.up * ((.5 - y / SIZE) * self.scale))


def load_pixels(path):
    image = bpy.data.images.load(str(path), check_existing=True)
    pixels = np.empty(len(image.pixels), dtype=np.float32)
    image.pixels.foreach_get(pixels)
    return image, pixels.reshape((SIZE, SIZE, 4))[::-1]


def fit_terms(x, y, x_center, y_center):
    u = (x - x_center) / 50
    v = (y - y_center) / 40
    return np.column_stack((np.ones_like(u), u, v, u * u, u * v, v * v,
                            u * u * u, u * u * v, u * v * v, v * v * v))


def fit_cheek(bounds, bvh, projection, mask, source):
    left, right, top, bottom = bounds
    mid_x, mid_y = (left + right) / 2, (top + bottom) / 2
    points = []
    for y in range(top, bottom, 2):
        for x in range(left, right, 2):
            r, g, _, a = source[y, x]
            if mask[y, x] > .075 or r < .38 or r - g < .036 or a < .95:
                continue
            hit, normal, _, distance = bvh.ray_cast(projection.ray(x + .5, y + .5), projection.direction)
            if hit is not None and normal.dot(-projection.direction) > .38:
                points.append((x + .5, y + .5, distance))
    if len(points) < 100:
        raise ValueError('The face camera and registered cheek mask do not agree.')
    samples = np.array(points)
    design = fit_terms(samples[:, 0], samples[:, 1], mid_x, mid_y)
    depth = samples[:, 2]
    keep = np.ones(len(samples), dtype=bool)
    for _ in range(4):
        coef = np.linalg.lstsq(design[keep], depth[keep], rcond=None)[0]
        error = np.abs(design @ coef - depth)
        keep = error <= max(.0015, np.median(error[keep]) * 3.5)
    if np.count_nonzero(keep) < 70:
        raise ValueError('Too few intact skin samples for the cheek surface fit.')
    return coef, mid_x, mid_y, int(np.count_nonzero(keep)), float(np.median(error[keep]))


def attach_patch(material, patch):
    nodes, links = material.node_tree.nodes, material.node_tree.links
    bsdf = next(node for node in nodes if node.type == 'BSDF_PRINCIPLED')
    normals = next(node for node in nodes if node.type == 'NORMAL_MAP')
    source = bsdf.inputs['Base Color'].links[0].from_socket
    texture = nodes.new('ShaderNodeTexImage')
    texture.image, texture.extension = patch, 'CLIP'
    texture.label = 'Registered turnaround - eyes, skin and expression'
    texture.location = (-910, -150)
    uv = nodes.new('ShaderNodeUVMap')
    uv.uv_map = 'Face Reference'
    uv.location = (-1120, -150)
    links.new(uv.outputs[0], texture.inputs['Vector'])
    gate = nodes.new('ShaderNodeAttribute')
    gate.attribute_name = 'Face Reference Front'
    gate.location = (-910, -430)
    factor = nodes.new('ShaderNodeMath')
    factor.operation = 'MULTIPLY'
    factor.location = (-620, -150)
    links.new(gate.outputs['Fac'], factor.inputs[0])
    links.new(texture.outputs['Alpha'], factor.inputs[1])
    blend = nodes.new('ShaderNodeMixRGB')
    blend.label = 'Blend turnaround into Tripo albedo'
    blend.location = (-400, -150)
    links.new(factor.outputs[0], blend.inputs['Fac'])
    links.new(source, blend.inputs['Color1'])
    links.new(texture.outputs['Color'], blend.inputs['Color2'])
    links.new(blend.outputs[0], bsdf.inputs['Base Color'])
    strength = nodes.new('ShaderNodeMath')
    strength.operation = 'MULTIPLY_ADD'
    strength.label = 'Suppress original normal marks under repaired skin'
    strength.location = (-400, -375)
    strength.inputs[1].default_value = -.52
    strength.inputs[2].default_value = .68
    links.new(factor.outputs[0], strength.inputs[0])
    links.new(strength.outputs[0], normals.inputs['Strength'])

    ambient = nodes.new('ShaderNodeEmission')
    ambient.name = 'Face Ambient Fill'
    ambient.label = 'Diffuse fill for painted face'
    ambient.location = (180, -265)
    links.new(blend.outputs[0], ambient.inputs['Color'])
    ambient.inputs['Strength'].default_value = 1.12
    fill_amount = nodes.new('ShaderNodeMath')
    fill_amount.operation = 'MULTIPLY'
    fill_amount.inputs[1].default_value = .36
    fill_amount.location = (-190, -240)
    links.new(factor.outputs[0], fill_amount.inputs[0])
    shaded = nodes.new('ShaderNodeMixShader')
    shaded.location = (380, 240)
    links.new(fill_amount.outputs[0], shaded.inputs[0])
    links.new(bsdf.outputs[0], shaded.inputs[1])
    links.new(ambient.outputs[0], shaded.inputs[2])
    output = next(node for node in nodes if node.type == 'OUTPUT_MATERIAL')
    output.location = (570, 240)
    links.new(shaded.outputs[0], output.inputs['Surface'])


def restore_face(obj, camera, inputs):
    _, mask_pixels = load_pixels(inputs / 'face-shape-mask.png')
    _, unlit = load_pixels(inputs / 'face-unlit-source.png')
    patch = bpy.data.images.load(str(inputs / 'face-reference-patch.png'))
    patch.name = 'Amber - front turnaround face projection'
    patch.alpha_mode = 'STRAIGHT'
    patch.pack()
    mask = mask_pixels[:, :, 0]
    mesh = obj.data
    points = [vertex.co.copy() for vertex in mesh.vertices]
    projection = Projection(camera)
    bvh = BVHTree.FromPolygons(points, [tuple(poly.vertices) for poly in mesh.polygons], all_triangles=True)
    screen = projection.coordinates(np.asarray(points))
    face_key = obj.shape_key_add(name='Reference fit - cheeks')
    face_key.value = 1
    report = []
    for bounds in CHEEKS:
        left, right, top, bottom = bounds
        coef, mid_x, mid_y, sample_count, median_error = fit_cheek(bounds, bvh, projection, mask, unlit)
        x, y, z = screen.T
        region = np.flatnonzero((x >= left) & (x < right) & (y >= top) & (y < bottom))
        projected_depth = fit_terms(x[region], y[region], mid_x, mid_y) @ coef
        opacity = mask[y[region].astype(int), x[region].astype(int)]
        eyelid_fade = np.clip((y[region] - 500) / 13, 0, 1)
        opacity *= eyelid_fade * eyelid_fade * (3 - 2 * eyelid_fade)
        delta = projected_depth - z[region]
        suitable = (opacity > .025) & (delta > -.011) & (delta < .022)
        displacement = np.clip(delta[suitable], -.005, .013) * opacity[suitable]
        for index, shift in zip(region[suitable], displacement):
            face_key.data[int(index)].co += projection.direction * float(shift)
        report.append({'fitted_skin_samples': sample_count, 'adjusted_vertices': len(displacement),
                       'median_surface_fit_mm': round(median_error * 1000, 2),
                       'maximum_displacement_mm': round(float(np.max(np.abs(displacement))) * 1000, 2)})

    uv_map = mesh.uv_layers.new(name='Face Reference', do_init=False)
    # Per-corner camera UVs plus a depth gate keep the projection off the rear scalp.
    uv_coords = (screen[:, :2] / SIZE).astype(np.float32)
    uv_coords[:, 1] = 1 - uv_coords[:, 1]
    indices = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get('vertex_index', indices)
    uv_map.uv.foreach_set('vector', uv_coords[indices].ravel())
    front = np.zeros(len(points), dtype=np.float32)
    candidates = np.flatnonzero((screen[:, 0] >= 291) & (screen[:, 0] <= 601)
                                & (screen[:, 1] >= 328) & (screen[:, 1] <= 670))
    for idx in candidates:
        x, y, depth = screen[idx]
        hit, _, _, distance = bvh.ray_cast(projection.ray(x, y), projection.direction)
        if hit is not None:
            front[idx] = 1 - max(0, min(1, (depth - distance - .004) / .009))
    attribute = mesh.attributes.new(name='Face Reference Front', type='FLOAT', domain='POINT')
    attribute.data.foreach_set('value', front)
    mesh.uv_layers.active_index = 0
    attach_patch(mesh.materials[0], patch)
    return report
