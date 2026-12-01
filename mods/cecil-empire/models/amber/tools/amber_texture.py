"""Unwrap the rebuilt body and outfit into one atlas and paint it from the high-poly.

    blender --background body-v2/amber-body.blend --python tools/amber_texture.py -- \
        smart-seam/amber-smart-albedo.png body-v2

The atlas keeps the head where its UVs already point (top right), puts the
torso and arms top left, the legs bottom left and the outfit bottom right.
Writes body-v2/amber-atlas.png and saves the blend with the textured material.
"""

import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
import numpy as np

SIZE = 2048
# Quadrants as (u, v) of the lower left corner.
TORSO, LEGS, OUTFIT, HEAD = (0, .5), (0, 0), (.5, 0), (.5, .5)
# A small corner of the outfit quadrant holds flat colours for the inside of cloth.
PATCHES = {'charcoal': ((.986, .020), (27, 28, 29)),
           'leather': ((.986, .036), (34, 31, 29)), 'silver': ((.986, .052), (142, 144, 140)),
           # The jaw floor's two tones; their colour is taken from her face when painting.
           'chin': ((.986, .068), (205, 165, 148)), 'chinshade': ((.986, .084), (178, 134, 122))}
# Straps too thin to paint from the high-poly take one colour throughout.
PLAIN = {'ThighBand': 'leather', 'Garter0': 'leather', 'Garter1': 'leather', 'GarterTip0': 'silver',
         'GarterTip1': 'silver', 'LBootTop': 'charcoal', 'RBootTop': 'charcoal'}
LINED = {'CoatTails': 'charcoal', 'CowlFront': 'charcoal',
         'CowlBack': 'charcoal'}


def only(objects, active):
    for obj in bpy.context.view_layer.objects:
        obj.select_set(False)
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = active


def unwrap(objects, corner, faces=None):
    """Project the chosen faces into one quadrant, keeping their texel proportions."""
    only(objects, objects[0])
    bpy.context.scene.tool_settings.mesh_select_mode = (False, False, True)
    bpy.ops.object.mode_set(mode='EDIT')
    for obj in objects:
        bm = bmesh.from_edit_mesh(obj.data)
        for element in (*bm.faces, *bm.edges, *bm.verts):
            element.select = False
        bm.faces.ensure_lookup_table()
        for face in bm.faces:
            if faces is None or face.index in faces[obj.name]:
                face.select_set(True)
        bmesh.update_edit_mesh(obj.data)
    bpy.context.scene.tool_settings.use_uv_select_sync = False
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.004, area_weight=0.0)
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, margin=.004)
    bpy.ops.object.mode_set(mode='OBJECT')
    for obj in objects:
        layer = obj.data.uv_layers['UVMap'].uv
        for polygon in obj.data.polygons:
            if faces is not None and polygon.index not in faces[obj.name]:
                continue
            for loop in polygon.loop_indices:
                u, v = layer[loop].vector
                layer[loop].vector = (corner[0] + u * .5 * .985 + .002, corner[1] + v * .5 * .985 + .002)


