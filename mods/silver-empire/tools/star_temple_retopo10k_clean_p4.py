"""Pass 4: Star Temple Underside Material De-Bleed & Watertight Central Keel Resculpt.

Reads Pass 3 (`retopo10k-clean-p3/star-temple-retopo10k-clean-p3.blend`) and Pass 1/3 packed
calibrated textures (`retopo10k-clean-p1/textures/`) without modifying P1/P2/P3, and writes
strictly watertight, texture-de-bled final LOD0 outputs to `retopo10k-clean-p4/`:

  1. Mandatory BEFORE & AFTER BMesh watertight closure audit on all 4 semantic groups
     (`GEO-hull`, `GEO-palace`, `GEO-garden`, `GEO-engine`):
       asserts boundary_edges_after <= before, non_manifold_gt2_after <= before, loose_verts == 0.
  2. Underside Material De-Bleed & Normal Wrinkle Suppression (2K PBR PNGs in `retopo10k-clean-p4/textures/`):
     - Exact 3D-to-UV rasterization from `GEO-hull` (world XYZ + face normal) in Blender native space.
     - Scrubs muddy yellow/tan gold-mask bleed on dark underside hull plates (`Z < 0.175`, specifically
       both lower bow chin cutwater flank AND front/mid/aft thruster surrounds) cleanly back to uniform
       neutral-cool dark gunmetal-slate armor (Metallic ~0.30, Roughness ~0.44), while crisply preserving
       the sculpted upper-rear curving champagne-gold bow arch rib, the outer wing diamond clasp, and
       all glowing ice-cyan runes & thrusters.
     - Suppresses 78% of noisy Tripo scan wrinkles in `StarTemple_Normal.png` on underside belly (`Z < 0.145`).
     - Paints clean flat-normal dark-slate & brushed pewter-slate UV swatches into verified 100%-empty
       UV gutter slots (zero collision with any existing triangle across all 4 semantic groups!).
  3. Watertight Central Keel Resculpt & Lower Belly Fairing (`GEO-hull`):
     - Smoothly tucks the old crumpled central keel spire cleanly up inside the hull belly cradle
       while strictly locking all boundary/thruster-cutout vertices (zero boundary growth!).
     - Volume-preserving Taubin-smooths and bilaterally symmetrizes the choppy lower-hull belly fairing
       creases between the 6 thrusters (`Z < 0.128`), removing dark scan-wrinkle slash creases.
     - Builds a sleek, 100% closed watertight, bilaterally symmetrical 3-tier faceted diamond armored
       keel spire + 4 beveled closed-manifold keel buttress fins (`~360 tris`, `Z_min = 0.0000`,
       embedded cleanly inside the smoothed belly with zero old-keel pokethrough and full thruster clearance).
  4. Final Weighted Normals (`WEIGHTED_NORMAL`, `keep_sharp=True`) with smooth belly fairing & razor-crisp
     CAD keel spire creases, packs P4 textures into `.blend`, exports `star-temple-retopo10k-clean-p4-lod0.glb`
     & `audit.json`, and renders matched-camera P4 verification views.
"""
import json
import math
import shutil
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ROOT = Path(__file__).resolve().parents[1] / 'models/star-temple/redesign-v02'
P1_TEX_DIR = ROOT / "retopo10k-clean-p1" / "textures"
P3_DIR = ROOT / "retopo10k-clean-p3"
P3_BLEND = P3_DIR / "star-temple-retopo10k-clean-p3.blend"

OUT_DIR = ROOT / "retopo10k-clean-p4"
OUT_TEX_DIR = OUT_DIR / "textures"
OUT_RENDER_DIR = OUT_DIR / "renders"
OUT_DIR.mkdir(parents=True, exist_ok=True)
OUT_TEX_DIR.mkdir(parents=True, exist_ok=True)
OUT_RENDER_DIR.mkdir(parents=True, exist_ok=True)

GROUPS = ["GEO-hull", "GEO-palace", "GEO-garden", "GEO-engine"]


