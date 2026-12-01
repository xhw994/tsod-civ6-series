"""Pass 8: Star Temple Monumental Sculpted Alien-Warship Relief + Deep Etched Lower Hull Armor
+ Interlocking Linked Thruster Manifold Belt + Layered Bow Flank Relief.

Builds directly on Pass 7's approved razor-clean CAD architecture while reading P1/P3/P4/P6/P7
strictly READ-ONLY (zero modifications to p1..p7!) and writing Pass 8 outputs exclusively to:
  - `models/star-temple/redesign-v02/retopo10k-clean-p8/`
  - `$HOME/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v10_star_temple_p8_relief_hull_board.jpg`

Artistic Upgrades over Pass 7:
  1. Heavy Interlocking Faceted Thruster Cowling Shrouds & Swept Upper/Lower Armored Hoods around
     all 6 precision side thruster pods (+7.5mm real 3D relief!).
  2. Continuous Horizontal Propulsion Manifold Belt physically & visually linking
     Bow Shoulder -> Front Thruster -> Mid Thruster -> Aft Thruster -> Stern Bulkhead via twin
     heavy beveled armor rails framing a deep etched dark-gunmetal conduit channel + rhythmic
     clamping rib baffles & subtle cyan conduit slits.
  3. Monumental Layered Bow Flank Relief (`舰首深切浮雕/蚀刻凹雕`): stepped upper bow armor
     shoulder casting a crisp deep shadow moat above the bold sculpted champagne-gold bow trim arc,
     deep recessed lower bow cheek coffer, nested curved inner bow armor strake, radial etched
     bulkhead ribs, and a heavy stepped prow cutwater ramming blade & keel chin fang.
  4. Deep Sculpted Keel Belly Architecture: raised beveled fore/aft diamond coffer frames,
     4 diagonal twin-rail transfer conduits linking Front & Aft thruster bays straight into the
     central 8-petal vectored-nozzle collar, upgraded twin-rail transverse bridges, and flanking
     longitudinal keel spine louver strakes.
  5. High-Contrast Etched 2K PBR Atlas Relief (`upper_hull_max_diff == 0.0` exact above Z=0.20):
     deep etched geometric aerospace panel inlays + crisp Sobel normal bevels + calibrated high-
     contrast gunmetal/slate/pewter/silver/champagne-gold swatches in verified 100%-unused UV slots.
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
P7_RENDER_DIR = ROOT / "retopo10k-clean-p7" / "renders"

OUT_DIR = ROOT / "retopo10k-clean-p8"
OUT_TEX_DIR = OUT_DIR / "textures"
OUT_RENDER_DIR = OUT_DIR / "renders"

BOARD_OUT = paths.home() / ".gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v10_star_temple_p8_relief_hull_board.jpg"

GROUPS = ["GEO-hull", "GEO-palace", "GEO-garden", "GEO-engine"]
KEEL_YC = -0.010


# =============================================================================
# 6-PANEL PRODUCTION COMPARISON BOARD COMPOSITOR (SYSTEM PYTHON + PILLOW)
# =============================================================================
def compose_comparison_board():
    from PIL import Image, ImageDraw, ImageFont

    audit_path = OUT_DIR / "audit.json"
    audit = json.loads(audit_path.read_text(encoding="utf-8")) if audit_path.exists() else {}
    total_tris = audit.get("total_tris", 0)
    eng_b = audit.get("watertight_after_p8", {}).get("GEO-engine", {}).get("boundary_edges", 0)
    hull_b = audit.get("watertight_after_p8", {}).get("GEO-hull", {}).get("boundary_edges", 0)
    cad_hull_b = audit.get("stage_b_cad_lower_hull", {}).get("cad_hull_boundary_edges", 0)
    z_min = audit.get("global_bbox_z_min", 0.0)
    up_diff = audit.get("textures", {}).get("upper_hull_max_diff", 0.0)

    panels = [
        ("1. Clay Underside P6 (Rich Relief, Dirty Scan)", OUT_RENDER_DIR / "p6_clay_underside_lit.png", (215, 95, 95)),
        ("2. Clay Underside P7 (Clean, Too Flat/Bare)", OUT_RENDER_DIR / "p7_clay_underside_lit.png", (215, 165, 78)),
        ("3. Clay Underside P8 (Clean + Deep Etched Relief)", OUT_RENDER_DIR / "p8_clay_underside_lit.png", (72, 205, 148)),
        ("4. Textured Underside P8 (Deep Etched Armor & Linked Thruster Belt)", OUT_RENDER_DIR / "p8_tex_underside.png", (78, 186, 232)),
        ("5. Side Ortho P8 (Layered Bow Relief + Propulsion Manifold)", OUT_RENDER_DIR / "p8_tex_side_ortho.png", (78, 186, 232)),
        ("6. Hero 3/4 Top View P8 (Zero Upper Regressions + Grand Sculpted Flank)", OUT_RENDER_DIR / "p8_tex_hero34.png", (232, 188, 92)),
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
        "STAR TEMPLE RETOPO 10K  \u2014  PASS 8: MONUMENTAL SCULPTED RELIEF + DEEP ETCHED ARMOR + LINKED MANIFOLD BELT",
        fill=(240, 244, 250),
        font=f_title,
    )
    meta_txt = (
        f"Total: {total_tris:,} tris | Z_min: {z_min:.4f} | Upper diff: {up_diff:.1f} | "
        f"CAD Hull bound: {cad_hull_b} | Hull bound: {hull_b} | Engine bound: {eng_b}"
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
    print(f"Saved 6-panel Pass 8 relief showcase board: {BOARD_OUT} ({W}x{H})")


if "--compose-board" in sys.argv:
    compose_comparison_board()
    sys.exit(0)


# =============================================================================
# BLENDER PIPELINE IMPORTS (ONLY EXECUTED INSIDE BLENDER!)
# =============================================================================
import bmesh
import bpy
import numpy as np
from mathutils import Quaternion, Vector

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


def sobel_normal_from_height(hmap: np.ndarray, strength: float = 0.8) -> np.ndarray:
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
#         (IDENTICAL PROVEN PASS 7 SPLIT -> ZERO UPPER REGRESSIONS & <= 492 BOUND!)
# =============================================================================
def strip_dirty_lower_hull(hull_obj, bc_arr: np.ndarray, emi_arr: np.ndarray) -> dict:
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

    # Hidden recessed underside cut-rim chain cap (inside deck cavity at Z=0.210 -> boundary_edges <= 492!)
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
    print("  Step 1 (Strip dirty Tripo lower hull) stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 2: HIGH-CONTRAST ETCHED 2K PBR ATLAS (ZERO DIFF > Z=0.20 + DEEP ETCHED PANELS)
# =============================================================================
def find_free_uv_regions_p8(objs_preserved: list, h: int, w: int, margin_px: int = 6):
    occ = np.zeros((h, w), dtype=bool)
    for obj in objs_preserved:
        v, _ = rasterize_mesh_3d_to_uv(obj, h, w)
        occ |= v

    occ_dil = separable_box_blur(occ.astype(np.float32), radius=margin_px, passes=1) > 1e-5
    print(f"  Preserved UV occupancy: raw={occ.mean()*100:.1f}%, with {margin_px}px margin={occ_dil.mean()*100:.1f}%")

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

    # 1) Crisp horizontal ancient-elven glowing cyan rune strip!
    rune_box = alloc_rect(360, 32, stride=4, pad_between=6)
    if rune_box is None:
        rune_box = alloc_rect(260, 32, stride=4, pad_between=6)
    assert rune_box is not None, "No free UV slot for RUNE_STRIP!"

    # 2) High-contrast ETCHED flank armor panel block (deep recessed grooves + metallic edge catch-lights!)
    etch_flank_box = alloc_rect(144, 56, stride=4, pad_between=6)
    if etch_flank_box is None:
        etch_flank_box = alloc_rect(128, 48, stride=4, pad_between=6)
    assert etch_flank_box is not None, "No free UV slot for ETCH_FLANK!"

    # 3) High-contrast ETCHED bow/belly coffer filigree block (deep angular recessed seams & vents!)
    etch_coffer_box = alloc_rect(128, 52, stride=4, pad_between=6)
    if etch_coffer_box is None:
        etch_coffer_box = alloc_rect(112, 44, stride=4, pad_between=6)
    assert etch_coffer_box is not None, "No free UV slot for ETCH_COFFER!"

    # 4) 12 calibrated high-contrast solid PBR swatches (18x18 px each!)
    swatch_boxes = []
    for _ in range(12):
        sb = alloc_rect(18, 18, stride=4, pad_between=4)
        assert sb is not None, f"Could not allocate swatch {len(swatch_boxes)}"
        swatch_boxes.append(sb)

    return rune_box, etch_flank_box, etch_coffer_box, swatch_boxes


def paint_crisp_ancient_elven_rune_strip(w: int, h: int):
    bc = np.zeros((h, w, 3), dtype=np.float32)
    emi = np.zeros((h, w, 3), dtype=np.float32)
    met = np.full((h, w), 0.36, dtype=np.float32)
    rgh = np.full((h, w), 0.44, dtype=np.float32)
    height = np.zeros((h, w), dtype=np.float32)

    bg_rgb = np.array([0.045, 0.058, 0.080], dtype=np.float32)
    frame_rgb = np.array([0.145, 0.172, 0.208], dtype=np.float32)
    bc[:, :] = bg_rgb
    bc[:3, :] = frame_rgb
    bc[h - 3 :, :] = frame_rgb
    height[:3, :] = 0.8
    height[h - 3 :, :] = 0.8
    met[:3, :] = 0.52
    met[h - 3 :, :] = 0.52

    glow = np.zeros((h, w), dtype=np.float32)
    y_lo_line = 5
    y_hi_line = h - 6
    glow[y_lo_line : y_lo_line + 1, :] = 0.78
    glow[y_lo_line + 1 : y_lo_line + 2, :] = 0.35
    glow[y_hi_line : y_hi_line + 1, :] = 0.78
    glow[y_hi_line - 1 : y_hi_line, :] = 0.35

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

    glyphs = [
        [((0.5, 0.08), (0.5, 0.92)), ((0.18, 0.50), (0.5, 0.18)), ((0.5, 0.18), (0.82, 0.50)), ((0.5, 0.82), (0.82, 0.50))],
        [((0.22, 0.10), (0.22, 0.90)), ((0.22, 0.25), (0.78, 0.55)), ((0.22, 0.78), (0.76, 0.48)), ((0.78, 0.12), (0.78, 0.35))],
        [((0.25, 0.12), (0.25, 0.88)), ((0.75, 0.12), (0.75, 0.88)), ((0.15, 0.50), (0.85, 0.50)), ((0.25, 0.18), (0.75, 0.82))],
        [((0.75, 0.12), (0.25, 0.35)), ((0.25, 0.35), (0.25, 0.65)), ((0.25, 0.65), (0.75, 0.88)), ((0.45, 0.50), (0.82, 0.50))],
        [((0.50, 0.10), (0.50, 0.90)), ((0.16, 0.35), (0.50, 0.12)), ((0.84, 0.35), (0.50, 0.12)), ((0.22, 0.72), (0.78, 0.72))],
        [((0.20, 0.12), (0.80, 0.12)), ((0.20, 0.12), (0.80, 0.88)), ((0.80, 0.12), (0.20, 0.88)), ((0.20, 0.88), (0.80, 0.88))],
        [((0.18, 0.85), (0.50, 0.15)), ((0.50, 0.15), (0.82, 0.85)), ((0.30, 0.58), (0.70, 0.58)), ((0.50, 0.15), (0.50, 0.05))],
        [((0.22, 0.14), (0.78, 0.14)), ((0.50, 0.14), (0.50, 0.88)), ((0.22, 0.48), (0.68, 0.48)), ((0.28, 0.86), (0.72, 0.86))],
        [((0.18, 0.22), (0.52, 0.50)), ((0.52, 0.50), (0.18, 0.78)), ((0.48, 0.22), (0.82, 0.50)), ((0.82, 0.50), (0.48, 0.78))],
        [((0.26, 0.12), (0.26, 0.88)), ((0.26, 0.14), (0.76, 0.38)), ((0.76, 0.38), (0.76, 0.88)), ((0.26, 0.60), (0.76, 0.60))],
        [((0.50, 0.24), (0.76, 0.50)), ((0.76, 0.50), (0.50, 0.76)), ((0.50, 0.76), (0.24, 0.50)), ((0.24, 0.50), (0.50, 0.24))],
        [((0.18, 0.16), (0.82, 0.16)), ((0.82, 0.16), (0.22, 0.84)), ((0.22, 0.84), (0.82, 0.84)), ((0.50, 0.34), (0.50, 0.66))],
    ]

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
        if ci % 5 == 4 and ci < n_cells - 1:
            dx = margin_x + (ci + 1) * cell_w
            draw_seg(dx, 0.5 * (y_bot + y_top) - 1.2, dx, 0.5 * (y_bot + y_top) + 1.2, radius=0.65, val=0.80)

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

    height -= core * 0.55
    nrm_v = sobel_normal_from_height(height, strength=0.75)
    nrm = np.clip(nrm_v * 0.5 + 0.5, 0.0, 1.0)
    return bc, met, rgh, nrm, emi


def paint_etched_aerospace_armor(w: int, h: int, style: str = "flank"):
    """Paint high-contrast ETCHED (`蚀刻凹雕`) alien-flagship armor plating with razor-clean
    recessed geometric panel grooves, dark-gunmetal crevice AO, bright brushed titanium-pewter
    chamfer lips, subtle directional metallic micro-grain, and deep Sobel normal bevels!"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / max(w - 1.0, 1.0)
    v = yy / max(h - 1.0, 1.0)

    rng = np.random.default_rng(8808 if style == "flank" else 8809)
    grain = rng.normal(0.0, 0.008, size=(h, 1)).astype(np.float32)
    grain = separable_box_blur(np.repeat(grain, w, axis=1), radius=1, passes=1)

    # Heightmap (0 = main armor plate, -1.0 = deep etched dark-gunmetal groove, +0.45 = raised sub-plate!)
    hmap = np.zeros((h, w), dtype=np.float32)
    bevel_hi = np.zeros((h, w), dtype=np.float32)
    groove = np.zeros((h, w), dtype=np.float32)

    def etch_line(u0, v0, u1, v1, width_px=1.6, depth=1.0):
        x0, y0 = u0 * (w - 1), v0 * (h - 1)
        x1, y1 = u1 * (w - 1), v1 * (h - 1)
        dx, dy = x1 - x0, y1 - y0
        L2 = max(dx * dx + dy * dy, 1e-6)
        t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / L2, 0.0, 1.0)
        dist = np.hypot(xx - (x0 + t * dx), yy - (y0 + t * dy))
        g_m = np.clip(1.0 - (dist - width_px * 0.45) / max(width_px * 0.75, 0.6), 0.0, 1.0) * depth
        # Bright metallic chamfer catch-light right along the rim outside the etched groove!
        b_m = np.clip(1.0 - np.abs(dist - (width_px * 1.35)) / 1.15, 0.0, 1.0) * depth
        nonlocal groove, bevel_hi, hmap
        groove = np.maximum(groove, g_m)
        bevel_hi = np.maximum(bevel_hi, b_m)
        hmap = np.minimum(hmap, -g_m * 1.15)

    if style == "flank":
        # Monumental Silver-Empire flank panel etching:
        #   - Stepped hexagonal/chamfered outer armor panel framing lines
        #   - Horizontal double propulsion-bus etched seam tracks
        #   - Diagonal angular structural stress-relief seams & precision vent ticks!
        etch_line(0.06, 0.14, 0.94, 0.14, 1.7, 1.0)
        etch_line(0.06, 0.86, 0.94, 0.86, 1.7, 1.0)
        etch_line(0.06, 0.24, 0.94, 0.24, 1.2, 0.85)
        etch_line(0.06, 0.76, 0.94, 0.76, 1.2, 0.85)
        # Angled chamfered bulkhead panel breaks (left & right corners!)
        etch_line(0.06, 0.14, 0.20, 0.42, 1.5, 0.95)
        etch_line(0.20, 0.42, 0.20, 0.58, 1.5, 0.95)
        etch_line(0.20, 0.58, 0.06, 0.86, 1.5, 0.95)
        etch_line(0.94, 0.14, 0.80, 0.42, 1.5, 0.95)
        etch_line(0.80, 0.42, 0.80, 0.58, 1.5, 0.95)
        etch_line(0.80, 0.58, 0.94, 0.86, 1.5, 0.95)
        # Mid-bay precision vertical & diagonal etched panel inlays
        etch_line(0.36, 0.14, 0.32, 0.34, 1.3, 0.85)
        etch_line(0.64, 0.14, 0.68, 0.34, 1.3, 0.85)
        etch_line(0.36, 0.86, 0.32, 0.66, 1.3, 0.85)
        etch_line(0.64, 0.86, 0.68, 0.66, 1.3, 0.85)
        # Micro industrial cooling vent slits along upper & lower margins
        for vx in (0.26, 0.30, 0.46, 0.50, 0.54, 0.70, 0.74):
            etch_line(vx, 0.16, vx, 0.22, 1.1, 0.9)
            etch_line(vx, 0.78, vx, 0.84, 1.1, 0.9)
        # Subtle tonal plate-break variation (inner plate slightly deeper cool slate than outer frame!)
        inner_plate = ((u > 0.20) & (u < 0.80) & (v > 0.24) & (v < 0.76)).astype(np.float32)
        inner_plate = separable_box_blur(inner_plate, radius=1, passes=1)
        hmap += inner_plate * 0.22
    else:
        # Bow cheek & keel belly deep etched alien-warship coffer filigree:
        #   - Nested stepped chevron ribs + longitudinal recessed armor seams + micro louver grid!
        etch_line(0.08, 0.12, 0.92, 0.12, 1.8, 1.0)
        etch_line(0.08, 0.88, 0.92, 0.88, 1.8, 1.0)
        etch_line(0.12, 0.50, 0.88, 0.50, 1.6, 1.0)
        for cx in (0.22, 0.40, 0.58, 0.76):
            etch_line(cx, 0.12, cx + 0.08, 0.50, 1.5, 0.95)
            etch_line(cx + 0.08, 0.50, cx, 0.88, 1.5, 0.95)
        for vx in (0.16, 0.32, 0.48, 0.66, 0.84):
            etch_line(vx, 0.22, vx + 0.04, 0.38, 1.1, 0.85)
            etch_line(vx, 0.78, vx + 0.04, 0.62, 1.1, 0.85)
        inner_plate = ((v > 0.22) & (v < 0.78)).astype(np.float32)
        inner_plate = separable_box_blur(inner_plate, radius=1, passes=1)

    base_slate = np.array([0.196, 0.228, 0.268], dtype=np.float32)
    deep_groove = np.array([0.046, 0.056, 0.072], dtype=np.float32)
    rim_silver = np.array([0.345, 0.382, 0.425], dtype=np.float32)

    bc = base_slate[None, None, :] * (1.0 - 0.12 * inner_plate[..., None]) + grain[..., None]
    # Apply bright beveled rim catch-light then deep dark-gunmetal etched groove AO!
    bh = (bevel_hi * 0.52 * (1.0 - groove))[..., None]
    bc = bc * (1.0 - bh) + rim_silver[None, None, :] * bh
    gm = groove[..., None]
    bc = bc * (1.0 - gm) + deep_groove[None, None, :] * gm
    bc = np.clip(bc, 0.03, 0.50)

    met = np.clip(0.38 + bevel_hi * 0.16 - groove * 0.06 + grain * 1.4, 0.25, 0.60)
    rgh = np.clip(0.40 - bevel_hi * 0.10 + groove * 0.16 - grain * 1.8, 0.26, 0.58)

    nrm_v = sobel_normal_from_height(hmap, strength=1.55)
    nrm = np.clip(nrm_v * 0.5 + 0.5, 0.0, 1.0)
    emi = np.zeros((h, w, 3), dtype=np.float32)
    return bc, met, rgh, nrm, emi


