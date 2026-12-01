"""Blender viewer for Amber: every animation bound to her unit, played from the exported game files.

The mesh, skeleton and weights come from the exported model file (read back as
CN6), the colour from the shipped texture, and each clip is sampled from the
project's own copy on her skeleton, so this is what the game is given.

Build:  blender --background --factory-startup --python viewer.py -- build
Open:   blender <viewer/amber-viewer.blend> --python viewer.py
Check:  blender <viewer/amber-viewer.blend> --python viewer.py -- check <screenshot.png>

Build needs export_game.py to have run (body-v2/game/) and the src/ art in place.
"""

import json
import math
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET

import blf
import bpy
from mathutils import Euler, Vector


def _load_paths():
    import sys
    from pathlib import Path
    here = Path(__file__).resolve()
    for parent in here.parents:
        if (parent / "AGENTS.md").is_file() and (parent / "tools" / "paths.py").is_file():
            tool = str(parent / "tools")
            if tool not in sys.path:
                sys.path.insert(0, tool)
            import paths
            return paths
    raise SystemExit("series repo not found")


paths = _load_paths()


TOOLS = Path(__file__).resolve().parent
AMBER = TOOLS.parent
REPO = AMBER.parents[1]
BODY = AMBER / 'body-v2'
VIEWER = AMBER / 'viewer'
MODEL = BODY / 'game' / 'fgx' / 'TSOD_CE_Amber.fgx'
ASSET = REPO / 'src' / 'Assets' / 'TSOD_CE_Amber.ast'
ANIMATIONS = REPO / 'src' / 'Animations'
ALBEDO = REPO / 'src' / 'Textures' / 'TSOD_CE_Amber_a.dds'
SAMPLER = AMBER / 'civ6' / '_local' / 'SampleScoutAnimation.exe'
CIVNEXUS = AMBER / 'civnexus6' / 'bin' / 'Release' / 'CivNexus6.exe'
BLENDER = paths.blender()
PREFIX = 'TSOD_CE_Amber_'
sys.path.insert(0, str(TOOLS))

# (animation, button label, group, kind)
# loop: repeats; once: plays, then holds the last frame; pose: a still frame
STAND, MOVE, FIGHT, HURT, SPARE = '站立', '移动', '战斗', '受击和阵亡', '备选待机（游戏没在用）'
CLIPS = [
    ('Missionary_IdleA', '待机 A', STAND, 'pose'),
    ('Missionary_IdleB', '待机 B / 出场 / 胜利', STAND, 'pose'),
    ('Missionary_IdleC', '待机 C', STAND, 'pose'),
    ('Missionary_IdleD', '待机 D', STAND, 'pose'),
    ('UnitMedium_BreathingA', '呼吸', STAND, 'loop'),
    ('Scout_Run', '跑', MOVE, 'loop'),
    ('Scout_Jog', '前进', MOVE, 'loop'),
    ('Scout_StrafeBackA', '后退', MOVE, 'loop'),
    ('Scout_RunStopA', '停步 A', MOVE, 'once'),
    ('Scout_RunStopB', '停步 B', MOVE, 'once'),
    ('Scout_RunStopC', '停步 C', MOVE, 'once'),
    ('Scout_RunStopD', '停步 D', MOVE, 'once'),
    ('Scout_AttackE', '攻击', FIGHT, 'once'),
    ('Scout_AttackD', '英雄动作', FIGHT, 'once'),
    ('Scout_FortifyA', '备战待机 A', FIGHT, 'pose'),
    ('Scout_FortifyB', '备战待机 B', FIGHT, 'pose'),
    ('Scout_FortifyC', '备战待机 C', FIGHT, 'pose'),
    ('Scout_FortifyD', '备战待机 D', FIGHT, 'pose'),
    ('Scout_DodgeBack', '闪避', HURT, 'once'),
    ('Scout_Duck', '受击', HURT, 'once'),
    ('Scout_BraceA', '受远程攻击 A', HURT, 'pose'),
    ('Scout_BraceB', '受远程攻击 B', HURT, 'pose'),
    ('Scout_BraceC', '受远程攻击 C / D', HURT, 'pose'),
    ('Scout_DeathB', '阵亡', HURT, 'once'),
    ('Scout_IdleA', '侦察兵待机 A', SPARE, 'pose'),
    ('Scout_IdleB', '侦察兵待机 B', SPARE, 'pose'),
    ('Scout_IdleC', '侦察兵待机 C', SPARE, 'pose'),
    ('Scout_IdleD', '侦察兵待机 D', SPARE, 'pose'),
    ('Scout_BreathingA', '侦察兵呼吸 A', SPARE, 'loop'),
    ('Scout_BreathingB', '侦察兵呼吸 B', SPARE, 'loop'),
    ('Scout_BreathingC', '侦察兵呼吸 C', SPARE, 'loop'),
]
VIEWS = {'FRONT': ('正面', (90, 0, 0)), 'SIDE': ('侧面', (90, 0, 90)), 'BACK': ('背面', (90, 0, 180)),
         'MAP': ('游戏俯角', (50, 0, 25))}


