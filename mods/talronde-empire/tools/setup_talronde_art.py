"""Create all Talronde ArtDefs, XLPs, TSODTalrondeEmpire.Art.xml, Icon SQL definitions,
and update UI/TsoDTL_Ledger.xml + tools/gen_civ6proj.py registration.

Reads verified official Civ6 XML structures from Base/ArtDefs so every clone/Xref is 100% authentic.
"""
from __future__ import annotations

import copy
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "tools"))
import paths  # noqa: E402

sys.path.insert(0, str(paths.suite() / "scripts" / "make"))
import art_pipeline  # noqa: E402

MOD = REPO / "mods" / "talronde-empire"
SRC = MOD / "src"
BASE_ART = paths.civ6_game_dir() / "Base" / "ArtDefs"

for d in (SRC / "ArtDefs", SRC / "XLPs", SRC / "Icons"):
    d.mkdir(parents=True, exist_ok=True)


# Assets drawn and kept in src/ but neither packed nor registered. MELITA (#79) turns True when #80 bakes her textures, official icons stand in
# until then; GUARDIAN_SHIELD when #84 adds its rows (#78 needs no texture).
READY = {"MELITA": False, "GUARDIAN_SHIELD": False}

# Official icons shown under this mod's names. docs/art-todo.md says why each one fits.
BORROWED = {
    "ICON_TSOD_TALRONDE_EGG_AUTO": "ICON_UNITCOMMAND_AUTOMATE",
    "ICON_TSOD_TALRONDE_STIM_INJECT": "ICON_UNITOPERATION_SCIENTIST_ACTION",
    "ICON_TSOD_TALRONDE_BRANCH_OPEN": "ICON_UNITOPERATION_MERCHANT_ACTION",
    "ICON_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH": "ICON_PROJECT_LAUNCH_EXOPLANET_EXPEDITION",
    "ICON_UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN": "ICON_UNIT_GIANT_DEATH_ROBOT",
    "ICON_UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN_PORTRAIT": "ICON_UNIT_GIANT_DEATH_ROBOT_PORTRAIT",
}
BORROWED_HEROES = {  # her buttons and the dragon body's unit icon; Babylon pack, present whenever the Heroes criteria hold
    "ICON_TSOD_TALRONDE_MELITA_COMMISSION": "ICON_UNITCOMMAND_GRANT_ENVOY",
    "ICON_TSOD_TALRONDE_MELITA_HEART_OVERLOAD": "ICON_UNITCOMMAND_RESTORE_UNIT_MOVES",
    "ICON_TSOD_TALRONDE_MELITA_TRANSFORM": "ICON_TSOD_TALRONDE_DRAGON_SWITCH",
    "ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON": "ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON",
    "ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON_FOW": "ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_FOW",
}


MELITA_STAND_INS = {  # until READY["MELITA"]: Himiko's unit and relic icons, the Pureblood Dragon's portrait
    "ICON_UNIT_TSOD_TALRONDE_HERO_MELITA": "ICON_UNIT_HERO_HIMIKO",
    "ICON_UNIT_TSOD_TALRONDE_HERO_MELITA_PORTRAIT": "ICON_UNIT_HERO_HIMIKO_PORTRAIT",
    "ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON_PORTRAIT": "ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_PORTRAIT",
} | {
    f"ICON_GREATWORK_HERO_{kind}_TSOD_TALRONDE_MELITA{fow}": f"ICON_GREATWORK_HERO_{kind}_HIMIKO{fow}"
    for kind in ("SYMBOL", "EPIC") for fow in ("", "_FOW")
} | {"ICON_RESOURCE_TSOD_TALRONDE_MELITA_PATRON": "ICON_UNIT_HERO_HIMIKO"}


def held(name: str) -> bool:
    return any(key.lower() in name.lower() for key, ready in READY.items() if not ready)


def alias_sql(pairs: dict[str, str]) -> str:
    rows = ",\n".join(f"    ('{name}', '{other}')" for name, other in pairs.items())
    return f"INSERT INTO IconAliases (Name, OtherName) VALUES\n{rows};\n"


# ---------------------------------------------------------------------------
# 1. XLPs
# ---------------------------------------------------------------------------
def generate_xlps():
    tex_names = sorted(p.stem for p in (SRC / "Textures").glob("*.tex") if not held(p.stem))
    xlp_dir = SRC / "XLPs"

    fallback = [n for n in tex_names if n.startswith("FALLBACK_NEUTRAL_LEADER_TSOD_TALRONDE_")]
    moments = [n for n in tex_names if n.startswith("MOMENT_")]
    leader_full = [
        n for n in tex_names
        if n.startswith("LEADER_TSOD_TALRONDE_") and any(
            n.endswith(suf) for suf in ("_NEUTRAL", "_BACKGROUND", "_LOADING_FOREGROUND", "_LOADING_BACKGROUND")
        )
    ]
    exclude = set(fallback) | set(moments) | set(leader_full) | {
        n for n in tex_names if any(n.startswith(pfx) for pfx in ("TalrondeDragon_", "MelitaDragon_", "LOYALTY_"))
    }
    icons = [n for n in tex_names if n not in exclude]

    art_pipeline.write_xlp(xlp_dir / "TsoDTL_Icons.xlp", "UITexture", "TsoDTL_Icons", icons)
    art_pipeline.write_xlp(xlp_dir / "TsoDTL_Leaders.xlp", "UITexture", "TsoDTL_Leaders", leader_full)
    art_pipeline.write_xlp(xlp_dir / "TsoDTL_Moments.xlp", "UITexture", "TsoDTL_Moments", moments)
    art_pipeline.write_xlp(xlp_dir / "TsoDTL_LeaderFallbacks.xlp", "LeaderFallback", "TsoDTL_LeaderFallbacks", fallback)
    print(f"Wrote XLPs: Icons={len(icons)}, Leaders={len(leader_full)}, Moments={len(moments)}, Fallbacks={len(fallback)}")


