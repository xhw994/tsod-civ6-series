"""Rebuild Amber's skin, hair, ears and ponytail from the accepted turnaround."""

import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from inspect_amber import camera


PX = 1.65 / 1234
ATLAS = 4096
FACE_BOX = (441, 224, 582, 362)
FACE_TILE = (3092, 28, 972, 940)
HAIR_TILE = (3092, 1024, 972, 476)
SKIN_TILE = (3092, 1550, 972, 476)
CLIP_TILE = (3140, 2150, 180, 180)
TIE_TILE = (3410, 2150, 80, 180)
TAU = 2 * math.pi


def point(x, y, side):
    return Vector(((x - 511) * PX, (side - 548) * PX + .030, 1.65 - (y - 185) * PX))


def atlas_uv(tile, s, t):
    x, y, width, height = tile
    s = min(.996, max(.004, s))
    t = min(.996, max(.004, t))
    return ((x + s * width) / ATLAS, 1 - (y + t * height) / ATLAS)


def curve(values, parameter):
    interval = min(int(parameter), len(values) - 2)
    t = parameter - interval
    a, b, c, d = (values[max(0, min(len(values) - 1, i))] for i in range(interval - 1, interval + 3))
    return .5 * ((2 * b) + (-a + c) * t + (2*a - 5*b + 4*c - d) * t*t + (-a + 3*b - 3*c + d) * t*t*t)


def profile(rows, height):
    i = next((i for i in range(len(rows) - 1) if height <= rows[i + 1][0]), len(rows) - 2)
    t = min(1., max(0., (height - rows[i][0]) / (rows[i + 1][0] - rows[i][0])))
    return [curve([row[n] for row in rows], i + t) for n in range(1, len(rows[0]))]


def new_mesh(name, points, faces, uvs, collection, mat, head=True):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    uv = mesh.uv_layers.new(name='UVMap')
    for poly, coordinates in zip(mesh.polygons, uvs):
        poly.use_smooth = True
        for loop_index, coordinate in zip(poly.loop_indices, coordinates):
            uv.uv[loop_index].vector = coordinate
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    attr = mesh.attributes.new('Amber rebuilt head', 'BOOLEAN', 'POINT')
    attr.data.foreach_set('value', [head] * len(mesh.vertices))
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    return obj


def closed_rings(name, rows, uv_rows, collection, material, uv_override=None, close_ends=True):
    row_count, sides = len(rows), len(rows[0])
    points = [point for ring in rows for point in ring]
    faces, uvs = [], []
    for r in range(row_count - 1):
        for s in range(sides):
            other = (s + 1) % sides
            ids = (s, other, other, s)
            ring_ids = (r, r, r + 1, r + 1)
            faces.append(tuple(ring * sides + i for ring, i in zip(ring_ids, ids)))
            uvs.append([uv_rows[ring][i] for ring, i in zip(ring_ids, ids)] if uv_override is None
                       else uv_override(r, s, ring_ids, ids, uv_rows))
    for ring in (0, row_count - 1) if close_ends else ():
        last = len(points)
        points.append(sum(rows[ring], Vector()) / sides)
        for s in range(sides):
            other = (s + 1) % sides
            faces.append((last, ring * sides + s, ring * sides + other))
            center = [(uv_rows[ring][s][i] + uv_rows[ring][other][i]) / 2 for i in range(2)]
            uvs.append([center, uv_rows[ring][s], uv_rows[ring][other]])
    return new_mesh(name, points, faces, uvs, collection, material)