def bound_slots():
    """Which of the unit's slots play each animation, from the asset the mod ships."""
    slots = {}
    for element in ET.parse(ASSET).getroot().iter('Element'):
        slot, animation = element.find('m_SlotName'), element.find('m_AnimationName')
        if slot is not None and animation is not None and animation.get('text'):
            slots.setdefault(animation.get('text')[len(PREFIX):], []).append(slot.get('text'))
    return slots


def sample():
    """Sample every clip on her model file: the bound ones from src/, the spares from body-v2/anim/."""
    folder = VIEWER / 'samples'
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    slots = bound_slots()
    missing = set(slots) - {name for name, *_ in CLIPS}
    assert not missing, f'the asset binds clips the viewer does not list: {missing}'
    files = {}
    for name, _, group, _ in CLIPS:
        source = ANIMATIONS / f'{PREFIX}{name}.fgx' if name in slots else BODY / 'anim' / f'{name}.fgx'
        assert (name in slots) == (group != SPARE), name
        files[name] = folder / source.name
        shutil.copy(source, files[name])
    subprocess.run([str(SAMPLER), str(CIVNEXUS), str(MODEL)] + [str(f) for f in files.values()], check=True,
                   capture_output=True)
    return {name: next(folder.glob(f'{path.stem}__*.na2')) for name, path in files.items()}, slots


def game_albedo():
    """The color texture exactly as the mod ships it (uncompressed RGBA DDS, top row first)."""
    import numpy as np
    raw = ALBEDO.read_bytes()
    height, width = (int.from_bytes(raw[at:at + 4], 'little') for at in (12, 16))
    pixels = np.frombuffer(raw, np.uint8, width * height * 4, 128).reshape((height, width, 4))[::-1]
    image = bpy.data.images.new(f'game albedo {width}', width, height, alpha=True)
    image.pixels.foreach_set((pixels.astype(np.float32) / 255).ravel())
    image.pack()
    return image