# ---------------------------------------------------------------------------
# 2. Helper to clone & edit official ArtDef elements cleanly
# ---------------------------------------------------------------------------
def set_param(el: ET.Element, param_name: str, val: str, tag: str | None = None):
    for node in el.findall(".//m_Values/*"):
        pn = node.find("m_ParamName")
        if pn is not None and pn.get("text") == param_name:
            for k in ("m_ElementName", "m_Value", "m_EntryName"):
                c = node.find(k)
                if c is not None and (tag is None or k == tag):
                    c.set("text", val)
                    return


def set_rgb(el: ET.Element, param_name: str, r: float, g: float, b: float):
    for node in el.findall(".//m_Values/*"):
        pn = node.find("m_ParamName")
        if pn is not None and pn.get("text") == param_name:
            node.find("m_r").set("text", f"{r:.6f}") if "text" in node.find("m_r").attrib else setattr(node.find("m_r"), "text", f"{r:.6f}")
            node.find("m_g").text = f"{g:.6f}"
            node.find("m_b").text = f"{b:.6f}"
            return


def wrap_artdef(template: str, major: int, minor: int, build: int, rev: int, collections: list[tuple[str, bool, list[ET.Element]]]) -> ET.Element:
    root = ET.Element("AssetObjects..ArtDefSet")
    v = ET.SubElement(root, "m_Version")
    for k, val in (("major", major), ("minor", minor), ("build", build), ("revision", rev)):
        ET.SubElement(v, k).text = str(val)
    ET.SubElement(root, "m_TemplateName", text=template)
    rc = ET.SubElement(root, "m_RootCollections")
    for cname, replace_flag, elems in collections:
        col = ET.SubElement(rc, "Element")
        ET.SubElement(col, "m_CollectionName", text=cname)
        ET.SubElement(col, "m_ReplaceMergedCollectionElements").text = "true" if replace_flag else "false"
        for e in elems:
            col.append(e)
    return root


def write_xml(root: ET.Element, out_path: Path):
    ET.indent(root, space="\t")
    ET.ElementTree(root).write(out_path, encoding="UTF-8", xml_declaration=True)


def find_el(artdef_path: Path, col_name: str, name: str) -> ET.Element:
    root = ET.parse(artdef_path).getroot()
    for col in root.findall("./m_RootCollections/Element"):
        if col.find("m_CollectionName").get("text") == col_name:
            for el in col.findall("Element"):
                if el.find("m_Name").get("text") == name:
                    return copy.deepcopy(el)
    raise KeyError(f"{name} not found in {artdef_path}::{col_name}")


