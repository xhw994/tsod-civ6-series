"""Generate the abstract, Firaxis UnitActions256-native Silver Empire Watchtower icon
(ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_{38,50,80,256}.{dds,tex}).

Follows the exact Firaxis UnitActions256 recipe (Fort, Chateau, Mission, Airstrip):
borderless cel-shaded geometric planes (cool sunlit silver-white left vs steel-slate right),
clean recessed arch cutouts, a single unified outer silhouette contour (#41515B), and subtle
Firaxis drop shadow.

Usage:
    python -X utf8 mods/silver-empire/tools/make_watchtower_icon.py
"""

import math
import struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
TEX_DIR = ROOT / "src/Textures"
LIB_SRC = Path(r"C:\Users\xegna\Documents\Workspace\Civ6 modding\黎明之剑-素材\模组\白银帝国\图标源图\监视塔改良图标-抽象版.png")
LIB_CUT = Path(r"C:\Users\xegna\Documents\Workspace\Civ6 modding\黎明之剑-素材\模组\白银帝国\加工图\监视塔改良图标-透明底.png")
QA_OUT = Path(r"C:\Users\xegna\.gemini\antigravity-cli\brain\c6594818-46fe-4a2a-9c48-6a323ad100a7\qa_watchtower_abstract.png")
UNIT_ACTIONS_256 = Path(r"D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI SDK Assets\Civ6\pantry\Textures\UnitActions256.dds")

# Exact Firaxis UnitActions256 Fort/Chateau palette
OUTLINE = (65, 81, 91)         # #41515B exact sampled Fort contour
LIGHT_TOP = (235, 238, 241)    # #EBEEF1 sunlit silver-white
LIGHT_BOT = (182, 189, 196)    # #B6BDC4 lower lit silver
MID_TOP = (154, 171, 184)      # #9AABB8 cool silver-blue midtone
MID_BOT = (112, 132, 148)      # #708494 lower midtone
DARK_TOP = (110, 132, 148)     # #6E8494 shaded right face top
DARK_BOT = (77, 95, 108)       # #4D5F6C shaded right face bottom
DEEP = (65, 81, 91)            # #41515B recessed archways / windows
HIGHLIGHT = (246, 248, 250)    # #F6F8FA crisp top bevel / beacon highlight


def grad_poly(canvas: Image.Image, pts, c_top, c_bot):
    w, h = canvas.size
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    bbox = mask.getbbox()
    if not bbox:
        return
    x0, y0, x1, y1 = bbox
    gw, gh = max(1, x1 - x0), max(1, y1 - y0)
    t = np.broadcast_to(np.linspace(0.0, 1.0, gh, dtype=np.float32)[:, None, None], (gh, gw, 1))
    ct = np.array(c_top, dtype=np.float32)[None, None, :]
    cb = np.array(c_bot, dtype=np.float32)[None, None, :]
    rgb = np.clip(np.rint(ct * (1.0 - t) + cb * t), 0, 255).astype(np.uint8)
    m_crop = np.asarray(mask.crop(bbox), dtype=np.uint8)
    canvas.alpha_composite(Image.fromarray(np.dstack([rgb, m_crop]), "RGBA"), (x0, y0))


def pointed_arch_pts(cx, y_bot, half_w, h_straight, h_arch, steps=12):
    pts = [(cx - half_w, y_bot), (cx - half_w, y_bot - h_straight)]
    y_spring = y_bot - h_straight
    for i in range(1, steps + 1):
        t = i / steps
        x = cx - half_w * (math.cos(t * math.pi * 0.5) ** 1.15)
        y = y_spring - h_arch * (math.sin(t * math.pi * 0.5) ** 0.85)
        pts.append((x, y))
    for i in range(steps - 1, -1, -1):
        t = i / steps
        x = cx + half_w * (math.cos(t * math.pi * 0.5) ** 1.15)
        y = y_spring - h_arch * (math.sin(t * math.pi * 0.5) ** 0.85)
        pts.append((x, y))
    pts.append((cx + half_w, y_bot))
    return pts


