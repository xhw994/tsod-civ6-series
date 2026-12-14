#!/usr/bin/env python3
"""Read the extra engine facts the numeric model needs into docs/balance-baseline.json (node "engine_ext").

Sources: official growth modifiers (Modifiers + ModifierArguments, filtered by the official XML ids) and the
drought random events (terrains and improvements they touch). The database is opened read-only.

    source ~/.civ6env
    python3 tools/extract_engine_ext.py            # rewrite the engine_ext node
    python3 tools/extract_engine_ext.py --check    # exit 1 when the stored node differs from the database
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import extract_engine_params as base

MOD = Path(__file__).resolve().parents[1]
BASELINE = MOD / 'docs' / 'balance-baseline.json'


def build_ext(con, game_dir: Path) -> dict:
    official = base.official_modifier_ids(game_dir)
    growth = base.modifiers_with_args(con, "ModifierType LIKE '%ADJUST_CITY_GROWTH%'", official)
    drought = {}
    for (event,) in con.execute("SELECT RandomEventType FROM RandomEvents WHERE EffectOperatorType = 'DROUGHT' "
                                "AND RandomEventType NOT LIKE '%TSOD%' ORDER BY RandomEventType"):
        drought[event] = {
            'terrains': [r[0] for r in con.execute(
                'SELECT TerrainType FROM RandomEvent_Terrains WHERE RandomEventType = ? ORDER BY TerrainType', (event,))],
            'pillaged_improvements': [r[0] for r in con.execute(
                'SELECT ImprovementType FROM RandomEvent_PillagedImprovements WHERE RandomEventType = ? '
                'ORDER BY ImprovementType', (event,))]}
    return {
        'growth_modifiers': {'rows': growth, 'source': {'table': 'Modifiers', 'joined': 'ModifierArguments',
                                                        'filter': "ModifierType LIKE '%ADJUST_CITY_GROWTH%', official ids"}},
        'drought': {'events': drought, 'source': {'table': 'RandomEvents', 'joined': 'RandomEvent_Terrains, '
                                                  'RandomEvent_PillagedImprovements',
                                                  'filter': "EffectOperatorType = 'DROUGHT'"}}}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--db', help='DebugGameplay.sqlite (default: $CIV6_PFX/...)')
    ap.add_argument('--game-dir', help='game install directory (default: $CIV6_GAME_DIR)')
    ap.add_argument('--baseline', default=str(BASELINE), help='balance-baseline.json to update')
    ap.add_argument('--check', action='store_true', help='compare with the stored engine_ext node, exit 1 on a difference')
    args = ap.parse_args()

    db, gdir = base.paths(args)
    con = base.connect(db)
    ext = build_ext(con, gdir)
    con.close()

    target = Path(args.baseline)
    data = json.loads(target.read_text(encoding='utf-8'))
    if args.check:
        if data.get('engine_ext') == ext:
            print('engine_ext node matches the database')
            return 0
        print('engine_ext node differs from the database; run extract_engine_ext.py without --check')
        return 1
    data['engine_ext'] = ext
    target.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('engine_ext node written to %s (%d growth modifiers, %d drought events)' % (
        target, len(ext['growth_modifiers']['rows']), len(ext['drought']['events'])))
    return 0


if __name__ == '__main__':
    sys.exit(main())
