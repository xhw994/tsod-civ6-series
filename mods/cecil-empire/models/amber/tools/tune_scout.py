"""Make an editable Blender review of Amber's hand proportions and idle poses."""

import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bind_scout import load_animation, scout_skeleton, smooth
from inspect_amber import camera


def arm_controls(mesh, rig):
    basis = mesh.shape_key_add(name='Basis')
    report = {}
    bones = rig.data.bones
    for side, label in (('L', 'Left'), ('R', 'Right')):
        elbow, wrist = (bones[side + name].head_local for name in ('Forearm', 'Hand'))
        fingers = (bones[side + 'Finger32'].head_local + bones[side + 'Finger22'].head_local) / 2
        hand_axis = (fingers - wrist).normalized()
        forearm_axis = (wrist - elbow).normalized()
        forearm_length = (wrist - elbow).length
        hand_group = mesh.vertex_groups[side + 'Hand'].index
        forearm_group = mesh.vertex_groups[side + 'Forearm'].index
        hand = mesh.shape_key_add(name=f'{label} hand length', from_mix=False)
        cuff = mesh.shape_key_add(name=f'{label} forearm volume', from_mix=False)
        cuff.slider_min = -1.0
        hand.value = cuff.value = 0.0  # Blender 5.3 adds keys at full strength
        reach = 0.0
        for vertex in mesh.data.vertices:
            co = basis.data[vertex.index].co
            groups = {entry.group: entry.weight for entry in vertex.groups}
            hand_weight = groups.get(hand_group, 0)
            forearm_weight = groups.get(forearm_group, 0)
            distance = (co - wrist).dot(hand_axis)
            if hand_weight >= .8:
                reach = max(reach, distance)
            if distance > 0 and hand_weight:
                amount = smooth(distance, .010, .060) * hand_weight
                hand.data[vertex.index].co = co - (co - wrist) * (.18 * amount)
            if forearm_weight:
                along = (co - elbow).dot(forearm_axis)
                t = along / forearm_length
                fade = smooth(t, .08, .30) * (1 - smooth(t, .72, .98))
                radial = co - (elbow + along * forearm_axis)
                cuff.data[vertex.index].co = co + radial * (.18 * fade * forearm_weight)
        report[label] = {'wrist_to_mesh_tip_m': reach, 'elbow_to_wrist_m': forearm_length}
    return report


def select_action(scene, rig, name):
    action = bpy.data.actions[name]
    rig.animation_data.action = action
    scene.frame_start, scene.frame_end = map(int, action.frame_range)
    scene.frame_set(scene.frame_start)


def review(host, output):
    output.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    mesh = bpy.data.objects['GEO-Amber-Scout']
    rig = mesh.parent
    _, skeleton = scout_skeleton(host)
    stats = arm_controls(mesh, rig)
    scene.camera = camera('Amber review camera', Vector((0, -.02, .81)), (.7, -1, .52), 1.74)
    scene.render.resolution_x = scene.render.resolution_y = 570
    clips = ('Missionary_IdleA', 'Missionary_IdleB', 'Missionary_IdleC', 'Missionary_IdleD',
             'UnitMedium_BreathingA', 'Scout_IdleA', 'Scout_BreathingA', 'Scout_BreathingB',
             'Scout_BreathingC', 'Scout_Run')
    report = {'proportions': stats, 'poses': {}}
    for name in clips:
        if not bpy.data.actions.get(name):
            load_animation(rig, next(host.parent.glob(f'{name}__*.na2')), skeleton)
        select_action(scene, rig, name)
        # Find the pose in each clip that most closely matches the extended
        # arm symptom, using shoulder-to-wrist lateral reach.
        reach = []
        for frame in range(scene.frame_start, scene.frame_end + 1):
            scene.frame_set(frame)
            bones = rig.pose.bones
            offsets = [(bones[side + 'Hand'].head - bones[side + 'Arm'].head).x
                       for side in ('L', 'R')]
            reach.append((max(map(abs, offsets)), frame))
        length, frame = max(reach)
        report['poses'][name] = {'lateral_reach_m': length, 'frame': frame}
        scene.frame_set(frame)
        scene.render.filepath = str(output / f'{name}.png')
        bpy.ops.render.render(write_still=True)
    (output / 'pose-review.json').write_text(json.dumps(report, indent=2), encoding='utf-8')

    # Both saved views use an identical camera and pose for comparison.
    select_action(scene, rig, 'Missionary_IdleB')
    scene.frame_set(report['poses']['Missionary_IdleB']['frame'])
    scene.render.filepath = str(output / 'hands-baseline.png')
    bpy.ops.render.render(write_still=True)
    for side in ('Left', 'Right'):
        mesh.data.shape_keys.key_blocks[f'{side} hand length'].value = .70
        mesh.data.shape_keys.key_blocks[f'{side} forearm volume'].value = .25
    bpy.context.view_layer.update()
    scene.render.filepath = str(output / 'hands-adjusted.png')
    bpy.ops.render.render(write_still=True)
    select_action(scene, rig, 'Missionary_IdleA')
    scene.render.filepath = '//amber-preview.png'
    mesh.active_shape_key_index = 1
    bpy.context.view_layer.objects.active = mesh
    mesh.select_set(True)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'PROPERTIES':
                area.spaces.active.context = 'DATA'
            if area.type == 'VIEW_3D':
                space = area.spaces.active
                space.region_3d.view_perspective = 'CAMERA'
                space.shading.type = 'SOLID'
                space.shading.color_type = 'TEXTURE'
                space.overlay.show_overlays = False
    guide = bpy.data.texts.new('Amber - adjustments')
    guide.write(
        'GEO-Amber-Scout > Object Data > Shape Keys. Each side has independent sliders.\n'
        'Hand length: 0 = installed mesh, 1 = shorter fingertips; the wrist stays in place.\n'
        'Forearm volume: negative narrows, positive adds volume between elbow and cuff.\n'
        'Select RIG-Amber-Scout and use Action Editor to compare the Scout and Missionary poses.\n'
        'Select a pose bone in Pose Mode or use Weight Paint on the mesh for weight changes.\n'
        'These Shape Keys are for review. Apply the selected proportions to export to Civ VI.\n'
    )
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output / 'amber-tuning.blend'))


if __name__ == '__main__':
    review(*(Path(arg).resolve() for arg in sys.argv[sys.argv.index('--') + 1:]))