def line_inside(obj, colour):
    """Point the faces that look inward at a flat colour."""
    mesh = obj.data
    source = [k.co for k in mesh.shape_keys.key_blocks['Amber source pose'].data]
    layer = mesh.uv_layers['UVMap'].uv
    (u, v), _ = PATCHES[colour]
    count = 0
    for polygon in mesh.polygons:
        ids = list(polygon.vertices)
        centre = sum((source[i] for i in ids), Vector()) / len(ids)
        normal = (source[ids[1]] - source[ids[0]]).cross(source[ids[-1]] - source[ids[0]]).normalized()
        toward_axis = Vector((-centre.x, .035 - centre.y, 0)).normalized()
        if normal.dot(toward_axis) > .35:
            for corner, loop in enumerate(polygon.loop_indices):
                layer[loop].vector = (u + .004 * (corner % 2), v + .004 * (corner // 2))
            count += 1
    return count


def proxy(obj, tree):
    """A copy in the source pose to bake onto; the body is drawn tight to the high-poly."""
    mesh = obj.data.copy()
    copy = bpy.data.objects.new('BAKE-' + obj.name, mesh)
    bpy.context.scene.collection.objects.link(copy)
    points = [k.co.copy() for k in mesh.shape_keys.key_blocks['Amber source pose'].data]
    copy.shape_key_clear()
    for vertex, point in zip(mesh.vertices, points):
        vertex.co = point
    mesh.update()
    if tree is None:
        return copy
    links = [[] for _ in mesh.vertices]
    for edge in mesh.edges:
        a, b = edge.vertices
        links[a].append(b)
        links[b].append(a)
    for rounds in (6, 4, 2, 1):
        mesh.update()
        normals = [v.normal.copy() for v in mesh.vertices]
        shift, known = [], []
        for vertex, normal in zip(mesh.vertices, normals):
            origin = vertex.co - normal * .025
            hit, hit_normal, _, _ = tree.ray_cast(origin, normal, .06)
            good = hit is not None and hit_normal.dot(normal) > .45 and (hit - vertex.co).length < .022
            shift.append(hit - vertex.co if good else Vector())
            known.append(good)
        for _ in range(rounds):
            average = [sum((shift[j] for j in links[i]), Vector()) / max(1, len(links[i])) for i in range(len(shift))]
            shift = [shift[i].lerp(average[i], .5) if known[i] else average[i] for i in range(len(shift))]
        for vertex, move in zip(mesh.vertices, shift):
            vertex.co += move * .8
    mesh.update()
    return copy


class HighColour:
    """The high-poly's base colour at the surface point closest to a position."""

    def __init__(self, high):
        deps = bpy.context.evaluated_depsgraph_get()
        mesh = bpy.data.meshes.new_from_object(high.evaluated_get(deps), depsgraph=deps)
        mesh.transform(high.matrix_world)
        mesh.calc_loop_triangles()
        layer = mesh.uv_layers['UVMap'].uv
        self.points = [v.co.copy() for v in mesh.vertices]
        self.faces = [tuple(t.vertices) for t in mesh.loop_triangles]
        self.uvs = [tuple(layer[i].vector.to_3d() for i in t.loops) for t in mesh.loop_triangles]
        self.tree = BVHTree.FromPolygons(self.points, self.faces)
        # The source texture itself; the face repair on top of it only concerns the head.
        image = next(i for i in bpy.data.images if i.name.endswith('basecolor.jpg'))
        self.width, self.height = image.size
        self.pixels = pixels_of(image)

    def at(self, point, normal, outside, inside):
        """The colour seen looking down the normal; the closest point when nothing is hit."""
        start, travelled, reach = point + normal * outside, 0.0, outside + inside
        while travelled < reach:
            hit, hit_normal, index, distance = self.tree.ray_cast(start, -normal, reach - travelled)
            if hit is None:
                break
            if hit_normal.dot(normal) > .1:
                return self.colour(hit, index)
            travelled += distance + 1e-4
            start = hit - normal * 1e-4
        hit, hit_normal, index, _ = self.tree.find_nearest(point)
        return self.colour(hit, index)

    def tone(self, around, spread=.012):
        """The median colour of the high-poly near a point."""
        samples = []
        for dx in range(-3, 4):
            for dz in range(-3, 4):
                point = around + Vector((dx, 0, dz)) * (spread / 3)
                hit, _, index, _ = self.tree.find_nearest(point)
                samples.append(self.colour(hit, index))
        return np.median(np.array(samples), axis=0)

    def skin_tone(self):
        """The typical colour of her bare right upper arm."""
        samples = []
        for step in range(40):
            point = Vector((-.24 - .001 * step, 0, 1.335))
            hit, _, index, _ = self.tree.find_nearest(point + Vector((0, -.06, 0)))
            samples.append(self.colour(hit, index))
        samples = np.array(samples)
        bright = samples[samples.sum(1) >= np.percentile(samples.sum(1), 85)]
        return np.median(bright, axis=0)

    def colour(self, hit, index):
        a, b, c = (self.points[i] for i in self.faces[index])
        uv = barycentric_transform(hit, a, b, c, *self.uvs[index])
        x = min(self.width - 1, max(0, int(uv.x * self.width)))
        y = min(self.height - 1, max(0, int(uv.y * self.height)))
        return self.pixels[y, x, :3]


def paint(obj, positions, normals, colour_of, colour, done):
    """Fill every texel of the object's UVs from the high-poly, via its source-pose positions."""
    mesh = obj.data
    mesh.calc_loop_triangles()
    layer = mesh.uv_layers['UVMap'].uv
    for triangle in mesh.loop_triangles:
        a, b, c = (np.array(layer[i].vector) * SIZE for i in triangle.loops)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-6:
            continue
        p, q, r = (positions[i] for i in triangle.vertices)
        np_, nq, nr = (normals[i] for i in triangle.vertices)
        low = np.floor(np.minimum(np.minimum(a, b), c)).astype(int).clip(0, SIZE - 1)
        high = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int).clip(0, SIZE - 1)
        for y in range(low[1], high[1] + 1):
            for x in range(low[0], high[0] + 1):
                if done[y, x]:
                    continue
                u = ((x + .5 - a[0]) * (c[1] - a[1]) - (y + .5 - a[1]) * (c[0] - a[0])) / area
                v = ((b[0] - a[0]) * (y + .5 - a[1]) - (b[1] - a[1]) * (x + .5 - a[0])) / area
                if u < -.03 or v < -.03 or u + v > 1.03:
                    continue
                colour[y, x] = colour_of(p + (q - p) * u + (r - p) * v,
                                         (np_ + (nq - np_) * u + (nr - np_) * v).normalized())
                done[y, x] = True


def pixels_of(image):
    data = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
    image.pixels.foreach_get(data)
    return data.reshape(image.size[1], image.size[0], 4)


def fill(colour, known, rounds):
    """Spread painted texels outward past the island edges."""
    colour, known = colour.copy(), known.copy()
    for _ in range(rounds):
        if known.all():
            break
        total = np.zeros_like(colour)
        count = np.zeros(known.shape, dtype=np.float32)
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            near = np.roll(known, step, axis)
            total += np.roll(colour, step, axis) * near[..., None]
            count += near
        grow = ~known & (count > 0)
        colour[grow] = total[grow] / count[grow, None]
        known |= grow
    return colour


# Right half of a jawline (x, y, z), from the chin back toward the ear.
# JAW_CUT is where the old scarf cut left the head; JAW is her own, longer line.
JAW_CUT = ((0, -.1465, 1.4235), (.015, -.1420, 1.4250), (.028, -.1310, 1.4295), (.040, -.1130, 1.4385),
           (.049, -.0930, 1.4495))
JAW = ((0, -.1475, 1.4095), (.008, -.1466, 1.4102), (.016, -.1430, 1.4140), (.027, -.1325, 1.4225),
       (.039, -.1150, 1.4352), (.050, -.0920, 1.4498))


def jaw_height(line, x):
    x = abs(x)
    for (x0, _, z0), (x1, _, z1) in zip(line, line[1:]):
        if x <= x1:
            return z0 + (z1 - z0) * max(0.0, x - x0) / (x1 - x0)
    return line[-1][2]


def along_jaw(line, point, margin):
    """Whether a head position sits in the strip just above a jawline."""
    return point.y < -.085 and abs(point.x) < .050 and point.z < jaw_height(line, point.x) + margin


def lip_line(x):
    """Height below the lower lip where the generated face stops and her chin is built."""
    return max(1.4315, jaw_height(JAW_CUT, x) + .0043)


def chin_tone(head, pixels):
    """The face's own colour just under the lower lip, for the chin built below."""
    mesh = head.data
    layer = mesh.uv_layers['UVMap'].uv
    samples = []
    for polygon in mesh.polygons:
        centre = polygon.center
        if abs(centre.x) < .026 and centre.y < -.125 and lip_line(centre.x) < centre.z < lip_line(centre.x) + .008:
            for loop in polygon.loop_indices:
                u, v = layer[loop].vector
                if .5 <= u < 1 and .5 <= v < 1:
                    samples.append(pixels[int(v * SIZE), int(u * SIZE), :3])
    samples = np.array(samples)
    light = samples.sum(1)
    middle = samples[(light >= np.percentile(light, 45)) & (light <= np.percentile(light, 90))]
    return np.median(middle, axis=0)


def blend_chin(head, atlas, tone):
    """Fade the lowest band of the face into the plain skin of the chin built below it."""
    mesh = head.data
    mesh.calc_loop_triangles()
    layer = mesh.uv_layers['UVMap'].uv
    count = 0
    for triangle in mesh.loop_triangles:
        centre = triangle.center
        if centre.y > -.095 or abs(centre.x) > .040 or centre.z > lip_line(centre.x) + .012:
            continue
        a, b, c = (np.array(layer[i].vector) * SIZE for i in triangle.loops)
        p, q, r = (mesh.vertices[i].co for i in triangle.vertices)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-6:
            continue
        low = np.floor(np.minimum(np.minimum(a, b), c)).astype(int).clip(SIZE // 2, SIZE - 1) - 1
        high = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int).clip(SIZE // 2, SIZE - 1) + 1
        low, high = low.clip(SIZE // 2, SIZE - 1), high.clip(SIZE // 2, SIZE - 1)
        for y in range(low[1], high[1] + 1):
            for x in range(low[0], high[0] + 1):
                u = ((x + .5 - a[0]) * (c[1] - a[1]) - (y + .5 - a[1]) * (c[0] - a[0])) / area
                v = ((b[0] - a[0]) * (y + .5 - a[1]) - (b[1] - a[1]) * (x + .5 - a[0])) / area
                if u < -.1 or v < -.1 or u + v > 1.1:
                    continue
                point = p + (q - p) * u + (r - p) * v
                above = point.z - lip_line(point.x)
                share = max(0.0, min(1.0, 1 - above / .0065))
                if above < .0075 and atlas[y, x, :3].sum() < .72 * tone.sum():
                    share = 1.0  # a dark remnant of the old cut
                if share > 0:
                    atlas[y, x, :3] = atlas[y, x, :3] * (1 - share) + tone * share
                    count += 1
    return count


def shorts_hem(x):
    """Bottom edge of her shorts in the source pose: short legs, cut level, closed between them."""
    t = max(0.0, min(1.0, (abs(x) - .008) / .022))
    return .792 + .068 * t * t * (3 - 2 * t) + .006 * min(1.0, abs(x) / .12)


def black_leather(point, normal):
    """Glossy black leather: broad highlights where the folds turn to a light."""
    angle = math.atan2(point.x, .035 - point.y)
    # Long soft wrinkles, stretched down the length of the coat.
    wrinkle = noise.noise(Vector((angle * 7.0, point.z * 5.5, .3)))
    fine = noise.noise(Vector((angle * 17.0, point.z * 16.0, 4.1)))
    bent = (normal + Vector((wrinkle * .55 + fine * .2, wrinkle * .2, fine * .25))).normalized()
    sheen = 0.0
    for light, strength in (((-.45, -.75, .48), .9), ((.40, .82, .40), 1.0), ((-.95, .15, .27), .6)):
        sheen = max(sheen, strength * max(0.0, bent.dot(Vector(light).normalized())) ** 16)
    ridge = max(0.0, math.sin(angle * 9))  # the pleats the mesh has
    shade = .70 + .45 * ridge + .30 * max(0.0, wrinkle)
    colour = np.array((.047, .046, .047), dtype=np.float32) * shade
    colour += np.array((.38, .39, .41), dtype=np.float32) * sheen * (.55 + .45 * max(0.0, wrinkle + .5))
    return np.clip(colour, 0, 1)


def face_tone(head, pixels):
    """The skin colour of her chin, from the head's own texture."""
    mesh = head.data
    layer = mesh.uv_layers['UVMap'].uv
    samples = []
    for polygon in mesh.polygons:
        centre = polygon.center
        if abs(centre.x) < .022 and centre.y < -.130 and 1.428 < centre.z < 1.465:
            for loop in polygon.loop_indices:
                u, v = layer[loop].vector
                if .5 <= u < 1 and .5 <= v < 1:
                    samples.append(pixels[int(v * SIZE), int(u * SIZE), :3])
    samples = np.array(samples)
    bright = samples[samples.sum(1) >= np.percentile(samples.sum(1), 55)]
    return np.median(bright, axis=0)


def run(head_atlas, output):
    scene = bpy.context.scene
    bpy.context.view_layer.layer_collection.children['参考高模'].hide_viewport = False
    high = bpy.data.objects['GEO-Amber-High']
    high.hide_viewport = high.hide_render = False
    bpy.data.collections['参考高模'].hide_render = False
    body, head = bpy.data.objects['GEO-Amber-Body'], bpy.data.objects['GEO-Amber-Head']
    clothes = sorted((o for o in bpy.data.objects if o.name.startswith('CLO-')), key=lambda o: o.name)
    rig = bpy.data.objects['RIG-Amber-Scout']
    rig.data.pose_position = 'REST'
    for obj in (body, *clothes):
        obj.show_wire = False
        if 'UVMap' not in obj.data.uv_layers:
            obj.data.uv_layers.new(name='UVMap')
        obj.data.uv_layers.active = obj.data.uv_layers['UVMap']
        if obj.data.shape_keys:
            obj.active_shape_key_index = 0
    if head.data.uv_layers.active.name != 'UVMap':
        head.data.uv_layers.active.name = 'UVMap'

    names = [g.name for g in body.vertex_groups]
    legs = {v.index for v in body.data.vertices
            if sum(g.weight for g in v.groups if names[g.group][1:].startswith(('Leg', 'Shin', 'Foot', 'Toe'))) > .5}
    leg_faces = {p.index for p in body.data.polygons if sum(i in legs for i in p.vertices) * 2 > len(p.vertices)}
    unwrap([body], TORSO, {body.name: {p.index for p in body.data.polygons} - leg_faces})
    unwrap([body], LEGS, {body.name: leg_faces})
    unwrap(clothes, OUTFIT)
    lined = sum(line_inside(o, LINED[o.name[len('CLO-Amber-'):]]) for o in clothes
                if o.name[len('CLO-Amber-'):] in LINED)

    deps = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(high.evaluated_get(deps), depsgraph=deps)
    mesh.calc_loop_triangles()
    tree = BVHTree.FromPolygons([high.matrix_world @ v.co for v in mesh.vertices],
                                [list(t.vertices) for t in mesh.loop_triangles])
    lookup = HighColour(high)
    colour = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    done = np.zeros((SIZE, SIZE), dtype=bool)
    # Her bare thighs are painted clean: the straps over them are geometry.
    skin = lookup.skin_tone()
    boot = np.array((.075, .072, .070), dtype=np.float32)
    hem = np.array((.100, .098, .096), dtype=np.float32)

    light = Vector((-.35, -.7, .6)).normalized()

    def bare(normal):
        return np.minimum(1.0, skin * (.97 + .08 * max(0.0, normal.dot(light))))

    source = bpy.data.images.load(str(head_atlas))
    source.scale(SIZE, SIZE)
    head_pixels = pixels_of(source)
    chin = face_tone(head, head_pixels)
    lower = chin_tone(head, head_pixels)

    def body_colour(point, normal):
        if point.z > 1.372 and abs(point.x) < .062:
            # Her neck, matched to the face, in the chin's shadow toward the top.
            return lower * (.95 - .05 * max(0.0, min(1.0, (point.z - 1.39) / .04)))
        # Her right shoulder is bare outside the top's armhole: an oval edge with a dark hem.
        edge = -(.106 + .048 * max(0.0, (1.298 - point.z) / .040) ** 2)
        if point.z > 1.256 and -.34 < point.x < edge:
            return bare(normal)  # the source texture has seams across this arm
        if point.z > 1.250 and edge <= point.x < edge + .011:
            return hem
        if .748 < point.z <= .800 and abs(point.x) < .19:
            return boot  # the boot tops and just below them
        if .800 < point.z < .945 and abs(point.x) < (.19 if point.z < .905 else .095):
            low = shorts_hem(point.x)
            if point.z < low:
                return bare(normal)  # her thighs
            if point.z < low + .008:
                return hem  # the edge of the leg opening
            # Plain dark shorts, with a seam down the middle and soft folds.
            fold = max(0.0, math.sin(point.x * 190 + point.z * 55)) ** 3
            seam = .6 if abs(point.x) < .0035 else 1.0
            return boot * seam * (.82 + .22 * max(0.0, normal.dot(light)) + .18 * fold)
        return lookup.at(point, normal, .012, .025)

    body_proxy = proxy(body, tree)
    paint(body, [v.co.copy() for v in body_proxy.data.vertices], [v.normal.copy() for v in body_proxy.data.vertices],
          body_colour, colour, done)
    bpy.data.objects.remove(body_proxy)
    for obj in clothes:
        plain = PLAIN.get(obj.name[len('CLO-Amber-'):])
        if plain:
            layer = obj.data.uv_layers['UVMap'].uv
            for polygon in obj.data.polygons:
                for corner, loop in enumerate(polygon.loop_indices):
                    (u, v), _ = PATCHES[plain]
                    layer[loop].vector = (u + .003 * (corner % 2), v + .003 * (corner // 2 % 2))
            continue
        stand_in = proxy(obj, None)
        if obj.name == 'CLO-Amber-CoatTails':
            paint(obj, [v.co.copy() for v in stand_in.data.vertices],
                  [v.normal.copy() for v in stand_in.data.vertices], black_leather, colour, done)
            bpy.data.objects.remove(stand_in)
            continue
        if obj.name == 'CLO-Amber-Cowl':
            # The wrap has no counterpart to sample: scarf cloth with painted folds.
            cloth = lookup.tone(Vector((0, -.12, 1.315)))

            def folds(point, normal, cloth=cloth):
                return cloth * (.72 + .36 * max(0.0, math.sin(point.z * 330 + point.x * 55)) ** 2)

            paint(obj, [v.co.copy() for v in stand_in.data.vertices],
                  [v.normal.copy() for v in stand_in.data.vertices], folds, colour, done)
            bpy.data.objects.remove(stand_in)
            continue
        paint(obj, [v.co.copy() for v in stand_in.data.vertices], [v.normal.copy() for v in stand_in.data.vertices],
              lambda point, normal: lookup.at(point, normal, .016, .03), colour, done)
        bpy.data.objects.remove(stand_in)
    print('texels painted', int(done.sum()))
    colour = fill(colour, done, rounds=6)  # a margin around the islands
    colour[~done & (colour.sum(-1) == 0)] = .012
    image = bpy.data.images.new('Amber atlas', SIZE, SIZE, alpha=True)
    atlas = np.ones((SIZE, SIZE, 4), dtype=np.float32)
    atlas[..., :3] = colour
    half = SIZE // 2
    atlas[half:, half:] = head_pixels[half:, half:]  # rows run bottom up
    # The chin carries the face's colour; one soft shadow lies under the jaw.
    tones = {'chin': lower, 'chinshade': lower * np.array((.92, .89, .89), dtype=np.float32)}
    print('face texels blended into the chin', blend_chin(head, atlas, lower), 'tone', np.round(lower, 3))
    for name, ((u, v), flat) in PATCHES.items():
        x, y = int(u * SIZE) - 4, int(v * SIZE) - 4
        atlas[max(0, y):y + 15, x:x + 15] = (*tones.get(name, [c / 255 for c in flat]), 1)
    atlas[..., 3] = 1
    image.pixels.foreach_set(atlas.ravel())
    image.filepath_raw = str(output / 'amber-atlas.png')
    image.file_format = 'PNG'
    image.save()
    image.pack()

    surface = bpy.data.materials.new('Amber')
    surface.use_nodes = True
    nodes = surface.node_tree.nodes
    shader = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Roughness'].default_value = .55
    texture = nodes.new('ShaderNodeTexImage')
    texture.image = image
    surface.node_tree.links.new(texture.outputs['Color'], shader.inputs['Base Color'])
    nodes.active = texture
    for obj in (body, head, *clothes):
        obj.data.materials.clear()
        obj.data.materials.append(surface)
        for polygon in obj.data.polygons:
            polygon.material_index = 0

    high.hide_viewport = high.hide_render = False
    bpy.context.view_layer.layer_collection.children['参考高模'].hide_viewport = True
    rig.data.pose_position = 'POSE'
    rig.show_in_front = True
    rig.hide_set(True)  # reviewing the outfit; the eye icon in the outliner brings the bones back
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                area.spaces.active.shading.type = 'SOLID'
                area.spaces.active.shading.color_type = 'TEXTURE'
                area.spaces.active.shading.light = 'FLAT'  # the painted texture carries its own shading
    scene.render.engine = 'BLENDER_WORKBENCH'
    for obj in bpy.context.view_layer.objects:
        obj.select_set(False)
    bpy.context.view_layer.objects.active = rig
    print('lining faces', lined, 'atlas', image.size[:])
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_mainfile()


if __name__ == '__main__':
    run(*(Path(arg).resolve() for arg in sys.argv[sys.argv.index('--') + 1:]))
