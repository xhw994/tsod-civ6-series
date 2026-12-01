"""Paint the upgraded 2048x2048 PBR Landmark atlas for Oath Ring v02.

Run with standard Python (Pillow + numpy):
    python -X utf8 tools/oath_ring_v02_textures.py models/oath-ring/redesign-v02/textures
"""

from math import cos, pi, sin
from pathlib import Path
import sys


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


SIZE = 512
TILES = (
    'ivory', 'marble_floor', 'stone_trim', 'gold',
    'beam', 'rune_jade', 'water', 'foliage',
    'flag_flame', 'flag_typhon', 'flag_cecil', 'flag_silver',
    'flag_io', 'flag_scales', 'flag_eagle', 'flag_ember',
)

LOREN_P5_PATH = paths.library() / "徽记与地图" / "洛伦五常.png"


def _clear_top_shadow(arr, fabric_rgb, rows_frac=0.22):
    """Smoothly remove the dark top-edge shadow overlay from the source Loren P5 collage."""
    import numpy as np

    out = arr.astype(np.float32).copy()
    h = out.shape[0]
    n_rows = max(1, int(h * rows_frac))
    # Only lift very dark shadowed pixels near top where the source collage had a black shadow wedge
    lum = out[:n_rows].mean(axis=2, keepdims=True)
    row_fade = np.linspace(1.0, 0.0, n_rows)[:, None, None] ** 1.15
    target = np.asarray(fabric_rgb, dtype=np.float32)[None, None, :]
    dark_mask = np.clip((58.0 - lum) / 48.0, 0.0, 1.0) * row_fade
    out[:n_rows] = out[:n_rows] * (1.0 - dark_mask * 0.88) + target * (dark_mask * 0.88)
    return np.clip(out, 0, 255).astype(np.uint8)


def _extract_p5_banner(src_img, key):
    """Extract and cleanly restore one of the 5 official Loren P5 banners."""
    import numpy as np
    from PIL import Image, ImageDraw, ImageEnhance

    if key == 'flag_flame':
        left = src_img.crop((144, 22, 238, 715))
        right = left.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        w, h = left.size
        sym = Image.new('RGB', (w * 2, h))
        sym.paste(left, (0, 0))
        sym.paste(right, (w, 0))
        pad = 44
        canvas = Image.new('RGB', (w * 2 + pad * 2, h), (112, 28, 42))
        canvas.paste(sym, (pad, 0))
        d = ImageDraw.Draw(canvas)
        d.rectangle((0, 0, 10, h), fill=(208, 170, 94))
        d.rectangle((canvas.width - 11, 0, canvas.width, h), fill=(208, 170, 94))
        d.rectangle((14, 0, 18, h), fill=(176, 136, 70))
        d.rectangle((canvas.width - 19, 0, canvas.width - 15, h), fill=(176, 136, 70))
        arr = _clear_top_shadow(np.asarray(canvas), (112, 28, 42), 0.16)
        img = Image.fromarray(arr)
    elif key == 'flag_typhon':
        crop = src_img.crop((378, 30, 620, 745))
        arr = _clear_top_shadow(np.asarray(crop), (76, 26, 48), 0.24)
        img = Image.fromarray(arr)
        pad = 26
        canvas = Image.new('RGB', (img.width + pad * 2, img.height), (138, 28, 46))
        canvas.paste(img, (pad, 0))
        d = ImageDraw.Draw(canvas)
        d.rectangle((0, 0, 8, canvas.height), fill=(62, 18, 30))
        d.rectangle((canvas.width - 9, 0, canvas.width, canvas.height), fill=(62, 18, 30))
        img = canvas
    elif key == 'flag_cecil':
        crop = src_img.crop((720, 26, 1000, 712))
        arr = _clear_top_shadow(np.asarray(crop), (38, 96, 138), 0.22)
        img = Image.fromarray(arr)
    elif key == 'flag_silver':
        right = src_img.crop((1205, 58, 1342, 720))
        left = right.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        w, h = right.size
        sym = Image.new('RGB', (w * 2, h))
        sym.paste(left, (0, 0))
        sym.paste(right, (w, 0))
        arr = _clear_top_shadow(np.asarray(sym), (78, 128, 96), 0.22)
        img = Image.fromarray(arr)
    elif key == 'flag_io':
        right = src_img.crop((1482, 102, 1612, 725))
        left = right.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        w, h = right.size
        sym = Image.new('RGB', (w * 2, h))
        sym.paste(left, (0, 0))
        sym.paste(right, (w, 0))
        arr = _clear_top_shadow(np.asarray(sym), (64, 96, 122), 0.20)
        img = Image.fromarray(arr)
    else:
        raise ValueError(key)

    img = ImageEnhance.Color(img).enhance(1.14)
    img = ImageEnhance.Contrast(img).enhance(1.06)
    img = img.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    return img


