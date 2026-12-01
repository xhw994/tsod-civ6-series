"""Reproducible Blender 5.x modular assembly pipeline for Star Temple v02 (Concept B alt-winged).
Combines Tripo Smart Mesh P2.0 Parts A/B/C with calibrated 2K PBR maps and Blender procedural
Part D (front arched ceremonial viaduct + stylized Silver-Elf cypress/canopy trees & hedges).
"""
import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[1] / 'models/star-temple/redesign-v02'
PARTS_DIR = ROOT / "parts"
TEX_DIR = ROOT / "textures"
RENDER_DIR = ROOT / "renders"
RENDER_DIR.mkdir(parents=True, exist_ok=True)

# Frozen interface spec in native assembly frame (Prow=-X, Stern=+X, Wings=±Y, Up=+Z)
SPEC = {
    "partB_scale": 0.545,
    "partB_loc": (0.062, 0.0, 0.303),  # Aligns twin wing towers dead-on with the center gold side-rib apex (y≈+0.013)
    "partB_rot_z_deg": -90.0,          # Maps Part B front (-Y) -> Prow (-X) and wings (±X) -> Port/Starboard (±Y)
    "partC_scale": 0.176,
    "partC_loc": (0.352, 0.0, 0.294),  # Centered on stern inlaid circle inside golden crescent bay
    "partC_rot_z_deg": -90.0,          # Pavilion steps face forward (-X) toward central cathedral
    "civ6_final_rot_z_deg": 90.0,      # Maps Prow(-X) -> -Y, so Civ6 orient(-y, x, z) -> +X forward
}


