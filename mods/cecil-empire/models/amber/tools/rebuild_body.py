"""Rebuild Amber's body on the topology and skin weights of the SDK female body.

The base body already fits the game skeleton. It is posed into Amber's T pose,
wrapped onto the high-poly source, then taken back to the bind pose with the
inverse of the same skin matrices, so topology and weights stay untouched.

    blender --background amber-working.blend --python tools/rebuild_body.py -- \
        civ6/_local/Scout_Root.cn6 civ6/_local/BaseFemale_body_Full_01.cn6 \
        smart-weight/amber-scout-rig.blend body-v2 \
        [--shoulder HALF_WIDTH HEIGHT] [--joint X Y Z] [--hip Y] [--arms UPPER FORE HAND]

--shoulder narrows or raises the shoulders, mesh and arm together (metres; the
game's shoulder joints are at 0.193 either side, 1.268 up).
--joint then places the shoulder joint inside that body (left side, mirrored):
the clavicle and the joint move, the elbow and everything below stay.
--arms scales the upper arm, forearm and hand lengths about the mesh's own
shoulder, elbow and wrist. The game's Scout has long arms and big hands.
--hip moves the hip joints forward or back (Y, front is negative; the game's is
-0.032), leaving knees and mesh where they are.
The game's rig runs the upper arm and the hips close under the skin at the back,
so those joints need moving to sit inside the body. Moved joints need their own copies of the animations,
which carry joint positions: see tools/shift_animations.py.
"""

import argparse
import math
from pathlib import Path
import shlex
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import amber_outfit
from amber_texture import JAW, JAW_CUT, PATCHES, along_jaw, jaw_height, lip_line
from bind_scout import (BONE_AXIS, TO_GAME, UNIT_SCALE, amber_landmarks, create_armature, quantize,
                        scout_skeleton, smooth)

# Bones that only the engine uses; hidden so the skeleton reads as a body.
HELPERS = ('Ik', 'Inven', 'Lure', 'Scout_Armor', 'Root')
CHAIN = {'Pelvis': 'Spine1', 'Spine1': 'Ribcage', 'Ribcage': 'Neck', 'Neck': 'Head'}
for _side in 'LR':
    for _a, _b in (('Shoulder', 'Arm'), ('Arm', 'Forearm'), ('Forearm', 'Hand'), ('Hand', 'Finger21'),
                   ('Leg', 'Shin'), ('Shin', 'Foot'), ('Foot', 'Toe1'), ('Finger11', 'Finger12'),
                   ('Finger12', 'Finger13'), ('Finger21', 'Finger22'), ('Finger31', 'Finger32')):
        CHAIN[_side + _a] = _side + _b


def connected_rig(collection, skeleton):
    """The game skeleton, drawn joint to joint. Heads and orientations stay as the game has them."""
    rig = create_armature(collection, skeleton)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    bones = rig.data.edit_bones
    for bone in bones:
        child = CHAIN.get(bone.name)
        if child:
            bone.length = max(.01, (bones[child].head - bone.head).dot(bone.y_axis))
        elif 'Finger' in bone.name:
            bone.length = .03
        elif 'Twist' in bone.name:
            bone.length = .04
    bpy.ops.object.mode_set(mode='OBJECT')
    body, twist, helper = (rig.data.collections.new(name) for name in ('身体', '扭转', '引擎辅助'))
    for bone in rig.data.bones:
        target = helper if bone.name.startswith(HELPERS) else twist if 'Twist' in bone.name else body
        target.assign(bone)
    helper.is_visible = twist.is_visible = False
    rig.data.display_type = 'OCTAHEDRAL'
    rig.show_in_front = True
    return rig


def import_cn6(path, name, collection):
    rows = path.read_text(encoding='utf-8', errors='replace').splitlines()
    index = rows.index('skeleton') + 1
    names = []
    while rows[index] and rows[index][0].isdigit():
        names.append(shlex.split(rows[index])[1])
        index += 1
    start = rows.index('vertices', index) + 1
    end = rows.index('triangles', start)
    back = TO_GAME.inverted().to_3x3()
    points, weights = [], []
    for row in rows[start:end]:
        fields = row.split()
        points.append(back @ Vector(map(float, fields[:3])) / UNIT_SCALE)
        weights.append([(names[int(a)], int(b) / 255) for a, b in zip(fields[-16:-8], fields[-8:]) if int(b)])
    faces = []
    for row in rows[end + 1:]:
        if not row or not row[0].isdigit():
            break
        faces.append(tuple(map(int, row.split()[:3])))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    groups = {}
    for vertex, row in enumerate(weights):
        for bone, weight in row:
            if bone not in groups:
                groups[bone] = obj.vertex_groups.new(name=bone)
            groups[bone].add([vertex], weight, 'REPLACE')
    return obj


