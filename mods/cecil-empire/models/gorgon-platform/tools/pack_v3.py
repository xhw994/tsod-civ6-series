"""Package the v3 platform: FGX per part, textures, materials, assets, XLP; then verify by read-back and a standalone cook.

The platform asset carries one attachment point per module. Units.artdef shows each point for its module ability, the way
UNIT_GIANT_DEATH_ROBOT and UNIT_LAHORE_NIHANG do. The death clip of the earlier model moves the same bone and is reused.
--hover adds a slow bob to the idle and move slots; platform and modules share the clip and stay together.
Run: python -X utf8 tools/pack_v3.py [--hover] [--cook] [--install <mod src folder>]
"""
import argparse
import json
import math
import re
import shutil
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack_game_gorgon as kit  # noqa: E402
import paint_v3  # noqa: E402
import spec  # noqa: E402

OUT = spec.ROOT / "game-v3"
GEO, PANTRY, COOKED = OUT / "civ6", OUT / "pantry", OUT / "cooked"
TEX = spec.TEX_DIR / "v3"
CLIP, BONE, PKG, XLP = kit.CLIP, kit.BONE, kit.PKG, kit.NAME
PARTS = {                                       # asset: (mesh and material, baked texture set)
    "TSOD_GorgonPlatform": ("Gorgon_Base", "base"),
    "TSOD_GorgonCombat": ("Gorgon_Combat", "combat"),
    "TSOD_GorgonSupport": ("Gorgon_Support", "support"),
    "TSOD_GorgonCargo": ("Gorgon_Cargo", "cargo"),
}
HOVER = "TSOD_GorgonPlatform_Hover"
HOVER_TIME = 4.6666667                          # length of GDR_Death, the clip it is written into
HOVER_SLOTS = ("IDLE_A", "IDLE_B", "IDLE_C", "IDLE_D", "IDLE_COMBAT_A", "IDLE_COMBAT_B", "IDLE_COMBAT_C", "IDLE_COMBAT_D",
               "RUN_A", "RUN_COMBAT", "RUN_STOP", "RUN_COMBAT_STOP", "FORWARD_A")
POINTS = ("TSOD_GORGON_COMBAT", "TSOD_GORGON_SUPPORT", "TSOD_GORGON_CARGO")
PAINT = ((0.55, 0.42), (0.50, 0.40))            # metallic, roughness of Steel and SteelLight in build_v3_base.PALETTE
MAPS = (                                        # baked map, game map, invert, class, format, filter, gamma, size
    ("BaseColor", "BaseColor", False, "Generic_BaseColor", "R8G8B8A8_UNORM", "FT_KAISER", "2.200000", 1024),
    ("Normal", "Normal", False, "Generic_Normal", "R8G8B8A8_UNORM", "FT_GAUSSIAN", "1.000000", 1024),
    ("Emission", "Emissive", False, "Generic_Emissive", "R8G8B8A8_UNORM", "FT_GAUSSIAN", "2.200000", 512),
    ("Metallic", "Metalness", False, "Generic_Metalness", "R8_UNORM", "FT_BOX", "1.000000", 512),
    ("Roughness", "Gloss", True, "Generic_Gloss", "R8_UNORM", "FT_GAUSSIAN", "1.000000", 512),
    ("AO", "AO", False, "Generic_AO", "R8_UNORM", "FT_GAUSSIAN", "1.000000", 512),
)


def build_fgx(tool, asset, mesh):
    """Overwrite the host geometry, bind it rigidly, read it back and compare."""
    src, out, back = GEO / f"{mesh}.cn6", GEO / f"{asset}.fgx", GEO / f"{asset}-readback.fgx"
    shutil.copy2(kit.HOST_FGX, out)
    kit.run_cmd([kit.CIVNEXUS, "overwrite", out, src])
    kit.run_cmd([tool, "rigid", kit.HOST_FGX, out, BONE])
    shutil.copy2(out, back)
    kit.run_cmd([kit.CIVNEXUS, "export", back])
    host, _ = kit.parse_cn6_for_verify(kit.HOST_CN6)
    _, want = kit.parse_cn6_for_verify(src)
    skeleton, got = kit.parse_cn6_for_verify(back.with_suffix(".cn6"))
    assert skeleton == host and list(got) == list(want), (asset, list(got))
    a, b = np.array(want[mesh]["verts"]), np.array(got[mesh]["verts"])
    assert a.shape == b.shape and len(want[mesh]["tris"]) == len(got[mesh]["tris"]), asset
    off = {k: float(np.abs(a[:, s] - b[:, s]).max()) for k, s in (("pos", slice(0, 3)), ("nrm", slice(3, 6)), ("uv", slice(12, 14)))}
    assert off["pos"] < 1e-3 and off["nrm"] < 1e-3 and off["uv"] < 1e-4, (asset, off)
    back.unlink()
    print("FGX", asset, len(got[mesh]["tris"]), "tris", len(b), "verts", {k: f"{v:.1e}" for k, v in off.items()})
    return skeleton, want


