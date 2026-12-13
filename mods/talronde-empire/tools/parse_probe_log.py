#!/usr/bin/env python3
"""Collect the TSODTL_PROBE lines of a Lua.log into docs/probe-results.json.

A line looks like `<Context>: TSODTL_PROBE <id> key=value key=value`. Values become numbers, booleans or null
(`nil`); everything else stays text. One call stores one named run; storing the same run name again replaces it,
other runs stay, so results of several game launches can sit in one file.

    source ~/.civ6env
    python3 tools/parse_probe_log.py --run 2026-12-12-a             # from $CIV6_LOGS_DIR/Lua.log
    python3 tools/parse_probe_log.py --log saved/Lua.log --run b --summary
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

MOD = Path(__file__).resolve().parents[1]
OUT = MOD / 'docs' / 'probe-results.json'
MARK = 'TSODTL_PROBE '
NUMBER = re.compile(r'^-?\d+(\.\d+)?$')


def value(text: str):
    if text == 'nil':
        return None
    if text in ('true', 'false'):
        return text == 'true'
    if NUMBER.match(text):
        return float(text) if '.' in text else int(text)
    return text


def parse_line(line: str, number: int):
    at = line.find(MARK)
    if at < 0:
        return None
    parts = line[at + len(MARK):].split()
    if not parts:
        return None
    context = line[:at].strip().rstrip(':').strip()
    fields, extra = {}, []
    for token in parts[1:]:
        key, sep, raw = token.partition('=')
        if sep and key:
            fields[key] = value(raw)
        else:
            extra.append(token)
    record = {'id': parts[0], 'context': context, 'line': number, 'fields': fields}
    if extra:
        record['extra'] = extra
    return record


def parse_log(path: Path) -> list:
    records = []
    with path.open(encoding='utf-8', errors='replace') as handle:
        for number, line in enumerate(handle, 1):
            record = parse_line(line.rstrip('\n'), number)
            if record is not None:
                records.append(record)
    return records


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--log', help='Lua.log to read (default: $CIV6_LOGS_DIR/Lua.log)')
    ap.add_argument('--out', default=str(OUT), help='probe-results.json to update')
    ap.add_argument('--run', default='default', help='name of this run; storing a name again replaces its records')
    ap.add_argument('--summary', action='store_true', help='print the number of lines per probe id')
    args = ap.parse_args()

    log = Path(args.log) if args.log else None
    if log is None and os.environ.get('CIV6_LOGS_DIR'):
        log = Path(os.environ['CIV6_LOGS_DIR']) / 'Lua.log'
    if log is None or not log.is_file():
        sys.exit('Lua.log not found: run `source ~/.civ6env` or pass --log')

    records = parse_log(log)
    out = Path(args.out)
    data = json.loads(out.read_text(encoding='utf-8')) if out.is_file() else {'runs': {}}
    data.setdefault('runs', {})[args.run] = {'log': log.name, 'records': records}
    out.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')

    counts = {}
    for r in records:
        counts[r['id']] = counts.get(r['id'], 0) + 1
    print('run %s: %d probe lines from %s -> %s' % (args.run, len(records), log.name, out))
    if args.summary:
        for key in sorted(counts):
            print('  %s: %d' % (key, counts[key]))
    return 0 if records else 1


if __name__ == '__main__':
    sys.exit(main())