def build_skin(collection, material):
    # Image row, front-view midpoint and half width, side-view front and back.
    # Nose and lip offsets are intentionally shallow and limited to the center.
    cross = [(189, 510, 4, 520, 557), (196, 510, 21, 495, 581),
             (206, 510, 35, 477, 600), (219, 510, 46, 474, 610),
             (237, 510, 49, 468, 616), (253, 511, 49, 468, 615),
             (268, 512, 48, 468, 613), (280, 512, 46, 472, 609),
             (290, 512, 46, 475, 605), (307, 512, 45, 475, 600),
             (319, 512, 42, 477, 591), (331, 513, 37, 480, 580),
             (340, 513, 30, 484, 566), (348, 512, 22, 491, 554),
             (356, 511, 21, 505, 553), (370, 511, 22, 514, 557)]
    rings, uvs = [], []
    sides, row_count = 104, 104
    for ri in range(row_count):
        y = 189 + 181 * ri / (row_count - 1)
        center, width, front, back = profile(cross, y)
        ring, coords = [], []
        for j in range(sides):
            angle = TAU * j / sides
            cosine = math.cos(angle)
            x = center + width * math.sin(angle)
            ymid = (front + back) / 2
            depth = ymid - math.copysign((ymid-front) * abs(cosine)**.69, cosine)
            if cosine > 0:
                nose = 9.1 * math.exp(-((x - 512) / 8.3)**2 - ((y - 306) / 7.6)**2)
                nose += 3.3 * math.exp(-((x - 512) / 5.7)**2 - ((y - 288) / 16)**2)
                lips = 2.7 * math.exp(-((x - 513) / 12.3)**2 - ((y - 325) / 4.1)**2)
                eyes = sum(2.05 * math.exp(-((x - cx) / 12.3)**2 - ((y - 291) / 4.2)**2) for cx in (488, 536))
                orbit = sum(2.55 * math.exp(-((x - cx) / 17)**2 - ((y - 284) / 10.4)**2) for cx in (486, 538))
                depth += (orbit - eyes - nose - lips) * cosine
            ring.append(point(x, y, depth))
            x0,y0,x1,y1 = FACE_BOX
            uc, vc = (x - x0) / (x1 - x0), (y - y0) / (y1 - y0)
            coords.append(atlas_uv(FACE_TILE, uc, vc))
        rings.append(ring)
        uvs.append(coords)
    def skin_uv(row, column, ring_ids, ids, uvs):
        # The front photograph stops at the temples. The rest is neutral skin.
        coordinates = []
        for ring, k in zip(ring_ids, ids):
            angle = TAU * min(k, sides-k) / sides
            coordinates.append(uvs[ring][k] if angle <= 1.21 else atlas_uv(FACE_TILE, .013, .90))
        return coordinates
    return closed_rings('GEO-Amber-Face-Surface', rings, uvs, collection, material, skin_uv)


def build_cap(collection, material):
    silhouette = [(184, 506, .1, 541, 542), (190, 507, 28, 504, 579),
                  (200, 509, 47, 482, 598), (214, 511, 57, 466, 617),
                  (231, 512, 67, 455, 630), (251, 514, 70, 450, 635),
                  (273, 516, 73, 452, 637), (294, 516, 72, 465, 635),
                  (315, 515, 69, 478, 625), (344, 516, 61, 501, 607),
                  (358, 515, 51, 516, 591)]
    rows, uvs = [], []
    sides, count = 120, 39
    for i in range(count):
        ring, tex = [], []
        t = i / (count - 1)
        for j in range(sides):
            theta = TAU * j / sides
            angle = min(theta, TAU - theta)
            bottom = profile([(0, 236), (.27, 241), (.54, 260), (.83, 283),
                              (1.14, 312), (1.40, 301), (1.66, 276), (1.93, 274),
                              (2.12, 312), (2.47, 337), (math.pi, 334)], angle)[0]
            y = 184 + (bottom - 184) * t
            xc,w,front,back = profile(silhouette, y)
            x = xc + w * math.sin(theta)
            yin = (front + back) / 2 - (back - front) / 2 * math.cos(theta)
            sweep = theta + (.28 * math.sin(theta) + .17 * (1-math.cos(theta))) * math.sin(math.pi*t/2)
            wave = 1.15 * math.sin(10 * sweep) + .37 * math.sin(29 * sweep)
            x += wave * math.sin(theta) * t**.8
            yin += wave * t**.8
            ring.append(point(x, y, yin))
            tex.append(atlas_uv(HAIR_TILE, sweep / TAU, t))
        rows.append(ring)
        uvs.append(tex)
    def cap_uv(row, column, ring_ids, ids, uvs):
        return [atlas_uv(HAIR_TILE, .996, ring / (count-1)) if column == sides-1 and k == 0
                else uvs[ring][k] for ring, k in zip(ring_ids, ids)]
    return closed_rings('GEO-Amber-Hair-Cap', rows, uvs, collection, material, cap_uv, close_ends=False)


