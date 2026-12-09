"""Workshop covers: Empress Belsetia and the floating Sacred Stars Temple in the series title layout.

python -X utf8 tools/make_cover.py [--layout wide|banner|square] [--queen calm|smile] [--out FILE]

wide   1920x1080, 16:9 key-art cover (Empress left, sunlit bridge + Sacred Stars Temple right)
banner 1920x950, collection-page banner with top 130 px black safe band, no top title
square 1024x1024 Steam Workshop uploader preview (< 1 MB): editorial close-up of Empress + Sacred Stars Temple
All inputs come from the art library. Output goes to art/generated/ (not shipped in the mod).
"""
import argparse
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(p / "tools") for p in ROOT.parents if (p / "AGENTS.md").is_file()][:1]
import paths

LIBRARY = paths.library()
SILVER = LIBRARY / "模组" / "白银帝国"
BACKGROUND = SILVER / "图标源图" / "载入画面背景.png"
QUEEN = {
    "calm": SILVER / "加工图" / "贝尔塞提娅-立绘-平静-透明底.png",
    "smile": SILVER / "加工图" / "贝尔塞提娅-立绘-微笑-透明底.png",
}

LAYOUTS = {
    # canvas, plate box, title mid lines (CN, EN), black band height, top title
    "wide": dict(
        size=(1920, 1080),
        plate=(52, 742, 928, 1028),
        mid=(826, 952),
        band=0,
        top_title=True,
        bg_shift=0.62,          # favor right-side sunlit bridge, river, and Sacred Stars Temple
        queen=(0.96, 0.275, 58),  # (scale, face_x_frac, top_px) -> outstretched hand sits cleanly above plate!
        cn_size=74,
        en_size=62,
    ),
    "banner": dict(
        size=(1920, 950),
        plate=(52, 626, 928, 904),
        mid=(708, 830),
        band=130,
        top_title=False,
        bg_shift=0.66,
        queen=(0.73, 0.268, 14),
        cn_size=72,
        en_size=60,
    ),
    "square": dict(
        size=(1024, 1024),
        plate=(52, 696, 972, 978),
        mid=(778, 902),
        band=0,
        top_title=True,
        bg_shift=0.92,          # gives clean breathing space between Belsetia's hair and the Sacred Stars Temple prow
        bg_pad_top=36,          # lowers the temple spire slightly below the top wordmark for effortless readability
        queen=(1.28, 0.305, 62),
        cn_size=74,
        en_size=62,
    ),
}

GOLD = (232, 188, 86)
GOLD_INNER = (158, 128, 64)
PLATE_FILL = (10, 14, 13)       # deep obsidian with subtle Silver-Empire emerald undertone
TOP_TITLE = "Sword of Dawnbreaker"
TOP_FONT = paths.win_font("segoeuil.ttf")
TOP_SIZE, TOP_TRACK, TOP_Y = 30, 0.52, 24
TEXT_CN, TEXT_EN = "黎明之剑：白银帝国", "SoD: Silver Empire"
FONT_CN, FONT_EN = paths.win_font("simkai.ttf"), paths.win_font("Candara.ttf")
TRACK_CN, TRACK_EN = 0.06, 0.025
FACE_X = 640                    # face center column in the 1122x1402 portrait


def shade(img: Image.Image, mask: Image.Image, color=(0, 0, 0)) -> Image.Image:
    return Image.composite(Image.new("RGB", img.size, color), img, mask)


def linear_ramp(size, horizontal: bool, start: float, end: float, peak: int, power: float = 1.4) -> Image.Image:
    """Smooth nonlinear ramp from peak at `start` to 0 at `end`."""
    w, h = size
    length = w if horizontal else h
    coords = np.arange(length, dtype=np.float32)
    t = np.clip((end - coords) / max(abs(end - start), 1.0) * (1.0 if end > start else -1.0), 0.0, 1.0)
    vals = np.rint(peak * np.power(t, power)).astype(np.uint8)
    if horizontal:
        arr = np.broadcast_to(vals[None, :], (h, w)).copy()
    else:
        arr = np.broadcast_to(vals[:, None], (h, w)).copy()
    return Image.fromarray(arr, mode="L")


def radial_glow_mask(size, cx: float, cy: float, radius: float, peak: int) -> Image.Image:
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.hypot((xx - cx) / radius, (yy - cy) / (radius * 0.85))
    t = np.clip(1.0 - d, 0.0, 1.0)
    arr = np.rint(peak * np.power(t, 2.2)).astype(np.uint8)
    return Image.fromarray(arr, mode="L")


