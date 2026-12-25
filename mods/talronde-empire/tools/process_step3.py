"""Leaders and national crest: read the masters in library/模组/塔尔隆德帝国/图标源图/,
clean existing canon backgrounds (remove black letterbox bars & watermarks),
perform fringe-free magenta keying -> 加工图/*-透明底.png,
bake all Civ6 Leader & Civilization Crest DDS/TEX files,
and emit comprehensive QA previews (leader icons, setup placards, diplomacy & loading comps).

Usage:
    python -X utf8 mods/talronde-empire/tools/process_step3.py
"""
from __future__ import annotations

import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parents[1]

sys.path.insert(0, str(REPO / "tools"))
import paths  # noqa: E402
SUITE = paths.suite()
LIBRARY = paths.library()
sys.path.insert(0, str(SUITE / "scripts" / "make"))
import art_pipeline  # noqa: E402

SRC_DIR = LIBRARY / "模组" / "塔尔隆德帝国" / "图标源图"
PROC_DIR = LIBRARY / "模组" / "塔尔隆德帝国" / "加工图"
TEX_DIR = ROOT / "src" / "Textures"
GEN_DIR = ROOT / "art" / "generated"

LEADER_ICON_SIZES = (256, 80, 64, 55, 50, 48, 45, 32)
CIV_SIZES = (22, 30, 32, 36, 44, 45, 48, 50, 64, 80, 128, 200, 256)
ICON_MARGIN = 12 / 256


