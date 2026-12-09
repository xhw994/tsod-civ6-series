"""Compose official Base-Civ6 sanctuary environment props around Serene Garden (TSOD_SereneGardenMovie.ast),
rescale Serene Garden slightly (162 -> 134 FGX) to give a generous 360-degree forest glade inside the hex,
and render an offline Blender 5.3 visual QA board with the ACTUAL official Civ6 .cn6 prop meshes!

Usage (two steps run automatically when invoked with system Python):
    python -X utf8 mods/silver-empire/tools/serene_garden_env.py
"""

import json
import math
import re
import subprocess
import sys
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
WORK_SRC = ROOT / "models/serene-garden/v02"
WORK_ENV = ROOT / "models/serene-garden/v03-env"
CN6_DIR = Path(r"C:\Users\xegna\.gemini\antigravity-cli\brain\c6594818-46fe-4a2a-9c48-6a323ad100a7\scratch\sg_env_probe")
QA_OUT = Path(r"C:\Users\xegna\.gemini\antigravity-cli\brain\c6594818-46fe-4a2a-9c48-6a323ad100a7\qa_43_serene_garden_env_v03.png")
BLENDER = Path(r"D:\Games\Steam\steamapps\common\Blender\blender.exe")

OLD_FOOTPRINT = 162.0
NEW_FOOTPRINT = 134.0  # Leaves a lush 3.5-5.5 world-unit sanctuary glade all around inside the 16.8 hex apothem!
ROT_Z_DEG = -18.0

# Curated Base-Civ6 tilebases.xlp (landmarks/tilebases) sanctuary environment around Serene Garden!
# All coordinates are in Civ6 .ast world units (= 0.1 * FGX units).
# Hull ellipse at NEW_FOOTPRINT=134 is approx A=13.0, B=8.9 (rotated -18 deg); hex apothem = 16.8, corner r = 19.4.
# Format: (label, entry_name, x, y, z, rot_z_deg, scale)
ENV_PROPS = [
    # --- 1. Rear Sacred Grove Arc (North / NW / NE: lush cypresses, deciduous trees & white-blossom elven trees) ---
    ("SG_Tree_N1",   "Tree_C_Lg",                   -5.2,  12.4, 0.0,  15.0, 1.15),
    ("SG_Tree_N2",   "Tree_Trop_A_Flowered_White",  -1.4,  13.2, 0.0,  42.0, 1.05),
    ("SG_Tree_N3",   "Tree_B_Lg",                    3.2,  13.5, 0.0, 110.0, 1.10),
    ("SG_Tree_N4",   "Tree_C_Lg",                    7.4,  11.8, 0.0, 205.0, 1.18),
    ("SG_Tree_NE1",  "Tree_A_Lg",                   11.5,   9.2, 0.0,  65.0, 1.08),
    ("SG_Tree_NE2",  "Tree_C_Sm",                   14.2,   5.4, 0.0, 145.0, 1.12),
    ("SG_Tree_NE3",  "Tree_Trop_A_Flowered_White",  14.8,   1.6, 0.0, 270.0, 0.96),
    ("SG_Tree_NW1",  "Tree_A_Lg",                   -9.4,  11.0, 0.0,  30.0, 1.08),
    ("SG_Tree_NW2",  "Tree_C_Sm",                  -12.8,   8.2, 0.0, 180.0, 1.15),
    ("SG_Tree_NW3",  "Tree_B_Sm",                   -8.2,  13.4, 0.0, 250.0, 1.02),
    ("SG_Tree_N5",   "Tree_C_Sm",                    1.2,  14.6, 0.0,  88.0, 1.05),
    ("SG_Tree_N6",   "Tree_A_Sm",                    9.8,  11.6, 0.0, 320.0, 1.02),

    # --- 2. Flanking Far-Corner Sanctuary Trees (SW & SE corners, leaving front-center view wide open!) ---
    ("SG_Tree_SW1",  "Tree_C_Lg",                  -13.8,  -4.8, 0.0,  50.0, 1.10),
    ("SG_Tree_SW2",  "Tree_Trop_A_Flowered_White", -11.4,  -8.8, 0.0, 130.0, 0.98),
    ("SG_Tree_SW3",  "Tree_B_Sm",                   -8.6, -12.0, 0.0, 210.0, 1.02),
    ("SG_Tree_SE1",  "Tree_C_Lg",                   13.6,  -5.6, 0.0,  22.0, 1.12),
    ("SG_Tree_SE2",  "Tree_A_Lg",                   11.2,  -9.6, 0.0, 175.0, 1.04),
    ("SG_Tree_SE3",  "Tree_C_Sm",                    8.2, -12.6, 0.0, 300.0, 1.06),

    # --- 3. Sculpted White-Flowered Garden Shrubs & Hedges cradling the floating hull perimeter ---
    ("SG_Shrub_NW",  "Shrub_Round_Sm_Flowered_White",    -9.2,   8.8, 0.0,  35.0, 0.92),
    ("SG_Shrub_N1",  "Shrub_semi-circle_A_Flowered_White",-3.4, 10.6, 0.0, 168.0, 0.88),
    ("SG_Shrub_N2",  "Shrub_Round_Sm_Flowered_White",     5.4,  10.4, 0.0, 210.0, 0.92),
    ("SG_Shrub_NE",  "Shrub_Round_Single_Flowered_White",11.8,   6.2, 0.0, 120.0, 0.95),
    ("SG_Shrub_E",   "Shrub_Round_Sm_Flowered_White",    14.6,  -1.8, 0.0,  82.0, 0.88),
    ("SG_Shrub_SW1", "Shrub_Round_Sm_Flowered_White",   -13.8,  -1.8, 0.0, 290.0, 0.88),
    ("SG_Shrub_SW2", "Shrub_semi-circle_A_Flowered_White",-8.6, -9.2, 0.0,  28.0, 0.84),
    ("SG_Shrub_SE1", "Shrub_semi-circle_A_Flowered_White", 8.8, -9.6, 0.0, -34.0, 0.84),
    ("SG_Shrub_S1",  "Shrub_Round_Single_Flowered_White", -3.8,-11.4, 0.0,  15.0, 0.85),
    ("SG_Shrub_S2",  "Shrub_Round_Single_Flowered_White",  4.2,-11.8, 0.0, 145.0, 0.85),

    # --- 4. Front Sanctuary Terrace: Carved Fountains, Classical Marble Columns & Mossy Boulders ---
    ("SG_Fountain_SW", "Fountain_Round_Sm",          -5.8, -12.6, 0.0,   0.0, 0.95),
    ("SG_Fountain_SE", "Fountain_Round_Sm",           5.6, -13.0, 0.0,  45.0, 0.95),
    ("SG_Col_S1",      "DIS_THR_MuseumArtColumn",    -2.2, -12.0, 0.0,  18.0, 0.92),
    ("SG_Col_S2",      "DIS_THR_MuseumArtColumn",     2.6, -12.2, 0.0, -18.0, 0.92),
    ("SG_Col_NW",      "DIS_THR_MuseumArtColumn",   -13.2,   4.8, 0.0,  72.0, 0.92),
    ("SG_Col_NE",      "DIS_THR_MuseumArtColumn",    13.2,   4.4, 0.0, -72.0, 0.92),
    ("SG_Rock_NW",     "Cristo_stone_a",             -7.0,  12.6, 0.0,  40.0, 0.42),
    ("SG_Rock_SE",     "Cristo_stone_a",             12.8,  -8.0, 0.0, 130.0, 0.40),
    ("SG_Rock_SW",     "Cristo_stone_a",            -11.2,  -6.8, 0.0, 225.0, 0.38),
]


