"""Cut the queen's calm painting from its dark background and give the smile and angry faces -> the art library.

python -X utf8 tools/portrait_recut.py [--out DIR] [--preview DIR]

Reads, in the library's 模组/白银帝国/加工图:
  贝尔塞提娅-立绘-平静-原图.jpg          calm painting, 1792x2400: bright figure on a dark oil background
  贝尔塞提娅-立绘-平静-粗抠遮罩.png      coarse matte of that painting, same size: the trimap
  贝尔塞提娅-立绘-{微笑,愤怒}-脸部.png   the face pixels where that mood differs from calm, 1122x1402 canvas
Writes 贝尔塞提娅-立绘-{平静,微笑,愤怒}-透明底.png (1122x1402), which make_art.py and make_cover.py read.
--out defaults to that folder; a file it replaces there first moves to _backup_<date>/ (an earlier backup of
the same day is kept). --preview writes the new cutouts against the library's current ones on a light and a
dark ground.

Canvas: the painting sits 64 px from the left of a 1921x2400 canvas, shrunk to 1122x1402 with Lanczos;
make_art.py's crop boxes are on that canvas.

Matte, in a 40 px band around the coarse edge: a background colour field B is spread from the pixels at least
4 px outside the coarse matte and a figure field F from those at least 4 px inside its solid part (normalized
blur, finest scale first). Each band pixel I takes alpha = (I-B).(F-B)/|F-B|^2. Where F and B are close (the
dark green robe on the dark ground) the colour gives no answer and the coarse alpha stays. Outside the coarse
matte, alpha under 0.08 is the background's own brush texture and fades out by 0.2; small islands go. Edge
colours are un-mixed from B, so hair keeps no dark fringe.
"""
import argparse
import datetime
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(p / 'tools') for p in ROOT.parents if (p / 'AGENTS.md').is_file()][:1]
import paths  # noqa: E402

FOLDER = paths.library() / '模组' / '白银帝国' / '加工图'
NAME = '贝尔塞提娅-立绘-{}-{}'
MOODS = {'calm': '平静', 'smile': '微笑', 'angry': '愤怒'}
CANVAS, PAD, SIZE = (1921, 2400), 64, (1122, 1402)
BAND = 40              # px around the coarse edge where the colour model decides alpha
NEAR_BG = 3            # px a background sample keeps from the refined edge
NEAR_FG = 7            # px a foreground sample keeps from the refined edge
GHOST_BG = (.20, .46)  # alpha fade inside colour-detected background pockets
GHOST_OUT = (.12, .30) # alpha fade outside the coarse matte (background brush texture)


def fill(values, weight, sigmas):
    """Spread known samples into the unknown area: normalized blur, the finest scale with support wins."""
    out = np.zeros_like(values)
    have = np.zeros(weight.shape, np.float32)
    for s in sigmas:
        k = int(s * 3) | 1
        num = cv2.GaussianBlur(values * weight[..., None], (k, k), s)
        den = cv2.GaussianBlur(weight, (k, k), s)
        take = np.clip(den / .05, 0, 1) * (1 - have)
        out += num / np.maximum(den, 1e-6)[..., None] * take[..., None]
        have += take
    return out


