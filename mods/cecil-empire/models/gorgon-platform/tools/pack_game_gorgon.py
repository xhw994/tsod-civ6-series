"""Build, verify & optionally cook/install the Civ6 Asset package for UNIT_TSOD_GORGON_PLATFORM.

Steps:
  1. Compile tools/gorgon_granny.cs -> game-v2/tool/gorgon_granny.exe
  2. Overwrite host-gdr.fgx with game-v2/civ6/gorgon-v2.cn6 -> convert to rigid GDR_Root layout -> readback verify
  3. Build custom hovering-crash Death clip TSOD_GorgonPlatform_Death.fgx & verify all bound clip deviations
  4. Downsample & convert calibrated 2K textures -> 1024 DDS + .tex + .mtl + .geo + .anm + .ast + .xlp
  5. Standalone AssetCooker verification (--cook) and mod src/ installation (--install)

Run:
  python -X utf8 tools/pack_game_gorgon.py --cook --install
"""
import argparse
import hashlib
import json
import math
import shutil
import struct
import subprocess
import sys
from pathlib import Path

from PIL import Image
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec
from tint_mask import make_tint_mask  # noqa: E402

sys.path.insert(0, str(spec.REPO / "tools"))
import paths  # noqa: E402

NAME = spec.ASSEMBLY_SPEC["asset_name"]       # TSOD_GorgonPlatform
CLIP = spec.ASSEMBLY_SPEC["death_clip_name"]  # TSOD_GorgonPlatform_Death
BONE = spec.ASSEMBLY_SPEC["host_bone"]        # GDR_Root
PKG = spec.ASSEMBLY_SPEC["blp_package"]       # units/tsod_gorgon_platform
SIZE = spec.CIV6_SPEC.get("texture_size", 1024)

CIV6_DIR = spec.EXPORT_DIR / "civ6"
DEATH_DIR = spec.EXPORT_DIR / "death"
TOOL_DIR = spec.EXPORT_DIR / "tool"
PANTRY_DIR = spec.EXPORT_DIR / "pantry"
COOKED_DIR = spec.EXPORT_DIR / "cooked"
SRC_MOD = spec.REPO / "mods" / "cecil-empire" / "src"

BIN_SRC = spec.TOOLCHAIN / "civnexus6" / "bin"
HOST_FGX = spec.TOOLCHAIN / "host" / "host-gdr.fgx"
HOST_CN6 = spec.TOOLCHAIN / "host" / "host-gdr.cn6"
TEXCONV = BIN_SRC / "texconv.exe"
CIVNEXUS = BIN_SRC / "CivNexus6.exe"


def run_cmd(cmd, cwd=None):
    r = subprocess.run([str(c) for c in cmd], capture_output=True, text=True, cwd=str(cwd) if cwd else None)
    if r.returncode != 0:
        raise RuntimeError(f"Command failed ({r.returncode}): {' '.join(str(c) for c in cmd)}\nSTDOUT:\n{r.stdout}\nSTDERR:\n{r.stderr}")
    return r.stdout


def qmul(q1, q2):
    x1, y1, z1, w1 = q1
    x2, y2, z2, w2 = q2
    return (
        w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2,
        w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
        w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2,
        w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2,
    )


def qnorm(q):
    n = math.sqrt(sum(c * c for c in q))
    return tuple(c / max(n, 1e-12) for c in q)


def euler_to_quat(rx, ry, rz):
    cx, sx = math.cos(rx * 0.5), math.sin(rx * 0.5)
    cy, sy = math.cos(ry * 0.5), math.sin(ry * 0.5)
    cz, sz = math.cos(rz * 0.5), math.sin(rz * 0.5)
    return qnorm((
        sx * cy * cz - cx * sy * sz,
        cx * sy * cz + sx * cy * sz,
        cx * cy * sz - sx * sy * cz,
        cx * cy * cz + sx * sy * sz,
    ))


