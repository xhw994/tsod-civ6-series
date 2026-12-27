"""Linux box, game closed: the SilverTest mod group with Talronde on and only the series mods the probe config wants (#79).

Usage: modgroup.py "<Mods.sqlite>" talronde|silver|all
  talronde  Talronde alone (P1-P2 configs A and C)        silver  Talronde and Silver (configs B and D)        all  the whole allow list
It runs tools/devbox_modgroup.py from a temporary copy with an edited allow list, so the repository tool stays untouched. Run it again with
"all" when the probes are done.
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path

TALRONDE = 'b2076a79-a97c-4a10-9bf3-f3249ae961fd'
SERIES = {'silver': 'ee886c1e-b449-4f75-8fd6-c130914b33d6', 'cecil': '4883e185-c2d7-4031-aae3-b67e4e885a24',
          'typhon': '1e55d0b1-f5d9-48d4-a9b4-32e488b7bf21', 'sorin': '286fcfa0-3cbe-4b1b-a917-66e252b6e986',
          'dream': '3b138c5a-bb00-42ce-9ae2-2186fbd5595b'}
KEEP = {'talronde': set(), 'silver': {'silver'}, 'all': set(SERIES)}

if len(sys.argv) != 3 or sys.argv[2] not in KEEP:
    sys.exit(__doc__)
tool = next((p / 'tools' / 'devbox_modgroup.py' for p in Path(__file__).resolve().parents if (p / 'tools' / 'devbox_modgroup.py').is_file()), None)
if tool is None:
    sys.exit('tools/devbox_modgroup.py not found')
source = tool.read_text(encoding='utf-8')
for name, guid in SERIES.items():
    if name not in KEEP[sys.argv[2]]:
        source, n = re.subn(r"\n\s*'%s',[^\n]*" % guid, '', source)
        if n != 1:
            sys.exit('allow list entry of %s not found in %s' % (name, tool))
source = source.replace('ALLOW = {', "ALLOW = {'%s', " % TALRONDE, 1)
with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / 'devbox_modgroup_probe.py'
    script.write_text(source, encoding='utf-8')
    sys.exit(subprocess.run([sys.executable, str(script), sys.argv[1]]).returncode)
