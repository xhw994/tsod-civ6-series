#!/usr/bin/env python3
"""Talronde balance model: reads docs/balance-baseline.json and docs/research/*, writes docs/balance-results.json.

    python3 tools/balance_model.py            # recompute and write the results
    python3 tools/balance_model.py --check    # recompute, compare with the stored file, exit 1 on a difference

The reference civilisations are the five AI of the 180-turn baseline game (research/baseline-180.tsv and
research/baseline-snapshot.json); engine formulas are checked against research/probe-results.json.
The only randomness is the seeded generator in the Boss fight; floats are rounded to 4 places so the file is reproducible.
"""
from __future__ import annotations

import argparse
import json
import math
import statistics
import sys
from pathlib import Path

MOD = Path(__file__).resolve().parents[1]
BASELINE = MOD / 'docs' / 'balance-baseline.json'
RESULTS = MOD / 'docs' / 'balance-results.json'
RESEARCH = MOD / 'docs' / 'research'
VERSION = '2.0'


def rnd(v):
    if isinstance(v, float):
        return round(v, 4)
    if isinstance(v, dict):
        return {k: rnd(x) for k, x in v.items()}
    if isinstance(v, (list, tuple)):
        return [rnd(x) for x in v]
    return v


def step(table, x):
    """Step function over [[from, value], ...]: the last row whose start is <= x."""
    out = table[0][1]
    for start, value in table:
        if x >= start:
            out = value
    return out