def generate_artdefs():
    ad_dir = SRC / "ArtDefs"

    # A. Civilizations.artdef
    civ_el = ET.fromstring("""<Element>
      <m_Fields><m_Values/></m_Fields>
      <m_ChildCollections>
        <Element>
          <m_CollectionName text="Audio"/>
          <m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements>
          <Element>
            <m_Fields><m_Values><Element class="AssetObjects..StringValue"><m_Value text="Norway"/><m_ParamName text="XrefName"/></Element></m_Values></m_Fields>
            <m_ChildCollections/>
            <m_Name text="Entry"/>
            <m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
          </Element>
        </Element>
      </m_ChildCollections>
      <m_Name text="CIVILIZATION_TSOD_TALRONDE"/>
      <m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
    </Element>""")
    write_xml(wrap_artdef("Civilizations", 1, 0, 0, 0, [("Civilization", False, [civ_el])]), ad_dir / "Civilizations.artdef")

    # B. Cultures.artdef
    def cul_el(cname: str, p_name: str):
        return ET.fromstring(f"""<Element>
          <m_Fields><m_Values>
            <Element class="AssetObjects..CollectionValue">
              <m_eObjectType>INVALID</m_eObjectType><m_eValueType>ARTDEF_REF</m_eValueType>
              <m_Values>
                <Element class="AssetObjects..ArtDefReferenceValue">
                  <m_ElementName text="CIVILIZATION_TSOD_TALRONDE"/>
                  <m_RootCollectionName text="Civilization"/><m_ArtDefPath text="Civilizations.artdef"/>
                  <m_CollectionIsLocked>true</m_CollectionIsLocked><m_TemplateName text="Civilizations"/>
                  <m_ParamName text="Civilizations001"/>
                </Element>
              </m_Values>
              <m_ParamName text="Civilizations"/>
            </Element>
          </m_Values></m_Fields>
          <m_ChildCollections/><m_Name text="{cname}"/><m_AppendMergedParameterCollections>true</m_AppendMergedParameterCollections>
        </Element>""")
    write_xml(wrap_artdef("Cultures", 4, 0, 419, 755, [
        ("Culture", False, [cul_el("AncientBrick", "Culture"), cul_el("Mediterranean", "Culture"), cul_el("ModernGlass", "Culture")]),
        ("UnitCulture", False, [cul_el("European", "UnitCulture"), cul_el("Mediterranean", "UnitCulture")]),
    ]), ad_dir / "Cultures.artdef")

    # C. FallbackLeaders.artdef
    states = ("DEFAULT", "HAPPY_IDLE", "UNHAPPY_IDLE", "DECLARE_WAR_FROM_HUMAN", "DECLARE_WAR_FROM_AI", "KUDOS", "WARNING", "DEFEAT")
    leaders_fb = []
    for ldr in ("ANDAR", "HERAGOR", "ENYA"):
        anims = "\n".join(f"""<Element>
          <m_Fields><m_Values>
            <Element class="AssetObjects..BLPEntryValue">
              <m_EntryName text="FALLBACK_NEUTRAL_LEADER_TSOD_TALRONDE_{ldr}"/>
              <m_XLPClass text="LeaderFallback"/><m_XLPPath text="TsoDTL_LeaderFallbacks.xlp"/>
              <m_BLPPackage text="TsoDTL_LeaderFallbacks"/><m_LibraryName text="LeaderFallback"/><m_ParamName text="BLP Entry"/>
            </Element>
          </m_Values></m_Fields>
          <m_ChildCollections/><m_Name text="{st}"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
        </Element>""" for st in states)
        leaders_fb.append(ET.fromstring(f"""<Element>
          <m_Fields><m_Values/></m_Fields>
          <m_ChildCollections><Element><m_CollectionName text="Animations"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements>{anims}</Element></m_ChildCollections>
          <m_Name text="LEADER_TSOD_TALRONDE_{ldr}"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
        </Element>"""))
    write_xml(wrap_artdef("LeaderFallback", 3, 0, 210, 682, [("Leaders", False, leaders_fb)]), ad_dir / "FallbackLeaders.artdef")

    # D. Overlay.artdef (Loyalty Lens)
    ov_arrows = ET.fromstring("""<Element>
      <m_Fields><m_Values/></m_Fields>
      <m_ChildCollections>
        <Element><m_CollectionName text="Filled"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element><m_CollectionName text="Texture"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element><m_CollectionName text="Model"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element><m_CollectionName text="SplineBorder"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element>
          <m_CollectionName text="LensModel"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements>
          <Element>
            <m_Fields><m_Values>
              <Element class="AssetObjects..BLPEntryValue">
                <m_EntryName text="Loyalty_Pressure_TsoDTL_Box"/>
                <m_XLPClass text="UILensAsset"/><m_XLPPath text="TsoDTL_UILensAsset.xlp"/>
                <m_BLPPackage text="TsoDTL_UILensAsset"/><m_LibraryName text="UILensAsset"/><m_ParamName text="BaseModel"/>
              </Element>
            </m_Values></m_Fields>
            <m_ChildCollections/><m_Name text="CIVILIZATION_TSOD_TALRONDE"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
          </Element>
        </Element>
      </m_ChildCollections>
      <m_Name text="LoyaltyLensArrows"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
    </Element>""")
    ov_warn = ET.fromstring("""<Element>
      <m_Fields><m_Values/></m_Fields>
      <m_ChildCollections>
        <Element><m_CollectionName text="Filled"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element><m_CollectionName text="Texture"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element><m_CollectionName text="Model"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element><m_CollectionName text="SplineBorder"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements></Element>
        <Element>
          <m_CollectionName text="LensModel"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements>
          <Element>
            <m_Fields><m_Values>
              <Element class="AssetObjects..BLPEntryValue">
                <m_EntryName text="Loyalty_Overlay_TsoDTL_Box"/>
                <m_XLPClass text="UILensAsset"/><m_XLPPath text="TsoDTL_UILensAsset.xlp"/>
                <m_BLPPackage text="TsoDTL_UILensAsset"/><m_LibraryName text="UILensAsset"/><m_ParamName text="BaseModel"/>
              </Element>
            </m_Values></m_Fields>
            <m_ChildCollections/><m_Name text="LensModel"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
          </Element>
        </Element>
      </m_ChildCollections>
      <m_Name text="LoyaltyWarning_CIVILIZATION_TSOD_TALRONDE"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
    </Element>""")
    write_xml(wrap_artdef("Overlay", 4, 0, 388, 456, [
        ("Overlays", False, [ov_arrows, ov_warn]),
        ("Coord3D_WS", False, []), ("RangeArrows", False, []), ("Layers", False, []),
    ]), ad_dir / "Overlay.artdef")

    # E. Districts.artdef (Mithril Vault -> cloned from Commercial Hub)
    d_comm = find_el(BASE_ART / "Districts.artdef", "District", "DISTRICT_COMMERCIAL_HUB")
    d_comm.find("m_Name").set("text", "DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT")
    set_param(d_comm, "Xref", "DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT")
    write_xml(wrap_artdef("Districts", 4, 0, 524, 433, [("District", False, [d_comm]), ("BuildStates", False, [])]), ad_dir / "Districts.artdef")

    # F. Buildings.artdef (Extreme Arena -> cloned from Arena)
    b_arena = find_el(BASE_ART / "Buildings.artdef", "Building", "BUILDING_ARENA")
    b_arena.find("m_Name").set("text", "BUILDING_TSOD_TALRONDE_EXTREME_ARENA")
    write_xml(wrap_artdef("Buildings", 4, 0, 378, 919, [("Building", False, [b_arena]), ("BuildStates", False, [])]), ad_dir / "Buildings.artdef")

    # G. Landmarks.artdef (Mithril Vault district landmark + Extreme Arena variant inside Entertainment Complex)
    lm_mv = find_el(BASE_ART / "Landmarks.artdef", "Districts", "DISTRICT_COMMERCIAL_HUB")
    lm_mv.find("m_Name").set("text", "DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT")
    set_rgb(lm_mv, "TintColor", 198.0, 224.0, 255.0)
    lm_ec = find_el(BASE_ART / "Landmarks.artdef", "Districts", "DISTRICT_ENTERTAINMENT_COMPLEX")
    lm_ec.find("m_AppendMergedParameterCollections").text = "true"
    # Keep ONLY BuildingVariants containing BUILDING_ARENA -> replace Tag_HeroBuilding to BUILDING_TSOD_TALRONDE_EXTREME_ARENA!
    for col in list(lm_ec.findall("./m_ChildCollections/Element")):
        cname = col.find("m_CollectionName").get("text")
        if cname != "BuildingVariants":
            lm_ec.find("./m_ChildCollections").remove(col)
        else:
            col.find("m_ReplaceMergedCollectionElements").text = "false"
            kept = []
            for bv in list(col.findall("Element")):
                col.remove(bv)
                for node in bv.findall(".//m_ParamName[@text='Tag_HeroBuilding']/.."):
                    if node.find("m_ElementName").get("text") == "BUILDING_ARENA":
                        node.find("m_ElementName").set("text", "BUILDING_TSOD_TALRONDE_EXTREME_ARENA")
                        bv.find("m_Name").set("text", bv.find("m_Name").get("text") + "_ExtremeArena")
                        kept.append(bv)
                        break
            for bv in kept:
                col.append(bv)
    write_xml(wrap_artdef("Landmarks", 4, 0, 419, 755, [("Districts", False, [lm_mv, lm_ec])]), ad_dir / "Landmarks.artdef")

    # H. Units.artdef
    # Clone GDR unit structure from Silver/Cecil template for Pureblood + Deranged 1..3 + Base units for Envoy/Guardian/Aberration
    silver_units_p = REPO / "mods" / "silver-empire" / "src" / "ArtDefs" / "Units.artdef"
    s_root = ET.parse(silver_units_p).getroot()
    # Grab TSOD_StarTemple Unit & Member templates cleanly
    st_unit = find_el(silver_units_p, "Units", "UNIT_TSOD_SILVER_STAR_TEMPLE")
    st_member = find_el(silver_units_p, "UnitMemberTypes", "TSOD_StarTemple_Member")
    st_combat = find_el(silver_units_p, "UnitCombat", "GDR") if any(e.find("m_Name").get("text") == "GDR" for col in s_root.findall("./m_RootCollections/Element") if col.find("m_CollectionName").get("text") == "UnitCombat" for e in col.findall("Element")) else None

    # A member names its model through an attachment bin group, "Armor/<group>"; the group holds the BLP entry
    dragon_bin = find_el(silver_units_p, "UnitAttachmentBins", "Armor")
    groups = next(c for c in dragon_bin.findall("./m_ChildCollections/Element") if c.find("m_CollectionName").get("text") == "Groups")
    for group in groups.findall("Element"):
        if group.find("m_Name").get("text") != "TSOD_StarTemple":
            groups.remove(group)
    group = groups.find("Element")
    group.find("m_Name").set("text", "TSOD_TalrondeDragon")
    assets = [n for n in group.iter("Element") if (n.get("class") or "").endswith("BLPEntryValue")]
    assert len(assets) == 1, "the template bin group holds one model"
    assets[0].find("m_EntryName").set("text", "TSOD_TalrondeDragon")
    assets[0].find("m_XLPPath").set("text", "TsoDTL_Units.xlp")
    assets[0].find("m_BLPPackage").set("text", "units/tsod_talronde_dragon")

    def make_dragon_member(mname: str, tint_name: str) -> ET.Element:
        m = copy.deepcopy(st_member)
        m.find("m_Name").set("text", mname)
        bins = [n for n in m.iter() if n.get("text") == "Armor/TSOD_StarTemple"]
        assert bins, "the template member points at its model bin"
        for node in bins:
            node.set("text", "Armor/TSOD_TalrondeDragon")
        for node in m.findall(".//m_Values/*"):
            pn = node.find("m_ParamName")
            if pn is not None and pn.get("text") == "Tint":
                node.find("m_ElementName").set("text", tint_name)
                node.find("m_ArtDefPath").set("text", "Units.artdef")
        return m

    def make_dragon_unit(uname: str, mname: str, scale: float) -> ET.Element:
        u = copy.deepcopy(st_unit)
        u.find("m_Name").set("text", uname)
        set_param(u, "Formation", "SingleUnitCentered")
        for node in u.findall(".//m_Values/*"):
            pn = node.find("m_ParamName")
            if pn is not None and pn.get("text") == "Type":
                node.find("m_ElementName").set("text", mname)
            elif pn is not None and pn.get("text") == "Scale":
                node.find("m_fValue").text = f"{scale:.6f}"
        # Switch Audio xref to Fighter/Bomber or Knight so GDR heavy stomp doesn't play on winged dragon!
        for col in u.findall("./m_ChildCollections/Element"):
            if col.find("m_CollectionName").get("text") == "Audio":
                for el in col.findall("Element"):
                    el.find("m_Name").set("text", "JetFighter")
                    set_param(el, "XrefName", "JetFighter")
        return u

    def make_tint(tname: str, c1: tuple[int, int, int], c2: tuple[int, int, int]) -> ET.Element:
        return ET.fromstring(f"""<Element>
          <m_Fields><m_Values/></m_Fields>
          <m_ChildCollections><Element><m_CollectionName text="Colors"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements>
            <Element><m_Fields><m_Values><Element class="AssetObjects..RGBValue"><m_r>{c1[0]}.000000</m_r><m_g>{c1[1]}.000000</m_g><m_b>{c1[2]}.000000</m_b><m_ParamName text="Color"/></Element></m_Values></m_Fields><m_ChildCollections/><m_Name text="Tint1"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections></Element>
            <Element><m_Fields><m_Values><Element class="AssetObjects..RGBValue"><m_r>{c2[0]}.000000</m_r><m_g>{c2[1]}.000000</m_g><m_b>{c2[2]}.000000</m_b><m_ParamName text="Color"/></Element></m_Values></m_Fields><m_ChildCollections/><m_Name text="Tint2"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections></Element>
          </Element></m_ChildCollections>
          <m_Name text="{tname}"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections>
        </Element>""")

    tints = [
        make_tint("TalrondeDragon_Pure", (255, 255, 255), (242, 248, 255)),
        make_tint("TalrondeDragon_Deranged1", (165, 90, 225), (140, 60, 195)),
        make_tint("TalrondeDragon_Deranged2", (205, 58, 138), (165, 40, 110)),
        make_tint("TalrondeDragon_Deranged3", (105, 52, 185), (225, 48, 92)),
        make_tint("TalrondeEnvoy_Tint", (36, 86, 168), (220, 232, 246)),
        make_tint("TalrondeGuardian_Tint", (78, 108, 146), (195, 212, 232)),
        make_tint("TalrondeAberration_Tint", (72, 204, 240), (140, 82, 212)),
    ]

    members = [
        make_dragon_member("TSOD_PurebloodDragon_Member", "TalrondeDragon_Pure"),
        make_dragon_member("TSOD_DerangedDragon1_Member", "TalrondeDragon_Deranged1"),
        make_dragon_member("TSOD_DerangedDragon2_Member", "TalrondeDragon_Deranged2"),
        make_dragon_member("TSOD_DerangedDragon3_Member", "TalrondeDragon_Deranged3"),
    ]
    unit_entries = [
        make_dragon_unit("UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON", "TSOD_PurebloodDragon_Member", 0.50),
        make_dragon_unit("UNIT_TSOD_TALRONDE_DERANGED_DRAGON_1", "TSOD_DerangedDragon1_Member", 0.54),
        make_dragon_unit("UNIT_TSOD_TALRONDE_DERANGED_DRAGON_2", "TSOD_DerangedDragon2_Member", 0.62),
        make_dragon_unit("UNIT_TSOD_TALRONDE_DERANGED_DRAGON_3", "TSOD_DerangedDragon3_Member", 0.72),
    ]

    # Clone official base units cleanly for Envoy, Rampant Guardian & Elemental Aberration
    for new_u, base_u, new_m, base_m, tint_n, scale, cnt in [
        ("UNIT_TSOD_TALRONDE_MITHRIL_ENVOY", "UNIT_GREAT_MERCHANT_MALE", "TSOD_MithrilEnvoy_Member", "Great_Merchant_Male_Medieval", "TalrondeEnvoy_Tint", 1.0, 1),
        ("UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN", "UNIT_PIKEMAN", "TSOD_RampantGuardian_Member", "Pikeman", "TalrondeGuardian_Tint", 1.25, 1),
        ("UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION", "UNIT_INQUISITOR", "TSOD_ElementalAberration_Member", "Inquisitor", "TalrondeAberration_Tint", 1.22, 2),
    ]:
        bm = find_el(BASE_ART / "Units.artdef", "UnitMemberTypes", base_m)
        bm.find("m_Name").set("text", new_m)
        for node in bm.findall(".//m_Values/*"):
            pn = node.find("m_ParamName")
            if pn is not None and pn.get("text") == "Tint":
                node.find("m_ElementName").set("text", tint_n)
                node.find("m_ArtDefPath").set("text", "Units.artdef")
        members.append(bm)

        bu = find_el(BASE_ART / "Units.artdef", "Units", base_u)
        bu.find("m_Name").set("text", new_u)
        if cnt == 1:
            set_param(bu, "Formation", "SingleUnitCentered")
        for col in bu.findall("./m_ChildCollections/Element"):
            if col.find("m_CollectionName").get("text") == "Members":
                for mem in col.findall("Element"):
                    for node in mem.findall(".//m_Values/*"):
                        pn = node.find("m_ParamName")
                        if pn is not None and pn.get("text") == "Type":
                            node.find("m_ElementName").set("text", new_m)
                        elif pn is not None and pn.get("text") == "Scale":
                            node.find("m_fValue").text = f"{scale:.6f}"
                        elif pn is not None and pn.get("text") == "Count":
                            node.find("m_nValue").text = str(cnt)
        unit_entries.append(bu)

    # Melita (#79): the human form is Himiko's unit entry wearing the female medieval Great Merchant in purple; the dragon is
    # the Pureblood model in sapphire until #80 bakes her own.
    himiko = find_el(paths.civ6_game_dir() / "DLC" / "Babylon" / "ArtDefs" / "Units.artdef", "Units", "UNIT_HERO_HIMIKO")
    himiko.find("m_Name").set("text", "UNIT_TSOD_TALRONDE_HERO_MELITA")
    set_param(himiko, "Type", "TSOD_MelitaHuman_Member")
    human = find_el(BASE_ART / "Units.artdef", "UnitMemberTypes", "Great_Merchant_Female_Medieval")
    human.find("m_Name").set("text", "TSOD_MelitaHuman_Member")
    for node in human.findall(".//m_Values/*"):
        pn = node.find("m_ParamName")
        if pn is not None and pn.get("text") == "Tint" and node.find("m_ElementName").get("text") == "GreatPeople_Commercial":
            node.find("m_ElementName").set("text", "TalrondeMelita_Purple")
            node.find("m_ArtDefPath").set("text", "Units.artdef")
    tints.append(make_tint("TalrondeMelita_Purple", (120, 60, 170), (190, 150, 220)))
    members.append(human)
    tints.append(make_tint("TalrondeDragon_Melita", (40, 90, 200), (150, 190, 240)))
    members.append(make_dragon_member("TSOD_MelitaDragon_Member", "TalrondeDragon_Melita"))
    unit_entries += [himiko, make_dragon_unit("UNIT_TSOD_TALRONDE_MELITA_DRAGON", "TSOD_MelitaDragon_Member", 0.50)]

    write_xml(wrap_artdef("Units", 4, 0, 406, 985, [
        ("Units", False, unit_entries),
        ("UnitMemberTypes", False, members),
        ("UnitTintTypes", False, tints),
        ("UnitAttachmentBins", False, [dragon_bin]),
    ]), ad_dir / "Units.artdef")
    print("Wrote all 8 ArtDefs cleanly into src/ArtDefs/!")


