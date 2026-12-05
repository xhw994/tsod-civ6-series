#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Regenerates src/TSODSilverEmpire.civ6proj from the files that exist under src/.

Registration is by convention, so adding a source file never needs a hand edit:
  Core/*.sql        UpdateDatabase (Civilization/Leader first, Agenda_AI and Religion_* later)
  Core/*_Colors.sql UpdateColors; Config and Config_Amorn go to the front end
  Compat/*_<Mod>.*  own action, criteria = ModInUse <that mod's GUID>
  Texts/*.sql       UpdateText (Text_Compat has no criteria); FE_TEXTS also go to the front end
  Icons/*           UpdateIcons; Amorn data, colors and icons share the in-game option criterion
  Scripts/*.lua     AddGameplayScripts
  UI/*.xml          AddUserInterfaces (InGame); UI/UnitPanel_TsoDSE.lua -> ReplaceUIScript
  Platforms/*/Audio content (tools/dawn_speech_bank.json makes it); UpdateAudio lists only the Windows ini
Run after adding or removing a file:  python tools/gen_civ6proj.py [--check]
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
NAME = "TSODSilverEmpire"
P = "TsoDSE"
MOD_GUID = "ee886c1e-b449-4f75-8fd6-c130914b33d6"
PROJECT_GUID = "a4269b48-43b7-4815-af9e-06d961171d13"
AUTHORS = "Brus Gwyn Fuchkyo"
COMPAT = {  # filename suffix -> (criteria id, GUID of the other series mod)
    "Cecil": ("ModCecil", "4883e185-c2d7-4031-aae3-b67e4e885a24"),
    "Typhon": ("ModTyphon", "1e55d0b1-f5d9-48d4-a9b4-32e488b7bf21"),
    "DreamCity": ("ModDreamCity", "3b138c5a-bb00-42ce-9ae2-2186fbd5595b"),
    "Sorin": ("ModSorin", "286fcfa0-3cbe-4b1b-a917-66e252b6e986"),  # Sorin Giant Tree wonder
    "Heroes": ("HeroesMode", "8424840C-92EF-4426-A9B4-B4E0CB818049"),  # Babylon pack; also needs GAMEMODE_HEROES = 1 (see build_actions)
}
HEROES_FILES = (f"{P}_Icons_Heroes", f"{P}_Text_Heroes")  # Icons/ and Texts/ files that load only with the Heroes criteria
TYPES_SHELL = ("Civilization", "Leader")  # Core files at 16000; everything else in Core at 16100
FE_TEXTS = ("CivLeader", "CivTrait", "LeaderTrait", "District", "Ranger", "Watchtower", "StarTemple", "Amorn")
DEPENDENCIES = [
    ("Expansion: Gathering Storm", "4873eb62-8ccc-4574-b784-dda455e74e68"),
    ("Expansion: Rise and Fall", "1B28771A-C749-434B-9053-D1380C553DE9"),
]
XP2 = f"{P}_Expansion2"
AMORN = f"{P}_AmornReligion"


def files(sub, *exts):
    d = SRC / sub
    if not d.is_dir():
        return []
    return sorted(f"{sub}/{f.name}" for f in d.iterdir() if f.is_file() and f.suffix.lower() in exts)


def audio_files():
    return sorted(p.relative_to(SRC).as_posix() for p in (SRC / "Platforms").glob("*/Audio/**/*") if p.is_file())


def stem(path):
    return Path(path).stem


def compat_of(path):
    m = re.search(r"_(Cecil|Typhon|DreamCity|Sorin|Heroes)$", stem(path))
    return m.group(1) if m else None


def action(kind, aid, order, items, criteria=None, props=""):
    if not items:
        return ""
    crit = f' criteria="{criteria}"' if criteria else ""
    body = "".join(f"<File>{i}</File>" for i in items)
    return f'<{kind} id="{aid}"{crit}><Properties><LoadOrder>{order}</LoadOrder>{props}</Properties>{body}</{kind}>'