def verify_layout():
    """Verify mathematically that ZERO props clip the Serene Garden hull and ALL fit cleanly inside the hex."""
    ca = math.cos(math.radians(-ROT_Z_DEG))  # inverse rotate back to hull local frame
    sa = math.sin(math.radians(-ROT_Z_DEG))
    a_hull, b_hull = 13.0, 8.9
    hex_angles = [math.radians(30 + 60 * k) for k in range(6)]
    for label, entry, x, y, z, rz, sc in ENV_PROPS:
        lx = x * ca - y * sa
        ly = x * sa + y * ca
        ell = (lx / a_hull) ** 2 + (ly / b_hull) ** 2
        ap = max(abs(x * math.cos(a) + y * math.sin(a)) for a in hex_angles)
        assert ell >= 1.12, f"CLIPPING HULL: {label} ({entry}) at ({x},{y}) ell={ell:.2f}"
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
    # Keep only the first attachment (TSOD_SereneGardenTile) cleanly, then append ENV_PROPS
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

# 1. Open v02 blend (which holds TSOD_SereneGardenTile & TSOD_SereneGardenMovie at 162 FGX scale)
bpy.ops.wm.open_mainfile(filepath=str(work_src / "serene-garden-final.blend"))
objs = [bpy.data.objects["TSOD_SereneGardenTile"], bpy.data.objects["TSOD_SereneGardenMovie"]]

# Rescale cleanly to NEW_FOOTPRINT (134 FGX) and re-export Civ6 FBX + corners.npz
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

# 2. Import actual official Civ6 .cn6 prop meshes around the wonder (note: scene is in FGX units = 10x .ast world units!)
def make_mat(name, rgba, rough=0.75):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    return m

mat_tree_c = make_mat("Prop_Cypress", (0.04, 0.16, 0.025, 1.0), 0.85)
mat_tree_d = make_mat("Prop_Decid", (0.09, 0.24, 0.04, 1.0), 0.85)
mat_blossom = make_mat("Prop_Blossom", (0.55, 0.68, 0.48, 1.0), 0.80)
mat_shrub = make_mat("Prop_Shrub", (0.14, 0.34, 0.08, 1.0), 0.82)
mat_stone = make_mat("Prop_Stone", (0.64, 0.61, 0.54, 1.0), 0.65)
mat_rock = make_mat("Prop_Rock", (0.34, 0.36, 0.32, 1.0), 0.85)

