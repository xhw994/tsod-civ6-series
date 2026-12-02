"""Turn the exported CN6 into the Civ6 source files of the Star Temple unit.

python -B -X utf8 tools/star_temple_game_pack.py [--install]   build, check and write the pantry
python -B -X utf8 tools/star_temple_game_pack.py --cook        cook that pantry on its own

Needs star_temple_game_export.py first and the SDK assets. Writes models/star-temple/game-p9b/:
civ6/ (FGX, readback, verification), death/ (own death clip, bone samples), pantry/ (isolated
cook source). --install copies the pantry's unit files into src/.
"""
import hashlib
import json
import math
import shutil
import struct
import subprocess
import sys
import xml.etree.ElementTree as ET
from copy import deepcopy
from pathlib import Path

from PIL import Image, ImageOps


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


PROJECT = Path(__file__).resolve().parent.parent
MODELS = PROJECT / 'models/star-temple'
OUT = MODELS / 'game-p9b'
COOK = OUT / 'civ6'
DEATH = OUT / 'death'
PANTRY = OUT / 'pantry'
TOOL = OUT / 'tool'
SRC = PROJECT / 'src'
CNX = MODELS / 'toolchain/civnexus6/bin'
HOST_FGX = MODELS / 'toolchain/host/host-gdr.fgx'
ASSETS = paths.civ6_sdk_assets() / "Civ6"
BASE = ASSETS / 'pantry'
EXP = ASSETS / 'DLC/Expansion2/pantry'
CSC = paths.csc()
COOKER = paths.civ6_sdk_dir() / "AssetModTools/Cooker/Civ6AssetCooker_FinalRelease.exe"

NAME = 'TSOD_StarTemple'
CLIP = 'TSOD_StarTemple_Death'
DEATH_SLOTS = ('DEATH_1', 'DEATH_A')
BONE = 'GDR_Root'
EMISSIVE_WEIGHT = 2.0  # the value on the official GDR material
SIZE = 1024
# slot -> (SDK .tex template, source map)
CHANNELS = {'BaseColor': ('GDR_albedo', 'BaseColor'), 'Normal': ('GDR_Normal', 'Normal'),
            'Metalness': ('GDR_metalness', 'Metallic'), 'Gloss': ('GDR_gloss', 'Roughness'),
            'Emissive': ('GDR_emissive', 'Emission')}
# slot -> (SDK .tex template, grey value): flat maps that keep the material's slot set equal to the GDR's,
# so material and rigid vertex layout (see build_fgx) are the pair the official GDR mesh head_back draws with.
FLAT = {'AO': ('GDR_AO', 255), 'TintMask': ('GDR_tint', 0)}
FLAT_SIZE = 16
OLD_PARTS = ('StarTemple_Hull', 'StarTemple_Garden', 'StarTemple_Palace', 'StarTemple_Engine')


def run(*args, cwd=None):
    result = subprocess.run([str(a) for a in args], cwd=cwd, capture_output=True)
    out = (result.stdout + result.stderr).decode('mbcs', 'replace')
    if result.returncode:
        raise SystemExit(f'{args[0]} failed ({result.returncode}):\n{out}')
    return out.strip()


def read_cn6(path):
    lines = path.read_text(encoding='utf-8').splitlines()
    start = next(i for i, line in enumerate(lines) if line.startswith('meshes:'))
    skeleton = [line.strip() for line in lines[lines.index('skeleton') + 1:start]]
    meshes, section = {}, None
    for line in lines[start + 1:]:
        line = line.strip()
        if line.startswith('mesh:'):
            mesh = meshes[line[6:-1]] = {'materials': [], 'vertices': [], 'triangles': []}
        elif line in ('materials', 'vertices', 'triangles'):
            section = line
        elif line and line != 'end':
            if section == 'materials':
                mesh['materials'].append(line.strip('"'))
            elif section == 'vertices':
                mesh['vertices'].append([float(v) for v in line.split()])
            else:
                mesh['triangles'].append([int(v) for v in line.split()])
    return skeleton, meshes