def tint_mask(part, size=512):
    """255 on painted steel. On the platform only the armour rim and clamps are painted, the deck stays bare."""
    metal, rough = (np.asarray(Image.open(TEX / f"{part}_{t}.png").convert("L"), dtype=float) / 255 for t in ("Metallic", "Roughness"))
    on = np.zeros(metal.shape, bool)
    for m, r in PAINT:
        on |= (abs(metal - m) < 0.012) & (abs(rough - r) < 0.012)
    if part == "base":
        rim = Image.new("L", metal.shape[::-1], 0)
        d, (h, w) = ImageDraw.Draw(rim), metal.shape
        for tri in json.loads((GEO / "tint-rim-uv.json").read_text()):
            d.polygon([(u * w, (1 - v) * h) for u, v in tri], fill=255)
        on &= np.asarray(rim.filter(ImageFilter.MaxFilter(5))) > 0
    print("TINT", part, f"{on.mean():.1%}")
    return Image.fromarray((on * 255).astype(np.uint8)).resize((size, size), Image.Resampling.BOX)


def textures(mesh, part):
    folder = PANTRY / "Textures"

    def put(im, name, cls, fmt, filt, gamma):
        kit.write_uncompressed_dds(im, folder / f"{name}.dds", fmt)
        w = im.size[0]
        (folder / f"{name}.tex").write_text(kit.make_tex_xml(name, w, w, int(math.log2(w)) + 1, cls, "PF_" + fmt, filt, gamma), encoding="utf-8")
    mask = tint_mask(part)
    maps = {src: Image.open(TEX / f"{part}_{src}.png").convert("L" if fmt == "R8_UNORM" else "RGB") for src, _, _, _, fmt, *_ in MAPS}
    maps["BaseColor"], maps["Metallic"] = paint_v3.grade_images(maps["BaseColor"], maps["Metallic"], mask)
    for src, dst, invert, cls, fmt, filt, gamma, size in MAPS:
        im = maps[src].resize((size, size), Image.Resampling.LANCZOS)
        put(im.point(lambda v: 255 - v) if invert else im, f"{mesh}_{dst}", cls, fmt, filt, gamma)
    put(mask, f"{mesh}_TintMask", "Generic_TintMask", "R8_UNORM", "FT_GAUSSIAN", "1.000000")
    (PANTRY / "Materials" / f"{mesh}.mtl").write_text(kit.make_mtl_xml(mesh, mesh, f"{mesh}_AO", f"{mesh}_TintMask"), encoding="utf-8")


def attachment_points():
    zero = "".join(f"\n              <{a}>0.000000</{a}>" for a in "xyz")
    points = "".join(f"""
          <Element>
            <m_CookParams>
              <m_Values />
            </m_CookParams>
            <m_position>{zero}
            </m_position>
            <m_orientation>{zero}
            </m_orientation>
            <m_Name text="{p}" />
            <m_BoneName text="Root" />
            <m_ModelInstanceName text="Root" />
            <m_scale>1.000000</m_scale>
          </Element>""" for p in POINTS)
    return f"      <m_attachmentPoints>\n        <m_Points>{points}\n        </m_Points>\n      </m_attachmentPoints>\n"


def hover_clip(tool):
    """One closed loop on the same bone as the death clip: 10 host units up and down, about one degree of sway."""
    rest, keys = kit.qnorm((0.5, 0.5, 0.5, -0.5)), []
    for i in range(141):
        w = math.tau * i / 140
        q = kit.qmul(kit.euler_to_quat(math.radians(1.0) * math.sin(w + 1.0), math.radians(0.8) * math.sin(w + 2.4), 0.0), rest)
        keys.append(" ".join(f"{v:.7f}" for v in (HOVER_TIME * i / 140, 0.0, 0.0, 10.0 * math.sin(w), *q)))
    txt, out = GEO / "hover-keys.txt", PANTRY / "Animations" / f"{HOVER}.fgx"
    txt.write_text("\n".join(keys) + "\n", encoding="utf-8")
    source = kit.paths.civ6_sdk_assets() / "Civ6" / "DLC" / "Expansion2" / "pantry" / "Animations" / "GDR_Death.fgx"
    print(kit.run_cmd([tool, "death", source, txt, out, HOVER]))
    (PANTRY / "Animations" / f"{HOVER}.anm").write_text(kit.make_anm_xml(HOVER), encoding="utf-8")


