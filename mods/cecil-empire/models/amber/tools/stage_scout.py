"""Verify Scout skin round-trip, then stage the Civ6 art pantry and local test package."""

import argparse
from collections import Counter
from copy import deepcopy
import hashlib
from io import BytesIO
import json
from pathlib import Path
import shutil
import struct
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image


ASSET = 'TSOD_CE_Amber'
MEMBER = 'TSOD_CE_Amber_Scout'
UNIT = 'UNIT_TSOD_SCOUT_AMBER'
PACKAGE = 'units/tsod_ce_amber'
XLP = ASSET + '.xlp'
UNIT_BINS = 'Unit_Bins.artdef'
ALBEDO_SIZE = 1024  # game color texture; the source atlas stays at 4096


def read(path):
    return ET.parse(path).getroot()


def write(root, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(root, '\t')
    ET.ElementTree(root).write(path, encoding='utf-8', xml_declaration=True)


def named(parent, name, tag='m_Name'):
    return next(child for child in parent.findall('Element')
                if child.find(tag) is not None and child.find(tag).get('text') == name)


def collection(parent, name):
    return named(parent, name, 'm_CollectionName')


def text(node, path, value):
    node.find(path).set('text', value)


def value(node, name):
    return next(param for param in node.iter('Element')
                if param.find('m_ParamName') is not None and param.find('m_ParamName').get('text') == name)


def subset(parent, child):
    for item in parent.findall('Element'):
        if item is not child:
            parent.remove(item)


def ensure_reference(parent, name):
    if not any(node.get('text') == name for node in parent.findall('Element')):
        ET.SubElement(parent, 'Element', text=name)


def geometry_cn6(path):
    rows = path.read_text(encoding='utf-8').splitlines()
    stop = next(i for i, line in enumerate(rows) if line.startswith('meshes:'))
    bone_rows = [line.split() for line in rows[2:stop]]
    iv, it = rows.index('vertices'), rows.index('triangles')
    return bone_rows, rows[stop + 1:iv], np.array([row.split() for row in rows[iv + 1:it]], dtype=np.float64), \
        np.array([row.split() for row in rows[it + 1:rows.index('end')]], dtype=np.int64)


def validate_fgx(source, readback, native):
    source_bones, source_mesh, source_vertices, source_triangles = geometry_cn6(source)
    bones, mesh, verts, triangles = geometry_cn6(readback)
    assert len(bones) == 55
    assert [row[:3] for row in source_bones] == [row[:3] for row in bones]
    matrices = np.array([row[3:] for row in bones], dtype=float)
    src_matrices = np.array([row[3:] for row in source_bones], dtype=float)
    assert np.allclose(matrices, src_matrices, atol=2e-5, rtol=0)
    assert source_mesh == mesh and np.array_equal(source_triangles, triangles)
    assert 0 < len(triangles) < 65536 and len(verts) < 65536 and verts.shape == source_vertices.shape
    # The material uses UV0 for every map. The FGX template omits unused UV1.
    errors = np.max(np.abs(verts[:, :14] - source_vertices[:, :14]), axis=0)
    assert np.max(errors[:3]) < 1e-4 and np.max(errors[12:]) < 2e-6
    assert np.max(errors[3:12]) < 2e-5
    source_weights = source_vertices[:, 26:34].astype(int)
    weights = verts[:, 26:34].astype(int)
    assert np.array_equal(source_weights, weights) and np.all(weights.sum(axis=1) == 255)
    valid = weights > 0
    source_indices = source_vertices[:, 18:26].astype(int)
    bindings = verts[:, 18:26].astype(int)[valid]
    assert np.array_equal(source_indices[valid], bindings)
    assert np.all((bindings >= 0) & (bindings < len(bones)))
    assert len(set(bindings)) >= 19  # every limb joint at least
    # CivNexus6 builds the mesh palette from all eight index slots, including
    # the zero-weight Root padding. The cooker needs that full palette size.
    assert np.all((source_indices >= 0) & (source_indices < len(bones)))
    palette = list(dict.fromkeys(source_indices.flat))
    return {'rig_bones': len(bones), 'bind_matrix_max_error': float(np.max(np.abs(matrices - src_matrices))),
            'bound_bones': len(palette), 'palette': [bones[i][1].strip('"') for i in palette],
            'used_bones': len(set(bindings)), 'positions_max_error': float(np.max(errors[:3])),
            'normals_tangents_max_error': float(np.max(errors[3:12])), 'uv_max_error': float(np.max(errors[12:])),
            'vertices': len(verts), 'triangles': len(triangles), 'mesh': mesh[0].split('"')[1],
            'material': mesh[2].strip('"'), 'weights': dict(Counter(np.count_nonzero(valid, axis=1).tolist())),
            'sha256': hashlib.sha256(native.read_bytes()).hexdigest()}


def art_assets(pantry, host, native, report):
    geo = read(host / 'Geometries/Scout_Root.geo')
    text(geo, 'm_Name', ASSET)
    text(geo, 'm_SourceObjectName', 'Root')
    text(geo, 'm_SourceFilePath', '')
    text(geo, 'm_DataFiles/Element/m_RelativePath', ASSET + '.fgx')
    mesh = geo.find('m_Meshes/Element')
    text(mesh, 'm_Name', report['mesh'])
    text(mesh, 'm_Groups/Element/m_Name', report['material'])
    for key, number in (('m_Groups/Element/m_nPrims', report['triangles']), ('m_nBoundBoneCount', report['bound_bones']),
                        ('m_nPrimitiveCount', report['triangles']), ('m_nVertexCount', report['vertices'])):
        mesh.find(key).text = str(number)
    write(geo, pantry / f'Geometries/{ASSET}.geo')
    shutil.copy2(native, pantry / f'Geometries/{ASSET}.fgx')

    asset = read(host / 'Assets/Scout.ast')
    text(asset, 'm_Name', ASSET)
    instance = asset.find('m_GeometrySet/m_ModelInstances/Element')
    text(instance, 'm_GeoName', ASSET)
    bind = instance.find('m_GroupStates/Element')
    text(bind, 'm_GroupName', report['material'])
    text(bind, 'm_MeshName', report['mesh'])
    text(bind, 'm_Values/m_Values/Element/m_ObjectName', ASSET)
    for field in ('m_Geometries', 'm_Materials'):
        refs = asset.find(field)
        refs.clear()
        ensure_reference(refs, ASSET)
    for ref in asset.findall('.//m_AnimationName'):
        if ref.get('text'):
            ensure_reference(asset.find('m_Animations'), ref.get('text'))
    write(asset, pantry / f'Assets/{ASSET}.ast')

    xlp = read(host / 'XLPs/Units.xlp')
    text(xlp, 'm_PackageName', PACKAGE)
    entries = xlp.find('m_Entries')
    entry = named(entries, 'SCOUT', 'm_EntryID')
    subset(entries, entry)
    text(entry, 'm_EntryID', ASSET)
    text(entry, 'm_ObjectName', ASSET)
    write(xlp, pantry / 'XLPs' / XLP)


def images_in_glb(path):
    content = path.read_bytes()
    table_length = struct.unpack_from('<I', content, 12)[0]
    table = json.loads(content[20:20 + table_length])
    buffer = memoryview(content)[28 + table_length:]
    images = {}
    for item in table['images']:
        section = table['bufferViews'][item['bufferView']]
        start = section.get('byteOffset', 0)
        images[item['name']] = Image.open(BytesIO(buffer[start:start + section['byteLength']])).convert('RGB')
    return images


def write_dds(image, path):
    size = image.width
    assert size == image.height and size & (size - 1) == 0
    levels = size.bit_length()
    rgba = image.mode == 'RGBA'
    pixel_format = (32, 65, 0, 32, 255, 65280, 16711680, 4278190080) if rgba else (32, 64, 0, 8, 255, 0, 0, 0)
    header = (124, 135175, size, size, 0, 1, levels, *([0] * 11), *pixel_format, 4198408, 0, 0, 0, 0)
    with path.open('wb') as handle:
        handle.write(b'DDS ' + struct.pack('<31I', *header))
        for level in range(levels):
            dimension = size >> level
            mip = image if level == 0 else image.resize((dimension, dimension), Image.Resampling.BOX)
            handle.write(mip.tobytes())
    assert path.stat().st_size == 128 + (4 if rgba else 1) * sum((size >> level)**2 for level in range(levels))
    return levels


def texture_assets(pantry, host, tripo, albedo_path, rebuilt, smart_head=None):
    material = read(host / 'Materials/Scout_A_Material.mtl')
    text(material, 'm_Name', ASSET)
    images = images_in_glb(tripo)
    normal_source = next(img for name, img in images.items() if 'normal' in name.lower())
    rough_metal = next(img for name, img in images.items() if '_rm' in name.lower())
    px = np.asarray(normal_source.resize((1024, 1024), Image.Resampling.BOX), dtype=np.float32) / 127.5 - 1
    px[:, :, :2] *= .62
    px /= np.maximum(np.linalg.norm(px, axis=2, keepdims=True), .001)
    normal = Image.fromarray(np.round(np.clip(px * .5 + .5, 0, 1) * 255).astype(np.uint8)).convert('RGBA')
    albedo = Image.open(albedo_path).convert('RGBA').resize((ALBEDO_SIZE, ALBEDO_SIZE), Image.Resampling.BOX)
    albedo.putalpha(255)
    maps = {'BaseColor': ('a', albedo), 'Normal': ('n', normal),
            'Gloss': ('g', rough_metal.getchannel('G').resize((512, 512), Image.Resampling.BOX).point(lambda v: round(.77 * 255 - .70 * v))),
            'Metalness': ('m', rough_metal.getchannel('B').resize((512, 512), Image.Resampling.BOX)),
            'AO': ('ao', Image.new('L', (16, 16), 255)), 'TintMask': ('t', Image.new('L', (16, 16), 0))}
    if rebuilt:
        for slot, flat in (('Normal', (128, 128, 255, 255)), ('Gloss', 32), ('Metalness', 0)):
            suffix, source = maps[slot]
            image = Image.new(source.mode, source.size, flat)
            scale = .5 if smart_head else .75
            body_size = (int(source.width * scale), int(source.height * scale))
            image.paste(source.resize(body_size, Image.Resampling.BOX), (0, 0))
            if smart_head and slot == 'Normal':
                sm = images_in_glb(smart_head)
                source = next(im for name, im in sm.items() if 'normal' in name.lower())
                head_normal = Image.blend(Image.new('RGB', body_size, (128,128,255)),
                                          source.resize(body_size, Image.Resampling.BOX), .30)
                image.paste(head_normal.convert('RGBA'), (body_size[0], 0))
            maps[slot] = (suffix, image)
    dest = pantry / 'Textures'
    dest.mkdir(exist_ok=True)
    for slot, (suffix, image) in maps.items():
        name = f'{ASSET}_{suffix}'
        levels = write_dds(image, dest / f'{name}.dds')
        texture = read(host / f'Textures/Scout_{suffix}.tex')
        text(texture, 'm_Name', name)
        text(texture, 'm_SourceFilePath', '')
        text(texture, 'm_DataFiles/Element/m_RelativePath', f'{name}.dds')
        for field, number in (('m_Height', image.height), ('m_Width', image.width), ('m_NumMipMaps', levels)):
            texture.find(field).text = str(number)
        text(value(material, slot), 'm_ObjectName', name)
        write(texture, dest / f'{name}.tex')
    write(material, pantry / f'Materials/{ASSET}.mtl')


def set_amber_members(unit):
    for key in ('ProxyUnit', 'Era', 'Culture'):
        text(value(unit.find('m_Fields'), key), 'm_ElementName', '')
    unit_members = collection(unit.find('m_ChildCollections'), 'Members')
    member = named(unit_members, 'Members1')
    subset(unit_members, member)
    text(value(member, 'Type'), 'm_ElementName', MEMBER)


def game_art(pantry, artdefs, project):
    source_units = read(project / 'src/ArtDefs/Units.artdef')
    roots = source_units.find('m_RootCollections')
    stock_units = read(artdefs / 'Units.artdef').find('m_RootCollections')
    bin_art = read(artdefs / UNIT_BINS)
    bin_roots = bin_art.find('m_RootCollections')
    template = deepcopy(named(collection(stock_units, 'UnitMemberTypes'), 'Scout'))
    text(template, 'm_Name', MEMBER)
    cultures = collection(template.find('m_ChildCollections'), 'Cultures')
    culture = named(cultures, 'Any')
    subset(cultures, culture)
    variation = named(collection(culture.find('m_ChildCollections'), 'Variations'), 'A')
    attachments = collection(variation.find('m_ChildCollections'), 'Attachments')
    armor = named(attachments, 'Armor')
    subset(attachments, armor)
    text(armor, 'm_ChildCollections/Element/Element/m_Name', f'Armor/{ASSET}')
    members = collection(roots, 'UnitMemberTypes')
    for previous in members.findall('Element'):
        if previous.find('m_Name').get('text') == MEMBER:
            members.remove(previous)
    members.append(template)

    bins = collection(bin_roots, 'UnitAttachmentBins')
    subset(bin_roots, bins)
    armor = named(bins, 'Armor')
    subset(bins, armor)
    groups = collection(armor.find('m_ChildCollections'), 'Groups')
    group = named(groups, 'Scout')
    subset(groups, group)
    text(group, 'm_Name', ASSET)
    cultures = collection(group.find('m_ChildCollections'), 'Cultures')
    culture = named(cultures, 'Any')
    subset(cultures, culture)
    item = named(collection(culture.find('m_ChildCollections'), 'Assets'), 'Scout')
    text(item, 'm_Name', ASSET)
    binding = value(item, 'Asset')
    for field, name in (('m_EntryName', ASSET), ('m_XLPPath', XLP), ('m_BLPPackage', PACKAGE)):
        text(binding, field, name)
    write(bin_art, pantry / 'ArtDefs' / UNIT_BINS)

    unit = named(collection(roots, 'Units'), UNIT)
    set_amber_members(unit)
    write(source_units, pantry / 'ArtDefs/Units.artdef')

    spec = read(project / 'src/TSODCecilEmpire.Art.xml')
    for consumer in spec.findall('artConsumers/Element'):
        paths = consumer.find('relativeArtDefPaths')
        for path in list(paths):
            if path.get('text') != 'Units.artdef':
                paths.remove(path)
    configure_spec(spec)
    write(spec, pantry / 'TSODCecilEmpire.Art.xml')


def configure_spec(spec):
    consumer = named(spec.find('artConsumers'), 'Units', 'consumerName')
    ensure_reference(consumer.find('relativeArtDefPaths'), UNIT_BINS)
    library = named(spec.find('gameLibraries'), 'Unit', 'libraryName')
    ensure_reference(library.find('relativePackagePaths'), PACKAGE)


def stage(root, sdk_pantry, artdefs, project=None, tripo=None, albedo=None, smart_head=None):
    cvs = root / 'civ6'
    local = cvs / '_local'
    pantry = local / 'p'
    native = local / f'{ASSET}.fgx'
    result = validate_fgx(cvs / f'{ASSET}.cn6', native.with_suffix('.cn6'), native)
    (cvs / 'fgx-check.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    art_assets(pantry, sdk_pantry, native, result)
    texture_assets(pantry, sdk_pantry, tripo or root / 'amber-tripo-h31-original.glb',
                   albedo or root / 'amber-albedo-4k.png', rebuilt=albedo is not None, smart_head=smart_head)
    game_art(pantry, artdefs, project or root.parents[1])
    print(f"{result['rig_bones']} exact bones, {result['triangles']:,} triangles, {result['used_bones']} weighted bones")
    print(pantry)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('model_root', type=Path)
    parser.add_argument('sdk_pantry', type=Path)
    parser.add_argument('base_artdefs', type=Path)
    parser.add_argument('--project', type=Path)
    parser.add_argument('--tripo', type=Path)
    parser.add_argument('--albedo', type=Path)
    parser.add_argument('--smart-head', type=Path)
    args = parser.parse_args()
    stage(args.model_root.resolve(), args.sdk_pantry.resolve(), args.base_artdefs.resolve(),
          args.project, args.tripo, args.albedo, args.smart_head)
