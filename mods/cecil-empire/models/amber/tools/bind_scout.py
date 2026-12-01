"""Fit Amber to the SDK Scout bind pose without changing the host skeleton."""

from collections import Counter
import json
import math
from pathlib import Path
import shlex
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from inspect_amber import point_at


UNIT_SCALE = 83.5
ASSET = 'TSOD_CE_Amber'
TO_GAME = Matrix.Rotation(math.pi / 2, 4, 'Z')
# Granny's child direction is local X. Blender draws bones along local Y.
BONE_AXIS = Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))
CLIPS = ('Missionary_IdleA', 'UnitMedium_BreathingA', 'Scout_Run', 'Scout_AttackE', 'Scout_DeathB')


def smooth(value, low, high):
    t = max(0, min(1, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def matrix(values):
    return Matrix(tuple(tuple(values[i:i + 4]) for i in range(0, 16, 4))).transposed()


def scene_bone(game):
    local = TO_GAME.inverted() @ game @ BONE_AXIS
    local.translation /= UNIT_SCALE
    return local


def scout_skeleton(path):
    lines = path.read_text(encoding='utf-8').split('meshes:', 1)[0].splitlines()
    skeleton = []
    for row in lines[2:]:
        number, name, parent, *raw = shlex.split(row)
        index = int(number)
        assert index == len(skeleton)
        bind = matrix([float(value) for value in raw[7:23]]).inverted()
        skeleton.append((name, int(parent), scene_bone(bind)))
    assert skeleton[0][0] == 'Root' and len(skeleton) == 55
    return lines[1:], skeleton


def amber_landmarks():
    """Joint centers in the Blender source, following its asymmetrical T pose."""
    centers = {
        'Pelvis': (0, .042, .798), 'Spine1': (0, .032, .954),
        'Ribcage': (0, .033, 1.077), 'Neck': (0, .043, 1.376),
        'Head': (0, .007, 1.443),
    }
    for side, sign, shin_x, foot_x, elbow_y, wrist_y, fingertip_y in (
        ('L', 1, .109, .106, -.151, -.371, -.479),
        ('R', -1, .115, .097, -.083, -.220, -.312),
    ):
        centers.update({
            side + 'Shoulder': (sign * .035, .033, 1.325),
            side + 'Arm': (sign * .155, .016 if sign < 0 else .020, 1.327),
            side + 'Forearm': (sign * .333, elbow_y, 1.321),
            side + 'Hand': (sign * .530, wrist_y, 1.326),
            side + 'Fingertip': (sign * .653, fingertip_y, 1.329),
            side + 'Leg': (sign * .096, .045, .777),
            side + 'Shin': (sign * shin_x, .041, .468),
            side + 'Foot': (sign * foot_x, .052, .101),
            side + 'Toe1': (sign * foot_x, -.062, .023),
        })
    return {name: Vector(point) for name, point in centers.items()}


def fit_transforms(skeleton):
    source = amber_landmarks()
    target = {name: bind.translation.copy() for name, _, bind in skeleton}
    transforms = {}
    for name in ('Pelvis', 'Spine1', 'Ribcage', 'Neck', 'Head'):
        transforms[name] = (source[name], target[name], None, None, 1)
    for side in ('L', 'R'):
        target[side + 'Fingertip'] = (target[side + 'Finger32'] + target[side + 'Finger22']) / 2
        for start, end in (('Shoulder', 'Arm'), ('Arm', 'Forearm'), ('Forearm', 'Hand'),
                           ('Hand', 'Fingertip'), ('Leg', 'Shin'), ('Shin', 'Foot'), ('Foot', 'Toe1')):
            start, end = side + start, side + end
            origin = source[start]
            before = source[end] - origin
            after = target[end] - target[start]
            rotation = before.rotation_difference(after)
            length_ratio = after.length / before.length
            transforms[start] = (origin, target[start], before.normalized(), rotation, length_ratio)
    return transforms


def fit_point(point, transform):
    origin, target, direction, rotation, stretch = transform
    offset = point - origin
    if rotation is None:
        return target + offset
    return target + rotation @ (offset + direction * (offset.dot(direction) * (stretch - 1)))


def transition(value, markers):
    result = {}
    previous = 1.0
    for name, low, high in markers:
        next_weight = smooth(value, low, high)
        result[name] = previous - next_weight
        previous = next_weight
    return result, previous


def weights_at(point):
    x, y, z = point
    width = abs(x)
    side = 'L' if x >= 0 else 'R'
    if z < .79:
        sections, pelvis = transition(z, (
            (side + 'Foot', .082, .147), (side + 'Shin', .419, .530),
            (side + 'Leg', .679, .790),
        ))
        # Back-facing cloth follows the hip. Fade the leg influence to zero
        # where the cloth crosses the centerline between both legs.
        behind = smooth(y, .087, .169) * smooth(z, .30, .42)
        center = 1 - smooth(width, .006, .080)
        hang = behind * (.65 + .35*center)
        hang = 1 - (1-hang)*(1-center*smooth(z,.46,.59))
        sections = {name: w * (1 - hang) for name, w in sections.items()}
        sections['Pelvis'] = pelvis * (1 - hang) + hang
        return sections
    torso, head = transition(z, (
        ('Pelvis', .862, .986), ('Spine1', .980, 1.097),
        ('Ribcage', 1.280, 1.375), ('Neck', 1.358, 1.427),
    ))
    torso['Head'] = head
    if z > 1.15 and width > .100 and z < 1.455:
        arm, hand = transition(width, (
            ('Ribcage', .105, .153), (side + 'Shoulder', .137, .211),
            (side + 'Arm', .303, .362), (side + 'Forearm', .497, .555),
        ))
        arm[side + 'Hand'] = hand
        upper_arm = smooth(width, .165, .239)
        shoulder_height = smooth(z, 1.15, 1.245) * (1-smooth(z,1.389,1.455))
        amount = smooth(width, .100, .190) * (shoulder_height + upper_arm*(1-shoulder_height))
        return {name: torso.get(name, 0)*(1-amount) + arm.get(name, 0)*amount
                for name in dict.fromkeys((*torso, *arm))}
    return torso


def quantize(weights):
    largest = sorted(((name, max(0.0, w)) for name, w in weights.items() if w > .001),
                     key=lambda pair: -pair[1])[:4]
    total = sum(w for _, w in largest)
    planned = [(name, w * 255 / total) for name, w in largest]
    values = [(name, int(w)) for name, w in planned]
    pending = 255 - sum(w for _, w in values)
    priority = sorted(range(len(values)), key=lambda i: values[i][1] - planned[i][1])
    for i in priority[:pending]:
        values[i] = (values[i][0], values[i][1] + 1)
    return [(name, w) for name, w in values if w]


def create_armature(collection, skeleton):
    data = bpy.data.armatures.new('Firaxis Scout - 55 bone bind')
    rig = bpy.data.objects.new('RIG-Amber-Scout', data)
    collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    rig.show_in_front = True
    rig.hide_render = True
    bpy.ops.object.mode_set(mode='EDIT')
    bones = []
    for name, parent, bind in skeleton:
        bone = data.edit_bones.new(name)
        bone.head = bind.translation
        bone.tail = bone.head + bind.to_3x3().col[1] * (.09 if name == 'Head' else .065)
        bone.matrix = bind
        if parent >= 0:
            bone.parent = bones[parent]
        bones.append(bone)
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.data.display_type = 'STICK'
    return rig


def bind_mesh(obj, rig, skeleton):
    transforms = fit_transforms(skeleton)
    groups = {name: obj.vertex_groups.new(name=name) for name in transforms}
    histogram = Counter()
    weights = []
    rebuilt_head = obj.data.attributes.get('Amber rebuilt head')
    for vertex in obj.data.vertices:
        src = vertex.co.copy()
        row = [('Head', 255)] if rebuilt_head and rebuilt_head.data[vertex.index].value else quantize(weights_at(src))
        fit = Vector((0, 0, 0))
        assert sum(w for _, w in row) == 255
        for name, weight in row:
            influence = weight / 255
            fit += fit_point(src, transforms[name]) * influence
            groups[name].add([vertex.index], influence, 'REPLACE')
        vertex.co = fit
        weights.append(row)
        histogram[len(row)] += 1
    obj.data.update()
    mod = obj.modifiers.new('Scout skin', 'ARMATURE')
    mod.object = rig
    mod.use_deform_preserve_volume = False  # Civ6-style linear skinning.
    obj.parent = rig
    return weights, dict(histogram)


def export_cn6(obj, header, skeleton, weights, target):
    mesh = obj.data
    mesh.calc_tangents(uvmap='UVMap')
    mesh.calc_loop_triangles()
    uv = mesh.uv_layers['UVMap'].uv
    names = {name: index for index, (name, _, _) in enumerate(skeleton)}
    vertex_rows, triangles, index_lookup = [], [], {}
    for tri in mesh.loop_triangles:
        ids = []
        for corner in tri.loops:
            loop = mesh.loops[corner]
            v = loop.vertex_index
            p = TO_GAME.to_3x3() @ (mesh.vertices[v].co * UNIT_SCALE)
            n = (TO_GAME.to_3x3() @ mesh.corner_normals[corner].vector).normalized()
            tangent = (TO_GAME.to_3x3() @ loop.tangent).normalized()
            if tangent.length < .1 or abs(tangent.dot(n)) > .004:
                tangent = n.cross(Vector((0, 0, 1) if abs(n.z) < .9 else (0, 1, 0))).normalized()
            bitangent = n.cross(tangent) * (loop.bitangent_sign or 1)
            coords = (uv[corner].vector.x, 1 - uv[corner].vector.y)
            attributes = tuple(round(a, 8) for a in (*p, *n, *tangent, *bitangent, *coords, *coords, 0, 0))
            packed = tuple(names[name] for name, _ in weights[v])
            raw_weights = tuple(w for _, w in weights[v])
            pad = (0,) * (8 - len(packed))
            record = (attributes, packed + pad, raw_weights + pad)
            if record not in index_lookup:
                index_lookup[record] = len(vertex_rows)
                vertex_rows.append(' '.join(f'{a:.8f}' for a in attributes) + ' '
                                   + ' '.join(str(i) for i in (*record[1], *record[2])))
            ids.append(index_lookup[record])
        triangles.append(' '.join(str(n) for n in (*ids, 0)))
    assert len(vertex_rows) < 65536
    target.write_text('\n'.join(('// Amber fitted to Firaxis Scout', *header, 'meshes:1', f'mesh:"{ASSET}"',
                                 'materials', f'"{ASSET}"', 'vertices', *vertex_rows, 'triangles',
                                 *triangles, 'end', '')), encoding='ascii')
    return {'vertices': len(vertex_rows), 'triangles': len(triangles),
            'deform_bones': sorted({name for row in weights for name, _ in row})}


def load_animation(rig, path, skeleton):
    rows = path.read_text(encoding='ascii').splitlines()
    frames = int(rows[2].split(':')[1])
    assert len(rows) == 7 + len(skeleton) * (frames + 1)
    keys = {}
    for start in range(7, len(rows), frames + 1):
        keys[rows[start]] = [scene_bone(matrix(list(map(float, line.split()))))
                             for line in rows[start + 1:start + 1 + frames]]
    name = path.name.split('__')[0]
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = action
    rest = [(n, i, rig.data.bones[n].matrix_local.copy()) for n, i, _ in skeleton]
    rest_inverse = [(rest[parent][2].inverted() @ bind if parent >= 0 else bind).inverted()
                    for _, parent, bind in rest]
    quaternions = {}
    for frame in range(frames):
        for index, (name, parent, _) in enumerate(rest):
            parent_space = keys[rest[parent][0]][frame].inverted() @ keys[name][frame] if parent >= 0 else keys[name][frame]
            p = rig.pose.bones[name]
            p.rotation_mode = 'QUATERNION'
            location, rotation, scale = (rest_inverse[index] @ parent_space).decompose()
            if name in quaternions:
                rotation.make_compatible(quaternions[name])
            quaternions[name] = rotation.copy()
            p.location, p.rotation_quaternion, p.scale = location, rotation, scale
            for channel in ('location', 'rotation_quaternion', 'scale'):
                p.keyframe_insert(data_path=channel, frame=frame + 1, group=p.name)
    bpy.context.scene.frame_set(1)
    expected = keys['LHand'][0]
    delta = (rig.pose.bones['LHand'].matrix.translation - expected.translation).length
    assert delta < .0005, (action.name, delta)
    return action, frames


def preview(scene, rig, obj, action, frame, camera, target, direction=(.70, -1, .26)):
    rig.animation_data.action = action
    scene.frame_set(frame)
    deps = bpy.context.evaluated_depsgraph_get()
    evaluated = obj.evaluated_get(deps)
    points = [evaluated.matrix_world @ Vector(co) for co in evaluated.bound_box]
    center = Vector([(min(p[i] for p in points) + max(p[i] for p in points)) / 2 for i in range(3)])
    camera.location = center + 4.2 * Vector(direction).normalized()
    camera.data.ortho_scale = 2.10
    point_at(camera, center)
    scene.camera = camera
    scene.render.filepath = str(target)
    bpy.ops.render.render(write_still=True)


def run(host, directory):
    directory.mkdir(parents=True, exist_ok=True)
    header, skeleton = scout_skeleton(host)
    source = bpy.data.objects['GEO-Amber-Unit']
    collection = bpy.data.collections.new('COL_Amber_Scout')
    scene = bpy.context.scene
    scene.collection.children.link(collection)
    obj = source.copy()
    obj.data = source.data.copy()
    obj.name, obj.data.name = 'GEO-Amber-Scout', ASSET
    collection.objects.link(obj)
    for source_collection in source.users_collection:
        source_collection.hide_viewport = source_collection.hide_render = True
    for selected in bpy.context.selected_objects:
        selected.select_set(False)
    rig = create_armature(collection, skeleton)
    weights, histogram = bind_mesh(obj, rig, skeleton)
    info = export_cn6(obj, header, skeleton, weights, directory / f'{ASSET}.cn6')
    native_dir = host.parent
    actions = {clip: load_animation(rig, next(native_dir.glob(f'{clip}__*.na2')), skeleton) for clip in CLIPS}
    scene.render.fps = 30
    scene.render.resolution_x = scene.render.resolution_y = 720
    scene.frame_start = 1
    camera = bpy.data.objects['CAM-hero']
    report = {'host_bones': len(skeleton), 'host_bind_units_per_preview_meter': UNIT_SCALE,
              'weight_influence_histogram': histogram, 'quantized_weight_sum': 255, **info,
              'clips': {name: frames for name, (_, frames) in actions.items()},
              'bounds_scene': [list(Vector(tuple(fn(v.co[i] for v in obj.data.vertices) for i in range(3))))
                               for fn in (min, max)]}
    (directory / 'scout-bind-check.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    base_dir = directory.parent
    reviewed = directory / 'review'
    reviewed.mkdir(exist_ok=True)
    idle = actions['Missionary_IdleA'][0]
    for name, clip, frame in (('bind', None, 1), ('idle', 'Missionary_IdleA', 1),
                              ('run', 'Scout_Run', 8), ('attack', 'Scout_AttackE', 16),
                              ('death', 'Scout_DeathB', 17)):
        if clip is None:
            rig.data.pose_position = 'REST'
        preview(scene, rig, obj, actions[clip][0] if clip else idle, frame, camera, reviewed / f'{name}.png')
        rig.data.pose_position = 'POSE'
    rig.animation_data.action = actions['UnitMedium_BreathingA'][0]
    scene.frame_end = actions['UnitMedium_BreathingA'][1]
    scene.frame_set(1)
    camera.location = Vector((.7, -1., .26)).normalized() * 4.2 + Vector((0, -.06, .82))
    camera.data.ortho_scale = 1.85
    point_at(camera, (0, -.06, .82))
    scene.render.filepath = '//amber-scout-pose.png'
    obj['Asset'] = 'UNIT_TSOD_SCOUT_AMBER'
    obj['Stage'] = 'Scout SDK bind fit and sampled official animation previews'
    obj['Runtime model units per m'] = UNIT_SCALE
    rig['Animation'] = 'Local SDK samples for preview. The game uses the original Scout animation names.'
    notes = bpy.data.texts.new('Amber - Scout rig guide')
    notes.write('Scout_Root skeleton from the locally installed Civilization VI SDK.\n'
                'Runtime coordinates are Z-up, forward +X. Preview coordinates remain Z-up, forward -Y.\n'
                'The rig preview uses linear skinning. Head vertices are kept rigid to Head.\n'
                'Choose an action in the Action Editor for idle, breathing, run, attack, and death.\n'
                'The original modeling mesh remains available in COL_Geo.\n')
    bpy.context.view_layer.objects.active = obj
    rig.select_set(False)
    obj.select_set(True)
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(base_dir / 'amber-scout-rig.blend'))


if __name__ == '__main__':
    run(*(Path(arg).resolve() for arg in sys.argv[sys.argv.index('--') + 1:]))