def lerp(table, x):
    """Piecewise-linear interpolation over [[x, y], ...], clamped at both ends."""
    if x <= table[0][0]:
        return table[0][1]
    for (x0, y0), (x1, y1) in zip(table, table[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return table[-1][1]


def med(values):
    m = statistics.median(values)
    return int(m) if float(m).is_integer() else m


def quantile(values, q):
    s = sorted(values)
    return s[min(len(s) - 1, int(math.ceil(q * len(s))) - 1)]


# ---- research inputs ----------------------------------------------------------------------------------------------
def load_tsv(path):
    rows, header = [], None
    for line in Path(path).read_text(encoding='utf-8').splitlines():
        if not line or line.startswith('#'):
            continue
        parts = line.split('\t')
        if header is None:
            header = parts
            continue
        r = dict(zip(header, parts))
        for k in header:
            if k not in ('leader', 'difficulty'):
                r[k] = int(r[k])
        rows.append(r)
    return rows


def load_research(root=RESEARCH):
    root = Path(root)
    return {'tsv': load_tsv(root / 'baseline-180.tsv'),
            'snapshot': json.loads((root / 'baseline-snapshot.json').read_text(encoding='utf-8')),
            'probe': json.loads((root / 'probe-results.json').read_text(encoding='utf-8'))}


def probe_records(probe, pid):
    out = []
    for run, body in probe['runs'].items():
        for r in body['records']:
            if r['id'] == pid:
                out.append(dict(r['fields'], _run=run, _line=r['line']))
    return out


class Model:
    def __init__(self, base, research):
        self.base = base
        self.r = research
        self.e = base['engine']
        self.ext = base['engine_ext']
        self.sc = base['scenario']
        self.sym = {k: v['value'] for k, v in base['symbols'].items()}
        fg = self.e['food_growth']
        self.consume = fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']
        self.center_food = fg['YIELD_FOOD_CITY_TERRAIN_REPLACE']['value']
        self.thr = (fg['CITY_GROWTH_THRESHOLD']['value'], fg['CITY_GROWTH_MULTIPLIER']['value'],
                    fg['CITY_GROWTH_EXPONENT']['value'])
        self.housing_tiers = (fg['CITY_HOUSING_LEFT_50PCT_GROWTH']['value'], fg['CITY_HOUSING_LEFT_25PCT_GROWTH']['value'],
                              fg['CITY_HOUSING_LEFT_ZERO_GROWTH']['value'])
        self.pop_per_amenity = self.e['amenities']['CITY_POP_PER_AMENITY']['value']
        self.happy = {r['HappinessType']: r for r in self.e['amenities']['Happinesses']['rows']}
        self.arena_amenity = next(r['Entertainment'] for r in self.e['amenities']['entertainment_buildings']['rows']
                                  if r['BuildingType'] == 'BUILDING_ARENA')
        cb = self.e['combat']
        self.cb = {k: v['value'] for k, v in cb.items() if isinstance(v, dict) and 'value' in v}
        self.ladder = {r['UnitType']: r for r in cb['melee_ladder']['rows']}
        self.speeds = {r['GameSpeedType']: r for r in self.e['game_speed']['GameSpeeds']['rows']}
        self.ai = self._ai_series()
        self.snap = self._snapshot()

    # ---- engine formulas -------------------------------------------------------------------------------------
    def threshold(self, pop):
        base, mult, exp = self.thr
        return math.floor(base + mult * (pop - 1) + (pop - 1) ** exp)

    def housing_mult(self, housing_left):
        t50, _t25, t0 = self.housing_tiers
        if housing_left > t50:
            return 1.0
        if housing_left == t50:
            return 0.5
        return 0.25 if housing_left >= t0 else 0.0

    def amenity_need(self, pop):
        return -(-pop // self.pop_per_amenity)

    def happiness_of(self, score):
        for name, row in self.happy.items():
            lo, hi = row['MinimumAmenityScore'], row['MaximumAmenityScore']
            if (lo is None or score >= lo) and (hi is None or score <= hi):
                return name
        raise ValueError(score)

    def overall(self, housing_left, happiness_pct, other_fraction):
        """Total growth modifier: housing multiplier times (1 + additive sum), floored at 0."""
        return self.housing_mult(housing_left) * max(0.0, 1.0 + happiness_pct / 100.0 + other_fraction)

    @staticmethod
    def damage(delta, scale=0.04):
        return min(100, max(1, math.floor(30 * math.exp(scale * delta))))

    # ---- baseline from the AI games --------------------------------------------------------------------------
    def _ai_series(self):
        by_turn = {}
        for r in self.r['tsv']:
            by_turn.setdefault(r['turn'], []).append(r)
        out = {}
        for t, rows in sorted(by_turn.items()):
            if t == 1:
                continue
            d = {}
            for k in ('cities', 'population', 'science', 'culture', 'score', 'techs', 'civics', 'districts'):
                vals = sorted(x[k] for x in rows)
                d[k] = {'median': med(vals), 'min': vals[0], 'max': vals[-1], 'values': vals}
            out[t] = d
        return out

    def _snapshot(self):
        out = {}
        for t, body in self.r['snapshot']['turns'].items():
            players = [x for x in body['players'] if x['kind'] == 'player' and x['player'] != 0]
            cities = [x for x in body['cities'] if x['kind'] == 'city' and x['player'] != 0]
            out[int(t)] = {'players': players, 'cities': cities}
        return out

    def baseline_block(self):
        turns = [t for t in self.sc['checkpoints']]
        rows = {}
        for t in turns:
            d = self.ai[t]
            rows[t] = {'cities': d['cities']['median'], 'pop_median': d['population']['median'],
                       'pop_min': d['population']['min'], 'pop_max': d['population']['max'],
                       'pop_values': d['population']['values'], 'science_median': d['science']['median'],
                       'culture_median': d['culture']['median'], 'score_median': d['score']['median']}
        snap = {}
        for t, body in sorted(self.snap.items()):
            pl, cs = body['players'], body['cities']
            def stat(key):
                v = [p[key] for p in pl]
                return {'median': med(v), 'min': min(v), 'max': max(v)}
            net = [p['gold'] - p['maintenance'] for p in pl]
            pops = [c['pop'] for c in cs]
            snap[t] = {'gold_gross': stat('gold'), 'maintenance': stat('maintenance'),
                       'gold_net': {'median': med(net), 'min': min(net), 'max': max(net)},
                       'tourism': stat('tourism'), 'science': stat('science'), 'culture': stat('culture'),
                       'cities': len(cs), 'city_pop': {'p50': med(pops), 'p75': quantile(pops, 0.75),
                                                       'p90': quantile(pops, 0.9), 'max': max(pops)},
                       'amenities_per_city_median': med([c['amenities'] for c in cs]),
                       'needed_per_city_median': med([c['needed'] for c in cs]),
                       'amenity_score_median': med([c['amenities'] - c['needed'] for c in cs]),
                       'items': {k: sum(c[k] for c in cs) for k in ('worldWonders', 'naturalWonders', 'relics', 'artifacts', 'greatWorks')}}
        cities_by_turn = {t: self.ai[t]['cities']['median'] for t in turns}
        founding = self.sc['city_founding_turns']
        match = {t: sum(1 for f in founding if f <= t) == cities_by_turn[t] for t in turns}
        return {'rows': rows, 'snapshot': snap, 'city_count_match': match,
                'observer_excluded': 'player 0 (LEADER_TRAJAN observer seat) is not an AI and is left out',
                'ai_players': len(self.snap[81]['players'])}

    # ---- evidence checks: model against probe records --------------------------------------------------------
    def evidence(self):
        probe = self.r['probe']
        rows, tables = [], {}

        def add(eid, title, n, ok_n, max_err, detail=''):
            rows.append({'id': eid, 'title': title, 'n': n, 'ok': ok_n, 'max_abs_err': max_err, 'detail': detail})

        # E1 growth threshold
        pairs = {}
        for pid in ('P1', 'P2', 'P3', 'P5'):
            for f in probe_records(probe, pid):
                if f.get('part') == 'growth' and isinstance(f.get('threshold'), (int, float)) and isinstance(f.get('pop'), int):
                    pairs[f['pop']] = f['threshold']
        miss = [p for p, t in pairs.items() if t != self.threshold(p)]
        add('E1', 'growth threshold', len(pairs), len(pairs) - len(miss), 0 if not miss else max(abs(pairs[p] - self.threshold(p)) for p in miss),
            'pop %s' % ','.join(str(p) for p in sorted(pairs)))
        tables['thresholds'] = [{'pop': p, 'measured': pairs[p], 'model': self.threshold(p)} for p in sorted(pairs)]

        # E2 food: surplus = foodYield - 2 * pop in every growth record
        n2, ok2, err2 = 0, 0, 0
        for pid in ('P1', 'P2', 'P3'):
            for f in probe_records(probe, pid):
                if f.get('part') == 'growth' and isinstance(f.get('foodYield'), (int, float)) and isinstance(f.get('surplus'), (int, float)):
                    n2 += 1
                    e = abs(f['surplus'] - (f['foodYield'] - self.consume * f['pop']))
                    ok2 += e < 0.01
                    err2 = max(err2, e)
        add('E2', 'consumption 2 per citizen', n2, ok2, err2)

        # E3 starvation reset
        events = []
        seqs = [[f for f in probe_records(probe, 'P1') if f.get('step', '').startswith('t') and 'drops' in f]]
        seqs.append([f for f in probe_records(probe, 'P3') if f.get('part') == 'growth' and f.get('step', '').startswith('starve')])
        for seq in seqs:
            for a, b in zip(seq, seq[1:]):
                if b['pop'] == a['pop'] - 1:
                    pred = self.threshold(b['pop']) + a['surplus']
                    events.append({'pop_from': a['pop'], 'pop_to': b['pop'], 'surplus_before': a['surplus'],
                                   'stock_after': b['food'], 'predicted': pred, 'stock_before': a['food']})
        add('E3', 'starvation reset stock = threshold(new pop) + surplus', len(events),
            sum(1 for e in events if e['stock_after'] == e['predicted']),
            max([abs(e['stock_after'] - e['predicted']) for e in events] or [0]))
        tables['starvation'] = events

        # E4 housing multiplier and total modifier
        n4, ok4, err4 = 0, 0, 0
        n5, ok5, err5 = 0, 0, 0
        hm_pairs = {}
        for run in probe['runs']:
            last = None
            for rec in probe['runs'][run]['records']:
                f = rec['fields']
                if f.get('part') == 'growth' and isinstance(f.get('pop'), int):
                    last = f
                elif f.get('part') == 'gmod' and last is not None and 'housing' in f:
                    n4 += 1
                    left = f['housing'] - last['pop']
                    e = abs(f['housingMod'] - self.housing_mult(left))
                    ok4 += e < 1e-9
                    err4 = max(err4, e)
                    hm_pairs[(f['housing'], last['pop'])] = f['housingMod']
                    pred = f['housingMod'] * max(0.0, 1.0 + f['happinessMod'] / 100.0 + f['otherMod'])
                    n5 += 1
                    e5 = abs(f['overall'] - pred)
                    ok5 += e5 <= 0.005
                    err5 = max(err5, e5)
        add('E4', 'housing multiplier tiers', n4, ok4, err4)
        add('E5', 'total growth modifier = housing x max(0, 1 + sum)', n5, ok5, err5, 'tolerance 0.005 (fixed-point steps)')
        tables['housing'] = [{'housing': k[0], 'pop': k[1], 'measured': v, 'model': self.housing_mult(k[0] - k[1])}
                             for k, v in sorted(hm_pairs.items(), key=lambda kv: (kv[0][0], kv[0][1]))]

        # E6 amenity need and happiness bands
        n6, ok6 = 0, 0
        seen = {}
        for pid in ('P1', 'P4'):
            for f in probe_records(probe, pid):
                if f.get('part') == 'amenity' and str(f.get('step', '')).startswith('pop'):
                    pop = int(f['step'][3:])
                    seen[pop] = (f['needed'], f['amenities'], f['happinessType'])
        for pop, (need, have, ht) in seen.items():
            n6 += 1
            ok6 += need == self.amenity_need(pop) and ht == self.happiness_of(have - need)
        add('E6', 'needed amenities = ceil(pop/2); mood band from score', n6, ok6, 0)
        tables['amenity'] = [{'pop': p, 'needed': v[0], 'model_needed': self.amenity_need(p), 'amenities': v[1], 'mood': v[2],
                              'model_mood': self.happiness_of(v[1] - v[0])} for p, v in sorted(seen.items())]

        # E7 damage
        n7, ok7, err7 = 0, 0, 0
        seen7 = {}
        for f in probe_records(probe, 'P6'):
            if 'dmgToD' in f:
                delta = (f['aCS'] + f['aMod']) - (f['dCS'] + f['dMod'])
                seen7[(f['case'], f['hp'])] = (delta, f['dmgToD'], f['dmgToA'])
        for key, (delta, to_d, to_a) in seen7.items():
            for meas, pred in ((to_d, self.damage(delta)), (to_a, self.damage(-delta))):
                n7 += 1
                ok7 += meas == pred
                err7 = max(err7, abs(meas - pred))
        add('E7', 'damage floor(30 exp(0.04 delta))', n7, ok7, err7, 'exact matches; every miss is 1 point')
        self._damage_seen = seen7

        # E8 food per pop modifier
        n8, ok8 = 0, 0
        for f in probe_records(probe, 'P3'):
            if f.get('step') == 'fpp' and f.get('part') == 'growth':
                n8 += 1
                ok8 += f['surplus'] == f['foodYield'] - self.consume * f['pop']
        add('E8', 'FOOD_PER_POP makes surplus independent of population', n8, ok8, 0)
        # E9 loyalty per turn under negative food, same-population readings
        reads, last = [], None
        for pid in ('P1', 'P3'):
            for f in probe_records(probe, pid):
                if f.get('part') == 'growth':
                    last = f
                elif f.get('part') == 'loyalty' and last is not None and isinstance(f.get('perTurn'), (int, float)):
                    reads.append({'probe': pid, 'pop': last['pop'], 'surplus': last['surplus'], 'per_turn': f['perTurn']})
        pairs9 = []
        for pop in sorted({r['pop'] for r in reads}):
            neg = [r for r in reads if r['pop'] == pop and r['surplus'] < 0]
            non = [r for r in reads if r['pop'] == pop and r['surplus'] >= 0]
            if neg and non:
                pairs9.append({'pop': pop, 'negative': neg[0]['per_turn'], 'negative_surplus': neg[0]['surplus'], 'nonnegative': non[0]['per_turn'],
                               'nonnegative_surplus': non[0]['surplus'], 'diff': neg[0]['per_turn'] - non[0]['per_turn']})
        tables['loyalty'] = pairs9
        starve = self.e['food_growth']['IDENTITY_PER_TURN_FROM_STARVATION']['value']
        add('E9', 'loyalty per turn with negative food, same population', len(pairs9), sum(1 for q in pairs9 if q['diff'] == starve), 0,
            'official IDENTITY_PER_TURN_FROM_STARVATION = %s' % starve)
        return {'rows': rows, 'tables': tables}

    # ---- food, starvation and the growth stop ----------------------------------------------------------------
    def starve_chain(self, pop, stock, food, offset_cap, turns=600):
        """Turn-by-turn city with growth stopped. food = tile + centre food; the per-pop offset covers offset_cap citizens.

        Returns the drop events [(turn, pop_after, stock_after)] until the surplus is no longer negative."""
        fpp = self.sym['FOOD_PER_POP']
        events = []
        for turn in range(1, turns + 1):
            surplus = food + fpp * min(pop, offset_cap) - self.consume * pop
            if surplus >= 0:
                break
            if stock + surplus < 0:
                pop -= 1
                stock = self.threshold(pop) + surplus
                events.append((turn, pop, stock))
            else:
                stock += surplus
        return events

    def food_block(self):
        S, c = self.sym, self.consume
        thresholds = []
        cumulative = 0
        for pop in range(1, 21):
            t = self.threshold(pop)
            cumulative += t
            thresholds.append({'pop': pop, 'threshold': t, 'cumulative_to_next': cumulative, 'consumption': c * pop,
                               'amenity_need': self.amenity_need(pop)})
        snow = []
        for pop in range(1, 17):
            bare = self.center_food - c * pop
            snow.append({'pop': pop, 'bare_surplus': bare, 'with_offset_surplus': self.center_food + S['FOOD_PER_POP'] * pop - c * pop})
        # growth stop: which growth sources can coexist
        mods = {r['ModifierId']: r['arguments']['Amount'] for r in self.ext['growth_modifiers']['rows']}
        positive = {k: v for k, v in mods.items() if v > 0}
        ecstatic = self.happy['HAPPINESS_ECSTATIC']['GrowthModifier']
        worst = sum(positive.values()) + ecstatic
        need = 100 + worst
        stop_rows = []
        for stop in (100, 120, 150, 200, S['GROWTH_STOP_PCT'], 250):
            for label, extra in (('HAPPY', self.happy['HAPPINESS_HAPPY']['GrowthModifier']), ('ECSTATIC', ecstatic),
                                 ('ECSTATIC + HG + WC', ecstatic + mods['HANGING_GARDEN_ADDGROWTH'] + mods['WC_RES_CITY_GROWTH_BONUS']),
                                 ('worst case', worst)):
                total = max(0.0, 1.0 + (extra - stop) / 100.0)
                stop_rows.append({'stop_pct': stop, 'state': label, 'extra_pct': extra, 'overall': total,
                                  'turns_to_grow_pop6': None if total == 0 else math.ceil(self.threshold(6) / (4 * total))})
        stop_rows = sorted({(r['stop_pct'], r['state']): r for r in stop_rows}.values(), key=lambda r: (r['stop_pct'], r['extra_pct']))
        # the first drop and the chain after the per-pop offset is withdrawn above a cap
        first = []
        for pop in (10, 12, 14, 16):
            deficit = c * pop - self.center_food
            for frac in (0.0, 0.25, 0.5, 1.0):
                stock = int(self.threshold(pop) * frac) if frac < 1 else self.threshold(pop) - 1
                first.append({'pop': pop, 'deficit_bare': deficit, 'stock_fraction': frac, 'stock': stock,
                              'first_drop_turn': stock // deficit + 1})
        chains = []
        for cap in (6, 8, 10):
            for over in (1, 2, 3, 4, 6):
                pop = cap + over
                ev = self.starve_chain(pop, 0, self.center_food, cap)
                row = {'cap': cap, 'pop': pop, 'deficit': c * pop - S['FOOD_PER_POP'] * cap - self.center_food,
                       'drops': [{'turn': t, 'pop': p, 'stock': s} for t, p, s in ev]}
                row['settles_at'] = ev[-1][1] if ev else pop
                row['turns_to_settle'] = ev[-1][0] if ev else 0
                chains.append(row)
        edge = []
        for case in self.sc['edge_cases']:
            row = {'case': case['id'], 'label': case['label'], 'food_before': case['food_before'], 'food_after': case['food_after']}
            for tag, food in (('before', case['food_before']), ('after', case['food_after'])):
                row['surplus_at_cap_' + tag] = food
                ev = self.starve_chain(case['pop'], 0, food, case['cap'])
                row['settles_' + tag] = ev[-1][1] if ev else case['pop']
                row['drops_' + tag] = len(ev)
                row['first_drop_' + tag] = ev[0][0] if ev else None
            edge.append(row)
        bare_chain = [{'pop': p, 'drops': [{'turn': t, 'pop': q, 'stock': s} for t, q, s in self.starve_chain(p, 0, self.center_food, 0)]}
                      for p in (8, 12)]
        cap_x = []
        for cap in (6, 8, 10, 12):
            for over in (2, 3, 4, 6):
                pop = cap + over
                d = c * pop - S['FOOD_PER_POP'] * cap - self.center_food
                d2 = c * (pop - 1) - S['FOOD_PER_POP'] * cap - self.center_food
                second = (self.threshold(pop - 1) - d) // d2 + 1 if d2 > 0 else None
                cap_x.append({'cap': cap, 'over': over, 'deficit': d, 'x_second': second})
        return {'thresholds': thresholds, 'snow_city': snow, 'growth_modifiers': mods,
                'stop_pct_needed': need, 'worst_extra_pct': worst, 'stop_rows': stop_rows,
                'first_drop': first, 'chains': chains, 'edge': edge, 'bare_chain': bare_chain, 'cap_x': cap_x,
                'center_food': self.center_food,
                'starvation_loyalty': self.e['food_growth']['IDENTITY_PER_TURN_FROM_STARVATION']['value'],
                'settler_population_cost': self.e['settler']['rows'][0]['PopulationCost'],
                'drought': self.ext['drought']['events']}

    def speed_block(self):
        S = self.sym
        speeds = {}
        for name in self.sc['speeds']:
            mult = self.speeds[name]['CostMultiplier']
            durations = {}
            for row in self.e['game_speed']['GameSpeed_Durations']['rows']:
                if row['GameSpeedScalingType'] == name.replace('GAMESPEED_', '') + '_HALF':
                    durations[row['NumberOfTurnsOnStandard']] = row['NumberOfTurnsScaled']
            turns = {}
            for key in ('K_EGG', 'K_CITY', 'FESTIVAL_COOLDOWN', 'STIM_COOLDOWN', 'STIM_TURNS', 'WAVE_INTERVAL'):
                v = S[key]
                turns[key] = {'linear': round(v * mult / 100), 'half_table': durations.get(v)}
            speeds[name] = {'cost_multiplier': mult, 'turns': turns}
        return speeds

    # ---- population curve ------------------------------------------------------------------------------------
    def arena_cover(self, n_cities, host_fraction, radius):
        tiles = 3 * radius * (radius + 1)
        k = min(max(0, n_cities - 1), tiles / self.sc['arena']['tiles_per_city'])
        return 1 - (1 - host_fraction) ** (1 + k)

    def talronde(self, S=None, form='city', start_eggs=None, overflow=True, floor=True, until=None, city_turns=None,
                 supply_shift=0.0, bank=0.0, arena='both', speed_mult=1.0):
        """Day-by-day Talronde population. form: 'empire' (K_EGG), 'city' (K_CITY per city), 'era' (K_CITY stretched per era)
        or 'combined' (K_EGG national fallback plus K_CITY per city)."""
        S = S or self.sym
        sc = self.sc
        founding = city_turns or sc['city_founding_turns']
        cities, stock, banked = [], 0, 0.0
        nat_progress = 0.0
        eggs = {'start': S['N_START_EGGS'] if start_eggs is None else start_eggs, 'empire': 0, 'city': 0, 'overflow': 0}
        stock = eggs['start']
        out = {}
        era_turns = sc['floor_forms']['era_turns']
        for t in range(1, (until or sc['horizon']) + 1):
            for ft in founding:
                if ft != t:
                    continue
                if not cities:
                    cities.append({'founded': t, 'pop': S['N_START'], 'floor': 0.0, 'hatch': 0.0})
                else:
                    donor = max(cities, key=lambda c: c['pop'])
                    if donor['pop'] > 1:
                        donor['pop'] -= 1
                    cities.append({'founded': t, 'pop': 1, 'floor': 0.0, 'hatch': 0.0})
            housing = step(sc['housing_by_turn'], t)
            cap = housing + S['POP_OVER_HOUSING']
            new = 0
            if floor and form in ('empire', 'combined'):
                nat_progress += 1.0 / (S['K_EGG'] * speed_mult)
                while nat_progress >= 1 - 1e-9:
                    nat_progress -= 1
                    eggs['empire'] += 1
                    new += 1
            n_cov = len(cities)
            host = lerp(sc['arena']['host_fraction_by_turn'], t)
            cover = self.arena_cover(n_cov, host, S['R_ARENA']) if n_cov else 0.0
            for c in cities:
                age = t - c['founded']
                if floor and form in ('city', 'era', 'combined') and age > 0:
                    era = sum(1 for e in era_turns if t >= e) - 1 if form in ('era', 'combined') else 0
                    period = (S['K_CITY'] + era * S['K_ERA_STEP']) * speed_mult
                    c['floor'] += 1.0 / period
                    while c['floor'] >= 1 - 1e-9:
                        c['floor'] -= 1
                        eggs['city'] += 1
                        new += 1
                if overflow and age >= sc['overflow_min_city_age']:
                    supply = lerp(sc['amenity_supply_by_turn'], t) + supply_shift
                    gain = self.arena_amenity * cover
                    conv = 1.0
                    if arena in ('supply', 'both'):
                        gain *= 1 + S['A_ARENA']
                    if arena in ('conversion', 'both'):
                        conv += S['A_ARENA'] * cover
                    points = max(0.0, supply + gain - self.amenity_need(c['pop']) - sc['ecstatic_min_score'])
                    c['hatch'] += points * S['R_OVERFLOW'] * conv
                    while c['hatch'] >= S['H_HATCH']:
                        c['hatch'] -= S['H_HATCH']
                        eggs['overflow'] += 1
                        new += 1
            if t >= sc['bank_start_turn']:
                banked += new * bank
                stock += new * (1 - bank)
            else:
                stock += new
            # integer eggs only: split fractional bank share deterministically
            whole = int(stock + 1e-9)
            stock -= whole
            claimed = 0
            while claimed < whole:
                open_cities = [c for c in cities if c['pop'] < cap]
                if not open_cities:
                    break
                min(open_cities, key=lambda c: c['pop'])['pop'] += 1
                claimed += 1
            stock += whole - claimed
            out[t] = {'cities': len(cities), 'pop': sum(c['pop'] for c in cities), 'idle_eggs': int(stock + 1e-9),
                      'banked_eggs': int(banked + 1e-9), 'eggs': dict(eggs), 'cover': cover}
        return out

    def ratios(self, run, turns=None):
        turns = turns or self.sc['checkpoints']
        return {t: run[t]['pop'] / self.ai[t]['population']['median'] for t in turns}

    def form_params(self, form):
        return dict(self.sym, **self.sc['floor_forms'][form]['params'])

    def pop_block(self):
        sc, base = self.sc, self.baseline_block()
        cps = sc['checkpoints']
        lo, hi = sc['thresholds']['population_ratio_low'], sc['thresholds']['population_ratio_high']
        forms = {}
        for form in ('empire', 'city', 'era', 'combined'):
            S = self.form_params(form)
            full = self.talronde(S=S, form=form)
            floor_only = self.talronde(S=S, form=form, overflow=False)
            overflow_only = self.talronde(S=S, form=form, floor=False)
            rows = {}
            for t in cps:
                rows[t] = {'pop': full[t]['pop'], 'ratio': full[t]['pop'] / self.ai[t]['population']['median'],
                           'floor_only_pop': floor_only[t]['pop'], 'floor_only_ratio': floor_only[t]['pop'] / self.ai[t]['population']['median'],
                           'overflow_only_ratio': overflow_only[t]['pop'] / self.ai[t]['population']['median'],
                           'idle_eggs': full[t]['idle_eggs'], 'eggs': full[t]['eggs'], 'cities': full[t]['cities']}
            errs = [abs(rows[t]['ratio'] - (lo + hi) / 2) for t in cps]
            # city-count sensitivity: tall (first 5 cities only) and wide (extra settlements)
            wide = {}
            for label, turns in (('tall', sc['floor_forms']['city_turns_tall']), ('reference', sc['city_founding_turns']),
                                 ('wide', sc['floor_forms']['city_turns_wide'])):
                run = self.talronde(S=S, form=form, city_turns=turns)
                wide[label] = {'cities_180': run[180]['cities'], 'pop_180': run[180]['pop'],
                               'ratio_180': run[180]['pop'] / self.ai[180]['population']['median']}
            sweep = []
            for n in range(0, 9):
                run = self.talronde(S=S, form=form, start_eggs=n)
                r = self.ratios(run)
                sweep.append({'start_eggs': n, 'ratios': r})
            need = None
            early = [t for t in cps if t <= sc['floor_forms']['early_turns_max']]
            for row in sweep:
                if all(row['ratios'][t] >= lo for t in early):
                    need = row['start_eggs']
                    break
            forms[form] = {'params': sc['floor_forms'][form]['params'], 'label': sc['floor_forms'][form]['label'], 'rows': rows,
                           'mean_abs_dev_from_mid': sum(errs) / len(errs),
                           'in_band': all(lo <= rows[t]['ratio'] <= hi for t in cps),
                           'wide': wide, 'start_eggs_sweep': sweep, 'start_eggs_needed_early': need,
                           'floor_eggs_180': full[180]['eggs']['empire'] + full[180]['eggs']['city'],
                           'overflow_eggs_180': full[180]['eggs']['overflow'], 'idle_180': full[180]['idle_eggs']}
        chosen = sc['floor_forms']['chosen']
        S = self.form_params(chosen)
        arena = {}
        for mode in ('none', 'supply', 'conversion', 'both'):
            run = self.talronde(S=S, form=chosen, arena=mode)
            arena[mode] = {cp: {'pop': run[cp]['pop'], 'overflow_eggs': run[cp]['eggs']['overflow']} for cp in cps}
        radius = []
        for R in (0, 2, 3, 4, 6, 9):
            T = dict(S)
            T['R_ARENA'] = R
            run = self.talronde(S=T, form=chosen)
            radius.append({'radius': R, 'cover_180': run[180]['cover'], 'cover_120': run[120]['cover'],
                           'overflow_eggs_180': run[180]['eggs']['overflow'], 'pop_180': run[180]['pop'],
                           'ratio_180': run[180]['pop'] / self.ai[180]['population']['median']})
        sens = []
        for key in ('N_START', 'N_START_EGGS', 'K_EGG', 'K_CITY', 'K_ERA_STEP', 'H_HATCH', 'R_OVERFLOW', 'A_ARENA', 'R_ARENA', 'POP_OVER_HOUSING'):
            lo_v, hi_v = self.base['symbols'][key]['range']
            for label, v in (('low', lo_v), ('high', hi_v)):
                T = dict(S)
                T[key] = v
                run = self.talronde(S=T, form=chosen, start_eggs=T['N_START_EGGS'])
                sens.append({'symbol': key, 'end': label, 'value': v, 'ratios': self.ratios(run, sc['band_turns']),
                             'pop': {cp: run[cp]['pop'] for cp in sc['band_turns']}})
        supply = []
        for shift in (-4, -2, 0, 2):
            run = self.talronde(S=S, form=chosen, supply_shift=shift)
            supply.append({'shift': shift, 'ratios': self.ratios(run, sc['band_turns']),
                           'overflow_eggs_180': run[180]['eggs']['overflow'], 'pop_180': run[180]['pop']})
        cover_rows = []
        for n in (5, 7, 9):
            for R in (0, 3, 4, 6):
                cover_rows.append({'cities': n, 'radius': R, 'cover': self.arena_cover(n, 0.3, R)})
        bank = []
        full = self.talronde(S=S, form=chosen)
        for fraction in sc['bank_fractions']:
            run = self.talronde(S=S, form=chosen, bank=fraction)
            for turn in sc['coming_of_age_turns']:
                bank.append({'bank_fraction': fraction, 'turn': turn, 'pop': run[turn]['pop'], 'banked_eggs': run[turn]['banked_eggs'],
                             'idle_eggs': run[turn]['idle_eggs'], 'pop_vs_full_claim': run[turn]['pop'] / full[turn]['pop']})
        return {'baseline': base, 'forms': forms, 'chosen': chosen, 'band': [lo, hi], 'arena_modes': arena, 'radius': radius,
                'sensitivity': sens, 'supply_sensitivity': supply, 'cover': cover_rows, 'bank': bank}

    # ---- custody gold ----------------------------------------------------------------------------------------
    def custody_gold(self, items, S=None, andar=False):
        S = S or self.sym
        plus = S['ANDAR_ITEM_PLUS'] if andar else 0
        unit = {'ww': S['G_WW'], 'nw': S['G_NW'], 'gw': S['G_GW'], 'relic': S['G_RELIC'], 'artifact': S['G_ARTIFACT']}
        values = []
        for key in ('ww', 'nw', 'gw', 'relic', 'artifact'):
            values += [unit[key] + plus] * items[key]
        values.sort(reverse=True)
        n = S['TIER_N']
        weights = (1.0, 0.5, 0.25)
        tiered = sum(v * weights[min(i // n, len(weights) - 1)] for i, v in enumerate(values))
        cap = S['CAP_BRANCH'] + (S['ANDAR_CAP_PLUS'] if andar else 0)
        return {'raw': sum(values), 'after_tiers': tiered, 'cap': cap, 'income': min(tiered, cap)}

    @staticmethod
    def _items(city):
        return {'ww': city['worldWonders'], 'nw': city['naturalWonders'], 'gw': city['greatWorks'],
                'relic': city['relics'], 'artifact': city['artifacts']}

    def custody_block(self):
        S, sc = self.sym, self.sc
        cu = sc['custody']
        profiles = []
        for t, body in sorted(self.snap.items()):
            best = max(body['cities'], key=lambda c: (self.custody_gold(self._items(c))['raw'], c['pop']))
            profiles.append({'name': 'AI 实测最富城 T%d' % t, 'source': 'snapshot T%d %s' % (t, best['city'].replace('LOC_CITY_NAME_', '')),
                             'turn': t, 'items': self._items(best)})
        for p in cu['designed_profiles']:
            profiles.append({'name': p['name'], 'source': 'designed stack', 'turn': None, 'items': {k: p[k] for k in ('ww', 'nw', 'gw', 'relic', 'artifact')}})
        samples = []
        for p in profiles:
            plain, andar = self.custody_gold(p['items']), self.custody_gold(p['items'], andar=True)
            n = sum(p['items'].values())
            ratio = andar['income'] / plain['income'] if plain['income'] else None
            ratio_raw = andar['after_tiers'] / plain['after_tiers'] if plain['after_tiers'] else None
            samples.append({'name': p['name'], 'source': p['source'], 'turn': p['turn'], 'items': n, 'detail': p['items'],
                            'plain': plain, 'andar': andar, 'andar_ratio': ratio, 'andar_ratio_uncapped': ratio_raw,
                            'payback_plain': S['C_BRANCH_OPEN'] / plain['income'] if plain['income'] else None,
                            'payback_andar': S['C_BRANCH_OPEN'] / andar['income'] if andar['income'] else None})
        timeline = []
        for t, body in sorted(self.snap.items()):
            b = step(cu['branches_by_turn'], t)
            allc = len(body['cities'])
            gross = [p['gold'] for p in body['players']]
            med_g = med(gross)
            incomes = sorted((self.custody_gold(self._items(c)) for c in body['cities']), key=lambda g: -g['income'])
            inc_a = sorted((self.custody_gold(self._items(c), andar=True) for c in body['cities']), key=lambda g: -g['income'])
            real_plain = sum(g['income'] for g in incomes[:b])
            real_andar = sum(g['income'] for g in inc_a[:b])
            sat_plain, sat_andar = b * S['CAP_BRANCH'], b * (S['CAP_BRANCH'] + S['ANDAR_CAP_PLUS'])
            cities_t = self.ai[t]['cities']['median'] if t in self.ai else allc
            timeline.append({'turn': t, 'branches': b, 'gpt_median': med_g, 'gpt_min': min(gross), 'gpt_max': max(gross),
                             'real_plain': real_plain, 'real_andar': real_andar,
                             'saturated_plain': sat_plain, 'saturated_andar': sat_andar,
                             'share_real_plain': real_plain / med_g, 'share_real_andar': real_andar / med_g,
                             'share_sat_plain': sat_plain / med_g, 'share_sat_andar': sat_andar / med_g,
                             'share_sat_andar_vs_min': sat_andar / min(gross),
                             'all_cities_vault_share_andar': cities_t * (S['CAP_BRANCH'] + S['ANDAR_CAP_PLUS']) / med_g,
                             'share_max': step(sc['thresholds']['custody_share_max_by_turn'], t),
                             'gpt_net_median': med([p['gold'] - p['maintenance'] for p in body['players']])})
        # largest cap allowed by the shares at each snapshot turn
        cap_bound = []
        for row in timeline:
            if row['branches']:
                cap_bound.append({'turn': row['turn'], 'branches': row['branches'], 'share_max': row['share_max'],
                                  'max_cap_total': row['share_max'] * row['gpt_median'] / row['branches']})
        # tiers: marginal gold of one more great work in a city that already has k items
        marginal = []
        for k in range(0, 14):
            before = self.custody_gold({'ww': 0, 'nw': 0, 'gw': k, 'relic': 0, 'artifact': 0})
            after = self.custody_gold({'ww': 0, 'nw': 0, 'gw': k + 1, 'relic': 0, 'artifact': 0})
            b_a = self.custody_gold({'ww': 0, 'nw': 0, 'gw': k, 'relic': 0, 'artifact': 0}, andar=True)
            a_a = self.custody_gold({'ww': 0, 'nw': 0, 'gw': k + 1, 'relic': 0, 'artifact': 0}, andar=True)
            marginal.append({'items': k + 1, 'gain': after['income'] - before['income'], 'income': after['income'],
                             'gain_andar': a_a['income'] - b_a['income'], 'income_andar': a_a['income']})
        # fifty turns of the sell-to-the-target loop: extra income if the player lifts the real target to its cap
        loop = []
        empty = {'name': '空城（0 件）', 'turn': 0, 'detail': {'ww': 0, 'nw': 0, 'gw': 0, 'relic': 0, 'artifact': 0},
                 'plain': self.custody_gold({'ww': 0, 'nw': 0, 'gw': 0, 'relic': 0, 'artifact': 0}),
                 'andar': self.custody_gold({'ww': 0, 'nw': 0, 'gw': 0, 'relic': 0, 'artifact': 0}, andar=True)}
        for s in [empty] + samples:
            if s['turn'] is None:
                continue
            items = dict(s['detail'])
            added = 0
            while self.custody_gold(items)['income'] < S['CAP_BRANCH'] and added < 80:
                items['gw'] += 1
                added += 1
            loop.append({'name': s['name'], 'income_before': s['plain']['income'], 'income_cap': S['CAP_BRANCH'],
                         'great_works_to_add': added, 'extra_per_turn': S['CAP_BRANCH'] - s['plain']['income'],
                         'extra_50_turns': 50 * (S['CAP_BRANCH'] - s['plain']['income']),
                         'extra_50_turns_andar': 50 * (S['CAP_BRANCH'] + S['ANDAR_CAP_PLUS'] - s['andar']['income'])})
        # Andar trade-off table; small cities show the per-item plus, saturated ones the cap plus
        small = [dict(ww=0, nw=0, gw=k, relic=0, artifact=0) for k in (1, 2, 3)] + [dict(ww=k, nw=0, gw=0, relic=0, artifact=0) for k in (1, 2)]
        chosen_ratios = []
        for detail in [s['detail'] for s in samples] + small:
            p, a = self.custody_gold(detail), self.custody_gold(detail, andar=True)
            if p['income']:
                chosen_ratios.append(a['income'] / p['income'])
        trade = []
        for ip in (0, 0.25, 0.5, 1):
            for cp in (0, 1, 2, 4):
                T = dict(S)
                T['ANDAR_ITEM_PLUS'], T['ANDAR_CAP_PLUS'] = ip, cp
                ratios = []
                for detail in [s['detail'] for s in samples] + small:
                    p, a = self.custody_gold(detail, S=T), self.custody_gold(detail, S=T, andar=True)
                    if p['income']:
                        ratios.append(a['income'] / p['income'])
                sat = [b['branches'] * (T['CAP_BRANCH'] + cp) / b['gpt_median'] for b in timeline if b['turn'] in (120, 180)]
                trade.append({'item_plus': ip, 'cap_plus': cp, 'max_ratio': max(ratios), 'share_120': sat[0], 'share_180': sat[1],
                              'cap_ratio': (T['CAP_BRANCH'] + cp) / T['CAP_BRANCH']})
        # loans
        loan = cu['loan']
        r = S['ANDAR_INTEREST']
        L = loan['principal']
        loans = []
        for q in loan['default_probabilities']:
            for rho in loan['recovery_fractions']:
                ev = (1 - q) * r * L - q * (L * loan['mean_unpaid_fraction']) * (1 - rho)
                loans.append({'default_probability': q, 'recovery': rho, 'expected_net': ev})
        breakeven = {str(rho): r / (r + loan['mean_unpaid_fraction'] * (1 - rho)) for rho in loan['recovery_fractions']}
        loan_cap = []
        for t, body in sorted(self.snap.items()):
            gross = [p['gold'] for p in body['players']]
            per_turn = loan['payment_share_of_debtor_gpt'] * min(gross)
            principal = per_turn * loan['term_turns']
            loan_cap.append({'turn': t, 'weakest_debtor_gpt': min(gross), 'max_payment_per_turn': per_turn,
                             'max_principal': principal, 'spread': principal * r, 'spread_per_turn': principal * r / loan['term_turns']})
        return {'andar_max_ratio': max(chosen_ratios), 'samples': samples, 'timeline': timeline, 'cap_bound': cap_bound, 'marginal': marginal, 'loop': loop, 'trade': trade,
                'loans': loans, 'loan_breakeven': breakeven, 'loan_cap': loan_cap, 'sensitivity': self._custody_sens(samples)}

    def _custody_sens(self, samples):
        S = self.sym
        target = next(s for s in samples if s['turn'] == 180)
        out = []
        for key in ('CAP_BRANCH', 'G_WW', 'G_GW', 'TIER_N', 'C_BRANCH_OPEN', 'ANDAR_ITEM_PLUS', 'ANDAR_CAP_PLUS'):
            lo, hi = self.base['symbols'][key]['range']
            for label, v in (('low', lo), ('high', hi)):
                T = dict(S)
                T[key] = v
                g = self.custody_gold(target['detail'], S=T)
                ga = self.custody_gold(target['detail'], S=T, andar=True)
                out.append({'symbol': key, 'end': label, 'value': v, 'income': g['income'], 'income_andar': ga['income'],
                            'payback': T['C_BRANCH_OPEN'] / g['income'] if g['income'] else None})
        return out

    # ---- combat ------------------------------------------------------------------------------------------------
    def damage_distribution(self, delta):
        base, extra, scale = self.cb['COMBAT_BASE_DAMAGE'], self.cb['COMBAT_MAX_EXTRA_DAMAGE'], self.cb['COMBAT_POWER_SCALING']
        lo, hi = self.cb['COMBAT_MINIMUM_DAMAGE'], self.cb['COMBAT_MAX_HIT_POINTS']
        return [min(hi, max(lo, math.floor((base + r) * math.exp(scale * delta)))) for r in range(extra + 1)]

    def expected_damage(self, delta):
        d = self.damage_distribution(delta)
        return sum(d) / len(d)

    def era_table(self):
        S = self.sym
        by_era = {r['EraType']: r for r in self.ladder.values() if r['EraType']}
        rows = [{'era': 'ERA_ANCIENT', 'unit': 'UNIT_WARRIOR', 'bench': self.ladder['UNIT_WARRIOR']['Combat']}]
        for era in self.sc['combat']['era_order']:
            r = by_era.get(era)
            if r:
                rows.append({'era': era, 'unit': r['UnitType'], 'bench': r['Combat']})
        for row in rows:
            b = row['bench']
            row.update({'dragon': b + S['CS_DRAGON_DELTA'], 'dragon_stim': b + S['CS_DRAGON_DELTA'] + S['STIM_CS'],
                        'monster': b + S['MONSTER_CS_DELTA'], 'boss': b + S['BOSS_CS_DELTA']})
        return rows

    def duels(self):
        cbs = self.sc['combat']
        out = []
        for key, (delta, to_d, to_a) in sorted(self._damage_seen.items()):
            out.append({'case': key[0], 'hp': key[1], 'delta': delta, 'measured_to_defender': to_d, 'measured_to_attacker': to_a,
                        'model_to_defender': self.damage(delta), 'model_to_attacker': self.damage(-delta),
                        'mean_to_defender': self.expected_damage(delta), 'mean_to_attacker': self.expected_damage(-delta)})
        return out

    @staticmethod
    def _rng(seed):
        state = [seed & 0xFFFFFFFF]

        def draw(n):
            state[0] = (state[0] * 1664525 + 1013904223) & 0xFFFFFFFF
            return (state[0] >> 8) % n
        return draw

    def fight(self, S, n_dragons, draw, stim='boss', waves=True):
        """One encounter of the dragon army against the waves and the Boss; returns (won, turns, dragons_lost)."""
        cbs = self.sc['combat']
        wound = self.cb['COMBAT_WOUNDED_DAMAGE_MULTIPLIER']
        extra = self.cb['COMBAT_MAX_EXTRA_DAMAGE']
        base_dmg, scale = self.cb['COMBAT_BASE_DAMAGE'], self.cb['COMBAT_POWER_SCALING']
        lo, hi = self.cb['COMBAT_MINIMUM_DAMAGE'], self.cb['COMBAT_MAX_HIT_POINTS']
        monster_cs, boss_cs = S['MONSTER_CS_DELTA'], S['BOSS_CS_DELTA']

        def duel(a_cs, a_hp, d_cs, d_hp):
            a_eff = a_cs - wound * (hi - a_hp) / hi
            d_eff = d_cs - wound * (hi - d_hp) / hi
            to_d = min(hi, max(lo, math.floor((base_dmg + draw(extra + 1)) * math.exp(scale * (a_eff - d_eff)))))
            to_a = min(hi, max(lo, math.floor((base_dmg + draw(extra + 1)) * math.exp(scale * (d_eff - a_eff)))))
            return to_d, to_a

        dragons = [[hi, False] for _ in range(n_dragons)]
        monsters, spawned, boss, phase, lost = [], 0, None, 0, 0
        stim_start = 0 if stim == 'start' else None
        for turn in range(cbs['max_turns']):
            if waves and spawned < S['WAVE_COUNT'] and turn % S['WAVE_INTERVAL'] == 0:
                monsters += [hi] * S['WAVE_SIZE']
                spawned += 1
            if boss is None and not monsters and (not waves or spawned >= S['WAVE_COUNT']):
                boss = hi
                if stim == 'boss':
                    stim_start = turn
            on = stim_start is not None and (turn - stim_start) % S['STIM_COOLDOWN'] < S['STIM_TURNS']
            cs = S['CS_DRAGON_DELTA'] + (S['STIM_CS'] if on else 0)
            for dr in dragons:
                dr[1] = False
            for dr in dragons:
                if dr[0] < cbs['dragon_ready_hp']:
                    continue
                if monsters:
                    j = min(range(len(monsters)), key=lambda k: monsters[k])
                    to_m, to_d = duel(cs, dr[0], monster_cs, monsters[j])
                    monsters[j] -= to_m
                    dr[0] -= to_d
                    if monsters[j] <= 0:
                        monsters.pop(j)
                elif boss is not None:
                    to_b, to_d = duel(cs, dr[0], boss_cs, boss)
                    boss -= to_b
                    dr[0] -= to_d
                    if boss <= 0:
                        phase += 1
                        if phase >= S['BOSS_PHASES']:
                            return True, turn + 1, lost + sum(1 for x in dragons if x[0] <= 0)
                        boss = hi
                else:
                    continue
                dr[1] = True
            lost += sum(1 for x in dragons if x[0] <= 0)
            dragons = [x for x in dragons if x[0] > 0]
            enemies = [(monster_cs, hp) for hp in monsters] + ([(boss_cs, boss)] if boss is not None else [])
            for idx, (e_cs, e_hp) in enumerate(enemies):
                if not dragons:
                    break
                k = min(range(len(dragons)), key=lambda x: dragons[x][0])
                to_d, to_e = duel(e_cs, e_hp, cs, dragons[k][0])
                dragons[k][0] -= to_d
                if idx < len(monsters):
                    monsters[idx] -= to_e
                else:
                    boss -= to_e
                dragons[k][1] = True
                if dragons[k][0] <= 0:
                    lost += 1
                    dragons.pop(k)
            monsters = [hp for hp in monsters if hp > 0]
            if boss is not None and boss <= 0:
                phase += 1
                if phase >= S['BOSS_PHASES']:
                    return True, turn + 1, lost
                boss = hi
            for dr in dragons:
                if not dr[1]:
                    dr[0] = min(hi, dr[0] + cbs['heal_per_turn'])
            if boss is not None:
                boss = min(hi, boss + S['BOSS_HEAL'])
            if not dragons:
                return False, turn + 1, lost
        return False, cbs['max_turns'], lost

    def trial(self, S, n, stim='boss', waves=True, mean_damage=False):
        cbs = self.sc['combat']
        trials = 1 if mean_damage else cbs['trials']
        draw = (lambda k: k // 2) if mean_damage else self._rng(cbs['seed'] + n)
        wins, turns, losses = 0, [], []
        for _ in range(trials):
            won, t, lost = self.fight(S, n, draw, stim, waves)
            wins += won
            if won:
                turns.append(t)
            losses.append(lost)
        turns.sort()
        return {'dragons': n, 'win_probability': wins / trials, 'median_turns': turns[len(turns) // 2] if turns else None,
                'mean_lost': sum(losses) / trials}

    def min_dragons(self, S, stim='boss', waves=True, mean_damage=False):
        cbs = self.sc['combat']
        for n in range(1, cbs['max_dragons'] + 1):
            r = self.trial(S, n, stim, waves, mean_damage)
            if r['win_probability'] >= cbs['win_probability']:
                return r
        return {'dragons': None, 'win_probability': 0.0, 'median_turns': None, 'mean_lost': None}

    def combat_block(self):
        S, cbs = self.sym, self.sc['combat']
        main = {'boss_stim': self.min_dragons(S, 'boss'), 'start_stim': self.min_dragons(S, 'start'),
                'no_stim': self.min_dragons(S, 'none'), 'boss_only_stim': self.min_dragons(S, 'boss', waves=False),
                'mean_damage': self.min_dragons(S, 'boss', mean_damage=True)}
        d_min = main['boss_stim']['dragons']
        by_n = [dict(self.trial(S, n), stim='boss') for n in range(max(1, d_min - 2), d_min + 4)]
        by_n_none = [dict(self.trial(S, n, 'none'), stim='none') for n in range(max(1, d_min - 1), d_min + 4)]
        grid = []
        for dd in cbs['grid_dragon_delta']:
            for bd in cbs['grid_boss_delta']:
                T = dict(S)
                T['CS_DRAGON_DELTA'], T['BOSS_CS_DELTA'] = dd, bd
                grid.append({'dragon_delta': dd, 'boss_delta': bd, 'result': self.min_dragons(T)})
        sens = []
        for key in ('CS_DRAGON_DELTA', 'STIM_CS', 'WAVE_SIZE', 'WAVE_COUNT', 'WAVE_INTERVAL', 'MONSTER_CS_DELTA', 'BOSS_CS_DELTA',
                    'BOSS_HEAL', 'BOSS_PHASES'):
            lo, hi = self.base['symbols'][key]['range']
            for label, v in (('low', lo), ('high', hi)):
                T = dict(S)
                T[key] = v
                r = self.min_dragons(T)
                sens.append({'symbol': key, 'end': label, 'value': v, 'dragons': r['dragons'], 'win_probability': r['win_probability'],
                             'mean_lost': r['mean_lost']})
        gpt = {t: med([p['gold'] for p in body['players']]) for t, body in self.snap.items()}
        stim_cost = []
        for n in sorted({d_min, 2 * d_min, 12, 20}):
            per_use = n * S['STIM_COST_PER_DRAGON']
            row = {'dragons': n, 'cost_per_use': per_use,
                   'uses_in_30_turns': 30 // S['STIM_COOLDOWN'] + 1,
                   'cost_30_turns': per_use * (30 // S['STIM_COOLDOWN'] + 1)}
            for t in (120, 180):
                row['turns_of_gpt_%d' % t] = per_use / gpt[t]
            stim_cost.append(row)
        pen = {'attacks_per_monster': 100 / self.expected_damage(S['CS_DRAGON_DELTA'] - S['MONSTER_CS_DELTA'])}
        pen['attacks_per_wave'] = S['WAVE_SIZE'] * pen['attacks_per_monster']
        pen['dragons_to_keep_pace'] = pen['attacks_per_wave'] / S['WAVE_INTERVAL']
        return {'eras': self.era_table(), 'duels': self.duels(), 'main': main, 'by_n': by_n, 'by_n_no_stim': by_n_none, 'grid': grid,
                'sensitivity': sens, 'stim_cost': stim_cost, 'waves': {
                    'total_monsters': S['WAVE_COUNT'] * S['WAVE_SIZE'], 'last_spawn_turn': (S['WAVE_COUNT'] - 1) * S['WAVE_INTERVAL'],
                    'boss_hp_pool': 100 * S['BOSS_PHASES'], 'budget': pen,
                    'boss_net_damage_per_attack': self.expected_damage(S['CS_DRAGON_DELTA'] - S['BOSS_CS_DELTA']),
                    'boss_net_damage_per_attack_stim': self.expected_damage(S['CS_DRAGON_DELTA'] + S['STIM_CS'] - S['BOSS_CS_DELTA']),
                    'retaliation_per_attack': self.expected_damage(S['BOSS_CS_DELTA'] - S['CS_DRAGON_DELTA']),
                    'retaliation_per_attack_stim': self.expected_damage(S['BOSS_CS_DELTA'] - S['CS_DRAGON_DELTA'] - S['STIM_CS'])}}

    # ---- endgame, Heragor, Enya, festival ---------------------------------------------------------------------
    def endgame_block(self, pop):
        S, sc = self.sym, self.sc
        chosen = pop['chosen']
        sacrifice = []
        for row in pop['bank']:
            eggs = row['banked_eggs'] + row['idle_eggs']
            sacrifice.append({'bank_fraction': row['bank_fraction'], 'turn': row['turn'], 'banked_eggs': row['banked_eggs'],
                              'idle_eggs': row['idle_eggs'], 'sacrificable_eggs': eggs, 'pop': row['pop'],
                              'pop_vs_full_claim': row['pop_vs_full_claim'],
                              'yield_pct': min(S['SACRIFICE_CAP'], eggs * S['SACRIFICE_YIELD_PER_EGG'])})
        projects = {r['ProjectType']: r['Cost'] for r in self.e['space_race']['projects']['rows']}
        path = sc['space']['victory_projects']
        total_cost = sum(projects[p] for p in path)
        launch_skip = projects['PROJECT_LAUNCH_EARTH_SATELLITE']
        space = []
        for eggs in sc['space']['sacrificed_eggs']:
            bonus = min(S['HERAGOR_SPACE_CAP'], eggs * S['HERAGOR_SPACE_PER_EGG'])
            prod = sc['space']['city_production'] * (1 + bonus / 100)
            space.append({'eggs': eggs, 'bonus_pct': bonus, 'production': prod, 'turns_all': total_cost / prod,
                          'turns_after_launch_skip': (total_cost - launch_skip) / prod})
        run = self.talronde(S=self.form_params(chosen), form=chosen)
        sci = []
        for cp in sc['checkpoints']:
            p = run[cp]['pop']
            pct = min(S['HERAGOR_SCI_CAP'], (p // sc['heragor']['pop_step']) * S['HERAGOR_SCI_PER_POP_STEP'])
            base_sci = self.ai[cp]['science']['median']
            sci.append({'turn': cp, 'pop': p, 'bonus_pct': pct, 'baseline_science': base_sci, 'science_gain': base_sci * pct / 100})
        enya = []
        arena_amenity = self.arena_amenity
        for t, body in sorted(self.snap.items()):
            cities = run[t]['cities']
            ecstatic = min(cities, step(sc['enya']['ecstatic_cities_by_turn'], t))
            cover = run[t]['cover']
            per_city_pop = max(1, run[t]['pop'] // max(1, cities))
            score = lerp(sc['amenity_supply_by_turn'], t) + arena_amenity * cover * (1 + S['A_ARENA']) - self.amenity_need(per_city_pop)
            points = max(0.0, score - sc['ecstatic_min_score'])
            tour = ecstatic * points * S['ENYA_TOURISM_PER_OVERFLOW']
            civs = sc['enya']['foreign_civs']
            branch_cov = min(1.0, step(sc['custody']['branches_by_turn'], t) / civs)
            tour_branch = tour * (1 + S['ENYA_BRANCH_TOURISM_PCT'] / 100 * branch_cov)
            tour_med = med([p['tourism'] for p in body['players']])
            tour_max = max(p['tourism'] for p in body['players'])
            enya.append({'turn': t, 'ecstatic_cities': ecstatic, 'overflow_points_per_city': points, 'enya_overflow_tourism': tour,
                         'branch_cover': branch_cov, 'enya_total': tour_branch, 'baseline_tourism': tour_med, 'baseline_tourism_max': tour_max,
                         'ratio_to_median': tour_branch / tour_med if tour_med else None,
                         'ratio_to_max': tour_branch / tour_max if tour_max else None})
        official = {k: self.e['tourism'][k]['value'] for k in ('TOURISM_OPEN_BORDERS_BONUS', 'TOURISM_TRADE_ROUTE_BONUS')}
        fe = sc['festival']
        natural = fe['natural_intake_per_turn']
        religion = self.e['religion']
        combat_victory = religion['RELIGION_SPREAD_COMBAT_VICTORY']['value']
        per_follower = self.e['religion']['RELIGION_SPREAD_ADJACENT_PER_TURN_PRESSURE']['value']
        festival = []
        for pulse in (100, 150, 200, 250, 300):
            for n in fe['festival_cities_in_range']:
                festival.append({'pulse': pulse, 'festival_cities': n, 'turns_of_natural_intake': pulse / natural,
                                 'extra_per_turn': n * pulse / S['FESTIVAL_COOLDOWN'],
                                 'intake_multiplier': 1 + n * pulse / S['FESTIVAL_COOLDOWN'] / natural,
                                 'share_of_combat_victory': pulse / combat_victory,
                                 'cycles_to_flip_typical_gap': math.ceil(fe['typical_majority_gap'] / pulse)})
        ecstatic_rows = []
        for pct in (50, 100, 150):
            for followers in fe['source_followers']:
                out = followers * per_follower
                extra = out * pct / 100
                ecstatic_rows.append({'pct': pct, 'followers': followers, 'source_output': out, 'extra_per_turn': extra,
                                      'share_of_natural_intake': extra / natural})
        flip = []
        gap = fe['typical_majority_gap']
        for pulse in (100, 150, 200, 300):
            for n in fe['festival_cities_in_range']:
                rate = natural + n * pulse / S['FESTIVAL_COOLDOWN']
                flip.append({'pulse': pulse, 'festival_cities': n, 'gap': gap, 'turns_without': gap / natural, 'turns_with': gap / rate})
        gaps = {}
        for f in probe_records(self.r['probe'], 'P5'):
            if f.get('part') == 'religion' and f.get('step') in ('target0', 'nb_base'):
                vals = sorted((f[k] for k in f if k.startswith('r') and k.endswith('_Pressure')), reverse=True)
                gaps[f['step']] = {'top': vals[0], 'second': vals[1], 'gap': vals[0] - vals[1]}
        pressure = {'measured_gaps': gaps, 'natural_per_turn': natural, 'combat_victory': combat_victory, 'combat_victory_range': religion['RELIGION_SPREAD_RANGE_COMBAT_VICTORY']['value'],
                    'per_follower': per_follower, 'source_view': 'MODIFIER_SINGLE_CITY_RELIGION_PRESSURE scales only the source city\'s own output'}
        return {'sacrifice': sacrifice, 'eggs_to_sacrifice_cap': S['SACRIFICE_CAP'] / S['SACRIFICE_YIELD_PER_EGG'],
                'space': {'total_cost': total_cost, 'launch_skip': launch_skip, 'rows': space},
                'heragor_science': sci, 'enya': enya,
                'enya_branch': {'branch_pct': S['ENYA_BRANCH_TOURISM_PCT'], 'official_open_borders': official['TOURISM_OPEN_BORDERS_BONUS'],
                                'official_trade_route': official['TOURISM_TRADE_ROUTE_BONUS']},
                'festival': festival, 'ecstatic': ecstatic_rows, 'flip': flip, 'pressure': pressure}

    def checks(self, food, pop, custody, combat):
        th, S = self.sc['thresholds'], self.sym
        out = [{'id': 'growth_stop_covers_all', 'symbol': 'GROWTH_STOP_PCT', 'value': S['GROWTH_STOP_PCT'], 'needed': food['stop_pct_needed'],
                'ok': S['GROWTH_STOP_PCT'] >= food['stop_pct_needed']}]
        chosen = pop['forms'][pop['chosen']]
        for cp in self.sc['checkpoints']:
            ratio = chosen['rows'][cp]['ratio']
            out.append({'id': 'population_ratio_in_band', 'turn': cp, 'value': ratio, 'low': th['population_ratio_low'],
                        'high': th['population_ratio_high'], 'ok': th['population_ratio_low'] <= ratio <= th['population_ratio_high']})
        for row in custody['timeline']:
            if row['turn'] < 120:
                continue
            for kind in ('plain', 'andar'):
                share = row['share_sat_' + kind]
                out.append({'id': 'custody_share_of_gpt', 'turn': row['turn'], 'variant': kind, 'value': share, 'max': row['share_max'],
                            'ok': share <= row['share_max'] + 1e-9})
        worst = custody['andar_max_ratio']
        out.append({'id': 'andar_total_ratio', 'value': worst, 'max': th['andar_total_ratio_max'], 'ok': worst <= th['andar_total_ratio_max'] + 1e-9})
        cap_ratio = (S['CAP_BRANCH'] + S['ANDAR_CAP_PLUS']) / S['CAP_BRANCH']
        out.append({'id': 'andar_cap_ratio', 'value': cap_ratio, 'max': th['andar_total_ratio_max'], 'ok': cap_ratio <= th['andar_total_ratio_max'] + 1e-9})
        mismatch = [k for k, v in self.sc['floor_forms'][self.sc['floor_forms']['chosen']]['params'].items() if S[k] != v]
        out.append({'id': 'chosen_form_matches_symbols', 'value': self.sc['floor_forms']['chosen'], 'mismatch': mismatch, 'ok': not mismatch})
        m = combat['main']['boss_stim']
        out.append({'id': 'combat_min_dragons', 'value': m['dragons'], 'low': th['min_dragons_low'], 'high': th['min_dragons_high'],
                    'ok': m['dragons'] is not None and th['min_dragons_low'] <= m['dragons'] <= th['min_dragons_high']})
        out.append({'id': 'combat_mean_lost', 'value': m['mean_lost'], 'max': th['mean_lost_max'], 'ok': m['mean_lost'] is not None and m['mean_lost'] <= th['mean_lost_max']})
        out.append({'id': 'boss_above_stimmed_dragon', 'value': S['BOSS_CS_DELTA'], 'min_exclusive': S['CS_DRAGON_DELTA'] + S['STIM_CS'],
                    'ok': S['BOSS_CS_DELTA'] > S['CS_DRAGON_DELTA'] + S['STIM_CS']})
        out.append({'id': 'combat_no_stim', 'value': combat['main']['no_stim']['dragons'], 'max': th['min_dragons_high'] + 2,
                    'ok': combat['main']['no_stim']['dragons'] is not None and combat['main']['no_stim']['dragons'] <= th['min_dragons_high'] + 2})
        return out

    def run(self):
        evidence = self.evidence()
        food = self.food_block()
        pop = self.pop_block()
        custody = self.custody_block()
        combat = self.combat_block()
        endgame = self.endgame_block(pop)
        checks = self.checks(food, pop, custody, combat)
        return {'version': VERSION, 'evidence': evidence, 'food': food, 'speeds': self.speed_block(), 'population': pop,
                'custody': custody, 'combat': combat, 'endgame': endgame, 'checks': checks}


def stringify(o):
    if isinstance(o, dict):
        return {str(k): stringify(v) for k, v in o.items()}
    if isinstance(o, (list, tuple)):
        return [stringify(v) for v in o]
    return o


def compute(baseline_path=BASELINE, research_root=RESEARCH):
    base = json.loads(Path(baseline_path).read_text(encoding='utf-8'))
    return rnd(stringify(Model(base, load_research(research_root)).run()))


def diff(a, b, path=''):
    if type(a) is not type(b):
        return [path or '/']
    if isinstance(a, dict):
        out = []
        for k in sorted(set(a) | set(b)):
            if k not in a or k not in b:
                out.append(path + '/' + k)
            else:
                out += diff(a[k], b[k], path + '/' + k)
        return out
    if isinstance(a, list):
        if len(a) != len(b):
            return [path]
        out = []
        for i, (x, y) in enumerate(zip(a, b)):
            out += diff(x, y, '%s[%d]' % (path, i))
        return out
    return [] if a == b else [path]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--baseline', default=str(BASELINE), help='balance-baseline.json to read')
    ap.add_argument('--out', default=str(RESULTS), help='balance-results.json to write or compare')
    ap.add_argument('--check', action='store_true', help='compare the recomputed results with the stored file, exit 1 on a difference')
    args = ap.parse_args()
    results = compute(args.baseline)
    out = Path(args.out)
    if args.check:
        if not out.is_file():
            print('balance-results.json is missing; run balance_model.py without --check')
            return 1
        stored = json.loads(out.read_text(encoding='utf-8'))
        bad = diff(stored, results)
        if bad:
            print('balance-results.json differs from the model at %d places, first: %s' % (len(bad), ', '.join(bad[:5])))
            return 1
        print('balance-results.json matches the model')
        return 0
    out.write_text(json.dumps(results, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print('balance-results.json written (%d top-level sections)' % (len(results) - 1))
    return 0


if __name__ == '__main__':
    sys.exit(main())