def game_mesh(rig, names):
    """The exported model file's mesh, with its own normals and weights."""
    from bind_scout import TO_GAME, UNIT_SCALE
    rows = MODEL.with_suffix('.cn6').read_text(encoding='utf-8', errors='replace').splitlines()
    start = rows.index('vertices') + 1
    end = rows.index('triangles', start)
    back = TO_GAME.inverted().to_3x3()
    points, normals, uvs, weights = [], [], [], []
    for row in rows[start:end]:
        fields = row.split()
        points.append(back @ Vector(map(float, fields[:3])) / UNIT_SCALE)
        normals.append(back @ Vector(map(float, fields[3:6])))
        uvs.append((float(fields[12]), 1 - float(fields[13])))
        weights.append([(names[int(a)], int(b) / 255) for a, b in zip(fields[-16:-8], fields[-8:]) if int(b)])
    faces = []
    for row in rows[end + 1:]:
        if not row or not row[0].isdigit():
            break
        faces.append(tuple(map(int, row.split()[:3])))
    mesh = bpy.data.meshes.new('GEO-Amber-Game')
    mesh.from_pydata(points, [], faces)
    layer = mesh.uv_layers.new(name='UVMap')
    for loop in mesh.loops:
        layer.uv[loop.index].vector = uvs[loop.vertex_index]
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    mesh.normals_split_custom_set_from_vertices(normals)
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    groups = {}
    for vertex, row in enumerate(weights):
        for bone, weight in row:
            if bone not in groups:
                groups[bone] = obj.vertex_groups.new(name=bone)
            groups[bone].add([vertex], weight, 'REPLACE')
    modifier = obj.modifiers.new('skin', 'ARMATURE')
    modifier.object = rig
    modifier.use_deform_preserve_volume = False  # Civ6-style linear skinning.
    obj.parent = rig
    material = bpy.data.materials.new('Amber (game)')
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Roughness'].default_value = .7
    texture = nodes.new('ShaderNodeTexImage')
    texture.image = game_albedo()
    material.node_tree.links.new(texture.outputs['Color'], shader.inputs['Base Color'])
    nodes.active = texture
    mesh.materials.append(material)
    return obj


def build():
    from bind_scout import create_armature, load_animation, scout_skeleton

    samples, slots = sample()
    scene = bpy.context.scene
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    for collection in list(bpy.data.collections):
        bpy.data.collections.remove(collection)
    _, skeleton = scout_skeleton(MODEL.with_suffix('.cn6'))
    rig = create_armature(scene.collection, skeleton)
    rig.data.display_type = 'STICK'
    mesh = game_mesh(rig, [name for name, _, _ in skeleton])

    actions = {name: load_animation(rig, samples[name], skeleton)[0] for name, *_ in CLIPS}

    # One track plays everything in order; each button narrows the play range to its strip.
    rig.animation_data.action = None
    track = rig.animation_data.nla_tracks.new()
    track.name = '全部动作'
    start, table = 1, []
    for name, label, group, kind in CLIPS:
        action = actions[name]
        length = action.frame_range[1] - action.frame_range[0]
        strip = track.strips.new(name, start, action)
        if getattr(strip, 'action_slot', False) is None:
            strip.action_slot = action.slots[0]
        if kind == 'pose':
            strip.scale = 45 / length
        elif kind == 'loop':
            strip.repeat = max(1, math.ceil(60 / length))
        strip.extrapolation = 'HOLD_FORWARD' if table else 'HOLD'
        end = math.ceil(strip.frame_end) + (30 if kind == 'once' else 0)
        table.append({'name': name, 'label': label, 'group': group, 'start': start, 'end': end,
                      'slots': slots.get(name, [])})
        scene.timeline_markers.new(label, frame=start)
        start = end + 1
    scene['amber_clips'] = json.dumps(table, ensure_ascii=False)
    scene['amber_mesh'] = mesh.name
    scene.render.fps = 30
    scene.frame_start, scene.frame_end = 1, table[-1]['end']
    scene.frame_set(1)

    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(VIEWER / 'amber-viewer.blend'))
    launcher = (f'@echo off\r\nstart "" "{BLENDER}" "%~dp0amber-viewer.blend" '
                '--python "%~dp0..\\tools\\viewer.py"\r\n')
    (VIEWER / '打开琥珀预览.cmd').write_bytes(launcher.encode('mbcs'))
    bound = sum(1 for clip in table if clip['slots'])
    print(f'VIEWER built: {len(table)} clips ({bound} bound to {sum(len(v) for v in slots.values())} slots), '
          f'{scene.frame_end} frames, {len(mesh.data.polygons)} triangles')


def clips():
    return json.loads(bpy.context.scene['amber_clips'])


