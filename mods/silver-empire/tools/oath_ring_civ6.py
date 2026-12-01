"""Convert the v03 Oath Ring FBXs for Civ VI and write the cook inputs.

python tools/oath_ring_civ6.py <work> --pantry <SDK Assets Civ6/pantry> --importer <FbxImporter_Release.dll>
    --nexus <folder with CivNexus6.exe>

Per FGX: FBX -> SDK FbxImporter -> FGX -> CN6 readback checked corner by corner against Blender ->
tangent frames added -> CivNexus6 overwrite onto a host with the official landmark layout ->
oath_ring_fgx.cs restores names and placement -> readback checked again.
The SDK importer writes no tangents, and the cooker then leaves the vertex tangent bytes zero.
"""

from argparse import ArgumentParser
import ctypes
from itertools import product
from pathlib import Path
import json
import os
import re
import shutil
import struct
import subprocess
from xml.etree import ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def _load_paths():
    import sys
    from pathlib import Path
    here = Path(__file__).resolve()
    for parent in here.parents:
        if (parent / "AGENTS.md").is_file() and (parent / "tools" / "paths.py").is_file():
            tool = str(parent / "tools")
            if tool not in sys.path:
                sys.path.insert(0, tool)
            import paths
            return paths
    raise SystemExit("series repo not found")


paths = _load_paths()



NAME = 'TSOD_OathRing'
TILE = NAME + 'Tile'
COLUMNS = NAME + 'Columns'
MOVIE = NAME + 'Movie'
STRATEGIC = NAME + 'Strategic'
# FGX asset: meshes inside it. The first one names the model, the root bone and the .geo.
ASSETS = {TILE: (TILE, COLUMNS), MOVIE: (MOVIE,)}
CLASSES = {TILE: 'LandmarkModel', MOVIE: 'WonderMovieModel'}
SIDE = 2048
# Any official static landmark with one mesh and one bone; only its file layout is kept.
HOST = 'Geometries/WON_Stonehenge_StoneS.fgx'
CSC = paths.csc()
# Fog look shared with the series' other wonder: dark outline, and vanilla's ochre ramp over luminance.
OUTLINE = (22, 15, 10)
RAMP_L = [0, 16, 47, 79, 111, 143, 175, 207, 239, 255]
RAMP = np.array([(63, 52, 15), (66, 55, 17), (86, 71, 29), (113, 92, 43), (132, 107, 54),
                 (152, 124, 66), (170, 138, 76), (194, 158, 91), (211, 171, 101), (216, 175, 104)])


def name(node, field, value):
    node.find(field).set('text', value)


def read(path):
    return ET.parse(path).getroot()


def write(doc, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(doc, space='\t')
    ET.ElementTree(doc).write(path, encoding='utf-8', xml_declaration=True)


# ---------------------------------------------------------------- tools

def import_fbx(importer, fbx, node, fgx):
    handle = os.add_dll_directory(str(importer.parent))
    export = ctypes.WinDLL(str(importer)).ExportFBXScene
    export.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_char_p,
                       ctypes.c_bool, ctypes.c_bool, ctypes.c_void_p]
    export.restype = ctypes.c_bool
    ok = export(os.fsencode(fbx), os.fsencode(node), os.fsencode(fgx), False, False, None)
    handle.close()
    if not ok:
        raise RuntimeError(f'Official FBX importer failed for {fbx.name}')


def prepare_nexus(nexus, work):
    """CivNexus6 writes temporary templates beside itself, so run a private copy."""
    private = work/'nexus'
    shutil.rmtree(private, ignore_errors=True)
    shutil.copytree(nexus, private)
    helper = private/'oath_ring_fgx.exe'
    source = Path(__file__).with_name('oath_ring_fgx.cs')
    references = ['CivNexus6.exe', 'Firaxis.Granny.dll', 'Firaxis.CivTech.dll', 'Firaxis.Utility.dll']
    subprocess.run([str(CSC), '/nologo', '/platform:x64', f'/out:{helper}',
                    *[f'/r:{private/r}' for r in references], '/r:System.Windows.Forms.dll', str(source)], check=True)
    shutil.copy(private/'CivNexus6.exe.config', private/'oath_ring_fgx.exe.config')
    return private


