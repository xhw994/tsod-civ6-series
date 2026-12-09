"""Compose a rich, multi-layered official Base-Civ6 forest & garden sanctuary around Serene Garden
(TSOD_SereneGardenMovie.ast), with Serene Garden scaled cleanly to FOOTPRINT = 104 FGX so it sits
like a floating elven jewel inside a deep 360-degree sacred grove (matching 静谧花园历史时刻.png).

Usage:
    python -X utf8 mods/silver-empire/tools/serene_garden_env.py
"""

import json
import math
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORK_SRC = ROOT / "models/serene-garden/v02"
WORK_ENV = ROOT / "models/serene-garden/v04-env"
CN6_DIR = Path(r"C:\Users\xegna\.gemini\antigravity-cli\brain\c6594818-46fe-4a2a-9c48-6a323ad100a7\scratch\sg_env_probe")
QA_OUT = Path(r"C:\Users\xegna\.gemini\antigravity-cli\brain\c6594818-46fe-4a2a-9c48-6a323ad100a7\qa_43_serene_garden_env_v04.png")
BLENDER = Path(r"D:\Games\Steam\steamapps\common\Blender\blender.exe")

OLD_FOOTPRINT = 162.0
NEW_FOOTPRINT = 104.0  # Compact jewel scale (~64% hex width), leaving 6-8 world units of deep sanctuary forest all around!
ROT_Z_DEG = -18.0