def quads_and_subdivide(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.join_triangles(bm, faces=bm.faces, angle_face_threshold=.9, angle_shape_threshold=1.05)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    modifier = obj.modifiers.new('subdivide', 'SUBSURF')
    modifier.levels = 1
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def vertex_weights(obj):
    """Four influences per vertex, quantized the way the exporter writes them."""
    names = [group.name for group in obj.vertex_groups]
    rows = [quantize({names[g.group]: g.weight for g in v.groups}) for v in obj.data.vertices]
    obj.vertex_groups.clear()
    groups = {}
    for index, row in enumerate(rows):
        for bone, value in row:
            if bone not in groups:
                groups[bone] = obj.vertex_groups.new(name=bone)
            groups[bone].add([index], value / 255, 'REPLACE')
    return [[(bone, value / 255) for bone, value in row] for row in rows]


def segment(start, end, new_start, new_end, uniform=False, twist=0.0):
    """Affine map taking the segment start->end onto new_start->new_end."""
    before, after = end - start, new_end - new_start
    axis = before.normalized()
    ratio = after.length / before.length
    if uniform:
        stretch = Matrix.Scale(ratio, 3)
    else:
        stretch = Matrix.Identity(3) + (ratio - 1) * Matrix(tuple(tuple(axis[i] * axis[j] for j in range(3))
                                                                  for i in range(3)))
    turn = Matrix.Rotation(twist, 3, after.normalized()) @ before.rotation_difference(after).to_matrix()
    return Matrix.Translation(new_start) @ (turn @ stretch).to_4x4() @ Matrix.Translation(-start)


def hand_twist(joint, source, side):
    """Roll that puts the base hand's thumb forward, as Amber holds it."""
    wrist, tip = joint[side + 'Hand'], joint[side + 'Fingertip']
    new_wrist, new_tip = source[side + 'Hand'], source[side + 'Fingertip']
    swing = (tip - wrist).rotation_difference(new_tip - new_wrist)
    axis = (new_tip - new_wrist).normalized()
    thumb = swing @ (joint[side + 'Finger12'] - wrist)
    flat = lambda v: (v - axis * v.dot(axis)).normalized()
    have, want = flat(thumb), flat(Vector((0, -1, -.25)))
    return have.angle(want) * (1 if have.cross(want).dot(axis) > 0 else -1)


def pose_matrices(rig):
    """Per bone: bind pose -> Amber's source pose."""
    joint = {bone.name: bone.head_local.copy() for bone in rig.data.bones}
    source = amber_landmarks()
    for side in 'LR':
        joint[side + 'Fingertip'] = (joint[side + 'Finger32'] + joint[side + 'Finger22']) / 2
    matrices = {name: Matrix.Translation(source[name] - joint[name])
                for name in ('Pelvis', 'Spine1', 'Ribcage', 'Neck', 'Head')}
    for side in 'LR':
        for a, b in (('Shoulder', 'Arm'), ('Arm', 'Forearm'), ('Forearm', 'Hand'), ('Leg', 'Shin'),
                     ('Shin', 'Foot'), ('Foot', 'Toe1')):
            matrices[side + a] = segment(joint[side + a], joint[side + b], source[side + a], source[side + b])
        roll = hand_twist(joint, source, side)
        matrices[side + 'Hand'] = segment(joint[side + 'Hand'], joint[side + 'Fingertip'],
                                          source[side + 'Hand'], source[side + 'Fingertip'],
                                          uniform=True, twist=roll)
        for name, part in (('ForearmTwist01', .33), ('ForearmTwist02', .66)):
            matrices[side + name] = segment(joint[side + 'Forearm'], joint[side + 'Hand'],
                                            source[side + 'Forearm'], source[side + 'Hand'], twist=roll * part)
        matrices[side + 'ArmTwist01'] = matrices[side + 'Arm']
        matrices[side + 'LegTwist01'] = matrices[side + 'Leg']
        matrices[side + 'Toe1'] = matrices[side + 'Foot']
        for finger in ('11', '12', '13', '21', '22', '31', '32'):
            matrices[side + 'Finger' + finger] = matrices[side + 'Hand']
    return matrices


def blended(matrices, row):
    total = Matrix(((0,) * 4,) * 4)
    for bone, weight in row:
        for i in range(4):
            total[i] += matrices[bone][i] * weight
    return total


def neighbours(mesh):
    links = [[] for _ in mesh.vertices]
    for a, b in (edge.vertices for edge in mesh.edges):
        links[a].append(b)
        links[b].append(a)
    return links


def normals_of(mesh, points):
    result = [Vector((0, 0, 0)) for _ in points]
    for polygon in mesh.polygons:
        ids = list(polygon.vertices)
        # Newell's method handles non-planar quads.
        normal = Vector((0, 0, 0))
        for a, b in zip(ids, ids[1:] + ids[:1]):
            p, q = points[a], points[b]
            normal += Vector(((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y)))
        for index in ids:
            result[index] += normal
    return [n.normalized() for n in result]


def surface_target(tree, point, normal):
    """The first outward-facing surface met from just inside the body, else a compatible nearest point."""
    origin = point - normal * .035
    travelled = 0.0
    while travelled < .075:
        hit, hit_normal, _, distance = tree.ray_cast(origin, normal, .075 - travelled)
        if hit is None:
            break
        if hit_normal.dot(normal) > .25:
            return hit
        travelled += distance + 1e-4
        origin = hit + normal * 1e-4
    hit, hit_normal, _, distance = tree.find_nearest(point, .045)
    if hit is not None and hit_normal.dot(normal) > .35:
        return hit
    return None


def reach(rows, bind):
    """How far each vertex may leave the base body, inward and outward, in metres.

    The base anatomy stays; the fit only nudges it toward Amber's proportions,
    so clothing in the source (cowl, pouches, coat) cannot reshape the body.
    """
    limits = []
    for row, point in zip(rows, bind):
        part = {'arm': 0, 'leg': 0, 'foot': 0, 'torso': 0}
        for bone, weight in row:
            name = bone[1:] if bone[0] in 'LR' else bone
            kind = ('arm' if name.startswith(('Shoulder', 'Arm', 'Forearm', 'Hand', 'Finger')) else
                    'leg' if name.startswith(('Leg', 'Shin')) else
                    'foot' if name.startswith(('Foot', 'Toe')) else 'torso')
            part[kind] += weight
        inward = part['arm'] * .004 + part['leg'] * .012 + part['foot'] * .006 + part['torso'] * .015
        outward = part['arm'] * .006 + part['leg'] * .010 + part['foot'] * .006 + part['torso'] * .014
        if point.z > 1.15 and abs(point.x) < .27:
            outward = min(outward, .005)  # under the cowl
        if .68 < point.z < .98:
            outward = min(outward, .008)  # under the belt and pouches
        limits.append((inward, outward))
    return limits


def wrap(mesh, points, hold, limits, tree):
    """Non-rigid fit: move toward the source surface with a smoothed displacement field."""
    links = neighbours(mesh)
    start, facing = list(points), normals_of(mesh, points)
    for step, (pull, rounds) in enumerate(((.5, 12), (.55, 8), (.6, 5), (.65, 3), (.7, 2), (.7, 1))):
        normals = normals_of(mesh, points)
        shift = []
        for index, point in enumerate(points):
            target = surface_target(tree, point, normals[index]) if hold[index] < 1 else None
            shift.append(None if target is None else target - point)
        known = [s is not None for s in shift]
        shift = [s if s is not None else Vector((0, 0, 0)) for s in shift]
        for _ in range(rounds):
            average = [sum((shift[j] for j in links[i]), Vector((0, 0, 0))) / max(1, len(links[i]))
                       for i in range(len(points))]
            shift = [average[i] if not known[i] else shift[i].lerp(average[i], .6) for i in range(len(points))]
        points = [p + s * pull * (1 - hold[i]) for i, (p, s) in enumerate(zip(points, shift))]
        # Relax along the surface so the edge loops stay evenly spaced.
        normals = normals_of(mesh, points)
        relaxed = list(points)
        for i, point in enumerate(points):
            if hold[i] >= 1 or not links[i]:
                continue
            move = sum((points[j] for j in links[i]), Vector((0, 0, 0))) / len(links[i]) - point
            move -= normals[i] * move.dot(normals[i])
            relaxed[i] = point + move * .35 * (1 - hold[i])
        points = relaxed
        for i, (inward, outward) in enumerate(limits):
            delta = points[i] - start[i]
            most = outward if delta.dot(facing[i]) > 0 else inward
            if delta.length > most:
                points[i] = start[i] + delta * (most / delta.length)
        print('wrap pass', step + 1, 'matched', sum(known), 'of', len(points))
    return points


def symmetrize(base_points, points):
    tree = KDTree(len(base_points))
    for index, point in enumerate(base_points):
        tree.insert(point, index)
    tree.balance()
    result, paired = list(points), 0
    for index, point in enumerate(base_points):
        _, other, distance = tree.find(Vector((-point.x, point.y, point.z)))
        if distance < .006:
            paired += 1
            mirrored = Vector((-points[other].x, points[other].y, points[other].z))
            result[index] = (points[index] + mirrored) / 2
    print('mirrored pairs', paired, 'of', len(points))
    return result


def add_neck(obj, rows):
    """Carry the collar opening up into the head with quad rings."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    deform = bm.verts.layers.deform.verify()
    names = [group.name for group in obj.vertex_groups]
    for name in ('Neck', 'Head', 'Ribcage'):
        if name not in names:
            obj.vertex_groups.new(name=name)
            names.append(name)
    edges = [edge for edge in bm.edges if edge.is_boundary]
    bm.verts.ensure_lookup_table()
    rim = sorted({v.index for edge in edges for v in edge.verts})
    collar = {i: bm.verts[i].co.copy() for i in rim}
    middle = sum(collar.values(), Vector((0, 0, 0))) / len(collar)

    def around(point, half_width, depth, y, z, tilt):
        angle = math.atan2(point.x - middle.x, middle.y - point.y)  # 0 at the throat
        return Vector((half_width * math.sin(angle), y - depth * math.cos(angle), z - tilt * math.cos(angle)))

    # Ring shapes and weights follow the neck of the SDK female head, which this
    # body's collar is cut for: (blend from the collar, half width, depth,
    # centre y, centre z, front-low tilt, weights).
    rings = ((.5, .040, .040, -.068, 1.392, .028, [('Neck', 204), ('Ribcage', 51)]),
             (1.0, .037, .038, -.068, 1.400, .030, [('Neck', 128), ('Head', 127)]),
             (1.0, .033, .035, -.073, 1.424, .024, [('Neck', 64), ('Head', 191)]),
             (1.0, .028, .030, -.072, 1.446, .018, [('Head', 255)]))
    # The SDK collar rides the neck bone alone, to meet a separate head mesh.
    # Here neck and chest are one surface, so the rim shares the weight.
    shared = [('Ribcage', 153), ('Neck', 102)]
    rows = list(rows)
    for i in rim:
        vertex = bm.verts[i]
        vertex[deform].clear()
        for bone, value in shared:
            vertex[deform][names.index(bone)] = value / 255
        rows[i] = [(bone, value / 255) for bone, value in shared]
    origin = {bm.verts[i]: collar[i] for i in rim}
    added = []
    for blend, *shape, row in rings:
        made = bmesh.ops.extrude_edge_only(bm, edges=edges)['geom']
        edges = [e for e in made if isinstance(e, bmesh.types.BMEdge)]
        fresh = {}
        for vertex in (v for v in made if isinstance(v, bmesh.types.BMVert)):
            parent = next(e.other_vert(vertex) for e in vertex.link_edges if e.other_vert(vertex) in origin)
            source = origin[parent]
            vertex.co = source.lerp(around(source, *shape), blend)
            vertex[deform].clear()
            for bone, value in row:
                vertex[deform][names.index(bone)] = value / 255
            fresh[vertex] = source
            added.append([(bone, value / 255) for bone, value in row])
        origin = fresh
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    return rows + added


def follow_thighs(obj, rows, hip):
    """Let the lower belly share the thigh bones, so it folds in when the hips bend.

    The SDK weights end at the groin: above it the belly follows only pelvis and
    spine, and a raised thigh leaves it standing out as a shelf.
    """
    result = list(rows)
    for vertex in obj.data.vertices:
        co = vertex.co
        if not (hip.z - .06 < co.z < hip.z + .19) or abs(co.x) > .17:
            continue
        front = smooth(hip.y - co.y, .02, .10)  # 0 at the joint's depth, 1 well in front
        share = .9 * front * (1 - smooth(co.z, hip.z - .01, hip.z + .17))
        weights = dict(rows[vertex.index])
        if share <= sum(w for bone, w in weights.items() if bone[1:].startswith('Leg')) + .01:
            continue
        rest = {bone: w for bone, w in weights.items() if not bone[1:].startswith('Leg')}
        total = sum(rest.values())
        mixed = {bone: w / total * (1 - share) for bone, w in rest.items()} if total else {'Pelvis': 1 - share}
        left = smooth(co.x, -.045, .045)
        mixed['LLeg'], mixed['RLeg'] = share * left, share * (1 - left)
        row = quantize(mixed)
        for group in list(vertex.groups):
            obj.vertex_groups[group.group].remove([vertex.index])
        for bone, value in row:
            (obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)).add([vertex.index], value / 255,
                                                                                  'REPLACE')
        result[vertex.index] = [(bone, value / 255) for bone, value in row]
    print('lower belly vertices following the thighs', sum(a != b for a, b in zip(rows, result)))
    return result


def extract_head(source_blend, collection, rig):
    with bpy.data.libraries.load(str(source_blend), link=False) as (_, wanted):
        wanted.objects = ['GEO-Amber-Scout']
    full, = wanted.objects
    mesh = full.data.copy()
    flag = mesh.attributes['Amber rebuilt head']
    keep = [entry.value for entry in flag.data]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep[v.index]], context='VERTS')
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
    # The old stand-in neck is replaced by the body's own neck.
    seen, stale = set(), []
    for vertex in bm.verts:
        if vertex in seen:
            continue
        part = [vertex]
        seen.add(vertex)
        for current in part:
            for edge in current.link_edges:
                other = edge.other_vert(current)
                if other not in seen:
                    seen.add(other)
                    part.append(other)
        if all(abs(v.co.x) < .035 and v.co.z < 1.436 for v in part) and len(part) > 100:
            stale += part
    bmesh.ops.delete(bm, geom=stale, context='VERTS')
    print('old neck vertices removed', len(stale))
    # Flat strips left over from the old scarf cut, floating behind the neck.
    seen, stray = set(), []
    for vertex in bm.verts:
        if vertex in seen:
            continue
        part = [vertex]
        seen.add(vertex)
        for current in part:
            for edge in current.link_edges:
                other = edge.other_vert(current)
                if other not in seen:
                    seen.add(other)
                    part.append(other)
        if len(part) < 100:
            stray += part
    bmesh.ops.delete(bm, geom=stray, context='VERTS')
    slivers = []
    for face in bm.faces:
        centre = face.calc_center_median()
        longest = max(edge.calc_length() for edge in face.edges)
        if centre.z < 1.447 and centre.y > -.065 and longest > .007 and 2 * face.calc_area() / longest < .0017:
            slivers.append(face)
    bmesh.ops.delete(bm, geom=slivers, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    print('stray head vertices removed', len(stray), 'sliver faces', len(slivers))
    bm.to_mesh(mesh)
    bm.free()
    mesh.name = 'GEO-Amber-Head'
    head = bpy.data.objects.new(mesh.name, mesh)
    collection.objects.link(head)
    head.vertex_groups.clear()
    head.vertex_groups.new(name='Head').add(list(range(len(mesh.vertices))), 1.0, 'REPLACE')
    bpy.data.objects.remove(full)
    return head


def dress(collection, rig, matrices, high_tree, source, rows, placing, bind, shift, arm_fit):
    """Create the outfit: laid out in the source pose, bound with the body's matrices.

    `placing` are the weights the body was placed with; pieces that lie on the
    body must go back to the bind pose by the same ones, whatever they skin with.
    """
    body = bpy.data.objects['GEO-Amber-Body']
    faces = [list(p.vertices) for p in body.data.polygons]
    queries = amber_outfit.Source(high_tree, BVHTree.FromPolygons(source, faces), source, rows)
    near = KDTree(len(bind))
    for index, point in enumerate(bind):
        near.insert(point, index)
    near.balance()
    made = []
    for name, mesh, weigh in amber_outfit.pieces(queries, amber_landmarks()):
        obj = bpy.data.objects.new('CLO-Amber-' + name, mesh)
        collection.objects.link(obj)
        laid = [v.co.copy() for v in mesh.vertices]
        groups, placed = {}, []
        for index, point in enumerate(laid):
            weights = weigh(point)
            row = quantize(dict(weights) if isinstance(weights, dict) else {b: w for b, w in weights})
            for bone, value in row:
                if bone not in groups:
                    groups[bone] = obj.vertex_groups.new(name=bone)
                groups[bone].add([index], value / 255, 'REPLACE')
            carrier = placing[queries.near.find(point)[1]] if weigh == queries.borrowed else [(b, v / 255)
                                                                                            for b, v in row]
            at = blended(matrices, carrier).inverted() @ point
            at = at + (shift[near.find(at)[1]] if shift else Vector((0, 0, 0)))
            placed.append(arm_fit.move(at, carrier) if arm_fit else at)
        for vertex, point in zip(mesh.vertices, placed):
            vertex.co = point
        obj.shape_key_add(name='Basis')
        key = obj.shape_key_add(name='Amber source pose', from_mix=False)
        for index, point in enumerate(laid):
            key.data[index].co = point
        key.value = 0.0
        made.append(obj)
    final = [v.co.copy() for v in body.data.vertices]
    surface = BVHTree.FromPolygons(final, faces)
    closest = KDTree(len(final))
    for index, point in enumerate(final):
        closest.insert(point, index)
    closest.balance()
    straps = [(name, mesh, None) for name, mesh in amber_outfit.thigh_straps(surface, final)]
    for name, mesh, own in straps + amber_outfit.cowl_wrap():
        obj = bpy.data.objects.new('CLO-Amber-' + name, mesh)
        collection.objects.link(obj)
        groups, laid = {}, []
        for vertex in mesh.vertices:
            row = rows[closest.find(vertex.co)[1]] if own is None else \
                [(b, v / 255) for b, v in quantize(own[vertex.index])]
            for bone, value in row:
                if bone not in groups:
                    groups[bone] = obj.vertex_groups.new(name=bone)
                groups[bone].add([vertex.index], value, 'REPLACE')
            # Where this vertex sits on the high-poly, for painting it.
            laid.append(blended(matrices, row) @ vertex.co)
        obj.shape_key_add(name='Basis')
        key = obj.shape_key_add(name='Amber source pose', from_mix=False)
        for index, point in enumerate(laid):
            key.data[index].co = point
        key.value = 0.0
        made.append(obj)
    for obj in made:
        obj.data.calc_loop_triangles()
    print('outfit pieces', len(made), 'triangles', sum(len(o.data.loop_triangles) for o in made))
    return made


def skin(obj, rig):
    obj.parent = rig
    modifier = obj.modifiers.new('Scout skin', 'ARMATURE')
    modifier.object = rig
    modifier.use_deform_preserve_volume = False  # Civ6-style linear skinning.
    for polygon in obj.data.polygons:
        polygon.use_smooth = True


def bend_test(rig):
    """A loop that works each joint, for judging topology and weights without game clips."""
    def sides(bone, axis, degrees, mirrored=False):
        return [('L' + bone, axis, degrees), ('R' + bone, axis, -degrees if mirrored else degrees)]

    # World axes: X is side to side, Y front to back, Z up. Parents come first.
    poses = ((1, []),
             (30, sides('Arm', 'Y', -75, mirrored=True)),
             (60, sides('Forearm', 'X', -100)),
             (90, sides('Leg', 'X', -70) + sides('Shin', 'X', 100)),
             (120, [('Spine1', 'Z', 18), ('Ribcage', 'Z', 18), ('Neck', 'Z', 12), ('Head', 'Z', 20)]),
             (150, []))
    rig.animation_data_create()
    action = bpy.data.actions.new('关节弯曲测试')
    action.use_fake_user = True
    rig.animation_data.action = action
    moved = list(dict.fromkeys(name for _, turns in poses for name, _, _ in turns))
    for bone in rig.pose.bones:
        bone.rotation_mode = 'QUATERNION'
    for frame, turns in poses:
        for name in moved:
            rig.pose.bones[name].matrix_basis.identity()
        bpy.context.view_layer.update()
        for name, axis, degrees in turns:
            bone = rig.pose.bones[name]
            pivot = bone.head.copy()
            bone.matrix = (Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(degrees), 4, axis)
                           @ Matrix.Translation(-pivot) @ bone.matrix)
            bpy.context.view_layer.update()
        for name in moved:
            rig.pose.bones[name].keyframe_insert('rotation_quaternion', frame=frame)
    scene = bpy.context.scene
    scene.render.fps = 30
    scene.frame_start, scene.frame_end = 1, poses[-1][0]
    scene.frame_set(1)


def tidy(high, keep):
    """Leave the new character, plus the high-poly source in a hidden reference collection."""
    scene = bpy.context.scene
    reference = bpy.data.collections.new('参考高模')
    scene.collection.children.link(reference)
    for collection in list(high.users_collection):
        collection.objects.unlink(high)
    reference.objects.link(high)
    for obj in list(bpy.data.objects):
        if obj is not high and obj.name not in keep.objects:
            bpy.data.objects.remove(obj)
    for collection in list(bpy.data.collections):
        if collection not in (keep, reference):
            bpy.data.collections.remove(collection)
    for text in list(bpy.data.texts):
        bpy.data.texts.remove(text)
    high.hide_viewport = False
    bpy.context.view_layer.layer_collection.children[reference.name].hide_viewport = True
    bpy.data.orphans_purge(do_recursive=True)


def present(body):
    """Open on a solid view with the body's edge loops and the skeleton showing."""
    body.show_wire = body.show_all_edges = True
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type != 'VIEW_3D':
                continue
            space = area.spaces.active
            space.shading.type = 'SOLID'
            space.shading.color_type = 'SINGLE'
            space.shading.single_color = (.62, .56, .52)
            space.overlay.show_extras = space.overlay.show_floor = False
            space.overlay.show_axis_x = space.overlay.show_axis_y = False
            view = space.region_3d
            view.view_perspective = 'ORTHO'
            view.view_rotation = Vector((0, -1, 0)).to_track_quat('Z', 'Y')
            view.view_location = (0, 0, .82)
            view.view_distance = 1.9


def descendants(bone):
    return [bone] + list(bone.children_recursive)


def move_shoulders(rig, rows, bind, half_width, height):
    """Raise the clavicles and bring the shoulder joints in; the arms keep their lengths.

    Returns the per-vertex shift and the new joint heads for the rig.
    """
    bones = rig.data.bones
    shifts, heads = {}, {}
    for side, sign in (('L', 1), ('R', -1)):
        clavicle, arm = bones[side + 'Shoulder'], bones[side + 'Arm']
        raise_clavicle = Vector((0, 0, height - clavicle.head_local.z))
        new_arm = Vector((sign * half_width, arm.head_local.y, height))
        move_arm = new_arm - arm.head_local
        shifts[side] = (clavicle.head_local.x, arm.head_local.x, raise_clavicle, move_arm)
        heads[side + 'Shoulder'] = clavicle.head_local + raise_clavicle
        for bone in descendants(arm):
            heads[bone.name] = bone.head_local + move_arm
    chain = {side: {b.name for b in descendants(bones[side + 'Arm'])} for side in 'LR'}

    initial, fixed = [], []
    for row, point in zip(rows, bind):
        shift = Vector((0, 0, 0))
        arm_weight = 0.0
        for bone, weight in row:
            for side in 'LR':
                start, end, lift, move = shifts[side]
                if bone in chain[side]:
                    shift += move * weight
                    arm_weight += weight
                elif bone == side + 'Shoulder':
                    t = max(0.0, min(1.0, (abs(point.x) - abs(start)) / (abs(end) - abs(start))))
                    shift += lift.lerp(move, t) * weight
        initial.append(shift)
        low = point.z < 1.12
        neck = point.z > 1.375 and abs(point.x) < .09
        fixed.append(arm_weight > .9 or low or neck)
    # Let the chest, back and trapezius follow smoothly.
    links = neighbours(bpy.data.objects['GEO-Amber-Body'].data)
    shift = list(initial)
    for _ in range(40):
        average = [sum((shift[j] for j in links[i]), Vector((0, 0, 0))) / max(1, len(links[i]))
                   for i in range(len(shift))]
        shift = [initial[i] if fixed[i] else shift[i].lerp(average[i], .5) for i in range(len(shift))]
    return shift, heads


def place_joint(rig, heads, joint):
    """Put the shoulder joints inside the body; the clavicles follow, the elbows stay."""
    x, y, z = joint
    for side, sign in (('L', 1), ('R', -1)):
        clavicle = rig.data.bones[side + 'Shoulder'].head_local
        heads[side + 'Arm'] = Vector((sign * x, y, z))
        heads[side + 'Shoulder'] = Vector((clavicle.x, y, z))


def place_hips(rig, heads, depth):
    """Move the hip joints forward or back inside the pelvis."""
    for name in ('LLeg', 'RLeg'):
        head = rig.data.bones[name].head_local
        heads[name] = Vector((head.x, depth, head.z))


def draw_to_child(rig, names, collection):
    """Show these bones reaching their child joint without turning the bones themselves.

    The orientation is part of the bind pose the animations assume, so only the
    drawn shape is aimed at the child.
    """
    mesh = bpy.data.meshes.new('bone shape')
    mesh.from_pydata([(0, 0, 0), (.1, .1, .1), (.1, .1, -.1), (-.1, .1, -.1), (-.1, .1, .1), (0, 1, 0)], [],
                     [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1), (5, 2, 1), (5, 3, 2), (5, 4, 3), (5, 1, 4)])
    shape = bpy.data.objects.new('骨头显示形状', mesh)
    holder = bpy.data.collections.new('骨头显示')
    bpy.context.scene.collection.children.link(holder)
    holder.objects.link(shape)
    bpy.context.view_layer.layer_collection.children[holder.name].exclude = True
    for name in names:
        bone, child = rig.data.bones[name], rig.data.bones[CHAIN[name]]
        reach = bone.matrix_local.to_3x3().inverted() @ (child.head_local - bone.head_local)
        pose = rig.pose.bones[name]
        pose.custom_shape = shape
        pose.use_custom_shape_bone_size = False
        pose.custom_shape_scale_xyz = (reach.length,) * 3
        pose.custom_shape_rotation_euler = Vector((0, 1, 0)).rotation_difference(reach).to_euler()


