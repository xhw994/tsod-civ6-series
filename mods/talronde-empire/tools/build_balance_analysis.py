#!/usr/bin/env python3
"""Render docs/balance-analysis.md from balance-baseline.json and balance-results.json.

    python3 tools/build_balance_analysis.py            # write the document
    python3 tools/build_balance_analysis.py --check    # re-render, compare with the stored file, exit 1 on a difference
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

MOD = Path(__file__).resolve().parents[1]
DOCS = MOD / 'docs'
OUT = DOCS / 'balance-analysis.md'

PROBES = [
    ('P0', 'p0_api_gp.lua / p0_api_ui.lua', 'GameCore_Tuner / InGame', '接口存在性：每个探针用到的方法在两个状态里的 type()'),
    ('P1', 'p1_setup_snow_city.lua, p1_pop_step.lua, p1_starve_setup.lua, p_read_city.lua, p_turn_watch.lua', 'GameCore_Tuner + InGame',
     '雪地城人口 1..10 的增长阈值、余粮、存粮；6 人口负余粮逐回合的人口、存粮、忠诚度'),
    ('P2', 'p2_attach_wc_penalty.lua, p2_attach_growth_stop.lua, p2_attach_ecstatic.lua', 'GameCore_Tuner + InGame',
     '增长修正叠加：WC_RES_CITY_GROWTH_PENALTY 1..5 次，PROBE_GROWTH_STOP，欣喜若狂城复测'),
    ('P3', 'p3_food_per_pop.lua, p_turn_watch.lua', 'GameCore_Tuner + InGame', '挂 PROBE_FOOD_PER_POP 后超住房投放人口，3 回合不掉人口，存读档复核'),
    ('P4', 'p4_amenity_step.lua, p_read_city.lua', 'GameCore_Tuner + InGame', '人口 1..16 的需求宜居度（UI）与两边的供给、心情'),
    ('P5', 'p5_pressure_pulse.lua, p5_pressure_modifier.lua, p_read_city.lua', 'GameCore_Tuner + InGame',
     'AddReligiousPressure(8, R, x, owner) x = 100/300/1000；挂 PROBE_PRESSURE_50/100'),
    ('P6', 'p6_combat.lua', 'GameCore_Tuner', 'SimulateAttackVersus：20v20、50v35 及反向、130v85，防守方 50 血复测'),
    ('P8', 'p8_snapshot.lua', 'InGame', '存档快照：每主要玩家每城的人口、宜居度、奇观、巨作、旅游，及玩家级产出'),
]


def f(v, nd=2):
    if v is None:
        return '—'
    if isinstance(v, bool):
        return '是' if v else '否'
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        text = ('%.' + str(nd) + 'f') % v
        return text.rstrip('0').rstrip('.') if '.' in text else text
    return str(v)


def score_range(lo, hi):
    if lo is None:
        return '≤ %s' % f(hi)
    if hi is None:
        return '≥ %s' % f(lo)
    return '%s 至 %s' % (f(lo), f(hi))


def table(head, rows):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '|'.join('---' for _ in head) + '|']
    out += ['| ' + ' | '.join(f(c) for c in row) + ' |' for row in rows]
    return '\n'.join(out) + '\n'


def render(base, res):
    S = {k: v['value'] for k, v in base['symbols'].items()}
    sc = base['scenario']
    eng = base['engine']
    cps = [str(c) for c in sc['checkpoints']]
    e = res['engine']
    pop = res['population']
    cust = res['custody']
    com = res['combat']
    end = res['endgame']
    checks = res['checks']
    fg = eng['food_growth']
    out = []
    w = out.append

    w('# 塔尔隆德 · 数值模型与引擎核实\n')
    w('本文由 `tools/build_balance_analysis.py` 从 [balance-baseline.json](balance-baseline.json) 与 [balance-results.json](balance-results.json) 生成；符号含义与用处见 [master-plan.md](master-plan.md) §3.2。表中数字是模型输出，不是游戏实测；每项模型假设对应的探针见 §7。\n')

    w('## 0. 复算与口径\n')
    w('依次运行：\n')
    w('```\nsource ~/.civ6env\npython3 tools/extract_engine_params.py   # DebugGameplay.sqlite -> balance-baseline.json 的 engine 节\npython3 tools/balance_model.py            # baseline -> balance-results.json\npython3 tools/build_balance_analysis.py   # 两份 JSON -> 本文\n```\n')
    w('三个脚本均有 `--check`，重算后与入库文件比较，不一致返回 1。`engine` 节只含官方行：数据库里其他 mod 加的行，用官方 XML 的 id 交叉核对后剔除；%d 个 GlobalParameters 与官方 XML 逐项相同，差异 %d 项。\n'
      % (eng['meta']['cross_check']['globalparameters_checked_against_official_xml'], len(eng['meta']['cross_check']['mismatches'])))
    w('- 回合数一律是标准速度回合；其他速度的换算见 §2.5。')
    w('- 人口曲线按 %s 回合逐回合模拟；对照检查点为 %s 回合。' % (sc['horizon'], '、'.join(cps)))
    w('- 普通文明基线由建城回合、净余粮与住房档模拟得出；`baseline_civ.measured_checkpoints` 非空时以实测值代替。')
    w('- 保管金、战斗、献祭、旅游的取值都用符号表的固定值，不含乘积倍率。\n')

    w('## 1. 符号表\n')
    w(table(['符号', '取值', '区间', '单位', '含义', '来源', 'master-plan 章'],
            [[k, v['value'], '%s–%s' % (f(v['range'][0]), f(v['range'][1])), v['unit'], v['meaning'], v['origin'], v['section']]
             for k, v in base['symbols'].items()]))
    w('来源为「任务种子」的取值待实测校准；「模型默认」是本文为跑通模型自选的初值，区间同为模型默认。\n')

    w('## 2. 引擎公式\n')
    w('### 2.1 增长阈值与消耗\n')
    w('官方参数（`GlobalParameters`）：CITY_FOOD_CONSUMPTION_PER_POPULATION = %s，CITY_GROWTH_THRESHOLD = %s，CITY_GROWTH_MULTIPLIER = %s，CITY_GROWTH_EXPONENT = %s；住房余量档 CITY_HOUSING_LEFT_50PCT/25PCT/ZERO_GROWTH = %s/%s/%s；CITY_GROWTH_OCCUPATION_MULTIPLIER = %s。\n'
      % (f(fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']), f(fg['CITY_GROWTH_THRESHOLD']['value']),
         f(fg['CITY_GROWTH_MULTIPLIER']['value']), f(fg['CITY_GROWTH_EXPONENT']['value']),
         f(fg['CITY_HOUSING_LEFT_50PCT_GROWTH']['value']), f(fg['CITY_HOUSING_LEFT_25PCT_GROWTH']['value']),
         f(fg['CITY_HOUSING_LEFT_ZERO_GROWTH']['value']), f(fg['CITY_GROWTH_OCCUPATION_MULTIPLIER']['value'])))
    w('阈值 = floor(15 + 8 × (人口−1) + (人口−1)^1.5)，标准速度（假设 A_GROWTH_FORMULA）；每人口消耗固定 %s 食物，没有额外系数。\n' % f(fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']))
    w(table(['人口', '长到下一人口所需食物', '累计', '每回合消耗', '需求宜居度'],
            [[t['pop'], t['threshold'], t['cumulative_to_next'], t['consumption'], t['amenity_need']] for t in e['thresholds'][:12]]))

    w('### 2.2 雪地城的饥荒\n')
    w('市中心食物至少 %s（YIELD_FOOD_CITY_TERRAIN_REPLACE）；雪地地块无食物产出。余粮为负时每回合忠诚度 %s（IDENTITY_PER_TURN_FROM_STARVATION）。\n' % (f(e['center_food']), f(e['starvation_loyalty'])))
    w(table(['人口', '无补给余粮', '每回合忠诚度', '补 FOOD_PER_POP 后余粮'],
            [[r['pop'], r['bare_surplus'], r['loyalty_per_turn_bare'], r['with_offset_surplus']] for r in e['snow_city'][:10]]))
    w('无补给时 2 人口起余粮为负，之后每多 1 人口再 −%s。数据层按人口补 FOOD_PER_POP = %s 食物后，余粮恒等于市中心食物（+%s），任何人口都不饿死；掉人口的精确触发、存粮重置与忠诚度由 P1 记录（A_STARVATION）。\n'
      % (f(fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']), f(S['FOOD_PER_POP']), f(e['center_food'])))

    w('### 2.3 自然增长停滞与欣喜若狂\n')
    w('模型假设食物增量 = 余粮 × 总增长修正，总增长修正 = 住房档 × (1 + 宜居度% + 其他%)（A_OVERALL_ADDITIVE）。Happinesses 的增长修正：\n')
    w(table(['心情', '分数区间', '增长修正%', '非食物产出修正%'],
            [[r['HappinessType'].replace('HAPPINESS_', ''),
              score_range(r['MinimumAmenityScore'], r['MaximumAmenityScore']),
              r['GrowthModifier'], r['NonFoodYieldModifier']] for r in eng['amenities']['Happinesses']['rows']]))
    w('GROWTH_STOP_PCT 与心情加成相加后，总修正才为 0。余粮为 4 时每回合的食物增量（括号为 6 人口时长到下一人口的回合数）：\n')
    leak = {}
    for r in e['growth_leak']:
        if r['surplus'] == 4:
            leak.setdefault(r['stop_pct'], {})[r['happiness']] = r
    rows = []
    for stop, by in leak.items():
        row = [stop]
        for h in ('HAPPINESS_CONTENT', 'HAPPINESS_HAPPY', 'HAPPINESS_ECSTATIC'):
            r = by[h]
            row.append('%s（%s）' % (f(r['food_per_turn']), '不增长' if r['turns_to_one_pop_at_pop6'] is None else r['turns_to_one_pop_at_pop6']))
        rows.append(row)
    w(table(['GROWTH_STOP_PCT', '平静', '快乐 +10%', '欣喜若狂 +20%'], rows))
    c0 = checks[0]
    w('当前取值 GROWTH_STOP_PCT = %s：%s\n' % (
        f(c0['value']),
        '欣喜若狂城市不再增长。' if c0['ok'] else
        '欣喜若狂城市仍保留 %s%% 的余粮增长；完全停滞需 GROWTH_STOP_PCT ≥ %s，或在欣喜若狂时由 Gameplay Lua 把余粮钳到 0。' % (
            f(res['engine']['stop_pct_needed_for_ecstatic'] - c0['value']), f(c0['needed']))))
    w('负余粮是否同样被总修正缩放待 P2 确认（A_NEG_SURPLUS）；探针 P3 验证补粮后超住房投放的人口 3 回合不掉。\n')

    w('### 2.4 宜居度\n')
    w('CITY_POP_PER_AMENITY = %s；需求宜居度按 floor((人口−1) / %s) 计（A_AMENITY_NEED，P4 核实）；宜居度分 = 供给 − 需求，欣喜若狂自 %s 分起，溢出点 = max(0, 分 − %s)。官方竞技场 BUILDING_ARENA 提供 %s 点宜居度，RegionalRange = %s（仅本城）；奢侈品每种 %s 点（%s 种）。\n'
      % (f(eng['amenities']['CITY_POP_PER_AMENITY']['value']), f(eng['amenities']['CITY_POP_PER_AMENITY']['value']),
         f(sc['ecstatic_min_score']), f(sc['ecstatic_min_score']),
         next(r['Entertainment'] for r in eng['amenities']['entertainment_buildings']['rows'] if r['BuildingType'] == 'BUILDING_ARENA'),
         f(eng['amenities']['BUILDING_ARENA_RegionalRange']['value']),
         f(eng['amenities']['luxury_amenities']['rows'][0]['Happiness']), f(eng['amenities']['luxury_amenities']['rows'][0]['resources'])))

    w('### 2.5 游戏速度\n')
    rows = []
    for name, sp in e['speeds'].items():
        t = sp['turns']
        rows.append([name.replace('GAMESPEED_', ''), sp['cost_multiplier']] +
                    ['%s（%s）' % (f(t[k]['linear']), f(t[k]['half_table'])) for k in ('K_EGG', 'K_CITY', 'FESTIVAL_COOLDOWN', 'STIM_COOLDOWN', 'STIM_TURNS', 'WAVE_INTERVAL')])
    w(table(['速度', 'CostMultiplier', 'K_EGG', 'K_CITY', 'FESTIVAL_COOLDOWN', 'STIM_COOLDOWN', 'STIM_TURNS', 'WAVE_INTERVAL'], rows))
    w('括号外按 CostMultiplier 线性换算并取整；括号内是 GameSpeed_Durations 里 *_HALF 缩放表对该标准回合数的行（表里没有该回合数则为 —）。\n')

    w('## 3. 龙卵节奏与人口曲线\n')
    w('模型：开局 N_START = %s 人口；全国保底每 K_EGG 回合 1 枚；按城保底每 K_CITY 回合每城 1 枚；溢出宜居度按 R_OVERFLOW 折成孵化进度，满 H_HATCH 得 1 枚；认领龙卵不超过住房。建城回合 %s，每城建成 %s 回合后才计溢出；建新城消耗 1 人口（A_SETTLER_TAX）。\n'
      % (S['N_START'], sc['city_founding_turns'], sc['overflow_min_city_age']))
    base_rows = pop['baseline']
    w(table(['回合', '城数', '普通文明人口（模拟）', '实测值', '采用值'],
            [[c, base_rows[c]['cities'], base_rows[c]['pop_simulated'], base_rows[c]['pop_measured'], base_rows[c]['pop']] for c in cps]))
    names = {'empire_only': '仅全国保底', 'city_only': '仅按城保底', 'overflow_only': '仅溢出转化', 'empire_city': '全国 + 按城', 'all': '全部三项'}
    rows = []
    for k, label in names.items():
        row = [label]
        for c in cps:
            r = pop['schemes'][k][c]
            row.append('%s（%s×）' % (r['pop'], f(r['ratio_to_baseline'])))
        rows.append(row)
    w(table(['方案'] + ['%s 回合 人口（对基线）' % c for c in cps], rows))
    last = pop['schemes']['all'][cps[-1]]
    w('%s 回合全部三项的龙卵来源：开局 %s、全国保底 %s、按城保底 %s、溢出转化 %s；未能认领的闲置龙卵 %s 枚（住房已满）。\n'
      % (cps[-1], last['eggs']['start'], last['eggs']['empire'], last['eggs']['city'], last['eggs']['overflow'], last['idle_eggs']))
    w('### 3.1 极限竞技场的取法\n')
    w(table(['取法'] + ['%s 回合 溢出龙卵' % c for c in cps],
            [[{'none': '无增强', 'supply': '仅供给', 'conversion': '仅转化率', 'both': '两者皆有（采用）'}[m]] +
             [pop['arena_modes'][m][c]['overflow_eggs'] for c in cps] for m in ('none', 'supply', 'conversion', 'both')]))
    w('### 3.2 敏感度（各符号取区间两端，其余取初值；括号为累计龙卵）\n')
    rows = []
    for s in pop['sensitivity']:
        rows.append([s['symbol'], '%s（%s）' % (f(s['value']), '低' if s['end'] == 'low' else '高')] +
                    ['%s（%s）' % (s['pop'][c], s['eggs'][c]) for c in cps])
    w(table(['符号', '取值'] + ['%s 回合 人口（龙卵）' % c for c in cps], rows))
    w('### 3.3 憋蛋（留作成年礼献祭）\n')
    w('把新增龙卵的一部分不认领、留在库里；闲置龙卵（住房已满）同样可献祭。\n')
    rows = [[r['bank_fraction'], r['turn'], r['pop'], r['pop_vs_full_claim'], r['banked_eggs'], r['idle_eggs'], r['sacrificable_eggs'], r['yield_pct']]
            for r in end['sacrifice']]
    w(table(['留存比例', '回合', '人口', '对全部认领', '留存龙卵', '闲置龙卵', '可献祭', '终局加成%'], rows))
    w('封顶需 %s 枚（SACRIFICE_CAP / SACRIFICE_YIELD_PER_EGG）。\n' % f(end['eggs_to_sacrifice_cap']))

    w('## 4. 秘银分部保管金\n')
    w('单分部每回合 = min(CAP_BRANCH, 分档后总和)；总和为各件固定值之和：世界奇观 %s、自然奇观 %s、巨作 %s、遗物 %s、文物 %s；件数按单价从高到低，每 TIER_N = %s 件为一档，档内依次取 100%%、50%%、25%%。安达尔单件 +%s、上限 +%s。\n'
      % (f(S['G_WW']), f(S['G_NW']), f(S['G_GW']), f(S['G_RELIC']), f(S['G_ARTIFACT']), S['TIER_N'], f(S['ANDAR_ITEM_PLUS']), f(S['ANDAR_CAP_PLUS'])))
    rows = [[s['name'], s['items'], s['plain']['raw'], s['plain']['after_tiers'], s['plain']['income'],
             s['andar']['raw'], s['andar']['after_tiers'], s['andar']['income'], s['cap_only_income']] for s in cust['samples']]
    w(table(['目标城', '件数', '直加', '分档后', '收入（上限 %s）' % S['CAP_BRANCH'], '安达尔直加', '安达尔分档后',
             '安达尔收入（上限 %s）' % (S['CAP_BRANCH'] + S['ANDAR_CAP_PLUS']), '仅封顶收入'], rows))
    b = cust['bound']
    w('防套利：收入只由件数和封顶决定，件数翻倍不翻收入；单分部上限 %s（安达尔 %s），总收入 ≤ 上限 × 分部数，分部数 ≤ 秘银宝库数。\n' % (b['per_branch_plain'], b['per_branch_andar']))
    w('分部数按 %s 取（回合, 个）；与普通文明每回合金币（A_BASELINE_CIV 同口径，取 %s）比较，样本城为「%s」：\n' % (sc['custody']['branches_by_turn'], sc['baseline_economy_by_turn']['gpt'], sc['custody']['sample_branch']))
    w(table(['回合', '分部', '基线金币/回合', '收入', '占基线', '安达尔收入', '占基线'],
            [[r['turn'], r['branches'], r['baseline_gpt'], r['income_plain'], r['share_plain'], r['income_andar'], r['share_andar']] for r in cust['timeline']]))
    w('开设分部 C_BRANCH_OPEN = %s 金币，样本城上 %s 回合回本（安达尔 %s 回合）。安达尔放贷：本金 %s 金币、利差 %s%%，一次性利差 %s 金币。\n'
      % (S['C_BRANCH_OPEN'], f(cust['payback']['plain']), f(cust['payback']['andar']), cust['andar_loan']['principal'],
         f(S['ANDAR_INTEREST'] * 100), f(cust['andar_loan']['spread'])))
    rows = [[s['symbol'], '%s（%s）' % (f(s['value']), '低' if s['end'] == 'low' else '高'), s['after_tiers'], s['cap'], s['income'], s['payback']]
            for s in cust['sensitivity']]
    w('「后期文化城」对各符号取区间两端：\n')
    w(table(['符号', '取值', '分档后', '上限', '收入', '回本回合'], rows))

    w('## 5. 近战巨龙与成年礼战力\n')
    w('伤害 = floor((%s + U{0..%s}) × exp(%s × 战力差))，限幅 [%s, %s]；受伤单位每损失 100 点生命战斗力 −%s（A_DAMAGE_FORMULA，P6 核实）。战斗只取决于战力差，各时代基准见下表。\n'
      % (eng['combat']['COMBAT_BASE_DAMAGE']['value'], eng['combat']['COMBAT_MAX_EXTRA_DAMAGE']['value'], f(eng['combat']['COMBAT_POWER_SCALING']['value']),
         eng['combat']['COMBAT_MINIMUM_DAMAGE']['value'], eng['combat']['COMBAT_MAX_HIT_POINTS']['value'], eng['combat']['COMBAT_WOUNDED_DAMAGE_MULTIPLIER']['value']))
    w(table(['时代', '基准近战', '基准战力', '纯血巨龙 +%s' % S['CS_DRAGON_DELTA'], '增效剂 +%s' % S['STIM_CS'], '怪群 +%s' % S['MONSTER_CS_DELTA'], 'Boss +%s' % S['BOSS_CS_DELTA']],
            [[r['era'].replace('ERA_', ''), r['unit'].replace('UNIT_', ''), r['bench'], r['dragon'], r['dragon_stim'], r['monster'], r['boss']] for r in com['eras']]))
    w('### 5.1 单次对战期望（探针 P6 的对照值）\n')
    w(table(['进攻方战力', '防守方战力', '防守方生命', '防守方有效战力', '对防守方伤害均值', '范围', '对进攻方伤害均值'],
            [[r['attacker'], r['defender'], r['defender_hp'], r['defender_effective_cs'], r['to_defender_mean'],
              '%s–%s' % tuple(r['to_defender_range']), r['to_attacker_mean']] for r in com['duels']]))
    w('### 5.2 分波刷怪与 Boss\n')
    wv = com['waves']
    w('每 %s 回合一波，共 %s 波、每波 %s 个，合计 %s 个怪群（最后一波在第 %s 回合刷出）；Boss %s 阶段，每阶段满血 100，合计生命池 %s，每回合回血 %s。\n'
      % (S['WAVE_INTERVAL'], S['WAVE_COUNT'], S['WAVE_SIZE'], wv['total_monsters'], wv['last_spawn_turn'], S['BOSS_PHASES'], wv['boss_hp_pool'], S['BOSS_HEAL']))
    w('龙对 Boss 单次攻击伤害均值 %s（增效剂期间 %s），Boss 反击 %s；每波需 %s 次龙攻击，清怪不积压需约 %s 条龙。\n'
      % (f(wv['boss_net_damage_per_attack']), f(wv['boss_net_damage_per_attack_stim']), f(wv['retaliation_per_attack']),
         f(com['main']['waves_only_attack_budget']['attacks_per_wave']), f(com['main']['waves_only_attack_budget']['dragons_to_keep_pace'])))
    w('龙军模拟（A_BOSS_ARMY）：每条龙每回合攻击一次，生命低于 %s 休整，休整与未攻击者每回合回复 %s；怪群与 Boss 每回合各攻击生命最低的龙一次，双方同时结算；Boss 无时限、不撤退。每组 %s 次、固定随机种子，取胜率 ≥ %s 的最小龙数：\n'
      % (sc['combat']['dragon_ready_hp'], sc['combat']['heal_per_turn'], sc['combat']['trials'], f(sc['combat']['win_probability'])))
    m = com['main']
    w(table(['场景', '最少龙数', '胜率', '胜场中位回合', '平均损失龙数'],
            [['波次 + Boss，有增效剂', m['stim']['dragons'], m['stim']['win_probability'], m['stim']['median_turns'], m['stim']['mean_lost']],
             ['波次 + Boss，无增效剂', m['no_stim']['dragons'], m['no_stim']['win_probability'], m['no_stim']['median_turns'], m['no_stim']['mean_lost']],
             ['仅 Boss，有增效剂', m['boss_only_stim']['dragons'], m['boss_only_stim']['win_probability'], m['boss_only_stim']['median_turns'], m['boss_only_stim']['mean_lost']]]))
    w('战力差对最少龙数的影响（波次 + Boss，有增效剂）：\n')
    w(table(['CS_DRAGON_DELTA', 'BOSS_CS_DELTA', '最少龙数', '胜率', '平均损失龙数'],
            [[g['dragon_delta'], g['boss_delta'], g['result']['dragons'], g['result']['win_probability'], g['result']['mean_lost']] for g in com['grid']]))
    w('### 5.3 增效剂成本\n')
    w('每次注入 STIM_COST_PER_DRAGON = %s × 龙数；持续 %s 回合，冷却 %s 回合（自注入起算）；移动力 +%s。\n' % (S['STIM_COST_PER_DRAGON'], S['STIM_TURNS'], S['STIM_COOLDOWN'], S['STIM_MOVE']))
    w(table(['龙数', '单次成本', '30 回合内次数', '30 回合成本'], [[r['dragons'], r['cost_per_use'], r['uses_in_30_turns'], r['cost_30_turns']] for r in com['stim_cost']]))

    w('## 6. 献祭、赫拉戈尔与恩雅\n')
    w('### 6.1 献祭与太空项目\n')
    sp = end['space']
    w('太空胜利路径四个项目造价合计 %s（官方 Projects）；赫拉戈尔成年礼完成即完成「发射地球卫星」（%s）。样本城每回合生产力 %s，加成 = min(HERAGOR_SPACE_CAP, 献祭龙卵 × HERAGOR_SPACE_PER_EGG)：\n'
      % (sp['total_cost'], sp['launch_skip'], sc['space']['city_production']))
    w(table(['献祭龙卵', '加成%', '生产力', '全部项目回合', '跳过卫星后回合'],
            [[r['eggs'], r['bonus_pct'], r['production'], r['turns_all'], r['turns_after_launch_skip']] for r in sp['rows']]))
    w('官方同类加成：皇家学会 +30、大工程师小/大 +20/+100、航天政策 +15、空间站下/上层 +20/+40（见 engine.space_race.official_modifiers）。\n')
    w('### 6.2 赫拉戈尔的前期科研\n')
    w('每满 %s 人口 +%s%% 科研（取「全部三项」方案的人口）：\n' % (sc['heragor']['pop_step'], f(S['HERAGOR_SCI_PER_POP_STEP'])))
    w(table(['回合', '人口', '加成%', '基线科研', '增量'], [[r['turn'], r['pop'], r['bonus_pct'], r['baseline_science'], r['science_gain']] for r in end['heragor_science']]))
    w('### 6.3 恩雅的溢出旅游\n')
    w('每点溢出宜居度折 ENYA_TOURISM_PER_OVERFLOW = %s 旅游；每城溢出点 = 宜居度供给（竞技场取两者皆有的增强）− 需求 − 欣喜若狂门槛，需求按该方案的平均城人口计：\n' % f(S['ENYA_TOURISM_PER_OVERFLOW']))
    w(table(['回合', '欣喜若狂城', '每城溢出点', '溢出旅游', '基线旅游', '比值'],
            [[r['turn'], r['ecstatic_cities'], r['overflow_points_per_city'], r['enya_overflow_tourism'], r['baseline_tourism'], r['ratio_to_baseline']] for r in end['enya']]))
    eb = end['enya_branch']
    w('ENYA_BRANCH_TOURISM_PCT = %s%%，对照官方开放边界 +%s%%、国际商路 +%s%%（TOURISM_OPEN_BORDERS_BONUS、TOURISM_TRADE_ROUTE_BONUS）：分部效果相当于一项官方加成，两项都不需要。\n'
      % (f(eb['branch_pct']), f(eb['official_open_borders']), f(eb['official_trade_route'])))
    w('### 6.4 神圣祭典与欣喜若狂的压力\n')
    pr = end['pressure']
    w('被动压力按每信徒 %s/回合计（A_PRESSURE_BASE，P5 核实）；10 信徒的城每回合 %s，欣喜若狂 +%s%% 为 %s，翻倍为 %s；官方高棉场景每枚影响力 %s。单次脉冲 FESTIVAL_PULSE = %s，范围 %s 格，同城冷却 %s 回合。\n'
      % (f(sc['pressure_per_follower']), f(pr['passive_per_turn_at_10_followers']), f(S['ECSTATIC_PRESSURE_PCT']),
         f(pr['ecstatic_plus_pct']['+50']), f(pr['ecstatic_plus_pct']['double']), pr['khmer_token'], S['FESTIVAL_PULSE'], S['FESTIVAL_RANGE'], S['FESTIVAL_COOLDOWN']))
    w(table(['信徒数', '欣喜若狂城数', '脉冲相当于被动回合', '全局脉冲/回合', '全局压力/回合'],
            [[r['followers'], r['ecstatic_cities'], r['pulse_in_passive_turns'], r['global_pulses_per_turn'], r['global_pressure_per_turn']] for r in end['festival']]))

    w('## 7. 假设、检查项与探针\n')
    w('### 7.1 假设\n')
    w(table(['编号', '内容', '探针', '状态', '影响'], [[a['id'], a['text'], a['probe'], a['status'], a['affects']] for a in base['assumptions']]))
    w('### 7.2 模型检查项\n')
    rows = []
    for c in checks:
        if c['id'] == 'growth_stop_covers_ecstatic':
            rows.append(['增长停滞覆盖欣喜若狂', '—', 'GROWTH_STOP_PCT = %s，需 ≥ %s' % (f(c['value']), f(c['needed'])), c['ok']])
        elif c['id'] == 'population_ratio_in_band':
            rows.append(['人口对基线比值', c['turn'], '%s×，区间 %s–%s' % (f(c['value']), f(c['low']), f(c['high'])), c['ok']])
        else:
            rows.append(['保管金占基线金币（%s）' % ('安达尔' if c['variant'] == 'andar' else '默认'), c['turn'], '%s%%，上限 %s%%' % (f(c['value'] * 100, 1), f(c['max'] * 100, 1)), c['ok']])
    w(table(['检查项', '回合', '结果', '通过'], rows))
    w('区间与上限取自 baseline 的 `scenario.thresholds`（模型默认），用于标出越界处，不是设计结论。\n')
    w('### 7.3 探针\n')
    w('探针文件在 `tests/probes/`，测试用 mod 在 `tests/probe_harness/`（新 GUID、仅测试、不发布），运行 `python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run <状态> <文件> --timeout N`；输出行 `TSODTL_PROBE <id> k=v ...` 由 `tools/parse_probe_log.py` 从 Lua.log 收进 `docs/probe-results.json`。\n')
    w(table(['探针', '文件', '状态', '内容'], [list(p) for p in PROBES]))
    return '\n'.join(out).rstrip('\n') + '\n'


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--check', action='store_true', help='re-render and compare with docs/balance-analysis.md, exit 1 on a difference')
    args = ap.parse_args()
    base = json.loads((DOCS / 'balance-baseline.json').read_text(encoding='utf-8'))
    res = json.loads((DOCS / 'balance-results.json').read_text(encoding='utf-8'))
    text = render(base, res)
    if args.check:
        if not OUT.is_file() or OUT.read_text(encoding='utf-8') != text:
            print('balance-analysis.md differs from the rendered document; run build_balance_analysis.py without --check')
            return 1
        print('balance-analysis.md matches the rendered document')
        return 0
    OUT.write_text(text, encoding='utf-8')
    print('balance-analysis.md written (%d lines)' % text.count('\n'))
    return 0


if __name__ == '__main__':
    sys.exit(main())
