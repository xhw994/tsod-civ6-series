"""Patch only Amber's art in a copy of the installed Cecil mod."""

from copy import deepcopy
import hashlib
import json
from pathlib import Path
import shutil
import sys
import xml.etree.ElementTree as ET

from stage_scout import (ASSET, MEMBER, PACKAGE, UNIT, UNIT_BINS, collection, configure_spec,
                         ensure_reference, named, read, set_amber_members, value, write)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def art_overlay(amber, base):
    roots = base.find('m_RootCollections')
    patch = amber.find('m_RootCollections')
    member_set = collection(roots, 'UnitMemberTypes')
    member = named(collection(patch, 'UnitMemberTypes'), MEMBER)
    for prior in member_set.findall('Element'):
        if prior.find('m_Name').get('text') == MEMBER:
            member_set.remove(prior)
    member_set.append(deepcopy(member))
    bins = collection(roots, 'UnitAttachmentBins')
    for armor in bins.findall('Element'):
        children = armor.find('m_ChildCollections')
        for group_set in children.findall('Element'):
            for group in group_set.findall('Element'):
                if group.find('m_Name').get('text') == ASSET:
                    group_set.remove(group)
            if not group_set.findall('Element'):
                children.remove(group_set)
        if not len(children) and armor.find('m_Name').get('text') == 'Armor':
            bins.remove(armor)
    set_amber_members(named(collection(roots, 'Units'), UNIT))
    return base


def dependency_overlay(active):
    target = active.find('LibraryDependencies')
    old = next((el for el in target.findall('Element') if el.find('LibraryName').get('text') == 'Unit'), None)
    if old is None:
        old = ET.SubElement(target, 'Element')
        ET.SubElement(old, 'LibraryName', text='Unit')
        ET.SubElement(old, 'PackageDependencies')
    ensure_reference(old.find('PackageDependencies'), PACKAGE + '.blp')
    units = named(active.find('SystemDependencies'), 'Units', 'ConsumerName')
    ensure_reference(units.find('ArtDefDependencyPaths'), UNIT_BINS)
    dependencies = active.find('ArtDefDependencies')
    bin_def = next((node for node in dependencies.findall('Element')
                    if node.find('ArtDefPath').get('text') == UNIT_BINS), None)
    if bin_def is None:
        bin_def = ET.SubElement(dependencies, 'Element')
        ET.SubElement(bin_def, 'ArtDefPath', text=UNIT_BINS)
        ET.SubElement(bin_def, 'ArtDefDependencyPaths')
    ensure_reference(bin_def.find('ArtDefDependencyPaths'), 'Units.artdef')
    return active


def build(active, civ6):
    local = civ6 / '_local'
    source = local / 'p'
    cooked = local / 's'
    candidate = civ6 / 'test-package' / active.name
    if candidate.exists():
        raise FileExistsError(f'Candidate already exists at {candidate}')
    shutil.copytree(active, candidate)
    candidate_art = next(path for path in candidate.iterdir() if path.name.lower() == 'artdefs')
    unit_file = candidate_art / 'Units.artdef'
    staged_units = read(source / 'ArtDefs/Units.artdef')
    cooked_units = read(cooked / 'ArtDefs/Units.artdef')
    member = named(collection(cooked_units.find('m_RootCollections'), 'UnitMemberTypes'), MEMBER)
    variants = collection(named(collection(member.find('m_ChildCollections'), 'Cultures'), 'Any')
                          .find('m_ChildCollections'), 'Variations')
    variant = named(variants, 'A')
    assert named(collection(variant.find('m_ChildCollections'), 'Attachments'), 'Armor') is not None
    write(art_overlay(staged_units, read(unit_file)), unit_file)
    staged_bin = read(cooked / 'ArtDefs' / UNIT_BINS)
    armor = named(collection(staged_bin.find('m_RootCollections'), 'UnitAttachmentBins'), 'Armor')
    group = named(collection(armor.find('m_ChildCollections'), 'Groups'), ASSET)
    entry = value(group, 'Asset')
    assert entry.find('m_EntryName').get('text') == ASSET
    bin_file = candidate_art / UNIT_BINS
    if bin_file.exists():
        existing_bin = read(bin_file)
        existing_armor = named(collection(existing_bin.find('m_RootCollections'), 'UnitAttachmentBins'), 'Armor')
        groups = collection(existing_armor.find('m_ChildCollections'), 'Groups')
        for prior in groups.findall('Element'):
            if prior.find('m_Name').get('text') == ASSET:
                groups.remove(prior)
        groups.append(deepcopy(group))
        staged_bin = existing_bin
    write(staged_bin, bin_file)

    dep, = candidate.glob('*.dep')
    write(dependency_overlay(read(dep)), dep)
    spec, = candidate.glob('*.Art.xml')
    art = read(spec)
    configure_spec(art)
    write(art, spec)
    modinfo, = candidate.glob('*.modinfo')
    mod = read(modinfo)
    files = mod.find('Files')
    bin_path = bin_file.relative_to(candidate).as_posix()
    if not any(file.text == bin_path for file in files.findall('File')):
        ET.SubElement(files, 'File').text = bin_path
        write(mod, modinfo)

    files_touched = {path.relative_to(candidate).as_posix() for path in (dep, spec, unit_file, bin_file, modinfo)}
    for platform in ('Windows', 'MacOS'):
        prefix = Path('Platforms') / platform / 'BLPs'
        cooked_root = cooked / prefix
        entries = [Path(PACKAGE + '.blp')]
        entries.extend(path.relative_to(cooked_root) for path in (cooked_root / 'SHARED_DATA').iterdir())
        assert any('DiffuseTint' in path.name for path in entries)
        for entry in entries:
            relative = prefix / entry
            dest = candidate / relative
            dest.parent.mkdir(parents=True, exist_ok=True)
            if not dest.exists() or digest(cooked / relative) != digest(dest):
                assert not dest.exists() or ASSET.lower() in dest.name.lower(), relative
                shutil.copy2(cooked / relative, dest)
                files_touched.add(relative.as_posix())

    originals = {path.relative_to(active).as_posix(): digest(path) for path in active.rglob('*') if path.is_file()}
    after = {path.relative_to(candidate).as_posix(): digest(path) for path in candidate.rglob('*') if path.is_file()}
    patched = {path for path in originals if after.get(path) != originals[path]}
    assets = set(after) - set(originals)
    assert patched | assets <= files_touched and not set(originals) - set(after)
    report = {'patch': {path: after[path] for path in sorted(patched)},
              'original': {path: originals[path] for path in sorted(patched)},
              'new': {path: after[path] for path in sorted(assets)},
              'unchanged_files': len(originals) - len(patched)}
    (civ6 / 'test-package-verification.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    print(candidate)
    print(f'{len(patched)} art references patched, {len(assets)} cooked files added, {report["unchanged_files"]} base files identical')


if __name__ == '__main__':
    build(*(Path(arg).resolve() for arg in sys.argv[1:]))
