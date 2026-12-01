"""Pass 2 Watertight Superstructure & Symmetry Polish for Star Temple Retopo 10K.

Reads Pass 1 (`retopo10k-clean-p1/star-temple-retopo10k-clean-p1.blend`, untouched) and writes
strictly watertight, UV-safe refinements to `retopo10k-clean-p2/`:
  1. Mandatory BEFORE & AFTER BMesh watertight closure audit on all 4 semantic groups
     (`GEO-hull`, `GEO-palace`, `GEO-garden`, `GEO-engine`): asserts `boundary_edges_after <= before`,
     `non_manifold_gt2_after <= before`, and `loose_verts == 0`.
  2. Twin Feathered Side Wing Towers & 3 Sweeping Side Ribs (`GEO-palace`):
     - Dead-symmetrical port/starboard span (`+-0.2540`) via smooth outer-envelope alignment,
       mutual-NN bilateral X-symmetry averaging, and BVH mirror-surface alignment for unmatched verts.
     - Gentle volume-preserving Taubin smoothing along parabolic rib spine lines + crisp sharp bevel crests.
  3. Central Cathedral & Eye of Stars Astrolabe (`GEO-palace`):
     - Clean bilateral X-symmetry across central cathedral walls, arched galleries, and 4 blade spires.
     - Trues all 4 astrolabe rings cleanly to circular arcs centered at `(0.0000, 0.0190, 0.4005)`
       around a dead-centered smooth spherical Eye of Stars orb (also heals the 2 open orb edges).
  4. Stern Crescent Horns & Octagonal Jade Pavilion (`GEO-garden`):
     - Bilateral X-symmetry on stern crescent horns (strictly leaving organic foliage/trees untouched).
     - Centers and sharpens the 8 roof hip ridges + eave ring of the octagonal jade pavilion.
  5. Watertight Sealing of Pass 1 Hull Additions + Front Prow Planter Curbs (`GEO-hull`):
     - Caps hidden open bottom/back loops on Pass 1's added staircases, curbs, bridge strip, and
       prow finial (eliminating ~270 open boundary edges!).
     - Adds slim, 100% closed watertight symmetrical triangular marble planter curbs framing the
       two front prow hedge beds (embedded 3mm into flat prow deck, mapped to clean ivory marble UV,
       ~128 tris total, ZERO open edges).
  6. Re-bakes Blender 5.3 WEIGHTED_NORMAL (`keep_sharp=True`), saves `.blend` + `audit.json`, and
     renders a fast 2-panel clay check (`p2_fast_check.png`: Hero Clay + Top-Down Clay).
"""
import json
import math
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ROOT = Path(__file__).resolve().parents[1] / 'models/star-temple/redesign-v02'
P1_DIR = ROOT / "retopo10k-clean-p1"
P1_BLEND = P1_DIR / "star-temple-retopo10k-clean-p1.blend"
P1_TEX_DIR = P1_DIR / "textures"

OUT_DIR = ROOT / "retopo10k-clean-p2"
OUT_RENDER_DIR = OUT_DIR / "renders"
OUT_DIR.mkdir(parents=True, exist_ok=True)
OUT_RENDER_DIR.mkdir(parents=True, exist_ok=True)

GROUPS = ["GEO-hull", "GEO-palace", "GEO-garden", "GEO-engine"]
IVORY_UV_BOX = (0.1025, 0.1105, 0.5945, 0.6025)
GOLD_UV_BOX = (0.7685, 0.7705, 0.7575, 0.7595)


# =============================================================================
# SHARED HELPERS & MANDATORY WATERTIGHT TOPOLOGY AUDIT
# =============================================================================
def clamp(v: float, lo: float, hi: float) -> float:
    return lo if v < lo else (hi if v > hi else v)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = clamp((x - edge0) / max(edge1 - edge0, 1e-9), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def load_image_np(path: Path) -> np.ndarray:
    im = bpy.data.images.load(str(path), check_existing=False)
    w, h = im.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(buf)
    arr = buf.reshape((h, w, 4))[..., :3].copy()
    bpy.data.images.remove(im)
    return arr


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
    """Explicit BMesh closure audit for watertightness guardrail."""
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


def get_connected_components(bm):
    """Return list of vertex-lists sorted descending by vertex count."""
    bm.verts.ensure_lookup_table()
    visited = set()
    comps = []
    for v in bm.verts:
        if v.index in visited:
            continue
        q = [v]
        visited.add(v.index)
        cverts = []
        while q:
            cur = q.pop()
            cverts.append(cur)
            for e in cur.link_edges:
                ov = e.other_vert(cur)
                if ov.index not in visited:
                    visited.add(ov.index)
                    q.append(ov)
        comps.append(cverts)
    comps.sort(key=lambda c: -len(c))
    return comps


def safe_move_if_no_flip(v, new_co: Vector, min_dot: float = 0.05) -> bool:
    """Apply vertex displacement ONLY if no adjacent face flips normal."""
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
    max_dist: float = 0.016,
    blend: float = 1.0,
    center_snap_tol: float = 0.0038,
    bvh_unmatched_blend: float = 0.0,
    bvh_max_dist: float = 0.018,
    weight_fn=None,
) -> dict:
    """Watertight, topology-preserving bilateral X-symmetry (`x <-> -x`) on masked vertices.

    1) Snaps centerline verts (`|x| < center_snap_tol`) onto `X = 0.0`.
    2) Averages mutual nearest-neighbor left/right pairs (`dist < max_dist`).
    3) Optionally nudges unmatched masked verts toward the midpoint with their mirrored surface
       via BVHTree (handles Tripo asymmetric vertex counts without touching topology!).
    """
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    masked_indices = {v.index for v in bm.verts if vert_mask_fn(v)}
    snapped = 0
    for vi in masked_indices:
        v = bm.verts[vi]
        if abs(v.co.x) < center_snap_tol:
            w = weight_fn(v) if weight_fn else 1.0
            if w > 1e-4:
                nc = Vector((v.co.x * (1.0 - w * blend), v.co.y, v.co.z))
                if safe_move_if_no_flip(v, nc):
                    snapped += 1

    # Build KDTree over masked vertices
    masked_list = sorted(masked_indices)
    idx_to_pos = {vi: i for i, vi in enumerate(masked_list)}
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
        # Build BVHTree from current masked faces to mirror-align unmatched verts smoothly!
        bvh = BVHTree.FromBMesh(bm)
        # Collect target coordinates first so moves are simultaneous & symmetric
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
            m_query = Vector((-v.co.x, v.co.y, v.co.z))
            loc, _, _, dist = bvh.find_nearest(m_query)
            if loc is not None and dist < bvh_max_dist:
                # Mirror the found opposite-side surface point back to v's side!
                target = Vector((-loc.x, loc.y, loc.z))
                nc = v.co.lerp(target, w)
                moves.append((v, nc))
        for v, nc in moves:
            if safe_move_if_no_flip(v, nc):
                bvh_nudged += 1

    bm.normal_update()
    return {"snapped": snapped, "pairs": pairs, "bvh_nudged": bvh_nudged}