# Curated Base-Civ6 tilebases.xlp (landmarks/tilebases) 3-tier sanctuary environment around Serene Garden!
# Hull ellipse at NEW_FOOTPRINT=104 is approx A=10.1, B=6.9 (rotated -18 deg); hex apothem = 16.8, corner r = 19.4.
# Format: (label, entry_name, x, y, z, rot_z_deg, scale)
ENV_PROPS = [
    # =========================================================================
    # TIER 1: Front-South Royal Terrace Court (Open Sightline! Fountains + Marble Colonnade + White Hedges)
    # =========================================================================
    ("SG_Fountain_Center", "IMP_Chateau_Fountain",                0.2, -11.8, 0.0,   0.0, 0.54),
    ("SG_Fountain_SW",     "Fountain_Round_Sm",                  -6.6, -10.8, 0.0,  20.0, 0.90),
    ("SG_Fountain_SE",     "Fountain_Round_Sm",                   6.8, -11.6, 0.0,  55.0, 0.90),
    ("SG_Col_S1",          "DIS_THR_MuseumArtColumn",            -3.4,  -9.6, 0.0,  15.0, 0.90),
    ("SG_Col_S2",          "DIS_THR_MuseumArtColumn",             3.6, -10.2, 0.0, -15.0, 0.90),
    ("SG_Col_S3",          "DIS_THR_MuseumArtColumn",            -4.4, -14.2, 0.0,  25.0, 0.88),
    ("SG_Col_S4",          "DIS_THR_MuseumArtColumn",             4.6, -14.6, 0.0, -25.0, 0.88),
    ("SG_Col_W",           "DIS_THR_MuseumArtColumn",           -11.2,   2.8, 0.0,  75.0, 0.90),
    ("SG_Col_E",           "DIS_THR_MuseumArtColumn",            11.4,  -2.2, 0.0, -75.0, 0.90),

    # Inner Floral Ring hugging the floating hull perimeter (white-flowered hedges & shrubs)
    ("SG_Hedge_S1",  "Shrub_semi-circle_A_Flowered_White",       -3.8, -11.4, 0.0,  25.0, 0.78),
    ("SG_Hedge_S2",  "Shrub_semi-circle_A_Flowered_White",        4.2, -11.8, 0.0, -28.0, 0.78),
    ("SG_Hedge_SW",  "Shrub_Long_Flowered_White",                -8.6,  -7.2, 0.0,  38.0, 0.82),
    ("SG_Hedge_SE",  "Shrub_Long_Flowered_White",                 8.8,  -8.4, 0.0, -40.0, 0.82),
    ("SG_Hedge_W",   "Shrub_Round_Sm_Flowered_White",           -11.4,  -1.4, 0.0,  95.0, 0.88),
    ("SG_Hedge_NW",  "Shrub_semi-circle_A_Flowered_White",       -8.2,   7.4, 0.0, 140.0, 0.85),
    ("SG_Hedge_N1",  "Shrub_Long_Flowered_White",                -2.6,   8.8, 0.0, 168.0, 0.86),
    ("SG_Hedge_N2",  "Shrub_Long_Flowered_White",                 3.2,   8.2, 0.0, 194.0, 0.86),
    ("SG_Hedge_NE",  "Shrub_semi-circle_B_Flowered_White",        8.6,   5.8, 0.0, 222.0, 0.85),
    ("SG_Hedge_E",   "Shrub_Round_Sm_Flowered_White",            11.6,   0.8, 0.0, 275.0, 0.88),
    ("SG_Shrub_F1",  "Shrub_Round_Single_Flowered_White",        -2.2, -14.8, 0.0,  10.0, 0.82),
    ("SG_Shrub_F2",  "Shrub_Round_Single_Flowered_White",         2.4, -15.0, 0.0, 130.0, 0.82),
    ("SG_Shrub_W2",  "Shrub_Round_Single_Flowered_White",       -10.6,   5.6, 0.0,  60.0, 0.86),
    ("SG_Shrub_E2",  "Shrub_Round_Single_Flowered_White",        10.8,  -5.4, 0.0, 310.0, 0.86),

    # =========================================================================
    # TIER 2: Inner-to-Mid Sacred Forest Grove (2-Row Lush Cypresses, Broadleafs & White-Blossom Trees)
    # =========================================================================
    # North & Northwest inner grove row
    ("SG_T_N1",   "Tree_C_Lg",                   -5.8,  10.4, 0.0,  15.0, 1.12),
    ("SG_T_N2",   "Tree_Trop_A_Flowered_White",  -2.2,  11.0, 0.0,  42.0, 1.02),
    ("SG_T_N3",   "Tree_A_Lg",                    1.6,  10.8, 0.0, 110.0, 1.06),
    ("SG_T_N4",   "Tree_C_Lg",                    5.4,   9.8, 0.0, 205.0, 1.15),
    ("SG_T_NW1",  "Tree_B_Lg",                   -9.4,   9.2, 0.0,  30.0, 1.04),
    ("SG_T_NW2",  "Tree_C_Sm",                  -12.4,   6.4, 0.0, 180.0, 1.10),
    ("SG_T_W1",   "Tree_Trop_A_Flowered_White", -13.6,   2.2, 0.0,  70.0, 0.96),
    ("SG_T_W2",   "Tree_C_Lg",                  -13.8,  -2.2, 0.0, 135.0, 1.08),
    # Northeast & East inner grove row
    ("SG_T_NE1",  "Tree_Trop_A_Flowered_White",   9.2,   8.0, 0.0,  65.0, 1.00),
    ("SG_T_NE2",  "Tree_C_Lg",                   12.4,   4.8, 0.0, 145.0, 1.12),
    ("SG_T_E1",   "Tree_A_Lg",                   13.8,   0.6, 0.0, 270.0, 1.02),
    ("SG_T_E2",   "Tree_C_Sm",                   13.4,  -3.8, 0.0,  22.0, 1.08),
    # SW & SE mid flanking clusters (frame the front terrace richly without blocking center!)
    ("SG_T_SW1",  "Tree_A_Lg",                  -11.8,  -6.4, 0.0,  50.0, 1.04),
    ("SG_T_SW2",  "Tree_C_Sm",                   -9.6,  -9.8, 0.0, 130.0, 1.06),
    ("SG_T_SW3",  "Tree_Trop_A_Flowered_White",  -8.4, -13.2, 0.0, 210.0, 0.94),
    ("SG_T_SE1",  "Tree_B_Lg",                   11.6,  -7.4, 0.0, 175.0, 1.04),
    ("SG_T_SE2",  "Tree_C_Sm",                    9.8, -10.8, 0.0, 300.0, 1.06),
    ("SG_T_SE3",  "Tree_Trop_A_Flowered_White",   8.6, -13.8, 0.0,  85.0, 0.94),

    # =========================================================================
    # TIER 3: Deep Outer Sanctuary Forest Ring & Woodland Understory (Hex Perimeter r = 13.5..16.4)
    # =========================================================================
    # Outer North / NW / NE dense forest canopy
    ("SG_OT_N1",  "Tree_B_Lg",                   -8.4,  13.2, 0.0,  25.0, 1.16),
    ("SG_OT_N2",  "Tree_C_Lg",                   -4.4,  14.2, 0.0,  95.0, 1.22),
    ("SG_OT_N3",  "Tree_A_Lg",                   -0.4,  14.6, 0.0, 160.0, 1.14),
    ("SG_OT_N4",  "Tree_C_Sm",                    3.6,  14.2, 0.0, 235.0, 1.16),
    ("SG_OT_N5",  "Tree_B_Lg",                    7.6,  12.8, 0.0, 310.0, 1.14),
    ("SG_OT_NE1", "Tree_C_Lg",                   11.2,  10.4, 0.0,  40.0, 1.20),
    ("SG_OT_NE2", "Tree_A_Sm",                   14.2,   7.4, 0.0, 115.0, 1.08),
    ("SG_OT_E1",  "Tree_B_Sm",                   16.0,   3.4, 0.0, 195.0, 1.06),
    ("SG_OT_E2",  "Tree_Trop_A_Flowered_White",  16.2,  -1.4, 0.0, 265.0, 0.98),
    ("SG_OT_SE1", "Tree_C_Lg",                   15.0,  -6.2, 0.0,  18.0, 1.18),
    ("SG_OT_SE2", "Tree_A_Lg",                   12.4, -10.8, 0.0,  88.0, 1.10),
    ("SG_OT_NW1", "Tree_C_Lg",                  -11.8,  10.2, 0.0, 142.0, 1.18),
    ("SG_OT_NW2", "Tree_A_Sm",                  -14.6,   6.8, 0.0, 212.0, 1.08),
    ("SG_OT_W1",  "Tree_B_Lg",                  -16.2,   2.4, 0.0, 290.0, 1.08),
    ("SG_OT_W2",  "Tree_A_Sm",                  -16.0,  -2.6, 0.0,  55.0, 1.04),
    ("SG_OT_SW1", "Tree_C_Lg",                  -14.4,  -7.2, 0.0, 125.0, 1.16),
    ("SG_OT_SW2", "Tree_B_Sm",                  -11.8, -11.4, 0.0, 200.0, 1.06),

    # Lush Woodland Understory Shrubs & Mossy Sanctuary Boulders knitting trees into the earth
    ("SG_Under_N1",  "Cristo_shrub_a",               -6.8,  12.4, 0.0,  35.0, 0.85),
    ("SG_Under_N2",  "Shrub_Round_Lg_Flowered_White", 0.2,  12.8, 0.0, 175.0, 0.82),
    ("SG_Under_N3",  "Cristo_shrub_c",                6.2,  11.6, 0.0, 240.0, 0.78),
    ("SG_Under_NW",  "Shrub_Round_Lg_Flowered_White",-11.2,  8.4, 0.0, 120.0, 0.80),
    ("SG_Under_NE",  "Shrub_Round_Lg_Flowered_White", 11.4,  7.4, 0.0, 215.0, 0.80),
    ("SG_Under_W",   "Cristo_shrub_a",               -14.6,  0.0, 0.0,  80.0, 0.82),
    ("SG_Under_E",   "Cristo_shrub_a",                14.8, -0.4, 0.0, 260.0, 0.82),
    ("SG_Under_SW1", "Shrub_Round_Sm_Flowered_White",-13.0, -4.6, 0.0,  42.0, 0.90),
    ("SG_Under_SW2", "Cristo_shrub_a",               -10.2, -12.2, 0.0, 155.0, 0.78),
    ("SG_Under_SE1", "Shrub_Round_Sm_Flowered_White", 13.4, -5.0, 0.0, 312.0, 0.90),
    ("SG_Under_SE2", "Cristo_shrub_a",                10.4, -12.6, 0.0, 205.0, 0.78),
    ("SG_Under_S1",  "Shrub_Round_Sm",                -6.2, -14.2, 0.0,  15.0, 0.82),
    ("SG_Under_S2",  "Shrub_Round_Sm",                 6.4, -14.6, 0.0, 165.0, 0.82),

    # Mossy Sanctuary Boulders nestled around tree roots & pool flanks
    ("SG_Rock_N1",  "Cristo_stone_a",                -3.6,  12.6, 0.0,  40.0, 0.42),
    ("SG_Rock_N2",  "Cristo_stone_a",                 4.4,  12.2, 0.0, 130.0, 0.40),
    ("SG_Rock_NW",  "Cristo_stone_a",               -13.2,   4.4, 0.0, 210.0, 0.44),
    ("SG_Rock_NE",  "Cristo_stone_a",                13.4,   3.2, 0.0,  75.0, 0.42),
    ("SG_Rock_SW",  "Cristo_stone_a",               -10.8,  -8.4, 0.0, 315.0, 0.40),
    ("SG_Rock_SE",  "Cristo_stone_a",                11.0,  -9.2, 0.0, 165.0, 0.40),
    ("SG_Rock_S1",  "Cristo_stone_a",                -8.2, -11.4, 0.0,  55.0, 0.34),
    ("SG_Rock_S2",  "Cristo_stone_a",                 8.2, -12.2, 0.0, 245.0, 0.34),
]