def compile_granny_tool() -> Path:
    TOOL_DIR.mkdir(parents=True, exist_ok=True)
    for item in BIN_SRC.iterdir():
        if item.suffix.lower() in (".dll", ".txt"):
            shutil.copy2(item, TOOL_DIR / item.name)
    cfg = BIN_SRC / "CivNexus6.exe.config"
    exe = TOOL_DIR / "gorgon_granny.exe"
    if cfg.exists():
        shutil.copy2(cfg, TOOL_DIR / f"{exe.name}.config")
    cs_src = Path(__file__).resolve().parent / "gorgon_granny.cs"
    refs = [
        f"/reference:{TOOL_DIR / 'Firaxis.Granny.dll'}",
        f"/reference:{TOOL_DIR / 'Firaxis.Granny.Impl.dll'}",
        f"/reference:{TOOL_DIR / 'Firaxis.IO.dll'}",
        f"/reference:{TOOL_DIR / 'Firaxis.Utility.dll'}",
        f"/reference:{TOOL_DIR / 'Firaxis.Error.dll'}",
        f"/reference:{TOOL_DIR / 'Firaxis.Collections.dll'}",
        f"/reference:{TOOL_DIR / 'Firaxis.MathEx.dll'}",
        f"/reference:{TOOL_DIR / 'Firaxis.Reflection.dll'}",
    ]
    out = run_cmd([paths.csc(), "/nologo", "/platform:x64", "/unsafe", "/optimize+", f"/out:{exe}", *refs, cs_src])
    if out.strip():
        print(out.strip())
    return exe


def parse_cn6_for_verify(cn6_path: Path):
    lines = cn6_path.read_text(encoding="utf-8").splitlines()
    skel = []
    meshes = {}
    cur_mesh = None
    section = None
    for ln in lines:
        s = ln.strip()
        if not s or s.startswith("//"):
            continue
        if s == "skeleton":
            section = "skeleton"
            continue
        if s.startswith("meshes:"):
            section = "meshes"
            continue
        if s.startswith('mesh:"'):
            cur_mesh = s.split('"')[1]
            meshes[cur_mesh] = {"mats": [], "verts": [], "tris": []}
            continue
        if s in ("materials", "vertices", "triangles"):
            section = s
            continue
        if s == "end":
            break
        if section == "skeleton":
            skel.append(s)
        elif cur_mesh and section == "materials":
            meshes[cur_mesh]["mats"].append(s.strip('"'))
        elif cur_mesh and section == "vertices":
            meshes[cur_mesh]["verts"].append([float(x) for x in s.split()])
        elif cur_mesh and section == "triangles":
            meshes[cur_mesh]["tris"].append([int(x) for x in s.split()])
    return skel, meshes


def build_and_verify_fgx(granny_exe: Path) -> Path:
    src_cn6 = CIV6_DIR / "gorgon-v2.cn6"
    fgx_out = CIV6_DIR / f"{NAME}.fgx"
    shutil.copy2(HOST_FGX, fgx_out)
    log1 = run_cmd([CIVNEXUS, "overwrite", fgx_out, src_cn6])
    log2 = run_cmd([granny_exe, "rigid", HOST_FGX, fgx_out, BONE])

    rb_fgx = CIV6_DIR / "fgx-readback.fgx"
    shutil.copy2(fgx_out, rb_fgx)
    log3 = run_cmd([CIVNEXUS, "export", rb_fgx])
    (CIV6_DIR / "civnexus6.log").write_text(log1 + log2 + log3, encoding="utf-8")

    rb_cn6 = CIV6_DIR / "fgx-readback.cn6"
    assert rb_cn6.exists(), "CivNexus6 export did not produce fgx-readback.cn6"

    h_skel, _ = parse_cn6_for_verify(HOST_CN6)
    s_skel, s_meshes = parse_cn6_for_verify(src_cn6)
    r_skel, r_meshes = parse_cn6_for_verify(rb_cn6)
    assert r_skel == h_skel, "Readback skeleton does not match host!"
    assert list(r_meshes.keys()) == list(s_meshes.keys()), (list(r_meshes.keys()), list(s_meshes.keys()))

    verif = {
        "fgx_sha256": hashlib.sha256(fgx_out.read_bytes()).hexdigest(),
        "host_skeleton_identical": True,
        "bones": len(r_skel),
        "binding": f"{BONE} (single rigid bone binding)",
        "triangles": sum(len(m["tris"]) for m in r_meshes.values()),
        "meshes": {},
    }
    for mname in s_meshes:
        sv, rv = s_meshes[mname]["verts"], r_meshes[mname]["verts"]
        st, rt = s_meshes[mname]["tris"], r_meshes[mname]["tris"]
        assert len(sv) == len(rv) and len(st) == len(rt), (mname, len(sv), len(rv), len(st), len(rt))
        max_pos = max(abs(sv[i][k] - rv[i][k]) for i in range(len(sv)) for k in range(3))
        max_nrm = max(abs(sv[i][k] - rv[i][k]) for i in range(len(sv)) for k in range(3, 6))
        max_tan = max(abs(sv[i][k] - rv[i][k]) for i in range(len(sv)) for k in range(6, 9))
        max_uv = max(abs(sv[i][k] - rv[i][k]) for i in range(len(sv)) for k in range(12, 14))
        assert max_pos < 1e-3 and max_nrm < 1e-3 and max_uv < 1e-4, (mname, max_pos, max_nrm, max_uv)
        verif["meshes"][mname] = {
            "triangles": len(rt),
            "vertices": len(rv),
            "max_error": {"pos": round(max_pos, 7), "nrm": round(max_nrm, 7), "tan": round(max_tan, 7), "uv": round(max_uv, 7)},
        }
    (CIV6_DIR / "fgx-verification.json").write_text(json.dumps(verif, indent=2), encoding="utf-8")
    rb_fgx.unlink(missing_ok=True)
    print("FGX VERIFIED:", json.dumps(verif, indent=2))
    return fgx_out


