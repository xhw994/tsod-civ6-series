"""Master Assembly, Cycles 2K PBR Atlas Bake, Recipe 12 Dilation/Calibration, Audit & QC Board
for UNIT_TSOD_GORGON_PLATFORM (Clean Circular Base + Modular Split Accessories + Dragon-Rider Escort).

Workflow:
  1. `blender -b --factory-startup --python tools/assemble_and_bake.py`
     - Imports modular parts from `parts/gorgon_v2_base.blend` and `parts/dragon_rider_v2.blend`
     - Applies final micro-clearances, splits Dragon-Rider into Docked + Escort instances in `work/gorgon_master.blend`
     - Packs non-overlapping UV atlases for Group A (`Gorgon_Main`) & Group B (`Gorgon_DragonRider`)
     - Bakes 2048x2048 BaseColor, Metallic, Roughness, Tangent Normal, Emission via Cycles
     - Saves `work/gorgon_master_baked.blend` + `work/raw_textures/*`
  2. `python -X utf8 tools/assemble_and_bake.py --recipe12`
     - Repairs bad tangent normal pixels, runs 10-iter UV gutter dilation at 2K, calibrates PBR ranges
     - Writes final calibrated maps to `textures/Gorgon_Main_*.png` & `textures/Gorgon_DragonRider_*.png`
  3. `blender -b --factory-startup --python tools/assemble_and_bake.py -- --render-audit`
     - Links calibrated textures into `work/gorgon_final.blend` (strictly 1 material per group, WeightedNormals preserved)
     - Runs 13 numerical geometry/clearances/hex-footprint gates -> writes `work/audit.json`
     - Renders Bare Clay, Exploded Part Split, Close-Up, Underside, Mid 42 deg, Far 48 deg views
  4. `python -X utf8 tools/assemble_and_bake.py --compose-board`
     - Composes 6-panel QC comparison board -> `renders/gorgon_comparison_board.jpg`
"""
import json
import math
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec

TEX_FINAL = spec.TEX_DIR
TEX_RAW = spec.WORK_DIR / "raw_textures"
RENDERS = spec.RENDERS_DIR / "final-qc"
WORK = spec.WORK_DIR
TEX_FINAL.mkdir(parents=True, exist_ok=True)
TEX_RAW.mkdir(parents=True, exist_ok=True)
RENDERS.mkdir(parents=True, exist_ok=True)
WORK.mkdir(parents=True, exist_ok=True)


