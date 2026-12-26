"""Pack & Bake TSOD_TalrondeDragon & TSOD_MelitaDragon FGX/GEO/AST/ANM/MTL/DDS/TEX + Loyalty Lens AST/MTL
into mods/talronde-empire/src/ using verified StarTemple/Gorgon CivNexus6 + gorgon_granny.exe + texconv pipeline.

Run:
  python -X utf8 mods/talronde-empire/tools/pack_game_dragons.py
"""
from __future__ import annotations

import math
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageOps

REPO = Path(__file__).resolve().parents[3]
MOD = REPO / "mods" / "talronde-empire"
SRC = MOD / "src"
MODEL_DIR = MOD / "models" / "pureblood-dragon"
EXPORT_CIV6 = MODEL_DIR / "export" / "civ6"
SRC_TEX = MODEL_DIR / "textures"
WORK_BAKE = MODEL_DIR / "bake"
WORK_BAKE.mkdir(parents=True, exist_ok=True)

TOOLCHAIN = REPO / "mods" / "silver-empire" / "models" / "star-temple" / "toolchain"
CIVNEXUS6 = TOOLCHAIN / "civnexus6" / "bin" / "CivNexus6.exe"
TEXCONV = TOOLCHAIN / "civnexus6" / "bin" / "texconv.exe"
HOST_FGX = TOOLCHAIN / "host" / "host-gdr.fgx"
GORGON_GRANNY = REPO / "mods" / "cecil-empire" / "models" / "gorgon-platform" / "game-v2" / "tool" / "gorgon_granny.exe"
HOST_DEATH_FGX = REPO / "mods" / "cecil-empire" / "models" / "gorgon-platform" / "game-v2" / "death" / "TSOD_GorgonPlatform_Death.fgx"
if not HOST_DEATH_FGX.exists():
    HOST_DEATH_FGX = REPO / "mods" / "cecil-empire" / "src" / "Animations" / "TSOD_GorgonPlatform_Death.fgx"

for d in (SRC / "Assets", SRC / "Geometries", SRC / "Animations", SRC / "Materials", SRC / "Textures", SRC / "XLPs"):
    d.mkdir(parents=True, exist_ok=True)


def run(cmd: list[str], cwd: Path | None = None):
    res = subprocess.run(cmd, cwd=str(cwd) if cwd else None, capture_output=True, text=True)
    if res.returncode != 0:
        print("CMD FAILED:", cmd)
        print(res.stdout)
        print(res.stderr)
        sys.exit(res.returncode)
    return res


def bake_fgx(cn6_path: Path, fgx_out: Path, label: str):
    work_fgx = WORK_BAKE / f"{label}_work.fgx"
    shutil.copy2(HOST_FGX, work_fgx)
    # CivNexus6 overwrite replaces meshes cleanly, then gorgon_granny rigid rewrites vertex layout to host head_back
    run([str(CIVNEXUS6), "overwrite", str(work_fgx), str(cn6_path)])
    run([str(GORGON_GRANNY), "rigid", str(HOST_FGX), str(work_fgx), "GDR_Root"])
    shutil.copy2(work_fgx, fgx_out)
    print(f"Baked FGX -> {fgx_out} ({fgx_out.stat().st_size} bytes)")