def cut(raw: np.ndarray, coarse: np.ndarray) -> np.ndarray:
    """RGBA float image of the painting's size."""
    h, w = coarse.shape
    yy, xx = np.ogrid[:h, :w]
    lum = 0.299 * raw[:, :, 0] + 0.587 * raw[:, :, 1] + 0.114 * raw[:, :, 2]
    rb = raw[:, :, 0] - raw[:, :, 2]   # warm golden hair/skin > 0, cool slate background < 0
    gr = raw[:, :, 1] - raw[:, :, 0]   # emerald-green robe > 0.026, cool slate background < 0.02

    # Protected interiors: dark emerald-green robe folds (G >> R and G >= B, opened to reject 1px BG noise,
    # then closed across deep near-black interior robe creases) and the silver-laurel crown + eyes/face region.
    gb = raw[:, :, 1] - raw[:, :, 2]
    green_raw = ((gr > .042) & (gb > -.005) & (lum < .42)).astype(np.uint8)
    green_robe = cv2.morphologyEx(green_raw, cv2.MORPH_OPEN,
                                  cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
    green_closed = cv2.morphologyEx(green_robe, cv2.MORPH_CLOSE,
                                    cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (121, 121)))
    near_green = cv2.dilate(green_closed,
                            cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (39, 39))) > 0
    crown_face = (yy >= 45) & (yy <= 340) & (xx >= 785) & (xx <= 1118)

    # Fill bogus interior pinholes in the coarse mask inside the torso/gown (e.g. left shoulder, under left hand).
    # Real background holes only exist in the outer flowing hair curls, never inside the torso or lower gown.
    coarse_clean = coarse.copy()
    non_solid = (coarse_clean < .95).astype(np.uint8)
    ns, slabels, sstats, scentroids = cv2.connectedComponentsWithStats(non_solid, connectivity=8)
    sborder = set(np.unique(np.concatenate([slabels[0, :], slabels[-1, :], slabels[:, 0], slabels[:, -1]]))) - {0}
    for i in range(1, ns):
        if i in sborder or sstats[i, cv2.CC_STAT_AREA] > 2000:
            continue
        cx, cy = scentroids[i]
        comp = slabels == i
        in_body = (cy >= 520 and 680 <= cx <= 1360) or cy >= 1430
        if in_body or near_green[comp].mean() > .5:
            coarse_clean[comp] = 1.0

    valid_coarse_bg = coarse_clean <= .02
    outside_by = cv2.distanceTransform(valid_coarse_bg.astype(np.uint8), cv2.DIST_L2, 5)
    solid_coarse = cv2.distanceTransform((coarse_clean > .90).astype(np.uint8), cv2.DIST_L2, 5)

    # Hair zone where aggressive dark-charcoal/brown oil-paint edge removal applies:
    # strictly above the lower gown (left y < 1420, right y < 1560), outside green robe, crown/face, and torso core.
    lower_gown = (yy >= 1420) & ~((yy < 1560) & (xx > 1360))
    torso_core = (yy >= 520) & (xx >= 680) & (xx <= 1360) & (solid_coarse >= 22)
    hair_zone = (~near_green) & (~crown_face) & (~lower_gown) & (~torso_core)

    # Two-tier dark oil-paint background detector:
    # 1) Strict cool/neutral dark slate (never eats deep into the solid dark-green robe, lower gown, or crown).
    # 2) Hair-zone dark charcoal/brown background & edge bleed.
    bg_col_strict = ((lum < .24) & (rb < .045) & (gr < .016)
                     & (~(crown_face & (lum > .15)))
                     & (~((near_green | lower_gown | torso_core) & (solid_coarse >= 10))))
    bg_col_hair = hair_zone & (gr < .026) & ((lum < .20) | ((lum < .26) & (rb < .10)))
    bg_col = bg_col_strict | bg_col_hair

    # Flood-fill background from the outer background and real hair-loop holes into sloppy coarse regions.
    seed = (outside_by > BAND) | (valid_coarse_bg & bg_col)
    _, labels = cv2.connectedComponents((seed | bg_col).astype(np.uint8), connectivity=8)
    bg_labels = np.unique(labels[seed])
    bg_conn = np.isin(labels, bg_labels[bg_labels > 0])

    # Also open closed background pockets trapped inside flowing hair curls near the outer silhouette.
    dist_to_bg = cv2.distanceTransform((~bg_conn).astype(np.uint8), cv2.DIST_L2, 5)
    iso = (bg_col_hair & (~bg_conn) & (~valid_coarse_bg)).astype(np.uint8)
    ni, ilabels, istats, _ = cv2.connectedComponentsWithStats(iso, connectivity=8)
    trapped = np.zeros((h, w), dtype=bool)
    for i in range(1, ni):
        if istats[i, cv2.CC_STAT_AREA] < 12 or istats[i, cv2.CC_STAT_TOP] > 1750:
            continue
        comp = ilabels == i
        if dist_to_bg[comp].min() <= 80:
            trapped |= comp

    bg_mask = bg_conn | trapped
    into_bg = cv2.distanceTransform(bg_mask.astype(np.uint8), cv2.DIST_L2, 5)
    into_fg = cv2.distanceTransform((~bg_mask).astype(np.uint8), cv2.DIST_L2, 5)

    # Sample B strictly from pure background and F strictly from pure uncontaminated foreground.
    sure_bg = into_bg >= NEAR_BG
    sure_fg = (into_fg >= NEAR_FG) & (coarse_clean > .98)
    sure_fg_clean = sure_fg & (~((~near_green) & (~crown_face) & (lum < .27) & (rb < .11)))
    B = fill(raw, sure_bg.astype(np.float32), (4, 12, 36, 108, 324))
    F = fill(raw, sure_fg_clean.astype(np.float32), (3, 8, 24, 72, 216))

    d = F - B
    d2 = (d * d).sum(-1)
    alpha = np.clip(((raw - B) * d).sum(-1) / np.maximum(d2, 1e-6), 0, 1)
    trust = np.clip((np.sqrt(d2) - .10) / .12, 0, 1)

    # Where F and B are close (dark-green robe vs dark slate), tighten coarse smoothly instead of letting blur leak.
    robe_fallback = np.clip((coarse_clean - .30) / .50, 0, 1)
    geom_bg = cv2.GaussianBlur((~bg_mask).astype(np.float32), (5, 5), 1.2)
    fallback = np.where(near_green, np.minimum(robe_fallback, np.clip(geom_bg * 1.4, 0, 1)), geom_bg)

    band = (outside_by <= BAND) & (~sure_fg) & (into_bg <= 4)
    matte = np.where(sure_fg, 1.0, 0.0).astype(np.float32)
    matte[band] = (trust * alpha + (1 - trust) * fallback)[band]

    matte[bg_mask] *= np.clip((matte[bg_mask] - GHOST_BG[0]) / (GHOST_BG[1] - GHOST_BG[0]), 0, 1)
    matte[valid_coarse_bg] *= np.clip((matte[valid_coarse_bg] - GHOST_OUT[0]) / (GHOST_OUT[1] - GHOST_OUT[0]), 0, 1)

    # Keep only the main connected figure component (drop all floating stray specks/islands).
    _, cc_labels, cc_stats, _ = cv2.connectedComponentsWithStats((matte > .03).astype(np.uint8), connectivity=8)
    main_cc = 1 + int(np.argmax(cc_stats[1:, cv2.CC_STAT_AREA]))
    matte[(cc_labels > 0) & (cc_labels != main_cc)] = 0.0

    # Unmix edge colours from B and lean heavily on pure F across semi-transparent hair strands.
    unmix = np.clip(B + (raw - B) / np.maximum(matte, .12)[..., None], 0, 1)
    lean = np.clip((matte - .25) / .60, 0, 1)[..., None]
    colour = lean * unmix + (1 - lean) * F
    raw_w = np.clip((matte - .88) / .11, 0, 1)[..., None]
    colour = raw_w * raw + (1 - raw_w) * colour

    # Lift any remaining 1-3 px dark oil-paint rim bleed along outer hair edges toward pure F.
    near_edge = (into_fg <= 3.5) & (matte > .02) & (~near_green) & (~crown_face) & (trust > .5)
    f_lum = 0.299 * F[:, :, 0] + 0.587 * F[:, :, 1] + 0.114 * F[:, :, 2]
    c_lum = 0.299 * colour[:, :, 0] + 0.587 * colour[:, :, 1] + 0.114 * colour[:, :, 2]
    dark_rim = near_edge & (c_lum < f_lum * .74)
    rim_w = np.clip((3.5 - into_fg) / 3.0, 0, 1) * np.clip((f_lum * .74 - c_lum) / .18, 0, 1) * dark_rim
    colour = colour * (1 - rim_w[..., None]) + F * rim_w[..., None]
    return np.dstack([colour, matte])


