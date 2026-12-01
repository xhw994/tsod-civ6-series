"""Generate the high-res 2048x2048 11-Banner PBR Atlas for Oath Ring v03 (誓约石环分部件精装版).

Layout: 4 columns x 3 rows (12 slots; slots 0..10 map to non-entrance Bays 1..11 clockwise from -Y).
  - West/Left Flanking Alliance Banners (from 场景-联盟成立-誓约石环.jpg):
      Slot 0  -> Bay 1  (-120 deg, Front-West) : Sky-Blue & Gold Balance Scales (天平)
      Slot 1  -> Bay 2  (-150 deg, Mid-West)   : Ivory & Crimson Crescent-Flame (白底红焰)
      Slot 2  -> Bay 3  (-180 deg, West)       : Navy/Silver Checkered & Red Heraldic Shield (格纹纹章)
  - Prime 5 Back-Arc Official Loren P5 Banners (from 洛伦五常.png, Left -> Right across +Y):
      Slot 3  -> Bay 4  (+150 deg, Back-West)  : The Land of Flame (龙炎之国)
      Slot 4  -> Bay 5  (+120 deg, Back-NW)    : The Typhon Empire (提丰帝国)
      Slot 5  -> Bay 6  ( +90 deg, DEAD +Y)    : The Cecil Empire (塞西尔帝国)
      Slot 6  -> Bay 7  ( +60 deg, Back-NE)    : Silver Empire (白银帝国)
      Slot 7  -> Bay 8  ( +30 deg, Back-East)  : Kingdom of Io (伊奥王国)
  - East/Right Flanking Alliance Banners (from 场景-联盟成立-誓约石环.jpg):
      Slot 8  -> Bay 9  (   0 deg, East)       : Charcoal & Silver Crowned Eagle (黑底白冠鹰)
      Slot 9  -> Bay 10 ( -30 deg, Mid-East)   : Royal Lilac & Three Golden Crowns (淡紫三冠)
      Slot 10 -> Bay 11 ( -60 deg, Front-East) : Crimson & White Vertical Split / Lion Crest (红白分色狮徽)

Outputs (in modular-v03/textures/):
  - OathRing_Banners_BaseColor.png  (2048x2048 RGB)
  - OathRing_Banners_Normal.png     (2048x2048 RGB tangent-space woven linen + drapery folds)
  - OathRing_Banners_Roughness.png  (2048x2048 L; cloth ~0.78, gold piping ~0.32)
  - OathRing_Banners_Metallic.png   (2048x2048 L; cloth 0.00, gold piping 0.65)
  - banner_atlas_manifest.json      (exact UV rects for all 11 bays)
"""

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter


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


LOREN_P5_PATH = paths.library() / "徽记与地图" / "洛伦五常.png"
DEFAULT_OUT_DIR = Path(__file__).resolve().parents[1] / 'models/oath-ring/redesign-v02/modular-v03/textures'

ATLAS_W = 2048
ATLAS_H = 2048
COLS = 4
ROWS = 3
CELL_W = ATLAS_W // COLS  # 512
CELL_H = 682              # 3 * 682 = 2046 (2px spare at very bottom)
PAD_PX = 8                # Safe mipmap gutter around each slot
INNER_W = CELL_W - 2 * PAD_PX  # 496
INNER_H = CELL_H - 2 * PAD_PX  # 666

# Draw every banner on exact 1:2.0 vertical working canvas so circles/shields stay 1:1 on our 3D banner mesh!
WORK_W = 500
WORK_H = 1000

BAY_SPECS = [
    {"slot": 0,  "bay": 1,  "angle_deg": -120.0, "key": "alliance_scales",  "name": "Alliance: Balance Scales (天平)"},
    {"slot": 1,  "bay": 2,  "angle_deg": -150.0, "key": "alliance_flame",   "name": "Alliance: Crescent-Flame (白底红焰)"},
    {"slot": 2,  "bay": 3,  "angle_deg": -180.0, "key": "alliance_chequy",  "name": "Alliance: Checkered Heraldic Shield (格纹纹章)"},
    {"slot": 3,  "bay": 4,  "angle_deg":  150.0, "key": "p5_flame",         "name": "Loren P5: The Land of Flame (龙炎之国)"},
    {"slot": 4,  "bay": 5,  "angle_deg":  120.0, "key": "p5_typhon",        "name": "Loren P5: The Typhon Empire (提丰帝国)"},
    {"slot": 5,  "bay": 6,  "angle_deg":   90.0, "key": "p5_cecil",         "name": "Loren P5: The Cecil Empire (塞西尔帝国)"},
    {"slot": 6,  "bay": 7,  "angle_deg":   60.0, "key": "p5_silver",        "name": "Loren P5: Silver Empire (白银帝国)"},
    {"slot": 7,  "bay": 8,  "angle_deg":   30.0, "key": "p5_io",            "name": "Loren P5: Kingdom of Io (伊奥王国)"},
    {"slot": 8,  "bay": 9,  "angle_deg":    0.0, "key": "alliance_eagle",   "name": "Alliance: Crowned Eagle (黑底白冠鹰)"},
    {"slot": 9,  "bay": 10, "angle_deg":  -30.0, "key": "alliance_crowns",  "name": "Alliance: Three Golden Crowns (淡紫三冠)"},
    {"slot": 10, "bay": 11, "angle_deg":  -60.0, "key": "alliance_lions",   "name": "Alliance: Crimson-White Split Lions (红白分色狮徽)"},
]