def run(private, program, *args):
    subprocess.run([str(private/program), *map(str, args)], check=True, cwd=private)


# ---------------------------------------------------------------- CN6

def read_cn6(path):
    lines = [line.rstrip() for line in Path(path).read_text(encoding='utf-8').split('\n')]
    start = next(i for i, line in enumerate(lines) if line.startswith('meshes:'))
    skeleton = lines[:start]
    meshes, i = [], start+1
    while i < len(lines) and lines[i].startswith('mesh:'):
        mesh = {'name': lines[i].split('"')[1]}
        assert lines[i+1] == 'materials'
        i += 2
        mesh['materials'] = []
        while lines[i] != 'vertices':
            mesh['materials'].append(lines[i].strip('"'))
            i += 1
        i += 1
        rows = []
        while lines[i] != 'triangles':
            rows.append(lines[i].split())
            i += 1
        i += 1
        faces = []
        while i < len(lines) and lines[i] and lines[i] != 'end' and not lines[i].startswith('mesh:'):
            faces.append([int(v) for v in lines[i].split()])
            i += 1
        mesh['rows'] = rows
        mesh['values'] = np.array([[float(v) for v in row[:14]] for row in rows])
        mesh['faces'] = np.array(faces)
        meshes.append(mesh)
    assert len(meshes) == int(lines[start].split(':')[1])
    return skeleton, meshes


def write_cn6(path, skeleton, meshes):
    out = [*skeleton, f'meshes:{len(meshes)}']
    for mesh in meshes:
        out += [f'mesh:"{mesh["name"]}"', 'materials', *[f'"{m}"' for m in mesh['materials']], 'vertices']
        out += [' '.join(row)+' ' for row in mesh['rows']]
        out += ['triangles', *[' '.join(map(str, face)) for face in mesh['faces']]]
    path.write_text('\n'.join(out+['end', '']), encoding='utf-8', newline='\n')


def position_ids(known, points, tolerance=5e-4):
    """Vertex ids by distance: `points` closer than the tolerance to a known position share its id.

    `known` grows with every position that is new; CN6 text carries about four decimals.
    """
    result = np.empty(len(points), int)
    for n, point in enumerate(points):
        cell = tuple(np.floor(point*100).astype(int))
        found = next((index for shift in product((0, -1, 1), repeat=3)
                      for index, other in known.get((cell[0]+shift[0], cell[1]+shift[1], cell[2]+shift[2]), ())
                      if np.abs(other-point).max() < tolerance), None)
        if found is None:
            found = known['count'] = known.get('count', 0)+1
            known.setdefault(cell, []).append((found, point))
        result[n] = found
    return result


def angle(a, b):
    a = a/np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-12)
    b = b/np.maximum(np.linalg.norm(b, axis=-1, keepdims=True), 1e-12)
    return np.degrees(np.arccos(np.clip((a*b).sum(-1), -1, 1)))


