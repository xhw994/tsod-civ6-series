"""Unit icon and unit portrait of the Star Temple, rendered from the game mesh.

blender -b --factory-startup --python tools/star_temple_icons.py       renders into game-p9b/icons/
python -B -X utf8 tools/star_temple_icons.py [--install]               composes the two source images

--install saves the sources into the art library (an existing different file is renamed first) and
rewrites ICON_UNIT_TSOD_SILVER_STAR_TEMPLE* in src/Textures with the suite's art_pipeline.py.
"""
import hashlib
import math
import shutil
import subprocess
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
OUT = PROJECT / 'models/star-temple/game-p9b'
ICONS = OUT / 'icons'
sys.path[:0] = [str(p / "tools") for p in PROJECT.parents if (p / "AGENTS.md").is_file()][:1]
import paths
LIBRARY = paths.library() / '模组' / '白银帝国' / '图标源图'
PIPELINE = paths.suite() / 'scripts' / 'make' / 'art_pipeline.py'
ICON = 'ICON_UNIT_TSOD_SILVER_STAR_TEMPLE'
# source image -> (library name, name the previous picture keeps, art_pipeline kind, icon name)
SOURCES = {'silhouette.png': ('群星圣殿单位图标.png', '群星圣殿单位图标-旧版浮岛.png', 'unit', ICON),
           'portrait.png': ('群星圣殿肖像.png', '群星圣殿肖像-旧版浮岛.png', 'unitportrait', f'{ICON}_PORTRAIT')}

# Camera in host space (+X forward): azimuth from +X toward +Y, elevation. The prow points left.
SILHOUETTE_VIEW = (58, 10)
PORTRAIT_VIEW = (42, 27)
MASK_SIZE = 2048


def direction(azimuth, elevation):
    a, e = math.radians(azimuth), math.radians(elevation)
    return (math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))


def render():
    import bpy
    from mathutils import Vector

    sys.path.insert(0, str(PROJECT / 'tools'))
    from star_temple_game_scene import add_light, build_game_mesh, make_camera

    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    parts = {obj.name: obj for obj in build_game_mesh(OUT)}
    deck, keel = parts['StarTemple_Deck'], parts['StarTemple_Keel']
    scene = bpy.context.scene
    scene.render.film_transparent = True
    ICONS.mkdir(parents=True, exist_ok=True)
    centre = Vector((0, 0, 258))

    def shot(name, size):
        scene.render.resolution_x = scene.render.resolution_y = size
        scene.render.filepath = str(ICONS / name)
        bpy.ops.render.render(write_still=True)

    # Portrait first, while the materials are the textured ones.
    add_light(world=0.6, sun=3.0)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 160
    scene.cycles.use_denoising = True
    camera = make_camera(centre + Vector(direction(*PORTRAIT_VIEW)) * 1900, centre, lens=135)
    shot('portrait-raw.png', 1254)
    bpy.data.objects.remove(camera)

    # Part ids and the glowing rings, seen from the silhouette camera.
    make_camera(centre + Vector(direction(*SILHOUETTE_VIEW)) * 2000, centre, ortho=450)
    scene.view_settings.view_transform = 'Standard'
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'FLAT'
    scene.display.shading.color_type = 'OBJECT'
    scene.display.render_aa = '8'
    deck.color, keel.color = (1, 0, 0, 1), (0, 1, 0, 1)
    shot('mask-parts.png', MASK_SIZE)

    def flat(image=None):
        material = bpy.data.materials.new('flat')
        material.use_nodes = True
        tree = material.node_tree
        tree.nodes.clear()
        output = tree.nodes.new('ShaderNodeOutputMaterial')
        emission = tree.nodes.new('ShaderNodeEmission')
        emission.inputs['Color'].default_value = (0, 0, 0, 1)
        if image:
            node = tree.nodes.new('ShaderNodeTexImage')
            node.image = image
            tree.links.new(node.outputs['Color'], emission.inputs['Color'])
        tree.links.new(emission.outputs['Emission'], output.inputs['Surface'])
        return material

    scene.render.engine = 'BLENDER_EEVEE'
    glow = bpy.data.images.load(str(OUT / 'civ6/source-textures/LowerHull_Tripo_Emission.png'), check_existing=True)
    keel.data.materials[0], deck.data.materials[0] = flat(glow), flat()
    shot('mask-glow.png', MASK_SIZE)
    print('ICONS rendered')


