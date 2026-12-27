#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Regenerates src/TSODTalrondeEmpire.civ6proj from the files that exist under src/.

Registration is by convention, so adding a source file never needs a hand edit:
  Core/*.sql           UpdateDatabase: Civilization + Leader_<Name> first (18000), the rest 18100, Belief* 18200
  Core/*_Dynamic.sql   own UpdateDatabase action at LATE_ORDER (rows generated from other mods' rows); Texts/Text_Dynamic the same
  Core/*_Colors.sql    UpdateColors; Core/*_Config.sql goes to the front end only
  Compat/*.sql         18700, after the other series mods, always loaded; the file itself looks up which other leaders exist
  Compat/*_Heroes.*    own action (18700) with the Heroes criteria, as the *_Heroes files of Icons/ and Texts/
  Lib/*.lua            ImportFiles (18300): shared code that Scripts and UI files include by base name
  Texts/*.sql          UpdateText; Text_Compat has no criteria; FE_TEXTS also go to the front end
  Icons/*              UpdateIcons; Aliases and Notifications borrow official icons, which exist only in game, so they run
                       in game only, after the others
  Scripts/*.lua        AddGameplayScripts
  UI/*.xml, UI/*.lua   AddUserInterfaces (InGame) + ImportFiles; UI/*_Heroes.* in own actions with the Heroes criteria;
                       no official UI context is ever replaced
  Platforms/*/Audio/   UpdateAudio lists only the Windows ini
An action with no files is not written. Run after adding or removing a file:  python tools/gen_civ6proj.py [--check]
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
NAME = "TSODTalrondeEmpire"
P = "TsoDTL"
MOD_GUID = "b2076a79-a97c-4a10-9bf3-f3249ae961fd"
PROJECT_GUID = "72b4b6a5-7d1c-4878-8c39-e160138d7b1d"
AUTHORS = "Brus Gwyn Fuchkyo"
COMPAT = {  # filename suffix -> (criteria id, GUID of the other mod)
    "Heroes": ("HeroesMode", "8424840C-92EF-4426-A9B4-B4E0CB818049"),  # Babylon pack; also needs GAMEMODE_HEROES = 1 (see build_actions)
}
SUFFIX_RE = re.compile(r"_(Heroes)$")
HEROES_FILES = (f"{P}_Icons_Heroes", f"{P}_Text_Heroes")  # Icons/ and Texts/ files that load only with the Heroes criteria
OFFICIAL_ICONS = (f"{P}_Icons_Aliases", f"{P}_Icons_Notifications")  # Icons/ files that point at official icons or atlases
TYPES_SHELL = ("Civilization", "Leader_Andar", "Leader_Heragor", "Leader_Enya")  # Core files at 18000; the rest of Core at 18100
FE_TEXTS = ("CivLeader", "CivTrait", "LeaderTrait", "MithrilVault", "ExtremeArena", "Dragon")
LATE_ORDER = 100000  # Core/TsoDTL_Dynamic.sql and its text read the districts, resources and names of the mods loaded before
DEPENDENCIES = [
    ("Expansion: Gathering Storm", "4873eb62-8ccc-4574-b784-dda455e74e68"),
    ("Expansion: Rise and Fall", "1B28771A-C749-434B-9053-D1380C553DE9"),
]
XP2 = f"{P}_Expansion2"
HEROES = f"{P}_HeroesMode"


def files(sub, *exts):
    d = SRC / sub
    if not d.is_dir():
        return []
    return sorted(f"{sub}/{f.name}" for f in d.iterdir() if f.is_file() and f.suffix.lower() in exts)


def audio_files():
    return sorted(p.relative_to(SRC).as_posix() for p in (SRC / "Platforms").glob("*/Audio/**/*") if p.is_file())


def stem(path):
    return Path(path).stem


def short(path):
    return stem(path).removeprefix(f"{P}_")


def compat_of(path):
    m = SUFFIX_RE.search(stem(path))
    return m.group(1) if m else None


