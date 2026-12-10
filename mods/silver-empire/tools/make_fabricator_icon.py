"""Generate the abstract, Firaxis UnitActions256-native Silver Empire Ancient Fabricator icon
(ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_{38,50,80,256}.{dds,tex}).

Distills the in-game 3D kitbash (foreground classical triumphal archway + twin parallel ribbed
arched barrel-vault greenhouses + right-side faceted arcane geodesic sphere + corner pillars)
into exact Firaxis UnitActions256 visual language: borderless cel-shaded cool-silver/slate
planes, unified #41515B outer silhouette contour, and soft drop shadow.

Usage:
    python -X utf8 mods/silver-empire/tools/make_fabricator_icon.py
"""

import math
import struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
TEX_DIR = ROOT / "src/Textures"
LIB_SRC = Path(r"C:\Users\xegna\Documents\Workspace\Civ6 modding\黎明之剑-素材\模组\白银帝国\图标源图\古代制造站改良图标-抽象版.png")
LIB_CUT = Path(r"C:\Users\xegna\Documents\Workspace\Civ6 modding\黎明之剑-素材\模组\白银帝国\加工图\古代制造站改良图标-透明底.png")
QA_OUT = Path(r"C:\Users\xegna\.gemini\antigravity-cli\brain\c6594818-46fe-4a2a-9c48-6a323ad100a7\qa_fabricator_abstract.png")
UNIT_ACTIONS_256 = Path(r"D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI SDK Assets\Civ6\pantry\Textures\UnitActions256.dds")

# Exact Firaxis UnitActions256 palette (identical to Watchtower, Fort, Airstrip, Chateau!)
OUTLINE = (65, 81, 91)         # #41515B unified outer silhouette
HIGHLIGHT = (246, 248, 250)    # #F6F8FA crisp sunlit bevel / crystal highlight
LIGHT_TOP = (235, 238, 241)    # #EBEEF1 sunlit silver-white
LIGHT_BOT = (184, 192, 200)    # #B8C0C8 lower lit silver
MID_TOP = (158, 174, 187)      # #9EAEBB cool silver-blue midtone
MID_BOT = (114, 134, 150)      # #728696 lower midtone
DARK_TOP = (110, 132, 148)     # #6E8494 shaded right face top
DARK_BOT = (77, 95, 108)       # #4D5F6C shaded right face bottom
DEEP = (65, 81, 91)            # #41515B recessed archways / window bays


def grad_poly(canvas: Image.Image, pts, c_top, c_bot, horizontal=False):
    w, h = canvas.size
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    bbox = mask.getbbox()
    if not bbox:
        return
    x0, y0, x1, y1 = bbox
    gw, gh = max(1, x1 - x0), max(1, y1 - y0)
    if horizontal:
        t = np.broadcast_to(np.linspace(0.0, 1.0, gw, dtype=np.float32)[None, :, None], (gh, gw, 1))
    else:
        t = np.broadcast_to(np.linspace(0.0, 1.0, gh, dtype=np.float32)[:, None, None], (gh, gw, 1))
    ct = np.array(c_top, dtype=np.float32)[None, None, :]
    cb = np.array(c_bot, dtype=np.float32)[None, None, :]
    rgb = np.clip(np.rint(ct * (1.0 - t) + cb * t), 0, 255).astype(np.uint8)
    m_crop = np.asarray(mask.crop(bbox), dtype=np.uint8)
    canvas.alpha_composite(Image.fromarray(np.dstack([rgb, m_crop]), "RGBA"), (x0, y0))


def disk_dilate_alpha(alpha_u8: np.ndarray, radius: int) -> np.ndarray:
    mask = alpha_u8.astype(np.float32) / 255.0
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


# Isometric projection helper: maps 3D architectural (u=front-right, v=back-right, z=up) -> 2D canvas
def iso(u, v, z, ox=504.0, oy=750.0, sx=1.0):
    # u goes down-right (+x, +y*0.52); v goes up-right (+x, -y*0.52); z goes straight up (-y)
    x = ox + (u + v) * 0.86 * sx
    y = oy + (u - v) * 0.46 * sx - z * sx
    return (x, y)