def shaped_lock(name, knots, collection, material, tile=HAIR_TILE, steps=34, sides=12):
    spine = [point(x, y, d) for x, y, d, _, _ in knots]
    widths = [w * PX for _, _, _, w, _ in knots]
    depths = [d * PX for _, _, _, _, d in knots]
    rows, coords = [], []
    for i in range(steps):
        factor = i / (steps - 1)
        u = factor * (len(knots) - 1)
        p = curve(spine, u)
        forward = curve(spine, min(len(knots) - 1, u+.018)) - curve(spine, max(0, u-.018))
        tangent = forward.normalized()
        across = tangent.cross(Vector((0, -1, 0))).normalized()
        if across.length < .01:
            across = tangent.cross(Vector((1, 0, 0))).normalized()
        normal = across.cross(tangent).normalized()
        width, depth = max(.0002, curve(widths, u)), max(.0002, curve(depths, u))
        rows.append([p + across * (math.sin(TAU*j/sides)*width) + normal * (math.cos(TAU*j/sides)*depth)
                     for j in range(sides)])
        coords.append([atlas_uv(tile, .5 + .46 * math.sin(TAU*j/sides), factor) for j in range(sides)])
    return closed_rings(name, rows, coords, collection, material)


def build_hair(collection, material):
    locks = {
        'Part-L': [(505,195,510,1.4,1),(486,209,479,11,5),(465,233,461,13,4),
                   (454,263,460,11,4),(451,294,473,9,4),(454,327,491,6,3),(459,350,509,.35,.32)],
        'Temple-L': [(488,214,480,.8,.6),(475,234,456,7,3),(467,262,450,5,3),
                     (466,286,462,5,3),(466,308,478,2.6,1.6),(477,321,497,.25,.25)],
        'Fringe-L': [(503,212,480,1,.6),(495,227,459,3.6,2.1),(487,249,461,3,1.9),
                     (491,271,466,2.4,1.7),(503,282,480,.32,.28)],
        'Fringe-L-fine': [(490,233,455,3,1.5),(481,255,454,1.65,1.1),(480,278,463,1.2,.9),
                          (482,299,478,.25,.24)],
        'Part-R': [(508,192,514,.8,.7),(531,207,481,12,4),(547,230,463,15,4),
                   (561,253,464,16,4),(568,268,471,13,4),(579,282,483,8,3),(583,297,499,.5,.35)],
        'Sweep-R': [(515,217,483,.7,.8),(525,235,459,7,3),(539,257,461,8,3),
                    (551,271,472,8,3),(563,279,484,4,2),(571,290,501,.4,.4)],
        'Temple-R': [(559,231,502,.6,.5),(574,251,491,8,4),(583,272,502,9,4),
                     (582,296,521,7,4),(577,321,537,5,3),(568,345,542,.4,.4)],
        'Cheek-R-fine': [(564,276,478,3.5,2.1),(561,297,486,2.2,1.4),(554,315,495,1.2,.9),
                         (545,322,504,.22,.24)],
        'Side-L': [(464,225,503,.8,.5),(451,257,502,8,3),(450,283,518,8,3),(452,307,528,7,3),
                   (453,332,540,5,3),(463,354,553,.4,.4)],
        'Side-R': [(553,224,517,.8,.5),(573,253,512,9,4),(579,279,522,7,3),(577,307,534,7,3),
                   (572,332,549,5,3),(567,351,557,.4,.4)],
        'Nape-L': [(470,238,595,1,1),(466,264,612,8,4),(464,293,618,9,4),
                   (468,321,606,7,4),(470,346,582,.5,.4)],
        'Nape-R': [(550,232,608,1,1),(559,261,622,8,4),(562,285,624,9,4),
                   (562,314,606,8,5),(561,349,580,.5,.4)],
        'Tail-Center': [(511,292,625,7,6),(512,307,645,18,13),(510,329,659,15,12),(513,347,664,9,8),(519,361,676,.6,.5)],
        'Tail-L': [(509,294,629,5,5),(499,312,639,12,9),(490,333,656,10,10),(492,350,663,7,6),(499,367,670,.5,.5)],
        'Tail-R': [(513,294,626,5,5),(526,311,645,11,9),(535,330,670,10,8),(534,346,678,6,5),(527,360,681,.6,.5)],
        'Tail-Short': [(514,301,635,5,4),(533,311,655,8,6),(546,327,674,6,5),(549,343,685,.45,.35)],
    }
    for name, knots in locks.items():
        shaped_lock('GEO-Amber-Hair-' + name, knots, collection, material)
    shaped_lock('GEO-Amber-Ponytail-Tie', [(502,295,625,4,4),(510,292,627,6,5),(520,296,628,4,4)],
                collection, material, TIE_TILE, 18)
    for name, knots in (
        ('R', [(451,252,445,1.2,1.2),(455,258,445,1.6,1.3),(461,262,447,.9,.9)]),
        ('L', [(557,260,449,1.,1.2),(563,260,450,1.4,1.35),(568,256,452,.9,.85)]),
    ):
        shaped_lock('GEO-Amber-Hairpin-' + name, knots, collection, material, CLIP_TILE, 14)


