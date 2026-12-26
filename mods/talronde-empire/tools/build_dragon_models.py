"""Build Talronde Pureblood Dragon, Deranged Dragon boss variant, and Melita Blue Dragon
in Blender 5.3.1+. The unit icons are painted masters of the library, not renders.

Design matches 纯血巨龙单位肖像.png:
  - Muscular apex draconic anatomy + sinuous long tail + fierce roaring brow/jaw
  - Separate faceted hard-surface Cobalt & Antique-Gold mithril armor (chest, pauldrons,
    collar, bracers, wing-hinge bucklers) with sharp bevels (no SubSurf melt)
  - High-swept angular bat-wing spars with deep concave bat-wing membrane scallops
  - Finely tiled silver-ice iridescent dragon scales & localized glowing eye/crystal slots

Outputs:
  mods/talronde-empire/models/pureblood-dragon/work/pureblood_dragon.blend
  mods/talronde-empire/models/pureblood-dragon/work/deranged_dragon.blend
  mods/talronde-empire/models/pureblood-dragon/textures/dragon_{albedo,normal,roughness,metallic,emission}.png
  mods/talronde-empire/models/pureblood-dragon/qc/dragon_qc_sheet.png
"""
from __future__ import annotations

import math
from pathlib import Path

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector
import numpy as np

REPO = Path(__file__).resolve().parents[3]
MOD = REPO / "mods" / "talronde-empire"
MODEL_DIR = MOD / "models" / "pureblood-dragon"
WORK_DIR = MODEL_DIR / "work"
TEX_DIR = MODEL_DIR / "textures"
QC_DIR = MODEL_DIR / "qc"

for d in (WORK_DIR, TEX_DIR, QC_DIR):
    d.mkdir(parents=True, exist_ok=True)