def draw_iso_box(canvas, u0, u1, v0, v1, z0, z1, c_top=(HIGHLIGHT, LIGHT_TOP),
                 c_left=(LIGHT_TOP, LIGHT_BOT), c_right=(DARK_TOP, DARK_BOT)):
    """Draw a clean borderless 3-face isometric box (top, front-left v=v0, front-right u=u1)."""
    # Front-left face (facing -v, visible at u0..u1, v=v0)
    fl = [iso(u0, v0, z0), iso(u1, v0, z0), iso(u1, v0, z1), iso(u0, v0, z1)]
    # Front-right face (facing +u, visible at u=u1, v0..v1)
    fr = [iso(u1, v0, z0), iso(u1, v1, z0), iso(u1, v1, z1), iso(u1, v0, z1)]
    # Top face (z=z1)
    tp = [iso(u0, v0, z1), iso(u1, v0, z1), iso(u1, v1, z1), iso(u0, v1, z1)]
    grad_poly(canvas, fl, *c_left)
    grad_poly(canvas, fr, *c_right)
    grad_poly(canvas, tp, *c_top)


def draw_barrel_vault(canvas, u0, u1, v0, v1, z_base, z_spring, r_arch, n_seg=14):
    """Draw a crisp isometric ribbed barrel-vault greenhouse (back-to-front along v, arched across u)."""
    uc = 0.5 * (u0 + u1)
    hu = 0.5 * (u1 - u0)

    def arch_pt(t, v_pos):
        # t in [0, 1] from u0 (left) over crest to u1 (right)
        ang = math.pi * (1.0 - t)
        u = uc + hu * math.cos(ang)
        z = z_spring + r_arch * math.sin(ang)
        return iso(u, v_pos, z)

    # 1. Right side vertical wall (at u=u1, v0..v1, z_base..z_spring)
    grad_poly(canvas, [iso(u1, v0, z_base), iso(u1, v1, z_base), iso(u1, v1, z_spring), iso(u1, v0, z_spring)],
              DARK_TOP, DARK_BOT)

    # 2. Curved barrel roof strips from back-left (t=0) over crest to front-right (t=1)
    for i in range(n_seg):
        t0, t1 = i / n_seg, (i + 1) / n_seg
        tm = 0.5 * (t0 + t1)
        quad = [arch_pt(t0, v0), arch_pt(t1, v0), arch_pt(t1, v1), arch_pt(t0, v1)]
        # Smooth sunlit silver on upper-left crest -> steel slate on shaded right drop
        if tm < 0.42:
            grad_poly(canvas, quad, HIGHLIGHT, LIGHT_TOP)
        elif tm < 0.68:
            grad_poly(canvas, quad, LIGHT_TOP, MID_TOP)
        else:
            grad_poly(canvas, quad, MID_BOT, DARK_BOT)

    # 3. Bold structural transverse ribs along v (echoing greenhouse glass-and-steel arches!)
    for frac in (0.28, 0.58, 0.86):
        vr = v0 + (v1 - v0) * frac
        rib_w = 12.0
        for i in range(n_seg):
            t0, t1 = i / n_seg, (i + 1) / n_seg
            tm = 0.5 * (t0 + t1)
            quad = [arch_pt(t0, vr - rib_w * 0.5), arch_pt(t1, vr - rib_w * 0.5),
                    arch_pt(t1, vr + rib_w * 0.5), arch_pt(t0, vr + rib_w * 0.5)]
            col = (146, 162, 176) if tm < 0.55 else DEEP
            grad_poly(canvas, quad, col, col)

    # 4. Front gable end face (at v=v0, facing front-left!)
    front_pts = [iso(u0, v0, z_base), iso(u1, v0, z_base), iso(u1, v0, z_spring)]
    for i in range(n_seg, -1, -1):
        front_pts.append(arch_pt(i / n_seg, v0))
    grad_poly(canvas, front_pts, LIGHT_TOP, LIGHT_BOT)

    # Recessed dark slate arched glass window inside front gable
    pad = 16.0
    in_pts = [iso(u0 + pad, v0, z_base + 12), iso(u1 - pad, v0, z_base + 12), iso(u1 - pad, v0, z_spring)]
    for i in range(n_seg, -1, -1):
        ang = math.pi * (1.0 - i / n_seg)
        u = uc + (hu - pad) * math.cos(ang)
        z = z_spring + (r_arch - pad * 0.9) * math.sin(ang)
        in_pts.append(iso(u, v0, z))
    grad_poly(canvas, in_pts, (86, 106, 122), DEEP)
    # Clean central mullion inside front glazed arch
    grad_poly(canvas, [iso(uc - 5, v0, z_base + 12), iso(uc + 5, v0, z_base + 12),
                       iso(uc + 5, v0, z_spring + r_arch - pad), iso(uc - 5, v0, z_spring + r_arch - pad)],
              LIGHT_TOP, MID_TOP)