def build_actions():
    core = files("Core", ".sql")
    amorn_colors = [f for f in core if stem(f) == f"{P}_Religion_Amorn_Colors"]
    colors = [f for f in core if "_Colors" in stem(f) and f not in amorn_colors]
    config = [f for f in core if stem(f) in (f"{P}_Config", f"{P}_Config_Amorn")]
    plain = [f for f in core if f not in colors and f not in amorn_colors and f not in config]
    shell = [f for f in plain if stem(f).removeprefix(f"{P}_") in TYPES_SHELL]
    agenda = [f for f in plain if stem(f) == f"{P}_Agenda_AI"]
    amorn_data = [f for f in plain if stem(f) == f"{P}_Religion_Amorn"]
    religion = [f for f in plain if "_Religion_" in stem(f) and f not in amorn_data]
    rest = [f for f in plain if f not in shell and f not in agenda and f not in religion and f not in amorn_data]
    texts = files("Texts", ".sql")
    texts_compat = [f for f in texts if stem(f) == f"{P}_Text_Compat"]
    texts_heroes = [f for f in texts if stem(f) in HEROES_FILES]
    texts_main = [f for f in texts if f not in texts_compat and f not in texts_heroes]
    fe_texts = [f for f in texts_main if stem(f).removeprefix(f"{P}_Text_") in FE_TEXTS]
    icon_files = files("Icons", ".xml", ".sql")
    amorn_icons = [f for f in icon_files if stem(f) == f"{P}_Icons_Amorn"]
    heroes_icons = [f for f in icon_files if stem(f) in HEROES_FILES]
    icons = [f for f in icon_files if f not in amorn_icons and f not in heroes_icons]
    scripts = files("Scripts", ".lua")
    ui_xml = files("UI", ".xml")
    ui_lua = files("UI", ".lua")
    panel = [f for f in ui_lua if stem(f) == "UnitPanel_TsoDSE"]
    heroes_popup = [f for f in ui_lua if stem(f) == "HeroesPopup_TsoDSE"]  # Heroes mode only: official popup script plus our portrait row
    heroes_flags = [f for f in ui_lua if stem(f) == "UnitFlagManager_TsoDSE"]  # Heroes mode only: no flag on the parked hero
    art = ["(Mod Art Dependency File)"] if files("ArtDefs", ".artdef") or files("XLPs", ".xlp") else []
    ui_import = ui_xml + [f for f in ui_lua if f not in panel and f not in heroes_popup and f not in heroes_flags]

    ig = [
        action("UpdateDatabase", f"{P}_IG_Types", 16000, shell, XP2),
        action("UpdateDatabase", f"{P}_IG_Core", 16100, rest, XP2),
        action("UpdateDatabase", f"{P}_IG_Agenda_AI", 16110, agenda, XP2),
        action("UpdateDatabase", f"{P}_IG_Religion", 16200, religion, XP2),
        action("UpdateDatabase", f"{P}_IG_AmornData", 16200, amorn_data, AMORN),
        action("UpdateColors", f"{P}_IG_Colors", 16000, colors),
        action("UpdateColors", f"{P}_IG_AmornColors", 16200, amorn_colors, AMORN),
        action("UpdateText", f"{P}_IG_Text", 16300, texts_main),
        action("UpdateIcons", f"{P}_IG_Icons", 16300, icons),
        action("UpdateIcons", f"{P}_IG_AmornIcons", 16300, amorn_icons, AMORN),
        action("UpdateArt", f"{P}_IG_Art", 16300, art),
        action("AddGameplayScripts", f"{P}_IG_Scripts", 16400, scripts, XP2),
        action("ImportFiles", f"{P}_IG_ImportUI", 16400, ui_import, XP2),
        action("UpdateAudio", f"{P}_IG_Audio", 16400,
               [f for f in audio_files() if f.startswith("Platforms/Windows/Audio/") and f.endswith(".ini")]),
    ]
    for x in ui_xml:
        ig.append(action("AddUserInterfaces", f"{P}_IG_UI_{stem(x).removeprefix(P + '_')}", 16400, [x], XP2,
                         "<Context>InGame</Context>"))
    if panel:
        ig.append(f'<ReplaceUIScript id="{P}_IG_ReplaceUnitPanel" criteria="{XP2}"><Properties><LoadOrder>210000</LoadOrder>'
                  f'<LuaContext>UnitPanel</LuaContext><LuaReplace>{panel[0]}</LuaReplace></Properties></ReplaceUIScript>')
        ig.append(action("ImportFiles", f"{P}_IG_ImportUnitPanel", 210000, panel, XP2))
    if heroes_popup:
        ig.append(f'<ReplaceUIScript id="{P}_IG_ReplaceHeroesPopup" criteria="{P}_HeroesMode"><Properties><LoadOrder>210000</LoadOrder>'
                  f'<LuaContext>HeroesPopup</LuaContext><LuaReplace>{heroes_popup[0]}</LuaReplace></Properties></ReplaceUIScript>')
        ig.append(action("ImportFiles", f"{P}_IG_ImportHeroesPopup", 210000, heroes_popup, f"{P}_HeroesMode"))
    if heroes_flags:  # loads after the Barbarian Clans replacement of the same context and includes it when that mode is on
        ig.append(f'<ReplaceUIScript id="{P}_IG_ReplaceUnitFlags_Heroes" criteria="{P}_HeroesMode"><Properties><LoadOrder>210000</LoadOrder>'
                  f'<LuaContext>UnitFlagManager</LuaContext><LuaReplace>{heroes_flags[0]}</LuaReplace></Properties></ReplaceUIScript>')
        ig.append(action("ImportFiles", f"{P}_IG_ImportUnitFlags_Heroes", 210000, heroes_flags, f"{P}_HeroesMode"))
    used = set()
    for key, (cid, _) in COMPAT.items():
        grp = [f for f in files("Compat", ".sql", ".lua") if compat_of(f) == key]
        sql = [f for f in grp if f.endswith(".sql")]
        lua = [f for f in grp if f.endswith(".lua")]
        ig.append(action("UpdateDatabase", f"{P}_IG_Compat_{key}", 17100, sql, f"{P}_{cid}"))
        ig.append(action("AddGameplayScripts", f"{P}_IG_CompatScripts_{key}", 17100, lua, f"{P}_{cid}"))
        used |= set(grp)
    ig.append(action("UpdateText", f"{P}_IG_Text_Compat", 17100, texts_compat))
    ig.append(action("UpdateText", f"{P}_IG_Text_Heroes", 17100, texts_heroes, f"{P}_HeroesMode"))
    ig.append(action("UpdateIcons", f"{P}_IG_Icons_Heroes", 17100, heroes_icons, f"{P}_HeroesMode"))

    fe = [
        action("UpdateDatabase", f"{P}_FE_Config", 16000, config),
        action("UpdateColors", f"{P}_FE_Colors", 16000, colors),
        action("UpdateText", f"{P}_FE_Text", 16300, fe_texts),
        action("UpdateIcons", f"{P}_FE_Icons", 16300, icons),
        action("UpdateArt", f"{P}_FE_Art", 16300, art),
    ]
    crit = [f'<Criteria id="{XP2}"><RuleSetInUse>RULESET_EXPANSION_2</RuleSetInUse></Criteria>']
    if amorn_data or amorn_colors or amorn_icons:
        crit.append(f'<Criteria id="{AMORN}"><RuleSetInUse>RULESET_EXPANSION_2</RuleSetInUse>'
                    '<ConfigurationValueMatches><Group>Game</Group><ConfigurationId>TSOD_SILVER_AMORN_RELIGION</ConfigurationId>'
                    '<Value>1</Value></ConfigurationValueMatches></Criteria>')
    for key, (cid, guid) in COMPAT.items():
        extra = ""
        if key == "Heroes":  # Heroes & Legends game mode switched on in the game setup
            extra = ('<ConfigurationValueMatches><Group>Game</Group><ConfigurationId>GAMEMODE_HEROES</ConfigurationId>'
                     '<Value>1</Value></ConfigurationValueMatches>')
        crit.append(f'<Criteria id="{P}_{cid}"><ModInUse>{guid}</ModInUse>'
                    f'<RuleSetInUse>RULESET_EXPANSION_2</RuleSetInUse>{extra}</Criteria>')
    stray = [f for f in files("Compat", ".sql", ".lua") if f not in used]
    if stray:
        sys.exit(f"Compat files without a _Cecil/_Typhon/_DreamCity/_Sorin/_Heroes suffix: {stray}")
    return "<ActionCriteria>" + "".join(crit) + "</ActionCriteria>", "".join(ig), "".join(fe)