def build_and_verify_death(granny_exe: Path, fgx_path: Path) -> Path:
    DEATH_DIR.mkdir(parents=True, exist_ok=True)
    sdk_assets = paths.civ6_sdk_assets()
    src_death = sdk_assets / "Civ6" / "DLC" / "Expansion2" / "pantry" / "Animations" / "GDR_Death.fgx"
    assert src_death.exists(), f"Missing {src_death}"

    q_rest = qnorm((0.4999999, 0.5000001, 0.5000001, -0.5000001))
    duration = 4.6666667
    steps = 140
    lines = []
    for i in range(steps + 1):
        t = duration * i / steps
        if t <= 0.35:
            # Anti-gravity core overload flicker: slight recoil lift & tremor
            u = t / 0.35
            dx = -4.0 * math.sin(u * math.pi)
            dy = 8.0 * math.sin(u * math.pi * 2.0)
            dz = 4.0 * math.sin(u * math.pi) - 6.0 * (u ** 2)
            rx, ry, rz = 0.08 * math.sin(u * math.pi * 2.0), -0.06 * u, 0.05 * u
        elif t <= 2.20:
            # Loss of lift: nose & port bank fall onto terrain over ~1.85s
            u = (t - 0.35) / 1.85
            e = u * u * (1.35 - 0.35 * u)
            dx = -4.0 - 14.0 * u
            dy = 24.0 * math.sin(u * math.pi * 0.65)
            dz = -6.0 - 94.0 * e
            rx, ry, rz = 0.04 - 0.24 * e, -0.06 + 0.32 * e, 0.05 + 0.28 * e
        elif t <= 2.85:
            # Ground impact bounce + settling
            u = (t - 2.20) / 0.65
            bounce = math.sin(u * math.pi) * (1.0 - u)
            dx = -18.0 + 4.0 * u
            dy = 22.0 + 6.0 * u
            dz = -100.0 + 9.0 * bounce - 6.0 * u
            rx, ry, rz = -0.20 + 0.06 * u, 0.26 - 0.06 * u, 0.33 + 0.04 * u
        else:
            # Final sunken tilted wreck rest
            u = (t - 2.85) / (duration - 2.85)
            s = 1.0 - (1.0 - u) ** 2
            dx = -14.0 + 2.0 * s
            dy = 28.0 + 4.0 * s
            dz = -106.0 - 4.0 * s
            rx, ry, rz = -0.14 - 0.02 * s, 0.20 - 0.02 * s, 0.37 + 0.02 * s

        q_cur = qmul(euler_to_quat(rx, ry, rz), q_rest)
        lines.append(f"{t:.7f} {dx:.7f} {dy:.7f} {dz:.7f} {q_cur[0]:.7f} {q_cur[1]:.7f} {q_cur[2]:.7f} {q_cur[3]:.7f}")

    keys_txt = DEATH_DIR / "death-keys.txt"
    keys_txt.write_text("\n".join(lines) + "\n", encoding="utf-8")
    out_death = DEATH_DIR / f"{CLIP}.fgx"
    run_cmd([granny_exe, "death", src_death, keys_txt, out_death, CLIP])

    # Collect SDK animations referenced by AST and sample bone trajectories
    sdk_anim_dirs = [
        sdk_assets / "Civ6" / "pantry" / "Animations",
        sdk_assets / "Civ6" / "DLC" / "Expansion2" / "pantry" / "Animations",
    ]
    ref_clips = [out_death]
    for anim_name in [
        "AircraftCarrier_IdleA", "GDR_Idle_1", "GDR_Idle_2", "GDR_Walk_Forward",
        "GDR_Combat_Idle1", "GDR_Combat_Walk_Forward", "GDR_Combat_Walk_Turn_Right", "GDR_Combat_Walk_Turn_Left",
        "GDR_Def_Inf", "GDR_Jump_Start", "GDR_Jump_Middle_Loop", "GDR_Jump_End",
        "GDR_Attack_Inf", "GDR_Attack_Vehicle", "GDR_Attack_City_2hands", "GDR_Attack_AA", "GDR_Attack_Ships",
    ]:
        for d in sdk_anim_dirs:
            cand = d / f"{anim_name}.fgx"
            if cand.exists():
                ref_clips.append(cand)
                break

    sample_json = DEATH_DIR / "bone-samples.json"
    run_cmd([granny_exe, "sample", fgx_path, sample_json, BONE, "0.2", *ref_clips])
    samples = json.loads(sample_json.read_text(encoding="utf-8"))

    # Compute lowest mesh vertex height across death clip frames
    _, cn6_meshes = parse_cn6_for_verify(CIV6_DIR / "gorgon-v2.cn6")
    pts = np.array([[v[0], v[1], v[2], 1.0] for m in cn6_meshes.values() for v in m["verts"]], dtype=np.float64)

    def mat_colmajor_to_np(m16):
        return np.array(m16, dtype=np.float64).reshape(4, 4)

    ident = np.eye(4)
    deviations = {}
    lowest_by_t = []
    for cname, cinfo in samples["clips"].items():
        if cname == CLIP:
            for fr in cinfo["frames"]:
                t_val = fr[0]
                mat = mat_colmajor_to_np(fr[1:])
                z_vals = (pts @ mat)[:, 2]
                lowest_by_t.append([round(t_val, 2), round(float(z_vals.min()), 2)])
        else:
            max_dev = max(float(np.abs(mat_colmajor_to_np(fr[1:]) - ident).max()) for fr in cinfo["frames"])
            deviations[cname] = round(max_dev, 6)
            assert max_dev < 1e-3, f"Non-death clip {cname} moved rigid bone {BONE} by {max_dev}!"

    assert lowest_by_t[0][1] >= 90.0 and lowest_by_t[-1][1] <= 0.0, f"Unexpected death drop curve: {lowest_by_t[:3]} .. {lowest_by_t[-3:]}"
    d_verif = {
        "bone": BONE,
        "duration": round(samples["clips"][CLIP]["duration"], 4),
        "keys": len(lines),
        "other_clips_max_deviation_from_rest": deviations,
        "lowest_point_height_by_time": lowest_by_t,
    }
    (DEATH_DIR / "death-verification.json").write_text(json.dumps(d_verif, indent=2), encoding="utf-8")
    print("DEATH VERIFIED:", json.dumps({"start_z": lowest_by_t[0], "end_z": lowest_by_t[-1], "clips_checked": len(deviations)}, indent=2))
    return out_death


