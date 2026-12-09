"""Convert Serene Garden (TSOD_SereneGarden) FBXs and 2K PBR textures into Civ VI cook inputs.

Usage:
    python -X utf8 mods/silver-empire/tools/serene_garden_civ6.py <work_dir>

Uses the exact proven Oath Ring pipeline (oath_ring_civ6.py):
  FBX -> SDK FbxImporter_Release.dll -> FGX -> CivNexus6 export -> CN6 readback check ->
  tangent frame injection -> CivNexus6 overwrite onto WON_Stonehenge_StoneS.fgx ->
  oath_ring_fgx.exe name/placement restore -> readback verification -> .geo/.fgx/.ast/.mtl/.tex/.xlp.
"""

from argparse import ArgumentParser
import json
from pathlib import Path
import shutil
import sys
from xml.etree import ElementTree as ET

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import oath_ring_civ6 as orc  # Reuse proven FBX/CN6/CivNexus6/DDS/Strategic helpers

NAME = "TSOD_SereneGarden"
TILE = NAME + "Tile"
MOVIE = NAME + "Movie"
STRATEGIC = NAME + "Strategic"
BUILDING_ID = "BUILDING_TSOD_SILVER_SERENE_GARDEN"
ASSETS = {TILE: (TILE,), MOVIE: (MOVIE,)}
CLASSES = {TILE: "LandmarkModel", MOVIE: "WonderMovieModel"}


def write_xml_from_template(src_path: Path, dst_path: Path, replacements: list[tuple[str, str]]):
    text = src_path.read_text(encoding="utf-8")
    for old, new in replacements:
        text = text.replace(old, new)
    dst_path.parent.mkdir(parents=True, exist_ok=True)
    dst_path.write_text(text, encoding="utf-8", newline="\n")