def match(mesh, corners):
    """Pair every FGX triangle with one Blender triangle, keeping the winding.

    Returns, per FGX triangle, the Blender triangle and the Blender corner of each FGX corner.
    """
    position = corners['pos'].astype(float)
    uv = corners['uv'].astype(float).copy()
    uv[..., 1] = 1-uv[..., 1]
    known = {}
    source_ids = position_ids(known, position.reshape(-1, 3)).reshape(-1, 3)
    values, faces = mesh['values'], mesh['faces'][:, :3]
    positions_seen = known['count']
    target_ids = position_ids(known, values[:, :3])[faces]
    assert known['count'] == positions_seen, 'FGX has positions the source does not'
    pool = {}
    for index, ids in enumerate(source_ids):
        pool.setdefault(tuple(sorted(ids)), []).append(index)
    assert len(faces) == len(position), (len(faces), len(position))
    pairs = np.empty((len(faces), 4), int)
    for n, (face, ids) in enumerate(zip(faces, target_ids)):
        options = []
        for index in pool.get(tuple(sorted(ids)), []):
            for turn in range(3):
                order = [(turn+k) % 3 for k in range(3)]
                if list(source_ids[index][order]) != list(ids):
                    continue
                error = (np.abs(uv[index][order]-values[face, 12:14]).max()
                         + np.abs(corners['n'][index][order]-values[face, 3:6]).max()*.1)
                options.append((error, index, order))
        assert options, f'FGX triangle {n} has no Blender triangle with the same winding'
        error, index, order = min(options, key=lambda o: o[0])
        pool[tuple(sorted(ids))].remove(index)
        pairs[n] = [index, *order]
    return pairs


def compare(mesh, corners, pairs, tangents=False):
    index, order = pairs[:, 0], pairs[:, 1:]
    values = mesh['values'][mesh['faces'][:, :3]]

    def source(key):
        return corners[key].astype(float)[index[:, None], order]

    uv = source('uv').copy()
    uv[..., 1] = 1-uv[..., 1]
    stats = {'triangles': len(pairs), 'vertices': len(mesh['rows']), 'matched_same_winding': int(len(np.unique(index))),
             'max_position_error': float(np.abs(source('pos')-values[..., :3]).max()),
             'max_uv_error': float(np.abs(uv-values[..., 12:14]).max()),
             'uv_corners_off_by_1e-4': int((np.abs(uv-values[..., 12:14]).max(-1) > 1e-4).sum()),
             'max_normal_deg': float(angle(source('n'), values[..., 3:6]).max()),
             'min': mesh['values'][:, :3].min(0).tolist(), 'max': mesh['values'][:, :3].max(0).tolist()}
    assert stats['matched_same_winding'] == len(pairs)
    # The importer welds corners whose UVs differ by about a texel; two texels is inside the atlas padding.
    assert stats['max_position_error'] < 2e-3 and stats['max_uv_error'] < 2/SIDE and stats['max_normal_deg'] < .1, stats
    if tangents:
        for key, columns in (('t', slice(6, 9)), ('b', slice(9, 12))):
            error = angle(source(key), values[..., columns])
            stats[f'max_{ {"t": "tangent", "b": "binormal"}[key]}_deg'] = float(error.max())
            assert error.max() < .2, (key, error.max())
        # Official landmarks: tangent along +u, binormal against +v of the stored (top-left) UVs.
        p, t = values[..., :3], values[..., 12:14]
        e1, e2 = p[:, 1]-p[:, 0], p[:, 2]-p[:, 0]
        d1, d2 = t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]
        det = d1[:, 0]*d2[:, 1]-d2[:, 0]*d1[:, 1]
        good = np.abs(det) > 1e-8
        du = (e1*d2[:, 1:2]-e2*d1[:, 1:2])[good]/det[good, None]
        dv = (e2*d1[:, 0:1]-e1*d2[:, 0:1])[good]/det[good, None]
        stats['tangent_follows_u'] = round(float(((values[good, 0, 6:9]*du).sum(1) > 0).mean()), 3)
        stats['binormal_against_v'] = round(float(((values[good, 0, 9:12]*dv).sum(1) < 0).mean()), 3)
    return stats


