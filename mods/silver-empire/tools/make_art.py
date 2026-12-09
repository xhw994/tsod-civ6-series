"""Leader pictures, religion stamp/icons, and Ancestral Grove district icon -> src/Textures (.dds + .tex).

python -X utf8 tools/make_art.py [leader] [icon] [stamp] [district] [religion] [--out DIR] [--preview DIR]

leader    calm: loading foreground and DEFAULT fallback, setup portrait; smile and angry: mood fallbacks
icon      round leader icon cropped from the head of the calm portrait
stamp     PM_FoundedReligion_TsoDSE_Amorn from the Amorn symbol, in the official founding-stamp style
district  ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE (+ _FOW) in the official Civ6 Holy Site cool-white palette
religion  ICON_ATLAS_TSOD_SILVER_RELIGION (22/50 solid white, 100/270 constellation line-art scaled clear of title)
Needs the civ6-modding suite (CIV6_MODDING) for the DDS writer; --preview also reads the SDK pantry for the book.
"""
import argparse
import math
import os
import random
import sys
from pathlib import Path

import numpy as np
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
GROVE_SRC = SILVER / '图标源图' / '先祖林地区域图案-v3.png'
GROVE_ICON = 'ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE'
GROVE_SIZES = (22, 32, 38, 50, 80, 128, 256)
RELIGION_ATLAS = 'ICON_ATLAS_TSOD_SILVER_RELIGION'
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
ICON_HEAD = (412, -19, 760, 329)     # square round crown + ear + flowing hair so the head centres cleanly (face ~70% across)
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


def _hex_points(cx: float, cy: float, r: float):
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)))
            for a in range(-90, 270, 60)]


def _aa_hex_mask(size: int, r: float, ss: int = 4) -> Image.Image:
    big = Image.new('L', (size * ss, size * ss), 0)
    c = (size * ss) / 2.0
    ImageDraw.Draw(big).polygon(_hex_points(c, c, r * ss), fill=255)
    return big.resize((size, size), Image.LANCZOS)


def _piecewise_vgrad(size: int, stops: list) -> Image.Image:
    ys = np.linspace(0.0, 1.0, size, dtype=np.float32)
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    arr[:, :, 3] = 255
    pos = [s[0] for s in stops]
    for ch in range(3):
        vals = [s[1][ch] for s in stops]
        arr[:, :, ch] = np.clip(np.round(np.interp(ys, pos, vals)), 0, 255).astype(np.uint8)[:, None]
    return Image.fromarray(arr, 'RGBA')


