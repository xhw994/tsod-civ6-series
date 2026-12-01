"""Pass 9B: Star Temple Tripo HD Model (H3.5) Carved Ivory-Stone & Champagne-Gold Lower Hull
Grafted Seamlessly Under the Preserved Star Temple Upper Deck (`retopo10k-clean-p9b-tripo`).

Reads Pass 3 baseline (`retopo10k-clean-p3/star-temple-retopo10k-clean-p3.blend`),
Pass 1/3 baseline textures (`retopo10k-clean-p1/textures/`), Pass 4 approved upper/crest
textures (`retopo10k-clean-p4/textures/`), and Tripo H3.5 10K-quad retopologized lower hull
(`retopo10k-clean-p9b-tripo/tripo_lower_hull_h35_retopo10k.glb`) strictly READ-ONLY without
modifying P1..P8 or P9A!

Writes Pass 9B outputs exclusively to:
  - `models/star-temple/redesign-v02/retopo10k-clean-p9b-tripo/`
    (including the comparison board `p9b_tripo_board.jpg`)
"""
import json
import math
import shutil
import subprocess
import sys
from collections import defaultdict, deque
from pathlib import Path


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


ROOT = Path(__file__).resolve().parents[1] / 'models/star-temple/redesign-v02'
P1_TEX_DIR = ROOT / "retopo10k-clean-p1" / "textures"
P3_BLEND = ROOT / "retopo10k-clean-p3" / "star-temple-retopo10k-clean-p3.blend"
P4_TEX_DIR = ROOT / "retopo10k-clean-p4" / "textures"

OUT_DIR = ROOT / "retopo10k-clean-p9b-tripo"
OUT_TEX_DIR = OUT_DIR / "textures"
OUT_RENDER_DIR = OUT_DIR / "renders"

TRIPO_GLB = OUT_DIR / "tripo_lower_hull_h35_retopo10k.glb"
CONCEPT_IMG = OUT_DIR / "star_temple_lower_hull_concept.jpg"

BOARD_OUT = OUT_DIR / "p9b_tripo_board.jpg"

ACTIVE_GROUPS = ["GEO-hull", "GEO-palace", "GEO-garden"]
KEEL_YC = -0.010


