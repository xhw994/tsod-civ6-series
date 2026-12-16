"""Linux box, game closed: SilverTest mod group with the harness AND further mods enabled (tools/devbox_modgroup.py takes only one --also).

Usage: modgroup_extra.py "<Mods.sqlite>" <GUID> [<GUID> ...]

It runs tools/devbox_modgroup.py from a temporary copy whose allow list also holds the given GUIDs, so the repository tool stays untouched; the group name,
the backup of Mods.sqlite and the printed summary are the original's. Needed when the mithril harness runs next to another harness (for example the eggs one).
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path

if len(sys.argv) < 3:
    sys.exit(__doc__)
tool = Path(__file__).resolve().parents[5] / 'tools' / 'devbox_modgroup.py'
source = tool.read_text(encoding='utf-8')
guids = [g.strip('{}').lower() for g in sys.argv[2:]]
if not all(re.fullmatch(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', g) for g in guids):
    sys.exit('not a GUID: %s' % guids)
patched = source.replace('ALLOW = {', 'ALLOW = {' + ''.join("'%s', " % g for g in guids), 1)
if patched == source:
    sys.exit('allow list not found in %s' % tool)
with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / 'devbox_modgroup_extra.py'
    script.write_text(patched, encoding='utf-8')
    sys.exit(subprocess.run([sys.executable, str(script), sys.argv[1]]).returncode)