def ears(collection, material):
    for sign in (-1,1):
        raw = [(49,292,525),(63,287,538),(89,281,581),(91,284,584),
               (77,300,568),(62,311,546),(46,315,524)]
        # Front view fixes the pointed silhouette; the side fixes its rake.
        perimeter = [(511 + sign*x, y, depth) for x,y,depth in raw]
        center = Vector((511 + sign*62, 296, 549))
        rows, uvs = [], []
        for frac, depth_delta in ((.02, 4.6), (.52, 5.4), (.82, -.8), (1., 0.), (.74, 5.5), (.02, 7.3)):
            ring = [center.lerp(Vector(item), frac) for item in perimeter]
            rows.append([point(x, y, d+depth_delta) for x,y,d in ring])
            uvs.append([atlas_uv(SKIN_TILE, (abs(x-511)-44)/50, (y-280)/36) for x,y,_ in ring])
        closed_rings('GEO-Amber-Ear-' + ('L' if sign > 0 else 'R'), rows, uvs, collection, material)


def cut_body(source, collection, material, collar_height=None):
    body = bpy.data.objects.new('GEO-Amber-Body', source.data.copy())
    collection.objects.link(body)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    if collar_height:
        for vertex in bm.verts:
            vertex.co.z -= collar_height(vertex.co.x, vertex.co.y)
    bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                          dist=1e-6, plane_co=(0,0,point(0,361,0).z), plane_no=(0,0,1),
                          clear_outer=True, clear_inner=False)
    rim_height = point(0, 361, 0).z
    lower_limit = rim_height - (.110 if collar_height else .025)
    pending = {vertex for vertex in bm.verts if vertex.co.z > lower_limit}
    stray = []
    while pending:
        component = {pending.pop()}
        frontier = list(component)
        attached = False
        for vertex in frontier:
            for edge in vertex.link_edges:
                other = edge.other_vert(vertex)
                if other in pending:
                    pending.remove(other)
                    component.add(other)
                    frontier.append(other)
                if other.co.z <= lower_limit:
                    attached = True
        if not attached:
            stray.extend(component)
    if stray:
        bmesh.ops.delete(bm, geom=stray, context='VERTS')
    if collar_height:
        for vertex in bm.verts:
            vertex.co.z += collar_height(vertex.co.x, vertex.co.y)
    flags = bm.faces.layers.int.new('Amber cowl cut') if collar_height else None
    filled = bmesh.ops.holes_fill(bm, edges=[edge for edge in bm.edges if edge.is_boundary], sides=0)['faces']
    if collar_height:
        for face in filled:
            face[flags] = 1
    bmesh.ops.triangulate(bm, faces=[face for face in bm.faces if len(face.verts) > 4])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(body.data)
    bm.free()
    primary = body.data.uv_layers['UVMap']
    for uv in list(body.data.uv_layers):
        if uv.name != 'UVMap':
            body.data.uv_layers.remove(uv)
    for item in primary.uv:
        u,v = item.vector
        item.vector = (u*.75, .25+v*.75)
    body.data.materials.clear()
    body.data.materials.append(material)
    for poly in body.data.polygons:
        poly.material_index = 0
    attr = body.data.attributes.new('Amber rebuilt head', 'BOOLEAN', 'POINT')
    attr.data.foreach_set('value', [False] * len(body.data.vertices))
    return body


