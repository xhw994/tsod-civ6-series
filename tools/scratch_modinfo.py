#!/usr/bin/env python3
"""Assemble a throwaway mod folder with a .modinfo from a ModBuddy .civ6proj, for the static checks.

    python tools/scratch_modinfo.py mods/talronde-empire/src/TSODTalrondeEmpire.civ6proj --out "$(mktemp -d)"
    python tools/scratch_modinfo.py <civ6proj> --out <dir> --compare "$CIV6_USER_DIR/Mods/<Name>/<Name>.modinfo"

ModBuddy writes the .modinfo only on a Windows build, so validate_mod.py, loc_audit.py, modifier_lint.py and
lua_lint.py have nothing to read on the Linux box. This reads the project (the ActionCriteriaData,
InGameActionData, FrontEndActionData, LocalizedTextData and AssociationData CDATA blocks, the Content items
and the Name, Guid, ModVersion, Authors properties), writes <AssemblyName>.modinfo into --out and copies the
Content files next to it.
Not reproduced: cooked art (Platforms/**/BLPs). The "(Mod Art Dependency File)" placeholder becomes
<AssemblyName>.dep, and a minimal stub is written when the source tree has none.
--out must be a new or empty folder outside the game's Mods folder.
--compare lists the action ids and files that differ from a reference .modinfo (a real build);
cooked art files are counted, not listed; exit status 1 when action ids or the compared sections differ.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import paths  # noqa: E402

NS = "{http://schemas.microsoft.com/developer/msbuild/2003}"
ART_PLACEHOLDER = "(Mod Art Dependency File)"
ASSOCIATION = {"Dependency": "Dependencies", "Reference": "References", "Blocking": "Blocks"}
FLAGS = ("AffectsSavedGames", "SupportsSinglePlayer", "SupportsMultiplayer", "SupportsHotSeat")
DEP_STUB = """<?xml version="1.0" encoding="UTF-8" ?>
<AssetObjects..GameDependencyData>
\t<ID>
\t\t<name text="{name}"/>
\t\t<id text="{guid}"/>
\t</ID>
\t<RequiredGameArtIDs>
\t\t<Element>
\t\t\t<name text="Civ6"/>
\t\t\t<id text="cb2f71b7-843e-4af3-9ca7-992acda9c195"/>
\t\t</Element>
\t\t<Element>
\t\t\t<name text="Expansion2"/>
\t\t\t<id text="b1b63999-6b16-4dd2-a5b6-eb19794aa8ca"/>
\t\t</Element>
\t</RequiredGameArtIDs>
</AssetObjects..GameDependencyData>
"""


def die(msg: str) -> None:
    sys.exit(f"scratch_modinfo: {msg}")


def game_mods_dir() -> Path | None:
    user = os.environ.get("CIV6_USER_DIR")
    if not user:
        try:
            sys.path.insert(0, str(paths.suite() / "scripts" / "lib"))
            import civ6_paths as cp
            found = cp.user_dir()
            user = str(found) if found else None
        except (SystemExit, ImportError):
            user = None
    return Path(user, "Mods").resolve() if user else None


def check_out(out: Path, proj_dir: Path) -> None:
    mods = game_mods_dir()
    if mods and (out == mods or mods in out.parents or out in mods.parents):
        die(f"{out} is inside or above the game Mods folder {mods}; pick a scratch folder")
    if out == proj_dir or proj_dir in out.parents or out in proj_dir.parents:
        die(f"{out} overlaps the project folder {proj_dir}")
    if out.exists() and (not out.is_dir() or any(out.iterdir())):
        die(f"{out} exists and is not an empty folder")


def find_file(base: Path, rel: str) -> Path | None:
    """Resolve rel under base, ignoring case as Windows does (ModBuddy projects are not case-clean)."""
    cur = base
    for part in rel.split("/"):
        hit = next((c for c in cur.iterdir() if c.name.lower() == part.lower()), None) if cur.is_dir() else None
        if hit is None:
            return None
        cur = hit
    return cur if cur.is_file() else None


def prop(group: ET.Element, name: str) -> str:
    el = group.find(NS + name)
    return (el.text or "").strip() if el is not None else ""


def cdata(group: ET.Element, name: str) -> ET.Element | None:
    text = prop(group, name)
    return ET.fromstring(text) if text else None


def build_modinfo(project: Path, created: int) -> tuple[ET.Element, list[str], str]:
    root = ET.parse(project).getroot()
    group = next((g for g in root.findall(NS + "PropertyGroup") if g.find(NS + "Guid") is not None), None)
    if group is None:
        die(f"{project.name} has no PropertyGroup with a Guid")
    assembly = prop(group, "AssemblyName") or project.stem
    guid = prop(group, "Guid")

    mod = ET.Element("Mod", id=guid, version=prop(group, "ModVersion") or "1")
    props = ET.SubElement(mod, "Properties")
    for tag in ("Name", "Description"):
        ET.SubElement(props, tag).text = prop(group, tag)
    ET.SubElement(props, "Created").text = str(created)
    for tag in ("Teaser", "Authors"):
        ET.SubElement(props, tag).text = prop(group, tag)
    thanks = prop(group, "SpecialThanks")
    if thanks:
        ET.SubElement(props, "SpecialThanks").text = thanks
    for tag in FLAGS:
        if prop(group, tag).lower() == "false":
            ET.SubElement(props, tag).text = "0"
    ET.SubElement(props, "CompatibleVersions").text = prop(group, "CompatibleVersions") or "2.0"

    assoc = cdata(group, "AssociationData")
    if assoc is not None:
        buckets: dict[str, ET.Element] = {}
        for item in assoc:
            section = ASSOCIATION.get(item.tag)
            if section is None:
                die(f"unknown association <{item.tag}>")
            if section not in buckets:
                buckets[section] = ET.SubElement(mod, section)
            node = buckets[section]
            ET.SubElement(node, "Mod", id=item.get("id", ""), title=item.get("title", ""))

    for tag in ("ActionCriteriaData", "FrontEndActionData", "InGameActionData", "LocalizedTextData"):
        block = cdata(group, tag)
        if block is not None:
            mod.append(block)

    dep = f"{assembly}.dep"
    for el in mod.iter("File"):
        if (el.text or "").strip() == ART_PLACEHOLDER:
            el.text = dep

    content = [c.get("Include", "").replace("\\", "/") for c in root.iter(NS + "Content")]
    files = sorted(set(content) | ({dep} if any(el.text == dep for el in mod.iter("File")) else set()), key=str.lower)
    return mod, files, assembly


def write_modinfo(mod: ET.Element, files: list[str], path: Path) -> None:
    files_el = ET.SubElement(mod, "Files")
    for f in files:
        ET.SubElement(files_el, "File").text = f
    ET.indent(mod, space="  ")
    path.write_bytes(b"\xef\xbb\xbf" + ET.tostring(mod, encoding="utf-8", xml_declaration=True) + b"\n")


COOKED = re.compile(r"^Platforms/[^/]+/BLPs/")
SECTIONS = ("Dependencies", "ActionCriteria", "FrontEndActions", "InGameActions", "LocalizedText")


def canon(el: ET.Element | None) -> str:
    if el is None:
        return ""
    return "".join(f"<{e.tag} {sorted(e.attrib.items())}>{(e.text or '').strip()}" for e in el.iter())


def read_modinfo(modinfo: Path) -> tuple[set[str], set[str], dict[str, str]]:
    mod = ET.parse(modinfo).getroot()
    ids = {f"{sec.tag}/{a.tag}/{a.get('id')}" for sec in mod if sec.tag in ("FrontEndActions", "InGameActions") for a in sec}
    files = {(f.text or "").strip() for f in mod.findall("./Files/File")}
    return ids, files, {name: canon(mod.find(name)) for name in SECTIONS}


def compare(built: Path, reference: Path) -> int:
    if not reference.is_file():
        die(f"reference {reference} not found")
    ids, files, sections = read_modinfo(built)
    ref_ids, ref_files, ref_sections = read_modinfo(reference)
    print(f"action ids: {len(ids)} built, {len(ref_ids)} reference")
    for tag, items in (("only in the build", sorted(ids - ref_ids)), ("only in the reference", sorted(ref_ids - ids))):
        for item in items:
            print(f"  {tag}: {item}")
    differing = [name for name in SECTIONS if sections[name] != ref_sections[name]]
    print("sections identical to the reference: " + ", ".join(n for n in SECTIONS if n not in differing))
    for name in differing:
        print(f"  section differs: {name}")
    print(f"files: {len(files)} built, {len(ref_files)} reference")
    cooked = {f for f in ref_files - files if COOKED.match(f)}
    if cooked:
        print(f"  only in the reference: {len(cooked)} cooked art files under Platforms/*/BLPs/")
    for tag, items in (("only in the build", sorted(files - ref_files)), ("only in the reference", sorted(ref_files - files - cooked))):
        for item in items:
            print(f"  {tag}: {item}")
    return 1 if ids != ref_ids or differing else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("project", type=Path, help=".civ6proj file")
    ap.add_argument("--out", type=Path, required=True, help="new or empty folder to write the mod into")
    ap.add_argument("--compare", type=Path, help="reference .modinfo from a real build")
    a = ap.parse_args()

    project = a.project.resolve()
    if not project.is_file() or project.suffix.lower() != ".civ6proj":
        die(f"{a.project} is not a .civ6proj file")
    out = a.out.resolve()
    check_out(out, project.parent)

    mod, files, assembly = build_modinfo(project, int(time.time()))
    sources = {f: find_file(project.parent, f) for f in files}
    missing = [f for f, src in sources.items() if src is None and f != f"{assembly}.dep"]
    if missing:
        die("Content files missing from the source tree: " + ", ".join(missing))

    out.mkdir(parents=True, exist_ok=True)
    for f in files:
        src, dst = sources[f], out / f
        dst.parent.mkdir(parents=True, exist_ok=True)
        if src is not None:
            shutil.copy2(src, dst)
        else:
            dst.write_text(DEP_STUB.format(name=assembly, guid=mod.get("id")), encoding="utf-8")
    modinfo = out / f"{assembly}.modinfo"
    write_modinfo(mod, files, modinfo)
    print(f"wrote {modinfo} ({len(files)} files)")
    return compare(modinfo, a.compare.resolve()) if a.compare else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