# ---------------------------------------------------------------------------
# 1. Procedural 2048x2048 PBR Atlas (with separate localized Emission map)
# ---------------------------------------------------------------------------
def build_dragon_textures(size: int = 2048) -> dict[str, Path]:
    """2x2 UV Atlas:
       Q-TL (U 0..0.5, V 0.5..1.0): Fine overlapping diamond silver-blue dragon scales
       Q-TR (U 0.5..1.0, V 0.5..1.0): Dark cool-indigo leathery wing membrane
       Q-BL (U 0..0.5, V 0..0.5): Rich cobalt enamel & ornate gold-trim armor plate
       Q-BR (U 0.5..1.0, V 0..0.5): Bone/obsidian horns (top) & glowing amber iris (bottom)
    """
    h = w = size
    half = size // 2
    yy, xx = np.mgrid[0:half, 0:half].astype(np.float32)

    albedo = np.zeros((h, w, 3), dtype=np.float32)
    rough = np.full((h, w), 0.50, dtype=np.float32)
    metal = np.zeros((h, w), dtype=np.float32)
    bump = np.full((h, w), 0.50, dtype=np.float32)
    emissive = np.zeros((h, w, 3), dtype=np.float32)

    # --- Q-TL: Bold interlocking chevron/diamond scales (large enough to read at Civ6 zoom, zero horizontal banding) ---
    pitch_x = 56.0
    pitch_y = 64.0
    row_i = np.floor(yy / pitch_y).astype(np.int32)
    stagger = (row_i % 2) * 0.5
    fx = (xx / pitch_x + stagger) % 1.0 - 0.5
    fy = (yy / pitch_y) % 1.0 - 0.5
    # Pointed shield/diamond scale profile (wider top, tapering bottom edge with deep dark crevice)
    diamond = np.abs(fx) * 1.45 + np.abs(fy + 0.08 * np.abs(fx)) * 1.15
    ridge = np.clip(1.0 - diamond / 0.78, 0.0, 1.0) ** 0.55
    # Add crisp inner bevel highlight & deep dark shadow seam so scales stay distinct in mipmaps
    seam = np.clip((diamond - 0.58) / 0.20, 0.0, 1.0)
    light_grad = np.clip(0.5 - fy, 0.0, 1.0)  # directional light from top-edge of each scale
    scale_val = ridge * (0.62 + 0.45 * light_grad) * (1.0 - 0.78 * seam)
    # Subtle large-scale organic shimmer (no zebra stripes!)
    organic = 0.88 + 0.12 * np.sin(xx * 0.011 + 0.7 * np.cos(yy * 0.009)) * np.cos(yy * 0.013)
    # Rich dark slate-indigo crevices (#1E2A3F) -> mid steel-blue -> bright silver-ice crests (#DCE8F5)
    albedo[0:half, 0:half, 0] = np.clip((30 + 190 * scale_val) * organic, 0, 255)
    albedo[0:half, 0:half, 1] = np.clip((42 + 190 * scale_val) * organic, 0, 255)
    albedo[0:half, 0:half, 2] = np.clip((64 + 182 * scale_val) * organic, 0, 255)
    bump[0:half, 0:half] = 0.12 + 0.78 * ridge * (1.0 - 0.65 * seam)
    rough[0:half, 0:half] = 0.76 - 0.50 * ridge
    metal[0:half, 0:half] = 0.08 + 0.46 * ridge

    # --- Q-TR: Deep slate-blue bat wing membrane with crisp high-contrast radial ribs ---
    rib_wave = np.abs(np.sin(xx * 0.032 + 0.45 * np.sin(yy * 0.018)))
    rib_vein = np.exp(-((rib_wave * 6.5) ** 2))
    grad_m = 0.72 + 0.34 * np.sin(yy * 0.010)
    albedo[0:half, half:w, 0] = np.clip((30 + 52 * (1.0 - rib_vein)) * grad_m, 0, 255)
    albedo[0:half, half:w, 1] = np.clip((40 + 62 * (1.0 - rib_vein)) * grad_m, 0, 255)
    albedo[0:half, half:w, 2] = np.clip((62 + 80 * (1.0 - rib_vein)) * grad_m, 0, 255)
    bump[0:half, half:w] = 0.28 + 0.58 * rib_vein
    rough[0:half, half:w] = 0.72 - 0.24 * rib_vein
    metal[0:half, half:w] = 0.05 + 0.12 * rib_vein

    # --- Q-BL: Cobalt Enamel & Brushed Antique-Gold Armor Plates ---
    bx = np.minimum(xx, half - 1 - xx)
    by = np.minimum(yy, half - 1 - yy)
    trim = ((bx < 76) | (by < 76) | (np.abs((xx % 341) - 170) < 18)).astype(np.float32)
    filigree = ((bx < 24) | (by < 24)).astype(np.float32)
    brush = 0.94 + 0.06 * np.sin(xx * 0.45 + yy * 0.10)
    # Rich royal cobalt (#1D396B) vs bright warm antique gold (#E3BD66)
    r_c = (28 * (1 - trim) + 228 * trim) * brush
    g_c = (56 * (1 - trim) + 188 * trim) * brush
    b_c = (106 * (1 - trim) + 92 * trim) * brush
    albedo[half:h, 0:half, 0] = r_c * (1.0 - 0.25 * filigree)
    albedo[half:h, 0:half, 1] = g_c * (1.0 - 0.25 * filigree)
    albedo[half:h, 0:half, 2] = b_c * (1.0 - 0.25 * filigree)
    metal[half:h, 0:half] = 0.80 * (1 - trim) + 0.95 * trim
    rough[half:h, 0:half] = 0.28 * (1 - trim) + 0.22 * trim
    bump[half:h, 0:half] = 0.42 + 0.42 * trim

    # --- Q-BR: Horns/Claws (top half of Q-BR) & Amber Eyes/Crystals (bottom half) ---
    horn_mask = (yy < half * 0.5).astype(np.float32)
    striation = 0.84 + 0.16 * np.sin(yy * 0.25 + xx * 0.03)
    albedo[half:h, half:w, 0] = (176 * striation) * horn_mask + 255 * (1 - horn_mask)
    albedo[half:h, half:w, 1] = (188 * striation) * horn_mask + 178 * (1 - horn_mask)
    albedo[half:h, half:w, 2] = (204 * striation) * horn_mask + 40 * (1 - horn_mask)
    metal[half:h, half:w] = 0.15 * horn_mask + 0.05 * (1 - horn_mask)
    rough[half:h, half:w] = 0.38 * horn_mask + 0.10 * (1 - horn_mask)
    bump[half:h, half:w] = 0.45 + 0.28 * striation * horn_mask
    # Localized emission ONLY in eye/crystal sub-quadrant!
    emissive[half + half // 2 : h, half:w, 0] = 255.0
    emissive[half + half // 2 : h, half:w, 1] = 172.0
    emissive[half + half // 2 : h, half:w, 2] = 38.0

    gy, gx = np.gradient(bump)
    strength = 4.6
    nx, ny, nz = -gx * strength, gy * strength, np.ones_like(bump)
    nlen = np.sqrt(nx * nx + ny * ny + nz * nz)
    norm_rgb = np.stack([
        (nx / nlen * 0.5 + 0.5) * 255.0,
        (ny / nlen * 0.5 + 0.5) * 255.0,
        (nz / nlen * 0.5 + 0.5) * 255.0,
    ], axis=-1).clip(0, 255).astype(np.uint8)

    def save_np_png(arr_u8: np.ndarray, path: Path):
        if arr_u8.ndim == 2:
            rgba = np.stack([arr_u8, arr_u8, arr_u8, np.full_like(arr_u8, 255)], axis=-1)
        elif arr_u8.shape[2] == 3:
            rgba = np.dstack([arr_u8, np.full(arr_u8.shape[:2], 255, dtype=np.uint8)])
        else:
            rgba = arr_u8
        flat = np.flipud(rgba).astype(np.float32) / 255.0
        img = bpy.data.images.new(path.stem, width=rgba.shape[1], height=rgba.shape[0], alpha=False)
        img.pixels.foreach_set(flat.ravel())
        img.filepath_raw = str(path)
        img.file_format = "PNG"
        img.save()
        bpy.data.images.remove(img)

    paths = {
        "albedo": TEX_DIR / "dragon_albedo.png",
        "normal": TEX_DIR / "dragon_normal.png",
        "roughness": TEX_DIR / "dragon_roughness.png",
        "metallic": TEX_DIR / "dragon_metallic.png",
        "emission": TEX_DIR / "dragon_emission.png",
    }
    save_np_png(albedo.clip(0, 255).astype(np.uint8), paths["albedo"])
    save_np_png(norm_rgb, paths["normal"])
    save_np_png((rough * 255).clip(0, 255).astype(np.uint8), paths["roughness"])
    save_np_png((metal * 255).clip(0, 255).astype(np.uint8), paths["metallic"])
    save_np_png(emissive.clip(0, 255).astype(np.uint8), paths["emission"])
    return paths


def make_dragon_material(name: str, tex_paths: dict[str, Path], tint=(1.0, 1.0, 1.0), emissive_strength: float = 2.4) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    def load_img(p: Path, colorspace: str):
        img = bpy.data.images.load(str(p), check_existing=True)
        img.colorspace_settings.name = colorspace
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        return n

    tex_alb = load_img(tex_paths["albedo"], "sRGB")
    tex_nrm = load_img(tex_paths["normal"], "Non-Color")
    tex_rgh = load_img(tex_paths["roughness"], "Non-Color")
    tex_mtl = load_img(tex_paths["metallic"], "Non-Color")
    tex_ems = load_img(tex_paths["emission"], "sRGB")

    if tint != (1.0, 1.0, 1.0):
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs["B"].default_value = (tint[0], tint[1], tint[2], 1.0)
        nt.links.new(tex_alb.outputs["Color"], mix.inputs["A"])
        nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    else:
        nt.links.new(tex_alb.outputs["Color"], bsdf.inputs["Base Color"])

    nrm_map = nt.nodes.new("ShaderNodeNormalMap")
    nrm_map.inputs["Strength"].default_value = 0.45
    nt.links.new(tex_nrm.outputs["Color"], nrm_map.inputs["Color"])
    nt.links.new(nrm_map.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(tex_rgh.outputs["Color"], bsdf.inputs["Roughness"])
    nt.links.new(tex_mtl.outputs["Color"], bsdf.inputs["Metallic"])

    nt.links.new(tex_ems.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = emissive_strength
    return mat


# ---------------------------------------------------------------------------
# 2. Pure-BMesh Anatomy & Hard-Surface Armor Helpers
# ---------------------------------------------------------------------------
def _uv_quad(uv_u: float, uv_v: float, quad: str) -> tuple[float, float]:
    qmap = {
        "scales": (0.04, 0.46, 0.54, 0.96),
        "wing":   (0.54, 0.96, 0.54, 0.96),
        "armor":  (0.04, 0.46, 0.04, 0.46),
        "horn":   (0.54, 0.96, 0.29, 0.46),
        "eye":    (0.54, 0.96, 0.04, 0.21),
    }
    u0, u1, v0, v1 = qmap[quad]
    return (u0 + (u1 - u0) * max(0.0, min(1.0, uv_u)),
            v0 + (v1 - v0) * max(0.0, min(1.0, uv_v)))


def add_lofted_tube(bm, uv_layer, rings, segs: int, quad: str, cap_start=True, cap_end=True, sharp_ends=False):
    ring_verts = []
    n_rings = len(rings)
    for ri, (c, ax_r, ax_u, rx, rz) in enumerate(rings):
        row = []
        for si in range(segs):
            ang = 2.0 * math.pi * si / segs
            p = c + ax_r * (math.cos(ang) * rx) + ax_u * (math.sin(ang) * rz)
            row.append(bm.verts.new(p))
        ring_verts.append(row)

    for ri in range(n_rings - 1):
        v0, v1 = ri / max(1, n_rings - 1), (ri + 1) / max(1, n_rings - 1)
        for si in range(segs):
            ns = (si + 1) % segs
            u0, u1 = si / segs, (si + 1) / segs
            f = bm.faces.new((ring_verts[ri][si], ring_verts[ri][ns], ring_verts[ri + 1][ns], ring_verts[ri + 1][si]))
            f.smooth = True
            for lp, uv in zip(f.loops, (_uv_quad(u0, v0, quad), _uv_quad(u1, v0, quad), _uv_quad(u1, v1, quad), _uv_quad(u0, v1, quad))):
                lp[uv_layer].uv = uv

    if cap_start:
        if sharp_ends:
            tip = bm.verts.new(rings[0][0])
            for si in range(segs):
                ns = (si + 1) % segs
                f = bm.faces.new((tip, ring_verts[0][ns], ring_verts[0][si]))
                f.smooth = True
                for lp in f.loops:
                    lp[uv_layer].uv = _uv_quad(0.5, 0.0, quad)
        else:
            f = bm.faces.new(list(reversed(ring_verts[0])))
            f.smooth = False
            for lp in f.loops:
                lp[uv_layer].uv = _uv_quad(0.5, 0.0, quad)
    if cap_end:
        if sharp_ends:
            tip = bm.verts.new(rings[-1][0])
            for si in range(segs):
                ns = (si + 1) % segs
                f = bm.faces.new((ring_verts[-1][si], ring_verts[-1][ns], tip))
                f.smooth = True
                for lp in f.loops:
                    lp[uv_layer].uv = _uv_quad(0.5, 1.0, quad)
        else:
            f = bm.faces.new(ring_verts[-1])
            f.smooth = False
            for lp in f.loops:
                lp[uv_layer].uv = _uv_quad(0.5, 1.0, quad)


def add_plate_box(bm, uv_layer, xf: Matrix, size: Vector, taper_y: float, quad: str):
    hx, hy, hz = size.x * 0.5, size.y * 0.5, size.z * 0.5
    pts = [
        Vector((-hx, -hy, -hz)), Vector((hx, -hy, -hz)), Vector((hx, hy, -hz * taper_y)), Vector((-hx, hy, -hz * taper_y)),
        Vector((-hx * 0.84, -hy * 0.86, hz)), Vector((hx * 0.84, -hy * 0.86, hz)),
        Vector((hx * 0.72, hy * 0.86, hz * taper_y)), Vector((-hx * 0.72, hy * 0.86, hz * taper_y)),
    ]
    vs = [bm.verts.new(xf @ p) for p in pts]
    for idxs in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        f = bm.faces.new([vs[i] for i in idxs])
        f.smooth = False
        for lp, (uu, vv) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            lp[uv_layer].uv = _uv_quad(uu, vv, quad)


def frame_along(pts: list[Vector], up_hint=Vector((0, 0, 1))):
    out = []
    n = len(pts)
    for i, p in enumerate(pts):
        tan = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        side = tan.cross(up_hint)
        if side.length < 1e-4:
            side = Vector((1, 0, 0))
        side.normalize()
        up = side.cross(tan).normalized()
        out.append((p, side, up))
    return out


def add_membrane_fan(bm, uv_layer, spar_pts: list[list[Vector]], thickness: float = 0.016, quad: str = "wing"):
    """Sharply scalloped concave bat-wing webbing stretched cleanly between pointed radial finger spars."""
    k = len(spar_pts[0])
    for si in range(len(spar_pts) - 1):
        sA, sB = spar_pts[si], spar_pts[si + 1]
        top_grid, bot_grid = [], []
        cols, rows = 6, k
        for r in range(rows):
            rt, rb = [], []
            r_frac = r / max(1, rows - 1)
            for c in range(cols):
                t = c / (cols - 1)
                pos = sA[r].lerp(sB[r], t)
                # Pull trailing arch INWARD toward wing root (along vector pointing from tip center toward wrist)
                scallop_dir = (sA[0].lerp(sB[0], 0.5) - pos)
                if scallop_dir.length > 1e-4:
                    scallop_dir.normalize()
                pull = math.sin(t * math.pi) * (0.28 * (r_frac ** 1.7))
                pos = pos + scallop_dir * pull + Vector((0, 0.025 * math.sin(t * math.pi), 0.025 * math.sin(t * math.pi)))
                nrm = Vector((0, 1, 0.35)).normalized()
                rt.append(bm.verts.new(pos + nrm * (thickness * 0.5)))
                rb.append(bm.verts.new(pos - nrm * (thickness * 0.5)))
            top_grid.append(rt)
            bot_grid.append(rb)

        for r in range(rows - 1):
            for c in range(cols - 1):
                u0, u1 = c / (cols - 1), (c + 1) / (cols - 1)
                v0, v1 = r / (rows - 1), (r + 1) / (rows - 1)
                ft = bm.faces.new((top_grid[r][c], top_grid[r][c + 1], top_grid[r + 1][c + 1], top_grid[r + 1][c]))
                ft.smooth = True
                for lp, (uu, vv) in zip(ft.loops, ((u0, v0), (u1, v0), (u1, v1), (u0, v1))):
                    lp[uv_layer].uv = _uv_quad(uu, vv, quad)
                fb = bm.faces.new((bot_grid[r][c], bot_grid[r + 1][c], bot_grid[r + 1][c + 1], bot_grid[r][c + 1]))
                fb.smooth = True
                for lp, (uu, vv) in zip(fb.loops, ((u0, v0), (u0, v1), (u1, v1), (u1, v0))):
                    lp[uv_layer].uv = _uv_quad(uu, vv, quad)
        r = rows - 1
        for c in range(cols - 1):
            fe = bm.faces.new((top_grid[r][c], bot_grid[r][c], bot_grid[r][c + 1], top_grid[r][c + 1]))
            fe.smooth = False
            for lp in fe.loops:
                lp[uv_layer].uv = _uv_quad(0.5, 0.9, quad)


def build_dragon_assembly(variant: str = "pureblood", pose: str = "hero", mat: bpy.types.Material | None = None) -> list[bpy.types.Object]:
    """Build multi-part clean dragon:
       1) GEO-body  (SubSurf organic scales, roaring open jaw, sculpted snout, muscular limbs, S-tail)
       2) GEO-wings (Swept pointed bat-wing spars & deeply scalloped membranes)
       3) GEO-armor (Faceted hard-surface cobalt & gold armor plates - Recipe 2a bevel, NO SubSurf!)
    """
    is_deranged = (variant == "deranged")
    is_melita = (variant == "melita")
    w_sc = 0.85 if is_melita else (1.12 if is_deranged else 1.0)

    bm_body = bmesh.new()
    uv_body = bm_body.loops.layers.uv.new("UVMap")

    # 1. Long Sinuous S-Curve Tail -> Heavy Haunches -> Deep Chest -> Muscular Arched Neck -> Fierce Snout
    spine_pts = [
        Vector((0.28, -4.65, 1.48 if pose != "flight" else 1.72)),  # tail spear tip swept right/up
        Vector((0.18, -3.95, 1.02 if pose != "flight" else 1.32)),
        Vector((-0.04, -3.15, 0.74 if pose != "flight" else 1.12)),
        Vector((-0.08, -2.35, 0.78 if pose != "flight" else 1.10)),
        Vector((0.0, -1.62, 0.98)),
        Vector((0.0, -0.95, 1.18)),    # pelvis
        Vector((0.0, -0.28, 1.24)),    # narrow muscular waist
        Vector((0.0, 0.42, 1.44)),     # deep broad chest
        Vector((0.0, 0.96, 1.66)),     # collarbone
        Vector((0.0, 1.16, 2.02)),     # lower neck
        Vector((0.0, 1.26, 2.44)),     # upper neck apex
        Vector((0.0, 1.54, 2.74)),     # occiput / skull base
        Vector((0.0, 1.88, 2.72)),     # bridge of snout
        Vector((0.0, 2.26, 2.66)),     # brow/nasal horn crest
        Vector((0.0, 2.54, 2.58)),     # upper snout tip
    ]
    spine_rad = [
        (0.025, 0.025), (0.06, 0.06), (0.10, 0.10), (0.15, 0.14),
        (0.22, 0.21), (0.36, 0.34), (0.31, 0.30), (0.50, 0.48),
        (0.42, 0.41), (0.27, 0.30), (0.21, 0.24), (0.25, 0.22),
        (0.18, 0.16), (0.12, 0.10), (0.06, 0.05),
    ]
    if is_melita:
        spine_rad = [(rx * 0.84, rz * 0.86) for rx, rz in spine_rad]
    # Steeper frenzied roar angle on Deranged neck + head + jaw + horns + jagged back crystals
    head_shift = Vector((0.0, -0.16, 0.36)) if is_deranged else Vector((0.0, 0.0, 0.0))
    if is_deranged:
        for k_idx in range(8, len(spine_pts)):
            t_h = min(1.0, (k_idx - 7) / 4.0)
            spine_pts[k_idx] = spine_pts[k_idx] + head_shift * t_h
    frames = frame_along(spine_pts)
    add_lofted_tube(bm_body, uv_body, [(p, s, u, rx * w_sc, rz * w_sc) for (p, s, u), (rx, rz) in zip(frames, spine_rad)],
                    segs=16, quad="scales", sharp_ends=True)

    # Fierce slightly open roaring lower jaw (tracks head_shift so Deranged jaw stays attached!)
    jaw_pts = [p + head_shift for p in (Vector((0, 1.62, 2.56)), Vector((0, 1.94, 2.38)), Vector((0, 2.24, 2.34)), Vector((0, 2.44, 2.38)))]
    jf = frame_along(jaw_pts)
    add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r * 0.65) for (p, s, u), r in zip(jf, (0.15, 0.12, 0.08, 0.04))],
                    segs=10, quad="scales", sharp_ends=True)
    # Nasal tip spike
    nas_f = frame_along([Vector((0, 2.32, 2.66)) + head_shift, Vector((0, 2.48, 2.82)) + head_shift])
    add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r) for (p, s, u), r in zip(nas_f, (0.045, 0.008))],
                    segs=6, quad="horn", cap_start=False, sharp_ends=True)

    # Track face count so ONLY exact eye spheres receive 'eye' UV quadrant (fixes snout patch bug!)
    for sgn in (-1, 1):
        # Prominent supraorbital brow ridge shielding the eye
        brow_f = frame_along([p + head_shift for p in (Vector((sgn * 0.12, 1.72, 2.84)), Vector((sgn * 0.21, 1.92, 2.80)), Vector((sgn * 0.17, 2.12, 2.74)))])
        add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r * 0.7) for (p, s, u), r in zip(brow_f, (0.05, 0.06, 0.03))],
                        segs=8, quad="scales", cap_start=False, sharp_ends=True)
        # Sweeping backward ridged crown horn + secondary temple horn
        h1 = [p + head_shift for p in (Vector((sgn * 0.11, 1.74, 2.84)), Vector((sgn * 0.25, 1.46, 3.06)), Vector((sgn * 0.38, 1.08, 3.28)), Vector((sgn * 0.46, 0.72, 3.42)))]
        if is_deranged:
            h1 = [p + Vector((sgn * 0.09 * i, -0.06 * i, 0.18 * i)) for i, p in enumerate(h1)]
        hf = frame_along(h1, Vector((0, 1, 0)))
        add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r) for (p, s, u), r in zip(hf, (0.072, 0.055, 0.035, 0.010))],
                        segs=8, quad="horn", cap_start=False, sharp_ends=True)
        h2 = [p + head_shift for p in (Vector((sgn * 0.17, 1.70, 2.66)), Vector((sgn * 0.33, 1.44, 2.72)), Vector((sgn * 0.44, 1.18, 2.80)))]
        hf2 = frame_along(h2)
        add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r) for (p, s, u), r in zip(hf2, (0.048, 0.032, 0.008))],
                        segs=8, quad="horn", cap_start=False, sharp_ends=True)

        # Focused recessed glowing amber eye sphere
        eye_c = Vector((sgn * 0.165, 1.94, 2.72)) + head_shift
        res = bmesh.ops.create_icosphere(bm_body, subdivisions=2, radius=0.040, matrix=Matrix.Translation(eye_c) @ Matrix.Diagonal((0.75, 1.25, 0.9, 1.0)))
        eye_verts = set(res["verts"])
        for f in bm_body.faces:
            if all(v in eye_verts for v in f.verts):
                f.smooth = True
                for lp in f.loops:
                    lp[uv_layer_val := uv_body] if False else None
                    lp[uv_body].uv = _uv_quad(0.5, 0.5, "eye")

    # Sharp dorsal spines anchored cleanly into spine midline (zero floating shards!)
    for i in range(1, len(spine_pts) - 3):
        p = spine_pts[i] + Vector((0, 0, spine_rad[i][1] * w_sc * 0.78))
        sh = (0.30 if 5 <= i <= 11 else 0.18) * (1.45 if is_deranged else 1.0)
        q = "eye" if (is_deranged and i % 2 == 0) else "horn"
        xf = Matrix.Translation(p + Vector((0, -0.04, sh * 0.36))) @ Euler((math.radians(-30), 0, 0)).to_matrix().to_4x4()
        add_plate_box(bm_body, uv_body, xf, Vector((0.048, 0.15, sh)), 0.25, q)

    # Tail spade fin welded cleanly onto spine_pts[0]..[1]
    spade_c = spine_pts[0].lerp(spine_pts[1], 0.18)
    spade_xf = Matrix.Translation(spade_c) @ Euler((math.radians(-22), math.radians(10), math.radians(12))).to_matrix().to_4x4()
    add_plate_box(bm_body, uv_body, spade_xf, Vector((0.24, 0.42, 0.045)), 0.18, "horn")

    # Muscular Digitigrade Hind & Rearing/Grounded Forelimbs
    for sgn in (-1, 1):
        # Heavy muscular thigh -> slim hock -> planted clawed foot
        hind = [
            Vector((sgn * 0.34, -0.88, 1.14)),
            Vector((sgn * 0.56, -0.52, 0.74)),
            Vector((sgn * 0.46, -1.04, 0.34)),
            Vector((sgn * 0.44, -0.84, 0.08)),
        ]
        if pose == "flight":
            hind = [p + Vector((0, -0.35, 0.38 if k > 0 else 0)) for k, p in enumerate(hind)]
        hf = frame_along(hind, Vector((0, 1, 0)))
        add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r) for (p, s, u), r in zip(hf, (0.30, 0.18, 0.12, 0.11))], segs=12, quad="scales")

        # Muscular foreleg (left leg poised forward grasping, right firmly planted!)
        lift = 0.26 if sgn < 0 else 0.0
        fore = [
            Vector((sgn * 0.38, 0.52, 1.32)),
            Vector((sgn * 0.54, 0.32, 0.84 + lift * 0.5)),
            Vector((sgn * 0.48, 0.68, 0.38 + lift * 0.8)),
            Vector((sgn * 0.48, 0.92, 0.08 + lift)),
        ]
        if pose == "flight":
            fore = [
                Vector((sgn * 0.38, 0.52, 1.32)),
                Vector((sgn * 0.48, 0.82, 0.92)),
                Vector((sgn * 0.42, 1.10, 0.70)),
                Vector((sgn * 0.38, 1.24, 0.58)),
            ]
        ff = frame_along(fore, Vector((0, 1, 0)))
        add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r) for (p, s, u), r in zip(ff, (0.24, 0.15, 0.11, 0.105))], segs=12, quad="scales")

        # 3 sharp spread talons per foot
        for f_pt in (hind[-1], fore[-1]):
            for ang in (-32, 0, 32):
                a = math.radians(ang)
                dv = Vector((math.sin(a) * 0.65, math.cos(a), -0.22)).normalized()
                cf = frame_along([f_pt, f_pt + dv * 0.20, f_pt + dv * 0.36 + Vector((0, 0, -0.05))])
                add_lofted_tube(bm_body, uv_body, [(p, s, u, r, r) for (p, s, u), r in zip(cf, (0.048, 0.030, 0.008))],
                                segs=6, quad="horn", cap_start=False, sharp_ends=True)

    bmesh.ops.recalc_face_normals(bm_body, faces=bm_body.faces)

    # 2. Iconic Angular Swept Bat-Wings (High pointed apex + deep sharp trailing scallops!)
    bm_wing = bmesh.new()
    uv_wing = bm_wing.loops.layers.uv.new("UVMap")
    w_span = 3.25 if not is_melita else 2.85
    for sgn in (-1, 1):
        asym = 1.0 if (not is_deranged or sgn > 0) else 1.15
        # Lower near-side wing slightly more open while keeping far wing cleanly lower than horn silhouette
        wri_z = 3.22 if (sgn > 0 or is_deranged) else 2.55
        wri_y = 0.62 if sgn > 0 else 0.10
        sh = Vector((sgn * 0.28, 0.62, 1.66))
        elb = Vector((sgn * 0.96 * asym, 0.18, 2.34 if sgn > 0 else 1.98))
        wri = Vector((sgn * 1.72 * asym, wri_y, wri_z))

        waf = frame_along([sh, elb, wri], Vector((0, 1, 0)))
        add_lofted_tube(bm_wing, uv_wing, [(p, s, u, r, r) for (p, s, u), r in zip(waf, (0.14, 0.10, 0.08))], segs=8, quad="scales")

        # Sharp upward thumb claw at wrist apex
        th = [wri, wri + Vector((sgn * 0.10, 0.28, 0.36)), wri + Vector((sgn * 0.12, 0.44, 0.54))]
        thf = frame_along(th)
        add_lofted_tube(bm_wing, uv_wing, [(p, s, u, r, r) for (p, s, u), r in zip(thf, (0.045, 0.025, 0.008))],
                        segs=6, quad="horn", cap_start=False, sharp_ends=True)

        # Swept-back pointed radial wing fingers creating unmistakable jagged bat-wing silhouette
        tips = [
            Vector((sgn * w_span * 1.16 * asym, -0.10, (3.62 if sgn > 0 else 2.72))),
            Vector((sgn * w_span * 1.10 * asym, -1.18, (2.98 if sgn > 0 else 2.15))),
            Vector((sgn * w_span * 0.86 * asym, -1.86, (2.10 if sgn > 0 else 1.55))),
            Vector((sgn * w_span * 0.52 * asym, -2.02, (1.32 if sgn > 0 else 1.10))),
            Vector((sgn * 0.30, -1.05, 1.18)),
        ]
        spars = []
        for idx, tip in enumerate(tips):
            if idx < 4:
                mid = wri.lerp(tip, 0.48) + Vector((sgn * 0.06, -0.05, 0.22 if idx < 2 else 0.08))
                pts = [wri, mid, tip]
                spf = frame_along(pts)
                add_lofted_tube(bm_wing, uv_wing, [(p, s, u, r, r) for (p, s, u), r in zip(spf, (0.048, 0.028, 0.010))],
                                segs=6, quad="scales", cap_start=False, sharp_ends=True)
                spars.append(pts)
            else:
                mid = elb.lerp(tip, 0.5) + Vector((sgn * 0.04, -0.14, 0.06))
                spars.append([elb, mid, tip])
        add_membrane_fan(bm_wing, uv_wing, spars, thickness=0.016, quad="wing")

    bmesh.ops.recalc_face_normals(bm_wing, faces=bm_wing.faces)

    # 3. Faceted Contoured Cobalt-Gold Armor Plates (hugging chest/shoulders, NO floating boxes!)
    bm_arm = bmesh.new()
    uv_arm = bm_arm.loops.layers.uv.new("UVMap")
    if not is_melita:
        # Tightly contoured sternum & belly plates recessed onto chest envelope
        for pos, ang_x, sz in [
            (Vector((0, 0.90, 1.46)), 40, Vector((0.68, 0.44, 0.24))),
            (Vector((0, 0.54, 1.18)), 22, Vector((0.76, 0.46, 0.26))),
            (Vector((0, 0.08, 1.06)), 10, Vector((0.58, 0.42, 0.22))),
            (Vector((0, 1.14, 1.84)), 58, Vector((0.46, 0.30, 0.20))),
        ]:
            xf = Matrix.Translation(pos) @ Euler((math.radians(ang_x), 0, 0)).to_matrix().to_4x4()
            add_plate_box(bm_arm, uv_arm, xf, sz, 0.68, "armor")
        for sgn in (-1, 1):
            p1 = Matrix.Translation(Vector((sgn * 0.42, 0.58, 1.48))) @ Euler((math.radians(18), sgn * math.radians(-38), sgn * math.radians(14))).to_matrix().to_4x4()
            add_plate_box(bm_arm, uv_arm, p1, Vector((0.36, 0.44, 0.14)), 0.65, "armor")
            br = Matrix.Translation(Vector((sgn * 0.48, 0.56, 0.68))) @ Euler((math.radians(-20), sgn * math.radians(12), 0)).to_matrix().to_4x4()
            add_plate_box(bm_arm, uv_arm, br, Vector((0.18, 0.24, 0.30)), 0.80, "armor")
            wb = Matrix.Translation(Vector((sgn * 1.72, (0.62 if sgn > 0 else 0.10), (3.24 if sgn > 0 else 2.57)))) @ Euler((math.radians(24), sgn * math.radians(-22), 0)).to_matrix().to_4x4()
            add_plate_box(bm_arm, uv_arm, wb, Vector((0.26, 0.20, 0.14)), 0.70, "armor")

    # Corrupted crystal shoulder spines & chaotic secondary lower wing blades for Deranged Dragon boss
    if is_deranged:
        for sgn in (-1, 1):
            for j, (dx, dy, dz, h, rx, ry) in enumerate([
                (0.16, 0.72, 1.98, 1.55, -28, -16),
                (0.24, 0.14, 1.85, 1.85, -24, -24),
                (0.20, -0.48, 1.62, 1.50, -28, -18),
                (0.14, -1.08, 1.44, 1.15, -34, -12),
            ]):
                xf = Matrix.Translation(Vector((sgn * dx, dy, dz))) @ Euler((math.radians(rx), sgn * math.radians(ry), 0)).to_matrix().to_4x4()
                add_plate_box(bm_arm, uv_arm, xf, Vector((0.18, 0.24, h)), 0.10, "horn")
            # Chaotic swept secondary lower wing fins clearly projecting below belly & behind hip in silhouette!
            xf2 = Matrix.Translation(Vector((sgn * 1.18, -0.35, 1.18))) @ Euler((math.radians(-16), sgn * math.radians(74), sgn * math.radians(-28))).to_matrix().to_4x4()
            add_plate_box(bm_arm, uv_arm, xf2, Vector((0.28, 1.75, 0.06)), 0.18, "wing")
            xf3 = Matrix.Translation(Vector((sgn * 0.88, -1.15, 0.92))) @ Euler((math.radians(-28), sgn * math.radians(62), sgn * math.radians(-38))).to_matrix().to_4x4()
            add_plate_box(bm_arm, uv_arm, xf3, Vector((0.22, 1.45, 0.05)), 0.18, "wing")
    bmesh.ops.recalc_face_normals(bm_arm, faces=bm_arm.faces)

    created = []
    for suffix, bm, use_subsurf, bevel_w in [
        ("body", bm_body, True, 0.0),
        ("wings", bm_wing, False, 0.0),
        ("armor", bm_arm, False, 0.014),
    ]:
        if len(bm.verts) == 0:
            bm.free()
            continue
        name = f"GEO_{variant}_{suffix}"
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        obj = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(obj)
        if mat is not None:
            obj.data.materials.append(mat)
        if use_subsurf:
            sub = obj.modifiers.new("Subsurf", "SUBSURF")
            sub.levels = 1
            sub.render_levels = 1
        elif bevel_w > 0:
            bev = obj.modifiers.new("Bevel", "BEVEL")
            bev.width = bevel_w
            bev.segments = 1
            bev.limit_method = "ANGLE"
            bev.angle_limit = math.radians(30)
        created.append(obj)

    # Ground align entire assembly together so lowest paw rests at Z = 0.0
    if pose != "flight" and created:
        bpy.context.view_layer.update()
        deps = bpy.context.evaluated_depsgraph_get()
        zmin = min((o.evaluated_get(deps).matrix_world @ v.co).z for o in created for v in o.evaluated_get(deps).data.vertices)
        for o in created:
            o.location.z -= zmin
    return created