def _paint_coalition_banner(key, x, y, noise, fine):
    """Paint crisp regal coalition heraldic banners on a 1:2.27 vertical canvas so 3D proportions are exact."""
    import numpy as np
    from PIL import Image, ImageDraw

    fold = 9 * np.cos(2 * np.pi * (3.0 * x + 0.06 * y)) + 8 * noise + 1.8 * fine
    weave = 0.22 * np.sin(x * 860) * np.cos(y * 920)
    relief = 0.32 * np.cos(2 * np.pi * 3.0 * x) + weave

    palettes = {
        'flag_scales': ((98, 150, 188), (222, 184, 92), (56, 94, 126)),
        'flag_eagle': ((52, 56, 64), (218, 180, 94), (242, 242, 238)),
        'flag_ember': ((232, 220, 194), (202, 160, 80), (170, 48, 44)),
    }
    base_rgb, gold_rgb, accent_rgb = palettes[key]

    # Paint on true 1:2.27 vertical aspect (280 x 636) then resize to 512x512 so 3D mesh un-stretches cleanly!
    bw, bh = 280, 636
    img = Image.new('RGB', (bw, bh), base_rgb)
    d = ImageDraw.Draw(img)
    cx = bw // 2

    # Outer gold & inner heraldic borders
    d.rectangle((0, 0, 14, bh), fill=gold_rgb)
    d.rectangle((bw - 14, 0, bw, bh), fill=gold_rgb)
    d.rectangle((20, 0, 25, bh), fill=gold_rgb)
    d.rectangle((bw - 25, 0, bw - 20, bh), fill=gold_rgb)
    d.rectangle((0, 0, bw, 16), fill=gold_rgb)
    d.rectangle((0, bh - 18, bw, bh), fill=gold_rgb)

    if key == 'flag_scales':
        d.rectangle((34, 34, bw - 34, bh - 38), outline=accent_rgb, width=4)
        # Pillar & base
        d.rectangle((cx - 5, 175, cx + 5, 420), fill=gold_rgb)
        d.polygon([(cx - 44, 434), (cx + 44, 434), (cx + 28, 412), (cx - 28, 412)], fill=gold_rgb)
        d.ellipse((cx - 14, 148, cx + 14, 176), fill=gold_rgb)
        # Crossbeam & hanging pans
        d.rectangle((cx - 86, 214, cx + 86, 226), fill=gold_rgb)
        for sx in (-78, 78):
            px = cx + sx
            d.line((px, 224, px - 26, 308), fill=gold_rgb, width=4)
            d.line((px, 224, px + 26, 308), fill=gold_rgb, width=4)
            d.pieslice((px - 32, 286, px + 32, 336), 0, 180, fill=gold_rgb)
            d.line((px - 32, 311, px + 32, 311), fill=(246, 218, 138), width=4)
        # Top & bottom diamond ornaments
        for py in (98, 515):
            d.polygon([(cx, py - 24), (cx + 20, py), (cx, py + 24), (cx - 20, py)], fill=gold_rgb)

    elif key == 'flag_eagle':
        d.rectangle((34, 34, bw - 34, bh - 38), outline=gold_rgb, width=3)
        # Gold crown
        d.polygon([(cx - 28, 134), (cx - 34, 102), (cx - 14, 118), (cx, 92),
                   (cx + 14, 118), (cx + 34, 102), (cx + 28, 134)], fill=gold_rgb)
        # Eagle body & head
        d.polygon([(cx, 176), (cx + 22, 222), (cx + 18, 338), (cx, 376), (cx - 18, 338), (cx - 22, 222)],
                  fill=accent_rgb)
        d.ellipse((cx - 14, 146, cx + 14, 184), fill=accent_rgb)
        d.polygon([(cx + 11, 158), (cx + 28, 166), (cx + 11, 172)], fill=gold_rgb)
        # Feathered wings
        for sign in (-1, 1):
            d.polygon([
                (cx + sign * 18, 220),
                (cx + sign * 98, 174),
                (cx + sign * 104, 232),
                (cx + sign * 88, 284),
                (cx + sign * 62, 322),
                (cx + sign * 18, 290),
            ], fill=accent_rgb)
            for k in range(4):
                fy = 204 + k * 27
                d.line((cx + sign * (58 - k * 6), fy, cx + sign * (98 - k * 8), fy + 16),
                       fill=(52, 56, 64), width=4)
            d.line((cx + sign * 12, 346, cx + sign * 36, 404), fill=gold_rgb, width=5)
            d.line((cx + sign * 36, 404, cx + sign * 48, 412), fill=gold_rgb, width=4)
            d.line((cx + sign * 36, 404, cx + sign * 26, 422), fill=gold_rgb, width=4)
        # Tail fan
        d.polygon([(cx, 360), (cx + 36, 434), (cx, 414), (cx - 36, 434)], fill=accent_rgb)
        # Double gold chevron at bottom
        for dy in (482, 514):
            d.polygon([(cx - 72, dy), (cx, dy + 42), (cx + 72, dy), (cx + 72, dy + 16),
                       (cx, dy + 58), (cx - 72, dy + 16)], fill=gold_rgb)

    elif key == 'flag_ember':
        d.rectangle((34, 34, bw - 34, bh - 38), outline=accent_rgb, width=4)
        # Crimson crescent cup
        d.ellipse((cx - 76, 224, cx + 76, 376), fill=accent_rgb)
        d.ellipse((cx - 56, 206, cx + 56, 320), fill=base_rgb)
        # Rising teardrop flame
        d.polygon([
            (cx, 178), (cx + 26, 242), (cx + 34, 286), (cx + 18, 324),
            (cx, 336), (cx - 18, 324), (cx - 34, 286), (cx - 26, 242),
        ], fill=accent_rgb)
        d.polygon([(cx, 232), (cx + 12, 276), (cx, 308), (cx - 12, 276)], fill=gold_rgb)
        # Ornamental top/bottom gold dividers & crimson diamonds
        for py in (106, 496):
            d.line((52, py, bw - 52, py), fill=gold_rgb, width=5)
            d.polygon([(cx, py - 20), (cx + 16, py), (cx, py + 20), (cx - 16, py)], fill=accent_rgb)

    img = img.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    col = np.asarray(img, dtype=float) + fold[..., None]
    return Image.fromarray(np.uint8(col.clip(0, 255))), relief, 0.14