class ArmFit:
    """Shorter arms and smaller hands, about the mesh's own shoulder, elbow and wrist."""

    def __init__(self, rig, heads, upper, fore, hand):
        self.upper, self.fore, self.hand = upper, fore, hand
        at = lambda name: heads.get(name, rig.data.bones[name].head_local).copy()
        self.sides = {side: (at(side + 'Arm'), at(side + 'Forearm'), at(side + 'Hand')) for side in 'LR'}

    def moved(self, point, bone):
        side = bone.split('_')[1] if bone.startswith('Inven') else bone[0]
        if side not in self.sides:
            return point
        shoulder, elbow, wrist = self.sides[side]
        upper, fore = elbow - shoulder, wrist - elbow
        name = 'Hand' if bone.startswith('Inven') else bone[1:]
        elbow_shift = upper * (self.upper - 1)
        wrist_shift = elbow_shift + fore * (self.fore - 1)
        if name.startswith('Arm'):
            along = max(0.0, min(upper.length, (point - shoulder).dot(upper.normalized())))
            return point + upper.normalized() * along * (self.upper - 1)
        if name.startswith('Forearm'):
            along = max(0.0, (point - elbow).dot(fore.normalized()))
            return point + elbow_shift + fore.normalized() * along * (self.fore - 1)
        if name.startswith(('Hand', 'Finger')):
            return wrist + wrist_shift + (point - wrist) * self.hand
        return point

    def move(self, point, row):
        total = point.copy()
        for bone, weight in row:
            total += (self.moved(point, bone) - point) * weight
        return total