def action(kind, aid, order, items, criteria=None, props=""):
    if not items:
        return ""
    crit = f' criteria="{criteria}"' if criteria else ""
    body = "".join(f"<File>{i}</File>" for i in items)
    return f'<{kind} id="{aid}"{crit}><Properties><LoadOrder>{order}</LoadOrder>{props}</Properties>{body}</{kind}>'


def build_actions():
    core = files("Core", ".sql")
    colors = [f for f in core if short(f) == "Colors"]
    config = [f for f in core if short(f) == "Config"]
    plain = [f for f in core if f not in colors and f not in config]
    shell = [f for f in plain if short(f) in TYPES_SHELL]
    belief = [f for f in plain if short(f).startswith("Belief")]
    late = [f for f in plain if short(f) == "Dynamic"]
    rest = [f for f in plain if f not in shell and f not in belief and f not in late]
    texts = files("Texts", ".sql")
    texts_compat = [f for f in texts if stem(f) == f"{P}_Text_Compat"]
    texts_heroes = [f for f in texts if stem(f) in HEROES_FILES]
    texts_late = [f for f in texts if stem(f) == f"{P}_Text_Dynamic"]
    texts_main = [f for f in texts if f not in texts_compat and f not in texts_heroes and f not in texts_late]
    fe_texts = [f for f in texts_main if stem(f).removeprefix(f"{P}_Text_") in FE_TEXTS]
    icon_files = files("Icons", ".xml", ".sql")
    heroes_icons = [f for f in icon_files if stem(f) in HEROES_FILES]
    official_icons = [f for f in icon_files if stem(f) in OFFICIAL_ICONS]
    icons = [f for f in icon_files if f not in heroes_icons and f not in official_icons]
    scripts = files("Scripts", ".lua")
    ui_xml = files("UI", ".xml")
    ui_import = ui_xml + files("UI", ".lua")
    ui_heroes = [f for f in ui_import if compat_of(f) == "Heroes"]
    art = ["(Mod Art Dependency File)"] if files("ArtDefs", ".artdef") or files("XLPs", ".xlp") else []

    ig = [
        action("UpdateDatabase", f"{P}_IG_Types", 18000, shell, XP2),
        action("UpdateDatabase", f"{P}_IG_Core", 18100, rest, XP2),
        action("UpdateColors", f"{P}_IG_Colors", 18100, colors),
        action("UpdateDatabase", f"{P}_IG_Belief", 18200, belief, XP2),
        action("UpdateText", f"{P}_IG_Text", 18300, texts_main),
        action("UpdateIcons", f"{P}_IG_Icons", 18300, icons),
        action("UpdateIcons", f"{P}_IG_Icons_Official", 18310, official_icons),
        action("UpdateArt", f"{P}_IG_Art", 18300, art),
        action("ImportFiles", f"{P}_IG_ImportLib", 18300, files("Lib", ".lua"), XP2),
        action("AddGameplayScripts", f"{P}_IG_Scripts", 18400, scripts, XP2),
        action("ImportFiles", f"{P}_IG_ImportUI", 18400, [f for f in ui_import if f not in ui_heroes], XP2),
        action("ImportFiles", f"{P}_IG_ImportUI_Heroes", 18400, ui_heroes, HEROES),
        action("UpdateAudio", f"{P}_IG_Audio", 18400,
               [f for f in audio_files() if f.startswith("Platforms/Windows/Audio/") and f.endswith(".ini")]),
    ]
    for x in ui_xml:
        criteria = HEROES if x in ui_heroes else XP2
        ig.append(action("AddUserInterfaces", f"{P}_IG_UI_{short(x)}", 18400, [x], criteria, "<Context>InGame</Context>"))
    used = {f for f in files("Compat", ".sql") if compat_of(f) is None}
    ig.append(action("UpdateDatabase", f"{P}_IG_Compat", 18700, sorted(used), XP2))
    for key, (cid, _) in COMPAT.items():
        grp = [f for f in files("Compat", ".sql", ".lua") if compat_of(f) == key]
        sql = [f for f in grp if f.endswith(".sql")]
        lua = [f for f in grp if f.endswith(".lua")]
        ig.append(action("UpdateDatabase", f"{P}_IG_Compat_{key}", 18700, sql, f"{P}_{cid}"))
        ig.append(action("AddGameplayScripts", f"{P}_IG_CompatScripts_{key}", 18700, lua, f"{P}_{cid}"))
        used |= set(grp)
    ig.append(action("UpdateText", f"{P}_IG_Text_Compat", 18700, texts_compat))
    ig.append(action("UpdateText", f"{P}_IG_Text_Heroes", 18700, texts_heroes, HEROES))
    ig.append(action("UpdateDatabase", f"{P}_IG_Dynamic", LATE_ORDER, late, XP2))
    ig.append(action("UpdateText", f"{P}_IG_Text_Dynamic", LATE_ORDER, texts_late))
    ig.append(action("UpdateIcons", f"{P}_IG_Icons_Heroes", 18700, heroes_icons, HEROES))

    fe = [
        action("UpdateDatabase", f"{P}_FE_Config", 18000, config),
        action("UpdateColors", f"{P}_FE_Colors", 18100, colors),
        action("UpdateText", f"{P}_FE_Text", 18300, fe_texts),
        action("UpdateIcons", f"{P}_FE_Icons", 18300, icons),
        action("UpdateArt", f"{P}_FE_Art", 18300, art),
    ]
    crit = [f'<Criteria id="{XP2}"><RuleSetInUse>RULESET_EXPANSION_2</RuleSetInUse></Criteria>']
    for key, (cid, guid) in COMPAT.items():
        extra = ""
        if key == "Heroes":  # Heroes & Legends game mode switched on in the game setup
            extra = ('<ConfigurationValueMatches><Group>Game</Group><ConfigurationId>GAMEMODE_HEROES</ConfigurationId>'
                     '<Value>1</Value></ConfigurationValueMatches>')
        crit.append(f'<Criteria id="{P}_{cid}"><ModInUse>{guid}</ModInUse>'
                    f'<RuleSetInUse>RULESET_EXPANSION_2</RuleSetInUse>{extra}</Criteria>')
    stray = [f for f in files("Compat", ".sql", ".lua") if f not in used]
    if stray:
        sys.exit(f"Compat scripts that are neither .sql nor end in _Heroes: {stray}")
    return "<ActionCriteria>" + "".join(crit) + "</ActionCriteria>", "".join(ig), "".join(fe)