def district(out: Path) -> dict:
    """Ancestral Grove district badge (+ _FOW) matching the official Civ6 Holy Site cool-white/slate palette."""
    src = np.asarray(Image.open(GROVE_SRC).convert('RGB'), dtype=np.float32)
    lum = 0.299 * src[:, :, 0] + 0.587 * src[:, :, 1] + 0.114 * src[:, :, 2]
    alpha = np.clip((src.max(axis=2) - 8.0) / 36.0, 0.0, 1.0)
    h, w = lum.shape
    y_norm = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    lum_lifted = np.clip(lum + 10.0 * (y_norm - 0.35) * (lum > 55), 0.0, 245.0)
    stops_x = np.array([0.0, 35.0, 50.0, 95.0, 145.0, 195.0, 228.0, 245.0], dtype=np.float32)
    stops_r = np.array([38,  48,   66,   118,  160,   212,   244,   254], dtype=np.float32)
    stops_g = np.array([49,  61,   82,   138,  181,   231,   250,   255], dtype=np.float32)
    stops_b = np.array([70,  84,   110,  168,  212,   248,   255,   255], dtype=np.float32)
    emb = np.zeros((h, w, 4), dtype=np.uint8)
    emb[:, :, 0] = np.clip(np.round(np.interp(lum_lifted, stops_x, stops_r)), 0, 255).astype(np.uint8)
    emb[:, :, 1] = np.clip(np.round(np.interp(lum_lifted, stops_x, stops_g)), 0, 255).astype(np.uint8)
    emb[:, :, 2] = np.clip(np.round(np.interp(lum_lifted, stops_x, stops_b)), 0, 255).astype(np.uint8)
    emb[:, :, 3] = np.clip(np.round(alpha * 255.0), 0, 255).astype(np.uint8)
    emblem = Image.fromarray(emb, 'RGBA')

    M = 1024
    master = Image.new('RGBA', (M, M), (0, 0, 0, 0))
    for r, stops in (
        (M * 0.488, [(0.0, (74, 89, 117)), (1.0, (82, 98, 126))]),
        (M * 0.478, [(0.02, (169, 192, 226)), (0.25, (186, 209, 234)), (0.50, (198, 221, 238)),
                     (0.78, (224, 237, 248)), (0.96, (244, 248, 253))]),
        (M * 0.448, [(0.05, (47, 59, 80)), (0.50, (55, 69, 93)), (0.95, (105, 122, 150))]),
    ):
        layer = _piecewise_vgrad(M, stops)
        layer.putalpha(_aa_hex_mask(M, r))
        master.alpha_composite(layer)

    m_face = _aa_hex_mask(M, M * 0.439)
    face = _piecewise_vgrad(M, [
        (0.06, (38, 50, 70)), (0.24, (40, 52, 73)), (0.45, (47, 60, 83)),
        (0.62, (64, 80, 108)), (0.78, (95, 112, 142)), (0.90, (124, 145, 180)), (0.96, (141, 164, 200)),
    ])
    inv_face = ImageOps.invert(m_face).filter(ImageFilter.GaussianBlur(22))
    sh_alpha = np.asarray(inv_face, dtype=np.float32) * np.linspace(0.55, 0.12, M, dtype=np.float32)[:, None]
    sh = Image.new('RGBA', (M, M), (22, 31, 46, 255))
    sh.putalpha(Image.fromarray(np.clip(sh_alpha, 0, 255).astype(np.uint8), 'L'))
    face = Image.alpha_composite(face, sh)
    face.putalpha(m_face)
    master.alpha_composite(face)

    g = art_pipeline.fit(emblem, 0.62, M)
    drop = Image.new('RGBA', (M, M), (16, 24, 38, 255))
    drop.putalpha(g.getchannel('A').filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.62)))
    master.alpha_composite(drop, (0, 2))
    master.alpha_composite(g, (0, -8))
    fow_master = art_pipeline.sepia(master, tone=(222, 196, 140), contrast=0.78, brightness=1.06)

    def scale_tile(img: Image.Image, s: int) -> Image.Image:
        im = img.resize((s, s), Image.LANCZOS)
        if s <= 32:
            rgb = im.convert('RGB').filter(ImageFilter.UnsharpMask(radius=0.8, percent=55, threshold=3)).convert('RGBA')
            rgb.putalpha(im.getchannel('A'))
            return rgb
        return im

    made = {}
    for s in GROVE_SIZES:
        made[f'{GROVE_ICON}_{s}'] = art_pipeline.emit(scale_tile(master, s), f'{GROVE_ICON}_{s}', out)
        made[f'{GROVE_ICON}_FOW_{s}'] = art_pipeline.emit(scale_tile(fow_master, s), f'{GROVE_ICON}_FOW_{s}', out)
    return made


def _fft_disk_conv(mask: np.ndarray, radius: float) -> np.ndarray:
    h, w = mask.shape
    r = int(math.ceil(radius))
    yy, xx = np.ogrid[-r:r + 1, -r:r + 1]
    disk = ((xx * xx + yy * yy) <= radius * radius).astype(np.float32)
    disk /= disk.sum()
    kh, kw = disk.shape
    fh = 1 << (h + kh - 1).bit_length()
    fw = 1 << (w + kw - 1).bit_length()
    kpad = np.zeros((fh, fw), dtype=np.float32)
    kpad[:kh, :kw] = disk
    kpad = np.roll(np.roll(kpad, -r, axis=0), -r, axis=1)
    mpad = np.zeros((fh, fw), dtype=np.float32)
    mpad[:h, :w] = mask
    return np.fft.irfft2(np.fft.rfft2(mpad) * np.fft.rfft2(kpad), s=(fh, fw))[:h, :w]


def _disk_erode(mask: np.ndarray, radius: float) -> np.ndarray:
    return np.clip((_fft_disk_conv(mask, radius) - 0.96) / 0.04, 0.0, 1.0)


def _disk_dilate(mask: np.ndarray, radius: float) -> np.ndarray:
    return np.clip(_fft_disk_conv(mask, radius) / 0.04, 0.0, 1.0)


