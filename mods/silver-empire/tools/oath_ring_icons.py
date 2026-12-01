"""Make the Oath Ring wonder icons from the model render, with the suite's icon pipeline.

python tools/oath_ring_icons.py <work> --suite <civ6-modding-suite> --source <png for the art library>

Reads <work>/views/icon.png (oath_ring_model.py render). Overwrites the DDS of the existing
ICON_BUILDING_TSOD_SILVER_OATH_RING and _FOW entries in src/Textures; their .tex stay as they are.
The icon registration reads only the normal sizes: the fog atlas is the normal 38 px file.
"""

from argparse import ArgumentParser
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


ICON = 'ICON_BUILDING_TSOD_SILVER_OATH_RING'
# Subject across 88 % of the square: the 6 % margin of the series' icon briefs.
FILL = .88


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('work', type=Path)
    parser.add_argument('--suite', type=Path, required=True)
    parser.add_argument('--source', type=Path, required=True)
    args = parser.parse_args()
    repo = Path(__file__).resolve().parents[1]
    textures = repo/'src/Textures'
    render = args.work.resolve()/'views/icon.png'

    sys.path.insert(0, str(args.suite/'scripts/make'))
    import art_pipeline

    assert not args.source.exists(), f'{args.source} exists: rename the old picture first'
    art_pipeline.fit(art_pipeline.load_square(render), FILL).save(args.source)

    with tempfile.TemporaryDirectory() as temporary:
        out = Path(temporary)
        subprocess.run([sys.executable, str(args.suite/'scripts/make/art_pipeline.py'), 'icon', 'building',
                        str(args.source), ICON, '--out', str(out), '--key', 'none', '--fill', str(FILL),
                        '--preview', str(args.work/'icon-preview')], check=True)
        made = sorted(out.glob(f'{ICON}*.dds'))
        existing = sorted(p.name for p in textures.glob(f'{ICON}*.dds'))
        assert [p.name for p in made] == existing, (existing, [p.name for p in made])
        for path in made:
            shutil.copy(path, textures/path.name)
    print(f'{len(existing)} icon textures replaced')


if __name__ == '__main__':
    main()