def bake_death_anim(fgx_out: Path, anm_out: Path, clip_name: str):
    keys_txt = WORK_BAKE / "dragon_death_keys.txt"
    lines = []
    dur = 4.666667
    steps = 28
    # Smooth dramatic dive/roll plummet onto icy ground!
    for i in range(steps + 1):
        t = dur * i / steps
        frac = min(1.0, (i / steps) / 0.55)
        ease = 1.0 - (1.0 - frac) ** 2.2
        pz = -26.0 * ease
        roll = math.radians(78.0) * ease
        qx = math.sin(roll * 0.5)
        qw = math.cos(roll * 0.5)
        lines.append(f"{t:.6f} 0.000000 0.000000 {pz:.6f} {qx:.6f} 0.000000 0.000000 {qw:.6f}")
    keys_txt.write_text("\n".join(lines) + "\n", encoding="utf-8")
    tmp_out = WORK_BAKE / f"{clip_name}.fgx"
    run([str(GORGON_GRANNY), "death", str(HOST_DEATH_FGX), str(keys_txt), str(tmp_out), clip_name])
    shutil.copy2(tmp_out, fgx_out)
    anm_xml = f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..AnimationInstance>
  <m_CookParams>
    <m_Values />
  </m_CookParams>
  <m_Version>
    <major>1</major>
    <minor>0</minor>
    <build>0</build>
    <revision>0</revision>
  </m_Version>
  <m_fDuration>{dur:.6f}</m_fDuration>
  <m_SourceFilePath text="" />
  <m_SourceObjectName text="{clip_name}" />
  <m_ImportedTime>0</m_ImportedTime>
  <m_ExportedTime>4137160573</m_ExportedTime>
  <m_ClassName text="Unit" />
  <m_DataFiles>
    <Element>
      <m_ID text="GR2" />
      <m_RelativePath text="{clip_name}.fgx" />
    </Element>
  </m_DataFiles>
  <m_Name text="{clip_name}" />
  <m_Description text="" />
  <m_Tags>
    <Element text="Unit" />
  </m_Tags>
</AssetObjects..AnimationInstance>
"""
    anm_out.write_text(anm_xml, encoding="utf-8")
    print(f"Baked Death Anim -> {fgx_out} & {anm_out}")


def write_pbr_dds(img: Image.Image, path: Path, fmt: str):
    """Write exact legacy 128-byte mipmapped DDS matching Civ6 Gorgon/texconv output (RGBA8 or LUMINANCE R8)."""
    import struct
    w, h = img.size
    mips = []
    cur = img.convert("RGBA" if fmt == "PF_R8G8B8A8_UNORM" else "L")
    cw, ch = w, h
    while True:
        mips.append(cur.tobytes())
        if cw == 1 and ch == 1:
            break
        cw, ch = max(1, cw // 2), max(1, ch // 2)
        cur = cur.resize((cw, ch), Image.Resampling.BOX)

    if fmt == "PF_R8G8B8A8_UNORM":
        pf = struct.pack("<2I4s5I", 32, 0x41, b"\x00\x00\x00\x00", 32, 0x000000FF, 0x0000FF00, 0x00FF0000, 0xFF000000)
    else:
        pf = struct.pack("<2I4s5I", 32, 0x40, b"\x00\x00\x00\x00", 8, 0x000000FF, 0, 0, 0)

    flags = 0x1 | 0x2 | 0x4 | 0x1000 | 0x20000  # 135175 exact texconv/Gorgon flags
    caps = 0x1000 | 0x8 | 0x400000
    hdr = struct.pack("<4s7I11I", b"DDS ", 124, flags, h, w, 0, 1, len(mips), *([0] * 11))
    tail = struct.pack("<5I", caps, 0, 0, 0, 0)
    path.write_bytes(hdr + pf + tail + b"".join(mips))
    return len(mips)


def write_tex_and_dds(src_png: Image.Image, out_name: str, cls_name: str, pix_fmt: str, is_srgb: bool, tex_dir: Path):
    w, h = src_png.size
    dds_p = tex_dir / f"{out_name}.dds"
    mips = write_pbr_dds(src_png, dds_p, pix_fmt)
    assert dds_p.exists(), f"Missing {dds_p}"
    filt = "FT_KAISER" if is_srgb else "FT_GAUSSIAN"
    scale = "0.500000" if is_srgb else "1.000000"
    gam = "2.200000" if is_srgb else "1.000000"
    tex_xml = f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..TextureInstance>
  <m_ExportSettings>
    <ePixelformat>{pix_fmt}</ePixelformat>
    <eFilterType>{filt}</eFilterType>
    <bUseMips>true</bUseMips>
    <iNumManualMips>0</iNumManualMips>
    <bCompleteMipChain>true</bCompleteMipChain>
    <fValueClampMin>0.000000</fValueClampMin>
    <fValueClampMax>1.000000</fValueClampMax>
    <fSupportScale>{scale}</fSupportScale>
    <fGammaIn>{gam}</fGammaIn>
    <fGammaOut>{gam}</fGammaOut>
    <iSlabWidth>0</iSlabWidth>
    <iSlabHeight>0</iSlabHeight>
    <iColorKeyX>64</iColorKeyX>
    <iColorKeyY>64</iColorKeyY>
    <iColorKeyZ>64</iColorKeyZ>
    <eExportMode>TEXTURE_2D</eExportMode>
    <bSampleFromTopLayer>false</bSampleFromTopLayer>
  </m_ExportSettings>
  <m_CookParams>
    <m_Values />
  </m_CookParams>
  <m_Version>
    <major>4</major>
    <minor>0</minor>
    <build>359</build>
    <revision>898</revision>
  </m_Version>
  <m_Height>{h}</m_Height>
  <m_Width>{w}</m_Width>
  <m_Depth>1</m_Depth>
  <m_NumMipMaps>{mips}</m_NumMipMaps>
  <m_SourceFilePath text="" />
  <m_SourceObjectName text="" />
  <m_ImportedTime>0</m_ImportedTime>
  <m_ExportedTime>2000000001</m_ExportedTime>
  <m_ClassName text="{cls_name}" />
  <m_DataFiles>
    <Element>
      <m_ID text="DDS" />
      <m_RelativePath text="{out_name}.dds" />
    </Element>
  </m_DataFiles>
  <m_Name text="{out_name}" />
  <m_Description text="" />
  <m_Tags />
</AssetObjects..TextureInstance>
"""
    (tex_dir / f"{out_name}.tex").write_text(tex_xml, encoding="utf-8", newline="\n")