def clean_canon_backgrounds():
    """Crop black bars + remove corner watermarks/signatures from library canon scenes cleanly."""
    # 1. Heragor BG: 上层塔尔隆德-神殿.jpg (2560x1440 with black bars top/bottom & tight watermark bottom-right)
    p1 = LIBRARY / "地点与场景" / "上层塔尔隆德-神殿.jpg"
    arr1 = np.asarray(Image.open(p1).convert("RGB"))
    row_mean = arr1.mean(axis=(1, 2))
    ys = np.where(row_mean > 8)[0]
    y0, y1 = int(ys[0]) + 4, int(ys[-1]) - 4
    col_mean = arr1[y0:y1].mean(axis=(0, 2))
    xs = np.where(col_mean > 8)[0]
    x0, x1 = int(xs[0]) + 4, int(xs[-1]) - 4
    cropped1 = arr1[y0:y1, x0:x1].copy()
    h1, w1 = cropped1.shape[:2]
    wm1 = np.zeros((h1, w1), dtype=np.uint8)
    # Tight bounding box around the white/blue '黎明之剑 / The Sword of Dawn' watermark
    ry0, ry1, rx0, rx1 = int(h1 * 0.77), h1, int(w1 * 0.81), w1
    sub1 = cropped1[ry0:ry1, rx0:rx1].astype(np.float32)
    lum1 = sub1.mean(axis=2)
    # Catch both bright white strokes AND dim icy-cyan 'The Sword of Dawn' strokes (cool B > R) on warm brown stone
    cool_text1 = (sub1[..., 2] - sub1[..., 0] > 10.0) & (lum1 > 32.0)
    bright_text1 = (lum1 > 102.0)
    text_m1 = (cool_text1 | bright_text1).astype(np.uint8) * 255
    text_m1 = cv2.dilate(text_m1, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)), iterations=1)
    wm1[ry0:ry1, rx0:rx1] = text_m1
    inpainted1 = cv2.inpaint(cv2.cvtColor(cropped1, cv2.COLOR_RGB2BGR), wm1, 8, cv2.INPAINT_TELEA)
    out1 = ImageOps.fit(Image.fromarray(cv2.cvtColor(inpainted1, cv2.COLOR_BGR2RGB)), (1920, 1080), Image.Resampling.LANCZOS)
    out1.save(PROC_DIR / "赫拉戈尔背景.png")
    print("Cleaned Heragor BG -> 加工图/赫拉戈尔背景.png", out1.size)

    # 2. Enya Diplomacy/Setup BG: 上层塔尔隆德设定更新，云顶神殿.jpg (2549x1277, tight watermark bottom-right)
    p2 = LIBRARY / "地点与场景" / "上层塔尔隆德设定更新，云顶神殿.jpg"
    arr2 = np.asarray(Image.open(p2).convert("RGB"))
    h2, w2 = arr2.shape[:2]
    wm2 = np.zeros((h2, w2), dtype=np.uint8)
    ry0, ry1, rx0, rx1 = int(h2 * 0.78), h2, int(w2 * 0.80), w2
    sub2 = arr2[ry0:ry1, rx0:rx1].astype(np.float32)
    lum2 = sub2.mean(axis=2)
    text_m2 = ((lum2 > np.median(lum2) + 20) | ((sub2[..., 2] - sub2[..., 0] > 10) & (lum2 > 38))).astype(np.uint8) * 255
    text_m2 = cv2.dilate(text_m2, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (8, 8)), iterations=1)
    wm2[ry0:ry1, rx0:rx1] = text_m2
    inpainted2 = cv2.inpaint(cv2.cvtColor(arr2, cv2.COLOR_RGB2BGR), wm2, 8, cv2.INPAINT_TELEA)
    out2 = ImageOps.fit(Image.fromarray(cv2.cvtColor(inpainted2, cv2.COLOR_BGR2RGB)), (1920, 1080), Image.Resampling.LANCZOS)
    out2.save(PROC_DIR / "恩雅背景.png")
    print("Cleaned Enya BG -> 加工图/恩雅背景.png", out2.size)

    # 3. Enya Loading BG: 永恒摇篮庇护下的塔尔隆德.jpg (clean dark void replacement on bottom-right signature)
    p3 = LIBRARY / "地点与场景" / "永恒摇篮庇护下的塔尔隆德.jpg"
    arr3 = np.asarray(Image.open(p3).convert("RGB")).copy()
    h3, w3 = arr3.shape[:2]
    bg_dark = np.median(arr3[:24, :24], axis=(0, 1))
    # Smoothly fade out signature corner [y > 0.66*h3, x > 0.60*w3] directly into matching void tone
    ry0, rx0 = int(h3 * 0.66), int(w3 * 0.60)
    yy = np.clip((np.arange(h3)[:, None] - ry0) / (h3 * 0.14), 0.0, 1.0)
    xx = np.clip((np.arange(w3)[None, :] - rx0) / (w3 * 0.14), 0.0, 1.0)
    void_w = (xx * yy)[..., None]
    arr3_f = arr3.astype(np.float32) * (1.0 - void_w) + bg_dark[None, None, :] * void_w
    im3 = Image.fromarray(np.clip(np.rint(arr3_f), 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    a_grad = np.ones((h3, w3), dtype=np.float32)
    fade_w = 110
    ramp = np.linspace(0.0, 1.0, fade_w, dtype=np.float32)
    a_grad[:, :fade_w] *= ramp[None, :]
    a_grad[:, -fade_w:] *= ramp[::-1][None, :]
    im3.putalpha(Image.fromarray(np.rint(a_grad * 255.0).astype(np.uint8), "L"))
    canvas3 = Image.new("RGBA", (1920, 1080), tuple(int(v) for v in bg_dark) + (255,))
    sc3 = 1080 / h3
    nw3 = round(w3 * sc3)
    resized3 = im3.resize((nw3, 1080), Image.Resampling.LANCZOS)
    canvas3.alpha_composite(resized3, ((1920 - nw3) // 5, 0))
    canvas3.convert("RGB").save(PROC_DIR / "永恒摇篮背景.png")
    print("Cleaned Cradle BG -> 加工图/永恒摇篮背景.png", canvas3.size)


def key_magenta_clean(img: Image.Image) -> Image.Image:
    """Global fringe-free magenta chroma keying (clears enclosed gaps too, safe for skin/gold/white/crimson)."""
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # Pure magenta has huge min(R, B) - G (~180..255); skin/gold/white/crimson-eyes have <= ~25
    mag_excess = np.minimum(r, b) - g
    alpha = np.clip(1.0 - (mag_excess - 30.0) / 88.0, 0.0, 1.0)

    # Despill semi-transparent anti-aliased fringe where mag_excess > 12
    out_rgb = rgb.copy()
    fringe = (alpha > 0.01) & ((alpha < 0.995) | (mag_excess > 24.0))
    limit = g + 18.0
    for c_idx in (0, 2):
        ch = out_rgb[..., c_idx]
        over = fringe & (ch > limit)
        unmixed = np.clip((ch - (1.0 - alpha) * 255.0) / np.maximum(alpha, 0.08), 0.0, 255.0)
        blended = np.minimum(ch, np.maximum(unmixed, g + 10.0))
        out_rgb[..., c_idx] = np.where(over, blended, ch)

    rgba = np.dstack([np.clip(np.rint(out_rgb), 0, 255), np.clip(np.rint(alpha * 255.0), 0, 255)]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def crop_leader_disc(cutout: Image.Image, head_box: tuple[int, int, int, int], bg_rgba: tuple[int, int, int, int]) -> Image.Image:
    # Support slightly negative top/side coordinates via transparent-padded canvas so tall crowns get clean headroom
    x0, y0, x1, y1 = head_box
    cw, ch = x1 - x0, y1 - y0
    pad_crop = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    pad_crop.alpha_composite(cutout, (-x0, -y0))
    return art_pipeline.leader_disc(pad_crop, backing=bg_rgba[:3])


def frame_setup_neutral(cutout: Image.Image, torso_x_src: int, scale_mult: float = 1.0) -> Image.Image:
    """Place torso center at x=325 of 712x1024 LeaderPlacard visible window (x 75..576), bottom flush."""
    setup_w, setup_h = 712, 1024
    bbox = cutout.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
    trimmed = cutout.crop(bbox)
    # Shift torso_x relative to trimmed
    tx = torso_x_src - bbox[0]
    scale = (setup_h / trimmed.height) * scale_mult
    nw, nh = round(trimmed.width * scale), round(trimmed.height * scale)
    resized = trimmed.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (setup_w, setup_h), (0, 0, 0, 0))
    px = round(325 - tx * scale)
    py = setup_h - nh
    canvas.alpha_composite(resized, (px, py))
    return canvas


def frame_fallback_full(cutout: Image.Image, align_x: float = 0.55) -> Image.Image:
    """Place cutout in 825x1024 with bottom flush, clean top headroom (~6-8%), NO edge feathering."""
    w, h = 825, 1024
    bbox = cutout.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
    trimmed = cutout.crop(bbox)
    # Reserve top 6% headroom unless original already reaches full height
    max_h = round(h * 0.94)
    sc = min(max_h / trimmed.height, w / trimmed.width * 1.15)
    nw, nh = round(trimmed.width * sc), round(trimmed.height * sc)
    # Ensure width isn't awkwardly tiny on left while right edge can extend cleanly off right side
    resized = trimmed.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # Position right-aligned or weighted so left body stays cleanly unclipped and right exits cleanly if wide
    if nw <= w:
        px = round((w - nw) * align_x)
    else:
        px = w - nw
    py = h - nh
    canvas.alpha_composite(resized, (px, py))
    return canvas


def emit_civ_and_loyalty():
    crest_src = Image.open(SRC_DIR / "塔尔隆德国徽.png")
    keyed = art_pipeline.key(crest_src, "white")
    glyph = art_pipeline.fit(art_pipeline._white(keyed), 0.78)
    for s in CIV_SIZES:
        art_pipeline.emit(glyph.resize((s, s), Image.Resampling.LANCZOS), f"ICON_CIVILIZATION_TSOD_TALRONDE_{s}", TEX_DIR)

    # Loyalty Overlay (512) & Pressure (128) matching art_pipeline.cmd_loyalty
    wglyph = art_pipeline._white(keyed)
    overlay = art_pipeline.halo(512, 165, 40, 150)
    overlay.alpha_composite(art_pipeline.fit(wglyph, 0.45, 512))
    art_pipeline.emit(overlay, "LOYALTY_OVERLAY_TSOD_TALRONDE", TEX_DIR, kind="lens")
    art_pipeline.emit(art_pipeline.fit(wglyph, 0.34, 128), "LOYALTY_PRESSURE_TSOD_TALRONDE", TEX_DIR, kind="lens")
    print(f"Emitted {len(CIV_SIZES)} civ crest textures + loyalty overlay/pressure")


def process_leaders():
    # Head square crops carefully centered on face + crown/horns (inspected 1024x1024 masters)
    specs = {
        "ANDAR": {
            "src": "安达尔立绘.png",
            "cutout": "安达尔立绘-透明底.png",
            "head_box": (110, 65, 745, 700),       # centers dragon head + horns inside circle
            "disc_bg": (20, 48, 92, 255),
            "torso_x": 490,
            "setup_scale": 0.95,
            "setup_bg": "安达尔背景.png",
        },
        "HERAGOR": {
            "src": "赫拉戈尔立绘.png",
            "cutout": "赫拉戈尔立绘-透明底.png",
            "head_box": (195, -5, 795, 595),      # comfortable headroom above crown tip, full chin & gold collar centered
            "disc_bg": (56, 62, 70, 255),
            "torso_x": 512,
            "setup_scale": 0.94,
            "setup_bg": PROC_DIR / "赫拉戈尔背景.png",
        },
        "ENYA": {
            "src": "恩雅立绘.png",
            "cutout": "恩雅立绘-透明底.png",
            "head_box": (310, 92, 690, 472),       # face+crown dead-center in circular disc
            "disc_bg": (34, 72, 114, 255),
            "torso_x": 470,
            "setup_scale": 0.93,
            "setup_bg": PROC_DIR / "恩雅背景.png",
            "load_bg": PROC_DIR / "永恒摇篮背景.png",
        },
    }

    qa_rows = []
    diplo_qa = Image.new("RGB", (1920, 540 * 3 + 20), (16, 20, 26))

    for idx, (ldr, cfg) in enumerate(specs.items()):
        leader_id = f"LEADER_TSOD_TALRONDE_{ldr}"
        raw = Image.open(SRC_DIR / cfg["src"])
        cut = key_magenta_clean(raw)
        cut.save(PROC_DIR / cfg["cutout"])

        # 1. Leader circular icon (32..256)
        disc = crop_leader_disc(cut, cfg["head_box"], cfg["disc_bg"])
        for sz in LEADER_ICON_SIZES:
            art_pipeline.emit(disc.resize((sz, sz), Image.Resampling.LANCZOS), f"ICON_{leader_id}_{sz}", TEX_DIR)

        # 2. Setup screen _NEUTRAL (712x1024 close torso crop)
        neutral = frame_setup_neutral(cut, cfg["torso_x"], cfg["setup_scale"])
        art_pipeline.emit(neutral, f"{leader_id}_NEUTRAL", TEX_DIR)

        # 3. Loading foreground & Diplomacy Fallback (825x1024, full width, no blur)
        fallback = frame_fallback_full(cut, align_x=0.72)
        art_pipeline.emit(fallback, f"{leader_id}_LOADING_FOREGROUND", TEX_DIR)
        art_pipeline.emit(fallback, f"FALLBACK_NEUTRAL_{leader_id}", TEX_DIR, fallback=True)

        # 4. Backgrounds (1920x1080, 8 MB each in the package): setup, loading and diplomacy share one picture unless load_bg names another
        def load_bg(path_or_name):
            p = Path(path_or_name) if isinstance(path_or_name, Path) else (SRC_DIR / path_or_name)
            return ImageOps.fit(Image.open(p).convert("RGBA"), (1920, 1080), Image.Resampling.LANCZOS)

        bg_setup = load_bg(cfg["setup_bg"])
        art_pipeline.emit(bg_setup, f"{leader_id}_BACKGROUND", TEX_DIR)
        if "load_bg" in cfg:
            art_pipeline.emit(load_bg(cfg["load_bg"]), f"{leader_id}_LOADING_BACKGROUND", TEX_DIR)

        # Composite QA rows: [setup crop | icon 256+45 | diplomacy 1920x1080 @ half-scale]
        setup_card = bg_setup.copy().crop((0, 0, 712, 1024))
        setup_card.alpha_composite(neutral)
        diplo_comp = bg_setup.copy()
        # Simulate DiplomacyActionView speaking at x=0.60*1920
        dx = round(1920 * 0.60)
        diplo_comp.alpha_composite(fallback.crop((0, 0, 1920 - dx, 1024)), (dx, 540 - 512))
        diplo_comp_small = diplo_comp.convert("RGB").resize((960, 540), Image.Resampling.LANCZOS)

        diplo_qa.paste(setup_card.convert("RGB").resize((376, 540), Image.Resampling.LANCZOS), (12, idx * 540 + 10))
        diplo_qa.paste(disc.resize((256, 256), Image.Resampling.LANCZOS), (410, idx * 540 + 60), disc.resize((256, 256), Image.Resampling.LANCZOS))
        diplo_qa.paste(disc.resize((64, 64), Image.Resampling.LANCZOS), (410, idx * 540 + 340), disc.resize((64, 64), Image.Resampling.LANCZOS))
        diplo_qa.paste(disc.resize((45, 45), Image.Resampling.LANCZOS), (490, idx * 540 + 340), disc.resize((45, 45), Image.Resampling.LANCZOS))
        diplo_qa.paste(disc.resize((32, 32), Image.Resampling.LANCZOS), (550, idx * 540 + 340), disc.resize((32, 32), Image.Resampling.LANCZOS))
        diplo_qa.paste(diplo_comp_small, (700, idx * 540 + 10))
        print(f"Processed all textures for {leader_id}")

    diplo_qa.save(GEN_DIR / "talronde_leaders_qa.png")
    print("Saved QA sheet ->", GEN_DIR / "talronde_leaders_qa.png")


def main():
    for folder in (PROC_DIR, TEX_DIR, GEN_DIR):
        folder.mkdir(parents=True, exist_ok=True)
    clean_canon_backgrounds()
    emit_civ_and_loyalty()
    process_leaders()


if __name__ == "__main__":
    main()