def to_canvas(rgba: np.ndarray) -> Image.Image:
    canvas = np.zeros((CANVAS[1], CANVAS[0], 4), np.float32)
    canvas[:, PAD:PAD + rgba.shape[1]] = rgba
    big = Image.fromarray((canvas * 255 + .5).astype(np.uint8), 'RGBA')
    return big.resize(SIZE, Image.LANCZOS)


def made() -> dict:
    raw = np.asarray(Image.open(FOLDER / NAME.format('平静', '原图.jpg')).convert('RGB'), np.float32) / 255
    coarse = np.asarray(Image.open(FOLDER / NAME.format('平静', '粗抠遮罩.png')).convert('L'), np.float32) / 255
    assert raw.shape[:2] == coarse.shape and raw.shape[1] + PAD < CANVAS[0], (raw.shape, coarse.shape)
    calm = to_canvas(cut(raw, coarse))
    out = {'calm': calm}
    for mood in ('smile', 'angry'):
        face = Image.open(FOLDER / NAME.format(MOODS[mood], '脸部.png')).convert('RGBA')
        assert face.size == SIZE, face.size
        img = calm.copy()
        img.alpha_composite(face)
        out[mood] = img
    return out


def preview(new: dict, old: dict, directory: Path) -> list:
    """Old | new on a light and a dark ground: the whole figure, then hair and robe close-ups at full size."""
    grounds = ((236, 236, 236, 255), (40, 60, 90, 255))

    def on(img, ground):
        back = Image.new('RGBA', img.size, ground)
        back.alpha_composite(img)
        return back.convert('RGB')

    written = []
    pairs = [(m, old[m], new[m]) for m in MOODS if m in old]
    w, h = SIZE[0] // 3, SIZE[1] // 3
    sheet = Image.new('RGB', (w * 4, h * len(pairs)), 'white')
    for row, (_, before, after) in enumerate(pairs):
        for i, (img, ground) in enumerate(((before, grounds[0]), (after, grounds[0]), (before, grounds[1]), (after, grounds[1]))):
            sheet.paste(on(img, ground).resize((w, h), Image.LANCZOS), (i * w, row * h))
    written.append(directory / 'recut-overview.png')
    sheet.save(written[-1])
    if 'calm' in old:
        for name, box in {'hair-left': (100, 380, 420, 700), 'hair-right': (840, 280, 1110, 600),
                          'crown': (470, 0, 780, 240), 'robe': (150, 1130, 1050, 1402)}.items():
            cw, ch = box[2] - box[0], box[3] - box[1]
            s = Image.new('RGB', (cw * 2, ch * 2), 'white')
            for i, img in enumerate((old['calm'], new['calm'])):
                for j, ground in enumerate(grounds):
                    s.paste(on(img.crop(box), ground), (i * cw, j * ch))
            written.append(directory / f'recut-{name}.png')
            s.save(written[-1])
    return written


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--out', type=Path, default=FOLDER)
    ap.add_argument('--preview', type=Path)
    a = ap.parse_args()
    new = made()
    targets = {m: a.out / NAME.format(cn, '透明底.png') for m, cn in MOODS.items()}
    if a.preview:
        library = {m: FOLDER / NAME.format(cn, '透明底.png') for m, cn in MOODS.items()}
        old = {m: Image.open(p).convert('RGBA') for m, p in library.items() if p.exists()}
        a.preview.mkdir(parents=True, exist_ok=True)
        for path in preview(new, old, a.preview):
            print('preview:', path)
    a.out.mkdir(parents=True, exist_ok=True)
    backup = a.out / f'_backup_{datetime.date.today():%Y%m%d}'
    for mood, path in targets.items():
        if path.exists():
            backup.mkdir(exist_ok=True)
            if not (backup / path.name).exists():
                shutil.copy2(path, backup / path.name)
        new[mood].save(path)
        print(f'{path}: {new[mood].width}x{new[mood].height}')


if __name__ == '__main__':
    main()