def complete_frames(corners):
    """Blender gives a few sliver corners a zero tangent; give them any frame around their normal."""
    normal = corners['n'].astype(float)
    tangent, binormal = corners['t'].astype(float), corners['b'].astype(float)
    empty = (np.linalg.norm(tangent, axis=-1) < .5) | (np.linalg.norm(binormal, axis=-1) < .5)
    side = np.cross((0.0, 0.0, 1.0), normal[empty])
    side[np.linalg.norm(side, axis=-1) < 1e-3] = (1.0, 0.0, 0.0)
    side /= np.linalg.norm(side, axis=-1, keepdims=True)
    tangent[empty], binormal[empty] = side, np.cross(normal[empty], side)
    return {**corners, 't': tangent, 'b': binormal}, int(empty.sum())


def add_tangents(mesh, corners, pairs):
    """Rewrite the importer's vertices with Blender's tangent frames, splitting where they differ."""
    index, order = pairs[:, 0], pairs[:, 1:]
    tangent = corners['t'].astype(float)[index[:, None], order]
    binormal = corners['b'].astype(float)[index[:, None], order]
    rows, seen = [], {}
    faces = mesh['faces'].copy()
    for n, face in enumerate(mesh['faces']):
        for k in range(3):
            frame = [*tangent[n, k], *binormal[n, k]]
            key = (int(face[k]), *np.round(frame, 3))
            if key not in seen:
                row = list(mesh['rows'][face[k]])
                row[6:12] = [f'{v:.8f}' for v in frame]
                seen[key] = len(rows)
                rows.append(row)
            faces[n, k] = seen[key]
    assert len(rows) <= 65535, f'{mesh["name"]}: {len(rows)} vertices do not fit 16 bit indices'
    return {'name': mesh['name'], 'materials': mesh['materials'], 'rows': rows, 'faces': faces}


# ---------------------------------------------------------------- geometry

def convert_geometry(args, work, src):
    corners_file = np.load(work/'corners.npz')
    out = work/'civ6'
    imported = out/'import'
    final = out/'final'
    for folder in (imported, final):
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
    private = prepare_nexus(args.nexus.resolve(), out)
    reference = read(args.pantry/'Geometries/WON_Stonehenge_StoneS.geo')
    results = {'importer': {}, 'final': {}}
    for asset, meshes in ASSETS.items():
        blender = {}
        for m in meshes:
            blender[m], results.setdefault('corners_given_a_frame', {})[m] = complete_frames(
                {k: corners_file[f'{m}_{k}'] for k in ('pos', 'n', 'uv', 't', 'b')})
        skeleton, combined = None, []
        for mesh_name in meshes:
            fgx = imported/f'{mesh_name}.fgx'
            import_fbx(args.importer.resolve(), work/'fbx'/f'{mesh_name}.fbx', mesh_name, fgx)
            run(private, 'CivNexus6.exe', 'export', fgx)
            head, (mesh,) = read_cn6(fgx.with_suffix('.cn6'))
            assert (mesh['name'], mesh['materials']) == (mesh_name, [NAME])
            assert re.search(r'^0 "([^"]+)" -1', '\n'.join(head), re.M).group(1) == mesh_name
            pairs = match(mesh, blender[mesh_name])
            results['importer'][mesh_name] = compare(mesh, blender[mesh_name], pairs)
            skeleton = skeleton or head
            combined.append(add_tangents(mesh, blender[mesh_name], pairs))
        cn6 = out/f'{asset}.cn6'
        write_cn6(cn6, skeleton, combined)
        fgx = final/f'{asset}.fgx'
        shutil.copy(args.pantry/HOST, fgx)
        run(private, 'CivNexus6.exe', 'overwrite', fgx, cn6)
        run(private, 'oath_ring_fgx.exe', fgx, imported/f'{asset}.fgx')
        check = final/f'{asset}-readback.fgx'
        shutil.copy(fgx, check)
        run(private, 'CivNexus6.exe', 'export', check)
        head, read_back = read_cn6(check.with_suffix('.cn6'))
        assert re.search(r'^0 "([^"]+)" -1', '\n'.join(head), re.M).group(1) == asset
        assert [m['name'] for m in read_back] == list(meshes)
        for mesh in read_back:
            assert mesh['materials'] == [NAME] and set(mesh['faces'][:, 3]) == {0}
            pairs = match(mesh, blender[mesh['name']])
            results['final'][mesh['name']] = compare(mesh, blender[mesh['name']], pairs, tangents=True)
        check.unlink()

        model = ET.fromstring(ET.tostring(reference))
        name(model, 'm_Name', asset)
        name(model, 'm_ModelName', asset)
        name(model, 'm_SourceFilePath', f'{asset}.fbx')
        name(model, 'm_SourceObjectName', asset)
        name(model, 'm_ClassName', CLASSES[asset])
        name(model, 'm_DataFiles/Element/m_RelativePath', f'{asset}.fgx')
        name(model, 'm_Tags/Element', CLASSES[asset])
        name(model, 'm_Bones/Element', asset)
        listing = model.find('m_Meshes')
        template = ET.tostring(listing.find('Element'))
        listing.clear()
        for mesh in read_back:
            entry = ET.fromstring(template)
            name(entry, 'm_Name', mesh['name'])
            name(entry, 'm_Groups/Element/m_Name', NAME)
            entry.find('m_Groups/Element/m_nPrims').text = str(len(mesh['faces']))
            entry.find('m_nPrimitiveCount').text = str(len(mesh['faces']))
            entry.find('m_nVertexCount').text = str(len(mesh['rows']))
            listing.append(entry)
        write(model, src/'Geometries'/f'{asset}.geo')
        shutil.copy(fgx, src/'Geometries'/f'{asset}.fgx')
    shutil.rmtree(private)
    (out/'fgx-check.json').write_text(json.dumps(results, indent=2)+'\n', encoding='utf-8')