def pack_dragon_textures(prefix: str, tint_rgb=(1.0, 1.0, 1.0), shared: str | None = None):
    """`shared` names the dragon whose maps this one uses for everything but the base color."""
    tex_dir = SRC / "Textures"
    # Resize 2048 -> 1024 cleanly for fast Civ6 loading & clean mip chains
    alb = Image.open(SRC_TEX / "dragon_albedo.png").convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
    if tint_rgb != (1.0, 1.0, 1.0):
        import numpy as np
        arr = np.asarray(alb, dtype=np.float32)
        arr[..., 0] *= tint_rgb[0]
        arr[..., 1] *= tint_rgb[1]
        arr[..., 2] *= tint_rgb[2]
        alb = Image.fromarray(arr.clip(0, 255).astype("uint8"))
    nrm = Image.open(SRC_TEX / "dragon_normal.png").convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
    rgh = Image.open(SRC_TEX / "dragon_roughness.png").convert("L").resize((1024, 1024), Image.Resampling.LANCZOS)
    gls = ImageOps.invert(rgh)  # Civ6 expects Gloss = 1 - Roughness
    mtl = Image.open(SRC_TEX / "dragon_metallic.png").convert("L").resize((1024, 1024), Image.Resampling.LANCZOS)
    ems = Image.open(SRC_TEX / "dragon_emission.png").convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)

    ao = Image.new("L", (16, 16), 245)
    # 1024x1024 UV-matched TintMask (like Gorgon's tint_mask.py):
    #   Q-TL (scales):      255  -> full Deranged hue shift (Pure uses white tint so scales stay natural silver-ice)
    #   Q-TR (wing):        225  -> rich wing tint while keeping dark membrane veins
    #   Q-BL (armor):       200 on cobalt enamel panels, 0 on antique gold trim (keeps gold regal gold!)
    #   Q-BR (horn + eyes):   0  -> horns stay bone/silver and eyes stay amber
    import numpy as np
    tm = np.zeros((1024, 1024), dtype=np.uint8)
    tm[:512, :512] = 255   # Q-TL scales
    tm[:512, 512:] = 225   # Q-TR wing membrane
    # Q-BL armor: detect antique gold trim (high red & low blue relative to red) and keep it untinted (0)
    arm_rgb = np.asarray(alb, dtype=np.int16)[512:, :512]
    is_gold = (arm_rgb[..., 0] - arm_rgb[..., 2]) > 55
    tm[512:, :512] = np.where(is_gold, 0, 200).astype(np.uint8)
    tint_mask = Image.fromarray(tm, mode="L")

    write_tex_and_dds(alb.convert("RGBA"), f"{prefix}_BaseColor", "Generic_BaseColor", "PF_R8G8B8A8_UNORM", True, tex_dir)
    maps = shared or prefix
    if not shared:
        write_tex_and_dds(nrm.convert("RGBA"), f"{prefix}_Normal", "Generic_Normal", "PF_R8G8B8A8_UNORM", False, tex_dir)
        write_tex_and_dds(ems.convert("RGBA"), f"{prefix}_Emissive", "Generic_Emissive", "PF_R8G8B8A8_UNORM", True, tex_dir)
        write_tex_and_dds(gls, f"{prefix}_Gloss", "Generic_Gloss", "PF_R8_UNORM", False, tex_dir)
        write_tex_and_dds(mtl, f"{prefix}_Metalness", "Generic_Metalness", "PF_R8_UNORM", False, tex_dir)
        write_tex_and_dds(ao, f"{prefix}_AO", "Generic_AO", "PF_R8_UNORM", False, tex_dir)
        write_tex_and_dds(tint_mask, f"{prefix}_TintMask", "Generic_TintMask", "PF_R8_UNORM", False, tex_dir)

    mtl_xml = f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..MaterialInstance>
  <m_CookParams>
    <m_Values>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{prefix}_BaseColor" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="BaseColor" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{maps}_Normal" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Normal" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{maps}_AO" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="AO" />
      </Element>
      <Element class="AssetObjects..BoolValue">
        <m_bValue>false</m_bValue>
        <m_ParamName text="Seperate_AO_UV" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{maps}_Metalness" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Metalness" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{maps}_TintMask" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="TintMask" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{maps}_Gloss" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Gloss" />
      </Element>
      <Element class="AssetObjects..BoolValue">
        <m_bValue>false</m_bValue>
        <m_ParamName text="Translucency" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{maps}_Emissive" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Emissive" />
      </Element>
      <Element class="AssetObjects..FloatValue">
        <m_fValue>0.000000</m_fValue>
        <m_ParamName text="Emissive_Minimum_Weight" />
      </Element>
      <Element class="AssetObjects..Coord2DValue">
        <m_x>0.000000</m_x>
        <m_y>0.000000</m_y>
        <m_ParamName text="UV_ScrollRate" />
      </Element>
    </m_Values>
  </m_CookParams>
  <m_Version>
    <major>4</major>
    <minor>0</minor>
    <build>394</build>
    <revision>347</revision>
  </m_Version>
  <m_ClassName text="Unit" />
  <m_DataFiles />
  <m_Name text="{prefix}_Main" />
  <m_Description text="" />
  <m_Tags />
