"""Leader pictures and the religion founding stamp -> src/Textures (.dds + .tex), from the art library.

python -X utf8 tools/make_art.py [leader] [icon] [stamp] [--out DIR] [--preview DIR]      (default: all)

leader  calm: loading foreground and DEFAULT fallback, setup portrait; smile and angry: mood fallbacks
icon    round leader icon cropped from the head of the calm portrait
stamp   PM_FoundedReligion_TsoDSE_Amorn from the Amorn symbol, in the official founding-stamp style
Needs the civ6-modding suite (CIV6_MODDING) for the DDS writer; --preview also reads the SDK pantry for the book.
"""
import argparse
import os
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(p / "tools") for p in ROOT.parents if (p / "AGENTS.md").is_file()][:1]
import paths
SUITE = paths.suite()
LIBRARY = paths.library()
SILVER = LIBRARY / '模组' / '白银帝国'
sys.path[:0] = [str(SUITE / 'scripts' / 'make'), str(SUITE / 'scripts' / 'lib')]
import art_pipeline  # noqa: E402
import civ6_paths  # noqa: E402

LEADER = 'LEADER_TSOD_BELSETIA_MORNINGSTAR'
PORTRAITS = {mood: SILVER / '加工图' / f'贝尔塞提娅-立绘-{cn}-透明底.png'
             for mood, cn in (('calm', '平静'), ('smile', '微笑'), ('angry', '愤怒'))}
# Setup screen, calm only. AdvancedSetup.xml fills the 328x670 LeaderPlacard with this texture (UniformToFill, then
# SetTextureOffsetVal(30,10)), which shows its x 75-576: the torso, at x 700 on the portrait canvas, goes to the
# middle of that span. The hair on the left leaves the picture; the empty strip on the right is never shown.
SETUP_SIZE, SETUP_TORSO = (712, 1024), (700, 325)
# Loading foreground and diplomacy fallbacks: the full width, crown kept at the top edge. LoadScreen.xml puts the
# foreground's left edge under the text banner, so the extra width shows only the figure's hair and robe.
FALLBACK_SIZE, FALLBACK_CENTERING = (825, 1024), (0.5, 0.0)
FALLBACKS = {'calm': 'FALLBACK_NEUTRAL_' + LEADER,           # DEFAULT
             'smile': 'FALLBACK_HAPPY_' + LEADER,            # HAPPY_IDLE
             'angry': 'FALLBACK_ANGRY_' + LEADER}            # UNHAPPY_IDLE, DECLARE_WAR_FROM_*

SYMBOL = SILVER / '图标源图' / '自然之神信仰标志.png'
STAMP = 'PM_FoundedReligion_TsoDSE_Amorn'
STAMP_SIZE = (166, 122)
# Measured on the official 166x122 stamps: one ink colour, alpha capped at 194, symbols about 74 px tall around
# (86, 56), laid on the left page by this shear (columns: the symbol's right and down axes).
STAMP_INK = (64, 48, 23)
STAMP_CENTER = (86, 56)
STAMP_MAX = (102, 74)
PAGE_RIGHT, PAGE_DOWN = (0.949, -0.314), (0.598, 0.802)
INK_QUANTILES = [(0.0, 105), (0.02, 125), (0.10, 143), (0.25, 160), (0.50, 175), (0.75, 186), (0.90, 192), (1.0, 194)]
STAMP_ON_BOOK = (98, 152)   # HistoricMoments.xml: ReligionIllustration Anchor C,C Offset -47,47 on the 456x332 book
ICON = 'ICON_' + LEADER
ICON_SIZES = (256, 80, 64, 55, 50, 48, 45, 32)
ICON_HEAD = (475, -17, 835, 343)     # square round the crown, centred on the eyes and the bridge of the nose (x 655)
ICON_MARGIN = 12 / 256               # transparent ring round the disc, as on official leader icons
ICON_BACKING = (24, 20, 24, 255)


def icon(out: Path) -> dict:
    head = Image.open(PORTRAITS['calm']).convert('RGBA').crop(ICON_HEAD)
    side = 1024
    disc = Image.new('RGBA', (side, side), ICON_BACKING)
    disc.alpha_composite(head.resize((side, side), Image.LANCZOS))
    mask = Image.new('L', (side, side), 0)
    inset = round(side * ICON_MARGIN)
    ImageDraw.Draw(mask).ellipse((inset, inset, side - inset - 1, side - inset - 1), fill=255)
    disc.putalpha(mask)
    return {f'{ICON}_{size}': art_pipeline.emit(disc.resize((size, size), Image.LANCZOS), f'{ICON}_{size}', out)
            for size in ICON_SIZES}