def _amorn_constellation(out_size: int, target_w: int, cy_frac: float,
                         stroke_px: float, dot_r: float, sparkle_len: float) -> Image.Image:
    ss = 4
    S = out_size * ss
    inv = ImageOps.invert(Image.open(SYMBOL).convert('L')).point(
        lambda v: 0 if v < 25 else (255 if v > 230 else int((v - 25) * 255 / 205)))
    crop = inv.crop(inv.point(lambda v: 255 if v > 16 else 0).getbbox())
    tw = target_w * ss
    th = round(crop.height * (tw / crop.width))
    pad = Image.new('L', (S, S), 0)
    px0, py0 = (S - tw) // 2, round(S * cy_frac - th / 2.0)
    pad.paste(crop.resize((tw, th), Image.LANCZOS), (px0, py0))
    raw = np.asarray(pad, dtype=np.float32) / 255.0

    # Close only the narrow central vein of the oak leaf before tracing outer contour, then restore vein as a single line.
    close_r = max(2.0, tw * 0.015)
    closed = _disk_erode(_disk_dilate(raw, close_r), close_r)
    vein_zone = np.zeros_like(raw)
    vein_zone[int(py0 + th * 0.30):int(py0 + th * 0.72), int(px0 + tw * 0.43):int(px0 + tw * 0.57)] = 1.0
    solid_leaf = np.where(vein_zone > 0.5, np.maximum(raw, closed), raw)

    stroke_r = stroke_px * ss
    outer_line = np.clip(solid_leaf - _disk_erode(solid_leaf, stroke_r), 0.0, 1.0)
    vein_core = np.clip((solid_leaf - raw) * vein_zone * 1.4, 0.0, 1.0)
    vein_line = _disk_dilate(vein_core, stroke_r * 0.25) if stroke_r * 0.35 > 1.2 else vein_core
    line_mask = np.clip(np.maximum(outer_line, vein_line * 0.90), 0.0, 1.0)

    line_a = Image.fromarray(np.clip(np.round(line_mask * 225.0), 0, 255).astype(np.uint8), 'L')
    line_a = line_a.filter(ImageFilter.GaussianBlur(0.6))
    canvas = Image.new('RGBA', (S, S), (255, 255, 255, 0))
    base = Image.new('RGBA', (S, S), (170, 179, 188, 255))
    base.putalpha(line_a)
    canvas.alpha_composite(base)

    ys, xs = np.where(outer_line > 0.45)
    pts = np.stack([xs, ys], axis=1)
    bw, bh = xs.max() - xs.min(), ys.max() - ys.min()

    def pick(x_lo, x_hi, y_lo, y_hi, fn):
        m = ((pts[:, 0] >= xs.min() + x_lo * bw) & (pts[:, 0] <= xs.min() + x_hi * bw) &
             (pts[:, 1] >= ys.min() + y_lo * bh) & (pts[:, 1] <= ys.min() + y_hi * bh))
        sub = pts[m]
        if len(sub) == 0:
            return None
        best = sub[np.argmax(fn(sub[:, 0], sub[:, 1]))]
        return (float(best[0]), float(best[1]))

    sparkle = pick(0.76, 1.00, 0.06, 0.30, lambda x, y: x * 0.9 - y * 1.1)
    nodes = [p for p in (
        pick(0.15, 0.36, 0.00, 0.15, lambda x, y: -y * 1.5 + x * 0.3),
        pick(0.00, 0.22, 0.06, 0.30, lambda x, y: -x * 0.9 - y * 1.1),
        pick(0.00, 0.18, 0.30, 0.58, lambda x, y: -x * 1.3 - y * 0.4),
        pick(0.82, 1.00, 0.30, 0.58, lambda x, y: x * 1.3 - y * 0.4),
        pick(0.42, 0.58, 0.88, 1.00, lambda x, y: y),
        pick(0.42, 0.58, 0.20, 0.36, lambda x, y: -y),
    ) if p is not None]

    lights = Image.new('L', (S, S), 0)
    draw = ImageDraw.Draw(lights)
    dr = dot_r * ss
    for nx, ny in nodes:
        draw.ellipse((nx - dr, ny - dr, nx + dr, ny + dr), fill=255)

    sp = Image.new('L', (S, S), 0)
    if sparkle is not None:
        sx, sy = sparkle
        sl, sw = sparkle_len * ss, sparkle_len * ss * 0.095
        sd = ImageDraw.Draw(sp)
        sd.polygon([(sx, sy - sl), (sx + sw, sy - sw), (sx + sl, sy), (sx + sw, sy + sw),
                    (sx, sy + sl), (sx - sw, sy + sw), (sx - sl, sy), (sx - sw, sy - sw)], fill=255)
        cr = dr * 1.25
        sd.ellipse((sx - cr, sy - cr, sx + cr, sy + cr), fill=255)

    dot_glow = lights.filter(ImageFilter.GaussianBlur(0.65 * ss)).point(lambda v: min(255, int(v * 0.9)))
    sp_glow = sp.filter(ImageFilter.GaussianBlur(0.85 * ss)).point(lambda v: min(255, int(v * 1.15)))
    star_layer = Image.new('RGBA', (S, S), (255, 255, 255, 255))
    star_layer.putalpha(ImageChops.lighter(ImageChops.lighter(lights, dot_glow), ImageChops.lighter(sp, sp_glow)))
    canvas.alpha_composite(star_layer)
    out = canvas.convert('RGBa').resize((out_size, out_size), Image.LANCZOS).convert('RGBA')
    # Re-center the final ink bbox (including sparkle) cleanly on the requested (cx=0.5, cy=cy_frac) target.
    bbox = out.getchannel('A').point(lambda v: 255 if v > 16 else 0).getbbox()
    if bbox is not None:
        crop_out = out.crop(bbox)
        centered = Image.new('RGBA', (out_size, out_size), (255, 255, 255, 0))
        dx = round((out_size - crop_out.width) / 2.0)
        dy = round(out_size * cy_frac - crop_out.height / 2.0)
        centered.alpha_composite(crop_out, (dx, dy))
        return centered
    return out