def mesh_states(src):
    """Give every mesh of each asset the same per-state materials as its first mesh."""
    for asset, meshes in ASSETS.items():
        path = src/'Assets'/f'{asset}.ast'
        text = path.read_bytes().decode('utf-8')
        newline = '\r\n' if '\r\n' in text else '\n'
        text = text.replace('\r\n', '\n')
        head, rest = text.split('<m_GroupStates>\n', 1)
        body, tail = rest.split('\n\t\t\t\t</m_GroupStates>', 1)
        blocks = re.findall(r'^\t{5}<Element>\n.*?^\t{5}</Element>$', body, re.M | re.S)
        assert '\n'.join(blocks) == body, path
        first = [b for b in blocks if f'<m_MeshName text="{meshes[0]}"' in b]
        assert len(first) == 5, path
        states = [b.replace(f'<m_MeshName text="{meshes[0]}"', f'<m_MeshName text="{m}"')
                  for m in meshes for b in first]
        text = head+'<m_GroupStates>\n'+'\n'.join(states)+'\n\t\t\t\t</m_GroupStates>'+tail
        path.write_bytes(text.replace('\n', newline).encode('utf-8'))


# ---------------------------------------------------------------- textures

def texture(src, pantry, reference, lookup, source, side, rgb=True, normal=False):
    directory = src/'Textures'
    doc = read(pantry/'Textures'/f'{reference}.tex')
    name(doc,'m_Name',lookup)
    name(doc,'m_SourceFilePath',f'{lookup}.tga')
    name(doc,'m_SourceObjectName','')
    name(doc,'m_DataFiles/Element/m_RelativePath',f'{lookup}.dds')
    levels = side.bit_length()
    doc.find('m_Height').text = doc.find('m_Width').text = str(side)
    doc.find('m_NumMipMaps').text = str(levels-1)
    write(doc,directory/f'{lookup}.tex')
    dds = (pantry/'Textures'/f'{reference}.dds').read_bytes()
    header = bytearray(dds[:128])
    for offset, value in ((12,side),(16,side),(28,levels)):
        struct.pack_into('<I',header,offset,value)
    source = source.convert('RGBA' if rgb else 'L')
    buffer = [header]
    for level in range(levels):
        size = side >> level
        image = source.resize((size,size),Image.Resampling.LANCZOS)
        if normal:
            values = np.asarray(image,dtype=float).copy()
            xyz = values[:,:,:3]/127.5-1
            xyz /= np.linalg.norm(xyz,axis=2,keepdims=True)
            values[:,:,:3] = np.rint((xyz*.5+.5)*255)
            image = Image.fromarray(values.astype('uint8'))
        buffer.append(image.tobytes())
    (directory/f'{lookup}.dds').write_bytes(b''.join(buffer))