def verify_layout():
    """Verify mathematically that ZERO props clip the Serene Garden hull and ALL fit cleanly inside the hex."""
    ca = math.cos(math.radians(-ROT_Z_DEG))  # inverse rotate back to hull local frame
    sa = math.sin(math.radians(-ROT_Z_DEG))
    a_hull, b_hull = 10.1, 6.9
    hex_angles = [math.radians(30 + 60 * k) for k in range(6)]
    for label, entry, x, y, z, rz, sc in ENV_PROPS:
        lx = x * ca - y * sa
        ly = x * sa + y * ca
        ell = (lx / a_hull) ** 2 + (ly / b_hull) ** 2
        ap = max(abs(x * math.cos(a) + y * math.sin(a)) for a in hex_angles)
        assert ell >= 1.15, f"CLIPPING HULL: {label} ({entry}) at ({x},{y}) ell={ell:.2f}"
        assert ap <= 16.5, f"OUTSIDE HEX: {label} ({entry}) at ({x},{y}) apothem={ap:.2f}"
    print(f"[Layout Check] PASS: {len(ENV_PROPS)} official Civ6 props verified (zero hull clipping, all inside hex <= 16.5)")


def make_attachment_xml(label, entry, x, y, z, rot_z_deg, scale):
    rz_rad = math.radians(rot_z_deg)
    return f"""\t\t\t\t\t<Element>
\t\t\t\t\t\t<m_CookParams>
\t\t\t\t\t\t\t<m_Values>
\t\t\t\t\t\t\t\t<Element class="AssetObjects..BLPEntryValue">
\t\t\t\t\t\t\t\t\t<m_EntryName text="{entry}" />
\t\t\t\t\t\t\t\t\t<m_XLPClass text="TileBase" />
\t\t\t\t\t\t\t\t\t<m_XLPPath text="tilebases.xlp" />
\t\t\t\t\t\t\t\t\t<m_BLPPackage text="landmarks/tilebases" />
\t\t\t\t\t\t\t\t\t<m_LibraryName text="TileBase" />
\t\t\t\t\t\t\t\t\t<m_ParamName text="Asset" />
\t\t\t\t\t\t\t\t</Element>
\t\t\t\t\t\t\t\t<Element class="AssetObjects..StringValue">
\t\t\t\t\t\t\t\t\t<m_Value text="NONE" />
\t\t\t\t\t\t\t\t\t<m_ParamName text="ConnectionType" />
\t\t\t\t\t\t\t\t</Element>
\t\t\t\t\t\t\t\t<Element class="AssetObjects..ArtDefReferenceValue">
\t\t\t\t\t\t\t\t\t<m_ElementName text="DON'T CARE" />
\t\t\t\t\t\t\t\t\t<m_RootCollectionName text="ResourceTags" />
\t\t\t\t\t\t\t\t\t<m_ArtDefPath text="" />
\t\t\t\t\t\t\t\t\t<m_CollectionIsLocked>false</m_CollectionIsLocked>
\t\t\t\t\t\t\t\t\t<m_TemplateName text="" />
\t\t\t\t\t\t\t\t\t<m_ParamName text="ResourceType" />
\t\t\t\t\t\t\t\t</Element>
\t\t\t\t\t\t\t\t<Element class="AssetObjects..StringValue">
\t\t\t\t\t\t\t\t\t<m_Value text="Pivot Height" />
\t\t\t\t\t\t\t\t\t<m_ParamName text="TerrainFollowMode" />
\t\t\t\t\t\t\t\t</Element>
\t\t\t\t\t\t\t\t<Element class="AssetObjects..StringValue">
\t\t\t\t\t\t\t\t\t<m_Value text="PERMANENT" />
\t\t\t\t\t\t\t\t\t<m_ParamName text="Cull Mode" />
\t\t\t\t\t\t\t\t</Element>
\t\t\t\t\t\t\t</m_Values>
\t\t\t\t\t\t</m_CookParams>
\t\t\t\t\t\t<m_position>
\t\t\t\t\t\t\t<x>{x:.6f}</x>
\t\t\t\t\t\t\t<y>{y:.6f}</y>
\t\t\t\t\t\t\t<z>{z:.6f}</z>
\t\t\t\t\t\t</m_position>
\t\t\t\t\t\t<m_orientation>
\t\t\t\t\t\t\t<x>0.000000</x>
\t\t\t\t\t\t\t<y>0.000000</y>
\t\t\t\t\t\t\t<z>{rz_rad:.6f}</z>
\t\t\t\t\t\t</m_orientation>
\t\t\t\t\t\t<m_Name text="{label}" />
\t\t\t\t\t\t<m_BoneName text="TSOD_SereneGardenMovie" />
\t\t\t\t\t\t<m_ModelInstanceName text="TSOD_SereneGardenMovie" />
\t\t\t\t\t\t<m_scale>{scale:.6f}</m_scale>
\t\t\t\t\t</Element>"""


