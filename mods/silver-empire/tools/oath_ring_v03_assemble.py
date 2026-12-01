"""Oath Ring v03 (誓约石环分部件精装版) — Modular Tripo H3.5 Parts + Concentric Ring Assembly + 11-Banner Colonnade.

Usage (runs all 3 stages cleanly via system Python + Blender 5.3):
    python -X utf8 mods/silver-empire/tools/oath_ring_v03_assemble.py

Stages:
  1) calibrate : Extracts 4K PBR maps from all 4 Tripo H3.5 + Retopo GLBs (column, archway, chair, ivy),
                 performs 4K gutter dilation BEFORE 2K LANCZOS resize, repairs bad normal texels (B < 0.58),
                 unifies sunlit warm-ivory limestone / antique-gold / jade-glow / emerald-ivy PBR across
                 all 4 Tripo parts, measures final limestone median RGB, and paints matched 2048x2048
                 procedural architectural PBR maps for the precision concentric rings.
  2) blender   : Invokes Blender 5.3 (BLENDER_EEVEE) to assemble the 100% watertight concentric rings
                 (TSOD_OathRingMovie + TSOD_OathRingTile base/table/ring-beam), 12x Tripo Columns+Finials,
                 1x Tripo Archway+Lanterns at -Y, 11x Tripo Chairs facing strictly radially inward at R=4.22
                 with verified >=0.35m walkway clearance before columns, 11x uniform sculpted double-sided
                 cloth banners across ALL 11 non-entrance bays, and 8x cleaned Tripo Ivy clusters.
                 Asserts all geometric invariants, writes audit.json, saves .blend + LOD0 .glb, and renders
                 the 6 showcase panels + cleaned modular kit strip previews.
  3) board     : Stitches the 6-panel showcase board ->
                 $HOME/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v08_oath_ring_v03_modular_board.jpg
"""

import argparse
import json
import math
import struct
import subprocess
import sys
from io import BytesIO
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


ROOT = Path(__file__).resolve().parents[1] / 'models/oath-ring/redesign-v02/modular-v03'
PARTS_DIR = ROOT / "parts"
TEX_DIR = ROOT / "textures"
RENDER_DIR = ROOT / "renders"
BOARD_PATH = paths.home() / ".gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v08_oath_ring_v03_modular_board.jpg"
BLENDER_EXE = paths.blender()

# Canonical Oath Ring v03 concentric architectural dimensions (Civ VI hex apothem cap <= 6.48)
R_OUTER = 6.25
R_COL = 5.25
R_TABLE_IN = 3.22
R_TABLE_OUT = 3.78
R_CHAIR = 4.22  # Verified gap >= 0.16 to table (3.78) and clearance >= 0.35 to columns (R_col=5.25)!
Z_FLOOR = 0.44
Z_BEAM_BOT = 2.68
Z_BEAM_TOP = 3.12


# =============================================================================
# STAGE 1: 2K PBR DE-WASHOUT & UNIFIED LIMESTONE CALIBRATION (System Python)
# =============================================================================

def parse_glb(glb_path: Path):
    raw = glb_path.read_bytes()
    magic, _version, _length = struct.unpack_from("<4sII", raw, 0)
    assert magic == b"glTF", f"Not a valid GLB: {glb_path}"
    json_len, _ = struct.unpack_from("<II", raw, 12)
    gltf = json.loads(raw[20 : 20 + json_len].decode("utf-8"))
    bin_off = 20 + json_len
    bin_len, _ = struct.unpack_from("<II", raw, bin_off)
    bin_data = raw[bin_off + 8 : bin_off + 8 + bin_len]
    return gltf, bin_data


def dilate_rgb(arr, valid, iters: int = 10):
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
            src_m = np.roll(np.roll(mask, dy, axis=0), dx, axis=1)
            src_v = np.roll(np.roll(out, dy, axis=0), dx, axis=1)
            if dy == 1:
                src_m[0, :] = False
            elif dy == -1:
                src_m[-1, :] = False
            if dx == 1:
                src_m[:, 0] = False
            elif dx == -1:
                src_m[:, -1] = False
            m_f = src_m.astype(np.float32) * w
            acc += src_v * m_f[..., None]
            cnt += m_f
        fill = need & (cnt > 0)
        out[fill] = acc[fill] / cnt[fill, None]
        mask[fill] = True
    return out


def rgb_to_hsv(rgb):
    import numpy as np
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    cmax = np.maximum(np.maximum(r, g), b)
    cmin = np.minimum(np.minimum(r, g), b)
    delta = cmax - cmin
    h = np.zeros_like(cmax)
    m = delta > 1e-6
    rm = m & (cmax == r)
    gm = m & (cmax == g)
    bm = m & (cmax == b)
    h[rm] = (((g[rm] - b[rm]) / delta[rm]) % 6.0) / 6.0
    h[gm] = (((b[gm] - r[gm]) / delta[gm]) + 2.0) / 6.0
    h[bm] = (((r[bm] - g[bm]) / delta[bm]) + 4.0) / 6.0
    s = np.where(cmax > 1e-6, delta / np.maximum(cmax, 1e-6), 0.0)
    return h, s, cmax


def blur_f32(m, radius: float):
    import numpy as np
    from PIL import Image, ImageFilter
    im = Image.fromarray(np.clip(m * 255.0, 0.0, 255.0).astype(np.uint8), mode="L")
    if radius > 0:
        im = im.filter(ImageFilter.GaussianBlur(radius=radius))
    return np.asarray(im, dtype=np.float32) / 255.0


def sobel_normal(luma, strength: float = 0.85):
    import numpy as np
    p = np.pad(luma, 1, mode="edge")
    gx = ((p[:-2, 2:] + 2 * p[1:-1, 2:] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[1:-1, :-2] + p[2:, :-2])) * 0.25
    gy = ((p[2:, :-2] + 2 * p[2:, 1:-1] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[:-2, 1:-1] + p[:-2, 2:])) * 0.25
    nx = -gx * strength
    ny = gy * strength
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([nx * inv, ny * inv, nz * inv], axis=-1)


def calibrate_tripo_part(part_key: str, target_stone_rgb):
    """Extract, 4K-dilate, resize to 2K, repair normals, and unify sunlit PBR for one Tripo H3.5 GLB."""
    import numpy as np
    from PIL import Image

    glb_path = PARTS_DIR / f"part_{part_key}.glb"
    gltf, bin_data = parse_glb(glb_path)
    mat = gltf["materials"][0]
    pbr = mat["pbrMetallicRoughness"]

    def load_tex_by_info(info, default_rgb):
        if not info:
            return None
        img_idx = gltf["textures"][info["index"]]["source"]
        bv = gltf["bufferViews"][gltf["images"][img_idx]["bufferView"]]
        s = bv.get("byteOffset", 0)
        return Image.open(BytesIO(bin_data[s : s + bv["byteLength"]])).convert("RGB")

    bc_im = load_tex_by_info(pbr.get("baseColorTexture"), None)
    nrm_im = load_tex_by_info(mat.get("normalTexture"), None)
    mr_im = load_tex_by_info(pbr.get("metallicRoughnessTexture"), None)

    bc4k = np.asarray(bc_im, dtype=np.float32) / 255.0
    nrm_raw = np.asarray(nrm_im, dtype=np.float32) / 255.0 if nrm_im else np.full((2048, 2048, 3), [0.5, 0.5, 1.0], dtype=np.float32)
    mr_raw = np.asarray(mr_im, dtype=np.float32) / 255.0 if mr_im else None

    # 1) Dilate black (0,0,0) UV gutter pixels AT FULL NATIVE RESOLUTION BEFORE 2K resize!
    valid_bc = bc4k.max(axis=-1) > 0.035
    bc_dil = dilate_rgb(bc4k, valid_bc, iters=5)

    valid_nrm = nrm_raw.max(axis=-1) > 0.035
    bad_nrm = valid_nrm & ((nrm_raw[..., 2] < 0.58) | (nrm_raw[..., 0] > 0.96) | (nrm_raw[..., 1] > 0.96))
    nrm_clean = nrm_raw.copy()
    nrm_clean[bad_nrm] = np.array([0.5, 0.5, 1.0], dtype=np.float32)
    nrm_dil = dilate_rgb(nrm_clean, valid_nrm, iters=5)

    S = 2048
    bc = np.asarray(
        Image.fromarray(np.clip(bc_dil * 255.0, 0, 255).astype(np.uint8), "RGB").resize((S, S), Image.Resampling.LANCZOS),
        dtype=np.float32,
    ) / 255.0
    bc = dilate_rgb(bc, bc.max(axis=-1) > 0.035, iters=4)
    nrm_base = np.asarray(
        Image.fromarray(np.clip(nrm_dil * 255.0, 0, 255).astype(np.uint8), "RGB").resize((S, S), Image.Resampling.LANCZOS),
        dtype=np.float32,
    ) / 255.0
    nrm_base = dilate_rgb(nrm_base, nrm_base.max(axis=-1) > 0.035, iters=4)
    if mr_raw is not None:
        mr2k = np.asarray(
            Image.fromarray(np.clip(mr_raw * 255.0, 0, 255).astype(np.uint8), "RGB").resize((S, S), Image.Resampling.LANCZOS),
            dtype=np.float32,
        ) / 255.0
    else:
        mr2k = None

    h, s, v = rgb_to_hsv(bc)
    luma = 0.299 * bc[..., 0] + 0.587 * bc[..., 1] + 0.114 * bc[..., 2]
    luma_blur = blur_f32(luma, 4.5)
    local_hi = luma - luma_blur

    out = bc.copy()
    metallic = np.full((S, S), 0.02, dtype=np.float32)
    roughness = np.full((S, S), 0.58, dtype=np.float32) + np.clip(-local_hi * 0.35, -0.04, 0.04)
    emission = np.zeros((S, S, 3), dtype=np.float32)
    measured_stone = None

    if part_key == "ivy":
        # Pure lush sunlit emerald-olive ivy foliage (Metallic = 0.00 strictly, ZERO shiny black creases!)
        # Lift crushed dark crevices to rich forest green while preserving sunlit lime-olive leaf highlights!
        is_leaf = (bc[..., 1] >= bc[..., 0] * 0.92) & (bc[..., 1] >= bc[..., 2] * 1.12)
        crushed = luma < 0.22
        l_b = np.clip(luma, 0.0, 1.0)
        bt = np.clip((l_b - 0.08) / 0.56, 0.0, 1.0)
        rich_green = np.stack([
            np.clip(0.14 + 0.34 * (bt ** 1.10), 0.09, 0.62),
            np.clip(0.28 + 0.38 * (bt ** 0.96), 0.20, 0.74),
            np.clip(0.06 + 0.14 * (bt ** 1.25), 0.04, 0.26),
        ], axis=-1)
        # Blend strongly on dark/crushed leaves, gently on already-sunlit leaves
        blend_w = np.where(crushed, 0.85, np.where(is_leaf, 0.42, 0.68))[..., None]
        out = out * (1.0 - blend_w) + rich_green * blend_w
        metallic[:] = 0.00  # Strictly zero metallic on botanicals!
        roughness = np.clip(0.80 + np.clip(-local_hi * 0.25, -0.04, 0.05), 0.72, 0.88)
    else:
        # Stone architectural hero parts: column, archway, chair
        # Detect pale glowing emerald-jade crystal panels on archway lanterns
        if part_key == "archway":
            jade_mask = (
                (h >= 0.18) & (h <= 0.48)
                & (s >= 0.14) & (v >= 0.48)
                & (bc[..., 1] >= bc[..., 0] * 0.97)
                & (bc[..., 1] > bc[..., 2] * 1.05)
            ).astype(np.float32)
            jade_s = blur_f32(jade_mask, 0.8)
        else:
            jade_s = np.zeros((S, S), dtype=np.float32)

        # Detect ONLY true antique-gold accents (keep 100% of warm sunlit ivory steps, flutes & stone strictly matte!)
        tripo_met = mr2k[..., 2] if mr2k is not None else np.zeros((S, S), dtype=np.float32)
        if part_key == "column":
            # Column lotus finial + thin gold neck ring have tripo_met > 0.55 or very high gold saturation >= 0.50
            gold_mask = ((tripo_met > 0.55) | ((h >= 0.065) & (h <= 0.140) & (s >= 0.50) & (v >= 0.24))).astype(np.float32)
        elif part_key == "archway":
            # Archway steps are warm ivory (sat ~0.28..0.41); only true antique gold arch trim has sat >= 0.48!
            gold_mask = ((h >= 0.068) & (h <= 0.138) & (s >= 0.48) & (v >= 0.30) & (jade_s < 0.3)).astype(np.float32)
        else:
            # Chair: only thin backrest gold inlay line has sat >= 0.43!
            gold_mask = ((h >= 0.068) & (h <= 0.138) & (s >= 0.43) & (v >= 0.28)).astype(np.float32)
        gold_s = blur_f32(gold_mask, 0.7)

        stone_mask = np.clip(1.0 - np.maximum(gold_s, jade_s), 0.0, 1.0)

        # Measure current stone median RGB and smoothly color-match to target sunlit warm ivory!
        st_valid = (stone_mask > 0.75) & (luma > 0.22)
        if st_valid.any():
            cur_med = np.median(bc[st_valid], axis=0)
        else:
            cur_med = np.array(target_stone_rgb, dtype=np.float32)
        tgt = np.asarray(target_stone_rgb, dtype=np.float32)
        # Smooth channel gain to match target warm sunlit ivory across all 3 stone parts!
        gain = np.clip(tgt / np.maximum(cur_med, 0.15), 0.88, 1.24)
        st_matched = np.clip(bc * gain[None, None, :], 0.04, 0.94)
        # Mild de-washout S-curve around midtone + warm crevice depth
        st_l = 0.299 * st_matched[..., 0] + 0.587 * st_matched[..., 1] + 0.114 * st_matched[..., 2]
        crev = np.clip((0.55 - st_l) / 0.38, 0.0, 1.0) * 0.10
        st_rgb = np.stack([
            np.clip((st_matched[..., 0] - 0.62) * 1.08 + 0.635, 0.05, 0.95) * (1.0 - crev * 0.85),
            np.clip((st_matched[..., 1] - 0.57) * 1.08 + 0.582, 0.04, 0.90) * (1.0 - crev * 0.98),
            np.clip((st_matched[..., 2] - 0.50) * 1.06 + 0.505, 0.03, 0.82) * (1.0 - crev * 1.12),
        ], axis=-1)
        out = out * (1.0 - stone_mask[..., None]) + st_rgb * stone_mask[..., None]

        # Enrich antique gold finials & carved gold moldings
        l_g = np.clip(luma * 1.18 + 0.06, 0.28, 0.94)
        gr, gg, gb = 0.93, 0.75, 0.35
        gl = 0.299 * gr + 0.587 * gg + 0.114 * gb
        gold_rgb = np.stack([
            np.clip(l_g * (gr / gl), 0.0, 0.96),
            np.clip(l_g * (gg / gl), 0.0, 0.83),
            np.clip(l_g * (gb / gl), 0.0, 0.46),
        ], axis=-1)
        out = out * (1.0 - gold_s[..., None] * 0.72) + gold_rgb * (gold_s[..., None] * 0.72)

        # Luminous pale emerald-jade crystal lantern panels on archway
        if part_key == "archway":
            jade_rgb = np.stack([
                np.clip(bc[..., 0] * 0.85 + 0.14, 0.55, 0.94),
                np.clip(bc[..., 1] * 1.06 + 0.14, 0.76, 0.99),
                np.clip(bc[..., 2] * 0.92 + 0.12, 0.58, 0.88),
            ], axis=-1)
            out = out * (1.0 - jade_s[..., None] * 0.65) + jade_rgb * (jade_s[..., None] * 0.65)
            emission = np.stack([
                jade_s * 0.68,
                jade_s * 0.96,
                jade_s * 0.66,
            ], axis=-1)
            emission[emission.max(axis=-1) < 0.06] = 0.0

        # Metallic: stone <= 0.02, antique gold ~ 0.74, jade glass = 0.02
        metallic = np.full((S, S), 0.018, dtype=np.float32)
        metallic = metallic * (1.0 - gold_s) + 0.74 * gold_s
        metallic = metallic * (1.0 - jade_s) + 0.02 * jade_s
        metallic = np.clip(metallic, 0.0, 0.78)

        # Roughness: stone ~ 0.58, gold ~ 0.29, jade glass ~ 0.20
        roughness = np.full((S, S), 0.58, dtype=np.float32) + np.clip(-local_hi * 0.35, -0.04, 0.04)
        roughness = roughness * (1.0 - gold_s) + (0.29 + np.clip(-local_hi * 0.2, -0.03, 0.03)) * gold_s
        roughness = roughness * (1.0 - jade_s) + 0.20 * jade_s
        roughness = np.clip(roughness, 0.16, 0.82)

        if st_valid.any():
            measured_stone = [round(float(x), 4) for x in np.median(out[st_valid], axis=0)]

    # Sanitized tangent-space Normal map + crisp stone relief detail
    n_vec = nrm_base * 2.0 - 1.0
    n_vec[..., 2] = np.maximum(n_vec[..., 2], 0.28)
    cal_luma = 0.299 * out[..., 0] + 0.587 * out[..., 1] + 0.114 * out[..., 2]
    h_vec = sobel_normal(cal_luma, strength=0.75 if part_key != "ivy" else 0.55)
    comb = np.stack([
        n_vec[..., 0] * 0.78 + h_vec[..., 0] * 0.30,
        n_vec[..., 1] * 0.78 + h_vec[..., 1] * 0.30,
        np.maximum(n_vec[..., 2] * 0.84 + h_vec[..., 2] * 0.16, 0.24),
    ], axis=-1)
    comb /= np.maximum(np.sqrt((comb * comb).sum(axis=-1, keepdims=True)), 1e-6)
    nrm_out = np.clip(comb * 0.5 + 0.5, 0.0, 1.0)

    prefix = f"Part_{part_key}"
    Image.fromarray(np.clip(out * 255.0, 0, 255).astype(np.uint8), "RGB").save(TEX_DIR / f"{prefix}_BaseColor.png", optimize=True)
    Image.fromarray(np.clip(nrm_out * 255.0, 0, 255).astype(np.uint8), "RGB").save(TEX_DIR / f"{prefix}_Normal.png", optimize=True)
    Image.fromarray(np.clip(metallic * 255.0, 0, 255).astype(np.uint8), "L").save(TEX_DIR / f"{prefix}_Metallic.png", optimize=True)
    Image.fromarray(np.clip(roughness * 255.0, 0, 255).astype(np.uint8), "L").save(TEX_DIR / f"{prefix}_Roughness.png", optimize=True)
    if part_key == "archway":
        Image.fromarray(np.clip(emission * 255.0, 0, 255).astype(np.uint8), "RGB").save(TEX_DIR / f"{prefix}_Emission.png", optimize=True)

    print(f"  Calibrated {prefix:13s}: bad_nrm_repaired={bad_nrm.mean()*100:.2f}% stone_med={measured_stone} met_max={metallic.max():.2f}")
    return measured_stone


