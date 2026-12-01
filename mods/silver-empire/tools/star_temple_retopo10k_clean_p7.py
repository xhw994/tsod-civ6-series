"""Pass 7: Star Temple Production-Grade Clean Linear Hard-Surface Lower Hull Rebuild
+ 6 Precision Flush-Mounted Circular Side Thruster Pods + Style-Harmonized 8-Petal Vectored-Nozzle Keel.

Reads Pass 3 baseline (`retopo10k-clean-p3/star-temple-retopo10k-clean-p3.blend`),
Pass 1/3 baseline textures (`retopo10k-clean-p1/textures/`), Pass 4 approved upper/crest
textures (`retopo10k-clean-p4/textures/`), and Pass 6 clay underside baseline render
(`retopo10k-clean-p6/renders/p6_clay_underside_lit.png`) strictly READ-ONLY without modifying P1..P6!

Writes Pass 7 outputs exclusively to:
  - `models/star-temple/redesign-v02/retopo10k-clean-p7/`
  - `$HOME/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v09_star_temple_p7_lower_hull_board.jpg`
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
P3_DIR = ROOT / "retopo10k-clean-p3"
P3_BLEND = P3_DIR / "star-temple-retopo10k-clean-p3.blend"
P4_TEX_DIR = ROOT / "retopo10k-clean-p4" / "textures"
P6_RENDER_DIR = ROOT / "retopo10k-clean-p6" / "renders"

OUT_DIR = ROOT / "retopo10k-clean-p7"
OUT_TEX_DIR = OUT_DIR / "textures"
OUT_RENDER_DIR = OUT_DIR / "renders"

BOARD_OUT = paths.home() / ".gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v09_star_temple_p7_lower_hull_board.jpg"

GROUPS = ["GEO-hull", "GEO-palace", "GEO-garden", "GEO-engine"]
KEEL_YC = -0.010


# =============================================================================
# 6-PANEL PRODUCTION SHOWCASE BOARD COMPOSITOR (SYSTEM PYTHON + PILLOW)
# =============================================================================
def compose_comparison_board():
    from PIL import Image, ImageDraw, ImageFont

    audit_path = OUT_DIR / "audit.json"
    audit = json.loads(audit_path.read_text(encoding="utf-8")) if audit_path.exists() else {}
    total_tris = audit.get("total_tris", 0)
    eng_b = audit.get("watertight_after_p7", {}).get("GEO-engine", {}).get("boundary_edges", 0)
    hull_b = audit.get("watertight_after_p7", {}).get("GEO-hull", {}).get("boundary_edges", 0)
    cad_hull_b = audit.get("stage_b_cad_lower_hull", {}).get("cad_hull_boundary_edges", 0)
    z_min = audit.get("global_bbox_z_min", 0.0)
    up_diff = audit.get("textures", {}).get("upper_hull_max_diff", 0.0)

    panels = [
        ("1. Clay Underside P6 (Dirty Wavy Lower Hull)", OUT_RENDER_DIR / "p6_clay_underside_lit.png", (215, 95, 95)),
        ("2. Clay Underside P7 (Clean Linear Faceted Hull)", OUT_RENDER_DIR / "p7_clay_underside_lit.png", (72, 205, 148)),
        ("3. Textured Underside P7 (Unified Flagship Armor & Pods)", OUT_RENDER_DIR / "p7_tex_underside.png", (78, 186, 232)),
        ("4. Side Ortho P7 (Clean Linear Silhouette & Rune Belt)", OUT_RENDER_DIR / "p7_tex_side_ortho.png", (78, 186, 232)),
        ("5. Bottom-Up P7 (Symmetrical Hull + 6 Pods + 8-Petal Nozzle)", OUT_RENDER_DIR / "p7_tex_bottom_up.png", (72, 205, 148)),
        ("6. Hero 3/4 Top View P7 (Zero Upper Regressions + Crisp Flank)", OUT_RENDER_DIR / "p7_tex_hero34.png", (232, 188, 92)),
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

    f_title = load_font(24, bold=True)
    f_sub = load_font(15, bold=False)
    f_label = load_font(18, bold=True)

    draw.rectangle([0, 0, W, header_h], fill=(26, 30, 38))
    draw.line([0, header_h - 1, W, header_h - 1], fill=(54, 64, 80), width=2)
    draw.text(
        (pad + 4, 18),
        "STAR TEMPLE RETOPO 10K  \u2014  PASS 7: CLEAN LINEAR LOWER HULL + 6 PRECISION PODS + HARMONIZED NOZZLE",
        fill=(240, 244, 250),
        font=f_title,
    )
    meta_txt = (
        f"Total: {total_tris:,} tris | Z_min: {z_min:.4f} | Upper diff: {up_diff:.1f} | "
        f"CAD Hull bound: {cad_hull_b} | Hull bound: {hull_b} (<575) | Engine bound: {eng_b}"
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
        if im.size != (pw, ph):
            im = im.resize((pw, ph), Image.Resampling.LANCZOS)
        canvas.paste(im, (x0, y0 + label_h))

        draw.rectangle([x0, y0, x0 + pw - 1, y0 + label_h + ph - 1], outline=(52, 60, 74), width=1)

    BOARD_OUT.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(BOARD_OUT, format="JPEG", quality=94, subsampling=0)
    print(f"Saved 6-panel Pass 7 showcase board: {BOARD_OUT} ({W}x{H})")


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
    im = bpy.data.images.load(str(path), check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(buf)
    arr = buf.reshape((h, w, 4))[..., :3].copy()
    bpy.data.images.remove(im)
    return arr


def save_image_raw_png(arr: np.ndarray, path: Path):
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


def separable_box_blur(arr: np.ndarray, radius: int, passes: int = 2) -> np.ndarray:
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


def uv_center(uv_box):
    u0, u1, v0, v1 = uv_box
    return (0.5 * (u0 + u1), 0.5 * (v0 + v1))


# =============================================================================
# STEP 1: CLEAN SEPARATION OF PRESERVED UPPER DECK VS DIRTY TRIPO LOWER HULL
# =============================================================================
def strip_dirty_lower_hull(hull_obj, bc_arr: np.ndarray, emi_arr: np.ndarray) -> dict:
    """Remove 100% of the dirty wavy Tripo lower-hull shell below the golden deck lip
    while preserving 100% of:
      - Upper marble deck, stairs, bridge, planter curbs, top golden deck border lip (`Z >= 0.202`);
      - Hanging golden diamond wing-corner crests (`边缘金属角`, `|X| > 0.228, Y in [-0.068, 0.028]`);
      - Golden prow beak underside lip & stern golden rim overhang.
    Then cleanly caps the newly opened underside cut loops inside the solid upper-deck cavity
    (completely hidden inside the new watertight CAD lower hull!) so GEO-hull boundary edges drop
    strictly BELOW P6's 575!"""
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

    # Record which edges were ALREADY boundary in P3 so we only cap newly opened cut loops!
    was_boundary_pair = set()
    for e in bm.edges:
        if e.is_boundary:
            a, b = e.verts[0].index, e.verts[1].index
            was_boundary_pair.add((min(a, b), max(a, b)))

    def face_sample(f):
        # Sample BOTH face center AND every corner vertex UV so any triangle touching the old
        # Tripo cyan rune band is caught reliably (zero stray cyan scraps near golden wing crests!)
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

        # Preserve 100% of pure golden hanging diamond wing-corner crests (including the diamond's
        # own central blue jewel at |x|>0.244, y in [-0.042, 0.006] while deleting all adjacent old rune scraps!)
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

        # Preserve 100% of golden prow beak & stern rim tip down to Z=0.204 (eliminating tiny dangling prow sliver!)
        in_gold_tip = (
            (fc.y < -0.435 or fc.y > 0.415)
            and fc.z >= 0.204
            and is_gold
            and not is_cyan
        )
        # Preserve 100% of upper deck & golden deck border lip (`fc.z >= 0.205` or touches `Z >= 0.208`)
        in_upper_deck = (fc.z >= 0.205 and not (is_cyan and fc.z < 0.212)) or (
            z_max >= 0.209 and not is_cyan and fc.z >= 0.203
        )

        if not (in_upper_deck or in_wing_crest or in_gold_tip):
            del_faces.append(f)

    bmesh.ops.delete(bm, geom=del_faces, context="FACES")

    # Remove any orphaned loose vertices / edges created by deleting lower hull faces
    loose_edges = [e for e in bm.edges if len(e.link_faces) == 0]
    if loose_edges:
        bmesh.ops.delete(bm, geom=loose_edges, context="EDGES")
    loose_verts = [v for v in bm.verts if len(v.link_edges) == 0]
    if loose_verts:
        bmesh.ops.delete(bm, geom=loose_verts, context="VERTS")

    # Prune any tiny isolated straggler face islands below Z = 0.205 (< 15 faces)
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

    # Check boundary count AFTER clean split (before hidden interior cap)
    after_split_boundary = sum(1 for e in bm.edges if e.is_boundary)
    preserved_vert_count = len(bm.verts)

    # Cleanly close newly opened underside cut-rim chains (strictly hidden inside the solid upper-deck
    # cavity at Z=0.210, completely enclosed inside our watertight CAD lower hull!)
    # Breaking at any vertex of degree != 2 guarantees ZERO non-manifold edges & drops GEO-hull
    # boundary_edges dramatically below P6's 575!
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

    # Extract maximal simple edge chains (never crossing a vertex with degree != 2)
    vis_e = set()
    chains = []
    # Start from non-degree-2 endpoints first, then closed cycles!
    ordered_starts = [e for e in low_b_edges if len(adj[e.verts[0]]) != 2 or len(adj[e.verts[1]]) != 2] + low_b_edges
    for start_e in ordered_starts:
        if start_e in vis_e:
            continue
        # Walk along chain from one end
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
        # Place hub strictly inside the hollow upper-deck interior cavity (X=0, avg Y, Z=0.210)
        # so the hidden cap sheet NEVER pokes out above the deck (Z>=0.225) or below the new lower hull!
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
                # Copy safe dark UV from adjacent loop (zero collision with upper deck UVs!)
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
    print("  Step 1 (Strip dirty Tripo lower hull) stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 2: UNIFIED 2K PBR TEXTURE ATLAS (ZERO REGRESSION ABOVE Z=0.20 + CRISP RUNES & SWATCHES)
# =============================================================================
def find_free_uv_regions(objs_preserved: list, h: int, w: int, margin_px: int = 6):
    """Exact triangle-rasterized UV occupancy across ALL preserved geometry
    (preserved upper GEO-hull + GEO-palace + GEO-garden) -> guaranteed ZERO-COLLISION
    rectangles for our crisp glowing cyan rune strip, brushed slate armor panel, and solid swatches!"""
    occ = np.zeros((h, w), dtype=bool)
    for obj in objs_preserved:
        v, _ = rasterize_mesh_3d_to_uv(obj, h, w)
        occ |= v

    occ_dil = separable_box_blur(occ.astype(np.float32), radius=margin_px, passes=1) > 1e-5
    print(f"  Preserved UV occupancy: raw={occ.mean()*100:.1f}%, with {margin_px}px margin={occ_dil.mean()*100:.1f}%")

    # Integral image for O(1) rectangle emptiness queries
    def build_cs(mask_bool):
        cs = np.pad(mask_bool.astype(np.int32), ((1, 0), (1, 0)), mode="constant", constant_values=0)
        return cs.cumsum(axis=0).cumsum(axis=1)

    used = occ_dil.copy()

    def alloc_rect(rw: int, rh: int, stride: int = 4, pad_between: int = 4):
        cs = build_cs(used)
        for y in range(8, h - rh - 8, stride):
            for x in range(8, w - rw - 8, stride):
                cnt = cs[y + rh, x + rw] - cs[y, x + rw] - cs[y + rh, x] + cs[y, x]
                if cnt == 0:
                    y0p = max(0, y - pad_between)
                    y1p = min(h, y + rh + pad_between)
                    x0p = max(0, x - pad_between)
                    x1p = min(w, x + rw + pad_between)
                    used[y0p:y1p, x0p:x1p] = True
                    return (x, y, x + rw, y + rh)
        return None

    # 1) Allocate crisp wide horizontal strip for the ancient-elven glowing cyan rune band!
    rune_box = alloc_rect(360, 32, stride=4, pad_between=6)
    if rune_box is None:
        rune_box = alloc_rect(260, 32, stride=4, pad_between=6)
    if rune_box is None:
        rune_box = alloc_rect(180, 28, stride=4, pad_between=6)
    assert rune_box is not None, "Could not find free UV rectangle for cyan rune strip!"

    # 2) Allocate subtle brushed dark-slate aerospace armor panel texture block!
    armor_box = alloc_rect(128, 48, stride=4, pad_between=6)
    if armor_box is None:
        armor_box = alloc_rect(96, 40, stride=4, pad_between=6)
    assert armor_box is not None, "Could not find free UV rectangle for brushed armor block!"

    # 3) Allocate 10 solid calibrated PBR material swatches (20x20 px each)
    swatch_boxes = []
    for _ in range(10):
        sb = alloc_rect(20, 20, stride=4, pad_between=4)
        assert sb is not None, f"Could not allocate swatch slot {len(swatch_boxes)}"
        swatch_boxes.append(sb)

    return rune_box, armor_box, swatch_boxes


def paint_crisp_ancient_elven_rune_strip(w: int, h: int):
    """Paint a razor-sharp architectural Silver-Empire glowing cyan ancient-elven rune strip
    (w x h pixels, row 0 = bottom v=0) inspired directly by star-temple-concept-B-crowned-citadel.png!
    Returns (bc, met, rgh, nrm, emi) arrays of exact shape (h, w, ...)."""
    bc = np.zeros((h, w, 3), dtype=np.float32)
    emi = np.zeros((h, w, 3), dtype=np.float32)
    met = np.full((h, w), 0.36, dtype=np.float32)
    rgh = np.full((h, w), 0.44, dtype=np.float32)
    height = np.zeros((h, w), dtype=np.float32)

    # Deep recessed dark-gunmetal trough background with subtle beveled top/bottom frame
    bg_rgb = np.array([0.048, 0.062, 0.084], dtype=np.float32)
    frame_rgb = np.array([0.135, 0.160, 0.192], dtype=np.float32)
    bc[:, :] = bg_rgb

    # Top & bottom metallic trough lip edges (rows 0..3 and h-4..h-1)
    bc[:3, :] = frame_rgb
    bc[h - 3 :, :] = frame_rgb
    height[:3, :] = 0.8
    height[h - 3 :, :] = 0.8
    met[:3, :] = 0.50
    met[h - 3 :, :] = 0.50

    # Glowing mask canvas (0..1)
    glow = np.zeros((h, w), dtype=np.float32)

    # Razor-crisp top & bottom architectural sapphire-cyan guide hairlines!
    y_lo_line = 5
    y_hi_line = h - 6
    glow[y_lo_line : y_lo_line + 1, :] = 0.78
    glow[y_lo_line + 1 : y_lo_line + 2, :] = 0.35
    glow[y_hi_line : y_hi_line + 1, :] = 0.78
    glow[y_hi_line - 1 : y_hi_line, :] = 0.35

    # Helper to draw crisp anti-aliased geometric rune strokes into glow mask
    def draw_seg(x0, y0, x1, y1, radius=0.72, val=1.0):
        steps = max(2, int(math.hypot(x1 - x0, y1 - y0) * 3))
        for s in range(steps + 1):
            t = s / float(steps)
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            ix0 = max(0, int(math.floor(px - radius - 1)))
            ix1 = min(w - 1, int(math.ceil(px + radius + 1)))
            iy0 = max(0, int(math.floor(py - radius - 1)))
            iy1 = min(h - 1, int(math.ceil(py + radius + 1)))
            for yy in range(iy0, iy1 + 1):
                for xx in range(ix0, ix1 + 1):
                    d = math.hypot(xx - px, yy - py)
                    a = clamp(1.0 - (d - radius * 0.45) / max(radius * 0.85, 0.45), 0.0, 1.0)
                    if a * val > glow[yy, xx]:
                        glow[yy, xx] = a * val

    # 12 distinct sharp geometric Silver-Empire / Elven rune glyphs (normalized x in [0,1], y in [0,1])
    glyphs = [
        # 0: Diamond star spear
        [((0.5, 0.08), (0.5, 0.92)), ((0.18, 0.50), (0.5, 0.18)), ((0.5, 0.18), (0.82, 0.50)), ((0.5, 0.82), (0.82, 0.50))],
        # 1: Elven chevron pillar
        [((0.22, 0.10), (0.22, 0.90)), ((0.22, 0.25), (0.78, 0.55)), ((0.22, 0.78), (0.76, 0.48)), ((0.78, 0.12), (0.78, 0.35))],
        # 2: Twin vertical ward + crossbar
        [((0.25, 0.12), (0.25, 0.88)), ((0.75, 0.12), (0.75, 0.88)), ((0.15, 0.50), (0.85, 0.50)), ((0.25, 0.18), (0.75, 0.82))],
        # 3: Angular crescent arc
        [((0.75, 0.12), (0.25, 0.35)), ((0.25, 0.35), (0.25, 0.65)), ((0.25, 0.65), (0.75, 0.88)), ((0.45, 0.50), (0.82, 0.50))],
        # 4: Crown trident rune
        [((0.50, 0.10), (0.50, 0.90)), ((0.16, 0.35), (0.50, 0.12)), ((0.84, 0.35), (0.50, 0.12)), ((0.22, 0.72), (0.78, 0.72))],
        # 5: Hourglass star node
        [((0.20, 0.12), (0.80, 0.12)), ((0.20, 0.12), (0.80, 0.88)), ((0.80, 0.12), (0.20, 0.88)), ((0.20, 0.88), (0.80, 0.88))],
        # 6: Stepped wing glyph
        [((0.18, 0.85), (0.50, 0.15)), ((0.50, 0.15), (0.82, 0.85)), ((0.30, 0.58), (0.70, 0.58)), ((0.50, 0.15), (0.50, 0.05))],
        # 7: Geometric lance & dot
        [((0.22, 0.14), (0.78, 0.14)), ((0.50, 0.14), (0.50, 0.88)), ((0.22, 0.48), (0.68, 0.48)), ((0.28, 0.86), (0.72, 0.86))],
        # 8: Double chevron arrow
        [((0.18, 0.22), (0.52, 0.50)), ((0.52, 0.50), (0.18, 0.78)), ((0.48, 0.22), (0.82, 0.50)), ((0.82, 0.50), (0.48, 0.78))],
        # 9: Split obelisk
        [((0.26, 0.12), (0.26, 0.88)), ((0.26, 0.14), (0.76, 0.38)), ((0.76, 0.38), (0.76, 0.88)), ((0.26, 0.60), (0.76, 0.60))],
        # 10: Lozenge separator
        [((0.50, 0.24), (0.76, 0.50)), ((0.76, 0.50), (0.50, 0.76)), ((0.50, 0.76), (0.24, 0.50)), ((0.24, 0.50), (0.50, 0.24))],
        # 11: Swept sigil
        [((0.18, 0.16), (0.82, 0.16)), ((0.82, 0.16), (0.22, 0.84)), ((0.22, 0.84), (0.82, 0.84)), ((0.50, 0.34), (0.50, 0.66))],
    ]

    # Tile crisp slender ancient-elven rune glyphs seamlessly across width w!
    cell_w = 13.0
    n_cells = int(w // cell_w)
    margin_x = 0.5 * (w - n_cells * cell_w)
    y_bot = y_lo_line + 3.0
    y_top = y_hi_line - 3.0
    gh = y_top - y_bot
    for ci in range(n_cells):
        g_idx = (ci * 5 + (ci // 3)) % len(glyphs)
        cx0 = margin_x + ci * cell_w + 2.0
        gw = cell_w - 4.0
        for (ax, ay), (bx, by) in glyphs[g_idx]:
            draw_seg(cx0 + ax * gw, y_bot + ay * gh, cx0 + bx * gw, y_bot + by * gh, radius=0.72, val=1.0)
        # Subtle mid-line separator dot between every 5 glyphs
        if ci % 5 == 4 and ci < n_cells - 1:
            dx = margin_x + (ci + 1) * cell_w
            draw_seg(dx, 0.5 * (y_bot + y_top) - 1.2, dx, 0.5 * (y_bot + y_top) + 1.2, radius=0.65, val=0.80)

    # Add refined cyan glow bloom around crisp rune cores!
    bloom = separable_box_blur(glow, radius=2, passes=2)
    core = np.clip(glow, 0.0, 1.0)
    halo = np.clip(bloom * 0.58, 0.0, 0.48)

    cyan_core_bc = np.array([0.520, 0.880, 0.980], dtype=np.float32)
    cyan_halo_bc = np.array([0.120, 0.400, 0.550], dtype=np.float32)
    cyan_core_emi = np.array([0.260, 0.720, 0.920], dtype=np.float32)
    cyan_halo_emi = np.array([0.060, 0.250, 0.390], dtype=np.float32)

    bc = bc * (1.0 - halo[..., None]) + cyan_halo_bc[None, None, :] * halo[..., None]
    bc = bc * (1.0 - core[..., None]) + cyan_core_bc[None, None, :] * core[..., None]
    emi = cyan_halo_emi[None, None, :] * halo[..., None] + cyan_core_emi[None, None, :] * core[..., None]
    met = met * (1.0 - core * 0.85)
    rgh = rgh * (1.0 - core * 0.60) + 0.16 * (core * 0.60)

    # Carved rune groove normal map!
    height -= core * 0.55
    nrm_v = sobel_normal_from_height(height, strength=0.75)
    nrm = np.clip(nrm_v * 0.5 + 0.5, 0.0, 1.0)
    return bc, met, rgh, nrm, emi


def paint_brushed_armor_plate_block(w: int, h: int):
    """Paint a subtle, ultra-clean brushed dark-titanium aerospace naval armor plating texture
    with crisp faint machined seam accent & subtle micro-brushed directional variation (ZERO noise!)."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # Subtle horizontal machined brushing streaks (very gentle +-1.8% luminance variation!)
    rng = np.random.default_rng(7707)
    row_var = rng.normal(0.0, 0.008, size=(h, 1)).astype(np.float32)
    row_var = separable_box_blur(np.repeat(row_var, w, axis=1), radius=1, passes=1)
    # Gentle clean top-to-bottom subtle metallic gradient (lighter near brow, deeper near keel)
    v_grad = (yy / max(h - 1, 1.0)) * 0.022 - 0.011

    base = np.array([0.205, 0.236, 0.274], dtype=np.float32)
    bc = np.clip(base[None, None, :] + (row_var + v_grad)[..., None], 0.14, 0.34)
    met = np.clip(0.36 + row_var * 1.5, 0.30, 0.44)
    rgh = np.clip(0.41 - row_var * 2.2 - v_grad * 0.8, 0.34, 0.48)

    # Subtle machined horizontal mid-seam micro-bevel line at y = h//2 (gives aerospace scale!)
    height = np.zeros((h, w), dtype=np.float32)
    ym = h // 2
    height[ym - 1 : ym + 1, :] = -0.35
    bc[ym - 1 : ym + 1, :] *= 0.86
    rgh[ym - 1 : ym + 1, :] = 0.48

    nrm_v = sobel_normal_from_height(height, strength=0.45)
    nrm = np.clip(nrm_v * 0.5 + 0.5, 0.0, 1.0)
    emi = np.zeros((h, w, 3), dtype=np.float32)
    return bc, met, rgh, nrm, emi


def build_p7_textures(objs_by_name: dict, p1_upper_check_mask: np.ndarray) -> tuple[dict, dict]:
    """Build Pass 7 unified 2K PBR atlas:
    - Starts from P4 approved textures (preserving 100% of upper deck & golden wing crests!)
      and P1/P3 baseline Normal map.
    - Paints our crisp glowing ancient-elven cyan rune strip, subtle brushed aerospace armor block,
      and 10 calibrated PBR swatches EXCLUSIVELY into verified 100%-unused UV regions (6px safety margin!).
    - Strictly asserts `upper_hull_max_diff == 0.0` across ALL 5 maps vs P1/P3 baseline!"""
    bc_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_BaseColor.png")
    met_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Metallic.png")[..., 0]
    rgh_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Roughness.png")[..., 0]
    nrm_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Normal.png")
    emi_p1 = load_image_raw_np(P1_TEX_DIR / "StarTemple_Emission.png")

    bc_out = load_image_raw_np(P4_TEX_DIR / "StarTemple_BaseColor.png")
    met_out = load_image_raw_np(P4_TEX_DIR / "StarTemple_Metallic.png")[..., 0]
    rgh_out = load_image_raw_np(P4_TEX_DIR / "StarTemple_Roughness.png")[..., 0]
    nrm_out = nrm_p1.copy()
    emi_out = load_image_raw_np(P4_TEX_DIR / "StarTemple_Emission.png")
    h, w, _ = bc_out.shape

    preserved_objs = [objs_by_name["GEO-hull"], objs_by_name["GEO-palace"], objs_by_name["GEO-garden"]]
    rune_box, armor_box, swatch_boxes = find_free_uv_regions(preserved_objs, h, w, margin_px=6)

    # 1) Paint crisp ancient-elven glowing cyan rune strip!
    rx0, ry0, rx1, ry1 = rune_box
    r_bc, r_met, r_rgh, r_nrm, r_emi = paint_crisp_ancient_elven_rune_strip(rx1 - rx0, ry1 - ry0)
    bc_out[ry0:ry1, rx0:rx1] = r_bc
    met_out[ry0:ry1, rx0:rx1] = r_met
    rgh_out[ry0:ry1, rx0:rx1] = r_rgh
    nrm_out[ry0:ry1, rx0:rx1] = r_nrm
    emi_out[ry0:ry1, rx0:rx1] = r_emi
    # Inset 2px horizontally & vertically for clean bilinear clamp inside strip
    rune_uv = (
        (rx0 + 2) / float(w - 1),
        (rx1 - 2) / float(w - 1),
        (ry0 + 1) / float(h - 1),
        (ry1 - 1) / float(h - 1),
    )
    print(f"  Painted crisp ancient-elven RUNE_STRIP px=[{rx0}:{rx1},{ry0}:{ry1}] ({rx1-rx0}x{ry1-ry0})")

    # 2) Paint subtle brushed dark-slate aerospace armor plate block!
    ax0, ay0, ax1, ay1 = armor_box
    a_bc, a_met, a_rgh, a_nrm, a_emi = paint_brushed_armor_plate_block(ax1 - ax0, ay1 - ay0)
    bc_out[ay0:ay1, ax0:ax1] = a_bc
    met_out[ay0:ay1, ax0:ax1] = a_met
    rgh_out[ay0:ay1, ax0:ax1] = a_rgh
    nrm_out[ay0:ay1, ax0:ax1] = a_nrm
    emi_out[ay0:ay1, ax0:ax1] = a_emi
    armor_uv = (
        (ax0 + 4) / float(w - 1),
        (ax1 - 4) / float(w - 1),
        (ay0 + 4) / float(h - 1),
        (ay1 - 4) / float(h - 1),
    )
    print(f"  Painted brushed HULL_ARMOR_PLATE px=[{ax0}:{ax1},{ay0}:{ay1}] ({ax1-ax0}x{ay1-ay0})")

    # 3) Paint 10 calibrated unified warship PBR swatches!
    swatch_specs = {
        # name:              (BaseColor RGB,          Met,  Rgh,  Emission RGB)
        "HULL_SLATE":       ((0.205, 0.236, 0.274),  0.36, 0.41, (0.000, 0.000, 0.000)),
        "HULL_SLATE_DARK":  ((0.152, 0.178, 0.212),  0.38, 0.43, (0.000, 0.000, 0.000)),
        "HULL_PEWTER":      ((0.292, 0.326, 0.366),  0.48, 0.35, (0.000, 0.000, 0.000)),
        "HULL_SILVER":      ((0.402, 0.438, 0.480),  0.58, 0.29, (0.000, 0.000, 0.000)),
        "HULL_DARK":        ((0.072, 0.086, 0.106),  0.46, 0.44, (0.000, 0.000, 0.000)),
        "HULL_GOLD":        ((0.835, 0.752, 0.578),  0.70, 0.31, (0.000, 0.000, 0.000)),
        "HULL_GOLD_HI":     ((0.902, 0.824, 0.658),  0.74, 0.26, (0.000, 0.000, 0.000)),
        "HULL_GOLD_DARK":   ((0.635, 0.562, 0.425),  0.64, 0.37, (0.000, 0.000, 0.000)),
        "CYAN_CORE":        ((0.460, 0.870, 0.980),  0.04, 0.16, (0.220, 0.720, 0.940)),
        "CYAN_SOFT":        ((0.260, 0.620, 0.780),  0.10, 0.24, (0.080, 0.340, 0.500)),
    }
    swatch_uvs = {
        "RUNE_STRIP": rune_uv,
        "HULL_ARMOR_PLATE": armor_uv,
    }
    for (sname, (srgb, smet, srgh, semi)), (x0, y0, x1, y1) in zip(swatch_specs.items(), swatch_boxes):
        bc_out[y0:y1, x0:x1] = srgb
        met_out[y0:y1, x0:x1] = smet
        rgh_out[y0:y1, x0:x1] = srgh
        nrm_out[y0:y1, x0:x1] = (0.5, 0.5, 1.0)
        emi_out[y0:y1, x0:x1] = semi
        u0 = (x0 + 6) / float(w - 1)
        u1 = (x1 - 6) / float(w - 1)
        v0 = (y0 + 6) / float(h - 1)
        v1 = (y1 - 6) / float(h - 1)
        swatch_uvs[sname] = (u0, u1, v0, v1)
        print(f"  Painted swatch {sname:16s} px=[{x0}:{x1},{y0}:{y1}]")

    # STRICT ZERO-REGRESSION GATE above waterline (Z > 0.20) across ALL 5 maps vs P1/P3 baseline!
    upper_bc_diff = float(np.abs(bc_out[p1_upper_check_mask] - bc_p1[p1_upper_check_mask]).max())
    upper_met_diff = float(np.abs(met_out[p1_upper_check_mask] - met_p1[p1_upper_check_mask]).max())
    upper_rgh_diff = float(np.abs(rgh_out[p1_upper_check_mask] - rgh_p1[p1_upper_check_mask]).max())
    upper_nrm_diff = float(np.abs(nrm_out[p1_upper_check_mask] - nrm_p1[p1_upper_check_mask]).max())
    upper_emi_diff = float(np.abs(emi_out[p1_upper_check_mask] - emi_p1[p1_upper_check_mask]).max())
    upper_max_diff = max(upper_bc_diff, upper_met_diff, upper_rgh_diff, upper_nrm_diff, upper_emi_diff)
    assert upper_max_diff < 1e-5, f"Upper hull texels altered! max_diff={upper_max_diff}"

    save_image_raw_png(bc_out, OUT_TEX_DIR / "StarTemple_BaseColor.png")
    save_image_raw_png(met_out, OUT_TEX_DIR / "StarTemple_Metallic.png")
    save_image_raw_png(rgh_out, OUT_TEX_DIR / "StarTemple_Roughness.png")
    save_image_raw_png(nrm_out, OUT_TEX_DIR / "StarTemple_Normal.png")
    save_image_raw_png(emi_out, OUT_TEX_DIR / "StarTemple_Emission.png")

    stats = {
        "upper_hull_max_diff": round(upper_max_diff, 6),
        "rune_strip_px": list(rune_box),
        "armor_plate_px": list(armor_box),
        "swatches_count": len(swatch_specs),
    }
    print("  Step 2 (Unified 2K PBR atlas) stats:", json.dumps(stats))
    return stats, swatch_uvs


# =============================================================================
# SHARED WATERTIGHT CAD SOLID BUILDERS (0 BOUNDARY EDGES BY CONSTRUCTION!)
# =============================================================================
def add_closed_section_solid(
    bm,
    uv_layer,
    sections_xyz: list[list[tuple[float, float, float]]],
    side_uvs_per_edge: list[tuple],
    start_cap_uv: tuple,
    end_cap_uv: tuple,
    strip_override_uvs: dict | None = None,
) -> list:
    sec_verts = [[bm.verts.new(Vector(p)) for p in sec] for sec in sections_xyz]
    m = len(sec_verts[0])
    assert len(side_uvs_per_edge) == m
    new_faces = []

    def add_cap_fan(ring, uv_box, reverse: bool):
        c = sum((v.co for v in ring), Vector((0.0, 0.0, 0.0))) / float(len(ring))
        vc_vert = bm.verts.new(c)
        uc, vc = uv_center(uv_box)
        for i in range(m):
            j = (i + 1) % m
            tri = (vc_vert, ring[j], ring[i]) if reverse else (vc_vert, ring[i], ring[j])
            f = bm.faces.new(tri)
            f.smooth = True
            for l in f.loops:
                l[uv_layer].uv = (uc, vc)
            new_faces.append(f)

    add_cap_fan(sec_verts[0], start_cap_uv, reverse=True)

    for s_idx in range(len(sec_verts) - 1):
        sa = sec_verts[s_idx]
        sb = sec_verts[s_idx + 1]
        for i in range(m):
            j = (i + 1) % m
            uv_box = side_uvs_per_edge[i]
            if strip_override_uvs and (s_idx, i) in strip_override_uvs:
                uv_box = strip_override_uvs[(s_idx, i)]
            uc, vc = uv_center(uv_box)
            f1 = bm.faces.new((sa[i], sa[j], sb[j]))
            f2 = bm.faces.new((sa[i], sb[j], sb[i]))
            for f in (f1, f2):
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                new_faces.append(f)

    add_cap_fan(sec_verts[-1], end_cap_uv, reverse=False)
    bmesh.ops.recalc_face_normals(bm, faces=new_faces)
    return new_faces


def add_closed_revolved_profile_frame(
    bm,
    uv_layer,
    n_seg: int,
    profile_rs: list[tuple[float, float]],
    profile_uvs: list[tuple],
    center: Vector,
    u_vec: Vector,
    v_vec: Vector,
    n_vec: Vector,
    phase_rad: float = 0.0,
) -> list:
    """Build a 100% closed watertight annular revolved solid in arbitrary 3D frame (center, u, v, n)."""
    m = len(profile_rs)
    assert len(profile_uvs) == m
    grid = []
    for k in range(n_seg):
        th = phase_rad + (2.0 * math.pi * k) / n_seg
        rad_dir = u_vec * math.cos(th) + v_vec * math.sin(th)
        ring = []
        for r, s in profile_rs:
            p = center + rad_dir * r + n_vec * s
            ring.append(bm.verts.new(p))
        grid.append(ring)

    new_faces = []
    for k in range(n_seg):
        kn = (k + 1) % n_seg
        rk = grid[k]
        rkn = grid[kn]
        for j in range(m):
            jn = (j + 1) % m
            uc, vc = uv_center(profile_uvs[j])
            f1 = bm.faces.new((rk[j], rkn[j], rkn[jn]))
            f2 = bm.faces.new((rk[j], rkn[jn], rk[jn]))
            for f in (f1, f2):
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                new_faces.append(f)

    bmesh.ops.recalc_face_normals(bm, faces=new_faces)
    return new_faces


def add_closed_loft_solid_frame(
    bm,
    uv_layer,
    n_seg: int,
    rings_rs: list[tuple[float, float]],
    strip_uvs: list[tuple],
    top_uv: tuple,
    bot_uv: tuple,
    top_s: float,
    bot_s: float,
    center: Vector,
    u_vec: Vector,
    v_vec: Vector,
    n_vec: Vector,
    phase_rad: float = 0.0,
) -> list:
    ring_verts = []
    for r, s in rings_rs:
        ring = []
        for k in range(n_seg):
            th = phase_rad + (2.0 * math.pi * k) / n_seg
            rad_dir = u_vec * math.cos(th) + v_vec * math.sin(th)
            ring.append(bm.verts.new(center + rad_dir * r + n_vec * s))
        ring_verts.append(ring)

    new_faces = []
    v_top = bm.verts.new(center + n_vec * top_s)
    ut, vt = uv_center(top_uv)
    for k in range(n_seg):
        kn = (k + 1) % n_seg
        f = bm.faces.new((v_top, ring_verts[0][k], ring_verts[0][kn]))
        f.smooth = True
        for l in f.loops:
            l[uv_layer].uv = (ut, vt)
        new_faces.append(f)

    for r_idx in range(len(ring_verts) - 1):
        ra = ring_verts[r_idx]
        rb = ring_verts[r_idx + 1]
        uc, vc = uv_center(strip_uvs[r_idx])
        for k in range(n_seg):
            kn = (k + 1) % n_seg
            f1 = bm.faces.new((ra[k], rb[k], rb[kn]))
            f2 = bm.faces.new((ra[k], rb[kn], ra[kn]))
            for f in (f1, f2):
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                new_faces.append(f)

    v_bot = bm.verts.new(center + n_vec * bot_s)
    ub, vb = uv_center(bot_uv)
    last_r = ring_verts[-1]
    for k in range(n_seg):
        kn = (k + 1) % n_seg
        f = bm.faces.new((v_bot, last_r[kn], last_r[k]))
        f.smooth = True
        for l in f.loops:
            l[uv_layer].uv = (ub, vb)
        new_faces.append(f)

    bmesh.ops.recalc_face_normals(bm, faces=new_faces)
    return new_faces


# =============================================================================
# STEP 3A: EXACT ANALYTICAL FACETED LOWER HULL GEOMETRY DEFINITION
# =============================================================================
def plane_x(plane_c: Vector, plane_n: Vector, y: float, z: float) -> float:
    return plane_c.x - (plane_n.y * (y - plane_c.y) + plane_n.z * (z - plane_c.z)) / plane_n.x


def intersect_two_planes_at_z(c1: Vector, n1: Vector, c2: Vector, n2: Vector, z: float) -> Vector:
    """Solve n1 . (p - c1) = 0 and n2 . (p - c2) = 0 for (x, y) at given z."""
    d1 = n1.dot(c1) - n1.z * z
    d2 = n2.dot(c2) - n2.z * z
    det = n1.x * n2.y - n1.y * n2.x
    assert abs(det) > 1e-7, "Parallel flank planes!"
    x = (d1 * n2.y - n1.y * d2) / det
    y = (n1.x * d2 - d1 * n2.x) / det
    return Vector((x, y, z))


def eval_p7_belly_z(x: float, y: float) -> float:
    """Exact bilaterally symmetrical piecewise-planar keel belly envelope (seamless cradle for the
    8-petal vectored-nozzle keel!)."""
    ax = abs(x)
    dy = y - KEEL_YC
    planes = (
        0.0480 + 0.250 * ax + 0.105 * (-dy),  # fore belly plate
        0.0460 + 0.300 * ax + 0.055 * (-dy),  # mid-fore belly cheek
        0.0460 + 0.300 * ax + 0.055 * (+dy),  # mid-aft belly cheek
        0.0480 + 0.250 * ax + 0.145 * (+dy),  # aft belly plate
    )
    return max(planes)


def compute_hull_flank_architecture() -> dict:
    """Compute exact mathematically flat starboard (+X) flank armor planes, straight shared chine
    intersections, 6 bilateral thruster socket coordinates, and upper deck collar stations!"""
    # Exact 3 planar thruster bays on +X side (mirrored symmetrically to -X!)
    C_f = Vector((0.0995, -0.2146, 0.1345))
    N_f = Vector((0.720, -0.390, -0.574)).normalized()
    R_f = 0.0405

    C_m = Vector((0.1555, -0.0220, 0.1240))
    N_m = Vector((0.768, 0.000, -0.640)).normalized()
    R_m = 0.0460

    C_a = Vector((0.1045, +0.1953, 0.1350))
    N_a = Vector((0.730, +0.305, -0.611)).normalized()
    R_a = 0.0405

    Z_TOP = 0.1720
    Z_BOT_F = 0.0880
    Z_BOT_M = 0.0800
    Z_BOT_A = 0.0920

    # Exact straight shared chine lines between Front-Mid and Mid-Aft flat plates!
    V_fm_top = intersect_two_planes_at_z(C_f, N_f, C_m, N_m, Z_TOP)
    V_fm_bot = intersect_two_planes_at_z(C_f, N_f, C_m, N_m, Z_BOT_M)

    V_ma_top = intersect_two_planes_at_z(C_m, N_m, C_a, N_a, Z_TOP)
    V_ma_bot = intersect_two_planes_at_z(C_m, N_m, C_a, N_a, Z_BOT_M)

    # Exact raked prow stem anchored flush right beneath the golden prow beak (Y=-0.508, Z=0.226)!
    P_prow_top = Vector((0.0, -0.464, Z_TOP))
    P_prow_chin = Vector((0.0, -0.344, 0.086))

    # Bow-Front chine top on plane P_f (cleanly ahead of Front Thruster!)
    y_bf_top = -0.296
    V_bf_top = Vector((plane_x(C_f, N_f, y_bf_top, Z_TOP), y_bf_top, Z_TOP))

    # Exact flat Bow Cheek plane P_bow defined directly by (P_prow_top, P_prow_chin, V_bf_top)!
    N_bow = (V_bf_top - P_prow_top).cross(P_prow_chin - P_prow_top).normalized()
    if N_bow.x < 0:
        N_bow = -N_bow

    # Exact bottom corner V_bf_bot = intersection of P_bow and P_f at Z_BOT_F!
    # Wait: if P_bow and P_f are very close in azimuth (nearly coplanar), pick clean y_bf_bot = -0.282 on P_f
    # and check distance to P_bow; if nearly coplanar (< 5mm), project cleanly onto P_f!
    det_bf = N_bow.x * N_f.y - N_bow.y * N_f.x
    if abs(det_bf) > 0.06:
        V_bf_bot = intersect_two_planes_at_z(P_prow_top, N_bow, C_f, N_f, Z_BOT_F)
        if not (-0.310 <= V_bf_bot.y <= -0.268):
            y_bf_bot = -0.282
            V_bf_bot = Vector((plane_x(C_f, N_f, y_bf_bot, Z_BOT_F), y_bf_bot, Z_BOT_F))
    else:
        y_bf_bot = -0.282
        V_bf_bot = Vector((plane_x(C_f, N_f, y_bf_bot, Z_BOT_F), y_bf_bot, Z_BOT_F))

    # Aft-Stern chine line on plane P_a (cleanly aft of Aft Thruster!)
    y_as_top = +0.308
    y_as_bot = +0.292
    V_as_top = Vector((plane_x(C_a, N_a, y_as_top, Z_TOP), y_as_top, Z_TOP))
    V_as_bot = Vector((plane_x(C_a, N_a, y_as_bot, Z_BOT_A), y_as_bot, Z_BOT_A))

    # Stern Flank Bevel & Transom corner
    V_st_top = Vector((0.056, +0.422, Z_TOP))
    V_st_bot = Vector((0.020, +0.412, 0.110))
    N_stern = (V_st_top - V_as_top).cross(V_as_bot - V_as_top).normalized()
    if N_stern.x < 0:
        N_stern = -N_stern
    V_st_bot.x = max(0.014, plane_x(V_as_top, N_stern, V_st_bot.y, V_st_bot.z))

    # Centerline stern transom lip & chin (tucked cleanly under golden stern rim!)
    P_stern_top = Vector((0.0, +0.464, Z_TOP))
    P_stern_chin = Vector((0.0, +0.418, 0.112))

    # Re-center Mid thruster cleanly halfway between V_fm and V_ma!
    mid_y_center = 0.5 * (0.5 * (V_fm_top.y + V_fm_bot.y) + 0.5 * (V_ma_top.y + V_ma_bot.y))
    C_m = Vector((plane_x(C_m, N_m, mid_y_center, 0.1245), mid_y_center, 0.1245))

    return {
        "Z_TOP": Z_TOP,
        "planes": {
            "bow": (P_prow_top, N_bow),
            "front": (C_f, N_f),
            "mid": (C_m, N_m),
            "aft": (C_a, N_a),
            "stern": (V_as_top, N_stern),
        },
        "thrusters_pos_x": [
            {"name": "front", "center": C_f, "normal": N_f, "r_pocket": R_f, "r_bezel": R_f + 0.0045},
            {"name": "mid",   "center": C_m, "normal": N_m, "r_pocket": R_m, "r_bezel": R_m + 0.0050},
            {"name": "aft",   "center": C_a, "normal": N_a, "r_pocket": R_a, "r_bezel": R_a + 0.0045},
        ],
        "flank_top": [P_prow_top, V_bf_top, V_fm_top, V_ma_top, V_as_top, V_st_top, P_stern_top],
        "flank_bot": [P_prow_chin, V_bf_bot, V_fm_bot, V_ma_bot, V_as_bot, V_st_bot, P_stern_chin],
    }


def eval_deck_rim_x(y: float) -> float:
    """Clean bilaterally symmetrical outer golden deck overhang contour X_deck(y) measured from P3/P6."""
    pts = [
        (-0.500, 0.000),
        (-0.465, 0.024),
        (-0.432, 0.044),
        (-0.296, 0.116),
        (-0.105, 0.214),
        (-0.022, 0.264),
        (+0.055, 0.224),
        (+0.308, 0.110),
        (+0.422, 0.068),
        (+0.492, 0.032),
        (+0.502, 0.000),
    ]
    if y <= pts[0][0]:
        return pts[0][1]
    if y >= pts[-1][0]:
        return pts[-1][1]
    for i in range(len(pts) - 1):
        y0, x0 = pts[i]
        y1, x1 = pts[i + 1]
        if y0 <= y <= y1:
            t = (y - y0) / max(y1 - y0, 1e-9)
            return x0 + (x1 - x0) * t
    return 0.0


# =============================================================================
# STEP 3B: BUILD PRODUCTION-GRADE WATERTIGHT CAD LOWER HULL IN GEO-HULL
# =============================================================================
def build_clean_linear_lower_hull(hull_obj, arch: dict, swatch_uvs: dict) -> dict:
    """Append our brand-new, 100% watertight (`0` boundary edges, `0` non-manifold edges),
    bilaterally symmetrical, razor-crisp linear faceted aerospace lower hull + 6 coplanar recessed
    circular thruster pockets + sculpted beveled champagne-gold bow armor trim arcs + structural
    keel spine chines directly into GEO-hull!"""
    bm = bmesh.new()
    bm.from_mesh(hull_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    uv_layer = bm.loops.layers.uv.active

    old_vert_count = len(bm.verts)
    new_faces = []

    uv_slate = swatch_uvs["HULL_SLATE"]
    uv_slate_d = swatch_uvs["HULL_SLATE_DARK"]
    uv_pewter = swatch_uvs["HULL_PEWTER"]
    uv_silver = swatch_uvs["HULL_SILVER"]
    uv_dark = swatch_uvs["HULL_DARK"]
    uv_gold = swatch_uvs["HULL_GOLD"]
    uv_gold_hi = swatch_uvs["HULL_GOLD_HI"]
    uv_gold_d = swatch_uvs["HULL_GOLD_DARK"]
    uv_rune = swatch_uvs["RUNE_STRIP"]
    uv_armor = swatch_uvs["HULL_ARMOR_PLATE"]

    def make_tri(v0, v1, v2, uv_box, custom_uvs=None):
        f = bm.faces.new((v0, v1, v2))
        f.smooth = True
        if custom_uvs is not None:
            for l, uv in zip(f.loops, custom_uvs):
                l[uv_layer].uv = uv
        else:
            uc, vc = uv_center(uv_box)
            for l in f.loops:
                l[uv_layer].uv = (uc, vc)
        new_faces.append(f)
        return f

    def make_quad_tris(a0, a1, b1, b0, uv_box, custom_uvs=None, flip_diag=False):
        """Split quad (a0, a1, b1, b0) symmetrically into 2 triangles."""
        if custom_uvs is not None:
            u_a0, u_a1, u_b1, u_b0 = custom_uvs
            if not flip_diag:
                make_tri(a0, a1, b1, uv_box, (u_a0, u_a1, u_b1))
                make_tri(a0, b1, b0, uv_box, (u_a0, u_b1, u_b0))
            else:
                make_tri(a0, a1, b0, uv_box, (u_a0, u_a1, u_b0))
                make_tri(a1, b1, b0, uv_box, (u_a1, u_b1, u_b0))
        else:
            if not flip_diag:
                make_tri(a0, a1, b1, uv_box)
                make_tri(a0, b1, b0, uv_box)
            else:
                make_tri(a0, a1, b0, uv_box)
                make_tri(a1, b1, b0, uv_box)

    # -------------------------------------------------------------------------
    # 1) DEFINE THE CLOSED PERIMETER STATION LOOP AROUND THE SHIP (PORT & STARBOARD!)
    #    We build 24 exact matching intervals on each of the 3 thruster bays (6 per side)
    #    and exact matching vertices on upper rails so ZERO T-junctions can ever exist!
    # -------------------------------------------------------------------------
    flank_top = arch["flank_top"]  # 7 pts: [ProwTop, BF_top, FM_top, MA_top, AS_top, ST_top, SternTop]
    flank_bot = arch["flank_bot"]  # 7 pts: [ProwChin, BF_bot, FM_bot, MA_bot, AS_bot, ST_bot, SternChin]

    # For bays 1 (Front: idx 1->2), 2 (Mid: idx 2->3), 3 (Aft: idx 3->4), subdivide top & bottom edge into N_EDGE=6 segments
    # so the 24-gon thruster pocket stitches 1-to-1 with ZERO T-junctions!
    # For bays 0 (Bow: 0->1), 4 (Stern flank: 4->5), 5 (Stern transom: 5->6), use N_SIMPLE=2 (or 1) segments!
    N_BAY = 6
    bay_divs = [2, N_BAY, N_BAY, N_BAY, 2, 1]  # 6 segments from Prow(0) to Stern(6)

    # Build ordered list of starboard (+X) perimeter stations from Prow (X=0) to Stern (X=0):
    # Track exact station indices where each bay starts & ends!
    st_flank_top = []
    st_flank_bot = []
    st_bay_slices = []  # (bay_idx, start_i, end_i)
    for b_idx, n_div in enumerate(bay_divs):
        start_i = len(st_flank_top)
        p_t0, p_t1 = flank_top[b_idx], flank_top[b_idx + 1]
        p_b0, p_b1 = flank_bot[b_idx], flank_bot[b_idx + 1]
        for k in range(n_div):
            t = k / float(n_div)
            st_flank_top.append(p_t0.lerp(p_t1, t))
            st_flank_bot.append(p_b0.lerp(p_b1, t))
        st_bay_slices.append((b_idx, start_i, start_i + n_div))
    # Append final Stern centerline point!
    st_flank_top.append(flank_top[-1].copy())
    st_flank_bot.append(flank_bot[-1].copy())

    n_st = len(st_flank_top)  # index 0 is Prow X=0, index n_st-1 is Stern X=0

    # Compute exact upper collar / rune belt / armor brow rails for every station i = 0..n_st-1!
    # Every upper rail follows the exact straight diamond golden deck overhang contour!
    def build_upper_rail_pt(pt_ft: Vector, rail_kind: str, i_st: int) -> Vector:
        if i_st == 0:
            # Prow centerline stem tip tucked cleanly beneath golden prow beak (Y=-0.508, Z=0.226)!
            prow_map = {
                "seat":     Vector((0.0, -0.490, 0.214)),
                "lip":      Vector((0.0, -0.484, 0.206)),
                "rune_top": Vector((0.0, -0.478, 0.204)),
                "rune_bot": Vector((0.0, -0.468, 0.188)),
                "brow_out": Vector((0.0, -0.470, 0.181)),
            }
            return prow_map[rail_kind]
        if i_st == n_st - 1:
            # Stern centerline transom edge tucked cleanly beneath golden stern rim!
            stern_map = {
                "seat":     Vector((0.0, +0.488, 0.214)),
                "lip":      Vector((0.0, +0.482, 0.206)),
                "rune_top": Vector((0.0, +0.476, 0.204)),
                "rune_bot": Vector((0.0, +0.470, 0.188)),
                "brow_out": Vector((0.0, +0.472, 0.181)),
            }
            return stern_map[rail_kind]

        y = pt_ft.y
        xd = eval_deck_rim_x(y)
        # Keep the widest midship corner (behind hanging golden diamond crest at Y=-0.022)
        # tucked cleanly behind X=0.246 so zero dark hull clips through the golden crest!
        crest_tuck = 0.015 * math.exp(-((y + 0.022) / 0.045) ** 2)
        if rail_kind == "seat":
            return Vector((max(0.008, xd - 0.008 - crest_tuck * 0.6), y, 0.214))
        if rail_kind == "lip":
            return Vector((max(0.010, xd - 0.005 - crest_tuck * 0.7), y, 0.206))
        if rail_kind == "rune_top":
            # Crisp 7mm recessed shadow trough right snug under golden overhang lip!
            x_r = max(pt_ft.x + 0.006, xd - 0.011 - crest_tuck)
            return Vector((x_r, y, 0.204))
        if rail_kind == "rune_bot":
            x_r = max(pt_ft.x + 0.004, xd - 0.013 - crest_tuck)
            return Vector((x_r, y, 0.188))
        if rail_kind == "brow_out":
            # Crisp proud beveled armor brow protruding +6mm out beneath the rune channel!
            x_b = max(pt_ft.x + 0.010, xd - 0.006 - crest_tuck * 0.9)
            return Vector((x_b, y, 0.181))
        raise ValueError(rail_kind)

    # Build lower chine chamfer & keel belly rails for every station i = 0..n_st-1!
    def build_lower_rail_pt(pt_fb: Vector, rail_kind: str, i_st: int) -> Vector:
        if i_st == 0:
            return pt_fb.copy() if rail_kind == "chine_bevel" else Vector((0.0, pt_fb.y + 0.006, pt_fb.z - 0.002))
        if i_st == n_st - 1:
            return pt_fb.copy() if rail_kind == "chine_bevel" else Vector((0.0, pt_fb.y - 0.004, pt_fb.z - 0.002))
        if rail_kind == "chine_bevel":
            # Crisp 6mm beveled lower chine transition below the flat flank plates!
            xb = max(0.008, pt_fb.x - 0.009)
            zb = max(eval_p7_belly_z(xb, pt_fb.y) + 0.004, pt_fb.z - 0.007)
            return Vector((xb, pt_fb.y, zb))
        if rail_kind == "belly_mid":
            # Flat keel belly midway to centerline spine, evaluated on exact planar belly envelope!
            xm = pt_fb.x * 0.45
            ym = pt_fb.y
            zm = eval_p7_belly_z(xm, ym)
            return Vector((xm, ym, zm))
        raise ValueError(rail_kind)

    # Create shared BMesh vertices for ALL rails on BOTH +X (side=+1) and -X (side=-1)!
    # At i = 0 (prow) and i = n_st - 1 (stern), X = 0 vertices are SHARED between Port and Starboard!
    rail_names = ["seat", "lip", "rune_top", "rune_bot", "brow_out", "flank_top", "flank_bot", "chine_bevel", "belly_mid"]
    verts_rail = {rn: {+1: [], -1: []} for rn in rail_names}

    for i in range(n_st):
        for rn in rail_names:
            if rn == "flank_top":
                p = st_flank_top[i].copy()
            elif rn == "flank_bot":
                p = st_flank_bot[i].copy()
            elif rn in ("chine_bevel", "belly_mid"):
                p = build_lower_rail_pt(st_flank_bot[i], rn, i)
            else:
                p = build_upper_rail_pt(st_flank_top[i], rn, i)

            if i == 0 or i == n_st - 1:
                p.x = 0.0
                v_shared = bm.verts.new(p)
                verts_rail[rn][+1].append(v_shared)
                verts_rail[rn][-1].append(v_shared)
            else:
                vp = bm.verts.new(p)
                vm = bm.verts.new(Vector((-p.x, p.y, p.z)))
                verts_rail[rn][+1].append(vp)
                verts_rail[rn][-1].append(vm)

    # Centerline keel spine vertices (X=0, shared by Port & Starboard!) for i = 0..n_st-1
    verts_keel_center = []
    for i in range(n_st):
        if i == 0:
            verts_keel_center.append(verts_rail["belly_mid"][+1][0])
        elif i == n_st - 1:
            verts_keel_center.append(verts_rail["belly_mid"][+1][-1])
        else:
            yc_i = st_flank_bot[i].y
            zc_i = eval_p7_belly_z(0.0, yc_i)
            verts_keel_center.append(bm.verts.new(Vector((0.0, yc_i, zc_i))))

    # Buried top cap center vertex at Z = 0.216 (closes top 100% watertightly!)
    v_top_cap = bm.verts.new(Vector((0.0, 0.0, 0.216)))

    # Helper to compute arc-length U coordinates along the rune strip so glyphs never stretch!
    rune_arc = [0.0]
    for i in range(1, n_st):
        p0 = verts_rail["rune_top"][+1][i - 1].co
        p1 = verts_rail["rune_top"][+1][i].co
        rune_arc.append(rune_arc[-1] + (p1 - p0).length)
    total_rune_len = max(rune_arc[-1], 1e-6)
    ru0, ru1, rv0, rv1 = uv_rune

    # -------------------------------------------------------------------------
    # 2) STITCH UPPER COLLAR, RECESSED CYAN RUNE BELT, ARMOR BROW & SOFFIT!
    # -------------------------------------------------------------------------
    for side in (+1, -1):
        flip_d = (side < 0)
        # Top buried cap fan (`v_top_cap` -> `seat`)
        r_seat = verts_rail["seat"][side]
        for i in range(n_st - 1):
            v0, v1 = r_seat[i], r_seat[i + 1]
            if side == +1:
                make_tri(v_top_cap, v1, v0, uv_dark)
            else:
                make_tri(v_top_cap, v0, v1, uv_dark)

        # Rail strips above flank_top:
        #   seat -> lip (buried overhang underside: uv_dark)
        #   lip -> rune_top (shadow recess roof: uv_dark)
        #   rune_top -> rune_bot (CRISP GLOWING ANCIENT-ELVEN RUNE BELT: uv_rune on bays 1..4, uv_slate_d on bow tip/stern!)
        #   rune_bot -> brow_out (crisp machined pewter/silver brow upper bevel: uv_pewter)
        #   brow_out -> flank_top (angled upper armor soffit bevel: uv_slate_d)
        upper_strips = [
            ("seat", "lip", uv_dark, False),
            ("lip", "rune_top", uv_dark, False),
            ("rune_top", "rune_bot", uv_rune, True),
            ("rune_bot", "brow_out", uv_pewter, False),
            ("brow_out", "flank_top", uv_slate_d, False),
        ]
        for r_up, r_dn, uvb, is_rune_strip in upper_strips:
            va = verts_rail[r_up][side]
            vb = verts_rail[r_dn][side]
            for i in range(n_st - 1):
                a0, a1, b1, b0 = va[i], va[i + 1], vb[i + 1], vb[i]
                if side == -1:
                    a0, a1, b1, b0 = va[i + 1], va[i], vb[i], vb[i + 1]
                # Check if inside glowing rune zone (Y from -0.435 to +0.422, excluding very front prow tip & stern transom!)
                ym = 0.5 * (va[i].co.y + va[i + 1].co.y)
                if is_rune_strip and (-0.435 <= ym <= 0.422):
                    # Tile cleanly 3.0x along each side using exact arc length -> zero distortion!
                    s0 = (rune_arc[i] / total_rune_len) * 3.0
                    s1 = (rune_arc[i + 1] / total_rune_len) * 3.0
                    # Wrap cleanly per segment into [0, 1] inside the strip (or piecewise tile without jump!)
                    # Even cleaner: map each segment cleanly within [ru0, ru1] proportional to its length!
                    frac0 = (s0 % 1.0)
                    frac1 = frac0 + (s1 - s0)
                    if frac1 > 1.0:
                        frac0 = 0.0
                        frac1 = min(1.0, s1 - s0)
                    u_a = ru0 + (ru1 - ru0) * frac0
                    u_b = ru0 + (ru1 - ru0) * frac1
                    if side == +1:
                        cuvs = ((u_a, rv1), (u_b, rv1), (u_b, rv0), (u_a, rv0))
                    else:
                        cuvs = ((u_b, rv1), (u_a, rv1), (u_a, rv0), (u_b, rv0))
                    make_quad_tris(a0, a1, b1, b0, uv_rune, custom_uvs=cuvs, flip_diag=flip_d)
                else:
                    use_uv = uv_dark if is_rune_strip else uvb
                    make_quad_tris(a0, a1, b1, b0, use_uv, flip_diag=flip_d)

    # -------------------------------------------------------------------------
    # 3) MAIN FLAT-FACETED FLANK ARMOR ZONE (`flank_top` -> `flank_bot`):
    #    - Bays 0 (Bow Cheek), 4 (Stern Flank), 5 (Stern Transom): Clean dead-flat armor plates!
    #    - Bays 1 (Front Thruster), 2 (Mid Thruster), 3 (Aft Thruster):
    #      EXACT COPLANAR FLAT PLATES WITH INTEGRATED 24-GON RECESSED CIRCULAR THRUSTER SOCKETS!
    #      (Every perimeter vertex shared 1-to-1 with adjacent bays & rails -> 0 boundary edges!)
    # -------------------------------------------------------------------------
    au0, au1, av0, av1 = uv_armor

    # Pre-create vertical edge vertices along the 4 bay dividers (between bays 0|1, 1|2, 2|3, 3|4)
    # with N_BAY=6 subdivisions so adjacent thruster plates share exact vertices along their shared straight chine!
    divider_idx_list = [st_bay_slices[1][1], st_bay_slices[2][1], st_bay_slices[3][1], st_bay_slices[4][1]]
    divider_edges = {}  # (side, st_i) -> list of N_BAY+1 verts from top (0) to bot (N_BAY)
    for side in (+1, -1):
        for st_i in divider_idx_list:
            vt = verts_rail["flank_top"][side][st_i]
            vb = verts_rail["flank_bot"][side][st_i]
            chain = [vt]
            for k in range(1, N_BAY):
                t = k / float(N_BAY)
                chain.append(bm.verts.new(vt.co.lerp(vb.co, t)))
            chain.append(vb)
            divider_edges[(side, st_i)] = chain

    # Helper to build a dead-flat coplanar thruster socket plate on bay b_idx in {1, 2, 3}!
    def build_thruster_socket_plate(side: int, st_start: int, st_end: int, thr_spec: dict):
        # Gather exact 24 perimeter vertices in CCW order as viewed from OUTSIDE the hull!
        # Top edge: st_start -> st_end (N_BAY+1 verts)
        # Right/Aft edge: divider st_end top -> bot (N_BAY+1 verts)
        # Bottom edge: st_end -> st_start (N_BAY+1 verts)
        # Left/Fore edge: divider st_start bot -> top (N_BAY+1 verts)
        top_v = [verts_rail["flank_top"][side][i] for i in range(st_start, st_end + 1)]
        aft_v = divider_edges[(side, st_end)]
        bot_v = [verts_rail["flank_bot"][side][i] for i in range(st_end, st_start - 1, -1)]
        fore_v = list(reversed(divider_edges[(side, st_start)]))

        # 24 unique perimeter vertices going: top (0..5), aft (0..5), bot (0..5), fore (0..5)
        perim = top_v[:-1] + aft_v[:-1] + bot_v[:-1] + fore_v[:-1]
        assert len(perim) == 4 * N_BAY  # 24!

        # Exact thruster center & outward normal on this side!
        c_base = thr_spec["center"]
        n_base = thr_spec["normal"]
        c_pt = Vector((c_base.x * side, c_base.y, c_base.z))
        n_out = Vector((n_base.x * side, n_base.y, n_base.z)).normalized()
        r_p = thr_spec["r_pocket"]

        # Ensure perimeter loop is ordered CCW when viewed from +n_out!
        # Check signed area of perim projected onto n_out
        area_acc = Vector((0.0, 0.0, 0.0))
        for k in range(len(perim)):
            p0 = perim[k].co - c_pt
            p1 = perim[(k + 1) % len(perim)].co - c_pt
            area_acc += p0.cross(p1)
        if area_acc.dot(n_out) < 0:
            perim = list(reversed(perim))

        # Build exact 24-vertex circle on plane (c_pt, n_out) aligned angularly to each perimeter vertex!
        # Using exact radial direction of each perimeter vertex projected onto the thruster plane guarantees
        # ZERO twisted quads and 100% clean non-overlapping coplanar radial strips!
        ring_outer = []     # s = 0.000, r = r_p (on exact armor plate plane!)
        ring_chamf = []     # s = -0.0032, r = r_p * 0.945 (crisp machined pewter chamfer lip!)
        ring_well_bot = []  # s = -0.0175, r = r_p * 0.900 (deep recessed dark gunmetal socket backwall!)

        for vp in perim:
            d = vp.co - c_pt
            d_tan = d - n_out * d.dot(n_out)
            d_dir = d_tan.normalized()
            ring_outer.append(bm.verts.new(c_pt + d_dir * r_p))
            ring_chamf.append(bm.verts.new(c_pt + d_dir * (r_p * 0.945) - n_out * 0.0032))
            ring_well_bot.append(bm.verts.new(c_pt + d_dir * (r_p * 0.900) - n_out * 0.0175))

        v_well_cap = bm.verts.new(c_pt - n_out * 0.0180)

        # Build tangent basis for clean planar UVs on the brushed armor plate!
        u_tan = Vector((0.0, 1.0, 0.0))
        u_tan = (u_tan - n_out * u_tan.dot(n_out)).normalized()
        v_tan = n_out.cross(u_tan).normalized()
        if v_tan.z < 0:
            v_tan = -v_tan

        def armor_uv_at(co: Vector):
            d = co - c_pt
            uu = clamp(0.5 + d.dot(u_tan) / 0.22, 0.05, 0.95)
            vv = clamp(0.5 + d.dot(v_tan) / 0.11, 0.05, 0.95)
            return (au0 + (au1 - au0) * uu, av0 + (av1 - av0) * vv)

        m = len(perim)
        for k in range(m):
            kn = (k + 1) % m
            # 1) Dead-flat coplanar armor plate ring: perim -> ring_outer (brushed slate armor!)
            cuvs = (
                armor_uv_at(perim[k].co),
                armor_uv_at(perim[kn].co),
                armor_uv_at(ring_outer[kn].co),
                armor_uv_at(ring_outer[k].co),
            )
            make_quad_tris(perim[k], perim[kn], ring_outer[kn], ring_outer[k], uv_armor, custom_uvs=cuvs)
            # 2) Crisp machined pewter chamfer lip: ring_outer -> ring_chamf
            make_quad_tris(ring_outer[k], ring_outer[kn], ring_chamf[kn], ring_chamf[k], uv_pewter)
            # 3) Deep recessed dark-gunmetal socket wall: ring_chamf -> ring_well_bot
            make_quad_tris(ring_chamf[k], ring_chamf[kn], ring_well_bot[kn], ring_well_bot[k], uv_dark)
            # 4) Solid closed dark backplate cap inside socket: ring_well_bot -> v_well_cap
            make_tri(ring_well_bot[k], ring_well_bot[kn], v_well_cap, uv_dark)

    # Stitch ALL 6 bays (Bow Cheek, 3 Thruster Socket Plates, Stern Flank, Stern Transom) on BOTH sides!
    thr_list = arch["thrusters_pos_x"]
    for side in (+1, -1):
        flip_d = (side < 0)
        for b_idx, st_s, st_e in st_bay_slices:
            if b_idx in (1, 2, 3):
                build_thruster_socket_plate(side, st_s, st_e, thr_list[b_idx - 1])
            elif b_idx == 0:
                # Bow Cheek (from Prow Stem st_s=0 to Bow-Front divider st_e):
                # Left side is Prow Stem (1 edge), Right side is subdivided divider st_e (N_BAY+1 verts)!
                # Stitch cleanly with zero T-junctions by subdividing the bow cheek interior cleanly!
                div_right = divider_edges[(side, st_e)]
                vt_left = verts_rail["flank_top"][side][st_s]
                vb_left = verts_rail["flank_bot"][side][st_s]
                # Create matching N_BAY-1 intermediate verts along the prow stem (SHARED between +1 and -1!)
                if side == +1:
                    prow_stem_chain = [vt_left]
                    for k in range(1, N_BAY):
                        t = k / float(N_BAY)
                        prow_stem_chain.append(bm.verts.new(vt_left.co.lerp(vb_left.co, t)))
                    prow_stem_chain.append(vb_left)
                    divider_edges[(0, "prow_stem")] = prow_stem_chain
                stem_chain = divider_edges[(0, "prow_stem")]

                # Mid vertical column at st_s + 1 (since bay 0 has 2 horizontal divisions!)
                vt_mid = verts_rail["flank_top"][side][st_s + 1]
                vb_mid = verts_rail["flank_bot"][side][st_s + 1]
                mid_chain = [vt_mid]
                for k in range(1, N_BAY):
                    t = k / float(N_BAY)
                    mid_chain.append(bm.verts.new(vt_mid.co.lerp(vb_mid.co, t)))
                mid_chain.append(vb_mid)

                cols = [stem_chain, mid_chain, div_right]
                for ci in range(2):
                    ca, cb = cols[ci], cols[ci + 1]
                    for rj in range(N_BAY):
                        a0, a1, b1, b0 = ca[rj], cb[rj], cb[rj + 1], ca[rj + 1]
                        if side == -1:
                            a0, a1, b1, b0 = cb[rj], ca[rj], ca[rj + 1], cb[rj + 1]
                        make_quad_tris(a0, a1, b1, b0, uv_slate, flip_diag=flip_d)
            elif b_idx == 4:
                # Stern Flank (from Aft-Stern divider st_s to Stern Corner st_e, 2 horizontal divisions!)
                div_left = divider_edges[(side, st_s)]
                vt_mid = verts_rail["flank_top"][side][st_s + 1]
                vb_mid = verts_rail["flank_bot"][side][st_s + 1]
                mid_chain = [vt_mid]
                for k in range(1, N_BAY):
                    t = k / float(N_BAY)
                    mid_chain.append(bm.verts.new(vt_mid.co.lerp(vb_mid.co, t)))
                mid_chain.append(vb_mid)

                vt_r = verts_rail["flank_top"][side][st_e]
                vb_r = verts_rail["flank_bot"][side][st_e]
                right_chain = [vt_r]
                for k in range(1, N_BAY):
                    t = k / float(N_BAY)
                    right_chain.append(bm.verts.new(vt_r.co.lerp(vb_r.co, t)))
                right_chain.append(vb_r)
                divider_edges[(side, st_e)] = right_chain

                cols = [div_left, mid_chain, right_chain]
                for ci in range(2):
                    ca, cb = cols[ci], cols[ci + 1]
                    for rj in range(N_BAY):
                        a0, a1, b1, b0 = ca[rj], cb[rj], cb[rj + 1], ca[rj + 1]
                        if side == -1:
                            a0, a1, b1, b0 = cb[rj], ca[rj], ca[rj + 1], cb[rj + 1]
                        make_quad_tris(a0, a1, b1, b0, uv_slate, flip_diag=flip_d)
            elif b_idx == 5:
                # Stern Transom Bevel (from Stern Corner st_s to Stern Centerline st_e!)
                div_left = divider_edges[(side, st_s)]
                vt_r = verts_rail["flank_top"][side][st_e]
                vb_r = verts_rail["flank_bot"][side][st_e]
                if side == +1:
                    stern_chain = [vt_r]
                    for k in range(1, N_BAY):
                        t = k / float(N_BAY)
                        stern_chain.append(bm.verts.new(vt_r.co.lerp(vb_r.co, t)))
                    stern_chain.append(vb_r)
                    divider_edges[(0, "stern_stem")] = stern_chain
                stern_chain = divider_edges[(0, "stern_stem")]

                for rj in range(N_BAY):
                    a0, a1, b1, b0 = div_left[rj], stern_chain[rj], stern_chain[rj + 1], div_left[rj + 1]
                    if side == -1:
                        a0, a1, b1, b0 = stern_chain[rj], div_left[rj], div_left[rj + 1], stern_chain[rj + 1]
                    make_quad_tris(a0, a1, b1, b0, uv_slate_d, flip_diag=flip_d)

    # -------------------------------------------------------------------------
    # 4) STITCH LOWER CHINE BEVEL & FLAT-FACETED KEEL BELLY TO CENTERLINE X = 0!
    # -------------------------------------------------------------------------
    for side in (+1, -1):
        flip_d = (side < 0)
        # flank_bot -> chine_bevel (crisp machined lower chine chamfer!)
        # chine_bevel -> belly_mid (outer keel belly plate!)
        # belly_mid -> keel_center (inner keel belly plate converging cleanly to X=0!)
        lower_strips = [
            ("flank_bot", "chine_bevel", uv_pewter),
            ("chine_bevel", "belly_mid", uv_slate_d),
        ]
        for r_up, r_dn, uvb in lower_strips:
            va = verts_rail[r_up][side]
            vb = verts_rail[r_dn][side]
            for i in range(n_st - 1):
                a0, a1, b1, b0 = va[i], va[i + 1], vb[i + 1], vb[i]
                if side == -1:
                    a0, a1, b1, b0 = va[i + 1], va[i], vb[i], vb[i + 1]
                # Handle shared prow/stern degenerate quad corners cleanly as single triangles!
                if a0 == b0 and a1 == b1:
                    continue
                elif a0 == b0:
                    make_tri(a0, a1, b1, uvb)
                elif a1 == b1:
                    make_tri(a0, a1, b0, uvb)
                else:
                    make_quad_tris(a0, a1, b1, b0, uvb, flip_diag=flip_d)

        # belly_mid -> verts_keel_center
        va = verts_rail["belly_mid"][side]
        vb = verts_keel_center
        for i in range(n_st - 1):
            a0, a1, b1, b0 = va[i], va[i + 1], vb[i + 1], vb[i]
            if side == -1:
                a0, a1, b1, b0 = va[i + 1], va[i], vb[i], vb[i + 1]
            if a0 == b0 and a1 == b1:
                continue
            elif a0 == b0:
                make_tri(a0, a1, b1, uv_slate_d)
            elif a1 == b1:
                make_tri(a0, a1, b0, uv_slate_d)
            else:
                make_quad_tris(a0, a1, b1, b0, uv_slate_d, flip_diag=flip_d)

    # Recalc normals on the main watertight lower hull shell BEFORE appending proud sculpted details
    bmesh.ops.recalc_face_normals(bm, faces=new_faces)

    # -------------------------------------------------------------------------
    # 5) SCULPTED PROUD WATERTIGHT ARCHITECTURAL DETAILS ON THE LOWER HULL:
    #    A. Champagne-Gold Beveled Bow Armor Trim Arcs (Port & Starboard, flush on P_bow!)
    #    B. Crisp Beveled Inter-Bay Structural Chine Ribs (framing the 3 thruster bays!)
    #    C. Knife-Edge Prow Cutwater Trim & Fore/Aft Beveled Keel Spine Chines!
    # -------------------------------------------------------------------------
    p_bow_c, n_bow_pos = arch["planes"]["bow"]

    # 5A) Sculpted Raised Champagne-Gold Beveled Bow Trim Arc (Port & Starboard!)
    #     Sweeps seamlessly from tucked RIGHT INTO the upper brow soffit at prow corner (Y=-0.448, Z=0.178)
    #     gracefully across the flat bow cheek down & tucked cleanly into the bow-front inter-bay rib!
    p_bf_top = arch["flank_top"][1]
    p_bf_bot = arch["flank_bot"][1]
    p_prow_t = arch["flank_top"][0]
    p_prow_c = arch["flank_bot"][0]

    for side in (+1, -1):
        n_b = Vector((n_bow_pos.x * side, n_bow_pos.y, n_bow_pos.z)).normalized()
        n_arc = 15
        arc_pts = []
        for k in range(n_arc):
            t = k / float(n_arc - 1)
            # t=0 tucks cleanly UP into the upper brow soffit (Z=0.177, Y=-0.446);
            # t=1 tucks cleanly INTO the bow-front lower rib corner (Z=p_bf_bot.z+0.001, Y=p_bf_bot.y+0.002)!
            y_k = -0.446 + (p_bf_bot.y + 0.002 - (-0.446)) * t
            z_k = 0.1770 - (0.1770 - (p_bf_bot.z + 0.001)) * (t ** 1.65)
            x_k = max(0.004, plane_x(p_bow_c, n_bow_pos, y_k, z_k)) * side
            arc_pts.append(Vector((x_k, y_k, z_k)))

        secs = []
        for k in range(n_arc):
            p = arc_pts[k]
            if k == 0:
                tang = (arc_pts[1] - arc_pts[0]).normalized()
            elif k == n_arc - 1:
                tang = (arc_pts[-1] - arc_pts[-2]).normalized()
            else:
                tang = (arc_pts[k + 1] - arc_pts[k - 1]).normalized()
            binorm = n_b.cross(tang).normalized()
            if binorm.z < 0:
                binorm = -binorm
            t = k / float(n_arc - 1)
            # Sleek tapered root & tip tucked cleanly into brow & rib, bold proud bevel across bow cheek!
            w_scale = 0.52 + 0.62 * math.sin(math.pi * t)
            hw_base = 0.0080 * w_scale
            hw_top = 0.0046 * w_scale
            h_out = 0.0042 * (0.25 + 0.75 * math.sin(math.pi * t))
            h_in = -0.0060  # embedded deeply inside bow armor plate (zero gap!)

            p0 = p + n_b * h_in + binorm * (+hw_base)
            p1 = p + n_b * (h_out * 0.42) + binorm * (+hw_base)
            p2 = p + n_b * h_out + binorm * (+hw_top)
            p3 = p + n_b * h_out + binorm * (-hw_top)
            p4 = p + n_b * (h_out * 0.42) + binorm * (-hw_base)
            p5 = p + n_b * h_in + binorm * (-hw_base)
            secs.append([(q.x, q.y, q.z) for q in (p0, p1, p2, p3, p4, p5)])

        edge_uvs = [uv_gold_d, uv_gold_hi, uv_gold, uv_gold_hi, uv_gold_d, uv_dark]
        new_faces.extend(add_closed_section_solid(bm, uv_layer, secs, edge_uvs, uv_gold_d, uv_gold_d))

    # 5B) Crisp Beveled Inter-Bay Structural Chine Ribs along the 4 straight bay dividers!
    #     Frames Front, Mid, and Aft thruster armor bays with decisive Silver-Empire warship architecture!
    rib_specs = [
        (arch["flank_top"][1], arch["flank_bot"][1], (arch["planes"]["bow"][1] + arch["planes"]["front"][1]).normalized()),
        (arch["flank_top"][2], arch["flank_bot"][2], (arch["planes"]["front"][1] + arch["planes"]["mid"][1]).normalized()),
        (arch["flank_top"][3], arch["flank_bot"][3], (arch["planes"]["mid"][1] + arch["planes"]["aft"][1]).normalized()),
        (arch["flank_top"][4], arch["flank_bot"][4], (arch["planes"]["aft"][1] + arch["planes"]["stern"][1]).normalized()),
    ]
    for p_top_r, p_bot_r, n_avg_pos in rib_specs:
        for side in (+1, -1):
            pa = Vector((p_top_r.x * side, p_top_r.y, p_top_r.z))
            pb = Vector((p_bot_r.x * side, p_bot_r.y, p_bot_r.z))
            n_r = Vector((n_avg_pos.x * side, n_avg_pos.y, n_avg_pos.z)).normalized()
            tang = (pb - pa).normalized()
            binorm = n_r.cross(tang).normalized()
            secs = []
            for t, h_out, hw_b, hw_c in (
                (0.00, 0.0005, 0.0040, 0.0014),
                (0.10, 0.0034, 0.0052, 0.0022),
                (0.90, 0.0034, 0.0052, 0.0022),
                (1.00, 0.0005, 0.0038, 0.0012),
            ):
                p = pa.lerp(pb, t)
                h_in = -0.0045
                q0 = p + n_r * h_in + binorm * (+hw_b)
                q1 = p + n_r * (h_out * 0.40) + binorm * (+hw_b)
                q2 = p + n_r * h_out + binorm * (+hw_c)
                q3 = p + n_r * h_out + binorm * (-hw_c)
                q4 = p + n_r * (h_out * 0.40) + binorm * (-hw_b)
                q5 = p + n_r * h_in + binorm * (-hw_b)
                secs.append([(q.x, q.y, q.z) for q in (q0, q1, q2, q3, q4, q5)])
            edge_uvs = [uv_slate_d, uv_pewter, uv_silver, uv_pewter, uv_slate_d, uv_dark]
            new_faces.extend(add_closed_section_solid(bm, uv_layer, secs, edge_uvs, uv_pewter, uv_pewter))

    # 5C) Crisp Knife-Edge Prow Cutwater Trim Spine (along X=0 from Prow Beak down to Bow Chin)
    #     + Fore & Aft Beveled Structural Keel Spine Chines tapering cleanly into hull armor!
    def add_centerline_spine_bar(pts_yz: list[tuple[float, float, float, float, float]], uv_crest, uv_side):
        secs = []
        for y, zo, zi, hwb, hwc in pts_yz:
            zm = 0.65 * zo + 0.35 * zi
            secs.append([
                (+hwb * 0.85, y, zi),
                (+hwb,        y, zm),
                (+hwc,        y, zo),
                (-hwc,        y, zo),
                (-hwb,        y, zm),
                (-hwb * 0.85, y, zi),
            ])
        edge_uvs = [uv_side, uv_pewter, uv_crest, uv_pewter, uv_side, uv_dark]
        return add_closed_section_solid(bm, uv_layer, secs, edge_uvs, uv_pewter, uv_pewter)

    # Prow cutwater stem bar (flush right under golden prow tip down to bow chin and into nozzle collar!)
    p_pt = arch["flank_top"][0]
    p_pc = arch["flank_bot"][0]
    prow_stem_pts = [
        (-0.480, 0.200, 0.207, 0.0040, 0.0012),
        (p_pt.y - 0.001, p_pt.z - 0.002, p_pt.z + 0.008, 0.0064, 0.0020),
        (0.5 * (p_pt.y + p_pc.y) - 0.002, 0.5 * (p_pt.z + p_pc.z) - 0.0025, 0.5 * (p_pt.z + p_pc.z) + 0.008, 0.0074, 0.0025),
        (p_pc.y - 0.002, p_pc.z - 0.0035, p_pc.z + 0.008, 0.0080, 0.0028),
        (p_pc.y + 0.025, eval_p7_belly_z(0.0, p_pc.y + 0.025) - 0.0038, eval_p7_belly_z(0.0, p_pc.y + 0.025) + 0.008, 0.0088, 0.0032),
        (-0.210, eval_p7_belly_z(0.0, -0.210) - 0.0042, eval_p7_belly_z(0.0, -0.210) + 0.008, 0.0102, 0.0038),
        (-0.118, eval_p7_belly_z(0.0, -0.118) - 0.0042, eval_p7_belly_z(0.0, -0.118) + 0.008, 0.0118, 0.0044),
    ]
    new_faces.extend(add_centerline_spine_bar(prow_stem_pts, uv_silver, uv_slate_d))

    # Aft keel spine bar (tapers cleanly flush into stern chin!)
    aft_spine_pts = [
        (+0.102, eval_p7_belly_z(0.0, +0.102) - 0.0042, eval_p7_belly_z(0.0, +0.102) + 0.008, 0.0118, 0.0044),
        (+0.220, eval_p7_belly_z(0.0, +0.220) - 0.0040, eval_p7_belly_z(0.0, +0.220) + 0.008, 0.0102, 0.0038),
        (+0.340, eval_p7_belly_z(0.0, +0.340) - 0.0035, eval_p7_belly_z(0.0, +0.340) + 0.008, 0.0086, 0.0030),
        (+0.414, 0.111, 0.120, 0.0056, 0.0018),
    ]
    new_faces.extend(add_centerline_spine_bar(aft_spine_pts, uv_silver, uv_slate_d))

    # 5D) Port & Starboard Tapered Structural Keel Belly Transverse Chine Braces
    #     Tapers cleanly flush into the lower midship chine bevel (ZERO abrupt box ends!)
    for side in (+1, -1):
        secs = []
        for ax, drop_o, hw_b, hw_c in (
            (0.072, 0.0040, 0.0106, 0.0040),
            (0.098, 0.0036, 0.0094, 0.0034),
            (0.116, 0.0020, 0.0074, 0.0024),
            (0.125, -0.0015, 0.0048, 0.0014),  # tucks cleanly flush into lower chine armor!
        ):
            x = ax * side
            zb = eval_p7_belly_z(ax, KEEL_YC)
            zo = zb - drop_o
            zi = zb + 0.0080
            zm = 0.65 * zo + 0.35 * zi
            secs.append([
                (x, KEEL_YC + hw_b * 0.85, zi),
                (x, KEEL_YC + hw_b,        zm),
                (x, KEEL_YC + hw_c,        zo),
                (x, KEEL_YC - hw_c,        zo),
                (x, KEEL_YC - hw_b,        zm),
                (x, KEEL_YC - hw_b * 0.85, zi),
            ])
        if side < 0:
            secs = list(reversed(secs))
        edge_uvs = [uv_slate_d, uv_pewter, uv_silver, uv_pewter, uv_slate_d, uv_dark]
        new_faces.extend(add_closed_section_solid(bm, uv_layer, secs, edge_uvs, uv_pewter, uv_pewter))

    # STRICT WATERTIGHT AUDIT ON THE ENTIRE BRAND-NEW CAD LOWER HULL SUB-MESH!
    cad_face_set = {f for f in new_faces if f.is_valid}
    cad_verts = {v for f in cad_face_set for v in f.verts}
    cad_edges = {e for f in cad_face_set for e in f.edges}
    cad_bound = sum(1 for e in cad_edges if e.is_boundary)
    cad_nonman = sum(1 for e in cad_edges if len(e.link_faces) != 2)
    assert cad_bound == 0, f"Brand-new CAD lower hull has boundary edges: {cad_bound}"
    assert cad_nonman == 0, f"Brand-new CAD lower hull has non-manifold edges: {cad_nonman}"

    bm.normal_update()
    bm.to_mesh(hull_obj.data)
    bm.free()
    hull_obj.data.update()

    stats = {
        "cad_hull_tris": len(cad_face_set),
        "cad_hull_verts": len(cad_verts),
        "cad_hull_boundary_edges": cad_bound,
        "cad_hull_non_manifold_edges": cad_nonman,
        "cad_hull_vert_start": old_vert_count,
    }
    print("  Step 3B (Watertight CAD linear lower hull) stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 3C: BUILD 6 PRECISION CONCENTRIC SIDE THRUSTER PODS + HARMONIZED 8-PETAL NOZZLE
# =============================================================================
def build_unified_propulsion_engine(engine_obj, arch: dict, swatch_uvs: dict) -> dict:
    """Completely rebuild GEO-engine (`0` boundary edges, `0` non-manifold edges, `Z_min = 0.0000`)
    as ONE unified Silver Empire propulsion suite:
      1) 6 Precision Flush-Mounted Concentric Circular Side Thruster Pods (3 Port + 3 Starboard),
         each seated seamlessly inside its coplanar recessed hull socket with:
         - Machined beveled titanium/pewter outer bezel ring + dark gunmetal cooling shroud,
         - 4 crisp radial clamp vanes (echoing the bottom nozzle's clamp language!),
         - Luminous sapphire-ice cyan concentric gravitic emitter ring,
         - Stepped dark-gunmetal & pewter central gravitic turbine hub (ZERO see-through holes!).
      2) Style-Harmonized 8-Petal Vectored-Nozzle Keel (`Z = 0.0000 .. 0.088`),
         matching the exact bevel boldness, material palette, and sapphire-ice cyan gravitic core
         of the new linear lower hull & 6 side thruster pods!"""
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    uv_slate = swatch_uvs["HULL_SLATE"]
    uv_slate_d = swatch_uvs["HULL_SLATE_DARK"]
    uv_pewter = swatch_uvs["HULL_PEWTER"]
    uv_silver = swatch_uvs["HULL_SILVER"]
    uv_dark = swatch_uvs["HULL_DARK"]
    uv_cyan = swatch_uvs["CYAN_CORE"]
    uv_cyan_s = swatch_uvs["CYAN_SOFT"]

    new_faces = []

    # -------------------------------------------------------------------------
    # PART 1: 6 PRECISION FLUSH-MOUNTED CONCENTRIC SIDE THRUSTER PODS
    # -------------------------------------------------------------------------
    for thr in arch["thrusters_pos_x"]:
        c_base = thr["center"]
        n_base = thr["normal"]
        r_p = thr["r_pocket"]

        for side in (+1, -1):
            c_pt = Vector((c_base.x * side, c_base.y, c_base.z))
            n_out = Vector((n_base.x * side, n_base.y, n_base.z)).normalized()
            # Deterministic orthogonal frame (u_vec, v_vec, n_out)
            ref = Vector((0.0, 1.0, 0.0))
            u_vec = (ref - n_out * ref.dot(n_out)).normalized()
            v_vec = n_out.cross(u_vec).normalized()

            # 1A) Outer Beveled Armored Thruster Bezel & Recessed Dark Cooling Shroud (`24-seg`)
            #     Sits flush on the flat armor plate (`s = 0.000`) with a crisp +4mm beveled titanium bezel lip
            #     and slopes cleanly into the recessed hull socket (`s = -0.014`)!
            bezel_profile = [
                (r_p * 1.13, -0.0025),  # 0: buried outer collar seat inside flat armor plate
                (r_p * 1.12, +0.0018),  # 1: crisp outer skirt edge proud of armor plate
                (r_p * 1.03, +0.0046),  # 2: main beveled titanium bezel crest outer
                (r_p * 0.91, +0.0046),  # 3: main beveled titanium bezel crest inner
                (r_p * 0.85, +0.0012),  # 4: inner silver-pewter chamfer rim
                (r_p * 0.82, -0.0068),  # 5: recessed dark-gunmetal shroud wall
                (r_p * 0.72, -0.0095),  # 6: inner louver step right above cyan emitter ring
                (r_p * 0.72, -0.0155),  # 7: buried inner backwall inside socket
                (r_p * 0.96, -0.0155),  # 8: buried bottom seat
            ]
            bezel_uvs = [
                uv_slate,   # 0->1 outer skirt
                uv_pewter,  # 1->2 outer bevel slope
                uv_silver,  # 2->3 crisp bezel catch-light crest
                uv_pewter,  # 3->4 inner bezel chamfer
                uv_dark,    # 4->5 recessed shroud wall
                uv_dark,    # 5->6 shroud step
                uv_dark,    # 6->7 inner wall
                uv_dark,    # 7->8 backseat
                uv_slate_d, # 8->0 buried seat
            ]
            new_faces.extend(
                add_closed_revolved_profile_frame(
                    bm, uv_layer, n_seg=24,
                    profile_rs=bezel_profile, profile_uvs=bezel_uvs,
                    center=c_pt, u_vec=u_vec, v_vec=v_vec, n_vec=n_out,
                    phase_rad=math.pi / 24.0,
                )
            )

            # 1B) Luminous Sapphire-Ice Cyan Concentric Gravitic Emitter Ring (`24-seg`)
            #     Cleanly recessed inside the dark shroud (`s = -0.0045 .. -0.015`), matching concept art!
            cyan_profile = [
                (r_p * 0.74, -0.0150),  # 0: buried back outer
                (r_p * 0.74, -0.0068),  # 1: outer wall
                (r_p * 0.68, -0.0042),  # 2: glowing beveled outer crest
                (r_p * 0.50, -0.0042),  # 3: glowing beveled inner crest
                (r_p * 0.45, -0.0068),  # 4: inner wall
                (r_p * 0.45, -0.0150),  # 5: buried back inner
            ]
            cyan_uvs = [uv_cyan_s, uv_cyan, uv_cyan, uv_cyan, uv_cyan_s, uv_dark]
            new_faces.extend(
                add_closed_revolved_profile_frame(
                    bm, uv_layer, n_seg=24,
                    profile_rs=cyan_profile, profile_uvs=cyan_uvs,
                    center=c_pt, u_vec=u_vec, v_vec=v_vec, n_vec=n_out,
                    phase_rad=math.pi / 24.0,
                )
            )

            # 1C) Central Stepped Dark-Gunmetal & Pewter Gravitic Hub (`16-seg`, solid closed!)
            #     Echoes the bottom 8-petal nozzle's central emitter hub with a crisp dark turbine cone!
            hub_rings = [
                (r_p * 0.48, -0.0155),  # 0: buried backplate
                (r_p * 0.46, -0.0040),  # 1: outer dark shroud ring around hub
                (r_p * 0.40, -0.0012),  # 2: crisp machined pewter hub rim
                (r_p * 0.31, -0.0012),  # 3: hub rim inner bevel
                (r_p * 0.25, -0.0065),  # 4: recessed dark gravitic exhaust bore
                (r_p * 0.14, -0.0105),  # 5: deep central emitter recess
            ]
            new_faces.extend(
                add_closed_loft_solid_frame(
                    bm, uv_layer, n_seg=16,
                    rings_rs=hub_rings,
                    strip_uvs=[uv_dark, uv_pewter, uv_silver, uv_dark, uv_dark],
                    top_uv=uv_dark,
                    bot_uv=uv_cyan_s,  # subtle recessed sapphire-cyan core glint deep in the center!
                    top_s=-0.0160,
                    bot_s=-0.0112,
                    center=c_pt, u_vec=u_vec, v_vec=v_vec, n_vec=n_out,
                    phase_rad=math.pi / 16.0,
                )
            )

            # 1D) 4 Sleek Precision Beveled Radial Clamp Lugs (at 45°, 135°, 225°, 315°!)
            #     Tucked ultra-cleanly into the outer bezel & cyan emitter ring — unmistakable visual
            #     kinship with the 8 radial clamp vanes & buttress ribs on the bottom vectored nozzle!
            for k in range(4):
                th = math.radians(45.0 + 90.0 * k)
                r_dir = u_vec * math.cos(th) + v_vec * math.sin(th)
                t_dir = -u_vec * math.sin(th) + v_vec * math.cos(th)
                lug_secs = []
                for r_pos, s_out, s_in, hw_b, hw_c in (
                    (r_p * 1.14, +0.0004, -0.0035, 0.0038, 0.0016),
                    (r_p * 0.98, +0.0052, -0.0040, 0.0042, 0.0018),
                    (r_p * 0.78, +0.0008, -0.0085, 0.0034, 0.0014),
                    (r_p * 0.45, -0.0024, -0.0100, 0.0026, 0.0012),
                ):
                    p = c_pt + r_dir * r_pos
                    sm = 0.65 * s_out + 0.35 * s_in
                    q0 = p + n_out * s_in + t_dir * (+hw_b * 0.85)
                    q1 = p + n_out * sm + t_dir * (+hw_b)
                    q2 = p + n_out * s_out + t_dir * (+hw_c)
                    q3 = p + n_out * s_out + t_dir * (-hw_c)
                    q4 = p + n_out * sm + t_dir * (-hw_b)
                    q5 = p + n_out * s_in + t_dir * (-hw_b * 0.85)
                    lug_secs.append([(q.x, q.y, q.z) for q in (q0, q1, q2, q3, q4, q5)])
                new_faces.extend(
                    add_closed_section_solid(
                        bm, uv_layer, lug_secs,
                        [uv_slate_d, uv_pewter, uv_pewter, uv_pewter, uv_slate_d, uv_dark],
                        uv_pewter, uv_dark,
                    )
                )

    # -------------------------------------------------------------------------
    # PART 2: STYLE-HARMONIZED 8-PETAL VECTORED-NOZZLE KEEL (`Z = 0.0000 .. 0.090`)
    #         Bolder, cleaner Civ VI architectural proportions & unified material values
    #         matching the new linear lower hull & 6 concentric side thruster pods!
    # -------------------------------------------------------------------------
    yc = KEEL_YC

    def oct_chamfer_scale(th: float) -> float:
        a = abs(((th + math.pi / 8.0) % (math.pi / 4.0)) - math.pi / 8.0)
        return 0.968 + 0.032 / max(math.cos(a), 0.90)

    # 2A) Swept Faceted Octagonal Keel Cowl Collar (molded directly to eval_p7_belly_z!)
    n_cowl = 16
    cowl_stations = [
        (0.0520, 1.12, "abs",      0.0920),  # 0: buried inner seat inside keel belly
        (0.1020, 1.34, "hull_off", +0.0110), # 1: buried mounting flange inside belly
        (0.0980, 1.32, "hull_off", -0.0020), # 2: swept flush outer keel cowl armor shoulder
        (0.0825, 1.22, "abs",      0.0620),  # 3: main bold beveled slate armor cowl plate
        (0.0750, 1.15, "abs",      0.0555),  # 4: upper louver lip chamfer
        (0.0695, 1.12, "abs",      0.0538),  # 5: clean dark-gunmetal perimeter recess top
        (0.0695, 1.12, "abs",      0.0485),  # 6: clean dark-gunmetal perimeter recess bottom
        (0.0742, 1.13, "abs",      0.0470),  # 7: bold lower armored collar crest
        (0.0715, 1.11, "abs",      0.0422),  # 8: lower armored collar outer bevel
        (0.0635, 1.08, "abs",      0.0405),  # 9: overhang soffit right above petal hinges
        (0.0520, 1.06, "abs",      0.0405),  # 10: inner throat soffit
    ]
    cowl_uvs = [
        uv_slate_d, # 0->1 buried top
        uv_slate,   # 1->2 flush mounting bevel
        uv_slate,   # 2->3 main swept armor cowl plate (exact hull slate match!)
        uv_pewter,  # 3->4 stepped collar chamfer
        uv_dark,    # 4->5 recess groove top
        uv_dark,    # 5->6 recess groove wall
        uv_dark,    # 6->7 recess groove bottom
        uv_silver,  # 7->8 crisp machined collar rim catch-light
        uv_pewter,  # 8->9 lower collar bevel
        uv_dark,    # 9->10 soffit
        uv_dark,    # 10->0 inner wall
    ]
    cowl_grid = []
    for k in range(n_cowl):
        th = math.pi / n_cowl + (2.0 * math.pi * k) / n_cowl
        ct, st = math.cos(th), math.sin(th)
        rm = oct_chamfer_scale(th)
        ring = []
        for r_b, sy_b, z_mode, z_arg in cowl_stations:
            x = r_b * rm * ct
            y = yc + r_b * rm * sy_b * st
            if z_mode == "hull_off":
                z = eval_p7_belly_z(x, y) + z_arg
            else:
                z = z_arg
            ring.append(bm.verts.new(Vector((x, y, z))))
        cowl_grid.append(ring)

    m_cowl = len(cowl_stations)
    cowl_faces = []
    for k in range(n_cowl):
        kn = (k + 1) % n_cowl
        rk, rkn = cowl_grid[k], cowl_grid[kn]
        for j in range(m_cowl):
            jn = (j + 1) % m_cowl
            uc, vc = uv_center(cowl_uvs[j])
            mid_x = 0.25 * (rk[j].co.x + rkn[j].co.x + rkn[jn].co.x + rk[jn].co.x)
            if mid_x >= 0.0:
                f1 = bm.faces.new((rk[j], rkn[j], rkn[jn]))
                f2 = bm.faces.new((rk[j], rkn[jn], rk[jn]))
            else:
                f1 = bm.faces.new((rk[j], rkn[j], rk[jn]))
                f2 = bm.faces.new((rkn[j], rkn[jn], rk[jn]))
            for f in (f1, f2):
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                cowl_faces.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=cowl_faces)
    new_faces.extend(cowl_faces)

    # 2B) 8 Bold Harmonized Armored Buttress Clamp Ribs (seamless visual match to hull spine chines!)
    for k in range(8):
        th = math.radians(k * 45.0)
        ct, st = math.cos(th), math.sin(th)
        rm = oct_chamfer_scale(th)
        origin = Vector((0.0, yc, 0.0))

        def cowl_r_at(r_b: float, sy_b: float) -> float:
            return math.hypot(r_b * rm * ct, r_b * rm * sy_b * st)

        r_outer = cowl_r_at(0.0980, 1.32)
        r_mid = cowl_r_at(0.0825, 1.22)
        r_louver = cowl_r_at(0.0750, 1.15)
        r_collar = cowl_r_at(0.0742, 1.13)
        r_lip = cowl_r_at(0.0680, 1.10)

        u_rad = Vector((ct, st, 0.0)).normalized()
        u_tan = Vector((-u_rad.y, u_rad.x, 0.0))
        p_outer = origin + u_rad * r_outer
        zh_outer = eval_p7_belly_z(p_outer.x, p_outer.y)

        is_fore_aft = k in (2, 6)
        is_lat = k in (0, 4)
        w_scale = 1.16 if is_fore_aft else (1.08 if is_lat else 0.94)

        stations = [
            (r_outer - 0.003, zh_outer + 0.005, r_outer - 0.017, zh_outer + 0.012, 0.0080 * w_scale, 0.0028 * w_scale),
            (r_outer - 0.005, zh_outer - 0.004, r_outer - 0.019, zh_outer + 0.009, 0.0118 * w_scale, 0.0044 * w_scale),
            (r_mid + 0.004,   0.0585,           r_mid - 0.015,   0.0710,           0.0132 * w_scale, 0.0052 * w_scale),
            (r_louver + 0.004, 0.0518,          r_louver - 0.014, 0.0630,          0.0126 * w_scale, 0.0050 * w_scale),
            (r_collar + 0.003, 0.0435,          r_collar - 0.014, 0.0555,          0.0118 * w_scale, 0.0046 * w_scale),
            (r_lip,            0.0398,          r_lip - 0.012,    0.0490,          0.0098 * w_scale, 0.0036 * w_scale),
        ]
        secs = []
        for ro, zo, ri, zi, hwb, hwr in stations:
            rm_s = 0.72 * ro + 0.28 * ri
            zm_s = 0.72 * zo + 0.28 * zi
            p_in_r = origin + u_rad * ri + u_tan * (+hwb * 0.85) + Vector((0, 0, zi))
            p_mid_r = origin + u_rad * rm_s + u_tan * (+hwb) + Vector((0, 0, zm_s))
            p_out_r = origin + u_rad * ro + u_tan * (+hwr) + Vector((0, 0, zo))
            p_out_l = origin + u_rad * ro + u_tan * (-hwr) + Vector((0, 0, zo))
            p_mid_l = origin + u_rad * rm_s + u_tan * (-hwb) + Vector((0, 0, zm_s))
            p_in_l = origin + u_rad * ri + u_tan * (-hwb * 0.85) + Vector((0, 0, zi))
            secs.append([(q.x, q.y, q.z) for q in (p_in_r, p_mid_r, p_out_r, p_out_l, p_mid_l, p_in_l)])

        edge_uvs = [uv_slate, uv_pewter, uv_pewter, uv_pewter, uv_slate, uv_dark]
        strip_overrides = {(2, 2): uv_silver, (3, 2): uv_silver, (4, 2): uv_silver}
        new_faces.extend(
            add_closed_section_solid(bm, uv_layer, secs, edge_uvs, uv_slate, uv_dark, strip_overrides)
        )

    # 2C) Harmonized Recessed Dark-Gunmetal Nozzle Drum (cleaner, bolder Civ VI step frequency!)
    drum_profile = [
        (0.0550, 0.0560),  # 0: buried upper drum inside collar
        (0.0550, 0.0410),  # 1: upper drum step
        (0.0485, 0.0385),  # 2: clean bold recess groove top
        (0.0485, 0.0315),  # 3: clean bold recess groove bottom
        (0.0505, 0.0300),  # 4: single bold mid cooling rib crest
        (0.0380, 0.0175),  # 5: clean tapered lower wall
        (0.0275, 0.0085),  # 6: lower exhaust baffle bevel
        (0.0225, 0.0080),  # 7: sharp machined exhaust aperture rim
        (0.0195, 0.0115),  # 8: inner chamfer lip
        (0.0185, 0.0185),  # 9: inner chamber wall
        (0.0155, 0.0225),  # 10: inner step above cyan core
        (0.0155, 0.0295),  # 11: upper chamber backwall
        (0.0380, 0.0560),  # 12: buried upper backing
    ]
    drum_uvs = [
        uv_dark, uv_dark, uv_dark, uv_pewter, uv_dark, uv_dark,
        uv_pewter, uv_silver, uv_pewter, uv_dark, uv_dark, uv_dark, uv_dark,
    ]
    # Revolve drum around Z axis (u=(1,0,0), v=(0,1,0), n=(0,0,1)) with subtle sy=1.05
    n_drum = 24
    drum_grid = []
    for k in range(n_drum):
        th = math.pi / n_drum + (2.0 * math.pi * k) / n_drum
        ct, st = math.cos(th), math.sin(th)
        ring = [bm.verts.new(Vector((r * ct, yc + r * 1.05 * st, z))) for r, z in drum_profile]
        drum_grid.append(ring)
    m_d = len(drum_profile)
    drum_faces = []
    for k in range(n_drum):
        kn = (k + 1) % n_drum
        rk, rkn = drum_grid[k], drum_grid[kn]
        for j in range(m_d):
            jn = (j + 1) % m_d
            uc, vc = uv_center(drum_uvs[j])
            mid_x = 0.25 * (rk[j].co.x + rkn[j].co.x + rkn[jn].co.x + rk[jn].co.x)
            if mid_x >= 0.0:
                f1 = bm.faces.new((rk[j], rkn[j], rkn[jn]))
                f2 = bm.faces.new((rk[j], rkn[jn], rk[jn]))
            else:
                f1 = bm.faces.new((rk[j], rkn[j], rk[jn]))
                f2 = bm.faces.new((rkn[j], rkn[jn], rk[jn]))
            for f in (f1, f2):
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                drum_faces.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=drum_faces)
    new_faces.extend(drum_faces)

    # 2D) 8 Bold Harmonized Beveled Vectored-Nozzle Petals (`Z_min = 0.0000` EXACT!)
    #     Slightly wider, cleaner 3-facet beveled armor blades matching our lower hull's architectural weight!
    for k in range(8):
        th = math.radians(k * 45.0)
        sy_petal = 1.08
        dir_r = Vector((math.cos(th), sy_petal * math.sin(th), 0.0)).normalized()
        dir_t = Vector((-dir_r.y, dir_r.x, 0.0))
        origin = Vector((0.0, yc, 0.0))
        r_ell_boost = math.hypot(math.cos(th), sy_petal * math.sin(th))

        stations = [
            (0.0490, 0.0615, 0.0495, 16.0, 12.2),  # 0: buried upper hinge root inside collar
            (0.0422, 0.0665, 0.0490, 17.2, 13.0),  # 1: bold armored hinge shoulder right under collar
            (0.0290, 0.0535, 0.0405, 16.2, 12.0),  # 2: broad clean swept dark-slate armor blade
            (0.0125, 0.0378, 0.0290, 15.0, 11.0),  # 3: lower bevel break
            (0.0035, 0.0296, 0.0230, 14.0, 10.0),  # 4: bold chamfered nozzle lip
            (0.0000, 0.0272, 0.0220, 13.2,  9.2),  # 5: EXACT Z_min = 0.0000 grounded tip!
        ]
        secs = []
        for z, r_out, r_in, ha_tot_deg, ha_crest_deg in stations:
            ro = r_out * r_ell_boost
            ri = r_in * r_ell_boost
            rm = 0.76 * ro + 0.24 * ri
            wt_tot = ro * math.tan(math.radians(ha_tot_deg))
            wt_crest = ro * math.tan(math.radians(ha_crest_deg))
            wt_in = ri * math.tan(math.radians(ha_tot_deg * 0.92))

            p0 = origin + dir_r * ri + dir_t * (+wt_in) + Vector((0, 0, z))
            p1 = origin + dir_r * rm + dir_t * (+wt_tot) + Vector((0, 0, z))
            p2 = origin + dir_r * ro + dir_t * (+wt_crest) + Vector((0, 0, z))
            p3 = origin + dir_r * ro + dir_t * (-wt_crest) + Vector((0, 0, z))
            p4 = origin + dir_r * rm + dir_t * (-wt_tot) + Vector((0, 0, z))
            p5 = origin + dir_r * ri + dir_t * (-wt_in) + Vector((0, 0, z))
            secs.append([(q.x, q.y, q.z) for q in (p0, p1, p2, p3, p4, p5)])

        edge_uvs = [uv_dark, uv_pewter, uv_slate, uv_pewter, uv_dark, uv_dark]
        strip_overrides = {(0, 2): uv_pewter, (3, 2): uv_pewter, (4, 2): uv_silver}
        new_faces.extend(
            add_closed_section_solid(bm, uv_layer, secs, edge_uvs, uv_dark, uv_pewter, strip_overrides)
        )

    # 2E) 8 Clean Recessed Inter-Petal Actuator Spine Fins (bolder, cleaner, less fussy!)
    for k in range(8):
        th = math.radians((k + 0.5) * 45.0)
        sy_fin = 1.07
        dir_r = Vector((math.cos(th), sy_fin * math.sin(th), 0.0)).normalized()
        dir_t = Vector((-dir_r.y, dir_r.x, 0.0))
        origin = Vector((0.0, yc, 0.0))
        r_boost = math.hypot(math.cos(th), sy_fin * math.sin(th))
        fin_stations = [
            (0.0455, 0.0565, 0.0470, 0.0024, 0.0042),
            (0.0280, 0.0445, 0.0360, 0.0021, 0.0036),
            (0.0110, 0.0298, 0.0235, 0.0017, 0.0028),
        ]
        secs = []
        for z, ro, ri, hwo, hwi in fin_stations:
            ro_b, ri_b = ro * r_boost, ri * r_boost
            p0 = origin + dir_r * ri_b + dir_t * (+hwi) + Vector((0, 0, z))
            p1 = origin + dir_r * ro_b + dir_t * (+hwo) + Vector((0, 0, z))
            p2 = origin + dir_r * ro_b + dir_t * (-hwo) + Vector((0, 0, z))
            p3 = origin + dir_r * ri_b + dir_t * (-hwi) + Vector((0, 0, z))
            secs.append([(q.x, q.y, q.z) for q in (p0, p1, p2, p3)])
        new_faces.extend(add_closed_section_solid(bm, uv_layer, secs, [uv_dark, uv_pewter, uv_dark, uv_dark], uv_dark, uv_dark))

    # 2F) Unified Sapphire-Ice Cyan Gravitic Core Ring + Stepped Central Hub + 8 Radial Clamp Vanes!
    cyan_ring_profile = [
        (0.0190, 0.0225),
        (0.0190, 0.0145),
        (0.0174, 0.0132),
        (0.0124, 0.0132),
        (0.0114, 0.0148),
        (0.0114, 0.0225),
    ]
    new_faces.extend(
        add_closed_revolved_profile_frame(
            bm, uv_layer, n_seg=24,
            profile_rs=cyan_ring_profile, profile_uvs=[uv_cyan] * 6,
            center=Vector((0.0, yc, 0.0)),
            u_vec=Vector((1.0, 0.0, 0.0)),
            v_vec=Vector((0.0, 1.02, 0.0)),
            n_vec=Vector((0.0, 0.0, 1.0)),
        )
    )

    hub_rings_keel = [
        (0.0135, 0.0245),
        (0.0124, 0.0138),
        (0.0108, 0.0108),
        (0.0080, 0.0108),
        (0.0068, 0.0140),
    ]
    new_faces.extend(
        add_closed_loft_solid_frame(
            bm, uv_layer, n_seg=16,
            rings_rs=hub_rings_keel,
            strip_uvs=[uv_dark, uv_silver, uv_pewter, uv_dark],
            top_uv=uv_dark,
            bot_uv=uv_cyan,
            top_s=0.0250,
            bot_s=0.0144,
            center=Vector((0.0, yc, 0.0)),
            u_vec=Vector((1.0, 0.0, 0.0)),
            v_vec=Vector((0.0, 1.02, 0.0)),
            n_vec=Vector((0.0, 0.0, 1.0)),
            phase_rad=math.pi / 16.0,
        )
    )

    for k in range(8):
        th = math.radians(k * 45.0)
        dir_r = Vector((math.cos(th), 1.02 * math.sin(th), 0.0)).normalized()
        dir_t = Vector((-dir_r.y, dir_r.x, 0.0))
        origin = Vector((0.0, yc, 0.0))
        vane_secs = []
        for r_pos, z_bot, z_top, hw in (
            (0.0210, 0.0110, 0.0195, 0.0016),
            (0.0152, 0.0114, 0.0190, 0.0014),
            (0.0102, 0.0106, 0.0185, 0.0013),
        ):
            p0 = origin + dir_r * r_pos + dir_t * (+hw) + Vector((0, 0, z_top))
            p1 = origin + dir_r * r_pos + dir_t * (+hw * 0.72) + Vector((0, 0, z_bot))
            p2 = origin + dir_r * r_pos + dir_t * (-hw * 0.72) + Vector((0, 0, z_bot))
            p3 = origin + dir_r * r_pos + dir_t * (-hw) + Vector((0, 0, z_top))
            vane_secs.append([(q.x, q.y, q.z) for q in (p0, p1, p2, p3)])
        new_faces.extend(add_closed_section_solid(bm, uv_layer, vane_secs, [uv_dark, uv_pewter, uv_dark, uv_dark], uv_dark, uv_dark))

    # Strict watertight audit on the ENTIRE rebuilt GEO-engine!
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    b_edges = sum(1 for e in bm.edges if e.is_boundary)
    nm_edges = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    assert b_edges == 0, f"GEO-engine has boundary edges: {b_edges}"
    assert nm_edges == 0, f"GEO-engine has non-manifold edges: {nm_edges}"

    z_min_eng = min(v.co.z for v in bm.verts)
    assert abs(z_min_eng - 0.0) < 1e-6, f"GEO-engine Z_min != 0.0000: {z_min_eng}"

    bm.normal_update()
    bm.to_mesh(engine_obj.data)
    bm.free()
    engine_obj.data.update()

    stats = {
        "engine_tris": sum(len(p.vertices) - 2 for p in engine_obj.data.polygons),
        "engine_verts": len(engine_obj.data.vertices),
        "engine_boundary_edges": b_edges,
        "engine_non_manifold_edges": nm_edges,
        "engine_z_min": round(z_min_eng, 5),
    }
    print("  Step 3C (Unified 6 thruster pods + harmonized 8-petal nozzle) stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 4: CRISP HARD-FACETED MARK_SHARP + WEIGHTED NORMALS (keep_sharp=True)
# =============================================================================
def apply_weighted_normals_p7(
    obj,
    angle_deg: float,
    bc_arr: np.ndarray,
    mode: str,
    cad_vert_start: int = 10**9,
) -> dict:
    green_verts = get_green_verts(obj, bc_arr) if mode in ("hull", "garden") else set()

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()

    thresh_rad = math.radians(angle_deg)
    sharp_marked = 0
    cad_sharps = 0

    for f in bm.faces:
        f.smooth = True

    for e in bm.edges:
        if len(e.link_faces) != 2:
            continue
        v0, v1 = e.verts[0], e.verts[1]

        if mode in ("hull", "garden") and v0.index < cad_vert_start and v1.index < cad_vert_start:
            if v0.index in green_verts or v1.index in green_verts:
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

        # Brand-new CAD lower hull & unified engine: razor-sharp architectural chines & bevels (>= 18 deg),
        # while coplanar plate triangles (< 18 deg) & revolved 24-seg circular cylinder edges (15 deg) stay silky smooth!
        if mode == "engine" or (mode == "hull" and v0.index >= cad_vert_start and v1.index >= cad_vert_start):
            if ang >= math.radians(17.5):
                e.smooth = False
                sharp_marked += 1
                cad_sharps += 1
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
    if mode in ("hull", "engine"):
        res["cad_sharp_edges"] = cad_sharps
    return res


# =============================================================================
# STEP 5: REBIND & PACK UNIFIED PASS 7 2K PBR TEXTURES
# =============================================================================
def rebind_p7_textures(objs_by_name: dict):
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
        img.name = f"{im_name}_CleanP7"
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
# STEP 6: RENDER MATCHED-CAMERA & DIAGNOSTIC PASS 7 VERIFICATION VIEWS
# =============================================================================
def render_p7_views(blend_path: Path):
    # Copy read-only P6 clay underside baseline render for Panel 1!
    p6_clay_src = P6_RENDER_DIR / "p6_clay_underside_lit.png"
    if p6_clay_src.exists():
        shutil.copy2(p6_clay_src, OUT_RENDER_DIR / "p6_clay_underside_lit.png")

    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("AuditSkyP7")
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
            from mathutils import Quaternion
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

    # 1) TEXTURED PBR VIEWS (EXACT MATCHED P3/P6 CAMERAS + BOTTOM-UP FULL SHIP VIEW!)
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("KeySun", 3.6, (1.00, 0.95, 0.86), (46, 10, -40), angle_deg=2.5)
    add_sun("FillSun", 1.15, (0.76, 0.87, 1.00), (62, 0, 142), angle_deg=8.0)
    add_sun("RimSun", 0.90, (1.00, 0.92, 0.78), (36, 0, 215), angle_deg=5.0)
    add_sun("UnderBounce", 1.25, (0.70, 0.90, 1.00), (-128, 0, 25), angle_deg=10.0)

    # Panel 6: Hero 3/4 Top View
    aim_and_render("p7_tex_hero34.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)

    # Panel 3: Underside 3/4 Textured
    add_sun("UnderKey", 2.2, (0.94, 0.96, 1.00), (-132, 18, -32), angle_deg=4.0)
    aim_and_render("p7_tex_underside.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # Diagnostic Close-Up: Wing Strut / Diamond Crest / Rune Seam + Bow Prow Seam!
    aim_and_render("p7_tex_wing_seam_cu.png", (0.62, -0.22, 0.16), (0.14, -0.02, 0.16), lens=55.0)
    aim_and_render("p7_tex_bow_cu.png", (0.48, -0.62, 0.12), (0.04, -0.34, 0.14), lens=50.0)

    # Panel 4: Side Ortho Textured
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("SideKey", 3.4, (1.00, 0.97, 0.92), (54, 18, -55), angle_deg=1.5)
    add_sun("SideUnder", 2.8, (0.88, 0.93, 1.00), (-126, 12, -35), angle_deg=3.0)
    add_sun("SideRim", 1.1, (1.00, 0.94, 0.84), (35, 0, 155), angle_deg=4.0)
    aim_and_render("p7_tex_side_ortho.png", (2.0, 0.0, 0.18), (0.0, 0.0, 0.18), ortho=True, ortho_scale=1.10)

    # Panel 5: Full Bottom-Up Symmetrical View (HORIZONTAL prow-left to stern-right filling 16:10 frame!)
    clear_lights()
    scene.view_settings.exposure = 0.10
    bg.inputs[0].default_value = (0.14, 0.17, 0.22, 1.0)
    bg.inputs[1].default_value = 0.65
    add_sun("BotRakingKey", 3.8, (1.00, 0.97, 0.93), (-148, 22, -36), angle_deg=1.5)
    add_sun("BotCoolFill", 2.2, (0.78, 0.89, 1.00), (-132, -18, 142), angle_deg=4.5)
    add_sun("BotRim", 1.4, (0.88, 0.95, 1.00), (-118, 0, 52), angle_deg=4.0)
    aim_and_render("p7_tex_bottom_up.png", (0.0, -0.01, -1.25), (0.0, -0.01, 0.10), ortho=True, ortho_scale=1.12, roll_deg=90.0)

    # 2) RUTHLESS BARE CLAY VIEWS (EXACT P6 STUDIO CLAY LIGHTING!)
    clear_lights()
    scene.view_settings.exposure = 0.0
    bg.inputs[0].default_value = (0.18, 0.20, 0.24, 1.0)
    bg.inputs[1].default_value = 0.42

    clay_mat = bpy.data.materials.new("RuthlessStudioClayP7")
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

    # Panel 2: Clay Underside P7 (EXACT matched camera & lighting to Panel 1 P6!)
    aim_and_render("p7_clay_underside_lit.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # Diagnostic Clay Bottom-Up & Clay Side Ortho!
    aim_and_render("p7_clay_bottom_up.png", (0.0, -0.01, -1.25), (0.0, -0.01, 0.10), ortho=True, ortho_scale=1.12, roll_deg=90.0)

    clear_lights()
    add_sun("SideKey", 3.4, (1.00, 0.97, 0.92), (54, 18, -55), angle_deg=1.5)
    add_sun("SideUnder", 2.4, (0.84, 0.91, 1.00), (-126, 12, -35), angle_deg=4.0)
    add_sun("SideRim", 1.1, (1.00, 0.94, 0.84), (35, 0, 155), angle_deg=4.0)
    aim_and_render("p7_clay_side_ortho.png", (2.0, 0.0, 0.18), (0.0, 0.0, 0.18), ortho=True, ortho_scale=1.10)


# =============================================================================
# MAIN PIPELINE
# =============================================================================
def main():
    print(f"Opening Pass 3 baseline blend (read-only): {P3_BLEND}")
    bpy.ops.wm.open_mainfile(filepath=str(P3_BLEND))
    objs = {name: bpy.data.objects[name] for name in GROUPS}

    print("\n[Audit BEFORE Pass 7] Running mandatory watertight closure check...")
    audit_before = {name: audit_watertight(objs[name]) for name in GROUPS}
    for name, a in audit_before.items():
        print(
            f"  BEFORE {name:10s}: tris={a['tris']:5d} boundary={a['boundary_edges']:4d} "
            f"non_man_gt2={a['non_manifold_gt2_or_0']:3d} loose={a['loose_verts']}"
        )

    # Capture EXACT P1/P3 upper-hull (> Z=0.20) UV check mask BEFORE modifying GEO-hull!
    bc_p4 = load_image_raw_np(P4_TEX_DIR / "StarTemple_BaseColor.png")
    emi_p4 = load_image_raw_np(P4_TEX_DIR / "StarTemple_Emission.png")
    h, w, _ = bc_p4.shape
    hull_valid_p3, hull_pos_p3 = rasterize_mesh_3d_to_uv(objs["GEO-hull"], h, w)
    p1_upper_check_mask = hull_valid_p3 & (hull_pos_p3[..., 2] > 0.20)

    print("\n[Step 1] Cleanly separating preserved upper deck + golden wing crests vs dirty Tripo lower hull...")
    strip_stats = strip_dirty_lower_hull(objs["GEO-hull"], bc_p4, emi_p4)

    print("\n[Step 2] Building Pass 7 unified 2K PBR atlas (ZERO diff > Z=0.20 + crisp runes & swatches)...")
    tex_stats, swatch_uvs = build_p7_textures(objs, p1_upper_check_mask)

    print("\n[Step 3A] Computing exact analytical flat-faceted lower hull & bilateral thruster architecture...")
    arch = compute_hull_flank_architecture()

    print("\n[Step 3B] Building watertight CAD linear lower hull + recessed thruster sockets + gold bow arc...")
    cad_hull_stats = build_clean_linear_lower_hull(objs["GEO-hull"], arch, swatch_uvs)

    print("\n[Step 3C] Building 6 precision concentric side thruster pods + harmonized 8-petal nozzle keel...")
    engine_stats = build_unified_propulsion_engine(objs["GEO-engine"], arch, swatch_uvs)

    print("\n[Step 4] Applying crisp hard-surface mark_sharp + WEIGHTED_NORMAL (keep_sharp=True)...")
    bc_p7 = load_image_raw_np(OUT_TEX_DIR / "StarTemple_BaseColor.png")
    wn_stats = {
        "GEO-hull": apply_weighted_normals_p7(
            objs["GEO-hull"], 33.0, bc_p7, mode="hull",
            cad_vert_start=cad_hull_stats["cad_hull_vert_start"],
        ),
        "GEO-palace": apply_weighted_normals_p7(objs["GEO-palace"], 34.0, bc_p7, mode="palace"),
        "GEO-garden": apply_weighted_normals_p7(objs["GEO-garden"], 38.0, bc_p7, mode="garden"),
        "GEO-engine": apply_weighted_normals_p7(objs["GEO-engine"], 18.0, bc_p7, mode="engine", cad_vert_start=0),
    }

    print("\n[Step 5] Rebinding & packing Pass 7 unified 2K PBR textures...")
    rebind_p7_textures(objs)

    print("\n[Audit AFTER Pass 7] Verifying ALL strict production quality gates...")
    audit_after = {name: audit_watertight(objs[name]) for name in GROUPS}
    for name in GROUPS:
        b = audit_before[name]
        a = audit_after[name]
        print(
            f"  AFTER  {name:10s}: tris={a['tris']:5d} ({a['tris']-b['tris']:+d}) "
            f"boundary={a['boundary_edges']:4d} ({a['boundary_edges']-b['boundary_edges']:+d}) "
            f"non_man_gt2={a['non_manifold_gt2_or_0']:3d} ({a['non_manifold_gt2_or_0']-b['non_manifold_gt2_or_0']:+d}) "
            f"loose={a['loose_verts']}  z=[{a['bbox']['z'][0]:.4f},{a['bbox']['z'][1]:.4f}]"
        )
        assert a["boundary_edges"] <= b["boundary_edges"], (
            f"WATERTIGHT VIOLATION on {name}: boundary_edges grew {b['boundary_edges']} -> {a['boundary_edges']}"
        )
        assert a["non_manifold_gt2_or_0"] <= b["non_manifold_gt2_or_0"], (
            f"WATERTIGHT VIOLATION on {name}: non_manifold_gt2 grew {b['non_manifold_gt2_or_0']} -> {a['non_manifold_gt2_or_0']}"
        )
        assert a["loose_verts"] == 0, f"WATERTIGHT VIOLATION on {name}: loose_verts={a['loose_verts']}"

    assert audit_after["GEO-hull"]["boundary_edges"] < 575, (
        f"GEO-hull boundary_edges must drop strictly below P6's 575! Got {audit_after['GEO-hull']['boundary_edges']}"
    )
    assert audit_after["GEO-engine"]["boundary_edges"] == 0, (
        f"GEO-engine boundary_edges != 0: {audit_after['GEO-engine']['boundary_edges']}"
    )
    assert audit_after["GEO-engine"]["non_manifold_edges"] == 0, (
        f"GEO-engine non_manifold_edges != 0: {audit_after['GEO-engine']['non_manifold_edges']}"
    )
    assert tex_stats["upper_hull_max_diff"] == 0.0, (
        f"TEXTURE GATE VIOLATION: upper_hull_max_diff={tex_stats['upper_hull_max_diff']}"
    )
    global_z_min = min(a["bbox"]["z"][0] for a in audit_after.values())
    assert abs(global_z_min - 0.0) < 1e-6, f"GROUNDING VIOLATION: global_z_min={global_z_min}"

    total_tris = sum(a["tris"] for a in audit_after.values())
    total_verts = sum(a["verts"] for a in audit_after.values())
    assert 20000 <= total_tris <= 38000, f"TRI BUDGET VIOLATION: total_tris={total_tris} (must be 20k..38k)"

    blend_out = OUT_DIR / "star-temple-retopo10k-clean-p7.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))
    print(f"  Saved Pass 7 blend: {blend_out}")

    glb_out = OUT_DIR / "star-temple-retopo10k-clean-p7-lod0.glb"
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
        "pass": "clean-p7",
        "input_blend": str(P3_BLEND),
        "p4_texture_source": str(P4_TEX_DIR),
        "blend_path": str(blend_out),
        "lod0_glb_path": str(glb_out),
        "lod0_glb_bytes": glb_out.stat().st_size,
        "total_tris": total_tris,
        "total_verts": total_verts,
        "global_bbox_z_min": round(global_z_min, 5),
        "gates": {
            "total_tris_20k_to_38k": 20000 <= total_tris <= 38000,
            "hull_boundary_strictly_below_p6_575": audit_after["GEO-hull"]["boundary_edges"] < 575,
            "cad_lower_hull_boundary_zero": cad_hull_stats["cad_hull_boundary_edges"] == 0,
            "geo_engine_boundary_edges_zero": audit_after["GEO-engine"]["boundary_edges"] == 0,
            "geo_engine_non_manifold_zero": audit_after["GEO-engine"]["non_manifold_edges"] == 0,
            "non_manifold_gt2_after_le_before": True,
            "loose_verts_zero": True,
            "bbox_z_min_zero": abs(global_z_min - 0.0) < 1e-6,
            "upper_hull_max_diff_zero": tex_stats["upper_hull_max_diff"] == 0.0,
        },
        "watertight_before_p7": audit_before,
        "watertight_after_p7": audit_after,
        "textures": tex_stats,
        "stage_a_strip_dirty_lower_hull": strip_stats,
        "stage_b_cad_lower_hull": cad_hull_stats,
        "stage_c_unified_propulsion": engine_stats,
        "weighted_normal": wn_stats,
    }
    (OUT_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    print("\n[Step 6] Rendering matched-camera & diagnostic Pass 7 verification views...")
    render_p7_views(blend_out)

    print("\n[Step 7] Compositing 6-panel Pass 7 Production Showcase Board via system Python + Pillow...")
    subprocess.run(["python", str(Path(__file__).resolve()), "--compose-board"], check=True)

    print("\nCLEAN_P7_DONE")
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