# ---------------------------------------------------------------------------
# 3. Render Helpers
# ---------------------------------------------------------------------------
def setup_clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 32
    sc.render.resolution_x = 1024
    sc.render.resolution_y = 1024
    sc.view_settings.view_transform = "Standard"


def render_view(cam_pos, target, lens: float, out_path: Path, bg_rgb=(0.14, 0.17, 0.22), transparent=False, override_mat=None, objects=None):
    sc = bpy.context.scene
    prev = None
    if override_mat is not None and objects:
        prev = {o.name: list(o.data.materials) for o in objects}
        for o in objects:
            o.data.materials.clear()
            o.data.materials.append(override_mat)

    world = sc.world or bpy.data.worlds.new("W")
    sc.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*bg_rgb, 1.0)
    bg.inputs["Strength"].default_value = 1.0

    sc.render.film_transparent = transparent
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    sc.render.filepath = str(out_path)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = lens
    cam = bpy.data.objects.new("Cam", cam_data)
    sc.collection.objects.link(cam)
    cam.location = Vector(cam_pos)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam

    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    bpy.data.cameras.remove(cam_data)

    if prev is not None:
        for o in objects:
            o.data.materials.clear()
            for m in prev[o.name]:
                o.data.materials.append(m)


def add_three_point_lights():
    sc = bpy.context.scene
    for name, ltype, loc, rot, energy, color in [
        ("Key", "SUN", (4, 5, 6), (math.radians(40), math.radians(-20), math.radians(145)), 3.5, (1.0, 0.96, 0.92)),
        ("Fill", "AREA", (-5, 4, 2.5), (math.radians(65), 0, math.radians(-130)), 220.0, (0.68, 0.84, 1.0)),
        ("Rim", "AREA", (-2.5, -5.5, 4.5), (math.radians(56), 0, math.radians(-24)), 420.0, (0.76, 0.92, 1.0)),
    ]:
        ld = bpy.data.lights.new(name, type=ltype)
        ld.energy = energy
        ld.color = color
        if ltype == "SUN":
            ld.angle = math.radians(2.5)
        elif ltype == "AREA":
            ld.size = 4.5
        lo = bpy.data.objects.new(name, ld)
        lo.location = loc
        lo.rotation_euler = rot
        sc.collection.objects.link(lo)