# =============================================================================
# 6-PANEL PASS 9B SHOWCASE BOARD COMPOSITOR (SYSTEM PYTHON + PILLOW)
# =============================================================================
def compose_comparison_board():
    from PIL import Image, ImageDraw, ImageFont

    audit_path = OUT_DIR / "audit.json"
    audit = json.loads(audit_path.read_text(encoding="utf-8")) if audit_path.exists() else {}
    total_tris = audit.get("total_tris", 0)
    hull_b = audit.get("watertight_after_p9b", {}).get("GEO-hull", {}).get("boundary_edges", 0)
    tripo_b = audit.get("stage_b_tripo_lower_hull", {}).get("tripo_lower_boundary_edges", 0)
    tripo_tris = audit.get("stage_b_tripo_lower_hull", {}).get("tripo_lower_tris", 0)
    z_min = audit.get("global_bbox_z_min", 0.0)
    up_diff = audit.get("textures", {}).get("upper_hull_max_diff", 0.0)

    panels = [
        ("1. Concept Art Input (Carved Ivory-Stone & Gold Hull)", CONCEPT_IMG, (232, 188, 92)),
        ("2. Clay Underside P9B (Tripo H3.5 Sculpted Relief)", OUT_RENDER_DIR / "p9b_clay_underside_lit.png", (72, 205, 148)),
        ("3. Textured Underside P9B (2K Calibrated Marble & Gold)", OUT_RENDER_DIR / "p9b_tex_underside.png", (78, 186, 232)),
        ("4. Side Ortho P9B (Tailored Deck Fit & Glowing Rune Brow)", OUT_RENDER_DIR / "p9b_tex_side_ortho.png", (78, 186, 232)),
        ("5. Bottom-Up P9B (Symmetrical Flanks + Fluted Keel Nozzle)", OUT_RENDER_DIR / "p9b_tex_bottom_up.png", (72, 205, 148)),
        ("6. Hero 3/4 Top View P9B (Zero Upper Regressions + Unified Stone)", OUT_RENDER_DIR / "p9b_tex_hero34.png", (232, 188, 92)),
    ]

    pw, ph = 960, 600
    label_h = 38
    header_h = 64
    gap = 14
    pad = 16

    W = pad * 2 + pw * 3 + gap * 2
    H = header_h + pad + (label_h + ph) * 2 + gap + pad

    canvas = Image.new("RGB", (W, H), (20, 23, 29))
    draw = ImageDraw.Draw(canvas)

    def load_font(size: int, bold: bool = False):
        candidates = (
            [paths.win_font("segoeuib.ttf"), paths.win_font("arialbd.ttf")]
            if bold
            else [paths.win_font("segoeui.ttf"), paths.win_font("arial.ttf")]
        )
        for fp in candidates:
            if Path(fp).exists():
                return ImageFont.truetype(fp, size)
        return ImageFont.load_default()

    f_title = load_font(23, bold=True)
    f_sub = load_font(15, bold=False)
    f_label = load_font(18, bold=True)

    draw.rectangle([0, 0, W, header_h], fill=(26, 30, 38))
    draw.line([0, header_h - 1, W, header_h - 1], fill=(54, 64, 80), width=2)
    draw.text(
        (pad + 4, 18),
        "STAR TEMPLE RETOPO 10K  \u2014  PASS 9B: TRIPO H3.5 SCULPTED IVORY-STONE & CHAMPAGNE-GOLD LOWER HULL",
        fill=(240, 244, 250),
        font=f_title,
    )
    meta_txt = (
        f"Total: {total_tris:,} tris (Tripo Lower: {tripo_tris:,}) | Z_min: {z_min:.4f} | "
        f"Upper diff: {up_diff:.1f} | Tripo bound: {tripo_b} | Hull bound: {hull_b}"
    )
    bbox = draw.textbbox((0, 0), meta_txt, font=f_sub)
    tw = bbox[2] - bbox[0]
    draw.text((W - pad - tw - 4, 23), meta_txt, fill=(166, 182, 202), font=f_sub)

    for idx, (title, img_path, accent) in enumerate(panels):
        row = idx // 3
        col = idx % 3
        x0 = pad + col * (pw + gap)
        y0 = header_h + pad + row * (label_h + ph + gap)

        draw.rectangle([x0, y0, x0 + pw, y0 + label_h], fill=(32, 37, 46))
        draw.rectangle([x0, y0, x0 + 6, y0 + label_h], fill=accent)
        draw.text((x0 + 16, y0 + 8), title, fill=(234, 239, 246), font=f_label)

        im = Image.open(img_path).convert("RGB")
        # Preserve aspect ratio neatly with clean center letterbox/fit for concept image (16:9 -> 16:10)
        if idx == 0 and im.size != (pw, ph):
            bg_c = im.getpixel((8, 8))
            panel_im = Image.new("RGB", (pw, ph), bg_c)
            scale = min(pw / im.width, ph / im.height)
            nw, nh = int(round(im.width * scale)), int(round(im.height * scale))
            im_r = im.resize((nw, nh), Image.Resampling.LANCZOS)
            panel_im.paste(im_r, ((pw - nw) // 2, (ph - nh) // 2))
            im = panel_im
        elif im.size != (pw, ph):
            im = im.resize((pw, ph), Image.Resampling.LANCZOS)
        canvas.paste(im, (x0, y0 + label_h))

        draw.rectangle([x0, y0, x0 + pw - 1, y0 + label_h + ph - 1], outline=(52, 60, 74), width=1)

    BOARD_OUT.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(BOARD_OUT, format="JPEG", quality=94, subsampling=0)
    print(f"Saved 6-panel Pass 9B showcase board: {BOARD_OUT} ({W}x{H})")


# =============================================================================
# 4K GUTTER DILATION + 2K LANCZOS PBR CALIBRATION WORKER (SYSTEM PYTHON + PILLOW)
# =============================================================================
def dilate_rgb(arr, valid, iters: int = 10):
    """Recipe 12: Dilate valid UV island pixels outward at 4K BEFORE 2K LANCZOS downsample
    to completely eliminate black (0,0,0) mipmap gutter seams."""
    import numpy as np

    out = arr.copy()
    mask = valid.copy()
    for _ in range(iters):
        need = ~mask
        if not need.any():
            break
        acc = np.zeros_like(out)
        cnt = np.zeros(mask.shape, dtype=np.float32)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
            w = 1.0 if (dy == 0 or dx == 0) else 0.7
            sm = np.roll(np.roll(mask, dy, axis=0), dx, axis=1)
            sv = np.roll(np.roll(out, dy, axis=0), dx, axis=1)
            if dy == 1:
                sm[0, :] = False
            elif dy == -1:
                sm[-1, :] = False
            if dx == 1:
                sm[:, 0] = False
            elif dx == -1:
                sm[:, -1] = False
            mf = sm.astype(np.float32) * w
            acc += sv * mf[..., None]
            cnt += mf
        fill = need & (cnt > 0)
        out[fill] = acc[fill] / cnt[fill, None]
        mask[fill] = True
    return out


def smoothstep_np(edge0: float, edge1: float, x):
    import numpy as np

    t = np.clip((x - edge0) / max(edge1 - edge0, 1e-6), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def box_blur_2d(arr, radius: int, passes: int = 2):
    import numpy as np

    if radius <= 0:
        return arr.astype(np.float32, copy=True)
    out = arr.astype(np.float32, copy=True)
    k = 2 * radius + 1
    for _ in range(passes):
        p = np.pad(out, ((0, 0), (radius, radius)), mode="edge")
        cs = np.cumsum(p, axis=1)
        cs = np.pad(cs, ((0, 0), (1, 0)), mode="constant", constant_values=0.0)
        out = (cs[:, k:] - cs[:, :-k]) / float(k)
        p = np.pad(out, ((radius, radius), (0, 0)), mode="edge")
        cs = np.cumsum(p, axis=0)
        cs = np.pad(cs, ((1, 0), (0, 0)), mode="constant", constant_values=0.0)
        out = (cs[k:, :] - cs[:-k, :]) / float(k)
    return out


def sobel_normal_from_height_np(hmap, strength: float = 0.25):
    import numpy as np

    p = np.pad(hmap, 1, mode="edge")
    gx = ((p[:-2, 2:] + 2.0 * p[1:-1, 2:] + p[2:, 2:]) - (p[:-2, :-2] + 2.0 * p[1:-1, :-2] + p[2:, :-2])) * 0.25
    gy = ((p[2:, :-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:]) - (p[:-2, :-2] + 2.0 * p[:-2, 1:-1] + p[:-2, 2:])) * 0.25
    # Top-down PIL row orientation (+y downward -> invert gy for OpenGL tangent normal +Y up)
    nx = -gx * strength
    ny = gy * strength
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([nx * inv, ny * inv, nz * inv], axis=-1)


def calibrate_tripo_pbr_2k_worker():
    """Run Recipe 12 (4K UV gutter dilation + B<0.58 normal repair + 2K LANCZOS + De-Washout
    & Cross-Part Palette Auto-Matching to Star Temple's preserved upper marble & antique gold)."""
    import numpy as np
    from PIL import Image

    raw_dir = OUT_TEX_DIR / "_raw_tripo"
    meta_in = json.loads((raw_dir / "palette_targets.json").read_text(encoding="utf-8"))
    target_stone_rgb = np.array(meta_in["palace_stone_rgb"], dtype=np.float32)  # ~[0.674, 0.641, 0.585]
    target_gold_rgb = np.array(meta_in["palace_gold_rgb"], dtype=np.float32)    # ~[0.744, 0.681, 0.530]

    # 1) Load raw extracted textures (4K BaseColor, 2K ORM, 2K Normal)
    bc4k = np.asarray(Image.open(raw_dir / "raw_BaseColor.png").convert("RGB"), dtype=np.float32) / 255.0
    orm_raw = np.asarray(Image.open(raw_dir / "raw_ORM.png").convert("RGB"), dtype=np.float32) / 255.0
    nrm_raw = np.asarray(Image.open(raw_dir / "raw_Normal.png").convert("RGB"), dtype=np.float32) / 255.0

    # 2) Recipe 12 Step 1: Repair corrupted tangent-space Normal texels (B < 0.58 or R/G > 0.96)
    valid_nrm = nrm_raw.max(axis=-1) > 0.03
    bad_nrm = valid_nrm & ((nrm_raw[..., 2] < 0.58) | (nrm_raw[..., 0] > 0.96) | (nrm_raw[..., 1] > 0.96))
    bad_nrm_pct = float(bad_nrm.sum() / max(int(valid_nrm.sum()), 1) * 100.0)
    nrm_fixed = nrm_raw.copy()
    nrm_fixed[bad_nrm] = np.array([0.5, 0.5, 1.0], dtype=np.float32)
    if (~valid_nrm).any():
        nrm_fixed = dilate_rgb(nrm_fixed, valid_nrm, iters=10)
    if nrm_fixed.shape[:2] != (2048, 2048):
        nrm_2k_img = Image.fromarray(np.clip(nrm_fixed * 255.0, 0, 255).astype(np.uint8)).resize(
            (2048, 2048), Image.Resampling.LANCZOS
        )
        nrm2k = np.asarray(nrm_2k_img, dtype=np.float32) / 255.0
    else:
        nrm2k = nrm_fixed

    # 3) Recipe 12 Step 2: 4K UV Gutter Dilation (10 iters) BEFORE LANCZOS 4K -> 2K downsample!
    valid_bc4k = bc4k.max(axis=-1) > 0.03
    raw_gutter_pct = float((~valid_bc4k).mean() * 100.0)
    bc4k_dil = dilate_rgb(bc4k, valid_bc4k, iters=10)
    # Fill any far-away untouched background pixels with warm stone tone so zero black remains anywhere
    still_black = bc4k_dil.max(axis=-1) <= 0.03
    if still_black.any():
        bc4k_dil[still_black] = target_stone_rgb * 0.85

    bc2k_img = Image.fromarray(np.clip(bc4k_dil * 255.0, 0, 255).astype(np.uint8)).resize(
        (2048, 2048), Image.Resampling.LANCZOS
    )
    bc2k = np.asarray(bc2k_img, dtype=np.float32) / 255.0

    # Dilate & align ORM to 2048x2048
    valid_orm = orm_raw.max(axis=-1) > 0.03
    orm_dil = dilate_rgb(orm_raw, valid_orm, iters=8) if (~valid_orm).any() else orm_raw
    if orm_dil.shape[:2] != (2048, 2048):
        orm_img = Image.fromarray(np.clip(orm_dil * 255.0, 0, 255).astype(np.uint8)).resize(
            (2048, 2048), Image.Resampling.LANCZOS
        )
        orm2k = np.asarray(orm_img, dtype=np.float32) / 255.0
    else:
        orm2k = orm_dil

    raw_rgh = orm2k[..., 1]
    raw_met = orm2k[..., 2]

    # 4) Silky-Smooth Continuous Semantic Material Masks (ZERO harsh luminance cliffs or blotches!)
    r, g, b = bc2k[..., 0], bc2k[..., 1], bc2k[..., 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    warm = r - b
    cool = b - r
    cyan_diff = np.minimum(g, b) - r

    # A. Glowing Pale-Cyan Runes & Thruster Plasma Rings
    w_cyan_core = (
        smoothstep_np(0.042, 0.105, cyan_diff)
        * smoothstep_np(0.48, 0.68, b)
        * smoothstep_np(0.48, 0.68, g)
    )
    w_cyan_bright = (
        smoothstep_np(0.018, 0.052, cyan_diff)
        * smoothstep_np(0.76, 0.88, lum)
        * smoothstep_np(0.78, 0.90, b)
    )
    w_cyan = np.clip(np.maximum(w_cyan_core, w_cyan_bright * 0.92), 0.0, 1.0)

    # B. Antique Champagne-Gold Ribs, Frames, Thruster Bezels & Keel Fin Trim
    #    Feather gently (1px blur) so gold-to-marble transitions are butter-smooth with zero stair-stepping!
    w_gold_raw = (
        smoothstep_np(0.022, 0.078, warm)
        * smoothstep_np(0.008, 0.045, g - b)
        * smoothstep_np(0.24, 0.42, r)
        * (1.0 - w_cyan)
    )
    w_gold = np.clip(box_blur_2d(w_gold_raw, radius=1, passes=1) * (1.0 - w_cyan), 0.0, 1.0)

    # C. True Recessed Dark-Slate Rune Bays & Inner Thruster Wells (ONLY cool bluish-slate recesses,
    #    NOT neutral shaded ivory stone -> ZERO jagged dark blotches on carved marble bow & flutes!)
    w_slate_raw = (
        smoothstep_np(0.006, 0.052, cool)
        * smoothstep_np(0.54, 0.24, lum)
        * (1.0 - w_cyan)
        * (1.0 - w_gold)
    )
    w_slate = np.clip(box_blur_2d(w_slate_raw, radius=1, passes=1) * (1.0 - w_cyan) * (1.0 - w_gold), 0.0, 1.0)

    # D. Carved Pale Ivory-Marble Stone Hull (remaining hero stone!)
    w_stone = np.clip(1.0 - w_cyan - w_gold - w_slate, 0.0, 1.0)
    w_sum = np.maximum(w_cyan + w_gold + w_slate + w_stone, 1e-6)
    w_cyan, w_gold, w_slate, w_stone = w_cyan / w_sum, w_gold / w_sum, w_slate / w_sum, w_stone / w_sum

    # 5) Continuous, Monotonic Cross-Part Palette Calibration (ZERO posterization steps!)
    #    Target: Star Temple's sunlit warm ivory marble (`target_stone_rgb`) & antique champagne gold (`target_gold_rgb`).
    tgt_stone_lum = float(0.299 * target_stone_rgb[0] + 0.587 * target_stone_rgb[1] + 0.114 * target_stone_rgb[2])
    tgt_stone_chroma = target_stone_rgb / max(tgt_stone_lum, 1e-4)  # normalized warm ivory hue vector

    # Smooth monotonic gamma lift lifts shadowed stone cleanly into rich carved marble tones
    # (lum 0.20 -> 0.34, 0.36 -> 0.49, 0.55 -> 0.64, 0.78 -> 0.79) with ZERO cliff anywhere!
    stone_lum_out = np.clip(0.11 + 0.79 * np.power(np.clip(lum, 0.01, 1.0), 0.76), 0.14, 0.85)
    # Gently preserve 25% of original local chroma nuance + 75% warm Star Temple ivory marble hue
    src_chroma = bc2k / np.maximum(lum[..., None], 0.08)
    src_chroma = np.clip(src_chroma, 0.75, 1.28)
    stone_chroma_blend = 0.78 * tgt_stone_chroma[None, None, :] + 0.22 * src_chroma
    bc_stone = np.clip(stone_lum_out[..., None] * stone_chroma_blend, 0.14, 0.86)

    # Antique Champagne-Gold calibration: warm sunlit gold matched to upper temple!
    tgt_gold_lum = float(0.299 * target_gold_rgb[0] + 0.587 * target_gold_rgb[1] + 0.114 * target_gold_rgb[2])
    rich_gold_chroma = (target_gold_rgb / max(tgt_gold_lum, 1e-4)) * np.array([1.03, 1.00, 0.94], dtype=np.float32)
    gold_lum_out = np.clip(0.18 + 0.76 * np.power(np.clip(lum, 0.01, 1.0), 0.72), 0.22, 0.86)
    bc_gold = np.clip(gold_lum_out[..., None] * rich_gold_chroma[None, None, :], 0.18, 0.88)

    # True Recessed Dark-Slate Rune Bays: rich architectural cool slate-charcoal with smooth shading!
    slate_chroma = np.array([0.82, 0.96, 1.12], dtype=np.float32)
    slate_lum_out = np.clip(0.06 + 0.58 * np.power(np.clip(lum, 0.01, 1.0), 1.08), 0.06, 0.44)
    bc_slate = np.clip(slate_lum_out[..., None] * slate_chroma[None, None, :], 0.05, 0.45)

    # Glowing Pale-Cyan Runes & Thruster Plasma Rings: crisp icy cyan!
    cyan_boost = np.clip((lum - 0.35) / 0.55, 0.38, 1.0)
    bc_cyan = np.stack(
        [0.46 + 0.28 * cyan_boost, 0.84 + 0.13 * cyan_boost, 0.94 + 0.05 * cyan_boost],
        axis=-1,
    )

    bc_cal = np.clip(
        bc_stone * w_stone[..., None]
        + bc_gold * w_gold[..., None]
        + bc_slate * w_slate[..., None]
        + bc_cyan * w_cyan[..., None],
        0.04,
        0.96,
    )

    # Strict Physical Metallic Map (pure non-metallic ivory stone <= 0.025, gleaming gold ~ 0.72!)
    met_stone = np.clip(0.012 + 0.008 * (raw_met - 0.5), 0.005, 0.022)
    met_gold = np.clip(0.74 + 0.08 * (raw_met - 0.5), 0.70, 0.80)
    met_slate = np.clip(0.22 + 0.08 * (raw_met - 0.5), 0.16, 0.30)
    met_cyan = np.full_like(raw_met, 0.02)
    # Use crisp un-blurred gold/slate weighting on Metallic so stone pixels stay strictly <= 0.035!
    met_cal = np.clip(
        met_stone * w_stone + met_gold * w_gold + met_slate * w_slate + met_cyan * w_cyan,
        0.0,
        0.82,
    )
    met_cal = np.where(w_stone > 0.90, np.minimum(met_cal, 0.035), met_cal)

    # Strict Physical Roughness Map (warm sunlit satin marble 0.50-0.58, satin gold 0.28-0.33!)
    rgh_stone = np.clip(0.54 - 0.05 * (stone_lum_out - 0.62) + 0.04 * (raw_rgh - 0.5), 0.48, 0.60)
    rgh_gold = np.clip(0.30 + 0.05 * (raw_rgh - 0.5), 0.26, 0.34)
    rgh_slate = np.clip(0.48 + 0.06 * (raw_rgh - 0.5), 0.42, 0.56)
    rgh_cyan = np.full_like(raw_rgh, 0.14)
    rgh_cal = np.clip(
        rgh_stone * w_stone + rgh_gold * w_gold + rgh_slate * w_slate + rgh_cyan * w_cyan,
        0.12,
        0.82,
    )

    # Clean Emission Map (ONLY bright pale-cyan runes & thruster rings softly emit!)
    emi_core = np.clip(w_cyan * smoothstep_np(0.50, 0.78, np.maximum(g, b)), 0.0, 1.0)
    emi_halo = box_blur_2d(emi_core, radius=2, passes=1) * 0.24
    emi_strength = np.clip(emi_core * 0.90 + emi_halo * (1.0 - emi_core) * w_cyan, 0.0, 1.0)
    emi_color = np.array([0.28, 0.78, 0.98], dtype=np.float32)
    emi_cal = np.clip(emi_strength[..., None] * emi_color[None, None, :], 0.0, 1.0)

    # Clean Unit-Renormalized Tangent-Space Normal Map (trust Tripo H3.5's crisp 5M->2K baked normal
    # with only ultra-delicate 0.06 micro-carving boost -> ZERO noisy speckles!)
    nvec = nrm2k * 2.0 - 1.0
    lum_cal = 0.299 * bc_cal[..., 0] + 0.587 * bc_cal[..., 1] + 0.114 * bc_cal[..., 2]
    micro_n = sobel_normal_from_height_np(lum_cal, strength=0.08)
    nvec[..., 0] += micro_n[..., 0] * 0.18
    nvec[..., 1] += micro_n[..., 1] * 0.18
    nvec[..., 2] = np.maximum(nvec[..., 2], 0.28)
    nvec /= np.maximum(np.linalg.norm(nvec, axis=-1, keepdims=True), 1e-6)
    nrm_cal = np.clip(nvec * 0.5 + 0.5, 0.0, 1.0)

    # Save calibrated 2K PBR maps
    def save_rgb(arr, name):
        Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8)).save(OUT_TEX_DIR / name, optimize=True)

    def save_gray(arr, name):
        g8 = np.clip(arr * 255.0, 0, 255).astype(np.uint8)
        Image.fromarray(np.stack([g8, g8, g8], axis=-1)).save(OUT_TEX_DIR / name, optimize=True)

    save_rgb(bc_cal, "LowerHull_Tripo_BaseColor.png")
    save_gray(met_cal, "LowerHull_Tripo_Metallic.png")
    save_gray(rgh_cal, "LowerHull_Tripo_Roughness.png")
    save_rgb(nrm_cal, "LowerHull_Tripo_Normal.png")
    save_rgb(emi_cal, "LowerHull_Tripo_Emission.png")

    stats = {
        "raw_bc_size": [int(bc4k.shape[1]), int(bc4k.shape[0])],
        "output_size": [2048, 2048],
        "raw_bc_gutter_black_pct": round(raw_gutter_pct, 2),
        "post_dilation_black_pct": round(float((bc_cal.max(axis=-1) <= 0.03).mean() * 100.0), 4),
        "repaired_bad_nrm_pct": round(bad_nrm_pct, 3),
        "mask_pct": {
            "ivory_stone": round(float(w_stone.mean() * 100.0), 1),
            "champagne_gold": round(float(w_gold.mean() * 100.0), 1),
            "dark_slate": round(float(w_slate.mean() * 100.0), 1),
            "cyan_emission": round(float(w_cyan.mean() * 100.0), 1),
        },
        "calibrated_means": {
            "stone_rgb": [round(float(x), 4) for x in bc_cal[w_stone > 0.70].mean(axis=0)],
            "stone_metallic_max": round(float(met_cal[w_stone > 0.96].max()), 4) if (w_stone > 0.96).any() else 0.0,
            "stone_metallic_mean": round(float(met_cal[w_stone > 0.70].mean()), 4),
            "stone_roughness_mean": round(float(rgh_cal[w_stone > 0.70].mean()), 4),
            "gold_rgb": [round(float(x), 4) for x in bc_cal[w_gold > 0.60].mean(axis=0)],
            "gold_metallic_mean": round(float(met_cal[w_gold > 0.60].mean()), 4),
            "gold_roughness_mean": round(float(rgh_cal[w_gold > 0.60].mean()), 4),
            "emission_active_pct": round(float((emi_cal.max(axis=-1) > 0.05).mean() * 100.0), 2),
        },
        "target_palace_stone_rgb": [round(float(x), 4) for x in target_stone_rgb],
        "target_palace_gold_rgb": [round(float(x), 4) for x in target_gold_rgb],
    }
    (raw_dir / "calibration_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    print("  Tripo 2K PBR calibration stats:", json.dumps(stats))


if "--compose-board" in sys.argv:
    compose_comparison_board()
    sys.exit(0)

if "--calibrate-tripo-pbr" in sys.argv:
    calibrate_tripo_pbr_2k_worker()
    sys.exit(0)


# =============================================================================
# BLENDER PIPELINE IMPORTS (ONLY EXECUTED INSIDE BLENDER!)
# =============================================================================
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

OUT_DIR.mkdir(parents=True, exist_ok=True)
OUT_TEX_DIR.mkdir(parents=True, exist_ok=True)
OUT_RENDER_DIR.mkdir(parents=True, exist_ok=True)


def clamp(v: float, lo: float, hi: float) -> float:
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = clamp((x - edge0) / max(edge1 - edge0, 1e-9), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def load_image_raw_np(path: Path) -> np.ndarray:
    im = bpy.data.images.load(str(path), check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(buf)
    arr = buf.reshape((h, w, 4))[..., :3].copy()
    bpy.data.images.remove(im)
    return arr


def save_blender_image_raw_png(img, path: Path):
    """Save an embedded Blender image to PNG without sRGB/AgX color-management distortion."""
    w, h = img.size
    old_cs = img.colorspace_settings.name
    img.colorspace_settings.name = "Non-Color"
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    img.colorspace_settings.name = old_cs

    tmp = bpy.data.images.new(name="_tmp_extract", width=w, height=h, alpha=False, float_buffer=False)
    tmp.colorspace_settings.name = "Non-Color"
    tmp.pixels.foreach_set(buf)
    tmp.filepath_raw = str(path)
    tmp.file_format = "PNG"
    tmp.save()
    bpy.data.images.remove(tmp)


def is_green_rgb(r: float, g: float, b: float) -> bool:
    return (g > r * 1.12) and (g > b * 1.18) and (g > 0.14)


def get_green_verts(obj, bc_arr: np.ndarray) -> set:
    h, w, _ = bc_arr.shape
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    uv_layer = bm.loops.layers.uv.active
    greens = set()
    if uv_layer is not None:
        for v in bm.verts:
            for l in v.link_loops:
                uv = l[uv_layer].uv
                px = int(clamp(round(uv.x * (w - 1)), 0, w - 1))
                py = int(clamp(round(uv.y * (h - 1)), 0, h - 1))
                r, g, b = bc_arr[py, px]
                if is_green_rgb(float(r), float(g), float(b)):
                    greens.add(v.index)
                    break
    bm.free()
    return greens


def audit_watertight(obj) -> dict:
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    boundary_edges = sum(1 for e in bm.edges if e.is_boundary)
    non_manifold_all = sum(1 for e in bm.edges if not e.is_manifold)
    non_manifold_gt2_or_0 = sum(1 for e in bm.edges if len(e.link_faces) > 2 or len(e.link_faces) == 0)
    loose_verts = sum(1 for v in bm.verts if len(v.link_edges) == 0)
    tris = sum(len(f.verts) - 2 for f in bm.faces)
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    res = {
        "verts": len(bm.verts),
        "polys": len(bm.faces),
        "tris": tris,
        "boundary_edges": boundary_edges,
        "non_manifold_edges": non_manifold_all,
        "non_manifold_gt2_or_0": non_manifold_gt2_or_0,
        "loose_verts": loose_verts,
        "bbox": {
            "x": [round(min(xs), 4), round(max(xs), 4)],
            "y": [round(min(ys), 4), round(max(ys), 4)],
            "z": [round(min(zs), 4), round(max(zs), 4)],
        },
    }
    bm.free()
    return res


def rasterize_mesh_3d_to_uv(obj, h: int, w: int):
    pos_map = np.zeros((h, w, 3), dtype=np.float32)
    valid = np.zeros((h, w), dtype=bool)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    uv_layer = bm.loops.layers.uv.active
    for f in bm.faces:
        uvs = [l[uv_layer].uv for l in f.loops]
        cos = [l.vert.co for l in f.loops]
        for k in range(1, len(uvs) - 1):
            u0, u1, u2 = uvs[0], uvs[k], uvs[k + 1]
            p0 = np.array([cos[0].x, cos[0].y, cos[0].z], dtype=np.float32)
            p1 = np.array([cos[k].x, cos[k].y, cos[k].z], dtype=np.float32)
            p2 = np.array([cos[k + 1].x, cos[k + 1].y, cos[k + 1].z], dtype=np.float32)
            ax, ay = u0.x * (w - 1), u0.y * (h - 1)
            bx, by = u1.x * (w - 1), u1.y * (h - 1)
            cx, cy = u2.x * (w - 1), u2.y * (h - 1)
            x0 = max(0, int(math.floor(min(ax, bx, cx))))
            x1 = min(w - 1, int(math.ceil(max(ax, bx, cx))))
            y0 = max(0, int(math.floor(min(ay, by, cy))))
            y1 = min(h - 1, int(math.ceil(max(ay, by, cy))))
            denom = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
            if abs(denom) < 1e-8 or x1 < x0 or y1 < y0:
                continue
            gx, gy = np.meshgrid(
                np.arange(x0, x1 + 1, dtype=np.float32),
                np.arange(y0, y1 + 1, dtype=np.float32),
            )
            w1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / denom
            w2 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / denom
            w3 = 1.0 - w1 - w2
            ins = (w1 >= -0.015) & (w2 >= -0.015) & (w3 >= -0.015)
            if not ins.any():
                continue
            valid[y0 : y1 + 1, x0 : x1 + 1][ins] = True
            pos_map[y0 : y1 + 1, x0 : x1 + 1][ins] = (
                w1[ins, None] * p0 + w2[ins, None] * p1 + w3[ins, None] * p2
            )
    bm.free()
    return valid, pos_map


# =============================================================================
# STEP 1: IDENTICAL PROVEN PASS 7/8 UPPER-DECK PRESERVATION SPLIT
# =============================================================================
def strip_dirty_lower_hull(hull_obj, bc_arr: np.ndarray, emi_arr: np.ndarray) -> dict:
    """Remove 100% of the old P3 dirty Tripo lower hull below the golden deck lip while
    preserving 100% of upper marble deck, golden deck border lip, prow/stern tips, and
    hanging diamond wing-corner crests."""
    h, w, _ = bc_arr.shape
    bm = bmesh.new()
    bm.from_mesh(hull_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    uv_layer = bm.loops.layers.uv.active

    orig_faces = len(bm.faces)
    orig_boundary = sum(1 for e in bm.edges if e.is_boundary)

    def face_sample(f):
        u_c = sum(l[uv_layer].uv.x for l in f.loops) / len(f.loops)
        v_c = sum(l[uv_layer].uv.y for l in f.loops) / len(f.loops)
        px_c = int(clamp(round(u_c * (w - 1)), 0, w - 1))
        py_c = int(clamp(round(v_c * (h - 1)), 0, h - 1))
        rgb_c = bc_arr[py_c, px_c]
        e_max = float(emi_arr[py_c, px_c].max())
        any_cyan_corner = (rgb_c[2] > rgb_c[0] * 1.15 and rgb_c[1] > 0.34)
        for l in f.loops:
            uv = l[uv_layer].uv
            px = int(clamp(round(uv.x * (w - 1)), 0, w - 1))
            py = int(clamp(round(uv.y * (h - 1)), 0, h - 1))
            e_l = float(emi_arr[py, px].max())
            if e_l > e_max:
                e_max = e_l
            rg = bc_arr[py, px]
            if rg[2] > rg[0] * 1.16 and rg[1] > 0.34:
                any_cyan_corner = True
        return rgb_c, e_max, any_cyan_corner

    del_faces = []
    for f in bm.faces:
        fc = f.calc_center_median()
        zs = [v.co.z for v in f.verts]
        z_min, z_max = min(zs), max(zs)
        rgb, e_max, any_cyan_corner = face_sample(f)
        is_gold = (rgb[0] > rgb[2] * 1.10) and (rgb[0] > 0.42)
        is_cyan = (e_max > 0.08) or any_cyan_corner

        in_wing_crest_gold = (
            abs(fc.x) > 0.236
            and -0.056 <= fc.y <= 0.020
            and z_min >= 0.150
            and is_gold
            and not is_cyan
        )
        in_wing_crest_jewel = (
            abs(fc.x) > 0.244
            and -0.042 <= fc.y <= 0.006
            and z_min >= 0.152
            and z_max <= 0.212
        )
        in_wing_crest = in_wing_crest_gold or in_wing_crest_jewel

        in_gold_tip = (
            (fc.y < -0.435 or fc.y > 0.415)
            and fc.z >= 0.204
            and is_gold
            and not is_cyan
        )
        in_upper_deck = (fc.z >= 0.205 and not (is_cyan and fc.z < 0.212)) or (
            z_max >= 0.209 and not is_cyan and fc.z >= 0.203
        )

        if not (in_upper_deck or in_wing_crest or in_gold_tip):
            del_faces.append(f)

    bmesh.ops.delete(bm, geom=del_faces, context="FACES")

    loose_edges = [e for e in bm.edges if len(e.link_faces) == 0]
    if loose_edges:
        bmesh.ops.delete(bm, geom=loose_edges, context="EDGES")
    loose_verts = [v for v in bm.verts if len(v.link_edges) == 0]
    if loose_verts:
        bmesh.ops.delete(bm, geom=loose_verts, context="VERTS")

    bm.faces.ensure_lookup_table()
    vis = set()
    stragglers = []
    for f in bm.faces:
        if f.index in vis:
            continue
        q = deque([f])
        vis.add(f.index)
        comp = []
        while q:
            cf = q.popleft()
            comp.append(cf)
            for e in cf.edges:
                for nf in e.link_faces:
                    if nf.index not in vis:
                        vis.add(nf.index)
                        q.append(nf)
        max_z = max(v.co.z for cf in comp for v in cf.verts)
        if len(comp) < 15 and max_z < 0.212:
            stragglers.extend(comp)
    if stragglers:
        bmesh.ops.delete(bm, geom=stragglers, context="FACES")
        le = [e for e in bm.edges if len(e.link_faces) == 0]
        if le:
            bmesh.ops.delete(bm, geom=le, context="EDGES")
        lv = [v for v in bm.verts if len(v.link_edges) == 0]
        if lv:
            bmesh.ops.delete(bm, geom=lv, context="VERTS")

    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    after_split_boundary = sum(1 for e in bm.edges if e.is_boundary)
    preserved_vert_count = len(bm.verts)

    # Hidden recessed underside cut-rim cap inside upper-deck cavity (Z=0.210 -> <= 492 bound!)
    cap_faces_added = 0
    low_b_edges = [
        e for e in bm.edges
        if e.is_boundary and e.verts[0].co.z < 0.212 and e.verts[1].co.z < 0.212
        and not (abs(e.verts[0].co.x) > 0.236 and -0.056 < e.verts[0].co.y < 0.022 and e.verts[0].co.z < 0.198)
        and not (abs(e.verts[1].co.x) > 0.236 and -0.056 < e.verts[1].co.y < 0.022 and e.verts[1].co.z < 0.198)
    ]
    adj = defaultdict(list)
    for e in low_b_edges:
        adj[e.verts[0]].append(e)
        adj[e.verts[1]].append(e)

    vis_e = set()
    chains = []
    ordered_starts = [e for e in low_b_edges if len(adj[e.verts[0]]) != 2 or len(adj[e.verts[1]]) != 2] + low_b_edges
    for start_e in ordered_starts:
        if start_e in vis_e:
            continue
        if len(adj[start_e.verts[0]]) != 2:
            cur_v = start_e.verts[0]
        elif len(adj[start_e.verts[1]]) != 2:
            cur_v = start_e.verts[1]
        else:
            cur_v = start_e.verts[0]
        chain_edges = []
        cur_e = start_e
        while cur_e is not None and cur_e not in vis_e:
            vis_e.add(cur_e)
            chain_edges.append(cur_e)
            nxt_v = cur_e.other_vert(cur_v)
            if len(adj[nxt_v]) != 2:
                break
            nxt_e = None
            for cand in adj[nxt_v]:
                if cand not in vis_e:
                    nxt_e = cand
                    break
            cur_v = nxt_v
            cur_e = nxt_e
        if len(chain_edges) >= 4:
            chains.append(chain_edges)

    for ch in chains:
        ch_verts = list({v for ce in ch for v in ce.verts})
        cy = clamp(sum(v.co.y for v in ch_verts) / float(len(ch_verts)), -0.40, 0.40)
        v_hub = bm.verts.new(Vector((0.0, cy, 0.210)))
        for ce in ch:
            v0, v1 = ce.verts[0], ce.verts[1]
            lf = ce.link_faces[0]
            loops = list(lf.loops)
            rev = False
            for idx_l, lp in enumerate(loops):
                if lp.vert == v0 and loops[(idx_l + 1) % len(loops)].vert == v1:
                    rev = True
                    break
            tri = (v1, v0, v_hub) if rev else (v0, v1, v_hub)
            try:
                nf = bm.faces.new(tri)
                nf.smooth = False
                for lp_n in nf.loops:
                    lp_n[uv_layer].uv = lf.loops[0][uv_layer].uv
                cap_faces_added += 1
            except ValueError:
                pass

    bm.normal_update()
    bm.to_mesh(hull_obj.data)
    bm.free()
    hull_obj.data.update()

    after_cap_audit = audit_watertight(hull_obj)
    stats = {
        "orig_hull_faces": orig_faces,
        "deleted_lower_faces": len(del_faces),
        "pruned_stragglers": len(stragglers),
        "preserved_upper_faces": after_cap_audit["polys"] - cap_faces_added,
        "preserved_upper_vert_count": preserved_vert_count,
        "cap_faces_added": cap_faces_added,
        "orig_boundary_edges": orig_boundary,
        "after_split_boundary_edges": after_split_boundary,
        "after_cap_boundary_edges": after_cap_audit["boundary_edges"],
    }
    print("  Step 1 (Strip old P3 lower hull) stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 2: PRESERVED UPPER TEXTURE AUDIT + TRIPO 4K->2K PBR CALIBRATION
# =============================================================================
def sample_palace_palette(palace_obj, bc_arr: np.ndarray) -> tuple[list[float], list[float]]:
    h, w, _ = bc_arr.shape
    uv_l = palace_obj.data.uv_layers.active.data
    rgbs = []
    for p in palace_obj.data.polygons:
        for li in p.loop_indices:
            uv = uv_l[li].uv
            px = int(clamp(round(uv.x * (w - 1)), 0, w - 1))
            py = int(clamp(round(uv.y * (h - 1)), 0, h - 1))
            rgbs.append(bc_arr[py, px])
    rgbs = np.array(rgbs, dtype=np.float32)
    lum = 0.299 * rgbs[:, 0] + 0.587 * rgbs[:, 1] + 0.114 * rgbs[:, 2]
    sat = (rgbs.max(axis=1) - rgbs.min(axis=1)) / np.maximum(rgbs.max(axis=1), 1e-5)
    stone = rgbs[(lum > 0.52) & (sat < 0.18)]
    gold = rgbs[(lum > 0.42) & (sat >= 0.20) & (rgbs[:, 0] > rgbs[:, 2] * 1.15)]
    return stone.mean(axis=0).tolist(), gold.mean(axis=0).tolist()


def prepare_upper_and_tripo_textures(
    palace_obj, p1_upper_check_mask: np.ndarray, tripo_raw_imgs: dict
) -> dict:
    """Copy untouched P4/P1 upper-deck textures (asserting upper_hull_max_diff == 0.0!)
    and run Recipe 12 4K-dilation + B<0.58 normal repair + De-Washout PBR calibration
    on the Tripo lower hull textures."""
    # 1) Copy untouched upper-deck textures strictly read-only from P4 / P1
    upper_sources = {
        "StarTemple_BaseColor.png": P4_TEX_DIR / "StarTemple_BaseColor.png",
        "StarTemple_Metallic.png": P4_TEX_DIR / "StarTemple_Metallic.png",
        "StarTemple_Roughness.png": P4_TEX_DIR / "StarTemple_Roughness.png",
        "StarTemple_Normal.png": P1_TEX_DIR / "StarTemple_Normal.png",
        "StarTemple_Emission.png": P4_TEX_DIR / "StarTemple_Emission.png",
    }
    for fname, src in upper_sources.items():
        shutil.copy2(src, OUT_TEX_DIR / fname)

    # Assert exact zero diff above Z=0.20 vs P1 baseline (same gate as P7/P8!)
    bc_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_BaseColor.png")
    met_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Metallic.png")[..., 0]
    rgh_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Roughness.png")[..., 0]
    nrm_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Normal.png")
    emi_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Emission.png")

    bc_u = load_image_raw_np(OUT_TEX_DIR / "StarTemple_BaseColor.png")
    met_u = load_image_raw_np(OUT_TEX_DIR / "StarTemple_Metallic.png")[..., 0]
    rgh_u = load_image_raw_np(OUT_TEX_DIR / "StarTemple_Roughness.png")[..., 0]
    nrm_u = load_image_raw_np(OUT_TEX_DIR / "StarTemple_Normal.png")
    emi_u = load_image_raw_np(OUT_TEX_DIR / "StarTemple_Emission.png")

    upper_max_diff = max(
        float(np.abs(bc_u[p1_upper_check_mask] - bc_p1[p1_upper_check_mask]).max()),
        float(np.abs(met_u[p1_upper_check_mask] - met_p1[p1_upper_check_mask]).max()),
        float(np.abs(rgh_u[p1_upper_check_mask] - rgh_p1[p1_upper_check_mask]).max()),
        float(np.abs(nrm_u[p1_upper_check_mask] - nrm_p1[p1_upper_check_mask]).max()),
        float(np.abs(emi_u[p1_upper_check_mask] - emi_p1[p1_upper_check_mask]).max()),
    )
    assert upper_max_diff == 0.0, f"UPPER DECK REGRESSION DETECTED: {upper_max_diff}"

    # 2) Sample palace warm marble & champagne-gold target RGB for cross-part palette matching
    pal_stone_rgb, pal_gold_rgb = sample_palace_palette(palace_obj, bc_u)

    raw_dir = OUT_TEX_DIR / "_raw_tripo"
    raw_dir.mkdir(parents=True, exist_ok=True)
    save_blender_image_raw_png(tripo_raw_imgs["BaseColor"], raw_dir / "raw_BaseColor.png")
    save_blender_image_raw_png(tripo_raw_imgs["ORM"], raw_dir / "raw_ORM.png")
    save_blender_image_raw_png(tripo_raw_imgs["Normal"], raw_dir / "raw_Normal.png")
    (raw_dir / "palette_targets.json").write_text(
        json.dumps({"palace_stone_rgb": pal_stone_rgb, "palace_gold_rgb": pal_gold_rgb}, indent=2),
        encoding="utf-8",
    )

    # 3) Run fast NumPy + Pillow 4K gutter dilation -> 2K LANCZOS calibration in system Python
    subprocess.run(["python", str(Path(__file__).resolve()), "--calibrate-tripo-pbr"], check=True)
    cal_stats = json.loads((raw_dir / "calibration_stats.json").read_text(encoding="utf-8"))

    # Remove scratch raw extraction directory so output textures folder stays spotless
    shutil.rmtree(raw_dir, ignore_errors=True)

    return {
        "upper_hull_max_diff": round(upper_max_diff, 6),
        "tripo_lower_pbr": cal_stats,
    }


# =============================================================================
# STEP 3: TRIPO LOWER HULL LEVELING, HERO-FLANK MIRRORING & DIAMOND DECK FIT
# =============================================================================
def measure_upper_deck_envelope(hull_obj) -> tuple[np.ndarray, np.ndarray, np.ndarray, object]:
    """Measure the exact preserved Star Temple upper-deck outer golden lip half-width W_deck(y),
    outer golden cornice Z height Z_cornice(y), and build a BVHTree of upward-facing upper-deck
    faces (`n.z > 0.25`) so ZERO Tripo lower hull vertex can ever poke through the marble deck!"""
    from mathutils.bvhtree import BVHTree

    vs = np.array([[v.co.x, v.co.y, v.co.z] for v in hull_obj.data.vertices], dtype=np.float64)
    deck_v = vs[vs[:, 2] >= 0.203]

    y_grid = np.linspace(-0.505, 0.495, 41)
    w_outer = np.zeros_like(y_grid)
    z_cornice = np.zeros_like(y_grid)

    for i, y0 in enumerate(y_grid):
        m = np.abs(deck_v[:, 1] - y0) <= 0.028
        if m.sum() == 0:
            w_outer[i] = 0.0
            z_cornice[i] = 0.218
        else:
            w_outer[i] = float(np.abs(deck_v[m, 0]).max())
            # Outer golden cornice rim vertices (|x| > 82% of w_outer)
            m_edge = m & (np.abs(deck_v[:, 0]) >= 0.82 * max(w_outer[i], 0.005))
            if m_edge.any():
                # Median Z of the golden cornice lip edge (~0.216-0.224)
                z_cornice[i] = float(np.percentile(deck_v[m_edge, 2], 45))
            else:
                z_cornice[i] = float(np.percentile(deck_v[m, 2], 45))

    # Smooth curves lightly so contour is C2 clean
    w_smooth = w_outer.copy()
    zc_smooth = z_cornice.copy()
    for _ in range(2):
        tmp = w_smooth.copy()
        tmp[1:-1] = 0.25 * w_smooth[:-2] + 0.50 * w_smooth[1:-1] + 0.25 * w_smooth[2:]
        w_smooth = tmp
        tmpz = zc_smooth.copy()
        tmpz[1:-1] = 0.25 * zc_smooth[:-2] + 0.50 * zc_smooth[1:-1] + 0.25 * zc_smooth[2:]
        zc_smooth = tmpz

    # Build BVHTree strictly from upward-facing preserved upper deck polygons (marble floor/stairs/cornice top!)
    bm_top = bmesh.new()
    bm_top.from_mesh(hull_obj.data)
    bm_top.normal_update()
    del_non_top = [f for f in bm_top.faces if f.normal.z < 0.25 or f.calc_center_median().z < 0.205]
    if del_non_top:
        bmesh.ops.delete(bm_top, geom=del_non_top, context="FACES")
    bvh_top = BVHTree.FromBMesh(bm_top)
    bm_top.free()

    return y_grid, w_smooth, zc_smooth, bvh_top


def build_and_graft_tripo_lower_hull(hull_obj, palace_obj, tripo_obj) -> tuple[dict, int]:
    """Transform, plane-level, bilaterally mirror (-X hero concept flank -> +X),
    tailor-fit to Star Temple's diamond upper deck overhang, and join seamlessly into GEO-hull."""
    bm = bmesh.new()
    bm.from_mesh(tripo_obj.data)
    bm.transform(tripo_obj.matrix_world)

    # 1) Weld UV-split glTF vertices (loop UVs are preserved 100% intact!)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    # 2) Rotate +X prow -> -Y prow (-90 deg around Z)
    bm.transform(Matrix.Rotation(math.radians(-90.0), 4, "Z"))
    bm.normal_update()

    # 3) Exact weighted plane-fit leveling of the flat top deck plane -> normal (0, 0, +1)
    top_pts = []
    for f in bm.faces:
        if f.normal.z > 0.55:
            fc = f.calc_center_median()
            if -0.32 <= fc.y <= 0.22:
                top_pts.append([fc.x, fc.y, fc.z, f.calc_area()])
    tp = np.array(top_pts, dtype=np.float64)
    A = np.column_stack([tp[:, 0], tp[:, 1], np.ones(len(tp))])
    W = tp[:, 3]
    a, b, _ = np.linalg.lstsq(A * W[:, None], tp[:, 2] * W, rcond=None)[0]
    n_top = Vector((-a, -b, 1.0)).normalized()
    q_level = n_top.rotation_difference(Vector((0.0, 0.0, 1.0)))
    bm.transform(q_level.to_matrix().to_4x4())
    bm.normal_update()

    # 4) Find exact symmetry centerline X passing through keel nozzle & prow apex
    xs_raw = np.array([v.co.x for v in bm.verts])
    ys_raw = np.array([v.co.y for v in bm.verts])
    zs_raw = np.array([v.co.z for v in bm.verts])
    z_min_raw = float(zs_raw.min())
    zs_rel = zs_raw - z_min_raw

    noz_mask = zs_rel < 0.045
    x_noz = float(xs_raw[noz_mask].mean())
    y_noz = float(ys_raw[noz_mask].mean())

    # Prow apex (frontmost 2% vertices)
    y_p2 = float(np.percentile(ys_raw, 2.0))
    prow_mask = ys_raw <= y_p2
    x_prow = float(xs_raw[prow_mask].mean())
    y_prow = float(ys_raw[prow_mask].mean())

    # Yaw correction so prow -> nozzle vector aligns dead-straight along Y!
    yaw_rad = math.atan2(x_prow - x_noz, y_noz - y_prow)
    yaw_deg = math.degrees(yaw_rad)
    # Clamp yaw correction conservatively (<= 5 deg) so we never distort silhouette
    yaw_rad = math.radians(clamp(yaw_deg, -5.0, 5.0))
    bm.transform(Matrix.Translation(Vector((-x_noz, -y_noz, -z_min_raw))))
    bm.transform(Matrix.Rotation(yaw_rad, 4, "Z"))
    bm.normal_update()

    # Re-center X strictly on the keel nozzle tip center (x=0.0000!)
    zs_tmp = np.array([v.co.z for v in bm.verts])
    xs_tmp = np.array([v.co.x for v in bm.verts])
    z_min_2 = float(zs_tmp.min())
    x_noz_2 = float(xs_tmp[zs_tmp < z_min_2 + 0.040].mean())
    bm.transform(Matrix.Translation(Vector((-x_noz_2, 0.0, -z_min_2))))

    # 5) HERO-FLANK BILATERAL SYMMETRIZATION (`-X` hero concept flank -> `+X`!)
    #    Bisect cleanly along X=0 keeping x <= 0 (the ultra-crisp concept-art flank!),
    #    mirror onto +X preserving loop UVs, flip mirrored winding, weld seam, fill any tiny holes!
    geom_all = list(bm.verts) + list(bm.edges) + list(bm.faces)
    bmesh.ops.bisect_plane(
        bm,
        geom=geom_all,
        dist=1e-5,
        plane_co=Vector((0.0, 0.0, 0.0)),
        plane_no=Vector((1.0, 0.0, 0.0)),
        clear_outer=True,
        clear_inner=False,
    )
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    # Snap near-centerline verts strictly to X = 0.0
    for v in bm.verts:
        if abs(v.co.x) < 3e-4:
            v.co.x = 0.0

    # Duplicate the -X half and mirror across X=0 while preserving per-loop UVs!
    uv_layer = bm.loops.layers.uv.active
    orig_verts = list(bm.verts)
    orig_faces = list(bm.faces)
    v_map = {}
    for v in orig_verts:
        if v.co.x == 0.0:
            v_map[v] = v
        else:
            v_map[v] = bm.verts.new(Vector((-v.co.x, v.co.y, v.co.z)))

    mirrored_faces = []
    for f in orig_faces:
        # Reverse loop order so mirrored face normals stay consistently outward!
        loops_rev = list(reversed(f.loops))
        new_vs = [v_map[l.vert] for l in loops_rev]
        # Skip degenerate faces if all verts collapsed to centerline
        if len(set(new_vs)) < 3:
            continue
        try:
            nf = bm.faces.new(new_vs)
            nf.smooth = f.smooth
            for lp_new, lp_old in zip(nf.loops, loops_rev):
                lp_new[uv_layer].uv = lp_old[uv_layer].uv.copy()
            mirrored_faces.append(nf)
        except ValueError:
            pass

    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-4)
    # Close any tiny Tripo pinholes cleanly (sides <= 64)
    bm.edges.ensure_lookup_table()
    b_edges_pre = [e for e in bm.edges if e.is_boundary]
    if b_edges_pre:
        bmesh.ops.holes_fill(bm, edges=b_edges_pre, sides=64)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    # Verify outward normal health via signed volume
    bm_vol = bm.copy()
    bmesh.ops.triangulate(bm_vol, faces=bm_vol.faces)
    signed_vol = sum(f.verts[0].co.dot(f.verts[1].co.cross(f.verts[2].co)) / 6.0 for f in bm_vol.faces)
    bm_vol.free()
    if signed_vol < 0.0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        signed_vol = -signed_vol

    # 6) MEASURE LEVELED HERO-SYMMETRICAL TRIPO DIMENSIONS & COMPUTE TAILORED DIAMOND FIT!
    ys_t = np.array([v.co.y for v in bm.verts], dtype=np.float64)
    xs_t = np.array([v.co.x for v in bm.verts], dtype=np.float64)
    zs_t = np.array([v.co.z for v in bm.verts], dtype=np.float64)

    y_min_t, y_max_t = float(ys_t.min()), float(ys_t.max())
    z_min_t, z_max_t = float(zs_t.min()), float(zs_t.max())

    # Measure exact brow rim Z per Y slice (top of the rune belt along flanks, excluding hidden top dome!)
    y_t_bins = np.linspace(y_min_t + 0.06, y_max_t - 0.06, 18)
    brow_zs = []
    for y0 in y_t_bins:
        m = np.abs(ys_t - y0) <= 0.035
        if m.sum() < 10:
            continue
        mx = float(np.abs(xs_t[m]).max())
        m_out = m & (np.abs(xs_t) > 0.78 * mx)
        if m_out.sum() >= 3:
            brow_zs.append(float(np.percentile(zs_t[m_out], 85)))
    z_brow_t = float(np.median(brow_zs)) if brow_zs else (z_min_t + 0.74 * (z_max_t - z_min_t))

    # Axial Y placement:
    #   Target prow tip = -0.502 (tucked ~12mm cleanly under sharp golden prow beak -0.514!)
    #   Target stern tip = +0.490 (tucked ~10mm cleanly under golden stern rim +0.500!)
    #   Target keel nozzle (currently at y=0.0) stays right near KEEL_YC = -0.010!
    y_target_prow = -0.502
    y_target_stern = +0.490
    sy_fore = (KEEL_YC - y_target_prow) / max(0.0 - y_min_t, 1e-4)
    sy_aft = (y_target_stern - KEEL_YC) / max(y_max_t - 0.0, 1e-4)

    def map_y(y_raw: float) -> float:
        t = smoothstep(-0.08, 0.08, y_raw)
        sy = sy_fore * (1.0 - t) + sy_aft * t
        return KEEL_YC + y_raw * sy

    # Measure preserved upper deck outer lip W_deck(y), cornice height Z_cornice(y), and top-surface BVH!
    y_grid, w_deck_outer, z_cornice_grid, bvh_top = measure_upper_deck_envelope(hull_obj)

    # Vertical Z placement:
    #   Keep nozzle tip EXACTLY at Z = 0.0000!
    #   Map brow rim (z_brow_t) up cleanly to Z_BROW_BASE = 0.2175 (embedding +6-8mm solidly INSIDE
    #   the bright golden deck cornice lip so ZERO dark sub-cornice ledge or light gap shows!)
    #   Compress hidden top-cap dome cleanly into [0.2175, 0.2210] then BVH-clamp every vertex
    #   strictly >= 3mm BELOW the upper marble deck surface!
    z_brow_base = 0.2175
    sz_body = z_brow_base / max(z_brow_t - z_min_t, 1e-4)

    for v in bm.verts:
        y_new = map_y(v.co.y)
        z_rel = v.co.z - z_min_t
        if z_rel <= (z_brow_t - z_min_t):
            z_new = z_rel * sz_body
        else:
            excess = (z_rel - (z_brow_t - z_min_t)) / max(z_max_t - z_brow_t, 1e-4)
            z_new = z_brow_base + 0.0035 * (1.0 - math.exp(-2.2 * excess))
        v.co.y = y_new
        v.co.z = z_new

    # Measure W_tripo(y) AND local outer brow max Z along Y so we smoothly close any bow/stern Z dip!
    ys_m = np.array([v.co.y for v in bm.verts], dtype=np.float64)
    xs_m = np.array([v.co.x for v in bm.verts], dtype=np.float64)
    zs_m = np.array([v.co.z for v in bm.verts], dtype=np.float64)

    w_tripo = np.zeros_like(y_grid)
    z_tripo_brow = np.full_like(y_grid, z_brow_base)
    for i, y0 in enumerate(y_grid):
        m = np.abs(ys_m - y0) <= 0.032
        if m.any():
            mx = float(np.abs(xs_m[m]).max())
            w_tripo[i] = mx
            m_out = m & (np.abs(xs_m) >= 0.72 * max(mx, 0.005))
            if m_out.any():
                z_tripo_brow[i] = float(np.percentile(zs_m[m_out], 95))

    for _ in range(2):
        tmp = w_tripo.copy()
        tmp[1:-1] = 0.25 * w_tripo[:-2] + 0.50 * w_tripo[1:-1] + 0.25 * w_tripo[2:]
        w_tripo = tmp
        tmpz = z_tripo_brow.copy()
        tmpz[1:-1] = 0.25 * z_tripo_brow[:-2] + 0.50 * z_tripo_brow[1:-1] + 0.25 * z_tripo_brow[2:]
        z_tripo_brow = tmpz

    # Desired tailored half-width W_target(y):
    #   - Snugly hugs right beneath the bright golden deck cornice edge (inset only 2.5-4.5mm!)
    #     so the dark P3 sub-cornice ledge is 100% hidden inside the carved ivory-gold hull!
    #   - At midship hanging wing crests (y in [-0.056, +0.022]), tuck cleanly at <= 0.236 so the
    #     hanging golden diamond wing crests (|x| > 0.238) clasp the outside cleanly with ZERO clip!
    w_target = np.zeros_like(y_grid)
    for i, y0 in enumerate(y_grid):
        w_d = w_deck_outer[i]
        inset = 0.0022 + 0.0028 * smoothstep(0.04, 0.24, w_d)
        wt = max(w_d - inset, 0.003)
        crest_t = 1.0 - smoothstep(0.022, 0.072, abs(y0 - (-0.018)))
        wt = min(wt, 0.235 * crest_t + wt * (1.0 - crest_t))
        w_target[i] = wt

    ratio_grid = np.clip(w_target / np.maximum(w_tripo, 0.015), 0.32, 0.98)
    for _ in range(3):
        tmp = ratio_grid.copy()
        tmp[1:-1] = 0.25 * ratio_grid[:-2] + 0.50 * ratio_grid[1:-1] + 0.25 * ratio_grid[2:]
        ratio_grid = tmp

    # Per-Y smooth upper-brow lift delta so bow & stern brow edges meet the golden cornice 100% flush!
    z_lift_grid = np.clip((z_cornice_grid + 0.0025) - z_tripo_brow, 0.0, 0.024)
    for _ in range(3):
        tmpl = z_lift_grid.copy()
        tmpl[1:-1] = 0.25 * z_lift_grid[:-2] + 0.50 * z_lift_grid[1:-1] + 0.25 * z_lift_grid[2:]
        z_lift_grid = tmpl

    sx_nozzle_iso = 0.5 * (sy_fore + sy_aft) * 0.94

    # Apply tailored smooth diamond-envelope fit + seamless brow lift + exact BVH deck-top safety clamp!
    for v in bm.verts:
        y = v.co.y
        z = v.co.z
        sx_hull = float(np.interp(y, y_grid, ratio_grid))
        r_keel = math.hypot(v.co.x, y - KEEL_YC)
        w_noz = (1.0 - smoothstep(0.055, 0.115, r_keel)) * (1.0 - smoothstep(0.042, 0.078, z))
        sx_eff = sx_hull * (1.0 - w_noz) + sx_nozzle_iso * w_noz
        v.co.x *= sx_eff

        # Smoothly lift ONLY upper brow zone (z > 0.135) up to meet golden cornice lip flush!
        dz_brow = float(np.interp(y, y_grid, z_lift_grid)) * smoothstep(0.130, 0.205, z)
        v.co.z += dz_brow

        # Hard safety check 1: NEVER protrude outside the golden deck outer lip!
        w_lim = float(np.interp(y, y_grid, w_deck_outer)) - 0.0022
        if w_lim > 0.002 and abs(v.co.x) > w_lim:
            v.co.x = math.copysign(w_lim, v.co.x)

        # Hard safety check 2: Exact vertical BVHTree raycast against preserved upper marble deck top!
        #   Guarantees ZERO vertex EVER pokes above the marble floor, recessed steps, or golden cornice top!
        if v.co.z > 0.195:
            hit_loc, _, _, _ = bvh_top.ray_cast(Vector((v.co.x, v.co.y, 0.50)), Vector((0.0, 0.0, -1.0)), 0.40)
            if hit_loc is not None:
                z_max_allowed = hit_loc.z - 0.0028
                if v.co.z > z_max_allowed:
                    v.co.z = z_max_allowed
            else:
                # Near very thin tip edge outside vertical projection: stay strictly below local cornice!
                z_c_loc = float(np.interp(y, y_grid, z_cornice_grid)) - 0.0015
                if v.co.z > z_c_loc:
                    v.co.z = z_c_loc

    # Exact final grounding: ensure Z_min == 0.0000 exact!
    z_min_final = min(v.co.z for v in bm.verts)
    if abs(z_min_final) > 1e-7:
        for v in bm.verts:
            v.co.z -= z_min_final

    # Verify ZERO upper-deck poke-through via BVHTree audit!
    poke_through_verts = 0
    for v in bm.verts:
        if v.co.z > 0.200:
            hit_loc, _, _, _ = bvh_top.ray_cast(Vector((v.co.x, v.co.y, 0.50)), Vector((0.0, 0.0, -1.0)), 0.40)
            if hit_loc is not None and v.co.z > hit_loc.z - 0.001:
                poke_through_verts += 1

    # Silky sculptural shading: smooth polygons + crisp sharp crease ONLY at true architectural >= 54 deg steps!
    # (Preserves crisp fluted keel & gold frame ridges while keeping curved marble bow & circular thrusters silky!)
    sharp_rad = math.radians(54.0)
    for f in bm.faces:
        f.smooth = True
    tripo_sharps = 0
    for e in bm.edges:
        if len(e.link_faces) == 2:
            if e.calc_face_angle(0.0) >= sharp_rad:
                e.smooth = False
                tripo_sharps += 1
            else:
                e.smooth = True
        else:
            e.smooth = False

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    tripo_b = sum(1 for e in bm.edges if e.is_boundary)
    tripo_nm = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    tripo_tris = sum(len(f.verts) - 2 for f in bm.faces)
    tripo_verts = len(bm.verts)
    t_xs = [v.co.x for v in bm.verts]
    t_ys = [v.co.y for v in bm.verts]
    t_zs = [v.co.z for v in bm.verts]

    # Measure clearance against preserved upper deck & hanging wing crests
    overhang_violations = sum(
        1 for v in bm.verts if abs(v.co.x) > float(np.interp(v.co.y, y_grid, w_deck_outer)) + 1e-4
    )

    # Write cleaned lower hull back to tripo_obj, apply WEIGHTED_NORMAL (keep_sharp=True) on it cleanly!
    bm.to_mesh(tripo_obj.data)
    bm.free()
    tripo_obj.matrix_world = Matrix.Identity(4)
    tripo_obj.data.update()

    bpy.ops.object.select_all(action="DESELECT")
    tripo_obj.select_set(True)
    bpy.context.view_layer.objects.active = tripo_obj
    wn = tripo_obj.modifiers.new(name="TripoLowerWeightedNormals", type="WEIGHTED_NORMAL")
    wn.mode = "FACE_AREA"
    wn.weight = 48
    wn.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier=wn.name)
    tripo_obj.select_set(False)

    # Now append cleaned Tripo lower hull cleanly into GEO-hull on Material Slot 1!
    # Build calibrated MAT_StarTemple_LowerHull_Tripo material
    mat_tripo = build_calibrated_tripo_material()
    hull_obj.data.materials.append(mat_tripo)
    tripo_mat_idx = len(hull_obj.data.materials) - 1
    assert tripo_mat_idx == 1, f"Expected Tripo material slot 1, got {tripo_mat_idx}"

    # Ensure tripo_obj uses slot 0 -> will be mapped to slot 1 on join
    tripo_obj.data.materials.clear()
    tripo_obj.data.materials.append(mat_tripo)

    # Rename UV layer on tripo_obj to match GEO-hull's active UV layer name before joining!
    hull_uv_name = hull_obj.data.uv_layers.active.name
    if tripo_obj.data.uv_layers.active:
        tripo_obj.data.uv_layers.active.name = hull_uv_name

    # Join tripo_obj into hull_obj cleanly via bpy.ops.object.join (preserves custom Weighted Normals + material slots!)
    tripo_vert_start = len(hull_obj.data.vertices)
    bpy.ops.object.select_all(action="DESELECT")
    hull_obj.select_set(True)
    tripo_obj.select_set(True)
    bpy.context.view_layer.objects.active = hull_obj
    bpy.ops.object.join()
    hull_obj.select_set(False)
    hull_obj.data.update()

    stats = {
        "tripo_lower_verts": tripo_verts,
        "tripo_lower_tris": tripo_tris,
        "tripo_lower_boundary_edges": tripo_b,
        "tripo_lower_non_manifold_edges": tripo_nm,
        "tripo_lower_signed_vol": round(signed_vol, 5),
        "tripo_lower_sharp_edges": tripo_sharps,
        "plane_level_normal": [round(float(c), 4) for c in n_top],
        "yaw_correction_deg": round(math.degrees(yaw_rad), 3),
        "sy_fore": round(sy_fore, 4),
        "sy_aft": round(sy_aft, 4),
        "sz_body": round(sz_body, 4),
        "overhang_violations": overhang_violations,
        "upper_deck_poke_through_verts": poke_through_verts,
        "tripo_bbox": {
            "x": [round(min(t_xs), 4), round(max(t_xs), 4)],
            "y": [round(min(t_ys), 4), round(max(t_ys), 4)],
            "z": [round(min(t_zs), 4), round(max(t_zs), 4)],
        },
        "material_slot_index": tripo_mat_idx,
        "tripo_vert_start": tripo_vert_start,
    }
    print("  Step 3 (Tripo H3.5 lower hull graft) stats:", json.dumps(stats))
    return stats, tripo_vert_start


def build_calibrated_tripo_material():
    mat = bpy.data.materials.new(name="MAT_StarTemple_LowerHull_Tripo")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (450, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (120, 0)
    bsdf.inputs["Emission Strength"].default_value = 1.65
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    def add_tex(name, fname, cs, loc):
        img = bpy.data.images.load(str(OUT_TEX_DIR / fname), check_existing=False)
        img.name = name
        img.colorspace_settings.name = cs
        img.pack()
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        node.location = loc
        return node

    t_bc = add_tex("LowerHull_Tripo_BaseColor", "LowerHull_Tripo_BaseColor.png", "sRGB", (-360, 320))
    t_met = add_tex("LowerHull_Tripo_Metallic", "LowerHull_Tripo_Metallic.png", "Non-Color", (-360, 60))
    t_rgh = add_tex("LowerHull_Tripo_Roughness", "LowerHull_Tripo_Roughness.png", "Non-Color", (-360, -180))
    t_nrm = add_tex("LowerHull_Tripo_Normal", "LowerHull_Tripo_Normal.png", "Non-Color", (-520, -440))
    t_emi = add_tex("LowerHull_Tripo_Emission", "LowerHull_Tripo_Emission.png", "sRGB", (-360, -700))

    nrm_node = nt.nodes.new("ShaderNodeNormalMap")
    nrm_node.location = (-160, -440)
    nrm_node.inputs["Strength"].default_value = 0.85

    nt.links.new(t_bc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(t_met.outputs["Color"], bsdf.inputs["Metallic"])
    nt.links.new(t_rgh.outputs["Color"], bsdf.inputs["Roughness"])
    nt.links.new(t_nrm.outputs["Color"], nrm_node.inputs["Color"])
    nt.links.new(nrm_node.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(t_emi.outputs["Color"], bsdf.inputs["Emission Color"])
    return mat


def apply_weighted_normals_upper(obj, angle_deg: float, bc_arr: np.ndarray, mode: str) -> dict:
    """Apply crisp hard-surface mark_sharp + WEIGHTED_NORMAL to preserved upper palace & garden."""
    green_verts = get_green_verts(obj, bc_arr) if mode == "garden" else set()
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    thresh_rad = math.radians(angle_deg)
    sharp_marked = 0
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) != 2:
            continue
        v0, v1 = e.verts[0], e.verts[1]
        if mode == "garden" and (v0.index in green_verts or v1.index in green_verts):
            e.smooth = True
            continue
        if mode == "palace":
            mid = 0.5 * (v0.co + v1.co)
            if abs(mid.x) < 0.015 and 0.004 < mid.y < 0.034 and 0.386 < mid.z < 0.415:
                e.smooth = True
                continue
        if mode == "garden":
            mid = 0.5 * (v0.co + v1.co)
            if mid.y > 0.28 and 0.036 < abs(mid.x) < 0.105 and mid.z > 0.258:
                e.smooth = True
                continue
        if (not e.smooth) or (e.calc_face_angle(0.0) >= thresh_rad):
            e.smooth = False
            sharp_marked += 1
        else:
            e.smooth = True

    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="HardSurfaceWeightedNormals", type="WEIGHTED_NORMAL")
    mod.mode = "FACE_AREA"
    mod.weight = 50 if mode != "garden" else 42
    mod.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    obj.data.update()
    return {"angle_deg": angle_deg, "sharp_edges": sharp_marked}


def rebind_upper_textures(objs_by_name: dict):
    """Rebind & pack untouched P4/P1 upper-deck textures on slot 0 (MAT_StarTemple) strictly."""
    specs = [
        ("StarTemple_BaseColor", "StarTemple_BaseColor.png", "sRGB"),
        ("StarTemple_Metallic", "StarTemple_Metallic.png", "Non-Color"),
        ("StarTemple_Roughness", "StarTemple_Roughness.png", "Non-Color"),
        ("StarTemple_Normal", "StarTemple_Normal.png", "Non-Color"),
        ("StarTemple_Emission", "StarTemple_Emission.png", "sRGB"),
    ]
    new_imgs = {}
    for im_name, fname, cs in specs:
        img = bpy.data.images.load(str(OUT_TEX_DIR / fname), check_existing=False)
        img.name = f"{im_name}_CleanP9B"
        img.colorspace_settings.name = cs
        img.pack()
        new_imgs[im_name] = img

    for obj in objs_by_name.values():
        for mat in obj.data.materials:
            if not mat or not mat.node_tree or mat.name == "MAT_StarTemple_LowerHull_Tripo":
                continue
            for node in mat.node_tree.nodes:
                if node.type == "TEX_IMAGE" and node.image is not None:
                    for key in new_imgs:
                        if node.image.name.startswith(key):
                            node.image = new_imgs[key]
                            break

    for im in list(bpy.data.images):
        if im.users == 0:
            bpy.data.images.remove(im)


# =============================================================================
# STEP 5: EXACT SAME-CAMERA & EEVEE LIGHTING RENDERS AS PASS 8
# =============================================================================
def render_p9b_views(blend_path: Path):
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("AuditSkyP9B")
    bg = world.node_tree.nodes["Background"]
    scene.world = world

    def clear_lights():
        for o in list(bpy.data.objects):
            if o.type == "LIGHT":
                bpy.data.objects.remove(o, do_unlink=True)

    def add_sun(name, energy, color, rot_deg, angle_deg=3.0):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(angle_deg)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lo)
        return lo

    cam_d = bpy.data.cameras.new("AuditCam")
    cam = bpy.data.objects.new("AuditCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def aim_and_render(fname, loc, look_at, lens=45.5, ortho=False, ortho_scale=1.08, roll_deg=0.0):
        cam.location = Vector(loc)
        direction = Vector(look_at) - cam.location
        q = direction.to_track_quat("-Z", "Y")
        if abs(roll_deg) > 1e-4:
            q = q @ Quaternion((0.0, 0.0, 1.0), math.radians(roll_deg))
        cam.rotation_euler = q.to_euler()
        if ortho:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = ortho_scale
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lens
        scene.render.filepath = str(OUT_RENDER_DIR / fname)
        bpy.ops.render.render(write_still=True)

    # 1) TEXTURED PBR VIEWS (EXACT P8 CAMERAS & DAYLIGHT LIGHTING!)
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("KeySun", 3.6, (1.00, 0.95, 0.86), (46, 10, -40), angle_deg=2.5)
    add_sun("FillSun", 1.15, (0.76, 0.87, 1.00), (62, 0, 142), angle_deg=8.0)
    add_sun("RimSun", 0.90, (1.00, 0.92, 0.78), (36, 0, 215), angle_deg=5.0)
    add_sun("UnderBounce", 1.25, (0.70, 0.90, 1.00), (-128, 0, 25), angle_deg=10.0)

    # Panel 6: Hero 3/4 Top View
    aim_and_render("p9b_tex_hero34.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)

    # Panel 3: Underside 3/4 Textured
    add_sun("UnderKey", 2.4, (0.95, 0.97, 1.00), (-132, 18, -32), angle_deg=3.0)
    aim_and_render("p9b_tex_underside.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # Diagnostic Close-Up of Deck-Seam + Thrusters + Golden Wing Crest Junction!
    aim_and_render("p9b_tex_seam_cu.png", (0.58, -0.58, 0.02), (0.06, -0.14, 0.15), lens=50.0)

    # Panel 4: Side Ortho Textured
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("SideKey", 3.4, (1.00, 0.97, 0.92), (54, 18, -55), angle_deg=1.5)
    add_sun("SideUnder", 2.8, (0.88, 0.93, 1.00), (-126, 12, -35), angle_deg=2.5)
    add_sun("SideRim", 1.1, (1.00, 0.94, 0.84), (35, 0, 155), angle_deg=4.0)
    aim_and_render("p9b_tex_side_ortho.png", (2.0, 0.0, 0.18), (0.0, 0.0, 0.18), ortho=True, ortho_scale=1.10)

    # Panel 5: Bottom-Up Full Symmetrical View (Prow Left -> Stern Right!)
    clear_lights()
    scene.view_settings.exposure = 0.10
    bg.inputs[0].default_value = (0.14, 0.17, 0.22, 1.0)
    bg.inputs[1].default_value = 0.65
    add_sun("BotRakingKey", 3.9, (1.00, 0.97, 0.93), (-148, 22, -36), angle_deg=1.5)
    add_sun("BotCoolFill", 2.2, (0.78, 0.89, 1.00), (-132, -18, 142), angle_deg=4.5)
    add_sun("BotRim", 1.4, (0.88, 0.95, 1.00), (-118, 0, 52), angle_deg=4.0)
    aim_and_render("p9b_tex_bottom_up.png", (0.0, -0.01, -1.25), (0.0, -0.01, 0.10), ortho=True, ortho_scale=1.12, roll_deg=90.0)

    # 2) RUTHLESS BARE CLAY UNDERSIDE VIEW (EXACT P6/P7/P8 STUDIO CLAY LIGHTING!)
    clear_lights()
    scene.view_settings.exposure = 0.0
    bg.inputs[0].default_value = (0.18, 0.20, 0.24, 1.0)
    bg.inputs[1].default_value = 0.42

    clay_mat = bpy.data.materials.new("RuthlessStudioClayP9B")
    bsdf = clay_mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.64, 0.65, 0.68, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.55
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Specular IOR Level"].default_value = 0.50

    for o in bpy.data.objects:
        if o.type == "MESH":
            o.data.materials.clear()
            o.data.materials.append(clay_mat)

    add_sun("UnderRakingKey", 3.8, (1.00, 0.97, 0.93), (-132, 16, -42), angle_deg=1.5)
    add_sun("UnderCoolFill", 1.25, (0.74, 0.86, 1.00), (-118, 0, 125), angle_deg=8.0)
    add_sun("TopRim", 1.60, (1.00, 0.95, 0.88), (48, 0, -40), angle_deg=3.0)

    # Panel 2: Bare Clay Underside 3/4
    aim_and_render("p9b_clay_underside_lit.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)


# =============================================================================
# MAIN PIPELINE
# =============================================================================
def main():
    print(f"Opening Pass 3 baseline blend (read-only): {P3_BLEND}")
    bpy.ops.wm.open_mainfile(filepath=str(P3_BLEND))

    audit_before = {name: audit_watertight(bpy.data.objects[name]) for name in ["GEO-hull", "GEO-palace", "GEO-garden", "GEO-engine"]}

    bc_p4 = load_image_raw_np(P4_TEX_DIR / "StarTemple_BaseColor.png")
    emi_p4 = load_image_raw_np(P4_TEX_DIR / "StarTemple_Emission.png")
    h, w, _ = bc_p4.shape
    hull_valid_p3, hull_pos_p3 = rasterize_mesh_3d_to_uv(bpy.data.objects["GEO-hull"], h, w)
    p1_upper_check_mask = hull_valid_p3 & (hull_pos_p3[..., 2] > 0.20)

    print("\n[Step 1] Cleanly separating preserved upper deck + golden wing crests vs old P3 lower hull...")
    strip_stats = strip_dirty_lower_hull(bpy.data.objects["GEO-hull"], bc_p4, emi_p4)

    # Remove redundant old P3 GEO-engine rings (propulsion is sculpted integrally in the Tripo H3.5 lower hull!)
    old_engine = bpy.data.objects.get("GEO-engine")
    if old_engine is not None:
        bpy.data.objects.remove(old_engine, do_unlink=True)
    print("  Removed redundant old P3 GEO-engine object cleanly.")

    # Apply crisp Weighted Normals to preserved upper deck (before joining Tripo lower hull!)
    # Wait: keep upper deck's exact sharp edges on GEO-hull, GEO-palace, GEO-garden!
    apply_weighted_normals_upper(bpy.data.objects["GEO-palace"], 34.0, bc_p4, mode="palace")
    apply_weighted_normals_upper(bpy.data.objects["GEO-garden"], 38.0, bc_p4, mode="garden")
    # Apply Weighted Normals cleanly to preserved upper GEO-hull alone first
    bm_uh = bmesh.new()
    bm_uh.from_mesh(bpy.data.objects["GEO-hull"].data)
    for f in bm_uh.faces:
        f.smooth = True
    for e in bm_uh.edges:
        if len(e.link_faces) == 2:
            e.smooth = (e.smooth and e.calc_face_angle(0.0) < math.radians(33.0))
    bm_uh.to_mesh(bpy.data.objects["GEO-hull"].data)
    bm_uh.free()
    bpy.ops.object.select_all(action="DESELECT")
    bpy.data.objects["GEO-hull"].select_set(True)
    bpy.context.view_layer.objects.active = bpy.data.objects["GEO-hull"]
    m_uh = bpy.data.objects["GEO-hull"].modifiers.new("UpperHullWN", type="WEIGHTED_NORMAL")
    m_uh.mode = "FACE_AREA"
    m_uh.weight = 50
    m_uh.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier=m_uh.name)
    bpy.data.objects["GEO-hull"].select_set(False)

    print(f"\n[Step 2] Importing Tripo H3.5 10K-quad lower hull GLB: {TRIPO_GLB}")
    existing_objs = set(bpy.data.objects)
    existing_imgs = set(bpy.data.images)
    bpy.ops.import_scene.gltf(filepath=str(TRIPO_GLB))
    new_objs = [o for o in bpy.data.objects if o not in existing_objs]
    new_imgs = [im for im in bpy.data.images if im not in existing_imgs]
    tripo_meshes = [o for o in new_objs if o.type == "MESH"]
    assert len(tripo_meshes) == 1, f"Expected 1 Tripo mesh, got {len(tripo_meshes)}"
    tripo_obj = tripo_meshes[0]

    # Identify raw Tripo BaseColor / ORM / Normal images
    tripo_raw_imgs = {}
    for im in new_imgs:
        if "BaseColor" in im.name:
            tripo_raw_imgs["BaseColor"] = im
        elif "Normal" in im.name:
            tripo_raw_imgs["Normal"] = im
        else:
            tripo_raw_imgs["ORM"] = im
    assert set(tripo_raw_imgs.keys()) == {"BaseColor", "ORM", "Normal"}, f"Missing Tripo textures: {list(tripo_raw_imgs.keys())}"

    print("\n[Step 2B] Running Recipe 12 4K gutter dilation + B<0.58 normal repair + 2K De-Washout PBR calibration...")
    tex_stats = prepare_upper_and_tripo_textures(
        bpy.data.objects["GEO-palace"], p1_upper_check_mask, tripo_raw_imgs
    )

    # Record helper non-mesh object names BEFORE join() removes tripo_obj!
    helper_obj_names = [o.name for o in new_objs if o.type != "MESH"]
    print("\n[Step 3] Leveling, mirroring hero -X flank, diamond-fitting & grafting Tripo lower hull into GEO-hull...")
    tripo_stats, _ = build_and_graft_tripo_lower_hull(
        bpy.data.objects["GEO-hull"], bpy.data.objects["GEO-palace"], tripo_obj
    )
    for nm in helper_obj_names:
        ho = bpy.data.objects.get(nm)
        if ho is not None:
            bpy.data.objects.remove(ho, do_unlink=True)

    print("\n[Step 4] Rebinding & packing untouched P4/P1 upper textures + calibrated 2K Tripo lower textures...")
    objs = {name: bpy.data.objects[name] for name in ACTIVE_GROUPS}
    rebind_upper_textures(objs)

    # Clean orphan data blocks
    for m in list(bpy.data.materials):
        if m.users == 0:
            bpy.data.materials.remove(m)
    for im in list(bpy.data.images):
        if im.users == 0:
            bpy.data.images.remove(im)

    print("\n[Audit AFTER Pass 9B] Verifying strict production quality gates...")
    audit_after = {name: audit_watertight(objs[name]) for name in ACTIVE_GROUPS}
    for name in ACTIVE_GROUPS:
        a = audit_after[name]
        print(
            f"  AFTER  {name:10s}: tris={a['tris']:5d} verts={a['verts']:5d} "
            f"boundary={a['boundary_edges']:4d} non_man_gt2={a['non_manifold_gt2_or_0']:3d} "
            f"loose={a['loose_verts']}  z=[{a['bbox']['z'][0]:.4f},{a['bbox']['z'][1]:.4f}]"
        )
        assert a["loose_verts"] == 0, f"Loose verts on {name}!"

    total_tris = sum(a["tris"] for a in audit_after.values())
    total_verts = sum(a["verts"] for a in audit_after.values())
    global_z_min = min(a["bbox"]["z"][0] for a in audit_after.values())
    assert abs(global_z_min - 0.0) < 1e-6, f"Z_min != 0.0000: {global_z_min}"
    assert tex_stats["upper_hull_max_diff"] == 0.0, "Upper hull texture regression!"
    assert 20000 <= total_tris <= 40000, f"Total tris {total_tris} outside 20k-40k sweet spot!"

    blend_out = OUT_DIR / "star-temple-retopo10k-clean-p9b-tripo.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))
    print(f"  Saved Pass 9B blend: {blend_out}")

    glb_out = OUT_DIR / "star-temple-retopo10k-clean-p9b-tripo-lod0.glb"
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs.values():
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb_out),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"  Exported LOD0 GLB: {glb_out} ({glb_out.stat().st_size / (1024*1024):.2f} MB)")

    audit = {
        "pass": "clean-p9b-tripo",
        "input_blend": str(P3_BLEND),
        "p4_texture_source": str(P4_TEX_DIR),
        "tripo_lower_hull_glb": str(TRIPO_GLB),
        "blend_path": str(blend_out),
        "lod0_glb_path": str(glb_out),
        "lod0_glb_bytes": glb_out.stat().st_size,
        "total_tris": total_tris,
        "total_verts": total_verts,
        "global_bbox_z_min": round(global_z_min, 5),
        "geo_engine_status": "removed (redundant P3 engine rings replaced by integral sculpted thrusters & fluted keel nozzle inside Tripo H3.5 lower hull)",
        "gates": {
            "total_tris_20k_to_40k": 20000 <= total_tris <= 40000,
            "total_tris_25k_to_36k": 25000 <= total_tris <= 36000,
            "loose_verts_zero": True,
            "bbox_z_min_zero": abs(global_z_min - 0.0) < 1e-6,
            "upper_hull_max_diff_zero": tex_stats["upper_hull_max_diff"] == 0.0,
            "tripo_overhang_violations_zero": tripo_stats["overhang_violations"] == 0,
            "upper_deck_poke_through_zero": tripo_stats["upper_deck_poke_through_verts"] == 0,
            "tripo_stone_metallic_le_004": tex_stats["tripo_lower_pbr"]["calibrated_means"]["stone_metallic_max"] <= 0.04,
            "post_dilation_gutter_black_zero": tex_stats["tripo_lower_pbr"]["post_dilation_black_pct"] == 0.0,
        },
        "watertight_before_p9b": audit_before,
        "watertight_after_p9b": audit_after,
        "textures": tex_stats,
        "stage_a_strip_dirty_lower_hull": strip_stats,
        "stage_b_tripo_lower_hull": tripo_stats,
    }
    (OUT_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    print("\n[Step 5] Rendering exact Pass 8 matched-camera & bare-clay verification views...")
    render_p9b_views(blend_out)

    print("\n[Step 6] Compositing 6-panel Pass 9B showcase board via system Python + Pillow...")
    subprocess.run(["python", str(Path(__file__).resolve()), "--compose-board"], check=True)

    print("\nCLEAN_P9B_TRIPO_DONE")
    print(json.dumps({
        "total_tris": total_tris,
        "total_verts": total_verts,
        "global_bbox_z_min": round(global_z_min, 5),
        "group_tris": {k: v["tris"] for k, v in audit_after.items()},
        "group_boundary_edges": {k: v["boundary_edges"] for k, v in audit_after.items()},
        "upper_hull_max_diff": tex_stats["upper_hull_max_diff"],
        "glb_mb": round(glb_out.stat().st_size / (1024 * 1024), 2),
        "board_path": str(BOARD_OUT),
    }, indent=2))


if __name__ == "__main__":
    main()