def content_files():
    out = []
    for sub, exts in (("Core", (".sql",)), ("Compat", (".sql", ".lua")), ("Texts", (".sql",)), ("Icons", (".xml", ".sql")),
                      ("Scripts", (".lua",)), ("UI", (".xml", ".lua")), ("ArtDefs", (".artdef",)), ("XLPs", (".xlp",))):
        out += [f.replace("/", "\\") for f in files(sub, *exts)]
    return out + [f.replace("/", "\\") for f in audio_files()]


MOD_TEXT = (
    '<LocalizedText>'
    '<Text id="LOC_TSOD_SILVER_EMPIRE_MOD_TITLE"><en_US>[Sword of Dawnbreaker] Silver Empire Civilization</en_US>'
    '<zh_Hans_CN>《黎明之剑》白银帝国文明</zh_Hans_CN></Text>'
    '<Text id="LOC_TSOD_SILVER_EMPIRE_MOD_TEASER"><en_US>New Civilization and Leader - Silver Empire led by '
    'Belsetia Morningstar, from the web novel Sword of Dawnbreaker.</en_US>'
    '<zh_Hans_CN>新文明和领袖——贝尔塞提娅·晨星领导的白银帝国文明</zh_Hans_CN></Text>'
    '<Text id="LOC_TSOD_SILVER_EMPIRE_MOD_DESCRIPTION"><en_US>This MOD adds the civilization Silver Empire from the online '
    'novel "Sword of Dawnbreaker", led by Empress Belsetia Morningstar.[NEWLINE][NEWLINE]Requires the Gathering Storm ruleset '
    'and Rise and Fall.</en_US>'
    '<zh_Hans_CN>此模组添加了来自网络小说《黎明之剑》的文明“白银帝国”，领袖为女皇贝尔塞提娅·晨星。[NEWLINE][NEWLINE]'
    '需要《风云变幻》规则集与《迭起兴衰》。</zh_Hans_CN></Text>'
    '</LocalizedText>'
)


