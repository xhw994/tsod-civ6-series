"""Build the precision Blender CAD foundation for UNIT_TSOD_GORGON_PLATFORM & Dragon-Rider CAD wings.

Creates clean, watertight, UV-mapped hard-surface bmesh components in:
  models/cecil-empire/models/gorgon-platform/parts/gorgon_cad_base.blend
  models/cecil-empire/models/gorgon-platform/parts/dr_cad_wings.blend

Run:
  blender -b --factory-startup --python tools/build_gorgon_cad.py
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
OUT_RENDERS = spec.RENDERS_DIR / "cad-preview"
OUT_PARTS.mkdir(parents=True, exist_ok=True)
OUT_RENDERS.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def ensure_collection(name: str, parent=None):
    if name in bpy.data.collections:
        col = bpy.data.collections[name]
    else:
        col = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(col)
    return col


def make_simple_mat(name: str, rgba, metallic=0.3, roughness=0.45, emission=None, emission_strength=0.0):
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
    # Temporary clean semantic materials for CAD modeling & preview (later baked/mapped to packed 2K/1K PBR atlas)
    return {
        "hull_dark": make_simple_mat("MAT_CAD_HullDark", (0.16, 0.19, 0.23, 1.0), metallic=0.78, roughness=0.34),
        "hull_silver": make_simple_mat("MAT_CAD_HullSilver", (0.52, 0.56, 0.61, 1.0), metallic=0.68, roughness=0.36),
        "hull_trim": make_simple_mat("MAT_CAD_GoldTrim", (0.72, 0.62, 0.42, 1.0), metallic=0.82, roughness=0.28),
        "cyan_glow": make_simple_mat(
            "MAT_CAD_CyanGlow", (0.28, 0.85, 1.0, 1.0), metallic=0.05, roughness=0.18,
            emission=(0.25, 0.86, 1.0, 1.0), emission_strength=3.0
        ),
        "amber_glow": make_simple_mat(
            "MAT_CAD_AmberGlow", (1.0, 0.56, 0.16, 1.0), metallic=0.10, roughness=0.25,
            emission=(1.0, 0.52, 0.12, 1.0), emission_strength=2.6
        ),
        "red_nav": make_simple_mat(
            "MAT_CAD_RedNav", (1.0, 0.15, 0.15, 1.0), metallic=0.05, roughness=0.20,
            emission=(1.0, 0.12, 0.10, 1.0), emission_strength=2.8
        ),
        "solar_blue": make_simple_mat("MAT_CAD_SolarBlue", (0.10, 0.30, 0.62, 1.0), metallic=0.35, roughness=0.22),
        "eco_green": make_simple_mat("MAT_CAD_EcoGreen", (0.20, 0.50, 0.18, 1.0), metallic=0.02, roughness=0.78),
    }


def assign_triplanar_uvs(bm, scale=1.0):
    """Assign clean, non-degenerate triplanar UVs inside [0.02, 0.98] for every face in a bmesh."""
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co * scale
            if az >= ax and az >= ay:
                u, v = co.x * 0.5 + 0.5, co.y * 0.5 + 0.5
            elif ay >= ax and ay >= az:
                u, v = co.x * 0.5 + 0.5, co.z * 0.5 + 0.5
            else:
                u, v = co.y * 0.5 + 0.5, co.z * 0.5 + 0.5
            loop[uv_layer].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))


def add_beveled_hex_prism(bm, radii_z, sides=6, angle_offset_deg=30.0, mat_index=0):
    """Loft a closed prism across vertical profile rings: [(r, z, corner_bevel_ratio), ...]."""
    rings = []
    # Build rounded 12-gon from 6 chamfered hexagon corners if bevel_ratio > 0, else plain 6-gon
    base_pts = []
    off = math.radians(angle_offset_deg)
    for i in range(sides):
        a = off + 2.0 * math.pi * i / sides
        base_pts.append((math.cos(a), math.sin(a)))

    # Double vertices cleanly to make rounded hexagon corners matching ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png
    unit_pts = []
    for i in range(sides):
        p0 = Vector(base_pts[i])
        p1 = Vector(base_pts[(i + 1) % sides])
        p_prev = Vector(base_pts[(i - 1) % sides])
        c1 = p0.lerp(p_prev, 0.16)
        c2 = p0.lerp(p1, 0.16)
        unit_pts.append((c1.x, c1.y))
        unit_pts.append((c2.x, c2.y))

    n = len(unit_pts)
    for r, z in radii_z:
        ring = [bm.verts.new((px * r, py * r, z)) for (px, py) in unit_pts]
        rings.append(ring)

    created = []
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
            f.material_index = mat_index
            created.append(f)

    f_bot = bm.faces.new(tuple(reversed(rings[0])))
    f_bot.material_index = mat_index
    f_top = bm.faces.new(tuple(rings[-1]))
    f_top.material_index = mat_index
    created.extend([f_bot, f_top])
    return created


def add_beveled_hex_collar(bm, r_outer: float, r_inner: float, z_bot: float, z_top: float, bevel=0.008, sides=6, angle_offset_deg=30.0, mat_index=1):
    """Build a continuous watertight hollow rounded-hexagon collar ring (matching ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png)."""
    base_pts = []
    off = math.radians(angle_offset_deg)
    for i in range(sides):
        a = off + 2.0 * math.pi * i / sides
        base_pts.append((math.cos(a), math.sin(a)))
    unit_pts = []
    for i in range(sides):
        p0, p1, p_prev = Vector(base_pts[i]), Vector(base_pts[(i + 1) % sides]), Vector(base_pts[(i - 1) % sides])
        c1, c2 = p0.lerp(p_prev, 0.16), p0.lerp(p1, 0.16)
        unit_pts.extend([(c1.x, c1.y), (c2.x, c2.y)])

    n = len(unit_pts)
    # 4 rings around cross section: outer_bot, outer_top, inner_top, inner_bot (chamfered top edges)
    sec = [
        (r_outer, z_bot),
        (r_outer, z_top - bevel),
        (r_outer - bevel, z_top),
        (r_inner + bevel, z_top),
        (r_inner, z_top - bevel),
        (r_inner, z_bot),
    ]
    rings = [[bm.verts.new((px * r, py * r, z)) for (px, py) in unit_pts] for (r, z) in sec]
    m = len(sec)
    created = []
    for i in range(n):
        ni = (i + 1) % n
        for k in range(m):
            nk = (k + 1) % m
            f = bm.faces.new((rings[k][i], rings[k][ni], rings[nk][ni], rings[nk][i]))
            f.material_index = mat_index
            created.append(f)
    return created


def add_cylinder(bm, center: Vector, r_bot: float, r_top: float, height: float, segs=16, rot_euler=(0, 0, 0), mat_index=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r_bot, radius2=r_top, depth=height, matrix=mat
    )
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    for f in faces:
        f.material_index = mat_index
    return faces


def add_box(bm, center: Vector, size: Vector, rot_euler=(0, 0, 0), mat_index=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((size.x, size.y, size.z, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    for f in faces:
        f.material_index = mat_index
    return faces


def add_torus_ring(bm, center_z: float, major_r: float, minor_r: float, major_segs=48, minor_segs=10, mat_index=0, flatten_z=0.55, center_xy=(0.0, 0.0)):
    cx0, cy0 = center_xy
    rings = []
    for i in range(major_segs):
        theta = 2.0 * math.pi * i / major_segs
        ct, st = math.cos(theta), math.sin(theta)
        ring = []
        for j in range(minor_segs):
            phi = 2.0 * math.pi * j / minor_segs
            cp, sp = math.cos(phi), math.sin(phi)
            r = major_r + minor_r * cp
            x = cx0 + r * ct
            y = cy0 + r * st
            z = center_z + minor_r * sp * flatten_z
            ring.append(bm.verts.new((x, y, z)))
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


def finalize_bmesh_object(name: str, bm, collection, mat_list, sharp_angle_deg=34.0):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    assign_triplanar_uvs(bm, scale=1.1)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    for m in mat_list:
        mesh.materials.append(m)

    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj.rotation_mode = "XYZ"

    # Weighted Normal + Sharp edges >= sharp_angle_deg (Recipe 11 CAD crisp shading)
    bm_chk = bmesh.new()
    bm_chk.from_mesh(mesh)
    thresh = math.radians(sharp_angle_deg)
    for f in bm_chk.faces:
        f.smooth = True
    for e in bm_chk.edges:
        if len(e.link_faces) == 2:
            ang = e.link_faces[0].normal.angle(e.link_faces[1].normal, 0.0)
            e.smooth = ang < thresh
        else:
            e.smooth = False
    bm_chk.to_mesh(mesh)
    bm_chk.free()

    mod_wn = obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    mod_wn.mode = "FACE_AREA"
    mod_wn.weight = 60
    mod_wn.keep_sharp = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod_wn.name)
    obj.select_set(False)
    return obj


def audit_object_topology(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    boundary = sum(1 for e in bm.edges if len(e.link_faces) == 1)
    non_manifold = sum(1 for e in bm.edges if len(e.link_faces) > 2 or len(e.link_faces) == 0)
    loose_v = sum(1 for v in bm.verts if len(v.link_faces) == 0)
    vol = bm.calc_volume()
    tris = sum(max(1, len(f.verts) - 2) for f in bm.faces)
    uv_layer = bm.loops.layers.uv.active
    zero_uv = 0
    if uv_layer:
        for f in bm.faces:
            uvs = [l[uv_layer].uv for l in f.loops]
            if len(uvs) >= 3:
                area = abs((uvs[1].x - uvs[0].x) * (uvs[2].y - uvs[0].y) - (uvs[2].x - uvs[0].x) * (uvs[1].y - uvs[0].y))
                if area < 1e-9:
                    zero_uv += 1
    bm.free()
    return {
        "tris": tris,
        "boundary_edges": boundary,
        "non_manifold_edges": non_manifold,
        "loose_verts": loose_v,
        "volume": round(vol, 6),
        "zero_uv_faces": zero_uv,
    }


def build_gorgon_platform_cad(mats):
    mat_list = [
        mats["hull_dark"],    # 0
        mats["hull_silver"],  # 1
        mats["hull_trim"],    # 2
        mats["cyan_glow"],    # 3
        mats["amber_glow"],   # 4
        mats["solar_blue"],   # 5
        mats["eco_green"],    # 6
        mats["red_nav"],      # 7
    ]
    col = ensure_collection("Gorgon Platform LOD0")

    R = spec.ASSEMBLY_SPEC["chassis_radius"]  # 0.48
    z_deck = spec.ASSEMBLY_SPEC["chassis_deck_z"]      # 0.340
    z_rim = spec.ASSEMBLY_SPEC["chassis_rim_top_z"]    # 0.368
    z_belly = spec.ASSEMBLY_SPEC["chassis_belly_z"]    # 0.230

    # 1) GEO-gorgon_chassis: Hexagonal stepped rim chassis + glowing window band + radial bay ribs + edge docking lugs
    bm = bmesh.new()
    # Main solid core body (watertight inner slab)
    add_beveled_hex_prism(bm, [
        (R * 0.72, z_belly),
        (R * 0.90, z_belly + 0.028),
        (R * 0.97, z_deck - 0.040),
        (R * 0.98, z_deck - 0.008),
        (R * 0.94, z_deck),
        (R * 0.85, z_deck + 0.004),
    ], mat_index=0)

    # Illuminated observation window perimeter ribbon (protrudes slightly for crisp visual band)
    add_beveled_hex_prism(bm, [
        (R * 0.965, z_deck - 0.036),
        (R * 0.992, z_deck - 0.024),
        (R * 0.965, z_deck - 0.012),
    ], mat_index=3)

    # Continuous sleek rounded-hex armored coaming collar & golden top cap rim (no corner gaps!)
    add_beveled_hex_collar(bm, R * 0.96, R * 0.84, z_deck - 0.008, z_deck + 0.026, bevel=0.007, mat_index=1)
    add_beveled_hex_collar(bm, R * 0.935, R * 0.875, z_deck + 0.020, z_rim + 0.004, bevel=0.003, mat_index=2)

    # Raised armored perimeter coaming corner gussets & radial structural bay ribs (6 sectors)
    for i in range(6):
        ang = math.radians(60.0 * i + 60.0)
        # Six radial structural spoke ribs meeting central hub (embeds cleanly into main slab & collar)
        rx, ry = (R * 0.52) * math.cos(ang), (R * 0.52) * math.sin(ang)
        add_box(bm, Vector((rx, ry, z_deck + 0.009)), Vector((R * 0.72, 0.032, 0.022)), rot_euler=(0, 0, ang), mat_index=1)

        # Six outer universal edge docking lugs/couplings ("边缘预留空白连接件" Ch 1302)
        lx, ly = (R * 0.975) * math.cos(ang), (R * 0.975) * math.sin(ang)
        add_box(bm, Vector((lx, ly, z_deck - 0.018)), Vector((0.072, 0.062, 0.026)), rot_euler=(0, 0, ang), mat_index=1)
        add_box(bm, Vector((lx * 1.03, ly * 1.03, z_deck - 0.018)), Vector((0.024, 0.044, 0.016)), rot_euler=(0, 0, ang), mat_index=2)

    # Central raised octagonal plinth for Sanctuary/Command core
    add_beveled_hex_prism(bm, [
        (R * 0.36, z_deck - 0.010),
        (R * 0.35, z_deck + 0.024),
        (R * 0.32, z_deck + 0.030),
    ], mat_index=1)
    add_beveled_hex_prism(bm, [
        (R * 0.328, z_deck + 0.012),
        (R * 0.335, z_deck + 0.020),
        (R * 0.328, z_deck + 0.025),
    ], mat_index=3)

    obj_chassis = finalize_bmesh_object("GEO-gorgon_chassis", bm, col, mat_list)

    # 2) GEO-gorgon_propulsion: Tapered reactor lower keel + 6 underside anti-grav thruster nacelles
    bm = bmesh.new()
    # Central faceted inverted spire keel (embeds 15mm into z_belly=0.230 -> tip z=0.055)
    add_beveled_hex_prism(bm, [
        (0.012, spec.ASSEMBLY_SPEC["keel_tip_z"]),
        (0.048, 0.115),
        (0.115, 0.178),
        (0.205, z_belly + 0.016),
    ], mat_index=0)
    # Glowing reactor band around lower spire waist
    add_beveled_hex_prism(bm, [
        (0.052, 0.115),
        (0.068, 0.132),
        (0.062, 0.148),
    ], mat_index=3)

    # 6 symmetrical underside vectored anti-gravity thruster pods (matching ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png)
    for i in range(6):
        ang = math.radians(60.0 * i + 30.0)
        pod_r = R * 0.67
        px, py = pod_r * math.cos(ang), pod_r * math.sin(ang)
        # Upper mounting pylon embedded solidly into belly
        add_cylinder(bm, Vector((px, py, z_belly - 0.010)), 0.048, 0.058, 0.065, segs=14, mat_index=1)
        # Main thruster nacelle drum
        add_cylinder(bm, Vector((px, py, z_belly - 0.052)), 0.042, 0.054, 0.055, segs=16, mat_index=0)
        # Brass collar ring
        add_cylinder(bm, Vector((px, py, z_belly - 0.032)), 0.056, 0.056, 0.012, segs=16, mat_index=2)
        # Cyan anti-gravity nozzle lens at bottom
        add_cylinder(bm, Vector((px, py, z_belly - 0.080)), 0.030, 0.040, 0.014, segs=14, mat_index=3)

    # Inner ring of 4 compact auxiliary stabilizing vernier pods
    for i in range(4):
        ang = math.radians(90.0 * i + 45.0)
        pr = R * 0.38
        px, py = pr * math.cos(ang), pr * math.sin(ang)
        add_cylinder(bm, Vector((px, py, 0.195)), 0.024, 0.032, 0.068, segs=12, mat_index=1)
        add_cylinder(bm, Vector((px, py, 0.158)), 0.019, 0.025, 0.012, segs=12, mat_index=3)

    obj_prop = finalize_bmesh_object("GEO-gorgon_propulsion", bm, col, mat_list)

    # 3) GEO-gorgon_halo: Dual concentric floating cyan anti-gravity energy rings under the spire
    bm = bmesh.new()
    add_torus_ring(bm, spec.ASSEMBLY_SPEC["halo_main_z"], spec.ASSEMBLY_SPEC["halo_main_r"], 0.013, major_segs=48, minor_segs=10, mat_index=3, flatten_z=0.45)
    add_torus_ring(bm, spec.ASSEMBLY_SPEC["halo_sec_z"], spec.ASSEMBLY_SPEC["halo_sec_r"], 0.009, major_segs=40, minor_segs=8, mat_index=3, flatten_z=0.50)
    obj_halo = finalize_bmesh_object("GEO-gorgon_halo", bm, col, mat_list, sharp_angle_deg=50.0)

    # 4) GEO-mod_foundry_ecobays: Hector Foundry Gantry (Starboard-Aft) + Green Eco Bays (2 quads matching Portrait!) + Solar Collector Bays
    bm = bmesh.new()
    # Two lush terraced green biodome / agricultural quad bays (Port-Aft and Starboard-Fwd matching Portrait diagonal quads)
    for qx, qy, rot_z in [(-0.185, 0.145, 0.52), (0.185, -0.145, 0.52)]:
        # Raised garden frame
        add_box(bm, Vector((qx, qy, z_deck + 0.006)), Vector((0.155, 0.115, 0.018)), rot_euler=(0, 0, rot_z), mat_index=1)
        # Emerald crop bed inside
        add_box(bm, Vector((qx, qy, z_deck + 0.014)), Vector((0.138, 0.098, 0.012)), rot_euler=(0, 0, rot_z), mat_index=6)
        # Tiny glass greenhouse ribs / crop rows
        for k in (-0.036, 0.0, 0.036):
            off = Euler((0, 0, rot_z), "XYZ").to_matrix() @ Vector((k, 0, 0))
            add_box(bm, Vector((qx, qy, z_deck + 0.022)) + off, Vector((0.016, 0.092, 0.010)), rot_euler=(0, 0, rot_z), mat_index=6)

    # Blue Arcane-Solar Collector Arrays (Forward & Aft center sectors, matching Portrait solar wedges)
    for ax, ay, rot_z in [(0.0, -0.255, 0.0), (0.0, 0.255, 0.0)]:
        add_box(bm, Vector((ax, ay, z_deck + 0.008)), Vector((0.165, 0.088, 0.018)), rot_euler=(0, 0, rot_z), mat_index=0)
        add_box(bm, Vector((ax, ay, z_deck + 0.017)), Vector((0.152, 0.075, 0.008)), rot_euler=(0, 0, rot_z), mat_index=5)

    # Starboard Hector Foundry & Crane Gantry (+X, +Y bay -> Ch 1375 glowing crucible + overhead crane)
    fx, fy = 0.215, 0.095
    add_box(bm, Vector((fx, fy, z_deck + 0.020)), Vector((0.130, 0.105, 0.044)), rot_euler=(0, 0, -0.35), mat_index=0)
    # Glowing amber molten arcane forge furnace windows & smokestack
    add_box(bm, Vector((fx - 0.015, fy + 0.010, z_deck + 0.042)), Vector((0.068, 0.056, 0.022)), rot_euler=(0, 0, -0.35), mat_index=4)
    add_cylinder(bm, Vector((fx + 0.038, fy - 0.022, z_deck + 0.060)), 0.014, 0.018, 0.055, segs=10, mat_index=1)
    # Articulated Hector gantry crane arm over prefab frame
    add_box(bm, Vector((fx - 0.020, fy + 0.032, z_deck + 0.055)), Vector((0.020, 0.020, 0.072)), rot_euler=(0, 0, -0.35), mat_index=2)
    add_box(bm, Vector((fx - 0.035, fy - 0.005, z_deck + 0.086)), Vector((0.022, 0.105, 0.016)), rot_euler=(0, 0, -0.25), mat_index=2)

    obj_foundry = finalize_bmesh_object("GEO-mod_foundry_ecobays", bm, col, mat_list)

    # 5) GEO-mod_combat_battery base deck pad (Port-Forward launch catapult + rear defense turret plinths)
    #    Note: the sculpted twin arcane rail-cannon turrets will merge/mount onto this in Step 5 after Tripo!
    bm = bmesh.new()
    px, py = -0.185, -0.140
    # Raised angled Dragon-Rider launch catapult deck (-X, -Y front-port bay)
    add_box(bm, Vector((px, py, z_deck + 0.010)), Vector((0.150, 0.180, 0.024)), rot_euler=(0, 0, -0.45), mat_index=0)
    # Glowing cyan magnetic catapult guide rails
    for rail_off in (-0.028, 0.028):
        ro = Euler((0, 0, -0.45), "XYZ").to_matrix() @ Vector((rail_off, 0, 0))
        add_box(bm, Vector((px, py, z_deck + 0.023)) + ro, Vector((0.010, 0.160, 0.008)), rot_euler=(0, 0, -0.45), mat_index=3)

    obj_pad = finalize_bmesh_object("GEO-mod_combat_battery_pad", bm, col, mat_list)

    return [obj_chassis, obj_prop, obj_halo, obj_foundry, obj_pad]


def build_dragon_rider_cad_wings(mats):
    """Build Dragon-Rider Type-I sharp swept CAD sub-parts matching the user's 23s 3D video & 龙骑兵.jpg."""
    mat_list = [
        mats["hull_dark"],   # 0
        mats["hull_silver"], # 1
        mats["hull_trim"],   # 2
        mats["cyan_glow"],   # 3
        mats["red_nav"],     # 4
    ]
    col = ensure_collection("Dragon Rider Parts")
    bm = bmesh.new()

    # Normalized Dragon-Rider frame: Forward = -Y, Aft = +Y, Wings = ±X, Length ~ 1.0, Wingspan ~ 1.45
    # 1) Twin Crescent Saucer Power Wings ("动力翼板", mirror X) + Mechanical Hinge Struts
    for sign in (-1.0, 1.0):
        # Swept crescent wrapping smoothly from forward horn (-78 deg) to rear horn (+82 deg)
        ribs = []
        steps = 19
        for k in range(steps):
            t = k / (steps - 1)
            ang = math.radians(-78.0 + 160.0 * t)
            taper = 0.07 + 0.93 * (math.sin(math.pi * t) ** 0.70)
            r_mid = 0.50
            half_chord = 0.235 * taper
            r_in = r_mid - half_chord * 0.78
            r_out = r_mid + half_chord * 1.12
            thick = 0.032 * (0.25 + 0.75 * taper)
            ca, sa = math.cos(ang), math.sin(ang)
            ox = sign * 0.14
            p_in = (ox + sign * r_in * ca, r_in * sa)
            p_out = (ox + sign * r_out * ca, r_out * sa)
            p_mid = ((p_in[0] + p_out[0]) * 0.5, (p_in[1] + p_out[1]) * 0.5)
            z_c = -0.015
            v_in = bm.verts.new((p_in[0], p_in[1], z_c))
            v_top = bm.verts.new((p_mid[0], p_mid[1], z_c + thick * 0.55))
            v_out = bm.verts.new((p_out[0], p_out[1], z_c))
            v_bot = bm.verts.new((p_mid[0], p_mid[1], z_c - thick * 0.45))
            ribs.append([v_in, v_top, v_out, v_bot] if sign > 0 else [v_in, v_bot, v_out, v_top])

        for k in range(steps - 1):
            a, b = ribs[k], ribs[k + 1]
            for i in range(4):
                j = (i + 1) % 4
                f = bm.faces.new((a[i], b[i], b[j], a[j]))
                f.material_index = 0
        for end_rib, rev in [(ribs[0], True), (ribs[-1], False)]:
            f = bm.faces.new(tuple(reversed(end_rib)) if rev else tuple(end_rib))
            f.material_index = 0

        # Glowing cyan magic rune disk + triangle inlay centered neatly on crescent wing belly
        cx_w, cy_w = sign * 0.60, 0.02
        for sign_z in (-1.0, 1.0):
            z_rune = -0.015 + sign_z * 0.017
            add_torus_ring(bm, z_rune, 0.095, 0.006, major_segs=24, minor_segs=6, mat_index=3, flatten_z=0.4, center_xy=(cx_w, cy_w))
            tri_pts = []
            for p_i in range(3):
                ra = math.radians(120.0 * p_i - 90.0)
                tri_pts.append((cx_w + 0.082 * math.cos(ra), cy_w + 0.082 * math.sin(ra)))
            for p_i in range(3):
                pA, pB = Vector(tri_pts[p_i]), Vector(tri_pts[(p_i + 1) % 3])
                mid = (pA + pB) * 0.5
                ang_e = math.atan2(pB.y - pA.y, pB.x - pA.x)
                add_box(bm, Vector((mid.x, mid.y, z_rune)), Vector(((pB - pA).length, 0.012, 0.006)), rot_euler=(0, 0, ang_e), mat_index=3)

        # Twin parallel mechanical wing-hinge struts & gear hub ("主翼板连接轴")
        add_box(bm, Vector((sign * 0.30, 0.055, -0.012)), Vector((0.30, 0.026, 0.028)), mat_index=1)
        add_box(bm, Vector((sign * 0.30, -0.020, -0.012)), Vector((0.30, 0.026, 0.028)), mat_index=1)
        add_cylinder(bm, Vector((sign * 0.41, 0.018, -0.012)), 0.044, 0.044, 0.046, segs=14, mat_index=2)

    # 2) Twin Dorsal Scalloped Bat-Wing Servo Fins ("舵机翼板", smooth 17-step swept bat-wing arch + raised spine ribs!)
    for sign in (-1.0, 1.0):
        # Hinge root pod
        add_cylinder(bm, Vector((sign * 0.18, 0.02, 0.04)), 0.024, 0.024, 0.08, segs=10, rot_euler=(1.35, 0.0, 0.0), mat_index=2)
        fin_ribs = []
        n_steps = 17
        for idx in range(n_steps):
            t = idx / (n_steps - 1)
            # Smooth exponential curve up and backward matching frame_14_t12.8.png
            zh = 0.03 + 0.54 * (t ** 0.85)
            dx = 0.04 + 0.30 * (t ** 1.15)
            yf = -0.08 + 0.56 * (t ** 1.45)
            # Smooth 2-scallop trailing bat-wing curve (peaks near t=0.33 and t=0.67, concave between)
            chord_base = 0.24 * (1.0 - 0.52 * t)
            scallop = 0.055 * abs(math.sin(2.0 * math.pi * t))
            ya = yf + max(0.028, chord_base - scallop) if t < 0.94 else yf + 0.024
            x_c = sign * (0.14 + dx * 0.72)
            t_w = 0.012 * (1.0 - 0.62 * t)
            y_mid = (yf + ya) * 0.5
            v_fore = bm.verts.new((x_c, yf, zh))
            v_out = bm.verts.new((x_c + sign * t_w, y_mid, zh))
            v_aft = bm.verts.new((x_c, ya, zh))
            v_in = bm.verts.new((x_c - sign * t_w, y_mid, zh))
            fin_ribs.append([v_fore, v_out, v_aft, v_in] if sign > 0 else [v_fore, v_in, v_aft, v_out])

        for k in range(len(fin_ribs) - 1):
            a, b = fin_ribs[k], fin_ribs[k + 1]
            for i in range(4):
                j = (i + 1) % 4
                f = bm.faces.new((a[i], b[i], b[j], a[j]))
                f.material_index = 0
        for end_rib, rev in [(fin_ribs[0], True), (fin_ribs[-1], False)]:
            f = bm.faces.new(tuple(reversed(end_rib)) if rev else tuple(end_rib))
            f.material_index = 1

        # Diagonal structural finger ribs fanning across the bat-wing membrane ("舵机翼板" skeleton)
        for p_root, p_tip in [
            (Vector((sign * 0.19, 0.01, 0.14)), Vector((sign * 0.28, 0.26, 0.34))),
            (Vector((sign * 0.21, 0.05, 0.22)), Vector((sign * 0.33, 0.37, 0.45))),
        ]:
            mid = (p_root + p_tip) * 0.5
            vec = p_tip - p_root
            q = vec.to_track_quat("Z", "Y").to_euler()
            add_cylinder(bm, mid, 0.008, 0.004, vec.length, segs=6, rot_euler=tuple(q), mat_index=1)

        # Red tip nav light on fin tip
        add_cylinder(bm, Vector((sign * 0.385, 0.49, 0.57)), 0.009, 0.007, 0.016, segs=8, mat_index=4)

    # 3) Lower Floating Cyan Anti-Gravity Ring ("反重力环") around spire tip (Z = -0.34)
    add_torus_ring(bm, -0.34, 0.21, 0.016, major_segs=36, minor_segs=8, mat_index=3, flatten_z=0.48)

    obj_dr_cad = finalize_bmesh_object("GEO-dr_wings_fins_halo", bm, col, mat_list, sharp_angle_deg=35.0)
    return [obj_dr_cad]


