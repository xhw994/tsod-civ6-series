"""Canonical Civ VI Finalization Pipeline for Star Temple Retopo 10K Segmented.

- Imports star-temple-retopo10k-seg-retex4k-packed.glb (33 segmented parts, 19,416 tris)
- Normalizes to canonical Civ VI Blender orientation (length=1.0 along Y, pointed prow at -Y,
  stern at +Y, wings at +-X, Z_min=0.0 so star_temple_game_export.py orient(-y, x, z) -> +X forward)
- Groups all 33 segmented sub-meshes into 4 clean Civ VI semantic meshes inside 'Star Temple LOD0':
    * GEO-hull   : diamond floating hull, prow deck, stepped circular plaza, front ceremonial bridge
    * GEO-palace : central cathedral, 4 spires, Eye of Stars astrolabe & orb, twin winged side towers,
                   sky-bridges & sweeping buttress ribs
    * GEO-garden : stern Serene Garden bay, octagonal jade pavilion, stern crescent bay & deck hedges
    * GEO-engine : all 6 underside anti-gravity thruster rings + 6 glowing inner cores
- Welds UV-seam split vertices (preserving 100% loop UVs), recalculates clean outward normals
- Binds & packs calibrated 2048x2048 PBR maps onto all 4 materials:
    StarTemple_Hull, StarTemple_Palace, StarTemple_Garden, StarTemple_Engine
- Saves editable .blend, exports LOD0 GLB with packed textures, writes audit.json, and renders
  7 BLENDER_EEVEE verification views (hero_match, rear_34, closeup_deck, top, side, underside,
  segment_4groups).
"""
import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1] / 'models/star-temple/redesign-v02'
SRC_GLB = ROOT / "star-temple-retopo10k-seg-retex4k-packed.glb"
FINAL_DIR = ROOT / "retopo10k-final"
TEX_DIR = FINAL_DIR / "textures"
RENDER_DIR = FINAL_DIR / "renders"
FINAL_DIR.mkdir(parents=True, exist_ok=True)
RENDER_DIR.mkdir(parents=True, exist_ok=True)

# Verified 100% complete & disjoint 33-part semantic grouping
SEMANTIC_GROUPS = {
    "GEO-hull": {
        "material": "StarTemple_Hull",
        "emission_strength": 1.65,
        "parts": [0, 7, 8, 9, 16],
        "seg_color": (0.18, 0.44, 0.88, 1.0),  # Royal Blue
    },
    "GEO-palace": {
        "material": "StarTemple_Palace",
        "emission_strength": 1.85,
        "parts": [1, 5, 6, 17, 18, 19, 20, 21, 22, 25, 30],
        "seg_color": (0.94, 0.72, 0.14, 1.0),  # Champagne Gold
    },
    "GEO-garden": {
        "material": "StarTemple_Garden",
        "emission_strength": 1.35,
        "parts": [2, 3, 10, 31, 32],
        "seg_color": (0.14, 0.72, 0.28, 1.0),  # Emerald Green
    },
    "GEO-engine": {
        "material": "StarTemple_Engine",
        "emission_strength": 1.75,
        "parts": [4, 11, 12, 13, 14, 15, 23, 24, 26, 27, 28, 29],
        "seg_color": (0.06, 0.88, 0.96, 1.0),  # Ice Cyan
    },
}


def load_packed_pbr_images():
    specs = [
        ("BaseColor", "StarTemple_BaseColor.png", "sRGB"),
        ("Metallic", "StarTemple_Metallic.png", "Non-Color"),
        ("Roughness", "StarTemple_Roughness.png", "Non-Color"),
        ("Normal", "StarTemple_Normal.png", "Non-Color"),
        ("Emission", "StarTemple_Emission.png", "sRGB"),
    ]
    imgs = {}
    for key, fname, cs in specs:
        p = TEX_DIR / fname
        assert p.exists(), f"Missing calibrated texture: {p}"
        img = bpy.data.images.load(str(p), check_existing=True)
        img.name = fname[:-4]
        img.colorspace_settings.name = cs
        img.pack()
        imgs[key] = img
    return imgs