def warm_grade_queen(queen_rgba: Image.Image) -> Image.Image:
    """Subtly harmonize Belsetia's tones with the warm golden morning sunbeams from upper-right."""
    rgb = queen_rgba.convert("RGB")
    alpha = queen_rgba.getchannel("A")
    # Gentle sunlit warmth & crisp micro-contrast so she integrates naturally into the painted scene
    rgb = ImageChops.multiply(rgb, Image.new("RGB", rgb.size, (255, 250, 240)))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.04)
    rgb = ImageEnhance.Color(rgb).enhance(1.03)
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out


def place_queen(art: Image.Image, queen_path: Path, scale: float, face_x: float, top: int) -> Image.Image:
    img = Image.open(queen_path).convert("RGBA")
    img = img.resize((round(img.width * scale), round(img.height * scale)), Image.Resampling.LANCZOS)
    img = warm_grade_queen(img)
    x = round(face_x - FACE_X * scale)

    layer = Image.new("RGBA", art.size, (0, 0, 0, 0))
    layer.paste(img, (x, top), img)

    # Soft directional depth shadow cast slightly left-down away from upper-right sunlight (not a muddy zero-offset halo)
    sh_alpha = layer.getchannel("A")
    sh = Image.new("L", art.size, 0)
    sh.paste(sh_alpha, (-14, 10))
    sh = sh.filter(ImageFilter.GaussianBlur(28)).point(lambda v: int(v * 0.36))
    art = shade(art, sh, (16, 28, 24))

    art.paste(layer, (0, 0), layer)

    # Subtle golden morning sun-ray veil sweeping from upper-right Sacred Stars Temple across the composition
    w, h = art.size
    ray = radial_glow_mask((w, h), w * 0.88, h * 0.14, max(w, h) * 0.62, peak=42)
    sun_tint = Image.new("RGB", (w, h), (255, 236, 186))
    art = ImageChops.screen(art, Image.composite(sun_tint, Image.new("RGB", (w, h), (0, 0, 0)), ray))
    return art


def compose(width: int, height: int, queen_path: Path, cfg: dict, is_square: bool) -> Image.Image:
    bg = Image.open(BACKGROUND).convert("RGB")
    pad_top = cfg.get("bg_pad_top", 0)
    scale = max(width / bg.width, (height - pad_top) / bg.height)
    bg = bg.resize((round(bg.width * scale), round(bg.height * scale)), Image.Resampling.LANCZOS)
    left = round((bg.width - width) * cfg["bg_shift"])
    cropped = bg.crop((left, 0, left + width, height - pad_top))
    if pad_top > 0:
        # Seamlessly extend upper sky band by stretching the top 48px sky strip upward
        sky_strip = cropped.crop((0, 0, width, 48)).resize((width, pad_top + 24), Image.Resampling.BICUBIC)
        art = Image.new("RGB", (width, height))
        art.paste(sky_strip, (0, 0))
        art.paste(cropped, (0, pad_top))
    else:
        art = cropped

    # Gentle depth-of-field separation ONLY behind Belsetia on the left, keeping Temple + bridge + river razor-sharp!
    dof = art.filter(ImageFilter.GaussianBlur(1.4 if not is_square else 1.2))
    dof = ImageEnhance.Brightness(dof).enhance(0.93)
    dof_mask = linear_ramp((width, height), True, width * 0.22, width * 0.56, 230, power=1.2)
    art = Image.composite(dof, art, dof_mask)

    # Subtle rich filmic color/contrast lift on the sunlit landscape
    art = ImageEnhance.Contrast(art).enhance(1.05)
    art = ImageEnhance.Color(art).enhance(1.06)

    q_scale, face_frac, top = cfg["queen"]
    art = place_queen(art, queen_path, q_scale, width * face_frac, top)

    # Subtle bottom-left anchor gradient so the title plate sits grounded in rich twilight-emerald depth
    bl = radial_glow_mask((width, height), width * 0.22, height * 0.96, max(width, height) * 0.52, peak=115)
    art = shade(art, bl, (8, 16, 14))
    return art


def plate_mask(size, box, spread=0, offset=(0, 0)) -> Image.Image:
    m = Image.new("L", size, 0)
    left, top, right, bottom = box
    ImageDraw.Draw(m).rectangle(
        (left - spread + offset[0], top - spread + offset[1], right + spread + offset[0], bottom + spread + offset[1]),
        fill=255,
    )
    return m