# ---------------------------------------------------------------------------
# 3. TSODTalrondeEmpire.Art.xml
# ---------------------------------------------------------------------------
def generate_art_xml():
    tmpl = REPO / "mods" / "sorin-giant-tree" / "ArtSource" / "TSODSorinGiantTree.Art.xml"
    root = ET.parse(tmpl).getroot()
    root.find("./id/name").set("text", "TSODTalrondeEmpire")
    root.find("./id/id").set("text", "b2076a79-a97c-4a10-9bf3-f3249ae961fd")

    consumer_paths = {
        "Units": ["Units.artdef"],
        "Landmarks": ["Landmarks.artdef"],
        "WorldView_Translate": ["Districts.artdef", "Buildings.artdef"],
        "StrategicView_Translate": ["Districts.artdef", "Buildings.artdef"],
        "Civilizations": ["Civilizations.artdef"],
        "Cultures": ["Cultures.artdef"],
        "LeaderFallback": ["FallbackLeaders.artdef"],
        "Overlay": ["Overlay.artdef"],
        "Clutter": [],
        "StrategicView_Sprite": [],
        "WonderMovie": [],
    }
    for el in root.findall("./artConsumers/Element"):
        cn = el.find("consumerName").get("text")
        if cn in consumer_paths:
            rp = el.find("relativeArtDefPaths")
            rp.clear()
            for p in consumer_paths[cn]:
                ET.SubElement(rp, "Element", text=p)

    # Set library packages strictly to Talronde XLPs (no city dome / Sorin tree libs!)
    ul = root.find("userLibraries")
    if ul is not None:
        ul.clear()
    lib_pkgs = {
        "UITexture": ["TsoDTL_Icons", "TsoDTL_Leaders", "TsoDTL_Moments"],
        "LeaderFallback": ["TsoDTL_LeaderFallbacks"],
        "UILensAsset": ["TsoDTL_UILensAsset"],
        "Unit": ["units/tsod_talronde_dragon"],
    }
    for lib_el in root.findall("./gameLibraries/Element"):
        ln = lib_el.find("libraryName").get("text")
        rp = lib_el.find("relativePackagePaths")
        rp.clear()
        for pkg in lib_pkgs.get(ln, []):
            ET.SubElement(rp, "Element", text=pkg)

    req = root.find("./requiredGameArtIDs")
    if req is not None and not any(e.find("name") is not None and e.find("name").get("text") == "Expansion2" for e in req.findall("Element")):
        exp2 = ET.SubElement(req, "Element")
        ET.SubElement(exp2, "name", text="Expansion2")
        ET.SubElement(exp2, "id", text="b1b63999-6b16-4dd2-a5b6-eb19794aa8ca")

    write_xml(root, SRC / "TSODTalrondeEmpire.Art.xml")
    print("Wrote TSODTalrondeEmpire.Art.xml cleanly!")