def build_p8_textures(objs_by_name: dict, p1_upper_check_mask: np.ndarray) -> tuple[dict, dict]:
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
    rune_box, etch_flank_box, etch_coffer_box, swatch_boxes = find_free_uv_regions_p8(preserved_objs, h, w, margin_px=6)

    def write_block(box, data_tuple, inset_u=3, inset_v=3):
        x0, y0, x1, y1 = box
        b_bc, b_met, b_rgh, b_nrm, b_emi = data_tuple
        bc_out[y0:y1, x0:x1] = b_bc
        met_out[y0:y1, x0:x1] = b_met
        rgh_out[y0:y1, x0:x1] = b_rgh
        nrm_out[y0:y1, x0:x1] = b_nrm
        emi_out[y0:y1, x0:x1] = b_emi
        return (
            (x0 + inset_u) / float(w - 1),
            (x1 - inset_u) / float(w - 1),
            (y0 + inset_v) / float(h - 1),
            (y1 - inset_v) / float(h - 1),
        )

    rune_uv = write_block(rune_box, paint_crisp_ancient_elven_rune_strip(rune_box[2] - rune_box[0], rune_box[3] - rune_box[1]), 2, 1)
    flank_uv = write_block(etch_flank_box, paint_etched_aerospace_armor(etch_flank_box[2] - etch_flank_box[0], etch_flank_box[3] - etch_flank_box[1], "flank"), 4, 4)
    coffer_uv = write_block(etch_coffer_box, paint_etched_aerospace_armor(etch_coffer_box[2] - etch_coffer_box[0], etch_coffer_box[3] - etch_coffer_box[1], "coffer"), 4, 4)
    print(f"  Painted RUNE_STRIP={rune_box}, ETCH_FLANK={etch_flank_box}, ETCH_COFFER={etch_coffer_box}")

    # 12 High-Contrast Calibrated Warship Relief Swatches!
    # Deep etched dark-gunmetal crevice AO vs raised brushed slate vs bright machined silver-pewter rims!
    swatch_specs = {
        "HULL_ETCH_DEEP":   ((0.044, 0.054, 0.070),  0.42, 0.52, (0.000, 0.000, 0.000)),
        "HULL_DARK":        ((0.074, 0.088, 0.110),  0.46, 0.44, (0.000, 0.000, 0.000)),
        "HULL_SLATE_DARK":  ((0.142, 0.168, 0.204),  0.38, 0.43, (0.000, 0.000, 0.000)),
        "HULL_SLATE":       ((0.198, 0.230, 0.268),  0.38, 0.40, (0.000, 0.000, 0.000)),
        "HULL_SLATE_HI":    ((0.252, 0.286, 0.328),  0.44, 0.36, (0.000, 0.000, 0.000)),
        "HULL_PEWTER":      ((0.330, 0.366, 0.408),  0.52, 0.32, (0.000, 0.000, 0.000)),
        "HULL_SILVER":      ((0.460, 0.496, 0.538),  0.64, 0.25, (0.000, 0.000, 0.000)),
        "HULL_GOLD_DARK":   ((0.625, 0.550, 0.415),  0.64, 0.37, (0.000, 0.000, 0.000)),
        "HULL_GOLD":        ((0.835, 0.752, 0.578),  0.70, 0.31, (0.000, 0.000, 0.000)),
        "HULL_GOLD_HI":     ((0.910, 0.834, 0.668),  0.75, 0.25, (0.000, 0.000, 0.000)),
        "CYAN_CORE":        ((0.460, 0.870, 0.980),  0.04, 0.16, (0.220, 0.720, 0.940)),
        "CYAN_SOFT":        ((0.240, 0.620, 0.790),  0.10, 0.24, (0.095, 0.390, 0.560)),
    }
    swatch_uvs = {
        "RUNE_STRIP": rune_uv,
        "ETCH_FLANK": flank_uv,
        "ETCH_COFFER": coffer_uv,
    }
    for (sname, (srgb, smet, srgh, semi)), (x0, y0, x1, y1) in zip(swatch_specs.items(), swatch_boxes):
        bc_out[y0:y1, x0:x1] = srgb
        met_out[y0:y1, x0:x1] = smet
        rgh_out[y0:y1, x0:x1] = srgh
        nrm_out[y0:y1, x0:x1] = (0.5, 0.5, 1.0)
        emi_out[y0:y1, x0:x1] = semi
        swatch_uvs[sname] = (
            (x0 + 5) / float(w - 1),
            (x1 - 5) / float(w - 1),
            (y0 + 5) / float(h - 1),
            (y1 - 5) / float(h - 1),
        )

    # STRICT ZERO-REGRESSION GATE above waterline (Z > 0.20) across ALL 5 maps vs P1/P3 baseline!
    upper_max_diff = max(
        float(np.abs(bc_out[p1_upper_check_mask] - bc_p1[p1_upper_check_mask]).max()),
        float(np.abs(met_out[p1_upper_check_mask] - met_p1[p1_upper_check_mask]).max()),
        float(np.abs(rgh_out[p1_upper_check_mask] - rgh_p1[p1_upper_check_mask]).max()),
        float(np.abs(nrm_out[p1_upper_check_mask] - nrm_p1[p1_upper_check_mask]).max()),
        float(np.abs(emi_out[p1_upper_check_mask] - emi_p1[p1_upper_check_mask]).max()),
    )
    assert upper_max_diff < 1e-5, f"Upper hull texels altered! max_diff={upper_max_diff}"

    save_image_raw_png(bc_out, OUT_TEX_DIR / "StarTemple_BaseColor.png")
    save_image_raw_png(met_out, OUT_TEX_DIR / "StarTemple_Metallic.png")
    save_image_raw_png(rgh_out, OUT_TEX_DIR / "StarTemple_Roughness.png")
    save_image_raw_png(nrm_out, OUT_TEX_DIR / "StarTemple_Normal.png")
    save_image_raw_png(emi_out, OUT_TEX_DIR / "StarTemple_Emission.png")

    stats = {
        "upper_hull_max_diff": round(upper_max_diff, 6),
        "rune_strip_px": list(rune_box),
        "etch_flank_px": list(etch_flank_box),
        "etch_coffer_px": list(etch_coffer_box),
        "swatches_count": len(swatch_specs),
    }
    print("  Step 2 (High-contrast etched 2K PBR atlas) stats:", json.dumps(stats))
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
    r_mod_fn=None,
) -> list:
    m = len(profile_rs)
    assert len(profile_uvs) == m
    grid = []
    for k in range(n_seg):
        th = phase_rad + (2.0 * math.pi * k) / n_seg
        rad_dir = u_vec * math.cos(th) + v_vec * math.sin(th)
        rm = r_mod_fn(th) if r_mod_fn else 1.0
        ring = []
        for r, s in profile_rs:
            p = center + rad_dir * (r * rm) + n_vec * s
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


def add_extruded_beveled_plate(
    bm,
    uv_layer,
    poly_pts_outer: list[Vector],
    n_out: Vector,
    s_in: float,
    s_mid: float,
    s_out: float,
    chamfer_inset: float,
    uv_face: tuple,
    uv_bevel: tuple,
    uv_side: tuple,
    uv_back: tuple,
    planar_uv_rect: tuple | None = None,
) -> list:
    """Build a 100% closed watertight beveled polygonal armor plate sitting flush on a flat hull plane!
    Produces razor-sharp 3D architectural stepped armor coffers with 0 boundary edges!"""
    m = len(poly_pts_outer)
    centroid = sum(poly_pts_outer, Vector((0.0, 0.0, 0.0))) / float(m)

    # Ensure CCW winding when viewed from +n_out
    area_v = Vector((0.0, 0.0, 0.0))
    for i in range(m):
        area_v += (poly_pts_outer[i] - centroid).cross(poly_pts_outer[(i + 1) % m] - centroid)
    pts = list(reversed(poly_pts_outer)) if area_v.dot(n_out) < 0 else list(poly_pts_outer)

    # Shrink polygon cleanly inward by chamfer_inset for top beveled face
    pts_top = []
    for i in range(m):
        p_prev = pts[(i - 1) % m]
        p_curr = pts[i]
        p_next = pts[(i + 1) % m]
        e1 = (p_curr - p_prev).normalized()
        e2 = (p_next - p_curr).normalized()
        in1 = n_out.cross(e1).normalized()
        in2 = n_out.cross(e2).normalized()
        bis = (in1 + in2)
        if bis.length < 1e-5:
            bis = in1
        else:
            bis.normalize()
        cos_h = max(0.45, bis.dot(in1))
        pts_top.append(p_curr + bis * (chamfer_inset / cos_h))

    ring_in = [bm.verts.new(p + n_out * s_in) for p in pts]
    ring_mid = [bm.verts.new(p + n_out * s_mid) for p in pts]
    ring_top = [bm.verts.new(p + n_out * s_out) for p in pts_top]

    v_c_back = bm.verts.new(centroid + n_out * s_in)
    v_c_top = bm.verts.new(centroid + n_out * s_out)

    # Optional planar UV basis for textured etched face
    u_tan = Vector((0.0, 1.0, 0.0))
    u_tan = (u_tan - n_out * u_tan.dot(n_out)).normalized()
    v_tan = n_out.cross(u_tan).normalized()
    if v_tan.z < 0:
        v_tan = -v_tan
    if planar_uv_rect is not None:
        pu0, pu1, pv0, pv1 = planar_uv_rect
        u_vals = [(p - centroid).dot(u_tan) for p in pts_top]
        v_vals = [(p - centroid).dot(v_tan) for p in pts_top]
        u_span = max(max(u_vals) - min(u_vals), 1e-4)
        v_span = max(max(v_vals) - min(v_vals), 1e-4)
        u_min_v, v_min_v = min(u_vals), min(v_vals)

        def top_uv_fn(co: Vector):
            d = co - centroid
            fu = clamp((d.dot(u_tan) - u_min_v) / u_span, 0.02, 0.98)
            fv = clamp((d.dot(v_tan) - v_min_v) / v_span, 0.02, 0.98)
            return (pu0 + (pu1 - pu0) * fu, pv0 + (pv1 - pv0) * fv)
    else:
        uc_f, vc_f = uv_center(uv_face)
        top_uv_fn = lambda co: (uc_f, vc_f)

    new_faces = []
    uc_b, vc_b = uv_center(uv_back)
    uc_s, vc_s = uv_center(uv_side)
    uc_v, vc_v = uv_center(uv_bevel)

    for i in range(m):
        j = (i + 1) % m
        # Back cap
        fb = bm.faces.new((v_c_back, ring_in[j], ring_in[i]))
        fb.smooth = True
        for l in fb.loops:
            l[uv_layer].uv = (uc_b, vc_b)
        new_faces.append(fb)

        # Side skirt: ring_in -> ring_mid
        for tri in ((ring_in[i], ring_in[j], ring_mid[j]), (ring_in[i], ring_mid[j], ring_mid[i])):
            fs = bm.faces.new(tri)
            fs.smooth = True
            for l in fs.loops:
                l[uv_layer].uv = (uc_s, vc_s)
            new_faces.append(fs)

        # Chamfer bevel: ring_mid -> ring_top
        for tri in ((ring_mid[i], ring_mid[j], ring_top[j]), (ring_mid[i], ring_top[j], ring_top[i])):
            fv = bm.faces.new(tri)
            fv.smooth = True
            for l in fv.loops:
                l[uv_layer].uv = (uc_v, vc_v)
            new_faces.append(fv)

        # Top face fan: ring_top -> v_c_top
        ft = bm.faces.new((v_c_top, ring_top[i], ring_top[j]))
        ft.smooth = True
        for l in ft.loops:
            l[uv_layer].uv = top_uv_fn(l.vert.co)
        new_faces.append(ft)

    bmesh.ops.recalc_face_normals(bm, faces=new_faces)
    return new_faces


# =============================================================================
# STEP 3A: EXACT ANALYTICAL FACETED LOWER HULL GEOMETRY & CONVEX ENVELOPE QUERY
# =============================================================================
def plane_x(plane_c: Vector, plane_n: Vector, y: float, z: float) -> float:
    return plane_c.x - (plane_n.y * (y - plane_c.y) + plane_n.z * (z - plane_c.z)) / plane_n.x


def intersect_two_planes_at_z(c1: Vector, n1: Vector, c2: Vector, n2: Vector, z: float) -> Vector:
    d1 = n1.dot(c1) - n1.z * z
    d2 = n2.dot(c2) - n2.z * z
    det = n1.x * n2.y - n1.y * n2.x
    assert abs(det) > 1e-7, "Parallel flank planes!"
    x = (d1 * n2.y - n1.y * d2) / det
    y = (n1.x * d2 - d1 * n2.x) / det
    return Vector((x, y, z))