def make_tex_xml(name: str, w: int, h: int, mips: int, cls: str, pixfmt: str, filt: str, gamma: str) -> str:
    return f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..TextureInstance>
  <m_ExportSettings>
    <ePixelformat>{pixfmt}</ePixelformat>
    <eFilterType>{filt}</eFilterType>
    <bUseMips>true</bUseMips>
    <iNumManualMips>0</iNumManualMips>
    <bCompleteMipChain>true</bCompleteMipChain>
    <fValueClampMin>0.000000</fValueClampMin>
    <fValueClampMax>1.000000</fValueClampMax>
    <fSupportScale>{'0.500000' if cls == 'Generic_BaseColor' else '1.000000'}</fSupportScale>
    <fGammaIn>{gamma}</fGammaIn>
    <fGammaOut>{gamma}</fGammaOut>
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
  <m_ClassName text="{cls}" />
  <m_DataFiles>
    <Element>
      <m_ID text="DDS" />
      <m_RelativePath text="{name}.dds" />
    </Element>
  </m_DataFiles>
  <m_Name text="{name}" />
  <m_Description text="" />
  <m_Tags />
</AssetObjects..TextureInstance>
"""


def make_mtl_xml(mat_name: str, prefix: str, ao_name: str, tint_name: str) -> str:
    return f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..MaterialInstance>
  <m_CookParams>
    <m_Values>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{prefix}_BaseColor" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="BaseColor" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{prefix}_Normal" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Normal" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{ao_name}" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="AO" />
      </Element>
      <Element class="AssetObjects..BoolValue">
        <m_bValue>false</m_bValue>
        <m_ParamName text="Seperate_AO_UV" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{prefix}_Metalness" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Metalness" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{tint_name}" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="TintMask" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{prefix}_Gloss" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Gloss" />
      </Element>
      <Element class="AssetObjects..BoolValue">
        <m_bValue>false</m_bValue>
        <m_ParamName text="Translucency" />
      </Element>
      <Element class="AssetObjects..ObjectValue">
        <m_ObjectName text="{prefix}_Emissive" />
        <m_eObjectType>TEXTURE</m_eObjectType>
        <m_ParamName text="Emissive" />
      </Element>
      <Element class="AssetObjects..FloatValue">
        <m_fValue>2.500000</m_fValue>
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
  <m_Name text="{mat_name}" />
  <m_Description text="" />
  <m_Tags />
</AssetObjects..MaterialInstance>
"""


