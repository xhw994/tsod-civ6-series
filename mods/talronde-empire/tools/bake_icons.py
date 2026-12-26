"""Bake the painted icon and moment masters of the library into the textures under src/Textures.

Masters: library/模组/塔尔隆德帝国/图标源图/<name>.png, painted after docs/icon-prompts.md.
Leaders and the national crest are baked by process_step3.py; the atlas SQL and the XLPs by setup_talronde_art.py.

Usage (from the repository root):
    python -X utf8 mods/talronde-empire/tools/bake_icons.py             every master in the table
    python -X utf8 mods/talronde-empire/tools/bake_icons.py 蛋 秘银      only masters whose name contains one of the words
A contact sheet of what was baked goes to art/generated/icons_qa.png.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parents[1] / "tools"))
import paths  # noqa: E402

sys.path.insert(0, str(paths.suite() / "scripts" / "make"))
import art_pipeline as art  # noqa: E402

SRC_DIR = paths.library() / "模组" / "塔尔隆德帝国" / "图标源图"
TEX_DIR = ROOT / "src" / "Textures"
GEN_DIR = ROOT / "art" / "generated"
LANCZOS = Image.Resampling.LANCZOS

BUTTON_SIZES = [38, 50, 80, 256]
RELIC_SIZES = [45, 64, 256]
# Hexagon colors measured on the official ICON_DISTRICT_COMMERCIAL_HUB_256
COMMERCIAL_HUB = {"outer": (222, 212, 108), "rim": (96, 84, 18), "top": (146, 134, 34),
                  "bottom": (198, 184, 62), "light": (245, 238, 148)}

# master, kind, texture name
JOBS = [
    ("秘银宝库区域图案", "district", "ICON_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT"),
    ("极限竞技场建筑", "building", "ICON_BUILDING_TSOD_TALRONDE_EXTREME_ARENA"),
    ("纯血巨龙单位图标", "unit", "ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON"),
    ("纯血巨龙单位肖像", "portrait", "ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_PORTRAIT"),
    ("秘银龙使单位图标", "unit", "ICON_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY"),
    ("秘银龙使单位肖像", "portrait", "ICON_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY_PORTRAIT"),
    ("元素畸变单位图标", "unit", "ICON_UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION"),
    ("元素畸变单位肖像", "portrait", "ICON_UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION_PORTRAIT"),
    ("成年礼项目", "project", "ICON_PROJECT_TSOD_TALRONDE_COMING_OF_AGE"),
    ("蛋认领按钮", "button", "ICON_TSOD_TALRONDE_EGG_CLAIM"),
    ("人龙切换按钮", "button", "ICON_TSOD_TALRONDE_DRAGON_SWITCH"),
    ("秘银宝库历史时刻", "moment", "MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT"),
    ("极限竞技场历史时刻", "moment", "MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA"),
    ("纯血巨龙历史时刻", "moment", "MOMENT_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON"),
    ("成年礼开始历史时刻", "moment", "MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START"),
    ("成年礼结束历史时刻", "moment", "MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END"),
    ("守护者之盾遗物", "relic", "ICON_GREATWORK_TSOD_TALRONDE_GUARDIAN_SHIELD"),
    ("第三颗辅助心脏", "relic", "ICON_GREATWORK_TSOD_TALRONDE_MELITA_RELIC_1"),
    ("恶龙与骑士", "relic", "ICON_GREATWORK_TSOD_TALRONDE_MELITA_RELIC_2"),
    ("梅丽塔单位图标", "unit", "ICON_UNIT_TSOD_TALRONDE_MELITA"),
    ("梅丽塔单位肖像", "portrait", "ICON_UNIT_TSOD_TALRONDE_MELITA_PORTRAIT"),
    ("蓝龙梅丽塔肖像", "portrait", "ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON_PORTRAIT"),
]

# Portraits that are cropped closer than the whole figure: box in the 1024 px master
CROP = {"纯血巨龙单位肖像": (65, 10, 960, 905), "蓝龙梅丽塔肖像": (74, 20, 949, 895)}


def key_magenta(img: Image.Image) -> Image.Image:
    """Cut the subject off its magenta ground; the ground color is read from the border of the picture.

    Only a narrow band around the ground fades, so purple cloth inside the figure stays solid."""
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    border = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    excess_of_border = np.minimum(border[:, 0], border[:, 2]) - border[:, 1]
    ground = np.median(border[excess_of_border > 120], axis=0) if (excess_of_border > 120).mean() > 0.3 else None
    if ground is None:
        sys.exit("bake_icons: the ground is not magenta")
    excess = (np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]) / (min(ground[0], ground[2]) - ground[1])
    band = Image.fromarray(((excess > 0.6) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * (img.width // 170) + 1))
    near = np.asarray(band) > 0
    alpha = np.where(near, np.clip(1.0 - (excess - 0.10) / 0.34, 0.0, 1.0), 1.0)
    out = rgb.copy()
    # Subtract the ground from mixed pixels, then hold red and blue near green: no pink rim
    a = alpha[..., None]
    mixed = near & (alpha > 0.0)
    unmixed = np.clip((rgb - (1.0 - a) * ground) / np.maximum(a, 0.08), 0.0, 255.0)
    unmixed[..., [0, 2]] = np.minimum(unmixed[..., [0, 2]], unmixed[..., 1:2] + 18.0)
    out[mixed] = np.where((excess[..., None] > 0.07), unmixed, rgb)[mixed]
    return Image.fromarray(np.dstack([out, alpha * 255.0]).round().astype(np.uint8), "RGBA")


def outlined(img: Image.Image, width: float, ink: tuple[int, int, int]) -> Image.Image:
    """Even dark contour of `width` pixels, as on the official building and great work icons."""
    k = 4
    big = img.getchannel("A").resize((img.width * k, img.height * k), LANCZOS)
    big = big.filter(ImageFilter.MaxFilter(2 * max(1, round(width * k)) + 1)).filter(ImageFilter.GaussianBlur(k / 2))
    out = art.solid(ink, big.resize(img.size, LANCZOS))
    out.alpha_composite(img)
    return out


def emit(img: Image.Image, name: str, sizes: list[int], ink: tuple[int, int, int] | None = None) -> None:
    for size in sizes:
        small = img.resize((size, size), LANCZOS)
        art.emit(outlined(small, max(0.75, 1.3 * size / 256), ink) if ink else small, f"{name}_{size}", TEX_DIR)


def bake(master: str, kind: str, name: str) -> Image.Image:
    src = Image.open(SRC_DIR / f"{master}.png").convert("RGB")
    if kind == "moment":
        plate = ImageOps.fit(src, art.MOMENT_SIZE, LANCZOS)
        plate = art.moment_tone(plate, sketch=False)
        plate.putalpha(art.moment_edge(plate.size, seed=sum(name.encode())))
        art.emit(plate, name, TEX_DIR)
        return plate
    if kind == "unit":
        glyph = Image.new("RGBA", src.size, (255, 255, 255, 0))
        glyph.putalpha(src.convert("L").point(lambda v: max(0, min(255, (v - 64) * 2))))
        main, fow = art.unit_glyph(glyph)
        emit(main, name, art.SIZES["unit"])
        emit(fow, f"{name}_FOW", art.SIZES["unit"])
        return main
    if kind == "district":
        # Keep the outer vault circle's dark recess so the bold silver dragon head stays sharp at 22x22 px
        keyed = art.key_black(src, threshold=22)
        arr = np.asarray(keyed).copy()
        rgb_src = np.asarray(src)
        # Only pixels OUTSIDE the circular vault emblem (flood-filled border) stay transparent;
        # interior dark vault face becomes deep warm bronze-charcoal for crisp 22px dragon silhouette contrast.
        alpha_in = arr[..., 3] > 0
        h, w = alpha_in.shape
        yy, xx = np.ogrid[:h, :w]
        # Find emblem bounding circle from keyed non-transparent pixels
        ys, xs = np.where(alpha_in)
        cx, cy = (xs.min() + xs.max()) / 2.0, (ys.min() + ys.max()) / 2.0
        rad = min(xs.max() - xs.min(), ys.max() - ys.min()) * 0.455
        inside_vault = ((xx - cx) ** 2 + (yy - cy) ** 2) <= rad ** 2
        dark_interior = inside_vault & (arr[..., 3] < 245)
        arr[dark_interior, 0] = 36
        arr[dark_interior, 1] = 34
        arr[dark_interior, 2] = 28
        arr[dark_interior, 3] = 255
        # Make bright silver emblem slightly crisper against the dark vault recess
        glyph = Image.fromarray(arr, "RGBA")
        # Boost contrast slightly on bright metallic dragon/ring pixels
        main = art.badge(glyph, COMMERCIAL_HUB, 0.80)
        emit(main, name, art.SIZES["district"])
        emit(art.sepia(main, tone=(222, 196, 140), contrast=0.72, brightness=1.05), f"{name}_FOW", art.SIZES["district"])
        return main
    cut = key_magenta(src)
    if kind == "portrait":
        if master in CROP:
            main = cut.resize((1024, 1024), LANCZOS).crop(CROP[master]).resize((1024, 1024), LANCZOS)
        else:
            # The figure stands on the lower edge and its longer side fills the frame
            cut = cut.crop(cut.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
            cut = ImageOps.contain(cut, (1000, 1000), LANCZOS)
            main = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
            main.alpha_composite(cut, ((1024 - cut.width) // 2, 1024 - cut.height))
        emit(main, name, art.SIZES["unitportrait"])
    elif kind in ("button", "project"):
        main = art.fit(cut, 0.88)
        emit(main, name, BUTTON_SIZES if kind == "button" else art.SIZES["project"])
    elif kind == "building":
        main = art.fit(cut, 0.90)
        emit(main, name, art.SIZES["building"], (22, 18, 16))
        emit(art.sepia(main), f"{name}_FOW", art.SIZES["building"], (58, 42, 22))
    elif kind == "relic":
        main = art.fit(cut, 0.86)
        emit(main, name, RELIC_SIZES, (24, 20, 16))
        emit(art.sepia(main), f"{name}_FOW", [256], (58, 42, 22))
    else:
        raise ValueError(kind)
    return main


def sheet(cards: list[tuple[str, Image.Image]]) -> Path:
    """Each result at 256 px and at the small size the game shows, on the ground it is shown on."""
    ground = {"moment": (222, 198, 144), "button": (15, 52, 86), "unit": (28, 72, 134), "portrait": (36, 48, 66)}
    cols = 5
    rows = -(-len(cards) // cols)
    board = Image.new("RGB", (cols * 276 + 20, rows * 320 + 20), (22, 26, 34))
    pen = ImageDraw.Draw(board)
    for i, (kind, img) in enumerate(cards):
        x, y = 20 + i % cols * 276, 20 + i // cols * 320
        pen.rectangle((x, y, x + 256, y + 300), fill=ground.get(kind, (60, 72, 86)))
        big = ImageOps.contain(img, (256, 256), LANCZOS)
        board.paste(big, (x, y + (256 - big.height) // 2), big)
        for px, dx in ((22, 6), (32, 40), (38, 84)):
            if kind != "moment":
                tiny = img.resize((px, px), LANCZOS)
                board.paste(tiny, (x + dx, y + 298 - px), tiny)
    GEN_DIR.mkdir(parents=True, exist_ok=True)
    board.save(GEN_DIR / "icons_qa.png")
    return GEN_DIR / "icons_qa.png"


def main() -> int:
    words = sys.argv[1:]
    jobs = [job for job in JOBS if not words or any(w in job[0] for w in words)]
    missing = [job[0] for job in jobs if not (SRC_DIR / f"{job[0]}.png").is_file()]
    cards = [(kind, bake(master, kind, name)) for master, kind, name in jobs if master not in missing]
    print(f"baked {len(cards)} masters" + (f", sheet {sheet(cards)}" if cards else ""))
    for name in missing:
        print("no master:", name)
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