def silhouette():
    """Black shape on white: the model outline, the deck lip and the thruster rings as white cuts."""
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter

    parts = np.asarray(Image.open(ICONS / 'mask-parts.png').convert('RGBA'), float) / 255
    glow = np.asarray(Image.open(ICONS / 'mask-glow.png').convert('RGBA'), float) / 255
    alpha = parts[..., 3]
    deck = (parts[..., 0] > 0.5) & (parts[..., 1] < 0.5) & (alpha > 0.5)
    keel = (parts[..., 1] > 0.5) & (parts[..., 0] < 0.5) & (alpha > 0.5)
    height, width = alpha.shape

    def grey(mask):
        return Image.fromarray((mask * 255).astype(np.uint8))

    # Thicken the spires and finials above the deck so they survive the 22 px flag.
    above = np.arange(height)[:, None] < 0.42 * height
    thick = np.asarray(grey(deck & above).filter(ImageFilter.GaussianBlur(7)), float) > 255 * 0.16
    solid = (alpha > 0.5) | thick

    lines = Image.new('L', (width, height), 0)
    draw = ImageDraw.Draw(lines)
    # Deck lip: a smooth curve along the top of the carved lower hull, ignoring the hanging wing crest.
    columns = np.where(keel.any(0))[0]
    top = keel.argmax(0)
    left, span = columns.min(), columns.max() - columns.min()
    fit = [x for x in columns if not left + 0.36 * span < x < left + 0.74 * span]
    curve = np.polyfit(fit, top[fit], 2)
    along = np.linspace(left + 0.015 * span, columns.max() - 0.02 * span, 200)
    lip = np.polyval(curve, along) + 8
    draw.polygon([*zip(along, lip - 15), *zip(along[::-1], lip[::-1] + 15)], fill=255)
    # Thrusters: one clean ellipse for each ring found in the emission map.
    small = np.asarray(grey((glow[..., 2] > 0.35) & keel).resize((width // 4, height // 4), Image.BOX)) > 40
    seen = np.zeros(small.shape, bool)
    rings = 0
    for start in map(tuple, np.argwhere(small)):
        if seen[start]:
            continue
        stack, points = [start], []
        seen[start] = True
        while stack:
            y, x = stack.pop()
            points.append((y, x))
            for b in range(max(y - 1, 0), min(y + 2, small.shape[0])):
                for a in range(max(x - 1, 0), min(x + 2, small.shape[1])):
                    if small[b, a] and not seen[b, a]:
                        seen[b, a] = True
                        stack.append((b, a))
        ys, xs = (np.array(points) * 4).T
        h, w = np.ptp(ys), np.ptp(xs)
        if h > 36 and 48 < w < 260 and w > 1.2 * h:  # rune strokes are smaller or squarer
            draw.ellipse((xs.min() - 8, ys.min() - 8, xs.max() + 12, ys.max() + 12), outline=255, width=26)
            rings += 1
    assert rings >= 3, rings

    shape = solid & ~(np.asarray(lines) > 127)
    ys, xs = np.where(shape)
    art = grey(shape).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    scale = 0.9 * 1024 / max(art.size)
    art = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
    canvas = Image.new('L', (1024, 1024), 0)
    canvas.paste(art, ((1024 - art.width) // 2, (1024 - art.height) // 2))
    Image.eval(canvas, lambda v: 255 - v).convert('RGB').save(ICONS / 'silhouette.png')
    return rings


def portrait():
    """The render, cropped to a square with a small margin on solid magenta."""
    from PIL import Image

    art = Image.open(ICONS / 'portrait-raw.png').convert('RGBA')
    art = art.crop(art.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox())
    side = round(max(art.size) / 0.94)
    canvas = Image.new('RGBA', (side, side), (255, 0, 255, 255))
    canvas.alpha_composite(art, ((side - art.width) // 2, (side - art.height) // 2))
    canvas.convert('RGB').resize((1254, 1254), Image.LANCZOS).save(ICONS / 'portrait.png')


def install():
    def digest(path):
        return hashlib.sha256(path.read_bytes()).hexdigest()

    for source, (name, kept, kind, icon) in SOURCES.items():
        new, target, backup = ICONS / source, LIBRARY / name, LIBRARY / kept
        if target.exists() and digest(target) != digest(new) and not backup.exists():
            target.rename(backup)
        shutil.copy2(new, target)
        subprocess.run([sys.executable, '-B', '-X', 'utf8', str(PIPELINE), 'icon', kind, str(target), icon,
                        '--out', str(PROJECT / 'src/Textures'), '--sql', str(ICONS / f'{kind}.sql'),
                        '--preview', str(ICONS / 'preview')], check=True)


def main():
    rings = silhouette()
    portrait()
    print(f'sources in {ICONS} ({rings} thruster rings)')
    if '--install' in sys.argv:
        for old in ICONS.glob('*.sql'):
            old.unlink()
        install()


if __name__ == '__main__':
    if 'bpy' in sys.modules or Path(sys.argv[0]).stem.lower().startswith('blender'):
        render()
    else:
        main()
