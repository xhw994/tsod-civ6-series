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
NEAR = 4               # px a sample keeps from the coarse edge
GHOST = (.08, .2)      # alpha outside the coarse matte fades to zero below the first, is untouched above the second
SPECK = 40             # px: smaller islands outside the coarse matte go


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
    inside = (coarse > .02).astype(np.uint8)
    outside_by = cv2.distanceTransform(1 - inside, cv2.DIST_L2, 5)
    solid_by = cv2.distanceTransform((coarse > .98).astype(np.uint8), cv2.DIST_L2, 5)
    B = fill(raw, ((coarse <= .02) & (outside_by >= NEAR)).astype(np.float32), (4, 12, 36, 108, 324))
    F = fill(raw, (solid_by >= NEAR).astype(np.float32), (3, 8, 24, 72, 216))

    d = F - B
    d2 = (d * d).sum(-1)
    alpha = np.clip(((raw - B) * d).sum(-1) / np.maximum(d2, 1e-6), 0, 1)
    trust = np.clip((np.sqrt(d2) - .08) / .12, 0, 1)
    band = (outside_by <= BAND) & (solid_by < NEAR)
    matte = coarse.copy()
    matte[band] = (trust * alpha + (1 - trust) * coarse)[band]
    matte[solid_by >= NEAR] = 1
    matte[outside_by > BAND] = 0

    beyond = coarse <= .02
    matte[beyond] *= np.clip((matte[beyond] - GHOST[0]) / (GHOST[1] - GHOST[0]), 0, 1)
    count, labels, stats, _ = cv2.connectedComponentsWithStats((matte > .1).astype(np.uint8), connectivity=8)
    small = np.isin(labels, np.nonzero(stats[:, cv2.CC_STAT_AREA] < SPECK)[0])
    matte[small & beyond] = 0

    # I = a*C + (1-a)*B, so C = B + (I-B)/a; faint pixels lean on F, opaque ones keep the painting.
    colour = np.clip(B + (raw - B) / np.maximum(matte, .05)[..., None], 0, 1)
    lean = np.clip((matte - .05) / .45, 0, 1)[..., None]
    colour = lean * colour + (1 - lean) * F
    colour = np.where((matte >= .98)[..., None], raw, colour)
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