# =============================================================================
# STEP 1: GEO-palace — TWIN WINGED TOWERS, 3 SIDE RIBS, CATHEDRAL & ASTROLABE
# =============================================================================
def refine_palace(pal_obj) -> dict:
    """Symmetrize wing towers & 3 ribs to +-0.2540, smooth rib spines, and true astrolabe + orb."""
    bm = bmesh.new()
    bm.from_mesh(pal_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    uv_layer = bm.loops.layers.uv.active

    comps = get_connected_components(bm)
    # Identify astrolabe/orb small components: ctr.z > 0.36 and |ctr.x| < 0.04 and len(c) < 100
    astro_comps = []
    astro_vids = set()
    for c in comps:
        if len(c) < 100:
            cz = sum(v.co.z for v in c) / len(c)
            cx = sum(v.co.x for v in c) / len(c)
            if cz > 0.36 and abs(cx) < 0.04:
                astro_comps.append(c)
                for v in c:
                    astro_vids.add(v.index)

    # 1A) Pre-align outer wing & rib X-span ([-0.2436, +0.2554] -> [-0.2540, +0.2540])
    #     and outer wing tower crest Z ([0.3796 vs 0.3894] -> 0.3860) smoothly before symmetry matching!
    non_astro_verts = [v for v in bm.verts if v.index not in astro_vids]
    pos_xmax = max(v.co.x for v in non_astro_verts)
    neg_xmin = min(v.co.x for v in non_astro_verts)
    pos_wing_zmax = max(v.co.z for v in non_astro_verts if v.co.x > 0.12)
    neg_wing_zmax = max(v.co.z for v in non_astro_verts if v.co.x < -0.12)

    target_xspan = 0.2540
    target_wing_z = 0.3865
    x_pivot = 0.1080
    z_pivot = 0.3050

    sx_pos = (target_xspan - x_pivot) / max(pos_xmax - x_pivot, 1e-5)
    sx_neg = (target_xspan - x_pivot) / max(abs(neg_xmin) - x_pivot, 1e-5)
    sz_pos = (target_wing_z - z_pivot) / max(pos_wing_zmax - z_pivot, 1e-5)
    sz_neg = (target_wing_z - z_pivot) / max(neg_wing_zmax - z_pivot, 1e-5)

    for v in non_astro_verts:
        ax = abs(v.co.x)
        if ax > x_pivot:
            wx = smoothstep(x_pivot, x_pivot + 0.028, ax)
            s_cur = sx_pos if v.co.x > 0 else sx_neg
            new_ax = x_pivot + (ax - x_pivot) * (1.0 + wx * (s_cur - 1.0))
            v.co.x = math.copysign(new_ax, v.co.x)
        if ax > 0.120 and v.co.z > z_pivot:
            wz = smoothstep(0.120, 0.150, ax) * smoothstep(z_pivot, z_pivot + 0.025, v.co.z)
            sz_cur = sz_pos if v.co.x > 0 else sz_neg
            v.co.z = z_pivot + (v.co.z - z_pivot) * (1.0 + wz * (sz_cur - 1.0))

    bm.normal_update()

    # 1B) Enforce dead-clean bilateral X-symmetry across ALL of non-astrolabe GEO-palace
    #     (central cathedral walls, 4 blade spires, arched galleries, twin winged towers & 3 sweeping ribs)!
    #     Protect vertices touching GEO-hull deck contact zone slightly? Wait: palace rests cleanly on
    #     symmetrical deck; keep boundary-edge verts smoothly aligned too (max_dist tight on boundary)!
    pal_mask = lambda v: v.index not in astro_vids
    sym1 = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=pal_mask,
        max_dist=0.016,
        blend=0.85,
        center_snap_tol=0.0036,
        bvh_unmatched_blend=0.45,
        bvh_max_dist=0.018,
    )
    sym2 = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=pal_mask,
        max_dist=0.012,
        blend=1.0,
        center_snap_tol=0.0032,
        bvh_unmatched_blend=0.40,
        bvh_max_dist=0.014,
    )

    # Final exact outer span polish so max(|X|) hits dead-symmetrical +-0.2540!
    cur_pos_x = max(v.co.x for v in non_astro_verts)
    cur_neg_x = min(v.co.x for v in non_astro_verts)
    for v in non_astro_verts:
        ax = abs(v.co.x)
        if ax > 0.145:
            wx = smoothstep(0.145, 0.215, ax)
            ref = cur_pos_x if v.co.x > 0 else abs(cur_neg_x)
            s_fin = (target_xspan - 0.145) / max(ref - 0.145, 1e-5)
            new_ax = 0.145 + (ax - 0.145) * (1.0 + wx * (s_fin - 1.0))
            v.co.x = math.copysign(new_ax, v.co.x)

    # 1C) Gentle volume-preserving Taubin smoothing along the 3 sweeping side ribs (|X| > 0.145, Z < 0.325)
    #     so parabolic rib spine lines flow like sculpted antique champagne-gold metalwork!
    rib_verts = [
        v for v in non_astro_verts
        if abs(v.co.x) > 0.145 and v.co.z < 0.325 and not any(e.is_boundary for e in v.link_edges)
    ]
    rib_set = {v.index for v in rib_verts}
    for _ in range(2):
        for lam in (0.24, -0.25):
            new_pos = {}
            for v in rib_verts:
                nbrs = [e.other_vert(v) for e in v.link_edges if e.other_vert(v).index in rib_set]
                if len(nbrs) < 2:
                    continue
                avg = sum((u.co for u in nbrs), Vector((0.0, 0.0, 0.0))) / len(nbrs)
                # Preserve crisp rib cross-section: damp movement along vertex normal so sharp edges don't round off!
                delta = avg - v.co
                n_comp = delta.dot(v.normal) * v.normal
                tang_delta = delta - 0.65 * n_comp
                new_pos[v.index] = v.co + lam * tang_delta
            for vi, nc in new_pos.items():
                safe_move_if_no_flip(bm.verts[vi], nc)
            bm.normal_update()

    # Re-apply one tiny symmetry sync on ribs after Taubin so port/starboard remain dead symmetrical
    enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=lambda v: v.index in rib_set,
        max_dist=0.010,
        blend=1.0,
        center_snap_tol=0.002,
    )

    # Mark crisp sharp edges along sweeping rib bevel crests (dihedral > 27 deg on |X| > 0.14)
    rib_sharp_edges = 0
    for e in bm.edges:
        if len(e.link_faces) == 2:
            mid = 0.5 * (e.verts[0].co + e.verts[1].co)
            if abs(mid.x) > 0.140 and mid.z < 0.335:
                if e.calc_face_angle(0.0) >= math.radians(27.0):
                    e.smooth = False
                    rib_sharp_edges += 1

    # 1D) True Astrolabe Outer/Inner Rings & Dead-Center Smooth Spherical Eye of Stars Orb!
    #     First heal the 2 boundary edges on the smaller orb component via holes_fill!
    orb_holes_filled = 0
    for c in astro_comps:
        cset = {v.index for v in c}
        bedges = [e for e in bm.edges if e.is_boundary and e.verts[0].index in cset and e.verts[1].index in cset]
        if bedges:
            # Capture average UV from component before filling
            uvs = [l[uv_layer].uv.copy() for v in c for l in v.link_loops]
            avg_uv = sum(uvs, Vector((0.0, 0.0))) / max(len(uvs), 1)
            res = bmesh.ops.holes_fill(bm, edges=bedges, sides=0)
            new_faces = res.get("faces", [])
            for nf in new_faces:
                nf.smooth = True
                for l in nf.loops:
                    l[uv_layer].uv = avg_uv
            orb_holes_filled += len(new_faces)

    bm.normal_update()
    # Recompute exact astrolabe center (dead-centered on X = 0.0000!)
    astro_origin = Vector((0.0000, 0.0190, 0.4005))
    rings_trued = 0
    orb_verts_spherized = 0

    # Classify each astrolabe component cleanly by its bounding span:
    # - Thin in Y (span_y < 0.015, span_x > 0.03): vertical XZ ring (inner or outer)
    # - Thin in Z (span_z < 0.015, span_x > 0.04): equatorial XY ring
    # - Thin in X (span_x < 0.015, span_y > 0.04): meridian YZ ring
    # - Compact in all 3 axes (span < 0.030): Eye of Stars orb sphere!
    orb_all_verts = []
    for c in astro_comps:
        pts = np.array([[v.co.x, v.co.y, v.co.z] for v in c])
        span = pts.max(axis=0) - pts.min(axis=0)
        if span[1] < 0.015 and span[0] > 0.030:
            ring_axis = Vector((0.0, 1.0, 0.0))  # XZ plane ring (inner or outer)
        elif span[2] < 0.015 and span[0] > 0.040:
            ring_axis = Vector((0.0, 0.0, 1.0))  # Equatorial XY ring
        elif span[0] < 0.015 and span[1] > 0.040:
            ring_axis = Vector((1.0, 0.0, 0.0))  # Meridian YZ ring
        else:
            orb_all_verts.extend(c)
            continue

        # Center ring cleanly onto astro_origin and gently true radial profile to crisp concentric circles!
        c_ctr = Vector(pts.mean(axis=0))
        # Preserve Z offset slightly ONLY for equatorial ring if intentionally at Z=0.403, else align to astro_origin
        target_ctr = astro_origin.copy()
        if ring_axis.z > 0.5:
            target_ctr.z = 0.4022  # subtle authentic equatorial elevation matching concept art

        # Shift component centroid cleanly onto target_ctr
        shift = target_ctr - c_ctr
        for v in c:
            v.co += shift

        # Measure radial distances in ring plane and axial offsets along ring_axis
        rads = []
        axials = []
        for v in c:
            d = v.co - target_ctr
            ax = d.dot(ring_axis)
            rvec = d - ax * ring_axis
            rads.append(rvec.length)
            axials.append(ax)
        rads_np = np.array(rads)
        axials_np = np.array(axials)
        r_med = float(np.median(rads_np))
        r_in_t = float(np.percentile(rads_np[rads_np <= r_med], 35)) if (rads_np <= r_med).any() else r_med * 0.85
        r_out_t = float(np.percentile(rads_np[rads_np > r_med], 65)) if (rads_np > r_med).any() else r_med * 1.15
        h_half = float(np.percentile(np.abs(axials_np), 80))

        # Gently true each vertex 72% toward its crisp circular inner/outer rim radius & clean axial band!
        for v in c:
            d = v.co - target_ctr
            ax = d.dot(ring_axis)
            rvec = d - ax * ring_axis
            r = rvec.length
            if r < 1e-6:
                continue
            r_dir = rvec / r
            # Smooth target radius: inner rim vs outer rim
            t_band = smoothstep(r_med - 0.0012, r_med + 0.0012, r)
            r_target = r_in_t * (1.0 - t_band) + r_out_t * t_band
            r_new = r * 0.25 + r_target * 0.75
            # Cleanly clamp axial wobble within crisp band thickness
            ax_target = math.copysign(h_half, ax) if abs(ax) > h_half * 0.45 else ax
            ax_new = ax * 0.40 + ax_target * 0.60
            v.co = target_ctr + r_dir * r_new + ring_axis * ax_new

        # Mark crisp metallic bevel edges (> 30 deg) on astrolabe rings
        cset = {v.index for v in c}
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.verts[0].index in cset and e.verts[1].index in cset:
                e.smooth = e.calc_face_angle(0.0) < math.radians(30.0)
        rings_trued += 1

    # Center & spherize the Eye of Stars orb cleanly at astro_origin (X = 0.0000)!
    if orb_all_verts:
        orb_pts = np.array([[v.co.x, v.co.y, v.co.z] for v in orb_all_verts])
        orb_ctr = Vector(orb_pts.mean(axis=0))
        shift_orb = astro_origin - orb_ctr
        for v in orb_all_verts:
            v.co += shift_orb
        radii = [((v.co - astro_origin).length) for v in orb_all_verts]
        r_sphere = float(np.median(radii))
        r_sphere = clamp(r_sphere, 0.0110, 0.0132)
        for v in orb_all_verts:
            d = v.co - astro_origin
            ln = d.length
            if ln > 1e-6:
                # 82% toward perfect smooth crystal sphere!
                new_r = ln * 0.18 + r_sphere * 0.82
                v.co = astro_origin + (d / ln) * new_r
                orb_verts_spherized += 1
        orb_set = {v.index for v in orb_all_verts}
        for e in bm.edges:
            if e.verts[0].index in orb_set or e.verts[1].index in orb_set:
                e.smooth = True
        for f in bm.faces:
            if any(v.index in orb_set for v in f.verts):
                f.smooth = True

    # Recalc normals ONLY on newly filled orb faces if any
    bm.normal_update()
    bm.to_mesh(pal_obj.data)
    bm.free()
    pal_obj.data.update()

    # Measure final wing/rib X span
    xs_after = [v.co.x for v in pal_obj.data.vertices]
    stats = {
        "x_span_before": [round(neg_xmin, 4), round(pos_xmax, 4)],
        "x_span_after": [round(min(xs_after), 4), round(max(xs_after), 4)],
        "wing_zmax_before": [round(neg_wing_zmax, 4), round(pos_wing_zmax, 4)],
        "sym_pass1": sym1,
        "sym_pass2": sym2,
        "rib_sharp_edges": rib_sharp_edges,
        "astrolabe_rings_trued": rings_trued,
        "orb_verts_spherized": orb_verts_spherized,
        "orb_holes_filled": orb_holes_filled,
    }
    print("  GEO-palace refinement stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 2: GEO-garden — STERN CRESCENT HORNS SYMMETRY & OCTAGONAL PAVILION ROOF
# =============================================================================
def refine_garden(gar_obj, bc_arr: np.ndarray) -> dict:
    """Symmetrize stern crescent horns (leaving trees untouched!) & sharpen octagonal pavilion hip ridges."""
    green_verts = get_green_verts(gar_obj, bc_arr)

    bm = bmesh.new()
    bm.from_mesh(gar_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    # Protect green foliage AND their 1-ring border so organic trees/cypresses are 100% untouched!
    foliage_protect = set(green_verts)
    for vi in list(green_verts):
        for e in bm.verts[vi].link_edges:
            foliage_protect.add(e.other_vert(bm.verts[vi]).index)

    # Also protect the two large stern canopy trees spatially (Y in [0.285, 0.370], |X| in [0.032, 0.100], Z > 0.258)
    def is_tree_zone(v) -> bool:
        return (
            v.index in foliage_protect
            or (0.280 <= v.co.y <= 0.375 and 0.032 <= abs(v.co.x) <= 0.105 and v.co.z > 0.255)
        )

    # 2A) Bilateral X-symmetry on the two Stern Crescent Horns (Y > 0.215, outer arc |X| > 0.095 or Y > 0.388)
    def horn_mask(v) -> bool:
        if is_tree_zone(v):
            return False
        return v.co.y > 0.215 and (abs(v.co.x) > 0.095 or v.co.y > 0.388)

    horn_weight = lambda v: smoothstep(0.215, 0.245, v.co.y)
    horn_sym = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=horn_mask,
        max_dist=0.015,
        blend=0.90,
        center_snap_tol=0.0035,
        bvh_unmatched_blend=0.35,
        bvh_max_dist=0.015,
        weight_fn=horn_weight,
    )

    # Crisp bevel crest sharp edges along the stern crescent horns
    horn_sharp = 0
    for e in bm.edges:
        if len(e.link_faces) == 2 and horn_mask(e.verts[0]) and horn_mask(e.verts[1]):
            if e.calc_face_angle(0.0) >= math.radians(30.0):
                e.smooth = False
                horn_sharp += 1

    # 2B) Octagonal Jade Pavilion Roof: center gently onto X=0.000, gently octa-align the 8 hip ridges,
    #     and explicitly mark the 8 radial roof hip ridges & octagonal eave rim SHARP!
    #     Locate the jade pavilion roof strictly inside |X| < 0.034, Y in [0.315, 0.388], Z > 0.274
    #     (completely clear of the flanking stern trees at |X| > 0.034!)
    pav_roof_verts = [
        v for v in bm.verts
        if abs(v.co.x) < 0.034 and 0.315 <= v.co.y <= 0.388 and 0.274 <= v.co.z <= 0.314
    ]
    pav_hip_edges_marked = 0
    pav_center = Vector((0.0, 0.352, 0.285))
    if pav_roof_verts:
        # Find exact pavilion apex (highest vertex near X=0 inside pavilion roof)
        core_top = [v for v in pav_roof_verts if abs(v.co.x) < 0.018]
        apex_v = max(core_top, key=lambda v: v.co.z) if core_top else max(pav_roof_verts, key=lambda v: v.co.z)
        pav_cx = apex_v.co.x
        pav_cy = apex_v.co.y
        pav_z_apex = apex_v.co.z
        pav_z_eave = min(v.co.z for v in pav_roof_verts)
        pav_center = Vector((0.0, pav_cy, pav_z_eave))

        # Gently nudge pavilion roof X-center toward X=0.0000 (fading at eave base so ZERO base tear)
        if abs(pav_cx) < 0.006:
            for v in pav_roof_verts:
                wz = smoothstep(pav_z_eave, pav_z_eave + 0.008, v.co.z)
                safe_move_if_no_flip(v, Vector((v.co.x - pav_cx * wz, v.co.y, v.co.z)))

        # Gently enhance octagonal 8-hip ridge definition on roof slopes (8 sectors every 45 deg,
        # offset by 22.5 deg so flat facets face cardinal +X/-X/+Y/-Y like classical octagonal pavilions!)
        pav_vset = {v.index for v in pav_roof_verts}
        for v in pav_roof_verts:
            dx = v.co.x
            dy = v.co.y - pav_cy
            r = math.hypot(dx, dy)
            if r < 0.004 or r > 0.033:
                continue
            ang = math.atan2(dy, dx)
            # Distance to nearest of 8 hip angles (k*45 + 22.5 deg)
            sector = ((ang - math.radians(22.5)) % math.radians(45.0))
            dist_to_hip = min(sector, math.radians(45.0) - sector)  # in [0, 22.5 deg]
            # On octagonal pyramid, radial distance to flat face vs hip vertex scales by 1 / cos(22.5 - dist)
            # Lift hip ridges very slightly (+0.8mm) & flatten mid-facet slightly (-0.4mm) for crisp 8-fold read!
            w_hip = 1.0 - smoothstep(0.0, math.radians(14.0), dist_to_hip)
            w_r = smoothstep(0.004, 0.012, r) * (1.0 - smoothstep(0.028, 0.033, r))
            dz_ridge = (0.0009 * w_hip - 0.0003 * (1.0 - w_hip)) * w_r
            safe_move_if_no_flip(v, Vector((v.co.x, v.co.y, v.co.z + dz_ridge)))

        bm.normal_update()

        # Mark sharp edges on:
        # 1) The 8 radial roof hip ridges (edges running radially near one of the 8 hip angles)
        # 2) Crisp pavilion roof eave rim (dihedral > 28 deg at eave skirt)
        for e in bm.edges:
            if len(e.link_faces) != 2:
                continue
            v0, v1 = e.verts[0], e.verts[1]
            if v0.index not in pav_vset or v1.index not in pav_vset:
                continue
            mid = 0.5 * (v0.co + v1.co)
            dx = mid.x
            dy = mid.y - pav_cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            sector = ((ang - math.radians(22.5)) % math.radians(45.0))
            dist_to_hip = min(sector, math.radians(45.0) - sector)

            # Check radial alignment of the edge
            ev = Vector((v1.co.x - v0.co.x, v1.co.y - v0.co.y))
            rdir = Vector((dx, dy))
            is_radial = (ev.length > 1e-5 and rdir.length > 1e-5 and abs(ev.normalized().dot(rdir.normalized())) > 0.68)
            dihedral = e.calc_face_angle(0.0)

            if (is_radial and dist_to_hip < math.radians(11.0) and dihedral >= math.radians(12.0)) or dihedral >= math.radians(28.0):
                e.smooth = False
                pav_hip_edges_marked += 1

    bm.normal_update()
    bm.to_mesh(gar_obj.data)
    bm.free()
    gar_obj.data.update()

    stats = {
        "stern_horn_symmetry": horn_sym,
        "stern_horn_sharp_edges": horn_sharp,
        "pavilion_roof_verts": len(pav_roof_verts),
        "pavilion_center": [round(pav_center.x, 4), round(pav_center.y, 4), round(pav_center.z, 4)],
        "pavilion_hip_sharp_edges": pav_hip_edges_marked,
    }
    print("  GEO-garden refinement stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 3: GEO-hull — SEAL PASS 1 OPEN SUB-SOLIDS + WATERTIGHT PROW PLANTER CURBS
# =============================================================================
def seal_pass1_open_hull_additions(bm, uv_layer) -> dict:
    """Cleanly close hidden bottom/back openings on Pass 1's added sub-solids (ONLY small comps < 300 verts).

    NEVER touches the main Tripo hull shell (3717 verts) so group seam borders remain untouched!
    Converts open flat bridge paving strip into a closed 3mm-thick embedded slab, and caps all
    staircases, cheek curbs, prow V-curb, and prow nose-cap finial so EVERY added solid has 0 open edges!
    """
    ui0, ui1, vi0, vi1 = IVORY_UV_BOX
    uic, vic = 0.5 * (ui0 + ui1), 0.5 * (vi0 + vi1)
    ug0, ug1, vg0, vg1 = GOLD_UV_BOX
    ugc, vgc = 0.5 * (ug0 + ug1), 0.5 * (vg0 + vg1)

    comps = get_connected_components(bm)
    faces_added = 0
    comps_sealed = 0
    strip_solidified = 0

    for c in comps:
        if len(c) >= 300:
            continue  # Skip main hull shell (3717 verts)!
        cset = {v.index for v in c}
        bedges = [e for e in bm.edges if e.is_boundary and e.verts[0].index in cset and e.verts[1].index in cset]
        if not bedges:
            continue

        # Special case: Pass 1's Bridge Walking-Deck Paving Strip (22 verts, 22 boundary edges — open 2D ribbon!)
        xs = [v.co.x for v in c]
        ys = [v.co.y for v in c]
        zs = [v.co.z for v in c]
        if len(c) == 22 and len(bedges) == 22 and max(abs(x) for x in xs) < 0.012 and min(ys) < -0.18:
            # Extrude the open 2D paving strip downward by 3.0mm into a 100% CLOSED watertight 3D slab!
            cfaces = list({f for v in c for f in v.link_faces})
            geom_res = bmesh.ops.extrude_face_region(bm, geom=cfaces)
            ext_verts = [g for g in geom_res["geom"] if isinstance(g, bmesh.types.BMVert)]
            for ev in ext_verts:
                ev.co.z -= 0.0030
            # Re-assign clean ivory UV and recalc normals on the new closed slab
            slab_faces = list({f for v in (c + ext_verts) for f in v.link_faces})
            for sf in slab_faces:
                sf.smooth = False
                for l in sf.loops:
                    l[uv_layer].uv = (uic, vic)
                for e in sf.edges:
                    e.smooth = False
            bmesh.ops.recalc_face_normals(bm, faces=slab_faces)
            strip_solidified += 1
            comps_sealed += 1
            continue

        # Special case: Inner Cathedral Plinth Ring (231 verts, 360-deg stair ring with seam at +-180 deg)
        # First weld its coincident start/end slice verts along the +-180 deg seam!
        if len(c) > 200 and (max(ys) - min(ys)) > 0.22 and (max(xs) - min(xs)) > 0.22:
            bmesh.ops.remove_doubles(bm, verts=c, dist=5e-4)
            bm.verts.ensure_lookup_table()
            bm.edges.ensure_lookup_table()
            c = [v for v in c if v.is_valid]
            cset = {v.index for v in c}
            bedges = [e for e in bm.edges if e.is_boundary and e.verts[0].index in cset and e.verts[1].index in cset]
            # The bottom of a closed 360-deg ring has TWO concentric circular boundary loops (r_outer & r_inner)
            # Bridge them cleanly into a closed bottom annulus!
            if bedges:
                res = bmesh.ops.bridge_loops(bm, edges=bedges)
                new_fs = res.get("faces", [])
                for nf in new_fs:
                    nf.smooth = False
                    for l in nf.loops:
                        l[uv_layer].uv = (uic, vic)
                    for e in nf.edges:
                        e.smooth = False
                all_c_faces = list({f for v in c if v.is_valid for f in v.link_faces})
                bmesh.ops.recalc_face_normals(bm, faces=all_c_faces)
                faces_added += len(new_fs)
                comps_sealed += 1
            continue

        # General case: single closed boundary opening on hidden bottom/back of staircases, cheek curbs,
        # prow V-curb, prow nose-cap finial, and bridge stairs!
        is_gold = (min(ys) < -0.49)  # Prow diamond spearhead finial uses GOLD_UV_BOX
        uc, vc = (ugc, vgc) if is_gold else (uic, vic)
        res = bmesh.ops.holes_fill(bm, edges=bedges, sides=0)
        new_fs = res.get("faces", [])
        if new_fs:
            # Triangulate any large concave N-gon bottom cap cleanly so GLTF/normal calc is rock-solid!
            tri_res = bmesh.ops.triangulate(bm, faces=new_fs)
            cap_faces = tri_res.get("faces", new_fs)
            for nf in cap_faces:
                if nf.is_valid:
                    nf.smooth = False
                    for l in nf.loops:
                        l[uv_layer].uv = (uc, vc)
                    for e in nf.edges:
                        e.smooth = False
            all_c_faces = list({f for v in c if v.is_valid for f in v.link_faces})
            bmesh.ops.recalc_face_normals(bm, faces=all_c_faces)
            faces_added += len(cap_faces)
            comps_sealed += 1

    bm.normal_update()
    return {
        "pass1_subsolids_sealed": comps_sealed,
        "bridge_strip_solidified": strip_solidified,
        "cap_faces_added": faces_added,
    }


def add_watertight_front_planter_curbs(bm, uv_layer) -> dict:
    """Build slim, 100% CLOSED WATERTIGHT symmetrical triangular marble curbs framing front prow hedges.

    Matches `star-temple-concept-B-alt-winged.png`:
      - Wraps snugly around both front triangular prow hedge beds (`|X| in [0.041, 0.114], Y in [-0.345, -0.228]`).
      - Strictly clear of Pass 1 prow V-curb (`x_in(y)`) and Lower Curved Staircase (`r = 0.247`).
      - Embedded 3.0mm into the flat lower prow marble deck (`z_bot = 0.2358`, `z_top = 0.2422`, deck = `0.2388`).
      - Closed watertight 4-sided rectangular prism loop (ZERO boundary edges, ZERO loose verts!).
      - Mapped to clean flat ivory marble UV (`IVORY_UV_BOX`), ~128 tris total across both sides.
    """
    ui0, ui1, vi0, vi1 = IVORY_UV_BOX
    uic, vic = 0.5 * (ui0 + ui1), 0.5 * (vi0 + vi1)

    # 8-vertex sleek chamfered triangular centerline loop for +X side (CCW in XY from above!)
    # Verified directly against exact FRONT MOUND coordinates:
    #   Front tip: (0.0535, -0.3430), Inner corner: (0.0410, -0.2730),
    #   Aft-inner curve: (0.0510, -0.2520) -> (0.0720, -0.2360),
    #   Aft-outer corner: (0.1110, -0.2285), Outer edge parallel to gunwale back to front tip!
    loop_pos_xy = [
        (0.0525, -0.3400),  # 0: front-inner chamfer
        (0.0455, -0.3080),  # 1: inner-front mid
        (0.0412, -0.2735),  # 2: inner corner
        (0.0495, -0.2525),  # 3: aft-inner bend
        (0.0730, -0.2360),  # 4: aft-inner mid
        (0.1095, -0.2285),  # 5: aft-outer corner
        (0.0885, -0.2790),  # 6: outer edge mid (parallel to gunwale)
        (0.0600, -0.3385),  # 7: front-outer chamfer
    ]

    half_w = 0.0021      # 4.2mm crisp architectural marble curb width
    z_bot = 0.2358       # embedded 3.0mm below flat lower prow deck (Z = 0.2388)
    z_top = 0.2422       # rises 3.4mm crisply above deck (hedges crest at 0.2466 above it!)

    tris_before = sum(len(f.verts) - 2 for f in bm.faces)
    added_faces_all = []

    for side in (1.0, -1.0):
        # Build 2D polyline in CCW order from top view for BOTH sides so outward miter normals are identical!
        if side > 0:
            pts_2d = [Vector((p[0], p[1])) for p in loop_pos_xy]
        else:
            # Mirror X and reverse order to maintain CCW orientation!
            pts_2d = [Vector((-p[0], p[1])) for p in reversed(loop_pos_xy)]

        n = len(pts_2d)
        rings = []
        for i in range(n):
            p_prev = pts_2d[(i - 1) % n]
            p_curr = pts_2d[i]
            p_next = pts_2d[(i + 1) % n]
            e1 = (p_curr - p_prev).normalized()
            e2 = (p_next - p_curr).normalized()
            # For a CCW 2D polygon, outward right-hand normal of edge (dx, dy) is (+dy, -dx)!
            n1 = Vector((e1.y, -e1.x))
            n2 = Vector((e2.y, -e2.x))
            miter = n1 + n2
            if miter.length < 1e-5:
                miter = n1
            else:
                miter.normalize()
            # Miter length clamping so sharp corners stay crisp without spikes
            cos_half = max(miter.dot(n1), 0.45)
            offset = miter * (half_w / cos_half)

            p_in = p_curr - offset
            p_out = p_curr + offset

            # 4-vert rectangular cross-section ring: [in_bot, in_top, out_top, out_bot]
            ring = [
                bm.verts.new((p_in.x, p_in.y, z_bot)),
                bm.verts.new((p_in.x, p_in.y, z_top)),
                bm.verts.new((p_out.x, p_out.y, z_top)),
                bm.verts.new((p_out.x, p_out.y, z_bot)),
            ]
            rings.append(ring)

        # Connect closed torus-prism around all n segments & all 4 faces (0 boundary edges!)
        side_faces = []
        for i in range(n):
            ra = rings[i]
            rb = rings[(i + 1) % n]
            for k in range(4):
                kn = (k + 1) % 4
                f = bm.faces.new((ra[k], ra[kn], rb[kn], rb[k]))
                f.smooth = False
                for l in f.loops:
                    l[uv_layer].uv = (uic, vic)
                for e in f.edges:
                    e.smooth = False
                side_faces.append(f)

        # Guarantee consistent outward normals on each closed curb loop!
        bmesh.ops.recalc_face_normals(bm, faces=side_faces)
        added_faces_all.extend(side_faces)

    bm.normal_update()
    tris_after = sum(len(f.verts) - 2 for f in bm.faces)
    return {"planter_curb_tris_added": tris_after - tris_before, "planter_curb_faces": len(added_faces_all)}


def refine_hull_p2(hull_obj) -> dict:
    bm = bmesh.new()
    bm.from_mesh(hull_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    uv_layer = bm.loops.layers.uv.active

    seal_stats = seal_pass1_open_hull_additions(bm, uv_layer)
    curb_stats = add_watertight_front_planter_curbs(bm, uv_layer)

    bm.to_mesh(hull_obj.data)
    bm.free()
    hull_obj.data.update()

    stats = {**seal_stats, **curb_stats}
    print("  GEO-hull P2 stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 4: HARD-SURFACE CREASES & WEIGHTED NORMALS (PRESERVING EXPLICIT SHARPS!)
# =============================================================================
def apply_weighted_normals_preserve_sharps(obj, angle_deg: float, bc_arr: np.ndarray, mode: str) -> dict:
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
# STEP 5: FAST 2-PANEL CLAY CHECK (HERO CLAY + TOP-DOWN CLAY)
# =============================================================================
def render_p2_fast_check(blend_path: Path):
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 750
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.0

    world = bpy.data.worlds.new("FastCheckSky")
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.18, 0.20, 0.24, 1.0)
    bg.inputs[1].default_value = 0.42
    scene.world = world

    def add_sun(name, energy, color, rot_deg, angle_deg=3.0):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(angle_deg)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lo)

    add_sun("ClayRakingKey", 4.3, (1.00, 0.97, 0.92), (58, 12, -48), angle_deg=1.2)
    add_sun("ClayCoolFill", 0.92, (0.72, 0.84, 1.00), (50, 0, 138), angle_deg=8.0)
    add_sun("ClayRim", 1.10, (1.00, 0.94, 0.85), (38, 0, 215), angle_deg=3.0)
    add_sun("ClayUnder", 1.05, (0.80, 0.88, 1.00), (-125, 0, 35), angle_deg=6.0)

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

    cam_d = bpy.data.cameras.new("AuditCam")
    cam = bpy.data.objects.new("AuditCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def aim_and_render(path: Path, loc, look_at, lens=45.5, ortho=False, ortho_scale=1.08, roll_z_deg=None):
        cam.location = Vector(loc)
        if roll_z_deg is not None:
            cam.rotation_euler = Euler((0.0, 0.0, math.radians(roll_z_deg)), "XYZ")
        else:
            direction = Vector(look_at) - cam.location
            cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        if ortho:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = ortho_scale
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lens
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)

    p_hero = OUT_RENDER_DIR / "p2_clay_hero34.png"
    p_top = OUT_RENDER_DIR / "p2_clay_top.png"
    aim_and_render(p_hero, (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)
    aim_and_render(p_top, (0.0, 0.0, 2.2), (0.0, 0.0, 0.22), ortho=True, ortho_scale=1.08, roll_z_deg=90.0)

    # Composite compact 2-panel side-by-side fast check using pure numpy + Blender Image API!
    def load_rgba(p: Path):
        im = bpy.data.images.load(str(p), check_existing=False)
        w, h = im.size
        buf = np.empty(w * h * 4, dtype=np.float32)
        im.pixels.foreach_get(buf)
        arr = buf.reshape((h, w, 4)).copy()
        bpy.data.images.remove(im)
        return arr

    a_h = load_rgba(p_hero)
    a_t = load_rgba(p_top)
    hh, hw, _ = a_h.shape
    pad = 16
    W = hw * 2 + pad * 3
    H = hh + pad * 2
    canvas = np.zeros((H, W, 4), dtype=np.float32)
    canvas[..., :3] = 0.08
    canvas[..., 3] = 1.0
    canvas[pad : pad + hh, pad : pad + hw] = a_h
    canvas[pad : pad + hh, pad * 2 + hw : pad * 2 + hw * 2] = a_t
    out_board = OUT_RENDER_DIR / "p2_fast_check.png"
    out_im = bpy.data.images.new(name="_tmp_p2_board", width=W, height=H, alpha=False, float_buffer=False)
    out_im.pixels.foreach_set(canvas.ravel())
    out_im.filepath_raw = str(out_board)
    out_im.file_format = "PNG"
    out_im.save()
    bpy.data.images.remove(out_im)
    print(f"  Saved 2-panel P2 fast check: {out_board}")


# =============================================================================
# MAIN PIPELINE
# =============================================================================
def main():
    print(f"Opening untouched Pass 1 blend: {P1_BLEND}")
    bpy.ops.wm.open_mainfile(filepath=str(P1_BLEND))

    objs = {name: bpy.data.objects[name] for name in GROUPS}
    bc_arr = load_image_np(P1_TEX_DIR / "StarTemple_BaseColor.png")

    print("\n[Audit BEFORE Pass 2] Running mandatory watertight closure check...")
    audit_before = {name: audit_watertight(objs[name]) for name in GROUPS}
    for name, a in audit_before.items():
        print(f"  BEFORE {name:10s}: tris={a['tris']:5d} boundary={a['boundary_edges']:4d} non_man_gt2={a['non_manifold_gt2_or_0']:3d} loose={a['loose_verts']}")

    print("\n[Step 1] GEO-palace: Wing Towers, 3 Side Ribs (+-0.254), Cathedral & Astrolabe...")
    pal_stats = refine_palace(objs["GEO-palace"])

    print("\n[Step 2] GEO-garden: Stern Crescent Horns Symmetry & Octagonal Jade Pavilion...")
    gar_stats = refine_garden(objs["GEO-garden"], bc_arr)

    print("\n[Step 3] GEO-hull: Sealing Pass 1 Open Sub-Solids + Watertight Front Prow Planter Curbs...")
    hull_stats = refine_hull_p2(objs["GEO-hull"])

    print("\n[Step 4] Re-baking Hard-Surface Creases & WEIGHTED_NORMAL (keep_sharp=True)...")
    wn_stats = {
        "GEO-hull": apply_weighted_normals_preserve_sharps(objs["GEO-hull"], 33.0, bc_arr, mode="hull"),
        "GEO-palace": apply_weighted_normals_preserve_sharps(objs["GEO-palace"], 34.0, bc_arr, mode="palace"),
        "GEO-garden": apply_weighted_normals_preserve_sharps(objs["GEO-garden"], 38.0, bc_arr, mode="garden"),
        "GEO-engine": {"preserved_from_p1": True},
    }

    print("\n[Audit AFTER Pass 2] Running mandatory watertight closure check...")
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
        # MANDATORY WATERTIGHT GUARDRAIL ASSERTIONS!
        assert a["boundary_edges"] <= b["boundary_edges"], (
            f"WATERTIGHT VIOLATION on {name}: boundary_edges grew {b['boundary_edges']} -> {a['boundary_edges']}"
        )
        assert a["non_manifold_gt2_or_0"] <= b["non_manifold_gt2_or_0"], (
            f"WATERTIGHT VIOLATION on {name}: non_manifold_gt2 grew {b['non_manifold_gt2_or_0']} -> {a['non_manifold_gt2_or_0']}"
        )
        assert a["loose_verts"] == 0, f"WATERTIGHT VIOLATION on {name}: loose_verts={a['loose_verts']}"

    blend_out = OUT_DIR / "star-temple-retopo10k-clean-p2.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))
    print(f"  Saved Pass 2 blend: {blend_out}")

    total_tris = sum(a["tris"] for a in audit_after.values())
    total_verts = sum(a["verts"] for a in audit_after.values())
    audit = {
        "pass": "clean-p2",
        "input_blend": str(P1_BLEND),
        "blend_path": str(blend_out),
        "total_tris": total_tris,
        "total_verts": total_verts,
        "watertight_before": audit_before,
        "watertight_after": audit_after,
        "palace_refinement": pal_stats,
        "garden_refinement": gar_stats,
        "hull_p2_refinement": hull_stats,
        "weighted_normal": wn_stats,
    }
    (OUT_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    print("\n[Step 5] Rendering fast 2-panel clay check (p2_fast_check.png)...")
    render_p2_fast_check(blend_out)
    print("\nCLEAN_P2_DONE")


if __name__ == "__main__":
    main()