</AssetObjects..MaterialInstance>
"""
    (SRC / "Materials" / f"{prefix}_Main.mtl").write_text(mtl_xml, encoding="utf-8", newline="\n")


def write_geo_and_ast(asset_name: str, mesh_name: str, mat_prefix: str, verts: int, tris: int, death_clip: str):
    skel_block = []
    in_skel = False
    for ln in (TOOLCHAIN / "host" / "host-gdr.cn6").read_text(encoding="utf-8").splitlines():
        if ln.startswith("meshes:"):
            break
        if ln.strip() == "skeleton":
            in_skel = True
        elif in_skel and '"' in ln:
            skel_block.append(f'    <Element text="{ln.split(chr(34))[1]}" />')
    bones = "\n".join(skel_block)
    geo_xml = f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..GeometryInstance>
  <m_CookParams>
    <m_Values />
  </m_CookParams>
  <m_Version>
    <major>4</major>
    <minor>0</minor>
    <build>386</build>
    <revision>501</revision>
  </m_Version>
  <m_Meshes>
    <Element>
      <m_Name text="{mesh_name}" />
      <m_Groups>
        <Element>
          <m_Name text="{mat_prefix}_Main" />
          <m_nFirstPrim>0</m_nFirstPrim>
          <m_nPrims>{tris}</m_nPrims>
        </Element>
      </m_Groups>
      <m_nBoundBoneCount>1</m_nBoundBoneCount>
      <m_nPrimitiveCount>{tris}</m_nPrimitiveCount>
      <m_nVertexCount>{verts}</m_nVertexCount>
    </Element>
  </m_Meshes>
  <m_Bones>
{bones}
  </m_Bones>
  <m_ModelName text="Root" />
  <m_SourceFilePath text="" />
  <m_SourceObjectName text="Root" />
  <m_ImportedTime>0</m_ImportedTime>
  <m_ExportedTime>1326163264</m_ExportedTime>
  <m_ClassName text="Unit" />
  <m_DataFiles>
    <Element>
      <m_ID text="GR2" />
      <m_RelativePath text="{asset_name}.fgx" />
    </Element>
  </m_DataFiles>
  <m_Name text="{asset_name}" />
  <m_Description text="" />
  <m_Tags>
    <Element text="Unit" />
  </m_Tags>
</AssetObjects..GeometryInstance>
"""
    (SRC / "Geometries" / f"{asset_name}.geo").write_text(geo_xml, encoding="utf-8", newline="\n")

    # Reuse AircraftCarrier hover idle + GDR smooth locomotion/attacks + custom Dragon death plummet
    bindings = [
        ("BREATHING_A", "AircraftCarrier_IdleA"),
        ("BREATHING_COMBAT_A", "AircraftCarrier_IdleA"),
        ("ATTACK_A", "GDR_Attack_Inf"),
        ("DEATH_1", death_clip),
        ("DEATH_A", death_clip),
        ("RUN_COMBAT", "GDR_Combat_Walk_Forward"),
        ("RUN_A", "GDR_Walk_Forward"),
        ("SPAWN", "GDR_Idle_1"),
        ("DEFEND_A", "GDR_Def_Inf"),
        ("DODGE_A", "GDR_Combat_Idle1"),
        ("FORWARD_A", "GDR_Walk_Forward"),
        ("REACT_RANGED_A", "GDR_Combat_Idle1"),
        ("REACT_RANGED_B", "GDR_Combat_Idle1"),
        ("REACT_RANGED_C", "GDR_Combat_Idle1"),
        ("REACT_RANGED_D", "GDR_Combat_Idle1"),
        ("REACT_A", "GDR_Combat_Idle1"),
        ("TURN_R", "GDR_Combat_Walk_Turn_Right"),
        ("TURN_L", "GDR_Combat_Walk_Turn_Left"),
        ("RUN_COMBAT_STOP", "GDR_Combat_Idle1"),
        ("ATTACK_1", "GDR_Attack_Vehicle"),
        ("ATTACK_3", "GDR_Attack_City_2hands"),
        ("JUMP_IDLE", "GDR_Jump_Middle_Loop"),
        ("JUMP_START", "GDR_Jump_Start"),
        ("IDLE_COMBAT_A", "GDR_Combat_Idle1"),
        ("IDLE_COMBAT_B", "GDR_Combat_Idle1"),
        ("IDLE_COMBAT_C", "GDR_Combat_Idle1"),
        ("IDLE_COMBAT_D", "GDR_Combat_Idle1"),
        ("IDLE_A", "GDR_Idle_1"),
        ("IDLE_B", "GDR_Idle_2"),
        ("IDLE_C", "GDR_Idle_2"),
        ("IDLE_D", "GDR_Idle_1"),
        ("DEFEND_1", "GDR_Attack_AA"),
        ("JUMP_STOP", "GDR_Jump_End"),
        ("RUN_STOP", "GDR_Idle_1"),
        ("DEFEND_3", "GDR_Attack_Vehicle"),
        ("DEFEND_2", "GDR_Attack_Ships"),
        ("ATTACK_2", "GDR_Attack_Ships"),
    ]
    b_xml = "\n".join(f'          <Element>\n            <m_SlotName text="{s}" />\n            <m_AnimationName text="{a}" />\n          </Element>' for s, a in bindings)
    ast_xml = f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..AssetInstance>
  <m_BehaviorData>
    <m_behaviorDataSets>
      <m_animationBindings>
        <m_Bindings>
{b_xml}
        </m_Bindings>
      </m_animationBindings>
    </m_behaviorDataSets>
    <m_behaviorInstances />
    <m_dsgName text="potential_any_graph_with_jump" />
    <m_referenceGeometryNames />
  </m_BehaviorData>
  <m_GeometrySet>
    <m_ModelInstances>
      <Element>
        <m_Name text="Root" />
        <m_GeoName text="{asset_name}" />
        <m_GroupStates>
          <Element>
            <m_Values>
              <m_Values>
                <Element class="AssetObjects..ObjectValue">
                  <m_ObjectName text="{mat_prefix}_Main" />
                  <m_eObjectType>MATERIAL</m_eObjectType>
                  <m_ParamName text="Material" />
                </Element>
              </m_Values>
            </m_Values>
            <m_GroupName text="{mat_prefix}_Main" />
            <m_MeshName text="{mesh_name}" />
            <m_StateName text="Default" />
          </Element>
        </m_GroupStates>
      </Element>
    </m_ModelInstances>
  </m_GeometrySet>
  <m_SplineSet>
    <m_Splines />
  </m_SplineSet>
  <m_CookParams>
    <m_Values />
  </m_CookParams>
  <m_Version>
    <major>4</major>
    <minor>0</minor>
    <build>402</build>
    <revision>765</revision>
  </m_Version>
  <m_ParticleEffects />
  <m_Geometries />
  <m_Animations />
  <m_Materials />
  <m_ClassName text="Unit" />
  <m_DataFiles />
  <m_Name text="{asset_name}" />
  <m_Description text="" />
  <m_Tags>
    <Element text="Unit" />
  </m_Tags>