def draw_pillar(canvas, u, v, z_base, height=168.0, w=20.0):
    """Crisp abstract classical marble pillar (base + shaft + capital)."""
    draw_iso_box(canvas, u - w * 1.15, u + w * 1.15, v - w * 1.15, v + w * 1.15, z_base, z_base + 22)
    draw_iso_box(canvas, u - w * 0.72, u + w * 0.72, v - w * 0.72, v + w * 0.72, z_base + 22, z_base + height - 22,
                 c_left=(HIGHLIGHT, LIGHT_BOT), c_right=(MID_TOP, DARK_BOT))
    draw_iso_box(canvas, u - w * 1.25, u + w * 1.25, v - w * 1.25, v + w * 1.25, z_base + height - 22, z_base + height,
                 c_top=(HIGHLIGHT, HIGHLIGHT), c_left=(HIGHLIGHT, LIGHT_TOP), c_right=(MID_TOP, DARK_TOP))


def draw_geodesic_orb(canvas, cx, cy, r=104.0):
    """Bold faceted arcane geodesic sphere in Firaxis cool-silver/ice-slate cel shading!"""
    # Octagonal/decagonal outer dome base silhouette
    n = 12
    outer = [(cx + r * math.cos(2 * math.pi * i / n - math.pi / 2),
              cy + r * math.sin(2 * math.pi * i / n - math.pi / 2)) for i in range(n)]
    grad_poly(canvas, outer, HIGHLIGHT, DARK_BOT)

    # Geometric icosahedron-style triangular/diamond facets radiating from upper-left highlight center!
    hx, hy = cx - r * 0.24, cy - r * 0.22
    ring = [(cx + r * 0.56 * math.cos(2 * math.pi * i / 6 - math.pi / 6),
             cy + r * 0.56 * math.sin(2 * math.pi * i / 6 - math.pi / 6)) for i in range(6)]
    out6 = [(cx + r * 0.99 * math.cos(2 * math.pi * i / 6 - math.pi / 6),
             cy + r * 0.99 * math.sin(2 * math.pi * i / 6 - math.pi / 6)) for i in range(6)]

    # Inner sunlit hex facets (luminous bright silver-white crystal core!)
    inner_cols = [
        (HIGHLIGHT, (232, 240, 246)),
        ((232, 240, 246), (196, 210, 222)),
        ((186, 202, 216), (146, 166, 182)),
        ((146, 166, 182), (112, 134, 150)),
        ((196, 210, 222), (162, 178, 192)),
        (HIGHLIGHT, (224, 234, 242)),
    ]
    for i in range(6):
        j = (i + 1) % 6
        grad_poly(canvas, [(hx, hy), ring[i], ring[j]], *inner_cols[i])

    # Outer beveled ring facets (clean geometric contrast!)
    outer_cols = [
        ((226, 234, 240), (190, 204, 216)),
        ((176, 194, 208), (130, 150, 166)),
        ((118, 138, 154), (82, 100, 114)),
        ((96, 116, 132), (72, 88, 102)),
        ((152, 170, 184), (116, 136, 152)),
        ((216, 226, 234), (180, 196, 208)),
    ]
    for i in range(6):
        j = (i + 1) % 6
        grad_poly(canvas, [ring[i], out6[i], out6[j], ring[j]], *outer_cols[i])

    # Crisp thin facet crease lines (light cool-slate so orb reads unmistakably as geodesic!)
    d = ImageDraw.Draw(canvas)
    for i in range(6):
        j = (i + 1) % 6
        d.line([(hx, hy), ring[i]], fill=(120, 140, 156, 190), width=4)
        d.line([ring[i], ring[j]], fill=(104, 124, 140, 200), width=4)
        d.line([ring[i], out6[i]], fill=(92, 112, 128, 190), width=4)