def make_material(path):
    material = bpy.data.materials.new('Amber v2 - face and fabric atlas')
    tree = material.node_tree
    tex = tree.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(str(path))
    tex.image.pack()
    shader = next(node for node in tree.nodes if node.type == 'BSDF_PRINCIPLED')
    tree.links.new(tex.outputs['Color'], shader.inputs['Base Color'])
    shader.inputs['Roughness'].default_value = .79
    shader.inputs['Specular IOR Level'].default_value = .085
    tree.links.new(tex.outputs['Color'], shader.inputs['Emission Color'])
    shader.inputs['Emission Strength'].default_value = .10
    return material


def rebuild(folder):
    scene = bpy.context.scene
    collection = bpy.data.collections.new('COL_Amber_Rebuilt_Head_and_Body')
    scene.collection.children.link(collection)
    source = bpy.data.objects['GEO-Amber-Unit']
    material = make_material(folder / 'amber-v2-albedo-4k.png')
    body = cut_body(source, collection, material)
    build_skin(collection, material)
    build_cap(collection, material)
    ears(collection, material)
    build_hair(collection, material)
    for entry in list(source.users_collection):
        entry.hide_render = entry.hide_viewport = True
    source.name = 'GEO-Amber-Unit-v1'
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in collection.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = 'GEO-Amber-Unit'
    body.data.name = 'Amber v2 - skin, ears, swept hair and Scout clothing'
    body.data.calc_loop_triangles()
    print('AMBER_REBUILD', len(body.data.vertices), len(body.data.loop_triangles))
    # Large, soft ambient fill keeps the shape and the approved features readable.
    scene.view_settings.exposure = -.68
    for light in bpy.data.lights:
        light.energy *= .76 if 'Key' in light.name else .92
    scene.render.resolution_x = scene.render.resolution_y = 880
    if hasattr(scene.eevee, 'taa_render_samples'):
        scene.eevee.taa_render_samples = 24
    head = Vector((0, .033, 1.528))
    views = {'face-front': ((0,-1,0),  .285), 'face-oblique': ((.53,-1,.03), .285),
             'face-side': ((1,0,.02), .325), 'face-back': ((0,1,0), .315)}
    cameras = {name: camera('CAM-v2-'+name, head, direction, 1., scale)
               for name,(direction,scale) in views.items()}
    cameras['body'] = bpy.data.objects['CAM-hero']
    scene.camera = cameras['face-oblique']
    scene.render.filepath = '//amber-v2-preview.png'
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / 'amber-head-rebuild.blend'))
    for name, view in cameras.items():
        scene.camera = view
        scene.render.filepath = str(folder / (name + '.png'))
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    rebuild(Path(sys.argv[-1]).resolve())
