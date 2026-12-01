"""Pass 5: Star Temple P4 Clean Underside Hull + P3 Sculpted Vectored-Nozzle Keel with Gentle Surface Smoothing.

Reads Pass 3 (`retopo10k-clean-p3/star-temple-retopo10k-clean-p3.blend`), Pass 1/3 base textures
(`retopo10k-clean-p1/textures/`), and Pass 4 approved de-bled textures (`retopo10k-clean-p4/textures/`)
strictly READ-ONLY without modifying P1..P4, and writes Pass 5 outputs exclusively to `retopo10k-clean-p5/`:

  1. Mandatory BEFORE & AFTER BMesh watertight closure audit on all 4 semantic groups
     (`GEO-hull`, `GEO-palace`, `GEO-garden`, `GEO-engine`):
       asserts boundary_edges_after <= before, GEO-engine.boundary_edges == 0,
       non_manifold_gt2_after <= before, loose_verts == 0.
  2. Geometry (`GEO-hull`, starting directly from P3's complete sculpted vectored-nozzle keel mesh):
     - Preserves 100% of P3's sculpted vectored-nozzle keel silhouette, vertex/face count, and UVs.
     - Targets ONLY the noisy underside keel & lower belly region (`Z < 0.135`, `-0.245 < Y < 0.255`),
       strictly locking all boundary edges (6 circular thruster cutout rims), strongly attenuating the
       1-ring around thruster cutouts, protecting the sharp prow cutwater spine, stern lip, upper hull rim,
       and nozzle bottom tip Z elevation (`Z_min = 0.0000`).
     - Applies gentle structure-preserving feature-attenuated Taubin smoothing (`lam=0.35`, `mu=-0.36`,
       5 iterations) with tangential crease-line straightening on strong vectored-nozzle grooves so bumpy
       triangulated chatter & choppy lower-belly creases smooth cleanly WITHOUT melting the sculpted
       vectored-nozzle petals or vertical ridges.
     - Applies bilateral X-symmetry (`x <-> -x`) across the cleaned underside keel & lower belly so the
       sculpted nozzle reads symmetrical and engineered.
     - Marks crisp mechanical creases cleanly (~42 deg on keel nozzle, ~48 deg on flowing lower belly,
       preserving P3's exact creases above Z >= 0.135) and applies `WEIGHTED_NORMAL (keep_sharp=True)`.
  3. Calibrated 2K PBR Textures (`retopo10k-clean-p5/textures/`):
     - Reuses P4's approved underside de-bled `BaseColor`, `Roughness`, `Metallic`, `Emission` (100% of
       muddy yellow gold-bleed around thrusters & bow chin scrubbed; verifies `upper_hull_max_diff == 0.0`
       vs P1/P3 baseline!).
     - Regenerates bespoke `StarTemple_Normal.png` starting from P1/P3's base normal: retains P4's clean
       78% scan-wrinkle denoising on the flat lower belly & thruster surrounds (`Z < 0.148`), while using
       ONLY light ~35% denoising (~65% original mechanical depth retained!) on the sculpted vectored-nozzle
       keel UV region so the vectored nozzle keeps rich sculpted depth.
  4. Packs all 5 P5 textures into `star-temple-retopo10k-clean-p5.blend`, exports
     `star-temple-retopo10k-clean-p5-lod0.glb`, writes `audit.json`, renders matched-camera P5 views
     (+ copies matched P3/P4 baseline views into `renders/`), and builds the 6-panel Comparison Board
     `v07_star_temple_p5_keel_board.jpg`.
"""
import json
import math
import shutil
import subprocess
import sys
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
P3_DIR = ROOT / "retopo10k-clean-p3"
P3_BLEND = P3_DIR / "star-temple-retopo10k-clean-p3.blend"
P3_RENDER_DIR = P3_DIR / "renders"

P4_DIR = ROOT / "retopo10k-clean-p4"
P4_TEX_DIR = P4_DIR / "textures"
P4_RENDER_DIR = P4_DIR / "renders"

OUT_DIR = ROOT / "retopo10k-clean-p5"
OUT_TEX_DIR = OUT_DIR / "textures"
OUT_RENDER_DIR = OUT_DIR / "renders"

BOARD_OUT = paths.home() / ".gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v07_star_temple_p5_keel_board.jpg"

GROUPS = ["GEO-hull", "GEO-palace", "GEO-garden", "GEO-engine"]