def build_pbr_material(name: str, prefix: str, emission_strength: float = 1.6):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (500, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (180, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    def add_img(suffix: str, colorspace: str, y_pos: int):
        p = TEX_DIR / f"{prefix}_{suffix}.png"
        img = bpy.data.images.load(str(p), check_existing=True)
        img.colorspace_settings.name = colorspace
        img.pack()
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        node.location = (-360, y_pos)
        return node

    n_bc = add_img("BaseColor", "sRGB", 320)
    n_met = add_img("Metallic", "Non-Color", 60)
    n_rgh = add_img("Roughness", "Non-Color", -180)
    n_nrm = add_img("Normal", "Non-Color", -440)
    n_emi = add_img("Emission", "sRGB", -700)

    nt.links.new(n_bc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(n_met.outputs["Color"], bsdf.inputs["Metallic"])
    nt.links.new(n_rgh.outputs["Color"], bsdf.inputs["Roughness"])

    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.location = (-80, -440)
    nmap.inputs["Strength"].default_value = 0.55
    nt.links.new(n_nrm.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    nt.links.new(n_emi.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def import_part_glb(glb_path: Path, name: str, mat, collection):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    added = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in added if o.type == "MESH"]
    empties = [o for o in added if o.type != "MESH"]
    assert len(meshes) == 1, f"Expected 1 mesh in {glb_path.name}, got {len(meshes)}"
    obj = meshes[0]
    mw = obj.matrix_world.copy()
    obj.parent = None
    obj.matrix_world = mw
    for e in empties:
        bpy.data.objects.remove(e, do_unlink=True)

    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    collection.objects.link(obj)
    obj.name = name
    obj.data.name = name
    obj.rotation_mode = "XYZ"  # CRITICAL: glTF imports default to QUATERNION!

    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)
    obj.rotation_mode = "XYZ"

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()

    obj.data.materials.clear()
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def set_slot_uv(bm, faces, uv_layer, slot: int):
    col = slot % 4
    row = slot // 4
    u0 = (col + 0.13) / 4.0
    u1 = (col + 0.87) / 4.0
    v1 = 1.0 - (row + 0.13) / 4.0
    v0 = 1.0 - (row + 0.87) / 4.0
    du = u1 - u0
    dv = v1 - v0
    for f in faces:
        n = len(f.loops)
        for i, loop in enumerate(f.loops):
            ang = 2.0 * math.pi * i / max(n, 3)
            u = u0 + du * (0.5 + 0.36 * math.cos(ang))
            v = v0 + dv * (0.5 + 0.36 * math.sin(ang))
            loop[uv_layer].uv = (u, v)


def add_box(bm, uv_layer, p0: Vector, p1: Vector, slot: int):
    center = (p0 + p1) * 0.5
    size = p1 - p0
    mat = Matrix.Translation(center) @ Matrix.Diagonal((size.x, size.y, size.z, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    set_slot_uv(bm, faces, uv_layer, slot)
    return faces


def add_extruded_poly(bm, uv_layer, pts_xy, z_bot: float, z_top: float, bevel_inset: float, slot: int):
    cx = sum(p[0] for p in pts_xy) / len(pts_xy)
    cy = sum(p[1] for p in pts_xy) / len(pts_xy)
    z_mid = z_top - (z_top - z_bot) * 0.30
    ring_bot = [bm.verts.new((x, y, z_bot)) for (x, y) in pts_xy]
    ring_mid = [bm.verts.new((x, y, z_mid)) for (x, y) in pts_xy]
    ring_top = []
    for (x, y) in pts_xy:
        dx, dy = x - cx, y - cy
        d = math.hypot(dx, dy)
        s = max(0.28, (d - bevel_inset) / max(d, 1e-6))
        ring_top.append(bm.verts.new((cx + dx * s, cy + dy * s, z_top)))

    created = []
    n = len(pts_xy)
    for i in range(n):
        j = (i + 1) % n
        created.append(bm.faces.new((ring_bot[i], ring_bot[j], ring_mid[j], ring_mid[i])))
        created.append(bm.faces.new((ring_mid[i], ring_mid[j], ring_top[j], ring_top[i])))
    created.append(bm.faces.new(tuple(ring_top)))
    created.append(bm.faces.new(tuple(reversed(ring_bot))))
    set_slot_uv(bm, created, uv_layer, slot)
    return created


def add_front_viaduct(bm, uv_layer, deck_z_fn):
    """Graceful arched ivory-and-gold ceremonial viaduct linking front prow plaza to Part B's front gothic doorway."""
    x_start = -0.285
    x_end = -0.010  # enters Part B's front gothic entrance cleanly
    z_start = deck_z_fn(x_start, 0.0) - 0.002
    z_end = 0.328
    half_w = 0.0165
    rail_w = 0.0032
    rail_h = 0.0080
    deck_thick = 0.0075
    segs = 10

    xs = [x_start + (x_end - x_start) * i / segs for i in range(segs + 1)]
    zs = []
    for i in range(segs + 1):
        t = i / segs
        z_curve = z_start + (z_end - z_start) * (1.0 - (1.0 - t) ** 1.45) + 0.015 * math.sin(math.pi * t)
        zs.append(z_curve)

    road_faces, rail_faces, rune_faces = [], [], []
    for i in range(segs):
        x0, x1 = xs[i], xs[i + 1]
        z0, z1 = zs[i], zs[i + 1]
        vb = [
            bm.verts.new((x0, -half_w, z0 - deck_thick)),
            bm.verts.new((x1, -half_w, z1 - deck_thick)),
            bm.verts.new((x1, +half_w, z1 - deck_thick)),
            bm.verts.new((x0, +half_w, z0 - deck_thick)),
        ]
        vt = [
            bm.verts.new((x0, -half_w, z0)),
            bm.verts.new((x1, -half_w, z1)),
            bm.verts.new((x1, +half_w, z1)),
            bm.verts.new((x0, +half_w, z0)),
        ]
        road_faces.extend([
            bm.faces.new((vt[0], vt[1], vt[2], vt[3])),
            bm.faces.new((vb[3], vb[2], vb[1], vb[0])),
            bm.faces.new((vb[0], vb[1], vt[1], vt[0])),
            bm.faces.new((vb[2], vb[3], vt[3], vt[2])),
        ])
        if i == 0:
            road_faces.append(bm.faces.new((vb[3], vb[0], vt[0], vt[3])))
        if i == segs - 1:
            road_faces.append(bm.faces.new((vb[1], vb[2], vt[2], vt[1])))

        rw = 0.0025
        vr = [
            bm.verts.new((x0, -rw, z0 + 0.0008)),
            bm.verts.new((x1, -rw, z1 + 0.0008)),
            bm.verts.new((x1, +rw, z1 + 0.0008)),
            bm.verts.new((x0, +rw, z0 + 0.0008)),
        ]
        rune_faces.append(bm.faces.new((vr[0], vr[1], vr[2], vr[3])))

        for sign in (-1.0, 1.0):
            ya, yb = sorted((sign * (half_w - rail_w), sign * half_w))
            rb = [
                bm.verts.new((x0, ya, z0 - 0.001)),
                bm.verts.new((x1, ya, z1 - 0.001)),
                bm.verts.new((x1, yb, z1 - 0.001)),
                bm.verts.new((x0, yb, z0 - 0.001)),
            ]
            rt = [
                bm.verts.new((x0, ya, z0 + rail_h)),
                bm.verts.new((x1, ya, z1 + rail_h)),
                bm.verts.new((x1, yb, z1 + rail_h)),
                bm.verts.new((x0, yb, z0 + rail_h)),
            ]
            rail_faces.extend([
                bm.faces.new((rt[0], rt[1], rt[2], rt[3])),
                bm.faces.new((rb[0], rb[1], rt[1], rt[0])),
                bm.faces.new((rb[2], rb[3], rt[3], rt[2])),
            ])
            if i == 0:
                rail_faces.append(bm.faces.new((rb[3], rb[0], rt[0], rt[3])))
            if i == segs - 1:
                rail_faces.append(bm.faces.new((rb[1], rb[2], rt[2], rt[1])))

    set_slot_uv(bm, road_faces, uv_layer, 0)
    set_slot_uv(bm, rail_faces, uv_layer, 1)
    set_slot_uv(bm, rune_faces, uv_layer, 7)

    # 3 slender stone piers with champagne-gold capitals
    for idx in (2, 5, 8):
        px = xs[idx]
        pz_top = zs[idx] - deck_thick + 0.003
        pz_bot = deck_z_fn(px, 0.0) - 0.012
        if pz_top > pz_bot + 0.004:
            add_box(bm, uv_layer, Vector((px - 0.0065, -half_w + 0.002, pz_bot)), Vector((px + 0.0065, half_w - 0.002, pz_top)), 0)
            add_box(bm, uv_layer, Vector((px - 0.0080, -half_w - 0.0005, pz_top - 0.003)), Vector((px + 0.0080, half_w + 0.0005, pz_top + 0.0015)), 1)


def add_cypress(bm, uv_layer, x: float, y: float, z_base: float, height: float, radius: float, phase: float = 0.0):
    """Slender, aristocratic low-poly Silver-Elf cypress (~34 tris) tucked cleanly into hedges."""
    segs = 6
    z0 = z_base - 0.005
    z_trunk_top = z_base + height * 0.14
    tr = radius * 0.30

    tb = [bm.verts.new((x + tr * math.cos(2 * math.pi * i / segs + phase), y + tr * math.sin(2 * math.pi * i / segs + phase), z0)) for i in range(segs)]
    tt = [bm.verts.new((x + tr * 0.8 * math.cos(2 * math.pi * i / segs + phase), y + tr * 0.8 * math.sin(2 * math.pi * i / segs + phase), z_trunk_top)) for i in range(segs)]
    trunk_faces = [bm.faces.new((tb[i], tb[(i + 1) % segs], tt[(i + 1) % segs], tt[i])) for i in range(segs)]
    set_slot_uv(bm, trunk_faces, uv_layer, 6)

    # Slender 4-tier flame cypress profile (aspect ~1:4 like B-alt-winged)
    rings_spec = [
        (z_base + height * 0.08, radius * 0.78),
        (z_base + height * 0.28, radius * 1.00),
        (z_base + height * 0.56, radius * 0.72),
        (z_base + height * 0.80, radius * 0.38),
    ]
    rings = [
        [
            bm.verts.new((
                x + rr * math.cos(2 * math.pi * i / segs + phase),
                y + rr * math.sin(2 * math.pi * i / segs + phase),
                rz,
            ))
            for i in range(segs)
        ]
        for rz, rr in rings_spec
    ]
    apex = bm.verts.new((x, y, z_base + height))

    lower_faces = [bm.faces.new(tuple(reversed(rings[0])))]
    for r_idx in range(2):
        r0, r1 = rings[r_idx], rings[r_idx + 1]
        for i in range(segs):
            lower_faces.append(bm.faces.new((r0[i], r0[(i + 1) % segs], r1[(i + 1) % segs], r1[i])))
    upper_faces = []
    for i in range(segs):
        upper_faces.append(bm.faces.new((rings[2][i], rings[2][(i + 1) % segs], rings[3][(i + 1) % segs], rings[3][i])))
        upper_faces.append(bm.faces.new((rings[3][i], rings[3][(i + 1) % segs], apex)))

    set_slot_uv(bm, lower_faces, uv_layer, 2)  # deep cypress green
    set_slot_uv(bm, upper_faces, uv_layer, 5)  # sunlit upper foliage


def add_canopy_tree(bm, uv_layer, x: float, y: float, z_base: float, height: float, crown_r: float, seed_ang: float = 0.0):
    """Lush low-crowned Silver-Elf garden tree (~72 tris) nestled snugly inside the stern crescent bay."""
    segs = 5
    z0 = z_base - 0.005
    z_fork = z_base + height * 0.32  # compact sturdy trunk so crown hugs the garden lushly
    tr = crown_r * 0.16
    tb = [bm.verts.new((x + tr * math.cos(2 * math.pi * i / segs), y + tr * math.sin(2 * math.pi * i / segs), z0)) for i in range(segs)]
    tt = [bm.verts.new((x + tr * 0.78 * math.cos(2 * math.pi * i / segs), y + tr * 0.78 * math.sin(2 * math.pi * i / segs), z_fork)) for i in range(segs)]
    trunk_faces = [bm.faces.new((tb[i], tb[(i + 1) % segs], tt[(i + 1) % segs], tt[i])) for i in range(segs)]
    set_slot_uv(bm, trunk_faces, uv_layer, 6)

    # 3 lush overlapping flattened organic lobes
    lobes = [
        (Vector((x, y, z_base + height * 0.56)), crown_r * 1.05, 0.78, 3),
        (Vector((x + crown_r * 0.45 * math.cos(seed_ang), y + crown_r * 0.45 * math.sin(seed_ang), z_base + height * 0.46)), crown_r * 0.78, 0.72, 2),
        (Vector((x - crown_r * 0.32 * math.cos(seed_ang + 1.2), y - crown_r * 0.32 * math.sin(seed_ang + 1.2), z_base + height * 0.72)), crown_r * 0.74, 0.74, 5),
    ]
    for center, rad, zscale, slot in lobes:
        mat = Matrix.Translation(center) @ Matrix.Diagonal((rad, rad, rad * zscale, 1.0))
        res = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0, matrix=mat)
        vset = set(res["verts"])
        faces = [f for f in bm.faces if all(v in vset for v in f.verts)]
        set_slot_uv(bm, faces, uv_layer, slot)


def add_symmetric_hedge(bm, uv_layer, pts_pos_y, deck_z_fn, hedge_h: float = 0.012, curb_h: float = 0.0045):
    for sign in (1.0, -1.0):
        pts = [(x, sign * y) for (x, y) in pts_pos_y]
        if sign < 0:
            pts = list(reversed(pts))
        zs = [deck_z_fn(x, y) for (x, y) in pts]
        z_bot = min(zs) - 0.006
        z_surface = sum(zs) / len(zs)
        add_extruded_poly(bm, uv_layer, pts, z_bot, z_surface + curb_h, bevel_inset=0.002, slot=8)
        cx = sum(p[0] for p in pts) / len(pts)
        cy = sum(p[1] for p in pts) / len(pts)
        inner = []
        for (x, y) in pts:
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            s = max(0.38, (d - 0.0038) / max(d, 1e-6))
            inner.append((cx + dx * s, cy + dy * s))
        add_extruded_poly(bm, uv_layer, inner, z_surface + curb_h - 0.002, z_surface + hedge_h, bevel_inset=0.004, slot=4)


def build_detail_mesh(hull_obj, mat_engine, collection):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    bvh_hull = BVHTree.FromObject(hull_obj, depsgraph)

    def deck_z(x: float, y: float) -> float:
        hit, _, _, _ = bvh_hull.ray_cast(Vector((x, y, 0.332)), Vector((0.0, 0.0, -1.0)), 0.15)
        if hit is not None:
            return hit.z
        hit2, _, _, _ = bvh_hull.ray_cast(Vector((x, y, 0.42)), Vector((0.0, 0.0, -1.0)), 0.25)
        return hit2.z if hit2 is not None else 0.302

    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    # 1) Front Ceremonial Arched Viaduct (linking prow walkway cleanly to cathedral front entrance)
    add_front_viaduct(bm, uv_layer, deck_z)

    # 2) Symmetric Trimmed Planting Beds & Boxwood Hedges (matching Concept B-alt-winged)
    # Prow wedge beds
    add_symmetric_hedge(bm, uv_layer, [
        (-0.345, 0.056), (-0.232, 0.070), (-0.230, 0.105), (-0.335, 0.078)
    ], deck_z, hedge_h=0.010, curb_h=0.004)

    # Mid-fore curved flank hedge beds (inside hull border, stopping cleanly before winged towers)
    add_symmetric_hedge(bm, uv_layer, [
        (-0.215, 0.114), (-0.148, 0.146), (-0.078, 0.178),
        (-0.070, 0.206), (-0.155, 0.178), (-0.222, 0.136)
    ], deck_z, hedge_h=0.012, curb_h=0.0045)

    # Central cathedral front collar hedges (hugging Part B's circular base left/right of front viaduct)
    cx_b = SPEC["partB_loc"][0]
    for sign in (1.0, -1.0):
        arc_pts = []
        r_in, r_out = 0.088, 0.112
        angs = [math.radians(a) for a in (160, 144, 128)]  # flanking prow doorway (-X = 180°), clear of side bridges (90°)
        for a in angs:
            arc_pts.append((cx_b + r_in * math.cos(a), sign * r_in * math.sin(a)))
        for a in reversed(angs):
            arc_pts.append((cx_b + r_out * math.cos(a), sign * r_out * math.sin(a)))
        if sign > 0:
            arc_pts = list(reversed(arc_pts))
        zs = [deck_z(x, y) for (x, y) in arc_pts]
        add_extruded_poly(bm, uv_layer, arc_pts, min(zs) - 0.005, sum(zs)/len(zs) + 0.011, bevel_inset=0.0025, slot=4)

    # Aft flank hedge beds (between winged towers and stern crescent bay)
    add_symmetric_hedge(bm, uv_layer, [
        (0.145, 0.168), (0.212, 0.148), (0.266, 0.124),
        (0.276, 0.148), (0.220, 0.176), (0.154, 0.198)
    ], deck_z, hedge_h=0.012, curb_h=0.0045)

    # 3) Slender Sculpted Silver-Elf Cypress Trees (seated inside hedges, aspect ~1:4)
    cypress_specs = [
        # Fore flank hedge cypresses (4 per side)
        (-0.200, 0.134, 0.036, 0.0068),
        (-0.168, 0.152, 0.046, 0.0076),
        (-0.132, 0.168, 0.042, 0.0072),
        (-0.098, 0.184, 0.054, 0.0082),
        # Cathedral front collar sentinel cypresses (2 per side, embedded inside collar hedge)
        (-0.026, 0.048, 0.056, 0.0080),
        (-0.014, 0.072, 0.044, 0.0072),
        # Aft flank hedge cypresses (4 per side)
        (0.166, 0.180, 0.048, 0.0078),
        (0.200, 0.162, 0.040, 0.0072),
        (0.236, 0.146, 0.052, 0.0080),
        (0.268, 0.130, 0.044, 0.0074),
    ]
    for idx, (x, y, h, r) in enumerate(cypress_specs):
        for sign in (1.0, -1.0):
            zb = deck_z(x, sign * y) + 0.006  # seated directly into top of hedge bed!
            add_cypress(bm, uv_layer, x, sign * y, zb, h, r, phase=idx * 0.55)

    # 4) Lush Low-Crowned Rounded Canopy Trees framing Part C's Jade Pavilion inside the Stern Crescent Bay
    canopy_specs = [
        # (x, +y, height, crown_r) — tucked cleanly inside the crescent bay curve, kissing pavilion eaves without clipping
        (0.296, 0.104, 0.052, 0.022),
        (0.338, 0.114, 0.062, 0.026),
        (0.382, 0.098, 0.054, 0.023),
        (0.408, 0.062, 0.044, 0.019),
    ]
    for idx, (x, y, h, cr) in enumerate(canopy_specs):
        for sign in (1.0, -1.0):
            zb = deck_z(x, sign * y)
            add_canopy_tree(bm, uv_layer, x, sign * y, zb, h, cr, seed_ang=idx * 1.35 + (0.45 if sign < 0 else 0.0))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("GEO-engine")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new("GEO-engine", mesh)
    collection.objects.link(obj)
    obj.data.materials.append(mat_engine)
    for p in obj.data.polygons:
        p.use_smooth = False
    return obj


def render_verification_views(objs):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("SkyWorld")
    nt = world.node_tree
    bg = nt.nodes["Background"]
    bg.inputs[0].default_value = (0.60, 0.66, 0.74, 1.0)
    bg.inputs[1].default_value = 0.85
    scene.world = world

    def add_sun(name, energy, color, rot_deg):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(2.5)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lo)

    add_sun("KeySun", 3.8, (1.00, 0.96, 0.88), (48, 12, -38))
    add_sun("FillSun", 1.25, (0.76, 0.86, 1.00), (65, 0, 145))
    add_sun("UnderBounce", 0.95, (0.65, 0.88, 1.00), (-130, 0, 20))

    cam_d = bpy.data.cameras.new("AuditCam")
    cam = bpy.data.objects.new("AuditCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def aim_and_render(fname: str, loc, look_at, lens: float = 42.0, ortho: bool = False, ortho_scale: float = 1.15):
        cam.location = Vector(loc)
        direction = Vector(look_at) - cam.location
        cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        if ortho:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = ortho_scale
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lens
        scene.render.filepath = str(RENDER_DIR / fname)
        bpy.ops.render.render(write_still=True)

    # After final +90° Z rotation: Prow = -Y, Stern = +Y, Port = -X, Starboard = +X!
    # 1) Hero 3/4 front-starboard matching star-temple-concept-B-alt-winged.png (full silhouette framed!)
    aim_and_render("v02_hero_match.png", (0.92, -0.98, 0.86), (0.0, 0.02, 0.30), lens=44.0)
    # 2) Rear 3/4 showing Stern Serene Garden + Jade Pavilion + Twin Winged Towers
    aim_and_render("v02_rear_34.png", (-0.86, 0.96, 0.80), (0.0, 0.06, 0.31), lens=44.0)
    # 3) Close-up on Central Cathedral, Eye of Stars, Front Viaduct, Winged Towers & Stern Pavilion
    aim_and_render("v02_closeup_deck.png", (0.58, -0.56, 0.68), (0.0, 0.06, 0.38), lens=46.0)
    # 4) Orthographic Top-Down (rotated horizontally so full 1.0 ship length spans 1280px width cleanly!)
    cam.location = Vector((0.0, 0.0, 2.2))
    cam.rotation_euler = Euler((0.0, 0.0, math.radians(-90.0)), "XYZ")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 1.12
    scene.render.filepath = str(RENDER_DIR / "v02_top.png")
    bpy.ops.render.render(write_still=True)
    # 5) Orthographic Side Profile (Prow left = -Y, Stern right = +Y)
    aim_and_render("v02_side.png", (2.0, 0.0, 0.32), (0.0, 0.0, 0.32), ortho=True, ortho_scale=1.14)
    # 6) Underside 3/4 showing glowing anti-gravity rings & crisp diamond keel
    aim_and_render("v02_underside.png", (0.80, -0.86, -0.18), (0.0, 0.0, 0.18), lens=40.0)

    # 7) Clean Clay + Wireframe Topology Overlay (using Blender Freestyle / Wireframe modifier on clones)
    clay_mat = bpy.data.materials.new("ClayMat")
    clay_mat.use_nodes = True
    bsdf_c = clay_mat.node_tree.nodes["Principled BSDF"]
    bsdf_c.inputs["Base Color"].default_value = (0.76, 0.78, 0.80, 1.0)
    bsdf_c.inputs["Roughness"].default_value = 0.65
    wire_mat = bpy.data.materials.new("WireMat")
    wire_mat.use_nodes = True
    bsdf_w = wire_mat.node_tree.nodes["Principled BSDF"]
    bsdf_w.inputs["Base Color"].default_value = (0.08, 0.16, 0.24, 1.0)
    bsdf_w.inputs["Roughness"].default_value = 0.4

    orig_mats = {}
    wire_mods = []
    for o in objs:
        orig_mats[o] = list(o.data.materials)
        o.data.materials.clear()
        o.data.materials.append(clay_mat)
        o.data.materials.append(wire_mat)
        wm = o.modifiers.new("AuditWire", "WIREFRAME")
        wm.thickness = 0.0006
        wm.use_even_offset = False
        wm.use_replace = False
        wm.material_offset = 1
        wm.offset = 0.25
        wire_mods.append((o, wm))

    aim_and_render("v02_wireframe_hero.png", (0.92, -0.98, 0.86), (0.0, 0.02, 0.30), lens=44.0)

    for o, wm in wire_mods:
        o.modifiers.remove(wm)
        o.data.materials.clear()
        for m in orig_mats[o]:
            o.data.materials.append(m)


def export_lod_glb(objs, out_path: Path, decimate_ratio: float = 1.0):
    clones = []
    if decimate_ratio < 0.999:
        for o in objs:
            c = o.copy()
            c.data = o.data.copy()
            bpy.context.scene.collection.objects.link(c)
            mod = c.modifiers.new("Decimate", "DECIMATE")
            mod.ratio = decimate_ratio
            bpy.context.view_layer.objects.active = c
            c.select_set(True)
            bpy.ops.object.modifier_apply(modifier=mod.name)
            c.select_set(False)
            clones.append(c)
        export_objs = clones
    else:
        export_objs = objs

    bpy.ops.object.select_all(action="DESELECT")
    for o in export_objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in export_objs)
    for c in clones:
        bpy.data.objects.remove(c, do_unlink=True)
    return tris


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("Star Temple LOD0")
    bpy.context.scene.collection.children.link(col)

    mat_hull = build_pbr_material("StarTemple_Hull", "StarTemple_Hull", emission_strength=1.8)
    mat_palace = build_pbr_material("StarTemple_Palace", "StarTemple_Palace", emission_strength=1.6)
    mat_garden = build_pbr_material("StarTemple_Garden", "StarTemple_Garden", emission_strength=1.5)
    mat_engine = build_pbr_material("StarTemple_Engine", "StarTemple_Engine", emission_strength=1.5)

    hull = import_part_glb(PARTS_DIR / "partA_hull_p20.glb", "GEO-hull", mat_hull, col)
    palace = import_part_glb(PARTS_DIR / "partB_palace_p20.glb", "GEO-palace", mat_palace, col)
    garden = import_part_glb(PARTS_DIR / "partC_garden_p20.glb", "GEO-garden", mat_garden, col)

    # Apply frozen mating transforms in native assembly frame (Prow=-X, Stern=+X, Wings=±Y)
    palace.rotation_euler = Euler((0.0, 0.0, math.radians(SPEC["partB_rot_z_deg"])), "XYZ")
    palace.scale = (SPEC["partB_scale"],) * 3
    palace.location = Vector(SPEC["partB_loc"])

    garden.rotation_euler = Euler((0.0, 0.0, math.radians(SPEC["partC_rot_z_deg"])), "XYZ")
    garden.scale = (SPEC["partC_scale"],) * 3
    garden.location = Vector(SPEC["partC_loc"])

    bpy.context.view_layer.update()

    # Build Part D (Front Arched Viaduct + Stylized Foliage) with exact BVH deck raycasting
    detail = build_detail_mesh(hull, mat_engine, col)

    objs = [hull, palace, garden, detail]

    # Final canonical Civ VI orientation: rotate +90° around Z so Prow(-X) -> -Y, Stern(+X) -> +Y, Wings(±Y) -> ±X
    rot_m = Matrix.Rotation(math.radians(SPEC["civ6_final_rot_z_deg"]), 4, "Z")
    for o in objs:
        o.matrix_world = rot_m @ o.matrix_world
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.select_set(False)

    audit = {"spec": SPEC, "parts": {}, "levels": []}
    all_pts = []
    for o in objs:
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        pts = [o.matrix_world @ v.co for v in o.data.vertices]
        all_pts.extend(pts)
        audit["parts"][o.name] = {
            "material": o.data.materials[0].name,
            "verts": len(o.data.vertices),
            "polys": len(o.data.polygons),
            "tris": tris,
            "bbox": {
                "x": [round(min(p.x for p in pts), 4), round(max(p.x for p in pts), 4)],
                "y": [round(min(p.y for p in pts), 4), round(max(p.y for p in pts), 4)],
                "z": [round(min(p.z for p in pts), 4), round(max(p.z for p in pts), 4)],
            },
        }
    audit["overall_bbox"] = {
        "x": [round(min(p.x for p in all_pts), 4), round(max(p.x for p in all_pts), 4)],
        "y": [round(min(p.y for p in all_pts), 4), round(max(p.y for p in all_pts), 4)],
        "z": [round(min(p.z for p in all_pts), 4), round(max(p.z for p in all_pts), 4)],
    }

    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "star-temple-modular-v02.blend"))

    t0 = export_lod_glb(objs, ROOT / "star-temple-modular-v02-lod0.glb", 1.0)
    t1 = export_lod_glb(objs, ROOT / "star-temple-modular-v02-lod1.glb", 0.55)
    t2 = export_lod_glb(objs, ROOT / "star-temple-modular-v02-lod2.glb", 0.25)
    audit["levels"] = [
        {"level": "LOD0", "triangles": t0},
        {"level": "LOD1", "triangles": t1},
        {"level": "LOD2", "triangles": t2},
    ]
    (ROOT / "assembly-audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    render_verification_views(objs)
    print("ASSEMBLE_V02_DONE", json.dumps({
        "LOD0": t0, "LOD1": t1, "LOD2": t2,
        "palace_bbox": audit["parts"]["GEO-palace"]["bbox"],
        "parts": {k: v["tris"] for k, v in audit["parts"].items()},
    }))


if __name__ == "__main__":
    main()
