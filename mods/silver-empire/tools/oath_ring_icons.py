"""Make the Oath Ring wonder icons from the art-library source, with the suite's icon pipeline.

python tools/oath_ring_icons.py [--render <work>/views/icon.png] [--preview DIR] [--outline PX]

--render first writes the library source 图标源图/誓约石环奇观.png from an oath_ring_model.py render
(rename the old source first). Overwrites the DDS of the existing ICON_BUILDING_TSOD_SILVER_OATH_RING
and _FOW entries in src/Textures; their .tex stay as they are. The icon registration reads only the
normal sizes: the fog atlas is the normal 38 px file.

Official wonder icons draw the building inside a dark outline. It is added after scaling, so it keeps
the same weight on screen at every size: --outline px at 256, never thinner than 1 px.
"""

from argparse import ArgumentParser
from pathlib import Path
import sys

import cv2
import numpy as np
from PIL import Image


def _load_paths():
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

ICON = 'ICON_BUILDING_TSOD_SILVER_OATH_RING'
SOURCE = paths.library() / '模组' / '白银帝国' / '图标源图' / '誓约石环奇观.png'
# Subject across 88 % of the square: the 6 % margin of the series' icon briefs.
FILL = .88
OUTLINE = 3.0                 # px at 256, as measured on the official Mahabodhi Temple icon
INK = (26, 20, 14)            # warm near-black of the official outlines
FOW_INK = (64, 46, 24)        # the same line in the fog-of-war sepia


def outlined(img: Image.Image, width: float, ink) -> Image.Image:
    """The icon over a dark band `width` px wide around its silhouette (anti-aliased)."""
    alpha = np.asarray(img.getchannel('A'), dtype=np.float32) / 255
    outside = (alpha < .5).astype(np.uint8)
    distance = cv2.distanceTransform(outside, cv2.DIST_L2, 5)
    band = np.clip(width + .5 - distance, 0, 1)
    band = np.maximum(band, alpha)
    line = Image.new('RGBA', img.size, ink + (255,))
    line.putalpha(Image.fromarray((band * 255 + .5).astype(np.uint8)))
    line.alpha_composite(img)
    return line


def main():
    parser = ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--render', type=Path, help='oath_ring_model.py render to write the library source from')
    parser.add_argument('--preview', type=Path, help='write a contact sheet of every size here')
    parser.add_argument('--outline', type=float, default=OUTLINE)
    args = parser.parse_args()
    textures = Path(__file__).resolve().parents[1] / 'src' / 'Textures'

    sys.path.insert(0, str(paths.suite() / 'scripts' / 'make'))
    import art_pipeline

    if args.render:
        assert not SOURCE.exists(), f'{SOURCE} exists: rename the old picture first'
        art_pipeline.fit(art_pipeline.load_square(args.render), FILL).save(SOURCE)

    main_icon = art_pipeline.fit(art_pipeline.key(art_pipeline.load_square(SOURCE), 'none'), FILL)
    fow_icon = art_pipeline.sepia(main_icon)
    existing = sorted(p.name for p in textures.glob(f'{ICON}*.dds'))
    made = []
    for size in art_pipeline.SIZES['building']:
        width = max(1.0, args.outline * size / 256)
        for name, img, ink in ((f'{ICON}_{size}', main_icon, INK), (f'{ICON}_FOW_{size}', fow_icon, FOW_INK)):
            icon = outlined(img.resize((size, size), Image.LANCZOS), width, ink)
            art_pipeline.write_dds(icon, textures / f'{name}.dds')
            made.append((name, icon))
    assert sorted(f'{n}.dds' for n, _ in made) == existing, (existing, [n for n, _ in made])
    print(f'{len(made)} icon textures replaced (outline {args.outline:g} px at 256)')

    if args.preview:
        args.preview.mkdir(parents=True, exist_ok=True)
        sheet = Image.new('RGBA', (sum(i.width + 8 for _, i in made) + 8, 264), (96, 90, 80, 255))
        x = 8
        for _, icon in made:
            sheet.alpha_composite(icon, (x, 256 - icon.height))
            x += icon.width + 8
        path = args.preview / f'{ICON}_preview.png'
        sheet.save(path)
        print('preview:', path)


if __name__ == '__main__':
    main()
