"""Parametric Blender 5.3 CAD model, 2K Cycles PBR atlas bake, QA board, and Civ6 FBX export
for the Silver Empire World Wonder: Serene Garden / 静谧花园 (TSOD_SereneGarden).

Usage:
    blender --factory-startup --disable-autoexec -b -P mods/silver-empire/tools/serene_garden_model.py -- <work_dir>

Outputs under <work_dir>:
    serene-garden-final.blend
    audit.json
    corners.npz
    fbx/TSOD_SereneGardenTile.fbx
    fbx/TSOD_SereneGardenMovie.fbx
    textures/TSOD_SereneGarden_{B,N,G}.png
    views/{clay,hero,top,mid,far,rear,strategic}.png
    qa_serene_garden_board.png
"""

import json
import math
import os
import sys
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

NAME = "TSOD_SereneGarden"
TILE_NAME = NAME + "Tile"
MOVIE_NAME = NAME + "Movie"
FOOTPRINT = 162.0  # Canonical Civ VI Wonder hex apothem cap (matches Oath Ring)
ATLAS_SIZE = 2048
ROT_Z_DEG = -18.0  # Places bow docking bulkhead at front-left in Civ6 south-to-north view


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_cycles_device(scene):
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for backend in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = backend
        except TypeError:
            continue
        prefs.refresh_devices()
        devs = [d for d in prefs.devices if d.type == backend]
        if devs:
            for d in prefs.devices:
                d.use = d.type == backend
            scene.cycles.device = "GPU"
            print(f"[Cycles] Using {backend} GPU ({devs[0].name})", flush=True)
            return
    scene.cycles.device = "CPU"
    print("[Cycles] Using CPU", flush=True)


# =============================================================================
# PROCEDURAL SOURCE MATERIALS (for 2K Cycles Atlas Baking)
# =============================================================================

MAT_NAMES = [
    "SG_Marble",
    "SG_MarbleTrim",
    "SG_Gold",
    "SG_EmeraldDome",
    "SG_EmeraldGlow",
    "SG_SageDeck",
    "SG_Grass",
    "SG_Cypress",
    "SG_Shrub",
    "SG_Trunk",
    "SG_Water",
]


def make_procedural_materials():
    mats = {}

    def new_mat(name, col_a, col_b, rough=0.65, noise_scale=6.0, bump_strength=0.12,
                detail=4.0, z_grad=None, mix_fac=0.35):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = 0.0  # Civ6 Landmark uses BaseColor+Gloss
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

        tex_coord = nt.nodes.new("ShaderNodeTexCoord")
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = noise_scale
        noise.inputs["Detail"].default_value = detail
        noise.inputs["Roughness"].default_value = 0.62
        nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])

        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.inputs[6].default_value = (*col_a, 1.0)
        mix.inputs[7].default_value = (*col_b, 1.0)

        ramp = nt.nodes.new("ShaderNodeMapRange")
        ramp.inputs["From Min"].default_value = 0.30
        ramp.inputs["From Max"].default_value = 0.72
        ramp.inputs["To Min"].default_value = 0.0
        ramp.inputs["To Max"].default_value = mix_fac
        nt.links.new(noise.outputs["Fac"], ramp.inputs["Value"])
        nt.links.new(ramp.outputs["Result"], mix.inputs[0])

        final_col = mix.outputs[2]
        if z_grad is not None:
            z0, z1, col_top = z_grad
            sep = nt.nodes.new("ShaderNodeSeparateXYZ")
            nt.links.new(tex_coord.outputs["Object"], sep.inputs["Vector"])
            zmap = nt.nodes.new("ShaderNodeMapRange")
            zmap.clamp = True
            zmap.inputs["From Min"].default_value = z0
            zmap.inputs["From Max"].default_value = z1
            nt.links.new(sep.outputs["Z"], zmap.inputs["Value"])
            mix2 = nt.nodes.new("ShaderNodeMix")
            mix2.data_type = "RGBA"
            nt.links.new(zmap.outputs["Result"], mix2.inputs[0])
            nt.links.new(final_col, mix2.inputs[6])
            mix2.inputs[7].default_value = (*col_top, 1.0)
            final_col = mix2.outputs[2]

        nt.links.new(final_col, bsdf.inputs["Base Color"])

        if bump_strength > 0.0:
            bump = nt.nodes.new("ShaderNodeBump")
            bump.inputs["Strength"].default_value = bump_strength
            bump.inputs["Distance"].default_value = 0.04
            nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
            nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

        mats[name] = m
        return m

    # Rich Civ6-calibrated sRGB linear values (baked once with single linear->sRGB!)
    # Warm sunlit ivory marble (matches Oath Ring & 静谧花园建筑.png — ~205/255 sRGB, zero washout!)
    new_mat("SG_Marble", (0.60, 0.56, 0.47), (0.45, 0.42, 0.35), rough=0.68, noise_scale=3.2, bump_strength=0.12, mix_fac=0.50)
    # Shaded warm carved stone trim / lower keel / basin rim
    new_mat("SG_MarbleTrim", (0.40, 0.38, 0.31), (0.28, 0.26, 0.21), rough=0.74, noise_scale=4.0, bump_strength=0.16, mix_fac=0.55)
    # Rich antique champagne gold (pops vividly against white marble & emerald)
    new_mat("SG_Gold", (0.62, 0.42, 0.10), (0.40, 0.25, 0.05), rough=0.26, noise_scale=6.0, bump_strength=0.06, mix_fac=0.45)
    # Deep royal emerald-jade dome & diamond crests (exact 静谧花园建筑.png jewel tone!)
    new_mat("SG_EmeraldDome", (0.010, 0.14, 0.065), (0.030, 0.27, 0.135), rough=0.24, noise_scale=4.5, bump_strength=0.08,
            z_grad=(3.5, 4.5, (0.045, 0.34, 0.165)), mix_fac=0.65)
    # Deep recessed emerald crystal slots & glowing sanctuary core
    new_mat("SG_EmeraldGlow", (0.008, 0.18, 0.09), (0.04, 0.40, 0.20), rough=0.20, noise_scale=5.0, bump_strength=0.05, mix_fac=0.70)
    # Dark sage-emerald inlaid garden court deck stone (contrasts crisply with ivory walkways!)
    new_mat("SG_SageDeck", (0.045, 0.12, 0.075), (0.08, 0.18, 0.11), rough=0.70, noise_scale=5.5, bump_strength=0.14, mix_fac=0.60)
    # Vibrant sunlit emerald garden lawn turf
    new_mat("SG_Grass", (0.04, 0.18, 0.015), (0.09, 0.29, 0.03), rough=0.86, noise_scale=8.0, bump_strength=0.18, mix_fac=0.70)
    # Deep rich sculpted elven cypress foliage with sunlit emerald tips
    new_mat("SG_Cypress", (0.015, 0.085, 0.008), (0.042, 0.165, 0.018), rough=0.84, noise_scale=10.0, bump_strength=0.22,
            z_grad=(1.65, 3.65, (0.085, 0.26, 0.032)), mix_fac=0.65)
    # Bright trimmed boxwood shrubs
    new_mat("SG_Shrub", (0.038, 0.165, 0.015), (0.095, 0.30, 0.032), rough=0.84, noise_scale=12.0, bump_strength=0.20, mix_fac=0.65)
    # Tree trunk bark
    new_mat("SG_Trunk", (0.11, 0.065, 0.032), (0.06, 0.035, 0.018), rough=0.90, noise_scale=12.0, bump_strength=0.22, mix_fac=0.60)
    # Tranquil deep emerald-teal pond water
    new_mat("SG_Water", (0.018, 0.11, 0.105), (0.045, 0.21, 0.18), rough=0.14, noise_scale=3.8, bump_strength=0.07, mix_fac=0.65)

    return mats


# =============================================================================
# PARAMETRIC BMESH HELPERS (100% Closed Manifold Solids)
# =============================================================================

def mat_idx(name):
    return MAT_NAMES.index(name)