def patch_movie_ast():
    ast_path = ROOT / "src/Assets/TSOD_SereneGardenMovie.ast"
    text = ast_path.read_text(encoding="utf-8")
    m = re.search(r'(<m_Points>\s*<Element>.*?</m_scale>\s*</Element>)\s*.*?(</m_Points>)', text, re.S)
    assert m, "Could not locate <m_Points> in TSOD_SereneGardenMovie.ast"
    extra = "\n".join(make_attachment_xml(*p) for p in ENV_PROPS)
    new_text = text[: m.start(1)] + m.group(1) + "\n" + extra + "\n\t\t\t\t" + m.group(2) + text[m.end(2):]
    ast_path.write_text(new_text, encoding="utf-8", newline="\n")
    print(f"[AST] Wrote {len(ENV_PROPS)} environment attachments into {ast_path.name}")


BLENDER_SCRIPT = r'''
import json, math, shutil, sys
from pathlib import Path
import bpy, bmesh
import numpy as np
from mathutils import Vector

cfg = json.loads(Path(sys.argv[sys.argv.index("--") + 1]).read_text(encoding="utf-8"))
work_src = Path(cfg["work_src"])
work_env = Path(cfg["work_env"])
cn6_dir = Path(cfg["cn6_dir"])
scale_factor = cfg["new_footprint"] / cfg["old_footprint"]

work_env.mkdir(parents=True, exist_ok=True)
(work_env / "fbx").mkdir(exist_ok=True)
(work_env / "views").mkdir(exist_ok=True)
shutil.copytree(work_src / "textures", work_env / "textures", dirs_exist_ok=True)

bpy.ops.wm.open_mainfile(filepath=str(work_src / "serene-garden-final.blend"))
objs = [bpy.data.objects["TSOD_SereneGardenTile"], bpy.data.objects["TSOD_SereneGardenMovie"]]

stored = {}
for o in objs:
    o.scale = (scale_factor, scale_factor, scale_factor)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    mesh = o.data
    mesh.calc_tangents()
    n_polys = len(mesh.polygons)
    n_loops = len(mesh.loops)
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

    bpy.ops.export_scene.fbx(
        filepath=str(work_env / "fbx" / f"{o.name}.fbx"),
        use_selection=True, object_types={"MESH"},
        axis_forward="Y", axis_up="Z", global_scale=1.0,
        apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
        mesh_smooth_type="FACE", use_tspace=True, bake_anim=False,
        path_mode="AUTO", embed_textures=False,
    )

np.savez_compressed(work_env / "corners.npz", **stored)
print("[Blender] Re-exported rescaled FBXs & corners.npz at footprint", cfg["new_footprint"], flush=True)

def make_mat(name, rgba, rough=0.75):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    return m

mat_tree_c = make_mat("Prop_Cypress", (0.035, 0.145, 0.022, 1.0), 0.85)
mat_tree_d = make_mat("Prop_Decid", (0.08, 0.22, 0.035, 1.0), 0.85)
mat_blossom = make_mat("Prop_Blossom", (0.58, 0.70, 0.50, 1.0), 0.80)
mat_shrub = make_mat("Prop_Shrub", (0.14, 0.34, 0.075, 1.0), 0.82)
mat_stone = make_mat("Prop_Stone", (0.64, 0.61, 0.54, 1.0), 0.65)
mat_rock = make_mat("Prop_Rock", (0.32, 0.35, 0.30, 1.0), 0.85)

def mat_for(entry):
    if "Tree_C" in entry: return mat_tree_c
    if "Flowered" in entry and "Tree" in entry: return mat_blossom
    if "Tree" in entry: return mat_tree_d
    if "Shrub" in entry or "shrub" in entry: return mat_shrub
    if "stone" in entry.lower(): return mat_rock
    return mat_stone

mesh_cache = {}
def load_cn6_mesh(entry):
    if entry in mesh_cache:
        return mesh_cache[entry]
    p = cn6_dir / f"{entry}.cn6"
    lines = p.read_text(encoding="utf-8", errors="ignore").splitlines()
    verts, faces = [], []
    mode = None
    v_off = 0
    for line in lines:
        s = line.strip()
        if s == "vertices":
            mode = "v"; v_off = len(verts); continue
        if s == "triangles":
            mode = "f"; continue
        if s.startswith("mesh:") or s in ("materials", "end") or not s:
            if s in ("materials", "end") or s.startswith("mesh:"):
                mode = None
            continue
        parts = s.split()
        if mode == "v" and len(parts) >= 3:
            verts.append((float(parts[0]), float(parts[1]), float(parts[2])))
        elif mode == "f" and len(parts) >= 3:
            faces.append((v_off + int(parts[0]), v_off + int(parts[1]), v_off + int(parts[2])))
    me = bpy.data.meshes.new(f"CN6_{entry}")
    me.from_pydata(verts, [], faces)
    me.materials.append(mat_for(entry))
    me.update()
    mesh_cache[entry] = me
    return me

for label, entry, x, y, z, rz, sc in cfg["props"]:
    me = load_cn6_mesh(entry)
    ob = bpy.data.objects.new(label, me)
    ob.location = (x * 10.0, y * 10.0, z * 10.0)
    ob.rotation_euler = (0.0, 0.0, math.radians(rz))
    ob.scale = (sc, sc, sc)
    bpy.context.scene.collection.objects.link(ob)

scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = 48
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "None"
scene.view_settings.exposure = 0.0

sun_d = bpy.data.lights.new("Sun", "SUN")
sun_d.energy = 2.8
sun_d.color = (1.0, 0.94, 0.84)
sun_d.angle = math.radians(2.2)
sun = bpy.data.objects.new("Sun", sun_d)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(46), math.radians(12), math.radians(38))

fill_d = bpy.data.lights.new("Fill", "SUN")
fill_d.energy = 0.55
fill_d.color = (0.76, 0.88, 1.0)
fill = bpy.data.objects.new("Fill", fill_d)
scene.collection.objects.link(fill)
fill.rotation_euler = (math.radians(55), math.radians(-10), math.radians(-135))

world = bpy.data.worlds.new("W")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.30, 0.38, 0.48, 1.0)
bg.inputs["Strength"].default_value = 0.55
scene.world = world

cam_d = bpy.data.cameras.new("Cam")
cam = bpy.data.objects.new("Cam", cam_d)
scene.collection.objects.link(cam)
scene.camera = cam

def point_cam(az, el, dist, target=(0.0, 0.0, 28.0), lens=48.0, ortho=False, ortho_scale=430.0):
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.cos(e) * math.sin(a), -math.cos(e) * math.cos(a), math.sin(e)))
    cam_d.type = "ORTHO" if ortho else "PERSP"
    cam_d.lens = lens
    cam_d.ortho_scale = ortho_scale
    cam.location = Vector(target) + d * dist
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()

def snap(fn, w, h):
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.filepath = str(work_env / "views" / fn)
    bpy.ops.render.render(write_still=True)

bm = bmesh.new()
r_hex = 194.0
vs = [bm.verts.new((r_hex * math.cos(math.radians(60 * i)), r_hex * math.sin(math.radians(60 * i)), -0.5)) for i in range(6)]
bm.faces.new(vs)
hm = bpy.data.meshes.new("HexGrass")
bm.to_mesh(hm)
bm.free()
hm.materials.append(make_mat("GrassHex", (0.20, 0.34, 0.14, 1.0), 0.92))
scene.collection.objects.link(bpy.data.objects.new("HexGrass", hm))

bm2 = bmesh.new()
vs2 = [bm2.verts.new((720 * math.cos(math.radians(60 * i)), 720 * math.sin(math.radians(60 * i)), -1.5)) for i in range(6)]
bm2.faces.new(vs2)
hm2 = bpy.data.meshes.new("OuterGrass")
bm2.to_mesh(hm2)
bm2.free()
hm2.materials.append(make_mat("OuterGrassMat", (0.16, 0.28, 0.11, 1.0), 0.94))
scene.collection.objects.link(bpy.data.objects.new("OuterGrass", hm2))

point_cam(0.0, 32.0, 440.0, target=(0.0, 0.0, 28.0), lens=50.0)
snap("hero_env.png", 960, 640)

point_cam(0.0, 89.0, 520.0, target=(0.0, 0.0, 24.0), ortho=True, ortho_scale=430.0)
snap("top_env.png", 960, 640)

point_cam(0.0, 42.0, 540.0, target=(0.0, 0.0, 26.0), lens=45.0)
snap("mid_env.png", 960, 640)

point_cam(0.0, 48.0, 960.0, target=(0.0, 0.0, 22.0), lens=45.0)
snap("far_env.png", 960, 640)
print("[Blender] Rendered full v04 environment QA views!", flush=True)
'''