def proj():
    crit, ig, fe = build_actions()
    folders = "".join(f'    <Folder Include="{d}\\" />\n' for d in
                      ("ArtDefs", "Compat", "Core", "Icons", "Scripts", "Texts", "UI", "XLPs"))
    items = "".join(f'    <Content Include="{c}">\n      <SubType>Content</SubType>\n    </Content>\n'
                    for c in content_files())
    deps = "\n".join(f'  <Dependency type="Dlc" title="{t}" id="{i}" />' for t, i in DEPENDENCIES)
    return f'''﻿<?xml version="1.0" encoding="utf-8"?>
<Project ToolsVersion="12.0" DefaultTargets="Default" xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
  <PropertyGroup>
    <Configuration Condition=" '$(Configuration)' == '' ">Default</Configuration>
    <Name>LOC_TSOD_SILVER_EMPIRE_MOD_TITLE</Name>
    <Guid>{MOD_GUID}</Guid>
    <ProjectGuid>{PROJECT_GUID}</ProjectGuid>
    <ModVersion>1</ModVersion>
    <Teaser>LOC_TSOD_SILVER_EMPIRE_MOD_TEASER</Teaser>
    <Description>LOC_TSOD_SILVER_EMPIRE_MOD_DESCRIPTION</Description>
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