def build_fgx(exe):
    """CivNexus6 writes the CN6 meshes into a copy of the host FGX; the Granny helper makes them rigid on BONE
    in the vertex layout of the GDR's rigid mesh head_back; CivNexus6 exports the result again for the check.

    Pitfall: the game only has render pipelines for the layouts official units ship. The GDR body layout
    (bone weights plus three UV sets) on a one-bone mesh has none: the unit drew nothing or a flat purple
    fallback, Renderer.log "Unable to locate appropriate Pipeline State Object".
    """
    fgx = COOK / f'{NAME}.fgx'
    source = COOK / 'star-temple-p9b.cn6'
    shutil.copy2(HOST_FGX, fgx)
    log = run(CNX / 'CivNexus6.exe', 'overwrite', fgx, source)
    log += '\n' + run(exe, 'rigid', HOST_FGX, fgx, BONE)
    probe = COOK / 'fgx-readback.fgx'
    shutil.copy2(fgx, probe)
    log += '\n' + run(CNX / 'CivNexus6.exe', 'export', probe)
    probe.unlink()
    (COOK / 'civnexus6.log').write_text(log + '\n', encoding='utf-8')
    return fgx, source


def verify_fgx(fgx, source):
    src_bones, src = read_cn6(source)
    dst_bones, dst = read_cn6(COOK / 'fgx-readback.cn6')
    assert src_bones == dst_bones and len(dst_bones) == 160, 'skeleton changed'
    bone_index = next(int(b.split()[0]) for b in dst_bones if b.split()[1] == f'"{BONE}"')
    assert list(src) == list(dst), (list(src), list(dst))
    fields = {'position': (0, 3, 1e-4), 'normal': (3, 6, 3e-3), 'tangent': (6, 9, 3e-3),
              'binormal': (9, 12, 3e-3), 'uv1': (12, 14, 1e-3)}
    report = {}
    for name, a in src.items():
        b = dst[name]
        assert a['materials'] == b['materials'] == [name], (name, b['materials'])
        assert len(a['triangles']) == len(b['triangles']) and len(a['vertices']) == len(b['vertices']), name
        worst = dict.fromkeys(fields, 0.0)
        groups = set()
        # Face by face: same indices and group, and every corner's data survives.
        for face, other in zip(a['triangles'], b['triangles']):
            assert face == other, (name, face, other)
            groups.add(other[3])
            for index in other[:3]:
                v, w = a['vertices'][index], b['vertices'][index]
                for key, (lo, hi, _) in fields.items():
                    worst[key] = max(worst[key], max(abs(v[i] - w[i]) for i in range(lo, hi)))
        for key, (_, _, limit) in fields.items():
            assert worst[key] <= limit, (name, key, worst[key])
        # A rigid mesh reads back as every slot on its bone, the full weight in the first.
        for w in b['vertices']:
            assert w[18:26] == [bone_index] * 8 and w[26:34] == [255, 0, 0, 0, 0, 0, 0, 0], (name, w[18:34])
        assert groups == {0}, (name, groups)
        report[name] = {'triangles': len(b['triangles']), 'vertices': len(b['vertices']), 'material_group': 0,
                        'max_corner_error': {k: round(v, 8) for k, v in worst.items()}}
    total = sum(r['triangles'] for r in report.values())
    expected = json.loads((COOK / 'cn6-source.json').read_text(encoding='utf-8'))['levels'][0]['triangles']
    assert total == expected, (total, expected)
    result = {'fgx_sha256': hashlib.sha256(fgx.read_bytes()).hexdigest(), 'host_skeleton_identical': True,
              'bones': len(dst_bones), 'binding': f'rigid on {BONE} (#{bone_index}), head_back vertex layout',
              'triangles': total, 'meshes': report}
    (COOK / 'fgx-verification.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
    return dst, result


# --- death clip ------------------------------------------------------------------------------

def quat_mul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)


def quat_matrix(q):
    x, y, z, w = q
    return ((1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)),
            (2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)),
            (2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)))


def axis_quat(axis, degrees):
    half = math.radians(degrees) / 2
    q = [0.0, 0.0, 0.0, math.cos(half)]
    q[axis] = math.sin(half)
    return tuple(q)