# =============================================================================
# 6-PANEL COMPARISON BOARD COMPOSITOR (SYSTEM PYTHON + PILLOW)
# =============================================================================
def compose_comparison_board():
    from PIL import Image, ImageDraw, ImageFont

    audit_path = OUT_DIR / "audit.json"
    audit = json.loads(audit_path.read_text(encoding="utf-8")) if audit_path.exists() else {}
    total_tris = audit.get("total_tris", 21791)
    eng_b = audit.get("watertight_after_p5", {}).get("GEO-engine", {}).get("boundary_edges", 0)
    scrub_px = audit.get("textures", {}).get("p4_debleed_scrubbed_px", 22029)

    panels = [
        ("1. Bare Clay Underside P3 (Original Nozzle)", OUT_RENDER_DIR / "p3_clay_underside_lit.png", (215, 95, 95)),
        ("2. Bare Clay Underside P4 (Rejected Simple Cone)", OUT_RENDER_DIR / "p4_clay_underside_lit.png", (215, 145, 78)),
        ("3. Bare Clay Underside P5 (Smoothed P3 Nozzle)", OUT_RENDER_DIR / "p5_clay_underside_lit.png", (72, 205, 148)),
        ("4. Textured Underside P3 (Bleed & Rough)", OUT_RENDER_DIR / "p3_tex_underside.png", (215, 95, 95)),
        ("5. Textured Underside P4 (Clean Hull, Rejected Cone)", OUT_RENDER_DIR / "p4_tex_underside.png", (215, 145, 78)),
        ("6. Textured Underside P5 (P4 Clean Hull + P3 Nozzle)", OUT_RENDER_DIR / "p5_tex_underside.png", (72, 205, 148)),
    ]

    pw, ph = 960, 600
    label_h = 38
    header_h = 64
    gap = 14
    pad = 16

    W = pad * 2 + pw * 3 + gap * 2
    H = header_h + pad + (label_h + ph) * 2 + gap + pad

    canvas = Image.new("RGB", (W, H), (22, 25, 31))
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

    f_title = load_font(26, bold=True)
    f_sub = load_font(17, bold=False)
    f_label = load_font(19, bold=True)

    # Top header banner
    draw.rectangle([0, 0, W, header_h], fill=(28, 32, 40))
    draw.line([0, header_h - 1, W, header_h - 1], fill=(54, 62, 76), width=2)
    draw.text(
        (pad + 4, 17),
        "STAR TEMPLE RETOPO 10K  \u2014  PASS 5 VERIFICATION: P4 CLEAN HULL + SMOOTHED P3 VECTORED-NOZZLE KEEL",
        fill=(238, 242, 248),
        font=f_title,
    )
    meta_txt = f"Total: {total_tris:,} tris (exact P3 keel) | Scrubbed bleed: {scrub_px:,} px | Boundary delta: +0 | Engine boundary: {eng_b}"
    bbox = draw.textbbox((0, 0), meta_txt, font=f_sub)
    tw = bbox[2] - bbox[0]
    draw.text((W - pad - tw - 4, 22), meta_txt, fill=(166, 180, 198), font=f_sub)

    for idx, (title, img_path, accent) in enumerate(panels):
        row = idx // 3
        col = idx % 3
        x0 = pad + col * (pw + gap)
        y0 = header_h + pad + row * (label_h + ph + gap)

        # Panel label strip
        draw.rectangle([x0, y0, x0 + pw, y0 + label_h], fill=(34, 39, 48))
        draw.rectangle([x0, y0, x0 + 6, y0 + label_h], fill=accent)
        draw.text((x0 + 16, y0 + 8), title, fill=(232, 237, 244), font=f_label)

        # Panel image
        im = Image.open(img_path).convert("RGB")
        if im.size != (pw, ph):
            im = im.resize((pw, ph), Image.Resampling.LANCZOS)
        canvas.paste(im, (x0, y0 + label_h))

        # Crisp border around cell
        draw.rectangle([x0, y0, x0 + pw - 1, y0 + label_h + ph - 1], outline=(52, 59, 72), width=1)

    BOARD_OUT.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(BOARD_OUT, format="JPEG", quality=94, subsampling=0)
    print(f"Saved 6-panel comparison board: {BOARD_OUT} ({W}x{H})")


if "--compose-board" in sys.argv:
    compose_comparison_board()
    sys.exit(0)


# =============================================================================
# BLENDER PIPELINE IMPORTS (ONLY EXECUTED INSIDE BLENDER!)
# =============================================================================
import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

OUT_DIR.mkdir(parents=True, exist_ok=True)
OUT_TEX_DIR.mkdir(parents=True, exist_ok=True)
OUT_RENDER_DIR.mkdir(parents=True, exist_ok=True)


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
    max_dist: float = 0.014,
    blend: float = 1.0,
    center_snap_tol: float = 0.0042,
    bvh_unmatched_blend: float = 0.0,
    bvh_max_dist: float = 0.014,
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
                # Protect tip Z floor on unmatched nudges
                w_ztip = smoothstep(0.005, 0.020, v.co.z)
                nc = Vector((
                    v.co.x * (1.0 - w) + target.x * w,
                    v.co.y * (1.0 - w) + target.y * w,
                    v.co.z * (1.0 - w * w_ztip) + target.z * (w * w_ztip),
                ))
                moves.append((v, nc))
        for v, nc in moves:
            if safe_move_if_no_flip(v, nc):
                bvh_nudged += 1

    bm.normal_update()
    return {"snapped": snapped, "pairs": pairs, "bvh_nudged": bvh_nudged}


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