</AssetObjects..AssetInstance>
"""
    (SRC / "Assets" / f"{asset_name}.ast").write_text(ast_xml, encoding="utf-8", newline="\n")


def write_loyalty_lens_assets():
    # Materials
    for ast_n, mtl_n, tex_n, geo_n, m_inst, mesh_n in [
        ("Loyalty_Overlay_TsoDTL_Box", "Loyalty_Overlay_TSOD_TL_Material", "LOYALTY_OVERLAY_TSOD_TALRONDE", "HexModelGeo", "Hex", "Official_Hex 034"),
        ("Loyalty_Pressure_TsoDTL_Box", "Loyalty_Pressure_TSOD_TL_Material", "LOYALTY_PRESSURE_TSOD_TALRONDE", "PipModelGeo", "PipModel", "PipModel"),
    ]:
        mtl_xml = f"""<?xml version="1.0" encoding="UTF-8" ?>
<AssetObjects..MaterialInstance>
\t<m_CookParams>
\t\t<m_Values>
\t\t\t<Element class="AssetObjects..ObjectValue">
\t\t\t\t<m_ObjectName text="{tex_n}"/>
\t\t\t\t<m_eObjectType>TEXTURE</m_eObjectType>
\t\t\t\t<m_ParamName text="UILensOverlayTexture"/>
\t\t\t</Element>
\t\t\t<Element class="AssetObjects..ObjectValue">
\t\t\t\t<m_ObjectName text=""/>
\t\t\t\t<m_eObjectType>TEXTURE</m_eObjectType>
\t\t\t\t<m_ParamName text="TransitionLensTexture"/>
\t\t\t</Element>
\t\t</m_Values>
\t</m_CookParams>
\t<m_Version><major>1</major><minor>0</minor><build>0</build><revision>0</revision></m_Version>
\t<m_ClassName text="UILensMaterial"/>
\t<m_DataFiles/>
\t<m_Name text="{mtl_n}"/>
\t<m_Description text=""/>
\t<m_Tags/>
</AssetObjects..MaterialInstance>
"""
        (SRC / "Materials" / f"{mtl_n}.mtl").write_text(mtl_xml, encoding="utf-8", newline="\n")
        ast_xml = f"""<?xml version="1.0" encoding="UTF-8" ?>
