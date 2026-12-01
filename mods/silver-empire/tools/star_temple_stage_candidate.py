"""Apply the checked Star Temple art to an isolated copy of the installed mod."""
from pathlib import Path
import hashlib
import json
import shutil
import xml.etree.ElementTree as ET


PROJECT = Path(__file__).resolve().parent.parent
OUT = PROJECT / 'models/star-temple/inspection/acceptance-v013/civ6'
LIVE = Path.home() / "Documents/My Games/Sid Meier's Civilization VI/Mods/TSODSilverEmpire"
CANDIDATE = OUT / 'test-package/TSODSilverEmpire'
STAGED = OUT / 'staged'
REL_BLP = 'units/tsod_star_temple.blp'
MOD_ID = 'ee886c1e-b449-4f75-8fd6-c130914b33d6'
UNITS = Path('ArtDefs/Units.artdef')
DEP = Path('TSODSilverEmpire.dep')
MODINFO = Path('TSODSilverEmpire.modinfo')


def hash_tree(root):
    return {file.relative_to(root).as_posix(): hashlib.sha256(file.read_bytes()).hexdigest()
            for file in sorted(root.rglob('*')) if file.is_file()}


def named_unit(root):
    return next(n for n in root.findall('LibraryDependencies/Element')
                if n.find('LibraryName').get('text') == 'Unit')


def write_xml(tree, path):
    ET.indent(tree, space='\t')
    tree.write(path, encoding='utf-8', xml_declaration=True)


live_hashes = hash_tree(LIVE)
units = ET.parse(STAGED / UNITS).getroot()
candidate_refs = {n.get('text') for n in units.iter() if 'text' in n.attrib}
assert {'UNIT_TSOD_SILVER_STAR_TEMPLE', 'TSOD_StarTemple_Member', 'Armor/TSOD_StarTemple', REL_BLP[:-4]} <= candidate_refs
assert {'_MissingArt', 'Armor/GDR_Root', 'Armor/GDR'}.isdisjoint(candidate_refs)
live_units = ET.parse(LIVE / UNITS).getroot()
assert [n.get('text') for n in live_units.findall('m_RootCollections/Element/Element/m_Name')] == ['UNIT_TSOD_SILVER_STAR_TEMPLE']
dep = ET.parse(LIVE / DEP)
cooked_dep = ET.parse(STAGED / DEP)
assert named_unit(cooked_dep).find('PackageDependencies/Element').get('text') == REL_BLP
assert any(n.get('text') == 'Units.artdef' for n in dep.findall('.//ArtDefPath'))
unit_packages = named_unit(dep).find('PackageDependencies')
assert REL_BLP not in [n.get('text') for n in unit_packages]
ET.SubElement(unit_packages, 'Element', text=REL_BLP)

manifest = ET.parse(LIVE / MODINFO)
assert manifest.getroot().get('id') == MOD_ID
assert all(manifest.find(f'{stage}/UpdateArt/File').text == DEP.name for stage in ('FrontEndActions', 'InGameActions'))
registry = manifest.find('Files')
assets = [Path('Platforms') / platform / 'BLPs' / REL_BLP for platform in ('Windows', 'MacOS')]
for path in assets:
    assert (STAGED / path).stat().st_size > 100000
    assert path.as_posix() not in [file.text for file in registry.findall('File')]
    ET.SubElement(registry, 'File').text = path.as_posix()

assert not CANDIDATE.exists(), CANDIDATE
shutil.copytree(LIVE, CANDIDATE)
shutil.copy2(STAGED / UNITS, CANDIDATE / UNITS)
for path in assets:
    (CANDIDATE / path).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(STAGED / path, CANDIDATE / path)
write_xml(dep, CANDIDATE / DEP)
write_xml(manifest, CANDIDATE / MODINFO)

result = hash_tree(CANDIDATE)
new = set(result) - set(live_hashes)
changed = {path for path in live_hashes if result.get(path) != live_hashes[path]}
assert new == {path.as_posix() for path in assets}
assert changed == {path.as_posix() for path in (DEP, MODINFO, UNITS)}
assert live_hashes == hash_tree(LIVE)
(OUT / 'test-package-verification.json').write_text(json.dumps({'mod_id': MOD_ID, 'source_files': len(live_hashes),
    'candidate_files': len(result), 'changed': {k: result[k] for k in sorted(changed)},
    'added': {k: result[k] for k in sorted(new)}, 'source_hashes': live_hashes,
    'candidate_hashes': result}, indent=2), encoding='utf-8')
print(f'Candidate staged at {CANDIDATE}. {len(new)} new files, {len(changed)} changed files, other hashes identical.')