# =============================================================================
# SHARED HELPERS & EXACT RAW IMAGE I/O (ZERO GAMMA SHIFT!)
# =============================================================================
def clamp(v: float, lo: float, hi: float) -> float:
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = clamp((x - edge0) / max(edge1 - edge0, 1e-9), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def load_image_raw_np(path: Path) -> np.ndarray:
    """Load exact raw [0,1] file pixel values (row 0 = bottom v=0) with ZERO colorspace transform."""
    im = bpy.data.images.load(str(path), check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(buf)
    arr = buf.reshape((h, w, 4))[..., :3].copy()
    bpy.data.images.remove(im)
    return arr


def save_image_raw_png(arr: np.ndarray, path: Path):
    """Save HxW or HxWx3 float [0,1] raw bytes directly to 8-bit PNG with ZERO gamma transform."""
    if arr.ndim == 2:
        h, w = arr.shape
        rgb = np.stack([arr, arr, arr], axis=-1)
    else:
        h, w, _ = arr.shape
        rgb = arr
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(rgb, 0.0, 1.0)
    img = bpy.data.images.new(name="_tmp_raw_save", width=w, height=h, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def separable_box_blur(arr: np.ndarray, radius: int, passes: int = 3) -> np.ndarray:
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


def sobel_normal_from_height(hmap: np.ndarray, strength: float = 0.6) -> np.ndarray:
    p = np.pad(hmap, 1, mode="edge")
    gx = ((p[:-2, 2:] + 2.0 * p[1:-1, 2:] + p[2:, 2:]) - (p[:-2, :-2] + 2.0 * p[1:-1, :-2] + p[2:, :-2])) * 0.25
    gy = ((p[2:, :-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:]) - (p[:-2, :-2] + 2.0 * p[:-2, 1:-1] + p[:-2, 2:])) * 0.25
    nx = -gx * strength
    ny = gy * strength
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([nx * inv, ny * inv, nz * inv], axis=-1)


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


def safe_move_if_no_flip(v, new_co: Vector, min_dot: float = 0.05) -> bool:
    old_co = v.co.copy()
    old_norms = [f.normal.copy() for f in v.link_faces if f.normal.length > 1e-7]
    if not old_norms:
        v.co = new_co
        return True
    v.co = new_co
    ok = True
    idx = 0
    for f in v.link_faces:
        f.normal_update()
        if idx < len(old_norms):
            if f.normal.length < 1e-7 or f.normal.dot(old_norms[idx]) < min_dot:
                ok = False
                break
            idx += 1
    if not ok:
        v.co = old_co
        for f in v.link_faces:
            f.normal_update()
    return ok


def enforce_bilateral_symmetry_bm(
    bm,
    vert_mask_fn,
    max_dist: float = 0.014,
    blend: float = 1.0,
    center_snap_tol: float = 0.0040,
    bvh_unmatched_blend: float = 0.0,
    bvh_max_dist: float = 0.015,
    weight_fn=None,
) -> dict:
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    masked_indices = {v.index for v in bm.verts if vert_mask_fn(v)}
    snapped = 0
    for vi in masked_indices:
        v = bm.verts[vi]
        if abs(v.co.x) < center_snap_tol:
            w = (weight_fn(v) if weight_fn else 1.0) * blend
            if w > 1e-4:
                nc = Vector((v.co.x * (1.0 - w), v.co.y, v.co.z))
                if safe_move_if_no_flip(v, nc):
                    snapped += 1

    masked_list = sorted(masked_indices)
    kd = KDTree(len(masked_list))
    for pos, vi in enumerate(masked_list):
        kd.insert(bm.verts[vi].co, pos)
    kd.balance()

    visited = set()
    pairs = 0
    for vi in masked_list:
        v = bm.verts[vi]
        if v.co.x <= center_snap_tol or vi in visited:
            continue
        mirror_co = Vector((-v.co.x, v.co.y, v.co.z))
        _, m_pos, dist = kd.find(mirror_co)
        m_vi = masked_list[m_pos]
        if dist < max_dist and m_vi != vi and m_vi not in visited:
            mv = bm.verts[m_vi]
            if mv.co.x >= -center_snap_tol:
                continue
            _, back_pos, _ = kd.find(Vector((-mv.co.x, mv.co.y, mv.co.z)))
            if masked_list[back_pos] == vi:
                w = (weight_fn(v) if weight_fn else 1.0) * blend
                if w <= 1e-4:
                    continue
                ax = 0.5 * (abs(v.co.x) + abs(mv.co.x))
                ay = 0.5 * (v.co.y + mv.co.y)
                az = 0.5 * (v.co.z + mv.co.z)
                nc_v = Vector((
                    v.co.x * (1.0 - w) + ax * w,
                    v.co.y * (1.0 - w) + ay * w,
                    v.co.z * (1.0 - w) + az * w,
                ))
                nc_m = Vector((
                    mv.co.x * (1.0 - w) - ax * w,
                    mv.co.y * (1.0 - w) + ay * w,
                    mv.co.z * (1.0 - w) + az * w,
                ))
                ok1 = safe_move_if_no_flip(v, nc_v)
                ok2 = safe_move_if_no_flip(mv, nc_m)
                if ok1 or ok2:
                    pairs += 1
                visited.add(vi)
                visited.add(m_vi)

    bvh_nudged = 0
    if bvh_unmatched_blend > 1e-4:
        bvh = BVHTree.FromBMesh(bm)
        moves = []
        for vi in masked_list:
            if vi in visited:
                continue
            v = bm.verts[vi]
            if abs(v.co.x) <= center_snap_tol:
                continue
            w = (weight_fn(v) if weight_fn else 1.0) * bvh_unmatched_blend
            if w <= 1e-4:
                continue
            loc, _, _, dist = bvh.find_nearest(Vector((-v.co.x, v.co.y, v.co.z)))
            if loc is not None and dist < bvh_max_dist:
                target = Vector((-loc.x, loc.y, loc.z))
                moves.append((v, v.co.lerp(target, w)))
        for v, nc in moves:
            if safe_move_if_no_flip(v, nc):
                bvh_nudged += 1

    bm.normal_update()
    return {"snapped": snapped, "pairs": pairs, "bvh_nudged": bvh_nudged}


# =============================================================================
# STEP 1: 3D-TO-UV RASTERIZATION, UNDERSIDE DE-BLEED & NORMAL CLEANUP
# =============================================================================
def rasterize_mesh_3d_to_uv(obj, h: int, w: int):
    """Exact triangle rasterization of world XYZ & face normal into UV atlas (row 0 = v=0)."""
    pos_map = np.zeros((h, w, 3), dtype=np.float32)
    nrm_map = np.zeros((h, w, 3), dtype=np.float32)
    valid = np.zeros((h, w), dtype=bool)

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    uv_layer = bm.loops.layers.uv.active

    for f in bm.faces:
        uvs = [l[uv_layer].uv for l in f.loops]
        cos = [l.vert.co for l in f.loops]
        fn = np.array([f.normal.x, f.normal.y, f.normal.z], dtype=np.float32)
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
            nrm_map[y0 : y1 + 1, x0 : x1 + 1][ins] = fn
    bm.free()
    return valid, pos_map, nrm_map


def dilate_aux_3d(valid: np.ndarray, pos_map: np.ndarray, nrm_map: np.ndarray, iters: int = 4):
    v = valid.copy()
    p = pos_map.copy()
    n = nrm_map.copy()
    for _ in range(iters):
        need = ~v
        if not need.any():
            break
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            sv = np.roll(np.roll(v, dy, axis=0), dx, axis=1)
            sp = np.roll(np.roll(p, dy, axis=0), dx, axis=1)
            sn = np.roll(np.roll(n, dy, axis=0), dx, axis=1)
            if dy == 1:
                sv[0, :] = False
            elif dy == -1:
                sv[-1, :] = False
            if dx == 1:
                sv[:, 0] = False
            elif dx == -1:
                sv[:, -1] = False
            fill = (~v) & sv
            v[fill] = True
            p[fill] = sp[fill]
            n[fill] = sn[fill]
    return v, p, n


def find_unused_uv_swatches(objs_by_name: dict, h: int, w: int, n_slots: int = 3, box_px: int = 24, margin_px: int = 8):
    """Exact triangle-rasterized occupancy across ALL 4 groups -> guaranteed zero-collision UV gutter slots."""
    occ = np.zeros((h, w), dtype=bool)
    for obj in objs_by_name.values():
        v, _, _ = rasterize_mesh_3d_to_uv(obj, h, w)
        occ |= v

    # Dilate occupancy by margin_px via fast separable box blur
    occ_dil = separable_box_blur(occ.astype(np.float32), radius=margin_px, passes=1) > 1e-5
    print(f"  Exact UV atlas occupancy across all 4 groups: raw={occ.mean()*100:.1f}%, with {margin_px}px margin={occ_dil.mean()*100:.1f}%")

    # Integral image for O(1) empty-box query!
    cs = np.pad(occ_dil.astype(np.int32), ((1, 0), (1, 0)), mode="constant", constant_values=0)
    cs = cs.cumsum(axis=0).cumsum(axis=1)

    slots = []
    step = box_px + 6
    for y in range(12, h - box_px - 12, step):
        for x in range(12, w - box_px - 12, step):
            cnt = cs[y + box_px, x + box_px] - cs[y, x + box_px] - cs[y + box_px, x] + cs[y, x]
            if cnt == 0:
                slots.append((x, y, x + box_px, y + box_px))
                if len(slots) >= n_slots:
                    return slots
    raise RuntimeError(f"Could not find {n_slots} unused {box_px}x{box_px} UV gutter slots!")


def generate_p4_cleaned_textures(objs_by_name: dict) -> tuple[dict, dict]:
    """De-bleed underside dark hull (both red circles!), suppress underside normal noise, and paint clean keel swatches."""
    bc = load_image_raw_np(P1_TEX_DIR / "StarTemple_BaseColor.png")
    met = load_image_raw_np(P1_TEX_DIR / "StarTemple_Metallic.png")[..., 0]
    rgh = load_image_raw_np(P1_TEX_DIR / "StarTemple_Roughness.png")[..., 0]
    nrm = load_image_raw_np(P1_TEX_DIR / "StarTemple_Normal.png")
    emi = load_image_raw_np(P1_TEX_DIR / "StarTemple_Emission.png")
    emi_max = emi.max(axis=-1)
    h, w, _ = bc.shape

    # Copy Emission untouched (will only zero out our tiny unused keel gutter swatches below)
    shutil.copy2(P1_TEX_DIR / "StarTemple_Emission.png", OUT_TEX_DIR / "StarTemple_Emission.png")

    # 1) Exact 3D-to-UV rasterization of GEO-hull (current P3 mesh) + 4px gutter dilation
    hull_valid_raw, pos_raw, fnrm_raw = rasterize_mesh_3d_to_uv(objs_by_name["GEO-hull"], h, w)
    hull_valid, pos, fnrm = dilate_aux_3d(hull_valid_raw, pos_raw, fnrm_raw, iters=4)
    wx, wy, wz = pos[..., 0], pos[..., 1], pos[..., 2]
    abs_x = np.abs(wx)

    # 2) Identify clean preserved features below Z = 0.176:
    #    (a) Outer wing diamond gold clasp on mid flanks (|X| > 0.205, Y in [-0.075, +0.068], Z > 0.140)
    keep_wing_diamond = hull_valid & (abs_x > 0.205) & (wy >= -0.075) & (wy <= 0.068) & (wz > 0.140)

    #    (b) Sculpted upper-rear curving champagne-gold bow arch molding strip (between Circle 1 & Circle 2!):
    #        Clean curved band sweeping from (Y=-0.415, Z=0.168) down-and-back to (Y=-0.240, Z=0.092),
    #        strictly ABOVE the dark arched bow recess (which cleanly separates it from Circle 1's chin blotch!)
    #        and strictly BELOW the stray specks next to the front thruster cutout!
    t_arch = np.clip((wy + 0.415) / 0.168, 0.0, 1.0)
    z_arch_bot = 0.152 - 0.44 * (wy + 0.415)
    z_arch_top = 0.171 - 0.058 * (t_arch ** 1.85)
    in_bow_arch_band = (
        hull_valid
        & (wy >= -0.418)
        & (wy <= -0.246)
        & (wz >= z_arch_bot)
        & (wz <= z_arch_top)
        & (wz < 0.172)
    )
    # Within the bow arch band, preserve ONLY genuine bright champagne-gold rib pixels (not murky bleed!)
    luma_in = 0.299 * bc[..., 0] + 0.587 * bc[..., 1] + 0.114 * bc[..., 2]
    keep_bow_arch = in_bow_arch_band & (met > 0.48) & (bc[..., 0] > bc[..., 2] * 1.10) & (luma_in > 0.34)
    # Tiny 1px close on genuine bow arch so its edge is crisp without halo
    keep_bow_arch_s = np.clip(separable_box_blur(keep_bow_arch.astype(np.float32), radius=1, passes=1) * 1.6, 0.0, 1.0)

    #    (c) Glowing ice-cyan runes & any faint cyan emissive
    keep_cyan = np.clip(separable_box_blur((emi_max > 0.06).astype(np.float32), radius=1, passes=1) * 1.5, 0.0, 1.0)

    # 3) UNDERSIDE DARK HULL DE-BLEED MASK (Z < 0.175 on GEO-hull!)
    #    Covers 100% of:
    #      - Circle 1: Lower bow chin flank below z_arch_bot (Y in [-0.46, -0.26], Z < 0.172)
    #      - Circle 2: Front/Mid/Aft thruster surrounds & dark hull armor plates (Y > -0.238, Z < 0.175)
    #      - Stray brownish-gold specks on dark slate strip just below the cyan rune belt (Z < 0.175)
    #    Soft feather near Z=0.172..0.176 so transition into cyan rune trough is invisible!
    z_fade = np.clip((0.176 - wz) / 0.005, 0.0, 1.0)
    debleed_zone = (
        hull_valid.astype(np.float32)
        * z_fade
        * (1.0 - keep_wing_diamond.astype(np.float32))
        * (1.0 - keep_bow_arch_s)
        * (1.0 - keep_cyan)
    )

    # Detect ANY dirty gold-mask bleed OR muddy yellowish-warm stain inside debleed_zone!
    #   - met_bleed: pixels tagged by old hull_lower_warm (met > 0.33 up to 0.78)
    #   - warm_bleed: muddy yellow/tan chromaticity (R > B * 0.94 or G > B * 1.00)
    met_bleed = np.clip((met - 0.32) / 0.16, 0.0, 1.0)
    rb_ratio = bc[..., 0] / np.maximum(bc[..., 2], 0.02)
    warm_bleed = np.clip((rb_ratio - 0.91) / 0.14, 0.0, 1.0)
    bleed_strength = np.maximum(met_bleed, warm_bleed)

    # Smoothly feather the scrub mask by 1px to eliminate jagged 1-pixel tan fringe!
    scrub_raw = debleed_zone * bleed_strength
    scrub_mask = np.clip(separable_box_blur(scrub_raw, radius=1, passes=2) * 1.35, 0.0, 1.0) * debleed_zone

    # Compute exact clean neutral-cool dark gunmetal-slate replacement matching surrounding clean hull:
    #   - Clean surrounding dark hull swatch verified in P3: RGB=(0.175, 0.199, 0.229), Met=0.30, Rgh=0.44
    #   - Gold-polluted pixels had artificial brightness boost (+0.10 bias & 1.14 gain in retopo10k_calibrate.py)!
    #     Reverse that brightness lift proportionally to met_bleed so scrubbed patches match surrounding
    #     dark slate armor luminance seamlessly (zero pale-grey blotches!).
    gold_lift_undo = np.clip((luma_in - 0.10) / 1.14, 0.06, 0.44)
    dk_from_undo = np.clip((gold_lift_undo - 0.05) * 0.74 + 0.05, 0.10, 0.28)
    # Blend between luminance-reversed dark-slate (for strongly gold-tagged patches) and natural luma (for mild warm haze)
    luma_target = luma_in * (1.0 - met_bleed) + dk_from_undo * met_bleed
    # Also gently clamp overly bright blotch remnants inside scrubbed areas to crisp gunmetal armor range [0.10, 0.29]
    luma_target = np.clip(luma_target, 0.10, 0.29)

    # Neutral-cool Silver-Elf gunmetal-slate chromaticity: (0.84, 0.96, 1.11) (normalized luma ~ 0.946)
    slate_rgb = np.stack([
        np.clip(luma_target * 0.88, 0.0, 1.0),
        np.clip(luma_target * 1.00, 0.0, 1.0),
        np.clip(luma_target * 1.15, 0.0, 1.0),
    ], axis=-1)

    bc_out = bc.copy()
    sm3 = scrub_mask[..., None]
    bc_out = bc_out * (1.0 - sm3) + slate_rgb * sm3

    met_out = met.copy()
    met_out = met_out * (1.0 - scrub_mask) + 0.30 * scrub_mask

    rgh_out = rgh.copy()
    rgh_out = rgh_out * (1.0 - scrub_mask) + 0.44 * scrub_mask

    # 4) UNDERSIDE NORMAL-MAP SCAN WRINKLE SUPPRESSION (Z < 0.145 on GEO-hull!)
    #    Eliminates lumpy Tripo scan creases & dents across lower belly while preserving subtle clean panel lines!
    nrm_z_fade = np.clip((0.148 - wz) / 0.012, 0.0, 1.0)
    nrm_clean_mask = (
        hull_valid.astype(np.float32)
        * nrm_z_fade
        * (1.0 - keep_bow_arch_s)
        * (1.0 - keep_cyan)
    )
    nrm_clean_mask = separable_box_blur(nrm_clean_mask, radius=2, passes=2)

    n_orig = nrm * 2.0 - 1.0
    n_orig[..., 2] = np.maximum(n_orig[..., 2], 0.20)
    n_orig /= np.maximum(np.sqrt((n_orig * n_orig).sum(axis=-1, keepdims=True)), 1e-6)

    # Keep crisp subtle engraved panel-seam high-pass from cleaned BaseColor luma
    luma_clean = 0.299 * bc_out[..., 0] + 0.587 * bc_out[..., 1] + 0.114 * bc_out[..., 2]
    luma_lp = separable_box_blur(luma_clean, radius=3, passes=2)
    panel_hp = np.clip(luma_clean - luma_lp, -0.10, 0.10)
    n_panel = sobel_normal_from_height(panel_hp, strength=0.45)

    # 78% suppression of lumpy Tripo underside normal noise + subtle crisp panel seams
    n_under_clean = np.stack([
        n_orig[..., 0] * 0.22 + n_panel[..., 0] * 0.25,
        n_orig[..., 1] * 0.22 + n_panel[..., 1] * 0.25,
        np.ones_like(luma_clean),
    ], axis=-1)
    n_under_clean /= np.maximum(np.sqrt((n_under_clean * n_under_clean).sum(axis=-1, keepdims=True)), 1e-6)

    nm3 = nrm_clean_mask[..., None]
    n_comb = n_orig * (1.0 - nm3) + n_under_clean * nm3
    n_comb /= np.maximum(np.sqrt((n_comb * n_comb).sum(axis=-1, keepdims=True)), 1e-6)
    nrm_out = np.clip(n_comb * 0.5 + 0.5, 0.0, 1.0)

    # 5) FIND 3 GUARANTEED-UNUSED UV GUTTER SLOTS & PAINT CLEAN KEEL ARMOR SWATCHES!
    #    - KEEL_SLATE  : deep uniform gunmetal-slate core matching cleaned underside hull
    #    - KEEL_PEWTER : refined lighter brushed pewter-slate for stepped armor rims & buttress fins
    #    - KEEL_TRIM   : subtle cool silver-champagne apex accent (non-muddy!)
    slots = find_unused_uv_swatches(objs_by_name, h, w, n_slots=3, box_px=24, margin_px=8)
    swatch_specs = {
        "KEEL_SLATE":  ((0.172, 0.197, 0.228), 0.30, 0.44),
        "KEEL_PEWTER": ((0.224, 0.254, 0.292), 0.36, 0.40),
        "KEEL_TRIM":   ((0.305, 0.336, 0.376), 0.44, 0.36),
    }
    swatch_uvs = {}
    emi_out = emi.copy()
    for (sname, (srgb, smet, srgh)), (x0, y0, x1, y1) in zip(swatch_specs.items(), slots):
        bc_out[y0:y1, x0:x1] = srgb
        met_out[y0:y1, x0:x1] = smet
        rgh_out[y0:y1, x0:x1] = srgh
        nrm_out[y0:y1, x0:x1] = (0.5, 0.5, 1.0)
        emi_out[y0:y1, x0:x1] = (0.0, 0.0, 0.0)
        # Inner 8x8 safe center box in normalized UV coords (zero bilinear bleed at border!)
        u0 = (x0 + 8) / float(w - 1)
        u1 = (x1 - 8) / float(w - 1)
        v0 = (y0 + 8) / float(h - 1)
        v1 = (y1 - 8) / float(h - 1)
        swatch_uvs[sname] = (u0, u1, v0, v1)
        print(f"  Painted unused gutter swatch {sname:11s} px=[{x0}:{x1},{y0}:{y1}] uv=({u0:.4f}..{u1:.4f}, {v0:.4f}..{v1:.4f})")

    # Verify bit-exact preservation of upper deck / palace / garden texels (Z > 0.20)!
    upper_check = hull_valid_raw & (pos_raw[..., 2] > 0.20)
    upper_max_diff = float(np.abs(bc_out[upper_check] - bc[upper_check]).max()) if upper_check.any() else 0.0
    assert upper_max_diff < 1e-5, f"Upper hull texels accidentally altered! max_diff={upper_max_diff}"

    # Save all 5 raw-byte PNGs cleanly (ZERO gamma double-encoding!)
    save_image_raw_png(bc_out, OUT_TEX_DIR / "StarTemple_BaseColor.png")
    save_image_raw_png(met_out, OUT_TEX_DIR / "StarTemple_Metallic.png")
    save_image_raw_png(rgh_out, OUT_TEX_DIR / "StarTemple_Roughness.png")
    save_image_raw_png(nrm_out, OUT_TEX_DIR / "StarTemple_Normal.png")
    save_image_raw_png(emi_out, OUT_TEX_DIR / "StarTemple_Emission.png")

    scrubbed_px = int((scrub_mask > 0.25).sum())
    hull_under_px = int((hull_valid_raw & (pos_raw[..., 2] < 0.175)).sum())
    remaining_bleed = int(((debleed_zone > 0.5) & (met_out > 0.38)).sum())
    stats = {
        "hull_underside_px_z_lt_0175": hull_under_px,
        "scrubbed_bleed_px": scrubbed_px,
        "scrubbed_pct_of_underside": round(scrubbed_px / max(hull_under_px, 1) * 100.0, 2),
        "remaining_met_gt_038_in_debleed_zone": remaining_bleed,
        "preserved_bow_arch_gold_px": int(keep_bow_arch.sum()),
        "preserved_wing_diamond_px": int(keep_wing_diamond.sum()),
        "normal_suppressed_px_z_lt_0148": int((nrm_clean_mask > 0.25).sum()),
        "upper_hull_max_diff": round(upper_max_diff, 6),
        "keel_uv_swatches": {k: [round(x, 4) for x in v] for k, v in swatch_uvs.items()},
    }
    print("  P4 texture de-bleed & normal stats:", json.dumps(stats))
    return stats, swatch_uvs


# =============================================================================
# STEP 2: WATERTIGHT CENTRAL KEEL RESCULPT & LOWER BELLY FAIRING (GEO-hull)
# =============================================================================
def add_closed_loft_to_bm(bm, uv_layer, rings_xyz, uv_boxes_per_strip, top_uv_box, bot_uv_box, top_cap_pt, bot_cap_pt):
    """Add a 100% closed watertight lofted shell from top ring to bottom ring with outward normals."""
    new_faces = []
    ring_verts = []
    for ring in rings_xyz:
        rv = [bm.verts.new(Vector(p)) for p in ring]
        ring_verts.append(rv)

    n = len(ring_verts[0])
    # Top cap (facing +Z, CCW from +Z)
    v_top = bm.verts.new(Vector(top_cap_pt))
    u0, u1, v0, v1 = top_uv_box
    uc, vc = 0.5 * (u0 + u1), 0.5 * (v0 + v1)
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((v_top, ring_verts[0][i], ring_verts[0][j]))
        f.smooth = False
        for l in f.loops:
            l[uv_layer].uv = (uc, vc)
        new_faces.append(f)

    # Side strips (each quad triangulated symmetrically across X=0!)
    for r_idx in range(len(ring_verts) - 1):
        ra = ring_verts[r_idx]
        rb = ring_verts[r_idx + 1]
        u0, u1, v0, v1 = uv_boxes_per_strip[r_idx]
        uc, vc = 0.5 * (u0 + u1), 0.5 * (v0 + v1)
        for i in range(n):
            j = (i + 1) % n
            # Winding so normal points outward (given ring goes CCW from +Z: 0=(0,-1), 1=(+x,-y), ..., 3=(+1,0), 6=(0,+1))
            # Check: ra[i]->rb[i] goes -Z, ra[i]->ra[j] goes CCW (+theta), cross(-Z, +theta) = +radial outward!
            # Mirror triangulation diagonal across X=0 so shading is 100% bilaterally symmetric!
            mid_x = 0.25 * (ra[i].co.x + ra[j].co.x + rb[i].co.x + rb[j].co.x)
            if mid_x >= 0.0:
                t1 = bm.faces.new((ra[i], rb[i], rb[j]))
                t2 = bm.faces.new((ra[i], rb[j], ra[j]))
            else:
                t1 = bm.faces.new((ra[i], rb[i], ra[j]))
                t2 = bm.faces.new((ra[j], rb[i], rb[j]))
            for f in (t1, t2):
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                new_faces.append(f)

    # Bottom cap (facing -Z, CW from +Z)
    v_bot = bm.verts.new(Vector(bot_cap_pt))
    u0, u1, v0, v1 = bot_uv_box
    uc, vc = 0.5 * (u0 + u1), 0.5 * (v0 + v1)
    last_r = ring_verts[-1]
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((v_bot, last_r[j], last_r[i]))
        f.smooth = False
        for l in f.loops:
            l[uv_layer].uv = (uc, vc)
        new_faces.append(f)

    bmesh.ops.recalc_face_normals(bm, faces=new_faces)
    return new_faces


def add_closed_prism_sections_to_bm(bm, uv_layer, sections_xyz, uv_box):
    """Add a 100% closed watertight convex-section fin prism (list of 4-pt or 6-pt cross-sections)."""
    new_faces = []
    sec_verts = [[bm.verts.new(Vector(p)) for p in sec] for sec in sections_xyz]
    m = len(sec_verts[0])
    u0, u1, v0, v1 = uv_box
    uc, vc = 0.5 * (u0 + u1), 0.5 * (v0 + v1)

    # Start cap
    f_start = bm.faces.new(tuple(reversed(sec_verts[0])))
    tri_s = bmesh.ops.triangulate(bm, faces=[f_start]).get("faces", [f_start])
    new_faces.extend(tri_s)

    # Side quads -> tris
    for s_idx in range(len(sec_verts) - 1):
        sa = sec_verts[s_idx]
        sb = sec_verts[s_idx + 1]
        for i in range(m):
            j = (i + 1) % m
            f1 = bm.faces.new((sa[i], sa[j], sb[j]))
            f2 = bm.faces.new((sa[i], sb[j], sb[i]))
            new_faces.extend([f1, f2])

    # End cap
    f_end = bm.faces.new(tuple(sec_verts[-1]))
    tri_e = bmesh.ops.triangulate(bm, faces=[f_end]).get("faces", [f_end])
    new_faces.extend(tri_e)

    bmesh.ops.recalc_face_normals(bm, faces=new_faces)
    for f in new_faces:
        if f.is_valid:
            f.smooth = True
            for l in f.loops:
                l[uv_layer].uv = (uc, vc)
    return new_faces


def resculpt_underside_belly_and_keel(hull_obj, swatch_uvs: dict) -> dict:
    """1) Tuck old crumpled keel cleanly inside hull & smooth choppy lower-belly fairing (watertight!).
       2) Append sleek 100% closed watertight 3-tier faceted diamond armored keel spire + 4 beveled buttress fins!"""
    bm = bmesh.new()
    bm.from_mesh(hull_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    uv_layer = bm.loops.layers.uv.active

    # Record existing face count so we can tag our brand-new CAD keel faces cleanly
    old_vert_count = len(bm.verts)

    # Identify strictly locked boundary vertices (thruster pocket openings) + 1-ring buffer around them!
    boundary_verts = set()
    for e in bm.edges:
        if e.is_boundary or len(e.link_faces) != 2:
            boundary_verts.add(e.verts[0].index)
            boundary_verts.add(e.verts[1].index)

    boundary_ring1 = set()
    for vi in boundary_verts:
        for e in bm.verts[vi].link_edges:
            boundary_ring1.add(e.other_vert(bm.verts[vi]).index)

    # -------------------------------------------------------------------------
    # 2A) CLEANLY TUCK OLD CRUMPLED KEEL SPIRE UP INTO BELLY CRADLE!
    #     Old keel sits centered at (X=0, Y=-0.015), Z in [0.000, 0.095].
    #     Lift every non-boundary vertex inside the keel ellipse up to Z >= 0.092
    #     (smoothly blending out over e in [0.72, 1.15]) so ZERO old crumpled triangles
    #     can EVER poke out through our new sleek 3-tier armored diamond keel spire!
    # -------------------------------------------------------------------------
    yc = -0.014
    tucked_count = 0
    for v in bm.verts:
        if v.index in boundary_verts:
            continue
        if v.co.z >= 0.122:
            continue
        # Normalized elliptical distance from compact central keel footprint
        ex = v.co.x / 0.098
        ey = (v.co.y - yc) / 0.162
        e_rad = math.sqrt(ex * ex + ey * ey)
        if e_rad < 1.22:
            w_tuck = 1.0 - smoothstep(0.66, 1.22, e_rad)
            w_b = 0.22 if v.index in boundary_ring1 else 1.0
            z_floor = 0.096 - 0.012 * min(e_rad, 1.0)
            if v.co.z < z_floor:
                new_z = v.co.z + (z_floor - v.co.z) * (w_tuck * w_b)
                radial_pull = 0.18 * w_tuck * w_b * (1.0 - smoothstep(0.064, 0.094, v.co.z))
                v.co.x *= (1.0 - radial_pull)
                v.co.y = yc + (v.co.y - yc) * (1.0 - radial_pull)
                v.co.z = new_z
                tucked_count += 1

    bm.normal_update()

    # -------------------------------------------------------------------------
    # 2B) SMOOTH CHOPPY LOWER-HULL BELLY FAIRING CREASES BETWEEN THE 6 THRUSTERS!
    # -------------------------------------------------------------------------
    belly_smooth_verts = [
        v for v in bm.verts
        if v.co.z < 0.138
        and -0.245 < v.co.y < 0.255
        and v.index not in boundary_verts
    ]
    for _ in range(10):
        for lam in (0.40, -0.405):
            new_pos = {}
            for v in belly_smooth_verts:
                nbrs = [e.other_vert(v) for e in v.link_edges]
                if len(nbrs) < 3:
                    continue
                avg = sum((u.co for u in nbrs), Vector((0.0, 0.0, 0.0))) / len(nbrs)
                w_z = 1.0 - smoothstep(0.110, 0.138, v.co.z)
                w_y = smoothstep(-0.245, -0.200, v.co.y) * (1.0 - smoothstep(0.210, 0.255, v.co.y))
                w_b = 0.24 if v.index in boundary_ring1 else 1.0
                delta = (avg - v.co) * (lam * w_z * w_y * w_b)
                nc = v.co + delta
                ex = nc.x / 0.092
                ey = (nc.y - yc) / 0.152
                if ex * ex + ey * ey < 0.72 and nc.z < 0.090:
                    nc.z = 0.090
                new_pos[v.index] = nc
            for vi, nc in new_pos.items():
                safe_move_if_no_flip(bm.verts[vi], nc, min_dot=0.04)
            bm.normal_update()

    # Final safety clamp on old keel interior so ZERO old verts dip below the Tier 1/2/3 envelope!
    clamped_pokethrough = 0
    for v in bm.verts:
        if v.index in boundary_verts or v.co.z >= 0.094:
            continue
        ex = v.co.x / 0.088
        ey = (v.co.y - yc) / 0.144
        if ex * ex + ey * ey < 0.85 and v.co.z < 0.090:
            v.co.z = 0.090
            clamped_pokethrough += 1

    # Re-enforce exact bilateral X-symmetry across smoothed lower belly!
    belly_sym = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=lambda v: v.co.z < 0.145 and v.index not in boundary_verts,
        max_dist=0.014,
        blend=1.0,
        center_snap_tol=0.0045,
        bvh_unmatched_blend=0.35,
        bvh_max_dist=0.014,
        weight_fn=lambda v: 1.0 - smoothstep(0.118, 0.145, v.co.z),
    )

    # Clear accidental sharp flags on the smoothed lower belly fairing (will re-mark cleanly in Step 3)
    for e in bm.edges:
        if len(e.link_faces) == 2:
            mid = 0.5 * (e.verts[0].co + e.verts[1].co)
            if mid.z < 0.132 and -0.225 < mid.y < 0.240:
                e.smooth = True

    # -------------------------------------------------------------------------
    # 2C) BUILD COMPACT, MONOLITHIC 100% CLOSED WATERTIGHT 3-TIER DIAMOND KEEL!
    #     Matches star-temple-concept-B-alt-winged.png:
    #       - Monotonically-tapered stepped armor plates (ZERO venetian-blind overhang grooves!)
    #       - Compact naval keel footprint centered under mid thrusters (Y_c = -0.014)
    #       - Upper mounting skirt flares seamlessly into smoothed belly at Z = 0.092..0.116
    #       - Crisp sharp beveled keystone apex at Z = 0.0000
    #       - 4 sleek, narrow integrated beveled armor ridge fins (Fore, Aft, Port, Starboard)
    # -------------------------------------------------------------------------
    uv_slate = swatch_uvs["KEEL_SLATE"]
    uv_pewter = swatch_uvs["KEEL_PEWTER"]
    uv_trim = swatch_uvs["KEEL_TRIM"]

    # Sculpted 8-vertex CCW bilaterally symmetric armored diamond-octagon profile
    # Every vertical armor edge has a crisp 22-50 deg turn so facets catch distinct architectural light planes!
    PROFILE_8 = [
        ( 0.00, -1.00),  # 0: sharp fore cutwater spine
        (+0.56, -0.62),  # 1: crisp fore-starboard armor facet chine
        (+1.00, -0.02),  # 2: main starboard lateral chine apex
        (+0.56, +0.60),  # 3: crisp aft-starboard armor facet chine
        ( 0.00, +1.00),  # 4: sharp aft keel spine
        (-0.56, +0.60),  # 5: mirror of 3
        (-1.00, -0.02),  # 6: mirror of 2
        (-0.56, -0.62),  # 7: mirror of 1
    ]

    def make_ring(z_val: float, rx: float, ry_fwd: float, ry_aft: float):
        pts = []
        for ux, uy in PROFILE_8:
            ry = ry_fwd if uy < 0.0 else ry_aft
            pts.append((ux * rx, yc + uy * ry, z_val))
        return pts

    # Monotonically tapering 3-tier armored diamond keel (crisp beveled architectural shelves, zero overhang blinds!)
    core_ring_specs = [
        # (z,      rx,     ry_fwd, ry_aft)
        (0.116, 0.094, 0.158, 0.145),  # 0: wide buried mounting flange cleanly inside smoothed belly
        (0.088, 0.091, 0.148, 0.135),  # 1: Tier 1 upper hull junction collar (flush with smoothed belly!)
        (0.062, 0.072, 0.117, 0.105),  # 2: Tier 1 main swept armor plate lower edge
        (0.056, 0.059, 0.096, 0.086),  # 3: Tier 1->2 crisp 45-deg pewter-slate step bevel
        (0.031, 0.042, 0.068, 0.060),  # 4: Tier 2 main swept armor core lower edge
        (0.025, 0.031, 0.051, 0.045),  # 5: Tier 2->3 crisp 45-deg pewter-slate step bevel
        (0.005, 0.013, 0.021, 0.019),  # 6: Tier 3 tapered lower armored spire base
    ]
    core_rings = [make_ring(*sp) for sp in core_ring_specs]
    strip_uvs = [
        uv_slate,   # 0->1 buried belly transition
        uv_slate,   # 1->2 Tier 1 main dark gunmetal-slate armor plates
        uv_pewter,  # 2->3 Tier 1->2 crisp beveled pewter-slate step
        uv_slate,   # 3->4 Tier 2 main dark gunmetal-slate armor plates
        uv_pewter,  # 4->5 Tier 2->3 crisp beveled pewter-slate step
        uv_slate,   # 5->6 Tier 3 lower spire dark slate plates
    ]

    keel_faces = []
    keel_faces.extend(
        add_closed_loft_to_bm(
            bm,
            uv_layer,
            core_rings,
            strip_uvs,
            top_uv_box=uv_slate,
            bot_uv_box=uv_trim,
            top_cap_pt=(0.0, yc, 0.118),
            bot_cap_pt=(0.0, yc, 0.0000),  # Exact Z_min = 0.0000!
        )
    )

    # 2D) 4 SLEEK, INTEGRATED BEVELED ARMOR RIDGE FINS (Fore, Aft, Port, Starboard!)
    #     Tucked smoothly into the belly (Z=0.104) with tapered upper roots so zero shadow notch forms!
    def make_spine_fin_sections(sign_y: float):
        if sign_y < 0:
            pts = [
                # (y_outer, z_outer, y_inner, z_inner, half_w_base, half_w_edge)
                (yc - 0.150, 0.106, yc - 0.122, 0.114, 0.0075, 0.0020),
                (yc - 0.151, 0.086, yc - 0.120, 0.096, 0.0085, 0.0022),
                (yc - 0.121, 0.060, yc - 0.092, 0.070, 0.0078, 0.0020),
                (yc - 0.071, 0.029, yc - 0.048, 0.040, 0.0064, 0.0017),
                (yc - 0.023, 0.005, yc - 0.010, 0.015, 0.0038, 0.0011),
            ]
        else:
            pts = [
                (yc + 0.138, 0.106, yc + 0.110, 0.114, 0.0075, 0.0020),
                (yc + 0.138, 0.086, yc + 0.108, 0.096, 0.0085, 0.0022),
                (yc + 0.109, 0.060, yc + 0.082, 0.070, 0.0078, 0.0020),
                (yc + 0.063, 0.029, yc + 0.042, 0.040, 0.0064, 0.0017),
                (yc + 0.020, 0.005, yc + 0.008, 0.015, 0.0038, 0.0011),
            ]
        secs = []
        for yo, zo, yi, zi, hwb, hwe in pts:
            ym = 0.55 * yo + 0.45 * yi
            zm = 0.55 * zo + 0.45 * zi
            secs.append([
                ( 0.0, yi, zi),
                (+hwb, ym, zm),
                (+hwe, yo, zo),
                (-hwe, yo, zo),
                (-hwb, ym, zm),
            ])
        return secs

    keel_faces.extend(add_closed_prism_sections_to_bm(bm, uv_layer, make_spine_fin_sections(-1.0), uv_pewter))
    keel_faces.extend(add_closed_prism_sections_to_bm(bm, uv_layer, make_spine_fin_sections(+1.0), uv_pewter))

    # Port & Starboard Sleek Integrated Lateral Armored Spine Ribs (tapered smoothly at top root into belly!)
    for sx in (+1.0, -1.0):
        lat_secs = []
        lat_specs = [
            # (x_outer, z_outer, x_inner, z_inner, y_half_base, y_half_edge)
            (0.086, 0.106, 0.068, 0.114, 0.015, 0.005),
            (0.093, 0.084, 0.073, 0.094, 0.018, 0.007),
            (0.075, 0.060, 0.056, 0.068, 0.016, 0.006),
            (0.045, 0.030, 0.030, 0.037, 0.012, 0.0045),
            (0.021, 0.012, 0.011, 0.020, 0.006, 0.0022),
        ]
        y_lat = yc - 0.002
        for xo, zo, xi, zi, yhb, yhe in lat_specs:
            xm = 0.55 * xo + 0.45 * xi
            zm = 0.55 * zo + 0.45 * zi
            sec = [
                (sx * xi, y_lat, zi),
                (sx * xm, y_lat - yhb, zm),
                (sx * xo, y_lat - yhe, zo),
                (sx * xo, y_lat + yhe, zo),
                (sx * xm, y_lat + yhb, zm),
            ]
            if sx < 0:
                sec = list(reversed(sec))
            lat_secs.append(sec)
        keel_faces.extend(add_closed_prism_sections_to_bm(bm, uv_layer, lat_secs, uv_pewter))

    # Mark crisp architectural creases (dihedral >= 17 deg) sharp on ALL new CAD keel faces!
    keel_face_set = {f for f in keel_faces if f.is_valid}
    keel_sharp = 0
    for f in keel_face_set:
        for e in f.edges:
            if len(e.link_faces) == 2:
                if e.calc_face_angle(0.0) >= math.radians(17.0):
                    e.smooth = False
                    keel_sharp += 1
                else:
                    e.smooth = True

    # Verify the new keel sub-mesh itself has ZERO boundary edges & ZERO non-manifold edges!
    keel_verts = {v for f in keel_face_set for v in f.verts}
    keel_edges = {e for f in keel_face_set for e in f.edges}
    keel_boundary = sum(1 for e in keel_edges if e.is_boundary)
    keel_nonman = sum(1 for e in keel_edges if len(e.link_faces) != 2)
    assert keel_boundary == 0, f"New keel spire not closed! boundary_edges={keel_boundary}"
    assert keel_nonman == 0, f"New keel spire non-manifold! non_manifold={keel_nonman}"

    # Verify zero old hull verts poke below Z=0.072 inside the new keel core footprint!
    old_poke = sum(
        1 for v in bm.verts
        if v.index < old_vert_count and v.co.z < 0.072 and ((v.co.x / 0.088) ** 2 + ((v.co.y - yc) / 0.145) ** 2) < 1.0
    )
    assert old_poke == 0, f"Found {old_poke} old keel vertices poking inside new keel envelope!"

    bm.normal_update()
    bm.to_mesh(hull_obj.data)
    bm.free()
    hull_obj.data.update()

    # Return index threshold (`old_vert_count`) so Weighted Normals knows exact CAD keel vs smooth belly!
    stats = {
        "old_keel_verts_tucked": tucked_count,
        "clamped_pokethrough": clamped_pokethrough,
        "belly_smooth_verts": len(belly_smooth_verts),
        "belly_symmetry": belly_sym,
        "new_keel_tris": len(keel_face_set),
        "new_keel_verts": len(keel_verts),
        "new_keel_boundary_edges": keel_boundary,
        "new_keel_non_manifold_edges": keel_nonman,
        "new_keel_sharp_edges": keel_sharp,
        "old_vert_count_threshold": old_vert_count,
    }
    print("  GEO-hull belly & tiered keel stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 3: FINAL WEIGHTED NORMALS (SMOOTH BELLY + RAZOR-CRISP CAD KEEL!)
# =============================================================================
def apply_weighted_normals_p4(obj, angle_deg: float, bc_arr: np.ndarray, mode: str, hull_new_vert_start: int = 10**9) -> dict:
    green_verts = get_green_verts(obj, bc_arr) if mode in ("hull", "garden") else set()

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

        if mode in ("hull", "garden") and (v0.index in green_verts or v1.index in green_verts):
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

        ang = e.calc_face_angle(0.0)

        if mode == "hull":
            # New CAD tiered diamond keel spire: razor-crisp architectural creases (>= 17 deg)!
            if v0.index >= hull_new_vert_start and v1.index >= hull_new_vert_start:
                if ang >= math.radians(17.0):
                    e.smooth = False
                    sharp_marked += 1
                else:
                    e.smooth = True
                continue
            # Smoothed lower hull belly fairing (between thrusters): suppress harsh scan-wrinkle black creases!
            mid = 0.5 * (v0.co + v1.co)
            if mid.z < 0.128 and -0.225 < mid.y < 0.240:
                if ang >= math.radians(54.0):
                    e.smooth = False
                    sharp_marked += 1
                else:
                    e.smooth = True
                continue

        if (not e.smooth) or (ang >= thresh_rad):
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


# =============================================================================
# STEP 4: REBIND & PACK CLEANED P4 2K PBR TEXTURES
# =============================================================================
def rebind_p4_textures(objs_by_name: dict):
    specs = [
        ("StarTemple_BaseColor", "StarTemple_BaseColor.png", "sRGB"),
        ("StarTemple_Metallic", "StarTemple_Metallic.png", "Non-Color"),
        ("StarTemple_Roughness", "StarTemple_Roughness.png", "Non-Color"),
        ("StarTemple_Normal", "StarTemple_Normal.png", "Non-Color"),
        ("StarTemple_Emission", "StarTemple_Emission.png", "sRGB"),
    ]
    new_imgs = {}
    for im_name, fname, cs in specs:
        p = OUT_TEX_DIR / fname
        img = bpy.data.images.load(str(p), check_existing=False)
        img.name = f"{im_name}_CleanP4"
        img.colorspace_settings.name = cs
        img.pack()
        new_imgs[im_name] = img

    for obj in objs_by_name.values():
        for mat in obj.data.materials:
            if not mat or not mat.node_tree:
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
# STEP 5: RENDER MATCHED-CAMERA P4 VERIFICATION VIEWS
# =============================================================================
def render_p4_views(blend_path: Path):
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("AuditSkyP4")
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

    def aim_and_render(fname, loc, look_at, lens=45.5, ortho=False, ortho_scale=1.08):
        cam.location = Vector(loc)
        direction = Vector(look_at) - cam.location
        cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        if ortho:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = ortho_scale
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lens
        scene.render.filepath = str(OUT_RENDER_DIR / fname)
        bpy.ops.render.render(write_still=True)

    # 1) TEXTURED PBR VIEWS (EXACT P3 CAMERA & LIGHTING FOR 100% APPLES-TO-APPLES COMPARISON!)
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("KeySun", 3.6, (1.00, 0.95, 0.86), (46, 10, -40), angle_deg=2.5)
    add_sun("FillSun", 1.15, (0.76, 0.87, 1.00), (62, 0, 142), angle_deg=8.0)
    add_sun("RimSun", 0.90, (1.00, 0.92, 0.78), (36, 0, 215), angle_deg=5.0)
    add_sun("UnderBounce", 1.25, (0.70, 0.90, 1.00), (-128, 0, 25), angle_deg=10.0)

    aim_and_render("p4_tex_hero34.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)

    add_sun("UnderKey", 2.2, (0.94, 0.96, 1.00), (-132, 18, -32), angle_deg=4.0)
    aim_and_render("p4_tex_underside.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # 2) RUTHLESS BARE CLAY VIEWS (EXACT P3 STUDIO CLAY LIGHTING!)
    clear_lights()
    scene.view_settings.exposure = 0.0
    bg.inputs[0].default_value = (0.18, 0.20, 0.24, 1.0)
    bg.inputs[1].default_value = 0.42

    clay_mat = bpy.data.materials.new("RuthlessStudioClay")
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
    aim_and_render("p4_clay_underside_lit.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # Crisp Side Ortho silhouette view (shows full keel silhouette, thruster alignment & bow-to-stern line!)
    clear_lights()
    add_sun("SideKey", 3.4, (1.00, 0.97, 0.92), (54, 18, -55), angle_deg=1.5)
    add_sun("SideUnder", 2.4, (0.84, 0.91, 1.00), (-126, 12, -35), angle_deg=4.0)
    add_sun("SideRim", 1.1, (1.00, 0.94, 0.84), (35, 0, 155), angle_deg=4.0)
    aim_and_render("p4_clay_side_ortho.png", (2.0, 0.0, 0.19), (0.0, 0.0, 0.19), ortho=True, ortho_scale=1.14)


# =============================================================================
# MAIN PIPELINE
# =============================================================================
def main():
    print(f"Opening Pass 3 blend: {P3_BLEND}")
    bpy.ops.wm.open_mainfile(filepath=str(P3_BLEND))
    objs = {name: bpy.data.objects[name] for name in GROUPS}

    print("\n[Audit BEFORE Pass 4] Running mandatory watertight closure check...")
    audit_before = {name: audit_watertight(objs[name]) for name in GROUPS}
    for name, a in audit_before.items():
        print(
            f"  BEFORE {name:10s}: tris={a['tris']:5d} boundary={a['boundary_edges']:4d} "
            f"non_man_gt2={a['non_manifold_gt2_or_0']:3d} loose={a['loose_verts']}"
        )

    print("\n[Step 1] Generating Pass 4 de-bled 2K PBR textures & clean underside normal map...")
    tex_stats, swatch_uvs = generate_p4_cleaned_textures(objs)

    print("\n[Step 2] Watertight central keel resculpt & lower belly fairing on GEO-hull...")
    keel_stats = resculpt_underside_belly_and_keel(objs["GEO-hull"], swatch_uvs)

    print("\n[Step 3] Final WEIGHTED_NORMAL (keep_sharp=True) across all 4 semantic groups...")
    bc_p4_arr = load_image_raw_np(OUT_TEX_DIR / "StarTemple_BaseColor.png")
    wn_stats = {
        "GEO-hull": apply_weighted_normals_p4(
            objs["GEO-hull"], 33.0, bc_p4_arr, mode="hull", hull_new_vert_start=keel_stats["old_vert_count_threshold"]
        ),
        "GEO-palace": apply_weighted_normals_p4(objs["GEO-palace"], 34.0, bc_p4_arr, mode="palace"),
        "GEO-garden": apply_weighted_normals_p4(objs["GEO-garden"], 38.0, bc_p4_arr, mode="garden"),
        "GEO-engine": apply_weighted_normals_p4(objs["GEO-engine"], 30.0, bc_p4_arr, mode="engine"),
    }

    print("\n[Step 4] Rebinding & packing cleaned Pass 4 2K PBR textures...")
    rebind_p4_textures(objs)

    print("\n[Audit AFTER Pass 4] Running mandatory watertight closure check...")
    audit_after = {name: audit_watertight(objs[name]) for name in GROUPS}
    for name in GROUPS:
        b = audit_before[name]
        a = audit_after[name]
        print(
            f"  AFTER  {name:10s}: tris={a['tris']:5d} ({a['tris']-b['tris']:+d}) "
            f"boundary={a['boundary_edges']:4d} ({a['boundary_edges']-b['boundary_edges']:+d}) "
            f"non_man_gt2={a['non_manifold_gt2_or_0']:3d} ({a['non_manifold_gt2_or_0']-b['non_manifold_gt2_or_0']:+d}) "
            f"loose={a['loose_verts']}"
        )
        assert a["boundary_edges"] <= b["boundary_edges"], (
            f"WATERTIGHT VIOLATION on {name}: boundary_edges grew {b['boundary_edges']} -> {a['boundary_edges']}"
        )
        assert a["non_manifold_gt2_or_0"] <= b["non_manifold_gt2_or_0"], (
            f"WATERTIGHT VIOLATION on {name}: non_manifold_gt2 grew {b['non_manifold_gt2_or_0']} -> {a['non_manifold_gt2_or_0']}"
        )
        assert a["loose_verts"] == 0, f"WATERTIGHT VIOLATION on {name}: loose_verts={a['loose_verts']}"

    blend_out = OUT_DIR / "star-temple-retopo10k-clean-p4.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))
    print(f"  Saved Pass 4 blend: {blend_out}")

    glb_out = OUT_DIR / "star-temple-retopo10k-clean-p4-lod0.glb"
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

    total_tris = sum(a["tris"] for a in audit_after.values())
    total_verts = sum(a["verts"] for a in audit_after.values())
    audit = {
        "pass": "clean-p4",
        "input_blend": str(P3_BLEND),
        "blend_path": str(blend_out),
        "lod0_glb_path": str(glb_out),
        "lod0_glb_bytes": glb_out.stat().st_size,
        "total_tris": total_tris,
        "total_verts": total_verts,
        "watertight_before_p4": audit_before,
        "watertight_after_p4": audit_after,
        "texture_debleed_and_normal": tex_stats,
        "keel_resculpt": keel_stats,
        "weighted_normal": wn_stats,
    }
    (OUT_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    print("\n[Step 5] Rendering Pass 4 verification views...")
    render_p4_views(blend_out)

    print("\nCLEAN_P4_DONE")
    print(json.dumps({
        "total_tris": total_tris,
        "total_verts": total_verts,
        "group_tris": {k: v["tris"] for k, v in audit_after.items()},
        "group_boundary_edges": {k: v["boundary_edges"] for k, v in audit_after.items()},
        "glb_mb": round(glb_out.stat().st_size / (1024 * 1024), 2),
    }, indent=2))


if __name__ == "__main__":
    main()