def paint_matched_arch_atlas(stone_rgb_01):
    """Build 2048x2048 (4x2 tiles of 512x512, or 4x2 packed into 2048x1024) procedural PBR atlas matched to Tripo limestone!"""
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter

    # 4 cols x 2 rows = 8 tiles (each 512x512 -> 2048x1024 atlas)
    # Row 0 (top, v in 0.5..1.0): 0=ivory_stone, 1=marble_floor, 2=stone_trim, 3=antique_gold
    # Row 1 (bot, v in 0.0..0.5): 4=beam_frieze, 5=rune_jade, 6=water_pool, 7=meadow_grass
    S = 512
    AW, AH = S * 4, S * 2
    x, y = np.meshgrid(np.linspace(0, 1, S), np.linspace(0, 1, S))
    rng = np.random.default_rng(20260303)
    noise = np.asarray(Image.fromarray(rng.integers(0, 255, (16, 16), dtype=np.uint8)).resize((S, S), Image.Resampling.BICUBIC)) / 255.0 - 0.5
    med_n = np.asarray(Image.fromarray(rng.integers(0, 255, (48, 48), dtype=np.uint8)).resize((S, S), Image.Resampling.BICUBIC)) / 255.0 - 0.5
    fine = rng.normal(0, 1, (S, S))
    veins = np.exp(-np.abs(np.sin(2 * math.pi * (1.8 * x + 1.2 * y + 0.18 * np.sin(7 * y) + 0.14 * noise))) * 16.0)

    # Exact calibrated sunlit limestone RGB from Tripo parts (convert 0..1 -> 0..255)
    st = np.asarray(stone_rgb_01, dtype=np.float32) * 255.0
    st_light = np.clip(st * 1.05, 0, 248)
    st_trim = np.clip(st * 0.93, 0, 238)
    st_seam = np.clip(st * 0.78, 0, 210)
    st_hi = np.clip(st * 1.11, 0, 252)

    bc_atlas = Image.new("RGB", (AW, AH))
    nrm_atlas = Image.new("RGB", (AW, AH), (128, 128, 255))
    met_atlas = np.full((AH, AW), 0.018, dtype=np.float32)
    rgh_atlas = np.full((AH, AW), 0.58, dtype=np.float32)
    em_atlas = np.zeros((AH, AW, 3), dtype=np.float32)

    def make_tile(base_rgb, val_mod, h_map):
        col = np.broadcast_to(np.asarray(base_rgb, dtype=np.float32), (S, S, 3)).copy()
        col += np.broadcast_to(val_mod, (S, S))[..., None]
        return Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB"), h_map.astype(np.float32).copy()

    tile_names = [
        "ivory_stone", "marble_floor", "stone_trim", "antique_gold",
        "beam_frieze", "rune_jade", "water_pool", "meadow_grass",
    ]
    for idx, tname in enumerate(tile_names):
        col_i = idx % 4
        row_i = idx // 4
        ax, ay = col_i * S, row_i * S
        met_t = np.full((S, S), 0.018, dtype=np.float32)
        rgh_t = np.full((S, S), 0.58, dtype=np.float32) + np.clip(0.03 * noise, -0.03, 0.03)
        em_t = np.zeros((S, S, 3), dtype=np.float32)

        if tname == "ivory_stone":
            im, ht = make_tile(st, 11 * noise + 5 * med_n + 1.2 * fine - 9 * veins, 0.45 * noise + 0.20 * med_n - 0.18 * veins)
            d = ImageDraw.Draw(im)
            for py in (128, 256, 384):
                d.line((0, py, S, py), fill=tuple(int(v) for v in st_seam), width=2)
                ht[max(0, py - 1) : min(S, py + 2), :] -= 0.14

        elif tname == "marble_floor":
            im, ht = make_tile(st_light, 9 * noise + 4 * med_n + 1.0 * fine - 7 * veins, 0.35 * noise + 0.16 * med_n - 0.14 * veins)
            d = ImageDraw.Draw(im)
            for r in range(4):
                py = r * 128
                d.line((0, py, S, py), fill=tuple(int(v) for v in st_seam), width=3)
                ht[max(0, py - 1) : min(S, py + 2), :] -= 0.20
                off = 64 if r % 2 else 0
                for c in range(4):
                    px = (c * 128 + off) % S
                    d.line((px, py, px, py + 128), fill=tuple(int(v) for v in st_seam), width=3)
                    ht[py : py + 128, max(0, px - 1) : min(S, px + 2)] -= 0.18
            rgh_t = np.clip(0.54 + 0.04 * noise, 0.48, 0.64)

        elif tname == "stone_trim":
            im, ht = make_tile(st_trim, 12 * noise + 6 * med_n + 1.2 * fine - 10 * veins, 0.55 * noise + 0.25 * med_n - 0.20 * veins)
            d = ImageDraw.Draw(im)
            d.rectangle((0, 0, S, 16), fill=tuple(int(v) for v in st_hi))
            d.rectangle((0, S - 16, S, S), fill=tuple(int(v) for v in st_seam))
            ht[:16, :] += 0.15
            ht[S - 16 :, :] -= 0.15

        elif tname == "antique_gold":
            sheen = 18 * np.cos(2 * math.pi * (y + 0.15 * x)) + 10 * noise + 4 * med_n
            im, ht = make_tile((216, 170, 74), sheen, 0.22 * noise + 0.12 * med_n)
            d = ImageDraw.Draw(im)
            for px in range(32, S, 64):
                d.line((px, 0, px, S), fill=(182, 136, 48), width=2)
                ht[:, max(0, px - 1) : min(S, px + 2)] -= 0.08
            met_t[:] = 0.76
            rgh_t = np.clip(0.28 + 0.03 * noise, 0.22, 0.36)

        elif tname == "beam_frieze":
            im, ht = make_tile(st, 9 * noise + 4 * med_n - 7 * veins, 0.35 * noise - 0.14 * veins)
            d = ImageDraw.Draw(im)
            # Recessed carved elven frieze band
            d.rectangle((0, 68, S, S - 68), fill=tuple(int(v) for v in st_trim))
            ht[68 : S - 68, :] -= 0.18
            # Antique gold horizontal trim fillets top & bottom
            gold_f = (214, 172, 82)
            for y0, y1 in ((48, 72), (S - 72, S - 48)):
                d.rectangle((0, y0, S, y1), fill=gold_f)
                ht[y0:y1, :] += 0.24
                met_t[y0:y1, :] = 0.72
                rgh_t[y0:y1, :] = 0.30
            # Carved elven scrolling-vine relief along frieze
            mask = Image.new("L", (S, S), 0)
            md = ImageDraw.Draw(mask)
            pts = [(px, int(256 + 76 * math.sin(2 * math.pi * px / 128.0))) for px in range(0, S + 4, 4)]
            md.line(pts, fill=235, width=14)
            for cx in range(32, S, 64):
                sgn = 1 if (cx // 64) % 2 == 0 else -1
                cy = 256 + sgn * 56
                md.ellipse((cx - 32, cy - 32, cx + 32, cy + 32), outline=215, width=9)
                md.ellipse((cx - 10, cy - 10, cx + 10, cy + 10), fill=255)
                md.polygon([(cx, 256 - sgn * 12), (cx - 24, 256 - sgn * 60), (cx, 256 - sgn * 86), (cx + 24, 256 - sgn * 60)], fill=220)
            shadow_m = mask.filter(ImageFilter.GaussianBlur(4))
            im.paste(tuple(int(v) for v in st_seam), (0, 6), mask=shadow_m)
            im.paste(tuple(int(v) for v in st_hi), mask=mask)
            for cx in range(32, S, 64):
                sgn = 1 if (cx // 64) % 2 == 0 else -1
                cy = 256 + sgn * 56
                d.ellipse((cx - 8, cy - 8, cx + 8, cy + 8), fill=(224, 184, 88))
                met_t[max(0, cy - 8) : min(S, cy + 8), max(0, cx - 8) : min(S, cx + 8)] = 0.72
            ht += np.asarray(mask.filter(ImageFilter.GaussianBlur(1.6))) / 240.0

        elif tname == "rune_jade":
            glow_y = np.exp(-((y - 0.5) / 0.30) ** 2)
            base_c = np.zeros((S, S, 3), dtype=np.float32)
            base_c[..., 0] = 74 + 86 * glow_y + 10 * noise
            base_c[..., 1] = 166 + 64 * glow_y + 12 * noise
            base_c[..., 2] = 132 + 62 * glow_y + 10 * noise
            im = Image.fromarray(np.clip(base_c, 0, 255).astype(np.uint8), "RGB")
            ht = 0.22 * noise + 0.12 * med_n
            rgh_t[:] = 0.34
            d = ImageDraw.Draw(im)
            # Inlaid gold trim edges along inner & outer circumference of rune track
            for y0, y1 in ((0, 44), (S - 44, S)):
                d.rectangle((0, y0, S, y1), fill=(214, 168, 70))
                ht[y0:y1, :] += 0.24
                met_t[y0:y1, :] = 0.74
                rgh_t[y0:y1, :] = 0.29
            d.rectangle((0, 44, S, 56), fill=(136, 114, 78))
            d.rectangle((0, S - 56, S, S - 44), fill=(136, 114, 78))
            # Glowing pale emerald-jade carved elven runes
            rmask = Image.new("L", (S, S), 0)
            rd = ImageDraw.Draw(rmask)
            for i, cx in enumerate(range(48, S, 64)):
                cy = 256
                k = i % 4
                if k == 0:
                    rd.polygon([(cx, cy - 62), (cx + 26, cy), (cx, cy + 62), (cx - 26, cy)], outline=255, width=9)
                    rd.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=255)
                elif k == 1:
                    rd.line((cx, cy - 64, cx, cy + 64), fill=255, width=9)
                    rd.arc((cx - 28, cy - 42, cx + 28, cy + 18), 200, 340, fill=255, width=9)
                    rd.line((cx - 22, cy + 20, cx + 22, cy - 14), fill=255, width=8)
                elif k == 2:
                    rd.ellipse((cx - 26, cy - 26, cx + 26, cy + 26), outline=255, width=9)
                    rd.line((cx - 30, cy + 52, cx + 30, cy - 52), fill=255, width=8)
                else:
                    rd.line((cx - 20, cy - 56, cx + 20, cy, cx - 20, cy + 56), fill=255, width=9)
                    rd.ellipse((cx + 10, cy - 46, cx + 26, cy - 30), fill=255)
            halo = rmask.filter(ImageFilter.GaussianBlur(12))
            im.paste((196, 255, 228), mask=halo)
            im.paste((248, 255, 246), mask=rmask)
            ht += np.asarray(rmask.filter(ImageFilter.GaussianBlur(1.4))) / 240.0
            em_m = np.asarray(halo, dtype=np.float32) / 255.0 * 0.55 + np.asarray(rmask, dtype=np.float32) / 255.0 * 0.45
            em_t[..., 0] = np.clip(em_m * 0.48, 0, 1)
            em_t[..., 1] = np.clip(em_m * 0.96, 0, 1)
            em_t[..., 2] = np.clip(em_m * 0.80, 0, 1)

        elif tname == "water_pool":
            # Sky-reflecting crystal spring pool with submerged square+diamond stone oath-basin!
            dx = x - 0.5
            dy = y - 0.5
            rad = np.sqrt(dx * dx + dy * dy)
            sky_grad = np.clip(0.55 - 0.45 * dy + 0.25 * dx, 0, 1)
            ripples = (
                np.sin(54 * rad + 4.0 * noise) * 0.45
                + np.sin(84 * x + 34 * y + 4 * noise) * np.cos(60 * y - 26 * x + 4 * noise) * 0.55
            )
            caustics = np.maximum(0.0, ripples - 0.48) ** 2 * 60.0
            rim_depth = np.clip(rad / 0.50, 0, 1) ** 1.65
            sky_bloom = np.exp(-((dx + 0.08) ** 2 / 0.10 + (dy + 0.12) ** 2 / 0.07)) * 44.0
            col = np.zeros((S, S, 3), dtype=np.float32)
            col[..., 0] = 132 + 56 * sky_grad + sky_bloom - 52 * rim_depth + 12 * noise + caustics * 0.8
            col[..., 1] = 208 + 32 * sky_grad + sky_bloom * 0.85 - 32 * rim_depth + 10 * noise + caustics
            col[..., 2] = 232 + 20 * sky_grad + sky_bloom * 0.60 - 16 * rim_depth + 8 * noise + caustics
            im = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB")
            overlay = Image.new("RGBA", (S, S), (0, 0, 0, 0))
            od = ImageDraw.Draw(overlay)
            od.rectangle((108, 108, 404, 404), outline=(192, 236, 246, 146), width=12)
            od.rectangle((124, 124, 388, 388), outline=(92, 160, 184, 128), width=6)
            od.polygon([(256, 118), (394, 256), (256, 394), (118, 256)], outline=(202, 244, 252, 152), width=9)
            od.ellipse((212, 212, 300, 300), outline=(186, 234, 246, 128), width=6)
            overlay = overlay.filter(ImageFilter.GaussianBlur(1.2))
            im = Image.alpha_composite(im.convert("RGBA"), overlay).convert("RGB")
            ht = 0.09 * ripples + 0.04 * noise
            met_t[:] = 0.04
            rgh_t[:] = 0.11  # Calm luminous sky-mirror spring water!

        elif tname == "meadow_grass":
            grass = np.zeros((S, S, 3), dtype=np.float32)
            grass[..., 0] = 104 + 28 * noise + 14 * med_n + 12 * (0.5 - y)
            grass[..., 1] = 148 + 34 * noise + 18 * med_n + 18 * (0.5 - y)
            grass[..., 2] = 48 + 14 * noise + 8 * med_n
            im = Image.fromarray(np.clip(grass, 0, 255).astype(np.uint8), "RGB")
            gd = ImageDraw.Draw(im)
            g_rng = np.random.default_rng(8821)
            for _ in range(1200):
                bx = g_rng.uniform(0, S)
                by = g_rng.uniform(0, S)
                blen = g_rng.uniform(8, 20)
                ang = g_rng.uniform(-0.35, 0.35)
                s_v = int(g_rng.integers(-16, 24))
                gd.line(
                    (bx, by, bx + blen * math.sin(ang), by - blen * math.cos(ang)),
                    fill=(max(35, min(215, 110 + s_v)), max(65, min(230, 158 + s_v)), max(22, min(130, 50 + s_v // 2))),
                    width=2,
                )
            ht = 0.25 * noise + 0.32 * med_n + 0.08 * fine
            met_t[:] = 0.00
            rgh_t[:] = 0.84

        gy_h, gx_h = np.gradient(ht)
        nx = -gx_h * 0.90
        ny = gy_h * 0.90
        nz = np.ones_like(nx)
        inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
        n_img = Image.fromarray(np.clip((np.stack([nx * inv, ny * inv, nz * inv], axis=-1) * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8), "RGB")

        bc_atlas.paste(im, (ax, ay))
        nrm_atlas.paste(n_img, (ax, ay))
        met_atlas[ay : ay + S, ax : ax + S] = met_t
        rgh_atlas[ay : ay + S, ax : ax + S] = rgh_t
        em_atlas[ay : ay + S, ax : ax + S] = em_t

    bc_atlas.save(TEX_DIR / "OathRing_Arch_BaseColor.png", optimize=True)
    nrm_atlas.save(TEX_DIR / "OathRing_Arch_Normal.png", optimize=True)
    Image.fromarray(np.clip(met_atlas * 255.0, 0, 255).astype(np.uint8), "L").save(TEX_DIR / "OathRing_Arch_Metallic.png", optimize=True)
    Image.fromarray(np.clip(rgh_atlas * 255.0, 0, 255).astype(np.uint8), "L").save(TEX_DIR / "OathRing_Arch_Roughness.png", optimize=True)
    Image.fromarray(np.clip(em_atlas * 255.0, 0, 255).astype(np.uint8), "RGB").save(TEX_DIR / "OathRing_Arch_Emission.png", optimize=True)
    print(f"  Painted matched 2048x1024 Architectural PBR atlas locked to stone RGB={[round(float(x),3) for x in stone_rgb_01]}")


def export_ivy_bar_face_mask():
    """Identify ONLY the beige stone support bar faces in part_ivy.glb using raw 4K BaseColor + spatial tips."""
    import numpy as np
    from PIL import Image

    gltf, bdat = parse_glb(PARTS_DIR / "part_ivy.glb")
    def acc(i):
        a = gltf["accessors"][i]
        bv = gltf["bufferViews"][a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        ct = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
        nc = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        arr = np.frombuffer(bdat, dtype=ct, count=a["count"] * nc, offset=off)
        return arr.reshape((a["count"], nc)) if nc > 1 else arr

    prim = gltf["meshes"][0]["primitives"][0]
    rp = acc(prim["attributes"]["POSITION"]).astype(np.float32)
    pos = np.stack([rp[:, 0], -rp[:, 2], rp[:, 1]], axis=-1)
    pos[:, 0] -= 0.5 * (pos[:, 0].min() + pos[:, 0].max())
    pos[:, 1] -= 0.5 * (pos[:, 1].min() + pos[:, 1].max())
    pos[:, 2] -= pos[:, 2].min()
    uv = acc(prim["attributes"]["TEXCOORD_0"]).astype(np.float32)
    idx = acc(prim["indices"]).reshape(-1, 3)

    mat = gltf["materials"][0]
    bc_i = gltf["textures"][mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    bv = gltf["bufferViews"][gltf["images"][bc_i]["bufferView"]]
    bc = np.asarray(Image.open(BytesIO(bdat[bv.get("byteOffset", 0) : bv.get("byteOffset", 0) + bv["byteLength"]])).convert("RGB"), dtype=np.float32) / 255.0

    # Sample face center + all 3 vertex UVs (glTF TEXCOORD_0 V=0 is image TOP row!)
    tri_uv = uv[idx].mean(axis=1)
    tx = np.clip((tri_uv[:, 0] * (bc.shape[1] - 1)).astype(int), 0, bc.shape[1] - 1)
    ty = np.clip((tri_uv[:, 1] * (bc.shape[0] - 1)).astype(int), 0, bc.shape[0] - 1)
    trgb = bc[ty, tx]

    p0, p1, p2 = pos[idx[:, 0]], pos[idx[:, 1]], pos[idx[:, 2]]
    e_max = np.maximum.reduce([
        np.linalg.norm(p1 - p0, axis=-1),
        np.linalg.norm(p2 - p1, axis=-1),
        np.linalg.norm(p0 - p2, axis=-1),
    ])
    v_abs_x = np.maximum.reduce([np.abs(p0[:, 0]), np.abs(p1[:, 0]), np.abs(p2[:, 0])])

    is_green = (trgb[:, 1] > trgb[:, 0] * 0.96) & (trgb[:, 1] > trgb[:, 2] * 1.12)
    is_dark = trgb.max(axis=1) < 0.22
    is_beige_bar = (~is_green) & (~is_dark) & (trgb[:, 0] > trgb[:, 1] + 0.015) & (trgb[:, 2] > 0.22)
    drop_mask = is_beige_bar | (v_abs_x > 0.285) | (e_max > 0.22)
    bar_ids = [int(i) for i in np.nonzero(drop_mask)[0]]
    (TEX_DIR / "ivy_bar_faces.json").write_text(json.dumps({"total_tris": int(len(idx)), "drop_face_ids": bar_ids}), encoding="utf-8")
    print(f"  Exported ivy_bar_faces.json: dropping {len(bar_ids)} / {len(idx)} stone-bar faces (keeping {len(idx)-len(bar_ids)} lush ivy faces!)")


def run_calibrate():
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    print("[Stage 1] 2K PBR De-Washout & Sunlit Limestone Unification across all 4 Tripo H3.5 parts...")
    # Target warm sunlit ivory limestone matching oath-ring-concept-v4.jpg & Tripo columns/chairs
    target_stone = (0.715, 0.654, 0.568)
    stone_meds = []
    for k in ("column", "archway", "chair", "ivy"):
        med = calibrate_tripo_part(k, target_stone)
        if med is not None:
            stone_meds.append(med)
    # Compute exact unified limestone median across column, archway, and chair
    mean_stone = [sum(m[i] for m in stone_meds) / len(stone_meds) for i in range(3)]
    paint_matched_arch_atlas(mean_stone)
    export_ivy_bar_face_mask()
    (TEX_DIR / "calibration_v03.json").write_text(
        json.dumps({"target_stone": list(target_stone), "measured_stone_medians": stone_meds, "unified_arch_stone_rgb": mean_stone}, indent=2),
        encoding="utf-8",
    )


# =============================================================================
# STAGE 2: BLENDER 5.3 PRECISION CONCENTRIC MODULAR ASSEMBLY & 6-PANEL RENDERS
# =============================================================================

def run_blender_assemble():
    import bmesh
    import bpy
    import numpy as np
    from mathutils import Euler, Matrix, Vector
    from bpy_extras.object_utils import world_to_camera_view

    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # -------------------------------------------------------------------------
    # 1) Build PBR Materials (all images packed cleanly into .blend & .glb!)
    # -------------------------------------------------------------------------
    def load_img(fname: str, colorspace: str):
        p = TEX_DIR / fname
        assert p.exists(), f"Missing calibrated texture: {p}"
        im = bpy.data.images.load(str(p), check_existing=True)
        im.name = fname[:-4]
        im.colorspace_settings.name = colorspace
        im.pack()
        return im

    def build_pbr_mat(mat_name: str, prefix: str, has_emission: bool = False, nrm_strength: float = 0.65, em_strength: float = 0.95):
        mat = bpy.data.materials.new(name=mat_name)
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        out.location = (520, 0)
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.location = (180, 0)
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

        def tnode(suffix, cs, y):
            n = nt.nodes.new("ShaderNodeTexImage")
            n.image = load_img(f"{prefix}_{suffix}.png", cs)
            n.location = (-360, y)
            return n

        nt.links.new(tnode("BaseColor", "sRGB", 320).outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(tnode("Metallic", "Non-Color", 80).outputs["Color"], bsdf.inputs["Metallic"])
        nt.links.new(tnode("Roughness", "Non-Color", -160).outputs["Color"], bsdf.inputs["Roughness"])

        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.location = (-60, -400)
        nmap.inputs["Strength"].default_value = nrm_strength
        nt.links.new(tnode("Normal", "Non-Color", -400).outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

        if has_emission:
            nt.links.new(tnode("Emission", "sRGB", -640).outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = em_strength
        return mat

    mat_arch = build_pbr_mat("TSOD_OathRing_ArchMat", "OathRing_Arch", has_emission=True, nrm_strength=0.70, em_strength=0.85)
    mat_banners = build_pbr_mat("TSOD_OathRing_BannersMat", "OathRing_Banners", has_emission=False, nrm_strength=0.55)
    mat_col = build_pbr_mat("TSOD_OathRing_ColumnMat", "Part_column", has_emission=False, nrm_strength=0.68)
    mat_portal = build_pbr_mat("TSOD_OathRing_ArchwayMat", "Part_archway", has_emission=True, nrm_strength=0.68, em_strength=1.05)
    mat_chair = build_pbr_mat("TSOD_OathRing_ChairMat", "Part_chair", has_emission=False, nrm_strength=0.65)
    mat_ivy = build_pbr_mat("TSOD_OathRing_IvyMat", "Part_ivy", has_emission=False, nrm_strength=0.55)

    # Helper to map local [0..1]x[0..1] UVs into one tile of our 4x2 OathRing_Arch atlas
    # Tile 0..3 = row 0 (top, v in [0.5..1.0]); Tile 4..7 = row 1 (bot, v in [0.0..0.5])
    ARCH_TILE = {
        "ivory_stone": (0, 0), "marble_floor": (1, 0), "stone_trim": (2, 0), "antique_gold": (3, 0),
        "beam_frieze": (0, 1), "rune_jade": (1, 1), "water_pool": (2, 1), "meadow_grass": (3, 1),
    }

    def tile_uv(tname: str, u: float, v: float, pad: float = 0.015):
        ci, ri = ARCH_TILE[tname]
        u0, u1 = ci * 0.25 + pad * 0.25, (ci + 1) * 0.25 - pad * 0.25
        # ri=0 is top row -> v in [0.5..1.0]; ri=1 is bottom row -> v in [0.0..0.5]
        v0 = (1 - ri) * 0.5 + pad * 0.5
        v1 = (2 - ri) * 0.5 - pad * 0.5
        return (u0 + max(0.0, min(1.0, u)) * (u1 - u0), v0 + max(0.0, min(1.0, v)) * (v1 - v0))

    # -------------------------------------------------------------------------
    # 2) Import & Normalize All 4 Standalone Tripo H3.5 Hero Parts
    # -------------------------------------------------------------------------
    def import_clean_part(part_key: str, mat):
        glb = PARTS_DIR / f"part_{part_key}.glb"
        before = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(glb))
        added = [o for o in bpy.context.scene.objects if o not in before]
        meshes = [o for o in added if o.type == "MESH"]
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        if len(meshes) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        for o in added:
            if o != obj and o.name in bpy.data.objects:
                bpy.data.objects.remove(o, do_unlink=True)
        # Center XY on bbox and zero Z_min
        xs = [v.co.x for v in obj.data.vertices]
        ys = [v.co.y for v in obj.data.vertices]
        zs = [v.co.z for v in obj.data.vertices]
        cx, cy, z0 = 0.5 * (min(xs) + max(xs)), 0.5 * (min(ys) + max(ys)), min(zs)
        for v in obj.data.vertices:
            v.co.x -= cx
            v.co.y -= cy
            v.co.z -= z0
        obj.data.materials.clear()
        obj.data.materials.append(mat)
        for p in obj.data.polygons:
            p.use_smooth = True
        # CRITICAL: unify UV layer name to "UVMap" so bpy.ops.object.join() NEVER loses Tripo UVs!
        if obj.data.uv_layers:
            obj.data.uv_layers[0].name = "UVMap"
            obj.data.uv_layers.active_index = 0
        obj.data.update()
        # CRITICAL: glTF import sets rotation_mode='QUATERNION', which silently ignores rotation_euler!
        obj.rotation_mode = "XYZ"
        obj.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        obj.name = f"Proto_{part_key}"
        return obj

    proto_col = import_clean_part("column", mat_col)
    proto_arch = import_clean_part("archway", mat_portal)
    proto_chair = import_clean_part("chair", mat_chair)
    proto_ivy = import_clean_part("ivy", mat_ivy)

    # A) Cleanly lift the golden lotus finial on proto_col so the 360° carved ring beam fits flush
    #    between column square abacus top (raw Z=0.808 -> world Z=2.68) and lotus finial base (world Z=3.12)!
    #    Scale column uniformly so raw Z=0.808 spans (Z_BEAM_BOT - Z_FLOOR) = 2.24m -> scale_col = 2.7723
    scale_col = (Z_BEAM_BOT - Z_FLOOR) / 0.808
    bm_c = bmesh.new()
    bm_c.from_mesh(proto_col.data)
    bmesh.ops.remove_doubles(bm_c, verts=bm_c.verts, dist=1e-5)
    # Identify finial vertices strictly above the narrow gold pinch neck (z > 0.808)
    finial_verts = [v for v in bm_c.verts if v.co.z > 0.808]
    # Remove stretched bridge faces spanning across z=0.808, cap cleanly, and lift finial cleanly!
    bridge_faces = [f for f in bm_c.faces if any(v.co.z > 0.808 for v in f.verts) and any(v.co.z <= 0.808 for v in f.verts)]
    if bridge_faces:
        bmesh.ops.delete(bm_c, geom=bridge_faces, context="FACES")
    # Scale entire prototype into world units (with finial scaled 1.15x around its base so crown buds read heroically!)
    finial_lift = (Z_BEAM_TOP - Z_BEAM_BOT)  # +0.44m exact beam thickness
    for v in bm_c.verts:
        if v.co.z > 0.808:
            rel_z = (v.co.z - 0.808) * scale_col * 1.18
            v.co.x *= scale_col * 1.14
            v.co.y *= scale_col * 1.14
            v.co.z = Z_BEAM_TOP - 0.015 + rel_z  # seat 1.5cm solidly into top of ring beam!
        else:
            v.co.x *= scale_col
            v.co.y *= scale_col
            v.co.z = Z_FLOOR + v.co.z * scale_col
    # Close tiny top abacus & bottom finial holes cleanly after split
    b_edges_c = [e for e in bm_c.edges if len(e.link_faces) == 1]
    if b_edges_c:
        bmesh.ops.holes_fill(bm_c, edges=b_edges_c, sides=0)
    bmesh.ops.recalc_face_normals(bm_c, faces=bm_c.faces)
    bm_c.normal_update()
    bm_c.to_mesh(proto_col.data)
    bm_c.free()
    proto_col.data.update()
    print(f"  Normalized proto_col: tris={len(proto_col.data.polygons)}, Z=[{min(v.co.z for v in proto_col.data.vertices):.3f}..{max(v.co.z for v in proto_col.data.vertices):.3f}]")

    # B) Clean UV-preserving Decimate on proto_chair (2,882 -> ~600 tris) & gentle polish on proto_col (~960 tris)!
    bpy.ops.object.select_all(action="DESELECT")
    proto_col.select_set(True)
    bpy.context.view_layer.objects.active = proto_col
    dec_c = proto_col.modifiers.new("DecimateCol", "DECIMATE")
    dec_c.decimate_type = "COLLAPSE"
    dec_c.ratio = 0.88
    dec_c.delimit = set()
    bpy.ops.object.modifier_apply(modifier="DecimateCol")

    bm_ch = bmesh.new()
    bm_ch.from_mesh(proto_chair.data)
    bmesh.ops.remove_doubles(bm_ch, verts=bm_ch.verts, dist=1e-5)
    bm_ch.to_mesh(proto_chair.data)
    bm_ch.free()
    proto_chair.data.update()

    bpy.ops.object.select_all(action="DESELECT")
    proto_chair.select_set(True)
    bpy.context.view_layer.objects.active = proto_chair
    dec = proto_chair.modifiers.new("DecimateChair", "DECIMATE")
    dec.decimate_type = "COLLAPSE"
    dec.ratio = 0.21
    dec.delimit = {"UV"}
    bpy.ops.object.modifier_apply(modifier="DecimateChair")
    # Scale chair to majestic council height H_chair = 1.16m (rising cleanly above 0.92m rune table!)
    H_CHAIR = 1.16
    for v in proto_chair.data.vertices:
        v.co *= H_CHAIR
        v.co.z += Z_FLOOR
    proto_chair.data.update()
    print(f"  Normalized proto_chair: tris={sum(len(p.vertices)-2 for p in proto_chair.data.polygons)}, X_w={max(v.co.x for v in proto_chair.data.vertices)-min(v.co.x for v in proto_chair.data.vertices):.3f}, Y_d={max(v.co.y for v in proto_chair.data.vertices)-min(v.co.y for v in proto_chair.data.vertices):.3f}")

    # C) Strip ONLY the exact beige stone support bar faces from proto_ivy using Stage 1's ivy_bar_faces.json!
    bar_info = json.loads((TEX_DIR / "ivy_bar_faces.json").read_text(encoding="utf-8"))
    drop_ids = set(bar_info["drop_face_ids"])

    bm_iv = bmesh.new()
    bm_iv.from_mesh(proto_ivy.data)
    bm_iv.faces.ensure_lookup_table()
    del_bar_faces = [f for f in bm_iv.faces if (f.index in drop_ids) or any(abs(v.co.x) > 0.285 for v in f.verts)]
    bmesh.ops.delete(bm_iv, geom=del_bar_faces, context="FACES")
    orphan_iv = [v for v in bm_iv.verts if not v.link_faces]
    if orphan_iv:
        bmesh.ops.delete(bm_iv, geom=orphan_iv, context="VERTS")
    bmesh.ops.remove_doubles(bm_iv, verts=bm_iv.verts, dist=1e-5)

    # Keep ONLY the largest connected ivy foliage island (drops any stray floating stone fragments!)
    bm_iv.verts.ensure_lookup_table()
    visited = set()
    islands = []
    for v in bm_iv.verts:
        if v.index in visited:
            continue
        stack = [v]
        comp = []
        while stack:
            cur = stack.pop()
            if cur.index in visited:
                continue
            visited.add(cur.index)
            comp.append(cur)
            for e in cur.link_edges:
                ov = e.other_vert(cur)
                if ov.index not in visited:
                    stack.append(ov)
        islands.append(comp)
    islands.sort(key=len, reverse=True)
    if len(islands) > 1:
        # Keep main cluster (and any large secondary vine > 12% of main)
        min_keep = max(35, int(len(islands[0]) * 0.12))
        drop_v = [v for isl in islands[1:] if len(isl) < min_keep for v in isl]
        if drop_v:
            bmesh.ops.delete(bm_iv, geom=drop_v, context="VERTS")

    # Re-center ivy XY and put top crest at Z=0 so we can drape it cleanly directly atop Z_BEAM_TOP!
    ivs = [v.co for v in bm_iv.verts]
    icx = 0.5 * (min(p.x for p in ivs) + max(p.x for p in ivs))
    icy = 0.5 * (min(p.y for p in ivs) + max(p.y for p in ivs))
    iz_top = max(p.z for p in ivs)
    for v in bm_iv.verts:
        v.co.x -= icx
        v.co.y -= icy
        v.co.z -= iz_top  # Top of ivy crown = 0.0, vines drape downward into -Z!
    bm_iv.normal_update()
    bm_iv.to_mesh(proto_ivy.data)
    bm_iv.free()
    proto_ivy.data.update()

    # Clean Decimate on proto_ivy to ~680 tris so 8 lush clusters = ~5,440 tris total (keeping total Wonder ~34k tris!)
    bpy.ops.object.select_all(action="DESELECT")
    proto_ivy.select_set(True)
    bpy.context.view_layer.objects.active = proto_ivy
    cur_ivy_tris = sum(len(p.vertices) - 2 for p in proto_ivy.data.polygons)
    if cur_ivy_tris > 700:
        dec_iv = proto_ivy.modifiers.new("DecimateIvy", "DECIMATE")
        dec_iv.decimate_type = "COLLAPSE"
        dec_iv.ratio = 680.0 / cur_ivy_tris
        dec_iv.delimit = set()
        bpy.ops.object.modifier_apply(modifier="DecimateIvy")
    print(f"  Cleaned proto_ivy (stone bar stripped): removed {len(del_bar_faces)} bar faces -> {sum(len(p.vertices)-2 for p in proto_ivy.data.polygons)} tris")

    # D) Render updated PBR-calibrated individual studio previews of the 4 modular parts (for Panel 4 Kit Strip!)
    #    Scale proto_arch cleanly: keep 3 front marble steps flush Z=[0.00..0.44], lift arch & twin lanterns
    #    majestically so outer pointed peak crowns at Z=3.80m (harmonizing with 3.73m gilded lotus finials)
    #    and ring beam (Z=2.68..3.12) embeds solidly into the broad upper arch shoulders with ZERO gap!
    S_ARCH_X = 2.52
    S_ARCH_Y = 2.58
    Z_STEP_RAW = 0.1272
    S_ARCH_UPPER_Z = 4.25
    bm_a = bmesh.new()
    bm_a.from_mesh(proto_arch.data)
    bmesh.ops.remove_doubles(bm_a, verts=bm_a.verts, dist=1e-5)
    for v in bm_a.verts:
        v.co.x *= S_ARCH_X
        v.co.y *= S_ARCH_Y
        if v.co.z <= Z_STEP_RAW:
            v.co.z = (v.co.z / Z_STEP_RAW) * Z_FLOOR
        else:
            v.co.z = Z_FLOOR + (v.co.z - Z_STEP_RAW) * S_ARCH_UPPER_Z
    bm_a.normal_update()
    bm_a.to_mesh(proto_arch.data)
    bm_a.free()
    proto_arch.data.update()

    # Render clean studio previews of all 4 calibrated modular prototypes before merging into final Wonder!
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.12

    w_prev = bpy.data.worlds.new("KitPreviewWorld")
    w_prev.node_tree.nodes["Background"].inputs[0].default_value = (0.14, 0.17, 0.22, 1.0)
    w_prev.node_tree.nodes["Background"].inputs[1].default_value = 0.85
    scene.world = w_prev

    prev_lights = []
    for lname, en, col_l, rot_d in [
        ("PrevKey", 3.8, (1.0, 0.95, 0.85), (42, 12, -36)),
        ("PrevFill", 1.3, (0.74, 0.88, 1.0), (58, 0, 145)),
        ("PrevRim", 0.85, (1.0, 0.92, 0.78), (34, 0, 215)),
    ]:
        ld = bpy.data.lights.new(lname, "SUN")
        ld.energy = en
        ld.color = col_l
        lo = bpy.data.objects.new(lname, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_d)
        scene.collection.objects.link(lo)
        prev_lights.append(lo)

    pcam_d = bpy.data.cameras.new("PrevCam")
    pcam_d.lens = 50.0
    pcam = bpy.data.objects.new("PrevCam", pcam_d)
    scene.collection.objects.link(pcam)
    scene.camera = pcam

    protos = [("column", proto_col), ("archway", proto_arch), ("chair", proto_chair), ("ivy", proto_ivy)]
    for _, po in protos:
        po.hide_render = True
    for pkey, po in protos:
        po.hide_render = False
        pts = [po.matrix_world @ v.co for v in po.data.vertices]
        bmin = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        bmax = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        ctr = 0.5 * (bmin + bmax)
        rad = max((bmax - bmin).x, (bmax - bmin).y, (bmax - bmin).z) * 0.58
        dist = rad * 3.15
        loc = ctr + Vector((dist * 0.52, -dist * 0.82, dist * 0.34))
        pcam.location = loc
        pcam.rotation_euler = (ctr - loc).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(PARTS_DIR / f"kit_{pkey}_calibrated.png")
        bpy.ops.render.render(write_still=True)
        po.hide_render = True
    for _, po in protos:
        po.hide_render = False
    for lo in prev_lights + [pcam]:
        bpy.data.objects.remove(lo, do_unlink=True)
    bpy.data.worlds.remove(w_prev, do_unlink=True)

    # -------------------------------------------------------------------------
    # 3) Helper to Build Watertight Revolution Rings (0 open edges!)
    # -------------------------------------------------------------------------
    def add_closed_ring_solid(bm, profile_rz_tile, segs: int = 72, angle_start_deg: float = 0.0, angle_end_deg: float = 360.0):
        """Revolve a closed 2D (r, z) polygon profile around Z axis cleanly with per-segment UVs.

        profile_rz_tile: list of (r, z, tile_name_for_edge_from_i_to_i+1, u_repeat_around)
        If angle spans 360 deg, connects cleanly around full circle with 0 open boundary edges.
        If partial arc (< 360 deg), caps BOTH end cross-sections cleanly with 0 open boundary edges!
        """
        uv_layer = bm.loops.layers.uv.verify()
        full_circle = abs((angle_end_deg - angle_start_deg) - 360.0) < 1e-4
        n_prof = len(profile_rz_tile)
        n_rings = segs if full_circle else segs + 1
        rings = []
        for s_i in range(n_rings):
            t = s_i / float(segs)
            ang = math.radians(angle_start_deg + t * (angle_end_deg - angle_start_deg))
            ca, sa = math.cos(ang), math.sin(ang)
            ring_v = [bm.verts.new((r * ca, r * sa, z)) for (r, z, _, _) in profile_rz_tile]
            rings.append(ring_v)

        for s_i in range(segs):
            r0 = rings[s_i]
            r1 = rings[(s_i + 1) % n_rings]
            t0 = s_i / float(segs)
            t1 = (s_i + 1) / float(segs)
            for p_i in range(n_prof):
                p_j = (p_i + 1) % n_prof
                _, _, tname, u_rep = profile_rz_tile[p_i]
                v00, v01, v11, v10 = r0[p_i], r0[p_j], r1[p_j], r1[p_i]
                # Skip degenerate zero-length edges
                if (v00.co - v01.co).length < 1e-6:
                    continue
                try:
                    f = bm.faces.new((v00, v10, v11, v01))
                except ValueError:
                    continue
                u0 = (t0 * u_rep) % 1.0
                u1 = u0 + (t1 - t0) * u_rep
                if u1 > 1.0:
                    u0, u1 = 0.0, min(1.0, (t1 - t0) * u_rep)
                uvs = [
                    tile_uv(tname, u0, 0.0),
                    tile_uv(tname, u1, 0.0),
                    tile_uv(tname, u1, 1.0),
                    tile_uv(tname, u0, 1.0),
                ]
                for lp, uv_val in zip(f.loops, uvs):
                    lp[uv_layer].uv = uv_val

        # Cap start & end cross-sections if partial arc (e.g. ring beam ending inside archway piers!)
        if not full_circle:
            for end_ring, rev in ((rings[0], True), (rings[-1], False)):
                verts_cap = list(reversed(end_ring)) if rev else list(end_ring)
                try:
                    fc = bm.faces.new(verts_cap)
                    for lp in fc.loops:
                        lp[uv_layer].uv = tile_uv("stone_trim", 0.5, 0.5)
                except ValueError:
                    pass

    # -------------------------------------------------------------------------
    # 4) Build TSOD_OathRingMovie (R = 0.00 .. 2.70, 100% Watertight Manifold!)
    # -------------------------------------------------------------------------
    bm_mov = bmesh.new()
    uv_mov = bm_mov.loops.layers.uv.verify()
    SEGS_M = 60

    # Build continuous single-sheet closed solid from bottom center (0,0,0) -> outer dais steps ->
    # top marble dais deck -> coping rim -> recessed circular spring pool -> top center (0,0,0.66)!
    # Profile ordered from bottom center outward, up steps, across dais, down into pool, back to pool center:
    prof_m = [
        # (r, z, tile_for_segment_to_next)
        (2.70, 0.00, "stone_trim"),    # bottom outer edge -> step 1 riser
        (2.70, 0.54, "marble_floor"),  # step 1 top tread
        (2.48, 0.54, "stone_trim"),    # step 2 riser
        (2.48, 0.64, "marble_floor"),  # step 2 top tread
        (2.28, 0.64, "stone_trim"),    # dais top step riser
        (2.28, 0.72, "marble_floor"),  # dais upper marble deck (r=2.28 -> 1.76)
        (1.76, 0.72, "stone_trim"),    # pool coping outer lip
        (1.74, 0.77, "ivory_stone"),   # pool coping top rim
        (1.66, 0.77, "stone_trim"),    # pool coping inner wall down to water
        (1.66, 0.66, "water_pool"),    # crystal spring pool edge -> center!
    ]
    v_bot_c = bm_mov.verts.new((0.0, 0.0, 0.00))
    v_top_c = bm_mov.verts.new((0.0, 0.0, 0.66))

    m_rings = []
    for s_i in range(SEGS_M):
        ang = 2.0 * math.pi * s_i / SEGS_M
        ca, sa = math.cos(ang), math.sin(ang)
        m_rings.append([bm_mov.verts.new((r * ca, r * sa, z)) for (r, z, _) in prof_m])

    # Bottom cap fan (centered at v_bot_c, normal pointing -Z)
    for s_i in range(SEGS_M):
        s_j = (s_i + 1) % SEGS_M
        f = bm_mov.faces.new((v_bot_c, m_rings[s_j][0], m_rings[s_i][0]))
        for lp in f.loops:
            lp[uv_mov].uv = tile_uv("stone_trim", 0.5, 0.5)

    # Side & stepped revolution quads
    for s_i in range(SEGS_M):
        s_j = (s_i + 1) % SEGS_M
        for p_i in range(len(prof_m) - 1):
            tname = prof_m[p_i][2]
            v00, v10, v11, v01 = m_rings[s_i][p_i], m_rings[s_j][p_i], m_rings[s_j][p_i + 1], m_rings[s_i][p_i + 1]
            f = bm_mov.faces.new((v00, v10, v11, v01))
            if tname == "marble_floor":
                # Clean planar XY marble tile mapping on horizontal dais decks
                for lp in f.loops:
                    lp[uv_mov].uv = tile_uv(tname, (lp.vert.co.x * 0.18 + 0.5) % 1.0, (lp.vert.co.y * 0.18 + 0.5) % 1.0)
            else:
                u0 = (s_i * 12 / SEGS_M) % 1.0
                u1 = u0 + 12.0 / SEGS_M
                if u1 > 1.0:
                    u0, u1 = 0.0, 12.0 / SEGS_M
                for lp, uv_val in zip(f.loops, [tile_uv(tname, u0, 0.0), tile_uv(tname, u1, 0.0), tile_uv(tname, u1, 1.0), tile_uv(tname, u0, 1.0)]):
                    lp[uv_mov].uv = uv_val

    # Top crystal spring pool fan (centered at v_top_c, normal pointing +Z, planar circular UV inside water_pool tile!)
    for s_i in range(SEGS_M):
        s_j = (s_i + 1) % SEGS_M
        f = bm_mov.faces.new((v_top_c, m_rings[s_i][-1], m_rings[s_j][-1]))
        for lp in f.loops:
            u = 0.5 + lp.vert.co.x / (2.0 * 1.66)
            v = 0.5 + lp.vert.co.y / (2.0 * 1.66)
            lp[uv_mov].uv = tile_uv("water_pool", u, v, pad=0.02)

    # Add crisp watertight inlaid antique-gold geometric rings & 8-point elven oath star on the upper marble dais deck!
    for r_g, hw_g in ((1.82, 0.032), (2.21, 0.035), (2.02, 0.022)):
        prof_g = [
            (r_g - hw_g, 0.715, "antique_gold", 16),
            (r_g + hw_g, 0.715, "antique_gold", 16),
            (r_g + hw_g * 0.75, 0.732, "antique_gold", 16),
            (r_g - hw_g * 0.75, 0.732, "antique_gold", 16),
        ]
        add_closed_ring_solid(bm_mov, prof_g, segs=60)

    # Add 12 radial antique-gold inlaid chevron strips across the dais deck (matching concept art!)
    for k in range(12):
        ang = math.radians(k * 30.0)
        ca, sa = math.cos(ang), math.sin(ang)
        pa, pb = Vector((-sa, ca, 0.0)) * 0.024, Vector((ca, sa, 0.0))
        p_in = pb * 1.82
        p_out = pb * 2.21
        pts_b = [p_in - pa, p_out - pa, p_out + pa, p_in + pa]
        vb = [bm_mov.verts.new((p.x, p.y, 0.716)) for p in pts_b]
        vt = [bm_mov.verts.new((p.x, p.y, 0.731)) for p in pts_b]
        faces_box = [
            (vt[0], vt[1], vt[2], vt[3]),
            (vb[3], vb[2], vb[1], vb[0]),
            (vb[0], vb[1], vt[1], vt[0]),
            (vb[1], vb[2], vt[2], vt[1]),
            (vb[2], vb[3], vt[3], vt[2]),
            (vb[3], vb[0], vt[0], vt[3]),
        ]
        for fv in faces_box:
            f = bm_mov.faces.new(fv)
            for lp in f.loops:
                lp[uv_mov].uv = tile_uv("antique_gold", 0.5, 0.5)

    bmesh.ops.recalc_face_normals(bm_mov, faces=bm_mov.faces)
    bm_mov.normal_update()
    mesh_mov = bpy.data.meshes.new("TSOD_OathRingMovie")
    bm_mov.to_mesh(mesh_mov)
    bm_mov.free()
    mesh_mov.materials.append(mat_arch)
    for p in mesh_mov.polygons:
        p.use_smooth = False  # crisp architectural bevels & flat mirror pool
    mesh_mov.update()
    obj_movie = bpy.data.objects.new("TSOD_OathRingMovie", mesh_mov)

    # -------------------------------------------------------------------------
    # 5) Build Precision Concentric Architectural Rings (for TSOD_OathRingTile)
    # -------------------------------------------------------------------------
    bm_rings = bmesh.new()

    # 5A) Outer Beveled Curbstone Ring (R = 6.04 .. 6.25, Z = 0.00 .. 0.13)
    add_closed_ring_solid(bm_rings, [
        (6.04, 0.00, "stone_trim", 36),
        (6.25, 0.00, "stone_trim", 36),
        (6.25, 0.10, "stone_trim", 36),
        (6.21, 0.13, "ivory_stone", 36),
        (6.07, 0.13, "stone_trim", 36),
        (6.04, 0.10, "stone_trim", 36),
    ], segs=64)

    # 5B) Sunlit Lush Meadow Grass Rim (R = 5.74 .. 6.06, Z = 0.00 .. 0.10)
    add_closed_ring_solid(bm_rings, [
        (5.74, 0.00, "meadow_grass", 24),
        (6.06, 0.00, "meadow_grass", 24),
        (6.06, 0.095, "meadow_grass", 24),
        (5.74, 0.105, "meadow_grass", 24),
    ], segs=64)

    # 5C) Three Stepped Concentric Cream-Marble Plinth Terraces (R = 2.66 .. 5.76, Z = 0.00 .. 0.44)
    #     Step 3 extends to R=5.60 so ALL 12 column plinths (R=4.93..5.57) rest 100% solidly on flat marble!
    add_closed_ring_solid(bm_rings, [
        (2.66, 0.00, "stone_trim", 24),
        (5.76, 0.00, "stone_trim", 32),
        (5.76, 0.15, "marble_floor", 32),
        (5.68, 0.15, "stone_trim", 32),
        (5.68, 0.30, "marble_floor", 32),
        (5.60, 0.30, "stone_trim", 32),
        (5.60, Z_FLOOR, "marble_floor", 32),
        (2.66, Z_FLOOR, "stone_trim", 24),
    ], segs=64)

    # 5D) Continuous 360° UNBROKEN Circular Council Rune Table (R = 3.22 .. 3.78, Z = 0.44 .. 0.92)
    add_closed_ring_solid(bm_rings, [
        (3.20, Z_FLOOR, "stone_trim", 24),
        (3.80, Z_FLOOR, "stone_trim", 24),
        (3.80, 0.52, "stone_trim", 24),
        (3.76, 0.53, "ivory_stone", 24),
        (3.76, 0.84, "stone_trim", 24),
        (3.79, 0.86, "ivory_stone", 24),
        (3.78, 0.92, "ivory_stone", 24),     # outer tabletop rim (3.78 -> 3.65)
        (3.65, 0.92, "rune_jade", 18),       # GLOWING EMERALD-JADE CARVED RUNE STRIP (3.65 -> 3.35)!
        (3.35, 0.92, "ivory_stone", 24),     # inner tabletop rim (3.35 -> 3.22)
        (3.22, 0.92, "stone_trim", 24),
        (3.21, 0.86, "ivory_stone", 24),
        (3.24, 0.84, "stone_trim", 24),
        (3.24, 0.53, "stone_trim", 24),
        (3.20, 0.52, "stone_trim", 24),
    ], segs=64)

    # Subtle inlaid antique-gold trim bands wrapping the outer & inner vertical table walls
    for r_t in (3.768, 3.232):
        for z_t in (0.58, 0.80):
            add_closed_ring_solid(bm_rings, [
                (r_t - 0.012, z_t - 0.014, "antique_gold", 24),
                (r_t + 0.012, z_t - 0.014, "antique_gold", 24),
                (r_t + 0.012, z_t + 0.014, "antique_gold", 24),
                (r_t - 0.012, z_t + 0.014, "antique_gold", 24),
            ], segs=48)

    # 5E) Continuous Carved Top Ring Beam (R = 5.01 .. 5.47, Z = 2.68 .. 3.12)
    #     Spans cleanly from archway East shoulder (-85.0 deg) all the way around to archway West shoulder (+265.0 deg)
    #     so it embeds solidly & flush into BOTH upper archway shoulders with ZERO air gap & ZERO doorway obstruction!
    add_closed_ring_solid(bm_rings, [
        (5.02, Z_BEAM_BOT, "stone_trim", 32),
        (5.46, Z_BEAM_BOT, "stone_trim", 32),
        (5.46, Z_BEAM_BOT + 0.07, "stone_trim", 32),
        (5.42, Z_BEAM_BOT + 0.09, "beam_frieze", 24),  # Outer carved elven scrollwork frieze!
        (5.42, Z_BEAM_TOP - 0.08, "stone_trim", 32),
        (5.47, Z_BEAM_TOP - 0.05, "stone_trim", 32),
        (5.47, Z_BEAM_TOP, "ivory_stone", 32),         # Top cap of ring beam
        (5.01, Z_BEAM_TOP, "stone_trim", 32),
        (5.01, Z_BEAM_TOP - 0.05, "stone_trim", 32),
        (5.06, Z_BEAM_TOP - 0.08, "beam_frieze", 24),  # Inner carved elven scrollwork frieze!
        (5.06, Z_BEAM_BOT + 0.09, "stone_trim", 32),
        (5.02, Z_BEAM_BOT + 0.07, "stone_trim", 32),
    ], segs=64, angle_start_deg=-85.0, angle_end_deg=265.0)

    bmesh.ops.recalc_face_normals(bm_rings, faces=bm_rings.faces)
    bm_rings.normal_update()
    mesh_rings = bpy.data.meshes.new("OathRing_ArchRings")
    bm_rings.to_mesh(mesh_rings)
    bm_rings.free()
    mesh_rings.materials.append(mat_arch)
    for p in mesh_rings.polygons:
        p.use_smooth = False
    mesh_rings.update()
    obj_rings = bpy.data.objects.new("OathRing_ArchRings", mesh_rings)

    # -------------------------------------------------------------------------
    # 6) Build 11x UNIFORM Sculpted Double-Sided Cloth Banners (ALL 11 Non-Entrance Bays!)
    # -------------------------------------------------------------------------
    manifest = json.loads((TEX_DIR / "banner_atlas_manifest.json").read_text(encoding="utf-8"))
    assert manifest["banner_count"] == 11, f"Expected 11 banners in manifest, got {manifest['banner_count']}"

    def build_uniform_banner_mesh(bay_spec, gold_uv_rect):
        """Build ONE watertight thin double-sided sculpted cloth banner + antique-gold top crossbar & rings!

        Local coords:
          - Centered at X=0, Y=0
          - Front faces strictly -Y (toward ring center when rotated by rot_z = theta - 90 deg!)
          - Width = 0.78m, Height = 1.44m (Z = 1.22 .. 2.66), graceful pointed swallowtail bottom V-hem!
          - Un-mirrored UV mapping: viewing from inside the ring (-Y looking +Y), left is -X (u0), right is +X (u1)!
        """
        bm_b = bmesh.new()
        uv_b = bm_b.loops.layers.uv.verify()
        u0, v_bot, u1, v_top = bay_spec["uv_rect"]
        gu0, gv0, gu1, gv1 = gold_uv_rect

        W = 0.78
        Z_TOP = Z_BEAM_BOT - 0.02  # 2.66 (anchored right beneath the 360° ring beam!)
        H = 1.44
        THICK = 0.018
        NX = 4
        NZ = 6

        def cloth_pt(ix: int, iz: int, side: float):
            # tx in [0..1] (0 = left -X, 1 = right +X), tz in [0..1] (0 = top, 1 = bottom)
            tx = ix / float(NX)
            tz = iz / float(NZ)
            x = (tx - 0.5) * W
            # Bottom swallowtail V-hem taper: bottom row drops gracefully to a crisp center point (13% taper)
            # Matches our v_y = 0.87 golden V-chevron trim in OathRing_Banners_BaseColor.png!
            v_drop = (1.0 - abs(2.0 * tx - 1.0)) * 0.13 * H
            z_bottom_at_x = (Z_TOP - H + 0.13 * H) - v_drop
            z = Z_TOP - tz * (Z_TOP - z_bottom_at_x)
            # Gentle graceful billowing S-curve breeze + subtle vertical drapery pleats
            breeze = 0.036 * math.sin(tz * math.pi * 1.15) * (0.65 + 0.35 * tz)
            pleat = 0.012 * math.cos(tx * 2.0 * math.pi * 2.5) * (0.25 + 0.75 * tz)
            y = breeze + pleat + side * (THICK * 0.5)
            # Exact UV mapping: match V linearly to true full-height banner coords so bottom V-trim sits dead on hem!
            uv_u = u0 + tx * (u1 - u0)
            uv_v = v_top - ((Z_TOP - z) / H) * (v_top - v_bot)
            return Vector((x, y, z)), (uv_u, uv_v)

        front_grid = [[None] * (NX + 1) for _ in range(NZ + 1)]
        back_grid = [[None] * (NX + 1) for _ in range(NZ + 1)]
        front_uv = [[None] * (NX + 1) for _ in range(NZ + 1)]
        back_uv = [[None] * (NX + 1) for _ in range(NZ + 1)]

        for iz in range(NZ + 1):
            for ix in range(NX + 1):
                pf, uvf = cloth_pt(ix, iz, -1.0)  # Front faces -Y (inward toward chairs!)
                pb, uvb = cloth_pt(ix, iz, +1.0)  # Back faces +Y (outward!)
                front_grid[iz][ix] = bm_b.verts.new(pf)
                back_grid[iz][ix] = bm_b.verts.new(pb)
                front_uv[iz][ix] = uvf
                # Flip U horizontally on outward back side so emblem reads cleanly from outside the ring too!
                back_uv[iz][ix] = (u0 + (u1 - uvf[0]), uvf[1])

        # Front quads (normal -Y) and Back quads (normal +Y)
        for iz in range(NZ):
            for ix in range(NX):
                # Front face (-Y outward normal: counter-clockwise when viewed from -Y)
                vf = (front_grid[iz][ix], front_grid[iz + 1][ix], front_grid[iz + 1][ix + 1], front_grid[iz][ix + 1])
                uf = (front_uv[iz][ix], front_uv[iz + 1][ix], front_uv[iz + 1][ix + 1], front_uv[iz][ix + 1])
                f1 = bm_b.faces.new(vf)
                for lp, uvv in zip(f1.loops, uf):
                    lp[uv_b].uv = uvv

                # Back face (+Y outward normal)
                vb = (back_grid[iz][ix + 1], back_grid[iz + 1][ix + 1], back_grid[iz + 1][ix], back_grid[iz][ix])
                ub = (back_uv[iz][ix + 1], back_uv[iz + 1][ix + 1], back_uv[iz + 1][ix], back_uv[iz][ix])
                f2 = bm_b.faces.new(vb)
                for lp, uvv in zip(f2.loops, ub):
                    lp[uv_b].uv = uvv

        # Close all 4 perimeter edges (top, bottom, left, right) -> 100% watertight solid cloth!
        def stitch_strip(va_list, vb_list, uv_list):
            for i in range(len(va_list) - 1):
                f = bm_b.faces.new((va_list[i], va_list[i + 1], vb_list[i + 1], vb_list[i]))
                for lp in f.loops:
                    lp[uv_b].uv = uv_list[i]

        stitch_strip(front_grid[0], back_grid[0], front_uv[0])
        stitch_strip(list(reversed(front_grid[NZ])), list(reversed(back_grid[NZ])), list(reversed(front_uv[NZ])))
        stitch_strip([front_grid[iz][0] for iz in range(NZ, -1, -1)], [back_grid[iz][0] for iz in range(NZ, -1, -1)], [front_uv[iz][0] for iz in range(NZ, -1, -1)])
        stitch_strip([front_grid[iz][NX] for iz in range(NZ + 1)], [back_grid[iz][NX] for iz in range(NZ + 1)], [front_uv[iz][NX] for iz in range(NZ + 1)])

        # Add antique-gold top crossbar rod (anchored directly under ring beam at Z=2.66) + 2 suspension hangers!
        def add_gold_box(x0, x1, y0, y1, z0, z1):
            cs = [
                (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1),
            ]
            vs = [bm_b.verts.new(c) for c in cs]
            quads = [
                (0, 3, 2, 1), (4, 5, 6, 7),
                (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7),
            ]
            g_mid = (0.5 * (gu0 + gu1), 0.5 * (gv0 + gv1))
            for q in quads:
                f = bm_b.faces.new([vs[k] for k in q])
                for lp in f.loops:
                    lp[uv_b].uv = g_mid

        # Horizontal gold crossbar + finial end caps
        add_gold_box(-W * 0.58, W * 0.58, -0.024, 0.024, Z_TOP - 0.015, Z_TOP + 0.025)
        add_gold_box(-W * 0.62, -W * 0.57, -0.032, 0.032, Z_TOP - 0.022, Z_TOP + 0.032)
        add_gold_box(W * 0.57, W * 0.62, -0.032, 0.032, Z_TOP - 0.022, Z_TOP + 0.032)
        # Two gold anchor brackets rising into underside of ring beam (Z = 2.66 .. 2.71)
        for sx in (-W * 0.36, W * 0.36):
            add_gold_box(sx - 0.022, sx + 0.022, -0.022, 0.022, Z_TOP + 0.020, Z_BEAM_BOT + 0.03)

        bmesh.ops.recalc_face_normals(bm_b, faces=bm_b.faces)
        bm_b.normal_update()
        mesh_b = bpy.data.meshes.new(f"Banner_Bay{bay_spec['bay']:02d}")
        bm_b.to_mesh(mesh_b)
        bm_b.free()
        mesh_b.materials.append(mat_banners)
        for p in mesh_b.polygons:
            p.use_smooth = True
        mesh_b.update()
        return mesh_b

    # -------------------------------------------------------------------------
    # 7) Precision Zero-Collision Radial Instancing of All Modular Assets
    # -------------------------------------------------------------------------
    tile_parts = [obj_rings]
    col_objs = []
    chair_objs = []
    banner_objs = []
    ivy_objs = []

    # 7A) 12x Tripo Fluted Columns (+ Gilded Lotus Finials crowning atop the ring beam!)
    #     Placed at R = 5.25, theta_col = -90 + 15 + i*30 (i=0..11)
    for i in range(12):
        ang_deg = -90.0 + 15.0 + i * 30.0
        ang = math.radians(ang_deg)
        o = proto_col.copy()
        o.data = proto_col.data.copy()
        o.name = f"Column_{i:02d}"
        o.location = Vector((R_COL * math.cos(ang), R_COL * math.sin(ang), 0.0))
        o.rotation_euler = Euler((0.0, 0.0, math.radians(ang_deg - 90.0)), "XYZ")
        bpy.context.scene.collection.objects.link(o)
        col_objs.append(o)
        tile_parts.append(o)

    # 7B) 1x Tripo Hero Archway (+ Twin Jade Lanterns + 3 Front Steps) centered strictly at -Y (Bay 0)!
    #     Positioned at y_arch = -5.45 so:
    #       - Arch piers sit cleanly centered between Column 11 (-105 deg) & Column 0 (-75 deg)
    #       - Twin jade lanterns stand proudly forward flanking steps with ZERO column overlap
    #       - Front steps descend flush from Step 3 floor (Z=0.44) down to exact ground Z=0.0000
    #       - Outer step corner stays strictly <= 6.25 <= 6.48!
    arch_inst = proto_arch.copy()
    arch_inst.data = proto_arch.data.copy()
    arch_inst.name = "HeroArchway_NegY"
    arch_inst.location = Vector((0.0, -5.50, 0.0))
    arch_inst.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    bpy.context.scene.collection.objects.link(arch_inst)
    tile_parts.append(arch_inst)

    # 7C) 11x Tripo High-Backed Stone Chairs at R = 4.22 on ALL 11 non-entrance bay midpoints!
    #     EVERY SINGLE CHAIR rotated by rot_z = theta_bay - 90 deg -> local -Y front faces STRICTLY RADIALLY INWARD!
    chair_facing_dots = []
    for spec in manifest["bays"]:
        ang_deg = spec["angle_deg"]
        ang = math.radians(ang_deg)
        ch = proto_chair.copy()
        ch.data = proto_chair.data.copy()
        ch.name = f"Chair_Bay{spec['bay']:02d}"
        ch.location = Vector((R_CHAIR * math.cos(ang), R_CHAIR * math.sin(ang), 0.0))
        rot_z = math.radians(ang_deg - 90.0)
        ch.rotation_euler = Euler((0.0, 0.0, rot_z), "XYZ")
        bpy.context.scene.collection.objects.link(ch)
        chair_objs.append(ch)
        tile_parts.append(ch)
        # Verify forward vector (local -Y rotated by rot_z) dot inward radial (-cos, -sin) == 1.0!
        fwd = Vector((math.sin(rot_z), -math.cos(rot_z), 0.0))
        inward = Vector((-math.cos(ang), -math.sin(ang), 0.0))
        chair_facing_dots.append(float(fwd.dot(inward)))

    # 7D) 11x Uniform Sculpted Double-Sided Cloth Banners in ALL 11 non-entrance inter-column bays!
    for spec in manifest["bays"]:
        ang_deg = spec["angle_deg"]
        ang = math.radians(ang_deg)
        b_mesh = build_uniform_banner_mesh(spec, manifest["gold_rod_uv_rect"])
        bo = bpy.data.objects.new(f"Banner_Bay{spec['bay']:02d}", b_mesh)
        bo.location = Vector((R_COL * math.cos(ang), R_COL * math.sin(ang), 0.0))
        bo.rotation_euler = Euler((0.0, 0.0, math.radians(ang_deg - 90.0)), "XYZ")
        bpy.context.scene.collection.objects.link(bo)
        banner_objs.append(bo)
        tile_parts.append(bo)

    # 7E) 8x Cleaned Tripo Ivy Clusters draped naturally along the outer/top edge of the 360° ring beam!
    #     Placed near column piers (offset from bay midpoints so ALL 11 hanging banners stay 100% crisp & unobstructed!)
    ivy_placements = [
        # (angle_deg, scale_xyz, yaw_jitter_deg, outward_offset)
        (-106.0, (1.42, 1.32, 1.26),  4.0, 0.20),   # West of Archway
        (-136.0, (1.36, 1.28, 1.18), -6.0, 0.20),   # Between Bay 1 & 2
        (-166.0, (1.48, 1.36, 1.28),  5.0, 0.20),   # Between Bay 2 & 3
        ( 135.0, (1.55, 1.40, 1.32), -4.0, 0.20),   # Between Flame & Typhon
        ( 104.0, (1.50, 1.38, 1.24),  3.0, 0.20),   # Flanking Cecil left pier (keeps Cecil banner clear!)
        (  46.0, (1.52, 1.40, 1.30), -5.0, 0.20),   # Between Silver & Io
        ( -14.0, (1.40, 1.30, 1.22),  6.0, 0.20),   # Between Bay 9 & 10
        ( -74.0, (1.38, 1.30, 1.20), -4.0, 0.20),   # East of Archway
    ]
    for idx_iv, (ang_deg, sc, yj, r_off) in enumerate(ivy_placements):
        ang = math.radians(ang_deg)
        r_iv = R_COL + r_off  # Draped over outer/top rim of ring beam, cascading cleanly down outer facade!
        ivo = proto_ivy.copy()
        ivo.data = proto_ivy.data.copy()
        ivo.name = f"Ivy_{idx_iv:02d}"
        ivo.location = Vector((r_iv * math.cos(ang), r_iv * math.sin(ang), Z_BEAM_TOP + 0.08))
        # Local -Y is cascading vine front -> rotate so -Y faces OUTWARD (+cos, +sin): rot_z = ang + 90 deg!
        ivo.rotation_euler = Euler((0.0, 0.0, math.radians(ang_deg + 90.0 + yj)), "XYZ")
        ivo.scale = Vector(sc)
        bpy.context.scene.collection.objects.link(ivo)
        ivy_objs.append(ivo)
        tile_parts.append(ivo)

    # Link rings & movie into scene temporarily for world-space checks, and remove temporary prototypes
    bpy.context.scene.collection.objects.link(obj_rings)
    bpy.context.scene.collection.objects.link(obj_movie)
    for po in (proto_col, proto_arch, proto_chair, proto_ivy):
        bpy.data.objects.remove(po, do_unlink=True)

    bpy.context.view_layer.update()

    # -------------------------------------------------------------------------
    # 8) HARD GEOMETRIC CLEARANCE & ORIENTATION ASSERTIONS BEFORE MERGE!
    # -------------------------------------------------------------------------
    col_radii = [math.hypot((o.matrix_world @ v.co).x, (o.matrix_world @ v.co).y) for o in col_objs for v in o.data.vertices]
    chair_radii = [math.hypot((o.matrix_world @ v.co).x, (o.matrix_world @ v.co).y) for o in chair_objs for v in o.data.vertices]
    # Recompute ACTUAL evaluated world-space forward vectors from ch.matrix_world!
    actual_facing_dots = []
    for ch in chair_objs:
        fwd_w = (ch.matrix_world.to_3x3() @ Vector((0.0, -1.0, 0.0))).normalized()
        inw_w = Vector((-ch.location.x, -ch.location.y, 0.0)).normalized()
        actual_facing_dots.append(float(fwd_w.dot(inw_w)))
    min_col_r = min(col_radii)
    max_chair_r = max(chair_radii)
    min_chair_r = min(chair_radii)
    col_chair_clearance = min_col_r - max_chair_r
    chair_table_gap = min_chair_r - R_TABLE_OUT
    min_facing_dot = min(actual_facing_dots)

    print(
        f"  [CLEARANCE AUDIT] min_col_r={min_col_r:.4f}, max_chair_r={max_chair_r:.4f} -> col_chair_clearance={col_chair_clearance:.4f} (>=0.35) | "
        f"min_chair_r={min_chair_r:.4f} -> chair_table_gap={chair_table_gap:.4f} (>=0.12) | min_chair_inward_dot={min_facing_dot:.6f}"
    )
    assert len(banner_objs) == 11, f"Expected 11 banners, got {len(banner_objs)}"
    assert len(chair_objs) == 11, f"Expected 11 chairs, got {len(chair_objs)}"
    assert len(col_objs) == 12, f"Expected 12 columns, got {len(col_objs)}"
    assert col_chair_clearance >= 0.35, f"FAIL: col_chair_clearance={col_chair_clearance:.4f} < 0.35!"
    assert chair_table_gap >= 0.12, f"FAIL: chair_table_gap={chair_table_gap:.4f} < 0.12!"
    assert min_facing_dot > 0.9999, f"FAIL: chair not facing radially inward! min_dot={min_facing_dot}"

    # -------------------------------------------------------------------------
    # 9) Canonical Civ VI Dual-Mesh Merge (TSOD_OathRingTile + TSOD_OathRingMovie)
    # -------------------------------------------------------------------------
    # Safety belt: ensure EVERY mesh shares exact UV layer name "UVMap" before joining!
    for o in tile_parts + [obj_movie]:
        if o.data.uv_layers:
            o.data.uv_layers[0].name = "UVMap"
            o.data.uv_layers.active_index = 0
            o.data.uv_layers[0].active_render = True
    bpy.ops.object.select_all(action="DESELECT")
    for o in tile_parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = tile_parts[0]
    bpy.ops.object.join()
    obj_tile = bpy.context.view_layer.objects.active
    obj_tile.name = "TSOD_OathRingTile"
    obj_tile.data.name = "TSOD_OathRingTile"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Clamp exact Z_min = 0.0000 across combined Wonder cleanly
    all_z_min = min(min(v.co.z for v in obj_tile.data.vertices), min(v.co.z for v in obj_movie.data.vertices))
    if abs(all_z_min) > 1e-6:
        for o in (obj_tile, obj_movie):
            for v in o.data.vertices:
                v.co.z -= all_z_min
            o.data.update()

    # Put BOTH canonical objects in a clean collection
    col_lod0 = bpy.data.collections.new("TSOD_OathRing_LOD0")
    bpy.context.scene.collection.children.link(col_lod0)
    for o in (obj_tile, obj_movie):
        for c in list(o.users_collection):
            c.objects.unlink(o)
        col_lod0.objects.link(o)

    # Full bmesh audit on both canonical objects!
    def audit_obj(obj):
        bm_a = bmesh.new()
        bm_a.from_mesh(obj.data)
        tris = sum(len(f.verts) - 2 for f in bm_a.faces)
        verts = len(bm_a.verts)
        b_edges = sum(1 for e in bm_a.edges if len(e.link_faces) == 1)
        nm_edges = sum(1 for e in bm_a.edges if len(e.link_faces) > 2)
        loose_v = sum(1 for v in bm_a.verts if not v.link_faces)
        xs = [v.co.x for v in bm_a.verts]
        ys = [v.co.y for v in bm_a.verts]
        zs = [v.co.z for v in bm_a.verts]
        rmax = max(math.hypot(v.co.x, v.co.y) for v in bm_a.verts)
        bm_a.free()
        return {
            "triangles": tris,
            "vertices": verts,
            "boundary_edges": b_edges,
            "non_manifold_edges": nm_edges,
            "loose_verts": loose_v,
            "bbox_min": [round(min(xs), 4), round(min(ys), 4), round(min(zs), 4)],
            "bbox_max": [round(max(xs), 4), round(max(ys), 4), round(max(zs), 4)],
            "z_min": round(min(zs), 4),
            "outer_radius": round(rmax, 4),
        }

    a_tile = audit_obj(obj_tile)
    a_movie = audit_obj(obj_movie)
    all_v = [v.co for o in (obj_tile, obj_movie) for v in o.data.vertices]
    outer_r = max(math.hypot(v.x, v.y) for v in all_v)

    assert a_movie["boundary_edges"] == 0, f"FAIL: TSOD_OathRingMovie has {a_movie['boundary_edges']} boundary edges!"
    assert a_movie["loose_verts"] == 0 and a_tile["loose_verts"] == 0, "FAIL: loose vertices found!"
    assert outer_r <= 6.48, f"FAIL: outer_radius={outer_r:.4f} > 6.48!"

    audit = {
        "version": "oath-ring-v03-modular",
        "blender": bpy.app.version_string,
        "front_archway_axis": "-Y",
        "modular_counts": {
            "columns_with_finials": 12,
            "hero_archway_with_lanterns": 1,
            "chairs_facing_inward": 11,
            "uniform_banners": 11,
            "ivy_clusters": len(ivy_placements),
            "canonical_merged_objects": 2,
        },
        "radial_clearances": {
            "R_table": [R_TABLE_IN, R_TABLE_OUT],
            "R_chair_center": R_CHAIR,
            "R_column_center": R_COL,
            "min_chair_r": round(min_chair_r, 4),
            "max_chair_r": round(max_chair_r, 4),
            "min_col_r": round(min_col_r, 4),
            "chair_table_gap": round(chair_table_gap, 4),
            "col_chair_clearance": round(col_chair_clearance, 4),
            "all_chairs_face_inward": min_facing_dot > 0.9999,
            "min_chair_inward_dot": round(min_facing_dot, 6),
        },
        "combined": {
            "triangles": a_tile["triangles"] + a_movie["triangles"],
            "vertices": a_tile["vertices"] + a_movie["vertices"],
            "loose_verts": a_tile["loose_verts"] + a_movie["loose_verts"],
            "bbox_min": [round(min(v.x for v in all_v), 4), round(min(v.y for v in all_v), 4), round(min(v.z for v in all_v), 4)],
            "bbox_max": [round(max(v.x for v in all_v), 4), round(max(v.y for v in all_v), 4), round(max(v.z for v in all_v), 4)],
            "z_min": round(min(v.z for v in all_v), 4),
            "outer_radius": round(outer_r, 4),
            "fits_civ6_hex_apothem_le_6_48": outer_r <= 6.48,
        },
        "TSOD_OathRingTile": a_tile,
        "TSOD_OathRingMovie": a_movie,
    }
    (ROOT / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print("  [AUDIT COMBINED]:", json.dumps(audit["combined"]))
    print("  [AUDIT TILE]    :", json.dumps(a_tile))
    print("  [AUDIT MOVIE]   :", json.dumps(a_movie))

    # Remove unused raw imported 4K glTF images so .blend & .glb pack ONLY our calibrated 2K textures!
    for im in list(bpy.data.images):
        if im.users == 0:
            bpy.data.images.remove(im)

    # Save clean editable .blend & canonical LOD0 .glb BEFORE adding temporary render lights/terrain!
    blend_path = ROOT / "oath-ring-v03-final.blend"
    glb_out = ROOT / "oath-ring-v03-lod0.glb"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
    bpy.ops.object.select_all(action="DESELECT")
    obj_tile.select_set(True)
    obj_movie.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb_out),
        export_format="GLB",
        use_selection=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_yup=True,
    )
    print(f"  Saved {blend_path.name} & {glb_out.name}")

    # -------------------------------------------------------------------------
    # 10) Render 6-Panel Showcase Board Views in Blender 5.3 (BLENDER_EEVEE)
    # -------------------------------------------------------------------------
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 840
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.08

    world = bpy.data.worlds.new("Civ6DaylightV03")
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.64, 0.78, 0.94, 1.0)
    bg.inputs[1].default_value = 0.92
    scene.world = world

    def add_sun(name, energy, color, rot_deg, angle_deg=2.4):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(angle_deg)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lo)
        return lo

    add_sun("KeySun", 3.9, (1.00, 0.95, 0.84), (44, 12, -38), angle_deg=2.2)
    add_sun("SkyFill", 1.30, (0.72, 0.86, 1.00), (60, 0, 145), angle_deg=10.0)
    add_sun("WarmRim", 0.85, (1.00, 0.92, 0.78), (34, 0, 215), angle_deg=5.0)

    # Sunlit Civ VI meadow terrain ground disc + subtle hex grid
    bpy.ops.mesh.primitive_circle_add(vertices=96, radius=135.0, fill_type="NGON", location=(0.0, 0.0, -0.015))
    ground = bpy.context.active_object
    ground.name = "Civ6TerrainGround"
    gmat = bpy.data.materials.new("Civ6TerrainMat")
    gnt = gmat.node_tree
    gnt.nodes.clear()
    gout = gnt.nodes.new("ShaderNodeOutputMaterial")
    gbsdf = gnt.nodes.new("ShaderNodeBsdfPrincipled")
    gbsdf.inputs["Roughness"].default_value = 0.88
    gbsdf.inputs["Metallic"].default_value = 0.0
    gnt.links.new(gbsdf.outputs["BSDF"], gout.inputs["Surface"])

    tc = gnt.nodes.new("ShaderNodeTexCoord")
    n1 = gnt.nodes.new("ShaderNodeTexNoise")
    n1.inputs["Scale"].default_value = 0.14
    n1.inputs["Detail"].default_value = 5.0
    gnt.links.new(tc.outputs["Object"], n1.inputs["Vector"])
    ramp = gnt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = (0.11, 0.20, 0.06, 1.0)
    em = ramp.color_ramp.elements.new(0.55)
    em.color = (0.19, 0.29, 0.09, 1.0)
    ramp.color_ramp.elements[2].position = 0.82
    ramp.color_ramp.elements[2].color = (0.29, 0.36, 0.14, 1.0)
    gnt.links.new(n1.outputs["Fac"], ramp.inputs["Fac"])
    gnt.links.new(ramp.outputs["Color"], gbsdf.inputs["Base Color"])
    ground.data.materials.append(gmat)

    hex_r = 6.48 / math.cos(math.radians(30))
    hex_bm = bmesh.new()
    hex_centers = [(0.0, 0.0)]
    for ring in (1, 2):
        for q in range(-ring, ring + 1):
            for r_ax in range(-ring, ring + 1):
                if max(abs(q), abs(r_ax), abs(-q - r_ax)) == ring:
                    hex_centers.append((hex_r * 1.5 * q, hex_r * math.sqrt(3.0) * (r_ax + q * 0.5)))
    for hcx, hcy in hex_centers:
        for i in range(6):
            a0, a1 = math.radians(60 * i), math.radians(60 * (i + 1))
            p0 = Vector((hcx + hex_r * math.cos(a0), hcy + hex_r * math.sin(a0), 0.008))
            p1 = Vector((hcx + hex_r * math.cos(a1), hcy + hex_r * math.sin(a1), 0.008))
            d_v = (p1 - p0).normalized()
            perp = Vector((-d_v.y, d_v.x, 0.0)) * 0.045
            try:
                hex_bm.faces.new([hex_bm.verts.new(p0 - perp), hex_bm.verts.new(p0 + perp), hex_bm.verts.new(p1 + perp), hex_bm.verts.new(p1 - perp)])
            except ValueError:
                pass
    hex_mesh = bpy.data.meshes.new("Civ6HexGrid")
    hex_bm.to_mesh(hex_mesh)
    hex_bm.free()
    hex_obj = bpy.data.objects.new("Civ6HexGrid", hex_mesh)
    scene.collection.objects.link(hex_obj)
    hmat = bpy.data.materials.new("Civ6HexMat")
    hbsdf = hmat.node_tree.nodes["Principled BSDF"]
    hbsdf.inputs["Base Color"].default_value = (0.76, 0.72, 0.56, 1.0)
    hbsdf.inputs["Alpha"].default_value = 0.24
    hex_obj.data.materials.append(hmat)

    cam_d = bpy.data.cameras.new("RenderCam")
    cam_d.sensor_width = 36.0
    cam_d.clip_end = 500.0
    cam = bpy.data.objects.new("RenderCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def aim_render(fname, loc, look_at, lens=44.0, ortho=False, ortho_scale=15.0):
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(look_at) - cam.location).to_track_quat("-Z", "Y").to_euler()
        if ortho:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = ortho_scale
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lens
        scene.render.filepath = str(RENDER_DIR / fname)
        bpy.ops.render.render(write_still=True)

    # Panel 1: Hero Close-Up (Archway, Inward Chairs & Clear Walkway)
    # Elevated 3/4 from South-East looking across front archway, twin jade lanterns, foreground inward-facing chairs
    # with wide walkway gap before columns, unbroken glowing rune table, sky-blue pool, and 5 Loren P5 back banners!
    aim_render("p1_hero_closeup.png", (7.6, -12.4, 6.2), (-0.2, -0.3, 1.35), lens=40.0)

    # Panel 2: Opposite Colonnade Close-Up (All 11 Uniform Banners & Loren P5 Center + Foreground Bays!)
    # Low-mid dramatic angle from North-West looking across Cecil/Silver/Flame banners AND across to the front bays flanking archway!
    aim_render("p2_opposite_banners.png", (-7.6, 10.6, 5.9), (0.0, -0.5, 1.30), lens=42.0)

    # Panel 3: Top-Down Architectural Layout Proof (Textured Lit Ortho — proves concentric circles & 360° chair gap!)
    cam.location = Vector((0.0, 0.0, 26.0))
    cam.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 20.4
    scene.render.filepath = str(RENDER_DIR / "p3_topdown_layout.png")
    bpy.ops.render.render(write_still=True)

    # Panel 5: Standard Civ VI Mid-Zoom (42° Pitch, ~42% frame height)
    H_W = audit["combined"]["bbox_max"][2]
    sensor_h = 36.0 * (840.0 / 1280.0)
    th = math.radians(42.0)
    az = math.radians(-62.0)
    proj_h = 2.0 * outer_r * math.sin(th) + H_W * math.cos(th)
    dist5 = proj_h / (2.0 * 0.43 * (0.5 * sensor_h / 50.0))
    look5 = Vector((0.0, 0.0, H_W * 0.30))
    loc5 = look5 + Vector((dist5 * math.cos(th) * math.cos(az), dist5 * math.cos(th) * math.sin(az), dist5 * math.sin(th)))
    aim_render("p5_civ6_midzoom.png", loc5, look5, lens=50.0)

    # Measure midzoom screen projection
    bpy.context.view_layer.update()
    us_p, vs_p = [], []
    for o in (obj_tile, obj_movie):
        for v in o.data.vertices:
            ndc = world_to_camera_view(scene, cam, v.co)
            us_p.append(ndc.x)
            vs_p.append(ndc.y)
    audit["midzoom_height_pct"] = round((max(vs_p) - min(vs_p)) * 100.0, 1)
    (ROOT / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    # Panel 6: 2-Group Split Proof (Tile=SlateBlue vs Movie=Gold) on clean dark studio backdrop
    ground.hide_render = True
    hex_obj.hide_render = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    bg.inputs[0].default_value = (0.12, 0.15, 0.19, 1.0)
    bg.inputs[1].default_value = 1.0

    def flat_seg(name, rgba):
        sm = bpy.data.materials.new(name)
        bs = sm.node_tree.nodes["Principled BSDF"]
        bs.inputs["Base Color"].default_value = rgba
        bs.inputs["Roughness"].default_value = 0.78
        bs.inputs["Metallic"].default_value = 0.0
        return sm

    obj_tile.data.materials.clear()
    obj_tile.data.materials.append(flat_seg("SegTileSlateBlue", (0.24, 0.44, 0.74, 1.0)))
    obj_movie.data.materials.clear()
    obj_movie.data.materials.append(flat_seg("SegMovieGold", (0.95, 0.75, 0.16, 1.0)))

    aim_render("p6_split_proof.png", (9.2, -12.6, 10.2), (0.0, 0.0, 1.1), lens=44.0)
    print("  Rendered all 5 Wonder EEVEE panels + 4 calibrated Kit previews!")


# =============================================================================
# STAGE 3: STITCH 6-PANEL MODULAR SHOWCASE BOARD (v08_oath_ring_v03_modular_board.jpg)
# =============================================================================

def stitch_showcase_board():
    from PIL import Image, ImageDraw, ImageFont

    audit = json.loads((ROOT / "audit.json").read_text(encoding="utf-8"))

    def load_font(sz: int):
        for fp in (paths.win_font("msyhbd.ttc"), paths.win_font("msyh.ttc"), paths.win_font("arialbd.ttf")):
            if Path(fp).exists():
                return ImageFont.truetype(fp, sz)
        return ImageFont.load_default()

    f_title = load_font(36)
    f_sub = load_font(20)
    f_lbl = load_font(21)
    f_badge = load_font(17)
    f_tiny = load_font(15)

    p1 = Image.open(RENDER_DIR / "p1_hero_closeup.png").convert("RGB")
    p2 = Image.open(RENDER_DIR / "p2_opposite_banners.png").convert("RGB")
    p3 = Image.open(RENDER_DIR / "p3_topdown_layout.png").convert("RGB")
    p5 = Image.open(RENDER_DIR / "p5_civ6_midzoom.png").convert("RGB")
    p6 = Image.open(RENDER_DIR / "p6_split_proof.png").convert("RGB")

    # Build Panel 4: Modular Kit Strip (4 Tripo H3.5 Hero Parts + 11-Banner PBR Atlas!) on 1280x840 canvas
    p4 = Image.new("RGB", (1280, 840), (20, 24, 32))
    d4 = ImageDraw.Draw(p4)
    # Left 2x2 grid: 4 calibrated Tripo H3.5 Hero Parts (each 300x360 card)
    kit_cards = [
        ("part_column", "kit_column_calibrated.png", "1. Tripo Column + Finial (×12)"),
        ("part_archway", "kit_archway_calibrated.png", "2. Tripo Archway + Lanterns (×1)"),
        ("part_chair", "kit_chair_calibrated.png", "3. Tripo Council Chair (×11)"),
        ("part_ivy", "kit_ivy_calibrated.png", "4. Tripo Ivy Cluster (×8, bar stripped)"),
    ]
    cw, ch = 295, 380
    for idx_k, (_, fn, cap) in enumerate(kit_cards):
        ci, ri = idx_k % 2, idx_k // 2
        x0 = 20 + ci * (cw + 16)
        y0 = 26 + ri * (ch + 16)
        d4.rectangle([x0, y0, x0 + cw, y0 + ch], fill=(28, 33, 44), outline=(72, 86, 110), width=2)
        im_k = Image.open(PARTS_DIR / fn).convert("RGB").resize((cw - 16, cw - 16), Image.Resampling.LANCZOS)
        p4.paste(im_k, (x0 + 8, y0 + 8))
        d4.text((x0 + 12, y0 + cw + 14), cap, fill=(232, 238, 248), font=f_tiny)

    # Right side: High-res 11-Banner PBR Atlas preview (596 x 596) + legend
    ax0, ay0 = 656, 26
    aw = 600
    d4.rectangle([ax0, ay0, ax0 + aw, 804], fill=(28, 33, 44), outline=(218, 178, 86), width=2)
    atlas_im = Image.open(TEX_DIR / "OathRing_Banners_BaseColor.png").convert("RGB").resize((aw - 24, aw - 24), Image.Resampling.LANCZOS)
    p4.paste(atlas_im, (ax0 + 12, ay0 + 12))
    d4.text((ax0 + 16, ay0 + aw + 4), "5. Custom 2048² 11-Banner PBR Atlas (All 11 Inter-Column Bays)", fill=(255, 224, 128), font=f_badge)
    d4.text((ax0 + 16, ay0 + aw + 32), "Center Back 5 (+Y): Flame · Typhon · Cecil (+Y) · Silver · Io", fill=(208, 224, 244), font=f_tiny)
    d4.text((ax0 + 16, ay0 + aw + 56), "Flanking 6 (West/East): Scales · Flame · Chequy · Eagle · 3 Crowns · Lions", fill=(182, 198, 220), font=f_tiny)
    d4.text((ax0 + 16, ay0 + aw + 84), "Uniform 1:2.0 sculpted double-sided drape · Cloth Rgh=0.78 · Gold Met=0.65", fill=(156, 176, 200), font=f_tiny)

    # Annotate Panel 3 (Top-Down Layout Proof) with clear -Y Front Archway arrow & radial clearance metrics!
    d3 = ImageDraw.Draw(p3)
    rc = audit["radial_clearances"]
    d3.rectangle([16, 16, 502, 114], fill=(18, 22, 30), outline=(92, 185, 140), width=2)
    d3.text((28, 24), f"Concentric Proof | 12 Cols · 11 Inward Chairs · 11 Banners", fill=(165, 242, 196), font=f_tiny)
    d3.text((28, 50), f"Walkway Gap = {rc['col_chair_clearance']:.3f}m (>=0.35m) | Table Gap = {rc['chair_table_gap']:.3f}m", fill=(235, 242, 248), font=f_tiny)
    d3.text((28, 76), f"All 11 Chairs Inward (dot={rc['min_chair_inward_dot']:.4f}) | Cecil dead center +Y", fill=(200, 220, 242), font=f_tiny)
    # +Y Cecil label at top & -Y Front Archway arrow at bottom
    d3.rectangle([p3.width // 2 - 110, 14, p3.width // 2 + 110, 44], fill=(18, 26, 42), outline=(120, 190, 255), width=2)
    d3.text((p3.width // 2 - 96, 19), "+Y Back Center (Cecil)", fill=(165, 222, 255), font=f_tiny)
    ax, ay = p3.width // 2, p3.height - 34
    d3.line([(ax, ay - 30), (ax, ay)], fill=(255, 224, 110), width=4)
    d3.polygon([(ax, ay + 12), (ax - 10, ay - 4), (ax + 10, ay - 4)], fill=(255, 224, 110))
    d3.rectangle([ax + 16, ay - 18, ax + 245, ay + 10], fill=(18, 22, 30), outline=(255, 224, 110), width=1)
    d3.text((ax + 24, ay - 13), "Front Archway -> -Y", fill=(255, 232, 140), font=f_tiny)

    # Annotate Panel 5 (Mid-Zoom)
    d5 = ImageDraw.Draw(p5)
    lbl5 = f"Civ VI Mid-Zoom 42° Pitch | Wonder = {audit.get('midzoom_height_pct', 42.0):.1f}% Frame H | R={audit['combined']['outer_radius']:.2f}<=6.48"
    w5 = int(d5.textbbox((0, 0), lbl5, font=f_tiny)[2]) + 24
    d5.rectangle([16, p5.height - 46, 16 + w5, p5.height - 14], fill=(18, 22, 28), outline=(80, 96, 115), width=1)
    d5.text((28, p5.height - 40), lbl5, fill=(235, 242, 248), font=f_tiny)

    # Annotate Panel 6 (2-Group Split Proof + Audit Metrics)
    d6 = ImageDraw.Draw(p6)
    d6.rectangle([18, 18, 520, 178], fill=(22, 26, 34), outline=(105, 122, 152), width=2)
    d6.rectangle([32, 32, 56, 52], fill=(61, 112, 189))
    d6.text((66, 30), f"TSOD_OathRingTile ({audit['TSOD_OathRingTile']['triangles']:,} tris)", fill=(225, 238, 255), font=f_badge)
    d6.rectangle([32, 62, 56, 82], fill=(242, 191, 41))
    d6.text((66, 60), f"TSOD_OathRingMovie ({audit['TSOD_OathRingMovie']['triangles']:,} tris | 0 open edges!)", fill=(255, 234, 152), font=f_badge)
    d6.text((32, 96), f"Total: {audit['combined']['triangles']:,} tris | Loose Verts: {audit['combined']['loose_verts']}", fill=(185, 205, 228), font=f_tiny)
    d6.text((32, 122), f"Z_min={audit['combined']['z_min']:.4f} | Outer R={audit['combined']['outer_radius']:.3f} (<=6.48 PASS)", fill=(165, 238, 190), font=f_tiny)
    d6.text((32, 148), f"12 Cols · 11 Inward Chairs (gap {rc['col_chair_clearance']:.2f}m) · 11 Uniform Banners", fill=(220, 212, 255), font=f_tiny)

    # Assemble crisp 3x2 Showcase Board
    pw, ph = 960, 630
    pad = 22
    header_h = 88
    lbl_h = 42
    bw = pad * 4 + pw * 3
    bh = header_h + pad + (lbl_h + ph + pad) * 2

    board = Image.new("RGB", (bw, bh), (14, 17, 23))
    draw = ImageDraw.Draw(board)
    draw.text(
        (pad, 14),
        "誓约石环 v03 (Oath Ring Modular) — Tripo H3.5 独立精雕部件 + 精密同心石环 + 11面统一高精联盟旗帜",
        fill=(246, 240, 228),
        font=f_title,
    )
    draw.text(
        (pad, 58),
        f"Total {audit['combined']['triangles']:,} Tris | 2 Canonical Groups (Tile + Movie, 0 Movie Boundary Edges) | R={audit['combined']['outer_radius']:.2f}<=6.48 | 11 Chairs Strictly Inward (Gap {rc['col_chair_clearance']:.2f}m) | 11 Uniform Banners",
        fill=(168, 184, 204),
        font=f_sub,
    )

    panels = [
        (p1, "1. Hero Close-Up (Archway, Inward Chairs & Clear Walkway)", (255, 218, 122)),
        (p2, "2. Opposite Colonnade Close-Up (All 11 Uniform Banners & Loren P5)", (148, 214, 255)),
        (p3, "3. Top-Down Architectural Layout Proof (360° Clear Chair Walkway)", (152, 232, 176)),
        (p4, "4. Modular Kit Strip (4 Tripo H3.5 Hero Parts + 11-Banner PBR Atlas)", (246, 188, 142)),
        (p5, "5. Standard Civ VI Mid-Zoom (42° Pitch Gameplay View)", (176, 228, 245)),
        (p6, "6. 2-Group Split Proof (Tile=SlateBlue vs Movie=Gold) + Audit", (212, 184, 255)),
    ]

    for idx, (im, label, accent) in enumerate(panels):
        col_i = idx % 3
        row_i = idx // 3
        x = pad + col_i * (pw + pad)
        y_lbl = header_h + pad + row_i * (lbl_h + ph + pad)
        y_img = y_lbl + lbl_h
        draw.rectangle([x, y_lbl, x + pw, y_lbl + lbl_h - 4], fill=(26, 31, 40))
        draw.rectangle([x, y_lbl, x + 6, y_lbl + lbl_h - 4], fill=accent)
        draw.text((x + 14, y_lbl + 7), label, fill=accent, font=f_lbl)
        board.paste(im.resize((pw, ph), Image.Resampling.LANCZOS), (x, y_img))
        draw.rectangle([x, y_img, x + pw - 1, y_img + ph - 1], outline=(56, 66, 84), width=1)

    BOARD_PATH.parent.mkdir(parents=True, exist_ok=True)
    board.save(BOARD_PATH, quality=94)
    print(f"[Stage 3] Saved 6-panel showcase board -> {BOARD_PATH} ({board.size})")


def main():
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else argv[1:]
    parser = argparse.ArgumentParser()
    parser.add_argument("--stage", choices=["all", "calibrate", "blender", "board"], default="all")
    args = parser.parse_args(argv)

    if args.stage == "calibrate":
        run_calibrate()
    elif args.stage == "blender":
        run_blender_assemble()
    elif args.stage == "board":
        stitch_showcase_board()
    else:
        run_calibrate()
        cmd = [str(BLENDER_EXE), "--background", "--python", str(Path(__file__).resolve()), "--", "--stage", "blender"]
        print("[Stage 2] Launching Blender 5.3:", " ".join(cmd))
        subprocess.run(cmd, check=True)
        stitch_showcase_board()
        print("OATH RING V03 MODULAR ASSEMBLY COMPLETE!")


if __name__ == "__main__":
    main()