def asset_xml(asset, mesh, hover=False):
    xml = kit.make_ast_xml(asset, CLIP, [(mesh, mesh)])
    for slot in HOVER_SLOTS if hover else ():
        xml, n = re.subn(rf'(<m_SlotName text="{slot}" />\s*<m_AnimationName text=")[^"]*', rf"\g<1>{HOVER}", xml)
        assert n == 1, slot
    if asset == XLP:
        mark = "    </m_behaviorDataSets>\n"
        assert xml.count(mark) == 1
        xml = xml.replace(mark, attachment_points() + mark)
    return xml


def cook():
    sdk, assets = kit.paths.civ6_sdk_dir(), kit.paths.civ6_sdk_assets()
    cooker = sdk / "AssetModTools" / "Cooker" / "Civ6AssetCooker_FinalRelease.exe"
    pantries = [PANTRY, assets / "Civ6" / "pantry"] + [assets / "Civ6" / "DLC" / d / "pantry" for d in ("Shared", "Expansion1", "Expansion2")]

    def one(platform):
        out = COOKED / platform
        shutil.rmtree(out, ignore_errors=True)
        out.mkdir(parents=True)
        log = kit.run_cmd([cooker, "--absolute_paths", "--no_mt", "--mode", "XLP", "--platform", platform, "--shaders", cooker.parent,
                           *[a for p in pantries for a in ("--pantry", p)], "--stewpot", out, "--config", cooker.parent / "Civ6.cfg", PANTRY / "XLPs" / f"{XLP}.xlp"])
        (COOKED / f"cook-{platform}.log").write_text(log, encoding="utf-8")
        blp = out / f"{PKG}.blp"
        assert blp.stat().st_size > 1024
        bad = [ln for ln in log.splitlines() if "error" in ln.lower() and "0 error" not in ln.lower()]
        return f"COOK {platform} {blp.stat().st_size} bytes, shared {sum(f.stat().st_size for f in out.rglob('*') if f.is_file()) >> 20} MB, errors {bad[:5]}"
    with ThreadPoolExecutor(2) as pool:
        print(*pool.map(one, ("Windows", "MacOS")), sep="\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--hover", action="store_true")
    ap.add_argument("--cook", action="store_true")
    ap.add_argument("--install", type=Path)
    args = ap.parse_args()
    shutil.rmtree(PANTRY, ignore_errors=True)
    for sub in ("Textures", "Materials", "Geometries", "Animations", "Assets", "XLPs"):
        (PANTRY / sub).mkdir(parents=True)
    tool = kit.compile_granny_tool()
    for asset, (mesh, part) in PARTS.items():
        skeleton, meshes = build_fgx(tool, asset, mesh)
        shutil.copy2(GEO / f"{asset}.fgx", PANTRY / "Geometries")
        (PANTRY / "Geometries" / f"{asset}.geo").write_text(kit.make_geo_xml(asset, meshes, skeleton), encoding="utf-8")
        (PANTRY / "Assets" / f"{asset}.ast").write_text(asset_xml(asset, mesh, args.hover), encoding="utf-8")
        textures(mesh, part)
    shutil.copy2(kit.DEATH_DIR / f"{CLIP}.fgx", PANTRY / "Animations")
    if args.hover:
        hover_clip(tool)
    (PANTRY / "Animations" / f"{CLIP}.anm").write_text(kit.make_anm_xml(CLIP), encoding="utf-8")
    (PANTRY / "XLPs" / f"{XLP}.xlp").write_text(kit.make_xlp_xml(list(PARTS), PKG), encoding="utf-8")
    print("PANTRY", sum(f.stat().st_size for f in PANTRY.rglob("*") if f.is_file()) >> 20, "MB")
    if args.cook:
        cook()
    if args.install:
        for sub in PANTRY.iterdir():
            for f in sub.iterdir():
                shutil.copy2(f, args.install / sub.name / f.name)
        print("INSTALLED", args.install)


main()