def _smooth_unshadow_top(arr_u8: np.ndarray, ref_y0: float = 0.34, ref_y1: float = 0.60, max_rows: float = 0.36) -> np.ndarray:
    """Neutralize multiplicative diagonal top-edge shadow in 洛伦五常.png cleanly via smooth illumination normalization."""
    arr = arr_u8.astype(np.float32)
    h, w, _ = arr.shape
    luma = 0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2]

    # Measure clean unshadowed cloth median luminance & RGB from the middle band
    ry0, ry1 = int(h * ref_y0), int(h * ref_y1)
    mid_band = arr[ry0:ry1, int(w * 0.12):int(w * 0.88)]
    mid_luma = 0.299 * mid_band[..., 0] + 0.587 * mid_band[..., 1] + 0.114 * mid_band[..., 2]
    ref_luma = float(np.percentile(mid_luma, 42))
    ref_rgb = np.percentile(mid_band.reshape(-1, 3), 42, axis=0)

    # Estimate smooth illumination field across the upper strip using large Gaussian blur of luma
    n_rows = int(h * max_rows)
    # Build local smooth envelope (dilate bright emblem strokes down toward fabric median via quantile/blur)
    blur_im = Image.fromarray(np.clip(luma, 0, 255).astype(np.uint8), "L").filter(
        ImageFilter.GaussianBlur(radius=max(10, w // 12))
    )
    env = np.asarray(blur_im, dtype=np.float32)

    # Smooth row fade from 1.0 at top to 0.0 at n_rows
    y_fade = np.zeros((h, 1), dtype=np.float32)
    y_fade[:n_rows, 0] = np.linspace(1.0, 0.0, n_rows) ** 0.85

    # Ratio < 1.0 indicates shadowed region
    ratio = np.clip(env / max(ref_luma, 25.0), 0.06, 1.0)
    # Only lift pixels inside top fade where ratio < 0.94
    need = np.clip((0.94 - ratio) / 0.88, 0.0, 1.0) * y_fade

    # Multiplicative recovery (clamped to prevent extreme noise amplification in near-black pixels)
    gain = np.clip(1.0 / np.maximum(ratio, 0.24), 1.0, 3.6)
    lifted = arr * (1.0 + (gain - 1.0)[..., None] * y_fade[..., None])

    # For ultra-dark crushed black pixels (luma < 24 in top shadow wedge), gently blend toward clean cloth color
    crushed = np.clip((26.0 - luma) / 22.0, 0.0, 1.0) * y_fade * (ratio < 0.45)
    out = lifted * (1.0 - crushed[..., None] * 0.78) + ref_rgb[None, None, :] * (crushed[..., None] * 0.78)

    # Also apply subtle gentle blend where need > 0 to eliminate any lingering dim smudge
    out = arr * (1.0 - need[..., None]) + out * need[..., None]
    return np.clip(out, 0, 255).astype(np.uint8)


def _mirror_clean_top_half(arr_u8: np.ndarray, top_frac: float = 0.28, clean_side: str = "left") -> np.ndarray:
    """Replace shadowed top corner with its symmetric clean counterpart, smoothly feathered vertically."""
    arr = arr_u8.astype(np.float32).copy()
    h, w, _ = arr.shape
    half = w // 2
    n_rows = int(h * top_frac)
    feather = max(16, int(h * 0.05))
    r_end = min(h, n_rows + feather)

    # Build vertical weight 1.0 for y < n_rows, smooth ramp to 0 at r_end
    wy = np.ones((r_end, 1, 1), dtype=np.float32)
    if r_end > n_rows:
        wy[n_rows:r_end, 0, 0] = np.linspace(1.0, 0.0, r_end - n_rows)

    if clean_side == "left":
        src = arr[:r_end, :half][:, ::-1]
        dst = arr[:r_end, w - half:]
        # Only replace where destination is noticeably darker than symmetric source (or fully in top strip)
        src_l = src.mean(axis=2, keepdims=True)
        dst_l = dst.mean(axis=2, keepdims=True)
        darker = np.clip((src_l - dst_l - 4.0) / 22.0, 0.0, 1.0)
        w_eff = wy * np.maximum(darker, 0.85 * (wy > 0.75))
        arr[:r_end, w - half:] = dst * (1.0 - w_eff) + src * w_eff
    else:
        src = arr[:r_end, w - half:][:, ::-1]
        dst = arr[:r_end, :half]
        src_l = src.mean(axis=2, keepdims=True)
        dst_l = dst.mean(axis=2, keepdims=True)
        darker = np.clip((src_l - dst_l - 4.0) / 22.0, 0.0, 1.0)
        w_eff = wy * np.maximum(darker, 0.85 * (wy > 0.75))
        arr[:r_end, :half] = dst * (1.0 - w_eff) + src * w_eff

    return np.clip(arr, 0, 255).astype(np.uint8)


def _add_gold_piping(img: Image.Image) -> tuple[Image.Image, np.ndarray]:
    """Frame a 500x1000 banner cleanly with antique-gold woven border piping and return (img, gold_mask)."""
    w, h = img.size
    out = img.copy()
    d = ImageDraw.Draw(out)
    gold_mask = Image.new("L", (w, h), 0)
    gd = ImageDraw.Draw(gold_mask)

    gold_hi = (224, 186, 102)
    gold_mid = (196, 152, 68)
    gold_dark = (128, 92, 34)

    # Outer woven antique-gold border (16px sides, 20px top/bottom)
    bw = 16
    th = 22
    # Outer dark seam hairline
    d.rectangle((0, 0, w - 1, h - 1), outline=gold_dark, width=3)
    # Main gold band
    d.rectangle((3, 3, bw, h - 4), fill=gold_mid)
    d.rectangle((w - bw - 1, 3, w - 4, h - 4), fill=gold_mid)
    d.rectangle((3, 3, w - 4, th), fill=gold_mid)
    d.rectangle((3, h - th - 1, w - 4, h - 4), fill=gold_mid)

    # Bright inner gold highlight thread
    d.rectangle((7, 7, 11, h - 8), fill=gold_hi)
    d.rectangle((w - 12, 7, w - 8, h - 8), fill=gold_hi)
    d.rectangle((7, 8, w - 8, 13), fill=gold_hi)
    d.rectangle((7, h - 14, w - 8, h - 9), fill=gold_hi)

    # Dark inner trim line + thin inner gold pinstripe
    d.rectangle((bw + 1, th + 1, w - bw - 2, h - th - 2), outline=gold_dark, width=3)
    d.rectangle((bw + 8, th + 8, w - bw - 9, h - th - 9), outline=gold_hi, width=3)

    # Metallic mask strictly on the gold border piping
    gd.rectangle((2, 2, bw + 1, h - 3), fill=255)
    gd.rectangle((w - bw - 2, 2, w - 3, h - 3), fill=255)
    gd.rectangle((2, 2, w - 3, th + 1), fill=255)
    gd.rectangle((2, h - th - 2, w - 3, h - 3), fill=255)
    gd.rectangle((bw + 7, th + 7, w - bw - 8, h - th - 8), outline=235, width=4)

    # Subtle swallowtail V-chevron gold hem reinforcement at bottom 12% (sits cleanly BELOW all emblems!)
    v_y = int(h * 0.87)
    for col, lw in ((gold_dark, 18), (gold_mid, 12), (gold_hi, 5)):
        d.line([(0, v_y), (w // 2, h - 6), (w, v_y)], fill=col, width=lw)
    gd.line([(0, v_y), (w // 2, h - 6), (w, v_y)], fill=255, width=14)

    return out, np.asarray(gold_mask, dtype=np.float32) / 255.0


def extract_p5_banner(p5_src: Image.Image, key: str) -> tuple[Image.Image, np.ndarray]:
    """Extract and illumination-normalize one of the 5 official Loren P5 banners onto 500x1000 canvas."""
    if key == "p5_flame":
        # Left half is crisp unshadowed crimson & gold dragon flame (symmetry axis x=238)
        left = p5_src.crop((146, 24, 238, 700))
        right = left.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        w, h = left.size
        sym = Image.new("RGB", (w * 2, h))
        sym.paste(left, (0, 0))
        sym.paste(right, (w, 0))
        arr = _smooth_unshadow_top(np.asarray(sym), ref_y0=0.35, ref_y1=0.60, max_rows=0.22)
        pad = 34
        canvas = Image.new("RGB", (w * 2 + pad * 2, h), (114, 26, 40))
        canvas.paste(Image.fromarray(arr), (pad, 0))
        img = canvas

    elif key == "p5_typhon":
        # Crop strictly inside the crimson/burgundy hanging cloth (excluding dark border edge at x<388)
        crop = p5_src.crop((388, 34, 612, 725))
        arr = np.asarray(crop)
        arr = _mirror_clean_top_half(arr, top_frac=0.26, clean_side="left")
        arr = _smooth_unshadow_top(arr, ref_y0=0.40, ref_y1=0.68, max_rows=0.25)
        pad = 20
        canvas = Image.new("RGB", (crop.width + pad * 2, crop.height), (124, 24, 42))
        canvas.paste(Image.fromarray(arr), (pad, 0))
        img = canvas

    elif key == "p5_cecil":
        # Symmetry axis is x=859 -> exact symmetric crop (724..994), ending right below the 6-point star!
        crop = p5_src.crop((724, 26, 994, 650))
        arr = np.asarray(crop)
        arr = _mirror_clean_top_half(arr, top_frac=0.28, clean_side="left")
        arr = _smooth_unshadow_top(arr, ref_y0=0.34, ref_y1=0.62, max_rows=0.22)
        img = Image.fromarray(arr)

    elif key == "p5_silver":
        # Symmetry axis is x=1205; crop cleanly inside green cloth above bottom black ring
        crop = p5_src.crop((1096, 68, 1314, 712))
        arr = np.asarray(crop)
        h_s, w_s, _ = arr.shape
        n_top = int(h_s * 0.30)
        flip_top = arr[:n_top, ::-1]
        arr_f = arr.astype(np.float32)
        bright_top = np.maximum(arr_f[:n_top], flip_top.astype(np.float32))
        fade = np.linspace(1.0, 0.0, n_top)[:, None, None] ** 0.7
        arr_f[:n_top] = arr_f[:n_top] * (1.0 - fade) + bright_top * fade
        arr = np.clip(arr_f, 0, 255).astype(np.uint8)
        arr = _smooth_unshadow_top(arr, ref_y0=0.34, ref_y1=0.60, max_rows=0.36)
        img = Image.fromarray(arr)

    elif key == "p5_io":
        # Right half (1482..1610) mirrored cleanly reproduces the full symmetric sea kraken banner
        right = p5_src.crop((1482, 114, 1610, 718))
        left = right.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        w, h = right.size
        sym = Image.new("RGB", (w * 2, h))
        sym.paste(left, (0, 0))
        sym.paste(right, (w, 0))
        arr = _smooth_unshadow_top(np.asarray(sym), ref_y0=0.36, ref_y1=0.60, max_rows=0.32)
        img = Image.fromarray(arr)

    else:
        raise ValueError(f"Unknown P5 key: {key}")

    # Crisp color & contrast calibration so all 5 banners read vividly in sunlit Civ VI daylight
    img = ImageEnhance.Color(img).enhance(1.16)
    img = ImageEnhance.Contrast(img).enhance(1.08)
    img = ImageEnhance.Brightness(img).enhance(1.04)

    # Fit cleanly ABOVE the swallowtail V-hem (y=26..858) so ZERO emblems are crossed by the hem trim!
    canvas = Image.new("RGB", (WORK_W, WORK_H))
    resized = img.resize((WORK_W - 44, 832), Image.Resampling.LANCZOS)
    p5_cloth_bg = {
        "p5_flame": (118, 24, 38),
        "p5_typhon": (112, 22, 42),
        "p5_cecil": (24, 96, 150),
        "p5_silver": (84, 144, 108),
        "p5_io": (58, 86, 124),
    }
    canvas.paste(p5_cloth_bg[key], (0, 0, WORK_W, WORK_H))
    canvas.paste(resized, (22, 26))

    return _add_gold_piping(canvas)


def _draw_crown(d: ImageDraw.ImageDraw, cx: int, cy: int, scale: float, fill, outline):
    """Draw a crisp stylized medieval royal crown centered at (cx, cy)."""
    s = scale
    pts = [
        (cx - 42 * s, cy + 22 * s),
        (cx - 50 * s, cy - 22 * s),
        (cx - 24 * s, cy + 2 * s),
        (cx, cy - 34 * s),
        (cx + 24 * s, cy + 2 * s),
        (cx + 50 * s, cy - 22 * s),
        (cx + 42 * s, cy + 22 * s),
    ]
    d.polygon(pts, fill=fill, outline=outline)
    # Crown band & jewel dots
    d.rectangle((cx - 42 * s, cy + 16 * s, cx + 42 * s, cy + 30 * s), fill=fill, outline=outline, width=max(1, int(2 * s)))
    for bx, by in ((cx - 50 * s, cy - 24 * s), (cx, cy - 37 * s), (cx + 50 * s, cy - 24 * s)):
        r = 6 * s
        d.ellipse((bx - r, by - r, bx + r, by + r), fill=fill, outline=outline)
    for jx in (cx - 22 * s, cx, cx + 22 * s):
        r = 4 * s
        d.ellipse((jx - r, cy + 20 * s - r, jx + r, cy + 20 * s + r), fill=(176, 42, 48))


def _draw_rampant_lion(d: ImageDraw.ImageDraw, cx: int, cy: int, scale: float, flip_x: int, fill, accent):
    """Draw a bold heraldic rampant lion silhouette centered at (cx, cy); flip_x = +1 (faces right) or -1 (faces left)."""
    def pt(x, y):
        return (cx + flip_x * x * scale, cy + y * scale)

    # Torso & rearing chest
    body = [
        pt(-22, 42), pt(-32, 12), pt(-18, -28), pt(8, -42),
        pt(28, -22), pt(20, 14), pt(12, 48), pt(-8, 56),
    ]
    d.polygon(body, fill=fill)
    # Mane & head
    head = [
        pt(-16, -42), pt(-6, -68), pt(18, -68), pt(34, -54),
        pt(26, -38), pt(8, -32),
    ]
    d.polygon(head, fill=fill)
    # Upper & lower raised forepaws
    for dy, dx in ((-44, 48), (-16, 52)):
        d.line([pt(14, dy + 14), pt(dx, dy)], fill=fill, width=max(4, int(11 * scale)))
        d.ellipse((cx + flip_x * dx * scale - 7 * scale, cy + dy * scale - 7 * scale,
                   cx + flip_x * dx * scale + 7 * scale, cy + dy * scale + 7 * scale), fill=fill)
    # Hind legs
    d.line([pt(-14, 44), pt(-34, 84), pt(-18, 92)], fill=fill, width=max(4, int(13 * scale)))
    d.line([pt(6, 48), pt(22, 82), pt(38, 86)], fill=fill, width=max(4, int(13 * scale)))
    # S-curved tufted tail
    tail = [pt(-26, 26), pt(-56, 4), pt(-52, -32), pt(-34, -52), pt(-46, -64)]
    d.line(tail, fill=fill, width=max(3, int(8 * scale)))
    tx, ty = pt(-48, -66)
    d.ellipse((tx - 9 * scale, ty - 9 * scale, tx + 9 * scale, ty + 9 * scale), fill=fill)
    # Tiny crown above lion head
    _draw_crown(d, int(cx + flip_x * 6 * scale), int(cy - 84 * scale), 0.36 * scale, accent, fill)


def paint_alliance_banner(key: str) -> tuple[Image.Image, np.ndarray]:
    """Paint one of the 6 flanking novel alliance banners (场景-联盟成立-誓约石环.jpg) on a 500x1000 canvas."""
    w, h = WORK_W, WORK_H
    cx = w // 2
    img = Image.new("RGB", (w, h), (120, 120, 120))
    d = ImageDraw.Draw(img)

    gold = (224, 184, 92)
    gold_deep = (166, 122, 46)
    ivory = (238, 230, 210)
    crimson = (164, 38, 44)
    navy = (42, 62, 102)
    charcoal = (50, 56, 66)

    if key == "alliance_scales":
        # Bay 1: Sky-Blue & Gold Balance Scales (天平)
        bg = (102, 152, 190)
        d.rectangle((0, 0, w, h), fill=bg)
        # Subtle heraldic inner panel frame
        d.rectangle((46, 56, w - 46, h - 140), fill=(90, 140, 178), outline=(58, 98, 134), width=6)
        # Central golden pillar, pedestal & finial orb
        d.rectangle((cx - 10, 250, cx + 10, 620), fill=gold, outline=gold_deep, width=3)
        d.polygon([(cx - 82, 650), (cx + 82, 650), (cx + 52, 608), (cx - 52, 608)], fill=gold, outline=gold_deep)
        d.ellipse((cx - 24, 210, cx + 24, 258), fill=gold, outline=gold_deep, width=3)
        # Crossbeam with curled tips
        d.rectangle((cx - 152, 314, cx + 152, 334), fill=gold, outline=gold_deep, width=3)
        for sx in (-138, 138):
            px = cx + sx
            d.ellipse((px - 12, 312, px + 12, 336), fill=gold, outline=gold_deep, width=2)
            # Suspension chains
            d.line((px, 334, px - 48, 468), fill=gold, width=6)
            d.line((px, 334, px + 48, 468), fill=gold, width=6)
            d.line((px, 334, px, 468), fill=gold_deep, width=4)
            # Balance pan bowl
            d.pieslice((px - 56, 434, px + 56, 514), 0, 180, fill=gold, outline=gold_deep, width=3)
            d.rectangle((px - 58, 464, px + 58, 476), fill=(246, 216, 136), outline=gold_deep, width=2)
        # Decorative gold diamonds top & bottom
        for py in (142, 748):
            d.polygon([(cx, py - 34), (cx + 28, py), (cx, py + 34), (cx - 28, py)], fill=gold, outline=gold_deep)

    elif key == "alliance_flame":
        # Bay 2: Ivory & Crimson Crescent-Flame (白底红焰)
        d.rectangle((0, 0, w, h), fill=ivory)
        d.rectangle((46, 56, w - 46, h - 140), outline=crimson, width=6)
        # Outer crimson crescent moon cradle
        d.ellipse((cx - 134, 354, cx + 134, 622), fill=crimson)
        d.ellipse((cx - 98, 320, cx + 98, 520), fill=ivory)
        # Rising 3-tongue sacred flame inside crescent
        main_flame = [
            (cx, 224), (cx + 38, 322), (cx + 62, 412), (cx + 42, 496),
            (cx, 530), (cx - 42, 496), (cx - 62, 412), (cx - 38, 322),
        ]
        d.polygon(main_flame, fill=crimson)
        # Side flame curls
        for s in (-1, 1):
            d.polygon([
                (cx + s * 62, 316), (cx + s * 84, 384), (cx + s * 68, 456),
                (cx + s * 38, 444), (cx + s * 46, 376),
            ], fill=crimson)
        # Golden inner core flame
        d.polygon([(cx, 312), (cx + 24, 412), (cx, 482), (cx - 24, 412)], fill=gold)
        # Top & bottom ceremonial bars + diamonds
        for py in (146, 738):
            d.line((76, py, w - 76, py), fill=gold, width=7)
            d.polygon([(cx, py - 30), (cx + 24, py), (cx, py + 30), (cx - 24, py)], fill=crimson, outline=gold_deep)

    elif key == "alliance_chequy":
        # Bay 3: Navy/Silver Checkered & Red Heraldic Shield (格纹纹章)
        d.rectangle((0, 0, w, h), fill=ivory)
        sq = 56
        # Upper and lower crisp navy & silver-white chequy fields
        for row in range(18):
            for col in range(9):
                x0 = 24 + col * sq
                y0 = 24 + row * sq
                if (row + col) % 2 == 0:
                    d.rectangle((x0, y0, x0 + sq, y0 + sq), fill=navy)
                else:
                    d.rectangle((x0, y0, x0 + sq, y0 + sq), fill=(234, 238, 244))
        # Wide crisp silver-white central heraldic fess band with gold borders
        d.rectangle((24, 324, w - 24, 628), fill=(242, 244, 248))
        d.rectangle((24, 320, w - 24, 336), fill=gold)
        d.rectangle((24, 616, w - 24, 632), fill=gold)
        # Bold crimson heater shield with golden cross & inner lion emblem in the middle band!
        shield = [
            (cx - 102, 362), (cx + 102, 362), (cx + 102, 482),
            (cx + 76, 548), (cx, 594), (cx - 76, 548), (cx - 102, 482),
        ]
        d.polygon(shield, fill=crimson, outline=gold_deep)
        d.line(shield + [shield[0]], fill=gold, width=7)
        _draw_rampant_lion(d, cx, 474, 0.88, 1, ivory, gold)

    elif key == "alliance_eagle":
        # Bay 9: Charcoal & Silver Crowned Eagle (黑底白冠鹰)
        d.rectangle((0, 0, w, h), fill=charcoal)
        d.rectangle((46, 56, w - 46, h - 140), outline=gold, width=5)
        # Subtle bright central heraldic band behind eagle (just like the novel scene banner!)
        d.rectangle((50, 290, w - 50, 612), fill=(238, 238, 232))
        d.rectangle((50, 286, w - 50, 298), fill=gold)
        d.rectangle((50, 604, w - 50, 616), fill=gold)
        # Golden crown resting above the band
        _draw_crown(d, cx, 214, 1.35, gold, (26, 28, 32))
        # Crisp dark heraldic imperial spread eagle inside the silver-white panel
        ec = (44, 48, 56)
        # Body & head
        d.polygon([(cx, 356), (cx + 32, 412), (cx + 26, 502), (cx, 540), (cx - 26, 502), (cx - 32, 412)], fill=ec)
        d.ellipse((cx - 20, 316, cx + 20, 364), fill=ec)
        d.polygon([(cx + 16, 330), (cx + 44, 342), (cx + 16, 352)], fill=gold_deep)
        # Feathered wings spread wide
        for s in (-1, 1):
            d.polygon([
                (cx + s * 24, 396), (cx + s * 168, 322), (cx + s * 176, 398),
                (cx + s * 150, 474), (cx + s * 104, 526), (cx + s * 24, 478),
            ], fill=ec)
            for k in range(5):
                fy = 362 + k * 32
                d.line((cx + s * (84 - k * 8), fy, cx + s * (166 - k * 14), fy + 22), fill=(238, 238, 232), width=6)
            # Golden talons
            d.line((cx + s * 16, 514, cx + s * 56, 574), fill=gold_deep, width=8)
            d.line((cx + s * 56, 574, cx + s * 76, 582), fill=gold_deep, width=6)
            d.line((cx + s * 56, 574, cx + s * 42, 594), fill=gold_deep, width=6)
        # Tail fan
        d.polygon([(cx, 522), (cx + 50, 594), (cx, 574), (cx - 50, 594)], fill=ec)
        # Lower double gold chevrons
        for dy in (664, 718):
            d.polygon([
                (cx - 122, dy), (cx, dy + 62), (cx + 122, dy),
                (cx + 122, dy + 24), (cx, dy + 86), (cx - 122, dy + 24),
            ], fill=gold)

    elif key == "alliance_crowns":
        # Bay 10: Royal Lilac & Three Golden Crowns (淡紫三冠)
        lilac = (132, 128, 194)
        lilac_dark = (94, 90, 152)
        d.rectangle((0, 0, w, h), fill=lilac)
        d.rectangle((48, 56, w - 48, h - 140), fill=(122, 118, 184), outline=lilac_dark, width=6)
        # Ornate gold filigree diamond frame in center
        d.polygon([(cx, 186), (w - 64, 456), (cx, 726), (64, 456)], outline=gold, width=6)
        # Three Golden Crowns arranged 2-over-1 (exact match to 场景-联盟成立-誓约石环.jpg!)
        _draw_crown(d, cx - 94, 376, 1.38, gold, gold_deep)
        _draw_crown(d, cx + 94, 376, 1.38, gold, gold_deep)
        _draw_crown(d, cx, 548, 1.48, gold, gold_deep)
        # Small top & bottom golden fleur/star accents
        for py in (122, 774):
            d.polygon([(cx, py - 24), (cx + 18, py), (cx, py + 24), (cx - 18, py)], fill=gold, outline=gold_deep)

    elif key == "alliance_lions":
        # Bay 11: Crimson & White Vertical Split / Lion Crest (红白分色狮徽)
        d.rectangle((0, 0, cx, h), fill=(240, 236, 224))
        d.rectangle((cx, 0, w, h), fill=crimson)
        # Fine central golden division seam
        d.rectangle((cx - 4, 0, cx + 4, h), fill=gold)
        # Counter-changed facing rampant lions (crimson lion on left ivory half, ivory lion on right crimson half!)
        _draw_rampant_lion(d, cx - 108, 460, 1.24, +1, crimson, gold)
        _draw_rampant_lion(d, cx + 108, 460, 1.24, -1, (244, 240, 228), gold)
        # Subtle counter-changed top & bottom diamond crests
        for py in (156, 730):
            d.polygon([(cx - 108, py - 26), (cx - 84, py), (cx - 108, py + 26), (cx - 132, py)], fill=crimson)
            d.polygon([(cx + 108, py - 26), (cx + 132, py), (cx + 108, py + 26), (cx + 84, py)], fill=(244, 240, 228))

    else:
        raise ValueError(f"Unknown alliance banner key: {key}")

    return _add_gold_piping(img)


def build_banner_atlas(out_dir: Path = DEFAULT_OUT_DIR):
    out_dir.mkdir(parents=True, exist_ok=True)
    p5_src = Image.open(LOREN_P5_PATH).convert("RGB")

    # Base atlas buffers (initialize with neutral warm gold/cream fallback)
    bc_atlas = Image.new("RGB", (ATLAS_W, ATLAS_H), (44, 48, 58))
    met_atlas = np.zeros((ATLAS_H, ATLAS_W), dtype=np.float32)
    rgh_atlas = np.full((ATLAS_H, ATLAS_W), 0.78, dtype=np.float32)
    height_atlas = np.zeros((ATLAS_H, ATLAS_W), dtype=np.float32)

    # Precompute woven linen micro-texture & gentle vertical drapery fold height on INNER_W x INNER_H
    xs = np.linspace(0.0, 1.0, INNER_W, dtype=np.float32)
    ys = np.linspace(0.0, 1.0, INNER_H, dtype=np.float32)
    gx, gy = np.meshgrid(xs, ys)
    rng = np.random.default_rng(202603)
    coarse = (
        np.asarray(
            Image.fromarray(rng.integers(0, 255, (14, 18), dtype=np.uint8))
            .resize((INNER_W, INNER_H), Image.Resampling.BICUBIC),
            dtype=np.float32,
        )
        / 255.0
        - 0.5
    )
    # Soft vertical ceremonial drapery folds + fine linen warp/weft weave
    drape = 0.28 * np.cos(2.0 * math.pi * (2.5 * gx + 0.04 * gy)) + 0.10 * np.sin(2.0 * math.pi * (1.0 * gx))
    weave = 0.14 * np.sin(gx * 740.0) * np.cos(gy * 960.0) + 0.08 * np.sin(gx * 1480.0)
    cloth_h = drape + weave + 0.12 * coarse
    # Gentle cloth lighting shading from folds (keep crisp & luminous)
    fold_shade = (5.5 * drape + 3.0 * coarse)[..., None]

    manifest_slots = []

    for spec in BAY_SPECS:
        slot = spec["slot"]
        key = spec["key"]
        col_i = slot % COLS
        row_i = slot // COLS
        cx0 = col_i * CELL_W
        cy0 = row_i * CELL_H

        if key.startswith("p5_"):
            b_img, g_mask = extract_p5_banner(p5_src, key)
        else:
            b_img, g_mask = paint_alliance_banner(key)

        # Resize banner & gold mask into INNER_W x INNER_H (496 x 666)
        b_res = b_img.resize((INNER_W, INNER_H), Image.Resampling.LANCZOS)
        g_res = (
            np.asarray(
                Image.fromarray(np.clip(g_mask * 255.0, 0, 255).astype(np.uint8), "L")
                .resize((INNER_W, INNER_H), Image.Resampling.BILINEAR),
                dtype=np.float32,
            )
            / 255.0
        )

        # Apply subtle cloth drapery modulation
        b_arr = np.clip(np.asarray(b_res, dtype=np.float32) + fold_shade, 0, 255).astype(np.uint8)
        b_final = Image.fromarray(b_arr, "RGB")

        # Build padded cell (512 x 682) by edge-replicating 8px gutter so mipmaps NEVER bleed!
        cell_arr = np.pad(b_arr, ((PAD_PX, PAD_PX), (PAD_PX, PAD_PX), (0, 0)), mode="edge")
        bc_atlas.paste(Image.fromarray(cell_arr, "RGB"), (cx0, cy0))

        # Metallic: 0.00 on woven cloth, 0.65 on antique-gold border piping!
        met_inner = np.clip(g_res * 0.65, 0.0, 0.68)
        met_cell = np.pad(met_inner, ((PAD_PX, PAD_PX), (PAD_PX, PAD_PX)), mode="edge")
        met_atlas[cy0 : cy0 + CELL_H, cx0 : cx0 + CELL_W] = met_cell

        # Roughness: 0.78 on matte woven linen cloth, 0.32 on antique-gold piping!
        rgh_inner = np.clip(0.78 * (1.0 - g_res) + 0.32 * g_res + 0.03 * coarse, 0.26, 0.86)
        rgh_cell = np.pad(rgh_inner, ((PAD_PX, PAD_PX), (PAD_PX, PAD_PX)), mode="edge")
        rgh_atlas[cy0 : cy0 + CELL_H, cx0 : cx0 + CELL_W] = rgh_cell

        # Height for tangent normal map: woven cloth + raised gold embroidery piping
        h_inner = cloth_h + 0.32 * g_res
        h_cell = np.pad(h_inner, ((PAD_PX, PAD_PX), (PAD_PX, PAD_PX)), mode="edge")
        height_atlas[cy0 : cy0 + CELL_H, cx0 : cx0 + CELL_W] = h_cell

        # Exact UV rect in Blender UV convention (u=0 left, v=0 BOTTOM, v=1 TOP!)
        # Add 2px extra safety inset inside INNER rect
        u0 = (cx0 + PAD_PX + 2) / ATLAS_W
        u1 = (cx0 + CELL_W - PAD_PX - 2) / ATLAS_W
        # Image y=0 is top -> v=1.0; image y=ATLAS_H is bottom -> v=0.0
        v_top = 1.0 - (cy0 + PAD_PX + 2) / ATLAS_H
        v_bot = 1.0 - (cy0 + CELL_H - PAD_PX - 2) / ATLAS_H
        manifest_slots.append({
            **spec,
            "px_rect": [cx0 + PAD_PX, cy0 + PAD_PX, cx0 + CELL_W - PAD_PX, cy0 + CELL_H - PAD_PX],
            "uv_rect": [round(u0, 6), round(v_bot, 6), round(u1, 6), round(v_top, 6)],
        })

    # Slot 11 (bottom-right spare tile): clean antique gold metallic crossbar swatch (for banner top rods & rings!)
    s11_x0, s11_y0 = 3 * CELL_W, 2 * CELL_H
    bar_x = np.linspace(0, 1, CELL_W, dtype=np.float32)
    bar_y = np.linspace(0, 1, CELL_H, dtype=np.float32)
    bgx, bgy = np.meshgrid(bar_x, bar_y)
    gold_bar = np.zeros((CELL_H, CELL_W, 3), dtype=np.float32)
    sheen = 14.0 * np.cos(2.0 * math.pi * bgy) + 6.0 * np.sin(8.0 * math.pi * bgx)
    gold_bar[..., 0] = np.clip(218 + sheen, 0, 255)
    gold_bar[..., 1] = np.clip(174 + sheen * 0.85, 0, 255)
    gold_bar[..., 2] = np.clip(78 + sheen * 0.50, 0, 255)
    bc_atlas.paste(Image.fromarray(gold_bar.astype(np.uint8), "RGB"), (s11_x0, s11_y0))
    met_atlas[s11_y0 : s11_y0 + CELL_H, s11_x0 : s11_x0 + CELL_W] = 0.78
    rgh_atlas[s11_y0 : s11_y0 + CELL_H, s11_x0 : s11_x0 + CELL_W] = 0.28

    # Compute crisp tangent-space Normal map from height_atlas
    gy_h, gx_h = np.gradient(height_atlas)
    nx = -gx_h * 0.85
    ny = gy_h * 0.85
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5], axis=-1)

    bc_path = out_dir / "OathRing_Banners_BaseColor.png"
    nrm_path = out_dir / "OathRing_Banners_Normal.png"
    rgh_path = out_dir / "OathRing_Banners_Roughness.png"
    met_path = out_dir / "OathRing_Banners_Metallic.png"

    bc_atlas.save(bc_path, optimize=True)
    Image.fromarray(np.clip(nrm * 255.0, 0, 255).astype(np.uint8), "RGB").save(nrm_path, optimize=True)
    Image.fromarray(np.clip(rgh_atlas * 255.0, 0, 255).astype(np.uint8), "L").save(rgh_path, optimize=True)
    Image.fromarray(np.clip(met_atlas * 255.0, 0, 255).astype(np.uint8), "L").save(met_path, optimize=True)

    manifest = {
        "atlas_size": [ATLAS_W, ATLAS_H],
        "grid": [COLS, ROWS],
        "banner_count": len(manifest_slots),
        "gold_rod_uv_rect": [
            round((s11_x0 + 32) / ATLAS_W, 6),
            round(1.0 - (s11_y0 + CELL_H - 32) / ATLAS_H, 6),
            round((s11_x0 + CELL_W - 32) / ATLAS_W, 6),
            round(1.0 - (s11_y0 + 32) / ATLAS_H, 6),
        ],
        "bays": manifest_slots,
    }
    (out_dir / "banner_atlas_manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"Wrote 2048x2048 11-Banner PBR Atlas -> {out_dir}")
    print(f"  Bays: {len(manifest_slots)} | Cloth Roughness mean={rgh_atlas[met_atlas < 0.1].mean():.3f} | Gold Metallic max={met_atlas.max():.3f}")


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_OUT_DIR
    build_banner_atlas(out)