<AssetObjects..AssetInstance>
\t<m_BehaviorData>
\t\t<m_behaviorDataSets>
\t\t\t<m_animationBindings><m_Bindings/></m_animationBindings>
\t\t\t<m_timelineBindings><m_Bindings/></m_timelineBindings>
\t\t\t<m_timelines><m_Timelines/></m_timelines>
\t\t\t<m_attachmentPoints><m_Points/></m_attachmentPoints>
\t\t\t<m_stateSet/>
\t\t</m_behaviorDataSets>
\t\t<m_behaviorInstances/>
\t\t<m_dsgName text=""/>
\t\t<m_referenceGeometryNames/>
\t</m_BehaviorData>
\t<m_GeometrySet>
\t\t<m_ModelInstances>
\t\t\t<Element>
\t\t\t\t<m_Name text="{m_inst}"/>
\t\t\t\t<m_GeoName text="{geo_n}"/>
\t\t\t\t<m_GroupStates>
\t\t\t\t\t<Element>
\t\t\t\t\t\t<m_Values>
\t\t\t\t\t\t\t<m_Values>
\t\t\t\t\t\t\t\t<Element class="AssetObjects..ObjectValue">
\t\t\t\t\t\t\t\t\t<m_ObjectName text="{mtl_n}"/>
\t\t\t\t\t\t\t\t\t<m_eObjectType>MATERIAL</m_eObjectType>
\t\t\t\t\t\t\t\t\t<m_ParamName text="LensMaterial"/>
\t\t\t\t\t\t\t\t</Element>
\t\t\t\t\t\t\t\t<Element class="AssetObjects..ObjectValue">
\t\t\t\t\t\t\t\t\t<m_ObjectName text=""/>
\t\t\t\t\t\t\t\t\t<m_eObjectType>MATERIAL</m_eObjectType>
\t\t\t\t\t\t\t\t\t<m_ParamName text="FOWMaterial"/>
\t\t\t\t\t\t\t\t</Element>
\t\t\t\t\t\t\t</m_Values>
\t\t\t\t\t\t</m_Values>
\t\t\t\t\t\t<m_GroupName text="09 - Default"/>
\t\t\t\t\t\t<m_MeshName text="{mesh_n}"/>
\t\t\t\t\t\t<m_StateName text="Default"/>
\t\t\t\t\t</Element>
\t\t\t\t</m_GroupStates>
\t\t\t</Element>
\t\t</m_ModelInstances>
\t</m_GeometrySet>
\t<m_SplineSet><m_Splines/></m_SplineSet>
\t<m_CookParams>
\t\t<m_Values>
\t\t\t<Element class="AssetObjects..Coord3DValue"><m_x>0.000000</m_x><m_y>0.000000</m_y><m_z>5.000000</m_z><m_ParamName text="Offset"/></Element>
\t\t\t<Element class="AssetObjects..RGBValue"><m_r>255.000000</m_r><m_g>255.000000</m_g><m_b>255.000000</m_b><m_ParamName text="Color"/></Element>
\t\t\t<Element class="AssetObjects..FloatValue"><m_fValue>1.000000</m_fValue><m_ParamName text="Alpha"/></Element>
\t\t\t<Element class="AssetObjects..Coord2DValue"><m_x>0.000000</m_x><m_y>0.000000</m_y><m_ParamName text="UVOffset"/></Element>
\t\t\t<Element class="AssetObjects..Coord2DValue"><m_x>1.000000</m_x><m_y>1.000000</m_y><m_ParamName text="UVScale"/></Element>
\t\t\t<Element class="AssetObjects..BoolValue"><m_bValue>false</m_bValue><m_ParamName text="RotateToAlign"/></Element>
\t\t\t<Element class="AssetObjects..BoolValue"><m_bValue>false</m_bValue><m_ParamName text="IsBillboard"/></Element>
\t\t\t<Element class="AssetObjects..StringValue"><m_Value text="FADE_LOOP"/><m_ParamName text="AnimType"/></Element>
\t\t\t<Element class="AssetObjects..FloatValue"><m_fValue>1.000000</m_fValue><m_ParamName text="AnimDuration"/></Element>
\t\t\t<Element class="AssetObjects..BoolValue"><m_bValue>true</m_bValue><m_ParamName text="AutoPlay"/></Element>
\t\t</m_Values>
\t</m_CookParams>
\t<m_Version><major>1</major><minor>0</minor><build>0</build><revision>0</revision></m_Version>
\t<m_ParticleEffects/><m_Geometries/><m_Animations/><m_Materials/>
\t<m_ClassName text="UILensAsset"/>
\t<m_DataFiles/>
\t<m_Name text="{ast_n}"/>
\t<m_Description text=""/>
\t<m_Tags/>
</AssetObjects..AssetInstance>
"""
        (SRC / "Assets" / f"{ast_n}.ast").write_text(ast_xml, encoding="utf-8", newline="\n")


def main():
    import json
    report = json.loads((EXPORT_CIV6 / "export-report.json").read_text(encoding="utf-8"))

    # 1. Pureblood Dragon FGX + PBR Textures + Death Anim
    bake_fgx(EXPORT_CIV6 / "talronde-dragon.cn6", SRC / "Geometries" / "TSOD_TalrondeDragon.fgx", "pureblood")
    bake_fgx(EXPORT_CIV6 / "melita-dragon.cn6", SRC / "Geometries" / "TSOD_MelitaDragon.fgx", "melita")
    bake_death_anim(SRC / "Animations" / "TSOD_TalrondeDragon_Death.fgx", SRC / "Animations" / "TSOD_TalrondeDragon_Death.anm", "TSOD_TalrondeDragon_Death")

    pack_dragon_textures("TalrondeDragon", tint_rgb=(1.0, 1.0, 1.0))
    pack_dragon_textures("MelitaDragon", tint_rgb=(0.68, 0.88, 1.25), shared="TalrondeDragon")

    m_p = report["pureblood"]["meta"]
    m_m = report["melita"]["meta"]
    write_geo_and_ast("TSOD_TalrondeDragon", "TalrondeDragon_Body", "TalrondeDragon", m_p["vertices"], m_p["triangles"], "TSOD_TalrondeDragon_Death")
    write_geo_and_ast("TSOD_MelitaDragon", "MelitaDragon_Body", "MelitaDragon", m_m["vertices"], m_m["triangles"], "TSOD_TalrondeDragon_Death")

    write_loyalty_lens_assets()

    # Write TsoDTL_Units.xlp & TsoDTL_UILensAsset.xlp
    import sys
    sys.path.insert(0, str(REPO / "tools"))
    import paths
    sys.path.insert(0, str(paths.suite() / "scripts" / "make"))
    import art_pipeline
    # TSOD_MelitaDragon joins the package with the Melita rows (#79)
    art_pipeline.write_xlp(SRC / "XLPs" / "TsoDTL_Units.xlp", "Unit", "units/tsod_talronde_dragon", ["TSOD_TalrondeDragon"])
    art_pipeline.write_xlp(SRC / "XLPs" / "TsoDTL_UILensAsset.xlp", "UILensAsset", "TsoDTL_UILensAsset", ["Loyalty_Overlay_TsoDTL_Box", "Loyalty_Pressure_TsoDTL_Box"])
    print("Packed Talronde Dragons & UILens assets cleanly!")


if __name__ == "__main__":
    main()