def draw_plate(img: Image.Image, box) -> Image.Image:
    """Series black-and-gold plate refined with directional depth shadow, double gold frame, and corner accents."""
    left, top, right, bottom = box
    # Directional soft elevation shadow (offset down-left away from upper-right light; no gaudy neon glow)
    shadow = plate_mask(img.size, box, spread=2, offset=(-8, 10)).filter(ImageFilter.GaussianBlur(24))
    shadow = shadow.point(lambda v: int(v * 0.58))
    img = shade(img, shadow, (4, 8, 7))

    # Translucent obsidian-emerald plate fill (94% opaque) for refined atmospheric integration
    base_rgba = img.convert("RGBA")
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.rectangle(box, fill=PLATE_FILL + (240,))
    img = Image.alpha_composite(base_rgba, overlay).convert("RGB")

    d = ImageDraw.Draw(img)
    # Crisp primary gold outer border
    d.rectangle(box, outline=GOLD, width=3)
    # Refined inner architectural hairline frame + subtle royal corner diamond ticks
    inset = 9
    d.rectangle((left + inset, top + inset, right - inset, bottom - inset), outline=GOLD_INNER, width=1)
    r_tick = 4
    for cx, cy in (
        (left + inset, top + inset),
        (right - inset, top + inset),
        (left + inset, bottom - inset),
        (right - inset, bottom - inset),
    ):
        d.polygon([(cx, cy - r_tick), (cx + r_tick, cy), (cx, cy + r_tick), (cx - r_tick, cy)], fill=GOLD)
    return img


def draw_tracked(d: ImageDraw.ImageDraw, cx: float, text: str, font, track: float, fill,
                 mid_y=None, top_y=None, stroke: int = 1, shadow_color=None):
    extra = font.size * track
    widths = [d.textlength(ch, font=font) for ch in text]
    ink = d.textbbox((0, 0), text, font=font)
    y = top_y - ink[1] if top_y is not None else mid_y - (ink[1] + ink[3]) / 2.0
    total = sum(widths) + extra * (len(text) - 1)
    x = cx - total / 2.0
    for ch, w in zip(text, widths):
        if shadow_color is not None:
            d.text((x, y + 2), ch, font=font, fill=shadow_color, stroke_width=stroke, stroke_fill=shadow_color)
        d.text((x, y), ch, font=font, fill=fill, stroke_width=stroke, stroke_fill=fill)
        x += w + extra


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--layout", choices=sorted(LAYOUTS), default="wide")
    ap.add_argument("--queen", choices=sorted(QUEEN), default="smile")
    ap.add_argument("--out")
    a = ap.parse_args()

    cfg = LAYOUTS[a.layout]
    (width, height), band, box = cfg["size"], cfg["band"], cfg["plate"]
    art = compose(width, height - band, QUEEN[a.queen], cfg, is_square=(a.layout == "square"))

    img = Image.new("RGB", (width, height), (0, 0, 0))
    img.paste(art, (0, band))

    if cfg["top_title"]:
        # Clean subtle top scrim for effortless wordmark contrast
        peak = 165 if a.layout == "square" else 138
        img = shade(img, linear_ramp(img.size, False, 0, 122, peak, power=1.5), (8, 14, 18))

    img = draw_plate(img, box)
    d = ImageDraw.Draw(img)
    cx = (box[0] + box[2]) / 2.0

    if cfg["top_title"]:
        top_cx = width / 2.0 if a.layout == "square" else cx
        draw_tracked(
            d, top_cx, TOP_TITLE, ImageFont.truetype(TOP_FONT, TOP_SIZE), TOP_TRACK,
            (248, 246, 238), top_y=TOP_Y, stroke=0, shadow_color=(12, 18, 20),
        )

    draw_tracked(
        d, cx, TEXT_CN, ImageFont.truetype(FONT_CN, cfg["cn_size"]), TRACK_CN,
        GOLD, mid_y=cfg["mid"][0], stroke=1,
    )
    # Subtle warm hairline divider between CN & EN titles for refined typographic rhythm
    div_y = (cfg["mid"][0] + cfg["mid"][1]) / 2.0 + 4
    div_half = 110
    d.line((cx - div_half, div_y, cx + div_half, div_y), fill=GOLD_INNER, width=1)
    d.polygon([(cx, div_y - 3), (cx + 4, div_y), (cx, div_y + 3), (cx - 4, div_y)], fill=GOLD)

    draw_tracked(
        d, cx, TEXT_EN, ImageFont.truetype(FONT_EN, cfg["en_size"]), TRACK_EN,
        (238, 202, 118), mid_y=cfg["mid"][1], stroke=1,
    )

    out = Path(a.out) if a.out else ROOT / "art" / "generated" / f"TSODSilverEmpire_cover_{a.layout}.jpg"
    out.parent.mkdir(parents=True, exist_ok=True)
    for quality in (94, 90, 86):  # Steam Workshop uploader requires < 1 MB
        img.save(out, "JPEG", quality=quality, subsampling=0, optimize=True)
        if out.stat().st_size < 1_000_000:
            break
    print(f"wrote {out} ({img.width}x{img.height}, {out.stat().st_size // 1024} KB, quality {quality})")


if __name__ == "__main__":
    main()
