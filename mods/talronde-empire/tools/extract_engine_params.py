#!/usr/bin/env python3
"""Read engine parameters from the game's DebugGameplay.sqlite into docs/balance-baseline.json (node "engine").

The database is opened read-only. Every value carries its source (table and primary key).
Other nodes of the baseline file are left as they are.

    source ~/.civ6env
    python3 tools/extract_engine_params.py            # rewrite the engine node
    python3 tools/extract_engine_params.py --check    # exit 1 when the stored node differs from the database
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sqlite3
import sys
import urllib.parse
from pathlib import Path

MOD = Path(__file__).resolve().parents[1]
BASELINE = MOD / 'docs' / 'balance-baseline.json'
DB_REL = "AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Cache/DebugGameplay.sqlite"
DB_LABEL = '$CIV6_PFX/' + DB_REL

# Melee ladder named by the design: one land melee unit per era.
MELEE_LADDER = ['UNIT_WARRIOR', 'UNIT_SWORDSMAN', 'UNIT_MAN_AT_ARMS', 'UNIT_MUSKETMAN',
                'UNIT_LINE_INFANTRY', 'UNIT_INFANTRY', 'UNIT_MECHANIZED_INFANTRY']

GLOBALS = {
    'food_growth': {
        'names': ['CITY_FOOD_CONSUMPTION_PER_POPULATION', 'CITY_GROWTH_THRESHOLD', 'CITY_GROWTH_MULTIPLIER',
                  'CITY_GROWTH_EXPONENT', 'CITY_GROWTH_OCCUPATION_MULTIPLIER', 'YIELD_FOOD_CITY_TERRAIN_REPLACE',
                  'IDENTITY_PER_TURN_FROM_STARVATION', 'CITY_POPULATION_NO_WATER', 'CITY_POPULATION_COAST',
                  'CITY_POPULATION_RIVER_LAKE', 'CITY_POPULATION_AQUEDUCT_MIN', 'CITY_POPULATION_AQUEDUCT_BOOST'],
        'like': ['CITY_HOUSING_LEFT_%'],
    },
    'amenities': {
        'names': ['CITY_POP_PER_AMENITY', 'CITY_AMENITIES_FOR_FREE', 'THRESHOLD_SHIFT_PER_MISSING_AMENITY',
                  'LUXURY_HAPPINESS_MINIMUM', 'LUXURY_HAPPINESS_LOSS_PER_ERA'],
        'like': [],
    },
    'combat': {
        'names': ['COMBAT_BASE_DAMAGE', 'COMBAT_MAX_EXTRA_DAMAGE', 'COMBAT_WOUNDED_DAMAGE_MULTIPLIER',
                  'COMBAT_POWER_SCALING', 'COMBAT_POWER_DAMPENER', 'COMBAT_MINIMUM_DAMAGE', 'COMBAT_MAX_HIT_POINTS',
                  'COMBAT_MAX_NUM_ATTACKS', 'COMBAT_DAMAGE_MULTIPLIER_MINIMUM', 'COMBAT_CORPS_STRENGTH_MODIFIER',
                  'COMBAT_ARMY_STRENGTH_MODIFIER', 'COMBAT_FLANKING_BONUS_MODIFIER', 'COMBAT_SUPPORT_BONUS_MODIFIER',
                  'COMBAT_RIVER_DEFENSE', 'EXPERIENCE_PROMOTE_HEALED'],
        'like': ['COMBAT_HEAL_%'],
    },
    'religion': {
        'names': ['RELIGION_HEALING_MULTIPLIER', 'COMBAT_RELIGIOUS_FOLLOWING_CITY_TILE',
                  'COMBAT_RELIGIOUS_HOLY_CITY_TILE', 'TOURISM_DIFFERENT_RELIGION_REDUCTION'],
        'like': ['RELIGION_%'],
    },
    'tourism': {
        'names': [],
        'like': ['TOURISM_%'],
    },
}


def num(v):
    if v is None:
        return None
    for conv in (int, float):
        try:
            return conv(v)
        except (TypeError, ValueError):
            pass
    return v


def connect(db: Path) -> sqlite3.Connection:
    return sqlite3.connect('file:' + urllib.parse.quote(str(db)) + '?mode=ro', uri=True)


def rows(con, sql, *args):
    cur = con.execute(sql, args)
    cols = [d[0] for d in cur.description]
    return [dict(zip(cols, r)) for r in cur.fetchall()]


def global_params(con, spec):
    out = {}
    wanted = set(spec['names'])
    for pattern in spec['like']:
        for (name,) in con.execute('SELECT Name FROM GlobalParameters WHERE Name LIKE ? ORDER BY Name', (pattern,)):
            wanted.add(name)
    for name in sorted(wanted):
        r = con.execute('SELECT Value FROM GlobalParameters WHERE Name = ?', (name,)).fetchone()
        if r is None:
            raise SystemExit('GlobalParameters has no row %s' % name)
        out[name] = {'value': num(r[0]), 'source': {'table': 'GlobalParameters', 'pk': {'Name': name}}}
    return out


def official_global_values(game_dir: Path) -> dict:
    """Values of the official XML in load order: Base, Expansion1, Expansion2."""
    files = ['Base/Assets/Gameplay/Data/GlobalParameters.xml', 'DLC/Expansion1/Data/Expansion1_GlobalParameters.xml',
             'DLC/Expansion2/Data/Expansion2_GlobalParameters.xml']
    values = {}
    for rel in files:
        text = (game_dir / rel).read_text(encoding='utf-8-sig')
        for m in re.finditer(r'<(?:Replace|Row)\s+Name="([^"]+)"\s+Value="([^"]*)"', text):
            values[m.group(1)] = m.group(2)
    return values


def official_modifier_ids(game_dir: Path) -> set:
    ids = set()
    pat = re.compile(r'ModifierId="([A-Za-z0-9_]+)"|<ModifierId>([A-Za-z0-9_]+)</ModifierId>')
    dirs = [game_dir / 'Base/Assets/Gameplay/Data'] + sorted((game_dir / 'DLC').glob('*/Data'))
    for d in dirs:
        for f in d.glob('*.xml'):
            for m in pat.finditer(f.read_text(encoding='utf-8-sig', errors='replace')):
                ids.add(m.group(1) or m.group(2))
    return ids


def norm_bool(v):
    s = str(v).strip().lower()
    return {'true': '1', 'false': '0'}.get(s, s)


def cross_check(con, game_dir: Path) -> dict:
    official = official_global_values(game_dir)
    mismatches = []
    checked = 0
    for name, value in con.execute('SELECT Name, Value FROM GlobalParameters ORDER BY Name'):
        if name not in official:
            continue
        checked += 1
        a, b = norm_bool(official[name]), norm_bool(value)
        same = a == b
        if not same:
            try:
                same = float(a) == float(b)
            except ValueError:
                pass
        if not same:
            mismatches.append({'name': name, 'official_xml': official[name], 'database': value})
    return {'globalparameters_checked_against_official_xml': checked, 'mismatches': mismatches,
            'xml_files': 'Base GlobalParameters.xml, Expansion1 and Expansion2 *_GlobalParameters.xml'}


def modifiers_with_args(con, like_sql, official_ids):
    out = []
    for m in rows(con, 'SELECT ModifierId, ModifierType FROM Modifiers WHERE ' + like_sql + ' ORDER BY ModifierId'):
        if m['ModifierId'] not in official_ids:
            continue
        args = {a['Name']: num(a['Value']) for a in rows(
            con, 'SELECT Name, Value FROM ModifierArguments WHERE ModifierId = ? ORDER BY Name', m['ModifierId'])}
        out.append({'ModifierId': m['ModifierId'], 'ModifierType': m['ModifierType'], 'arguments': args})
    return out


def build_engine(con, game_dir: Path) -> dict:
    eng = {'meta': {'database': DB_LABEL,
                    'scope': 'official rows only; rows added by mods are filtered by cross-checking official XML ids'}}
    eng['meta']['cross_check'] = cross_check(con, game_dir)

    for group, spec in GLOBALS.items():
        eng[group] = global_params(con, spec)

    happiness = rows(con, 'SELECT HappinessType, MinimumAmenityScore, MaximumAmenityScore, GrowthModifier, '
                          'NonFoodYieldModifier, RebellionPoints FROM Happinesses ORDER BY MaximumAmenityScore')
    eng['amenities']['Happinesses'] = {'rows': happiness,
                                       'source': {'table': 'Happinesses', 'pk': ['HappinessType']}}
    eng['amenities']['luxury_amenities'] = {
        'rows': rows(con, "SELECT Happiness, COUNT(*) AS resources FROM Resources "
                          "WHERE ResourceClassType = 'RESOURCECLASS_LUXURY' GROUP BY Happiness ORDER BY Happiness"),
        'source': {'table': 'Resources', 'pk': ['ResourceType'], 'filter': "ResourceClassType = 'RESOURCECLASS_LUXURY'"}}
    eng['amenities']['entertainment_buildings'] = {
        'rows': rows(con, "SELECT BuildingType, Entertainment, RegionalRange, PrereqDistrict FROM Buildings "
                          "WHERE Entertainment > 0 AND BuildingType NOT LIKE '%TSOD%' ORDER BY BuildingType"),
        'source': {'table': 'Buildings', 'pk': ['BuildingType'], 'columns': ['Entertainment', 'RegionalRange']}}
    eng['amenities']['BUILDING_ARENA_RegionalRange'] = {
        'value': num(con.execute("SELECT RegionalRange FROM Buildings WHERE BuildingType = 'BUILDING_ARENA'").fetchone()[0]),
        'source': {'table': 'Buildings', 'pk': {'BuildingType': 'BUILDING_ARENA'}, 'column': 'RegionalRange'}}

    eng['terrain_food'] = {
        'terrain_rows': rows(con, "SELECT TerrainType, YieldChange FROM Terrain_YieldChanges "
                                  "WHERE YieldType = 'YIELD_FOOD' ORDER BY TerrainType"),
        'terrains_without_food': [r[0] for r in con.execute(
            "SELECT TerrainType FROM Terrains WHERE TerrainType NOT IN (SELECT TerrainType FROM Terrain_YieldChanges "
            "WHERE YieldType = 'YIELD_FOOD') ORDER BY TerrainType")],
        'feature_rows': rows(con, "SELECT FeatureType, YieldChange FROM Feature_YieldChanges "
                                  "WHERE YieldType = 'YIELD_FOOD' AND FeatureType NOT LIKE '%TSOD%' ORDER BY FeatureType"),
        'source': {'table': 'Terrain_YieldChanges', 'pk': ['TerrainType', 'YieldType'],
                   'feature_table': 'Feature_YieldChanges'}}

    eng['game_speed'] = {
        'GameSpeeds': {'rows': rows(con, 'SELECT GameSpeedType, CostMultiplier, CivicUnlockMaxCost, '
                                         'CivicUnlockPerTurnDrop, CivicUnlockMinCost FROM GameSpeeds '
                                         'ORDER BY CostMultiplier'),
                       'source': {'table': 'GameSpeeds', 'pk': ['GameSpeedType']}},
        'GameSpeed_Scalings': {'rows': rows(con, 'SELECT GameSpeedScalingType, GameSpeedType, ScalingType, '
                                                 'DefaultCostMultiplier FROM GameSpeed_Scalings '
                                                 'ORDER BY GameSpeedScalingType'),
                               'source': {'table': 'GameSpeed_Scalings', 'pk': ['GameSpeedScalingType']}},
        'GameSpeed_Durations': {'rows': rows(con, 'SELECT GameSpeedScalingType, NumberOfTurnsOnStandard, '
                                                  'NumberOfTurnsScaled FROM GameSpeed_Durations '
                                                  'ORDER BY GameSpeedScalingType, NumberOfTurnsOnStandard'),
                                'source': {'table': 'GameSpeed_Durations',
                                           'pk': ['GameSpeedScalingType', 'NumberOfTurnsOnStandard']}}}

    ladder = []
    for unit in MELEE_LADDER:
        r = rows(con, 'SELECT u.UnitType, u.Combat, u.Cost, u.PrereqTech, t.EraType FROM Units u '
                      'LEFT JOIN Technologies t ON t.TechnologyType = u.PrereqTech WHERE u.UnitType = ?', unit)
        if not r:
            raise SystemExit('Units has no row %s' % unit)
        ladder.append(r[0])
    eng['combat']['melee_ladder'] = {'rows': ladder, 'source': {'table': 'Units', 'pk': ['UnitType'], 'column': 'Combat'}}
    eng['combat']['religious_units'] = {
        'rows': rows(con, "SELECT UnitType, ReligiousStrength, SpreadCharges, ReligionEvictPercent FROM Units "
                          "WHERE SpreadCharges > 0 AND UnitType NOT LIKE '%TSOD%' ORDER BY UnitType"),
        'source': {'table': 'Units', 'pk': ['UnitType']}}

    eng['religion']['Projects_XP2_ReligiousPressureModifier'] = {
        'rows': rows(con, 'SELECT ProjectType, ReligiousPressureModifier FROM Projects_XP2 '
                          'WHERE ReligiousPressureModifier IS NOT NULL AND ReligiousPressureModifier != 0 '
                          'ORDER BY ProjectType'),
        'source': {'table': 'Projects_XP2', 'pk': ['ProjectType']}}

    space = rows(con, 'SELECT p.ProjectType, p.Cost, p.CostProgressionModel, p.CostProgressionParam1, p.PrereqTech, '
                      'p.PrereqDistrict, x.RequiredPowerWhileActive, x.ReligiousPressureModifier, '
                      'x.MaxSimultaneousInstances FROM Projects p LEFT JOIN Projects_XP2 x '
                      'ON x.ProjectType = p.ProjectType WHERE p.SpaceRace = 1 ORDER BY p.Cost, p.ProjectType')
    eng['space_race'] = {'projects': {'rows': space, 'source': {'table': 'Projects', 'pk': ['ProjectType'],
                                                                'filter': 'SpaceRace = 1', 'joined': 'Projects_XP2'}}}

    official_ids = official_modifier_ids(game_dir)
    space_mods = modifiers_with_args(con, "ModifierType LIKE '%SPACE_RACE%'", official_ids)
    tour_mods = modifiers_with_args(con, "ModifierType LIKE '%TOURISM%'", official_ids)
    eng['space_race']['official_modifiers'] = {
        'rows': space_mods,
        'source': {'table': 'Modifiers', 'pk': ['ModifierId'], 'joined': 'ModifierArguments',
                   'filter': "ModifierType LIKE '%SPACE_RACE%'"}}
    eng['tourism_modifiers'] = {
        'rows': tour_mods,
        'source': {'table': 'Modifiers', 'pk': ['ModifierId'], 'joined': 'ModifierArguments',
                   'filter': "ModifierType LIKE '%TOURISM%'"}}

    eng['great_works'] = {
        'tourism_by_object_type': {
            'rows': rows(con, "SELECT GreatWorkObjectType, MIN(Tourism) AS min_tourism, MAX(Tourism) AS max_tourism, "
                              "COUNT(*) AS works FROM GreatWorks WHERE GreatWorkType NOT LIKE '%TSOD%' "
                              "AND GreatWorkType NOT LIKE '%HERO%' GROUP BY GreatWorkObjectType "
                              "ORDER BY GreatWorkObjectType"),
            'source': {'table': 'GreatWorks', 'pk': ['GreatWorkType'], 'column': 'Tourism'}},
        'object_types': [r[0] for r in con.execute('SELECT GreatWorkObjectType FROM GreatWorkObjectTypes '
                                                   'ORDER BY GreatWorkObjectType')],
        'world_wonders': {'value': con.execute("SELECT COUNT(*) FROM Buildings WHERE IsWonder = 1 "
                                               "AND BuildingType NOT LIKE '%TSOD%'").fetchone()[0],
                          'source': {'table': 'Buildings', 'pk': ['BuildingType'], 'filter': 'IsWonder = 1'}},
        'natural_wonders': {'value': con.execute("SELECT COUNT(*) FROM Features WHERE NaturalWonder = 1 "
                                                 "AND FeatureType NOT LIKE '%TSOD%'").fetchone()[0],
                            'source': {'table': 'Features', 'pk': ['FeatureType'], 'filter': 'NaturalWonder = 1'}}}

    eng['settler'] = {
        'rows': rows(con, 'SELECT UnitType, PopulationCost, Cost FROM Units WHERE PopulationCost > 0 '
                          "AND UnitType NOT LIKE '%TSOD%' ORDER BY UnitType"),
        'source': {'table': 'Units', 'pk': ['UnitType'], 'column': 'PopulationCost'}}
    return eng


def paths(args):
    pfx = os.environ.get('CIV6_PFX')
    game = os.environ.get('CIV6_GAME_DIR')
    db = Path(args.db) if args.db else (Path(pfx) / DB_REL if pfx else None)
    gdir = Path(args.game_dir) if args.game_dir else (Path(game) if game else None)
    if db is None or gdir is None or not db.is_file() or not gdir.is_dir():
        sys.exit('database or game directory not found: run `source ~/.civ6env` or pass --db and --game-dir')
    return db, gdir


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--db', help='DebugGameplay.sqlite (default: $CIV6_PFX/%s)' % DB_REL)
    ap.add_argument('--game-dir', help='game install directory (default: $CIV6_GAME_DIR)')
    ap.add_argument('--baseline', default=str(BASELINE), help='balance-baseline.json to update')
    ap.add_argument('--check', action='store_true', help='compare with the stored engine node, exit 1 on a difference')
    args = ap.parse_args()

    db, gdir = paths(args)
    con = connect(db)
    engine = build_engine(con, gdir)
    con.close()

    target = Path(args.baseline)
    data = json.loads(target.read_text(encoding='utf-8')) if target.is_file() else {}
    if args.check:
        if data.get('engine') == engine:
            print('engine node matches the database')
            return 0
        print('engine node differs from the database; run extract_engine_params.py without --check')
        return 1
    data['engine'] = engine
    target.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('engine node written to %s (%d GlobalParameters cross-checked, %d mismatches)' % (
        target, engine['meta']['cross_check']['globalparameters_checked_against_official_xml'],
        len(engine['meta']['cross_check']['mismatches'])))
    return 0


if __name__ == '__main__':
    sys.exit(main())
