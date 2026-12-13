#!/usr/bin/env python3
"""Talronde balance model: reads docs/balance-baseline.json, writes docs/balance-results.json.

    python3 tools/balance_model.py            # recompute and write the results
    python3 tools/balance_model.py --check    # recompute, compare with the stored file, exit 1 on a difference

The model has no randomness except one seeded generator in the Boss fight; all floats are rounded to 4 places
so the stored file is reproducible.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

MOD = Path(__file__).resolve().parents[1]
BASELINE = MOD / 'docs' / 'balance-baseline.json'
RESULTS = MOD / 'docs' / 'balance-results.json'
VERSION = '1.0'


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


class Model:
    def __init__(self, base):
        self.base = base
        self.e = base['engine']
        self.sc = base['scenario']
        self.sym = {k: v['value'] for k, v in base['symbols'].items()}
        fg = self.e['food_growth']
        self.consume = fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']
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

    # ---- engine formulas -------------------------------------------------------------------------------------
    def threshold(self, pop):
        base, mult, exp = self.thr
        return math.floor(base + mult * (pop - 1) + (pop - 1) ** exp)

    def housing_mult(self, housing_left):
        t50, t25, t0 = self.housing_tiers
        if housing_left >= t50 + 1:
            return 1.0
        if housing_left == t50:
            return 0.5
        if housing_left == t25:
            return 0.25
        if housing_left <= t0:
            return 0.0
        return 0.25 * (housing_left - t0) / (t25 - t0)

    def amenity_need(self, pop):
        return max(0, (pop - 1) // self.pop_per_amenity)

    def overall_modifier(self, happiness, stop_pct, extra_pct=0.0, housing=1.0):
        happy_pct = self.happy[happiness]['GrowthModifier']
        return housing * max(0.0, 1.0 + (happy_pct - stop_pct + extra_pct) / 100.0)

    def engine_tables(self):
        S = self.sym
        thresholds = []
        cumulative = 0
        for pop in range(1, 21):
            t = self.threshold(pop)
            cumulative += t
            thresholds.append({'pop': pop, 'threshold': t, 'cumulative_to_next': cumulative,
                               'consumption': self.consume * pop, 'amenity_need': self.amenity_need(pop)})
        center = self.e['food_growth']['YIELD_FOOD_CITY_TERRAIN_REPLACE']['value']
        loyalty = self.e['food_growth']['IDENTITY_PER_TURN_FROM_STARVATION']['value']
        snow = []
        for pop in range(1, 17):
            bare = center - self.consume * pop
            offset = center + S['FOOD_PER_POP'] * pop - self.consume * pop
            snow.append({'pop': pop, 'bare_surplus': bare, 'with_offset_surplus': offset,
                         'loyalty_per_turn_bare': loyalty if bare < 0 else 0})
        leak = []
        for stop in (100, 120, 150, 200):
            for state in ('HAPPINESS_CONTENT', 'HAPPINESS_HAPPY', 'HAPPINESS_ECSTATIC'):
                for surplus in (2, 4, 8):
                    mult = self.overall_modifier(state, stop)
                    gain = surplus * mult
                    leak.append({'stop_pct': stop, 'happiness': state, 'surplus': surplus, 'multiplier': mult,
                                 'food_per_turn': gain,
                                 'turns_to_one_pop_at_pop6': math.ceil(self.threshold(6) / gain) if gain > 0 else None})
        needed_stop = max(100, 100 + self.happy['HAPPINESS_ECSTATIC']['GrowthModifier'])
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
        return {'thresholds': thresholds, 'snow_city': snow, 'growth_leak': leak,
                'stop_pct_needed_for_ecstatic': int(needed_stop), 'speeds': speeds,
                'center_food': center, 'starvation_loyalty': loyalty,
                'settler_population_cost': self.e['settler']['rows'][0]['PopulationCost']}

    # ---- population curve -----------------------------------------------------------------------------------
    def baseline_civ(self):
        sc = self.sc
        cities = []
        totals = {}
        for t in range(1, sc['horizon'] + 1):
            for ft in sc['city_founding_turns']:
                if ft == t:
                    cities.append({'founded': t, 'pop': 1, 'food': 0.0})
            housing = step(sc['housing_by_turn'], t)
            for c in cities:
                if c['founded'] == t:
                    continue
                age = t - c['founded']
                surplus = step(sc['baseline_city']['surplus_by_age'], age)
                c['food'] += surplus * self.housing_mult(housing - c['pop'])
                if c['food'] >= self.threshold(c['pop']):
                    c['food'] -= self.threshold(c['pop'])
                    c['pop'] += 1
            totals[t] = sum(c['pop'] for c in cities)
        measured = self.base['baseline_civ'].get('measured_checkpoints') or {}
        out = {}
        for cp in sc['checkpoints']:
            out[cp] = {'cities': sum(1 for ft in sc['city_founding_turns'] if ft <= cp),
                       'pop_simulated': totals[cp], 'pop_measured': measured.get(str(cp)),
                       'pop': measured.get(str(cp), totals[cp])}
        return out

    def talronde(self, S=None, empire=True, city=True, overflow=True, arena='both', bank=0.0, until=None):
        S = S or self.sym
        sc = self.sc
        cities = []
        stock = 0.0
        banked = 0.0
        eggs = {'start': S['N_START'], 'empire': 0, 'city': 0, 'overflow': 0}
        out = {}
        horizon = until or sc['horizon']
        for t in range(1, horizon + 1):
            for ft in sc['city_founding_turns']:
                if ft != t:
                    continue
                if not cities:
                    cities.append({'founded': t, 'pop': S['N_START'], 'progress': 0.0})
                else:
                    donor = max(cities, key=lambda c: c['pop'])
                    if donor['pop'] > 1:
                        donor['pop'] -= 1
                    cities.append({'founded': t, 'pop': 1, 'progress': 0.0})
            housing = step(sc['housing_by_turn'], t)
            new = 0
            if empire and t % S['K_EGG'] == 0:
                eggs['empire'] += 1
                new += 1
            share = step(sc['arena_share_by_turn'], t)
            for c in cities:
                age = t - c['founded']
                if city and age > 0 and age % S['K_CITY'] == 0:
                    eggs['city'] += 1
                    new += 1
                if overflow and age >= sc['overflow_min_city_age']:
                    arena_supply = self.arena_amenity * share
                    conv = 1.0
                    if arena in ('supply', 'both'):
                        arena_supply *= 1 + S['A_ARENA']
                    if arena in ('conversion', 'both'):
                        conv += S['A_ARENA'] * share
                    score = step(sc['amenity_supply_by_turn'], t) + arena_supply - self.amenity_need(c['pop'])
                    points = max(0.0, score - sc['ecstatic_min_score'])
                    c['progress'] += points * S['R_OVERFLOW'] * conv
                    while c['progress'] >= S['H_HATCH']:
                        c['progress'] -= S['H_HATCH']
                        eggs['overflow'] += 1
                        new += 1
            banked += new * bank
            stock += new * (1 - bank)
            while stock >= 1:
                open_cities = [c for c in cities if c['pop'] < housing]
                if not open_cities:
                    break
                min(open_cities, key=lambda c: c['pop'])['pop'] += 1
                stock -= 1
            out[t] = {'cities': len(cities), 'pop': sum(c['pop'] for c in cities), 'idle_eggs': int(stock),
                      'banked_eggs': int(banked), 'eggs': dict(eggs)}
        return out

    def pop_curves(self):
        sc = self.sc
        base = self.baseline_civ()
        schemes = {
            'empire_only': dict(empire=True, city=False, overflow=False),
            'city_only': dict(empire=False, city=True, overflow=False),
            'overflow_only': dict(empire=False, city=False, overflow=True),
            'empire_city': dict(empire=True, city=True, overflow=False),
            'all': dict(empire=True, city=True, overflow=True),
        }
        result = {'baseline': base, 'schemes': {}}
        for name, kw in schemes.items():
            run = self.talronde(**kw)
            rows = {}
            for cp in sc['checkpoints']:
                r = run[cp]
                rows[cp] = {'pop': r['pop'], 'ratio_to_baseline': r['pop'] / base[cp]['pop'], 'idle_eggs': r['idle_eggs'],
                            'eggs': r['eggs'], 'cities': r['cities']}
            result['schemes'][name] = rows
        arena = {}
        for mode in ('none', 'supply', 'conversion', 'both'):
            run = self.talronde(arena=mode)
            arena[mode] = {cp: {'pop': run[cp]['pop'], 'overflow_eggs': run[cp]['eggs']['overflow']}
                           for cp in sc['checkpoints']}
        result['arena_modes'] = arena
        sens = []
        for key in ('N_START', 'K_EGG', 'K_CITY', 'H_HATCH', 'R_OVERFLOW', 'A_ARENA'):
            lo, hi = self.base['symbols'][key]['range']
            for label, v in (('low', lo), ('high', hi)):
                S = dict(self.sym)
                S[key] = v
                run = self.talronde(S=S)
                sens.append({'symbol': key, 'end': label, 'value': v,
                             'pop': {cp: run[cp]['pop'] for cp in sc['checkpoints']},
                             'eggs': {cp: sum(run[cp]['eggs'].values()) - run[cp]['eggs']['start']
                                      for cp in sc['checkpoints']}})
        result['sensitivity'] = sens
        bank = []
        full = self.talronde()
        for fraction in sc['bank_fractions']:
            run = self.talronde(bank=fraction)
            for turn in sc['coming_of_age_turns']:
                bank.append({'bank_fraction': fraction, 'turn': turn, 'pop': run[turn]['pop'],
                             'banked_eggs': run[turn]['banked_eggs'], 'idle_eggs': run[turn]['idle_eggs'],
                             'pop_vs_full_claim': run[turn]['pop'] / full[turn]['pop']})
        result['bank'] = bank
        return result

    # ---- custody gold ---------------------------------------------------------------------------------------
    def custody_gold(self, items, S=None, andar=False, tiered=True):
        S = S or self.sym
        plus = S['ANDAR_ITEM_PLUS'] if andar else 0
        unit = {'ww': S['G_WW'], 'nw': S['G_NW'], 'gw': S['G_GW'], 'relic': S['G_RELIC'], 'artifact': S['G_ARTIFACT']}
        values = []
        for key, count in (('ww', items['ww']), ('nw', items['nw']), ('gw', items['gw']),
                           ('relic', items['relic']), ('artifact', items['artifact'])):
            values += [unit[key] + plus] * count
        values.sort(reverse=True)
        raw = sum(values)
        n = S['TIER_N']
        weights = (1.0, 0.5, 0.25)
        tiered_sum = sum(v * weights[min(i // n, len(weights) - 1)] for i, v in enumerate(values)) if tiered else raw
        cap = S['CAP_BRANCH'] + (S['ANDAR_CAP_PLUS'] if andar else 0)
        return {'raw': raw, 'after_tiers': tiered_sum, 'cap': cap, 'income': min(tiered_sum, cap)}

    def custody(self):
        S, sc = self.sym, self.sc
        base_econ = sc['baseline_economy_by_turn']['gpt']
        samples = []
        for item in sc['custody']['target_cities']:
            plain = self.custody_gold(item)
            andar = self.custody_gold(item, andar=True)
            cap_only = self.custody_gold(item, tiered=False)
            samples.append({'name': item['name'], 'items': sum(item[k] for k in ('ww', 'nw', 'gw', 'relic', 'artifact')),
                            'plain': plain, 'andar': andar, 'cap_only_income': cap_only['income']})
        ref = next(s for s in samples if s['name'] == sc['custody']['sample_branch'])
        timeline = []
        for turn in self.sc['checkpoints']:
            n = step(sc['custody']['branches_by_turn'], turn)
            gpt = self._interp(base_econ, turn)
            plain = n * ref['plain']['income']
            andar = n * ref['andar']['income']
            timeline.append({'turn': turn, 'branches': n, 'baseline_gpt': gpt, 'income_plain': plain,
                             'income_andar': andar, 'share_plain': plain / gpt, 'share_andar': andar / gpt})
        payback = {'plain': S['C_BRANCH_OPEN'] / ref['plain']['income'], 'andar': S['C_BRANCH_OPEN'] / ref['andar']['income']}
        # Loop bound: the income of one branch can never exceed the cap, however many items change hands.
        bound = {'per_branch_plain': S['CAP_BRANCH'], 'per_branch_andar': S['CAP_BRANCH'] + S['ANDAR_CAP_PLUS'],
                 'doubling_item_count': {s['name']: s['plain']['income'] for s in samples}}
        sens = []
        for key in ('CAP_BRANCH', 'G_WW', 'G_GW', 'TIER_N', 'C_BRANCH_OPEN'):
            lo, hi = self.base['symbols'][key]['range']
            for label, v in (('low', lo), ('high', hi)):
                T = dict(S)
                T[key] = v
                gold = self.custody_gold(sc['custody']['target_cities'][2], S=T)
                sens.append({'symbol': key, 'end': label, 'value': v, 'after_tiers': gold['after_tiers'], 'cap': gold['cap'],
                             'income': gold['income'], 'payback': T['C_BRANCH_OPEN'] / gold['income']})
        loan = sc['custody']['loan_principal']
        return {'samples': samples, 'timeline': timeline, 'payback': payback, 'bound': bound, 'sensitivity': sens,
                'andar_loan': {'principal': loan, 'spread': loan * S['ANDAR_INTEREST']}}

    @staticmethod
    def _interp(table, x):
        for (x0, y0), (x1, y1) in zip(table, table[1:]):
            if x0 <= x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return table[-1][1]

    # ---- combat -----------------------------------------------------------------------------------------------
    def damage_distribution(self, delta):
        base = self.cb['COMBAT_BASE_DAMAGE']
        extra = self.cb['COMBAT_MAX_EXTRA_DAMAGE']
        scale = self.cb['COMBAT_POWER_SCALING']
        lo, hi = self.cb['COMBAT_MINIMUM_DAMAGE'], self.cb['COMBAT_MAX_HIT_POINTS']
        return [min(hi, max(lo, math.floor((base + r) * math.exp(scale * delta)))) for r in range(extra + 1)]

    def expected_damage(self, delta):
        d = self.damage_distribution(delta)
        return sum(d) / len(d)

    def era_table(self):
        S = self.sym
        names = self.sc['combat']['era_order']
        by_era = {r['EraType']: r for r in self.ladder.values() if r['EraType']}
        rows = [{'era': 'ERA_ANCIENT', 'unit': 'UNIT_WARRIOR', 'bench': self.ladder['UNIT_WARRIOR']['Combat']}]
        for era in names:
            r = by_era.get(era)
            if r:
                rows.append({'era': era, 'unit': r['UnitType'], 'bench': r['Combat']})
        for row in rows:
            b = row['bench']
            row.update({'dragon': b + S['CS_DRAGON_DELTA'], 'dragon_stim': b + S['CS_DRAGON_DELTA'] + S['STIM_CS'],
                        'monster': b + S['MONSTER_CS_DELTA'], 'boss': b + S['BOSS_CS_DELTA']})
        return rows

    def duels(self):
        S, cbs = self.sym, self.sc['combat']
        out = []
        for a, d in cbs['duels']:
            for hp in cbs['wounded_hp']:
                lost = 100 - hp
                d_eff = d - self.cb['COMBAT_WOUNDED_DAMAGE_MULTIPLIER'] * lost / 100
                to_d = self.expected_damage(a - d_eff)
                to_a = self.expected_damage(d_eff - a)
                out.append({'attacker': a, 'defender': d, 'defender_hp': hp, 'defender_effective_cs': d_eff,
                            'to_defender_mean': to_d, 'to_attacker_mean': to_a,
                            'to_defender_range': [min(self.damage_distribution(a - d_eff)),
                                                  max(self.damage_distribution(a - d_eff))]})
        return out

    @staticmethod
    def _rng(seed):
        state = [seed & 0xFFFFFFFF]

        def draw(n):
            state[0] = (state[0] * 1664525 + 1013904223) & 0xFFFFFFFF
            return (state[0] >> 8) % n
        return draw

    def fight(self, S, n_dragons, draw, stim_on=True, waves=True):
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
        monsters = []
        spawned = 0
        boss = None
        phase = 0
        lost = 0
        for turn in range(cbs['max_turns']):
            cs = S['CS_DRAGON_DELTA'] + (S['STIM_CS'] if stim_on and turn % S['STIM_COOLDOWN'] < S['STIM_TURNS'] else 0)
            if waves and spawned < S['WAVE_COUNT'] and turn % S['WAVE_INTERVAL'] == 0:
                monsters += [hi] * S['WAVE_SIZE']
                spawned += 1
            if boss is None and not monsters and (not waves or spawned >= S['WAVE_COUNT']):
                boss = hi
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

    def min_dragons(self, S, stim_on=True, waves=True):
        cbs = self.sc['combat']
        for n in range(2, cbs['max_dragons'] + 1):
            draw = self._rng(cbs['seed'] + n)
            wins, turns, losses = 0, [], []
            for _ in range(cbs['trials']):
                won, t, lost = self.fight(S, n, draw, stim_on, waves)
                wins += won
                if won:
                    turns.append(t)
                losses.append(lost)
            p = wins / cbs['trials']
            if p >= cbs['win_probability']:
                turns.sort()
                return {'dragons': n, 'win_probability': p, 'median_turns': turns[len(turns) // 2],
                        'mean_lost': sum(losses) / len(losses)}
        return {'dragons': None, 'win_probability': 0.0, 'median_turns': None, 'mean_lost': None}

    def combat(self):
        S, cbs = self.sym, self.sc['combat']
        grid = []
        for dd in cbs['grid_dragon_delta']:
            for bd in cbs['grid_boss_delta']:
                T = dict(S)
                T['CS_DRAGON_DELTA'], T['BOSS_CS_DELTA'] = dd, bd
                grid.append({'dragon_delta': dd, 'boss_delta': bd, 'result': self.min_dragons(T)})
        main = {'stim': self.min_dragons(S, stim_on=True), 'no_stim': self.min_dragons(S, stim_on=False),
                'boss_only_stim': self.min_dragons(S, stim_on=True, waves=False),
                'waves_only_attack_budget': self.wave_budget()}
        stim_cost = []
        for n in (6, 10, 14, 20):
            per_use = n * S['STIM_COST_PER_DRAGON']
            stim_cost.append({'dragons': n, 'cost_per_use': per_use, 'uses_in_30_turns': 30 // S['STIM_COOLDOWN'] + 1,
                              'cost_30_turns': per_use * (30 // S['STIM_COOLDOWN'] + 1)})
        wave_total = S['WAVE_COUNT'] * S['WAVE_SIZE']
        return {'eras': self.era_table(), 'duels': self.duels(), 'main': main, 'grid': grid, 'stim_cost': stim_cost,
                'waves': {'total_monsters': wave_total, 'last_spawn_turn': (S['WAVE_COUNT'] - 1) * S['WAVE_INTERVAL'],
                          'boss_hp_pool': 100 * S['BOSS_PHASES'],
                          'boss_net_damage_per_attack': self.expected_damage(S['CS_DRAGON_DELTA'] - S['BOSS_CS_DELTA']),
                          'boss_net_damage_per_attack_stim': self.expected_damage(S['CS_DRAGON_DELTA'] + S['STIM_CS'] - S['BOSS_CS_DELTA']),
                          'retaliation_per_attack': self.expected_damage(S['BOSS_CS_DELTA'] - S['CS_DRAGON_DELTA'])}}

    def wave_budget(self):
        S = self.sym
        per_kill = 100 / self.expected_damage(S['CS_DRAGON_DELTA'] - S['MONSTER_CS_DELTA'])
        per_wave = S['WAVE_SIZE'] * per_kill
        return {'attacks_per_monster': per_kill, 'attacks_per_wave': per_wave,
                'dragons_to_keep_pace': per_wave / S['WAVE_INTERVAL']}

    # ---- endgame, Heragor, Enya, festival ---------------------------------------------------------------------
    def endgame(self, curves):
        S, sc = self.sym, self.sc
        sacrifice = []
        for row in curves['bank']:
            eggs = row['banked_eggs'] + row['idle_eggs']
            sacrifice.append({'bank_fraction': row['bank_fraction'], 'turn': row['turn'], 'banked_eggs': row['banked_eggs'],
                              'idle_eggs': row['idle_eggs'], 'sacrificable_eggs': eggs,
                              'pop': row['pop'], 'pop_vs_full_claim': row['pop_vs_full_claim'],
                              'yield_pct': min(S['SACRIFICE_CAP'], eggs * S['SACRIFICE_YIELD_PER_EGG'])})
        eggs_to_cap = S['SACRIFICE_CAP'] / S['SACRIFICE_YIELD_PER_EGG']
        projects = {r['ProjectType']: r['Cost'] for r in self.e['space_race']['projects']['rows']}
        path = sc['space']['victory_projects']
        total_cost = sum(projects[p] for p in path)
        launch_skip = projects['PROJECT_LAUNCH_EARTH_SATELLITE']
        space = []
        for eggs in sc['space']['sacrificed_eggs']:
            bonus = min(S['HERAGOR_SPACE_CAP'], eggs * S['HERAGOR_SPACE_PER_EGG'])
            prod = sc['space']['city_production'] * (1 + bonus / 100)
            space.append({'eggs': eggs, 'bonus_pct': bonus, 'production': prod,
                          'turns_all': total_cost / prod, 'turns_after_launch_skip': (total_cost - launch_skip) / prod})
        run = self.talronde()
        sci = []
        for cp in sc['checkpoints']:
            pop = run[cp]['pop']
            pct = (pop // sc['heragor']['pop_step']) * S['HERAGOR_SCI_PER_POP_STEP']
            base_sci = self._interp(sc['baseline_economy_by_turn']['science'], cp)
            sci.append({'turn': cp, 'pop': pop, 'bonus_pct': pct, 'baseline_science': base_sci,
                        'science_gain': base_sci * pct / 100})
        enya = []
        for cp in sc['checkpoints']:
            cities = step(sc['enya']['ecstatic_cities_by_turn'], cp)
            share = step(sc['arena_share_by_turn'], cp)
            score = step(sc['amenity_supply_by_turn'], cp) + self.arena_amenity * share * (1 + S['A_ARENA']) \
                - self.amenity_need(max(1, run[cp]['pop'] // max(1, run[cp]['cities'])))
            points = max(0.0, score - sc['ecstatic_min_score'])
            tour = cities * points * S['ENYA_TOURISM_PER_OVERFLOW']
            base_t = self._interp(sc['baseline_economy_by_turn']['tourism'], cp)
            enya.append({'turn': cp, 'ecstatic_cities': cities, 'overflow_points_per_city': points,
                         'enya_overflow_tourism': tour, 'baseline_tourism': base_t,
                         'ratio_to_baseline': tour / base_t if base_t else None})
        official = {k: self.e['tourism'][k]['value'] for k in ('TOURISM_OPEN_BORDERS_BONUS', 'TOURISM_TRADE_ROUTE_BONUS')}
        festival = []
        per_follower = sc.get('pressure_per_follower', 1)
        for f in sc['festival']['followers']:
            passive = f * per_follower
            for n in sc['festival']['ecstatic_cities']:
                festival.append({'followers': f, 'ecstatic_cities': n,
                                 'pulse_in_passive_turns': S['FESTIVAL_PULSE'] / passive,
                                 'pulse_if_ecstatic_applies': S['FESTIVAL_PULSE'] * (1 + S['ECSTATIC_PRESSURE_PCT'] / 100),
                                 'global_pulses_per_turn': n / S['FESTIVAL_COOLDOWN'],
                                 'global_pressure_per_turn': n / S['FESTIVAL_COOLDOWN'] * S['FESTIVAL_PULSE']})
        pressure = {'passive_per_turn_at_10_followers': 10 * per_follower,
                    'ecstatic_plus_pct': {'+50': 1.5 * 10 * per_follower, 'double': 2 * 10 * per_follower},
                    'khmer_token': 300}
        return {'sacrifice': sacrifice, 'eggs_to_sacrifice_cap': eggs_to_cap,
                'space': {'total_cost': total_cost, 'launch_skip': launch_skip, 'rows': space},
                'heragor_science': sci, 'enya': enya, 'enya_branch': {
                    'branch_pct': S['ENYA_BRANCH_TOURISM_PCT'], 'official_open_borders': official['TOURISM_OPEN_BORDERS_BONUS'],
                    'official_trade_route': official['TOURISM_TRADE_ROUTE_BONUS']},
                'festival': festival, 'pressure': pressure}

    def checks(self, engine, curves, custody):
        th, S = self.sc['thresholds'], self.sym
        out = [{'id': 'growth_stop_covers_ecstatic', 'symbol': 'GROWTH_STOP_PCT', 'value': S['GROWTH_STOP_PCT'],
                'needed': engine['stop_pct_needed_for_ecstatic'], 'ok': S['GROWTH_STOP_PCT'] >= engine['stop_pct_needed_for_ecstatic']}]
        for cp in self.sc['checkpoints']:
            ratio = curves['schemes']['all'][cp]['ratio_to_baseline']
            out.append({'id': 'population_ratio_in_band', 'turn': cp, 'value': ratio,
                        'low': th['population_ratio_low'], 'high': th['population_ratio_high'],
                        'ok': th['population_ratio_low'] <= ratio <= th['population_ratio_high']})
        for row in custody['timeline']:
            for kind in ('plain', 'andar'):
                share = row['share_' + kind]
                out.append({'id': 'custody_share_of_gpt', 'turn': row['turn'], 'variant': kind, 'value': share,
                            'max': th['custody_share_of_gpt_max'], 'ok': share <= th['custody_share_of_gpt_max']})
        return out

    def run(self):
        curves = self.pop_curves()
        engine = self.engine_tables()
        custody = self.custody()
        return {'version': VERSION, 'engine': engine, 'population': curves, 'custody': custody,
                'combat': self.combat(), 'endgame': self.endgame(curves), 'checks': self.checks(engine, curves, custody)}


def stringify(o):
    if isinstance(o, dict):
        return {str(k): stringify(v) for k, v in o.items()}
    if isinstance(o, (list, tuple)):
        return [stringify(v) for v in o]
    return o


def compute(baseline_path=BASELINE):
    base = json.loads(Path(baseline_path).read_text(encoding='utf-8'))
    return rnd(stringify(Model(base).run()))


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