def main():
    verify_layout()
    WORK_ENV.mkdir(parents=True, exist_ok=True)
    cfg_path = WORK_ENV / "env_cfg.json"
    cfg_path.write_text(
        json.dumps(
            {
                "work_src": str(WORK_SRC),
                "work_env": str(WORK_ENV),
                "cn6_dir": str(CN6_DIR),
                "old_footprint": OLD_FOOTPRINT,
                "new_footprint": NEW_FOOTPRINT,
                "props": ENV_PROPS,
            },
            indent=2,
        ),
        encoding="utf-8",
    )
    bl_script = WORK_ENV / "_run_env_blender.py"
    bl_script.write_text(BLENDER_SCRIPT, encoding="utf-8")

    subprocess.run(
        [str(BLENDER), "--factory-startup", "--disable-autoexec", "-b", "-P", str(bl_script), "--", str(cfg_path)],
        check=True,
    )

    from PIL import Image, ImageDraw, ImageFont

    views = WORK_ENV / "views"
    panels = [
        ("1. 3/4 Hero: 精巧静谧花园 + 三层圣林/白花篱/三喷泉/列柱", views / "hero_env.png"),
        ("2. Top-Down 六边形地块边界校验 (亮绿区=本奇观格)", views / "top_env.png"),
        ("3. Civ6 中距实机视角 (42°)", views / "mid_env.png"),
        ("4. Civ6 远景战略缩放 (48°)", views / "far_env.png"),
    ]
    pw, ph, pad, hdr = 720, 480, 18, 36
    bw = pad + 2 * (pw + pad)
    bh = pad + 56 + 2 * (ph + hdr + pad)
    board = Image.new("RGB", (bw, bh), (20, 24, 32))
    draw = ImageDraw.Draw(board)
    font_h = ImageFont.truetype(r"C:\Windows\Fonts\msyhbd.ttc", 24)
    font_p = ImageFont.truetype(r"C:\Windows\Fonts\msyh.ttc", 17)
    draw.text(
        (pad, 16),
        f"Issue #43 静谧花园 v04 — 主体 104 FGX + {len(ENV_PROPS)} 项官方 Base-Civ6 三层圣林配景验收板",
        fill=(235, 224, 195),
        font=font_h,
    )
    for idx, (label, path) in enumerate(panels):
        col, row = idx % 2, idx // 2
        x0 = pad + col * (pw + pad)
        y0 = pad + 56 + row * (ph + hdr + pad)
        draw.text((x0 + 4, y0 + 6), label, fill=(210, 220, 232), font=font_p)
        im = Image.open(path).convert("RGB").resize((pw, ph), Image.Resampling.LANCZOS)
        board.paste(im, (x0, y0 + hdr))
    board.save(QA_OUT)
    board.save(WORK_ENV / "qa_serene_garden_env_board.png")
    print("SAVED ENV BOARD:", QA_OUT)

    # Keep v02's crisp textured Strategic View sprite
    shutil.copy(WORK_SRC / "views/strategic.png", WORK_ENV / "views/strategic.png")
    subprocess.run([sys.executable, "-X", "utf8", str(ROOT / "tools/serene_garden_civ6.py"), str(WORK_ENV)], check=True)
    patch_movie_ast()


if __name__ == "__main__":
    main()
