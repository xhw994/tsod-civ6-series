#!/usr/bin/env python3
"""Writes tests/fixtures/sql_rows.lua: the rows each Core and Compat SQL file adds to a Gathering Storm gameplay database.

The SQL generates most rows from temp tables, so the tests read these rows instead of the SQL text. Run after every SQL edit:
    python tools/build_sql_rows.py --cache <DebugGameplay.sqlite of a Gathering Storm match> [--config-cache <DebugConfiguration.sqlite>]
The cache is copied, never written; without --cache the game's own Cache folder is used. A column that holds NULL is left out.
TsoDTL_Dynamic.sql writes rows for the districts and luxuries of every loaded mod; those of the other series mods are taken out of the copy
first, so the fixture does not depend on which of them the cached match had.
"""
import argparse
import shutil
import sqlite3
import sys
import tempfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parents[1] / "tools"))
import paths  # noqa: E402

sys.path.insert(0, str(paths.suite() / "scripts" / "check"))
import db_diff  # noqa: E402
import db_load_test as lt  # noqa: E402

OUT = ROOT / "tests" / "fixtures" / "sql_rows.lua"
PURGE = ["TSOD_TALRONDE", "DISTRICT_TSOD", "RESOURCE_TSOD"]


def lua(value):
    if isinstance(value, str):
        return "'" + value.replace("\\", "\\\\").replace("'", "\\'").replace("\n", "\\n") + "'"
    return repr(value)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", type=Path, default=lt.default_cache())
    ap.add_argument("--config-cache", type=Path)
    a = ap.parse_args()
    project = ROOT / "src" / "TSODTalrondeEmpire.civ6proj"
    tmp = Path(tempfile.mkdtemp(prefix="tl_rows_"))
    out = ["-- Built by tools/build_sql_rows.py from the SQL files; do not edit. adler32 is the checksum of the SQL file the rows came from.", "return {"]
    count = 0
    for phase, tags, cache in (("InGame", ("UpdateDatabase", "UpdateColors"), a.cache), ("FrontEnd", ("UpdateDatabase",), a.config_cache)):
        if not cache:
            continue
        db = shutil.copy2(cache, tmp / (phase + ".sqlite"))
        if phase == "InGame":
            # UpdateColors files go into a database of their own, whose PlayerColors (Base/Assets/Database/ColorManager.sql) has the alternate colors
            with sqlite3.connect(db) as con:
                for column in ("%s%sColor" % (alt, part) for alt in ("Alt1", "Alt2", "Alt3") for part in ("Primary", "Secondary")):
                    con.execute("ALTER TABLE PlayerColors ADD COLUMN %s TEXT" % column)
            con.close()
        for path, added, errors in db_diff.replay_by_file(project, Path(db), PURGE, phase, tags):
            if errors:
                sys.exit("\n".join("%s:%d %s" % e[:3] for e in errors))
            rel = path.relative_to(ROOT).as_posix()
            out.append("[%s] = { adler32 = %d, rows = {" % (lua(rel), zlib.adler32(path.read_bytes().replace(b"\r", b""))))
            for table, rows in added.items():
                out.append("  %s = {" % table)
                out += ["    { %s }," % ", ".join("%s = %s" % (c, lua(v)) for c, v in row.items()) for row in rows]
                out.append("  },")
                count += len(rows)
            out.append("} },")
    out.append("}")
    OUT.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    shutil.rmtree(tmp, ignore_errors=True)
    print("wrote %s: %d rows" % (OUT.relative_to(ROOT), count))


if __name__ == "__main__":
    main()