def current_clip():
    frame = bpy.context.scene.frame_current
    return next((clip for clip in clips() if clip['start'] <= frame <= clip['end']), None)


def play(start, end):
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = start, end
    scene.frame_set(start)
    if not bpy.context.screen.is_animation_playing:
        bpy.ops.screen.animation_play()


class AMBER_OT_clip(bpy.types.Operator):
    bl_idname = 'amber.clip'
    bl_label = '播放这段'
    index: bpy.props.IntProperty()

    @classmethod
    def description(cls, context, properties):
        clip = clips()[properties.index]
        return f"{clip['name']}；槽位：{', '.join(clip['slots']) or '无'}"

    def execute(self, context):
        clip = clips()[self.index]
        play(clip['start'], clip['end'])
        return {'FINISHED'}


class AMBER_OT_all(bpy.types.Operator):
    bl_idname = 'amber.all'
    bl_label = '全部连播'

    def execute(self, context):
        play(1, clips()[-1]['end'])
        return {'FINISHED'}


class AMBER_OT_view(bpy.types.Operator):
    bl_idname = 'amber.view'
    bl_label = '视角'
    name: bpy.props.StringProperty()

    def execute(self, context):
        look(context.space_data.region_3d, self.name)
        return {'FINISHED'}


class AMBER_OT_shade(bpy.types.Operator):
    bl_idname = 'amber.shade'
    bl_label = '着色'
    lit: bpy.props.BoolProperty()

    def execute(self, context):
        shade(context.space_data, self.lit)
        return {'FINISHED'}


class AMBER_OT_bones(bpy.types.Operator):
    bl_idname = 'amber.bones'
    bl_label = '显示 / 隐藏骨架'

    def execute(self, context):
        rig = bpy.data.objects['RIG-Amber-Scout']
        rig.hide_set(not rig.hide_get())
        return {'FINISHED'}


def shade(space, lit):
    if lit:
        space.shading.type = 'MATERIAL'
    else:
        space.shading.type = 'SOLID'
        space.shading.color_type = 'TEXTURE'
        space.shading.light = 'FLAT'


def look(region_3d, name):
    region_3d.view_perspective = 'PERSP'
    region_3d.view_rotation = Euler([math.radians(a) for a in VIEWS[name][1]]).to_quaternion()
    region_3d.view_location = Vector((0, 0, .85))
    region_3d.view_distance = 2.7


class AMBER_PT_viewer(bpy.types.Panel):
    bl_label = '琥珀动作'
    bl_space_type = 'VIEW_3D'
    bl_region_type = 'UI'
    bl_category = '琥珀'

    def draw(self, context):
        layout = self.layout
        row = layout.row()
        row.scale_y = 1.4
        row.operator('amber.all', icon='PLAY')
        row.operator('screen.animation_play', text='暂停 / 继续', icon='PAUSE')
        row = layout.row(align=True)
        for name, (label, _) in VIEWS.items():
            row.operator('amber.view', text=label).name = name
        row = layout.row(align=True)
        row.operator('amber.shade', text='平光').lit = False
        row.operator('amber.shade', text='打光').lit = True
        row.operator('amber.bones', text='骨架')
        group = None
        for index, clip in enumerate(clips()):
            if clip['group'] != group:
                group = clip['group']
                layout.label(text=group)
                grid = layout.grid_flow(columns=2, even_columns=True, align=True)
            grid.operator('amber.clip', text=clip['label']).index = index


def caption():
    clip = current_clip()
    if clip:
        blf.color(0, 1, 1, 1, 1)
        blf.size(0, 28)
        blf.position(0, 60, 68, 0)
        blf.draw(0, f"{clip['label']}    {clip['name']}")
        blf.size(0, 18)
        blf.position(0, 60, 40, 0)
        blf.draw(0, '游戏槽位：' + (', '.join(clip['slots']) or '无（游戏没在用）'))


def views():
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            if area.type == 'VIEW_3D':
                yield window, area


