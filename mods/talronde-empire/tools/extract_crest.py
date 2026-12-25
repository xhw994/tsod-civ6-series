"""Extract and symmetrically reconstruct the Talronde Dragon Crest from
library/徽记与地图/洛伦五常.png (Banner #1, leftmost flag).

Matches the exact art_pipeline.py convention (pure black #000000 glyph on
pure white #FFFFFF 1024x1024 square, matching library/模组/白银帝国/图标源图/白银国徽.png),
and saves a multi-size (256..22px) leader-color QA preview.

Usage:
    python -X utf8 mods/talronde-empire/tools/extract_crest.py
"""
from __future__ import annotations

import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parents[1]
sys.path.insert(0, str(REPO / "tools"))
import paths  # noqa: E402

LIBRARY = paths.library()
BANNER = LIBRARY / "徽记与地图" / "洛伦五常.png"
OUT_SRC = LIBRARY / "模组" / "塔尔隆德帝国" / "图标源图" / "塔尔隆德国徽.png"
QA_OUT = ROOT / "art" / "generated" / "talronde_crest_qa.png"


def extract_symmetrical_crest() -> Image.Image:
    im = Image.open(BANNER).convert("RGB")
    # Crop strictly inside Banner #1 vertical frame (excluding left edge border & right golden frame)
    # Banner #1 dragon motif spans roughly x=95..310, y=155..445
    crop = im.crop((95, 155, 310, 445))
    arr = np.asarray(crop, dtype=np.float32)

    # Gold crest vs dark crimson banner cloth: use saturation/brightness contrast (gold is bright warm yellow-cream)
    lum = 0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2]
    # Subtract red-dominance darkness; cream gold has high G and B relative to burgundy cloth
    cream_score = 0.45 * arr[..., 0] + 0.45 * arr[..., 1] + 0.20 * arr[..., 2] - 0.55 * (arr[..., 0] - arr[..., 1])
    # Focus strictly inside Banner #1 vertical frame (excluding left/right golden cloth borders)
    mask = np.clip((lum - 122.0) / 36.0, 0.0, 1.0)
    mask[:, :60] = 0.0
    mask[:, 186:] = 0.0

    # Find exact vertical axis of symmetry cx in [145..162] where left half mirrors onto center diamonds
    best_cx, best_score = 152, -1e9
    for cx in range(140, 166):
        w_half = min(cx - 28, 185 - cx)
        left = mask[:, cx - w_half:cx]
        right = mask[:, cx:cx + w_half][:, ::-1]
        score = float((left * right).sum())
        if score > best_score:
            best_score = score
            best_cx = cx

    # Mirror clean left half across best_cx so even the right clipped edge is 100% intact & symmetrical
    left_full = mask[:, :best_cx + 1]
    mirrored_right = left_full[:, :-1][:, ::-1]
    sym = np.concatenate([left_full, mirrored_right], axis=1)

    # Upscale smooth float mask 8x before thresholding so edges are vector-smooth
    h, w = sym.shape
    up = cv2.resize(sym, (w * 8, h * 8), interpolation=cv2.INTER_CUBIC)
    # Mild morphological close/clean + threshold for crisp anti-aliased silhouette
    up = cv2.GaussianBlur(up, (5, 5), 1.0)
    # Slight dilation so fine inner crest elements survive 22x22 downsampling cleanly
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))
    up_bin = np.clip((up - 0.44) * 5.0, 0.0, 1.0)
    up_u8 = np.clip(up_bin * 255.0, 0, 255).astype(np.uint8)
    up_u8 = cv2.dilate(up_u8, kernel, iterations=1)
    up_u8 = cv2.GaussianBlur(up_u8, (5, 5), 0.9)

    # Crop tight to non-zero motif bbox
    alpha_im = Image.fromarray(up_u8, "L")
    bbox = alpha_im.point(lambda v: 255 if v > 32 else 0).getbbox()
    trimmed = alpha_im.crop(bbox)

    # Fit centered inside 1024x1024 square with 78% max span (clean Civ6 emblem padding)
    S = 1024
    target = int(S * 0.78)
    sc = min(target / trimmed.width, target / trimmed.height)
    nw, nh = round(trimmed.width * sc), round(trimmed.height * sc)
    glyph_a = trimmed.resize((nw, nh), Image.Resampling.LANCZOS)

    # Output pure black glyph on pure white background (#FFFFFF) for art_pipeline key=white
    canvas = Image.new("L", (S, S), 255)
    black_glyph = ImageOps.invert(glyph_a)
    canvas.paste(black_glyph, ((S - nw) // 2, (S - nh) // 2))
    return canvas.convert("RGB")


def main():
    OUT_SRC.parent.mkdir(parents=True, exist_ok=True)
    QA_OUT.parent.mkdir(parents=True, exist_ok=True)
    master = extract_symmetrical_crest()
    master.save(OUT_SRC)
    print("Saved crest master:", OUT_SRC, master.size)

    # Render QA comparison across Talronde's 3 leader palettes at 256, 80, 45, 32, 22
    glyph_alpha = ImageOps.invert(master.convert("L"))
    palettes = [
        ("Andar (Cobalt/Ice)", (28, 72, 134), (228, 238, 248)),
        ("Heragor (Slate/Gold)", (86, 94, 104), (236, 212, 142)),
        ("Enya (Snow/Glacier)", (236, 242, 248), (74, 140, 202)),
    ]
    sizes = (256, 80, 45, 32, 22)
    board = Image.new("RGB", (680, len(palettes) * 280 + 20), (24, 28, 36))
    draw = ImageDraw.Draw(board)
    for r, (_lbl, pri, sec) in enumerate(palettes):
        y0 = 20 + r * 280
        x = 24
        for sz in sizes:
            pad = max(2, sz // 16)
            disc = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
            dd = ImageDraw.Draw(disc)
            dd.ellipse((pad, pad, sz - pad - 1, sz - pad - 1), fill=pri + (255,), outline=sec + (255,), width=max(1, sz // 24))
            # Scale emblem ~70% inside disc
            es = round(sz * 0.72)
            em = Image.new("RGBA", (sz, sz), sec + (255,))
            ga = glyph_alpha.resize((es, es), Image.Resampling.LANCZOS)
            full_a = Image.new("L", (sz, sz), 0)
            full_a.paste(ga, ((sz - es) // 2, (sz - es) // 2))
            em.putalpha(full_a)
            disc.alpha_composite(em)
            board.paste(disc, (x, y0 + (256 - sz) // 2), disc)
            x += sz + 24
    board.save(QA_OUT)
    print("Saved crest QA board:", QA_OUT)


if __name__ == "__main__":
    main()
