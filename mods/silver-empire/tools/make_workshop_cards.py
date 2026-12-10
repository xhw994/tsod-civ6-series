"""Generate Chinese (CN) and English (EN) 1920x1080 Steam Workshop gallery showcase cards
for the Silver Empire mod using real in-game Steam screenshots and cooked mod art assets.

Usage:
    python -X utf8 mods/silver-empire/tools/make_workshop_cards.py

Outputs (all < 1 MB, 1920x1080 JPEG, under mods/silver-empire/art/generated/workshop/):
    TSODSilverEmpire_01_overview_{cn,en}.jpg
    TSODSilverEmpire_02_empire_{cn,en}.jpg
    TSODSilverEmpire_03_wonders_{cn,en}.jpg
    TSODSilverEmpire_04_extras_{cn,en}.jpg
"""

import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(p / "tools") for p in ROOT.parents if (p / "AGENTS.md").is_file()][:1]
import paths

LIBRARY = paths.library()
SILVER = LIBRARY / "模组" / "白银帝国"
TEX = ROOT / "src" / "Textures"
SHOTS = Path(r"D:\Games\Steam\userdata\145124233\760\remote\289070\screenshots")
OUT_DIR = ROOT / "art" / "generated" / "workshop"

W, H = 1920, 1080
BG_DARK = (11, 17, 16)
CARD_FILL = (14, 21, 20)
CARD_ALT = (18, 28, 26)
GOLD = (232, 188, 86)
GOLD_SOFT = (182, 148, 76)
GOLD_LINE = (118, 98, 52)
IVORY = (242, 236, 224)
MUTED = (188, 196, 192)
EMERALD_ACCENT = (58, 148, 112)

FONT_CN_TITLE = paths.win_font("simkai.ttf")
FONT_CN_BOLD = paths.win_font("msyhbd.ttc")
FONT_CN_REG = paths.win_font("msyh.ttc")
FONT_EN_TITLE = paths.win_font("Candara.ttf")
FONT_EN_BOLD = paths.win_font("segoeuib.ttf")
FONT_EN_REG = paths.win_font("segoeui.ttf")
FONT_LIGHT = paths.win_font("segoeuil.ttf")


def f_title(lang, size):
    return ImageFont.truetype(FONT_CN_TITLE if lang == "cn" else FONT_EN_TITLE, size)


def f_bold(lang, size):
    return ImageFont.truetype(FONT_CN_BOLD if lang == "cn" else FONT_EN_BOLD, size)


def f_reg(lang, size):
    return ImageFont.truetype(FONT_CN_REG if lang == "cn" else FONT_EN_REG, size)


def load_tex(name: str) -> Image.Image:
    return Image.open(TEX / f"{name}.dds").convert("RGBA")


def crop_fill(im: Image.Image, box, target_w: int, target_h: int) -> Image.Image:
    """Crop region from source image, center-fitting target aspect ratio cleanly without stretching."""
    sub = im.crop(box).convert("RGB")
    sw, sh = sub.size
    src_ar = sw / sh
    dst_ar = target_w / target_h
    if src_ar > dst_ar:
        nw = round(sh * dst_ar)
        l = (sw - nw) // 2
        sub = sub.crop((l, 0, l + nw, sh))
    else:
        nh = round(sw / dst_ar)
        t = (sh - nh) // 2
        sub = sub.crop((0, t, sw, t + nh))
    return sub.resize((target_w, target_h), Image.Resampling.LANCZOS)


def draw_frame(img: Image.Image, box, fill=CARD_FILL, alpha=235, outer_w=2, inner=True):
    l, t, r, b = box
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.rectangle(box, fill=fill + (alpha,))
    res = Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")
    d = ImageDraw.Draw(res)
    d.rectangle(box, outline=GOLD_SOFT, width=outer_w)
    if inner:
        d.rectangle((l + 6, t + 6, r - 6, b - 6), outline=GOLD_LINE, width=1)
        for cx, cy in ((l + 6, t + 6), (r - 6, t + 6), (l + 6, b - 6), (r - 6, b - 6)):
            d.polygon([(cx, cy - 3), (cx + 3, cy), (cx, cy + 3), (cx - 3, cy)], fill=GOLD)
    return res


def vgrad_scrim(size, y0, y1, peak_alpha=225, color=(10, 15, 14)):
    w, h = size
    yy = np.arange(h, dtype=np.float32)
    t = np.clip((yy - y0) / max(1.0, (y1 - y0)), 0.0, 1.0)
    a = np.rint(peak_alpha * np.power(t, 1.35)).astype(np.uint8)
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    arr[..., 0], arr[..., 1], arr[..., 2] = color
    arr[..., 3] = a[:, None]
    return Image.fromarray(arr, "RGBA")


NO_LINE_START = set("。，、；：！？）》」】.,;:!?)]—")


def wrap_text(draw: ImageDraw.ImageDraw, text: str, font, max_w: int, lang: str) -> list[str]:
    lines = []
    for para in text.split("\n"):
        if lang == "cn":
            cur = ""
            for ch in para:
                if cur and draw.textlength(cur + ch, font=font) > max_w:
                    if ch in NO_LINE_START:
                        # Keep closing punctuation on the current line instead of starting a new line with it
                        cur += ch
                        lines.append(cur)
                        cur = ""
                    else:
                        lines.append(cur)
                        cur = ch
                else:
                    cur += ch
            if cur:
                lines.append(cur)
        else:
            words = para.split(" ")
            cur = ""
            for w in words:
                cand = (cur + " " + w).strip()
                if cur and draw.textlength(cand, font=font) > max_w:
                    lines.append(cur)
                    cur = w
                else:
                    cur = cand
            if cur:
                lines.append(cur)
    return lines