def leader(out: Path) -> dict:
    made = {}
    calm = Image.open(PORTRAITS['calm']).convert('RGBA')
    scale = SETUP_SIZE[1] / calm.height
    setup = Image.new('RGBA', SETUP_SIZE)
    setup.paste(calm.resize((round(calm.width * scale), SETUP_SIZE[1]), Image.LANCZOS),
                (round(SETUP_TORSO[1] - SETUP_TORSO[0] * scale), 0))
    made[LEADER + '_NEUTRAL'] = art_pipeline.emit(setup, LEADER + '_NEUTRAL', out)
    for mood, name in FALLBACKS.items():
        img = Image.open(PORTRAITS[mood]).convert('RGBA')
        img = ImageOps.fit(img, FALLBACK_SIZE, Image.LANCZOS, centering=FALLBACK_CENTERING)
        made[name] = art_pipeline.emit(img, name, out, fallback=True)
        if mood == 'calm':
            made[LEADER + '_LOADING_FOREGROUND'] = art_pipeline.emit(img, LEADER + '_LOADING_FOREGROUND', out)
    return made


def value_noise(rnd: random.Random, cell: int) -> list:
    w, h = STAMP_SIZE
    grid = Image.new('L', (w // cell + 2, h // cell + 2))
    grid.putdata([rnd.randint(0, 255) for _ in range(grid.width * grid.height)])
    return list(grid.resize((grid.width * cell, grid.height * cell), Image.BICUBIC).crop((0, 0, w, h)).tobytes())


def old_ink(coverage: Image.Image, seed: int = 7) -> Image.Image:
    """Worn-ink alpha: blotches and specks, redistributed to the official stamps' alpha quantiles."""
    rnd = random.Random(seed)
    layers = [(value_noise(rnd, 11), 0.45), (value_noise(rnd, 3), 0.35), (value_noise(rnd, 1), 0.20)]
    noise = [sum(layer[i] * weight for layer, weight in layers) for i in range(STAMP_SIZE[0] * STAMP_SIZE[1])]
    cover = coverage.tobytes()
    inked = sorted((i for i, c in enumerate(cover) if c > 127), key=noise.__getitem__)
    level = [INK_QUANTILES[0][1]] * len(cover)
    for rank, i in enumerate(inked):
        q = rank / max(1, len(inked) - 1)
        (q0, a0), (q1, a1) = next((lo, hi) for lo, hi in zip(INK_QUANTILES, INK_QUANTILES[1:]) if q <= hi[0])
        level[i] = a0 + (a1 - a0) * (q - q0) / (q1 - q0)
    # Antialiased rim pixels take the median ink level.
    median = next(a for q, a in INK_QUANTILES if q == 0.50)
    alpha = Image.new('L', STAMP_SIZE)
    alpha.putdata([round(c * (level[i] if c > 127 else median) / 255) for i, c in enumerate(cover)])
    return alpha


def stamp_image() -> Image.Image:
    shape = ImageOps.invert(Image.open(SYMBOL).convert('L'))
    shape = shape.crop(shape.point(lambda v: 255 if v > 127 else 0).getbbox())
    (ax, ay), (bx, by) = PAGE_RIGHT, PAGE_DOWN
    # Fit the sheared silhouette into the official symbol box.
    pad = shape.width
    big = ImageOps.expand(shape, border=pad, fill=0)

    def shear(img, scale, size, centre_out, centre_in):
        det = scale * scale * (ax * by - bx * ay)
        a, b, d, e = by * scale / det, -bx * scale / det, -ay * scale / det, ax * scale / det
        c = centre_in[0] - a * centre_out[0] - b * centre_out[1]
        f = centre_in[1] - d * centre_out[0] - e * centre_out[1]
        return img.transform(size, Image.AFFINE, (a, b, c, d, e, f), resample=Image.BICUBIC)

    middle = (big.width / 2, big.height / 2)
    probe = shear(big, 1.0, (big.width * 2, big.height * 2), (big.width, big.height), middle)
    left, top, right, bottom = probe.point(lambda v: 255 if v > 127 else 0).getbbox()
    scale = min(STAMP_MAX[0] / (right - left), STAMP_MAX[1] / (bottom - top))
    # Offset of the sheared bounding box from the source centre, so the visible symbol is centred.
    off = ((left + right) / 2 - big.width, (top + bottom) / 2 - big.height)
    ss = 8
    centre = ((STAMP_CENTER[0] - off[0] * scale) * ss, (STAMP_CENTER[1] - off[1] * scale) * ss)
    # Pre-shrink so the supersampled transform does not alias the source edges.
    shrink = min(1.0, scale * ss * 1.5)
    small = big.resize((round(big.width * shrink), round(big.height * shrink)), Image.LANCZOS)
    large = shear(small, scale * ss / shrink, (STAMP_SIZE[0] * ss, STAMP_SIZE[1] * ss), centre,
                  (small.width / 2, small.height / 2))
    coverage = large.resize(STAMP_SIZE, Image.BOX).filter(ImageFilter.GaussianBlur(0.35))
    img = Image.new('RGBA', STAMP_SIZE, STAMP_INK + (0,))
    img.putalpha(old_ink(coverage))
    return img


def stamp(out: Path) -> dict:
    return {STAMP: art_pipeline.emit(stamp_image(), STAMP, out)}


def preview_stamp(img: Image.Image, directory: Path) -> Path:
    """Ours beside the official Buddhism and Catholicism stamps on the founding book, plus 3x close-ups."""
    pantry = civ6_paths.sdk_assets_dir() / 'Civ6' / 'DLC' / 'Shared' / 'pantry' / 'Textures'
    book = Image.open(pantry / 'PM_FoundedReligion.dds').convert('RGBA')
    columns = [('Amorn (this mod)', img)]
    columns += [(f'official {n}', Image.open(pantry / f'PM_FoundedReligion_{n}.dds').convert('RGBA'))
                for n in ('Buddhism', 'Catholicism')]
    width = book.width + 12
    sheet = Image.new('RGBA', (width * len(columns), book.height + 400), (70, 70, 70, 255))
    font = ImageFont.truetype(paths.win_font("segoeui.ttf"), 18)
    for i, (label, mark) in enumerate(columns):
        x = i * width + 6
        sheet.alpha_composite(book, (x, 6))
        sheet.alpha_composite(mark, (x + STAMP_ON_BOOK[0], 6 + STAMP_ON_BOOK[1]))
        paper = Image.new('RGBA', STAMP_SIZE, (222, 205, 165, 255))
        paper.alpha_composite(mark)
        sheet.paste(paper.resize((STAMP_SIZE[0] * 5 // 2, STAMP_SIZE[1] * 5 // 2), Image.LANCZOS),
                    (x + 20, book.height + 40))
        ImageDraw.Draw(sheet).text((x + 20, book.height + 12), label, font=font, fill=(235, 235, 235, 255))
    path = directory / 'founding-stamp-compare.png'
    sheet.crop((0, 0, sheet.width, book.height + 40 + STAMP_SIZE[1] * 5 // 2 + 10)).save(path)
    return path


def preview_leader(made: dict, directory: Path) -> Path:
    """The three fallback pictures over the diplomacy background, and their faces side by side."""
    background = Image.open(ROOT / 'src' / 'Textures' / (LEADER + '_DIPLOMACY_BACKGROUND.dds')).convert('RGBA')
    sheet = Image.new('RGBA', (825 * 3, 1024 + 400), (40, 44, 50, 255))
    font = ImageFont.truetype(paths.win_font("msyh.ttc"), 30)
    labels = {'calm': 'DEFAULT 平静', 'smile': 'HAPPY_IDLE 微笑', 'angry': 'UNHAPPY_IDLE / 宣战 愤怒'}
    for i, mood in enumerate(('calm', 'smile', 'angry')):
        img = made[FALLBACKS[mood]]
        tile = ImageOps.fit(background, (825, 1024), Image.LANCZOS)
        tile.alpha_composite(img)
        sheet.paste(tile, (i * 825, 0))
        face = img.crop((393, 58, 547, 170)).resize((550, 400), Image.LANCZOS)     # eyes and mouth
        backing = Image.new('RGBA', face.size, (40, 44, 50, 255))
        backing.alpha_composite(face)
        sheet.paste(backing, (i * 825 + 137, 1024))
        ImageDraw.Draw(sheet).text((i * 825 + 16, 12), labels[mood], font=font, fill=(255, 255, 255, 255),
                                   stroke_width=3, stroke_fill=(0, 0, 0, 255))
    path = directory / 'leader-moods.png'
    sheet.convert('RGB').resize((sheet.width * 2 // 3, sheet.height * 2 // 3), Image.LANCZOS).save(path)
    return path


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('what', nargs='*', help='leader, icon, stamp (default: all)')
    ap.add_argument('--out', type=Path, default=ROOT / 'src' / 'Textures')
    ap.add_argument('--preview', type=Path)
    a = ap.parse_args()
    what = a.what or ['leader', 'icon', 'stamp']
    if set(what) - {'leader', 'icon', 'stamp'}:
        ap.error('unknown part: ' + ' '.join(what))
    a.out.mkdir(parents=True, exist_ok=True)
    if a.preview:
        a.preview.mkdir(parents=True, exist_ok=True)
    for part in what:
        made = {'leader': leader, 'icon': icon, 'stamp': stamp}[part](a.out)
        for name, img in made.items():
            print(f'{name}: {img.width}x{img.height}')
        if a.preview and part != 'icon':
            path = preview_stamp(made[STAMP], a.preview) if part == 'stamp' else preview_leader(made, a.preview)
            print('preview:', path)


if __name__ == '__main__':
    main()