def arrange():
    window, area = max(views(), key=lambda pair: pair[1].width * pair[1].height)
    space = area.spaces.active
    shade(space, False)
    space.show_region_ui = True
    space.show_gizmo = False
    overlay = space.overlay
    overlay.show_axis_x = overlay.show_axis_y = overlay.show_cursor = False
    overlay.show_relationship_lines = overlay.show_extras = overlay.show_outline_selected = False
    overlay.show_text = overlay.show_object_origins = False
    for obj in bpy.context.view_layer.objects:
        obj.select_set(False)
    bpy.data.objects['RIG-Amber-Scout'].hide_set(True)
    look(space.region_3d, 'FRONT')
    with bpy.context.temp_override(window=window, area=area):
        play(1, clips()[-1]['end'])
    # The sidebar only knows its tabs once it has been drawn.
    bpy.app.timers.register(lambda: show_tab(area), first_interval=1.0)


def show_tab(area):
    region = next(r for r in area.regions if r.type == 'UI')
    region.active_panel_category = '琥珀'
    region.tag_redraw()


def check(screenshot):
    """Press every button once, then leave the window on the second idle pose and capture it."""
    window, area = max(views(), key=lambda pair: pair[1].width * pair[1].height)
    region = next(r for r in area.regions if r.type == 'WINDOW')
    rig = bpy.data.objects['RIG-Amber-Scout']
    mesh = bpy.data.objects[bpy.context.scene['amber_mesh']]
    with bpy.context.temp_override(window=window, area=area, region=region):
        poses, widest = [], 0.0
        for index, clip in enumerate(clips()):
            bpy.ops.amber.clip(index=index)
            assert (bpy.context.scene.frame_start, bpy.context.scene.frame_end) == (clip['start'], clip['end'])
            for frame in (clip['start'], (clip['start'] + clip['end']) // 2, clip['end']):
                bpy.context.scene.frame_set(frame)
                bpy.context.view_layer.update()
                evaluated = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
                box = [Vector(c) for c in evaluated.bound_box]
                widest = max(widest, max(max(p[i] for p in box) - min(p[i] for p in box) for i in range(3)))
            bpy.context.scene.frame_set((clip['start'] + clip['end']) // 2)
            hand = rig.matrix_world @ rig.pose.bones['LHand'].head
            poses.append(tuple(round(v, 3) for v in hand))
        for lit in (True, False):
            bpy.ops.amber.shade(lit=lit)
        bpy.ops.screen.animation_cancel(restore_frame=False)
        second = next(clip for clip in clips() if clip['name'] == 'Missionary_IdleA')
        bpy.context.scene.frame_set(second['start'] + 5)
    sidebar = next(r for r in area.regions if r.type == 'UI')
    print(f'CHECK {len(poses)} clips switched, {len(set(poses))} distinct left-hand positions, '
          f'largest extent {widest:.2f} m')
    print(f'CHECK sidebar tab: {sidebar.active_panel_category}')

    def capture():
        with bpy.context.temp_override(window=window, area=area, region=region):
            bpy.ops.screen.screenshot(filepath=screenshot)
            bpy.ops.amber.all()
        print('CHECK screenshot saved', flush=True)

    bpy.app.timers.register(capture, first_interval=3.0)


def open_viewer(screenshot=None):
    for cls in (AMBER_OT_clip, AMBER_OT_all, AMBER_OT_view, AMBER_OT_shade, AMBER_OT_bones, AMBER_PT_viewer):
        bpy.utils.register_class(cls)
    bpy.types.SpaceView3D.draw_handler_add(caption, (), 'WINDOW', 'POST_PIXEL')

    def start():
        arrange()
        if screenshot:
            bpy.app.timers.register(lambda: check(screenshot), first_interval=4.0)

    bpy.app.timers.register(start, first_interval=1.0)


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if args[:1] == ['build']:
        build()
    else:
        open_viewer(args[1] if args[:1] == ['check'] else None)
