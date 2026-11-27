"""Check FGX round trip and build an isolated Civ6 unit art test pantry."""
from copy import deepcopy
from pathlib import Path
import hashlib
import json
import os
import shutil
import struct
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw, ImageOps

PROJECT = Path(__file__).resolve().parent.parent
BASELINE = PROJECT / 'models/star-temple/inspection/acceptance-v013/civ6'
OUT = Path(os.environ.get('TSOD_STAR_TEMPLE_COOK_DIR', BASELINE))
PANTRY = OUT / 'probe'
STEAM = Path(r'D:\Games\Steam\steamapps\common')
SDK = STEAM / "Sid Meier's Civilization VI SDK"
ASSETS = STEAM / "Sid Meier's Civilization VI SDK Assets/Civ6"
BASE = ASSETS / 'pantry'
EXP = ASSETS / 'DLC/Expansion2/pantry'
GAME = STEAM / "Sid Meier's Civilization VI/DLC/Expansion2/ArtDefs"
NAME = 'TSOD_StarTemple'
MEMBER = 'TSOD_StarTemple_Member'
PACKAGE = 'units/tsod_star_temple'
XLP = 'TSOD_StarTemple.xlp'


def cn6(path):
    data = path.read_text(encoding='utf-8').splitlines()
    start = next(i for i, line in enumerate(data) if line.startswith('meshes:'))
    skeleton = [line.strip() for line in data[data.index('skeleton') + 1:start]]
    meshes = {}
    for line in data[start + 1:]:
        line = line.strip()
        if line.startswith('mesh:'):
            name = line[6:-1]
            materials, vertices, triangles = [], [], []
            meshes[name] = (materials, vertices, triangles)
        elif line in ('materials', 'vertices', 'triangles'):
            section = line
        elif line and line != 'end':
            if section == 'materials':
                materials.append(line.strip('"'))
            elif section == 'vertices':
                vertices.append(list(map(float, line.split())))
            else:
                triangles.append(list(map(int, line.split())))
    return skeleton, meshes


source_file, = OUT.glob('star-temple-v*.cn6')
materials = json.loads((OUT / 'cn6-source.json').read_text(encoding='utf-8'))['meshes']
expected_tris = sum(row['triangles'] for row in materials.values())
src_bones, src = cn6(source_file)
dst_bones, dst = cn6(OUT / 'fgx-readback.cn6')
assert src_bones == dst_bones and len(dst_bones) == 160 and src.keys() == dst.keys()
readback = {}
for part, (mat, vertices, faces) in src.items():
    new_mat, new_vertices, new_faces = dst[part]
    assert mat == new_mat == [part]
    assert len(faces) == len(new_faces) and len(vertices) == len(new_vertices)
    assert faces == new_faces, part
    max_diff = [max(abs(v[i] - w[i]) for v, w in zip(vertices, new_vertices)) for i in range(14)]
    # Positions are exported with 4 decimals (5e-5 rounding) and stored as float32, whose spacing adds to that above 256 units.
    assert max(max_diff[:3]) < 1e-4 and max(max_diff[3:12]) < 0.003 and max(max_diff[12:]) < 0.001, (part, max_diff)
    assert all(v[18] == 0 and v[26] == 255 and not any(v[27:34]) for v in new_vertices)
    readback[part] = {'vertices': len(vertices), 'triangles': len(faces), 'max_error_xyz_n_t_b_uv': max_diff}
assert sum(part['triangles'] for part in readback.values()) == expected_tris
fgx = OUT / f'{NAME}.fgx'
verification = {'triangles': expected_tris, 'host_skeleton_identical': True, 'rigid_weights': 'Root, 100%',
                'mesh_readback': readback, 'sha256': hashlib.sha256(fgx.read_bytes()).hexdigest()}
(OUT / 'fgx-verification.json').write_text(json.dumps(verification, indent=2), encoding='utf-8')


def read(path):
    return ET.parse(path).getroot()


def write(root, relative):
    path = PANTRY / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(root)
    ET.ElementTree(root).write(path, encoding='UTF-8', xml_declaration=True)


def named(elements, value, tag='m_Name'):
    return next(element for element in elements if element.find(tag).get('text') == value)


def set_text(element, path, value):
    element.find(path).set('text', value)


geo = read(EXP / 'Geometries/GDR.geo')
set_text(geo, 'm_Name', NAME)
set_text(geo, 'm_SourceFilePath', '')
set_text(geo, 'm_DataFiles/Element/m_RelativePath', f'{NAME}.fgx')
meshes = geo.find('m_Meshes')
template = deepcopy(meshes[0])
meshes.clear()
for part, row in readback.items():
    element = deepcopy(template)
    set_text(element, 'm_Name', part)
    set_text(element, 'm_Groups/Element/m_Name', part)
    element.find('m_Groups/Element/m_nPrims').text = str(row['triangles'])
    element.find('m_nPrimitiveCount').text = str(row['triangles'])
    element.find('m_nVertexCount').text = str(row['vertices'])
    assert element.findtext('m_nBoundBoneCount') == '1'
    meshes.append(element)