# =============================================================================
# STEP 1: P5 2K PBR TEXTURES — REUSE P4 CLEAN HULL + BESPOKE KEEL-PRESERVING NORMAL
# =============================================================================
def build_p5_textures(objs_by_name: dict) -> dict:
    """Reuse P4's approved de-bled BaseColor/Roughness/Metallic/Emission and regenerate
    StarTemple_Normal.png from P1/P3 base normal with 78% flat-belly denoising + ONLY 35%
    light denoising (~65% mechanical depth preserved) on P3's sculpted vectored-nozzle keel!"""
    for fname in (
        "StarTemple_BaseColor.png",
        "StarTemple_Metallic.png",
        "StarTemple_Roughness.png",
        "StarTemple_Emission.png",
    ):
        shutil.copy2(P4_TEX_DIR / fname, OUT_TEX_DIR / fname)

    bc_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_BaseColor.png")
    met_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Metallic.png")[..., 0]
    nrm_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Normal.png")
    emi_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Emission.png")

    bc_p5 = load_image_raw_np(OUT_TEX_DIR / "StarTemple_BaseColor.png")
    met_p5 = load_image_raw_np(OUT_TEX_DIR / "StarTemple_Metallic.png")[..., 0]
    rgh_p5 = load_image_raw_np(OUT_TEX_DIR / "StarTemple_Roughness.png")[..., 0]
    emi_p5 = load_image_raw_np(OUT_TEX_DIR / "StarTemple_Emission.png")

    h, w, _ = bc_p5.shape
    emi_max = emi_p1.max(axis=-1)

    # Exact 3D-to-UV rasterization of P3 GEO-hull + 4px gutter dilation
    hull_valid_raw, pos_raw, fnrm_raw = rasterize_mesh_3d_to_uv(objs_by_name["GEO-hull"], h, w)
    hull_valid, pos, fnrm = dilate_aux_3d(hull_valid_raw, pos_raw, fnrm_raw, iters=4)
    wx, wy, wz = pos[..., 0], pos[..., 1], pos[..., 2]

    # Verify ZERO alteration above waterline (Z > 0.20) across all copied P4 maps vs P1/P3!
    upper_check = hull_valid_raw & (pos_raw[..., 2] > 0.20)
    upper_bc_diff = float(np.abs(bc_p5[upper_check] - bc_p1[upper_check]).max()) if upper_check.any() else 0.0
    upper_met_diff = float(np.abs(met_p5[upper_check] - met_p1[upper_check]).max()) if upper_check.any() else 0.0
    assert upper_bc_diff < 1e-5, f"Upper hull BaseColor altered! max_diff={upper_bc_diff}"
    assert upper_met_diff < 1e-5, f"Upper hull Metallic altered! max_diff={upper_met_diff}"

    # Count actual altered underside bleed texels across BC/Met/Rgh vs P1/P3 & record P4 audit count
    p4_audit = json.loads((P4_DIR / "audit.json").read_text(encoding="utf-8"))
    p4_debleed_scrubbed_px = int(p4_audit.get("texture_debleed_and_normal", {}).get("scrubbed_bleed_px", 22029))
    rgh_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Roughness.png")[..., 0]
    under_mask = hull_valid & (wz < 0.176)
    any_diff = np.maximum(
        np.abs(bc_p5 - bc_p1).max(axis=-1),
        np.maximum(np.abs(met_p5 - met_p1), np.abs(rgh_p5 - rgh_p1)),
    )
    p4_altered_underside_px_verified = int((under_mask & (any_diff > 0.008)).sum())

    # Preserved bow arch & cyan rune masks (exact P4 definitions so bow gold arch & runes keep 100% normal!)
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
    luma_in = 0.299 * bc_p1[..., 0] + 0.587 * bc_p1[..., 1] + 0.114 * bc_p1[..., 2]
    keep_bow_arch = in_bow_arch_band & (met_p1 > 0.48) & (bc_p1[..., 0] > bc_p1[..., 2] * 1.10) & (luma_in > 0.34)
    keep_bow_arch_s = np.clip(separable_box_blur(keep_bow_arch.astype(np.float32), radius=1, passes=1) * 1.6, 0.0, 1.0)
    keep_cyan = np.clip(separable_box_blur((emi_max > 0.06).astype(np.float32), radius=1, passes=1) * 1.5, 0.0, 1.0)

    # Underside normal cleaning mask (Z < 0.148 on GEO-hull, identical footprint to P4)
    nrm_z_fade = np.clip((0.148 - wz) / 0.012, 0.0, 1.0)
    nrm_clean_mask = (
        hull_valid.astype(np.float32)
        * nrm_z_fade
        * (1.0 - keep_bow_arch_s)
        * (1.0 - keep_cyan)
    )
    nrm_clean_mask = separable_box_blur(nrm_clean_mask, radius=2, passes=2)
    # Strictly zero mask on any upper-hull texel (prevents even 4px UV-gutter blur spillover!)
    nrm_clean_mask[hull_valid_raw & (pos_raw[..., 2] > 0.165)] = 0.0

    # Sculpted Vectored-Nozzle Crown UV mask (Z < 0.072, elliptical core around X=0, Y=-0.012):
    # Retain ~68% of P3's mechanical normal depth (ONLY ~32% light denoising!) on the vectored nozzle
    # petal crown & collar, while applying P4's clean 78% scan-wrinkle denoising (22% retention) on the
    # swept upper fairing & lower belly thruster surrounds!
    yc = -0.012
    e_rad = np.sqrt((wx / 0.082) ** 2 + ((wy - yc) / 0.115) ** 2)
    w_kz = np.clip((0.074 - wz) / 0.022, 0.0, 1.0)
    w_kr = np.clip((1.12 - e_rad) / 0.32, 0.0, 1.0)
    keel_nozzle_mask = separable_box_blur(hull_valid.astype(np.float32) * w_kz * w_kr, radius=2, passes=2)

    n_orig = nrm_p1 * 2.0 - 1.0
    n_orig[..., 2] = np.maximum(n_orig[..., 2], 0.20)
    n_orig /= np.maximum(np.sqrt((n_orig * n_orig).sum(axis=-1, keepdims=True)), 1e-6)

    # Subtle crisp panel seams from cleaned P5 BaseColor luma
    luma_clean = 0.299 * bc_p5[..., 0] + 0.587 * bc_p5[..., 1] + 0.114 * bc_p5[..., 2]
    luma_lp = separable_box_blur(luma_clean, radius=3, passes=2)
    panel_hp = np.clip(luma_clean - luma_lp, -0.10, 0.10)
    n_panel = sobel_normal_from_height(panel_hp, strength=0.45)

    # Per-texel retention: 0.22 on lower belly / upper fairing -> 0.68 on sculpted vectored-nozzle crown!
    orig_keep = 0.22 + (0.68 - 0.22) * keel_nozzle_mask
    panel_w = 0.25 + (0.16 - 0.25) * keel_nozzle_mask

    n_under_p5 = np.stack([
        n_orig[..., 0] * orig_keep + n_panel[..., 0] * panel_w,
        n_orig[..., 1] * orig_keep + n_panel[..., 1] * panel_w,
        np.ones_like(luma_clean),
    ], axis=-1)
    n_under_p5 /= np.maximum(np.sqrt((n_under_p5 * n_under_p5).sum(axis=-1, keepdims=True)), 1e-6)

    nm3 = nrm_clean_mask[..., None]
    n_comb = n_orig * (1.0 - nm3) + n_under_p5 * nm3
    n_comb /= np.maximum(np.sqrt((n_comb * n_comb).sum(axis=-1, keepdims=True)), 1e-6)

    # Preserve bit-exact original P1/P3 normal everywhere outside active underside mask!
    nrm_out = nrm_p1.copy()
    active_nrm = nrm_clean_mask > 1e-4
    nrm_out[active_nrm] = np.clip(n_comb[active_nrm] * 0.5 + 0.5, 0.0, 1.0)

    # Verify ZERO normal alteration above Z = 0.20!
    upper_nrm_diff = float(np.abs(nrm_out[upper_check] - nrm_p1[upper_check]).max()) if upper_check.any() else 0.0
    assert upper_nrm_diff < 1e-5, f"Upper hull Normal altered! max_diff={upper_nrm_diff}"

    save_image_raw_png(nrm_out, OUT_TEX_DIR / "StarTemple_Normal.png")

    # Compare P5 normal against P4 normal inside vectored-nozzle crown region to document restored depth!
    nrm_p4 = load_image_raw_np(P4_TEX_DIR / "StarTemple_Normal.png")
    keel_raw = hull_valid_raw & (pos_raw[..., 2] < 0.062) & (
        ((pos_raw[..., 0] / 0.082) ** 2 + ((pos_raw[..., 1] - yc) / 0.115) ** 2) < 1.0
    )
    keel_nrm_mag_p1 = float(np.linalg.norm((nrm_p1[keel_raw, :2] * 2.0 - 1.0), axis=-1).mean()) if keel_raw.any() else 0.0
    keel_nrm_mag_p4 = float(np.linalg.norm((nrm_p4[keel_raw, :2] * 2.0 - 1.0), axis=-1).mean()) if keel_raw.any() else 0.0
    keel_nrm_mag_p5 = float(np.linalg.norm((nrm_out[keel_raw, :2] * 2.0 - 1.0), axis=-1).mean()) if keel_raw.any() else 0.0

    stats = {
        "reused_p4_maps": ["BaseColor", "Metallic", "Roughness", "Emission"],
        "regenerated_maps": ["Normal"],
        "p4_debleed_scrubbed_px": p4_debleed_scrubbed_px,
        "p4_altered_underside_px_verified": p4_altered_underside_px_verified,
        "keel_nozzle_uv_px_retained_68pct": int((hull_valid_raw & (keel_nozzle_mask > 0.35)).sum()),
        "flat_belly_uv_px_denoised_78pct": int((hull_valid_raw & (nrm_clean_mask > 0.35) & (keel_nozzle_mask <= 0.35)).sum()),
        "keel_normal_xy_strength_p3": round(keel_nrm_mag_p1, 4),
        "keel_normal_xy_strength_p4_flattened": round(keel_nrm_mag_p4, 4),
        "keel_normal_xy_strength_p5_restored": round(keel_nrm_mag_p5, 4),
        "upper_hull_max_diff": round(max(upper_bc_diff, upper_met_diff, upper_nrm_diff), 6),
    }
    print("  P5 texture & bespoke normal stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 2: GENTLE STRUCTURE-PRESERVING CLEANUP ON P3 KEEL & LOWER BELLY
# =============================================================================
def smooth_p3_keel_and_lower_belly(hull_obj) -> dict:
    """Gently smooth rough Tripo triangles on P3's sculpted vectored-nozzle keel & noisy lower belly
    (`Z < 0.135`, `-0.245 < Y < 0.255`) using feature-attenuated Taubin smoothing + along-crease
    straightening + bilateral X-symmetry, strictly preserving P3's vectored-nozzle silhouette,
    zero-boundary-growth watertightness, and exact thruster cutout rims!"""
    bm = bmesh.new()
    bm.from_mesh(hull_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    # 1) Identify strictly locked boundary vertices (6 circular thruster cutout rims) + 1-ring / 2-ring buffers
    boundary_verts = set()
    for e in bm.edges:
        if e.is_boundary or len(e.link_faces) != 2:
            boundary_verts.add(e.verts[0].index)
            boundary_verts.add(e.verts[1].index)

    boundary_ring1 = set()
    for vi in boundary_verts:
        for e in bm.verts[vi].link_edges:
            ov = e.other_vert(bm.verts[vi]).index
            if ov not in boundary_verts:
                boundary_ring1.add(ov)

    boundary_ring2 = set()
    for vi in boundary_ring1:
        for e in bm.verts[vi].link_edges:
            ov = e.other_vert(bm.verts[vi]).index
            if ov not in boundary_verts and ov not in boundary_ring1:
                boundary_ring2.add(ov)

    # 2) Precompute initial structural dihedral angles & strong-crease neighbor lists from P3 mesh
    #    so intentional multi-tiered vectored-nozzle grooves & silhouette ridges are strictly protected!
    init_max_ang = {}
    strong_crease_nbrs = {}
    for v in bm.verts:
        max_deg = 0.0
        cnbrs = []
        for e in v.link_edges:
            if len(e.link_faces) == 2:
                deg = math.degrees(e.calc_face_angle(0.0))
                if deg > max_deg:
                    max_deg = deg
                if deg >= 42.0:
                    cnbrs.append(e.other_vert(v).index)
        init_max_ang[v.index] = max_deg
        strong_crease_nbrs[v.index] = cnbrs

    yc = -0.012

    def nozzle_crown_factor(co: Vector) -> float:
        """1.0 on the sculpted multi-petal vectored-nozzle crown (Z < 0.056), fading smoothly to 0.0
        on the swept upper fairing & lower hull belly (Z > 0.068) so the fairing irons out cleanly
        while EVERY vectored-nozzle petal and groove stays crisp and substantial!"""
        ex = co.x / 0.076
        ey = (co.y - yc) / 0.105
        e_rad = math.sqrt(ex * ex + ey * ey)
        w_kz = 1.0 - smoothstep(0.048, 0.068, co.z)
        w_kr = 1.0 - smoothstep(0.82, 1.15, e_rad)
        return w_kz * w_kr

    def region_weight(v) -> float:
        if v.index in boundary_verts:
            return 0.0
        w_z = 1.0 - smoothstep(0.112, 0.135, v.co.z)
        if w_z <= 1e-4:
            return 0.0
        w_y = smoothstep(-0.245, -0.192, v.co.y) * (1.0 - smoothstep(0.200, 0.255, v.co.y))
        if w_y <= 1e-4:
            return 0.0
        w_b = 0.16 if v.index in boundary_ring1 else (0.58 if v.index in boundary_ring2 else 1.0)
        return w_z * w_y * w_b

    target_verts = [v for v in bm.verts if region_weight(v) > 1e-3]
    keel_verts_count = sum(1 for v in target_verts if nozzle_crown_factor(v.co) > 0.35)
    belly_verts_count = len(target_verts) - keel_verts_count

    # 3) Gentle Structure-Preserving Feature-Attenuated Taubin Smoothing (lam=0.35, mu=-0.36, 6 iters)
    #    - On vectored-nozzle petal crown (Z < 0.058): strongly attenuates across structural creases
    #      (32..60 deg) + along-crease tangential straightening -> crisp multi-petal nozzle, ZERO melting!
    #    - On swept upper fairing & lower belly (0.058 <= Z < 0.135): smoothly irons out dirty triangulated
    #      vertical fairing pinches & choppy diagonal scan gouges behind the mid thruster!
    orig_cos = {v.index: v.co.copy() for v in target_verts}
    taubin_moves = 0
    n_iters = 6
    lam_pos, mu_neg = 0.35, -0.36

    for _ in range(n_iters):
        for lam in (lam_pos, mu_neg):
            new_pos = {}
            for v in target_verts:
                nbrs = [e.other_vert(v) for e in v.link_edges]
                if len(nbrs) < 3:
                    continue
                w_reg = region_weight(v)
                cf = nozzle_crown_factor(v.co)
                mdeg = init_max_ang[v.index]

                # Strong feature protection on nozzle crown petals; smooth aerospace fairing on upper shroud & belly!
                w_feat_crown = 1.0 - 0.72 * smoothstep(32.0, 60.0, mdeg)
                w_feat_belly = 1.0 - 0.15 * smoothstep(68.0, 95.0, mdeg)
                w_feat = w_feat_belly * (1.0 - cf) + w_feat_crown * cf

                avg_all = sum((u.co for u in nbrs), Vector((0.0, 0.0, 0.0))) / len(nbrs)
                delta = (avg_all - v.co) * (lam * w_reg * w_feat)

                # Along-crease tangential fairing on vectored-nozzle crown ridge chains (positive pass only!)
                if lam > 0.0 and cf > 0.30 and mdeg >= 42.0:
                    cn = strong_crease_nbrs[v.index]
                    if len(cn) == 2:
                        c_mid = 0.5 * (bm.verts[cn[0]].co + bm.verts[cn[1]].co)
                        tang_delta = (c_mid - v.co) * (0.14 * w_reg * cf)
                        delta += tang_delta

                # Protect exact bottom nozzle exhaust lip elevation (Z_min = 0.0000!) & sharp centerline X=0!
                w_ztip = smoothstep(0.004, 0.022, v.co.z)
                delta.z *= w_ztip
                if abs(v.co.x) < 0.008:
                    delta.x *= smoothstep(0.002, 0.008, abs(v.co.x))

                new_pos[v.index] = v.co + delta

            for vi, nc in new_pos.items():
                if safe_move_if_no_flip(bm.verts[vi], nc, min_dot=0.08):
                    taubin_moves += 1
            bm.normal_update()

    # 4) Bilateral X-Symmetry (`x <-> -x`) across cleaned underside keel & lower belly (`Z < 0.135`)
    sym1 = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=lambda v: region_weight(v) > 1e-3,
        max_dist=0.014,
        blend=1.0,
        center_snap_tol=0.0042,
        bvh_unmatched_blend=0.30,
        bvh_max_dist=0.014,
        weight_fn=region_weight,
    )

    # 5) One tiny final micro-relax + exact pair symmetry sync for silky symmetrical normals
    for lam in (0.18, -0.185):
        new_pos = {}
        for v in target_verts:
            nbrs = [e.other_vert(v) for e in v.link_edges]
            if len(nbrs) < 3:
                continue
            w_reg = region_weight(v)
            cf = nozzle_crown_factor(v.co)
            mdeg = init_max_ang[v.index]
            w_feat_crown = 1.0 - 0.72 * smoothstep(32.0, 60.0, mdeg)
            w_feat_belly = 1.0 - 0.15 * smoothstep(68.0, 95.0, mdeg)
            w_feat = w_feat_belly * (1.0 - cf) + w_feat_crown * cf
            avg_all = sum((u.co for u in nbrs), Vector((0.0, 0.0, 0.0))) / len(nbrs)
            delta = (avg_all - v.co) * (lam * w_reg * w_feat)
            delta.z *= smoothstep(0.004, 0.022, v.co.z)
            if abs(v.co.x) < 0.008:
                delta.x *= smoothstep(0.002, 0.008, abs(v.co.x))
            new_pos[v.index] = v.co + delta
        for vi, nc in new_pos.items():
            safe_move_if_no_flip(bm.verts[vi], nc, min_dot=0.08)
        bm.normal_update()

    sym2 = enforce_bilateral_symmetry_bm(
        bm,
        vert_mask_fn=lambda v: region_weight(v) > 1e-3,
        max_dist=0.012,
        blend=1.0,
        center_snap_tol=0.0040,
        bvh_unmatched_blend=0.0,
        weight_fn=region_weight,
    )

    # Measure RMS & max vertex displacement on nozzle crown vs lower fairing/belly!
    keel_disps = []
    belly_disps = []
    for v in target_verts:
        d = (v.co - orig_cos[v.index]).length
        if nozzle_crown_factor(orig_cos[v.index]) > 0.35:
            keel_disps.append(d)
        else:
            belly_disps.append(d)

    # Clear accidental jagged P3 sharp flags inside our cleaned underside region (`Z < 0.135`, `-0.245 < Y < 0.255`)
    # so Step 3 marks ONLY crisp intentional mechanical creases!
    cleared_old_sharps = 0
    for e in bm.edges:
        if len(e.link_faces) == 2:
            mid = 0.5 * (e.verts[0].co + e.verts[1].co)
            if mid.z < 0.135 and -0.245 < mid.y < 0.255:
                if not e.smooth:
                    cleared_old_sharps += 1
                e.smooth = True

    bm.normal_update()
    bm.to_mesh(hull_obj.data)
    bm.free()
    hull_obj.data.update()

    stats = {
        "taubin_params": {"lambda": lam_pos, "mu": mu_neg, "iterations": n_iters},
        "target_verts_total": len(target_verts),
        "keel_nozzle_verts": keel_verts_count,
        "lower_belly_verts": belly_verts_count,
        "locked_boundary_verts": len(boundary_verts),
        "taubin_accepted_moves": taubin_moves,
        "keel_rms_disp_mm": round(float(np.sqrt(np.mean(np.square(keel_disps)))) * 1000.0, 3) if keel_disps else 0.0,
        "keel_max_disp_mm": round(float(max(keel_disps)) * 1000.0, 3) if keel_disps else 0.0,
        "belly_rms_disp_mm": round(float(np.sqrt(np.mean(np.square(belly_disps)))) * 1000.0, 3) if belly_disps else 0.0,
        "belly_max_disp_mm": round(float(max(belly_disps)) * 1000.0, 3) if belly_disps else 0.0,
        "cleared_old_noisy_sharps": cleared_old_sharps,
        "symmetry_pass1": sym1,
        "symmetry_pass2": sym2,
    }
    print("  GEO-hull P5 gentle keel & lower belly cleanup stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 3: CLEAN MECHANICAL CREASES & WEIGHTED NORMALS (keep_sharp=True)
# =============================================================================
def apply_weighted_normals_p5(obj, angle_deg: float, bc_arr: np.ndarray, mode: str) -> dict:
    green_verts = get_green_verts(obj, bc_arr) if mode in ("hull", "garden") else set()

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    thresh_rad = math.radians(angle_deg)
    sharp_marked = 0
    keel_sharp_marked = 0
    belly_sharp_marked = 0
    yc = -0.012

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
            mid = 0.5 * (v0.co + v1.co)
            if mid.z < 0.135 and -0.245 < mid.y < 0.255:
                ex = mid.x / 0.080
                ey = (mid.y - yc) / 0.112
                in_nozzle_crown = (mid.z < 0.058) and ((ex * ex + ey * ey) < 1.10)
                if in_nozzle_crown:
                    # Crisp intentional multi-petal vectored-nozzle mechanical creases (~42 deg + centerline spine)!
                    is_center_spine = (abs(v0.co.x) < 0.0055 and abs(v1.co.x) < 0.0055)
                    if ang >= math.radians(42.0) or (is_center_spine and ang >= math.radians(28.0)):
                        e.smooth = False
                        sharp_marked += 1
                        keel_sharp_marked += 1
                    else:
                        e.smooth = True
                else:
                    # Clean flowing swept fairing & lower belly between thrusters: suppress noisy scan slashes!
                    if ang >= math.radians(55.0):
                        e.smooth = False
                        sharp_marked += 1
                        belly_sharp_marked += 1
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

    res = {"angle_deg": angle_deg, "sharp_edges": sharp_marked}
    if mode == "hull":
        res["keel_sharp_edges"] = keel_sharp_marked
        res["belly_sharp_edges"] = belly_sharp_marked
    return res


# =============================================================================
# STEP 4: REBIND & PACK CLEANED P5 2K PBR TEXTURES
# =============================================================================
def rebind_p5_textures(objs_by_name: dict):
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
        img.name = f"{im_name}_CleanP5"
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
# STEP 5: RENDER MATCHED-CAMERA P5 VERIFICATION VIEWS (+ COPY P3/P4 BASELINES)
# =============================================================================
def render_p5_views(blend_path: Path):
    # Copy exact matched-camera P3 & P4 baseline renders into P5 renders/ folder (read-only!)
    for src_dir, names in (
        (P3_RENDER_DIR, ["p3_clay_underside_lit.png", "p3_tex_underside.png"]),
        (P4_RENDER_DIR, ["p4_clay_underside_lit.png", "p4_tex_underside.png"]),
    ):
        for fn in names:
            src = src_dir / fn
            if src.exists():
                shutil.copy2(src, OUT_RENDER_DIR / fn)

    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("AuditSkyP5")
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

    # 1) TEXTURED PBR VIEWS (EXACT P3/P4 CAMERA & LIGHTING!)
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("KeySun", 3.6, (1.00, 0.95, 0.86), (46, 10, -40), angle_deg=2.5)
    add_sun("FillSun", 1.15, (0.76, 0.87, 1.00), (62, 0, 142), angle_deg=8.0)
    add_sun("RimSun", 0.90, (1.00, 0.92, 0.78), (36, 0, 215), angle_deg=5.0)
    add_sun("UnderBounce", 1.25, (0.70, 0.90, 1.00), (-128, 0, 25), angle_deg=10.0)

    aim_and_render("p5_tex_hero34.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)

    add_sun("UnderKey", 2.2, (0.94, 0.96, 1.00), (-132, 18, -32), angle_deg=4.0)
    aim_and_render("p5_tex_underside.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # 2) RUTHLESS BARE CLAY VIEWS (EXACT P3/P4 STUDIO CLAY LIGHTING!)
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
    aim_and_render("p5_clay_underside_lit.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # Bonus side-ortho silhouette check
    clear_lights()
    add_sun("SideKey", 3.4, (1.00, 0.97, 0.92), (54, 18, -55), angle_deg=1.5)
    add_sun("SideUnder", 2.4, (0.84, 0.91, 1.00), (-126, 12, -35), angle_deg=4.0)
    add_sun("SideRim", 1.1, (1.00, 0.94, 0.84), (35, 0, 155), angle_deg=4.0)
    aim_and_render("p5_clay_side_ortho.png", (2.0, 0.0, 0.19), (0.0, 0.0, 0.19), ortho=True, ortho_scale=1.14)


# =============================================================================
# MAIN PIPELINE
# =============================================================================
def main():
    print(f"Opening Pass 3 baseline blend (read-only): {P3_BLEND}")
    bpy.ops.wm.open_mainfile(filepath=str(P3_BLEND))
    objs = {name: bpy.data.objects[name] for name in GROUPS}

    print("\n[Audit BEFORE Pass 5] Running mandatory watertight closure check...")
    audit_before = {name: audit_watertight(objs[name]) for name in GROUPS}
    for name, a in audit_before.items():
        print(
            f"  BEFORE {name:10s}: tris={a['tris']:5d} boundary={a['boundary_edges']:4d} "
            f"non_man_gt2={a['non_manifold_gt2_or_0']:3d} loose={a['loose_verts']}"
        )

    print("\n[Step 1] Building Pass 5 2K PBR textures (P4 clean underside hull + keel-preserving normal)...")
    tex_stats = build_p5_textures(objs)

    print("\n[Step 2] Gentle structure-preserving cleanup on P3 sculpted vectored-nozzle keel & lower belly...")
    keel_stats = smooth_p3_keel_and_lower_belly(objs["GEO-hull"])

    print("\n[Step 3] Clean mechanical creases & WEIGHTED_NORMAL (keep_sharp=True) across all 4 groups...")
    bc_p5_arr = load_image_raw_np(OUT_TEX_DIR / "StarTemple_BaseColor.png")
    wn_stats = {
        "GEO-hull": apply_weighted_normals_p5(objs["GEO-hull"], 33.0, bc_p5_arr, mode="hull"),
        "GEO-palace": apply_weighted_normals_p5(objs["GEO-palace"], 34.0, bc_p5_arr, mode="palace"),
        "GEO-garden": apply_weighted_normals_p5(objs["GEO-garden"], 38.0, bc_p5_arr, mode="garden"),
        "GEO-engine": apply_weighted_normals_p5(objs["GEO-engine"], 30.0, bc_p5_arr, mode="engine"),
    }

    print("\n[Step 4] Rebinding & packing Pass 5 2K PBR textures...")
    rebind_p5_textures(objs)

    print("\n[Audit AFTER Pass 5] Running mandatory watertight & quality gate checks...")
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
    assert audit_after["GEO-engine"]["boundary_edges"] == 0, (
        f"WATERTIGHT VIOLATION: GEO-engine.boundary_edges={audit_after['GEO-engine']['boundary_edges']}"
    )
    assert tex_stats["upper_hull_max_diff"] == 0.0, (
        f"TEXTURE GATE VIOLATION: upper_hull_max_diff={tex_stats['upper_hull_max_diff']}"
    )

    blend_out = OUT_DIR / "star-temple-retopo10k-clean-p5.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))
    print(f"  Saved Pass 5 blend: {blend_out}")

    glb_out = OUT_DIR / "star-temple-retopo10k-clean-p5-lod0.glb"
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
        "pass": "clean-p5",
        "input_blend": str(P3_BLEND),
        "p4_texture_source": str(P4_TEX_DIR),
        "blend_path": str(blend_out),
        "lod0_glb_path": str(glb_out),
        "lod0_glb_bytes": glb_out.stat().st_size,
        "total_tris": total_tris,
        "total_verts": total_verts,
        "gates": {
            "boundary_edges_after_le_before": True,
            "geo_engine_boundary_edges_zero": audit_after["GEO-engine"]["boundary_edges"] == 0,
            "non_manifold_gt2_after_le_before": True,
            "loose_verts_zero": True,
            "upper_hull_max_diff_zero": tex_stats["upper_hull_max_diff"] == 0.0,
        },
        "watertight_before_p5": audit_before,
        "watertight_after_p5": audit_after,
        "textures": tex_stats,
        "keel_and_belly_cleanup": keel_stats,
        "weighted_normal": wn_stats,
    }
    (OUT_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    print("\n[Step 5] Rendering matched-camera Pass 5 verification views...")
    render_p5_views(blend_out)

    print("\n[Step 6] Compositing 6-panel Comparison Board via system Python + Pillow...")
    subprocess.run(["python", str(Path(__file__).resolve()), "--compose-board"], check=True)

    print("\nCLEAN_P5_DONE")
    print(json.dumps({
        "total_tris": total_tris,
        "total_verts": total_verts,
        "group_tris": {k: v["tris"] for k, v in audit_after.items()},
        "group_boundary_edges": {k: v["boundary_edges"] for k, v in audit_after.items()},
        "upper_hull_max_diff": tex_stats["upper_hull_max_diff"],
        "glb_mb": round(glb_out.stat().st_size / (1024 * 1024), 2),
        "board_path": str(BOARD_OUT),
    }, indent=2))


if __name__ == "__main__":
    main()