def trim_jaw(mesh):
    """Cut away the lower face that was generated under a scarf, leaving clean edges.

    First the ragged scarf cut along the sides of the jaw, then everything below
    the lower lip, where add_chin builds her own chin.
    """
    bm = bmesh.new()
    bm.from_mesh(mesh)

    def cut(inside, level):
        faces = [face for face in bm.faces if inside(face.calc_center_median())]
        bmesh.ops.delete(bm, geom=faces, context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        edge = [v for v in bm.verts if v.is_boundary and level(v.co) is not None]
        for vertex in edge:
            vertex.co.z = level(vertex.co)
        return len(faces), len(edge)

    sides = cut(lambda c: along_jaw(JAW_CUT, c, .0022),
                lambda c: jaw_height(JAW_CUT, c.x) + .0028 if along_jaw(JAW_CUT, c, .008) else None)
    front = lambda c: c.y < -.10 and abs(c.x) < .036
    below_lip = cut(lambda c: front(c) and c.z < lip_line(c.x),
                    lambda c: lip_line(c.x) if front(c) and c.z < lip_line(c.x) + .0075 else None)
    bm.to_mesh(mesh)
    bm.free()
    print('jaw cut: faces and edge vertices, sides', sides, 'below the lip', below_lip)


def add_chin(head):
    """Her chin and the underside of the jaw, from below the lip round to the neck."""
    trim_jaw(head.data)
    mesh = head.data
    mesh.calc_loop_triangles()
    surface = BVHTree.FromPolygons([v.co for v in mesh.vertices], [list(t.vertices) for t in mesh.loop_triangles])

    def along(line, k):
        i = min(len(line) - 2, int(k))
        return line[i].lerp(line[i + 1], k - i)

    def at_x(line, x):
        for (x0, y0, z0), (x1, y1, z1) in zip(line, line[1:]):
            if abs(x) <= x1:
                t = max(0.0, abs(x) - x0) / (x1 - x0)
                return Vector((x, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t))
        return Vector((math.copysign(line[-1][0], x), line[-1][1], line[-1][2]))

    columns = 21
    front, floor = (0, .26, .52, .78, 1.0), (.34, .70, 1.0)
    grid = [[] for _ in range(len(front) + len(floor))]
    for c in range(columns):
        side = 2 * c / (columns - 1) - 1
        jaw = at_x(JAW, side * JAW[-1][0])
        x = jaw.x
        height = lip_line(x) + .0036
        near = at_x(JAW_CUT, x)
        top = surface.find_nearest(Vector((x, near.y - .006, height + .001)), .016)[0] or near
        top = Vector((x, top.y + .0008, height))  # overlaps just behind the face's edge
        for row, t in enumerate(front):
            point = top.lerp(jaw, t)
            point.y -= .0034 * max(0.0, 1 - side * side) * math.sin(math.pi * t)  # a rounded chin
            grid[row].append(point)
        angle = side * math.radians(105)
        neck = Vector((.0275 * math.sin(angle), -.0710 - .0315 * math.cos(angle), 1.4370 - .0110 * math.cos(angle)))
        for row, t in enumerate(floor):
            point = jaw.lerp(neck, t)
            point.z -= (.0030, .0020, 0)[row] * (1 - .5 * abs(side))
            grid[len(front) + row].append(point)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv = bm.loops.layers.uv.active
    verts = [[bm.verts.new(p) for p in line] for line in grid]
    made = 0
    for r in range(len(grid) - 1):
        under = r >= len(front) - 1
        patch = PATCHES['chinshade' if under else 'chin'][0]
        for c in range(columns - 1):
            face = bm.faces.new((verts[r][c], verts[r][c + 1], verts[r + 1][c + 1], verts[r + 1][c]))
            face.normal_update()
            if (face.normal.z if under else face.normal.y) > 0:
                face.normal_flip()
            for n, loop in enumerate(face.loops):
                loop[uv].uv = (patch[0] + .003 * (n % 2), patch[1] + .003 * (n // 2))
            face.smooth = True
            made += 1
    bm.to_mesh(mesh)
    bm.free()
    # The imported split normals were stored against the old vertex layout; after
    # welding and cutting they dent the lips, so let the geometry give the normals.
    if 'custom_normal' in mesh.attributes:
        mesh.attributes.remove(mesh.attributes['custom_normal'])
    head.vertex_groups['Head'].add(list(range(len(mesh.vertices))), 1.0, 'REPLACE')
    print('chin faces', made, 'custom normals left', mesh.has_custom_normals)


def apply_rig_shoulders(rig, heads):
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    edit = rig.data.edit_bones
    for name, head in heads.items():
        bone = edit[name]
        bone.translate(head - bone.head)
    for bone in edit:
        child = CHAIN.get(bone.name)
        if child and (bone.name in heads or child in heads):
            bone.length = max(.01, (edit[child].head - bone.head).dot(bone.y_axis))
    bpy.ops.object.mode_set(mode='OBJECT')


def animation_offsets(host, heads):
    """How each moved bone's local position changes, in the game's units and axes."""
    _, skeleton = scout_skeleton(host)
    bind = {name: (parent, matrix) for name, parent, matrix in skeleton}
    names = [name for name, _, _ in skeleton]

    def game(matrix, position=None):
        scaled = matrix.copy()
        scaled.translation = (position if position is not None else matrix.translation) * UNIT_SCALE
        return TO_GAME @ scaled @ BONE_AXIS.inverted()

    lines = []
    for name, (parent_index, matrix) in bind.items():
        if parent_index < 0:
            continue
        parent_name = names[parent_index]
        parent = game(bind[parent_name][1], heads.get(parent_name))
        old = (game(bind[parent_name][1]).inverted() @ game(matrix)).translation
        new = (parent.inverted() @ game(matrix, heads.get(name))).translation
        change = new - old
        if change.length > 1e-3:
            lines.append(f'{name} {change.x:.6f} {change.y:.6f} {change.z:.6f}')
    return '\n'.join(lines) + '\n'


def run(host, base, head_source, output, shoulder=None, joint=None, hip=None, arms=None):
    output.mkdir(parents=True, exist_ok=True)
    _, skeleton = scout_skeleton(host)
    high = bpy.data.objects['GEO-Amber-High']
    for collection in bpy.data.collections:
        collection.hide_viewport = False
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    source_mesh = bpy.data.meshes.new_from_object(high.evaluated_get(deps), depsgraph=deps)
    source_mesh.transform(high.matrix_world)
    source_mesh.calc_loop_triangles()
    tree = BVHTree.FromPolygons([v.co for v in source_mesh.vertices],
                                [list(t.vertices) for t in source_mesh.loop_triangles])

    collection = bpy.data.collections.new('琥珀')
    bpy.context.scene.collection.children.link(collection)
    for selected in bpy.context.selected_objects:
        selected.select_set(False)
    rig = connected_rig(collection, skeleton)
    body = import_cn6(base, 'GEO-Amber-Body', collection)
    body.data.name = body.name
    quads_and_subdivide(body)
    rows = vertex_weights(body)
    mesh = body.data

    matrices = pose_matrices(rig)
    skins = [blended(matrices, row) for row in rows]
    bind = [v.co.copy() for v in mesh.vertices]
    posed = [m @ p for m, p in zip(skins, bind)]
    # Hands keep the base shape (clean fingers); the neck ring stays under the scarf.
    hold = []
    for index, row in enumerate(rows):
        hand = sum(w for bone, w in row if 'Finger' in bone or bone.endswith('Hand'))
        neck = smooth(bind[index].z, 1.33, 1.38) if abs(bind[index].x) < .09 else 0
        hold.append(min(1.0, max(smooth(hand, .2, .8), neck)))
    fitted = wrap(mesh, posed, hold, reach(rows, bind), tree)
    back = [m.inverted() @ p for m, p in zip(skins, fitted)]
    back = symmetrize(bind, back)
    for vertex, point in zip(mesh.vertices, back):
        vertex.co = point
    rows = add_neck(body, rows)
    mesh = body.data
    back = [v.co.copy() for v in mesh.vertices]
    skins = [blended(matrices, row) for row in rows]

    # The source pose keeps the same topology in Amber's own pose, for baking her textures.
    source = [m @ point for m, point in zip(skins, back)]
    heads, shift = {}, None
    if shoulder:
        shift, heads = move_shoulders(rig, rows, back, *shoulder)
        for vertex, point, move in zip(mesh.vertices, back, shift):
            vertex.co = point + move
    arm_fit = ArmFit(rig, heads, *arms) if arms else None
    if arm_fit:
        for vertex, row in zip(mesh.vertices, rows):
            vertex.co = arm_fit.move(vertex.co, row)
    body.shape_key_add(name='Basis')
    source_key = body.shape_key_add(name='Amber source pose', from_mix=False)
    for index, point in enumerate(source):
        source_key.data[index].co = point
    source_key.value = 0.0
    placing = rows
    rows = follow_thighs(body, rows, rig.data.bones['LLeg'].head_local.copy())

    head = extract_head(head_source, collection, rig)
    add_chin(head)
    clothes = dress(collection, rig, matrices, tree, source, rows, placing, back, shift, arm_fit)
    for obj in (body, head, *clothes):
        skin(obj, rig)
    if joint:
        place_joint(rig, heads, joint)
    if hip is not None:
        place_hips(rig, heads, hip)
    if arm_fit:
        for side in 'LR':
            for bone in rig.data.bones[side + 'Arm'].children_recursive:
                heads[bone.name] = arm_fit.moved(heads.get(bone.name, bone.head_local).copy(), bone.name)
    if heads:
        apply_rig_shoulders(rig, heads)
        (output / 'shoulder-offsets.txt').write_text(animation_offsets(host, heads), encoding='utf-8')

    bpy.data.meshes.remove(source_mesh)
    tidy(high, collection)
    sides = {}
    for polygon in mesh.polygons:
        sides[len(polygon.vertices)] = sides.get(len(polygon.vertices), 0) + 1
    moved = (['LArm', 'RArm'] if joint else []) + (['LLeg', 'RLeg'] if hip is not None else [])
    if moved:
        draw_to_child(rig, moved, collection)
    bend_test(rig)
    present(body)
    for obj in collection.objects:
        obj.select_set(False)
    bpy.context.view_layer.objects.active = rig
    notes = bpy.data.texts.new('琥珀身体 - 说明')
    notes.write("""GEO-Amber-Body：游戏女性身体的拓扑和权重，套成琥珀的身形。GEO-Amber-Head：原来的头。
RIG-Amber-Scout：游戏的 55 根骨架。肩关节已往里往上挪；游戏动作自带关节位置，要用 tools/shift_animations.py 生成的副本。
空格键播放“关节弯曲测试”：抬臂、屈肘、下蹲、扭身。
Armature > Bone Collections 里可以打开扭转骨和引擎辅助骨。
Body 的形态键 Amber source pose = 原始高模的姿势，烘贴图用。
""")
    check = bmesh.new()
    check.from_mesh(mesh)
    print('open edges', sum(e.is_boundary for e in check.edges),
          'non-manifold', sum(not e.is_manifold and not e.is_boundary for e in check.edges),
          'inconsistent normals', sum(e.is_manifold and not e.is_contiguous for e in check.edges))
    check.free()
    mesh.calc_loop_triangles()
    head.data.calc_loop_triangles()
    print('body vertices', len(mesh.vertices), 'faces', sides, 'triangles', len(mesh.loop_triangles),
          'bones used', len({bone for row in rows for bone, _ in row}))
    print('head vertices', len(head.data.vertices), 'triangles', len(head.data.loop_triangles))
    # Shown in the window's top bar, so an out-of-date window is easy to tell apart.
    shoulder_at, hip_at = rig.data.bones['LArm'].head_local, rig.data.bones['LLeg'].head_local
    elbow_at, wrist_at = rig.data.bones['LForearm'].head_local, rig.data.bones['LHand'].head_local
    bpy.context.scene.name = (f'上臂{(elbow_at - shoulder_at).length * 100:.0f} 前臂{(wrist_at - elbow_at).length * 100:.0f} '
                              f'肩±{shoulder_at.x * 100:.1f} 髋{-hip_at.y * 100:.1f}')
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output / 'amber-body.blend'))
    (output / '打开新身体.cmd').write_text(
        f"""@start "" "{bpy.app.binary_path}" "%~dp0amber-body.blend"
""", encoding='utf-8')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('paths', nargs=4, type=Path)
    parser.add_argument('--shoulder', nargs=2, type=float, metavar=('HALF_WIDTH', 'HEIGHT'))
    parser.add_argument('--joint', nargs=3, type=float, metavar=('X', 'Y', 'Z'))
    parser.add_argument('--hip', type=float, metavar='Y')
    parser.add_argument('--arms', nargs=3, type=float, metavar=('UPPER', 'FORE', 'HAND'))
    options = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
    run(*(path.resolve() for path in options.paths), shoulder=options.shoulder, joint=options.joint,
        hip=options.hip, arms=options.arms)
