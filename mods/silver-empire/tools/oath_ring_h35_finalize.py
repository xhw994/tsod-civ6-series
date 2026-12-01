"""Oath Ring (誓约石环) Tripo H3.5 Direct Finalization, 2K PBR De-Washout & 4-Distance LOD Showcase.

Usage (runs all 3 stages end-to-end cleanly via system Python + Blender 5.3):
    python mods/silver-empire/tools/oath_ring_h35_finalize.py

Stages:
  1) calibrate : Extracts 4K PBR maps from oath-ring-v4-h35-retopo15k-seg.glb, dilates UV gutters
                 at 4K BEFORE 2K LANCZOS resize, repairs corrupted normal texels (B < 0.58),
                 calibrates sunlit stone/gold/ivy/pool/lantern/rune PBR while preserving all 7
                 native Tripo H3.5 banner textures 100% untouched.
  2) blender   : Invokes Blender 5.3 to normalize to Civ VI canonical coordinates (front archway
                 facing -Y, centered at (0,0), Z_min=0.0000, outer radius ~6.25 <= 6.48), split
                 into canonical TSOD_OathRingMovie (central stepped marble dais + spring pool)
                 and TSOD_OathRingTile (outer ring, 12 columns, 360 deg beam, ivy, banners, chairs,
                 rune table, archway & lanterns), save .blend + LOD0 .glb + audit.json, and render
                 the 4 BLENDER_EEVEE distance & segmentation proof panels.
  3) board     : Stitches the 4-panel Multi-Distance LOD & Segmentation Board with 1:1 crop inset
                 on Panel 3 (Far Strategic Map Zoom) and directional/split annotations on Panel 4.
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


ROOT = Path(__file__).resolve().parents[1] / 'models/oath-ring/redesign-v02/tripo-h35'
SRC_GLB = ROOT / "oath-ring-v4-h35-retopo15k-seg.glb"
TEX_DIR = ROOT / "textures"
RENDER_DIR = ROOT / "renders"
BOARD_PATH = paths.home() / ".gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v07_oath_ring_h35_distance_board.jpg"
BLENDER_EXE = paths.blender()

# Verified 7 segmented hanging banner part indices from Tripo H3.5 (preserved 100% untouched!)
BANNER_PART_IDS = {7, 8, 11, 17, 21, 26, 29}
# Verified radial split boundary (in raw Tripo units) cleanly separating stepped marble dais + spring pool
# (outer bottom step ends at r=0.215; council rune table starts at r=0.238)
R_DAIS_SPLIT_RAW = 0.217
Z_DAIS_MAX_RAW = 0.048
TARGET_OUTER_RADIUS = 6.25  # Civ VI hex apothem canonical cap <= 6.48


# =============================================================================
# STAGE 1: 2K PBR DE-WASHOUT CALIBRATION (System Python: numpy + PIL)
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


def read_accessor(gltf, bin_data, acc_idx: int):
    import numpy as np
    acc = gltf["accessors"][acc_idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    offset = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    count = acc["count"]
    ctype = {
        5120: np.int8,
        5121: np.uint8,
        5122: np.int16,
        5123: np.uint16,
        5125: np.uint32,
        5126: np.float32,
    }[acc["componentType"]]
    ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
    arr = np.frombuffer(bin_data, dtype=ctype, count=count * ncomp, offset=offset)
    return arr.reshape((count, ncomp)) if ncomp > 1 else arr


def dilate_rgb(arr, valid, iters: int = 8):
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


def dilate_aux_maps(part_map, pos_map, norm_map, iters: int = 6):
    import numpy as np
    pm = part_map.copy()
    pos = pos_map.copy()
    nrm = norm_map.copy()
    for _ in range(iters):
        need = pm < 0
        if not need.any():
            break
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            s_pm = np.roll(np.roll(pm, dy, axis=0), dx, axis=1)
            s_pos = np.roll(np.roll(pos, dy, axis=0), dx, axis=1)
            s_nrm = np.roll(np.roll(nrm, dy, axis=0), dx, axis=1)
            if dy == 1:
                s_pm[0, :] = -1
            elif dy == -1:
                s_pm[-1, :] = -1
            if dx == 1:
                s_pm[:, 0] = -1
            elif dx == -1:
                s_pm[:, -1] = -1
            fill = (pm < 0) & (s_pm >= 0)
            pm[fill] = s_pm[fill]
            pos[fill] = s_pos[fill]
            nrm[fill] = s_nrm[fill]
    return pm, pos, nrm


def rasterize_3d_to_uv(gltf, bin_data, size: int = 2048):
    import numpy as np
    part_map = np.full((size, size), -1, dtype=np.int16)
    pos_map = np.zeros((size, size, 3), dtype=np.float32)
    nrm_map = np.zeros((size, size, 3), dtype=np.float32)

    for node in gltf["nodes"]:
        if "mesh" not in node:
            continue
        name = node.get("name", "")
        pnum = int(name.split("_")[-1]) if name.startswith("tripo_part_") else node["mesh"]
        prim = gltf["meshes"][node["mesh"]]["primitives"][0]
        raw_pos = read_accessor(gltf, bin_data, prim["attributes"]["POSITION"]).astype(np.float32)
        pos = np.stack([raw_pos[:, 0], -raw_pos[:, 2], raw_pos[:, 1]], axis=-1)
        uv = read_accessor(gltf, bin_data, prim["attributes"]["TEXCOORD_0"]).astype(np.float32)
        idx = read_accessor(gltf, bin_data, prim["indices"]).reshape(-1, 3)

        uv_px = np.stack([uv[:, 0] * (size - 1), uv[:, 1] * (size - 1)], axis=-1)
        for tri in idx:
            pts = uv_px[tri]
            x0 = max(0, int(np.floor(pts[:, 0].min())))
            x1 = min(size - 1, int(np.ceil(pts[:, 0].max())))
            y0 = max(0, int(np.floor(pts[:, 1].min())))
            y1 = min(size - 1, int(np.ceil(pts[:, 1].max())))
            if x1 < x0 or y1 < y0:
                continue
            ax, ay = pts[0]
            bx, by = pts[1]
            cx, cy = pts[2]
            denom = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
            if abs(denom) < 1e-8:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1, dtype=np.float32), np.arange(y0, y1 + 1, dtype=np.float32))
            w1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / denom
            w2 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / denom
            w3 = 1.0 - w1 - w2
            inside = (w1 >= -2e-3) & (w2 >= -2e-3) & (w3 >= -2e-3)
            if not inside.any():
                continue

            p0, p1, p2 = pos[tri[0]], pos[tri[1]], pos[tri[2]]
            fn = np.cross(p1 - p0, p2 - p0)
            fn_len = float(np.linalg.norm(fn))
            fn = fn / fn_len if fn_len > 1e-9 else np.array([0.0, 0.0, 1.0], dtype=np.float32)

            sub_pm = part_map[y0 : y1 + 1, x0 : x1 + 1]
            sub_pos = pos_map[y0 : y1 + 1, x0 : x1 + 1]
            sub_nrm = nrm_map[y0 : y1 + 1, x0 : x1 + 1]
            w1i, w2i, w3i = w1[inside], w2[inside], w3[inside]
            sub_pm[inside] = pnum
            sub_pos[inside] = w1i[:, None] * p0 + w2i[:, None] * p1 + w3i[:, None] * p2
            sub_nrm[inside] = fn

    valid_geo = part_map >= 0
    zmin = float(pos_map[..., 2][valid_geo].min())
    pos_map[..., 2][valid_geo] -= zmin
    print(f"Rasterized 3D->UV at {size}x{size}: geo_cov={valid_geo.mean()*100:.1f}%, z_offset={zmin:.4f}")
    return part_map, pos_map, nrm_map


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


def sobel_normal(luma, strength: float = 1.0):
    import numpy as np
    p = np.pad(luma, 1, mode="edge")
    gx = ((p[:-2, 2:] + 2 * p[1:-1, 2:] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[1:-1, :-2] + p[2:, :-2])) * 0.25
    gy = ((p[2:, :-2] + 2 * p[2:, 1:-1] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[:-2, 1:-1] + p[:-2, 2:])) * 0.25
    nx = -gx * strength
    ny = gy * strength
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([nx * inv, ny * inv, nz * inv], axis=-1)


def calibrate_pbr_2k():
    import numpy as np
    from PIL import Image

    TEX_DIR.mkdir(parents=True, exist_ok=True)
    print(f"[Stage 1] Calibrating 2K PBR from {SRC_GLB.name} ...")
    gltf, bin_data = parse_glb(SRC_GLB)
    mat = gltf["materials"][0]
    bc_src = gltf["textures"][mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    nrm_src = gltf["textures"][mat["normalTexture"]["index"]]["source"]

    def load_img(img_idx):
        bv = gltf["bufferViews"][gltf["images"][img_idx]["bufferView"]]
        s = bv.get("byteOffset", 0)
        return Image.open(BytesIO(bin_data[s : s + bv["byteLength"]])).convert("RGB")

    bc4k = np.asarray(load_img(bc_src), dtype=np.float32) / 255.0
    nrm4k = np.asarray(load_img(nrm_src), dtype=np.float32) / 255.0

    # 1) Dilate black (0,0,0) UV gutter pixels AT 4K BEFORE 2K LANCZOS resize!
    valid_bc4k = bc4k.max(axis=-1) > 0.03
    valid_nrm4k = nrm4k.max(axis=-1) > 0.03
    bad_nrm = valid_nrm4k & ((nrm4k[..., 2] < 0.58) | (nrm4k[..., 0] > 0.96) | (nrm4k[..., 1] > 0.96))
    print(f"  4K coverage: BC={valid_bc4k.mean()*100:.1f}%, NRM={valid_nrm4k.mean()*100:.1f}%, repaired_bad_nrm={bad_nrm.sum()/max(valid_nrm4k.sum(),1)*100:.2f}%")

    nrm4k_clean = nrm4k.copy()
    nrm4k_clean[bad_nrm] = np.array([0.5, 0.5, 1.0], dtype=np.float32)
    nrm4k_dil = dilate_rgb(nrm4k_clean, valid_nrm4k, iters=10)
    bc4k_dil = dilate_rgb(bc4k, valid_bc4k, iters=10)

    S = 2048
    bc = np.asarray(
        Image.fromarray(np.clip(bc4k_dil * 255.0, 0, 255).astype(np.uint8), "RGB").resize((S, S), Image.Resampling.LANCZOS),
        dtype=np.float32,
    ) / 255.0
    nrm_base = np.asarray(
        Image.fromarray(np.clip(nrm4k_dil * 255.0, 0, 255).astype(np.uint8), "RGB").resize((S, S), Image.Resampling.LANCZOS),
        dtype=np.float32,
    ) / 255.0

    # 2) Exact 2048x2048 3D-to-UV rasterization for clean semantic masks
    part_raw, pos_raw, fnrm_raw = rasterize_3d_to_uv(gltf, bin_data, size=S)
    valid_geo = part_raw >= 0
    pm, pos, fnrm = dilate_aux_maps(part_raw, pos_raw, fnrm_raw, iters=6)
    wx, wy, wz = pos[..., 0], pos[..., 1], pos[..., 2]
    rad = np.hypot(wx, wy)
    nz = fnrm[..., 2]

    h, s, v = rgb_to_hsv(bc)
    luma = 0.299 * bc[..., 0] + 0.587 * bc[..., 1] + 0.114 * bc[..., 2]
    luma_blur = blur_f32(luma, radius=5.0)
    local_hi = luma - luma_blur

    # =========================================================================
    # SEMANTIC MATERIAL MASKS (Preserve banners 100% untouched!)
    # =========================================================================

    # A) 7 Native Hanging Banners — 100% untouched BaseColor, matte woven fabric!
    banner_mask = np.isin(pm, list(BANNER_PART_IDS)).astype(np.float32)

    # B) Central Sky-Reflecting Round Spring Pool (r <= 0.102, z <= 0.032, blue-cyan water)
    pool_raw = (
        (rad <= 0.102)
        & (wz >= 0.015)
        & (wz <= 0.034)
        & (nz > 0.55)
        & (bc[..., 2] > bc[..., 0] * 1.03)
        & (h >= 0.48)
        & (h <= 0.66)
        & (s >= 0.06)
        & (banner_mask < 0.5)
    )
    pool_mask = pool_raw.astype(np.float32)

    # C) Green Botanicals: Outer Grass Rim + Climbing Ivy Vines (Metallic = 0.00 strictly!)
    # Exclude banners strictly!
    green_hsv = (
        (h >= 0.15)
        & (h <= 0.40)
        & (s >= 0.16)
        & (v >= 0.10)
        & (bc[..., 1] > bc[..., 0] * 1.01)
        & (bc[..., 1] > bc[..., 2] * 1.18)
    )
    # Lantern glass sits at wy < -0.32, rad in [0.34, 0.45], wz in [0.02, 0.145], high brightness yellow-green
    lantern_zone = (wy < -0.31) & (np.abs(wx) >= 0.055) & (np.abs(wx) <= 0.165) & (rad >= 0.34) & (rad <= 0.45) & (wz >= 0.025) & (wz <= 0.145)
    lantern_glow = lantern_zone & (h >= 0.16) & (h <= 0.45) & (s >= 0.14) & (v >= 0.50) & (bc[..., 1] >= bc[..., 0] * 0.96)

    # Council table pale mint-cyan glowing runes (r in [0.232, 0.315], z in [0.035, 0.058], flat top nz > 0.60)
    rune_zone = (rad >= 0.232) & (rad <= 0.315) & (wz >= 0.034) & (wz <= 0.058) & (nz > 0.55)
    table_rune_glow = rune_zone & (h >= 0.34) & (h <= 0.56) & (s >= 0.10) & (v >= 0.55) & (bc[..., 1] > bc[..., 0] * 1.03)

    emissive_raw = np.clip(lantern_glow.astype(np.float32) * 0.95 + table_rune_glow.astype(np.float32) * 0.72, 0.0, 1.0)

    botanical_raw = (
        green_hsv
        & (banner_mask < 0.5)
        & (~lantern_glow)
        & (~table_rune_glow)
        & ((rad >= 0.41) | (wz >= 0.065))
    )
    # Also catch darker shaded ivy leaves on top ring beam (z >= 0.10, greenish)
    dark_ivy = (wz >= 0.10) & (banner_mask < 0.5) & (bc[..., 1] > bc[..., 0] * 1.02) & (bc[..., 1] > bc[..., 2] * 1.15) & (v < 0.45)
    botanical_mask = (botanical_raw | dark_ivy).astype(np.float32)

    # D) Warm Sunlit Gold (ONLY 12 Crown Leaf Finials + Central Dais Inlaid Gold Rings + High-Sat Trim!)
    #    Keep warm cream stone on top ring beam (z<=0.212), columns, archway, and dais steps strictly matte stone!
    finial_gold = (wz >= 0.216) & (banner_mask < 0.5) & (botanical_mask < 0.5) & (h >= 0.065) & (h <= 0.145) & (s >= 0.22) & (v >= 0.30)
    dais_gold = (rad >= 0.095) & (rad <= 0.205) & (wz >= 0.025) & (nz > 0.65) & (h >= 0.075) & (h <= 0.135) & (s >= 0.27) & (v >= 0.42) & (pool_mask < 0.5)
    trim_gold = (
        (banner_mask < 0.5)
        & (botanical_mask < 0.5)
        & (pool_mask < 0.5)
        & (~lantern_glow)
        & (h >= 0.075)
        & (h <= 0.130)
        & (s >= 0.34)
        & (v >= 0.40)
    )
    gold_mask = (finial_gold | dais_gold | trim_gold).astype(np.float32)

    # E) Warm Sunlit Cream Stone / Carved Marble (all remaining architecture & base!)
    stone_mask = np.clip(
        1.0 - np.maximum.reduce([banner_mask, pool_mask, botanical_mask, gold_mask, emissive_raw]),
        0.0, 1.0,
    )

    pool_s = blur_f32(pool_mask, 0.8)
    bot_s = blur_f32(botanical_mask, 0.8)
    gold_s = blur_f32(gold_mask, 0.7)
    em_s = blur_f32(emissive_raw, 0.6)
    banner_s = banner_mask  # keep crisp exact boundary on banners!

    # =========================================================================
    # BASECOLOR CALIBRATION (De-Washout, Warm Civ VI Sunlit Palette, Banners 100% Untouched!)
    # =========================================================================
    out = bc.copy()

    # 1) Warm sunlit cream limestone / carved marble (remove chalky grey haze, enrich stone depth!)
    l_st = np.clip(luma, 0.0, 1.0)
    # Subtle S-curve contrast around midtone 0.62 to cure washout without blowing highlights
    st_r = np.clip((out[..., 0] - 0.58) * 1.12 + 0.605, 0.06, 0.94)
    st_g = np.clip((out[..., 1] - 0.58) * 1.10 + 0.575, 0.05, 0.89)
    st_b = np.clip((out[..., 2] - 0.58) * 1.08 + 0.515, 0.04, 0.81)
    # Gentle warm crevice darkening in flutes/steps/block seams
    crevice = np.clip((0.56 - l_st) / 0.34, 0.0, 1.0) * 0.12
    st_rgb = np.stack([
        np.clip(st_r * (1.0 - crevice * 0.90), 0.05, 0.94),
        np.clip(st_g * (1.0 - crevice * 1.00), 0.04, 0.89),
        np.clip(st_b * (1.0 - crevice * 1.10), 0.03, 0.81),
    ], axis=-1)
    sw = stone_mask[..., None]
    out = out * (1.0 - sw) + st_rgb * sw

    # 2) Warm Antique Sunlit Gold (crown finials, dais rings, archway trim)
    l_g = np.clip(luma * 1.08 + 0.04, 0.22, 0.92)
    gr, gg, gb = 0.92, 0.75, 0.36
    gl = 0.299 * gr + 0.587 * gg + 0.114 * gb
    gold_rgb = np.stack([
        np.clip(l_g * (gr / gl), 0.0, 0.96),
        np.clip(l_g * (gg / gl), 0.0, 0.82),
        np.clip(l_g * (gb / gl), 0.0, 0.48),
    ], axis=-1)
    gw = (gold_s * (1.0 - banner_s))[..., None]
    out = out * (1.0 - gw * 0.78) + gold_rgb * (gw * 0.78)

    # 3) Rich Sunlit Botanical Green (ivy vines + outer grass rim)
    l_b = np.clip(luma, 0.0, 1.0)
    bt = np.clip((l_b - 0.14) / 0.52, 0.0, 1.0)
    bot_rgb = np.stack([
        np.clip(0.16 + 0.30 * (bt ** 1.15), 0.08, 0.58),
        np.clip(0.28 + 0.34 * (bt ** 1.00), 0.16, 0.70),
        np.clip(0.06 + 0.14 * (bt ** 1.25), 0.04, 0.28),
    ], axis=-1)
    bw = (bot_s * (1.0 - banner_s))[..., None]
    out = out * (1.0 - bw * 0.72) + bot_rgb * (bw * 0.72)

    # 4) Sky-Reflecting Central Spring Pool (crisp luminous azure-cyan water, keeping internal lines!)
    p_luma = np.clip(luma * 1.06 + 0.03, 0.45, 0.96)
    pool_rgb = np.stack([
        np.clip(out[..., 0] * 0.76 + 0.10 * p_luma, 0.30, 0.84),
        np.clip(out[..., 1] * 0.98 + 0.12 * p_luma, 0.54, 0.95),
        np.clip(out[..., 2] * 1.08 + 0.14 * p_luma, 0.68, 0.99),
    ], axis=-1)
    pw = pool_s[..., None]
    out = out * (1.0 - pw * 0.75) + pool_rgb * (pw * 0.75)

    # 5) Preserve 7 Native Banners 100.0% UNTOUCHED verbatim from 4K-dilated->2K bc!
    bnw = banner_s[..., None]
    out = out * (1.0 - bnw) + bc * bnw

    # =========================================================================
    # METALLIC MAP (Stone <= 0.025, Ivy/Grass/Banners = 0.00, Gold ~ 0.76, Pool = 0.04)
    # =========================================================================
    metallic = np.full((S, S), 0.02, dtype=np.float32)  # cream stone/marble strictly <= 0.03!
    metallic = metallic * (1.0 - gold_s) + 0.76 * gold_s
    metallic = metallic * (1.0 - pool_s) + 0.04 * pool_s
    metallic = metallic * (1.0 - em_s) + 0.02 * em_s
    metallic = metallic * (1.0 - bot_s)        # green ivy & grass = 0.00!
    metallic = metallic * (1.0 - banner_s)     # banners = 0.00!
    metallic = np.clip(metallic, 0.0, 0.80)

    # =========================================================================
    # ROUGHNESS MAP (Pool 0.10-0.16, Gold ~0.30, Stone ~0.58, Banners ~0.76, Ivy/Grass ~0.82)
    # =========================================================================
    micro_var = np.clip(-local_hi * 0.40, -0.04, 0.04)
    roughness = np.full((S, S), 0.58, dtype=np.float32) + micro_var
    roughness = roughness * (1.0 - gold_s) + (0.30 + micro_var * 0.5) * gold_s
    roughness = roughness * (1.0 - pool_s) + (0.12 + np.clip(-local_hi * 0.2, -0.02, 0.03)) * pool_s
    roughness = roughness * (1.0 - bot_s) + (0.82 + micro_var * 0.5) * bot_s
    roughness = roughness * (1.0 - em_s) + 0.22 * em_s
    roughness = roughness * (1.0 - banner_s) + 0.76 * banner_s
    roughness = np.clip(roughness, 0.10, 0.88)

    # =========================================================================
    # EMISSION MAP (Subtle warm mint-gold lantern glow + council table runes)
    # =========================================================================
    em_lan = blur_f32(lantern_glow.astype(np.float32), 0.7) * 0.90
    em_run = blur_f32(table_rune_glow.astype(np.float32), 0.5) * 0.65
    emission = np.stack([
        np.clip(em_lan * 0.86 + em_run * 0.45, 0.0, 1.0),
        np.clip(em_lan * 0.98 + em_run * 0.95, 0.0, 1.0),
        np.clip(em_lan * 0.56 + em_run * 0.82, 0.0, 1.0),
    ], axis=-1)
    emission[emission.max(axis=-1) < 0.06] = 0.0

    # =========================================================================
    # NORMAL MAP (Sanitized Tripo Tangent Normal + Crisp Stone Relief + Calm Pool Surface)
    # =========================================================================
    n_vec = nrm_base * 2.0 - 1.0
    n_vec[..., 2] = np.maximum(n_vec[..., 2], 0.25)
    cal_luma = 0.299 * out[..., 0] + 0.587 * out[..., 1] + 0.114 * out[..., 2]
    h_vec = sobel_normal(cal_luma, strength=0.95)
    comb = np.stack([
        n_vec[..., 0] * 0.74 + h_vec[..., 0] * 0.36,
        n_vec[..., 1] * 0.74 + h_vec[..., 1] * 0.36,
        np.maximum(n_vec[..., 2] * 0.80 + h_vec[..., 2] * 0.20, 0.22),
    ], axis=-1)
    # Smooth central spring pool toward flat calm water mirror (80% flat!)
    flat_n = np.array([0.0, 0.0, 1.0], dtype=np.float32)
    comb = comb * (1.0 - pool_s[..., None] * 0.82) + flat_n * (pool_s[..., None] * 0.82)
    # Keep banners purely on sanitized Tripo normal (no extra sobel sharpening!)
    comb = comb * (1.0 - banner_s[..., None]) + n_vec * banner_s[..., None]
    comb_len = np.sqrt((comb * comb).sum(axis=-1, keepdims=True))
    comb = comb / np.maximum(comb_len, 1e-6)
    nrm_out = np.clip(comb * 0.5 + 0.5, 0.0, 1.0)

    # Save calibrated 2K PBR PNGs
    Image.fromarray(np.clip(out * 255.0, 0, 255).astype(np.uint8), "RGB").save(TEX_DIR / "OathRing_BaseColor.png", optimize=True)
    Image.fromarray(np.clip(nrm_out * 255.0, 0, 255).astype(np.uint8), "RGB").save(TEX_DIR / "OathRing_Normal.png", optimize=True)
    Image.fromarray(np.clip(metallic * 255.0, 0, 255).astype(np.uint8), "L").save(TEX_DIR / "OathRing_Metallic.png", optimize=True)
    Image.fromarray(np.clip(roughness * 255.0, 0, 255).astype(np.uint8), "L").save(TEX_DIR / "OathRing_Roughness.png", optimize=True)
    Image.fromarray(np.clip(emission * 255.0, 0, 255).astype(np.uint8), "RGB").save(TEX_DIR / "OathRing_Emission.png", optimize=True)

    stats = {
        "source_glb": str(SRC_GLB),
        "resolution": [S, S],
        "banners_preserved_untouched": True,
        "banner_part_ids": sorted(list(BANNER_PART_IDS)),
        "banner_max_basecolor_diff": float(np.abs(out[banner_s > 0.5] - bc[banner_s > 0.5]).max()) if (banner_s > 0.5).any() else 0.0,
        "zone_stats": {},
    }
    for zname, zm in [
        ("stone", valid_geo & (stone_mask > 0.7)),
        ("gold", valid_geo & (gold_mask > 0.7)),
        ("botanical", valid_geo & (botanical_mask > 0.7)),
        ("pool", valid_geo & (pool_mask > 0.7)),
        ("banners", valid_geo & (banner_mask > 0.5)),
    ]:
        if zm.any():
            stats["zone_stats"][zname] = {
                "pct": round(float(zm.mean() * 100.0), 2),
                "metallic_mean": round(float(metallic[zm].mean()), 4),
                "metallic_max": round(float(metallic[zm].max()), 4),
                "roughness_mean": round(float(roughness[zm].mean()), 4),
            }
            print(f"  Zone {zname:10s}: pct={zm.mean()*100:5.2f}% Met={metallic[zm].mean():.3f}(max {metallic[zm].max():.3f}) Rgh={roughness[zm].mean():.3f}")
    (TEX_DIR / "calibration_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    print(f"  Saved calibrated 2K PBR PNGs -> {TEX_DIR}")


# =============================================================================
# STAGE 2: BLENDER 5.3 DUAL-MESH FINALIZATION, AUDIT & 4-DISTANCE EEVEE RENDERS
# =============================================================================

def run_blender_finalize():
    import bmesh
    import bpy
    from mathutils import Euler, Matrix, Vector

    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SRC_GLB))

    src_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    segmented_part_count = len(src_meshes)
    print(f"[Stage 2] Imported {segmented_part_count} segmented mesh parts from {SRC_GLB.name}")

    # Apply world transforms and record archway azimuth before transform
    arch_center = None
    for o in src_meshes:
        if o.name == "tripo_part_3":
            pts = [o.matrix_world @ v.co for v in o.data.vertices]
            arch_center = sum(pts, Vector((0, 0, 0))) / len(pts)

    # Join all 97 parts temporarily to compute exact unified transform & weld segmentation cuts cleanly!
    bpy.ops.object.select_all(action="DESELECT")
    for o in src_meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
        o.select_set(True)
    bpy.context.view_layer.objects.active = src_meshes[0]
    bpy.ops.object.join()
    combined = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Remove leftover empty parent nodes from glTF import
    for o in list(bpy.context.scene.objects):
        if o != combined:
            bpy.data.objects.remove(o, do_unlink=True)

    # Compute centering, exact Z_min=0, orientation check, and uniform scale to outer_radius = 6.25
    verts_world = [v.co.copy() for v in combined.data.vertices]
    min_x = min(v.x for v in verts_world)
    max_x = max(v.x for v in verts_world)
    min_y = min(v.y for v in verts_world)
    max_y = max(v.y for v in verts_world)
    min_z = min(v.z for v in verts_world)
    cx = 0.5 * (min_x + max_x)
    cy = 0.5 * (min_y + max_y)

    # Check archway angle relative to (cx, cy) — verify it points -Y (-90 deg)
    arch_angle_deg = math.degrees(math.atan2(arch_center.y - cy, arch_center.x - cx)) if arch_center else -90.0
    # Fine Z-alignment so archway center sits dead on -Y (-90.0 deg)
    rot_z_fix = math.radians(-90.0 - arch_angle_deg)
    print(f"  Raw center=({cx:+.4f},{cy:+.4f}) Z_min={min_z:.4f} archway_angle={arch_angle_deg:.2f} deg -> rot_z_fix={math.degrees(rot_z_fix):+.2f} deg")

    # Apply centering + tiny rot_z_fix in bmesh, then measure exact outer radius, then scale uniformly!
    bm = bmesh.new()
    bm.from_mesh(combined.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)

    # Center XY, zero Z_min, align archway strictly to -Y
    rot_m = Matrix.Rotation(rot_z_fix, 4, "Z")
    for v in bm.verts:
        p = Vector((v.co.x - cx, v.co.y - cy, v.co.z - min_z))
        v.co = rot_m @ p

    r_max_raw = max(math.hypot(v.co.x, v.co.y) for v in bm.verts)
    scale_factor = TARGET_OUTER_RADIUS / r_max_raw
    for v in bm.verts:
        v.co *= scale_factor

    # Re-clamp Z_min to exact 0.0000
    zmin_after = min(v.co.z for v in bm.verts)
    for v in bm.verts:
        v.co.z -= zmin_after

    bm.normal_update()
    bm.to_mesh(combined.data)
    bm.free()
    combined.data.update()

    # Load & pack calibrated 2K PBR textures
    def load_tex(fname, cs):
        p = TEX_DIR / fname
        assert p.exists(), f"Missing calibrated texture: {p}"
        img = bpy.data.images.load(str(p), check_existing=True)
        img.name = fname[:-4]
        img.colorspace_settings.name = cs
        img.pack()
        return img

    imgs = {
        "BaseColor": load_tex("OathRing_BaseColor.png", "sRGB"),
        "Metallic": load_tex("OathRing_Metallic.png", "Non-Color"),
        "Roughness": load_tex("OathRing_Roughness.png", "Non-Color"),
        "Normal": load_tex("OathRing_Normal.png", "Non-Color"),
        "Emission": load_tex("OathRing_Emission.png", "sRGB"),
    }

    def build_pbr_mat(name):
        mat = bpy.data.materials.new(name=name)
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        out.location = (520, 0)
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.location = (180, 0)
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

        def tex_node(key, y):
            n = nt.nodes.new("ShaderNodeTexImage")
            n.image = imgs[key]
            n.location = (-380, y)
            return n

        nt.links.new(tex_node("BaseColor", 320).outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(tex_node("Metallic", 80).outputs["Color"], bsdf.inputs["Metallic"])
        nt.links.new(tex_node("Roughness", -160).outputs["Color"], bsdf.inputs["Roughness"])
        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.location = (-80, -400)
        nmap.inputs["Strength"].default_value = 0.65
        nt.links.new(tex_node("Normal", -400).outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
        nt.links.new(tex_node("Emission", -640).outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 0.90
        return mat

    mat_tile = build_pbr_mat("TSOD_OathRing_TileMat")
    mat_movie = build_pbr_mat("TSOD_OathRing_MovieMat")

    # Cleanly split combined mesh into TWO canonical Civ VI Wonder objects:
    #   - TSOD_OathRingMovie: central stepped circular marble dais + sky-reflecting spring pool
    #     (faces inside r_split_world = R_DAIS_SPLIT_RAW * scale_factor and z <= Z_DAIS_MAX_RAW * scale_factor)
    #   - TSOD_OathRingTile : outer stone base/grass rim, 12 fluted columns, 360 deg ring beam,
    #     gold finials, ivy, 7 banners, chairs, circular rune table, front archway & lanterns
    r_split_world = R_DAIS_SPLIT_RAW * scale_factor
    z_dais_max_world = Z_DAIS_MAX_RAW * scale_factor

    col = bpy.data.collections.new("TSOD_OathRing_LOD0")
    bpy.context.scene.collection.children.link(col)

    def extract_half(name, keep_movie: bool, mat):
        mesh = combined.data.copy()
        mesh.name = name
        bm_h = bmesh.new()
        bm_h.from_mesh(mesh)
        bm_h.faces.ensure_lookup_table()

        del_faces = []
        for f in bm_h.faces:
            c = f.calc_center_median()
            is_movie = (math.hypot(c.x, c.y) <= r_split_world) and (c.z <= z_dais_max_world)
            if is_movie != keep_movie:
                del_faces.append(f)
        bmesh.ops.delete(bm_h, geom=del_faces, context="FACES")

        # Remove any orphan vertices/edges left after face split
        orphan_verts = [v for v in bm_h.verts if not v.link_faces]
        if orphan_verts:
            bmesh.ops.delete(bm_h, geom=orphan_verts, context="VERTS")

        # Attempt clean rim closure along the circular radial split boundary (r ~ r_split_world)
        # so the split does not leave a visible open crack between top dais floor & bottom plate!
        bm_h.edges.ensure_lookup_table()
        uv_layer = bm_h.loops.layers.uv.active
        rim_edges = []
        for e in bm_h.edges:
            if len(e.link_faces) == 1:
                mid = 0.5 * (e.verts[0].co + e.verts[1].co)
                if abs(math.hypot(mid.x, mid.y) - r_split_world) < 0.35:
                    rim_edges.append(e)
        if rim_edges:
            try:
                res = bmesh.ops.bridge_loops(bm_h, edges=rim_edges)
                new_fs = res.get("faces", [])
                if new_fs and uv_layer:
                    # Copy clean marble UV from adjacent loop on each newly bridged rim quad
                    for nf in new_fs:
                        for lp in nf.loops:
                            # Pick first UV from a pre-existing face sharing this vert
                            for other_lp in lp.vert.link_loops:
                                if other_lp.face not in new_fs:
                                    lp[uv_layer].uv = other_lp[uv_layer].uv.copy()
                                    break
                print(f"  {name}: bridged {len(new_fs)} circular split rim faces cleanly")
            except Exception as ex:
                print(f"  {name}: rim bridge skipped ({ex})")

        # Safe normal recalc without inverting outward winding
        bm_h.faces.ensure_lookup_table()
        old_n = [f.normal.copy() for f in bm_h.faces]
        bmesh.ops.recalc_face_normals(bm_h, faces=bm_h.faces)
        bm_h.normal_update()
        flipped = sum(1 for f, on in zip(bm_h.faces, old_n) if on.length > 1e-6 and f.normal.dot(on) < -0.5)
        if flipped > 0.35 * max(len(bm_h.faces), 1):
            for f, on in zip(bm_h.faces, old_n):
                if on.length > 1e-6 and f.normal.dot(on) < -0.5:
                    f.normal_flip()
            bm_h.normal_update()

        bm_h.to_mesh(mesh)
        bm_h.free()

        mesh.materials.clear()
        mesh.materials.append(mat)
        for p in mesh.polygons:
            p.use_smooth = True
        mesh.update()

        obj = bpy.data.objects.new(name, mesh)
        col.objects.link(obj)
        return obj

    obj_tile = extract_half("TSOD_OathRingTile", keep_movie=False, mat=mat_tile)
    obj_movie = extract_half("TSOD_OathRingMovie", keep_movie=True, mat=mat_movie)

    # Remove temporary combined source mesh
    bpy.data.objects.remove(combined, do_unlink=True)

    # Full bmesh audit on both canonical objects + combined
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
    audit = {
        "blender": bpy.app.version_string,
        "source_glb": str(SRC_GLB),
        "segmented_part_count": segmented_part_count,
        "front_archway_axis": "-Y",
        "rot_z_alignment_deg": round(math.degrees(rot_z_fix), 3),
        "uniform_scale_applied": round(scale_factor, 5),
        "dais_split_radius_world": round(r_split_world, 4),
        "combined": {
            "triangles": a_tile["triangles"] + a_movie["triangles"],
            "vertices": a_tile["vertices"] + a_movie["vertices"],
            "boundary_edges": a_tile["boundary_edges"] + a_movie["boundary_edges"],
            "non_manifold_edges": a_tile["non_manifold_edges"] + a_movie["non_manifold_edges"],
            "loose_verts": a_tile["loose_verts"] + a_movie["loose_verts"],
            "bbox_min": [round(min(v.x for v in all_v), 4), round(min(v.y for v in all_v), 4), round(min(v.z for v in all_v), 4)],
            "bbox_max": [round(max(v.x for v in all_v), 4), round(max(v.y for v in all_v), 4), round(max(v.z for v in all_v), 4)],
            "z_min": round(min(v.z for v in all_v), 4),
            "outer_radius": round(max(math.hypot(v.x, v.y) for v in all_v), 4),
            "fits_civ6_hex_apothem_le_6_48": max(math.hypot(v.x, v.y) for v in all_v) <= 6.48,
        },
        "TSOD_OathRingTile": a_tile,
        "TSOD_OathRingMovie": a_movie,
    }
    (ROOT / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print("  Audit:", json.dumps(audit["combined"], indent=2))
    print("  Tile :", json.dumps(a_tile))
    print("  Movie:", json.dumps(a_movie))

    # Save clean editable .blend & export canonical LOD0 .glb (BEFORE adding temp render studio lights/ground!)
    blend_path = ROOT / "oath-ring-h35-final.blend"
    glb_out = ROOT / "oath-ring-h35-lod0.glb"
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
    print(f"  Saved {blend_path.name} and {glb_out.name}")

    # =========================================================================
    # RENDER 4-PANEL MULTI-DISTANCE LOD & SEGMENTATION SHOWCASE (BLENDER_EEVEE)
    # =========================================================================
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 840
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.08

    # Bright Civ VI daylight world with subtle blue sky zenith
    world = bpy.data.worlds.new("Civ6Daylight")
    wnt = world.node_tree
    bg = wnt.nodes["Background"]
    bg.inputs[0].default_value = (0.64, 0.78, 0.94, 1.0)
    bg.inputs[1].default_value = 0.92
    scene.world = world

    def add_sun(name, energy, color, rot_deg, angle_deg=2.8):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(angle_deg)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lo)
        return lo

    # Warm Civ VI afternoon key sun + crisp blue sky fill + soft warm rim
    add_sun("KeySun", 3.9, (1.00, 0.95, 0.84), (44, 12, -38), angle_deg=2.2)
    add_sun("SkyFill", 1.25, (0.72, 0.86, 1.00), (60, 0, 145), angle_deg=10.0)
    add_sun("WarmRim", 0.80, (1.00, 0.92, 0.78), (34, 0, 215), angle_deg=5.0)

    # Authentic Civ VI sunlit meadow / subtle hex-parchment surround ground disc at Z=-0.015 (extends well beyond Wonder!)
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

    # Procedural Civ VI sunlit grassland meadow with soft noise patches & subtle radial parchment fade
    tex_coord = gnt.nodes.new("ShaderNodeTexCoord")
    noise1 = gnt.nodes.new("ShaderNodeTexNoise")
    noise1.inputs["Scale"].default_value = 0.14
    noise1.inputs["Detail"].default_value = 5.0
    noise1.inputs["Roughness"].default_value = 0.58
    gnt.links.new(tex_coord.outputs["Object"], noise1.inputs["Vector"])

    noise2 = gnt.nodes.new("ShaderNodeTexNoise")
    noise2.inputs["Scale"].default_value = 0.55
    noise2.inputs["Detail"].default_value = 4.0
    gnt.links.new(tex_coord.outputs["Object"], noise2.inputs["Vector"])

    mix_n = gnt.nodes.new("ShaderNodeMix")
    mix_n.data_type = "FLOAT"
    mix_n.inputs["Factor"].default_value = 0.35
    gnt.links.new(noise1.outputs["Fac"], mix_n.inputs["A"])
    gnt.links.new(noise2.outputs["Fac"], mix_n.inputs["B"])

    ramp = gnt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = (0.11, 0.20, 0.06, 1.0)  # lush Civ VI meadow green
    e_mid = ramp.color_ramp.elements.new(0.55)
    e_mid.color = (0.19, 0.29, 0.09, 1.0)                        # warm sunlit olive grass
    ramp.color_ramp.elements[2].position = 0.82
    ramp.color_ramp.elements[2].color = (0.29, 0.36, 0.14, 1.0)  # sunlit meadow highlight
    gnt.links.new(mix_n.outputs["Result"], ramp.inputs["Fac"])

    # Subtle outer parchment/hex-border fade beyond r > 22 so far strategic map reads like Civ VI terrain!
    vec_len = gnt.nodes.new("ShaderNodeVectorMath")
    vec_len.operation = "LENGTH"
    gnt.links.new(tex_coord.outputs["Object"], vec_len.inputs[0])
    map_r = gnt.nodes.new("ShaderNodeMapRange")
    map_r.inputs["From Min"].default_value = 12.0
    map_r.inputs["From Max"].default_value = 88.0
    map_r.inputs["To Min"].default_value = 0.0
    map_r.inputs["To Max"].default_value = 0.22
    map_r.clamp = True
    gnt.links.new(vec_len.outputs["Value"], map_r.inputs["Value"])

    mix_parch = gnt.nodes.new("ShaderNodeMix")
    mix_parch.data_type = "RGBA"
    mix_parch.inputs["B"].default_value = (0.34, 0.35, 0.21, 1.0)  # rich subtle parchment-meadow horizon
    gnt.links.new(map_r.outputs["Result"], mix_parch.inputs["Factor"])
    gnt.links.new(ramp.outputs["Color"], mix_parch.inputs["A"])
    gnt.links.new(mix_parch.outputs["Result"], gbsdf.inputs["Base Color"])
    ground.data.materials.append(gmat)

    # Also add subtle glowing pale Civ VI hex-grid ring wireframes on neighboring tiles for authentic tactical scale!
    hex_r = 6.48 / math.cos(math.radians(30))  # ~7.482 circumradius for hex apothem 6.48
    hex_bm = bmesh.new()
    hex_centers = [(0.0, 0.0)]
    for ring in (1, 2, 3):
        # Generate surrounding hex grid rings cleanly using axial coords
        for q in range(-ring, ring + 1):
            for r_ax in range(-ring, ring + 1):
                s_ax = -q - r_ax
                if max(abs(q), abs(r_ax), abs(s_ax)) == ring:
                    hx = hex_r * 1.5 * q
                    hy = hex_r * math.sqrt(3.0) * (r_ax + q * 0.5)
                    hex_centers.append((hx, hy))
    line_w = 0.09
    for hcx, hcy in hex_centers:
        for i in range(6):
            a0 = math.radians(60 * i)
            a1 = math.radians(60 * (i + 1))
            p0 = Vector((hcx + hex_r * math.cos(a0), hcy + hex_r * math.sin(a0), 0.008))
            p1 = Vector((hcx + hex_r * math.cos(a1), hcy + hex_r * math.sin(a1), 0.008))
            d = (p1 - p0).normalized()
            perp = Vector((-d.y, d.x, 0.0)) * (line_w * 0.5)
            vs = [hex_bm.verts.new(p0 - perp), hex_bm.verts.new(p0 + perp), hex_bm.verts.new(p1 + perp), hex_bm.verts.new(p1 - perp)]
            try:
                hex_bm.faces.new(vs)
            except ValueError:
                pass
    hex_mesh = bpy.data.meshes.new("Civ6HexGrid")
    hex_bm.to_mesh(hex_mesh)
    hex_bm.free()
    hex_obj = bpy.data.objects.new("Civ6HexGrid", hex_mesh)
    scene.collection.objects.link(hex_obj)
    hmat = bpy.data.materials.new("Civ6HexMat")
    hmat.blend_method = "BLEND" if hasattr(hmat, "blend_method") else "HASHED"
    hbsdf = hmat.node_tree.nodes["Principled BSDF"]
    hbsdf.inputs["Base Color"].default_value = (0.76, 0.72, 0.56, 1.0)
    hbsdf.inputs["Roughness"].default_value = 0.9
    hbsdf.inputs["Alpha"].default_value = 0.24
    hex_obj.data.materials.append(hmat)

    cam_d = bpy.data.cameras.new("RenderCam")
    cam_d.sensor_width = 36.0
    cam_d.clip_end = 500.0
    cam = bpy.data.objects.new("RenderCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def aim_render(fname, loc, look_at, lens=45.0, ortho=False, ortho_scale=15.0):
        cam.location = Vector(loc)
        direction = Vector(look_at) - cam.location
        cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        if ortho:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = ortho_scale
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lens
        scene.render.filepath = str(RENDER_DIR / fname)
        bpy.ops.render.render(write_still=True)

    # Helper to compute exact camera distance for desired vertical projected height fraction!
    # For a circular Wonder of radius R=6.25, height H=3.54 viewed at pitch theta:
    # Vertical projected extent ~ 2 * R * sin(theta) + H * cos(theta).
    # Vertical FOV of lens f on 1280x840 with sensor_width=36mm -> sensor_height = 36 * (840/1280) = 23.625mm
    # tan(vfov/2) = (sensor_height / 2) / lens = 11.8125 / lens.
    # Desired fraction frac = proj_h / (2 * dist * tan(vfov/2)) => dist = proj_h / (2 * frac * tan(vfov/2))
    R_W = audit["combined"]["outer_radius"]
    H_W = audit["combined"]["bbox_max"][2]
    sensor_h = 36.0 * (840.0 / 1280.0)

    def place_by_pitch_and_fraction(pitch_deg: float, azim_deg: float, target_frac: float, lens: float = 50.0):
        th = math.radians(pitch_deg)
        az = math.radians(azim_deg)
        proj_h = 2.0 * R_W * math.sin(th) + H_W * math.cos(th)
        tan_half_vfov = (0.5 * sensor_h) / lens
        dist = proj_h / (2.0 * target_frac * tan_half_vfov)
        look = Vector((0.0, 0.0, H_W * 0.32))
        loc = look + Vector((
            dist * math.cos(th) * math.cos(az),
            dist * math.cos(th) * math.sin(az),
            dist * math.sin(th),
        ))
        return loc, look, dist

    # Panel 1: Close-Up (Wonder Movie / Banner & Chair Detail) — close hero 3/4 looking across archway,
    # columns, chairs, circular rune table, sky-reflecting spring pool, and inward-facing banners!
    aim_render("panel1_closeup.png", (7.4, -10.8, 6.2), (0.0, 0.5, 1.35), lens=44.0)

    # Panel 2: Standard Civ VI Mid-Zoom (Wonder ~40% frame height, 42 deg pitch)
    loc2, look2, dist2 = place_by_pitch_and_fraction(pitch_deg=42.0, azim_deg=-62.0, target_frac=0.44, lens=50.0)
    print(f"  Panel 2 Mid-Zoom (42 deg, ~40% height): dist={dist2:.2f}")
    aim_render("panel2_midzoom.png", loc2, look2, lens=50.0)

    # Panel 3: Far Strategic Map Zoom (Wonder ~14% frame height, 48 deg pitch)
    loc3, look3, dist3 = place_by_pitch_and_fraction(pitch_deg=48.0, azim_deg=-62.0, target_frac=0.155, lens=50.0)
    print(f"  Panel 3 Far Strategic Zoom (48 deg, ~14% height): dist={dist3:.2f}")
    aim_render("panel3_farzoom.png", loc3, look3, lens=50.0)

    # Panel 4: Top-Down + 2-Group Split Proof (Tile=SlateBlue, Movie=Gold)
    # Hide terrain ground & hex grid for razor-clean dark studio segmentation proof
    ground.hide_render = True
    hex_obj.hide_render = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    bg.inputs[0].default_value = (0.13, 0.15, 0.19, 1.0)
    bg.inputs[1].default_value = 1.0

    def make_flat_seg_mat(name, rgba):
        sm = bpy.data.materials.new(name)
        bsdf = sm.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = 0.78
        bsdf.inputs["Metallic"].default_value = 0.0
        return sm

    sm_tile = make_flat_seg_mat("SegTileSlateBlue", (0.24, 0.44, 0.74, 1.0))
    sm_movie = make_flat_seg_mat("SegMovieGold", (0.95, 0.75, 0.16, 1.0))
    obj_tile.data.materials.clear()
    obj_tile.data.materials.append(sm_tile)
    obj_movie.data.materials.clear()
    obj_movie.data.materials.append(sm_movie)

    # Top-down ortho looking straight down -Z (+Y UP, -Y DOWN -> Front archway points straight DOWN!)
    cam.location = Vector((0.0, 0.0, 26.0))
    cam.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 20.5  # gives clean margin on 1280x840 (vertical span = 20.5*840/1280 = 13.45 vs 12.50 diameter!)
    scene.render.filepath = str(RENDER_DIR / "panel4_topdown_seg.png")
    bpy.ops.render.render(write_still=True)

    # Save measured Wonder screen projection bounds for Panel 2 & 3 into audit!
    from bpy_extras.object_utils import world_to_camera_view
    cam_d.type = "PERSP"
    cam_d.lens = 50.0
    proj_stats = {}
    for pname, loc_p, look_p in [("midzoom", loc2, look2), ("farzoom", loc3, look3)]:
        cam.location = loc_p
        cam.rotation_euler = (look_p - loc_p).to_track_quat("-Z", "Y").to_euler()
        bpy.context.view_layer.update()
        us, vs = [], []
        for o in (obj_tile, obj_movie):
            for v in o.data.vertices:
                co_ndc = world_to_camera_view(scene, cam, v.co)
                us.append(co_ndc.x)
                vs.append(co_ndc.y)
        x0, x1 = min(us) * 1280, max(us) * 1280
        y0, y1 = (1.0 - max(vs)) * 840, (1.0 - min(vs)) * 840
        proj_stats[pname] = {
            "bbox_px": [round(x0, 1), round(y0, 1), round(x1, 1), round(y1, 1)],
            "width_px": round(x1 - x0, 1),
            "height_px": round(y1 - y0, 1),
            "height_pct": round((y1 - y0) / 840.0 * 100.0, 1),
        }
    audit["render_projections"] = proj_stats
    (ROOT / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print("  Measured render projections:", json.dumps(proj_stats))


# =============================================================================
# STAGE 3: STITCH 4-PANEL MULTI-DISTANCE LOD & SEGMENTATION BOARD
# =============================================================================

def stitch_distance_board():
    from PIL import Image, ImageDraw, ImageFont

    audit = json.loads((ROOT / "audit.json").read_text(encoding="utf-8"))
    proj = audit["render_projections"]

    def load_font(size: int):
        for p in [
            paths.win_font("msyhbd.ttc"),
            paths.win_font("msyh.ttc"),
            paths.win_font("arialbd.ttf"),
        ]:
            if Path(p).exists():
                return ImageFont.truetype(p, size)
        return ImageFont.load_default()

    f_title = load_font(34)
    f_sub = load_font(19)
    f_lbl = load_font(23)
    f_badge = load_font(18)
    f_tiny = load_font(16)

    p1 = Image.open(RENDER_DIR / "panel1_closeup.png").convert("RGB")
    p2 = Image.open(RENDER_DIR / "panel2_midzoom.png").convert("RGB")
    p3 = Image.open(RENDER_DIR / "panel3_farzoom.png").convert("RGB")
    p4 = Image.open(RENDER_DIR / "panel4_topdown_seg.png").convert("RGB")

    # Annotate Panel 3 with crisp 1:1 native-pixel zoom inset box!
    bx0, by0, bx1, by1 = proj["farzoom"]["bbox_px"]
    fw_px = proj["farzoom"]["width_px"]
    fh_px = proj["farzoom"]["height_px"]
    fpct = proj["farzoom"]["height_pct"]
    cx = int(round(0.5 * (bx0 + bx1)))
    cy = int(round(0.5 * (by0 + by1)))

    # Tight native crop box around the Wonder in Panel 3 (exact rendered pixels!)
    crop_half_w = max(int(fw_px * 0.62), 95)
    crop_half_h = max(int(fh_px * 0.72), 75)
    c_box = (
        max(0, cx - crop_half_w),
        max(0, cy - crop_half_h),
        min(p3.width, cx + crop_half_w),
        min(p3.height, cy + crop_half_h),
    )
    native_crop = p3.crop(c_box)
    # Build crisp side-by-side inset in bottom-right corner:
    #   Left half of inset: TRUE 1:1 native pixel window (literally unscaled rendered pixels!)
    #   Right half of inset: 2.5x NEAREST pixel-exact magnifier so the user can see exact banner pixels!
    mag_scale = 2.5
    mag_im = native_crop.resize(
        (int(round(native_crop.width * mag_scale)), int(round(native_crop.height * mag_scale))),
        Image.Resampling.NEAREST,
    )
    d3 = ImageDraw.Draw(p3)
    # Draw yellow callout rectangle around the actual tiny Wonder in the far view
    d3.rectangle([c_box[0], c_box[1], c_box[2], c_box[3]], outline=(255, 224, 96), width=2)

    # Place magnified nearest-neighbor pixel inset in bottom-right corner
    margin = 18
    mag_lbl = f"Pixel-Exact 2.5× Crop ({int(round(fw_px))}×{int(round(fh_px))}px native)"
    ml_w = int(d3.textbbox((0, 0), mag_lbl, font=f_tiny)[2]) + 20
    inset_h = mag_im.height + 36
    inset_w = max(mag_im.width + 12, ml_w)
    ix0 = p3.width - inset_w - margin
    iy0 = p3.height - inset_h - margin
    d3.rectangle([ix0 - 2, iy0 - 2, ix0 + inset_w + 2, iy0 + inset_h + 2], fill=(20, 24, 30), outline=(255, 224, 96), width=3)
    d3.text((ix0 + 10, iy0 + 6), mag_lbl, fill=(255, 228, 120), font=f_tiny)
    p3.paste(mag_im, (ix0 + (inset_w - mag_im.width) // 2, iy0 + 30))

    # Place TRUE 1:1 unscaled crop in bottom-left corner (auto-sized box width so label never overflows!)
    nat_lbl = f"1:1 Native ({fpct:.1f}% frame H)"
    nl_w = int(d3.textbbox((0, 0), nat_lbl, font=f_tiny)[2]) + 20
    nat_box_w = max(native_crop.width + 12, nl_w)
    nat_box_h = native_crop.height + 36
    ix1 = margin
    iy1 = p3.height - nat_box_h - margin
    d3.rectangle([ix1 - 2, iy1 - 2, ix1 + nat_box_w + 2, iy1 + nat_box_h + 2], fill=(20, 24, 30), outline=(140, 210, 255), width=2)
    d3.text((ix1 + 10, iy1 + 6), nat_lbl, fill=(165, 225, 255), font=f_tiny)
    p3.paste(native_crop, (ix1 + (nat_box_w - native_crop.width) // 2, iy1 + 30))

    # Draw subtle callout connector line from box to magnified inset
    d3.line([(c_box[2], c_box[3]), (ix0, iy0)], fill=(255, 224, 96), width=2)

    # Annotate Panel 2 with auto-sized measured frame-height pill badge
    d2 = ImageDraw.Draw(p2)
    mpct = proj["midzoom"]["height_pct"]
    mw_px = int(round(proj["midzoom"]["width_px"]))
    mh_px = int(round(proj["midzoom"]["height_px"]))
    p2_lbl = f"42° Pitch | Wonder = {mpct:.1f}% Frame H ({mw_px}×{mh_px}px)"
    p2_lw = int(d2.textbbox((0, 0), p2_lbl, font=f_tiny)[2]) + 24
    d2.rectangle([16, p2.height - 46, 16 + p2_lw, p2.height - 14], fill=(18, 22, 28), outline=(70, 82, 98), width=1)
    d2.text((28, p2.height - 40), p2_lbl, fill=(235, 240, 248), font=f_tiny)

    # Annotate Panel 4 (Top-Down + 2-Group Split Proof) with clear legend & -Y Front Archway directional arrow!
    d4 = ImageDraw.Draw(p4)
    # Legend box top-left
    d4.rectangle([18, 18, 430, 126], fill=(24, 28, 36), outline=(90, 105, 130), width=2)
    d4.rectangle([32, 34, 58, 56], fill=(61, 112, 189))
    d4.text((68, 33), f"TSOD_OathRingTile ({audit['TSOD_OathRingTile']['triangles']:,} tris)", fill=(225, 236, 252), font=f_badge)
    d4.rectangle([32, 68, 58, 90], fill=(242, 191, 41))
    d4.text((68, 67), f"TSOD_OathRingMovie ({audit['TSOD_OathRingMovie']['triangles']:,} tris)", fill=(255, 232, 150), font=f_badge)
    d4.text((32, 98), f"Outer R={audit['combined']['outer_radius']:.2f} (<=6.48) | Z_min={audit['combined']['z_min']:.4f}", fill=(170, 186, 206), font=f_tiny)

    # Clear -Y Front Archway directional arrow right below the bottom archway!
    ax, ay = p4.width // 2, p4.height - 42
    d4.line([(ax, ay - 36), (ax, ay)], fill=(255, 225, 110), width=4)
    d4.polygon([(ax, ay + 12), (ax - 11, ay - 6), (ax + 11, ay - 6)], fill=(255, 225, 110))
    d4.rectangle([ax + 18, ay - 20, ax + 290, ay + 10], fill=(24, 28, 36), outline=(255, 225, 110), width=1)
    d4.text((ax + 26, ay - 16), "Front Archway -> -Y (Civ VI)", fill=(255, 232, 135), font=f_tiny)

    # Stitch crisp 2x2 board
    pw, ph = 1120, 735
    pad = 24
    header_h = 86
    lbl_h = 44
    bw = pad * 3 + pw * 2
    bh = header_h + pad + (lbl_h + ph + pad) * 2

    board = Image.new("RGB", (bw, bh), (16, 19, 25))
    draw = ImageDraw.Draw(board)
    draw.text(
        (pad, 14),
        "誓约石环 (Oath Ring) — Tripo H3.5 原生贴图 + 2K PBR 去灰校准 + 文明VI 多距 LOD 实景评估板",
        fill=(244, 238, 225),
        font=f_title,
    )
    draw.text(
        (pad, 56),
        f"Total {audit['combined']['triangles']:,} Tris | 97 Seg Parts -> 2 Groups (Tile + Movie) | R={audit['combined']['outer_radius']:.2f}<=6.48 | 7面旗帜100%原生保留未重绘 | EEVEE 日光实景",
        fill=(166, 180, 198),
        font=f_sub,
    )

    items = [
        (p1, "1. Close-Up (Wonder Movie / Banner & Chair Detail)", (255, 220, 125)),
        (p2, "2. Standard Civ VI Mid-Zoom (Wonder ~40% frame height, 42° pitch)", (155, 228, 175)),
        (p3, "3. Far Strategic Map Zoom (Wonder ~14% frame height, 48° pitch + 1:1 crop inset)", (145, 208, 255)),
        (p4, "4. Top-Down + 2-Group Split Proof (Tile=SlateBlue, Movie=Gold)", (210, 185, 255)),
    ]

    for idx, (im, label, accent) in enumerate(items):
        col_i = idx % 2
        row_i = idx // 2
        x = pad + col_i * (pw + pad)
        y_lbl = header_h + pad + row_i * (lbl_h + ph + pad)
        y_img = y_lbl + lbl_h

        draw.rectangle([x, y_lbl, x + pw, y_lbl + lbl_h - 4], fill=(28, 33, 42))
        draw.rectangle([x, y_lbl, x + 6, y_lbl + lbl_h - 4], fill=accent)
        draw.text((x + 16, y_lbl + 7), label, fill=accent, font=f_lbl)

        resized = im.resize((pw, ph), Image.Resampling.LANCZOS)
        board.paste(resized, (x, y_img))
        draw.rectangle([x, y_img, x + pw - 1, y_img + ph - 1], outline=(55, 64, 80), width=1)

    BOARD_PATH.parent.mkdir(parents=True, exist_ok=True)
    board.save(BOARD_PATH, quality=94)
    print(f"[Stage 3] Saved 4-panel LOD distance board -> {BOARD_PATH} ({board.size})")


def main():
    # When invoked inside Blender, '--' separates Blender args from script args
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = argv[1:]

    parser = argparse.ArgumentParser()
    parser.add_argument("--stage", choices=["all", "calibrate", "blender", "board"], default="all")
    args = parser.parse_args(argv)

    if args.stage == "calibrate":
        calibrate_pbr_2k()
    elif args.stage == "blender":
        run_blender_finalize()
    elif args.stage == "board":
        stitch_distance_board()
    else:
        calibrate_pbr_2k()
        cmd = [str(BLENDER_EXE), "--background", "--python", str(Path(__file__).resolve()), "--", "--stage", "blender"]
        print("[Stage 2] Launching Blender 5.3:", " ".join(cmd))
        subprocess.run(cmd, check=True)
        stitch_distance_board()
        print("ALL STAGES COMPLETE!")


if __name__ == "__main__":
    main()