def eval_p8_belly_z_and_normal(x: float, y: float) -> tuple[float, Vector]:
    """Exact bilaterally symmetrical piecewise-planar keel belly envelope + outward downward normal."""
    ax = abs(x)
    sx = 1.0 if x >= 0.0 else -1.0
    dy = y - KEEL_YC
    specs = (
        (0.0480 + 0.250 * ax + 0.105 * (-dy), Vector((0.250 * sx, -0.105, -1.0)).normalized()),
        (0.0460 + 0.300 * ax + 0.055 * (-dy), Vector((0.300 * sx, -0.055, -1.0)).normalized()),
        (0.0460 + 0.300 * ax + 0.055 * (+dy), Vector((0.300 * sx, +0.055, -1.0)).normalized()),
        (0.0480 + 0.250 * ax + 0.145 * (+dy), Vector((0.250 * sx, +0.145, -1.0)).normalized()),
    )
    best_z, best_n = specs[0]
    for z_v, n_v in specs[1:]:
        if z_v > best_z:
            best_z, best_n = z_v, n_v
    return best_z, best_n


def eval_p8_belly_z(x: float, y: float) -> float:
    return eval_p8_belly_z_and_normal(x, y)[0]


def compute_hull_flank_architecture() -> dict:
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

    V_fm_top = intersect_two_planes_at_z(C_f, N_f, C_m, N_m, Z_TOP)
    V_fm_bot = intersect_two_planes_at_z(C_f, N_f, C_m, N_m, Z_BOT_M)
    V_ma_top = intersect_two_planes_at_z(C_m, N_m, C_a, N_a, Z_TOP)
    V_ma_bot = intersect_two_planes_at_z(C_m, N_m, C_a, N_a, Z_BOT_M)

    P_prow_top = Vector((0.0, -0.464, Z_TOP))
    P_prow_chin = Vector((0.0, -0.344, 0.086))

    y_bf_top = -0.296
    V_bf_top = Vector((plane_x(C_f, N_f, y_bf_top, Z_TOP), y_bf_top, Z_TOP))

    N_bow = (V_bf_top - P_prow_top).cross(P_prow_chin - P_prow_top).normalized()
    if N_bow.x < 0:
        N_bow = -N_bow

    det_bf = N_bow.x * N_f.y - N_bow.y * N_f.x
    if abs(det_bf) > 0.06:
        V_bf_bot = intersect_two_planes_at_z(P_prow_top, N_bow, C_f, N_f, Z_BOT_F)
        if not (-0.310 <= V_bf_bot.y <= -0.268):
            y_bf_bot = -0.282
            V_bf_bot = Vector((plane_x(C_f, N_f, y_bf_bot, Z_BOT_F), y_bf_bot, Z_BOT_F))
    else:
        y_bf_bot = -0.282
        V_bf_bot = Vector((plane_x(C_f, N_f, y_bf_bot, Z_BOT_F), y_bf_bot, Z_BOT_F))

    y_as_top = +0.308
    y_as_bot = +0.292
    V_as_top = Vector((plane_x(C_a, N_a, y_as_top, Z_TOP), y_as_top, Z_TOP))
    V_as_bot = Vector((plane_x(C_a, N_a, y_as_bot, Z_BOT_A), y_as_bot, Z_BOT_A))

    V_st_top = Vector((0.056, +0.422, Z_TOP))
    V_st_bot = Vector((0.020, +0.412, 0.110))
    N_stern = (V_st_top - V_as_top).cross(V_as_bot - V_as_top).normalized()
    if N_stern.x < 0:
        N_stern = -N_stern
    V_st_bot.x = max(0.014, plane_x(V_as_top, N_stern, V_st_bot.y, V_st_bot.z))

    P_stern_top = Vector((0.0, +0.464, Z_TOP))
    P_stern_chin = Vector((0.0, +0.418, 0.112))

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


def eval_flank_surface(arch: dict, y: float, z: float, side: int) -> tuple[Vector, Vector]:
    """Exact bay-aware surface query across the 5 flat flank planes (bow, front, mid, aft, stern).
    Uses exact analytical chine boundaries along Z so concave plane transitions (e.g., aft->stern)
    NEVER bury relief bars inside adjacent flank plates!"""
    planes = arch["planes"]
    ft = arch["flank_top"]
    fb = arch["flank_bot"]
    z_top = arch["Z_TOP"]

    def interp_chine_y(idx: int) -> float:
        t = clamp((z_top - z) / max(z_top - fb[idx].z, 1e-6), 0.0, 1.0)
        return ft[idx].y + (fb[idx].y - ft[idx].y) * t

    y_bf = interp_chine_y(1)
    y_fm = interp_chine_y(2)
    y_ma = interp_chine_y(3)
    y_as = interp_chine_y(4)

    if y <= y_bf:
        pname, adj_name, d_seam = "bow", "front", y_bf - y
    elif y <= y_fm:
        if (y - y_bf) < (y_fm - y):
            pname, adj_name, d_seam = "front", "bow", y - y_bf
        else:
            pname, adj_name, d_seam = "front", "mid", y_fm - y
    elif y <= y_ma:
        if (y - y_fm) < (y_ma - y):
            pname, adj_name, d_seam = "mid", "front", y - y_fm
        else:
            pname, adj_name, d_seam = "mid", "aft", y_ma - y
    elif y <= y_as:
        if (y - y_ma) < (y_as - y):
            pname, adj_name, d_seam = "aft", "mid", y - y_ma
        else:
            pname, adj_name, d_seam = "aft", "stern", y_as - y
    else:
        pname, adj_name, d_seam = "stern", "aft", y - y_as

    pc, pn = planes[pname]
    xv = plane_x(pc, pn, y, z)
    if d_seam < 0.006:
        w2 = 0.5 * (1.0 - d_seam / 0.006)
        n_mix = (pn * (1.0 - w2) + planes[adj_name][1] * w2).normalized()
    else:
        n_mix = pn.copy()

    pos = Vector((max(0.0, xv) * side, y, z))
    n_out = Vector((n_mix.x * side, n_mix.y, n_mix.z)).normalized()
    return pos, n_out