# ---------------------------------------------------------------------------
# 4. Icon SQLs
# ---------------------------------------------------------------------------
def atlas_sql(icon: str, sizes: list[int], include_fow: bool = False, fow_sizes: list[int] | None = None, texture: str | None = None) -> str:
    atlas = "ICON_ATLAS_" + (icon[5:] if icon.startswith("ICON_") else icon)
    texture = texture or icon
    rows = ",\n".join(f"    ('{atlas}', {s}, 1, 1, '{texture}_{s}')" for s in sizes)
    sql = (
        f"INSERT INTO IconTextureAtlases (Name, IconSize, IconsPerRow, IconsPerColumn, Filename) VALUES\n{rows};\n"
        f"INSERT INTO IconDefinitions (Name, Atlas, \"Index\") VALUES ('{icon}', '{atlas}', 0);\n"
    )
    if include_fow:
        fsizes = fow_sizes or sizes
        f_atlas = atlas + "_FOW"
        frows = ",\n".join(f"    ('{f_atlas}', {s}, 1, 1, '{texture}_FOW_{s}')" for s in fsizes)
        sql += (
            f"INSERT INTO IconTextureAtlases (Name, IconSize, IconsPerRow, IconsPerColumn, Filename) VALUES\n{frows};\n"
            f"INSERT INTO IconDefinitions (Name, Atlas, \"Index\") VALUES ('{icon}_FOW', '{f_atlas}', 0);\n"
        )
    return sql