def draw_fabricator_master(size=1024) -> Image.Image:
    """Render 1024x1024 bold abstract Firaxis-native Ancient Fabricator icon."""
    S = size
    body = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # -------------------------------------------------------------------------
    # 1. Compact Isometric Stone Foundation Plinth (grounding the whole compound!)
    # -------------------------------------------------------------------------
    draw_iso_box(body, -245, 255, -195, 235, 0, 48,
                 c_top=((212, 220, 226), (178, 188, 198)),
                 c_left=(LIGHT_TOP, LIGHT_BOT),
                 c_right=(DARK_TOP, DARK_BOT))

    # Subtle front entrance stair projection under the triumphal archway
    draw_iso_box(body, -135, 18, -238, -192, 0, 26,
                 c_top=(HIGHLIGHT, LIGHT_TOP),
                 c_left=(LIGHT_TOP, LIGHT_BOT),
                 c_right=(DARK_TOP, DARK_BOT))

    # -------------------------------------------------------------------------
    # 2. Rear-Left Classical Pillar (behind the twin greenhouses)
    # -------------------------------------------------------------------------
    draw_pillar(body, -210, 195, 48, height=190, w=20)

    # -------------------------------------------------------------------------
    # 3. Twin Parallel Arched Barrel-Vault Fabricator Greenhouses (iconic silhouette!)
    # -------------------------------------------------------------------------
    # Left barrel vault (further back-left)
    draw_barrel_vault(body, u0=-188, u1=-44, v0=-60, v1=210, z_base=48, z_spring=132, r_arch=78)
    # Right barrel vault (parallel right beside it!)
    draw_barrel_vault(body, u0=-32, u1=112, v0=-60, v1=210, z_base=48, z_spring=132, r_arch=78)

    # -------------------------------------------------------------------------
    # 4. Right-Side Faceted Arcane Geodesic Sphere + Far-Right Pillar
    # -------------------------------------------------------------------------
    draw_pillar(body, 220, 190, 48, height=188, w=20)
    orb_x, orb_y = iso(176, 36, 134)
    draw_geodesic_orb(body, orb_x, orb_y, r=96.0)

    # -------------------------------------------------------------------------
    # 5. Foreground Classical Triumphal Archway (bold centerpiece in front of twin vaults!)
    # -------------------------------------------------------------------------
    # Main arch block: u in [-154, 42], v in [-192, -132], z in [48, 224]
    draw_iso_box(body, -154, 42, -192, -132, 48, 206,
                 c_top=(HIGHLIGHT, LIGHT_TOP),
                 c_left=(HIGHLIGHT, (194, 204, 214)),
                 c_right=(DARK_TOP, DARK_BOT))
    # Protruding classical entablature cornice cap
    draw_iso_box(body, -166, 54, -202, -124, 204, 242,
                 c_top=(HIGHLIGHT, LIGHT_TOP),
                 c_left=(HIGHLIGHT, LIGHT_BOT),
                 c_right=(MID_TOP, DARK_BOT))
    # Subtle cornice shadow stripe underneath overhang
    grad_poly(body, [iso(-154, -192, 192), iso(42, -192, 192), iso(42, -192, 204), iso(-154, -192, 204)],
              MID_BOT, MID_TOP)

    # Clean bold arched central doorway cutout in triumphal archway (facing front-left)
    u_mid = -56.0
    hw = 38.0
    z_sp = 122.0
    r_door = 40.0
    arch_pts = [iso(u_mid - hw, -192, 48), iso(u_mid + hw, -192, 48), iso(u_mid + hw, -192, z_sp)]
    for i in range(12, -1, -1):
        ang = math.pi * (1.0 - i / 12.0)
        arch_pts.append(iso(u_mid + hw * math.cos(ang), -192, z_sp + r_door * math.sin(ang)))
    grad_poly(body, arch_pts, DEEP, (52, 66, 76))
    # Subtle inner arch depth side-wall (gives genuine 2.5D Civ6 archway depth!)
    inner_wall = [iso(u_mid - hw, -192, 48), iso(u_mid - hw + 18, -172, 48),
                  iso(u_mid - hw + 18, -172, z_sp + 14), iso(u_mid - hw, -192, z_sp)]
    grad_poly(body, inner_wall, (104, 124, 140), DARK_BOT)

    # -------------------------------------------------------------------------
    # 6. Front Corner Classical Pillars (framing left & front-right of plinth!)
    # -------------------------------------------------------------------------
    draw_pillar(body, -214, -162, 48, height=176, w=20)
    draw_pillar(body, 114, -162, 48, height=176, w=20)

    # -------------------------------------------------------------------------
    # 7. Unified Firaxis Outer Silhouette Contour (#41515B) + Soft Drop Shadow
    # -------------------------------------------------------------------------
    alpha_arr = np.asarray(body.getchannel("A"), dtype=np.uint8)
    contour_a = disk_dilate_alpha(alpha_arr, radius=22)  # ~5.5px at 256px (exact match to Fort/Watchtower!)
    contour_img = Image.new("RGBA", (S, S), OUTLINE + (255,))
    contour_img.putalpha(Image.fromarray(contour_a, "L"))

    sh_a = Image.fromarray(contour_a, "L").filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.32))
    shadow_img = Image.new("RGBA", (S, S), (22, 30, 38, 255))
    shadow_img.putalpha(sh_a)

    comp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    comp.alpha_composite(shadow_img, (0, 10))
    comp.alpha_composite(contour_img)
    comp.alpha_composite(body)

    # Fit cleanly centered to 89% canvas width/height (matching Fort, Chateau, Airstrip, Watchtower!)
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
    master = draw_fabricator_master(1024)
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
        save_dds_matching(ico, TEX_DIR / f"ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_{sz}.dds")

    # Side-by-side QA board: Official Lumber Mill | New Ancient Fabricator | New Watchtower | Official Airstrip
    ua = Image.open(UNIT_ACTIONS_256).convert("RGBA")
    wt = Image.open(TEX_DIR / "ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_256.dds").convert("RGBA")
    items = [
        ua.crop((0, 256, 256, 512)),          # Official Lumber Mill
        master.resize((256, 256), Image.Resampling.LANCZOS),  # New Abstract Fabricator
        wt,                                    # New Abstract Watchtower
        ua.crop((1280, 256, 1536, 512)),      # Official Airstrip (arched hangar + tower!)
    ]

    board = Image.new("RGB", (1200, 520), (24, 30, 40))
    d = ImageDraw.Draw(board)
    for idx, ic in enumerate(items):
        x0 = 36 + idx * 290
        y0 = 36
        d.rectangle((x0, y0, x0 + 256, y0 + 256), fill=(156, 148, 134), outline=(92, 84, 72), width=2)
        board.paste(ic, (x0, y0), ic)

    x = 60
    for ic_src in (items[0], master, wt):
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
