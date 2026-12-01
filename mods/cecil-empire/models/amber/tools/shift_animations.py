"""Copy the game animations Amber plays with her moved shoulder joints, and sample them.

Run from models/amber after rebuild_body.py has written body-v2/shoulder-offsets.txt:

    python tools/shift_animations.py "<SDK pantry>" body-v2

Writes body-v2/anim/<clip>.fgx (the edited animation) and <clip>__<start>-<end>.na2
(its samples on the unchanged Scout skeleton, which the Blender preview reads).
"""

from pathlib import Path
import re
import shutil
import subprocess
import sys

HERE = Path(__file__).resolve().parent
AMBER = HERE.parent
REPO = AMBER.parent.parent
CSC = Path(r'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe')
CIVNEXUS = AMBER / 'civnexus6' / 'bin' / 'Release' / 'CivNexus6.exe'


def clips():
    ast = (REPO / 'src' / 'Assets' / 'TSOD_CE_Amber.ast').read_text(encoding='utf-8')
    return sorted(set(re.findall(r'(?:Missionary|UnitMedium|Scout)_[A-Za-z]+', ast)))


def build(tool):
    exe = tool.with_suffix('.exe')
    if not exe.exists() or exe.stat().st_mtime < tool.stat().st_mtime:
        subprocess.run([str(CSC), '/nologo', '/unsafe', '/platform:x64', f'/out:{exe}', str(tool)], check=True)
    # Needed for the .NET 4 runtime to load the 32/64-bit mixed Firaxis assemblies.
    shutil.copy(AMBER / 'civ6' / '_local' / 'SampleScoutAnimation.exe.config', exe.with_name(exe.name + '.config'))
    return exe


def main(pantry, body):
    pantry, body = Path(pantry).resolve(), Path(body).resolve()
    offsets = body / 'shoulder-offsets.txt'
    source, anim = body / 'anim-source', body / 'anim'
    for folder in (source, anim):
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
    names = []
    for name in clips():
        original = pantry / 'Animations' / f'{name}.fgx'
        if original.exists():
            shutil.copy(original, source / original.name)
            names.append(name)
        else:
            print('not in the SDK pantry, left out:', name)
    shift = build(HERE / 'ShiftAnimationBones.cs')
    sample = AMBER / 'civ6' / '_local' / 'SampleScoutAnimation.exe'
    host = AMBER / 'civ6' / '_local' / 'Scout_Root.fgx'
    subprocess.run([str(shift), str(CIVNEXUS), str(offsets), str(anim)]
                   + [str(source / f'{n}.fgx') for n in names], check=True)
    subprocess.run([str(sample), str(CIVNEXUS), str(host)] + [str(anim / f'{n}.fgx') for n in names], check=True)
    shutil.rmtree(source)
    print(f'{len(names)} animations written to {anim}')


if __name__ == '__main__':
    main(*sys.argv[1:3])
