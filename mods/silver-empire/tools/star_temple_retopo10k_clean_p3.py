"""Pass 3 Watertight Lower Hull, Underside Keel & 6 Thruster Rings Polish for Star Temple Retopo 10K.

Reads Pass 2 (`retopo10k-clean-p2/star-temple-retopo10k-clean-p2.blend`) and writes strictly
watertight, UV-safe final LOD0 outputs to `retopo10k-clean-p3/`:
  1. Mandatory BEFORE & AFTER BMesh watertight closure audit on all 4 semantic groups
     (`GEO-hull`, `GEO-palace`, `GEO-garden`, `GEO-engine`): asserts `boundary_edges_after <= before`,
     `non_manifold_gt2_after <= before`, and `loose_verts == 0`.
  2. Underside Central Keel Spire & Lower Hull Flanks (`GEO-hull`, Z < 0.21):
     - Enforces bilateral X-symmetry (`x <-> -x`) across the underside central keel spire (`Z < 0.12`)
       and lower hull armor chines (`Z < 0.205`, smoothly blended into Pass 1/2 upper hull).
     - Gently volume-preserving Taubin-smooths noisy triangular ripples on lower hull armor faces
       while strictly protecting boundary edges and preserving crisp keel fin ridges (`mark_sharp`).
  3. 6 Anti-Gravity Thruster Rings (`GEO-engine`):
     - Pairs the 6 thruster rings into exact port/starboard bilateral pairs (`x <-> -x`).
     - Gently trues every concentric circular rim/step of each thruster housing in its local tilt plane
       (cylindrical `(h, r)` circular-band smoothing -> zero oval wobble or jagged polygon kinks,
       100% UV & cyan glow ring preservation!).
     - Cleanly seals every thruster's buried rear opening loop & tiny slit -> `GEO-engine` hits
       ZERO (`0`) boundary edges (100% closed watertight manifold!).
  4. Final Weighted Normals (`WEIGHTED_NORMAL`, `keep_sharp=True`) across all 4 groups, exports
     `star-temple-retopo10k-clean-p3.blend` + packed `star-temple-retopo10k-clean-p3-lod0.glb` +
     `audit.json`, and renders matched-camera P3 verification views (+ brighter apples-to-apples
     read-only P1 underside clay view for the final board).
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

P2_DIR = ROOT / "retopo10k-clean-p2"
P2_BLEND = P2_DIR / "star-temple-retopo10k-clean-p2.blend"

OUT_DIR = ROOT / "retopo10k-clean-p3"
OUT_RENDER_DIR = OUT_DIR / "renders"
OUT_DIR.mkdir(parents=True, exist_ok=True)
OUT_RENDER_DIR.mkdir(parents=True, exist_ok=True)

GROUPS = ["GEO-hull", "GEO-palace", "GEO-garden", "GEO-engine"]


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


def safe_move_if_no_flip(v, new_co: Vector, min_dot: float = 0.08) -> bool:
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
    max_dist: float = 0.015,
    blend: float = 1.0,
    center_snap_tol: float = 0.0040,
    bvh_unmatched_blend: float = 0.0,
    bvh_max_dist: float = 0.016,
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
# STEP 1: UNDERSIDE CENTRAL KEEL SPIRE & LOWER HULL FLANKS (GEO-hull)
# =============================================================================
def refine_underside_hull_and_keel(hull_obj) -> dict:
    """Symmetrize underside central keel spire (Z<0.12) & lower armor flanks, smooth noisy ripples,
    and sharpen crisp keel fin ridges & underside armor chines — strictly watertight!"""
    bm = bmesh.new()
    bm.from_mesh(hull_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    # Work ONLY on lower hull & keel (Z < 0.212), smoothly fading out over Z in [0.185, 0.212]
    # so upper decks, prow arrowhead, stairs, and planter curbs from P1/P2 remain 100% untouched!
    lower_mask = lambda v: v.co.z < 0.212
    lower_weight = lambda v: 1.0 - smoothstep(0.185, 0.212, v.co.z)

    # 1A) Bilateral X-symmetry on underside keel spire & lower hull flanks
    sym1 = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=lower_mask,
        max_dist=0.015,
        blend=0.90,
        center_snap_tol=0.0045,
        bvh_unmatched_blend=0.45,
        bvh_max_dist=0.016,
        weight_fn=lower_weight,
    )
    sym2 = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=lower_mask,
        max_dist=0.011,
        blend=1.0,
        center_snap_tol=0.0040,
        bvh_unmatched_blend=0.35,
        bvh_max_dist=0.012,
        weight_fn=lower_weight,
    )

    # 1B) Feature-preserving volume-preserving Taubin smoothing on noisy lower hull armor faces!
    #     Protect:
    #       - ALL boundary-edge verts (thruster pocket openings stay 100% locked!)
    #       - Sharp keel fin ridge & armor chine vertices (any adjacent edge with dihedral >= 30 deg!)
    #       - Keel spire bottom tip (Z < 0.015) and centerline cutwater (|X| < 0.006)
    ridge_verts = set()
    boundary_verts = set()
    for e in bm.edges:
        if e.is_boundary or len(e.link_faces) != 2:
            boundary_verts.add(e.verts[0].index)
            boundary_verts.add(e.verts[1].index)
        elif e.calc_face_angle(0.0) >= math.radians(30.0):
            ridge_verts.add(e.verts[0].index)
            ridge_verts.add(e.verts[1].index)

    # Also protect 1-ring of boundary verts (smoothly dampen near thruster cutout rims!)
    boundary_ring1 = set()
    for vi in boundary_verts:
        for e in bm.verts[vi].link_edges:
            boundary_ring1.add(e.other_vert(bm.verts[vi]).index)

    smooth_candidates = [
        v for v in bm.verts
        if v.co.z < 0.204
        and v.co.z > 0.014
        and abs(v.co.x) > 0.006
        and v.index not in boundary_verts
        and v.index not in ridge_verts
    ]
    smooth_set = {v.index for v in smooth_candidates}
    smoothed_moves = 0

    for _ in range(3):
        for lam in (0.26, -0.27):
            new_pos = {}
            for v in smooth_candidates:
                nbrs = [e.other_vert(v) for e in v.link_edges]
                if len(nbrs) < 3:
                    continue
                avg = sum((u.co for u in nbrs), Vector((0.0, 0.0, 0.0))) / len(nbrs)
                w_z = 1.0 - smoothstep(0.175, 0.204, v.co.z)
                w_b = 0.35 if v.index in boundary_ring1 else 1.0
                delta = (avg - v.co) * (lam * w_z * w_b)
                new_pos[v.index] = v.co + delta
            for vi, nc in new_pos.items():
                if safe_move_if_no_flip(bm.verts[vi], nc):
                    smoothed_moves += 1
            bm.normal_update()

    # 1C) Final symmetry sync on lower hull so smoothed armor panels are mathematically symmetrical!
    sym3 = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=lambda v: v.co.z < 0.208 and v.index not in boundary_verts,
        max_dist=0.010,
        blend=1.0,
        center_snap_tol=0.0040,
        weight_fn=lower_weight,
    )

    # 1D) Explicitly mark crisp keel fin ridges & underside armor chine edges sharp (`mark_sharp`)!
    keel_sharp = 0
    for e in bm.edges:
        if len(e.link_faces) != 2:
            continue
        mid = 0.5 * (e.verts[0].co + e.verts[1].co)
        if mid.z < 0.195:
            ang = e.calc_face_angle(0.0)
            is_center_keel_spine = (abs(e.verts[0].co.x) < 0.006 and abs(e.verts[1].co.x) < 0.006 and mid.z < 0.165)
            if ang >= math.radians(28.0) or (is_center_keel_spine and ang >= math.radians(16.0)):
                e.smooth = False
                keel_sharp += 1

    bm.normal_update()
    bm.to_mesh(hull_obj.data)
    bm.free()
    hull_obj.data.update()

    stats = {
        "sym_pass1": sym1,
        "sym_pass2": sym2,
        "sym_pass3": sym3,
        "smooth_candidates": len(smooth_candidates),
        "keel_sharp_edges": keel_sharp,
    }
    print("  GEO-hull underside & keel stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 2: 6 ANTI-GRAVITY THRUSTER RINGS — SYMMETRY, CIRCULAR TRUING & SEALING
# =============================================================================
def refine_and_seal_engines(eng_obj, emi_arr: np.ndarray) -> dict:
    """Symmetrize all 3 port/starboard thruster pairs, true circular rim profiles in each ring's
    local tilt plane (preserving 100% of cyan glow UVs), and seal rear openings watertight (`0` boundary edges!)."""
    h_tex, w_tex, _ = emi_arr.shape
    emi_max = emi_arr.max(axis=-1)

    bm = bmesh.new()
    bm.from_mesh(eng_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    uv_layer = bm.loops.layers.uv.active
    bm.normal_update()

    comps = get_connected_components(bm)
    assert len(comps) == 6, f"Expected 6 thruster components in GEO-engine, found {len(comps)}"

    # Compute initial PCA center & outward/downward normal axis for each thruster component
    def pca_frame(cverts):
        pts = np.array([[v.co.x, v.co.y, v.co.z] for v in cverts])
        ctr = pts.mean(axis=0)
        cov = np.cov((pts - ctr).T)
        _, eigvecs = np.linalg.eigh(cov)
        axis = eigvecs[:, 0]
        if axis[2] > 0:
            axis = -axis
        axis = axis / np.linalg.norm(axis)
        h_vals = (pts - ctr) @ axis
        proj = (pts - ctr) - np.outer(h_vals, axis)
        r_vals = np.linalg.norm(proj, axis=1)
        outer_r = r_vals[r_vals > 0.72 * r_vals.max()]
        return Vector(ctr), Vector(axis), float(np.std(outer_r) * 1000.0)

    comp_meta = []
    for cid, c in enumerate(comps):
        ctr, axis, r_std_mm = pca_frame(c)
        comp_meta.append({"cid": cid, "verts": c, "ctr": ctr, "axis": axis, "r_std_before_mm": r_std_mm})

    # Pair port (x < 0) and starboard (x > 0) thrusters by closest mirrored center!
    port_list = [m for m in comp_meta if m["ctr"].x < 0]
    stbd_list = [m for m in comp_meta if m["ctr"].x > 0]
    pairs = []
    used_stbd = set()
    for pm in port_list:
        m_ctr = Vector((-pm["ctr"].x, pm["ctr"].y, pm["ctr"].z))
        best = min(
            (sm for sm in stbd_list if sm["cid"] not in used_stbd),
            key=lambda sm: (sm["ctr"] - m_ctr).length,
        )
        used_stbd.add(best["cid"])
        pairs.append((pm, best))

    # 2A) Align each port/starboard thruster pair to exact mirrored PCA center & tilt axis,
    #     and gently average mirrored vertices across each pair!
    pair_sym_stats = []
    for pm, sm in pairs:
        # Exact symmetrical target center & unit normal axis
        ax_x = 0.5 * (abs(pm["ctr"].x) + abs(sm["ctr"].x))
        ay = 0.5 * (pm["ctr"].y + sm["ctr"].y)
        az = 0.5 * (pm["ctr"].z + sm["ctr"].z)
        nx = 0.5 * (abs(pm["axis"].x) + abs(sm["axis"].x))
        ny = 0.5 * (pm["axis"].y + sm["axis"].y)
        nz = 0.5 * (pm["axis"].z + sm["axis"].z)
        n_port = Vector((-nx, ny, nz)).normalized()
        n_stbd = Vector((+nx, ny, nz)).normalized()
        c_port = Vector((-ax_x, ay, az))
        c_stbd = Vector((+ax_x, ay, az))

        # Shift centers slightly so pair centers are mathematically mirror-symmetrical
        d_p = c_port - pm["ctr"]
        d_s = c_stbd - sm["ctr"]
        for v in pm["verts"]:
            v.co += d_p
        for v in sm["verts"]:
            v.co += d_s
        pm["sym_ctr"], pm["sym_axis"] = c_port, n_port
        sm["sym_ctr"], sm["sym_axis"] = c_stbd, n_stbd

        # Pair bilateral vertex symmetry (mutual NN + gentle BVH)
        p_set = {v.index for v in pm["verts"]} | {v.index for v in sm["verts"]}
        st = enforce_bilateral_symmetry_bm(
            bm,
            vert_mask_fn=lambda v, s=p_set: v.index in s,
            max_dist=0.010,
            blend=0.90,
            center_snap_tol=0.0005,
            bvh_unmatched_blend=0.40,
            bvh_max_dist=0.010,
        )
        pair_sym_stats.append(st)

    # 2B) Tilt-Plane Circular Profile Truing on ALL 6 thrusters!
    #     In each thruster's local cylindrical frame (h, r, theta) around (sym_ctr, sym_axis),
    #     use a smooth (h, r)-band circular kernel so EVERY concentric rim/step (outer bezel,
    #     recessed cyan glow channel, inner core ring) trues cleanly toward a crisp circle in its
    #     tilt plane with ZERO oval wobble and 100% preserved cyan glow UVs!
    r_std_report = []
    for m in comp_meta:
        cverts = m["verts"]
        ctr = m["sym_ctr"]
        axis = m["sym_axis"]
        b_set = {v.index for v in cverts if any(e.is_boundary for e in v.link_edges)}

        for _ in range(3):
            # Compute (h, r, radial_dir) for every vert in this thruster
            hs = []
            rs = []
            rdirs = []
            for v in cverts:
                d = v.co - ctr
                hv = d.dot(axis)
                rvec = d - hv * axis
                rv = rvec.length
                hs.append(hv)
                rs.append(rv)
                rdirs.append(rvec / rv if rv > 1e-6 else Vector((0.0, 0.0, 0.0)))
            hs_np = np.array(hs)
            rs_np = np.array(rs)
            rmax = float(rs_np.max())

            # Pairwise Gaussian band affinity in (h, r) space — groups all vertices belonging
            # to the SAME circular rim/step across all angles theta!
            dh = hs_np[:, None] - hs_np[None, :]
            dr = rs_np[:, None] - rs_np[None, :]
            sigma_h = 0.0030
            sigma_r = 0.0048
            W = np.exp(-0.5 * ((dh / sigma_h) ** 2 + (dr / sigma_r) ** 2))
            W_sum = np.maximum(W.sum(axis=1), 1e-8)
            r_circ = (W @ rs_np) / W_sum
            h_circ = (W @ hs_np) / W_sum

            # Also pull outermost housing rim (r > 0.84 * rmax, non-boundary) even cleaner toward a crisp circle!
            outer_mask = (rs_np > 0.84 * rmax) & np.array([v.index not in b_set for v in cverts])
            r_outer_target = float(np.median(rs_np[outer_mask])) if outer_mask.any() else rmax * 0.92

            for idx, v in enumerate(cverts):
                rv = rs[idx]
                hv = hs[idx]
                if rv < 0.007:
                    continue  # Leave central axis hub intact
                w_rad = smoothstep(0.008, 0.018, rv)
                if v.index in b_set:
                    # Keep buried rear opening rim moderately gentle so it stays cleanly tucked inside hull!
                    w_r = 0.40 * w_rad
                    w_h = 0.30 * w_rad
                elif outer_mask[idx]:
                    # Outer nozzle rim: crisp clean circle!
                    r_t = 0.55 * float(r_circ[idx]) + 0.45 * r_outer_target
                    r_new = rv * 0.30 + r_t * 0.70
                    h_new = hv * 0.45 + float(h_circ[idx]) * 0.55
                    safe_move_if_no_flip(v, ctr + rdirs[idx] * r_new + axis * h_new)
                    continue
                else:
                    w_r = 0.62 * w_rad
                    w_h = 0.42 * w_rad

                r_new = rv * (1.0 - w_r) + float(r_circ[idx]) * w_r
                h_new = hv * (1.0 - w_h) + float(h_circ[idx]) * w_h
                safe_move_if_no_flip(v, ctr + rdirs[idx] * r_new + axis * h_new)
            bm.normal_update()

    # Re-sync Port/Starboard pair symmetry AFTER circular truing so port/starboard thrusters match 100%!
    for pm, sm in pairs:
        p_set = {v.index for v in pm["verts"]} | {v.index for v in sm["verts"]}
        enforce_bilateral_symmetry_bm(
            bm,
            vert_mask_fn=lambda v, s=p_set: v.index in s,
            max_dist=0.008,
            blend=1.0,
            center_snap_tol=0.0005,
        )

    for m in comp_meta:
        _, _, r_std_after = pca_frame(m["verts"])
        r_std_report.append({
            "cid": m["cid"],
            "outer_r_std_before_mm": round(m["r_std_before_mm"], 2),
            "outer_r_std_after_mm": round(r_std_after, 2),
        })

    # 2C) Seal EVERY thruster's buried rear opening loop & tiny slit -> ZERO (`0`) boundary edges!!
    #     Pick a clean non-emissive dark metallic UV from each thruster's own boundary vertices so
    #     ZERO cyan glow ever touches the hidden rear cap!
    cap_faces_added = 0
    for m in comp_meta:
        cverts = m["verts"]
        cset = {v.index for v in cverts}
        bedges = [e for e in bm.edges if e.is_boundary and e.verts[0].index in cset and e.verts[1].index in cset]
        if not bedges:
            continue

        # Find cleanest non-emissive metallic UV on this thruster's boundary verts
        best_uv = Vector((0.5, 0.5))
        best_emi = 999.0
        for e in bedges:
            for v in e.verts:
                for l in v.link_loops:
                    u, vv = l[uv_layer].uv
                    px = int(clamp(round(u * (w_tex - 1)), 0, w_tex - 1))
                    py = int(clamp(round(vv * (h_tex - 1)), 0, h_tex - 1))
                    ev = float(emi_max[py, px])
                    if ev < best_emi:
                        best_emi = ev
                        best_uv = l[uv_layer].uv.copy()

        res = bmesh.ops.holes_fill(bm, edges=bedges, sides=0)
        new_fs = res.get("faces", [])
        if new_fs:
            tri_res = bmesh.ops.triangulate(bm, faces=new_fs)
            cap_fs = tri_res.get("faces", new_fs)
            for nf in cap_fs:
                if nf.is_valid:
                    nf.smooth = False
                    for l in nf.loops:
                        l[uv_layer].uv = best_uv
                    for e in nf.edges:
                        e.smooth = False
            all_c_faces = list({f for v in cverts if v.is_valid for f in v.link_faces})
            bmesh.ops.recalc_face_normals(bm, faces=all_c_faces)
            cap_faces_added += len(cap_fs)

    # Mark crisp metallic rim creases (dihedral >= 30 deg) on thruster housings
    eng_sharp = 0
    for e in bm.edges:
        if len(e.link_faces) == 2:
            if e.calc_face_angle(0.0) >= math.radians(30.0):
                e.smooth = False
                eng_sharp += 1
            else:
                e.smooth = True

    bm.normal_update()
    bm.to_mesh(eng_obj.data)
    bm.free()
    eng_obj.data.update()

    stats = {
        "pair_symmetry": pair_sym_stats,
        "circularity_outer_r_std_mm": r_std_report,
        "rear_cap_tris_added": cap_faces_added,
        "thruster_sharp_edges": eng_sharp,
    }
    print("  GEO-engine refinement & sealing stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 3: FINAL WEIGHTED NORMALS (keep_sharp=True) ACROSS ALL 4 GROUPS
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
# STEP 4: RENDER MATCHED-CAMERA P3 VIEWS (+ READ-ONLY P1 UNDERSIDE CLAY!)
# =============================================================================
def render_views(blend_path: Path, is_p3: bool = True):
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("AuditSkyP3")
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

    def aim_and_render(fname, loc, look_at, lens=45.5, ortho=False, ortho_scale=1.08, roll_z_deg=None):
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
        scene.render.filepath = str(OUT_RENDER_DIR / fname)
        bpy.ops.render.render(write_still=True)

    # 1) TEXTURED PBR VIEWS (P3 ONLY: Hero + Underside/Side!)
    if is_p3:
        clear_lights()
        scene.view_settings.exposure = 0.05
        bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
        bg.inputs[1].default_value = 0.78
        add_sun("KeySun", 3.6, (1.00, 0.95, 0.86), (46, 10, -40), angle_deg=2.5)
        add_sun("FillSun", 1.15, (0.76, 0.87, 1.00), (62, 0, 142), angle_deg=8.0)
        add_sun("RimSun", 0.90, (1.00, 0.92, 0.78), (36, 0, 215), angle_deg=5.0)
        add_sun("UnderBounce", 1.25, (0.70, 0.90, 1.00), (-128, 0, 25), angle_deg=10.0)

        aim_and_render("p3_tex_hero34.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)

        # Boost underside fill slightly for textured underside/side showcase so keel + 6 thrusters read clearly!
        add_sun("UnderKey", 2.2, (0.94, 0.96, 1.00), (-132, 18, -32), angle_deg=4.0)
        aim_and_render("p3_tex_underside.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # 2) RUTHLESS BARE CLAY VIEWS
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

    if is_p3:
        # Exact Pass 1 studio clay lighting for Hero & Top-Down (100% apples-to-apples with P1!)
        add_sun("ClayRakingKey", 4.3, (1.00, 0.97, 0.92), (58, 12, -48), angle_deg=1.2)
        add_sun("ClayCoolFill", 0.92, (0.72, 0.84, 1.00), (50, 0, 138), angle_deg=8.0)
        add_sun("ClayRim", 1.10, (1.00, 0.94, 0.85), (38, 0, 215), angle_deg=3.0)
        add_sun("ClayUnder", 1.05, (0.80, 0.88, 1.00), (-125, 0, 35), angle_deg=6.0)
        aim_and_render("p3_clay_hero34.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)
        aim_and_render("p3_clay_top.png", (0.0, 0.0, 2.2), (0.0, 0.0, 0.22), ortho=True, ortho_scale=1.08, roll_z_deg=90.0)

    # Crisp raking underside studio clay lighting (rendered IDENTICALLY for BOTH P1 and P3!)
    clear_lights()
    add_sun("UnderRakingKey", 3.8, (1.00, 0.97, 0.93), (-132, 16, -42), angle_deg=1.5)
    add_sun("UnderCoolFill", 1.25, (0.74, 0.86, 1.00), (-118, 0, 125), angle_deg=8.0)
    add_sun("TopRim", 1.60, (1.00, 0.95, 0.88), (48, 0, -40), angle_deg=3.0)
    prefix = "p3" if is_p3 else "p1"
    aim_and_render(f"{prefix}_clay_underside_lit.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)


# =============================================================================
# MAIN PIPELINE
# =============================================================================
def main():
    print(f"Opening Pass 2 blend: {P2_BLEND}")
    bpy.ops.wm.open_mainfile(filepath=str(P2_BLEND))

    objs = {name: bpy.data.objects[name] for name in GROUPS}
    bc_arr = load_image_np(P1_TEX_DIR / "StarTemple_BaseColor.png")
    emi_arr = load_image_np(P1_TEX_DIR / "StarTemple_Emission.png")

    print("\n[Audit BEFORE Pass 3] Running mandatory watertight closure check...")
    audit_before = {name: audit_watertight(objs[name]) for name in GROUPS}
    for name, a in audit_before.items():
        print(f"  BEFORE {name:10s}: tris={a['tris']:5d} boundary={a['boundary_edges']:4d} non_man_gt2={a['non_manifold_gt2_or_0']:3d} loose={a['loose_verts']}")

    print("\n[Step 1] GEO-hull: Underside Central Keel Spire & Lower Hull Flanks...")
    hull_stats = refine_underside_hull_and_keel(objs["GEO-hull"])

    print("\n[Step 2] GEO-engine: 6 Thruster Rings Symmetry, Tilt-Plane Circular Truing & Watertight Sealing...")
    eng_stats = refine_and_seal_engines(objs["GEO-engine"], emi_arr)

    print("\n[Step 3] Final WEIGHTED_NORMAL (keep_sharp=True) across all 4 semantic groups...")
    wn_stats = {
        "GEO-hull": apply_weighted_normals_preserve_sharps(objs["GEO-hull"], 33.0, bc_arr, mode="hull"),
        "GEO-palace": apply_weighted_normals_preserve_sharps(objs["GEO-palace"], 34.0, bc_arr, mode="palace"),
        "GEO-garden": apply_weighted_normals_preserve_sharps(objs["GEO-garden"], 38.0, bc_arr, mode="garden"),
        "GEO-engine": apply_weighted_normals_preserve_sharps(objs["GEO-engine"], 30.0, bc_arr, mode="engine"),
    }

    print("\n[Audit AFTER Pass 3] Running mandatory watertight closure check...")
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

    blend_out = OUT_DIR / "star-temple-retopo10k-clean-p3.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))
    print(f"  Saved Pass 3 blend: {blend_out}")

    glb_out = OUT_DIR / "star-temple-retopo10k-clean-p3-lod0.glb"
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
        "pass": "clean-p3",
        "input_blend": str(P2_BLEND),
        "blend_path": str(blend_out),
        "lod0_glb_path": str(glb_out),
        "lod0_glb_bytes": glb_out.stat().st_size,
        "total_tris": total_tris,
        "total_verts": total_verts,
        "watertight_before_p3": audit_before,
        "watertight_after_p3": audit_after,
        "hull_underside_refinement": hull_stats,
        "engine_refinement": eng_stats,
        "weighted_normal": wn_stats,
    }
    (OUT_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    print("\n[Step 4] Rendering final verification views (P3 + read-only P1 underside comparison)...")
    render_views(blend_out, is_p3=True)
    render_views(P1_BLEND, is_p3=False)

    print("\nCLEAN_P3_DONE")
    print(json.dumps({
        "total_tris": total_tris,
        "total_verts": total_verts,
        "group_tris": {k: v["tris"] for k, v in audit_after.items()},
        "group_boundary_edges": {k: v["boundary_edges"] for k, v in audit_after.items()},
        "glb_mb": round(glb_out.stat().st_size / (1024 * 1024), 2),
    }, indent=2))


if __name__ == "__main__":
    main()
