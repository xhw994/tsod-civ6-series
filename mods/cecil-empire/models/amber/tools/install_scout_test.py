"""Apply the verified art patch to the local mod with hash-checked backups."""

import hashlib
import json
import os
from pathlib import Path
import shutil
import sys


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def apply(civ6, active):
    if active.name != 'TSODCecilEmpire' or active.parent.name != 'Mods':
        raise ValueError('Expected the active Mods/TSODCecilEmpire folder.')
    report = json.loads((civ6 / 'test-package-verification.json').read_text(encoding='utf-8'))
    source = civ6 / 'test-package' / active.name
    backup = civ6 / '_local' / 'install-backup'
    if backup.exists():
        raise FileExistsError(f'Keep the existing rollback copy at {backup}')
    for name, sha in report['original'].items():
        assert digest(active / name) == sha, f'Installed baseline changed: {name}'
    for name, sha in {**report['patch'], **report['new']}.items():
        assert digest(source / name) == sha, f'Candidate changed: {name}'
        if name in report['new']:
            assert not (active / name).exists(), f'Already present in mod: {name}'
    for name in report['original']:
        destination = backup / name
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(active / name, destination)

    # Copy new dependencies first so the currently installed files stay valid
    # even if the copy is interrupted before the ArtDef is switched.
    for name, sha in {**report['new'], **report['patch']}.items():
        target = active / name
        target.parent.mkdir(parents=True, exist_ok=True)
        staged = target.with_name(target.name + '.amber-tmp')
        shutil.copy2(source / name, staged)
        assert digest(staged) == sha
        os.replace(staged, target)
    (backup / 'installed-manifest.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    print(f'Installed {len(report["patch"])} Amber art updates and {len(report["new"])} cooked files.')
    print(f'Rollback copies: {backup}')


if __name__ == '__main__':
    apply(*(Path(arg).resolve() for arg in sys.argv[1:]))