write(geo, f'Geometries/{NAME}.geo')
shutil.copy2(fgx, PANTRY / 'Geometries')

asset = read(EXP / 'Assets/GDR.ast')
set_text(asset, 'm_Name', NAME)
set_text(asset, 'm_GeometrySet/m_ModelInstances/Element/m_GeoName', NAME)
behavior = asset.find('m_BehaviorData/m_behaviorDataSets')
for block in list(behavior)[1:]:
    behavior.remove(block)
states = asset.find('m_GeometrySet/m_ModelInstances/Element/m_GroupStates')
template = deepcopy(states[0])
states.clear()
for part in dst:
    state = deepcopy(template)
    set_text(state, 'm_GroupName', part)
    set_text(state, 'm_MeshName', part)
    set_text(state, 'm_Values/m_Values/Element/m_ObjectName', part)
    states.append(state)
write(asset, f'Assets/{NAME}.ast')

(PANTRY / 'Textures').mkdir(exist_ok=True)
channels = {'BaseColor': ('albedo', 'Base Color'), 'Normal': ('Normal', 'Normal'),
            'Metalness': ('metalness', 'Metallic'), 'Gloss': ('gloss', 'Roughness')}


def write_dds(image, target):
    # Same uncompressed RGB(A) or single-channel DDS layout as the GDR SDK templates.
    rgba = image.mode == 'RGBA'
    pixel_format = (32, 65, 0, 32, 255, 65280, 16711680, 4278190080) if rgba else (32, 64, 0, 8, 255, 0, 0, 0)
    fields = (124, 135175, 1024, 1024, 0, 1, 11, *([0] * 11), *pixel_format, 4198408, 0, 0, 0, 0)
    with target.open('wb') as handle:
        handle.write(b'DDS ' + struct.pack('<31I', *fields))
        for level in range(11):
            size = 1024 >> level
            mip = image if not level else image.resize((size, size), Image.Resampling.BOX)
            handle.write(mip.tobytes())
    expected = 128 + (4 if rgba else 1) * sum((1024 >> i) ** 2 for i in range(11))
    assert target.stat().st_size == expected


def srgb(linear):
    value = 12.92 * linear if linear <= .0031308 else 1.055 * linear ** (1 / 2.4) - .055
    return round(255 * max(0, min(value, 1)))