# Rest orientation of GDR_Root under Root (the bone sits at the origin).
BONE_REST = (0.5, 0.5, 0.5, -0.5)
PIVOT = (0.0, 0.0, 255.0)  # about deck height, host units
# time, roll (about +X, forward), nose-down pitch (about +Y), yaw, lowest point above ground, forward drift
STORY = ((0.00, 0, 0, 0, 165, 0),   # hovering
         (0.15, 4, -2, 0, 160, 0),  # shudder
         (0.35, -3, 1, 0, 162, 0),
         (0.55, 5, 1, 0, 156, 0),   # lift fails
         (1.20, 10, 5, 2, 128, 8),
         (2.20, 18, 12, 4, -8, 26),  # first impact
         (2.45, 17, 7, 4, 14, 30),   # bounce
         (2.75, 22, 6, 5, -14, 33),
         (3.20, 23, 7, 5, -18, 34),
         (4.666667, 25, 8, 5, -34, 36))  # settles into the ground


def story_at(t):
    for a, b in zip(STORY, STORY[1:]):
        if a[0] <= t <= b[0]:
            u = (t - a[0]) / (b[0] - a[0])
            smooth = u * u * (3 - 2 * u)
            values = [a[i] + (b[i] - a[i]) * smooth for i in range(1, 6)]
            if a[0] in (0.55, 1.20):  # free fall: height follows t squared over both segments
                s = (t - 0.55) / (2.20 - 0.55)
                values[3] = 156 + (-8 - 156) * s * s
            return values
    return list(STORY[-1][1:])


def death_motion(vertices):
    """Rigid motion per 1/30 s as (time, quaternion, translation) in model space."""
    frames = []
    for i in range(141):
        t = min(i / 30, 4.666667)
        roll, pitch, yaw, floor, drift = story_at(t)
        q = quat_mul(axis_quat(2, yaw), quat_mul(axis_quat(1, pitch), axis_quat(0, roll)))
        r = quat_matrix(q)
        centre = [sum(r[a][b] * PIVOT[b] for b in range(3)) for a in range(3)]
        shift = [PIVOT[a] - centre[a] for a in range(3)]
        lowest = min(r[2][0] * x + r[2][1] * y + r[2][2] * z for x, y, z in vertices) + shift[2]
        shift[0] += drift
        shift[2] += floor - lowest
        frames.append((t, q, shift))
    return frames


def compile_granny():
    TOOL.mkdir(parents=True, exist_ok=True)
    for item in CNX.iterdir():
        if item.suffix.lower() in ('.dll', '.txt'):
            shutil.copy2(item, TOOL / item.name)
    exe = TOOL / 'star_temple_granny.exe'
    run(CSC, '/nologo', '/unsafe', '/platform:x64', f'/out:{exe}', '/r:Firaxis.Granny.dll',
        '/r:Firaxis.Utility.dll', '/r:Firaxis.IO.dll', PROJECT / 'tools/star_temple_granny.cs', cwd=TOOL)
    shutil.copy2(CNX / 'CivNexus6.exe.config', f'{exe}.config')
    return exe


def clip_source(name):
    for pantry in (EXP, BASE):
        anm = pantry / 'Animations' / f'{name}.anm'
        if anm.exists():
            return pantry / 'Animations' / ET.parse(anm).getroot().find('m_DataFiles/Element/m_RelativePath').get('text')
    raise FileNotFoundError(name)