def make_flat_white_mat():
    mat = bpy.data.materials.new("SilhouetteWhite")
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (1, 1, 1, 1)
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_clay_mat():
    mat = bpy.data.materials.new("ClayMat")
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.36, 0.38, 0.42, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.56
    return mat


def main():
    setup_clean_scene()
    tex_paths = build_dragon_textures(2048)

    mat_pure = make_dragon_material("PurebloodDragonMat", tex_paths, emissive_strength=2.6)
    pure_objs = build_dragon_assembly(variant="pureblood", pose="hero", mat=mat_pure)
    add_three_point_lights()
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK_DIR / "pureblood_dragon.blend"))

    clay_mat = make_clay_mat()
    sil_mat = make_flat_white_mat()

    # Hero 3/4 view + Clay view + Dramatic Open-Wing 3/4-Side Silhouette view!
    render_view((5.4, 5.2, 3.0), (0.0, -0.3, 1.68), 38.0, QC_DIR / "pure_tex.png", bg_rgb=(0.12, 0.16, 0.22))
    render_view((-5.2, 5.0, 2.8), (0.0, -0.3, 1.68), 38.0, QC_DIR / "pure_clay.png", bg_rgb=(0.24, 0.25, 0.27), override_mat=clay_mat, objects=pure_objs)
    # Slightly elevated front-side silhouette separates BOTH wings, roaring head, extended paw & sweeping S-tail!
    render_view((6.8, 3.8, 2.35), (0.0, -0.7, 1.75), 40.0, QC_DIR / "pure_sil_raw.png", bg_rgb=(0, 0, 0), transparent=True, override_mat=sil_mat, objects=pure_objs)

    for o in pure_objs:
        bpy.data.objects.remove(o, do_unlink=True)

    mat_der = make_dragon_material("DerangedDragonMat", tex_paths, tint=(0.62, 0.44, 0.78), emissive_strength=4.2)
    der_objs = build_dragon_assembly(variant="deranged", pose="hero", mat=mat_der)
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK_DIR / "deranged_dragon.blend"))
    render_view((5.6, 5.0, 3.1), (0.0, -0.3, 1.72), 38.0, QC_DIR / "deranged_tex.png", bg_rgb=(0.12, 0.10, 0.16))
    render_view((7.0, 3.4, 2.55), (0.0, -0.7, 1.82), 39.0, QC_DIR / "deranged_sil_raw.png", bg_rgb=(0, 0, 0), transparent=True, override_mat=sil_mat, objects=der_objs)
    # Save Melita slender sapphire-silver dragon blend too for Step 6 & 7
    for o in der_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    mat_mel = make_dragon_material("MelitaDragonMat", tex_paths, tint=(0.68, 0.86, 1.15), emissive_strength=2.2)
    mel_objs = build_dragon_assembly(variant="melita", pose="hero", mat=mat_mel)
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK_DIR / "melita_dragon.blend"))
    print("Blender V3 dragon renders & Melita blend complete!")


if __name__ == "__main__":
    main()