CONTENT_DIRS = (("Core", (".sql",)), ("Compat", (".sql", ".lua")), ("Texts", (".sql",)), ("Icons", (".xml", ".sql")),
                ("Lib", (".lua",)), ("Scripts", (".lua",)), ("UI", (".xml", ".lua")), ("ArtDefs", (".artdef",)), ("XLPs", (".xlp",)))


def content_files():
    out = []
    for sub, exts in CONTENT_DIRS:
        out += [f.replace("/", "\\") for f in files(sub, *exts)]
    return out + [f.replace("/", "\\") for f in audio_files()]


MOD_TEXT = (
    '<LocalizedText>'
    '<Text id="LOC_TSOD_TALRONDE_MOD_TITLE"><en_US>[Sword of Dawnbreaker (SoD)] Talronde Civilization</en_US>'
    '<zh_Hans_CN>《黎明之剑》塔尔隆德文明</zh_Hans_CN></Text>'
    '<Text id="LOC_TSOD_TALRONDE_MOD_TEASER"><en_US>New Civilization and Leaders - Talronde, led by Speaker Andar, '
    'Heragor or Enya, from the web novel Sword of Dawnbreaker.</en_US>'
    '<zh_Hans_CN>新文明和领袖——由安达尔、赫拉戈尔或恩雅领导的塔尔隆德文明</zh_Hans_CN></Text>'
    '<Text id="LOC_TSOD_TALRONDE_MOD_DESCRIPTION"><en_US>This MOD adds the civilization Talronde from the online '
    'novel "Sword of Dawnbreaker", with three leaders: Speaker Andar, Heragor and Enya.[NEWLINE][NEWLINE]Requires the '
    'Gathering Storm ruleset and Rise and Fall.</en_US>'
    '<zh_Hans_CN>此模组添加了来自网络小说《黎明之剑》的文明“塔尔隆德”，领袖为安达尔、赫拉戈尔和恩雅三位。[NEWLINE][NEWLINE]'
    '需要《风云变幻》规则集与《迭起兴衰》。</zh_Hans_CN></Text>'
    '</LocalizedText>'
)


