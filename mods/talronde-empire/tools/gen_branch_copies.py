#!/usr/bin/env python3
"""Writes the Mithril Vault Branch luxury-copy rows into two SQL files, as literal rows between GENERATED markers.

One RESOURCECLASS_ARTIFACT resource with Frequency 0 per officially placed luxury (Frequency or SeaFrequency above 0),
named RESOURCE_TSOD_TALRONDE_COPY_<luxury name without RESOURCE_>; its name tag is LOC_TSOD_TALRONDE_COPY_<NAME>_NAME.
Happiness is the official luxury's value. Names are the game's own zh_Hans_CN and en_US names of each luxury.

  src/Core/TsoDTL_MithrilVault.sql         Types and Resources rows
  src/Texts/TsoDTL_Text_MithrilVault.sql   LocalizedText rows

    python3 tools/gen_branch_copies.py                          # rewrite both blocks
    python3 tools/gen_branch_copies.py --check                  # exit 1 when a file differs from the list below
    python3 tools/gen_branch_copies.py --cache DebugGameplay.sqlite   # also compare the list with a game cache (read-only)

A luxury added by a later game version needs one line in LUXURIES (type, zh name, en name, Happiness) and a rerun;
until then Scripts/TsoDTL_Mithril.lua skips that luxury and logs the missing copy.
"""
from __future__ import annotations

import argparse
import re
import sqlite3
import sys
import urllib.parse
from pathlib import Path

MOD = Path(__file__).resolve().parents[1]
CORE = MOD / 'src' / 'Core' / 'TsoDTL_MithrilVault.sql'
TEXT = MOD / 'src' / 'Texts' / 'TsoDTL_Text_MithrilVault.sql'

# Official luxuries placed on the map by the full game (base, Rise and Fall, Gathering Storm, Gran Colombia and Maya).
LUXURIES = [
    ('RESOURCE_AMBER', '琥珀', 'Amber', 4),
    ('RESOURCE_CITRUS', '柑橘', 'Citrus', 4),
    ('RESOURCE_COCOA', '可可豆', 'Cocoa', 4),
    ('RESOURCE_COFFEE', '咖啡', 'Coffee', 4),
    ('RESOURCE_COTTON', '棉花', 'Cotton', 4),
    ('RESOURCE_DIAMONDS', '钻石', 'Diamonds', 4),
    ('RESOURCE_DYES', '染料', 'Dyes', 4),
    ('RESOURCE_FURS', '皮草', 'Furs', 4),
    ('RESOURCE_GYPSUM', '石膏', 'Gypsum', 4),
    ('RESOURCE_HONEY', '蜂蜜', 'Honey', 4),
    ('RESOURCE_INCENSE', '熏香', 'Incense', 4),
    ('RESOURCE_IVORY', '象牙', 'Ivory', 4),
    ('RESOURCE_JADE', '玉', 'Jade', 4),
    ('RESOURCE_MARBLE', '大理石', 'Marble', 4),
    ('RESOURCE_MERCURY', '水银', 'Mercury', 4),
    ('RESOURCE_OLIVES', '橄榄', 'Olives', 4),
    ('RESOURCE_PEARLS', '珍珠', 'Pearls', 4),
    ('RESOURCE_SALT', '盐', 'Salt', 4),
    ('RESOURCE_SILK', '丝绸', 'Silk', 4),
    ('RESOURCE_SILVER', '银', 'Silver', 4),
    ('RESOURCE_SPICES', '香料', 'Spices', 4),
    ('RESOURCE_SUGAR', '糖', 'Sugar', 4),
    ('RESOURCE_TEA', '茶叶', 'Tea', 4),
    ('RESOURCE_TOBACCO', '烟草', 'Tobacco', 4),
    ('RESOURCE_TRUFFLES', '松露', 'Truffles', 4),
    ('RESOURCE_TURTLES', '海龟', 'Turtles', 4),
    ('RESOURCE_WHALES', '鲸鱼', 'Whales', 4),
    ('RESOURCE_WINE', '葡萄酒', 'Wine', 4),
]

BLOCK_RE = re.compile(r'(-- BEGIN GENERATED[^\n]*\n)(.*?)(-- END GENERATED\n)', re.S)


def short(resource_type: str) -> str:
    return resource_type[len('RESOURCE_'):]


def core_block() -> str:
    rows_types = ',\n'.join(f"    ('RESOURCE_TSOD_TALRONDE_COPY_{short(t)}', 'KIND_RESOURCE')" for t, _, _, _ in LUXURIES)
    rows_res = ',\n'.join(
        f"    ('RESOURCE_TSOD_TALRONDE_COPY_{short(t)}', 'LOC_TSOD_TALRONDE_COPY_{short(t)}_NAME', 'RESOURCECLASS_ARTIFACT', {h}, 0, 0)"
        for t, _, _, h in LUXURIES)
    return (f'INSERT INTO Types (Type, Kind) VALUES\n{rows_types};\n\n'
            f'INSERT INTO Resources (ResourceType, Name, ResourceClassType, Happiness, Frequency, Clumped) VALUES\n{rows_res};\n')


def text_block() -> str:
    lines = []
    for t, zh, en, _ in LUXURIES:
        tag = f'LOC_TSOD_TALRONDE_COPY_{short(t)}_NAME'
        lines.append(f"    ('zh_Hans_CN', '{tag}', '{zh}（分部副本）'),")
        lines.append(f"    ('en_US',      '{tag}', '{en} (Branch Copy)'),")
    return '\n'.join(lines) + '\n'


def rewrite(path: Path, body: str, check: bool) -> bool:
    """True when the file already holds `body` between its markers."""
    text = path.read_text(encoding='utf-8')
    match = BLOCK_RE.search(text)
    if match is None:
        sys.exit(f'{path}: no GENERATED block')
    if match.group(2) == body:
        return True
    if not check:
        path.write_text(text[:match.start(2)] + body + text[match.end(2):], encoding='utf-8')
    return False


def compare_cache(cache: str) -> int:
    uri = 'file:' + urllib.parse.quote(str(Path(cache).resolve())) + '?mode=ro'
    con = sqlite3.connect(uri, uri=True)
    rows = con.execute("SELECT ResourceType, Happiness FROM Resources WHERE ResourceClassType = 'RESOURCECLASS_LUXURY' "
                       "AND (Frequency > 0 OR SeaFrequency > 0) ORDER BY ResourceType").fetchall()
    mine = {t: h for t, _, _, h in LUXURIES}
    problems = 0
    for t, h in rows:
        if t not in mine:
            print(f'cache luxury without a copy row: {t}')
            problems += 1
        elif mine[t] != h:
            print(f'Happiness differs for {t}: list {mine[t]}, cache {h}')
            problems += 1
    absent = sorted(set(mine) - {t for t, _ in rows})
    print(f'cache: {len(rows)} placed luxuries, list: {len(mine)}' + (f'; not in this cache: {", ".join(absent)}' if absent else ''))
    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--check', action='store_true', help='write nothing; exit 1 when a file differs')
    parser.add_argument('--cache', help='DebugGameplay.sqlite to compare the luxury list with')
    args = parser.parse_args()
    problems = compare_cache(args.cache) if args.cache else 0
    same = [rewrite(CORE, core_block(), args.check), rewrite(TEXT, text_block(), args.check)]
    for path, ok in zip((CORE, TEXT), same):
        print(f'{path.relative_to(MOD)}: ' + ('up to date' if ok else ('differs' if args.check else 'rewritten')))
    return 1 if problems or (args.check and not all(same)) else 0


if __name__ == '__main__':
    sys.exit(main())