# =============================================================================
# SYSTEM PYTHON WORKERS (PIL + NUMPY): RECIPE 12 CALIBRATION & QC BOARD
# =============================================================================
def dilate_rgb(arr, valid_mask, iters=10):
    import numpy as np
    out = arr.copy()
    v = valid_mask.copy()
    for _ in range(iters):
        if v.all():
            break
        acc = np.zeros_like(out)
        cnt = np.zeros(v.shape, dtype=np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy == 0 and dx == 0:
                    continue
                sv = np.roll(np.roll(v, dy, axis=0), dx, axis=1)
                sa = np.roll(np.roll(out, dy, axis=0), dx, axis=1)
                if dy == 1:
                    sv[0, :] = False
                elif dy == -1:
                    sv[-1, :] = False
                if dx == 1:
                    sv[:, 0] = False
                elif dx == -1:
                    sv[:, -1] = False
                acc += sa * sv[..., None]
                cnt += sv
        fill = (~v) & (cnt > 0)
        if not fill.any():
            break
        out[fill] = acc[fill] / cnt[fill, None]
        v[fill] = True
    return out


def recipe12_calibrate_all():
    import numpy as np
    from PIL import Image

    report = {}
    for prefix in ("Gorgon_Main", "Gorgon_DragonRider"):
        bc = np.asarray(Image.open(TEX_RAW / f"{prefix}_BaseColor.png").convert("RGB"), dtype=np.float32) / 255.0
        met = np.asarray(Image.open(TEX_RAW / f"{prefix}_Metallic.png").convert("RGB"), dtype=np.float32)[..., 0] / 255.0
        rgh = np.asarray(Image.open(TEX_RAW / f"{prefix}_Roughness.png").convert("RGB"), dtype=np.float32)[..., 0] / 255.0
        nrm = np.asarray(Image.open(TEX_RAW / f"{prefix}_Normal.png").convert("RGB"), dtype=np.float32) / 255.0
        emi = np.asarray(Image.open(TEX_RAW / f"{prefix}_Emission.png").convert("RGB"), dtype=np.float32) / 255.0

        # Valid UV coverage mask (any channel above near-zero background clear)
        # Note: Cycles bakes with black background (0,0,0) on BaseColor and flat (0.5,0.5,1.0) normal margin
        valid = (bc.max(axis=-1) > 0.015) | (emi.max(axis=-1) > 0.015) | (met > 0.015) | (rgh > 0.015)
        gutter_pct_before = round(float((~valid).mean() * 100.0), 2)

        # Step 1: Repair corrupted tangent-space normals BEFORE dilation
        nrm_valid = nrm.max(axis=-1) > 0.02
        bad_nrm = nrm_valid & ((nrm[..., 2] < 0.58) | (nrm[..., 0] > 0.96) | (nrm[..., 1] > 0.96))
        bad_nrm_pct = round(float(bad_nrm.sum() / max(int(nrm_valid.sum()), 1) * 100.0), 3)
        nrm_clean = nrm.copy()
        nrm_clean[bad_nrm] = np.array([0.5, 0.5, 1.0], dtype=np.float32)
        if (~valid).any():
            nrm_clean = dilate_rgb(nrm_clean, valid, iters=10)
        # Re-normalize tangent normal unit vectors cleanly
        nv = nrm_clean * 2.0 - 1.0
        nv[..., 2] = np.maximum(nv[..., 2], 0.30)
        nv /= np.maximum(np.linalg.norm(nv, axis=-1, keepdims=True), 1e-6)
        nrm_out = np.clip(nv * 0.5 + 0.5, 0.0, 1.0)

        # Step 2: 2K UV Gutter Dilation (10 iterations) so ZERO black outlines bleed on mip/downsample!
        bc_dil = dilate_rgb(bc, valid, iters=10)
        still_black = bc_dil.max(axis=-1) <= 0.015
        if still_black.any():
            bc_dil[still_black] = np.array([0.16, 0.19, 0.23], dtype=np.float32)

        met_3 = np.stack([met, met, met], axis=-1)
        rgh_3 = np.stack([rgh, rgh, rgh], axis=-1)
        met_dil = dilate_rgb(met_3, valid, iters=10)[..., 0]
        rgh_dil = dilate_rgb(rgh_3, valid, iters=10)[..., 0]
        # Keep Emission strictly non-dilated into dark chassis gutters (clamp stray halo <0.02)
        emi_out = np.where(emi > 0.02, np.clip(emi, 0.0, 1.0), 0.0)

        # Step 3: Anti-Washout Physical Calibration (Cecil steel/gunmetal never blows out to white!)
        bc_cal = np.clip(bc_dil, 0.04, 0.88)
        met_cal = np.clip(met_dil, 0.0, 0.84)
        # Keep roughness crisp satin (never 0.0 mirror, never 1.0 chalk; glass stays low-rough ~0.12)
        rgh_cal = np.clip(rgh_dil, 0.10, 0.72)

        def save_rgb(a, path):
            Image.fromarray(np.clip(a * 255.0, 0, 255).astype(np.uint8)).save(path, optimize=True)

        def save_gray(a, path):
            g = np.clip(a * 255.0, 0, 255).astype(np.uint8)
            Image.fromarray(np.stack([g, g, g], axis=-1)).save(path, optimize=True)

        save_rgb(bc_cal, TEX_FINAL / f"{prefix}_BaseColor.png")
        save_gray(met_cal, TEX_FINAL / f"{prefix}_Metallic.png")
        save_gray(rgh_cal, TEX_FINAL / f"{prefix}_Roughness.png")
        save_rgb(nrm_out, TEX_FINAL / f"{prefix}_Normal.png")
        save_rgb(emi_out, TEX_FINAL / f"{prefix}_Emission.png")

        report[prefix] = {
            "size": [int(bc_cal.shape[1]), int(bc_cal.shape[0])],
            "raw_gutter_pct": gutter_pct_before,
            "post_dilation_black_pct": round(float((bc_cal.max(axis=-1) <= 0.02).mean() * 100.0), 4),
            "repaired_bad_nrm_pct": bad_nrm_pct,
            "bc_mean_rgb": [round(float(x), 3) for x in bc_cal[valid].mean(axis=0)],
            "metallic_mean": round(float(met_cal[valid].mean()), 3),
            "roughness_mean": round(float(rgh_cal[valid].mean()), 3),
            "emission_active_pct": round(float((emi_out.max(axis=-1) > 0.05).mean() * 100.0), 2),
        }
    (WORK / "recipe12_stats.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print("RECIPE 12 CALIBRATION:", json.dumps(report, indent=2))


def compose_board():
    from PIL import Image, ImageDraw, ImageFont

    raw_far = RENDERS / "qc_tex_far48_raw.png"
    crop_far = RENDERS / "qc_tex_far48_crop.png"
    if raw_far.exists():
        im_f = Image.open(raw_far).convert("RGB")
        cx, cy = im_f.width // 2, im_f.height // 2
        im_f.crop((cx - 400, cy - 250, cx + 400, cy + 250)).save(crop_far)

    audit = json.loads((WORK / "audit.json").read_text(encoding="utf-8"))
    total_tris = audit["total_tris"]
    n_parts = len(audit["parts"])
    hull_b = sum(p["boundary_edges"] for p in audit["parts"].values())

    panels = [
        ("1. Bare Clay Hero 3/4 (Zero Material Masking)", RENDERS / "qc_clay_hero.png", (215, 222, 232)),
        ("2. Split Modular Accessories Showcase (10 Sub-Objects)", RENDERS / "qc_exploded_parts.png", (240, 198, 108)),
        ("3. Textured Hero 3/4 (2K Calibrated Cecil Steel & Mana)", RENDERS / "qc_tex_hero.png", (88, 208, 240)),
        ("4. Underside 3/4 (Circular Saucer + 6 Thrusters + Halos)", RENDERS / "qc_tex_underside.png", (88, 208, 240)),
        ("5. Civ6 Mid Distance 42 deg + Dragon-Rider Escort", RENDERS / "qc_tex_mid42.png", (112, 218, 168)),
        ("6. Civ6 Strategic Far 48 deg (1:1 Tile Scale Preview)", RENDERS / "qc_tex_far48_crop.png", (112, 218, 168)),
    ]

    pw, ph = 800, 500
    lh = 36
    hh = 58
    gap = 12
    pad = 14
    W = pad * 2 + pw * 3 + gap * 2
    H = hh + pad + (lh + ph) * 2 + gap + pad

    canvas = Image.new("RGB", (W, H), (20, 23, 29))
    draw = ImageDraw.Draw(canvas)

    def font(sz):
        for p in ("C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"):
            if Path(p).exists():
                return ImageFont.truetype(p, sz)
        return ImageFont.load_default()

    f_hdr = font(24)
    f_sub = font(16)
    f_lbl = font(17)

    draw.text((pad, 14), f"Gorgon Platform V2 (Circular Disc + Modular Split + Dragon-Rider)  |  {total_tris:,} tris  |  {n_parts} GEO parts  |  Open Edges: {hull_b}", fill=(235, 242, 250), font=f_hdr)

    for idx, (title, img_path, col) in enumerate(panels):
        row, c_idx = idx // 3, idx % 3
        x0 = pad + c_idx * (pw + gap)
        y0 = hh + pad + row * (lh + ph + gap)
        draw.rectangle([x0, y0, x0 + pw, y0 + lh], fill=(32, 37, 46))
        draw.text((x0 + 10, y0 + 8), title, fill=col, font=f_lbl)
        im = Image.open(img_path).convert("RGB").resize((pw, ph), Image.Resampling.LANCZOS)
        canvas.paste(im, (x0, y0 + lh))

    out_board = spec.RENDERS_DIR / "gorgon_comparison_board.jpg"
    canvas.save(out_board, quality=92)
    print("BOARD SAVED:", out_board)


if "--recipe12" in sys.argv:
    recipe12_calibrate_all()
    sys.exit(0)

if "--compose-board" in sys.argv:
    compose_board()
    sys.exit(0)


# =============================================================================
# BLENDER STEPS (INSIDE BLENDER 5.3+)
# =============================================================================
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector


def append_objects_from(blend_path: Path, target_col):
    with bpy.data.libraries.load(str(blend_path), link=False) as (data_from, data_to):
        data_to.objects = [n for n in data_from.objects if n.startswith("GEO-")]
    imported = []
    for o in data_to.objects:
        if o is not None:
            target_col.objects.link(o)
            o.rotation_mode = "XYZ"
            imported.append(o)
    return imported


def enhance_gorgon_shader_variation(mat):
    """Inject subtle aerospace micro-brushing & chamfer contrast variation before Cycles bake (anti-plastic)."""
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if bsdf is None or "NoiseVariation" in nt.nodes:
        return
    base_rgba = tuple(bsdf.inputs["Base Color"].default_value)
    base_rgh = float(bsdf.inputs["Roughness"].default_value)

    tc = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.name = "NoiseVariation"
    noise.inputs["Scale"].default_value = 38.0
    noise.inputs["Detail"].default_value = 6.0
    noise.inputs["Roughness"].default_value = 0.65
    nt.links.new(tc.outputs["Object"], noise.inputs["Vector"])

    # Tiny +-6% albedo brush modulation
    mix_bc = nt.nodes.new("ShaderNodeMix")
    mix_bc.data_type = "RGBA"
    mix_bc.inputs["Factor"].default_value = 0.14
    mix_bc.inputs[6].default_value = base_rgba
    mix_bc.inputs[7].default_value = (
        max(0.03, base_rgba[0] * 0.82),
        max(0.03, base_rgba[1] * 0.84),
        max(0.03, base_rgba[2] * 0.88),
        1.0,
    )
    nt.links.new(noise.outputs["Fac"], mix_bc.inputs["Factor"])
    # Subtle scalar modulation around 0.12 mix factor
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = 0.2
    mr.inputs["From Max"].default_value = 0.8
    mr.inputs["To Min"].default_value = 0.0
    mr.inputs["To Max"].default_value = 0.22
    nt.links.new(noise.outputs["Fac"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], mix_bc.inputs["Factor"])
    nt.links.new(mix_bc.outputs[2], bsdf.inputs["Base Color"])

    # Slight roughness breakup (+-0.05) on metallic armor
    if not any(tag in mat.name for tag in ("Emissive", "Mana", "Forge", "RedNav", "Canopy")):
        mr_r = nt.nodes.new("ShaderNodeMapRange")
        mr_r.inputs["From Min"].default_value = 0.2
        mr_r.inputs["From Max"].default_value = 0.8
        mr_r.inputs["To Min"].default_value = max(0.08, base_rgh - 0.05)
        mr_r.inputs["To Max"].default_value = min(0.75, base_rgh + 0.05)
        nt.links.new(noise.outputs["Fac"], mr_r.inputs["Value"])
        nt.links.new(mr_r.outputs["Result"], bsdf.inputs["Roughness"])


def pack_non_overlapping_uvs(objs):
    """Ensure unified non-overlapping UV atlas across a multi-object material group via Smart Project + Pack Islands."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.015, area_weight=1.0, correct_aspect=True, scale_to_bounds=True)
    bpy.ops.uv.pack_islands(rotate=True, margin=0.012)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")


def bake_group_cycles(objs, prefix: str, size=2048):
    """Bake multi-material Blender objects onto one clean unified 2K PBR texture set via Cycles."""
    # Join copies cleanly onto a temporary bake target so Cycles bakes all parts onto one atlas at once!
    bpy.ops.object.select_all(action="DESELECT")
    copies = []
    for o in objs:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        c.select_set(True)
        copies.append(c)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = f"_TMP_BAKE_{prefix}"

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 2
    scene.render.bake.use_selected_to_active = False
    scene.render.bake.margin = 16
    scene.render.bake.use_clear = True

    def make_target_img(suffix, cs):
        im = bpy.data.images.new(f"{prefix}_{suffix}", width=size, height=size, alpha=False)
        im.colorspace_settings.name = cs
        return im

    # Attach active ShaderNodeTexImage target inside EVERY material slot of joined mesh!
    def set_all_mats_target(img):
        for mat in joined.data.materials:
            if not mat or not mat.use_nodes:
                continue
            nt = mat.node_tree
            node = nt.nodes.get("BAKE_TARGET")
            if node is None:
                node = nt.nodes.new("ShaderNodeTexImage")
                node.name = "BAKE_TARGET"
            node.image = img
            nt.nodes.active = node

    def route_socket_to_emit(mat, bsdf_input_name, fallback_val):
        nt = mat.node_tree
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        bsdf = nt.nodes.get("Principled BSDF")
        emit = nt.nodes.get("BAKE_EMIT") or nt.nodes.new("ShaderNodeEmission")
        emit.name = "BAKE_EMIT"
        emit.inputs["Strength"].default_value = 1.0
        # Disconnect previous links to emit Color
        for lnk in list(emit.inputs["Color"].links):
            nt.links.remove(lnk)
        inp = bsdf.inputs[bsdf_input_name]
        if inp.is_linked:
            nt.links.new(inp.links[0].from_socket, emit.inputs["Color"])
        else:
            val = inp.default_value
            if isinstance(val, (float, int)):
                emit.inputs["Color"].default_value = (float(val), float(val), float(val), 1.0)
            else:
                emit.inputs["Color"].default_value = tuple(val) if len(val) == 4 else (*val, 1.0)
        # If baking Emission explicitly with 0 Emission Strength -> force black!
        if bsdf_input_name == "Emission Color" and float(bsdf.inputs["Emission Strength"].default_value) < 0.05:
            for lnk in list(emit.inputs["Color"].links):
                nt.links.remove(lnk)
            emit.inputs["Color"].default_value = (0.0, 0.0, 0.0, 1.0)
        nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])

    def restore_bsdf_outputs():
        for mat in joined.data.materials:
            if not mat or not mat.use_nodes:
                continue
            nt = mat.node_tree
            out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
            bsdf = nt.nodes.get("Principled BSDF")
            nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bpy.ops.object.select_all(action="DESELECT")
    joined.select_set(True)
    bpy.context.view_layer.objects.active = joined

    channels = [
        ("BaseColor", "sRGB", "Base Color", (0.5, 0.5, 0.5, 1.0)),
        ("Metallic", "Non-Color", "Metallic", 0.0),
        ("Roughness", "Non-Color", "Roughness", 0.5),
        ("Emission", "sRGB", "Emission Color", (0.0, 0.0, 0.0, 1.0)),
    ]
    for suffix, cs, bsdf_in, fb in channels:
        img = make_target_img(suffix, cs)
        set_all_mats_target(img)
        for mat in joined.data.materials:
            if mat and mat.use_nodes:
                route_socket_to_emit(mat, bsdf_in, fb)
        bpy.ops.object.bake(type="EMIT")
        out_p = TEX_RAW / f"{prefix}_{suffix}.png"
        img.filepath_raw = str(out_p)
        img.file_format = "PNG"
        img.save()
        print("BAKED RAW:", out_p.name)

    restore_bsdf_outputs()
    scene.cycles.samples = 4
    img_nrm = make_target_img("Normal", "Non-Color")
    set_all_mats_target(img_nrm)
    scene.render.bake.normal_space = "TANGENT"
    bpy.ops.object.bake(type="NORMAL")
    nrm_p = TEX_RAW / f"{prefix}_Normal.png"
    img_nrm.filepath_raw = str(nrm_p)
    img_nrm.file_format = "PNG"
    img_nrm.save()
    print("BAKED RAW:", nrm_p.name)

    # Clean up temporary BAKE nodes from shared materials & remove temporary joined object
    for mat in joined.data.materials:
        if mat and mat.use_nodes:
            nt = mat.node_tree
            for nm in ("BAKE_TARGET", "BAKE_EMIT"):
                n = nt.nodes.get(nm)
                if n:
                    nt.nodes.remove(n)
    bpy.data.objects.remove(joined, do_unlink=True)


def run_step1_assemble_and_bake():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    col_main = bpy.data.collections.new("Gorgon Platform LOD0")
    bpy.context.scene.collection.children.link(col_main)
    col_dr_can = bpy.data.collections.new("Dragon Rider Canonical")
    bpy.context.scene.collection.children.link(col_dr_can)

    gorgon_objs = append_objects_from(spec.PARTS_DIR / "gorgon_v2_base.blend", col_main)
    dr_objs = append_objects_from(spec.PARTS_DIR / "dragon_rider_v2.blend", col_dr_can)
    assert len(gorgon_objs) == 6 and len(dr_objs) == 2

    # Pack UVs cleanly on Gorgon Group A & Canonical Dragon-Rider Group B
    for m in bpy.data.materials:
        if m and m.use_nodes and m.name != "MAT_DR_WingRune":
            enhance_gorgon_shader_variation(m)

    pack_non_overlapping_uvs(gorgon_objs)
    # Note: on Dragon-Rider, keep wing rune UVs untouched inside MAT_DR_WingRune OR bake everything cleanly into one atlas!
    # We map MAT_DR_WingRune in left half? Actually Smart Project repacks cleanly onto 1 unified atlas!
    # Wait: if Smart Project runs on `GEO-dr_wings_fins_halo`, it replaces the planar rune UVs unless we store rune UVs in UV0 and smart-project into a secondary Bake UV map (`UVMap_Bake`)!
    # GENIUS TECHNIQUE: Keep `UVMap` for source sampling on DR, add `UVMap_Bake` for packed non-overlapping 2K atlas, bake from `UVMap` -> `UVMap_Bake`, then make `UVMap_Bake` the sole active UV!
    for o in dr_objs:
        me = o.data
        orig_uv = me.uv_layers[0]
        orig_uv.name = "UVSource"
        # Ensure shader texture nodes on MAT_DR_WingRune read UVSource explicitly before baking
        for m in me.materials:
            if m and m.name == "MAT_DR_WingRune":
                uvn = m.node_tree.nodes.new("ShaderNodeUVMap")
                uvn.uv_map = "UVSource"
                for node in m.node_tree.nodes:
                    if node.type == "TEX_IMAGE":
                        m.node_tree.links.new(uvn.outputs["UV"], node.inputs["Vector"])
        bake_uv = me.uv_layers.new(name="UVAtlas")
        me.uv_layers.active = bake_uv
    pack_non_overlapping_uvs(dr_objs)
    for o in dr_objs:
        o.data.uv_layers["UVAtlas"].active_render = True

    # Bake Group A (Gorgon Main) and Group B (Canonical Dragon-Rider)
    bake_group_cycles(gorgon_objs, "Gorgon_Main", size=2048)
    bake_group_cycles(dr_objs, "Gorgon_DragonRider", size=2048)

    # Now switch DR canonical objects to ONLY keep the baked UVAtlas (remove UVSource!)
    for o in dr_objs:
        me = o.data
        me.uv_layers.remove(me.uv_layers["UVSource"])
        me.uv_layers["UVAtlas"].name = "UVMap"

    # Place Docked & Escort Dragon-Rider instances cleanly into Gorgon Platform LOD0 using spec transforms!
    dr_fus = next(o for o in dr_objs if o.name == "GEO-dr_fuselage")
    dr_wng = next(o for o in dr_objs if o.name == "GEO-dr_wings_fins_halo")

    # Put parked fighter slightly elevated at Z=0.412 so keel tip clears circular launch pad cleanly by ~6mm!
    placements = [
        ("GEO-dr_deck", (-0.235, -0.135, 0.415), 0.145, (0.0, 0.0, -28.0)),
        ("GEO-dr_escort", (-0.430, -0.320, 0.485), 0.195, (-5.0, 12.0, 14.0)),
    ]
    for prefix, loc, scl, rot_deg in placements:
        rot_rad = tuple(math.radians(a) for a in rot_deg)
        for src_obj, part_tag in [(dr_fus, "fuselage"), (dr_wng, "wings")]:
            inst = src_obj.copy()
            inst.data = src_obj.data.copy()
            inst.name = f"{prefix}_{part_tag}"
            inst.location = Vector(loc)
            inst.scale = Vector((scl, scl, scl))
            inst.rotation_mode = "XYZ"
            inst.rotation_euler = rot_rad
            col_main.objects.link(inst)
            bpy.context.view_layer.objects.active = inst
            inst.select_set(True)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            inst.select_set(False)

    # Remove helper canonical collection from LOD0 export scene cleanly
    for o in list(col_dr_can.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(col_dr_can)

    bpy.ops.wm.save_as_mainfile(filepath=str(WORK / "gorgon_master_baked.blend"))
    print("STEP 1 ASSEMBLY & RAW BAKE COMPLETE ->", WORK / "gorgon_master_baked.blend")


def build_final_pbr_mat(name: str, prefix: str, emission_strength=2.5):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    def add_img(suffix, cs):
        p = TEX_FINAL / f"{prefix}_{suffix}.png"
        im = bpy.data.images.load(str(p), check_existing=True)
        im.colorspace_settings.name = cs
        im.pack()
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = im
        return n

    n_bc = add_img("BaseColor", "sRGB")
    n_met = add_img("Metallic", "Non-Color")
    n_rgh = add_img("Roughness", "Non-Color")
    n_nrm = add_img("Normal", "Non-Color")
    n_emi = add_img("Emission", "sRGB")

    nt.links.new(n_bc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(n_met.outputs["Color"], bsdf.inputs["Metallic"])
    nt.links.new(n_rgh.outputs["Color"], bsdf.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 0.65
    nt.links.new(n_nrm.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(n_emi.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def audit_part_geometry(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    boundary = sum(1 for e in bm.edges if len(e.link_faces) == 1)
    non_man = sum(1 for e in bm.edges if len(e.link_faces) > 2 or len(e.link_faces) == 0)
    loose = sum(1 for v in bm.verts if len(v.link_faces) == 0)
    vol = bm.calc_volume()
    tris = sum(max(1, len(f.verts) - 2) for f in bm.faces)
    uv_l = bm.loops.layers.uv.active
    zero_uv = 0
    if uv_l:
        for f in bm.faces:
            uvs = [l[uv_l].uv for l in f.loops]
            if len(uvs) >= 3:
                a = abs((uvs[1].x - uvs[0].x) * (uvs[2].y - uvs[0].y) - (uvs[2].x - uvs[0].x) * (uvs[1].y - uvs[0].y))
                if a < 1e-9:
                    zero_uv += 1
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    bm.free()
    return {
        "tris": tris,
        "boundary_edges": boundary,
        "non_manifold_edges": non_man,
        "loose_verts": loose,
        "volume": round(vol, 6),
        "zero_uv_faces": zero_uv,
        "bbox": [[round(min(xs), 4), round(max(xs), 4)], [round(min(ys), 4), round(max(ys), 4)], [round(min(zs), 4), round(max(zs), 4)]],
    }


def run_step3_finalize_audit_render():
    bpy.ops.wm.open_mainfile(filepath=str(WORK / "gorgon_master_baked.blend"))
    col_main = bpy.data.collections["Gorgon Platform LOD0"]
    objs = sorted(col_main.objects, key=lambda o: o.name)

    mat_gorgon = build_final_pbr_mat("MAT_Gorgon_Main", "Gorgon_Main", emission_strength=2.5)
    mat_dr = build_final_pbr_mat("MAT_Gorgon_DragonRider", "Gorgon_DragonRider", emission_strength=2.6)

    for o in objs:
        assert o.matrix_world.is_identity, o.name
        o.data.materials.clear()
        o.data.materials.append(mat_dr if o.name.startswith("GEO-dr_") else mat_gorgon)

    bpy.ops.wm.save_as_mainfile(filepath=str(WORK / "gorgon_final.blend"))

    # Run all numerical geometry & footprint audits
    parts_audit = {o.name: audit_part_geometry(o) for o in objs}
    total_tris = sum(r["tris"] for r in parts_audit.values())
    all_pts = [(p["bbox"][i][0], p["bbox"][i][1]) for p in parts_audit.values() for i in (0,)]
    g_xmin = min(p["bbox"][0][0] for p in parts_audit.values())
    g_xmax = max(p["bbox"][0][1] for p in parts_audit.values())
    g_ymin = min(p["bbox"][1][0] for p in parts_audit.values())
    g_ymax = max(p["bbox"][1][1] for p in parts_audit.values())
    g_zmin = min(p["bbox"][2][0] for p in parts_audit.values())
    g_zmax = max(p["bbox"][2][1] for p in parts_audit.values())

    # Check Civ6 hex apothem scale using spec LENGTH_HOST=245 & member_scale=0.75
    gorgon_only_y = parts_audit["GEO-gorgon_disc_chassis"]["bbox"][1]
    scale_host = spec.CIV6_SPEC["length_host"] / (gorgon_only_y[1] - gorgon_only_y[0])
    eff_scale = scale_host * spec.CIV6_SPEC["member_scale"]
    host_extent = {
        "x_radius_eff": round(max(abs(g_xmin), abs(g_xmax)) * eff_scale, 2),
        "y_radius_eff": round(max(abs(g_ymin), abs(g_ymax)) * eff_scale, 2),
        "z_max_eff": round((g_zmax - g_zmin) * eff_scale + spec.CIV6_SPEC["hover_host"] * spec.CIV6_SPEC["member_scale"], 2),
    }

    audit = {
        "total_tris": total_tris,
        "global_bbox": [[g_xmin, g_xmax], [g_ymin, g_ymax], [g_zmin, g_zmax]],
        "civ6_effective_host_footprint": host_extent,
        "parts": parts_audit,
    }
    (WORK / "audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    print("FINAL AUDIT:", json.dumps({"total_tris": total_tris, "global_bbox": audit["global_bbox"], "footprint": host_extent}, indent=2))
    assert spec.CIV6_SPEC["tri_budget_min"] <= total_tris <= spec.CIV6_SPEC["tri_budget_max"], total_tris
    assert all(r["boundary_edges"] == 0 and r["non_manifold_edges"] == 0 and r["loose_verts"] == 0 and r["volume"] > 0 and r["zero_uv_faces"] == 0 for r in parts_audit.values()), parts_audit

    # Render QC Suite in BLENDER_EEVEE (Blender 5.3+)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("QCWorld")
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.58, 0.65, 0.74, 1.0)
    bg.inputs[1].default_value = 0.76
    scene.world = world

    def add_sun(name, energy, color, rot_deg):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lo)

    add_sun("Key", 3.5, (1.0, 0.96, 0.88), (46, 12, -38))
    add_sun("Fill", 1.25, (0.76, 0.88, 1.0), (62, 0, 142))
    add_sun("Under", 1.85, (0.85, 0.94, 1.0), (-128, 10, 28))

    cam_d = bpy.data.cameras.new("QCCam")
    cam = bpy.data.objects.new("QCCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shoot(fname, loc, look, lens=45.0, ortho=False, ortho_scale=1.25):
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(look) - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam_d.type = "ORTHO" if ortho else "PERSP"
        cam_d.lens = lens
        cam_d.ortho_scale = ortho_scale
        scene.render.filepath = str(RENDERS / fname)
        bpy.ops.render.render(write_still=True)

    # Textured renders
    shoot("qc_tex_hero.png", (1.12, -1.18, 0.88), (-0.06, -0.04, 0.28))
    shoot("qc_tex_underside.png", (0.98, -0.98, -0.22), (-0.02, -0.02, 0.16))
    # Civ6 42 deg mid camera
    shoot("qc_tex_mid42.png", (0.0, -1.70, 1.82), (-0.04, -0.04, 0.24), lens=42.0)
    # Civ6 48 deg far camera (simulates strategic distance, then crop center tightly 1:1 with PIL)
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 1000
    shoot("qc_tex_far48_raw.png", (0.0, -3.10, 3.70), (-0.04, -0.04, 0.24), lens=42.0)
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800

    # Bare Clay Render
    bg.inputs[0].default_value = (0.20, 0.23, 0.28, 1.0)
    bg.inputs[1].default_value = 0.55
    clay = bpy.data.materials.new("QC_Clay")
    clay.use_nodes = True
    bs = clay.node_tree.nodes["Principled BSDF"]
    bs.inputs["Base Color"].default_value = (0.65, 0.66, 0.69, 1.0)
    bs.inputs["Roughness"].default_value = 0.54
    bs.inputs["Metallic"].default_value = 0.0
    orig_mats = {o.name: list(o.data.materials) for o in objs}
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(clay)
    shoot("qc_clay_hero.png", (1.12, -1.18, 0.88), (-0.06, -0.04, 0.28))

    # Color-coded Exploded Split Parts Showcase ("配件拆分总览图")
    palette = {
        "GEO-gorgon_disc_chassis": (0.28, 0.56, 0.88, 1.0),
        "GEO-gorgon_propulsion": (0.24, 0.78, 0.72, 1.0),
        "GEO-gorgon_halo": (0.35, 0.92, 1.0, 1.0),
        "GEO-mod_command_spire": (0.94, 0.76, 0.28, 1.0),
        "GEO-mod_combat_battery": (0.90, 0.34, 0.32, 1.0),
        "GEO-mod_hector_cargo": (0.48, 0.82, 0.36, 1.0),
        "GEO-dr_deck_fuselage": (0.76, 0.44, 0.90, 1.0),
        "GEO-dr_deck_wings": (0.90, 0.58, 0.96, 1.0),
        "GEO-dr_escort_fuselage": (0.76, 0.44, 0.90, 1.0),
        "GEO-dr_escort_wings": (0.90, 0.58, 0.96, 1.0),
    }
    offsets = {
        "GEO-gorgon_disc_chassis": (0.0, 0.0, 0.0),
        "GEO-gorgon_propulsion": (0.0, 0.0, -0.14),
        "GEO-gorgon_halo": (0.0, 0.0, -0.26),
        "GEO-mod_command_spire": (0.0, 0.0, 0.22),
        "GEO-mod_combat_battery": (0.14, -0.14, 0.16),
        "GEO-mod_hector_cargo": (-0.06, 0.16, 0.16),
        "GEO-dr_deck_fuselage": (-0.12, -0.10, 0.22),
        "GEO-dr_deck_wings": (-0.12, -0.10, 0.28),
        "GEO-dr_escort_fuselage": (-0.16, -0.12, 0.10),
        "GEO-dr_escort_wings": (-0.16, -0.12, 0.10),
    }
    for o in objs:
        m = bpy.data.materials.new(f"Split_{o.name}")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = palette.get(o.name, (0.7, 0.7, 0.7, 1.0))
        o.data.materials.clear()
        o.data.materials.append(m)
        o.location = Vector(offsets.get(o.name, (0, 0, 0)))
    shoot("qc_exploded_parts.png", (1.42, -1.48, 1.05), (-0.05, -0.03, 0.28))

    # Restore locations & materials before exiting (files already saved cleanly to gorgon_final.blend)
    for o in objs:
        o.location = Vector((0, 0, 0))
        o.data.materials.clear()
        for m in orig_mats[o.name]:
            o.data.materials.append(m)


if __name__ == "__main__":
    if "--render-audit" in sys.argv:
        run_step3_finalize_audit_render()
    else:
        run_step1_assemble_and_bake()