def proj():
    crit, ig, fe = build_actions()
    folders = "".join(f'    <Folder Include="{d}\\" />\n' for d in
                      ("ArtDefs", "Compat", "Core", "Icons", "Lib", "Scripts", "Texts", "UI", "XLPs") if (SRC / d).is_dir())
    items = "".join(f'    <Content Include="{c}">\n      <SubType>Content</SubType>\n    </Content>\n'
                    for c in content_files())
    deps = "\n".join(f'  <Dependency type="Dlc" title="{t}" id="{i}" />' for t, i in DEPENDENCIES)
    return f'''﻿<?xml version="1.0" encoding="utf-8"?>
<Project ToolsVersion="12.0" DefaultTargets="Default" xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
  <PropertyGroup>
    <Configuration Condition=" '$(Configuration)' == '' ">Default</Configuration>
    <Name>LOC_TSOD_TALRONDE_MOD_TITLE</Name>
    <Guid>{MOD_GUID}</Guid>
    <ProjectGuid>{PROJECT_GUID}</ProjectGuid>
    <ModVersion>1</ModVersion>
    <Teaser>LOC_TSOD_TALRONDE_MOD_TEASER</Teaser>
    <Description>LOC_TSOD_TALRONDE_MOD_DESCRIPTION</Description>
    <AffectsSavedGames>true</AffectsSavedGames>
    <SupportsSinglePlayer>true</SupportsSinglePlayer>
    <SupportsMultiplayer>true</SupportsMultiplayer>
    <SupportsHotSeat>true</SupportsHotSeat>
    <CompatibleVersions>2.0</CompatibleVersions>
    <ActionCriteriaData><![CDATA[{crit}]]></ActionCriteriaData>
    <InGameActionData><![CDATA[<InGameActions>{ig}</InGameActions>]]></InGameActionData>
    <FrontEndActionData><![CDATA[<FrontEndActions>{fe}</FrontEndActions>]]></FrontEndActionData>
    <LocalizedTextData><![CDATA[{MOD_TEXT}]]></LocalizedTextData>
    <AssemblyName>{NAME}</AssemblyName>
    <RootNamespace>{NAME}</RootNamespace>
    <Authors>{AUTHORS}</Authors>
    <AssociationData><![CDATA[<Associations>
{deps}
</Associations>]]></AssociationData>
    <SpecialThanks>
    </SpecialThanks>
    <Homepage>
    </Homepage>
  </PropertyGroup>
  <PropertyGroup Condition=" '$(Configuration)' == 'Default' ">
    <OutputPath>.</OutputPath>
  </PropertyGroup>
  <ItemGroup>
{folders}  </ItemGroup>
  <ItemGroup>
{items}  </ItemGroup>
  <Import Project="$(MSBuildLocalExtensionPath)Civ6.targets" />
</Project>
'''


def main():
    out = SRC / f"{NAME}.civ6proj"
    text = proj()
    if "--check" in sys.argv:
        same = out.exists() and out.read_text(encoding="utf-8") == text
        print("up to date" if same else "OUT OF DATE")
        sys.exit(0 if same else 1)
    out.write_text(text, encoding="utf-8", newline="\n")
    print(f"wrote {out.relative_to(ROOT)} ({len(content_files())} content files)")


if __name__ == "__main__":
    main()