def strategic_texture(render):
    subject = render.crop(render.getbbox())
    subject.thumbnail((180,164),Image.Resampling.LANCZOS)
    x = (256-subject.width)//2
    y = (256-subject.height)//2
    shadow = Image.new('L',(256,256))
    d = ImageDraw.Draw(shadow)
    d.ellipse((x+14,y+subject.height*.52,x+subject.width+7,y+subject.height+6), fill=79)
    shadow = shadow.filter(ImageFilter.GaussianBlur(6))
    sprite = Image.new('RGBA',(256,256))
    sprite.putalpha(shadow)
    layer = Image.new('RGBA',(256,256))
    layer.alpha_composite(subject,(x,y))
    stroke = Image.new('RGBA',(256,256),OUTLINE+(0,))
    stroke.putalpha(layer.getchannel('A').filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(.7)))
    sprite.alpha_composite(stroke)
    sprite.alpha_composite(layer)
    build = sprite.copy()
    badge = Image.new('RGBA',(160,160))
    d = ImageDraw.Draw(badge)
    d.ellipse((32,32,128,128),fill=(42,74,63,245),outline=(246,212,139,255),width=5)
    d.polygon([(63,101),(71,108),(101,76),(93,68)],fill=(230,173,91))
    d.polygon([(79,55),(94,50),(114,67),(111,77),(99,90),(76,67)],fill=(246,224,169))
    build.alpha_composite(badge.resize((80,80),Image.Resampling.LANCZOS),(88,88))

    def revealed(img):
        lum = np.asarray(img.convert('L'),dtype=float)
        ramp = np.stack([np.interp(lum,RAMP_L,RAMP[:,i]) for i in range(3)],-1)
        tint = Image.fromarray(np.rint(ramp).astype('uint8')).convert('RGBA')
        tint.putalpha(img.getchannel('A'))
        return tint

    return {'Visible':sprite,'Revealed':revealed(sprite),
            'UnderConstruction_Visible':build,'UnderConstruction_Revealed':revealed(build)}


def write_textures(args, work, src):
    for kind in ('B', 'N', 'G'):
        lookup = f'{NAME}_{kind}'
        image = Image.open(work/'textures'/f'{lookup}.png')
        assert image.size == (SIDE, SIDE)
        texture(src, args.pantry, f'Stonehenge_{kind}', lookup, image, SIDE, rgb=kind != 'G', normal=kind == 'N')
    sprites = strategic_texture(Image.open(work/'views/strategic.png').convert('RGBA'))
    (work/'sprites').mkdir(exist_ok=True)
    for key, image in sprites.items():
        image.save(work/'sprites'/f'{STRATEGIC}_{key}.png')
        texture(src, args.pantry, 'Wonders_Stonehenge_Visible', f'{STRATEGIC}_{key}', image, 256)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('work', type=Path)
    parser.add_argument('--pantry', type=Path, required=True)
    parser.add_argument('--importer', type=Path, required=True)
    parser.add_argument('--nexus', type=Path, required=True)
    args = parser.parse_args()
    work = args.work.resolve()
    src = Path(__file__).resolve().parents[1]/'src'
    convert_geometry(args, work, src)
    mesh_states(src)
    write_textures(args, work, src)
    print((work/'civ6/fgx-check.json').read_text(encoding='utf-8'))


if __name__ == '__main__':
    main()