def make_geo_xml(name: str, meshes: dict, skel: list) -> str:
    mesh_xml = []
    for mname, info in meshes.items():
        n_tris = len(info["tris"])
        n_verts = len(info["verts"])
        grp_name = info["mats"][0]
        mesh_xml.append(f"""    <Element>
      <m_Name text="{mname}" />
      <m_Groups>
        <Element>
          <m_Name text="{grp_name}" />
          <m_nFirstPrim>0</m_nFirstPrim>
          <m_nPrims>{n_tris}</m_nPrims>
        </Element>
      </m_Groups>
      <m_nBoundBoneCount>1</m_nBoundBoneCount>
      <m_nPrimitiveCount>{n_tris}</m_nPrimitiveCount>
      <m_nVertexCount>{n_verts}</m_nVertexCount>
    </Element>""")
    bones_xml = "\n".join(f'    <Element text="{ln.split()[1].strip(chr(34))}" />' for ln in skel)
    return f"""<?xml version='1.0' encoding='UTF-8'?>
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
{chr(10).join(mesh_xml)}
  </m_Meshes>
  <m_Bones>
{bones_xml}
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
      <m_RelativePath text="{name}.fgx" />
    </Element>
  </m_DataFiles>
  <m_Name text="{name}" />
  <m_Description text="" />
  <m_Tags>
    <Element text="Unit" />
  </m_Tags>
</AssetObjects..GeometryInstance>
"""


def make_anm_xml(clip: str) -> str:
    return f"""<?xml version='1.0' encoding='UTF-8'?>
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
  <m_fDuration>4.666667</m_fDuration>
  <m_SourceFilePath text="" />
  <m_SourceObjectName text="{clip}" />
  <m_ImportedTime>0</m_ImportedTime>
  <m_ExportedTime>4137160573</m_ExportedTime>
  <m_ClassName text="Unit" />
  <m_DataFiles>
    <Element>
      <m_ID text="GR2" />
      <m_RelativePath text="{clip}.fgx" />
    </Element>
  </m_DataFiles>
  <m_Name text="{clip}" />
  <m_Description text="" />
  <m_Tags>
    <Element text="Unit" />
  </m_Tags>
</AssetObjects..AnimationInstance>
"""