def _amorn_solid(size: int, fill: float) -> Image.Image:
    inv = ImageOps.invert(Image.open(SYMBOL).convert('L')).point(
        lambda v: 0 if v < 25 else (255 if v > 230 else int((v - 25) * 255 / 205)))
    crop = inv.crop(inv.point(lambda v: 255 if v > 16 else 0).getbbox())
    scale = round(size * fill) / max(crop.size)
    nw, nh = max(1, round(crop.width * scale)), max(1, round(crop.height * scale))
    layer = Image.new('RGBA', (nw, nh), (255, 255, 255, 255))
    layer.putalpha(crop.resize((nw, nh), Image.LANCZOS))
    out = Image.new('RGBA', (size, size), (255, 255, 255, 0))
    out.alpha_composite(layer, ((size - nw) // 2, (size - nh) // 2))
    return out


def religion(out: Path) -> dict:
    """Amorn religion icons: 22/50 solid white; 100/270 centered thin constellation line-art (#55 #63)."""
    imgs = {
        22: _amorn_solid(22, 0.86),
        50: _amorn_solid(50, 0.84),
        100: _amorn_constellation(100, target_w=76, cy_frac=0.50, stroke_px=1.35, dot_r=1.0, sparkle_len=7.0),
        270: _amorn_constellation(270, target_w=160, cy_frac=0.50, stroke_px=2.1, dot_r=1.75, sparkle_len=14.5),
    }
    return {f'{RELIGION_ATLAS}_{s}': art_pipeline.emit(im, f'{RELIGION_ATLAS}_{s}', out) for s, im in imgs.items()}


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
    ap.add_argument('what', nargs='*', help='leader, icon, stamp, district, religion (default: leader icon stamp)')
    ap.add_argument('--out', type=Path, default=ROOT / 'src' / 'Textures')
    ap.add_argument('--preview', type=Path)
    a = ap.parse_args()
    parts = {'leader': leader, 'icon': icon, 'stamp': stamp, 'district': district, 'religion': religion}
    what = a.what or ['leader', 'icon', 'stamp']
    if set(what) - set(parts):
        ap.error('unknown part: ' + ' '.join(what))
    a.out.mkdir(parents=True, exist_ok=True)
    if a.preview:
        a.preview.mkdir(parents=True, exist_ok=True)
    for part in what:
        made = parts[part](a.out)
        for name, img in made.items():
            print(f'{name}: {img.width}x{img.height}')
        if a.preview and part in ('leader', 'stamp'):
            path = preview_stamp(made[STAMP], a.preview) if part == 'stamp' else preview_leader(made, a.preview)
            print('preview:', path)


if __name__ == '__main__':
    main()
