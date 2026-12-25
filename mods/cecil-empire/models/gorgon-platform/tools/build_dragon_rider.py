"""Build the High-Detail Dragon-Rider Type-I Air Fighter Sub-Asset (Pure Blender SubSurf + Precision CAD + Crisp Wing Rune Textures).

Matches the user's 23s 3D video & 龙骑兵-I型空战机 concept sheet:
  - GEO-dr_fuselage: Sculpted ovoid gunmetal hull + sloped canopy + pilot bust + rear thruster & radiator + 8 underside bomb pods + tapered keel spire
  - GEO-dr_wings_fins_halo: Swept crescent saucer wings (with painted glowing cyan triangle-circle rune texture!) + twin gear hinges + bat-wing dorsal fins + lower cyan anti-gravity halo

Outputs:
  models/cecil-empire/models/gorgon-platform/parts/dragon_rider_v2.blend
  models/cecil-empire/models/gorgon-platform/textures/dr_wing_rune_*.png
  models/cecil-empire/models/gorgon-platform/renders/dr-preview/*.png

Run:
  blender -b --factory-startup --python tools/build_dragon_rider.py
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec

OUT_PARTS = spec.PARTS_DIR
OUT_TEX = spec.TEX_DIR
OUT_RENDERS = spec.RENDERS_DIR / "dr-preview"
OUT_PARTS.mkdir(parents=True, exist_ok=True)
OUT_TEX.mkdir(parents=True, exist_ok=True)
OUT_RENDERS.mkdir(parents=True, exist_ok=True)


def generate_wing_rune_textures(size=1024):
    """Paint crisp glowing cyan Dragon-Rider circular triangle runes & directional arrows from 龙骑兵.jpg / video."""
    from PIL import Image, ImageDraw, ImageFilter

    bc = Image.new("RGB", (size, size), (42, 49, 58))
    emi = Image.new("RGB", (size, size), (0, 0, 0))
    met = Image.new("L", (size, size), 198)
    rgh = Image.new("L", (size, size), 88)

    d_bc = ImageDraw.Draw(bc)
    d_em = ImageDraw.Draw(emi)
    d_mt = ImageDraw.Draw(met)
    d_rg = ImageDraw.Draw(rgh)

    # Subtle radial panel seams across wing surface
    cx = int(size * (0.5 + (0.53 - 0.45) / 0.96))
    cy = size // 2
    for rr in (int(size * 0.15), int(size * 0.22), int(size * 0.30)):
        d_bc.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), outline=(26, 31, 38), width=3)
        d_rg.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), outline=135, width=3)

    # Luminous cyan sigil sized for full-wing [0..1] span so horns NEVER clamp!
    glow_layer = Image.new("L", (size, size), 0)
    d_gl = ImageDraw.Draw(glow_layer)

    r_out = int(size * 0.125)
    r_mid = int(size * 0.100)
    r_tri = int(size * 0.094)

    # Outer double magic ring & dashed arcane glyph ticks
    d_gl.ellipse((cx - r_out, cy - r_out, cx + r_out, cy + r_out), outline=245, width=8)
    d_gl.ellipse((cx - r_mid, cy - r_mid, cx + r_mid, cy + r_mid), outline=220, width=6)
    for k in range(24):
        a0 = 2.0 * math.pi * k / 24.0
        a1 = a0 + math.pi / 36.0
        r_tick0, r_tick1 = r_mid + 5, r_out - 5
        p0 = (cx + r_tick0 * math.cos(a0), cy + r_tick0 * math.sin(a0))
        p1 = (cx + r_tick1 * math.cos(a1), cy + r_tick1 * math.sin(a1))
        d_gl.line([p0, p1], fill=215, width=4)

    # Inscribed sharp cyan triangle pointing outward (+X in wing UV space = side edge)
    tri_pts = []
    for k in range(3):
        a = math.radians(120.0 * k)
        tri_pts.append((cx + r_tri * math.cos(a), cy + r_tri * math.sin(a)))
    d_gl.polygon(tri_pts, outline=255, width=8)
    inner_pts = [
        (cx + r_tri * 0.55 * math.cos(math.radians(120.0 * k + 60.0)),
         cy + r_tri * 0.55 * math.sin(math.radians(120.0 * k + 60.0)))
        for k in range(3)
    ]
    d_gl.polygon(inner_pts, outline=205, width=5)

    # Forward & Aft curved arcane arrow runes sweeping cleanly into crescent wing horns!
    for sy in (-1, 1):
        ay = cy + sy * int(size * 0.195)
        ax = cx - int(size * 0.085)
        tip = (ax + 12, ay + sy * 36)
        tail = (ax - 12, ay - sy * 32)
        d_gl.line([tail, tip], fill=245, width=7)
        d_gl.line([tip, (tip[0] - 18, tip[1] - sy * 14)], fill=245, width=7)
        d_gl.line([tip, (tip[0] + 10, tip[1] - sy * 18)], fill=245, width=7)

    # Combine crisp core + subtle cyan bloom onto BaseColor / Emission / Roughness / Metallic
    halo = glow_layer.filter(ImageFilter.GaussianBlur(radius=9))
    core_arr = glow_layer.load()
    halo_arr = halo.load()
    px_bc = bc.load()
    px_em = emi.load()
    px_mt = met.load()
    px_rg = rgh.load()
    for y in range(size):
        for x in range(size):
            c = core_arr[x, y] / 255.0
            h = halo_arr[x, y] / 255.0
            v = min(1.0, c * 0.95 + h * 0.45)
            if v > 0.02:
                r0, g0, b0 = px_bc[x, y]
                px_bc[x, y] = (
                    int(r0 * (1 - v) + 95 * v),
                    int(g0 * (1 - v) + 224 * v),
                    int(b0 * (1 - v) + 255 * v),
                )
                ev = min(1.0, c + h * 0.35)
                px_em[x, y] = (int(62 * ev), int(218 * ev), int(255 * ev))
                if c > 0.25:
                    px_mt[x, y] = 15
                    px_rg[x, y] = 36

    paths = {
        "BaseColor": OUT_TEX / "dr_wing_rune_BaseColor.png",
        "Emission": OUT_TEX / "dr_wing_rune_Emission.png",
        "Metallic": OUT_TEX / "dr_wing_rune_Metallic.png",
        "Roughness": OUT_TEX / "dr_wing_rune_Roughness.png",
    }
    bc.save(paths["BaseColor"], optimize=True)
    emi.save(paths["Emission"], optimize=True)
    met.save(paths["Metallic"], optimize=True)
    rgh.save(paths["Roughness"], optimize=True)
    return paths


if "--generate-tex-only" in sys.argv:
    res = generate_wing_rune_textures(1024)
    print("GENERATED WING RUNES:", {k: str(v) for k, v in res.items()})
    sys.exit(0)


import bmesh
import bpy
from mathutils import Euler, Matrix, Vector


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, metallic=0.72, roughness=0.32, emission=None, emission_strength=0.0):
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


def make_wing_rune_material(tex_paths):
    mat = bpy.data.materials.new("MAT_DR_WingRune")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    def add_tex(key, cs, target_input):
        img = bpy.data.images.load(str(tex_paths[key]), check_existing=True)
        img.colorspace_settings.name = cs
        img.pack()
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        nt.links.new(n.outputs["Color"], target_input)

    add_tex("BaseColor", "sRGB", bsdf.inputs["Base Color"])
    add_tex("Metallic", "Non-Color", bsdf.inputs["Metallic"])
    add_tex("Roughness", "Non-Color", bsdf.inputs["Roughness"])
    add_tex("Emission", "sRGB", bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 2.6
    return mat


def add_cylinder(bm, center: Vector, r_bot: float, r_top: float, height: float, segs=16, rot_euler=(0, 0, 0), mat_index=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r_bot, radius2=r_top, depth=height, matrix=mat)
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    for f in faces:
        f.material_index = mat_index
    return faces


def add_lathe(bm, profile_rz, segs=32, center=(0, 0, 0), rot_euler=(0, 0, 0), mat_index=0):
    cx0, cy0, cz0 = center
    rot = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    xf = Matrix.Translation(Vector((cx0, cy0, cz0))) @ rot
    rings = [[bm.verts.new(xf @ Vector((r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs), z)))
              for i in range(segs)] for (r, z) in profile_rz]
    faces = []
    for k in range(len(rings) - 1):
        a, b = rings[k], rings[k + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            f = bm.faces.new((a[i], a[ni], b[ni], b[i]))
            f.material_index = mat_index
            faces.append(f)
    f0 = bm.faces.new(tuple(reversed(rings[0])))
    f1 = bm.faces.new(tuple(rings[-1]))
    f0.material_index = mat_index
    f1.material_index = mat_index
    faces.extend([f0, f1])
    return faces


def add_box(bm, center: Vector, size: Vector, rot_euler=(0, 0, 0), mat_index=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((size.x, size.y, size.z, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = set(res["verts"])
    faces = [f for f in bm.faces if all(v in verts for v in f.verts)]
    for f in faces:
        f.material_index = mat_index
    return faces


def add_torus(bm, center_z: float, major_r: float, minor_r: float, major_segs=40, minor_segs=8, mat_index=3, flatten_z=0.45):
    rings = []
    for i in range(major_segs):
        t = 2 * math.pi * i / major_segs
        ct, st = math.cos(t), math.sin(t)
        rings.append([
            bm.verts.new(((major_r + minor_r * math.cos(2 * math.pi * j / minor_segs)) * ct,
                          (major_r + minor_r * math.cos(2 * math.pi * j / minor_segs)) * st,
                          center_z + minor_r * math.sin(2 * math.pi * j / minor_segs) * flatten_z))
            for j in range(minor_segs)
        ])
    faces = []
    for i in range(major_segs):
        ni = (i + 1) % major_segs
        for j in range(minor_segs):
            nj = (j + 1) % minor_segs
            f = bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
            f.material_index = mat_index
            faces.append(f)
    return faces


def assign_normalized_uvs(bm):
    uv_layer = bm.loops.layers.uv.verify()
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    x0, y0, z0 = min(xs), min(ys), min(zs)
    span = max(max(xs) - x0, max(ys) - y0, max(zs) - z0, 1e-4)
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for l in f.loops:
            c = l.vert.co
            nx, ny, nz = (c.x - x0) / span, (c.y - y0) / span, (c.z - z0) / span
            if az >= ax and az >= ay:
                u, v = nx, ny
            elif ay >= ax and ay >= az:
                u, v = nx, nz
            else:
                u, v = ny, nz
            l[uv_layer].uv = (0.02 + 0.96 * u, 0.02 + 0.96 * v)


def apply_weighted_normals(obj, sharp_deg=34.0):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    thresh = math.radians(sharp_deg)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = (len(e.link_faces) == 2 and e.link_faces[0].normal.angle(e.link_faces[1].normal, 0.0) < thresh)
    bm.to_mesh(obj.data)
    bm.free()

    wn = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
    wn.mode = "FACE_AREA"
    wn.weight = 65
    wn.keep_sharp = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=wn.name)
    obj.select_set(False)


def build_dragon_rider(mats, wing_rune_mat):
    col = bpy.data.collections.new("Dragon Rider Source")
    bpy.context.scene.collection.children.link(col)

    # -------------------------------------------------------------------------
    # 1) GEO-dr_fuselage: Sculpted SubSurf Ovoid Metallic Hull + Canopy + Pilot + 8 Pods + Rear Exhaust + Keel
    # -------------------------------------------------------------------------
    # Start with clean elliptical saucer-and-keel hull body mesh and apply SubSurf(2) for smooth organic-aerospace loft!
    bm_hull = bmesh.new()
    # Cross-section stations in (rx, ry, z) forming smooth ovoid dome -> wide shoulder waist -> tapered keel!
    # Forward = -Y (slightly sharper forward nose shift y_off = -0.02), symmetrical along X!
    stations = [
        (0.012, 0.012, -0.375, 0.015),  # tapered keel tip
        (0.042, 0.048, -0.265, 0.012),  # slim keel neck
        (0.115, 0.125, -0.155, 0.005),  # glowing cyan under-vent belly transition
        (0.245, 0.235, -0.055, 0.000),  # lower armored shoulder
        (0.320, 0.285,  0.000, 0.000),  # wide equator belt
        (0.295, 0.265,  0.048, 0.005),  # upper shoulder deck
        (0.205, 0.205,  0.118, 0.012),  # dorsal carapace arch
        (0.115, 0.128,  0.165, 0.018),  # crown top ridge
    ]
    segs = 24
    rings = []
    for rx, ry, z, y_shift in stations:
        ring = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            # Slightly widen flanks relative to front nose for dramatic video silhouette
            px = rx * math.cos(a)
            py = ry * math.sin(a) + y_shift
            ring.append(bm_hull.verts.new((px, py, z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        a, b = rings[k], rings[k + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            f = bm_hull.faces.new((a[i], a[ni], b[ni], b[i]))
            f.material_index = 0
    f_bot = bm_hull.faces.new(tuple(reversed(rings[0])))
    f_top = bm_hull.faces.new(tuple(rings[-1]))
    f_bot.material_index = 0
    f_top.material_index = 0
    bmesh.ops.recalc_face_normals(bm_hull, faces=bm_hull.faces)

    mesh_hull = bpy.data.meshes.new("GEO-dr_fuselage")
    for m in mats:
        mesh_hull.materials.append(m)
    bm_hull.to_mesh(mesh_hull)
    bm_hull.free()

    obj_fuselage = bpy.data.objects.new("GEO-dr_fuselage", mesh_hull)
    col.objects.link(obj_fuselage)
    obj_fuselage.rotation_mode = "XYZ"

    # Subdivide smoothly to get crisp rounded automotive/aerospace sheen, then merge hard-surface features cleanly
    sub = obj_fuselage.modifiers.new("Sub", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 1
    bpy.context.view_layer.objects.active = obj_fuselage
    obj_fuselage.select_set(True)
    bpy.ops.object.modifier_apply(modifier=sub.name)
    obj_fuselage.select_set(False)

    bm = bmesh.new()
    bm.from_mesh(obj_fuselage.data)

    # A. Sloped Contoured Trapezoidal Cockpit Canopy Housing ("驾驶舱") hugging dome curvature!
    # Loft 3 curved trapezoidal sections closely along nose-dome profile
    def loft_box_tapered(secs, m_idx):
        rings_l = [[bm.verts.new(p) for p in ring] for ring in secs]
        m = len(rings_l[0])
        for k in range(len(rings_l) - 1):
            a, b = rings_l[k], rings_l[k + 1]
            for i in range(m):
                ni = (i + 1) % m
                f = bm.faces.new((a[i], a[ni], b[ni], b[i]))
                f.material_index = m_idx
        f0 = bm.faces.new(tuple(reversed(rings_l[0])))
        f1 = bm.faces.new(tuple(rings_l[-1]))
        f0.material_index = m_idx
        f1.material_index = m_idx

    # Steel canopy bezel arched flush over nose-dome slope (pulled proud so inner dome never clips!)
    loft_box_tapered([
        [Vector((-0.072, -0.222, 0.052)), Vector((0.072, -0.222, 0.052)), Vector((0.062, -0.222, 0.095)), Vector((-0.062, -0.222, 0.095))],
        [Vector((-0.064, -0.158, 0.095)), Vector((0.064, -0.158, 0.095)), Vector((0.052, -0.158, 0.142)), Vector((-0.052, -0.158, 0.142))],
        [Vector((-0.052, -0.078, 0.120)), Vector((0.052, -0.078, 0.120)), Vector((0.042, -0.078, 0.162)), Vector((-0.042, -0.078, 0.162))],
    ], m_idx=1)
    # Dark glossy curved canopy glass sitting cleanly proud of bezel
    loft_box_tapered([
        [Vector((-0.054, -0.230, 0.058)), Vector((0.054, -0.230, 0.058)), Vector((0.046, -0.230, 0.094)), Vector((-0.046, -0.230, 0.094))],
        [Vector((-0.048, -0.160, 0.104)), Vector((0.048, -0.160, 0.104)), Vector((0.038, -0.160, 0.146)), Vector((-0.038, -0.160, 0.146))],
        [Vector((-0.038, -0.082, 0.128)), Vector((0.038, -0.082, 0.128)), Vector((0.030, -0.082, 0.166)), Vector((-0.030, -0.082, 0.166))],
    ], m_idx=7)

    for sign in (-1.0, 1.0):
        # Flush trapezoidal cheek windows + crisp small red side nav pods
        add_box(bm, Vector((sign * 0.115, -0.148, 0.086)), Vector((0.050, 0.068, 0.026)), rot_euler=(0.40, sign * -0.42, sign * 0.35), mat_index=7)
        add_cylinder(bm, Vector((sign * 0.215, -0.175, 0.024)), 0.014, 0.009, 0.032, segs=12, rot_euler=(math.radians(82), 0.0, sign * -0.45), mat_index=6)

    # B. Underside Cyan Under-Vent Crescent Glow ("腹下蓝色魔力核心", tucked cleanly along keel throat)
    add_torus(bm, -0.155, 0.114, 0.011, major_segs=24, minor_segs=6, mat_index=4, flatten_z=0.65)

    # C. Rear Thruster Exhaust Shroud + Glowing Cyan Circular Thruster Core + Cooling Louver Ridges (dr_fuselage_rear_ref.png!)
    add_cylinder(bm, Vector((0.0, 0.215, 0.038)), 0.078, 0.068, 0.095, segs=18, rot_euler=(math.radians(92), 0, 0), mat_index=1)
    add_cylinder(bm, Vector((0.0, 0.262, 0.036)), 0.048, 0.052, 0.024, segs=16, rot_euler=(math.radians(92), 0, 0), mat_index=4)
    for sign in (-1.0, 1.0):
        for k in range(3):
            add_box(bm, Vector((sign * (0.095 + 0.024 * k), 0.165, 0.095 - 0.014 * k)), Vector((0.016, 0.082, 0.016)), rot_euler=(-0.38, sign * -0.25, 0), mat_index=0)

    # D. 8 Vertical Underside Cylindrical Bomb/Thruster Pods ("1号标准航弹" — 4 per flank!)
    for sign in (-1.0, 1.0):
        pod_coords = [
            (sign * 0.165, -0.125, -0.095),
            (sign * 0.205, -0.072, -0.092),
            (sign * 0.232, -0.012, -0.090),
            (sign * 0.220,  0.052, -0.092),
        ]
        for px, py, pz in pod_coords:
            # Cylindrical canister body + dome cap bottom + brass strap
            add_lathe(bm, [
                (0.008, pz - 0.058),
                (0.021, pz - 0.044),
                (0.023, pz + 0.045),
                (0.018, pz + 0.068),
            ], segs=12, center=(px, py, 0.0), mat_index=1)
            add_cylinder(bm, Vector((px, py, pz - 0.020)), 0.024, 0.024, 0.010, segs=12, mat_index=3)

    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    assign_normalized_uvs(bm)
    bm.to_mesh(obj_fuselage.data)
    bm.free()
    apply_weighted_normals(obj_fuselage, sharp_deg=34.0)

    # -------------------------------------------------------------------------
    # 2) GEO-dr_wings_fins_halo: Crescent Wings (with crisp Rune Texture!), Hinge Struts, Bat-Wings & Halo
    # -------------------------------------------------------------------------
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.verify()

    # A. Twin Crescent Saucer Power Wings ("动力翼板") mapped directly onto Wing Rune Atlas [0..1]
    for sign in (-1.0, 1.0):
        ribs = []
        steps = 23
        for k in range(steps):
            t = k / (steps - 1)
            ang = math.radians(-80.0 + 162.0 * t)
            taper = 0.07 + 0.93 * (math.sin(math.pi * t) ** 0.72)
            r_mid = 0.44
            half_chord = 0.215 * taper
            r_in = r_mid - half_chord * 0.76
            r_out = r_mid + half_chord * 1.12
            thick = 0.030 * (0.24 + 0.76 * taper)
            ca, sa = math.cos(ang), math.sin(ang)
            ox = sign * 0.09
            p_in = (ox + sign * r_in * ca, r_in * sa)
            p_out = (ox + sign * r_out * ca, r_out * sa)
            p_mid = ((p_in[0] + p_out[0]) * 0.5, (p_in[1] + p_out[1]) * 0.5)
            z_c = -0.015
            v_in = bm.verts.new((p_in[0], p_in[1], z_c))
            v_top = bm.verts.new((p_mid[0], p_mid[1], z_c + thick * 0.56))
            v_out = bm.verts.new((p_out[0], p_out[1], z_c))
            v_bot = bm.verts.new((p_mid[0], p_mid[1], z_c - thick * 0.44))
            ribs.append([v_in, v_top, v_out, v_bot] if sign > 0 else [v_in, v_bot, v_out, v_top])

        cx_w, cy_w = sign * 0.45, 0.00
        uv_span = 0.96
        wing_faces = []
        for k in range(steps - 1):
            a, b = ribs[k], ribs[k + 1]
            for i in range(4):
                j = (i + 1) % 4
                f = bm.faces.new((a[i], b[i], b[j], a[j]))
                f.material_index = len(mats)
                wing_faces.append(f)
        for end_rib, rev in [(ribs[0], True), (ribs[-1], False)]:
            f = bm.faces.new(tuple(reversed(end_rib)) if rev else tuple(end_rib))
            f.material_index = len(mats)
            wing_faces.append(f)

        # CRITICAL: Update bmesh normals BEFORE reading f.normal to assign wing top/bottom rune UVs!
        bm.normal_update()
        for f in wing_faces:
            ax, ay, az = abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)
            for l in f.loops:
                c = l.vert.co
                if az >= 0.25:
                    u = 0.5 + (c.x - cx_w) * sign / uv_span
                    v = 0.5 + (c.y - cy_w) / uv_span
                elif ay >= ax:
                    u = 0.08 + 0.1 * (c.x - cx_w)
                    v = 0.08 + 0.1 * c.z
                else:
                    u = 0.08 + 0.1 * (c.y - cy_w)
                    v = 0.08 + 0.1 * c.z
                l[uv_layer].uv = (max(0.02, min(0.98, u)), max(0.02, min(0.98, v)))

        # Twin parallel mechanical wing-hinge struts & gear drum ("主翼板连接轴")
        add_box(bm, Vector((sign * 0.28, 0.042, -0.014)), Vector((0.26, 0.024, 0.026)), mat_index=1)
        add_box(bm, Vector((sign * 0.28, -0.020, -0.014)), Vector((0.26, 0.024, 0.026)), mat_index=1)
        add_cylinder(bm, Vector((sign * 0.37, 0.010, -0.014)), 0.040, 0.040, 0.042, segs=14, mat_index=3)

    # B. Twin Smooth Scalloped Bat-Wing Dorsal Servo Fins ("舵机翼板", sleek height & flush ribs!)
    for sign in (-1.0, 1.0):
        add_cylinder(bm, Vector((sign * 0.15, 0.02, 0.08)), 0.020, 0.020, 0.072, segs=10, rot_euler=(1.35, 0, 0), mat_index=3)
        fin_ribs = []
        n_steps = 17
        for idx in range(n_steps):
            t = idx / (n_steps - 1)
            zh = 0.06 + 0.39 * (t ** 0.85)
            dx = 0.03 + 0.23 * (t ** 1.15)
            yf = -0.06 + 0.45 * (t ** 1.42)
            chord_base = 0.21 * (1.0 - 0.50 * t)
            scallop = 0.045 * abs(math.sin(2.0 * math.pi * t))
            ya = yf + max(0.024, chord_base - scallop) if t < 0.94 else yf + 0.020
            x_c = sign * (0.12 + dx * 0.72)
            t_w = 0.011 * (1.0 - 0.55 * t)
            y_mid = (yf + ya) * 0.5
            v_f = bm.verts.new((x_c, yf, zh))
            v_o = bm.verts.new((x_c + sign * t_w, y_mid, zh))
            v_a = bm.verts.new((x_c, ya, zh))
            v_i = bm.verts.new((x_c - sign * t_w, y_mid, zh))
            fin_ribs.append([v_f, v_o, v_a, v_i] if sign > 0 else [v_f, v_i, v_a, v_o])

        for k in range(len(fin_ribs) - 1):
            a, b = fin_ribs[k], fin_ribs[k + 1]
            for i in range(4):
                j = (i + 1) % 4
                f = bm.faces.new((a[i], b[i], b[j], a[j]))
                f.material_index = 0
        for end_rib, rev in [(fin_ribs[0], True), (fin_ribs[-1], False)]:
            f = bm.faces.new(tuple(reversed(end_rib)) if rev else tuple(end_rib))
            f.material_index = 1

        # Diagonal structural finger spars seated flush inside the bat-wing blade centerline
        for t_r, t_t, y_r_off, y_t_off in [(0.25, 0.65, 0.03, 0.08), (0.42, 0.82, 0.06, 0.10)]:
            x_r = sign * (0.12 + (0.03 + 0.23 * (t_r ** 1.15)) * 0.72)
            x_t = sign * (0.12 + (0.03 + 0.23 * (t_t ** 1.15)) * 0.72)
            z_r = 0.06 + 0.39 * (t_r ** 0.85)
            z_t = 0.06 + 0.39 * (t_t ** 0.85)
            yf_r = -0.06 + 0.45 * (t_r ** 1.42) + y_r_off
            yf_t = -0.06 + 0.45 * (t_t ** 1.42) + y_t_off
            p_root, p_tip = Vector((x_r, yf_r, z_r)), Vector((x_t, yf_t, z_t))
            mid = (p_root + p_tip) * 0.5
            vec = p_tip - p_root
            q = vec.to_track_quat("Z", "Y").to_euler()
            add_cylinder(bm, mid, 0.005, 0.003, vec.length, segs=6, rot_euler=tuple(q), mat_index=1)

        add_cylinder(bm, Vector((sign * 0.305, 0.39, 0.45)), 0.008, 0.006, 0.015, segs=8, mat_index=6)

    # C. Floating Cyan Anti-Gravity Halo Ring ("反重力环") around lower spire tip
    add_torus(bm, -0.32, 0.20, 0.014, major_segs=36, minor_segs=8, mat_index=4, flatten_z=0.45)

    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Assign triplanar normalized UVs ONLY to non-wing-rune faces (keeping MAT_DR_WingRune UV layout untouched!)
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    x0, y0, z0 = min(xs), min(ys), min(zs)
    span = max(max(xs) - x0, max(ys) - y0, max(zs) - z0, 1e-4)
    rune_mat_idx = len(mats)
    for f in bm.faces:
        if f.material_index == rune_mat_idx:
            # Also fix any tiny edge cap whose normal is nearly horizontal
            if abs(f.normal.z) < 0.25:
                n = f.normal
                ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
                for l in f.loops:
                    c = l.vert.co
                    nx, ny, nz = (c.x - x0) / span, (c.y - y0) / span, (c.z - z0) / span
                    u, v = (nx, nz) if ay >= ax else (ny, nz)
                    l[uv_layer].uv = (0.02 + 0.14 * u, 0.02 + 0.14 * v)
            continue
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for l in f.loops:
            c = l.vert.co
            nx, ny, nz = (c.x - x0) / span, (c.y - y0) / span, (c.z - z0) / span
            if az >= ax and az >= ay:
                u, v = nx, ny
            elif ay >= ax and ay >= az:
                u, v = nx, nz
            else:
                u, v = ny, nz
            l[uv_layer].uv = (0.02 + 0.96 * u, 0.02 + 0.96 * v)

    mesh_wings = bpy.data.meshes.new("GEO-dr_wings_fins_halo")
    for m in mats + [wing_rune_mat]:
        mesh_wings.materials.append(m)
    bm.to_mesh(mesh_wings)
    bm.free()
    obj_wings = bpy.data.objects.new("GEO-dr_wings_fins_halo", mesh_wings)
    col.objects.link(obj_wings)
    obj_wings.rotation_mode = "XYZ"
    apply_weighted_normals(obj_wings, sharp_deg=34.0)

    return [obj_fuselage, obj_wings]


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


def render_dr_preview(objs, blend_path: Path):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("DRWorld")
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.16, 0.20, 0.26, 1.0)
    bg.inputs[1].default_value = 0.85
    scene.world = world

    for idx, (energy, col_rgb, rot) in enumerate([
        (3.5, (1.0, 0.96, 0.90), (42, 14, -35)),
        (1.4, (0.76, 0.88, 1.0), (62, 0, 140)),
        (1.8, (0.85, 0.93, 1.0), (-128, 10, 25)),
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

    def shoot(fname, loc, look):
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(look) - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam_d.lens = 45.0
        scene.render.filepath = str(OUT_RENDERS / fname)
        bpy.ops.render.render(write_still=True)

    shoot("dr_front_hero.png", (1.28, -1.68, 0.62), (0.0, 0.02, 0.04))
    shoot("dr_rear_hero.png", (-1.28, 1.68, 0.58), (0.0, 0.02, 0.04))
    shoot("dr_underside.png", (1.10, -1.25, -0.72), (0.0, 0.0, -0.05))

    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

    clay = make_mat("MAT_DR_Clay", (0.66, 0.67, 0.70, 1.0), metallic=0.0, roughness=0.55)
    orig = {o.name: list(o.data.materials) for o in objs}
    orig_poly_idx = {o.name: [p.material_index for p in o.data.polygons] for o in objs}
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(clay)
    shoot("dr_clay_hero.png", (1.28, -1.68, 0.62), (0.0, 0.02, 0.04))
    for o in objs:
        o.data.materials.clear()
        for m in orig[o.name]:
            o.data.materials.append(m)
        o.data.polygons.foreach_set("material_index", orig_poly_idx[o.name])


def main():
    clear_scene()
    tex_paths = {
        "BaseColor": OUT_TEX / "dr_wing_rune_BaseColor.png",
        "Emission": OUT_TEX / "dr_wing_rune_Emission.png",
        "Metallic": OUT_TEX / "dr_wing_rune_Metallic.png",
        "Roughness": OUT_TEX / "dr_wing_rune_Roughness.png",
    }
    assert all(p.exists() for p in tex_paths.values()), "Run python tools/build_dragon_rider.py --generate-tex-only first"
    mats = [
        make_mat("MAT_DR_Gunmetal", (0.16, 0.19, 0.23, 1.0), metallic=0.82, roughness=0.33),     # 0
        make_mat("MAT_DR_Steel", (0.44, 0.48, 0.54, 1.0), metallic=0.76, roughness=0.32),        # 1
        make_mat("MAT_DR_Ivory", (0.64, 0.65, 0.68, 1.0), metallic=0.25, roughness=0.45),        # 2
        make_mat("MAT_DR_Brass", (0.72, 0.61, 0.39, 1.0), metallic=0.82, roughness=0.28),        # 3
        make_mat("MAT_DR_CyanMana", (0.28, 0.86, 1.0, 1.0), metallic=0.05, roughness=0.16,
                 emission=(0.24, 0.86, 1.0, 1.0), emission_strength=2.8),                        # 4
        make_mat("MAT_DR_Amber", (1.0, 0.56, 0.16, 1.0), metallic=0.08, roughness=0.24),         # 5
        make_mat("MAT_DR_RedNav", (0.88, 0.06, 0.06, 1.0), metallic=0.05, roughness=0.20,
                 emission=(0.95, 0.06, 0.06, 1.0), emission_strength=2.0),                        # 6
        make_mat("MAT_DR_CanopyGlass", (0.06, 0.12, 0.19, 1.0), metallic=0.18, roughness=0.08),  # 7
    ]
    wing_rune_mat = make_wing_rune_material(tex_paths)
    objs = build_dragon_rider(mats, wing_rune_mat)
    report = {o.name: audit_obj(o) for o in objs}
    print("DRAGON RIDER V2 AUDIT:", json.dumps(report, indent=2))
    assert all(r["boundary_edges"] == 0 and r["non_manifold_edges"] == 0 and r["loose_verts"] == 0 and r["volume"] > 0 and r["zero_uv_faces"] == 0 for r in report.values()), report
    blend_out = OUT_PARTS / "dragon_rider_v2.blend"
    render_dr_preview(objs, blend_out)
    print("SAVED:", blend_out)


if __name__ == "__main__":
    main()