def make_ast_xml(name: str, clip: str, groups=(("Gorgon_Hull", "Gorgon_Main"), ("Gorgon_Swarm", "Gorgon_DragonRider"))) -> str:
    bindings = [
        ("BREATHING_A", "AircraftCarrier_IdleA"),
        ("BREATHING_COMBAT_A", "AircraftCarrier_IdleA"),
        ("ATTACK_A", "GDR_Attack_Inf"),
        ("DEATH_1", clip),
        ("DEATH_A", clip),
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
    bind_xml = "\n".join(
        f'          <Element>\n            <m_SlotName text="{slot}" />\n            <m_AnimationName text="{anim}" />\n          </Element>'
        for slot, anim in bindings
    )
    groups_xml = "\n".join(
        f"""          <Element>
            <m_Values>
              <m_Values>
                <Element class="AssetObjects..ObjectValue">
                  <m_ObjectName text="{mat_name}" />
                  <m_eObjectType>MATERIAL</m_eObjectType>
                  <m_ParamName text="Material" />
                </Element>
              </m_Values>
            </m_Values>
            <m_GroupName text="{mat_name}" />
            <m_MeshName text="{mesh_name}" />
            <m_StateName text="Default" />
          </Element>"""
        for mesh_name, mat_name in groups
    )
    return f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..AssetInstance>
  <m_BehaviorData>
    <m_behaviorDataSets>
      <m_animationBindings>
        <m_Bindings>
{bind_xml}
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
        <m_GeoName text="{name}" />
        <m_GroupStates>
{groups_xml}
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
  <m_Name text="{name}" />
  <m_Description text="" />
  <m_Tags>
    <Element text="Unit" />
  </m_Tags>
</AssetObjects..AssetInstance>
"""


def make_xlp_xml(names, pkg: str) -> str:
    entries = "\n".join(f"""    <Element>
      <m_EntryID text="{n}" />
      <m_ObjectName text="{n}" />
    </Element>""" for n in names)
    return f"""<?xml version='1.0' encoding='UTF-8'?>
<AssetObjects..XLP>
  <m_Version>
    <major>4</major>
    <minor>0</minor>
    <build>394</build>
    <revision>347</revision>
  </m_Version>
  <m_ClassName text="Unit" />
  <m_PackageName text="{pkg}" />
  <m_Entries>
{entries}
  </m_Entries>
  <m_AllowedPlatforms>
    <Element>WINDOWS</Element>
    <Element>LINUX</Element>
    <Element>MACOS</Element>
    <Element>IOS</Element>
  </m_AllowedPlatforms>
</AssetObjects..XLP>
"""


def write_uncompressed_dds(im: Image.Image, out_dds: Path, dxgi_fmt: str):
    """Write legacy uncompressed mipmapped DDS matching StarTemple/Civ6 AssetCooker byte-for-byte (no external debug DLLs)."""
    w, h = im.size
    assert w == h and (w & (w - 1)) == 0, (w, h)
    mips = int(math.log2(w)) + 1
    if dxgi_fmt == "R8_UNORM":
        pf_flags, bpp_bits, rm, gm, bm, am = 64, 8, 255, 0, 0, 0
        base = im.convert("L")
    else:
        pf_flags, bpp_bits, rm, gm, bm, am = 65, 32, 0xFF, 0xFF00, 0xFF0000, 0xFF000000
        base = im.convert("RGBA")

    hdr = struct.pack(
        "<I7I11I8I5I",
        0x20534444,           # "DDS "
        124, 135175, h, w, 0, 1, mips,
        *([0] * 11),
        32, pf_flags, 0, bpp_bits, rm, gm, bm, am,
        0x401008, 0, 0, 0, 0,
    )
    chunks = [hdr]
    cur = base
    for k in range(mips):
        sz = max(1, w >> k)
        lvl = cur if k == 0 else cur.resize((sz, sz), Image.Resampling.BOX)
        chunks.append(lvl.tobytes())
    out_dds.write_bytes(b"".join(chunks))


def convert_png_to_dds(src_png: Path, out_dds: Path, size: int, dxgi_fmt: str, invert=False):
    if dxgi_fmt == "R8_UNORM":
        im = Image.open(src_png).convert("L").resize((size, size), Image.Resampling.LANCZOS)
        if invert:
            im = Image.fromarray(255 - np.asarray(im, dtype=np.uint8), mode="L")
    else:
        im = Image.open(src_png).convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
    write_uncompressed_dds(im, out_dds, dxgi_fmt)


def stage_pantry(fgx_path: Path, death_fgx: Path):
    for sub in ("Textures", "Materials", "Geometries", "Animations", "Assets", "XLPs", "ArtDefs"):
        (PANTRY_DIR / sub).mkdir(parents=True, exist_ok=True)

    tex_pantry = PANTRY_DIR / "Textures"
    mips_main = int(math.log2(SIZE)) + 1

    # Write flat 16x16 AO cleanly
    for flat_name, val, cls in [("GorgonPlatform_AO", 255, "Generic_AO")]:
        write_uncompressed_dds(Image.new("L", (16, 16), val), tex_pantry / f"{flat_name}.dds", "R8_UNORM")
        (tex_pantry / f"{flat_name}.tex").write_text(make_tex_xml(flat_name, 16, 16, 5, cls, "PF_R8_UNORM", "FT_GAUSSIAN", "1.000000"), encoding="utf-8")

    # Convert both 2K calibrated groups -> 1024 Civ6 DDS + .tex
    for prefix in ("Gorgon_Main", "Gorgon_DragonRider"):
        specs = [
            ("BaseColor", "BaseColor", False, "Generic_BaseColor", "R8G8B8A8_UNORM", "PF_R8G8B8A8_UNORM", "FT_KAISER", "2.200000"),
            ("Normal", "Normal", False, "Generic_Normal", "R8G8B8A8_UNORM", "PF_R8G8B8A8_UNORM", "FT_GAUSSIAN", "1.000000"),
            ("Emission", "Emissive", False, "Generic_Emissive", "R8G8B8A8_UNORM", "PF_R8G8B8A8_UNORM", "FT_GAUSSIAN", "2.200000"),
            ("Metallic", "Metalness", False, "Generic_Metalness", "R8_UNORM", "PF_R8_UNORM", "FT_BOX", "1.000000"),
            ("Roughness", "Gloss", True, "Generic_Gloss", "R8_UNORM", "PF_R8_UNORM", "FT_GAUSSIAN", "1.000000"),
        ]
        for src_suf, dst_suf, inv, cls, texconv_fmt, tex_fmt, filt, gamma in specs:
            src_png = spec.TEX_DIR / f"{prefix}_{src_suf}.png"
            out_name = f"{prefix}_{dst_suf}"
            convert_png_to_dds(src_png, tex_pantry / f"{out_name}.dds", SIZE, texconv_fmt, invert=inv)
            (tex_pantry / f"{out_name}.tex").write_text(
                make_tex_xml(out_name, SIZE, SIZE, mips_main, cls, tex_fmt, filt, gamma),
                encoding="utf-8",
            )
        tint_name = f"{prefix}_TintMask"
        with Image.open(tex_pantry / f"{prefix}_BaseColor.dds") as base_color:
            write_uncompressed_dds(make_tint_mask(base_color), tex_pantry / f"{tint_name}.dds", "R8_UNORM")
        (tex_pantry / f"{tint_name}.tex").write_text(
            make_tex_xml(tint_name, SIZE, SIZE, mips_main, "Generic_TintMask", "PF_R8_UNORM", "FT_GAUSSIAN", "1.000000"),
            encoding="utf-8",
        )
        (PANTRY_DIR / "Materials" / f"{prefix}.mtl").write_text(
            make_mtl_xml(prefix, prefix, "GorgonPlatform_AO", tint_name),
            encoding="utf-8",
        )

    shutil.copy2(fgx_path, PANTRY_DIR / "Geometries" / f"{NAME}.fgx")
    skel, meshes = parse_cn6_for_verify(CIV6_DIR / "gorgon-v2.cn6")
    (PANTRY_DIR / "Geometries" / f"{NAME}.geo").write_text(make_geo_xml(NAME, meshes, skel), encoding="utf-8")

    shutil.copy2(death_fgx, PANTRY_DIR / "Animations" / f"{CLIP}.fgx")
    (PANTRY_DIR / "Animations" / f"{CLIP}.anm").write_text(make_anm_xml(CLIP), encoding="utf-8")

    (PANTRY_DIR / "Assets" / f"{NAME}.ast").write_text(make_ast_xml(NAME, CLIP), encoding="utf-8")
    (PANTRY_DIR / "XLPs" / f"{NAME}.xlp").write_text(make_xlp_xml([NAME], PKG), encoding="utf-8")
    if (SRC_MOD / "ArtDefs" / "Units.artdef").exists():
        shutil.copy2(SRC_MOD / "ArtDefs" / "Units.artdef", PANTRY_DIR / "ArtDefs" / "Units.artdef")

    shutil.rmtree(CIV6_DIR / "tmp_tex", ignore_errors=True)
    print("PANTRY STAGED ->", PANTRY_DIR)


def cook_standalone():
    COOKED_DIR.mkdir(parents=True, exist_ok=True)
    sdk_dir = paths.civ6_sdk_dir()
    sdk_assets = paths.civ6_sdk_assets()
    cooker = sdk_dir / "AssetModTools" / "Cooker" / "Civ6AssetCooker_FinalRelease.exe"
    cooker_cfg = cooker.parent / "Civ6.cfg"
    assert cooker.exists(), f"Missing {cooker}"

    pantry_args = [
        "--pantry", str(PANTRY_DIR),
        "--pantry", str(sdk_assets / "Civ6" / "pantry"),
        "--pantry", str(sdk_assets / "Civ6" / "DLC" / "Shared" / "pantry"),
        "--pantry", str(sdk_assets / "Civ6" / "DLC" / "Expansion1" / "pantry"),
        "--pantry", str(sdk_assets / "Civ6" / "DLC" / "Expansion2" / "pantry"),
    ]
    xlp_path = PANTRY_DIR / "XLPs" / f"{NAME}.xlp"
    artdef_path = PANTRY_DIR / "ArtDefs" / "Units.artdef"
    report = {}

    for plat in ("Windows", "MacOS"):
        stewpot = COOKED_DIR / "Platforms" / plat / "BLPs"
        stewpot.mkdir(parents=True, exist_ok=True)
        cmd = [
            cooker, "--absolute_paths", "--no_mt", "--mode", "XLP", "--platform", plat,
            "--shaders", str(cooker.parent), *pantry_args,
            "--stewpot", str(stewpot), "--config", str(cooker_cfg), str(xlp_path),
        ]
        log = run_cmd(cmd)
        (COOKED_DIR / f"cook-{plat}.log").write_text(log, encoding="utf-8")
        blp = stewpot / f"{PKG}.blp"
        assert blp.exists() and blp.stat().st_size > 1024, f"Missing/empty BLP {blp}"
        shared = sorted(p.relative_to(stewpot).as_posix() for p in (stewpot / "SHARED_DATA").glob("*") if p.is_file())
        gorgon_shared = [s for s in shared if "Gorgon" in s or NAME in s or CLIP in s]
        report[plat] = {"exit": 0, "blp_bytes": blp.stat().st_size, "shared_files": len(shared), "gorgon_shared": gorgon_shared}

    if artdef_path.exists():
        banquet = COOKED_DIR / "ArtDefs"
        banquet.mkdir(parents=True, exist_ok=True)
        cmd = [
            cooker, "--absolute_paths", "--no_mt", "--mode", "ArtDef", "--platform", "Windows",
            "--shaders", str(cooker.parent), *pantry_args,
            "--banquet_hall", str(banquet), "--config", str(cooker_cfg), str(artdef_path),
        ]
        log = run_cmd(cmd)
        (COOKED_DIR / "cook-ArtDef.log").write_text(log, encoding="utf-8")
        report["ArtDef"] = {"exit": 0}

    (COOKED_DIR / "cook-report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print("STANDALONE COOK VERIFIED:", json.dumps(report, indent=2))


def install_to_mod_src():
    for sub in ("Animations", "Assets", "Geometries", "Materials", "Textures", "XLPs"):
        dst_dir = SRC_MOD / sub
        dst_dir.mkdir(parents=True, exist_ok=True)
        for src_file in (PANTRY_DIR / sub).glob("*"):
            if src_file.is_file():
                shutil.copy2(src_file, dst_dir / src_file.name)
    print("INSTALLED PANTRY ASSETS TO ->", SRC_MOD)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cook", action="store_true")
    ap.add_argument("--install", action="store_true")
    args = ap.parse_args()

    granny_exe = compile_granny_tool()
    fgx_path = build_and_verify_fgx(granny_exe)
    death_fgx = build_and_verify_death(granny_exe, fgx_path)
    stage_pantry(fgx_path, death_fgx)
    if args.install:
        install_to_mod_src()
    if args.cook:
        cook_standalone()


if __name__ == "__main__":
    main()
