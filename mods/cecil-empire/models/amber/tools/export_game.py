"""Turn the exported mesh into the game files for Amber and, with --apply, put them in src/.

Run from models/amber after export_mesh.py and shift_animations.py:

    python tools/export_game.py "<SDK pantry>" body-v2 [--apply]

Stages body-v2/game/p/ as a piece of the art pantry:
  Geometries/TSOD_CE_Amber.{geo,fgx}   mesh on the skeleton with the moved joints
  Textures/TSOD_CE_Amber_*.{tex,dds}   colour 1024, gloss and metalness 512, the rest flat
  Animations/TSOD_CE_Amber_<clip>.{anm,fgx}   copies of the clips with her joint positions
  Assets/TSOD_CE_Amber.ast             the project's asset, pointed at those copies
The asset starts from the one already in src/, so its slot mapping is kept.
"""

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys

from PIL import Image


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


HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from stage_scout import (ALBEDO_SIZE, ASSET, geometry_cn6, read, text, validate_fgx, value, write,
                         write_dds)

AMBER = HERE.parent
REPO = AMBER.parent.parent
CIVNEXUS = AMBER / 'civnexus6' / 'bin' / 'Release' / 'CivNexus6.exe'
TEMPLATE = AMBER / 'smart-weight' / 'civ6' / '_local' / f'{ASSET}.fgx'
CSC = paths.csc()


def run_tool(*args):
    result = subprocess.run([str(a) for a in args], capture_output=True)
    if result.returncode:
        raise SystemExit(result.stdout.decode('gbk', 'replace') + result.stderr.decode('gbk', 'replace'))
    return result.stdout.decode('gbk', 'replace')


def build_tool(source):
    exe = source.with_suffix('.exe')
    if not exe.exists() or exe.stat().st_mtime < source.stat().st_mtime:
        run_tool(CSC, '/nologo', '/unsafe', '/platform:x64', f'/out:{exe}', source)
    shutil.copy(AMBER / 'civ6' / '_local' / 'SampleScoutAnimation.exe.config', exe.with_name(exe.name + '.config'))
    return exe


def model_file(game):
    """Skeleton, then mesh, into a copy of the previous model file; read it back and compare."""
    cn6 = game / f'{ASSET}.cn6'
    work = game / 'fgx'
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir()
    native = work / f'{ASSET}.fgx'
    print(run_tool(build_tool(HERE / 'SetSkeleton.cs'), CIVNEXUS, TEMPLATE, cn6, native).strip())
    shutil.copy(cn6, work / 'source.cn6')
    run_tool(CIVNEXUS, 'overwrite', native, work / 'source.cn6')
    run_tool(CIVNEXUS, 'export', native)
    report = validate_fgx(work / 'source.cn6', native.with_suffix('.cn6'), native)
    (game / 'fgx-check.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    print(f"model file checked: {report['vertices']} vertices, {report['triangles']} triangles, "
          f"{report['used_bones']} weighted bones, {report['bound_bones']} bound")
    return native, report


def geometry(sdk, pantry, native, report):
    geo = read(sdk / 'Geometries/Scout_Root.geo')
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


def textures(sdk, pantry, body, game):
    colour = Image.open(body / 'amber-atlas.png').convert('RGBA').resize((ALBEDO_SIZE, ALBEDO_SIZE), Image.Resampling.BOX)
    colour.putalpha(255)
    maps = {'BaseColor': ('a', colour),
            'Normal': ('n', Image.new('RGBA', (16, 16), (128, 128, 255, 255))),
            'Gloss': ('g', Image.open(game / 'gloss.png').convert('L')),
            'Metalness': ('m', Image.open(game / 'metal.png').convert('L')),
            'AO': ('ao', Image.new('L', (16, 16), 255)),
            'TintMask': ('t', Image.new('L', (16, 16), 0))}
    dest = pantry / 'Textures'
    dest.mkdir(parents=True, exist_ok=True)
    material = read(REPO / 'src' / 'Materials' / f'{ASSET}.mtl')
    for slot, (suffix, image) in maps.items():
        name = f'{ASSET}_{suffix}'
        assert value(material, slot).find('m_ObjectName').get('text') == name
        levels = write_dds(image, dest / f'{name}.dds')
        texture = read(sdk / f'Textures/Scout_{suffix}.tex')
        text(texture, 'm_Name', name)
        text(texture, 'm_SourceFilePath', '')
        text(texture, 'm_DataFiles/Element/m_RelativePath', f'{name}.dds')
        for field, number in (('m_Height', image.height), ('m_Width', image.width), ('m_NumMipMaps', levels)):
            texture.find(field).text = str(number)
        write(texture, dest / f'{name}.tex')


def animations(sdk, pantry, body):
    """Her own copies of every clip the asset's slots play, under her own names."""
    asset = read(REPO / 'src' / 'Assets' / f'{ASSET}.ast')
    prefix = ASSET + '_'
    clip_of = lambda name: name[len(prefix):] if name.startswith(prefix) else name
    played = sorted({clip_of(ref.get('text')) for ref in asset.iter('m_AnimationName') if ref.get('text')})
    dest = pantry / 'Animations'
    dest.mkdir(parents=True, exist_ok=True)
    for clip in played:
        shifted = body / 'anim' / f'{clip}.fgx'
        if not shifted.exists():
            raise SystemExit(f'no shifted copy of {clip}; run shift_animations.py first')
        shutil.copy2(shifted, dest / f'{prefix}{clip}.fgx')
        entry = read(sdk / 'Animations' / f'{clip}.anm')
        text(entry, 'm_Name', prefix + clip)
        text(entry, 'm_DataFiles/Element/m_RelativePath', f'{prefix}{clip}.fgx')
        write(entry, dest / f'{prefix}{clip}.anm')
    for ref in asset.iter('m_AnimationName'):
        if ref.get('text'):
            ref.set('text', prefix + clip_of(ref.get('text')))
    listed = asset.find('m_Animations')
    for ref in listed:
        if clip_of(ref.get('text')) in played:
            ref.set('text', prefix + clip_of(ref.get('text')))
    missing = {prefix + clip for clip in played} - {ref.get('text') for ref in listed}
    assert not missing, missing
    write(asset, pantry / f'Assets/{ASSET}.ast')
    print(f'{len(played)} animations renamed to her copies')


def apply(pantry):
    """Copy the staged files over the project's art. Animations is replaced as a whole."""
    shutil.rmtree(REPO / 'src' / 'Animations', ignore_errors=True)
    count = 0
    for source in pantry.rglob('*'):
        if source.is_file():
            target = REPO / 'src' / source.relative_to(pantry)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, target)
            count += 1
    print(f'copied {count} files into {REPO / "src"}')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('sdk_pantry', type=Path)
    parser.add_argument('body', type=Path)
    parser.add_argument('--apply', action='store_true')
    options = parser.parse_args()
    sdk, body = options.sdk_pantry.resolve(), options.body.resolve()
    game = body / 'game'
    pantry = game / 'p'
    shutil.rmtree(pantry, ignore_errors=True)
    native, report = model_file(game)
    geometry(sdk, pantry, native, report)
    textures(sdk, pantry, body, game)
    animations(sdk, pantry, body)
    if options.apply:
        apply(pantry)
    else:
        print('staged in', pantry)


if __name__ == '__main__':
    main()
