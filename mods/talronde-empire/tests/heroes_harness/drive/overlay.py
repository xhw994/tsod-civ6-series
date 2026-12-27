"""Probe overlay for a scratch build (#79): the cooked art of a Windows build, the two official UI replacements (configs C and D), another human
model (P4) and the loose DDS textures (P6).

Usage: overlay.py <scratch mod dir> --art <cooked mod dir> [--replace] [--model himiko|merchant|spy] [--loose-dds]
"""
import argparse
import copy
import os
import shutil
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
HARNESS = HERE.parent
SRC = HARNESS.parents[1] / 'src'
CRITERIA, ORDER = 'TsoDTL_HeroesMode', 210100        # above Silver's replacements (210000)
ID = 'TSOD_TALRONDE_HEROES_PROBE_'
DDS = ('Heroes105_Melita.dds', 'Heroes_Melita.dds', 'ICON_UNIT_TSOD_TALRONDE_MELITA_256.dds', 'ICON_UNIT_TSOD_TALRONDE_MELITA_PORTRAIT_256.dds')


def add_file(mod, rel):
    files = mod.find('Files')
    if not any((f.text or '') == rel for f in files):
        ET.SubElement(files, 'File').text = rel


def add_action(mod, kind, name, files, **properties):
    act = ET.SubElement(mod.find('InGameActions'), kind, id=ID + name, criteria=CRITERIA)
    props = ET.SubElement(act, 'Properties')
    for key, value in {'LoadOrder': ORDER, **properties}.items():
        ET.SubElement(props, key).text = str(value)
    for f in files:
        ET.SubElement(act, 'File').text = f
        add_file(mod, f)


def art(out, cooked, mod):
    shutil.copy2(cooked / 'TSODTalrondeEmpire.dep', out / 'TSODTalrondeEmpire.dep')
    shutil.copytree(cooked / 'Platforms', out / 'Platforms', dirs_exist_ok=True)
    for f in sorted((out / 'Platforms').rglob('*')):
        if f.is_file():
            add_file(mod, f.relative_to(out).as_posix())


def replace(out, mod):
    files = []
    for context in ('HeroesPopup', 'UnitFlagManager'):
        rel = 'UI/%s_TsoDTL.lua' % context
        shutil.copy2(HARNESS / 'replace' / Path(rel).name, out / rel)
        add_action(mod, 'ReplaceUIScript', 'REPLACE_' + context.upper(), [], LuaContext=context, LuaReplace=rel)
        files.append(rel)
    add_action(mod, 'ImportFiles', 'IMPORT_REPLACE', files)


def member_param(unit):
    """The member reference of a unit entry: the param named Type inside Members."""
    for node in unit.iter('Element'):
        name = node.find('m_ParamName')
        if name is not None and name.get('text') == 'Type':
            return node.find('m_ElementName')
    sys.exit('the unit entry has no member reference')


def collection(root, name):
    for col in root.findall('./m_RootCollections/Element'):
        if col.find('m_CollectionName').get('text') == name:
            return col
    sys.exit('collection %s missing' % name)


def named(col, name):
    for el in col.findall('Element'):
        if el.find('m_Name').get('text') == name:
            return el
    sys.exit('element %s missing' % name)


def model(out, which):
    path = out / 'ArtDefs' / 'Units.artdef'
    tree = ET.parse(path)
    root = tree.getroot()
    ref = member_param(named(collection(root, 'Units'), 'UNIT_TSOD_TALRONDE_HERO_MELITA'))
    if which == 'himiko':
        ref.set('text', 'Himiko')
    elif which == 'spy':
        ref.set('text', 'Spy_Medieval_Female')
    else:                                                # the female Great Merchant in a purple tint of her own
        base = ET.parse(Path(os.environ['CIV6_GAME_DIR']) / 'Base' / 'ArtDefs' / 'Units.artdef').getroot()
        member = copy.deepcopy(named(collection(base, 'UnitMemberTypes'), 'Great_Merchant_Female_Medieval'))
        member.find('m_Name').set('text', 'TSOD_MelitaHuman_Member')
        for node in member.findall('.//m_Values/*'):
            name = node.find('m_ParamName')
            if name is not None and name.get('text') == 'Tint' and node.find('m_ElementName').get('text') == 'GreatPeople_Commercial':
                node.find('m_ElementName').set('text', 'TalrondeMelita_Purple')
                node.find('m_ArtDefPath').set('text', 'Units.artdef')
        tint = copy.deepcopy(named(collection(root, 'UnitTintTypes'), 'TalrondeDragon_Melita'))
        tint.find('m_Name').set('text', 'TalrondeMelita_Purple')
        colors = [v for v in tint.iter('Element') if v.find('m_r') is not None]
        for value, rgb in zip(colors, ((120, 60, 170), (190, 150, 220))):
            for key, channel in zip(('m_r', 'm_g', 'm_b'), rgb):
                value.find(key).text = '%.6f' % channel
        collection(root, 'UnitTintTypes').append(tint)
        collection(root, 'UnitMemberTypes').append(member)
        ref.set('text', 'TSOD_MelitaHuman_Member')
    tree.write(path, encoding='UTF-8', xml_declaration=True)


def loose_dds(out, mod, replaced):
    (out / 'Probe').mkdir(exist_ok=True)
    for name in DDS:
        shutil.copy2(SRC / 'Textures' / name, out / 'Probe' / name)
    add_action(mod, 'ImportFiles', 'IMPORT_DDS', ['Probe/' + name for name in DDS])
    shutil.copy2(HERE / 'p6_icons.sql', out / 'Probe' / 'p6_icons.sql')
    add_action(mod, 'UpdateIcons', 'ICONS_DDS', ['Probe/p6_icons.sql'])
    if replaced:                                         # the popup row is in the replacement, so only C and D can show the popup portrait
        popup = out / 'UI' / 'HeroesPopup_TsoDTL.lua'
        text = popup.read_text(encoding='utf-8')
        old = '= {Normal = "Heroes_Himiko", Expired = "Heroes_Himiko_Expired"};   -- until #80'
        if old not in text:
            sys.exit('the Melita row of the popup replacement changed')
        popup.write_text(text.replace(old, '= {Normal = "Heroes_Melita.dds", Expired = "Heroes_Melita.dds"};   -- P6, until #80'), encoding='utf-8', newline='\n')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('out', type=Path)
    ap.add_argument('--art', type=Path, required=True)
    ap.add_argument('--replace', action='store_true')
    ap.add_argument('--model', choices=('himiko', 'merchant', 'spy'), default='himiko')
    ap.add_argument('--loose-dds', action='store_true')
    a = ap.parse_args()
    modinfo = a.out / 'TSODTalrondeEmpire.modinfo'
    tree = ET.parse(modinfo)
    mod = tree.getroot()
    art(a.out, a.art, mod)
    model(a.out, a.model)
    if a.replace:
        replace(a.out, mod)
    if a.loose_dds:
        loose_dds(a.out, mod, a.replace)
    ET.indent(mod, space='  ')
    modinfo.write_bytes(b'\xef\xbb\xbf' + ET.tostring(mod, encoding='utf-8', xml_declaration=True) + b'\n')
    print('overlay: art from %s, replace=%s, model=%s, loose-dds=%s' % (a.art, a.replace, a.model, a.loose_dds))


if __name__ == '__main__':
    main()