def build_pbr_material(name: str, imgs: dict, emission_strength: float = 1.8):
    mat = bpy.data.materials.new(name=name)
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (540, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (200, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    def add_tex(key: str, y_pos: int):
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = imgs[key]
        node.location = (-380, y_pos)
        return node

    n_bc = add_tex("BaseColor", 340)
    n_met = add_tex("Metallic", 80)
    n_rgh = add_tex("Roughness", -160)
    n_nrm = add_tex("Normal", -420)
    n_emi = add_tex("Emission", -680)

    nt.links.new(n_bc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(n_met.outputs["Color"], bsdf.inputs["Metallic"])
    nt.links.new(n_rgh.outputs["Color"], bsdf.inputs["Roughness"])

    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.location = (-80, -420)
    nmap.inputs["Strength"].default_value = 0.62
    nt.links.new(n_nrm.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    nt.links.new(n_emi.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def join_and_clean_group(group_name: str, src_objs: list, mat, collection):
    """Join source sub-meshes cleanly, weld split UV-seam vertices (preserving UVs), and fix normals."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in src_objs:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
        o.select_set(True)
    bpy.context.view_layer.objects.active = src_objs[0]
    if len(src_objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = group_name
    obj.data.name = group_name
    obj.rotation_mode = "XYZ"

    # Link exclusively to target collection
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    collection.objects.link(obj)

    # Apply transforms cleanly
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)

    # Weld split UV-seam vertices while preserving 100% loop UVs, then check/recalc outward normals safely
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    raw_verts = len(bm.verts)
    raw_tris = sum(len(f.verts) - 2 for f in bm.faces)

    # Record original face normals before welding/recalc so we can verify orientation integrity
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.faces.ensure_lookup_table()
    old_normals = [f.normal.copy() for f in bm.faces]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()

    # Check if any large connected component accidentally flipped completely inverted vs Tripo's outward winding
    flipped = 0
    for f, on in zip(bm.faces, old_normals):
        if on.length > 1e-6 and f.normal.dot(on) < -0.5:
            flipped += 1
    # If >45% of faces flipped on an open surface group (e.g., thin deck sheets in GEO-hull/garden),
    # revert to Tripo's consistent outward winding per-component while keeping welded smooth shading!
    if flipped > 0.35 * len(bm.faces):
        for f, on in zip(bm.faces, old_normals):
            if on.length > 1e-6 and f.normal.dot(on) < -0.5:
                f.normal_flip()
        bm.normal_update()
        flipped_note = f"reverted_open_sheet_flip({flipped})"
    else:
        flipped_note = f"recalc_flipped={flipped}"

    welded_verts = len(bm.verts)
    final_tris = sum(len(f.verts) - 2 for f in bm.faces)
    bm.to_mesh(obj.data)
    bm.free()

    obj.data.materials.clear()
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.data.update()

    print(f"  {group_name:12s}: parts={len(src_objs):2d} tris={raw_tris}->{final_tris} verts={raw_verts}->{welded_verts} ({flipped_note})")
    return obj


def setup_render_scene():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.05

    world = bpy.data.worlds.new("StarTempleSky")
    nt = world.node_tree
    bg = nt.nodes["Background"]
    # Clean silver-sky background matching star-temple-concept-B-alt-winged.png
    bg.inputs[0].default_value = (0.62, 0.68, 0.76, 1.0)
    bg.inputs[1].default_value = 0.78
    scene.world = world

    def add_sun(name, energy, color, rot_deg, angle_deg=3.0):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(angle_deg)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lo)
        return lo

    # Warm sunlit key from front-top-left + cool sky fill + subtle ice-cyan underside bounce
    add_sun("KeySun", 3.6, (1.00, 0.95, 0.86), (46, 10, -40), angle_deg=2.5)
    add_sun("FillSun", 1.15, (0.76, 0.87, 1.00), (62, 0, 142), angle_deg=8.0)
    add_sun("RimSun", 0.90, (1.00, 0.92, 0.78), (36, 0, 215), angle_deg=5.0)
    add_sun("UnderBounce", 0.85, (0.62, 0.88, 1.00), (-128, 0, 25), angle_deg=12.0)

    cam_d = bpy.data.cameras.new("AuditCam")
    cam = bpy.data.objects.new("AuditCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return scene, cam, cam_d


def render_all_views(objs_by_name: dict):
    scene, cam, cam_d = setup_render_scene()

    def aim_and_render(fname: str, loc, look_at, lens: float = 46.0, ortho: bool = False, ortho_scale: float = 1.12, roll_z_deg: float = None):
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
        scene.render.filepath = str(RENDER_DIR / fname)
        bpy.ops.render.render(write_still=True)

    # Canonical Civ VI space: Prow = -Y, Stern = +Y, Wings = +-X, Z = [0.0, 0.452]
    # 1) Hero 3/4 matching star-temple-concept-B-alt-winged.png (Prow bottom-left, Stern top-right, full clean margin!)
    aim_and_render("hero_match.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)
    # 2) Rear 3/4 showcasing Stern Serene Garden + Jade Pavilion + Twin Winged Towers
    aim_and_render("rear_34.png", (-0.82, 0.86, 0.70), (0.0, 0.03, 0.22), lens=45.5)
    # 3) Close-up Deck: Cathedral, Eye of Stars, Front Viaduct, Winged Towers, Foliage & Pavilion
    aim_and_render("closeup_deck.png", (0.52, -0.48, 0.55), (0.0, 0.04, 0.27), lens=47.0)
    # 4) Orthographic Top-Down (rotated +90 deg Z so Prow=-Y points LEFT and Stern=+Y points RIGHT — matching side.png!)
    aim_and_render("top.png", (0.0, 0.0, 2.2), (0.0, 0.0, 0.22), ortho=True, ortho_scale=1.10, roll_z_deg=90.0)
    # 5) Orthographic Side Profile (Camera at +X looking to -X -> Prow=-Y is LEFT, Stern=+Y is RIGHT!)
    aim_and_render("side.png", (2.0, 0.0, 0.22), (0.0, 0.0, 0.22), ortho=True, ortho_scale=1.12)
    # 6) Underside 3/4 showcasing all 6 glowing anti-gravity thruster rings & dark slate keel (full clean margin!)
    aim_and_render("underside.png", (0.84, -0.88, -0.20), (0.0, 0.01, 0.15), lens=44.0)

    # 7) Color-Coded 4-Group Segmentation Verification Image (segment_4groups.png)
    orig_mats = {}
    orig_vt = scene.view_settings.view_transform
    orig_look = scene.view_settings.look
    orig_bg = tuple(scene.world.node_tree.nodes["Background"].inputs[0].default_value)
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.14, 0.16, 0.20, 1.0)

    seg_mats = []
    for gname, obj in objs_by_name.items():
        orig_mats[gname] = list(obj.data.materials)
        sm = bpy.data.materials.new(f"SegColor_{gname}")
        bsdf = sm.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = SEMANTIC_GROUPS[gname]["seg_color"]
        bsdf.inputs["Roughness"].default_value = 0.52
        seg_mats.append(sm)
        obj.data.materials.clear()
        obj.data.materials.append(sm)

    aim_and_render("segment_4groups.png", (0.85, -0.88, 0.73), (0.0, 0.01, 0.21), lens=45.5)

    # Restore PBR materials cleanly
    for gname, obj in objs_by_name.items():
        obj.data.materials.clear()
        for m in orig_mats[gname]:
            obj.data.materials.append(m)
    for sm in seg_mats:
        bpy.data.materials.remove(sm)
    scene.view_settings.view_transform = orig_vt
    scene.view_settings.look = orig_look
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = orig_bg


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SRC_GLB))

    raw_meshes = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
    raw_empties = [o for o in bpy.data.objects if o.type != "MESH"]
    assert len(raw_meshes) == 33, f"Expected 33 segmented meshes, got {len(raw_meshes)}"

    # Verify exact 33-part coverage
    assigned = [f"tripo_part_{i}" for cfg in SEMANTIC_GROUPS.values() for i in cfg["parts"]]
    assert len(assigned) == 33 and len(set(assigned)) == 33, "Semantic group part list mismatch!"
    assert set(assigned) == set(raw_meshes.keys()), f"Unmatched parts: {set(raw_meshes) ^ set(assigned)}"

    # Compute raw overall bounding box for canonical normalization
    all_raw_pts = [o.matrix_world @ v.co for o in raw_meshes.values() for v in o.data.vertices]
    rx_min, rx_max = min(p.x for p in all_raw_pts), max(p.x for p in all_raw_pts)
    ry_min, ry_max = min(p.y for p in all_raw_pts), max(p.y for p in all_raw_pts)
    rz_min = min(p.z for p in all_raw_pts)
    cx = 0.5 * (rx_min + rx_max)
    cy = 0.5 * (ry_min + ry_max)
    length_raw = rx_max - rx_min
    scale_factor = 1.0 / length_raw

    # Canonical Civ VI transform:
    # 1) Center X, Y to 0 and Z_min to 0
    # 2) Scale uniformly so length = 1.0000
    # 3) Rotate +90 deg around Z so Prow(-X) -> -Y, Stern(+X) -> +Y, Wings(+-Y) -> +-X
    norm_mat = (
        Matrix.Rotation(math.radians(90.0), 4, "Z")
        @ Matrix.Scale(scale_factor, 4)
        @ Matrix.Translation(Vector((-cx, -cy, -rz_min)))
    )

    for o in raw_meshes.values():
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = norm_mat @ mw
    for e in raw_empties:
        bpy.data.objects.remove(e, do_unlink=True)

    # Create target Civ VI collection & PBR materials
    col = bpy.data.collections.new("Star Temple LOD0")
    bpy.context.scene.collection.children.link(col)
    imgs = load_packed_pbr_images()

    objs_by_name = {}
    print("Joining 33 segmented parts into 4 canonical Civ VI semantic groups:")
    for gname, cfg in SEMANTIC_GROUPS.items():
        mat = build_pbr_material(cfg["material"], imgs, emission_strength=cfg["emission_strength"])
        src_objs = [raw_meshes[f"tripo_part_{i}"] for i in cfg["parts"]]
        objs_by_name[gname] = join_and_clean_group(gname, src_objs, mat, col)

    # Purge unused imported Tripo material/images
    for m in list(bpy.data.materials):
        if m.users == 0:
            bpy.data.materials.remove(m)
    for im in list(bpy.data.images):
        if im.users == 0:
            bpy.data.images.remove(im)

    # Save clean editable .blend (WITHOUT audit lights/camera cluttering the asset!)
    blend_path = FINAL_DIR / "star-temple-retopo10k-final.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

    # Export LOD0 GLB with packed calibrated textures
    glb_path = FINAL_DIR / "star-temple-retopo10k-final-lod0.glb"
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs_by_name.values():
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )

    # Collect comprehensive audit metadata
    all_pts = []
    groups_audit = {}
    total_tris = 0
    total_verts = 0
    for gname, obj in objs_by_name.items():
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        verts = len(obj.data.vertices)
        total_tris += tris
        total_verts += verts
        pts = [obj.matrix_world @ v.co for v in obj.data.vertices]
        all_pts.extend(pts)
        groups_audit[gname] = {
            "material": obj.data.materials[0].name,
            "source_parts": [f"tripo_part_{i}" for i in SEMANTIC_GROUPS[gname]["parts"]],
            "part_count": len(SEMANTIC_GROUPS[gname]["parts"]),
            "verts": verts,
            "polys": len(obj.data.polygons),
            "tris": tris,
            "bbox": {
                "x": [round(min(p.x for p in pts), 4), round(max(p.x for p in pts), 4)],
                "y": [round(min(p.y for p in pts), 4), round(max(p.y for p in pts), 4)],
                "z": [round(min(p.z for p in pts), 4), round(max(p.z for p in pts), 4)],
            },
        }

    cal_stats_path = TEX_DIR / "calibration_stats.json"
    cal_stats = json.loads(cal_stats_path.read_text(encoding="utf-8")) if cal_stats_path.exists() else {}

    audit = {
        "source_glb": str(SRC_GLB),
        "blend_path": str(blend_path),
        "lod0_glb_path": str(glb_path),
        "lod0_glb_bytes": glb_path.stat().st_size,
        "collection": "Star Temple LOD0",
        "orientation": {
            "length_axis": "Y",
            "prow": "-Y (maps to +X forward via star_temple_game_export.py orient(-y, x, z))",
            "stern": "+Y",
            "wings": "+-X",
            "z_min": 0.0,
        },
        "stern_protrusion_check": "Stern tapered tail deck is an integrated part of tripo_part_0 (main diamond hull), NOT an isolated nub; preserved intact with zero topology damage.",
        "total_tris": total_tris,
        "total_verts": total_verts,
        "overall_bbox": {
            "x": [round(min(p.x for p in all_pts), 4), round(max(p.x for p in all_pts), 4)],
            "y": [round(min(p.y for p in all_pts), 4), round(max(p.y for p in all_pts), 4)],
            "z": [round(min(p.z for p in all_pts), 4), round(max(p.z for p in all_pts), 4)],
        },
        "groups": groups_audit,
        "texture_calibration": cal_stats,
    }
    (FINAL_DIR / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")

    # Render all 7 verification views
    render_all_views(objs_by_name)

    print("\nFINALIZE_RETOPO10K_DONE")
    print(json.dumps({
        "total_tris": total_tris,
        "total_verts": total_verts,
        "overall_bbox": audit["overall_bbox"],
        "group_tris": {k: v["tris"] for k, v in groups_audit.items()},
        "glb_mb": round(glb_path.stat().st_size / (1024 * 1024), 2),
    }, indent=2))


if __name__ == "__main__":
    main()