def build_death(exe, meshes, fgx, bindings):
    DEATH.mkdir(parents=True, exist_ok=True)
    vertices = sorted({tuple(v[:3]) for mesh in meshes.values() for v in mesh['vertices']})
    motion = death_motion(vertices)
    keys, previous = [], None
    for t, q, shift in motion:
        local = quat_mul(q, BONE_REST)
        if previous and sum(a * b for a, b in zip(local, previous)) < 0:
            local = tuple(-v for v in local)
        previous = local
        keys.append(' '.join(f'{v:.7f}' for v in (t, *shift, *local)))
    (DEATH / 'death-keys.txt').write_text('\n'.join(keys) + '\n', encoding='ascii')
    clip = DEATH / f'{CLIP}.fgx'
    print(run(exe, 'death', clip_source('GDR_Death'), DEATH / 'death-keys.txt', clip))

    # Sample every bound clip on the final skeleton: this is what the game does to the mesh.
    clips = [clip]
    for animation in sorted(set(bindings.values()) - {CLIP}):
        copy = DEATH / 'bound-clips' / f'{animation}.fgx'
        copy.parent.mkdir(exist_ok=True)
        shutil.copy2(clip_source(animation), copy)
        clips.append(copy)
    print(run(exe, 'sample', fgx, DEATH / 'bone-samples.json', BONE, f'{1 / 30:.9f}', *clips))
    samples = json.loads((DEATH / 'bone-samples.json').read_text(encoding='utf-8'))['clips']

    # The saved clip must reproduce the designed motion; every other clip must leave the bone still.
    error = 0.0
    for (t, q, shift), frame in zip(motion, samples[CLIP]['frames']):
        assert abs(frame[0] - t) < 1e-3, (frame[0], t)
        r = quat_matrix(q)
        want = [r[0][0], r[1][0], r[2][0], 0, r[0][1], r[1][1], r[2][1], 0, r[0][2], r[1][2], r[2][2], 0, *shift, 1]
        error = max(error, max(abs(a - b) for a, b in zip(frame[1:], want)))
    assert error < 0.05, error
    identity = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
    still = {name: max(abs(a - b) for frame in row['frames'] for a, b in zip(frame[1:], identity))
             for name, row in samples.items() if name != CLIP}
    assert max(still.values()) < 1e-3, still

    def lowest(frame):
        m = frame[1:]
        return min(x * m[2] + y * m[6] + z * m[10] + m[14] for x, y, z in vertices)

    heights = [(f[0], round(lowest(f), 1)) for f in samples[CLIP]['frames']]
    report = {'bone': BONE, 'duration': samples[CLIP]['duration'], 'keys': len(keys),
              'max_matrix_error_after_save': round(error, 6),
              'other_clips_max_deviation_from_rest': {k: round(v, 6) for k, v in still.items()},
              'lowest_point_height_by_time': heights[::6] + [heights[-1]]}
    (DEATH / 'death-verification.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    return clip, report


# --- pantry ----------------------------------------------------------------------------------

def read_xml(path):
    return ET.parse(path).getroot()


def write_xml(root, relative):
    path = PANTRY / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(root)
    path.write_bytes(ET.tostring(root, encoding='UTF-8', xml_declaration=True))


def set_text(element, path, value):
    element.find(path).set('text', value)


def write_dds(image, target):
    # Uncompressed RGBA or single-channel DDS with a full mip chain, the layout of the GDR SDK textures.
    rgba = image.mode == 'RGBA'
    side = image.width
    mips = side.bit_length()
    pixel_format = (32, 65, 0, 32, 255, 65280, 16711680, 4278190080) if rgba else (32, 64, 0, 8, 255, 0, 0, 0)
    fields = (124, 135175, side, side, 0, 1, mips, *([0] * 11), *pixel_format, 4198408, 0, 0, 0, 0)
    with target.open('wb') as handle:
        handle.write(b'DDS ' + struct.pack('<31I', *fields))
        for level in range(mips):
            size = side >> level
            handle.write((image if not level else image.resize((size, size), Image.Resampling.BOX)).tobytes())
    assert target.stat().st_size == 128 + (4 if rgba else 1) * sum((side >> i) ** 2 for i in range(mips))


def write_tex(name, template, size):
    texture = read_xml(BASE / f'Textures/{template}.tex')
    for key, value in {'m_Width': size, 'm_Height': size, 'm_NumMipMaps': size.bit_length()}.items():
        texture.find(key).text = str(value)
    set_text(texture, 'm_Name', name)
    set_text(texture, 'm_SourceFilePath', '')
    set_text(texture, 'm_DataFiles/Element/m_RelativePath', f'{name}.dds')
    write_xml(texture, f'Textures/{name}.tex')


def write_textures(summary):
    (PANTRY / 'Textures').mkdir(parents=True, exist_ok=True)
    done = {}
    for row in summary.values():
        material = row['material']
        for slot, (template, source) in CHANNELS.items():
            name = f'{material}_{slot}'
            image = Image.open(COOK / 'source-textures' / row['maps'][source]).convert('RGB')
            if slot in ('Metalness', 'Gloss'):
                image = image.getchannel(0)
                if slot == 'Gloss':
                    image = ImageOps.invert(image)
            image = image.resize((SIZE, SIZE), Image.Resampling.LANCZOS if image.mode == 'RGB' else Image.Resampling.BOX)
            if image.mode == 'RGB':
                image = image.convert('RGBA')
            write_dds(image, PANTRY / 'Textures' / f'{name}.dds')
            write_tex(name, template, SIZE)
            done[name] = list(image.size)
    for slot, (template, value) in FLAT.items():
        name = f'StarTemple_{slot}'
        write_dds(Image.new('L', (FLAT_SIZE, FLAT_SIZE), value), PANTRY / 'Textures' / f'{name}.dds')
        write_tex(name, template, FLAT_SIZE)
        done[name] = [FLAT_SIZE, FLAT_SIZE]
    return done


def write_materials(summary):
    for row in summary.values():
        name = row['material']
        material = read_xml(BASE / 'Materials/GDR.mtl')
        set_text(material, 'm_Name', name)
        for param in material.find('m_CookParams/m_Values'):
            slot = param.find('m_ParamName').get('text')
            if param.find('m_eObjectType') is not None:
                assert slot in CHANNELS or slot in FLAT, slot
                set_text(param, 'm_ObjectName', f'{name}_{slot}' if slot in CHANNELS else f'StarTemple_{slot}')
            elif slot == 'Emissive_Minimum_Weight':
                param.find('m_fValue').text = f'{EMISSIVE_WEIGHT:.6f}'
        write_xml(material, f'Materials/{name}.mtl')


def write_geometry(meshes, fgx):
    geo = read_xml(EXP / 'Geometries/GDR.geo')
    set_text(geo, 'm_Name', NAME)
    set_text(geo, 'm_SourceFilePath', '')
    set_text(geo, 'm_DataFiles/Element/m_RelativePath', f'{NAME}.fgx')
    container = geo.find('m_Meshes')
    template = deepcopy(container[0])
    container.clear()
    for name, mesh in meshes.items():
        element = deepcopy(template)
        set_text(element, 'm_Name', name)
        set_text(element, 'm_Groups/Element/m_Name', name)
        element.find('m_Groups/Element/m_nPrims').text = str(len(mesh['triangles']))
        element.find('m_nPrimitiveCount').text = str(len(mesh['triangles']))
        element.find('m_nVertexCount').text = str(len(mesh['vertices']))
        assert element.findtext('m_nBoundBoneCount') == '1'
        container.append(element)
    write_xml(geo, f'Geometries/{NAME}.geo')
    shutil.copy2(fgx, PANTRY / 'Geometries' / f'{NAME}.fgx')


def asset_root():
    """The GDR asset reduced to its animation bindings, with the death slots on the temple's own clip."""
    asset = read_xml(EXP / 'Assets/GDR.ast')
    behavior = asset.find('m_BehaviorData/m_behaviorDataSets')
    for block in list(behavior)[1:]:
        behavior.remove(block)
    bindings = {}
    for element in behavior.iter('Element'):
        slot, clip = element.find('m_SlotName'), element.find('m_AnimationName')
        if slot is None or clip is None:
            continue
        if slot.get('text') in DEATH_SLOTS:
            clip.set('text', CLIP)
        bindings[slot.get('text')] = clip.get('text')
    assert all(bindings.get(slot) == CLIP for slot in DEATH_SLOTS), bindings
    return asset, bindings


def write_asset(asset, summary):
    set_text(asset, 'm_Name', NAME)
    set_text(asset, 'm_GeometrySet/m_ModelInstances/Element/m_GeoName', NAME)
    states = asset.find('m_GeometrySet/m_ModelInstances/Element/m_GroupStates')
    template = deepcopy(states[0])
    states.clear()
    for mesh, row in summary.items():
        state = deepcopy(template)
        set_text(state, 'm_GroupName', mesh)
        set_text(state, 'm_MeshName', mesh)
        set_text(state, 'm_Values/m_Values/Element/m_ObjectName', row['material'])
        states.append(state)
    write_xml(asset, f'Assets/{NAME}.ast')


def write_clip(clip):
    anm = read_xml(EXP / 'Animations/GDR_Death.anm')
    set_text(anm, 'm_SourceFilePath', '')
    set_text(anm, 'm_SourceObjectName', CLIP)
    set_text(anm, 'm_DataFiles/Element/m_RelativePath', f'{CLIP}.fgx')
    set_text(anm, 'm_Name', CLIP)
    write_xml(anm, f'Animations/{CLIP}.anm')
    shutil.copy2(clip, PANTRY / 'Animations' / f'{CLIP}.fgx')


def install():
    for old in OLD_PARTS:
        for path in [SRC / f'Materials/{old}.mtl', *(SRC / 'Textures').glob(f'{old}_*')]:
            path.unlink(missing_ok=True)
    copied = []
    for folder in ('Geometries', 'Assets', 'Materials', 'Textures', 'Animations'):
        (SRC / folder).mkdir(exist_ok=True)
        for path in sorted((PANTRY / folder).iterdir()):
            shutil.copy2(path, SRC / folder / path.name)
            copied.append(f'{folder}/{path.name}')
    return copied


def cook():
    """Cook the isolated pantry with the SDK cooker; MSBuild hides cooker failures, a direct run does not."""
    output = OUT / 'cooked'
    shutil.rmtree(output, ignore_errors=True)
    common = [COOKER, '--absolute_paths', '--no_mt', '--config', COOKER.parent / 'Civ6.cfg', '--pantry', PANTRY]
    for pantry in (BASE, EXP, ASSETS.parent / 'pantry'):
        common += ['--pantry', pantry]
    jobs = [(platform, [*common, '--mode', 'XLP', '--platform', platform,
                        '--stewpot', output / 'Platforms' / platform / 'BLPs', PANTRY / f'XLPs/{NAME}.xlp'])
            for platform in ('Windows', 'MacOS')]
    jobs.append(('ArtDef', [*common, '--mode', 'ArtDef', '--platform', 'Windows',
                            '--banquet_hall', output / 'ArtDefs', PANTRY / 'ArtDefs/Units.artdef']))
    report = {}
    output.mkdir(parents=True)
    for label, command in jobs:
        result = subprocess.run([str(a) for a in command], cwd=output, capture_output=True)
        log = (result.stdout + result.stderr).decode('mbcs', 'replace')
        (output / f'cook-{label}.log').write_text(log, encoding='utf-8')
        assert result.returncode == 0, f'cooker {label} exit {result.returncode}, see {output}/cook-{label}.log'
        report[label] = {'exit': result.returncode}
    for platform in ('Windows', 'MacOS'):
        root = output / 'Platforms' / platform / 'BLPs'
        files = {str(p.relative_to(root)).replace('\\', '/'): p.stat().st_size for p in root.rglob('*') if p.is_file()}
        assert 'units/tsod_star_temple.blp' in files, files
        shared = [name for name in files if name.startswith('SHARED_DATA/')]
        assert any(CLIP in name for name in shared), shared
        report[platform].update(blp_bytes=files['units/tsod_star_temple.blp'], shared_files=len(shared),
                                temple_shared=sorted(n for n in shared if 'StarTemple' in n))
    (output / 'cook-report.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    return report


def main():
    if '--cook' in sys.argv:
        print(json.dumps(cook(), indent=2))
        return
    summary = json.loads((COOK / 'cn6-source.json').read_text(encoding='utf-8'))['meshes']
    exe = compile_granny()
    fgx, source = build_fgx(exe)
    meshes, verification = verify_fgx(fgx, source)
    print(f'FGX readback: {verification["triangles"]:,} triangles, {len(meshes)} meshes, {verification["binding"]}')

    shutil.rmtree(PANTRY, ignore_errors=True)
    asset, bindings = asset_root()
    clip, death = build_death(exe, meshes, fgx, bindings)
    print(f'death clip: {death["keys"]} keys, matrix error {death["max_matrix_error_after_save"]}')
    write_geometry(meshes, fgx)
    write_asset(asset, summary)
    write_materials(summary)
    textures = write_textures(summary)
    (PANTRY / 'Animations').mkdir(exist_ok=True)
    write_clip(clip)
    for relative in (f'XLPs/{NAME}.xlp', 'ArtDefs/Units.artdef'):
        (PANTRY / relative).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(SRC / relative, PANTRY / relative)
    print(f'pantry: {PANTRY} ({len(textures)} textures)')
    if '--install' in sys.argv:
        print('installed into src:', *install(), sep='\n  ')


if __name__ == '__main__':
    main()