def generate_icon_sqls():
    ic_dir = SRC / "Icons"

    # 1. TsoDTL_Icons_Civilization.sql (Civ + 3 Leaders)
    civ_sql = ["-- Talronde Civilization Emblem & 3 Leaders Icons (Auto-registered)\n"]
    civ_sql.append(atlas_sql("ICON_CIVILIZATION_TSOD_TALRONDE", art_pipeline.SIZES["civilization"]))
    for ldr in ("ANDAR", "HERAGOR", "ENYA"):
        civ_sql.append(atlas_sql(f"ICON_LEADER_TSOD_TALRONDE_{ldr}", art_pipeline.SIZES["leader"]))
    (ic_dir / "TsoDTL_Icons_Civilization.sql").write_text("\n".join(civ_sql), encoding="utf-8", newline="\n")

    # 2. TsoDTL_Icons_Content.sql (district, building, units, portraits, project, UI buttons)
    con: list[str] = ["-- Icons of the district, building, units, project and UI buttons\n"]
    con.append(atlas_sql("ICON_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT", art_pipeline.SIZES["district"], include_fow=True))
    con.append(atlas_sql("ICON_BUILDING_TSOD_TALRONDE_EXTREME_ARENA", art_pipeline.SIZES["building"], include_fow=True))

    for u in ("PUREBLOOD_DRAGON", "MITHRIL_ENVOY", "ELEMENTAL_ABERRATION"):
        con.append(atlas_sql(f"ICON_UNIT_TSOD_TALRONDE_{u}", art_pipeline.SIZES["unit"], include_fow=True))
    for u in ("PUREBLOOD_DRAGON", "MITHRIL_ENVOY", "ELEMENTAL_ABERRATION"):
        con.append(atlas_sql(f"ICON_UNIT_TSOD_TALRONDE_{u}_PORTRAIT", art_pipeline.SIZES["unitportrait"]))
    con.append(atlas_sql("ICON_PROJECT_TSOD_TALRONDE_COMING_OF_AGE", art_pipeline.SIZES["project"]))
    # The two historic-moment carriers are buildings of the civilization, so the loading screen lists them among its uniques
    con.append('INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES\n' + ",\n".join(
        f"    ('ICON_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_{end}', 'ICON_ATLAS_PROJECT_TSOD_TALRONDE_COMING_OF_AGE', 0)"
        for end in ("START", "END")) + ";\n")

    # UI Buttons
    for btn in ("EGG_CLAIM", "DRAGON_SWITCH"):
        con.append(atlas_sql(f"ICON_TSOD_TALRONDE_{btn}", [38, 50, 80, 256]))

    if READY["GUARDIAN_SHIELD"]:
        con.append(atlas_sql("ICON_GREATWORK_TSOD_TALRONDE_GUARDIAN_SHIELD", [45, 64, 256], include_fow=True, fow_sizes=[256]))
    (ic_dir / "TsoDTL_Icons_Content.sql").write_text("\n".join(filter(None, con)), encoding="utf-8", newline="\n")

    # 3. TsoDTL_Icons_Aliases.sql (borrowed icons)
    # IconAliases refuses a target that is not defined, and the official targets exist only in game: this file and the
    # notification one run in game only, after the other icon files (tools/gen_civ6proj.py).
    # The three boss phases show the Pureblood Dragon icons; the flag color tells friend from foe
    ali = ["-- Icons borrowed through aliases: other official icons, and the Pureblood Dragon icons for its three boss phases\n"]
    ali.append(alias_sql({
        f"ICON_UNIT_TSOD_TALRONDE_DERANGED_DRAGON_{tier}{suffix}": f"ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON{suffix}"
        for tier in (1, 2, 3) for suffix in ("", "_FOW", "_PORTRAIT")
    } | BORROWED))
    (ic_dir / "TsoDTL_Icons_Aliases.sql").write_text("\n".join(ali), encoding="utf-8", newline="\n")

    # 4. TsoDTL_Icons_Notifications.sql
    n_sql = """-- Notification icons for the two private notification slots (docs/ids.md section 3.5); the engine fixes the names by slot.
-- Slot 8 (the ceremony starts, monsters come) shows the red barbarians-sighted icon, slot 9 (the ceremony is over) the golden scroll of a recorded Historic Moment.
INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES
    ('ICON_NOTIFICATION_USER_DEFINED_8', 'ICON_ATLAS_NOTIFICATIONS', 89),
    ('ICON_NOTIFICATION_USER_DEFINED_9', 'ICON_ATLAS_EXPANSION1_NOTIFICATIONS', 0);
"""
    (ic_dir / "TsoDTL_Icons_Notifications.sql").write_text(n_sql, encoding="utf-8", newline="\n")

    # 5. TsoDTL_Icons_Heroes.sql (#79): the Heroes criteria, in game only. The aliases come last: a failed alias drops the rest of its file.
    hero, dragon = "ICON_UNIT_TSOD_TALRONDE_HERO_MELITA", "ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON"
    h_sql = ["-- Melita (#79): hero, relic, project and button icons; loads only with the Heroes criteria, in game.\n"]
    if READY["MELITA"]:
        h_sql.append(atlas_sql(hero, art_pipeline.SIZES["unit"], include_fow=True, texture="ICON_UNIT_TSOD_TALRONDE_MELITA"))
        h_sql.append(atlas_sql(hero + "_PORTRAIT", art_pipeline.SIZES["unitportrait"], texture="ICON_UNIT_TSOD_TALRONDE_MELITA_PORTRAIT"))
        h_sql.append(atlas_sql(dragon + "_PORTRAIT", art_pipeline.SIZES["unitportrait"]))
        for kind, number in (("SYMBOL", 1), ("EPIC", 2)):
            h_sql.append(atlas_sql(f"ICON_GREATWORK_HERO_{kind}_TSOD_TALRONDE_MELITA", [45, 64, 256], include_fow=True, fow_sizes=[256],
                                   texture=f"ICON_GREATWORK_TSOD_TALRONDE_MELITA_RELIC_{number}"))
        stand_ins, portrait105 = {"ICON_RESOURCE_TSOD_TALRONDE_MELITA_PATRON": hero}, "Heroes105_Melita"
    else:
        stand_ins, portrait105 = MELITA_STAND_INS, "Heroes105_Himiko"
    # The class portrait of the hero list is an artdef icon for the official heroes; this atlas names a 105 texture by its logical name.
    class_icon = "ICON_HEROCLASS_TSOD_TALRONDE_MELITA_PORTRAIT"
    class_atlas = "ICON_ATLAS_" + class_icon[5:]
    h_sql.append(
        "INSERT INTO IconTextureAtlases (Name, IconSize, IconsPerRow, IconsPerColumn, Filename) VALUES\n"
        f"    ('{class_atlas}', 105, 1, 1, '{portrait105}');\n"
        "INSERT INTO IconDefinitions (Name, Atlas, \"Index\") VALUES\n"
        f"    ('{class_icon}', '{class_atlas}', 0),\n"
        "    ('ICON_PROJECT_CREATE_HERO_TSOD_TALRONDE_MELITA', 'ICON_ATLAS_BABYLON_PROJECTS', 0);\n"
    )
    h_sql.append(alias_sql(stand_ins | BORROWED_HEROES))
    (ic_dir / "TsoDTL_Icons_Heroes.sql").write_text("\n".join(h_sql), encoding="utf-8", newline="\n")
    print("Wrote the Talronde icon SQL files")


def main():
    generate_xlps()
    generate_artdefs()
    generate_art_xml()
    generate_icon_sqls()
    # Update UI/TsoDTL_Ledger.xml texture reference
    ledger_xml = SRC / "UI" / "TsoDTL_Ledger.xml"
    txt = ledger_xml.read_text(encoding="utf-8")
    if 'Texture="LaunchBar_Hook_GreatWorks"' in txt:
        ledger_xml.write_text(txt.replace('Texture="LaunchBar_Hook_GreatWorks"', 'Texture="TsoDTL_LedgerIcon"'), encoding="utf-8", newline="\n")
        print("Updated UI/TsoDTL_Ledger.xml -> TsoDTL_LedgerIcon")


if __name__ == "__main__":
    main()
