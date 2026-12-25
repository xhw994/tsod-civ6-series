"""Linux box, game closed: make the SilverTest mod group and select it.

Official content stays enabled; of the other mods only the allow list does.

Usage: devbox_modgroup.py "<user LocalAppData game dir>/Mods.sqlite" [--also GUID [GUID ...]]

--also may be repeated or given multiple GUIDs to enable extra mods for this run (e.g. test harnesses).
"""
import argparse
import re
import shutil
import sqlite3
import subprocess
import sys
from pathlib import Path

ALLOW = {
    'ee886c1e-b449-4f75-8fd6-c130914b33d6',  # Silver Empire
    '4883e185-c2d7-4031-aae3-b67e4e885a24',  # Cecil Empire
    '1e55d0b1-f5d9-48d4-a9b4-32e488b7bf21',  # Typhon Empire
    '286fcfa0-3cbe-4b1b-a917-66e252b6e986',  # Sorin Giant Tree
    '3b138c5a-bb00-42ce-9ae2-2186fbd5595b',  # Dream City
    'b2076a79-a97c-4a10-9bf3-f3249ae961fd',  # Talronde Empire
    'f1e02dd3-6a94-47c4-a2d7-1d5219d8a40e',  # Advanced Cheat Menu (Light)
    '47dccacd-f1d0-4f25-bb02-deb2b528c833',  # Enhanced Mod Manager
}
GROUP = 'SilverTest'
GUID_RE = re.compile(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')

ap = argparse.ArgumentParser()
ap.add_argument('mods_sqlite')
ap.add_argument(
    '--also',
    nargs='+',
    action='extend',
    default=[],
    metavar='GUID',
    help='enable one or more extra mod GUIDs besides the allow list (repeatable)',
)
args = ap.parse_args()

extras = [g.strip('{}').lower() for g in args.also]
bad = [g for g in extras if not GUID_RE.fullmatch(g)]
if bad:
    sys.exit('invalid GUID(s): %s' % ', '.join(bad))
allow = ALLOW | set(extras)

if 'CivilizationVI' in subprocess.run(['ps', '-eo', 'comm'], capture_output=True, text=True).stdout:
    sys.exit('game is running, stop')

db = Path(args.mods_sqlite)
backup = db.with_name(db.name + '.before-silvertest')
if not backup.exists():
    shutil.copy2(db, backup)
con = sqlite3.connect(db)
cur = con.cursor()


def official(path):
    parts = [p.lower() for p in path.replace(chr(92), '/').split('/')]
    return 'dlc' in parts and 'workshop' not in parts and 'mods' not in parts


mods = cur.execute('''select m.ModRowId, m.ModId, s.Path from Mods m
    join ScannedFiles s on s.ScannedFileRowId = m.ScannedFileRowId''').fetchall()
row = cur.execute('select ModGroupRowId from ModGroups where Name=?', (GROUP,)).fetchone()
if row is None:
    order = cur.execute('select coalesce(max(SortIndex), 0) + 1 from ModGroups').fetchone()[0]
    cur.execute('insert into ModGroups (Name, CanDelete, Selected, SortIndex) values (?, 1, 0, ?)', (GROUP, order))
    gid = cur.lastrowid
else:
    gid = row[0]
cur.execute('delete from ModGroupItems where ModGroupRowId=?', (gid,))
enabled_official = enabled_other = disabled = 0
for mod_row, mod_id, path in mods:
    if official(path):
        off, enabled_official = 0, enabled_official + 1
    elif mod_id.strip('{}').lower() in allow:
        off, enabled_other = 0, enabled_other + 1
    else:
        off, disabled = 1, disabled + 1
    cur.execute('insert into ModGroupItems (ModGroupRowId, ModRowId, Disabled) values (?, ?, ?)', (gid, mod_row, off))
cur.execute('update ModGroups set Selected = (ModGroupRowId = ?)', (gid,))
con.commit()
found = {mod_id.strip('{}').lower() for _, mod_id, _ in mods}
print('group %s: official on=%d, allowed on=%d, off=%d, allow-list missing=%s'
      % (GROUP, enabled_official, enabled_other, disabled, sorted(allow - found) or 'none'))