def convert_geometry(work: Path, src: Path, pantry: Path, importer: Path, nexus: Path):
    import re
    import numpy as np

    corners_file = np.load(work / "corners.npz")
    out = work / "civ6"
    imported = out / "import"
    final = out / "final"
    for folder in (imported, final):
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)

    private = orc.prepare_nexus(nexus.resolve(), out)
    reference = orc.read(pantry / "Geometries/WON_Stonehenge_StoneS.geo")
    results = {"importer": {}, "final": {}}

    for asset, meshes in ASSETS.items():
        blender = {}
        for m in meshes:
            blender[m], results.setdefault("corners_given_a_frame", {})[m] = orc.complete_frames(
                {k: corners_file[f"{m}_{k}"] for k in ("pos", "n", "uv", "t", "b")}
            )
        skeleton, combined = None, []
        for mesh_name in meshes:
            fgx = imported / f"{mesh_name}.fgx"
            orc.import_fbx(importer.resolve(), work / "fbx" / f"{mesh_name}.fbx", mesh_name, fgx)
            orc.run(private, "CivNexus6.exe", "export", fgx)
            head, (mesh,) = orc.read_cn6(fgx.with_suffix(".cn6"))
            assert (mesh["name"], mesh["materials"]) == (mesh_name, [NAME]), (mesh["name"], mesh["materials"])
            assert re.search(r'^0 "([^"]+)" -1', "\n".join(head), re.M).group(1) == mesh_name
            pairs = orc.match(mesh, blender[mesh_name])
            results["importer"][mesh_name] = orc.compare(mesh, blender[mesh_name], pairs)
            skeleton = skeleton or head
            combined.append(orc.add_tangents(mesh, blender[mesh_name], pairs))

        cn6 = out / f"{asset}.cn6"
        orc.write_cn6(cn6, skeleton, combined)
        fgx = final / f"{asset}.fgx"
        shutil.copy(pantry / orc.HOST, fgx)
        orc.run(private, "CivNexus6.exe", "overwrite", fgx, cn6)
        orc.run(private, "oath_ring_fgx.exe", fgx, imported / f"{asset}.fgx")

        check = final / f"{asset}-readback.fgx"
        shutil.copy(fgx, check)
        orc.run(private, "CivNexus6.exe", "export", check)
        head, read_back = orc.read_cn6(check.with_suffix(".cn6"))
        assert re.search(r'^0 "([^"]+)" -1', "\n".join(head), re.M).group(1) == asset
        assert [m["name"] for m in read_back] == list(meshes)
        for mesh in read_back:
            assert mesh["materials"] == [NAME] and set(mesh["faces"][:, 3]) == {0}
            pairs = orc.match(mesh, blender[mesh["name"]])
            results["final"][mesh["name"]] = orc.compare(mesh, blender[mesh["name"]], pairs, tangents=True)
        check.unlink()

        model = ET.fromstring(ET.tostring(reference))
        orc.name(model, "m_Name", asset)
        orc.name(model, "m_ModelName", asset)
        orc.name(model, "m_SourceFilePath", f"{asset}.fbx")
        orc.name(model, "m_SourceObjectName", asset)
        orc.name(model, "m_ClassName", CLASSES[asset])
        orc.name(model, "m_DataFiles/Element/m_RelativePath", f"{asset}.fgx")
        orc.name(model, "m_Tags/Element", CLASSES[asset])
        orc.name(model, "m_Bones/Element", asset)
        listing = model.find("m_Meshes")
        template = ET.tostring(listing.find("Element"))
        listing.clear()
        for mesh in read_back:
            entry = ET.fromstring(template)
            orc.name(entry, "m_Name", mesh["name"])
            orc.name(entry, "m_Groups/Element/m_Name", NAME)
            entry.find("m_Groups/Element/m_nPrims").text = str(len(mesh["faces"]))
            entry.find("m_nPrimitiveCount").text = str(len(mesh["faces"]))
            entry.find("m_nVertexCount").text = str(len(mesh["rows"]))
            listing.append(entry)
        orc.write(model, src / "Geometries" / f"{asset}.geo")
        shutil.copy(fgx, src / "Geometries" / f"{asset}.fgx")

    shutil.rmtree(private)
    (out / "fgx-check.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    return results


def write_textures(work: Path, src: Path, pantry: Path):
    for kind in ("B", "N", "G"):
        lookup = f"{NAME}_{kind}"
        image = Image.open(work / "textures" / f"{lookup}.png")
        assert image.size == (orc.SIDE, orc.SIDE)
        orc.texture(src, pantry, f"Stonehenge_{kind}", lookup, image, orc.SIDE, rgb=(kind != "G"), normal=(kind == "N"))

    sprites = orc.strategic_texture(Image.open(work / "views/strategic.png").convert("RGBA"))
    (work / "sprites").mkdir(exist_ok=True)
    for key, image in sprites.items():
        image.save(work / "sprites" / f"{STRATEGIC}_{key}.png")
        orc.texture(src, pantry, "Wonders_Stonehenge_Visible", f"{STRATEGIC}_{key}", image, 256)


def write_civ6_metadata(src: Path):
    """Clone Oath Ring's proven .mtl, .ast, and .xlp templates cleanly for TSOD_SereneGarden."""
    # 1. Material
    write_xml_from_template(
        src / "Materials/TSOD_OathRing.mtl",
        src / f"Materials/{NAME}.mtl",
        [("TSOD_OathRing", NAME)],
    )

    # 2. TileBase AST (single mesh TSOD_SereneGardenTile — strip the 5 OathRingColumns state blocks)
    tile_doc = ET.parse(src / "Assets/TSOD_OathRingTile.ast").getroot()
    gs = tile_doc.find(".//m_GroupStates")
    for elem in list(gs):
        mn = elem.find("m_MeshName")
        if mn is not None and mn.get("text") == "TSOD_OathRingColumns":
            gs.remove(elem)
    xml_str = ET.tostring(tile_doc, encoding="unicode")
    xml_str = xml_str.replace("TSOD_OathRing", NAME)
    (src / f"Assets/{TILE}.ast").write_text('<?xml version=\'1.0\' encoding=\'utf-8\'?>\n' + xml_str, encoding="utf-8", newline="\n")

    # 3. WonderMovie AST (attaches TSOD_SereneGardenTile at (0,0,0))
    write_xml_from_template(
        src / "Assets/TSOD_OathRingMovie.ast",
        src / f"Assets/{MOVIE}.ast",
        [("TSOD_OathRing", NAME)],
    )

    # 4. XLPs (TileBase, WonderMovie, StrategicView_Sprite)
    write_xml_from_template(
        src / "XLPs/TSOD_OathRingTile.xlp",
        src / f"XLPs/{TILE}.xlp",
        [("TSOD_OathRing", NAME)],
    )
    write_xml_from_template(
        src / "XLPs/TSOD_OathRingMovie.xlp",
        src / f"XLPs/{MOVIE}.xlp",
        [
            ("BUILDING_TSOD_SILVER_OATH_RING", BUILDING_ID),
            ("TSOD_OathRing", NAME),
        ],
    )
    write_xml_from_template(
        src / "XLPs/TSOD_OathRingStrategic.xlp",
        src / f"XLPs/{STRATEGIC}.xlp",
        [("TSOD_OathRing", NAME)],
    )


def main():
    p = ArgumentParser(description=__doc__)
    p.add_argument("work", type=Path)
    p.add_argument(
        "--pantry",
        type=Path,
        default=Path(r"D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI SDK Assets\Civ6\pantry"),
    )
    p.add_argument(
        "--importer",
        type=Path,
        default=Path(r"D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI SDK\AssetModTools\AssetEditor\FbxImporter_Release.dll"),
    )
    p.add_argument(
        "--nexus",
        type=Path,
        default=HERE.parent / "models/star-temple/toolchain/civnexus6/bin",
    )
    args = p.parse_args()
    work = args.work.resolve()
    src = HERE.parent / "src"

    results = convert_geometry(work, src, args.pantry, args.importer, args.nexus)
    write_textures(work, src, args.pantry)
    write_civ6_metadata(src)
    print(json.dumps(results, indent=2))


if __name__ == "__main__":
    main()