def eval_deck_rim_x(y: float) -> float:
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
# STEP 3B: BUILD WATERTIGHT LINEAR LOWER HULL + MONUMENTAL 3D ETCHED RELIEF!
# =============================================================================
def build_monumental_relief_lower_hull(hull_obj, arch: dict, swatch_uvs: dict) -> dict:
    """Append Pass 7's proven watertight linear CAD lower hull PLUS Pass 8's monumental
    4-9mm sculpted alien-warship relief assemblies directly into GEO-hull (0 boundary edges!):
      1) Heavy interlocking faceted thruster cowling shrouds + swept upper/lower armor hoods;
      2) Continuous horizontal propulsion manifold belt linking Front <-> Mid <-> Aft thrusters
         (twin heavy beveled manifold rails + deep recessed dark-gunmetal conduit trench + clamp
         rib baffles + stepped upper flank armor shelf + stepped lower chine skirt);
      3) Monumental layered bow flank relief (stepped upper bow armor shoulder + deep etched
         shadow moats + bold sculpted champagne-gold bow trim arc + nested curved inner bow
         armor strake + 3 radial etched bulkhead ribs + heavy stepped prow ramming blade);
      4) Sculpted stern cheek relief + gold/pewter stern accent + transom bulkhead plate;
      5) Monumental keel belly relief (fore/aft beveled diamond coffer frames + 4 diagonal
         twin-rail thruster-to-nozzle transfer conduits + upgraded mid transverse twin-rail
         conduits + flanking longitudinal keel spine cooling louver strakes);
      6) Rhythmic architectural brow corbel brackets along the upper armor brow."""
    bm = bmesh.new()
    bm.from_mesh(hull_obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    uv_layer = bm.loops.layers.uv.active

    old_vert_count = len(bm.verts)
    new_faces = []

    uv_etch_deep = swatch_uvs["HULL_ETCH_DEEP"]
    uv_dark = swatch_uvs["HULL_DARK"]
    uv_slate_d = swatch_uvs["HULL_SLATE_DARK"]
    uv_slate = swatch_uvs["HULL_SLATE"]
    uv_slate_hi = swatch_uvs["HULL_SLATE_HI"]
    uv_pewter = swatch_uvs["HULL_PEWTER"]
    uv_silver = swatch_uvs["HULL_SILVER"]
    uv_gold_d = swatch_uvs["HULL_GOLD_DARK"]
    uv_gold = swatch_uvs["HULL_GOLD"]
    uv_gold_hi = swatch_uvs["HULL_GOLD_HI"]
    uv_cyan_s = swatch_uvs["CYAN_SOFT"]
    uv_rune = swatch_uvs["RUNE_STRIP"]
    uv_etch_flank = swatch_uvs["ETCH_FLANK"]
    uv_etch_coffer = swatch_uvs["ETCH_COFFER"]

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
    # BASE WATERTIGHT LINEAR FACETED LOWER HULL SHELL (0 BOUNDARY EDGES!)
    # -------------------------------------------------------------------------
    flank_top = arch["flank_top"]
    flank_bot = arch["flank_bot"]
    N_BAY = 6
    bay_divs = [2, N_BAY, N_BAY, N_BAY, 2, 1]

    st_flank_top = []
    st_flank_bot = []
    st_bay_slices = []
    for b_idx, n_div in enumerate(bay_divs):
        start_i = len(st_flank_top)
        p_t0, p_t1 = flank_top[b_idx], flank_top[b_idx + 1]
        p_b0, p_b1 = flank_bot[b_idx], flank_bot[b_idx + 1]
        for k in range(n_div):
            t = k / float(n_div)
            st_flank_top.append(p_t0.lerp(p_t1, t))
            st_flank_bot.append(p_b0.lerp(p_b1, t))
        st_bay_slices.append((b_idx, start_i, start_i + n_div))
    st_flank_top.append(flank_top[-1].copy())
    st_flank_bot.append(flank_bot[-1].copy())
    n_st = len(st_flank_top)

    def build_upper_rail_pt(pt_ft: Vector, rail_kind: str, i_st: int) -> Vector:
        if i_st == 0:
            prow_map = {
                "seat":     Vector((0.0, -0.490, 0.214)),
                "lip":      Vector((0.0, -0.484, 0.206)),
                "rune_top": Vector((0.0, -0.478, 0.204)),
                "rune_bot": Vector((0.0, -0.468, 0.188)),
                "brow_out": Vector((0.0, -0.470, 0.181)),
            }
            return prow_map[rail_kind]
        if i_st == n_st - 1:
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
        crest_tuck = 0.015 * math.exp(-((y + 0.022) / 0.045) ** 2)
        if rail_kind == "seat":
            return Vector((max(0.008, xd - 0.008 - crest_tuck * 0.6), y, 0.214))
        if rail_kind == "lip":
            return Vector((max(0.010, xd - 0.005 - crest_tuck * 0.7), y, 0.206))
        if rail_kind == "rune_top":
            return Vector((max(pt_ft.x + 0.006, xd - 0.011 - crest_tuck), y, 0.204))
        if rail_kind == "rune_bot":
            return Vector((max(pt_ft.x + 0.004, xd - 0.013 - crest_tuck), y, 0.188))
        if rail_kind == "brow_out":
            return Vector((max(pt_ft.x + 0.010, xd - 0.006 - crest_tuck * 0.9), y, 0.181))
        raise ValueError(rail_kind)

    def build_lower_rail_pt(pt_fb: Vector, rail_kind: str, i_st: int) -> Vector:
        if i_st == 0:
            return pt_fb.copy() if rail_kind == "chine_bevel" else Vector((0.0, pt_fb.y + 0.006, pt_fb.z - 0.002))
        if i_st == n_st - 1:
            return pt_fb.copy() if rail_kind == "chine_bevel" else Vector((0.0, pt_fb.y - 0.004, pt_fb.z - 0.002))
        if rail_kind == "chine_bevel":
            xb = max(0.008, pt_fb.x - 0.009)
            zb = max(eval_p8_belly_z(xb, pt_fb.y) + 0.004, pt_fb.z - 0.007)
            return Vector((xb, pt_fb.y, zb))
        if rail_kind == "belly_mid":
            xm = pt_fb.x * 0.45
            ym = pt_fb.y
            return Vector((xm, ym, eval_p8_belly_z(xm, ym)))
        raise ValueError(rail_kind)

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
                verts_rail[rn][+1].append(bm.verts.new(p))
                verts_rail[rn][-1].append(bm.verts.new(Vector((-p.x, p.y, p.z))))

    verts_keel_center = []
    for i in range(n_st):
        if i == 0:
            verts_keel_center.append(verts_rail["belly_mid"][+1][0])
        elif i == n_st - 1:
            verts_keel_center.append(verts_rail["belly_mid"][+1][-1])
        else:
            yc_i = st_flank_bot[i].y
            verts_keel_center.append(bm.verts.new(Vector((0.0, yc_i, eval_p8_belly_z(0.0, yc_i)))))

    v_top_cap = bm.verts.new(Vector((0.0, 0.0, 0.216)))

    rune_arc = [0.0]
    for i in range(1, n_st):
        rune_arc.append(rune_arc[-1] + (verts_rail["rune_top"][+1][i].co - verts_rail["rune_top"][+1][i - 1].co).length)
    total_rune_len = max(rune_arc[-1], 1e-6)
    ru0, ru1, rv0, rv1 = uv_rune

    for side in (+1, -1):
        flip_d = (side < 0)
        r_seat = verts_rail["seat"][side]
        for i in range(n_st - 1):
            if side == +1:
                make_tri(v_top_cap, r_seat[i + 1], r_seat[i], uv_dark)
            else:
                make_tri(v_top_cap, r_seat[i], r_seat[i + 1], uv_dark)

        upper_strips = [
            ("seat", "lip", uv_dark, False),
            ("lip", "rune_top", uv_etch_deep, False),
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
                ym = 0.5 * (va[i].co.y + va[i + 1].co.y)
                if is_rune_strip and (-0.435 <= ym <= 0.422):
                    s0 = (rune_arc[i] / total_rune_len) * 3.0
                    s1 = (rune_arc[i + 1] / total_rune_len) * 3.0
                    frac0 = s0 % 1.0
                    frac1 = frac0 + (s1 - s0)
                    if frac1 > 1.0:
                        frac0 = 0.0
                        frac1 = min(1.0, s1 - s0)
                    u_a = ru0 + (ru1 - ru0) * frac0
                    u_b = ru0 + (ru1 - ru0) * frac1
                    cuvs = ((u_a, rv1), (u_b, rv1), (u_b, rv0), (u_a, rv0)) if side == +1 else ((u_b, rv1), (u_a, rv1), (u_a, rv0), (u_b, rv0))
                    make_quad_tris(a0, a1, b1, b0, uv_rune, custom_uvs=cuvs, flip_diag=flip_d)
                else:
                    make_quad_tris(a0, a1, b1, b0, uv_dark if is_rune_strip else uvb, flip_diag=flip_d)

    # Flank armor plates + coplanar 24-gon recessed circular thruster sockets (mapped to ETCH_FLANK!)
    fu0, fu1, fv0, fv1 = uv_etch_flank
    cu0, cu1, cv0, cv1 = uv_etch_coffer

    divider_idx_list = [st_bay_slices[1][1], st_bay_slices[2][1], st_bay_slices[3][1], st_bay_slices[4][1]]
    divider_edges = {}
    for side in (+1, -1):
        for st_i in divider_idx_list:
            vt = verts_rail["flank_top"][side][st_i]
            vb = verts_rail["flank_bot"][side][st_i]
            chain = [vt]
            for k in range(1, N_BAY):
                chain.append(bm.verts.new(vt.co.lerp(vb.co, k / float(N_BAY))))
            chain.append(vb)
            divider_edges[(side, st_i)] = chain

    def build_thruster_socket_plate(side: int, st_start: int, st_end: int, thr_spec: dict):
        top_v = [verts_rail["flank_top"][side][i] for i in range(st_start, st_end + 1)]
        aft_v = divider_edges[(side, st_end)]
        bot_v = [verts_rail["flank_bot"][side][i] for i in range(st_end, st_start - 1, -1)]
        fore_v = list(reversed(divider_edges[(side, st_start)]))
        perim = top_v[:-1] + aft_v[:-1] + bot_v[:-1] + fore_v[:-1]

        c_base = thr_spec["center"]
        n_base = thr_spec["normal"]
        c_pt = Vector((c_base.x * side, c_base.y, c_base.z))
        n_out = Vector((n_base.x * side, n_base.y, n_base.z)).normalized()
        r_p = thr_spec["r_pocket"]

        area_acc = Vector((0.0, 0.0, 0.0))
        for k in range(len(perim)):
            area_acc += (perim[k].co - c_pt).cross(perim[(k + 1) % len(perim)].co - c_pt)
        if area_acc.dot(n_out) < 0:
            perim = list(reversed(perim))

        ring_outer, ring_chamf, ring_well_bot = [], [], []
        for vp in perim:
            d = vp.co - c_pt
            d_dir = (d - n_out * d.dot(n_out)).normalized()
            ring_outer.append(bm.verts.new(c_pt + d_dir * r_p))
            ring_chamf.append(bm.verts.new(c_pt + d_dir * (r_p * 0.945) - n_out * 0.0032))
            ring_well_bot.append(bm.verts.new(c_pt + d_dir * (r_p * 0.900) - n_out * 0.0175))
        v_well_cap = bm.verts.new(c_pt - n_out * 0.0180)

        u_tan = Vector((0.0, 1.0, 0.0))
        u_tan = (u_tan - n_out * u_tan.dot(n_out)).normalized()
        v_tan = n_out.cross(u_tan).normalized()
        if v_tan.z < 0:
            v_tan = -v_tan

        def flank_uv_at(co: Vector):
            d = co - c_pt
            uu = clamp(0.5 + d.dot(u_tan) / 0.21, 0.03, 0.97)
            vv = clamp(0.5 + d.dot(v_tan) / 0.105, 0.03, 0.97)
            return (fu0 + (fu1 - fu0) * uu, fv0 + (fv1 - fv0) * vv)

        m = len(perim)
        for k in range(m):
            kn = (k + 1) % m
            cuvs = (
                flank_uv_at(perim[k].co),
                flank_uv_at(perim[kn].co),
                flank_uv_at(ring_outer[kn].co),
                flank_uv_at(ring_outer[k].co),
            )
            make_quad_tris(perim[k], perim[kn], ring_outer[kn], ring_outer[k], uv_etch_flank, custom_uvs=cuvs)
            make_quad_tris(ring_outer[k], ring_outer[kn], ring_chamf[kn], ring_chamf[k], uv_pewter)
            make_quad_tris(ring_chamf[k], ring_chamf[kn], ring_well_bot[kn], ring_well_bot[k], uv_etch_deep)
            make_tri(ring_well_bot[k], ring_well_bot[kn], v_well_cap, uv_etch_deep)

    thr_list = arch["thrusters_pos_x"]
    for side in (+1, -1):
        flip_d = (side < 0)
        for b_idx, st_s, st_e in st_bay_slices:
            if b_idx in (1, 2, 3):
                build_thruster_socket_plate(side, st_s, st_e, thr_list[b_idx - 1])
            elif b_idx == 0:
                div_right = divider_edges[(side, st_e)]
                vt_left = verts_rail["flank_top"][side][st_s]
                vb_left = verts_rail["flank_bot"][side][st_s]
                if side == +1:
                    prow_stem_chain = [vt_left]
                    for k in range(1, N_BAY):
                        prow_stem_chain.append(bm.verts.new(vt_left.co.lerp(vb_left.co, k / float(N_BAY))))
                    prow_stem_chain.append(vb_left)
                    divider_edges[(0, "prow_stem")] = prow_stem_chain
                stem_chain = divider_edges[(0, "prow_stem")]

                vt_mid = verts_rail["flank_top"][side][st_s + 1]
                vb_mid = verts_rail["flank_bot"][side][st_s + 1]
                mid_chain = [vt_mid] + [bm.verts.new(vt_mid.co.lerp(vb_mid.co, k / float(N_BAY))) for k in range(1, N_BAY)] + [vb_mid]
                cols = [stem_chain, mid_chain, div_right]
                for ci in range(2):
                    ca, cb = cols[ci], cols[ci + 1]
                    for rj in range(N_BAY):
                        a0, a1, b1, b0 = ca[rj], cb[rj], cb[rj + 1], ca[rj + 1]
                        if side == -1:
                            a0, a1, b1, b0 = cb[rj], ca[rj], ca[rj + 1], cb[rj + 1]
                        # Map crisp etched coffer filigree onto the bow cheek recessed baseplate!
                        u0_c = cu0 + (cu1 - cu0) * (ci * 0.5)
                        u1_c = cu0 + (cu1 - cu0) * ((ci + 1) * 0.5)
                        v0_c = cv1 - (cv1 - cv0) * (rj / float(N_BAY))
                        v1_c = cv1 - (cv1 - cv0) * ((rj + 1) / float(N_BAY))
                        cuvs = ((u0_c, v0_c), (u1_c, v0_c), (u1_c, v1_c), (u0_c, v1_c)) if side == +1 else ((u1_c, v0_c), (u0_c, v0_c), (u0_c, v1_c), (u1_c, v1_c))
                        make_quad_tris(a0, a1, b1, b0, uv_etch_coffer, custom_uvs=cuvs, flip_diag=flip_d)
            elif b_idx == 4:
                div_left = divider_edges[(side, st_s)]
                vt_mid = verts_rail["flank_top"][side][st_s + 1]
                vb_mid = verts_rail["flank_bot"][side][st_s + 1]
                mid_chain = [vt_mid] + [bm.verts.new(vt_mid.co.lerp(vb_mid.co, k / float(N_BAY))) for k in range(1, N_BAY)] + [vb_mid]
                vt_r = verts_rail["flank_top"][side][st_e]
                vb_r = verts_rail["flank_bot"][side][st_e]
                right_chain = [vt_r] + [bm.verts.new(vt_r.co.lerp(vb_r.co, k / float(N_BAY))) for k in range(1, N_BAY)] + [vb_r]
                divider_edges[(side, st_e)] = right_chain
                cols = [div_left, mid_chain, right_chain]
                for ci in range(2):
                    ca, cb = cols[ci], cols[ci + 1]
                    for rj in range(N_BAY):
                        a0, a1, b1, b0 = ca[rj], cb[rj], cb[rj + 1], ca[rj + 1]
                        if side == -1:
                            a0, a1, b1, b0 = cb[rj], ca[rj], ca[rj + 1], cb[rj + 1]
                        u0_c = cu0 + (cu1 - cu0) * (ci * 0.5)
                        u1_c = cu0 + (cu1 - cu0) * ((ci + 1) * 0.5)
                        v0_c = cv1 - (cv1 - cv0) * (rj / float(N_BAY))
                        v1_c = cv1 - (cv1 - cv0) * ((rj + 1) / float(N_BAY))
                        cuvs = ((u0_c, v0_c), (u1_c, v0_c), (u1_c, v1_c), (u0_c, v1_c)) if side == +1 else ((u1_c, v0_c), (u0_c, v0_c), (u0_c, v1_c), (u1_c, v1_c))
                        make_quad_tris(a0, a1, b1, b0, uv_etch_coffer, custom_uvs=cuvs, flip_diag=flip_d)
            elif b_idx == 5:
                div_left = divider_edges[(side, st_s)]
                vt_r = verts_rail["flank_top"][side][st_e]
                vb_r = verts_rail["flank_bot"][side][st_e]
                if side == +1:
                    stern_chain = [vt_r] + [bm.verts.new(vt_r.co.lerp(vb_r.co, k / float(N_BAY))) for k in range(1, N_BAY)] + [vb_r]
                    divider_edges[(0, "stern_stem")] = stern_chain
                stern_chain = divider_edges[(0, "stern_stem")]
                for rj in range(N_BAY):
                    a0, a1, b1, b0 = div_left[rj], stern_chain[rj], stern_chain[rj + 1], div_left[rj + 1]
                    if side == -1:
                        a0, a1, b1, b0 = stern_chain[rj], div_left[rj], div_left[rj + 1], stern_chain[rj + 1]
                    make_quad_tris(a0, a1, b1, b0, uv_slate_d, flip_diag=flip_d)

    for side in (+1, -1):
        flip_d = (side < 0)
        for r_up, r_dn, uvb in (("flank_bot", "chine_bevel", uv_pewter), ("chine_bevel", "belly_mid", uv_slate_d)):
            va, vb = verts_rail[r_up][side], verts_rail[r_dn][side]
            for i in range(n_st - 1):
                a0, a1, b1, b0 = va[i], va[i + 1], vb[i + 1], vb[i]
                if side == -1:
                    a0, a1, b1, b0 = va[i + 1], va[i], vb[i], vb[i + 1]
                if a0 == b0 and a1 == b1:
                    continue
                elif a0 == b0:
                    make_tri(a0, a1, b1, uvb)
                elif a1 == b1:
                    make_tri(a0, a1, b0, uvb)
                else:
                    make_quad_tris(a0, a1, b1, b0, uvb, flip_diag=flip_d)

        va, vb = verts_rail["belly_mid"][side], verts_keel_center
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

    bmesh.ops.recalc_face_normals(bm, faces=new_faces)

    # =========================================================================
    # PASS 8 MONUMENTAL 3D SCULPTED RELIEF ASSEMBLIES (ALL 0 BOUNDARY EDGES!)
    # =========================================================================

    # -------------------------------------------------------------------------
    # RELIEF 1: HEAVY INTERLOCKING FACETED THRUSTER COWLING SHROUDS & HOODS
    #           Around all 6 side thruster pods (+7.5mm deep architectural bevels!)
    # -------------------------------------------------------------------------
    for thr in arch["thrusters_pos_x"]:
        c_base = thr["center"]
        n_base = thr["normal"]
        r_p = thr["r_pocket"]

        for side in (+1, -1):
            c_pt = Vector((c_base.x * side, c_base.y, c_base.z))
            n_out = Vector((n_base.x * side, n_base.y, n_base.z)).normalized()
            ref = Vector((0.0, 1.0, 0.0))
            u_vec = (ref - n_out * ref.dot(n_out)).normalized()
            v_vec = n_out.cross(u_vec).normalized()
            if v_vec.z < 0:
                v_vec = -v_vec

            # 1A) Heavy Chamfered Octagonal Armored Cowling Halo (R = 1.08*R_p .. 1.29*R_p, +7.2mm proud!)
            #     Stays 100% cleanly inside its flat flank bay between upper shelf & lower chine skirt!
            def oct_cowling_mod(th: float) -> float:
                a = abs(((th + math.pi / 8.0) % (math.pi / 4.0)) - math.pi / 8.0)
                oct_s = 0.96 + 0.055 / max(math.cos(a), 0.90)
                horiz_boost = 1.0 + 0.065 * (math.cos(th) ** 2)
                return oct_s * horiz_boost

            cowling_profile = [
                (r_p * 1.29, -0.0055),  # 0: buried outer base inside flank plate
                (r_p * 1.27, +0.0022),  # 1: crisp outer armor step vertical wall
                (r_p * 1.21, +0.0070),  # 2: bold outer beveled pewter armor ridge
                (r_p * 1.14, +0.0070),  # 3: flat sculpted slate cowling crown
                (r_p * 1.10, +0.0042),  # 4: inner chamfer lip dropping into dark etched moat
                (r_p * 1.08, -0.0035),  # 5: deep dark etched moat backwall (frames thruster bezel!)
                (r_p * 1.18, -0.0055),  # 6: buried inner seat
            ]
            cowling_uvs = [
                uv_etch_deep, # 0->1 sharp dark base crease
                uv_pewter,    # 1->2 bold outer bevel highlight
                uv_slate_hi,  # 2->3 main sculpted cowling armor crown
                uv_silver,    # 3->4 razor-sharp inner catch-light chamfer
                uv_etch_deep, # 4->5 deep dark moat around thruster pod
                uv_dark,      # 5->6 buried inner
                uv_dark,      # 6->0 buried base
            ]
            new_faces.extend(
                add_closed_revolved_profile_frame(
                    bm, uv_layer, n_seg=16,
                    profile_rs=cowling_profile, profile_uvs=cowling_uvs,
                    center=c_pt, u_vec=u_vec, v_vec=v_vec, n_vec=n_out,
                    phase_rad=math.pi / 16.0,
                    r_mod_fn=oct_cowling_mod,
                )
            )

            # 1B) Sculpted Upper & Lower Heavy Armored Cowling Brow Hoods (+8.8mm proud!)
            #     Sleekly bounded within 1.28*R_p so zero protrusion over lower chine skirt!
            for hood_sign in (+1.0, -1.0):
                secs = []
                ang_span = 48.0
                n_h = 7
                for k in range(n_h):
                    t = k / float(n_h - 1)
                    ang_deg = (90.0 if hood_sign > 0 else 270.0) + (t - 0.5) * 2.0 * ang_span
                    th = math.radians(ang_deg)
                    r_dir = u_vec * math.cos(th) + v_vec * math.sin(th)
                    taper = math.sin(math.pi * t)
                    r_in_h = r_p * 1.12
                    r_out_h = r_p * (1.24 + 0.055 * taper)
                    s_top = 0.0052 + 0.0036 * taper
                    s_mid = 0.0028 + 0.0018 * taper
                    s_bot = -0.0040
                    rm = 0.5 * (r_in_h + r_out_h)
                    q0 = c_pt + r_dir * r_out_h + n_out * s_bot
                    q1 = c_pt + r_dir * r_out_h + n_out * s_mid
                    q2 = c_pt + r_dir * (rm + 0.0022) + n_out * s_top
                    q3 = c_pt + r_dir * (rm - 0.0022) + n_out * s_top
                    q4 = c_pt + r_dir * r_in_h + n_out * s_mid
                    q5 = c_pt + r_dir * r_in_h + n_out * s_bot
                    secs.append([(q.x, q.y, q.z) for q in (q0, q1, q2, q3, q4, q5)])
                new_faces.extend(
                    add_closed_section_solid(
                        bm, uv_layer, secs,
                        [uv_dark, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark],
                        uv_pewter, uv_pewter,
                    )
                )

    # -------------------------------------------------------------------------
    # RELIEF 2: CONTINUOUS HORIZONTAL PROPULSION MANIFOLD BELT LINKING ALL 3 THRUSTERS!
    #           (`涡轮周围把它连接起来的纹理`)
    #           Twin Heavy Beveled Armor Rails (+8.5mm proud!) framing a Deep Etched Dark-Gunmetal
    #           Conduit Channel + Rhythmic Etched Rib Baffles + Subtle Cyan Conduit Seam, sweeping
    #           continuously from Bow Shoulder -> Front -> Mid -> Aft -> Stern!
    # -------------------------------------------------------------------------
    def sweep_flank_rail(
        y_z_list: list[tuple[float, float, float, float, float]],
        side: int,
        edge_uvs: list[tuple],
        cap_uv: tuple,
        strip_overrides: dict | None = None,
    ):
        """Sweep a 6-point chamfered solid seamlessly along exact hull flank surface (eval_flank_surface).
        y_z_list entries: (y, z, h_out, hw_base, hw_crest)."""
        pts_n = [eval_flank_surface(arch, y, z, side) for y, z, _, _, _ in y_z_list]
        secs = []
        for k, ((p, n_out), (_, _, h_out, hw_b, hw_c)) in enumerate(zip(pts_n, y_z_list)):
            if k == 0:
                tang = (pts_n[1][0] - pts_n[0][0]).normalized()
            elif k == len(pts_n) - 1:
                tang = (pts_n[-1][0] - pts_n[-2][0]).normalized()
            else:
                tang = (pts_n[k + 1][0] - pts_n[k - 1][0]).normalized()
            # Binormal points vertically up-slope along the hull flank!
            bn = n_out.cross(tang).normalized()
            if bn.z < 0:
                bn = -bn
            h_in = -0.0065
            h_mid = h_out * 0.48
            q0 = p + n_out * h_in + bn * (+hw_b)
            q1 = p + n_out * h_mid + bn * (+hw_b)
            q2 = p + n_out * h_out + bn * (+hw_c)
            q3 = p + n_out * h_out + bn * (-hw_c)
            q4 = p + n_out * h_mid + bn * (-hw_b)
            q5 = p + n_out * h_in + bn * (-hw_b)
            secs.append([(q.x, q.y, q.z) for q in (q0, q1, q2, q3, q4, q5)])
        return add_closed_section_solid(bm, uv_layer, secs, edge_uvs, cap_uv, cap_uv, strip_overrides)

    # Exact thruster centerline heights & inter-pod bridge spans (stopping cleanly INSIDE each cowling!)
    C_f, C_m, C_a = arch["thrusters_pos_x"][0]["center"], arch["thrusters_pos_x"][1]["center"], arch["thrusters_pos_x"][2]["center"]
    y_fm_chine = 0.5 * (arch["flank_top"][2].y + arch["flank_bot"][2].y)  # ~ -0.092
    y_ma_chine = 0.5 * (arch["flank_top"][3].y + arch["flank_bot"][3].y)  # ~ +0.050

    # 3 Interlocking Horizontal Manifold Bridge Segments per side:
    #   Bridge A (Fore-Mid): Front Cowling aft edge (Y=-0.168) -> Mid Chine (Y=-0.092) -> Mid Cowling fore edge (Y=-0.072)
    #   Bridge B (Mid-Aft):  Mid Cowling aft edge (Y=+0.028)   -> Aft Chine (Y=+0.050) -> Aft Cowling fore edge (Y=+0.148)
    #   Bridge C (Bow-Front shoulder): Bow Gold Arc meet (Y=-0.298) -> Front Cowling fore edge (Y=-0.262)
    #   Bridge D (Aft-Stern shoulder): Aft Cowling aft edge (Y=+0.242) -> Stern Bevel (Y=+0.365)
    manifold_bridges = [
        # (name, [(y, z_center), ...], has_baffles)
        ("fore_mid", [
            (-0.176, 0.1328),
            (-0.140, 0.1298),
            (y_fm_chine, 0.1268),
            (-0.064, 0.1248),
        ], True),
        ("mid_aft", [
            (+0.020, 0.1252),
            (y_ma_chine, 0.1274),
            (+0.100, 0.1310),
            (+0.155, 0.1342),
        ], True),
        ("bow_front", [
            (-0.305, 0.1325),
            (-0.285, 0.1335),
            (-0.256, 0.1345),
        ], False),
        ("aft_stern", [
            (+0.236, 0.1355),
            (+0.300, 0.1365),
            (+0.365, 0.1380),
        ], False),
    ]

    for side in (+1, -1):
        for bname, spine_yz, has_baffles in manifold_bridges:
            # 2A) Recessed Dark-Gunmetal Conduit Bed (deep etched background channel between twin rails!)
            bed_pts = [(y, z, 0.0022, 0.0175, 0.0145) for y, z in spine_yz]
            new_faces.extend(
                sweep_flank_rail(
                    bed_pts, side,
                    [uv_etch_deep, uv_etch_deep, uv_etch_deep, uv_etch_deep, uv_etch_deep, uv_dark],
                    uv_etch_deep,
                )
            )

            # 2B) Twin Heavy Proud Beveled Armor Manifold Rails (Upper & Lower framing the dark conduit!)
            for r_sign in (+1.0, -1.0):
                rail_pts = []
                for idx_p, (y, z) in enumerate(spine_yz):
                    is_outer_end = (bname == "bow_front" and idx_p == 0) or (bname == "aft_stern" and idx_p == len(spine_yz) - 1)
                    h_o = 0.0042 if is_outer_end else 0.0080
                    hwb = 0.0046 if is_outer_end else 0.0066
                    hwc = 0.0020 if is_outer_end else 0.0032
                    rail_pts.append((y, z + r_sign * 0.0145, h_o, hwb, hwc))
                new_faces.extend(
                    sweep_flank_rail(
                        rail_pts, side,
                        [uv_etch_deep, uv_pewter, uv_slate_hi, uv_silver, uv_etch_deep, uv_dark],
                        uv_pewter,
                    )
                )

            # 2C) Crisp Hairline Glowing Sapphire-Cyan Energy Conduit Bus nestled deep inside the manifold!
            if has_baffles:
                bus_pts = [(y, z, 0.0032, 0.0024, 0.0012) for y, z in spine_yz]
                new_faces.extend(
                    sweep_flank_rail(
                        bus_pts, side,
                        [uv_dark, uv_etch_deep, uv_cyan_s, uv_etch_deep, uv_dark, uv_dark],
                        uv_dark,
                    )
                )

                # 2D) Sculpted Transverse Armored Clamp Ribs & Engineered Stepped Center Coupling Lock!
                y_start, z_start = spine_yz[0]
                y_end, z_end = spine_yz[-1]
                n_ribs = 3 if bname == "fore_mid" else 4
                for rk in range(n_ribs):
                    tf = (rk + 0.5) / float(n_ribs)
                    yr = y_start + (y_end - y_start) * tf
                    zr = z_start + (z_end - z_start) * tf
                    is_center_clamp = (rk == n_ribs // 2)
                    p_mid, n_mid = eval_flank_surface(arch, yr, zr, side)
                    v_dir = Vector((0.0, 0.0, 1.0))
                    v_dir = (v_dir - n_mid * v_dir.dot(n_mid)).normalized()
                    t_dir = n_mid.cross(v_dir).normalized()
                    # Outer pewter/slate structural clamp rib locked cleanly flush with twin rails (s_v in [-0.017, +0.017])
                    secs_r = []
                    for s_v, h_o, hw_b, hw_c in (
                        (-0.017, 0.0058, 0.0044, 0.0020),
                        (-0.011, 0.0086 if is_center_clamp else 0.0066, 0.0062 if is_center_clamp else 0.0040, 0.0032 if is_center_clamp else 0.0018),
                        (+0.011, 0.0086 if is_center_clamp else 0.0066, 0.0062 if is_center_clamp else 0.0040, 0.0032 if is_center_clamp else 0.0018),
                        (+0.017, 0.0058, 0.0044, 0.0020),
                    ):
                        p_s, n_s = eval_flank_surface(arch, yr, zr + s_v * 0.85, side)
                        h_in = -0.0040
                        h_m = h_o * 0.45
                        secs_r.append([
                            tuple(p_s + n_s * h_in + t_dir * (+hw_b)),
                            tuple(p_s + n_s * h_m + t_dir * (+hw_b)),
                            tuple(p_s + n_s * h_o + t_dir * (+hw_c)),
                            tuple(p_s + n_s * h_o + t_dir * (-hw_c)),
                            tuple(p_s + n_s * h_m + t_dir * (-hw_b)),
                            tuple(p_s + n_s * h_in + t_dir * (-hw_b)),
                        ])
                    e_uvs = [uv_etch_deep, uv_pewter, uv_silver if not is_center_clamp else uv_slate_hi, uv_pewter, uv_etch_deep, uv_dark]
                    new_faces.extend(add_closed_section_solid(bm, uv_layer, secs_r, e_uvs, uv_pewter, uv_pewter))

                    # On center coupling clamp: crisp nested champagne-gold diamond/lozenge lock key!
                    if is_center_clamp:
                        gold_diamond = [
                            p_mid + v_dir * (+0.0075),
                            p_mid + t_dir * (+0.0050),
                            p_mid + v_dir * (-0.0075),
                            p_mid + t_dir * (-0.0050),
                        ]
                        new_faces.extend(
                            add_extruded_beveled_plate(
                                bm, uv_layer, gold_diamond, n_mid,
                                s_in=0.0045, s_mid=0.0086, s_out=0.0098,
                                chamfer_inset=0.0014,
                                uv_face=uv_gold, uv_bevel=uv_gold_hi, uv_side=uv_gold_d, uv_back=uv_dark,
                            )
                        )

        # 2E) Continuous Stepped Upper Armor Shelf Rail (running along Z=0.165 right under the brow soffit!)
        #     Creates a crisp deep etched recessed band above all 3 thrusters linking the whole upper flank!
        upper_shelf_pts = [
            (-0.425, 0.1665, 0.0038, 0.0042, 0.0020),
            (-0.296, 0.1665, 0.0062, 0.0056, 0.0028),
            (-0.215, 0.1665, 0.0058, 0.0052, 0.0026),
            (y_fm_chine, 0.1665, 0.0068, 0.0060, 0.0030),
            (-0.021, 0.1665, 0.0056, 0.0052, 0.0026),
            (y_ma_chine, 0.1665, 0.0068, 0.0060, 0.0030),
            (+0.195, 0.1665, 0.0058, 0.0052, 0.0026),
            (+0.308, 0.1665, 0.0062, 0.0056, 0.0028),
            (+0.415, 0.1665, 0.0038, 0.0042, 0.0020),
        ]
        new_faces.extend(
            sweep_flank_rail(
                upper_shelf_pts, side,
                [uv_etch_deep, uv_pewter, uv_slate_hi, uv_silver, uv_etch_deep, uv_dark],
                uv_pewter,
            )
        )

        # 2F) Continuous Heavy Stepped Lower Chine Armor Bumper Skirt (running along the lower hull chine!)
        #     Anchors the bottom of the 3 thruster bays into ONE unified armored dreadnought belt!
        lower_skirt_pts = [
            (-0.335, 0.0910, 0.0038, 0.0045, 0.0020),
            (-0.282, 0.0920, 0.0066, 0.0062, 0.0030),
            (-0.215, 0.0890, 0.0058, 0.0054, 0.0026),
            (y_fm_chine, 0.0845, 0.0072, 0.0066, 0.0032),
            (-0.021, 0.0840, 0.0056, 0.0054, 0.0026),
            (y_ma_chine, 0.0845, 0.0072, 0.0066, 0.0032),
            (+0.195, 0.0920, 0.0058, 0.0054, 0.0026),
            (+0.292, 0.0955, 0.0066, 0.0060, 0.0028),
            (+0.405, 0.1125, 0.0038, 0.0044, 0.0018),
        ]
        new_faces.extend(
            sweep_flank_rail(
                lower_skirt_pts, side,
                [uv_etch_deep, uv_silver, uv_slate_hi, uv_pewter, uv_etch_deep, uv_dark],
                uv_pewter,
            )
        )

        # 2G) Subtle Structural Inter-Bay Gusset Brackets at the upper/lower corners of Front-Mid & Mid-Aft chines
        #     (Notice: they STOP cleanly at the horizontal manifold rails so the horizontal propulsion belt
        #     stays dominant and unbroken — NO vertical bars cutting across the thruster belt!)
        for ch_idx in (1, 2, 3, 4):
            pt_t = arch["flank_top"][ch_idx]
            pt_b = arch["flank_bot"][ch_idx]
            for seg_t0, seg_t1 in ((0.02, 0.28), (0.72, 0.98)):
                pa_y = pt_t.y + (pt_b.y - pt_t.y) * seg_t0
                pa_z = pt_t.z + (pt_b.z - pt_t.z) * seg_t0
                pb_y = pt_t.y + (pt_b.y - pt_t.y) * seg_t1
                pb_z = pt_t.z + (pt_b.z - pt_t.z) * seg_t1
                pa_s, na_s = eval_flank_surface(arch, pa_y, pa_z, side)
                pb_s, nb_s = eval_flank_surface(arch, pb_y, pb_z, side)
                n_r = (na_s + nb_s).normalized()
                tang = (pb_s - pa_s).normalized()
                bn = n_r.cross(tang).normalized()
                secs_g = []
                for t_g, h_o, hwb, hwc in (
                    (0.0, 0.0020, 0.0048, 0.0018),
                    (0.25, 0.0056, 0.0062, 0.0028),
                    (0.75, 0.0056, 0.0062, 0.0028),
                    (1.0, 0.0020, 0.0048, 0.0018),
                ):
                    p = pa_s.lerp(pb_s, t_g)
                    q0 = p - n_r * 0.0045 + bn * (+hwb)
                    q1 = p + n_r * (h_o * 0.45) + bn * (+hwb)
                    q2 = p + n_r * h_o + bn * (+hwc)
                    q3 = p + n_r * h_o + bn * (-hwc)
                    q4 = p + n_r * (h_o * 0.45) + bn * (-hwb)
                    q5 = p - n_r * 0.0045 + bn * (-hwb)
                    secs_g.append([(q.x, q.y, q.z) for q in (q0, q1, q2, q3, q4, q5)])
                new_faces.extend(
                    add_closed_section_solid(
                        bm, uv_layer, secs_g,
                        [uv_etch_deep, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark],
                        uv_pewter, uv_pewter,
                    )
                )

    # -------------------------------------------------------------------------
    # RELIEF 3: MONUMENTAL LAYERED BOW FLANK RELIEF (`舰首深切浮雕/蚀刻凹雕`)!
    #           1) Stepped Raised Upper Bow Armor Plate (casts deep shadow moat above gold arc!)
    #           2) Bold Sculpted Champagne-Gold Beveled Bow Trim Arc (+7.5mm proud!)
    #           3) Recessed Etched Shadow Moat + Swept Nested Inner Bow Armor Strake
    #           4) 3 Crisp Angular Radial Etched Bulkhead Ribs fanning across the bow cheek coffer
    #           5) Stepped Layered Prow Cutwater Ramming Blade & Sculpted Chin Fang!
    # -------------------------------------------------------------------------
    p_bow_c, n_bow_pos = arch["planes"]["bow"]
    p_bf_top = arch["flank_top"][1]
    p_bf_bot = arch["flank_bot"][1]
    p_prow_t = arch["flank_top"][0]
    p_prow_c = arch["flank_bot"][0]

    def bow_pt(y: float, z: float, side: int) -> Vector:
        return Vector((max(0.002, plane_x(p_bow_c, n_bow_pos, y, z)) * side, y, z))

    for side in (+1, -1):
        n_b = Vector((n_bow_pos.x * side, n_bow_pos.y, n_bow_pos.z)).normalized()

        # 3A) Raised Stepped Upper Bow Armor Shoulder Plate (above the gold bow trim arc!)
        #     Leaves a crisp 6mm deep dark-gunmetal shadow moat parallel right above the gold arc!
        upper_bow_poly = [
            bow_pt(-0.415, 0.1695, side),
            bow_pt(-0.299, 0.1695, side),
            bow_pt(-0.290, 0.1180, side),
            bow_pt(-0.318, 0.1400, side),
            bow_pt(-0.362, 0.1575, side),
        ]
        new_faces.extend(
            add_extruded_beveled_plate(
                bm, uv_layer, upper_bow_poly, n_b,
                s_in=-0.0045, s_mid=0.0026, s_out=0.0064,
                chamfer_inset=0.0038,
                uv_face=uv_slate_hi, uv_bevel=uv_pewter, uv_side=uv_etch_deep, uv_back=uv_dark,
                planar_uv_rect=uv_etch_flank,
            )
        )

        # 3B) Bold Sculpted Champagne-Gold Beveled Bow Trim Arc (+7.5mm proud!)
        #     Anchored into upper brow corner (t=0) and sweeping down into lower bow-front manifold (t=1)!
        n_arc = 15
        arc_pts = []
        for k in range(n_arc):
            t = k / float(n_arc - 1)
            y_k = -0.448 + (p_bf_bot.y + 0.004 - (-0.448)) * t
            z_k = 0.1765 - (0.1765 - (p_bf_bot.z + 0.001)) * (t ** 1.62)
            arc_pts.append(bow_pt(y_k, z_k, side))

        # Deep etched dark shadow collar right beneath the gold bow trim arc (makes the gold arc pop!)
        secs_moat = []
        secs_gold = []
        for k in range(n_arc):
            p = arc_pts[k]
            tang = (arc_pts[1] - arc_pts[0]).normalized() if k == 0 else (
                (arc_pts[-1] - arc_pts[-2]).normalized() if k == n_arc - 1 else (arc_pts[k + 1] - arc_pts[k - 1]).normalized()
            )
            bn = n_b.cross(tang).normalized()
            if bn.z < 0:
                bn = -bn
            t = k / float(n_arc - 1)
            w_s = 0.58 + 0.58 * math.sin(math.pi * t)

            # Dark recessed mounting bezel framing the gold bar (tapers cleanly to 0 at both ends!)
            end_fade = math.sin(math.pi * t)
            hw_m = (0.0050 + 0.0068 * end_fade) * w_s
            h_m_top = 0.0004 + 0.0024 * end_fade
            secs_moat.append([
                tuple(p - n_b * 0.0055 + bn * (+hw_m)),
                tuple(p + n_b * (h_m_top * 0.6) + bn * (+hw_m)),
                tuple(p + n_b * h_m_top + bn * (+hw_m * 0.80)),
                tuple(p + n_b * h_m_top + bn * (-hw_m * 0.80)),
                tuple(p + n_b * (h_m_top * 0.6) + bn * (-hw_m)),
                tuple(p - n_b * 0.0055 + bn * (-hw_m)),
            ])

            # Bold proud 3-facet champagne-gold arc!
            hw_b = 0.0086 * w_s
            hw_t = 0.0046 * w_s
            h_o = 0.0074 * (0.28 + 0.72 * end_fade)
            h_in = -0.0050
            secs_gold.append([
                tuple(p + n_b * h_in + bn * (+hw_b)),
                tuple(p + n_b * (h_o * 0.48) + bn * (+hw_b)),
                tuple(p + n_b * h_o + bn * (+hw_t)),
                tuple(p + n_b * h_o + bn * (-hw_t)),
                tuple(p + n_b * (h_o * 0.48) + bn * (-hw_b)),
                tuple(p + n_b * h_in + bn * (-hw_b)),
            ])
        new_faces.extend(add_closed_section_solid(bm, uv_layer, secs_moat, [uv_etch_deep] * 6, uv_etch_deep, uv_etch_deep))
        new_faces.extend(
            add_closed_section_solid(
                bm, uv_layer, secs_gold,
                [uv_gold_d, uv_gold_hi, uv_gold, uv_gold_hi, uv_gold_d, uv_dark],
                uv_gold_d, uv_gold_d,
            )
        )

        # 3C) Nested Swept Inner Bow Armor Strake & Recessed Coffer Plate (inside/below the gold arc!)
        #     Echoes P6 Clay's monumental double-curved prow relief with 100% razor-clean CAD facets!
        n_in = 11
        in_pts = []
        for k in range(n_in):
            t = k / float(n_in - 1)
            y_k = -0.436 + (-0.312 - (-0.436)) * t
            z_k = 0.1510 - (0.1510 - 0.0910) * (t ** 1.48)
            in_pts.append(bow_pt(y_k, z_k, side))
        secs_in = []
        for k in range(n_in):
            p = in_pts[k]
            tang = (in_pts[1] - in_pts[0]).normalized() if k == 0 else (
                (in_pts[-1] - in_pts[-2]).normalized() if k == n_in - 1 else (in_pts[k + 1] - in_pts[k - 1]).normalized()
            )
            bn = n_b.cross(tang).normalized()
            if bn.z < 0:
                bn = -bn
            t = k / float(n_in - 1)
            w_s = 0.55 + 0.55 * math.sin(math.pi * t)
            hw_b = 0.0064 * w_s
            hw_t = 0.0028 * w_s
            h_o = 0.0058 * (0.30 + 0.70 * math.sin(math.pi * t))
            secs_in.append([
                tuple(p - n_b * 0.0050 + bn * (+hw_b)),
                tuple(p + n_b * (h_o * 0.45) + bn * (+hw_b)),
                tuple(p + n_b * h_o + bn * (+hw_t)),
                tuple(p + n_b * h_o + bn * (-hw_t)),
                tuple(p + n_b * (h_o * 0.45) + bn * (-hw_b)),
                tuple(p - n_b * 0.0050 + bn * (-hw_b)),
            ])
        new_faces.extend(
            add_closed_section_solid(
                bm, uv_layer, secs_in,
                [uv_etch_deep, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark],
                uv_pewter, uv_pewter,
            )
        )

        # 3D) Sculpted Stepped Lower Bow Cheek Armor Panel (between inner strake & sharp prow stem!)
        low_bow_poly = [
            bow_pt(-0.422, 0.1380, side),
            bow_pt(-0.368, 0.1235, side),
            bow_pt(-0.330, 0.0955, side),
            bow_pt(-0.356, 0.0920, side),
            bow_pt(-0.398, 0.1185, side),
        ]
        new_faces.extend(
            add_extruded_beveled_plate(
                bm, uv_layer, low_bow_poly, n_b,
                s_in=-0.0045, s_mid=0.0022, s_out=0.0052,
                chamfer_inset=0.0032,
                uv_face=uv_slate, uv_bevel=uv_pewter, uv_side=uv_etch_deep, uv_back=uv_dark,
                planar_uv_rect=uv_etch_coffer,
            )
        )

        # 3E) 3 Crisp Radial Etched Bow Bulkhead Struts terminating FLUSH from prow stem into inner curved strake
        #     (keeps the deep dark shadow moat between gold arc and inner strake 100% razor-clean & unbroken!)
        bow_ribs = [
            ((-0.432, 0.147), (-0.408, 0.145)),
            ((-0.400, 0.122), (-0.372, 0.130)),
            ((-0.368, 0.097), (-0.336, 0.109)),
        ]
        for (ya, za), (yb, zb) in bow_ribs:
            pa = bow_pt(ya, za, side)
            pb = bow_pt(yb, zb, side)
            tang = (pb - pa).normalized()
            bn = n_b.cross(tang).normalized()
            secs_br = []
            for t_r, h_o, hwb, hwc in (
                (0.0, 0.0024, 0.0036, 0.0014),
                (0.25, 0.0048, 0.0044, 0.0018),
                (0.75, 0.0048, 0.0044, 0.0018),
                (1.0, 0.0024, 0.0036, 0.0014),
            ):
                p = pa.lerp(pb, t_r)
                secs_br.append([
                    tuple(p - n_b * 0.0040 + bn * (+hwb)),
                    tuple(p + n_b * (h_o * 0.45) + bn * (+hwb)),
                    tuple(p + n_b * h_o + bn * (+hwc)),
                    tuple(p + n_b * h_o + bn * (-hwc)),
                    tuple(p + n_b * (h_o * 0.45) + bn * (-hwb)),
                    tuple(p - n_b * 0.0040 + bn * (-hwb)),
                ])
            new_faces.extend(
                add_closed_section_solid(
                    bm, uv_layer, secs_br,
                    [uv_etch_deep, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark],
                    uv_pewter, uv_pewter,
                )
            )

    # -------------------------------------------------------------------------
    # RELIEF 4: SCULPTED STERN FLANK ARMOR RELIEF & AFT GOLD/PEWTER ACCENT!
    # -------------------------------------------------------------------------
    p_st_c, n_st_pos = arch["planes"]["stern"]
    for side in (+1, -1):
        n_s = Vector((n_st_pos.x * side, n_st_pos.y, n_st_pos.z)).normalized()

        def st_pt(y: float, z: float) -> Vector:
            return Vector((max(0.008, plane_x(p_st_c, n_st_pos, y, z)) * side, y, z))

        # Raised beveled stern flank armor coffer plate
        stern_poly = [
            st_pt(+0.314, 0.1635),
            st_pt(+0.408, 0.1635),
            st_pt(+0.398, 0.1190),
            st_pt(+0.306, 0.1040),
        ]
        new_faces.extend(
            add_extruded_beveled_plate(
                bm, uv_layer, stern_poly, n_s,
                s_in=-0.0045, s_mid=0.0022, s_out=0.0052,
                chamfer_inset=0.0036,
                uv_face=uv_slate, uv_bevel=uv_pewter, uv_side=uv_etch_deep, uv_back=uv_dark,
                planar_uv_rect=uv_etch_coffer,
            )
        )

        # Swept champagne-gold stern corner accent trim bar (echoes the bow trim arc!)
        st_arc_pts = [
            st_pt(+0.320, 0.1080),
            st_pt(+0.358, 0.1280),
            st_pt(+0.392, 0.1480),
            st_pt(+0.414, 0.1660),
        ]
        secs_sa = []
        for k, p in enumerate(st_arc_pts):
            tang = (st_arc_pts[1] - st_arc_pts[0]).normalized() if k == 0 else (
                (st_arc_pts[-1] - st_arc_pts[-2]).normalized() if k == len(st_arc_pts) - 1 else (st_arc_pts[k + 1] - st_arc_pts[k - 1]).normalized()
            )
            bn = n_s.cross(tang).normalized()
            if bn.z < 0:
                bn = -bn
            t = k / float(len(st_arc_pts) - 1)
            w_s = 0.55 + 0.50 * math.sin(math.pi * t)
            h_o = 0.0064 * (0.45 + 0.55 * math.sin(math.pi * t))
            hwb, hwt = 0.0062 * w_s, 0.0030 * w_s
            secs_sa.append([
                tuple(p - n_s * 0.0045 + bn * (+hwb)),
                tuple(p + n_s * (h_o * 0.45) + bn * (+hwb)),
                tuple(p + n_s * h_o + bn * (+hwt)),
                tuple(p + n_s * h_o + bn * (-hwt)),
                tuple(p + n_s * (h_o * 0.45) + bn * (-hwb)),
                tuple(p - n_s * 0.0045 + bn * (-hwb)),
            ])
        new_faces.extend(
            add_closed_section_solid(
                bm, uv_layer, secs_sa,
                [uv_gold_d, uv_gold_hi, uv_gold, uv_gold_hi, uv_gold_d, uv_dark],
                uv_gold_d, uv_gold_d,
            )
        )

    # -------------------------------------------------------------------------
    # RELIEF 5: HEAVY LAYERED PROW RAMMING CUTWATER + MONUMENTAL KEEL BELLY RELIEF
    #           (4 Diagonal Thruster-to-Nozzle Conduits + Diamond Coffer Frames + Twin-Rail Spine!)
    # -------------------------------------------------------------------------
    def add_centerline_spine_bar(pts_yz: list[tuple[float, float, float, float, float]], uv_crest, uv_side):
        secs = []
        for y, zo, zi, hwb, hwc in pts_yz:
            zm = 0.62 * zo + 0.38 * zi
            secs.append([
                (+hwb * 0.85, y, zi),
                (+hwb,        y, zm),
                (+hwc,        y, zo),
                (-hwc,        y, zo),
                (-hwb,        y, zm),
                (-hwb * 0.85, y, zi),
            ])
        return add_closed_section_solid(bm, uv_layer, secs, [uv_side, uv_pewter, uv_crest, uv_pewter, uv_side, uv_dark], uv_pewter, uv_pewter)

    # 5A) Heavy Stepped Prow Cutwater Ramming Blade & Bold Chin Keel Fang -> Fore Keel Spine!
    prow_stem_pts = [
        (-0.482, 0.199, 0.208, 0.0052, 0.0016),
        (p_prow_t.y - 0.003, p_prow_t.z - 0.004, p_prow_t.z + 0.009, 0.0086, 0.0028),
        (0.5 * (p_prow_t.y + p_prow_c.y) - 0.005, 0.5 * (p_prow_t.z + p_prow_c.z) - 0.0055, 0.5 * (p_prow_t.z + p_prow_c.z) + 0.009, 0.0102, 0.0034),
        (p_prow_c.y - 0.005, p_prow_c.z - 0.0068, p_prow_c.z + 0.009, 0.0112, 0.0038),  # bold sculpted prow chin keel fang!
        (p_prow_c.y + 0.028, eval_p8_belly_z(0.0, p_prow_c.y + 0.028) - 0.0062, eval_p8_belly_z(0.0, p_prow_c.y + 0.028) + 0.009, 0.0118, 0.0042),
        (-0.210, eval_p8_belly_z(0.0, -0.210) - 0.0065, eval_p8_belly_z(0.0, -0.210) + 0.009, 0.0132, 0.0048),
        (-0.115, eval_p8_belly_z(0.0, -0.115) - 0.0065, eval_p8_belly_z(0.0, -0.115) + 0.009, 0.0148, 0.0054),
    ]
    new_faces.extend(add_centerline_spine_bar(prow_stem_pts, uv_silver, uv_etch_deep))

    # Heavy Aft Keel Spine Beam (matching bold fore keel spine!)
    aft_spine_pts = [
        (+0.100, eval_p8_belly_z(0.0, +0.100) - 0.0065, eval_p8_belly_z(0.0, +0.100) + 0.009, 0.0148, 0.0054),
        (+0.220, eval_p8_belly_z(0.0, +0.220) - 0.0062, eval_p8_belly_z(0.0, +0.220) + 0.009, 0.0130, 0.0046),
        (+0.340, eval_p8_belly_z(0.0, +0.340) - 0.0055, eval_p8_belly_z(0.0, +0.340) + 0.009, 0.0108, 0.0038),
        (+0.415, 0.108, 0.120, 0.0072, 0.0024),
    ]
    new_faces.extend(add_centerline_spine_bar(aft_spine_pts, uv_silver, uv_etch_deep))

    # 5B) Flanking Twin Keel Guard Strakes & Recessed Belly Armor Coffer Plates (Fore & Aft Belly!)
    def sweep_belly_rail(xy_list: list[tuple[float, float, float, float, float]], edge_uvs, cap_uv):
        """Sweep a beveled relief bar flush on the exact piecewise-planar keel belly envelope!
        xy_list: (x, y, h_out, hw_base, hw_crest)."""
        pts_n = []
        for x, y, _, _, _ in xy_list:
            zb, nb = eval_p8_belly_z_and_normal(x, y)
            pts_n.append((Vector((x, y, zb)), nb))
        secs = []
        for k, ((p, nb), (_, _, h_out, hwb, hwc)) in enumerate(zip(pts_n, xy_list)):
            tang = (pts_n[1][0] - pts_n[0][0]).normalized() if k == 0 else (
                (pts_n[-1][0] - pts_n[-2][0]).normalized() if k == len(pts_n) - 1 else (pts_n[k + 1][0] - pts_n[k - 1][0]).normalized()
            )
            bn = nb.cross(tang).normalized()
            h_in = -0.0060
            h_m = h_out * 0.45
            secs.append([
                tuple(p + nb * h_in + bn * (+hwb)),
                tuple(p + nb * h_m + bn * (+hwb)),
                tuple(p + nb * h_out + bn * (+hwc)),
                tuple(p + nb * h_out + bn * (-hwc)),
                tuple(p + nb * h_m + bn * (-hwb)),
                tuple(p + nb * h_in + bn * (-hwb)),
            ])
        return add_closed_section_solid(bm, uv_layer, secs, edge_uvs, cap_uv, cap_uv)

    for side in (+1, -1):
        # 5B-i) Fore & Aft Sculpted Raised Belly Armor Coffer Plates (flush on planar belly cheeks!)
        fore_belly_pts = [
            Vector((0.022 * side, -0.298, eval_p8_belly_z(0.022, -0.298))),
            Vector((0.068 * side, -0.218, eval_p8_belly_z(0.068, -0.218))),
            Vector((0.092 * side, -0.132, eval_p8_belly_z(0.092, -0.132))),
            Vector((0.026 * side, -0.155, eval_p8_belly_z(0.026, -0.155))),
        ]
        _, n_fb = eval_p8_belly_z_and_normal(0.052 * side, -0.200)
        new_faces.extend(
            add_extruded_beveled_plate(
                bm, uv_layer, fore_belly_pts, n_fb,
                s_in=-0.0050, s_mid=0.0020, s_out=0.0052,
                chamfer_inset=0.0038,
                uv_face=uv_slate, uv_bevel=uv_pewter, uv_side=uv_etch_deep, uv_back=uv_dark,
                planar_uv_rect=uv_etch_coffer,
            )
        )

        aft_belly_pts = [
            Vector((0.026 * side, +0.138, eval_p8_belly_z(0.026, +0.138))),
            Vector((0.094 * side, +0.118, eval_p8_belly_z(0.094, +0.118))),
            Vector((0.072 * side, +0.235, eval_p8_belly_z(0.072, +0.235))),
            Vector((0.022 * side, +0.345, eval_p8_belly_z(0.022, +0.345))),
        ]
        _, n_ab = eval_p8_belly_z_and_normal(0.054 * side, +0.205)
        new_faces.extend(
            add_extruded_beveled_plate(
                bm, uv_layer, aft_belly_pts, n_ab,
                s_in=-0.0050, s_mid=0.0020, s_out=0.0052,
                chamfer_inset=0.0038,
                uv_face=uv_slate, uv_bevel=uv_pewter, uv_side=uv_etch_deep, uv_back=uv_dark,
                planar_uv_rect=uv_etch_coffer,
            )
        )

        # 5B-ii) 2 Diagonal Swept Propulsion Transfer Conduits per side (4 total!)
        #        Terminate cleanly flush right INTO the lower flank chine bevel below Front & Aft
        #        thrusters (ZERO pokethrough into thruster rings!) while linking them to the 8-petal nozzle!
        diag_conduits = [
            # Fore diagonal: Nozzle fore-diag buttress -> lower chine right under Front Thruster!
            [(0.056 * side, -0.090), (0.072 * side, -0.130), (0.080 * side, -0.158)],
            # Aft diagonal: Nozzle aft-diag buttress -> lower chine right under Aft Thruster!
            [(0.056 * side, +0.070), (0.072 * side, +0.110), (0.082 * side, +0.138)],
        ]
        for pts_d in diag_conduits:
            p0_d, p1_d = Vector((pts_d[0][0], pts_d[0][1], 0.0)), Vector((pts_d[-1][0], pts_d[-1][1], 0.0))
            d_perp = Vector((-(p1_d.y - p0_d.y), p1_d.x - p0_d.x, 0.0)).normalized()
            bed_xy = [
                (x, y, 0.0022 if idx < 2 else 0.0002, 0.0108 if idx < 2 else 0.0075, 0.0088 if idx < 2 else 0.0055)
                for idx, (x, y) in enumerate(pts_d)
            ]
            new_faces.extend(sweep_belly_rail(bed_xy, [uv_etch_deep] * 6, uv_etch_deep))
            # Subtle glowing cyan energy strip inside each diagonal transfer conduit!
            cyan_d = [(x, y, 0.0032 if idx < 2 else 0.0005, 0.0020, 0.0010) for idx, (x, y) in enumerate(pts_d)]
            new_faces.extend(sweep_belly_rail(cyan_d, [uv_dark, uv_etch_deep, uv_cyan_s, uv_etch_deep, uv_dark, uv_dark], uv_dark))
            for sgn in (+1.0, -1.0):
                off = d_perp * (sgn * 0.0076)
                r_xy = [
                    (x + off.x, y + off.y, 0.0066 if idx < 2 else 0.0004, 0.0044 if idx < 2 else 0.0030, 0.0020 if idx < 2 else 0.0010)
                    for idx, (x, y) in enumerate(pts_d)
                ]
                new_faces.extend(
                    sweep_belly_rail(r_xy, [uv_etch_deep, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark], uv_pewter)
                )

        # 5B-iii) Upgraded Twin-Rail Transverse Transfer Conduit (Mid Thruster <-> Nozzle Cardinal Buttress!)
        trans_bed = [(ax * side, KEEL_YC, 0.0022, 0.0120, 0.0095) for ax in (0.070, 0.100, 0.122)]
        new_faces.extend(sweep_belly_rail(trans_bed, [uv_etch_deep] * 6, uv_etch_deep))
        trans_cyan = [(ax * side, KEEL_YC, 0.0032, 0.0024, 0.0012) for ax in (0.074, 0.098, 0.116)]
        new_faces.extend(sweep_belly_rail(trans_cyan, [uv_dark, uv_etch_deep, uv_cyan_s, uv_etch_deep, uv_dark, uv_dark], uv_dark))
        for sgn in (+1.0, -1.0):
            r_tr = [
                (0.070 * side, KEEL_YC + sgn * 0.0092, 0.0068, 0.0048, 0.0022),
                (0.098 * side, KEEL_YC + sgn * 0.0092, 0.0064, 0.0044, 0.0020),
                (0.116 * side, KEEL_YC + sgn * 0.0086, 0.0038, 0.0036, 0.0015),
                (0.124 * side, KEEL_YC + sgn * 0.0080, 0.0002, 0.0028, 0.0010),
            ]
            new_faces.extend(
                sweep_belly_rail(r_tr, [uv_etch_deep, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark], uv_pewter)
            )

    # -------------------------------------------------------------------------
    # RELIEF 6: SLEEK FLUSH UPPER SOFFIT ARCHITECTURAL BUTTRESS RIBS (aligned at chine & pod centers!)
    # -------------------------------------------------------------------------
    corbel_ys = [-0.296, -0.215, -0.092, +0.050, +0.195, +0.308]
    for side in (+1, -1):
        for yc_b in corbel_ys:
            xd = eval_deck_rim_x(yc_b)
            crest_tuck = 0.015 * math.exp(-((yc_b + 0.022) / 0.045) ** 2)
            x_brow = max(0.020, xd - 0.006 - crest_tuck * 0.9)
            p_f_top, n_f_top = eval_flank_surface(arch, yc_b, 0.1715, side)
            p_top_c = Vector((x_brow * side, yc_b, 0.1808))
            p_bot_c = p_f_top + n_f_top * 0.0025
            n_c = (n_f_top + Vector((side * 0.4, 0.0, -0.4))).normalized()
            t_y = Vector((0.0, 1.0, 0.0))
            secs_cb = []
            for frac, h_o, hwb, hwc in (
                (0.00, 0.0012, 0.0052, 0.0022),
                (0.40, 0.0028, 0.0056, 0.0024),
                (1.00, 0.0006, 0.0038, 0.0014),
            ):
                p = p_top_c.lerp(p_bot_c, frac)
                secs_cb.append([
                    tuple(p - n_c * 0.0060 + t_y * (+hwb)),
                    tuple(p + n_c * (h_o * 0.45) + t_y * (+hwb)),
                    tuple(p + n_c * h_o + t_y * (+hwc)),
                    tuple(p + n_c * h_o + t_y * (-hwc)),
                    tuple(p + n_c * (h_o * 0.45) + t_y * (-hwb)),
                    tuple(p - n_c * 0.0060 + t_y * (-hwb)),
                ])
            new_faces.extend(
                add_closed_section_solid(
                    bm, uv_layer, secs_cb,
                    [uv_etch_deep, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark],
                    uv_pewter, uv_pewter,
                )
            )

    # STRICT WATERTIGHT AUDIT ON ENTIRE BRAND-NEW CAD LOWER HULL + ALL RELIEF SUB-ASSEMBLIES!
    cad_face_set = {f for f in new_faces if f.is_valid}
    cad_verts = {v for f in cad_face_set for v in f.verts}
    cad_edges = {e for f in cad_face_set for e in f.edges}
    cad_bound = sum(1 for e in cad_edges if e.is_boundary)
    cad_nonman = sum(1 for e in cad_edges if len(e.link_faces) != 2)
    assert cad_bound == 0, f"Brand-new CAD lower hull + relief has boundary edges: {cad_bound}"
    assert cad_nonman == 0, f"Brand-new CAD lower hull + relief has non-manifold edges: {cad_nonman}"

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
    print("  Step 3B (Watertight CAD lower hull + monumental etched relief) stats:", json.dumps(stats))
    return stats


# =============================================================================
# STEP 3C: APPROVED 6 PRECISION CONCENTRIC SIDE THRUSTER PODS + HARMONIZED 8-PETAL NOZZLE
# =============================================================================
def build_unified_propulsion_engine(engine_obj, arch: dict, swatch_uvs: dict) -> dict:
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    uv_etch_deep = swatch_uvs["HULL_ETCH_DEEP"]
    uv_dark = swatch_uvs["HULL_DARK"]
    uv_slate_d = swatch_uvs["HULL_SLATE_DARK"]
    uv_slate = swatch_uvs["HULL_SLATE"]
    uv_slate_hi = swatch_uvs["HULL_SLATE_HI"]
    uv_pewter = swatch_uvs["HULL_PEWTER"]
    uv_silver = swatch_uvs["HULL_SILVER"]
    uv_cyan = swatch_uvs["CYAN_CORE"]
    uv_cyan_s = swatch_uvs["CYAN_SOFT"]

    new_faces = []

    # PART 1: 6 APPROVED PRECISION CONCENTRIC SIDE THRUSTER PODS
    for thr in arch["thrusters_pos_x"]:
        c_base = thr["center"]
        n_base = thr["normal"]
        r_p = thr["r_pocket"]

        for side in (+1, -1):
            c_pt = Vector((c_base.x * side, c_base.y, c_base.z))
            n_out = Vector((n_base.x * side, n_base.y, n_base.z)).normalized()
            ref = Vector((0.0, 1.0, 0.0))
            u_vec = (ref - n_out * ref.dot(n_out)).normalized()
            v_vec = n_out.cross(u_vec).normalized()

            bezel_profile = [
                (r_p * 1.13, -0.0025),
                (r_p * 1.12, +0.0018),
                (r_p * 1.03, +0.0046),
                (r_p * 0.91, +0.0046),
                (r_p * 0.85, +0.0012),
                (r_p * 0.82, -0.0068),
                (r_p * 0.72, -0.0095),
                (r_p * 0.72, -0.0155),
                (r_p * 0.96, -0.0155),
            ]
            bezel_uvs = [uv_slate, uv_pewter, uv_silver, uv_pewter, uv_etch_deep, uv_dark, uv_dark, uv_dark, uv_slate_d]
            new_faces.extend(
                add_closed_revolved_profile_frame(
                    bm, uv_layer, n_seg=24,
                    profile_rs=bezel_profile, profile_uvs=bezel_uvs,
                    center=c_pt, u_vec=u_vec, v_vec=v_vec, n_vec=n_out,
                    phase_rad=math.pi / 24.0,
                )
            )

            cyan_profile = [
                (r_p * 0.74, -0.0150),
                (r_p * 0.74, -0.0068),
                (r_p * 0.68, -0.0042),
                (r_p * 0.50, -0.0042),
                (r_p * 0.45, -0.0068),
                (r_p * 0.45, -0.0150),
            ]
            new_faces.extend(
                add_closed_revolved_profile_frame(
                    bm, uv_layer, n_seg=24,
                    profile_rs=cyan_profile, profile_uvs=[uv_cyan_s, uv_cyan, uv_cyan, uv_cyan, uv_cyan_s, uv_dark],
                    center=c_pt, u_vec=u_vec, v_vec=v_vec, n_vec=n_out,
                    phase_rad=math.pi / 24.0,
                )
            )

            hub_rings = [
                (r_p * 0.48, -0.0155),
                (r_p * 0.46, -0.0040),
                (r_p * 0.40, -0.0012),
                (r_p * 0.31, -0.0012),
                (r_p * 0.25, -0.0065),
                (r_p * 0.14, -0.0105),
            ]
            new_faces.extend(
                add_closed_loft_solid_frame(
                    bm, uv_layer, n_seg=16,
                    rings_rs=hub_rings,
                    strip_uvs=[uv_etch_deep, uv_pewter, uv_silver, uv_etch_deep, uv_dark],
                    top_uv=uv_dark, bot_uv=uv_cyan_s,
                    top_s=-0.0160, bot_s=-0.0112,
                    center=c_pt, u_vec=u_vec, v_vec=v_vec, n_vec=n_out,
                    phase_rad=math.pi / 16.0,
                )
            )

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
                    lug_secs.append([
                        tuple(p + n_out * s_in + t_dir * (+hw_b * 0.85)),
                        tuple(p + n_out * sm + t_dir * (+hw_b)),
                        tuple(p + n_out * s_out + t_dir * (+hw_c)),
                        tuple(p + n_out * s_out + t_dir * (-hw_c)),
                        tuple(p + n_out * sm + t_dir * (-hw_b)),
                        tuple(p + n_out * s_in + t_dir * (-hw_b * 0.85)),
                    ])
                new_faces.extend(
                    add_closed_section_solid(
                        bm, uv_layer, lug_secs,
                        [uv_slate_d, uv_pewter, uv_pewter, uv_pewter, uv_slate_d, uv_dark],
                        uv_pewter, uv_dark,
                    )
                )

    # PART 2: APPROVED STYLE-HARMONIZED 8-PETAL VECTORED-NOZZLE KEEL (`Z_min = 0.0000`)
    yc = KEEL_YC

    def oct_chamfer_scale(th: float) -> float:
        a = abs(((th + math.pi / 8.0) % (math.pi / 4.0)) - math.pi / 8.0)
        return 0.968 + 0.032 / max(math.cos(a), 0.90)

    n_cowl = 16
    cowl_stations = [
        (0.0520, 1.12, "abs",      0.0920),
        (0.1020, 1.34, "hull_off", +0.0110),
        (0.0980, 1.32, "hull_off", -0.0020),
        (0.0825, 1.22, "abs",      0.0620),
        (0.0750, 1.15, "abs",      0.0555),
        (0.0695, 1.12, "abs",      0.0538),
        (0.0695, 1.12, "abs",      0.0485),
        (0.0742, 1.13, "abs",      0.0470),
        (0.0715, 1.11, "abs",      0.0422),
        (0.0635, 1.08, "abs",      0.0405),
        (0.0520, 1.06, "abs",      0.0405),
    ]
    cowl_uvs = [
        uv_slate_d, uv_slate, uv_slate_hi, uv_pewter, uv_etch_deep, uv_etch_deep,
        uv_etch_deep, uv_silver, uv_pewter, uv_dark, uv_dark,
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
            z = (eval_p8_belly_z(x, y) + z_arg) if z_mode == "hull_off" else z_arg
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
            tris = ((rk[j], rkn[j], rkn[jn]), (rk[j], rkn[jn], rk[jn])) if mid_x >= 0.0 else ((rk[j], rkn[j], rk[jn]), (rkn[j], rkn[jn], rk[jn]))
            for tri in tris:
                f = bm.faces.new(tri)
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                cowl_faces.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=cowl_faces)
    new_faces.extend(cowl_faces)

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
        zh_outer = eval_p8_belly_z(p_outer.x, p_outer.y)
        w_scale = 1.16 if k in (2, 6) else (1.08 if k in (0, 4) else 0.96)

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
            secs.append([
                tuple(origin + u_rad * ri + u_tan * (+hwb * 0.85) + Vector((0, 0, zi))),
                tuple(origin + u_rad * rm_s + u_tan * (+hwb) + Vector((0, 0, zm_s))),
                tuple(origin + u_rad * ro + u_tan * (+hwr) + Vector((0, 0, zo))),
                tuple(origin + u_rad * ro + u_tan * (-hwr) + Vector((0, 0, zo))),
                tuple(origin + u_rad * rm_s + u_tan * (-hwb) + Vector((0, 0, zm_s))),
                tuple(origin + u_rad * ri + u_tan * (-hwb * 0.85) + Vector((0, 0, zi))),
            ])
        edge_uvs = [uv_slate, uv_pewter, uv_pewter, uv_pewter, uv_slate, uv_dark]
        new_faces.extend(
            add_closed_section_solid(bm, uv_layer, secs, edge_uvs, uv_slate, uv_dark, {(2, 2): uv_silver, (3, 2): uv_silver, (4, 2): uv_silver})
        )

    drum_profile = [
        (0.0550, 0.0560), (0.0550, 0.0410), (0.0485, 0.0385), (0.0485, 0.0315),
        (0.0505, 0.0300), (0.0380, 0.0175), (0.0275, 0.0085), (0.0225, 0.0080),
        (0.0195, 0.0115), (0.0185, 0.0185), (0.0155, 0.0225), (0.0155, 0.0295), (0.0380, 0.0560),
    ]
    drum_uvs = [uv_etch_deep, uv_etch_deep, uv_etch_deep, uv_pewter, uv_dark, uv_dark, uv_pewter, uv_silver, uv_pewter, uv_dark, uv_dark, uv_dark, uv_dark]
    n_drum = 24
    drum_grid = []
    for k in range(n_drum):
        th = math.pi / n_drum + (2.0 * math.pi * k) / n_drum
        ct, st = math.cos(th), math.sin(th)
        drum_grid.append([bm.verts.new(Vector((r * ct, yc + r * 1.05 * st, z))) for r, z in drum_profile])
    m_d = len(drum_profile)
    drum_faces = []
    for k in range(n_drum):
        kn = (k + 1) % n_drum
        rk, rkn = drum_grid[k], drum_grid[kn]
        for j in range(m_d):
            jn = (j + 1) % m_d
            uc, vc = uv_center(drum_uvs[j])
            mid_x = 0.25 * (rk[j].co.x + rkn[j].co.x + rkn[jn].co.x + rk[jn].co.x)
            tris = ((rk[j], rkn[j], rkn[jn]), (rk[j], rkn[jn], rk[jn])) if mid_x >= 0.0 else ((rk[j], rkn[j], rk[jn]), (rkn[j], rkn[jn], rk[jn]))
            for tri in tris:
                f = bm.faces.new(tri)
                f.smooth = True
                for l in f.loops:
                    l[uv_layer].uv = (uc, vc)
                drum_faces.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=drum_faces)
    new_faces.extend(drum_faces)

    for k in range(8):
        th = math.radians(k * 45.0)
        sy_petal = 1.08
        dir_r = Vector((math.cos(th), sy_petal * math.sin(th), 0.0)).normalized()
        dir_t = Vector((-dir_r.y, dir_r.x, 0.0))
        origin = Vector((0.0, yc, 0.0))
        r_ell_boost = math.hypot(math.cos(th), sy_petal * math.sin(th))
        stations = [
            (0.0490, 0.0615, 0.0495, 16.0, 12.2),
            (0.0422, 0.0665, 0.0490, 17.2, 13.0),
            (0.0290, 0.0535, 0.0405, 16.2, 12.0),
            (0.0125, 0.0378, 0.0290, 15.0, 11.0),
            (0.0035, 0.0296, 0.0230, 14.0, 10.0),
            (0.0000, 0.0272, 0.0220, 13.2,  9.2),
        ]
        secs = []
        for z, r_out, r_in, ha_tot_deg, ha_crest_deg in stations:
            ro, ri = r_out * r_ell_boost, r_in * r_ell_boost
            rm = 0.76 * ro + 0.24 * ri
            wt_tot = ro * math.tan(math.radians(ha_tot_deg))
            wt_crest = ro * math.tan(math.radians(ha_crest_deg))
            wt_in = ri * math.tan(math.radians(ha_tot_deg * 0.92))
            secs.append([
                tuple(origin + dir_r * ri + dir_t * (+wt_in) + Vector((0, 0, z))),
                tuple(origin + dir_r * rm + dir_t * (+wt_tot) + Vector((0, 0, z))),
                tuple(origin + dir_r * ro + dir_t * (+wt_crest) + Vector((0, 0, z))),
                tuple(origin + dir_r * ro + dir_t * (-wt_crest) + Vector((0, 0, z))),
                tuple(origin + dir_r * rm + dir_t * (-wt_tot) + Vector((0, 0, z))),
                tuple(origin + dir_r * ri + dir_t * (-wt_in) + Vector((0, 0, z))),
            ])
        new_faces.extend(
            add_closed_section_solid(
                bm, uv_layer, secs,
                [uv_etch_deep, uv_pewter, uv_slate, uv_pewter, uv_etch_deep, uv_dark],
                uv_dark, uv_pewter, {(0, 2): uv_pewter, (3, 2): uv_pewter, (4, 2): uv_silver},
            )
        )

    for k in range(8):
        th = math.radians((k + 0.5) * 45.0)
        sy_fin = 1.07
        dir_r = Vector((math.cos(th), sy_fin * math.sin(th), 0.0)).normalized()
        dir_t = Vector((-dir_r.y, dir_r.x, 0.0))
        origin = Vector((0.0, yc, 0.0))
        r_boost = math.hypot(math.cos(th), sy_fin * math.sin(th))
        secs = []
        for z, ro, ri, hwo, hwi in ((0.0455, 0.0565, 0.0470, 0.0024, 0.0042), (0.0280, 0.0445, 0.0360, 0.0021, 0.0036), (0.0110, 0.0298, 0.0235, 0.0017, 0.0028)):
            ro_b, ri_b = ro * r_boost, ri * r_boost
            secs.append([
                tuple(origin + dir_r * ri_b + dir_t * (+hwi) + Vector((0, 0, z))),
                tuple(origin + dir_r * ro_b + dir_t * (+hwo) + Vector((0, 0, z))),
                tuple(origin + dir_r * ro_b + dir_t * (-hwo) + Vector((0, 0, z))),
                tuple(origin + dir_r * ri_b + dir_t * (-hwi) + Vector((0, 0, z))),
            ])
        new_faces.extend(add_closed_section_solid(bm, uv_layer, secs, [uv_dark, uv_pewter, uv_dark, uv_dark], uv_dark, uv_dark))

    cyan_ring_profile = [(0.0190, 0.0225), (0.0190, 0.0145), (0.0174, 0.0132), (0.0124, 0.0132), (0.0114, 0.0148), (0.0114, 0.0225)]
    new_faces.extend(
        add_closed_revolved_profile_frame(
            bm, uv_layer, n_seg=24, profile_rs=cyan_ring_profile, profile_uvs=[uv_cyan] * 6,
            center=Vector((0.0, yc, 0.0)), u_vec=Vector((1.0, 0.0, 0.0)), v_vec=Vector((0.0, 1.02, 0.0)), n_vec=Vector((0.0, 0.0, 1.0)),
        )
    )
    hub_rings_keel = [(0.0135, 0.0245), (0.0124, 0.0138), (0.0108, 0.0108), (0.0080, 0.0108), (0.0068, 0.0140)]
    new_faces.extend(
        add_closed_loft_solid_frame(
            bm, uv_layer, n_seg=16, rings_rs=hub_rings_keel,
            strip_uvs=[uv_dark, uv_silver, uv_pewter, uv_dark], top_uv=uv_dark, bot_uv=uv_cyan,
            top_s=0.0250, bot_s=0.0144,
            center=Vector((0.0, yc, 0.0)), u_vec=Vector((1.0, 0.0, 0.0)), v_vec=Vector((0.0, 1.02, 0.0)), n_vec=Vector((0.0, 0.0, 1.0)),
            phase_rad=math.pi / 16.0,
        )
    )
    for k in range(8):
        th = math.radians(k * 45.0)
        dir_r = Vector((math.cos(th), 1.02 * math.sin(th), 0.0)).normalized()
        dir_t = Vector((-dir_r.y, dir_r.x, 0.0))
        origin = Vector((0.0, yc, 0.0))
        vane_secs = []
        for r_pos, z_bot, z_top, hw in ((0.0210, 0.0110, 0.0195, 0.0016), (0.0152, 0.0114, 0.0190, 0.0014), (0.0102, 0.0106, 0.0185, 0.0013)):
            vane_secs.append([
                tuple(origin + dir_r * r_pos + dir_t * (+hw) + Vector((0, 0, z_top))),
                tuple(origin + dir_r * r_pos + dir_t * (+hw * 0.72) + Vector((0, 0, z_bot))),
                tuple(origin + dir_r * r_pos + dir_t * (-hw * 0.72) + Vector((0, 0, z_bot))),
                tuple(origin + dir_r * r_pos + dir_t * (-hw) + Vector((0, 0, z_top))),
            ])
        new_faces.extend(add_closed_section_solid(bm, uv_layer, vane_secs, [uv_dark, uv_pewter, uv_dark, uv_dark], uv_dark, uv_dark))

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
def apply_weighted_normals_p8(obj, angle_deg: float, bc_arr: np.ndarray, mode: str, cad_vert_start: int = 10**9) -> dict:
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
# STEP 5: REBIND & PACK UNIFIED PASS 8 2K PBR TEXTURES
# =============================================================================
def rebind_p8_textures(objs_by_name: dict):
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
        img.name = f"{im_name}_CleanP8"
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
# STEP 6: RENDER MATCHED-CAMERA & MACRO RELIEF DIAGNOSTIC PASS 8 VIEWS
# =============================================================================
def render_p8_views(blend_path: Path):
    # Copy read-only P6 & P7 clay underside baseline renders for Panels 1 & 2!
    for src_path in (
        P6_RENDER_DIR / "p6_clay_underside_lit.png",
        P7_RENDER_DIR / "p7_clay_underside_lit.png",
    ):
        if src_path.exists():
            shutil.copy2(src_path, OUT_RENDER_DIR / src_path.name)

    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("AuditSkyP8")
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

    # 1) TEXTURED PBR VIEWS (EXACT MATCHED CAMERAS + MACRO RELIEF CLOSE-UP + BOTTOM-UP!)
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("KeySun", 3.6, (1.00, 0.95, 0.86), (46, 10, -40), angle_deg=2.5)
    add_sun("FillSun", 1.15, (0.76, 0.87, 1.00), (62, 0, 142), angle_deg=8.0)
    add_sun("RimSun", 0.90, (1.00, 0.92, 0.78), (36, 0, 215), angle_deg=5.0)
    add_sun("UnderBounce", 1.25, (0.70, 0.90, 1.00), (-128, 0, 25), angle_deg=10.0)

    # Panel 6: Hero 3/4 Top View
    aim_and_render("p8_tex_hero34.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)

    # Panel 4: Underside 3/4 Textured
    add_sun("UnderKey", 2.4, (0.95, 0.97, 1.00), (-132, 18, -32), angle_deg=3.0)
    aim_and_render("p8_tex_underside.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # Macro Close-Up: Layered Bow Relief + Linked Front-Mid Thruster Manifold Belt!
    aim_and_render("p8_tex_bow_pod_cu.png", (0.58, -0.60, -0.02), (0.08, -0.19, 0.13), lens=50.0)

    # Panel 5: Side Ortho Textured
    clear_lights()
    scene.view_settings.exposure = 0.05
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    add_sun("SideKey", 3.4, (1.00, 0.97, 0.92), (54, 18, -55), angle_deg=1.5)
    add_sun("SideUnder", 2.8, (0.88, 0.93, 1.00), (-126, 12, -35), angle_deg=2.5)
    add_sun("SideRim", 1.1, (1.00, 0.94, 0.84), (35, 0, 155), angle_deg=4.0)
    aim_and_render("p8_tex_side_ortho.png", (2.0, 0.0, 0.18), (0.0, 0.0, 0.18), ortho=True, ortho_scale=1.10)

    # Bottom-Up Full Symmetrical View (Prow Left -> Stern Right!)
    clear_lights()
    scene.view_settings.exposure = 0.10
    bg.inputs[0].default_value = (0.14, 0.17, 0.22, 1.0)
    bg.inputs[1].default_value = 0.65
    add_sun("BotRakingKey", 3.9, (1.00, 0.97, 0.93), (-148, 22, -36), angle_deg=1.5)
    add_sun("BotCoolFill", 2.2, (0.78, 0.89, 1.00), (-132, -18, 142), angle_deg=4.5)
    add_sun("BotRim", 1.4, (0.88, 0.95, 1.00), (-118, 0, 52), angle_deg=4.0)
    aim_and_render("p8_tex_bottom_up.png", (0.0, -0.01, -1.25), (0.0, -0.01, 0.10), ortho=True, ortho_scale=1.12, roll_deg=90.0)

    # 2) RUTHLESS BARE CLAY VIEWS (EXACT P6/P7 STUDIO CLAY LIGHTING FOR APPLES-TO-APPLES PROOF!)
    clear_lights()
    scene.view_settings.exposure = 0.0
    bg.inputs[0].default_value = (0.18, 0.20, 0.24, 1.0)
    bg.inputs[1].default_value = 0.42

    clay_mat = bpy.data.materials.new("RuthlessStudioClayP8")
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

    # Panel 3: Clay Underside P8 (EXACT matched camera & lighting to Panels 1 & 2!)
    aim_and_render("p8_clay_underside_lit.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # Diagnostic Clay Bow+Manifold Close-Up & Clay Bottom-Up!
    aim_and_render("p8_clay_bow_pod_cu.png", (0.58, -0.60, -0.02), (0.08, -0.19, 0.13), lens=50.0)
    aim_and_render("p8_clay_bottom_up.png", (0.0, -0.01, -1.25), (0.0, -0.01, 0.10), ortho=True, ortho_scale=1.12, roll_deg=90.0)


# =============================================================================
# MAIN PIPELINE
# =============================================================================
def main():
    print(f"Opening Pass 3 baseline blend (read-only): {P3_BLEND}")
    bpy.ops.wm.open_mainfile(filepath=str(P3_BLEND))
    objs = {name: bpy.data.objects[name] for name in GROUPS}

    print("\n[Audit BEFORE Pass 8] Running mandatory watertight closure check...")
    audit_before = {name: audit_watertight(objs[name]) for name in GROUPS}

    bc_p4 = load_image_raw_np(P4_TEX_DIR / "StarTemple_BaseColor.png")
    emi_p4 = load_image_raw_np(P4_TEX_DIR / "StarTemple_Emission.png")
    h, w, _ = bc_p4.shape
    hull_valid_p3, hull_pos_p3 = rasterize_mesh_3d_to_uv(objs["GEO-hull"], h, w)
    p1_upper_check_mask = hull_valid_p3 & (hull_pos_p3[..., 2] > 0.20)

    print("\n[Step 1] Cleanly separating preserved upper deck + golden wing crests vs dirty Tripo lower hull...")
    strip_stats = strip_dirty_lower_hull(objs["GEO-hull"], bc_p4, emi_p4)

    print("\n[Step 2] Building Pass 8 high-contrast etched 2K PBR atlas (ZERO diff > Z=0.20)...")
    tex_stats, swatch_uvs = build_p8_textures(objs, p1_upper_check_mask)

    print("\n[Step 3A] Computing exact analytical flat-faceted lower hull & bilateral thruster architecture...")
    arch = compute_hull_flank_architecture()

    print("\n[Step 3B] Building watertight CAD linear lower hull + MONUMENTAL 3D ETCHED RELIEF...")
    cad_hull_stats = build_monumental_relief_lower_hull(objs["GEO-hull"], arch, swatch_uvs)

    print("\n[Step 3C] Building approved 6 concentric side thruster pods + harmonized 8-petal nozzle keel...")
    engine_stats = build_unified_propulsion_engine(objs["GEO-engine"], arch, swatch_uvs)

    print("\n[Step 4] Applying crisp hard-surface mark_sharp + WEIGHTED_NORMAL (keep_sharp=True)...")
    bc_p8 = load_image_raw_np(OUT_TEX_DIR / "StarTemple_BaseColor.png")
    wn_stats = {
        "GEO-hull": apply_weighted_normals_p8(
            objs["GEO-hull"], 33.0, bc_p8, mode="hull",
            cad_vert_start=cad_hull_stats["cad_hull_vert_start"],
        ),
        "GEO-palace": apply_weighted_normals_p8(objs["GEO-palace"], 34.0, bc_p8, mode="palace"),
        "GEO-garden": apply_weighted_normals_p8(objs["GEO-garden"], 38.0, bc_p8, mode="garden"),
        "GEO-engine": apply_weighted_normals_p8(objs["GEO-engine"], 18.0, bc_p8, mode="engine", cad_vert_start=0),
    }

    print("\n[Step 5] Rebinding & packing Pass 8 unified 2K PBR textures...")
    rebind_p8_textures(objs)

    print("\n[Audit AFTER Pass 8] Verifying ALL strict production quality gates...")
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
        assert a["boundary_edges"] <= b["boundary_edges"], f"Boundary edges grew on {name}!"
        assert a["non_manifold_gt2_or_0"] <= b["non_manifold_gt2_or_0"], f"Non-manifold grew on {name}!"
        assert a["loose_verts"] == 0, f"Loose verts on {name}!"

    assert audit_after["GEO-hull"]["boundary_edges"] <= 492, (
        f"GEO-hull boundary_edges > 492: {audit_after['GEO-hull']['boundary_edges']}"
    )
    assert audit_after["GEO-hull"]["non_manifold_gt2_or_0"] <= 3, (
        f"GEO-hull non_manifold_gt2 > 3: {audit_after['GEO-hull']['non_manifold_gt2_or_0']}"
    )
    assert audit_after["GEO-engine"]["boundary_edges"] == 0
    assert audit_after["GEO-engine"]["non_manifold_edges"] == 0
    assert tex_stats["upper_hull_max_diff"] == 0.0
    global_z_min = min(a["bbox"]["z"][0] for a in audit_after.values())
    assert abs(global_z_min - 0.0) < 1e-6

    total_tris = sum(a["tris"] for a in audit_after.values())
    total_verts = sum(a["verts"] for a in audit_after.values())
    assert total_tris <= 39500, f"TRI BUDGET VIOLATION: total_tris={total_tris} (> 39,500)"

    blend_out = OUT_DIR / "star-temple-retopo10k-clean-p8.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_out))
    print(f"  Saved Pass 8 blend: {blend_out}")

    glb_out = OUT_DIR / "star-temple-retopo10k-clean-p8-lod0.glb"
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
        "pass": "clean-p8",
        "input_blend": str(P3_BLEND),
        "p4_texture_source": str(P4_TEX_DIR),
        "blend_path": str(blend_out),
        "lod0_glb_path": str(glb_out),
        "lod0_glb_bytes": glb_out.stat().st_size,
        "total_tris": total_tris,
        "total_verts": total_verts,
        "global_bbox_z_min": round(global_z_min, 5),
        "gates": {
            "total_tris_le_39500": total_tris <= 39500,
            "total_tris_in_sweet_spot_32k_37k5": 32000 <= total_tris <= 37500,
            "hull_boundary_le_492": audit_after["GEO-hull"]["boundary_edges"] <= 492,
            "hull_non_manifold_gt2_le_3": audit_after["GEO-hull"]["non_manifold_gt2_or_0"] <= 3,
            "cad_lower_hull_boundary_zero": cad_hull_stats["cad_hull_boundary_edges"] == 0,
            "geo_engine_boundary_edges_zero": audit_after["GEO-engine"]["boundary_edges"] == 0,
            "geo_engine_non_manifold_zero": audit_after["GEO-engine"]["non_manifold_edges"] == 0,
            "loose_verts_zero": True,
            "bbox_z_min_zero": abs(global_z_min - 0.0) < 1e-6,
            "upper_hull_max_diff_zero": tex_stats["upper_hull_max_diff"] == 0.0,
        },
        "watertight_before_p8": audit_before,
        "watertight_after_p8": audit_after,
        "textures": tex_stats,
        "stage_a_strip_dirty_lower_hull": strip_stats,
        "stage_b_cad_lower_hull": cad_hull_stats,
        "stage_c_unified_propulsion": engine_stats,
        "weighted_normal": wn_stats,
    }
    (OUT_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    print("\n[Step 6] Rendering matched-camera & macro relief Pass 8 verification views...")
    render_p8_views(blend_out)

    print("\n[Step 7] Compositing 6-panel Pass 8 Relief Comparison Board via system Python + Pillow...")
    subprocess.run(["python", str(Path(__file__).resolve()), "--compose-board"], check=True)

    print("\nCLEAN_P8_DONE")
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