def disk_dilate_alpha(alpha_u8: np.ndarray, radius: int) -> np.ndarray:
    """Smooth circular dilation of an alpha mask via FFT disk convolution for ultra-clean uniform contour."""
    mask = (alpha_u8.astype(np.float32) / 255.0)
    h, w = mask.shape
    yy, xx = np.ogrid[-radius:radius + 1, -radius:radius + 1]
    disk = ((xx * xx + yy * yy) <= radius * radius).astype(np.float32)
    disk /= disk.sum()
    kh, kw = disk.shape
    fh = 1 << (h + kh - 1).bit_length()
    fw = 1 << (w + kw - 1).bit_length()
    kp = np.zeros((fh, fw), dtype=np.float32)
    kp[:kh, :kw] = disk
    kp = np.roll(np.roll(kp, -radius, axis=0), -radius, axis=1)
    mp = np.zeros((fh, fw), dtype=np.float32)
    mp[:h, :w] = mask
    conv = np.fft.irfft2(np.fft.rfft2(mp) * np.fft.rfft2(kp), s=(fh, fw))[:h, :w]
    return np.clip(np.rint(np.clip(conv / 0.035, 0.0, 1.0) * 255.0), 0, 255).astype(np.uint8)


def draw_watchtower_master(size=1024) -> Image.Image:
    """Render 1024x1024 bold abstract Firaxis-native Elven Watchtower icon."""
    S = size
    cx = S * 0.50
    body = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # -------------------------------------------------------------------------
    # 1. Flanking Miniature Elven Spire Pylons (bold clean silhouettes!)
    # -------------------------------------------------------------------------
    for side in (-1, 1):
        px = cx + side * 246
        y_base, y_mid, y_tip = 886, 764, 578
        w_bot, w_mid = 54, 32
        left_p = [(px - w_bot, y_base), (px - w_mid, y_mid), (px, y_tip), (px, y_base)]
        right_p = [(px, y_base), (px, y_tip), (px + w_mid, y_mid), (px + w_bot, y_base)]
        if side < 0:
            grad_poly(body, left_p, LIGHT_TOP, LIGHT_BOT)
            grad_poly(body, right_p, MID_TOP, MID_BOT)
        else:
            grad_poly(body, left_p, MID_TOP, MID_BOT)
            grad_poly(body, right_p, DARK_TOP, DARK_BOT)

    # -------------------------------------------------------------------------
    # 2. Broad Flared Buttress Pedestal Base (borderless sunlit/shaded planes)
    # -------------------------------------------------------------------------
    base_l = [(cx - 242, 892), (cx - 178, 804), (cx - 134, 672), (cx, 672), (cx, 916), (cx - 134, 916)]
    base_r = [(cx, 672), (cx + 134, 672), (cx + 178, 804), (cx + 242, 892), (cx + 134, 916), (cx, 916)]
    grad_poly(body, base_l, LIGHT_TOP, LIGHT_BOT)
    grad_poly(body, base_r, DARK_TOP, DARK_BOT)

    # Subtle front buttress ridge planes (pure cel shading, no black border!)
    grad_poly(body, [(cx - 122, 916), (cx - 88, 695), (cx, 695), (cx, 916)], (224, 229, 234), (192, 200, 208))
    grad_poly(body, [(cx, 916), (cx, 695), (cx + 88, 695), (cx + 122, 916)], (126, 146, 162), (88, 106, 120))

    # Bold central pointed entrance archway
    grad_poly(body, pointed_arch_pts(cx, 916, half_w=48, h_straight=74, h_arch=62), DEEP, (52, 66, 76))

    # -------------------------------------------------------------------------
    # 3. Slender Waisted Central Tower Shaft (clean Fort-style cylinder split!)
    # -------------------------------------------------------------------------
    shaft_l = [(cx - 122, 692), (cx - 102, 540), (cx - 118, 434), (cx, 434), (cx, 692)]
    shaft_r = [(cx, 692), (cx, 434), (cx + 118, 434), (cx + 102, 540), (cx + 122, 692)]
    grad_poly(body, shaft_l, LIGHT_TOP, LIGHT_BOT)
    grad_poly(body, shaft_r, DARK_TOP, DARK_BOT)

    # Soft cast shadow immediately below the mid-tower collar ring
    grad_poly(body, [(cx - 112, 488), (cx + 112, 488), (cx + 106, 514), (cx - 106, 514)], (86, 104, 118), (94, 114, 128))
    # Re-paint sunlit left side of cast shadow lighter so shadow stays gentle
    grad_poly(body, [(cx - 112, 488), (cx, 488), (cx, 514), (cx - 106, 514)], (152, 166, 178), (178, 188, 196))

    # Bold central pointed lancet window + thin bright sill bar (echoes Fort's signature window sill!)
    grad_poly(body, pointed_arch_pts(cx, 650, half_w=28, h_straight=92, h_arch=46), DEEP, (52, 66, 76))
    grad_poly(body, [(cx - 32, 650), (cx + 32, 650), (cx + 32, 664), (cx - 32, 664)], HIGHLIGHT, LIGHT_BOT)

    # Mid-tower collar ring (clean bevelled step without heavy outline!)
    grad_poly(body, [(cx - 140, 488), (cx - 140, 448), (cx, 448), (cx, 494)], HIGHLIGHT, LIGHT_BOT)
    grad_poly(body, [(cx, 494), (cx, 448), (cx + 140, 448), (cx + 140, 488)], MID_TOP, DARK_BOT)

    # -------------------------------------------------------------------------
    # 4. Flaring Observation Gallery & Cantilevered Crown Rim
    # -------------------------------------------------------------------------
    flare_l = [(cx - 122, 448), (cx - 156, 386), (cx - 224, 344), (cx, 344), (cx, 448)]
    flare_r = [(cx, 448), (cx, 344), (cx + 224, 344), (cx + 156, 386), (cx + 122, 448)]
    grad_poly(body, flare_l, (206, 214, 222), LIGHT_BOT)
    grad_poly(body, flare_r, DARK_TOP, DARK_BOT)

    # 3 Bold lookout gallery arches tucked under the rim
    for dx, w_a in ((-88, 22), (0, 28), (88, 22)):
        grad_poly(body, pointed_arch_pts(cx + dx, 434, half_w=w_a, h_straight=30, h_arch=34), DEEP, (52, 66, 76))

    # Bold cantilevered observation deck parapet rim (bright crisp sunlit left, steel right + thin under-shadow)
    grad_poly(body, [(cx - 246, 354), (cx - 246, 338), (cx + 246, 338), (cx + 246, 354), (cx, 362)], DEEP, DARK_BOT)
    grad_poly(body, [(cx - 246, 344), (cx - 246, 294), (cx, 286), (cx, 350)], HIGHLIGHT, LIGHT_BOT)
    grad_poly(body, [(cx, 350), (cx, 286), (cx + 246, 294), (cx + 246, 344)], MID_TOP, DARK_BOT)

    # -------------------------------------------------------------------------
    # 5. Pointed Elven Dome + Twin Rim Needles + Geometric Beacon Diamond
    # -------------------------------------------------------------------------
    dome_l, dome_r = [(cx, 290)], [(cx, 290)]
    steps = 16
    for i in range(steps + 1):
        t = i / steps
        x_off = 178 * (math.cos(t * math.pi * 0.5) ** 0.92)
        y_cur = 292 - 114 * (math.sin(t * math.pi * 0.5) ** 0.85)
        dome_l.append((cx - x_off, y_cur))
    dome_l.append((cx, 178))
    for i in range(steps, -1, -1):
        t = i / steps
        x_off = 178 * (math.cos(t * math.pi * 0.5) ** 0.92)
        y_cur = 292 - 114 * (math.sin(t * math.pi * 0.5) ** 0.85)
        dome_r.append((cx + x_off, y_cur))
    grad_poly(body, dome_l, LIGHT_TOP, MID_TOP)
    grad_poly(body, dome_r, DARK_TOP, DARK_BOT)

    # Crisp geometric front dome facet (sunlit silver vs mid-slate — borderless!)
    grad_poly(body, [(cx - 66, 290), (cx - 38, 228), (cx, 178), (cx, 290)], HIGHLIGHT, LIGHT_BOT)
    grad_poly(body, [(cx, 290), (cx, 178), (cx + 38, 228), (cx + 66, 290)], MID_TOP, DARK_TOP)

    # Twin sleek side lookout needle finials
    for side in (-1, 1):
        nx = cx + side * 168
        grad_poly(body, [(nx - 18, 298), (nx, 154), (nx, 298)], HIGHLIGHT if side < 0 else LIGHT_TOP, LIGHT_BOT)
        grad_poly(body, [(nx, 298), (nx, 154), (nx + 18, 298)], MID_TOP if side < 0 else DARK_TOP, DARK_BOT)

    # Geometric Beacon Diamond Finial crowning the tower (crisp luminous apex!)
    grad_poly(body, [(cx, 88), (cx - 50, 162), (cx, 230)], HIGHLIGHT, (218, 226, 234))
    grad_poly(body, [(cx, 88), (cx + 50, 162), (cx, 230)], (146, 166, 182), DARK_TOP)

    # -------------------------------------------------------------------------
    # 6. Unified Firaxis Outer Silhouette Contour (#41515B) + Soft Drop Shadow
    # -------------------------------------------------------------------------
    alpha_arr = np.asarray(body.getchannel("A"), dtype=np.uint8)
    contour_a = disk_dilate_alpha(alpha_arr, radius=22)  # ~5.5px at 256px (exact match to Fort!)
    contour_img = Image.new("RGBA", (S, S), OUTLINE + (255,))
    contour_img.putalpha(Image.fromarray(contour_a, "L"))

    # Subtle Firaxis soft drop shadow behind contour
    sh_a = Image.fromarray(contour_a, "L").filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.32))
    shadow_img = Image.new("RGBA", (S, S), (22, 30, 38, 255))
    shadow_img.putalpha(sh_a)

    comp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    comp.alpha_composite(shadow_img, (0, 10))
    comp.alpha_composite(contour_img)
    comp.alpha_composite(body)

    # Fit cleanly centered to 89% canvas height (matching Fort & Chateau visual weight)
    bbox = comp.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
    cropped = comp.crop(bbox)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    target = int(S * 0.89)
    sc = min(target / cropped.width, target / cropped.height)
    nw, nh = round(cropped.width * sc), round(cropped.height * sc)
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    out.alpha_composite(resized, ((S - nw) // 2, (S - nh) // 2))
    return out


def save_dds_matching(im_rgba: Image.Image, dds_path: Path):
    ref = dds_path.read_bytes()
    header = bytearray(ref[:128])
    w, h = im_rgba.size
    struct.pack_into("<I", header, 12, h)
    struct.pack_into("<I", header, 16, w)
    r_mask, g_mask, b_mask, a_mask = struct.unpack_from("<IIII", header, 92)
    pix = np.asarray(im_rgba.convert("RGBA"), dtype=np.uint8)
    if r_mask == 0x00FF0000 and b_mask == 0x000000FF:
        pix = pix[..., [2, 1, 0, 3]]
    dds_path.write_bytes(bytes(header) + pix.tobytes())
    print(f"wrote {dds_path.name} ({w}x{h})")


def main():
    master = draw_watchtower_master(1024)
    LIB_SRC.parent.mkdir(parents=True, exist_ok=True)
    LIB_CUT.parent.mkdir(parents=True, exist_ok=True)
    master.save(LIB_SRC)
    master.save(LIB_CUT)

    for sz in (38, 50, 80, 256):
        ico = master.resize((sz, sz), Image.Resampling.LANCZOS)
        if sz <= 50:
            rgb = ico.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.7, percent=40, threshold=2)).convert("RGBA")
            rgb.putalpha(ico.getchannel("A"))
            ico = rgb
        save_dds_matching(ico, TEX_DIR / f"ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_{sz}.dds")

    # Side-by-side QA board beside official Civ6 Fort, Chateau, and Mission
    ua = Image.open(UNIT_ACTIONS_256).convert("RGBA")
    officials = [
        ("Official Fort",    ua.crop((1024, 256, 1280, 512))),
        ("New Watchtower",   master.resize((256, 256), Image.Resampling.LANCZOS)),
        ("Official Chateau", ua.crop((0, 512, 256, 768))),
        ("Official Mission", ua.crop((1024, 512, 1280, 768))),
    ]

    board = Image.new("RGB", (1200, 520), (24, 30, 40))
    d = ImageDraw.Draw(board)
    for idx, (_label, ic) in enumerate(officials):
        x0 = 36 + idx * 290
        y0 = 36
        d.rectangle((x0, y0, x0 + 256, y0 + 256), fill=(156, 148, 134), outline=(92, 84, 72), width=2)
        board.paste(ic, (x0, y0), ic)

    x = 60
    for ic_src in (officials[0][1], master, officials[2][1]):
        for sz in (80, 50, 38):
            r = sz // 2 + 4
            cx_b, cy_b = x + r, 410
            d.ellipse((cx_b - r, cy_b - r, cx_b + r, cy_b + r), fill=(12, 62, 108), outline=(185, 195, 205), width=2)
            ic_s = ic_src.resize((sz, sz), Image.Resampling.LANCZOS)
            board.paste(ic_s, (cx_b - sz // 2, cy_b - sz // 2), ic_s)
            x += sz + 26
        x += 48

    board.save(QA_OUT)
    print("SAVED QA BOARD:", QA_OUT)


if __name__ == "__main__":
    main()
