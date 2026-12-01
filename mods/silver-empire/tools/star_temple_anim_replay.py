"""Replay the bound clips on the FGX readback mesh and render contact sheets, plus a LOD sheet.

blender -b --factory-startup --python tools/star_temple_anim_replay.py
python  -B -X utf8 tools/star_temple_anim_replay.py            (composes the sheets)

Input: models/star-temple/game-p9b/ after star_temple_game_pack.py. The mesh is rigid on one bone,
so applying that bone's sampled skin matrix to every vertex is what the game computes.
Output: game-p9b/renders/replay-death.png, replay-other-clips.png and lod-levels.png.
"""
import json
import sys
from pathlib import Path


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


PROJECT = Path(__file__).resolve().parent.parent
OUT = PROJECT / 'models/star-temple/game-p9b'
RENDERS = OUT / 'renders'
FRAMES = RENDERS / 'replay-frames'
CLIP = 'TSOD_StarTemple_Death'
# sheet -> (clip, time in seconds)
SHOTS = {
    'death': [(CLIP, t) for t in (0.0, 0.5, 1.3, 1.9, 2.2, 2.45, 3.0, 4.667)],
    'other-clips': [('GDR_Idle_1', 1.5), ('GDR_Idle_2', 4.5), ('GDR_Walk_Forward', 1.3), ('GDR_Combat_Walk_Turn_Left', 1.3),
                    ('GDR_Attack_City_2hands', 0.7), ('GDR_Attack_AA', 2.0), ('GDR_Def_Inf', 1.0), ('GDR_Jump_Middle_Loop', 1.0)],
}


def compose():
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.truetype(paths.win_font("arial.ttf"), 22)
    for sheet, shots in SHOTS.items():
        tiles = []
        for clip, time in shots:
            tile = Image.open(FRAMES / f'{clip}-{time:.3f}.png').convert('RGB')
            ImageDraw.Draw(tile).text((10, 8), f'{clip}  t={time:.2f}s', font=font, fill=(10, 10, 10))
            tiles.append(tile)
        width, height = tiles[0].size
        canvas = Image.new('RGB', (width * 4, height * ((len(tiles) + 3) // 4)), (255, 255, 255))
        for i, tile in enumerate(tiles):
            canvas.paste(tile, ((i % 4) * width, (i // 4) * height))
        canvas.save(RENDERS / f'replay-{sheet}.png')
        print(RENDERS / f'replay-{sheet}.png', canvas.size)

    levels = json.loads((OUT / 'civ6/cn6-source.json').read_text(encoding='utf-8'))['levels']
    tiles = [Image.open(FRAMES / f'lod{i}.png').convert('RGB') for i in range(len(levels))]
    width, height = tiles[0].size
    canvas = Image.new('RGB', (width * len(tiles), height))
    for i, (tile, level) in enumerate(zip(tiles, levels)):
        ImageDraw.Draw(tile).text((10, 8), f'LOD{i}  {level["triangles"]:,} tris', font=font, fill=(10, 10, 10))
        canvas.paste(tile, (i * width, 0))
    canvas.save(RENDERS / 'lod-levels.png')
    print(RENDERS / 'lod-levels.png', canvas.size)


def render():
    import bpy
    from mathutils import Vector

    sys.path.insert(0, str(PROJECT / 'tools'))
    from star_temple_game_scene import build_game_mesh, add_light, make_camera

    samples = json.loads((OUT / 'death/bone-samples.json').read_text(encoding='utf-8'))['clips']
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    objects = build_game_mesh(OUT)
    rest = [[v.co.copy() for v in obj.data.vertices] for obj in objects]

    bpy.ops.mesh.primitive_plane_add(size=1600)
    ground = bpy.context.object
    material = bpy.data.materials.new('ground')
    material.use_nodes = True
    shader = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Base Color'].default_value = (0.16, 0.22, 0.11, 1)
    shader.inputs['Roughness'].default_value = 0.95
    ground.data.materials.append(material)
    add_light()
    # Low side-front view so that height above the ground, tilt and shadow all read.
    make_camera(Vector((640, -1120, 470)), Vector((0, 0, 170)), lens=60)

    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = 640, 440
    FRAMES.mkdir(parents=True, exist_ok=True)
    for shots in SHOTS.values():
        for clip, time in shots:
            frame = min(samples[clip]['frames'], key=lambda f: abs(f[0] - time))
            m = frame[1:]
            for obj, points in zip(objects, rest):
                for vertex, p in zip(obj.data.vertices, points):
                    vertex.co = (p.x * m[0] + p.y * m[4] + p.z * m[8] + m[12],
                                 p.x * m[1] + p.y * m[5] + p.z * m[9] + m[13],
                                 p.x * m[2] + p.y * m[6] + p.z * m[10] + m[14])
                obj.data.update()
            scene.render.filepath = str(FRAMES / f'{clip}-{time:.3f}.png')
            bpy.ops.render.render(write_still=True)
    print('REPLAY rendered', sum(map(len, SHOTS.values())))

    # The three GLB levels from the same camera, for the LOD sheet.
    for level in range(3):
        for obj in list(bpy.data.objects):
            bpy.data.objects.remove(obj)
        bpy.ops.import_scene.gltf(filepath=str(OUT / f'lod/star-temple-p9b-lod{level}.glb'))
        add_light()
        centre = Vector((0, 0, 0.22))
        make_camera(centre + Vector((-1.4, -2.0, 1.3)), centre, lens=80)
        scene.render.filepath = str(FRAMES / f'lod{level}.png')
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    if 'bpy' in sys.modules or Path(sys.argv[0]).stem.lower().startswith('blender'):
        render()
    else:
        compose()