def make_atlas(output: Path):
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter

    output.mkdir(parents=True, exist_ok=True)
    x, y = np.meshgrid(np.linspace(0, 1, SIZE), np.linspace(0, 1, SIZE))
    rng = np.random.default_rng(2026)
    noise = (
        np.asarray(
            Image.fromarray(rng.integers(0, 255, (16, 16), dtype=np.uint8))
            .resize((SIZE, SIZE), Image.Resampling.BICUBIC)
        )
        / 255.0
        - 0.5
    )
    med_noise = (
        np.asarray(
            Image.fromarray(rng.integers(0, 255, (48, 48), dtype=np.uint8))
            .resize((SIZE, SIZE), Image.Resampling.BICUBIC)
        )
        / 255.0
        - 0.5
    )
    fine = rng.normal(0, 1, (SIZE, SIZE))
    atlas = {kind: Image.new('RGB', (SIZE * 4, SIZE * 4)) for kind in ('B', 'N', 'G')}

    def paint(rgb, value, relief, gloss):
        color = np.broadcast_to(np.asarray(rgb, dtype=float), (SIZE, SIZE, 3)).copy()
        color += np.broadcast_to(value, x.shape)[..., None]
        height = np.broadcast_to(relief, x.shape).astype(float).copy()
        return Image.fromarray(np.uint8(color.clip(0, 255))), height, gloss

    veins = np.exp(
        -np.abs(np.sin(2 * np.pi * (1.8 * x + 1.2 * y + 0.18 * np.sin(7 * y) + 0.14 * noise))) * 16
    )

    p5_src = Image.open(LOREN_P5_PATH).convert('RGB')

    for index, tile in enumerate(TILES):
        if tile == 'ivory':
            # Warm sunlit carved ivory-white marble
            image, height, gloss = paint(
                (238, 229, 206),
                12 * noise + 6 * med_noise + 1.4 * fine - 10 * veins,
                0.55 * noise + 0.25 * med_noise + 0.08 * fine - 0.22 * veins,
                0.26,
            )
            # Subtle ashlar horizontal masonry lines
            d = ImageDraw.Draw(image)
            for py in (128, 256, 384):
                d.line((0, py, SIZE, py), fill=(208, 196, 170), width=2)
                height[max(0, py - 1):min(SIZE, py + 2), :] -= 0.14

        elif tile == 'marble_floor':
            # Luminous pale cream-ivory courtyard flagstone paving
            image, height, gloss = paint(
                (242, 234, 212),
                10 * noise + 5 * med_noise + 1.2 * fine - 7 * veins,
                0.45 * noise + 0.20 * med_noise - 0.16 * veins,
                0.30,
            )
            d = ImageDraw.Draw(image)
            # Clean stone flagstone joints (4x4 staggered courses)
            for row in range(4):
                py = row * 128
                d.line((0, py, SIZE, py), fill=(196, 183, 156), width=3)
                height[max(0, py - 1):min(SIZE, py + 2), :] -= 0.22
                offset = 64 if row % 2 else 0
                for col_i in range(4):
                    px = (col_i * 128 + offset) % SIZE
                    d.line((px, py, px, py + 128), fill=(202, 189, 162), width=3)
                    height[py:py + 128, max(0, px - 1):min(SIZE, px + 2)] -= 0.20

        elif tile == 'stone_trim':
            # Carved warm cream-limestone trim with subtle shadow shading for capitals/curbs/stairs
            image, height, gloss = paint(
                (224, 212, 184),
                14 * noise + 7 * med_noise + 1.5 * fine - 11 * veins,
                0.65 * noise + 0.30 * med_noise - 0.22 * veins,
                0.22,
            )
            # Subtle bevel highlight near top/bottom edges
            d = ImageDraw.Draw(image)
            d.rectangle((0, 0, SIZE, 18), fill=(242, 232, 206))
            d.rectangle((0, SIZE - 18, SIZE, SIZE), fill=(186, 173, 146))
            height[:18, :] += 0.16
            height[SIZE - 18:, :] -= 0.16

        elif tile == 'gold':
            # Rich antique brushed gold / gilded bronze with warm depth
            sheen = 18 * np.cos(2 * np.pi * (y * 1.0 + 0.15 * x)) + 11 * noise + 4 * med_noise + 1.3 * fine
            image, height, gloss = paint((212, 160, 58), sheen, 0.28 * noise + 0.15 * med_noise, 0.78)
            # Subtle fine hammered leaf-rib detail
            d = ImageDraw.Draw(image)
            for px in range(32, SIZE, 64):
                d.line((px, 0, px, SIZE), fill=(184, 134, 42), width=2)
                height[:, max(0, px - 1):min(SIZE, px + 2)] -= 0.08

        elif tile == 'beam':
            # Continuous carved ivory-and-gold elven scrollwork frieze for the 360° ring beam
            image, height, gloss = paint(
                (234, 222, 194),
                10 * noise + 5 * med_noise - 8 * veins,
                0.45 * noise - 0.15 * veins,
                0.28,
            )
            d = ImageDraw.Draw(image)
            # Recessed carved frieze trough
            d.rectangle((0, 68, SIZE, SIZE - 68), fill=(214, 199, 166))
            height[68:SIZE - 68, :] -= 0.18
            # Upper and lower antique-gold trim fillets
            for y0, y1 in ((52, 74), (SIZE - 74, SIZE - 52)):
                d.rectangle((0, y0, SIZE, y1), fill=(212, 170, 80))
                height[y0:y1, :] += 0.25
            # Carved elven scrolling vine waves along frieze
            mask = Image.new('L', (SIZE, SIZE), 0)
            md = ImageDraw.Draw(mask)
            pts = []
            for px in range(0, SIZE + 4, 4):
                py = int(256 + 78 * sin(2 * pi * px / 128.0))
                pts.append((px, py))
            md.line(pts, fill=230, width=14)
            for cx in range(32, SIZE, 64):
                sign = 1 if (cx // 64) % 2 == 0 else -1
                cy = 256 + sign * 58
                md.ellipse((cx - 32, cy - 32, cx + 32, cy + 32), outline=210, width=9)
                md.ellipse((cx - 10, cy - 10, cx + 10, cy + 10), fill=255)
                # Flanking carved acanthus leaves
                md.polygon([
                    (cx, 256 - sign * 12),
                    (cx - 24, 256 - sign * 62),
                    (cx, 256 - sign * 88),
                    (cx + 24, 256 - sign * 62),
                ], fill=215)
            # Subtle shadow offset + raised warm ivory-gold relief
            shadow_m = mask.filter(ImageFilter.GaussianBlur(4))
            image.paste((168, 152, 122), (0, 6), mask=shadow_m)
            image.paste((246, 236, 208), mask=mask)
            # Gold highlight centers
            for cx in range(32, SIZE, 64):
                sign = 1 if (cx // 64) % 2 == 0 else -1
                cy = 256 + sign * 58
                d.ellipse((cx - 8, cy - 8, cx + 8, cy + 8), fill=(224, 184, 88))
            height += np.asarray(mask.filter(ImageFilter.GaussianBlur(1.8))) / 260.0

        elif tile == 'rune_jade':
            # Softly glowing pale jade-emerald runic table strip & luminous crystal lanterns
            glow_y = np.exp(-((y - 0.5) / 0.32) ** 2)
            base_c = np.zeros((SIZE, SIZE, 3), dtype=float)
            base_c[..., 0] = 68 + 86 * glow_y + 12 * noise
            base_c[..., 1] = 162 + 64 * glow_y + 14 * noise
            base_c[..., 2] = 128 + 62 * glow_y + 12 * noise
            image = Image.fromarray(np.uint8(base_c.clip(0, 255)))
            height = 0.25 * noise + 0.15 * med_noise
            gloss = 0.68

            d = ImageDraw.Draw(image)
            # Gold borders along top & bottom edges (frame the inlaid table rune track!)
            d.rectangle((0, 0, SIZE, 44), fill=(210, 160, 62))
            d.rectangle((0, SIZE - 44, SIZE, SIZE), fill=(210, 160, 62))
            d.rectangle((0, 44, SIZE, 56), fill=(142, 118, 80))
            d.rectangle((0, SIZE - 56, SIZE, SIZE - 44), fill=(142, 118, 80))
            height[:44, :] += 0.24
            height[SIZE - 44:, :] += 0.24

            # Glowing pale elven geometric runes along the center strip
            rmask = Image.new('L', (SIZE, SIZE), 0)
            rd = ImageDraw.Draw(rmask)
            for i, cx in enumerate(range(48, SIZE, 64)):
                cy = 256
                kind = i % 4
                if kind == 0:
                    rd.polygon([(cx, cy - 60), (cx + 24, cy), (cx, cy + 60), (cx - 24, cy)], outline=255, width=9)
                    rd.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=255)
                elif kind == 1:
                    rd.line((cx, cy - 62, cx, cy + 62), fill=255, width=9)
                    rd.arc((cx - 28, cy - 42, cx + 28, cy + 18), 200, 340, fill=255, width=9)
                    rd.line((cx - 22, cy + 20, cx + 22, cy - 14), fill=255, width=8)
                elif kind == 2:
                    rd.ellipse((cx - 26, cy - 26, cx + 26, cy + 26), outline=255, width=9)
                    rd.line((cx - 30, cy + 52, cx + 30, cy - 52), fill=255, width=8)
                else:
                    rd.line((cx - 20, cy - 56, cx + 20, cy, cx - 20, cy + 56), fill=255, width=9)
                    rd.ellipse((cx + 10, cy - 46, cx + 26, cy - 30), fill=255)
            halo = rmask.filter(ImageFilter.GaussianBlur(12))
            image.paste((194, 255, 228), mask=halo)
            image.paste((248, 255, 245), mask=rmask)
            height += np.asarray(rmask.filter(ImageFilter.GaussianBlur(1.5))) / 260.0

        elif tile == 'water':
            # Crystal-clear sky-reflecting azure spring pool ("一汪清泉") with subtle sunken square rune stone!
            dx = x - 0.5
            dy = y - 0.5
            rad = np.sqrt(dx * dx + dy * dy)
            sky_grad = np.clip(0.55 - 0.45 * dy + 0.25 * dx, 0, 1)
            ripples = (
                np.sin(52 * rad + 4.5 * noise) * 0.45
                + np.sin(88 * x + 36 * y + 5 * noise) * np.cos(62 * y - 28 * x + 4 * noise) * 0.55
            )
            caustics = np.maximum(0.0, ripples - 0.48) ** 2 * 65.0

            col = np.zeros((SIZE, SIZE, 3), dtype=float)
            # Clear luminous azure-sky turquoise water (brighter center + soft diagonal sky sheen)
            rim_depth = np.clip(rad / 0.50, 0, 1) ** 1.65
            sky_bloom = np.exp(-((dx + 0.08) ** 2 / 0.10 + (dy + 0.12) ** 2 / 0.07)) * 42.0
            col[..., 0] = 132 + 56 * sky_grad + sky_bloom - 52 * rim_depth + 14 * noise + caustics * 0.8
            col[..., 1] = 208 + 32 * sky_grad + sky_bloom * 0.85 - 32 * rim_depth + 12 * noise + caustics
            col[..., 2] = 230 + 20 * sky_grad + sky_bloom * 0.60 - 16 * rim_depth + 10 * noise + caustics
            image = Image.fromarray(np.uint8(col.clip(0, 255)))
            height = 0.14 * ripples + 0.08 * noise
            gloss = 0.90

            # Subtle sunken carved square & diamond stone oath-basin visible through crystal water!
            overlay = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
            od = ImageDraw.Draw(overlay)
            # Outer submerged square rim
            od.rectangle((108, 108, 404, 404), outline=(186, 232, 242, 138), width=12)
            od.rectangle((124, 124, 388, 388), outline=(92, 158, 182, 124), width=6)
            # Inscribed diamond & diagonal oath geometry
            od.polygon([(256, 118), (394, 256), (256, 394), (118, 256)], outline=(196, 242, 250, 142), width=9)
            od.ellipse((212, 212, 300, 300), outline=(180, 230, 242, 120), width=6)
            overlay = overlay.filter(ImageFilter.GaussianBlur(1.4))
            image = Image.alpha_composite(image.convert('RGBA'), overlay).convert('RGB')

        elif tile == 'foliage':
            # Left half (u: 0.0..0.5): Lush sunlit emerald-lime grass turf for outer plinth!
            # Right half (u: 0.5..1.0): Dense overlapping vibrant ivy/moss leaves for overhanging beam vines!
            half_w = SIZE // 2
            image = Image.new('RGB', (SIZE, SIZE))
            height = np.zeros((SIZE, SIZE), dtype=float)

            # Left half: lush lawn grass
            gx, gy = x[:, :half_w], y[:, :half_w]
            gn = noise[:, :half_w]
            gmn = med_noise[:, :half_w]
            grass_col = np.zeros((SIZE, half_w, 3), dtype=float)
            grass_col[..., 0] = 114 + 34 * gn + 18 * gmn + 16 * (0.5 - gy)
            grass_col[..., 1] = 158 + 38 * gn + 22 * gmn + 22 * (0.5 - gy)
            grass_col[..., 2] = 56 + 16 * gn + 10 * gmn
            grass_img = Image.fromarray(np.uint8(grass_col.clip(0, 255)))
            gd = ImageDraw.Draw(grass_img)
            g_rng = np.random.default_rng(771)
            for _ in range(900):
                bx = g_rng.uniform(0, half_w)
                by = g_rng.uniform(0, SIZE)
                blen = g_rng.uniform(8, 20)
                ang = g_rng.uniform(-0.35, 0.35)
                s = int(g_rng.integers(-18, 26))
                gd.line(
                    (bx, by, bx + blen * sin(ang), by - blen * cos(ang)),
                    fill=(max(40, min(220, 118 + s)), max(70, min(235, 166 + s)), max(25, min(140, 58 + s // 2))),
                    width=2,
                )
            image.paste(grass_img, (0, 0))
            height[:, :half_w] = 0.25 * gn + 0.35 * gmn + 0.08 * fine[:, :half_w]

            # Right half: dense overlapping lush ivy & moss leaves
            ivy_img = Image.new('RGB', (half_w, SIZE), (54, 92, 34))
            ivy_rel = Image.new('L', (half_w, SIZE), 50)
            ib = ImageDraw.Draw(ivy_img)
            ir = ImageDraw.Draw(ivy_rel)
            l_rng = np.random.default_rng(919)
            for _ in range(520):
                cx = l_rng.uniform(-14, half_w + 14)
                cy = l_rng.uniform(-14, SIZE + 14)
                ang = l_rng.uniform(0, 2 * pi)
                length = l_rng.uniform(11, 26)
                shade = int(l_rng.integers(0, 56))
                ax, ay = cos(ang), sin(ang)
                pts = [
                    (cx + length * (s * ax - t * ay), cy + length * (s * ay + t * ax))
                    for s, t in ((-0.95, 0), (-0.42, -0.52), (0.28, -0.44), (1.0, 0), (0.28, 0.44), (-0.42, 0.52))
                ]
                ib.polygon(pts, fill=(72 + shade, 118 + shade, 38 + shade // 2))
                ib.line(
                    (pts[0], (cx + 0.62 * length * ax, cy + 0.62 * length * ay)),
                    fill=(104 + shade, 148 + shade, 54 + shade // 2),
                    width=1,
                )
                ir.polygon(pts, fill=min(255, 84 + 2 * shade))
            image.paste(ivy_img, (half_w, 0))
            height[:, half_w:] = np.asarray(ivy_rel.filter(ImageFilter.GaussianBlur(1.2))) / 170.0
            gloss = 0.24

        elif tile in {'flag_flame', 'flag_typhon', 'flag_cecil', 'flag_silver', 'flag_io'}:
            image = _extract_p5_banner(p5_src, tile)
            # Subtle fabric weave + gentle vertical drapery folds in normal map
            fold_n = 0.30 * np.cos(2 * np.pi * 3.0 * x) + 0.18 * np.sin(x * 840) * np.cos(y * 900)
            # Slightly modulate color with subtle drapery shading so cloth feels dimensional
            arr = np.asarray(image, dtype=float)
            arr += (6.0 * np.cos(2 * np.pi * 3.0 * x) + 4.0 * noise)[..., None]
            image = Image.fromarray(np.uint8(arr.clip(0, 255)))
            height = fold_n + 0.12 * noise
            gloss = 0.15

        else:
            image, height, gloss = _paint_coalition_banner(tile, x, y, noise, fine)

        grad_y, grad_x = np.gradient(height)
        normal = np.stack((-grad_x * 0.95, grad_y * 0.95, np.ones_like(grad_x)), -1)
        normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
        normal_img = Image.fromarray(np.uint8(np.rint((normal * 0.5 + 0.5) * 255)))
        gloss_val = np.uint8(np.clip((gloss + 0.025 * noise) * 255, 0, 255))
        gloss_img = Image.fromarray(gloss_val).convert('RGB')

        anchor = (index % 4 * SIZE, index // 4 * SIZE)
        for kind, tile_img in (('B', image), ('N', normal_img), ('G', gloss_img)):
            atlas[kind].paste(tile_img, anchor)

    for kind, img in atlas.items():
        stem = output / f'TSOD_OathRing_{kind}'
        img.save(stem.with_suffix('.png'))
        img.save(stem.with_suffix('.tga'))
    print(f'Wrote 2048x2048 PBR Landmark atlas (B/N/G .png + .tga) to {output}')


if __name__ == '__main__':
    make_atlas(Path(sys.argv[1]))
