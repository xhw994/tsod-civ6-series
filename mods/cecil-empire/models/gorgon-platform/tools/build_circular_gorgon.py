"""Build the Clean Circular Gorgon Platform CAD Chassis & Simplified 3-Module Superstructure.

Matches Cecil Empire aesthetic (Dawn of the World + Dragon-Rider circular anti-gravity saucer base +
Calibrator Prism Cannon + simplified Sanctuary Telemetry Spire + Hector Forge).
Discards the non-canon quadrilateral/glass solar-station portrait layout.

Outputs:
  models/cecil-empire/models/gorgon-platform/parts/gorgon_v2_base.blend
  models/cecil-empire/models/gorgon-platform/renders/cad-v2/*.png

Run:
  blender -b --factory-startup --python tools/build_circular_gorgon.py
"""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec

OUT_PARTS = spec.PARTS_DIR
OUT_RENDERS = spec.RENDERS_DIR / "cad-v2"
OUT_PARTS.mkdir(parents=True, exist_ok=True)
OUT_RENDERS.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def ensure_collection(name: str, parent=None):
    if name in bpy.data.collections:
        return bpy.data.collections[name]
    col = bpy.data.collections.new(name)
    (parent or bpy.context.scene.collection).children.link(col)
    return col


def make_mat(name: str, rgba, metallic=0.45, roughness=0.42, emission=None, emission_strength=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None and emission_strength > 0:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def make_materials():
    # Physical Cecil Empire palette: dark gunmetal slate, brushed steel/ivory-silver, antique brass trim, luminous cyan mana & warm amber forge
    return [
        make_mat("MAT_Cecil_Gunmetal", (0.14, 0.17, 0.21, 1.0), metallic=0.80, roughness=0.35),      # 0
        make_mat("MAT_Cecil_Steel", (0.46, 0.50, 0.56, 1.0), metallic=0.72, roughness=0.34),         # 1
        make_mat("MAT_Cecil_IvoryArmor", (0.64, 0.65, 0.68, 1.0), metallic=0.25, roughness=0.46),    # 2
        make_mat("MAT_Cecil_BrassTrim", (0.72, 0.61, 0.39, 1.0), metallic=0.82, roughness=0.28),     # 3
        make_mat("MAT_Cecil_CyanMana", (0.28, 0.86, 1.00, 1.0), metallic=0.05, roughness=0.16,
                 emission=(0.24, 0.86, 1.00, 1.0), emission_strength=2.8),                           # 4
        make_mat("MAT_Cecil_AmberForge", (1.00, 0.56, 0.16, 1.0), metallic=0.08, roughness=0.24,
                 emission=(1.00, 0.50, 0.12, 1.0), emission_strength=2.6),                           # 5
        make_mat("MAT_Cecil_RedNav", (1.00, 0.14, 0.14, 1.0), metallic=0.05, roughness=0.20,
                 emission=(1.00, 0.12, 0.10, 1.0), emission_strength=2.6),                           # 6
        make_mat("MAT_Cecil_DarkCanopy", (0.07, 0.13, 0.20, 1.0), metallic=0.15, roughness=0.10),    # 7
    ]


def assign_clean_uvs(bm):
    """Normalized bbox triplanar UVs mapped cleanly inside [0.02, 0.98] without clamping or zero-area UVs."""
    uv_layer = bm.loops.layers.uv.verify()
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    x0, dx = min(xs), max(max(xs) - min(xs), 1e-4)
    y0, dy = min(ys), max(max(ys) - min(ys), 1e-4)
    z0, dz = min(zs), max(max(zs) - min(zs), 1e-4)
    span = max(dx, dy, dz)
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            nx = (co.x - x0) / span
            ny = (co.y - y0) / span
            nz = (co.z - z0) / span
            if az >= ax and az >= ay:
                u, v = nx, ny
            elif ay >= ax and ay >= az:
                u, v = nx, nz
            else:
                u, v = ny, nz
            loop[uv_layer].uv = (0.02 + 0.96 * u, 0.02 + 0.96 * v)


def add_lathe(bm, profile_rz, segs=48, center=(0.0, 0.0, 0.0), rot_euler=(0, 0, 0), mat_index=0, cap_bot=True, cap_top=True):
    """Build a watertight surface of revolution from [(r, z), ...] points (all r > 0)."""
    cx0, cy0, cz0 = center
    rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    xform = Matrix.Translation(Vector((cx0, cy0, cz0))) @ rot
    rings = []
    for r, z in profile_rz:
        assert r > 1e-5, f"Lathe radius must stay positive to avoid degenerate caps: {r}"
        ring = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            p = xform @ Vector((r * math.cos(a), r * math.sin(a), z))
            ring.append(bm.verts.new(p))
        rings.append(ring)

    faces = []
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            f = bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
            f.material_index = mat_index
            faces.append(f)
    if cap_bot:
        f = bm.faces.new(tuple(reversed(rings[0])))
        f.material_index = mat_index
        faces.append(f)
    if cap_top:
        f = bm.faces.new(tuple(rings[-1]))
        f.material_index = mat_index
        faces.append(f)
    return faces


def add_ring_collar(bm, section_rz, segs=48, center=(0.0, 0.0, 0.0), mat_index=0):
    """Build a watertight hollow circular collar by sweeping a closed cross-section [(r, z), ...]."""
    cx0, cy0, cz0 = center
    m = len(section_rz)
    rings = []
    for i in range(segs):
        a = 2.0 * math.pi * i / segs
        ca, sa = math.cos(a), math.sin(a)
        rings.append([bm.verts.new((cx0 + r * ca, cy0 + r * sa, cz0 + z)) for (r, z) in section_rz])

    faces = []
    for i in range(segs):
        ni = (i + 1) % segs
        for k in range(m):
            nk = (k + 1) % m
            f = bm.faces.new((rings[i][k], rings[ni][k], rings[ni][nk], rings[i][nk]))
            f.material_index = mat_index
            faces.append(f)
    return faces


def add_torus(bm, center_z: float, major_r: float, minor_r: float, major_segs=48, minor_segs=10, mat_index=4, flatten_z=0.45, center_xy=(0.0, 0.0)):
    cx0, cy0 = center_xy
    rings = []
    for i in range(major_segs):
        t = 2.0 * math.pi * i / major_segs
        ct, st = math.cos(t), math.sin(t)
        ring = []
        for j in range(minor_segs):
            p = 2.0 * math.pi * j / minor_segs
            r = major_r + minor_r * math.cos(p)
            ring.append(bm.verts.new((cx0 + r * ct, cy0 + r * st, center_z + minor_r * math.sin(p) * flatten_z)))
        rings.append(ring)
    faces = []
    for i in range(major_segs):
        ni = (i + 1) % major_segs
        for j in range(minor_segs):
            nj = (j + 1) % minor_segs
            f = bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
            f.material_index = mat_index
            faces.append(f)
    return faces


def add_box(bm, center: Vector, size: Vector, rot_euler=(0, 0, 0), mat_index=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((size.x, size.y, size.z, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    for f in faces:
        f.material_index = mat_index
    return faces


def add_cylinder(bm, center: Vector, r_bot: float, r_top: float, height: float, segs=16, rot_euler=(0, 0, 0), mat_index=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r_bot, radius2=r_top, depth=height, matrix=mat)
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    for f in faces:
        f.material_index = mat_index
    return faces


def add_loft(bm, poly_list_with_xform, mat_index=0):
    """Loft closed polygon cross-sections along a spine, closing front & rear ends."""
    rings = [[bm.verts.new(p) for p in ring] for ring in poly_list_with_xform]
    m = len(rings[0])
    faces = []
    for k in range(len(rings) - 1):
        a, b = rings[k], rings[k + 1]
        for i in range(m):
            ni = (i + 1) % m
            f = bm.faces.new((a[i], a[ni], b[ni], b[i]))
            f.material_index = mat_index
            faces.append(f)
    f0 = bm.faces.new(tuple(reversed(rings[0])))
    f1 = bm.faces.new(tuple(rings[-1]))
    f0.material_index = mat_index
    f1.material_index = mat_index
    faces.extend([f0, f1])
    return faces


def finalize_obj(name: str, bm, col, mat_list, sharp_deg=34.0):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    assign_clean_uvs(bm)

    mesh = bpy.data.meshes.new(name)
    for m in mat_list:
        mesh.materials.append(m)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    col.objects.link(obj)
    obj.rotation_mode = "XYZ"

    bm2 = bmesh.new()
    bm2.from_mesh(mesh)
    thresh = math.radians(sharp_deg)
    for f in bm2.faces:
        f.smooth = True
    for e in bm2.edges:
        e.smooth = (len(e.link_faces) == 2 and e.link_faces[0].normal.angle(e.link_faces[1].normal, 0.0) < thresh)
    bm2.to_mesh(mesh)
    bm2.free()

    wn = obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    wn.mode = "FACE_AREA"
    wn.weight = 65
    wn.keep_sharp = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=wn.name)
    obj.select_set(False)
    return obj


def audit_obj(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    boundary = sum(1 for e in bm.edges if len(e.link_faces) == 1)
    non_man = sum(1 for e in bm.edges if len(e.link_faces) > 2 or len(e.link_faces) == 0)
    loose = sum(1 for v in bm.verts if len(v.link_faces) == 0)
    vol = bm.calc_volume()
    tris = sum(max(1, len(f.verts) - 2) for f in bm.faces)
    uv_layer = bm.loops.layers.uv.active
    zero_uv = 0
    if uv_layer:
        for f in bm.faces:
            uvs = [l[uv_layer].uv for l in f.loops]
            if len(uvs) >= 3:
                a = abs((uvs[1].x - uvs[0].x) * (uvs[2].y - uvs[0].y) - (uvs[2].x - uvs[0].x) * (uvs[1].y - uvs[0].y))
                if a < 1e-9:
                    zero_uv += 1
    bm.free()
    return {
        "tris": tris,
        "boundary_edges": boundary,
        "non_manifold_edges": non_man,
        "loose_verts": loose,
        "volume": round(vol, 6),
        "zero_uv_faces": zero_uv,
    }


def build_gorgon_v2(mats):
    col = ensure_collection("Gorgon Platform LOD0")
    R = spec.ASSEMBLY_SPEC["disc_radius"]       # 0.460
    z_deck = spec.ASSEMBLY_SPEC["deck_z"]       # 0.340
    z_rim = spec.ASSEMBLY_SPEC["rim_top_z"]     # 0.366
    z_belly = spec.ASSEMBLY_SPEC["belly_z"]     # 0.235

    # 1) GEO-gorgon_disc_chassis: Circular Stepped Saucer Disc Base + Cyan Magic Circuit Belt + 6 Docking Lugs
    bm = bmesh.new()
    # Sleek saucer main disc body (48-seg smooth circular revolution!)
    add_lathe(bm, [
        (R * 0.42, z_belly - 0.012),
        (R * 0.70, z_belly + 0.008),
        (R * 0.90, z_belly + 0.036),
        (R * 0.99, z_deck - 0.036),
        (R * 1.00, z_deck - 0.012),
        (R * 0.96, z_deck + 0.004),
    ], segs=48, mat_index=0)

    # Outer beveled armored coaming ring wrapping the circular perimeter smoothly
    add_ring_collar(bm, [
        (R * 0.97, z_deck - 0.012),
        (R * 0.97, z_rim - 0.008),
        (R * 0.955, z_rim),
        (R * 0.875, z_rim),
        (R * 0.86, z_rim - 0.008),
        (R * 0.86, z_deck - 0.010),
    ], segs=48, mat_index=1)

    # Brass outer crest trim ring + inner circular command ring
    add_ring_collar(bm, [
        (R * 0.945, z_rim - 0.003),
        (R * 0.945, z_rim + 0.004),
        (R * 0.885, z_rim + 0.004),
        (R * 0.885, z_rim - 0.003),
    ], segs=48, mat_index=3)

    # Glowing cyan magic-circuit ring recessed along the upper saucer rim belt (classic Dawn-of-the-Sword rim glow)
    add_torus(bm, z_deck - 0.022, R * 0.985, 0.009, major_segs=48, minor_segs=6, mat_index=4, flatten_z=0.55)
    # Flush glowing cyan concentric ring inlaid on inner deck around central hub
    add_torus(bm, z_deck + 0.004, R * 0.35, 0.005, major_segs=40, minor_segs=6, mat_index=4, flatten_z=0.45)

    # Clean 3-way structural radial deck ribs at 30 deg, 150 deg, 270 deg (-Y Forward):
    # Creates three completely open 120-deg bays:
    #   Bay A (Port-Fwd, ~210 deg): Dragon-Rider Launch Pad
    #   Bay B (Starboard-Fwd, ~330 deg): Calibrator Arcane Cannon
    #   Bay C (Aft, ~90 deg): Hector Smelter & Cargo Hold
    for i in range(3):
        ang = math.radians(120.0 * i + 30.0)
        rx, ry = (R * 0.59) * math.cos(ang), (R * 0.59) * math.sin(ang)
        add_box(bm, Vector((rx, ry, z_deck + 0.008)), Vector((R * 0.54, 0.024, 0.018)), rot_euler=(0, 0, ang), mat_index=1)
        add_box(bm, Vector((rx, ry, z_deck + 0.015)), Vector((R * 0.50, 0.009, 0.008)), rot_euler=(0, 0, ang), mat_index=3)

    # 6 Circular Chamfered Rim Emitter Nodes & Edge Docking Brackets (60 deg spacing)
    for i in range(6):
        ang = math.radians(60.0 * i + 30.0)
        lx, ly = (R * 0.985) * math.cos(ang), (R * 0.985) * math.sin(ang)
        # Beveled cylindrical docking pylon & brass collar lug protruding subtly from rim waist
        add_cylinder(bm, Vector((lx, ly, z_deck - 0.014)), 0.026, 0.022, 0.022, segs=10, mat_index=1)
        add_cylinder(bm, Vector((lx * 1.03, ly * 1.03, z_deck - 0.014)), 0.016, 0.016, 0.015, segs=10, mat_index=3)
        # Flush tapered armored bracket saddle hugging the circular rim
        cx, cy = (R * 0.915) * math.cos(ang), (R * 0.915) * math.sin(ang)
        add_box(bm, Vector((cx, cy, z_rim - 0.002)), Vector((0.062, 0.024, 0.014)), rot_euler=(0, 0, ang), mat_index=0)

    # Central stepped circular plinth for Sanctuary / Command Hub
    add_lathe(bm, [
        (0.132, z_deck - 0.006),
        (0.128, z_deck + 0.016),
        (0.118, z_deck + 0.022),
    ], segs=36, mat_index=1)

    obj_chassis = finalize_obj("GEO-gorgon_disc_chassis", bm, col, mats)

    # 2) GEO-gorgon_propulsion: Smooth Curved Underside Reactor Spire + 6 Circular Thruster Bells
    bm = bmesh.new()
    # Sleek tapered saucer keel cone (clean Dawn of the World / Dragon-Rider style inverted spire!)
    add_lathe(bm, [
        (0.012, spec.ASSEMBLY_SPEC["keel_tip_z"]),
        (0.034, 0.095),
        (0.072, 0.145),
        (0.138, 0.195),
        (0.220, z_belly + 0.015),
    ], segs=32, mat_index=0)
    # Glowing cyan reactor collar around lower spire waist
    add_torus(bm, 0.132, 0.062, 0.009, major_segs=28, minor_segs=8, mat_index=4, flatten_z=0.6)
    # Stepped brass armor collar halfway up keel
    add_ring_collar(bm, [
        (0.105, 0.172),
        (0.118, 0.176),
        (0.128, 0.188),
        (0.112, 0.190),
    ], segs=28, mat_index=3)

    # 6 Circular Anti-Gravity Thruster Nacelles arranged symmetrically on circular ring
    for i in range(6):
        ang = math.radians(60.0 * i + 30.0)
        pr = R * 0.68
        px, py = pr * math.cos(ang), pr * math.sin(ang)
        # Tapered nacelle strut embedded into circular saucer underbelly
        add_lathe(bm, [
            (0.034, z_belly - 0.076),
            (0.048, z_belly - 0.055),
            (0.054, z_belly - 0.025),
            (0.050, z_belly + 0.018),
        ], segs=18, center=(px, py, 0.0), mat_index=0)
        # Brass band & glowing cyan thruster disc lens
        add_cylinder(bm, Vector((px, py, z_belly - 0.038)), 0.056, 0.056, 0.011, segs=18, mat_index=3)
        add_cylinder(bm, Vector((px, py, z_belly - 0.078)), 0.028, 0.038, 0.012, segs=16, mat_index=4)

    obj_prop = finalize_obj("GEO-gorgon_propulsion", bm, col, mats)

    # 3) GEO-gorgon_halo: Dual Concentric Circular Cyan Anti-Gravity Rings
    bm = bmesh.new()
    add_torus(bm, spec.ASSEMBLY_SPEC["halo_main_z"], spec.ASSEMBLY_SPEC["halo_main_r"], 0.014, major_segs=48, minor_segs=10, mat_index=4, flatten_z=0.45)
    add_torus(bm, spec.ASSEMBLY_SPEC["halo_sec_z"], spec.ASSEMBLY_SPEC["halo_sec_r"], 0.009, major_segs=40, minor_segs=8, mat_index=4, flatten_z=0.50)
    obj_halo = finalize_obj("GEO-gorgon_halo", bm, col, mats, sharp_deg=50.0)

    # 4) GEO-mod_command_spire: Clean Cecil Central Command Cupola + Obelisk Crystal Spire + Telemetry Wings
    bm = bmesh.new()
    z0 = z_deck + 0.018
    # Compact tiered armored command rotunda drum (r = 0.118, crisp readability without hogging deck bays)
    add_lathe(bm, [
        (0.118, z0 - 0.005),
        (0.114, z0 + 0.038),
        (0.100, z0 + 0.056),
        (0.076, z0 + 0.072),
        (0.036, z0 + 0.078),
    ], segs=24, mat_index=2)
    # Recessed glowing cyan viewport belt around rotunda dome
    add_torus(bm, z0 + 0.030, 0.114, 0.007, major_segs=24, minor_segs=6, mat_index=4, flatten_z=0.65)
    # Brass meridian ribs on dome
    for i in range(4):
        ang = math.radians(90.0 * i)
        add_box(bm, Vector((0.0, 0.0, z0 + 0.044)), Vector((0.215, 0.014, 0.044)), rot_euler=(0, 0, ang), mat_index=3)

    # Tapered Mana-Obelisk style central needle tower rising cleanly out of cupola
    add_lathe(bm, [
        (0.046, z0 + 0.062),
        (0.036, z0 + 0.125),
        (0.025, z0 + 0.185),
        (0.010, z0 + 0.215),
    ], segs=8, mat_index=0)
    # Floating glowing cyan diamond beacon suspended cleanly atop the spire needle
    add_lathe(bm, [
        (0.005, z0 + 0.228),
        (0.020, z0 + 0.258),
        (0.005, z0 + 0.290),
    ], segs=6, mat_index=4)
    # Twin side brass cradle prongs framing the floating crystal beacon
    for sign in (-1.0, 1.0):
        add_box(bm, Vector((sign * 0.031, 0.0, z0 + 0.236)), Vector((0.008, 0.012, 0.068)), rot_euler=(0, sign * -0.15, 0), mat_index=3)

    # Twin clean unfolding Telemetry / Mana-Release Wing Fins ("释能栅格", Ch 1334 — compact & crisp!)
    for sign in (-1.0, 1.0):
        pts_wing = [
            [Vector((sign * 0.098, -0.010, z0 + 0.032)), Vector((sign * 0.098, 0.010, z0 + 0.032)),
             Vector((sign * 0.115, 0.014, z0 + 0.090)), Vector((sign * 0.115, -0.014, z0 + 0.090))],
            [Vector((sign * 0.155, -0.007, z0 + 0.060)), Vector((sign * 0.155, 0.007, z0 + 0.060)),
             Vector((sign * 0.172, 0.008, z0 + 0.165)), Vector((sign * 0.172, -0.008, z0 + 0.165))],
            [Vector((sign * 0.162, -0.004, z0 + 0.155)), Vector((sign * 0.162, 0.004, z0 + 0.155)),
             Vector((sign * 0.146, 0.004, z0 + 0.210)), Vector((sign * 0.146, -0.004, z0 + 0.210))],
        ]
        add_loft(bm, pts_wing, mat_index=0)
        add_box(bm, Vector((sign * 0.146, 0.0, z0 + 0.122)), Vector((0.015, 0.019, 0.065)), rot_euler=(0, sign * 0.12, 0), mat_index=4)

    obj_spire = finalize_obj("GEO-mod_command_spire", bm, col, mats)

    # 5) GEO-mod_combat_battery: Bay A (-X,-Y Launch Pad) + Bay B (+X,-Y Calibrator Prism Cannon)
    bm = bmesh.new()
    # A. Bay A (Port-Forward ~210 deg) Circular Launch Pad for Dragon-Rider
    lx, ly = -0.235, -0.135
    add_lathe(bm, [
        (0.100, z_deck - 0.005),
        (0.096, z_deck + 0.011),
        (0.088, z_deck + 0.015),
    ], segs=24, center=(lx, ly, 0.0), mat_index=0)
    add_torus(bm, z_deck + 0.014, 0.072, 0.005, major_segs=24, minor_segs=6, mat_index=4, flatten_z=0.45, center_xy=(lx, ly))

    # B. Bay B (Starboard-Forward ~330 deg) Calibrator Twin-Prong Arcane Prism Cannon (zero collisions!)
    tx, ty = 0.220, -0.115
    # Turret points along forward-starboard (+X,-Y) direction: R_z(yaw)*(0,-1,0) = (sin yaw, -cos yaw, 0)
    turret_yaw = math.radians(28.0)
    t_rot = Euler((0, 0, turret_yaw), "XYZ").to_matrix()
    t_base = Vector((tx, ty, z_deck + 0.004))

    add_lathe(bm, [
        (0.078, 0.0),
        (0.073, 0.016),
        (0.060, 0.024),
    ], segs=16, center=tuple(t_base), mat_index=1)
    add_box(bm, t_base + Vector((0, 0, 0.036)), Vector((0.048, 0.064, 0.038)), rot_euler=(0, 0, turret_yaw), mat_index=0)

    def t_pt(lx0, ly0, lz0):
        return t_base + t_rot @ Vector((lx0, ly0, lz0))

    for sign_z in (-1.0, 1.0):
        jaw_secs = []
        for s_y, half_w, z_off, h_thick in [
            ( 0.060, 0.019, sign_z * 0.020, 0.012),
            ( 0.016, 0.027, sign_z * 0.031, 0.015),
            (-0.040, 0.024, sign_z * 0.028, 0.014),
            (-0.090, 0.015, sign_z * 0.019, 0.011),
            (-0.125, 0.007, sign_z * 0.011, 0.006),
        ]:
            zc = 0.072 + z_off
            jaw_secs.append([
                t_pt(-half_w, s_y, zc - h_thick * 0.5),
                t_pt( half_w, s_y, zc - h_thick * 0.5),
                t_pt( half_w * 0.85, s_y, zc + h_thick * 0.5),
                t_pt(-half_w * 0.85, s_y, zc + h_thick * 0.5),
            ])
        add_loft(bm, jaw_secs, mat_index=2)

    for ring_y in (-0.015, -0.062):
        add_lathe(bm, [
            (0.022, -0.004),
            (0.027, 0.0),
            (0.022, 0.004),
        ], segs=16, center=tuple(t_pt(0.0, ring_y, 0.072)), rot_euler=(math.radians(90), 0.0, turret_yaw), mat_index=3)

    add_cylinder(bm, t_pt(0.0, 0.046, 0.072), 0.024, 0.022, 0.056, segs=14, rot_euler=(math.radians(90), 0.0, turret_yaw), mat_index=0)
    add_lathe(bm, [
        (0.003, -0.082),
        (0.015, -0.034),
        (0.005, 0.012),
    ], segs=6, center=tuple(t_pt(0.0, -0.004, 0.072)), rot_euler=(math.radians(90), 0.0, turret_yaw), mat_index=4)
    for s_x in (-1.0, 1.0):
        add_cylinder(bm, t_pt(s_x * 0.036, 0.026, 0.036), 0.009, 0.009, 0.034, segs=10, rot_euler=(0.35, s_x * -0.25, turret_yaw), mat_index=4)

    obj_combat = finalize_obj("GEO-mod_combat_battery", bm, col, mats)

    # 6) GEO-mod_hector_cargo: Bay C (Aft +Y, centered cleanly inside 30..150 deg!)
    bm = bmesh.new()
    fx, fy = 0.075, 0.250
    # Bold circular armored forge smelter dome with glowing amber furnace core window ring (Ch 1375!)
    add_lathe(bm, [
        (0.076, z_deck - 0.005),
        (0.072, z_deck + 0.030),
        (0.056, z_deck + 0.054),
        (0.026, z_deck + 0.065),
    ], segs=18, center=(fx, fy, 0.0), mat_index=0)
    add_torus(bm, z_deck + 0.026, 0.072, 0.007, major_segs=18, minor_segs=6, mat_index=5, flatten_z=0.70, center_xy=(fx, fy))
    for dx, dy in [(-0.020, 0.018), (0.020, 0.022)]:
        add_cylinder(bm, Vector((fx + dx, fy + dy, z_deck + 0.070)), 0.011, 0.009, 0.042, segs=12, mat_index=3)

    # Compact L-derrick gantry crane beside smelter inside Aft Bay C
    add_box(bm, Vector((-0.055, 0.265, z_deck + 0.042)), Vector((0.020, 0.020, 0.080)), mat_index=1)
    add_box(bm, Vector((-0.020, 0.245, z_deck + 0.082)), Vector((0.085, 0.018, 0.016)), rot_euler=(0, 0.14, -0.50), mat_index=3)
    add_box(bm, Vector((0.012, 0.225, z_deck + 0.054)), Vector((0.022, 0.022, 0.022)), mat_index=4)

    # Two sleek chamfered "Cloud-Cargo" utility pods in Bay C Port-Aft
    for cx0, cy0, yaw in [(-0.095, 0.195, -0.35), (-0.150, 0.245, -0.35)]:
        add_box(bm, Vector((cx0, cy0, z_deck + 0.016)), Vector((0.042, 0.064, 0.028)), rot_euler=(0, 0, yaw), mat_index=2)
        add_box(bm, Vector((cx0, cy0, z_deck + 0.030)), Vector((0.030, 0.052, 0.007)), rot_euler=(0, 0, yaw), mat_index=3)

    obj_hector = finalize_obj("GEO-mod_hector_cargo", bm, col, mats)

    return [obj_chassis, obj_prop, obj_halo, obj_spire, obj_combat, obj_hector]


def render_v2_preview(objs, blend_path: Path):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("GorgonV2World")
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.18, 0.21, 0.26, 1.0)
    bg.inputs[1].default_value = 0.78
    scene.world = world

    for idx, (energy, col_rgb, rot) in enumerate([
        (3.5, (1.0, 0.96, 0.90), (46, 12, -38)),
        (1.3, (0.75, 0.86, 1.0), (60, 0, 145)),
        (1.8, (0.85, 0.93, 1.0), (-128, 10, 28)),
    ]):
        ld = bpy.data.lights.new(f"Sun_{idx}", "SUN")
        ld.energy = energy
        ld.color = col_rgb
        lo = bpy.data.objects.new(f"Sun_{idx}", ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot)
        scene.collection.objects.link(lo)

    cam_d = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shoot(fname, loc, look, ortho=False, ortho_scale=1.15):
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(look) - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam_d.type = "ORTHO" if ortho else "PERSP"
        cam_d.ortho_scale = ortho_scale
        cam_d.lens = 45.0
        scene.render.filepath = str(OUT_RENDERS / fname)
        bpy.ops.render.render(write_still=True)

    shoot("gorgon_v2_hero.png", (1.10, -1.10, 0.92), (0.0, 0.0, 0.28))
    shoot("gorgon_v2_top.png", (0.0, 0.0, 1.65), (0.0, 0.0, 0.30), ortho=True, ortho_scale=1.22)
    shoot("gorgon_v2_underside.png", (0.90, -0.90, -0.22), (0.0, 0.0, 0.16))

    # Save master blend BEFORE clay override so per-face material_index is never wiped!
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

    # Ruthless Bare Clay render for silhouette & geometry inspection
    clay = bpy.data.materials.new("MAT_ClayV2")
    clay.use_nodes = True
    bsdf = clay.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.66, 0.67, 0.70, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.55
    bsdf.inputs["Metallic"].default_value = 0.0

    orig_mats = {}
    orig_poly_idx = {}
    for o in objs:
        orig_mats[o.name] = list(o.data.materials)
        orig_poly_idx[o.name] = [p.material_index for p in o.data.polygons]
        o.data.materials.clear()
        o.data.materials.append(clay)
    shoot("gorgon_v2_clay_hero.png", (1.10, -1.10, 0.92), (0.0, 0.0, 0.28))
    for o in objs:
        o.data.materials.clear()
        for m in orig_mats[o.name]:
            o.data.materials.append(m)
        o.data.polygons.foreach_set("material_index", orig_poly_idx[o.name])


def main():
    clear_scene()
    mats = make_materials()
    objs = build_gorgon_v2(mats)
    report = {o.name: audit_obj(o) for o in objs}
    print("GORGON V2 CAD AUDIT:", json.dumps(report, indent=2))
    assert all(r["boundary_edges"] == 0 and r["non_manifold_edges"] == 0 and r["loose_verts"] == 0 and r["volume"] > 0 and r["zero_uv_faces"] == 0 for r in report.values()), report
    blend_out = OUT_PARTS / "gorgon_v2_base.blend"
    render_v2_preview(objs, blend_out)
    print("SAVED:", blend_out)


if __name__ == "__main__":
    main()