def mat_for(entry):
    if "Tree_C" in entry: return mat_tree_c
    if "Flowered" in entry and "Tree" in entry: return mat_blossom
    if "Tree" in entry: return mat_tree_d
    if "Shrub" in entry: return mat_shrub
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

prop_objs = []
for label, entry, x, y, z, rz, sc in cfg["props"]:
    me = load_cn6_mesh(entry)
    ob = bpy.data.objects.new(label, me)
    # Scene is in FGX units (= 10x .ast world units!)
    ob.location = (x * 10.0, y * 10.0, z * 10.0)
    ob.rotation_euler = (0.0, 0.0, math.radians(rz))
    ob.scale = (sc, sc, sc)
    bpy.context.scene.collection.objects.link(ob)
    prop_objs.append(ob)

# 3. Render Strategic View (transparent, with surrounding sanctuary trees & fountains!) + 4-Panel QA Views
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

def point_cam(az, el, dist, target=(0.0, 0.0, 35.0), lens=48.0, ortho=False, ortho_scale=380.0):
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.cos(e) * math.sin(a), -math.cos(e) * math.cos(a), math.sin(e)))
    cam_d.type = "ORTHO" if ortho else "PERSP"
    cam_d.lens = lens
    cam_d.ortho_scale = ortho_scale
    cam.location = Vector(target) + d * dist
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()

def snap(fn, w, h, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.film_transparent = transparent
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    out = work_env / "views" / fn
    scene.render.filepath = str(out)
    bpy.ops.render.render(write_still=True)

# Strategic View sprite (includes surrounding trees + fountains + garden!)
point_cam(0.0, 46.0, 560.0, target=(0.0, 0.0, 32.0), ortho=True, ortho_scale=375.0)
snap("strategic.png", 768, 768, transparent=True)

# Civ6 Grass Hex Ground Plane (exact apothem = 168 FGX -> circumradius = 194 FGX)
bm = bmesh.new()
r_hex = 194.0
vs = [bm.verts.new((r_hex * math.cos(math.radians(60 * i)), r_hex * math.sin(math.radians(60 * i)), -0.5)) for i in range(6)]
bm.faces.new(vs)
hm = bpy.data.meshes.new("HexGrass")
bm.to_mesh(hm)
bm.free()
hm.materials.append(make_mat("GrassHex", (0.20, 0.34, 0.14, 1.0), 0.92))
hex_ob = bpy.data.objects.new("HexGrass", hm)
scene.collection.objects.link(hex_ob)

# Subtle outer neighbor grass plane so far zoom looks natural
bm2 = bmesh.new()
vs2 = [bm2.verts.new((580 * math.cos(math.radians(60 * i)), 580 * math.sin(math.radians(60 * i)), -1.5)) for i in range(6)]
bm2.faces.new(vs2)
hm2 = bpy.data.meshes.new("OuterGrass")
bm2.to_mesh(hm2)
bm2.free()
hm2.materials.append(make_mat("OuterGrassMat", (0.16, 0.28, 0.11, 1.0), 0.94))
out_ob = bpy.data.objects.new("OuterGrass", hm2)
scene.collection.objects.link(out_ob)

# 4 QA Views
point_cam(0.0, 32.0, 440.0, target=(0.0, 0.0, 36.0), lens=50.0)
snap("hero_env.png", 960, 640)

point_cam(0.0, 89.0, 520.0, target=(0.0, 0.0, 30.0), ortho=True, ortho_scale=430.0)
snap("top_env.png", 960, 640)

point_cam(0.0, 42.0, 540.0, target=(0.0, 0.0, 32.0), lens=45.0)
snap("mid_env.png", 960, 640)

point_cam(0.0, 48.0, 960.0, target=(0.0, 0.0, 28.0), lens=45.0)
snap("far_env.png", 960, 640)
print("[Blender] Rendered full environment QA views!", flush=True)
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

    # Stitch 2x2 Environment Showcase Board
    from PIL import Image, ImageDraw, ImageFont

    views = WORK_ENV / "views"
    panels = [
        ("1. 3/4 Hero: 静谧花园 + 官方林地花丛/喷泉/石柱", views / "hero_env.png"),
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
        "Issue #43 静谧花园 v03 — 游戏内官方环境资产配景（37 个 Base-Civ6 tilebases 附件）验收板",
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

    # Use v02's crisp textured Strategic View render (no untextured CN6 proxy meshes in 2D Strategic sprite!)
    import shutil
    shutil.copy(WORK_SRC / "views/strategic.png", WORK_ENV / "views/strategic.png")
    # Re-convert rescaled FGX & Strategic View sprite via serene_garden_civ6.py
    subprocess.run([sys.executable, "-X", "utf8", str(ROOT / "tools/serene_garden_civ6.py"), str(WORK_ENV)], check=True)
    # Patch TSOD_SereneGardenMovie.ast AFTER serene_garden_civ6.py writes the base template!
    patch_movie_ast()


if __name__ == "__main__":
    main()