def render_cad_preview(objs, blend_path: Path):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("CADPreviewWorld")
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.20, 0.23, 0.28, 1.0)
    bg.inputs[1].default_value = 0.85
    scene.world = world

    for idx, (energy, rot) in enumerate([(3.4, (45, 10, -40)), (1.4, (65, 0, 140)), (1.6, (-130, 0, 30))]):
        ld = bpy.data.lights.new(f"Sun_{idx}", "SUN")
        ld.energy = energy
        lo = bpy.data.objects.new(f"Sun_{idx}", ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot)
        scene.collection.objects.link(lo)

    cam_d = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shoot(fname, loc, look):
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(look) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(OUT_RENDERS / fname)
        bpy.ops.render.render(write_still=True)

    # Shoot Gorgon Platform CAD views cleanly (hide Dragon-Rider objects!)
    gorgon_objs = [o for o in objs if "gorgon" in o.name or "mod_" in o.name]
    dr_objs = [o for o in objs if "dr_" in o.name]
    for o in dr_objs:
        o.hide_render = True
    shoot("gorgon_cad_hero.png", (0.95, -0.95, 0.78), (0.0, 0.0, 0.24))
    shoot("gorgon_cad_underside.png", (0.85, -0.85, -0.22), (0.0, 0.0, 0.16))
    for o in dr_objs:
        o.hide_render = False
    for o in gorgon_objs:
        o.hide_render = True
    shoot("dr_cad_wings_hero.png", (1.25, -1.35, 0.72), (0.0, 0.05, 0.08))
    for o in gorgon_objs:
        o.hide_render = False

    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))


def main():
    clear_scene()
    mats = make_materials()
    g_objs = build_gorgon_platform_cad(mats)
    dr_objs = build_dragon_rider_cad_wings(mats)
    all_objs = g_objs + dr_objs

    report = {o.name: audit_object_topology(o) for o in all_objs}
    print("CAD AUDIT:", json.dumps(report, indent=2))
    assert all(r["boundary_edges"] == 0 and r["non_manifold_edges"] == 0 and r["loose_verts"] == 0 and r["volume"] > 0 and r["zero_uv_faces"] == 0 for r in report.values()), report

    blend_out = OUT_PARTS / "gorgon_cad_base.blend"
    render_cad_preview(all_objs, blend_out)
    print("SAVED CAD BLEND:", blend_out)


if __name__ == "__main__":
    main()