def draw_wrapped(draw, x, y, text, font, fill, max_w, lang, line_gap=7):
    lines = wrap_text(draw, text, font, max_w, lang)
    bbox = draw.textbbox((0, 0), "Ag中", font=font)
    lh = (bbox[3] - bbox[1]) + line_gap
    cy = y
    for line in lines:
        draw.text((x, cy), line, font=font, fill=fill)
        cy += lh
    return cy


def draw_header_bar(img: Image.Image, title: str, subtitle: str, lang: str) -> Image.Image:
    """Clean top editorial header shared across all 4 cards."""
    bar = Image.new("RGBA", (W, 108), BG_DARK + (235,))
    img = Image.alpha_composite(img.convert("RGBA"), Image.new("RGBA", (W, H), (0, 0, 0, 0)))
    img.alpha_composite(bar, (0, 0))
    img = img.convert("RGB")
    d = ImageDraw.Draw(img)
    d.line((0, 108, W, 108), fill=GOLD_SOFT, width=2)
    d.line((0, 112, W, 112), fill=GOLD_LINE, width=1)

    # Small Silver Empire emblem on top-left
    emb = load_tex("ICON_CIVILIZATION_TSOD_SILVER_EMPIRE_256").resize((66, 66), Image.Resampling.LANCZOS)
    tinted = Image.new("RGBA", emb.size, GOLD + (255,))
    tinted.putalpha(emb.getchannel("A"))
    img.paste(tinted, (40, 21), tinted)

    d = ImageDraw.Draw(img)
    d.text((124, 20), title, font=f_title(lang, 44 if lang == "cn" else 42), fill=GOLD)
    d.text((126, 70), subtitle, font=f_reg(lang, 20 if lang == "cn" else 19), fill=MUTED)

    # Series signature right-aligned
    tag = "SWORD OF DAWNBREAKER  ·  SILVER EMPIRE"
    tf = ImageFont.truetype(FONT_LIGHT, 20)
    tw = d.textlength(tag, font=tf)
    d.text((W - 44 - tw, 42), tag, font=tf, fill=GOLD_SOFT)
    return img