def swatch_atlas(slot, swatches):
    if slot == 'Normal':
        return Image.new('RGBA', (1024, 1024), (128,128,255,255))
    image = Image.new('RGBA' if slot == 'BaseColor' else 'L', (1024, 1024))
    painter = ImageDraw.Draw(image)
    for swatch in swatches.values():
        x, y = (swatch['slot'] % 4) * 256, (swatch['slot'] // 4) * 256
        if slot == 'BaseColor':
            color = (*map(srgb, swatch['rgb_linear']), 255)
        else:
            value = swatch['metallic'] if slot == 'Metalness' else 1 - swatch['roughness']
            color = round(255 * value)
        painter.rectangle((x,y,x+255,y+255), fill=color)
    return image


for part, row in materials.items():
    material = read(BASE / 'Materials/GDR.mtl')
    set_text(material, 'm_Name', part)
    values = material.find('m_CookParams/m_Values')
    for param in list(values):
        if param.find('m_eObjectType') is None:
            continue
        slot = param.find('m_ParamName').get('text')
        if slot not in channels:
            values.remove(param)
            continue
        suffix, channel = channels[slot]
        name = f'{part}_{slot}'
        if 'atlas' in row:
            image = swatch_atlas(slot, row['atlas'])
        else:
            source = row['material_maps'][channel]
            image = Image.open(OUT / 'source-textures' / source['image']).convert('RGB')
            if slot in ('Metalness', 'Gloss'):
                image = image.getchannel(source['channel'])
                if slot == 'Gloss':
                    image = ImageOps.invert(image)
        image = image.resize((1024, 1024), Image.Resampling.BOX)
        if image.mode == 'RGB':
            image = image.convert('RGBA')
        dds = PANTRY / 'Textures' / f'{name}.dds'
        write_dds(image, dds)
        texture = read(BASE / f'Textures/GDR_{suffix}.tex')
        for key, val in {'m_Width': 1024, 'm_Height': 1024, 'm_NumMipMaps': 11}.items():
            texture.find(key).text = str(val)
        set_text(texture, 'm_Name', name)
        set_text(texture, 'm_SourceFilePath', '')
        set_text(texture, 'm_DataFiles/Element/m_RelativePath', f'{name}.dds')
        set_text(param, 'm_ObjectName', name)
        write(texture, f'Textures/{name}.tex')
    write(material, f'Materials/{part}.mtl')

xlp = read(EXP / 'XLPs/Units.xlp')
set_text(xlp, 'm_PackageName', PACKAGE)
entries = xlp.find('m_Entries')
entry = deepcopy(entries[0])
entries.clear()
set_text(entry, 'm_EntryID', NAME)
set_text(entry, 'm_ObjectName', NAME)
entries.append(entry)
write(xlp, f'XLPs/{XLP}')

if OUT.resolve() != BASELINE.resolve():
    # Mesh, asset and package names match the already deployed host bindings.
    for relative in ('ArtDefs/Units.artdef', 'TSODSilverEmpire.Art.xml'):
        write(read(BASELINE / 'probe' / relative), relative)
    print(f'FGX readback: 160 matching bones, 4 meshes, {expected_tris:,} triangles. Isolated pantry: {PANTRY}')
    raise SystemExit(0)

def collection(root, label):
    return named(root.findall('Element'), label, 'm_CollectionName')


units = read(PROJECT / 'src/ArtDefs/Units.artdef')
game_units = read(GAME / 'Units.artdef')
unit_root = units.find('m_RootCollections')
member_template = collection(game_units.find('m_RootCollections'), 'UnitMemberTypes')
member = deepcopy(named(member_template.findall('Element'), 'GDR'))
set_text(member, 'm_Name', MEMBER)
attachments = next(node for node in member.iter('Element')
                   if node.find('m_CollectionName') is not None and node.find('m_CollectionName').get('text') == 'Attachments')
for attachment in attachments.findall('Element'):
    if attachment.find('m_Name').get('text') != 'Root':
        attachments.remove(attachment)
kept = named(attachments.findall('Element'), 'Root')
set_text(kept, 'm_ChildCollections/Element/Element/m_Name', f'Armor/{NAME}')
set_items = ET.SubElement(unit_root, 'Element')
ET.SubElement(set_items, 'm_CollectionName', text='UnitMemberTypes')
ET.SubElement(set_items, 'm_ReplaceMergedCollectionElements').text = 'false'
set_items.append(member)
unit = named(collection(unit_root, 'Units').findall('Element'), 'UNIT_TSOD_SILVER_STAR_TEMPLE')
children = unit.find('m_ChildCollections')
children.remove(collection(children, 'AttachmentVisibility'))
members = collection(children, 'Members')
typeref = next(e for e in members.iter('Element') if e.find('m_ParamName') is not None and e.find('m_ParamName').get('text') == 'Type')
set_text(typeref, 'm_ElementName', MEMBER)

bins = read(GAME / 'Unit_Bins.artdef')
root_collections = bins.find('m_RootCollections')
attachment_bins = collection(root_collections, 'UnitAttachmentBins')
for item in list(root_collections):
    if item is not attachment_bins:
        root_collections.remove(item)
armor = named(attachment_bins.findall('Element'), 'Armor')
for item in attachment_bins.findall('Element'):
    if item is not armor:
        attachment_bins.remove(item)
groups = collection(armor.find('m_ChildCollections'), 'Groups')
group = named(groups.findall('Element'), 'GDR_Root')
for item in groups.findall('Element'):
    if item is not group:
        groups.remove(item)
set_text(group, 'm_Name', NAME)
binding = next(e for e in group.iter('Element') if e.get('class') == 'AssetObjects..BLPEntryValue')
set_text(binding, 'm_EntryName', NAME)
set_text(binding, 'm_XLPPath', XLP)
set_text(binding, 'm_BLPPackage', PACKAGE)

# Both sets use the Units template. The isolated ArtDef lists both roots.
unit_root.append(deepcopy(attachment_bins))
write(units, 'ArtDefs/Units.artdef')
spec = read(PROJECT / 'src/TSODSilverEmpire.Art.xml')
for consumer in spec.findall('artConsumers/Element'):
    paths = consumer.find('relativeArtDefPaths')
    for path in list(paths):
        if path.get('text') != 'Units.artdef':
            paths.remove(path)
unit_library = named(spec.findall('gameLibraries/Element'), 'Unit', 'libraryName')
ET.SubElement(unit_library.find('relativePackagePaths'), 'Element', text=PACKAGE)
write(spec, 'TSODSilverEmpire.Art.xml')

print(f'FGX readback: 160 matching bones, 4 meshes, {expected_tris:,} triangles. Isolated pantry: {PANTRY}')