def add_elliptic_loft(bm, profiles, segs=64, mat_name="SG_Marble", cap_bottom=True, cap_top=True,
                      smooth=True, offset=(0.0, 0.0, 0.0), rot_z=0.0):
    """Build a closed manifold lofted solid from list of (rx, ry, z) cross-section rings."""
    ox, oy, oz = offset
    ca, sa = math.cos(rot_z), math.sin(rot_z)
    rings = []
    mi = mat_idx(mat_name)
    for rx, ry, z in profiles:
        ring = []
        for i in range(segs):
            th = 2.0 * math.pi * i / segs
            lx = rx * math.cos(th)
            ly = ry * math.sin(th)
            wx = ox + lx * ca - ly * sa
            wy = oy + lx * sa + ly * ca
            ring.append(bm.verts.new((wx, wy, oz + z)))
        rings.append(ring)

    faces = []
    for r0, r1 in zip(rings[:-1], rings[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            f = bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
            f.material_index = mi
            f.smooth = smooth
            faces.append(f)

    if cap_bottom:
        c = bm.verts.new((ox, oy, oz + profiles[0][2]))
        r0 = rings[0]
        for i in range(segs):
            j = (i + 1) % segs
            f = bm.faces.new((c, r0[j], r0[i]))
            f.material_index = mi
            f.smooth = False
            faces.append(f)

    if cap_top:
        c = bm.verts.new((ox, oy, oz + profiles[-1][2]))
        rt = rings[-1]
        for i in range(segs):
            j = (i + 1) % segs
            f = bm.faces.new((c, rt[i], rt[j]))
            f.material_index = mi
            f.smooth = False
            faces.append(f)

    return faces


def add_elliptic_ring_wall(bm, loop_profile, segs=64, mat_name="SG_Marble", smooth_side=False,
                           arc_start=0.0, arc_end=2.0 * math.pi):
    """Sweep a closed 2D cross-section [(scale_r_x, scale_r_y, z), ...] around an ellipse or arc.
    For closed full ring, arc_end - arc_start == 2*pi; for partial arc, caps both ends cleanly.
    """
    mi = mat_idx(mat_name)
    full = abs((arc_end - arc_start) - 2.0 * math.pi) < 1e-5
    n_steps = segs if full else segs + 1
    k = len(loop_profile)
    sections = []
    for s in range(n_steps):
        th = arc_start + (arc_end - arc_start) * (s / segs)
        ct, st = math.cos(th), math.sin(th)
        sec = []
        for rx, ry, z in loop_profile:
            sec.append(bm.verts.new((rx * ct, ry * st, z)))
        sections.append(sec)

    n_pairs = segs if full else segs
    for s in range(n_pairs):
        s0 = sections[s]
        s1 = sections[(s + 1) % n_steps] if full else sections[s + 1]
        for j in range(k):
            jn = (j + 1) % k
            f = bm.faces.new((s0[j], s1[j], s1[jn], s0[jn]))
            f.material_index = mi
            f.smooth = smooth_side

    if not full:
        # Cap start & end cross-sections
        f0 = bm.faces.new(list(reversed(sections[0])))
        f0.material_index = mi
        f1 = bm.faces.new(sections[-1])
        f1.material_index = mi


def add_box(bm, center, size, mat_name="SG_Marble", rot_euler=(0.0, 0.0, 0.0), bevel=0.0):
    """Create a closed manifold box (optionally beveled) placed at center with Euler rotation."""
    sx, sy, sz = size
    mat = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    if bevel <= 0.0:
        ret = bmesh.ops.create_cube(bm, size=1.0, matrix=mat @ Matrix.Diagonal((sx, sy, sz, 1.0)))
        verts = set(ret["verts"])
        mi = mat_idx(mat_name)
        for f in bm.faces:
            if all(v in verts for v in f.verts):
                f.material_index = mi
                f.smooth = False
        return

    # Build in temporary bmesh so bevel doesn't touch existing geometry
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0, matrix=Matrix.Diagonal((sx, sy, sz, 1.0)))
    bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    bmesh.ops.transform(tmp, matrix=mat, verts=tmp.verts)
    mi = mat_idx(mat_name)
    vmap = [bm.verts.new(v.co) for v in tmp.verts]
    for f in tmp.faces:
        nf = bm.faces.new([vmap[v.index] for v in f.verts])
        nf.material_index = mi
        nf.smooth = False
    tmp.free()


def add_prism_extrude(bm, poly_2d, z0, z1, mat_name="SG_Marble", bevel_top=0.0):
    """Extrude a CCW 2D polygon cleanly from z0 to z1 with optional top chamfer."""
    mi = mat_idx(mat_name)
    n = len(poly_2d)
    cx = sum(p[0] for p in poly_2d) / n
    cy = sum(p[1] for p in poly_2d) / n

    b_verts = [bm.verts.new((x, y, z0)) for x, y in poly_2d]
    if bevel_top > 0.0:
        m_verts = [bm.verts.new((x, y, z1 - bevel_top)) for x, y in poly_2d]
        t_verts = []
        for x, y in poly_2d:
            dx, dy = cx - x, cy - y
            d = math.hypot(dx, dy)
            inset = min(bevel_top, d * 0.45)
            t_verts.append(bm.verts.new((x + dx / max(d, 1e-6) * inset, y + dy / max(d, 1e-6) * inset, z1)))
        rings = [b_verts, m_verts, t_verts]
    else:
        t_verts = [bm.verts.new((x, y, z1)) for x, y in poly_2d]
        rings = [b_verts, t_verts]

    for r0, r1 in zip(rings[:-1], rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
            f.material_index = mi
            f.smooth = False

    # Bottom cap (fan around center)
    cb = bm.verts.new((cx, cy, z0))
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((cb, b_verts[j], b_verts[i]))
        f.material_index = mi
        f.smooth = False

    # Top cap (fan around center)
    ct = bm.verts.new((cx, cy, z1))
    rt = rings[-1]
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((ct, rt[i], rt[j]))
        f.material_index = mi
        f.smooth = False


def add_diamond_crest(bm, center, normal_xy_angle, scale=1.0):
    """Ornate protruding beveled ivory shield + gold bezel + emerald faceted diamond crystal."""
    cx, cy, cz = center
    rot = Matrix.Translation((cx, cy, cz)) @ Matrix.Rotation(normal_xy_angle, 4, "Z")

    def place_oct_diamond(w, h, d_back, d_front, tip_scale, mat_name):
        mi = mat_idx(mat_name)
        # Local +X points outward along hull normal, Y is horizontal tangent, Z is vertical
        back_pts = [
            (d_back, 0.0, h),
            (d_back, w, 0.0),
            (d_back, 0.0, -h),
            (d_back, -w, 0.0),
        ]
        front_pts = [
            (d_front, 0.0, h * tip_scale),
            (d_front, w * tip_scale, 0.0),
            (d_front, 0.0, -h * tip_scale),
            (d_front, -w * tip_scale, 0.0),
        ]
        vb = [bm.verts.new(rot @ Vector(p)) for p in back_pts]
        vf = [bm.verts.new(rot @ Vector(p)) for p in front_pts]
        for i in range(4):
            j = (i + 1) % 4
            f = bm.faces.new((vb[i], vb[j], vf[j], vf[i]))
            f.material_index = mi
            f.smooth = False
        f_back = bm.faces.new((vb[3], vb[2], vb[1], vb[0]))
        f_back.material_index = mi
        f_front = bm.faces.new((vf[0], vf[1], vf[2], vf[3]))
        f_front.material_index = mi

    # Outer ivory shield housing (embedded deeply into hull)
    place_oct_diamond(0.36 * scale, 0.56 * scale, -0.18 * scale, 0.16 * scale, 0.78, "SG_Marble")
    # Middle gold bezel
    place_oct_diamond(0.24 * scale, 0.42 * scale, 0.08 * scale, 0.21 * scale, 0.75, "SG_Gold")
    # Faceted emerald crystal centerpiece
    place_oct_diamond(0.16 * scale, 0.30 * scale, 0.15 * scale, 0.28 * scale, 0.18, "SG_EmeraldGlow")


def add_cypress_tree(bm, x, y, z_base, height=1.8, max_radius=0.34, seed=0):
    """Build a sleek flame-shaped sculpted elven cypress tree (exact silhouette of 静谧花园建筑.png)."""
    # Short trunk embedded into lawn mound
    add_elliptic_loft(
        bm,
        [(max_radius * 0.24, max_radius * 0.24, 0.0),
         (max_radius * 0.18, max_radius * 0.18, height * 0.20)],
        segs=8,
        mat_name="SG_Trunk",
        smooth=True,
        offset=(x, y, z_base - 0.06),
    )

    # Continuous sculpted organic flame-tapered cypress crown with gentle ruffled vertical ribs
    n_rings = 14
    segs = 12
    mi = mat_idx("SG_Cypress")
    rings = []
    for k in range(n_rings):
        t = k / (n_rings - 1)  # 0 at foliage base -> 1 at flame tip
        z_cur = z_base + height * (0.10 + 0.90 * t)
        # Sleek teardrop-flame envelope: rapid swell at bottom 22%, long graceful concave taper to pointed tip!
        if t < 0.24:
            env = math.sin((t / 0.24) * math.pi * 0.5) ** 0.72
            r_env = max_radius * (0.28 + 0.72 * env)
        else:
            u = (t - 0.24) / 0.76
            r_env = max_radius * ((1.0 - u) ** 1.18)
        r_env = max(0.012, r_env)
        # Gentle sculpted foliage ripples (both vertical & azimuthal) so light catches rich leaf clusters
        v_wave = 1.0 + 0.075 * math.sin(t * math.pi * 7.5 + seed) * (1.0 - 0.75 * t)
        ring = []
        for i in range(segs):
            th = 2.0 * math.pi * i / segs + t * 0.85 + seed * 0.5
            a_wave = 1.0 + 0.11 * math.cos(5.0 * th + seed) * (1.0 - 0.6 * t) + 0.05 * math.sin(3.0 * th - t * 6.0)
            r_pt = r_env * v_wave * a_wave
            ring.append(bm.verts.new((x + r_pt * math.cos(th), y + r_pt * math.sin(th), z_cur)))
        rings.append(ring)

    for r0, r1 in zip(rings[:-1], rings[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            f = bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
            f.material_index = mi
            f.smooth = True

    cb = bm.verts.new((x, y, z_base + height * 0.08))
    ct = bm.verts.new((x, y, z_base + height * 1.02))
    for i in range(segs):
        j = (i + 1) % segs
        fb = bm.faces.new((cb, rings[0][j], rings[0][i]))
        fb.material_index = mi
        ft = bm.faces.new((ct, rings[-1][i], rings[-1][j]))
        ft.material_index = mi
        ft.smooth = True


def add_shrub(bm, x, y, z_base, radius=0.22, seed=0):
    """Sculpted rounded boxwood cushion shrub."""
    mi = mat_idx("SG_Shrub")
    tmp = bmesh.new()
    bmesh.ops.create_icosphere(tmp, subdivisions=2, radius=radius)
    for v in tmp.verts:
        ang = math.atan2(v.co.y, v.co.x)
        bump = 1.0 + 0.10 * math.sin(3.0 * ang + seed) * math.cos(2.0 * v.co.z / max(radius, 1e-4))
        v.co.x *= bump
        v.co.y *= bump
        v.co.z = (v.co.z * 0.78 + radius * 0.55) * bump
        v.co += Vector((x, y, z_base - 0.04))
    vmap = [bm.verts.new(v.co) for v in tmp.verts]
    for f in tmp.faces:
        nf = bm.faces.new([vmap[v.index] for v in f.verts])
        nf.material_index = mi
        nf.smooth = True
    tmp.free()


# =============================================================================
# BUILD COMPONENT A: TSOD_SereneGardenTile (Pond, Hull, Bulkhead, Deck, 4 Beds)
# =============================================================================

def build_tile_bmesh():
    bm = bmesh.new()

    # 1. Grounded Tranquil Forest Pond & Mossy Stone Basin Plinth (Z = 0.000 .. 0.18)
    # Guarantees Z_min == 0.000 cleanly on both flat and hilly Civ6 plots!
    add_elliptic_loft(
        bm,
        [
            (5.42, 3.86, 0.000),
            (5.48, 3.92, 0.06),
            (5.32, 3.78, 0.15),
            (5.05, 3.58, 0.14),
        ],
        segs=56,
        mat_name="SG_MarbleTrim",
        smooth=True,
    )
    # Tranquil emerald-teal reflection water surface filling the basin
    add_elliptic_loft(
        bm,
        [
            (5.12, 3.64, 0.05),
            (5.12, 3.64, 0.135),
        ],
        segs=48,
        mat_name="SG_Water",
        smooth=True,
    )

    # 2. Stepped Curved Anti-Gravity Keel Underside (Z = 0.08 .. 0.72)
    # Central lower emerald anti-gravity emitter core seated into the pond
    add_elliptic_loft(
        bm,
        [
            (1.65, 1.25, 0.08),
            (2.25, 1.65, 0.24),
            (3.45, 2.45, 0.44),
            (4.78, 3.40, 0.62),
            (5.52, 3.92, 0.74),
        ],
        segs=56,
        mat_name="SG_MarbleTrim",
        smooth=True,
    )
    # Recessed emerald anti-gravity glow band under the keel
    add_elliptic_loft(
        bm,
        [
            (2.15, 1.58, 0.17),
            (2.50, 1.82, 0.24),
            (2.42, 1.76, 0.32),
        ],
        segs=40,
        mat_name="SG_EmeraldGlow",
        smooth=True,
    )
    # Gold ring bezel around anti-gravity keel
    add_elliptic_loft(
        bm,
        [
            (3.38, 2.40, 0.39),
            (3.64, 2.58, 0.45),
            (3.54, 2.52, 0.51),
        ],
        segs=48,
        mat_name="SG_Gold",
        smooth=True,
    )
    # 12 Curved structural keel ribs radiating underneath the oval hull
    for i in range(12):
        th = 2.0 * math.pi * i / 12.0
        # Skip exact bow bulkhead underside where bulkhead takes over
        rx, ry = 4.45 * math.cos(th), 3.16 * math.sin(th)
        ang = math.atan2(ry, rx)
        add_box(bm, (rx * 0.86, ry * 0.86, 0.52), (1.75, 0.28, 0.24),
                mat_name="SG_Marble", rot_euler=(0.0, -0.18, ang), bevel=0.04)

    # 3. Main Belted Ivory-White Oval Hull (Z = 0.70 .. 1.54)
    # Lower hull armor belt
    add_elliptic_loft(
        bm,
        [
            (5.45, 3.88, 0.68),
            (5.78, 4.12, 0.78),
            (5.86, 4.18, 0.90),
            (5.72, 4.08, 0.94),
        ],
        segs=64,
        mat_name="SG_Marble",
        smooth=True,
    )
    # Recessed mid-belt dark emerald horizontal viewport / energy channel
    add_elliptic_loft(
        bm,
        [
            (5.68, 4.04, 0.90),
            (5.70, 4.06, 1.22),
        ],
        segs=64,
        mat_name="SG_EmeraldGlow",
        smooth=True,
    )
    # Gold horizontal frame rails top & bottom of emerald viewport band
    for zg in (0.91, 1.21):
        add_elliptic_loft(
            bm,
            [(5.74, 4.09, zg - 0.03), (5.82, 4.15, zg), (5.74, 4.09, zg + 0.03)],
            segs=64,
            mat_name="SG_Gold",
            smooth=True,
        )
    # Upper hull armor belt + chamfered lip (hollow ring wall so interior sage deck stays cleanly exposed!)
    upper_hull_prof = [
        (5.30, 3.66, 1.20),
        (5.72, 4.08, 1.20),
        (5.90, 4.21, 1.28),
        (5.92, 4.22, 1.46),
        (5.80, 4.14, 1.56),
        (5.30, 3.66, 1.56),
    ]
    add_elliptic_ring_wall(bm, upper_hull_prof, segs=64, mat_name="SG_Marble", smooth_side=False)

    # 12 Vertical Ivory Armor Ribs segmenting the emerald belt (just like 静谧花园建筑.png!)
    for i in range(12):
        th = math.radians(15.0 + 30.0 * i)
        px, py = 5.79 * math.cos(th), 4.12 * math.sin(th)
        # Outward ellipse normal direction
        nx, ny = math.cos(th) / 5.79, math.sin(th) / 4.12
        n_ang = math.atan2(ny, nx)
        add_box(bm, (px, py, 1.06), (0.34, 0.34, 0.56),
                mat_name="SG_Marble", rot_euler=(0.0, 0.0, n_ang), bevel=0.04)

    # 5 Ornate Faceted Emerald-and-Gold Diamond Crest Medallions around the hull belt
    for deg in (0.0, 58.0, 122.0, 238.0, 302.0):
        th = math.radians(deg)
        px, py = 5.80 * math.cos(th), 4.13 * math.sin(th)
        nx, ny = math.cos(th) / 5.80, math.sin(th) / 4.13
        n_ang = math.atan2(ny, nx)
        add_diamond_crest(bm, (px, py, 1.10), n_ang, scale=1.08)

    # 4. Upper Deck Parapet Ring Wall (Z = 1.46 .. 1.84)
    # Closed cross-section swept 360° cleanly forming raised oval garden rim!
    parapet_prof = [
        (5.32, 3.68, 1.40),
        (5.82, 4.14, 1.40),
        (5.86, 4.18, 1.54),
        (5.76, 4.10, 1.76),
        (5.60, 3.96, 1.82),
        (5.40, 3.76, 1.76),
        (5.32, 3.68, 1.62),
    ]
    add_elliptic_ring_wall(bm, parapet_prof, segs=64, mat_name="SG_Marble", smooth_side=False)
    # Thin golden trim line crowning the parapet rim
    gold_cap_prof = [
        (5.54, 3.90, 1.80),
        (5.64, 4.00, 1.80),
        (5.62, 3.98, 1.85),
        (5.56, 3.92, 1.85),
    ]
    add_elliptic_ring_wall(bm, gold_cap_prof, segs=64, mat_name="SG_Gold", smooth_side=False)

    # 10 Small Emerald Diamond Inlays along the inner parapet wall
    for deg in (25, 65, 115, 155, 205, 245, 295, 335, 0, 180):
        th = math.radians(deg)
        px, py = 5.34 * math.cos(th), 3.70 * math.sin(th)
        nx, ny = -math.cos(th) / 5.34, -math.sin(th) / 3.70
        n_ang = math.atan2(ny, nx)
        add_diamond_crest(bm, (px, py, 1.62), n_ang, scale=0.38)

    # 5. Signature Bow Docking Bulkhead at -X end (exact callback to Sacred Stars Temple!)
    # Deeply interlocked into the oval hull (x = -6.36 .. -5.05, zero gap!)
    # Main central docking block
    add_box(bm, (-5.78, 0.0, 1.24), (1.16, 1.20, 1.18), mat_name="SG_Marble", bevel=0.10)
    # Flanking stepped docking clamps
    for sy in (-0.86, 0.86):
        add_box(bm, (-5.66, sy, 1.16), (1.02, 0.62, 1.04), mat_name="SG_Marble", bevel=0.08)
        # Vertical recessed emerald lock-slot on each flanking clamp
        add_box(bm, (-6.12, sy, 1.14), (0.16, 0.24, 0.64), mat_name="SG_EmeraldGlow", bevel=0.02)
        add_box(bm, (-6.08, sy, 1.14), (0.16, 0.32, 0.74), mat_name="SG_Gold", bevel=0.02)
    # Tall central vertical emerald lock-slot + gold framing on bow face & top bevel
    add_box(bm, (-6.32, 0.0, 1.20), (0.16, 0.38, 0.88), mat_name="SG_EmeraldGlow", bevel=0.02)
    add_box(bm, (-6.26, 0.0, 1.20), (0.16, 0.48, 0.98), mat_name="SG_Gold", bevel=0.02)
    # Top sloped emerald inlay strip bridging bow bulkhead onto deck
    add_box(bm, (-5.62, 0.0, 1.82), (0.82, 0.42, 0.10), mat_name="SG_Gold", rot_euler=(0.0, 0.14, 0.0), bevel=0.02)
    add_box(bm, (-5.62, 0.0, 1.85), (0.72, 0.28, 0.08), mat_name="SG_EmeraldGlow", rot_euler=(0.0, 0.14, 0.0), bevel=0.01)

    # 6. Deck Surface, Cross Walkways & Central Ring Plaza (Z = 1.38 .. 1.50)
    # Recessed dark sage-emerald tiled garden court floor (clearly visible around the beds & walkways!)
    add_elliptic_loft(
        bm,
        [(5.36, 3.72, 1.24), (5.36, 3.72, 1.435)],
        segs=56,
        mat_name="SG_SageDeck",
        smooth=False,
    )
    # Outer ivory-marble perimeter walkway ring inside the parapet (sleek frame around sage court)
    outer_walk_prof = [
        (4.94, 3.38, 1.40),
        (5.36, 3.72, 1.40),
        (5.36, 3.72, 1.47),
        (4.96, 3.40, 1.47),
    ]
    add_elliptic_ring_wall(bm, outer_walk_prof, segs=56, mat_name="SG_Marble", smooth_side=False)

    # Cross walkways along X (major) and Y (minor) axes (ivory marble border + sage center inlay!)
    add_box(bm, (0.0, 0.0, 1.445), (10.10, 0.72, 0.065), mat_name="SG_Marble", bevel=0.015)
    add_box(bm, (0.0, 0.0, 1.445), (0.72, 6.90, 0.065), mat_name="SG_Marble", bevel=0.015)
    # Dark sage runner inlay down center of cross walkways
    add_box(bm, (0.0, 0.0, 1.468), (9.80, 0.34, 0.03), mat_name="SG_SageDeck")
    add_box(bm, (0.0, 0.0, 1.468), (0.34, 6.60, 0.03), mat_name="SG_SageDeck")
    # Gold accent edge strips along cross walkways
    for s in (-0.33, 0.33):
        add_box(bm, (0.0, s, 1.472), (9.90, 0.045, 0.03), mat_name="SG_Gold")
        add_box(bm, (s, 0.0, 1.472), (0.045, 6.75, 0.03), mat_name="SG_Gold")

    # Central circular plaza apron surrounding the pavilion dais
    add_elliptic_loft(
        bm,
        [(2.08, 2.08, 1.40), (2.06, 2.06, 1.48)],
        segs=40,
        mat_name="SG_Marble",
        smooth=False,
    )
    # Decorative inlaid dark sage ring inside the plaza
    plaza_ring = [
        (1.68, 1.68, 1.45),
        (1.92, 1.92, 1.45),
        (1.92, 1.92, 1.495),
        (1.68, 1.68, 1.495),
    ]
    add_elliptic_ring_wall(bm, plaza_ring, segs=40, mat_name="SG_SageDeck", smooth_side=False)

    # 7. Four Symmetrical Curved-Quadrant Garden Beds + 12 Sculpted Cypresses + 28 Boxwood Shrubs
    # Placed cleanly in the 4 quadrants between cross walkways (|x| > 0.56, |y| > 0.56) and outside central plaza (r > 2.18)
    bed_specs = [
        # (sx, sy, seed_base) for all 4 symmetrical quadrants
        (-1.0,  1.0, 10),
        (-1.0, -1.0, 20),
        ( 1.0,  1.0, 30),
        ( 1.0, -1.0, 40),
    ]

    for sx, sy, sbase in bed_specs:
        # Build clean rounded-teardrop quadrant polygon in first quadrant then reflect by (sx, sy)
        pts_q1 = []
        # Inner corner near plaza & walkways -> curved outer rim following oval contour -> inner edge
        # Outer arc along ellipse (4.42, 2.94) from angle 16 deg to 74 deg
        n_outer = 14
        for i in range(n_outer + 1):
            a = math.radians(17.0 + 55.0 * (i / n_outer))
            pts_q1.append((4.42 * math.cos(a), 2.94 * math.sin(a)))
        # Inner curved notch wrapping around central plaza radius 2.28
        n_inner = 8
        for i in range(n_inner + 1):
            a = math.radians(72.0 - 54.0 * (i / n_inner))
            px = max(0.62, 2.26 * math.cos(a))
            py = max(0.62, 2.26 * math.sin(a))
            pts_q1.append((px, py))

        poly = [(sx * px, sy * py) for px, py in pts_q1]
        # Ensure CCW winding for clean outward normals
        area2 = sum((poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1])
                    for i in range(len(poly)))
        if area2 < 0:
            poly.reverse()

        # White-marble raised garden curb
        add_prism_extrude(bm, poly, 1.40, 1.60, mat_name="SG_Marble", bevel_top=0.05)

        # Inset lush emerald grass mound slightly inside the curb
        cx = sum(p[0] for p in poly) / len(poly)
        cy = sum(p[1] for p in poly) / len(poly)
        grass_poly = [(cx + (px - cx) * 0.88, cy + (py - cy) * 0.88) for px, py in poly]
        add_prism_extrude(bm, grass_poly, 1.46, 1.68, mat_name="SG_Grass", bevel_top=0.09)

        # 3 Sculpted Cypress Trees per bed (sleek tall, medium, compact — exact 静谧花园建筑.png!)
        trees_q1 = [
            (2.86, 1.30, 2.18, 0.32),  # Tall centerpiece cypress
            (2.05, 1.85, 1.70, 0.27),  # Medium inner-side cypress
            (3.48, 0.96, 1.32, 0.23),  # Compact outer-tip cypress
        ]
        for k, (tx, ty, th, tr) in enumerate(trees_q1):
            add_cypress_tree(bm, sx * tx, sy * ty, 1.64, height=th, max_radius=tr, seed=sbase + k * 3)

        # 7 Sculpted Trimmed Boxwood Shrubs nestled around cypress bases
        shrubs_q1 = [
            (2.42, 0.96, 0.23),
            (3.16, 1.64, 0.21),
            (1.62, 2.08, 0.19),
            (3.84, 1.06, 0.18),
            (2.60, 1.98, 0.20),
            (2.96, 0.88, 0.17),
            (2.28, 1.42, 0.22),
        ]
        for k, (bx, by, br) in enumerate(shrubs_q1):
            add_shrub(bm, sx * bx, sy * by, 1.63, radius=br, seed=sbase + 100 + k * 5)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# =============================================================================
# BUILD COMPONENT B: TSOD_SereneGardenMovie (Central Vaulted Emerald Pavilion)
# =============================================================================

def build_movie_bmesh():
    bm = bmesh.new()

    # 1. 3-Tier Stepped Circular Ivory-Marble Dais (Z = 1.42 .. 1.92)
    # Note: Base extends cleanly to Z = 1.42 (flush on plaza) AND add a subtle grounding pedestal
    # core down to Z = 0.08? Wait: WonderMovie sits on top of TileBase at (0,0,0) and during
    # construction timelapse Movie renders first; wait — in Oath Ring, Movie had Z_min=0.0 (central dais)!
    # Let's include a compact central octagonal sanctuary foundation column under the dais down to Z=0.0
    # (completely hidden inside the TileBase hull once completed, AND satisfies Z_min == 0.000 cleanly!).
    add_elliptic_loft(
        bm,
        [(1.25, 1.25, 0.000), (1.35, 1.35, 1.44)],
        segs=16,
        mat_name="SG_MarbleTrim",
        smooth=False,
    )
    # Three stepped dais rings
    dais_steps = [
        (1.64, 1.42, 1.58),
        (1.46, 1.56, 1.74),
        (1.30, 1.72, 1.90),
    ]
    for r, z0, z1 in dais_steps:
        add_elliptic_loft(bm, [(r, r, z0), (r - 0.02, r - 0.02, z1)], segs=36, mat_name="SG_Marble", smooth=False)
        # Subtle gold nosing trim on each step
        add_elliptic_loft(
            bm,
            [(r - 0.03, r - 0.03, z1 - 0.025), (r - 0.005, r - 0.005, z1 - 0.01), (r - 0.03, r - 0.03, z1 + 0.005)],
            segs=36,
            mat_name="SG_Gold",
            smooth=False,
        )

    # 2. Interior Emerald Sanctuary Fountain & Crystal Pillar (visible through open gothic arches!)
    add_elliptic_loft(
        bm,
        [(0.64, 0.64, 1.88), (0.68, 0.68, 2.02), (0.60, 0.60, 2.06)],
        segs=24,
        mat_name="SG_Marble",
        smooth=False,
    )
    add_elliptic_loft(
        bm,
        [(0.55, 0.55, 1.96), (0.55, 0.55, 2.04)],
        segs=24,
        mat_name="SG_Water",
        smooth=False,
    )
    # Faceted glowing emerald sanctuary crystal pillar in pavilion heart
    add_elliptic_loft(
        bm,
        [
            (0.26, 0.26, 1.98),
            (0.32, 0.32, 2.48),
            (0.24, 0.24, 2.98),
            (0.02, 0.02, 3.26),
        ],
        segs=6,
        mat_name="SG_EmeraldGlow",
        smooth=False,
    )
    # Gold collar around crystal base
    add_elliptic_loft(
        bm,
        [(0.34, 0.34, 2.02), (0.38, 0.38, 2.12), (0.30, 0.30, 2.20)],
        segs=12,
        mat_name="SG_Gold",
        smooth=False,
    )

    # 3. Hexagonal Gothic Open-Air White-Marble Rotunda (Z = 1.88 .. 3.58, radius = 1.06)
    n_sides = 6
    r_pier = 1.06
    for i in range(n_sides):
        th = math.radians(30.0 + 60.0 * i)
        px, py = r_pier * math.cos(th), r_pier * math.sin(th)
        # Stepped pier plinth
        add_box(bm, (px, py, 1.98), (0.32, 0.32, 0.20), mat_name="SG_Marble", rot_euler=(0.0, 0.0, th), bevel=0.03)
        # Main vertical buttressed pier shaft
        add_box(bm, (px, py, 2.66), (0.24, 0.22, 1.24), mat_name="SG_Marble", rot_euler=(0.0, 0.0, th), bevel=0.03)
        # Outer stepped gothic buttress fin
        bx, by = (r_pier + 0.10) * math.cos(th), (r_pier + 0.10) * math.sin(th)
        add_box(bm, (bx, by, 2.44), (0.14, 0.14, 0.92), mat_name="SG_MarbleTrim", rot_euler=(0.0, 0.0, th), bevel=0.02)
        # Gilded pier capital & pinnacle crown
        add_box(bm, (px, py, 3.30), (0.30, 0.28, 0.14), mat_name="SG_Gold", rot_euler=(0.0, 0.0, th), bevel=0.02)
        # Corner pinnacle finial rising above entablature
        add_elliptic_loft(
            bm,
            [(0.11, 0.11, 3.34), (0.12, 0.12, 3.58), (0.015, 0.015, 3.86)],
            segs=6,
            mat_name="SG_Marble",
            smooth=False,
            offset=(px, py, 0.0),
            rot_z=th,
        )

    # 6 Pointed Gothic Arches & Triangular Gable Pediments spanning between piers
    for i in range(n_sides):
        th0 = math.radians(30.0 + 60.0 * i)
        th1 = math.radians(30.0 + 60.0 * ((i + 1) % n_sides))
        th_mid = math.radians(60.0 + 60.0 * i)
        p0 = Vector((r_pier * math.cos(th0), r_pier * math.sin(th0), 0.0))
        p1 = Vector((r_pier * math.cos(th1), r_pier * math.sin(th1), 0.0))
        mid = (p0 + p1) * 0.5
        span = (p1 - p0).length

        # Two sloped gothic arch / gable arms rising UPWARD to a crisp pointed ^ peak at Z = 3.68!
        for side_sign in (-1.0, 1.0):
            # Quarter point along bay from pier toward midpoint
            pa = mid + (p0 - mid) * 0.52 if side_sign < 0 else mid + (p1 - mid) * 0.52
            # Negative side_sign raises midpoint (+Z) into an upward pointed gothic ^ gable!
            tilt = -side_sign * math.radians(38.0)
            # Ivory arch/gable bar
            add_box(
                bm,
                (pa.x, pa.y, 3.42),
                (0.24, span * 0.62, 0.17),
                mat_name="SG_Marble",
                rot_euler=(tilt, 0.0, th_mid),
                bevel=0.03,
            )
            # Gold gothic trim molding along outer arch ridge
            ox, oy = pa.x + 0.08 * math.cos(th_mid), pa.y + 0.08 * math.sin(th_mid)
            add_box(
                bm,
                (ox, oy, 3.46),
                (0.14, span * 0.60, 0.07),
                mat_name="SG_Gold",
                rot_euler=(tilt, 0.0, th_mid),
                bevel=0.01,
            )

        # Horizontal cornice entablature tying the rotunda ring
        add_box(bm, (mid.x, mid.y, 3.44), (0.26, span * 0.96, 0.18),
                mat_name="SG_Marble", rot_euler=(0.0, 0.0, th_mid), bevel=0.02)

    # Upper circular drum ring seated cleanly on top of the hexagonal rotunda
    add_elliptic_loft(
        bm,
        [(0.96, 0.96, 3.34), (1.06, 1.06, 3.46), (1.04, 1.04, 3.56)],
        segs=36,
        mat_name="SG_Marble",
        smooth=False,
    )
    add_elliptic_loft(
        bm,
        [(1.04, 1.04, 3.52), (1.10, 1.10, 3.57), (1.04, 1.04, 3.62)],
        segs=36,
        mat_name="SG_Gold",
        smooth=False,
    )

    # 4. Iconic Ribbed Emerald-Jade Dome (Z = 3.54 .. 4.56, radius = 1.04)
    dome_prof = []
    n_lat = 12
    for k in range(n_lat + 1):
        t = k / n_lat  # 0 at equator -> 1 at crown
        ang = t * (math.pi * 0.5)
        # Slightly pointed elven ogive dome profile
        r_cur = 1.04 * (math.cos(ang) ** 0.86)
        z_cur = 3.54 + 1.02 * math.sin(ang)
        dome_prof.append((max(0.03, r_cur), max(0.03, r_cur), z_cur))
    add_elliptic_loft(bm, dome_prof, segs=36, mat_name="SG_EmeraldDome", smooth=True)

    # 12 Raised Champagne-Gold Meridian Ribs embracing the emerald dome
    for i in range(12):
        th = 2.0 * math.pi * i / 12.0
        for k in range(n_lat - 1):
            t0 = k / n_lat
            t1 = (k + 1) / n_lat
            tm = 0.5 * (t0 + t1)
            a0, a1, am = t0 * math.pi * 0.5, t1 * math.pi * 0.5, tm * math.pi * 0.5
            r0, z0 = 1.055 * (math.cos(a0) ** 0.86), 3.54 + 1.035 * math.sin(a0)
            r1, z1 = 1.055 * (math.cos(a1) ** 0.86), 3.54 + 1.035 * math.sin(a1)
            rm, zm = 0.5 * (r0 + r1), 0.5 * (z0 + z1)
            seg_len = math.hypot(r1 - r0, z1 - z0) + 0.04
            pitch = math.atan2(r0 - r1, z1 - z0)
            add_box(
                bm,
                (rm * math.cos(th), rm * math.sin(th), zm),
                (0.06, 0.055, seg_len),
                mat_name="SG_Gold",
                rot_euler=(0.0, -pitch, th),
            )

    # 5. Gothic Lantern Turret & Tall Ivory-Gold Needle Spire (Z = 4.42 .. 6.18)
    # Base ring of lantern
    add_elliptic_loft(
        bm,
        [(0.44, 0.44, 4.42), (0.48, 0.48, 4.52), (0.42, 0.42, 4.60)],
        segs=12,
        mat_name="SG_Gold",
        smooth=False,
    )
    # Inner glowing emerald lantern core
    add_elliptic_loft(
        bm,
        [(0.28, 0.28, 4.54), (0.26, 0.26, 5.06), (0.14, 0.14, 5.24)],
        segs=6,
        mat_name="SG_EmeraldGlow",
        smooth=False,
    )
    # 6 Slender ivory-white gothic lantern ribs & mini-gables framing the emerald lancet windows
    for i in range(6):
        th = math.radians(30.0 + 60.0 * i)
        px, py = 0.34 * math.cos(th), 0.34 * math.sin(th)
        add_box(bm, (px, py, 4.84), (0.12, 0.10, 0.58),
                mat_name="SG_Marble", rot_euler=(0.0, 0.10, th), bevel=0.015)
        # Mini corner pinnacle
        add_elliptic_loft(
            bm,
            [(0.06, 0.06, 5.08), (0.01, 0.01, 5.34)],
            segs=6,
            mat_name="SG_Marble",
            smooth=False,
            offset=(px * 0.94, py * 0.94, 0.0),
            rot_z=th,
        )

    # Tall slender octagonal gothic needle spire crowning the entire wonder!
    add_elliptic_loft(
        bm,
        [
            (0.32, 0.32, 5.04),
            (0.24, 0.24, 5.36),
            (0.14, 0.14, 5.74),
            (0.05, 0.05, 6.06),
            (0.012, 0.012, 6.24),
        ],
        segs=8,
        mat_name="SG_Marble",
        smooth=False,
    )
    # Gold collar ring near spire crown
    add_elliptic_loft(
        bm,
        [(0.27, 0.27, 5.26), (0.31, 0.31, 5.31), (0.25, 0.25, 5.36)],
        segs=12,
        mat_name="SG_Gold",
        smooth=False,
    )

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# =============================================================================
# MESH CREATION, UV PACKING, CYCLES 2K ATLAS BAKING & EXPORT
# =============================================================================

def bmesh_to_object(name, bm, mats):
    # Rotate around Z so bow bulkhead faces front-left in Civ6 isometric view
    bmesh.ops.rotate(bm, cent=(0.0, 0.0, 0.0), matrix=Matrix.Rotation(math.radians(ROT_Z_DEG), 3, "Z"), verts=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)

    # Audit topology before exporting
    non_manifold = sum(1 for e in bm.edges if not e.is_manifold)
    boundary = sum(1 for e in bm.edges if e.is_boundary)
    zs = [v.co.z for v in bm.verts]
    zmin = min(zs)
    if abs(zmin) > 1e-6:
        bmesh.ops.translate(bm, vec=(0.0, 0.0, -zmin), verts=bm.verts)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    for mname in MAT_NAMES:
        mesh.materials.append(mats[mname])

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj, {"tris": len(mesh.polygons), "verts": len(mesh.vertices),
                 "non_manifold": non_manifold, "boundary": boundary}


def unwrap_shared_atlas(objs):
    """Unwrap Tile + Movie together into ONE non-overlapping 0..1 UV atlas."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(52.0), island_margin=0.008, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake_pass(objs, img, bake_type, samples=16, pass_filter=None):
    scene = bpy.context.scene
    scene.cycles.samples = samples
    scene.render.bake.margin = 16
    scene.render.bake.margin_type = "EXTEND"
    scene.render.bake.use_clear = False

    # Clear image once before baking all objects sequentially into the shared atlas
    if bake_type == "NORMAL":
        img.pixels[:] = [0.5, 0.5, 1.0, 1.0] * (ATLAS_SIZE * ATLAS_SIZE)
    else:
        img.pixels[:] = [0.0, 0.0, 0.0, 1.0] * (ATLAS_SIZE * ATLAS_SIZE)

    # Wire temporary active Image Texture node into EVERY material so Cycles bakes into `img`
    temp_nodes = []
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        nt = m.node_tree
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        for n in nt.nodes:
            n.select = False
        node.select = True
        nt.nodes.active = node
        temp_nodes.append((nt, node))

    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]

    kwargs = {"type": bake_type}
    if pass_filter is not None:
        kwargs["pass_filter"] = pass_filter
    bpy.ops.object.bake(**kwargs)

    for nt, node in temp_nodes:
        nt.nodes.remove(node)


def dilate_image(arr, valid, iters=12):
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


def save_np_png(arr_u8, path: Path, is_rgb=True):
    """Save HxWx3 or HxW uint8 numpy array to PNG using Blender's native image writer (no PIL needed)."""
    h, w = arr_u8.shape[:2]
    im = bpy.data.images.new("_tmp_save", width=w, height=h, alpha=False)
    im.colorspace_settings.name = "Non-Color"
    if is_rgb:
        rgba = np.ones((h, w, 4), dtype=np.float32)
        rgba[..., :3] = arr_u8[::-1].astype(np.float32) / 255.0
    else:
        g = arr_u8[::-1].astype(np.float32) / 255.0
        rgba = np.ones((h, w, 4), dtype=np.float32)
        rgba[..., 0] = g
        rgba[..., 1] = g
        rgba[..., 2] = g
    im.pixels.foreach_set(rgba.ravel())
    im.filepath_raw = str(path)
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def bake_atlas_textures(objs, tex_dir: Path):
    tex_dir.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("BakeWorld")
    scene.world.use_nodes = True
    scene.world.light_settings.distance = 1.6

    def make_img(name, non_color=False):
        im = bpy.data.images.new(name, width=ATLAS_SIZE, height=ATLAS_SIZE, alpha=False, float_buffer=True)
        im.colorspace_settings.name = "Non-Color" if non_color else "sRGB"
        return im

    im_diff = make_img("bake_diff", non_color=True)  # Keep linear float buffer so we apply linear->sRGB ONCE!
    im_ao = make_img("bake_ao", non_color=True)
    im_nrm = make_img("bake_nrm", non_color=True)
    im_rgh = make_img("bake_rgh", non_color=True)

    print("[Bake] Baking DIFFUSE...", flush=True)
    bake_pass(objs, im_diff, "DIFFUSE", samples=8, pass_filter={"COLOR"})
    print("[Bake] Baking AO...", flush=True)
    bake_pass(objs, im_ao, "AO", samples=32)
    print("[Bake] Baking NORMAL...", flush=True)
    bake_pass(objs, im_nrm, "NORMAL", samples=8)
    print("[Bake] Baking ROUGHNESS...", flush=True)
    bake_pass(objs, im_rgh, "ROUGHNESS", samples=8)

    def to_np(im):
        a = np.array(im.pixels[:], dtype=np.float32).reshape(ATLAS_SIZE, ATLAS_SIZE, 4)[::-1, :, :3]
        return np.clip(a, 0.0, 1.0)

    diff_lin = to_np(im_diff)
    ao = to_np(im_ao)[..., 0:1]
    nrm = to_np(im_nrm)
    rgh = to_np(im_rgh)[..., 0:1]

    # Convert linear diffuse * sculpted AO to sRGB for Civ6 BaseColor
    # Soft AO curve (0.48..1.05) gives rich architectural crevice shadows without crushing dark greens
    ao_factor = np.clip(0.46 + 0.58 * (ao ** 0.85), 0.42, 1.04)
    bc_lin = np.clip(diff_lin * ao_factor, 0.0, 1.0)
    # Standard linear -> sRGB
    bc_srgb = np.where(bc_lin <= 0.0031308, bc_lin * 12.92, 1.055 * np.power(np.maximum(bc_lin, 1e-8), 1.0 / 2.4) - 0.055)
    bc_srgb = np.clip(bc_srgb, 0.0, 1.0)

    # Dilate any remaining untouched gutter pixels cleanly
    valid = diff_lin.max(axis=-1) > 0.002
    bc_srgb = dilate_image(bc_srgb, valid, iters=10)
    nrm = dilate_image(nrm, valid, iters=10)
    rgh = dilate_image(rgh, valid, iters=10)

    # Normalize normal vectors cleanly (enforce Z >= 0.55)
    nv = nrm * 2.0 - 1.0
    nv[..., 2] = np.maximum(nv[..., 2], 0.55)
    nv /= np.maximum(np.linalg.norm(nv, axis=-1, keepdims=True), 1e-6)
    nrm_out = np.clip(nv * 0.5 + 0.5, 0.0, 1.0)

    # Civ6 Gloss = 1 - Roughness (calibrated 0.10..0.88)
    gloss = np.clip(1.0 - rgh[..., 0], 0.10, 0.88)

    b_path = tex_dir / f"{NAME}_B.png"
    n_path = tex_dir / f"{NAME}_N.png"
    g_path = tex_dir / f"{NAME}_G.png"
    save_np_png(np.rint(bc_srgb * 255.0).astype(np.uint8), b_path, is_rgb=True)
    save_np_png(np.rint(nrm_out * 255.0).astype(np.uint8), n_path, is_rgb=True)
    save_np_png(np.rint(gloss * 255.0).astype(np.uint8), g_path, is_rgb=False)

    for im in (im_diff, im_ao, im_nrm, im_rgh):
        bpy.data.images.remove(im)

    return b_path, n_path, g_path


def make_baked_atlas_material(b_path: Path, n_path: Path, g_path: Path):
    m = bpy.data.materials.new(NAME)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 0.0
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tb = nt.nodes.new("ShaderNodeTexImage")
    tb.image = bpy.data.images.load(str(b_path))
    tb.image.colorspace_settings.name = "sRGB"
    nt.links.new(tb.outputs["Color"], bsdf.inputs["Base Color"])

    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = bpy.data.images.load(str(n_path))
    tn.image.colorspace_settings.name = "Non-Color"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 1.0
    nt.links.new(tn.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    tg = nt.nodes.new("ShaderNodeTexImage")
    tg.image = bpy.data.images.load(str(g_path))
    tg.image.colorspace_settings.name = "Non-Color"
    inv = nt.nodes.new("ShaderNodeInvert")
    nt.links.new(tg.outputs["Color"], inv.inputs["Color"])
    nt.links.new(inv.outputs["Color"], bsdf.inputs["Roughness"])

    return m


# =============================================================================
# QA SHOWCASE & STRATEGIC VIEW RENDERING (BLENDER_EEVEE — Blender 5.3+)
# =============================================================================

def make_clay_material():
    m = bpy.data.materials.new("QA_Clay")
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.56, 0.56, 0.56, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.52
    return m


def make_grass_hex_backdrop():
    """Temporary Civ6 grass hex ground plane for Mid/Far zoom distance QA."""
    bm = bmesh.new()
    r = 18.0
    verts = [bm.verts.new((r * math.cos(math.radians(60 * i + 30)),
                           r * math.sin(math.radians(60 * i + 30)), -0.005)) for i in range(6)]
    bm.faces.new(verts)
    mesh = bpy.data.meshes.new("QA_GrassHex")
    bm.to_mesh(mesh)
    bm.free()
    m = bpy.data.materials.new("QA_GrassMat")
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.20, 0.34, 0.14, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.92
    mesh.materials.append(m)
    obj = bpy.data.objects.new("QA_GrassHex", mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def render_qa_views(objs, atlas_mat, work: Path):
    views = work / "views"
    views.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 48
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    # Lighting: crisp Civ6 sunlit daylight
    sun_d = bpy.data.lights.new("QA_Sun", "SUN")
    sun_d.energy = 2.8
    sun_d.color = (1.0, 0.94, 0.84)
    sun_d.angle = math.radians(2.2)
    sun = bpy.data.objects.new("QA_Sun", sun_d)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(46), math.radians(12), math.radians(38))

    fill_d = bpy.data.lights.new("QA_Fill", "SUN")
    fill_d.energy = 0.55
    fill_d.color = (0.76, 0.88, 1.0)
    fill = bpy.data.objects.new("QA_Fill", fill_d)
    scene.collection.objects.link(fill)
    fill.rotation_euler = (math.radians(55), math.radians(-10), math.radians(-135))

    world = bpy.data.worlds.new("QA_World")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.30, 0.38, 0.48, 1.0)
    bg.inputs["Strength"].default_value = 0.55
    scene.world = world

    cam_d = bpy.data.cameras.new("QA_Cam")
    cam = bpy.data.objects.new("QA_Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def point_cam(az_deg, el_deg, dist, target=(0.0, 0.0, 2.2), lens=50.0, ortho=False, ortho_scale=15.0):
        a, e = math.radians(az_deg), math.radians(el_deg)
        d = Vector((math.cos(e) * math.sin(a), -math.cos(e) * math.cos(a), math.sin(e)))
        cam_d.type = "ORTHO" if ortho else "PERSP"
        cam_d.lens = lens
        cam_d.ortho_scale = ortho_scale
        cam.location = Vector(target) + d * dist
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()

    def snap(fname, w, h, transparent=False):
        scene.render.resolution_x, scene.render.resolution_y = w, h
        scene.render.film_transparent = transparent
        scene.render.image_settings.file_format = "PNG"
        scene.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
        out = views / fname
        scene.render.filepath = str(out)
        bpy.ops.render.render(write_still=True)
        return out

    # 1. Bare Clay 3/4 Hero (verify geometry, silhouette, bevels with zero texture disguise!)
    clay = make_clay_material()
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(clay)
    point_cam(az_deg=0.0, el_deg=30.0, dist=18.5, target=(0.0, 0.0, 2.1), lens=52.0)
    p_clay = snap("clay.png", 960, 640, transparent=False)

    # Assign baked atlas material for all textured renders
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(atlas_mat)

    # 2. Textured 3/4 Hero (matching 静谧花园建筑.png angle!)
    point_cam(az_deg=0.0, el_deg=30.0, dist=18.5, target=(0.0, 0.0, 2.1), lens=52.0)
    p_hero = snap("hero.png", 960, 640, transparent=False)

    # 3. Rear / Opposite 3/4 View (verify 360-degree completeness)
    point_cam(az_deg=155.0, el_deg=28.0, dist=18.5, target=(0.0, 0.0, 2.1), lens=52.0)
    p_rear = snap("rear.png", 960, 640, transparent=False)

    # 4. Strategic View Transparent Render (for Civ6 StrategicView 256x256 sprites!)
    point_cam(az_deg=0.0, el_deg=46.0, dist=24.0, target=(0.0, 0.0, 1.8), ortho=True, ortho_scale=14.4)
    p_strat = snap("strategic.png", 768, 768, transparent=True)

    # 5. Top-Down Orthographic + Civ6 Mid-Zoom + Far Strategic Zoom on grass hex
    hex_bg = make_grass_hex_backdrop()
    point_cam(az_deg=0.0, el_deg=89.0, dist=24.0, target=(0.0, 0.0, 1.8), ortho=True, ortho_scale=15.0)
    p_top = snap("top.png", 960, 640, transparent=False)

    point_cam(az_deg=0.0, el_deg=42.0, dist=23.5, target=(0.0, 0.0, 1.6), lens=45.0)
    p_mid = snap("mid.png", 960, 640, transparent=False)

    point_cam(az_deg=0.0, el_deg=48.0, dist=46.0, target=(0.0, 0.0, 1.5), lens=45.0)
    p_far = snap("far.png", 960, 640, transparent=False)

    # Clean up temporary QA scene objects
    for tmp_o in (hex_bg, sun, fill, cam):
        bpy.data.objects.remove(tmp_o, do_unlink=True)
    print("RENDERED QA VIEWS IN:", views, flush=True)


# =============================================================================
# CIV6 FBX + CORNERS.NPZ EXPORT (Matches oath_ring_model.py / oath_ring_civ6.py)
# =============================================================================

def hex_apothem(points):
    """Max projection along the 6 flat-top hex normals (same formula as oath_ring_model.py)."""
    angles = [math.radians(30 + 60 * k) for k in range(6)]
    return max(float(np.abs(points[:, 0] * math.cos(a) + points[:, 1] * math.sin(a)).max()) for a in angles)


def export_civ6_fbx(objs, work: Path):
    fbx_dir = work / "fbx"
    fbx_dir.mkdir(parents=True, exist_ok=True)

    # Compute uniform scale from combined footprint to Civ6 FOOTPRINT = 162.0 FGX units
    all_pts = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in objs])
    apothem = hex_apothem(all_pts)
    scale = FOOTPRINT / apothem
    print(f"[Civ6 Export] Source hex apothem={apothem:.4f} -> scale={scale:.6f} (target {FOOTPRINT})", flush=True)

    stored = {}
    report = {"source_hex_apothem": round(apothem, 4), "scale_applied": round(scale, 6), "meshes": {}}

    for o in objs:
        # Bake scale cleanly into vertex coordinates
        o.scale = (scale, scale, scale)
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

        mesh = o.data
        assert not mesh.validate() and len(mesh.uv_layers) == 1 and len(mesh.materials) == 1
        mesh.calc_tangents()

        n_polys = len(mesh.polygons)
        n_loops = len(mesh.loops)
        assert n_loops == n_polys * 3, "Mesh must be triangulated"

        v_idx = np.empty(n_loops, np.int32)
        mesh.loops.foreach_get("vertex_index", v_idx)
        verts = np.empty(len(mesh.vertices) * 3, np.float32)
        mesh.vertices.foreach_get("co", verts)
        pos = verts.reshape(-1, 3)[v_idx].reshape(n_polys, 3, 3)

        norm = np.empty(n_loops * 3, np.float32)
        mesh.loops.foreach_get("normal", norm)
        norm = norm.reshape(n_polys, 3, 3)

        uv = np.empty(n_loops * 2, np.float32)
        mesh.uv_layers.active.data.foreach_get("uv", uv)
        uv = uv.reshape(n_polys, 3, 2)

        tan = np.empty(n_loops * 3, np.float32)
        mesh.loops.foreach_get("tangent", tan)
        tan = tan.reshape(n_polys, 3, 3)

        bsign = np.empty(n_loops, np.float32)
        mesh.loops.foreach_get("bitangent_sign", bsign)
        bitan = (np.cross(norm.reshape(-1, 3), tan.reshape(-1, 3)) * bsign[:, None]).reshape(n_polys, 3, 3)

        stored[f"{o.name}_pos"] = pos.copy()
        stored[f"{o.name}_n"] = norm.copy()
        stored[f"{o.name}_uv"] = uv.copy()
        stored[f"{o.name}_t"] = tan.copy()
        stored[f"{o.name}_b"] = bitan.copy()

        fbx_path = fbx_dir / f"{o.name}.fbx"
        bpy.ops.export_scene.fbx(
            filepath=str(fbx_path),
            use_selection=True,
            object_types={"MESH"},
            axis_forward="Y",
            axis_up="Z",
            global_scale=1.0,
            apply_unit_scale=True,
            apply_scale_options="FBX_SCALE_UNITS",
            mesh_smooth_type="FACE",
            use_tspace=True,
            bake_anim=False,
            path_mode="AUTO",
            embed_textures=False,
        )

        pts = pos.reshape(-1, 3)
        report["meshes"][o.name] = {
            "triangles": n_polys,
            "vertices": len(mesh.vertices),
            "bounds_min": pts.min(0).round(4).tolist(),
            "bounds_max": pts.max(0).round(4).tolist(),
            "hex_apothem": round(hex_apothem(pts), 4),
        }

    np.savez_compressed(work / "corners.npz", **stored)
    return report


def main():
    work = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
    work.mkdir(parents=True, exist_ok=True)

    clear_scene()
    setup_cycles_device(bpy.context.scene)
    mats = make_procedural_materials()

    bm_tile = build_tile_bmesh()
    bm_movie = build_movie_bmesh()

    obj_tile, topo_tile = bmesh_to_object(TILE_NAME, bm_tile, mats)
    obj_movie, topo_movie = bmesh_to_object(MOVIE_NAME, bm_movie, mats)
    objs = [obj_tile, obj_movie]

    print(f"[Geometry] {TILE_NAME}: {topo_tile}", flush=True)
    print(f"[Geometry] {MOVIE_NAME}: {topo_movie}", flush=True)

    unwrap_shared_atlas(objs)
    b_path, n_path, g_path = bake_atlas_textures(objs, work / "textures")
    atlas_mat = make_baked_atlas_material(b_path, n_path, g_path)

    # Render QA board BEFORE scaling to 162 Civ6 units (camera distances calibrated for meters)
    render_qa_views(objs, atlas_mat, work)

    # Export Civ6 scaled FBXs + corners.npz
    export_report = export_civ6_fbx(objs, work)
    audit = {
        "topology": {TILE_NAME: topo_tile, MOVIE_NAME: topo_movie},
        "civ6_export": export_report,
    }
    (work / "audit.json").write_text(json.dumps(audit, indent=2) + "\n", encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(work / "serene-garden-final.blend"), compress=True)
    print("[DONE] Audit:", json.dumps(audit, indent=2), flush=True)


if __name__ == "__main__":
    main()