def paste_circle_icon(img: Image.Image, icon: Image.Image, cx: int, cy: int, size: int, bg=(15, 42, 68), mask_circle=False):
    r = size // 2 + 5
    d = ImageDraw.Draw(img)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=bg, outline=GOLD_SOFT, width=2)
    ic = icon.convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
    if mask_circle:
        cm = Image.new("L", (size, size), 0)
        ImageDraw.Draw(cm).ellipse((0, 0, size - 1, size - 1), fill=255)
        alpha = ImageChops.multiply(ic.getchannel("A"), cm)
        ic.putalpha(alpha)
    img.paste(ic, (cx - size // 2, cy - size // 2), ic)


def draw_callout_with_leader(canvas: Image.Image, txt: str, bx: int, by: int, px: int, py: int, tf):
    """Draw a sleek gold-framed label pill at (bx, by) with a subtle gold leader line + dot to (px, py)."""
    d = ImageDraw.Draw(canvas)
    tw = int(d.textlength(txt, font=tf)) + 26
    th = 34
    box = (bx - tw // 2, by - th // 2, bx + tw // 2, by + th // 2)

    # Anchor point on the pill edge closest to target
    ax = max(box[0], min(box[2], px))
    ay = max(box[1], min(box[3], py))
    # Dark shadow stroke then crisp gold leader line + target ring
    d.line((ax, ay, px, py), fill=(8, 12, 11), width=4)
    d.line((ax, ay, px, py), fill=GOLD, width=2)
    d.ellipse((px - 6, py - 6, px + 6, py + 6), fill=(10, 16, 15), outline=GOLD, width=2)
    d.ellipse((px - 2, py - 2, px + 2, py + 2), fill=GOLD)

    canvas = draw_frame(canvas, box, fill=(10, 18, 16), alpha=224, outer_w=2, inner=False)
    d = ImageDraw.Draw(canvas)
    d.text((box[0] + 13, box[1] + 5), txt, font=tf, fill=GOLD)
    return canvas


def save_jpg_under_1mb(img: Image.Image, out: Path):
    out.parent.mkdir(parents=True, exist_ok=True)
    for q in (92, 88, 84, 80):
        img.save(out, "JPEG", quality=q, subsampling=0, optimize=True)
        if out.stat().st_size < 1_000_000:
            break
    print(f"wrote {out.name} ({out.stat().st_size // 1024} KB, q={q})")


# =============================================================================
# CARD 1: CIVILIZATION & LEADER OVERVIEW
# =============================================================================

def make_card_1(lang: str) -> Image.Image:
    bg = Image.open(SILVER / "图标源图" / "载入画面背景.png").convert("RGB")
    scale = max(W / bg.width, H / bg.height)
    bg = bg.resize((round(bg.width * scale), round(bg.height * scale)), Image.Resampling.LANCZOS)
    l = round((bg.width - W) * 0.42)
    canvas = bg.crop((l, 0, l + W, H))
    canvas = ImageEnhance.Brightness(canvas.filter(ImageFilter.GaussianBlur(1.5))).enhance(0.74)

    # Right editorial dark gradient veil
    xx = np.linspace(0.0, 1.0, W, dtype=np.float32)
    a = np.rint(220 * np.clip((xx - 0.34) / 0.24, 0.0, 1.0)).astype(np.uint8)
    veil = np.zeros((H, W, 4), dtype=np.uint8)
    veil[..., :3] = BG_DARK
    veil[..., 3] = a[None, :]
    canvas = Image.alpha_composite(canvas.convert("RGBA"), Image.fromarray(veil, "RGBA")).convert("RGB")

    # Empress Belsetia portrait on left
    queen = Image.open(SILVER / "加工图" / "贝尔塞提娅-立绘-微笑-透明底.png").convert("RGBA")
    qs = 0.86
    queen = queen.resize((round(queen.width * qs), round(queen.height * qs)), Image.Resampling.LANCZOS)
    canvas.paste(queen, (-80, 108), queen)

    # Bottom subtle scrim under left name tag
    canvas = Image.alpha_composite(canvas.convert("RGBA"), vgrad_scrim((W, H), 800, 1080, 210)).convert("RGB")

    if lang == "cn":
        canvas = draw_header_bar(canvas, "白银帝国 · 贝尔塞提娅·晨星", "森林与盟约的远古精灵帝国 — 文化 / 外交 / 信仰复合文明（风云变幻）", lang)
    else:
        canvas = draw_header_bar(canvas, "SILVER EMPIRE · BELSETIA MORNINGSTAR", "Ancient Elven Empire of Woods & Alliances — Culture, Diplomacy & Faith (Gathering Storm)", lang)

    # Main right-hand trait cards
    canvas = draw_frame(canvas, (760, 146, 1876, 480), fill=CARD_FILL, alpha=232)
    canvas = draw_frame(canvas, (760, 504, 1876, 822), fill=CARD_FILL, alpha=232)
    canvas = draw_frame(canvas, (760, 846, 1876, 1042), fill=CARD_ALT, alpha=238, inner=False)

    d = ImageDraw.Draw(canvas)
    if lang == "cn":
        # Card 1: Civ Ability
        d.text((796, 170), "文明能力 · 原初精灵的失落传承", font=f_title(lang, 36), fill=GOLD)
        d.line((796, 218, 1840, 218), fill=GOLD_LINE, width=1)
        bullets_civ = [
            "• 树林与雨林 +1 食物、+1 文化值；区域与奇观不移除林地，建在树林上额外 +1 宜居度。",
            "• 神秘主义后建造者即可植树；开局随机获得当前时代 2 项与下一时代 1 项科技和市政。",
            "• 代价与节奏：市中心不在树林或雨林上的城市，人口增长 -30%（围绕林海规划城邦）。",
        ]
        y = 236
        for b in bullets_civ:
            y = draw_wrapped(d, 796, y, b, f_reg(lang, 23), IVORY, 1040, lang, line_gap=10) + 10

        # Card 2: Leader Ability
        d.text((796, 528), "领袖能力 · 神圣盟约（贝尔塞提娅）", font=f_title(lang, 36), fill=GOLD)
        d.line((796, 576, 1840, 576), fill=GOLD_LINE, width=1)
        bullets_ldr = [
            "• 每个宣布友谊的主要文明每回合 +1 外交支持，盟友额外 +2。",
            "• 林海游侠在境外建造「监视塔」观察他国：每个被观察文明 +1 外交支持，外交部门后 +1 外交能见度，保护地球后全国 +8% 旅游业绩。",
            "• 不可主动发动侵略战争；每参与一场正义、防御或紧急事件战争 +1 外交胜利点。",
        ]
        y = 594
        for b in bullets_ldr:
            y = draw_wrapped(d, 796, y, b, f_reg(lang, 23), IVORY, 1040, lang, line_gap=10) + 10

        # Bottom signature icon strip
        d.text((796, 862), "特色内容一览（含 3 套自建 3D 模型 · 英雄模式联动 · 可选宗教 · 专属载入语音）", font=f_bold(lang, 20), fill=GOLD_SOFT)
        strip = [
            ("ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_256", "先祖林地", False),
            ("ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_256", "古代制造站", True),
            ("ICON_UNIT_TSOD_SILVER_RANGER_PORTRAIT_256", "林海游侠", False),
            ("ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_256", "监视塔", True),
            ("ICON_UNIT_TSOD_SILVER_STAR_TEMPLE_PORTRAIT_256", "群星圣殿", False),
            ("ICON_BUILDING_TSOD_SILVER_OATH_RING_256", "誓约石环", False),
            ("ICON_BUILDING_TSOD_SILVER_SERENE_GARDEN_256", "静谧花园", False),
        ]
    else:
        d.text((796, 170), "CIV ABILITY · Lost Legacy of the Primordial Elves", font=f_title(lang, 34), fill=GOLD)
        d.line((796, 218, 1840, 218), fill=GOLD_LINE, width=1)
        bullets_civ = [
            "• Woods & Rainforest yield +1 Food and +1 Culture. Districts & Wonders keep forests and gain +1 Amenity on Woods.",
            "• Builders can plant Woods early at Mysticism. Starts with 2 current-era + 1 next-era random techs and civics.",
            "• Cities whose City Center is not on Woods or Rainforest suffer -30% growth.",
        ]
        y = 236
        for b in bullets_civ:
            y = draw_wrapped(d, 796, y, b, f_reg(lang, 22), IVORY, 1040, lang, line_gap=8) + 10

        d.text((796, 528), "LEADER ABILITY · Sacred Alliance (Belsetia Morningstar)", font=f_title(lang, 34), fill=GOLD)
        d.line((796, 576, 1840, 576), fill=GOLD_LINE, width=1)
        bullets_ldr = [
            "• +1 Diplomatic Favor/turn per declared friendship, and +2 more per ally.",
            "• Foreign Watchtowers built by Forest Rangers observe neighbors: +1 Favor/turn, +1 Diplomatic Visibility at Diplomatic Service, and +8% Empire Tourism at Conservation.",
            "• Cannot declare wars of aggression; +1 Diplomatic Victory Point per just, defensive, or emergency war joined.",
        ]
        y = 594
        for b in bullets_ldr:
            y = draw_wrapped(d, 796, y, b, f_reg(lang, 22), IVORY, 1040, lang, line_gap=8) + 10

        d.text((796, 862), "UNIQUE INFRASTRUCTURE, 3 CUSTOM 3D MODELS, HEROES MODE CROSSOVER & VOICEOVER", font=f_bold(lang, 18), fill=GOLD_SOFT)
        strip = [
            ("ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_256", "Ancestral Forest", False),
            ("ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_256", "Fabricator", True),
            ("ICON_UNIT_TSOD_SILVER_RANGER_PORTRAIT_256", "Forest Ranger", False),
            ("ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_256", "Watchtower", True),
            ("ICON_UNIT_TSOD_SILVER_STAR_TEMPLE_PORTRAIT_256", "Star Temple", False),
            ("ICON_BUILDING_TSOD_SILVER_OATH_RING_256", "Oath Circle", False),
            ("ICON_BUILDING_TSOD_SILVER_SERENE_GARDEN_256", "Tranquil Garden", False),
        ]

    for idx, (tname, lbl, is_blue) in enumerate(strip):
        cx = 846 + idx * 154
        cy = 950
        ic = load_tex(tname)
        paste_circle_icon(canvas, ic, cx, cy, 82, bg=(12, 58, 102) if is_blue else (22, 34, 34))
        d = ImageDraw.Draw(canvas)
        lf = f_reg(lang, 17 if lang == "cn" else 15)
        lw = d.textlength(lbl, font=lf)
        d.text((cx - lw / 2, 1004), lbl, font=lf, fill=IVORY)

    return canvas


# =============================================================================
# CARD 2: LIVING FOREST EMPIRE (IN-GAME PANORAMA + INFRASTRUCTURE)
# =============================================================================

def make_card_2(lang: str) -> Image.Image:
    # Clean panorama crop of [02] 20261209023044_1.jpg -> shows Ancestral Forest, Serene Garden AND full Ancient Fabricator!
    raw = Image.open(SHOTS / "20261209023044_1.jpg")
    # Exact aspect-matched region (1545x572 -> 1920x710) with zero HUD, cheat panel, or right notification icons!
    hero = crop_fill(raw, (300, 440, 1845, 1012), W, 710)
    canvas = Image.new("RGB", (W, H), BG_DARK)
    canvas.paste(hero, (0, 108))
    # Smooth gradient blend into bottom dark panel (starts below Ancient Fabricator!)
    canvas = Image.alpha_composite(canvas.convert("RGBA"), vgrad_scrim((W, H), 690, 818, 255, BG_DARK)).convert("RGB")

    if lang == "cn":
        canvas = draw_header_bar(canvas, "林海与古遗设施 · 实机风貌", "区域奇观不砍树，树林与雨林同步开发：先祖林地 × 古代制造站 × 林海游侠与监视塔", lang)
        cols = [
            ("ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_256", False, "特色区域 · 先祖林地",
             "替代圣地且造价更低，从相邻树林与雨林获得标准信仰加成。本城可用信仰直接购买平民单位；研究「保护地球」后相邻每格林地额外 +4 旅游业绩。"),
            ("ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_256", True, "特色改良 · 古代制造站",
             "「砌砖」解锁、取代伐木场，可同时建在树林与雨林上并提供完整风云变幻伐木场产出与工业区相邻加成；配备双时代专属 3D 地图模型。"),
            ("ICON_UNIT_TSOD_SILVER_RANGER_PORTRAIT_256", False, "林海游侠 & 监视塔",
             "箭术解锁的远程侦察兵（信仰可购、上限等于先祖林地数），随科技成长且低血触发「银发超载」；可在境外建监视塔，赋予视野并激活神圣盟约。"),
        ]
    else:
        canvas = draw_header_bar(canvas, "LIVING FOREST INFRASTRUCTURE · IN-GAME", "Build districts and wonders without clearing Woods — Ancestral Forest, Ancient Fabricator & Watchtowers", lang)
        cols = [
            ("ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_256", False, "UNIQUE DISTRICT · Ancestral Forest",
             "Cheaper Holy Site replacement with standard adjacency from Woods & Rainforest. Faith-buy civilian units here; +4 Tourism per adjacent forest tile after Conservation."),
            ("ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_256", True, "UNIQUE IMPROVEMENT · Ancient Fabricator",
             "Replaces Lumber Mill at Masonry and builds on both Woods and Rainforest with full Gathering Storm scaling & Industrial Zone adjacency; features a 2-era 3D model."),
            ("ICON_UNIT_TSOD_SILVER_RANGER_PORTRAIT_256", False, "Forest Ranger & Watchtower",
             "Archery ranged recon unit (cap = Ancestral Forests) scaling with tech plus Silver Hair Overload. Builds foreign Watchtowers for +2 Sight and Sacred Alliance bonuses."),
        ]

    # Non-obstructing golden callout badges with leader lines pointing cleanly to each landmark
    # Mapped positions in (300, 425, 1900, 1017) -> (0, 108, 1920, 818), scale = 1.20:
    #   Ancestral Forest colonnade: (455, 360)
    #   Serene Garden pavilion:     (1140, 295)
    #   Ancient Fabricator:         (852, 650)
    tags = (
        [
            ("先祖林地", 250, 470, 425, 385),
            ("静谧花园（79 项圣林配景）", 1215, 172, 1145, 268),
            ("古代制造站（双时代模型）", 1200, 645, 955, 645),
        ]
        if lang == "cn"
        else [
            ("Ancestral Forest", 250, 470, 425, 385),
            ("Tranquil Garden (Sanctuary Grove)", 1235, 172, 1145, 268),
            ("Ancient Fabricator (2-Era 3D)", 1220, 645, 955, 645),
        ]
    )
    tf = f_bold(lang, 19 if lang == "cn" else 17)
    for txt, bx, by, px, py in tags:
        canvas = draw_callout_with_leader(canvas, txt, bx, by, px, py, tf)

    # Bottom 3 feature cards
    card_w = 588
    gap = 28
    x_start = (W - (3 * card_w + 2 * gap)) // 2
    for i, (tname, is_blue, title, desc) in enumerate(cols):
        x0 = x_start + i * (card_w + gap)
        box = (x0, 772, x0 + card_w, 1044)
        canvas = draw_frame(canvas, box, fill=CARD_FILL, alpha=242)
        ic = load_tex(tname)
        paste_circle_icon(canvas, ic, x0 + 68, 842, 76, bg=(12, 58, 102) if is_blue else (22, 34, 34))
        d = ImageDraw.Draw(canvas)
        d.text((x0 + 122, 818), title, font=f_bold(lang, 24 if lang == "cn" else 21), fill=GOLD)
        d.line((x0 + 122, 854, x0 + card_w - 24, 854), fill=GOLD_LINE, width=1)
        draw_wrapped(d, x0 + 28, 902, desc, f_reg(lang, 20 if lang == "cn" else 18), IVORY, card_w - 56, lang, line_gap=7)

    return canvas


# =============================================================================
# CARD 3: CUSTOM 3D WONDERS & SACRED STARS TEMPLE
# =============================================================================

def make_card_3(lang: str) -> Image.Image:
    canvas = Image.new("RGB", (W, H), BG_DARK)
    if lang == "cn":
        canvas = draw_header_bar(canvas, "原创 3D 奇观与浮空圣殿", "群星圣殿（专属浮空旗舰）× 誓约石环（外交世界奇观）× 静谧花园（白银专属圣林奇观）", lang)
    else:
        canvas = draw_header_bar(canvas, "CUSTOM 3D WONDERS & FLOATING FORTRESS", "Sacred Stars Temple (Hovering Flagship) · Oath Stone Circle (World Wonder) · Tranquil Garden", lang)

    # 3 crisp in-game panels cropped cleanly without any HUD / ribbon bleed
    # Left big panel: Sacred Stars Temple [07] 20261209023756_1.jpg (y>=260 cleanly clears diplomacy ribbon!)
    s_temple = crop_fill(Image.open(SHOTS / "20261209023756_1.jpg"), (360, 260, 1620, 1210), 940, 896)
    # Top-right: Oath Ring [15] 20261209195119_1.jpg (enlarged +30% monumental stone circle, clears right copper icon!)
    s_oath = crop_fill(Image.open(SHOTS / "20261209195119_1.jpg"), (480, 390, 1430, 1020), 876, 434)
    # Bottom-right: Serene Garden [02] 20261209023044_1.jpg (centers jewel pavilion + fountains cleanly ABOVE bottom scrim!)
    s_garden = crop_fill(Image.open(SHOTS / "20261209023044_1.jpg"), (860, 420, 1650, 820), 876, 434)

    panels = [
        ((38, 146, 978, 1042), s_temple, "ICON_UNIT_TSOD_SILVER_STAR_TEMPLE_PORTRAIT_256",
         ("专属单位 · 群星圣殿（自定义 3D 浮空旗舰）",
          "每局唯一浮空主力舰，可通过城市项目「改造深层动力舱」修复重返战场。破译古代档案提供随机尤里卡；危急时刻可发动「群星的落幕」实施无辐射 1 格坠毁打击，并令白银全军获得「古精灵战吼」。")
         if lang == "cn" else
         ("UNIQUE FLAGSHIP · Sacred Stars Temple (Custom 3D)",
          "One-per-game hovering fortress restored via Retrofit Deep Power Chamber. Deciphers ancient archives for Eurekas, or triggers 'Twilight of the Stars' — a 1-tile radiation-free crash granting all Silver forces Elder War Cry.")),
        ((1006, 146, 1882, 580), s_oath, "ICON_BUILDING_TSOD_SILVER_OATH_RING_256",
         ("世界奇观 · 誓约石环（11 旗列柱 3D 精模）",
          "建成 +2 外交胜利点与 +1 外交政策槽位；所有同盟每回合额外 +0.25 同盟点数；所有领袖对拥有者外交态度 +6。")
         if lang == "cn" else
         ("WORLD WONDER · Oath Stone Circle (Custom 3D)",
          "+2 Diplomatic Victory Points and +1 Diplomatic policy slot. +0.25 Alliance Points/turn with all allies, and +6 diplomatic opinion from every leader.")),
        ((1006, 608, 1882, 1042), s_garden, "ICON_BUILDING_TSOD_SILVER_SERENE_GARDEN_256",
         ("专属奇观 · 静谧花园（自建 3D + 79 项圣林配景）",
          "群星圣殿陨落或坠毁后解锁，白银任一城市可建；落成后全国所有先祖林地永久 +2 文化值、+2 信仰值。")
         if lang == "cn" else
         ("SILVER WONDER · Tranquil Garden (Custom 3D)",
          "Unlocked when the Sacred Stars Temple falls. Permanently grants +2 Culture and +2 Faith to every Ancestral Forest across your empire.")),
    ]

    for (l, t, r, b), photo, icon_name, (title, desc) in panels:
        pw, ph = r - l, b - t
        canvas.paste(photo, (l, t))
        # Bottom scrim over photo for high-contrast caption
        scrim_h = 205 if ph > 500 else 168
        sc = vgrad_scrim((pw, scrim_h), 0, scrim_h * 0.72, 238, BG_DARK)
        sub_rgba = canvas.crop((l, b - scrim_h, r, b)).convert("RGBA")
        canvas.paste(Image.alpha_composite(sub_rgba, sc).convert("RGB"), (l, b - scrim_h))
        # Crisp gold border around panel
        d = ImageDraw.Draw(canvas)
        d.rectangle((l, t, r, b), outline=GOLD_SOFT, width=2)
        d.rectangle((l + 5, t + 5, r - 5, b - 5), outline=GOLD_LINE, width=1)

        ic = load_tex(icon_name)
        iy = b - (108 if ph > 500 else 84)
        paste_circle_icon(canvas, ic, l + 66, iy, 76, bg=(18, 30, 32))
        d = ImageDraw.Draw(canvas)
        ty = b - (166 if ph > 500 else 134)
        d.text((l + 120, ty), title, font=f_bold(lang, 24 if lang == "cn" else 21), fill=GOLD)
        draw_wrapped(d, l + 120, ty + 36, desc, f_reg(lang, 19 if lang == "cn" else 17), IVORY, pw - 144, lang, line_gap=6)

    return canvas


# =============================================================================
# CARD 4: HEROES MODE CROSSOVER, OPTIONAL RELIGION & VOICEOVER
# =============================================================================

def make_card_4(lang: str) -> Image.Image:
    canvas = Image.new("RGB", (W, H), BG_DARK)
    if lang == "cn":
        canvas = draw_header_bar(canvas, "英雄模式联动 · 可选宗教 · 专属语音", "开启英雄模式解锁三形态「索尔德林·霜叶」· 可选「自然之神信仰」· 多语载入语音与系列联动", lang)
    else:
        canvas = draw_header_bar(canvas, "HEROES CROSSOVER · OPTIONAL RELIGION · AUDIO", "Built-in Heroes Mode Soldrin Frostleaf · Toggleable God of Nature Faith · Custom Loading Narration", lang)

    col_w = 594
    gap = 28
    x0s = [41 + i * (col_w + gap) for i in range(3)]
    for x0 in x0s:
        canvas = draw_frame(canvas, (x0, 146, x0 + col_w, 1040), fill=CARD_FILL, alpha=244)

    # --- COL 1: Heroes & Legends Soldrin (Hero Banner + 3 Forms | 2 Relics) ---
    x = x0s[0]
    hero_banner = load_tex("Heroes_Soldrin").convert("RGB")
    hero_banner = crop_fill(hero_banner, (0, 0, hero_banner.width, hero_banner.height), col_w - 32, 236)
    # Soft dark horizontal vignette on left/right edges so portrait blends seamlessly into obsidian frame
    bw, bh = hero_banner.size
    xx = np.linspace(0.0, 1.0, bw, dtype=np.float32)
    edge = np.clip(np.minimum(xx / 0.14, (1.0 - xx) / 0.14), 0.0, 1.0)
    ebg = np.array([14, 21, 20], dtype=np.float32)
    hb_arr = np.asarray(hero_banner, dtype=np.float32)
    hb_arr = hb_arr * edge[None, :, None] + ebg * (1.0 - edge[None, :, None])
    canvas.paste(Image.fromarray(np.clip(hb_arr, 0, 255).astype(np.uint8)), (x + 16, 162))
    d = ImageDraw.Draw(canvas)
    d.rectangle((x + 16, 162, x + col_w - 16, 398), outline=GOLD_LINE, width=1)

    # 3 Forms + subtle divider + 2 Heroic Relics (all Heroes Mode assets united in Col 1!)
    items_c1 = [
        (x + 70, "ICON_UNIT_TSOD_SILVER_HERO_SOLDRIN_PORTRAIT_256", "索尔德林" if lang == "cn" else "Soldrin", (18, 36, 44)),
        (x + 180, "ICON_UNIT_TSOD_SILVER_SOLDRINA_PORTRAIT_256", "索尔德琳" if lang == "cn" else "Soldrina", (18, 36, 44)),
        (x + 290, "ICON_UNIT_TSOD_SILVER_DELIN_PORTRAIT_256", "德林大师" if lang == "cn" else "Delin", (18, 36, 44)),
        (x + 414, "ICON_GREATWORK_HERO_SYMBOL_TSOD_SILVER_SOLDRIN_256", "金发假发" if lang == "cn" else "Golden Wig", (24, 34, 32)),
        (x + 522, "ICON_GREATWORK_HERO_EPIC_TSOD_SILVER_SOLDRIN_256", "塞西尔绝笔" if lang == "cn" else "Final Note", (24, 34, 32)),
    ]
    d.line((x + 352, 434, x + 352, 548), fill=GOLD_LINE, width=1)
    for cx, pname, plbl, pbg in items_c1:
        paste_circle_icon(canvas, load_tex(pname), cx, 476, 86, bg=pbg)
        d = ImageDraw.Draw(canvas)
        lf = f_bold(lang, 15 if lang == "cn" else 14)
        lw = d.textlength(plbl, font=lf)
        d.text((cx - lw / 2, 532), plbl, font=lf, fill=GOLD_SOFT)

    d = ImageDraw.Draw(canvas)
    d.text((x + 28, 580), "英雄模式内置联动 · 索尔德林·霜叶" if lang == "cn" else "HEROES MODE · Soldrin Frostleaf", font=f_bold(lang, 24 if lang == "cn" else 22), fill=GOLD)
    d.line((x + 28, 616, x + col_w - 28, 616), fill=GOLD_LINE, width=1)
    h_txt = (
        "启用《英雄与传奇》模式时自动激活（仅白银帝国与塞西尔帝国可召唤）：\n"
        "• 金发的索尔德林：林地无阻、远程/攻城 +5 光环，特技「风之祝福」刷新友军移动力并回血。\n"
        "• 索尔德琳女士：+2 移速、隐身无视边境，特技「酒馆套话」在城邦 +1 使者、他国拿尤里卡与外交支持。\n"
        "• 武僧德林大师：摘下假发近战真身 + 击杀回血 +「秃然超载」，特技「冬日冷风」范围冰伤震慑。\n"
        "• 双专属遗物：《精制金发假发》与《高文·塞西尔绝笔》。"
        if lang == "cn"
        else
        "Auto-enabled with Heroes & Legends (summonable only by Silver & Cecil):\n"
        "• Golden-Haired Soldrin: Forest mobility, +5 ranged/siege aura, & Wind's Blessing refresh/heal.\n"
        "• Lady Soldrina: +2 Movement, stealth border entry, & Tavern Gossip (+1 Envoy or Eureka/Gold/Favor).\n"
        "• Master Delin: Wig off! +15 melee, heal on kill, Bald Overload, & Winter Wind AoE freeze.\n"
        "• Two custom Heroic Relics: Fine Golden Wig & Gawain Cecil's Final Note."
    )
    draw_wrapped(d, x + 28, 632, h_txt, f_reg(lang, 19 if lang == "cn" else 17), IVORY, col_w - 56, lang, line_gap=7)

    # --- COL 2: Optional Religion (Radiant Medallion) + Historic Moments ---
    x = x0s[1]
    # Radiant circular midnight-emerald religion medallion (replaces flat blue box!)
    rcx, rcy, rr = x + col_w // 2, 302, 128
    # Subtle radial glow behind medallion
    gy, gx = np.ogrid[-150:150, -150:150]
    dist = np.sqrt(gx * gx + gy * gy)
    glow_a = np.rint(120 * np.clip(1.0 - dist / 150.0, 0.0, 1.0) ** 1.8).astype(np.uint8)
    glow = np.zeros((300, 300, 4), dtype=np.uint8)
    glow[..., 0], glow[..., 1], glow[..., 2] = (46, 138, 126)
    glow[..., 3] = glow_a
    sub = canvas.crop((rcx - 150, rcy - 150, rcx + 150, rcy + 150)).convert("RGBA")
    canvas.paste(Image.alpha_composite(sub, Image.fromarray(glow, "RGBA")).convert("RGB"), (rcx - 150, rcy - 150))

    d = ImageDraw.Draw(canvas)
    d.ellipse((rcx - rr - 6, rcy - rr - 6, rcx + rr + 6, rcy + rr + 6), outline=GOLD_LINE, width=1)
    d.ellipse((rcx - rr, rcy - rr, rcx + rr, rcy + rr), fill=(15, 36, 52), outline=GOLD_SOFT, width=3)
    amorn = load_tex("ICON_ATLAS_TSOD_SILVER_RELIGION_270").resize((224, 224), Image.Resampling.LANCZOS)
    canvas.paste(amorn, (rcx - 112, rcy - 112), amorn)

    # 2 Custom Historic Moment ink-wash illustrations
    m1 = load_tex("MOMENT_BUILDING_TSOD_SILVER_SERENE_GARDEN").resize((256, 186), Image.Resampling.LANCZOS)
    m2 = load_tex("MOMENT_UNIT_TSOD_SILVER_STAR_TEMPLE").resize((256, 186), Image.Resampling.LANCZOS)
    canvas.paste(m1, (x + 28, 464), m1)
    canvas.paste(m2, (x + 310, 464), m2)

    d = ImageDraw.Draw(canvas)
    d.text((x + 28, 672), "可选宗教与《黎明之剑》系列联动" if lang == "cn" else "OPTIONAL RELIGION & SERIES CROSSOVER", font=f_bold(lang, 24 if lang == "cn" else 20), fill=GOLD)
    d.line((x + 28, 708, x + col_w - 28, 708), fill=GOLD_LINE, width=1)
    r_txt = (
        "• 自然之神信仰（巨鹿阿莫恩）：开局高级设置可选开关，不强制占位；含专属星座图徽与立教印记。\n"
        "• 7 张专属原著风历史时刻插画（先祖林地、古代制造站、监视塔、林海游侠、群星圣殿、圣殿陨落、静谧花园）。\n"
        "• 内置系列联动：与塞西尔帝国、提丰帝国、梦境之城、索林巨树奇观自动触发原著外交彩蛋与机制联动。"
        if lang == "cn"
        else
        "• God of Nature Faith (Amon): Optional game-setup toggle adding a custom constellation symbol & founding emblem.\n"
        "• 7 custom ink-wash Historic Moment illustrations covering every Silver Empire milestone.\n"
        "• Built-in series crossovers with Cecil Empire, Typhon Empire, Dream City, and the Sorin Giant Tree wonder."
    )
    draw_wrapped(d, x + 28, 726, r_txt, f_reg(lang, 19 if lang == "cn" else 17), IVORY, col_w - 56, lang, line_gap=8)

    # --- COL 3: Custom Loading Voiceover + Belsetia 3-Mood Diplomacy Portraits ---
    x = x0s[2]
    # Real loading screen screenshot [09] 20261209185103_1.jpg cleanly cropped (no black letterbox bars!)
    load_im = crop_fill(Image.open(SHOTS / "20261209185103_1.jpg"), (0, 165, 1920, 1185), col_w - 32, 294)
    canvas.paste(load_im, (x + 16, 162))
    d = ImageDraw.Draw(canvas)
    d.rectangle((x + 16, 162, x + col_w - 16, 456), outline=GOLD_LINE, width=1)

    # 3 Belsetia Diplomacy Mood circular portraits (Neutral / Happy / Angry)
    moods = [
        ("FALLBACK_NEUTRAL_LEADER_TSOD_BELSETIA_MORNINGSTAR", "外交 · 中立" if lang == "cn" else "Neutral"),
        ("FALLBACK_HAPPY_LEADER_TSOD_BELSETIA_MORNINGSTAR", "外交 · 友善" if lang == "cn" else "Friendly"),
        ("FALLBACK_ANGRY_LEADER_TSOD_BELSETIA_MORNINGSTAR", "外交 · 怒视" if lang == "cn" else "Hostile"),
    ]
    for idx, (mtex, mlbl) in enumerate(moods):
        cx = x + 114 + idx * 183
        raw_m = load_tex(mtex)
        # Tight bust/face crop from 825x1024 upper region showing crown + expression clearly
        face = raw_m.crop((145, 10, 680, 545))
        paste_circle_icon(canvas, face, cx, 546, 104, bg=(22, 34, 34), mask_circle=True)
        d = ImageDraw.Draw(canvas)
        lf = f_bold(lang, 16 if lang == "cn" else 15)
        lw = d.textlength(mlbl, font=lf)
        d.text((cx - lw / 2, 610), mlbl, font=lf, fill=GOLD_SOFT)

    d.text((x + 28, 672), "载入界面专属语音与完整双语" if lang == "cn" else "CUSTOM AUDIO & FULL LOCALIZATION", font=f_bold(lang, 24 if lang == "cn" else 21), fill=GOLD)
    d.line((x + 28, 708, x + col_w - 28, 708), fill=GOLD_LINE, width=1)
    a_txt = (
        "• 专属载入旁白语音：先完整播报原版时代介绍，间隔 1 秒自动衔接女皇贝尔塞提娅专属旁白（支持简中 / 繁中 / 英文，自动适配所有开局时代与读档）。\n"
        "• 完整简体中文 & 英文全量本地化：含外交三态情绪立绘、全套原著台词与详实文明百科考据。\n"
        "• 仅依赖《风云变幻》与《迭起兴衰》，无越南包等额外 DLC 硬依赖；英雄模式仅在启用巴比伦包时自动加载。"
        if lang == "cn"
        else
        "• Custom Loading-Screen Voiceover: Plays the vanilla era intro followed seamlessly (1s gap) by Belsetia's narration in English, Simplified & Traditional Chinese across all start eras & saved games.\n"
        "• Full Simplified Chinese & English localization, 3-mood diplomacy portraits, and rich lore Civilopedia entries.\n"
        "• Requires only Gathering Storm & Rise and Fall (zero Vietnam DLC dependency; Heroes crossover loads automatically when enabled)."
    )
    draw_wrapped(d, x + 28, 726, a_txt, f_reg(lang, 19 if lang == "cn" else 17), IVORY, col_w - 56, lang, line_gap=7)

    return canvas


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = [
        ("01_overview", make_card_1),
        ("02_empire", make_card_2),
        ("03_wonders", make_card_3),
        ("04_extras", make_card_4),
    ]
    made = {"cn": [], "en": []}
    for lang in ("cn", "en"):
        for slug, fn in builders:
            im = fn(lang)
            out = OUT_DIR / f"TSODSilverEmpire_{slug}_{lang}.jpg"
            save_jpg_under_1mb(im, out)
            made[lang].append(out)

    # Also build 2x2 overview contact boards (CN & EN) in artifacts for rapid visual inspection
    for lang in ("cn", "en"):
        pw, ph, pad = 920, 518, 16
        board = Image.new("RGB", (pad + 2 * (pw + pad), pad + 2 * (ph + pad)), (14, 18, 22))
        for idx, p in enumerate(made[lang]):
            c, r = idx % 2, idx // 2
            im = Image.open(p).resize((pw, ph), Image.Resampling.LANCZOS)
            board.paste(im, (pad + c * (pw + pad), pad + r * (ph + pad)))
        qa = Path(rf"C:\Users\xegna\.gemini\antigravity-cli\brain\c6594818-46fe-4a2a-9c48-6a323ad100a7\qa_workshop_cards_{lang}.jpg")
        board.save(qa, "JPEG", quality=90)
        print(f"SAVED QA BOARD ({lang.upper()}):", qa)


if __name__ == "__main__":
    main()
