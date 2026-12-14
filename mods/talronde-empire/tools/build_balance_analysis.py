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

FORMS = ('empire', 'city', 'era', 'combined')
PACKS = [('#71', '生命静滞与龙卵'), ('#72', '秘银宝库、竞技场、分部'), ('#73', '龙形态单位与增效剂'), ('#74', '成年礼'),
         ('#75', '安达尔'), ('#76', '赫拉戈尔'), ('#77', '恩雅'), ('#78', '神圣祭典与信条')]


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


def pct(v, nd=0):
    return '—' if v is None else ('%.' + str(nd) + 'f%%') % (v * 100)


def ok(v):
    return '达成' if v else '未达成'


def table(head, rows):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '|'.join('---' for _ in head) + '|']
    out += ['| ' + ' | '.join(f(c) for c in row) + ' |' for row in rows]
    return '\n'.join(out) + '\n'


def score_range(lo, hi):
    if lo is None:
        return '≤ %s' % f(hi)
    if hi is None:
        return '≥ %s' % f(lo)
    return '%s 至 %s' % (f(lo), f(hi))


def side(label):
    return '低' if label == 'low' else '高'


def render(base, res):
    S = {k: v['value'] for k, v in base['symbols'].items()}
    sc = base['scenario']
    eng = base['engine']
    ext = base['engine_ext']
    cps = [str(c) for c in sc['checkpoints']]
    band = [str(c) for c in sc['band_turns']]
    ev = res['evidence']
    food = res['food']
    pop = res['population']
    cust = res['custody']
    com = res['combat']
    end = res['endgame']
    checks = res['checks']
    fg = eng['food_growth']
    th = sc['thresholds']
    ff = sc['floor_forms']
    chosen = pop['chosen']
    cp = ff[chosen]['params']
    forms = pop['forms']
    label = {k: ff[k]['label'] for k in FORMS}
    happy = eng['amenities']['Happinesses']['rows']
    ecstatic_pct = next(r['GrowthModifier'] for r in happy if r['HappinessType'] == 'HAPPINESS_ECSTATIC')
    tl = {r['turn']: r for r in cust['timeline']}
    pr = end['pressure']
    out = []
    w = out.append

    w('# 塔尔隆德 · 数值模型与引擎核实\n')
    w('本文由 `tools/build_balance_analysis.py` 从 [balance-baseline.json](balance-baseline.json) 与 [balance-results.json](balance-results.json) 生成，不手改。模型在 `tools/balance_model.py`。符号含义见 [master-plan.md](master-plan.md) §3.2。\n')

    # ------------------------------------------------------------------ 0
    w('## 0. 复算与口径\n')
    w('```\nsource ~/.civ6env\npython3 tools/extract_engine_params.py   # DebugGameplay.sqlite -> balance-baseline.json 的 engine 节\npython3 tools/extract_engine_ext.py      # 增长修正与干旱事件 -> engine_ext 节\npython3 tools/balance_model.py           # baseline + research -> balance-results.json\npython3 tools/build_balance_analysis.py  # 两份 JSON -> 本文\n```\n')
    w('四个脚本都带 `--check`：重算后与入库文件比较，不一致返回 1。`engine` 节只含官方行（%d 个 GlobalParameters 与官方 XML 逐项相同，差异 %d 项）。\n'
      % (eng['meta']['cross_check']['globalparameters_checked_against_official_xml'], len(eng['meta']['cross_check']['mismatches'])))
    w('**数据来源**\n')
    w(table(['文件', '内容'], [
        ['research/probe-results.json', '探针 P0–P6 的日志摘录（runs）与结论（conclusions）；游戏版本 1.0.12.74，风云变幻规则集，标准速度'],
        ['research/baseline-180.tsv', '5 个 AI 在第 1/23/41/60/81/100/120/140/160/180 回合的逐玩家逐项读数'],
        ['research/baseline-snapshot.json', '第 81/120/180 回合存档快照：每玩家每城的人口、宜居度、奇观、巨作、旅游与玩家级产出'],
        ['balance-baseline.json', '符号表（取值、区间、依据、所属实现包）、情景假设、`engine` 与 `engine_ext`（官方数据库行）']]))
    w('**口径**\n')
    w('- 对局：神级难度、标准速度、大陆（Pangaea）、小地图；基线是 %d 个 AI 的实测中位数，观察席（玩家 0）不计入。' % pop['baseline']['ai_players'])
    w('- 检查点：第 %s 回合。Dylan 要求的 40/80/120/180 回合对应实测的第 41/81/120/180 回合，其余实测回合一并入带。' % '、'.join(cps))
    w('- 回合数一律是标准速度回合，其他速度的换算见 §2.6。')
    w('- 金币基线取 `GetGoldYield` 毛收入中位数；扣除维护后的净额中位数在第 81/120/180 回合只有 %s/%s/%s，不适合当比例分母。'
      % tuple(f(pop['baseline']['snapshot'][t]['gold_net']['median']) for t in ('81', '120', '180')))
    w('- 塔尔隆德的建城回合取 %s，使每个检查点的城数%s AI 城数中位数。' % (sc['city_founding_turns'], '等于' if all(pop['baseline']['city_count_match'].values()) else '不全等于'))
    w('- 保管金、战斗、献祭、旅游一律用固定值，不含乘积倍率。')
    w('- 取值类别：**实测**（探针或官方库直接读到）、**本文求得**（本模型在目标带内求解）、**任务种子**（卡片或 master-plan 给定、本模型检验后保留）、**模型默认**（缺实测、为跑通模型自选，由实现包复测）。\n')
    w('**情景假设**\n')
    w(table(['编号', '假设', '状态', '证据或复测'], [[a['id'], a['text'], a['status'], a['evidence']] for a in base['assumptions']]))

    # ------------------------------------------------------------------ 1
    w('## 1. 引擎公式与证据\n')
    w('### 1.1 公式\n')
    w(table(['编号', '公式', '证据'], [
        ['F1', '长到下一人口所需食物 = floor(15 + 8 (n−1) + (n−1)^1.5)；官方 CITY_GROWTH_THRESHOLD = %s、MULTIPLIER = %s、EXPONENT = %s' % (
            f(fg['CITY_GROWTH_THRESHOLD']['value']), f(fg['CITY_GROWTH_MULTIPLIER']['value']), f(fg['CITY_GROWTH_EXPONENT']['value'])), 'E1'],
        ['F2', '每人口消耗 %s 食物（CITY_FOOD_CONSUMPTION_PER_POPULATION），没有额外系数；余粮 = 食物产出 − 消耗' % f(fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']), 'E2'],
        ['F3', '饥荒：存粮 + 余粮 < 0 的那一回合人口 −1，新存粮 = threshold(新人口) + 余粮；存粮 S、余粮 s（< 0）时，首次掉人口在约 ⌊S / \\|s\\|⌋ + 1 回合后', 'E3'],
        ['F4', '增长修正逐层相加：总修正 = 住房档 × max(0, 1 + 宜居度% + 其他%)，对正余粮生效、不缩放负余粮；挂上后过一回合才生效', 'E5'],
        ['F5', '住房档：余量 ≥ 2 取 1；余量 1 取 0.5；余量 0 至 −4 取 0.25；余量 ≤ −5 取 0', 'E4'],
        ['F6', '需求宜居度 = ⌈人口 / 2⌉；心情按「供给 − 需求」分档：≥ 5 欣喜若狂，3–4 快乐，0–2 平静，−1..−2 不满，−3..−4 不悦，−5..−6 动荡，≤ −7 暴动', 'E6'],
        ['F7', '近战伤害 ≈ ⌊30 exp(0.04 Δ)⌋，Δ 为战力差；负伤方每少 100 血战力 −10；SimulateAttackVersus 无随机', 'E7'],
        ['F8', 'AddReligiousPressure(8, 宗教, x, 玩家) 把 x 直接加到该城对该宗教的压力；第 120 回合中型城的自然流入约 +%s/回合；每个信徒每回合输出 %s；战斗胜利一次 %s（%s 格内）；压力修正只放大源城自己的输出' % (
            f(pr['natural_per_turn']), f(pr['per_follower']), f(pr['combat_victory']), f(pr['combat_victory_range'])), 'P5'],
    ]))
    w('### 1.2 模型对实机读数的核对\n')
    w(table(['编号', '核对项', '读数条数', '吻合', '最大绝对误差', '说明'],
            [[r['id'], r['title'], r['n'], r['ok'], r['max_abs_err'], r['detail']] for r in ev['rows']]))
    w('E5 的误差来自增长修正按 1/64 取整；E7 未吻合的条目全部只差 1 点伤害，模拟里保留随机项（%s + U{0..%s}）作保守情形，并给平均伤害变体。\n'
      % (f(eng['combat']['COMBAT_BASE_DAMAGE']['value']), f(eng['combat']['COMBAT_MAX_EXTRA_DAMAGE']['value'])))
    w('**增长阈值（E1）**\n')
    w(table(['人口', '实测阈值', '模型阈值'], [[r['pop'], r['measured'], r['model']] for r in ev['tables']['thresholds']]))
    w('**饥荒存粮重置（E3）**\n')
    w(table(['人口（前 → 后）', '掉人口前存粮', '掉人口前余粮', '实测新存粮', '模型新存粮'],
            [['%s → %s' % (r['pop_from'], r['pop_to']), r['stock_before'], r['surplus_before'], r['stock_after'], r['predicted']] for r in ev['tables']['starvation']]))
    w('**需求宜居度与心情（E6）**\n')
    w(table(['人口', '实测需求', '模型需求', '供给', '实测心情', '模型心情'],
            [[r['pop'], r['needed'], r['model_needed'], r['amenities'], r['mood'], r['model_mood']] for r in ev['tables']['amenity']]))
    w('**心情的增长修正（官方 Happinesses）**\n')
    w(table(['心情', '分数区间', '增长修正%', '非食物产出修正%'],
            [[r['HappinessType'].replace('HAPPINESS_', ''), score_range(r['MinimumAmenityScore'], r['MaximumAmenityScore']),
              r['GrowthModifier'], r['NonFoodYieldModifier']] for r in happy]))
    w('**伤害读数（E7）**\n')
    w(table(['用例', '防守方血量', '战力差', '实测打防守方', '模型', '实测打攻击方', '模型'],
            [[r['case'], r['hp'], r['delta'], r['measured_to_defender'], r['model_to_defender'], r['measured_to_attacker'], r['model_to_attacker']]
             for r in com['duels']]))

    # ------------------------------------------------------------------ 2
    w('## 2. 食物与饥荒\n')
    w('### 2.1 结论与证据\n')
    w(table(['结论', '官方数据库', '实机读数'], [
        ['每人口耗 2 粮，无额外系数', 'CITY_FOOD_CONSUMPTION_PER_POPULATION = %s' % f(fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']), 'E2：%s/%s 条吻合' % (ev['rows'][1]['ok'], ev['rows'][1]['n'])],
        ['增长门槛 15、24、33、44、55、66、77、89、101、114（1–10 人口）', 'CITY_GROWTH_THRESHOLD/MULTIPLIER/EXPONENT = %s/%s/%s' % (
            f(fg['CITY_GROWTH_THRESHOLD']['value']), f(fg['CITY_GROWTH_MULTIPLIER']['value']), f(fg['CITY_GROWTH_EXPONENT']['value'])), 'E1：%s/%s 条吻合' % (ev['rows'][0]['ok'], ev['rows'][0]['n'])],
        ['饥荒：存粮耗尽且余粮为负，下一回合人口 −1，存粮重置为新人口门槛加余粮', '引擎逻辑，库内无对应参数', 'E3；P3 人口 12、存粮 22 逐回合 22、15、8、2 后掉到 11，存粮 120'],
        ['人口只因负食物下降；住房与宜居度超额都不减人口', '—', 'P3：人口 14、住房 4、动荡，补粮后连续 7 回合不掉，存读档后仍在'],
        ['每人口 +2 粮（FOOD_PER_POP）让余粮与人口无关', 'CITY_FOOD_CONSUMPTION_PER_POPULATION = %s' % f(fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']), 'E8'],
        ['增长修正相加，欣喜若狂 +%s 加停长 −100 约为 0.2，不是 0' % f(ecstatic_pct), 'Happinesses.GrowthModifier：欣喜若狂 +%s' % f(ecstatic_pct), 'E5；P2：0.1992'],
        ['住房档 0.5 / 0.25 / 0', 'CITY_HOUSING_LEFT_50PCT/25PCT/ZERO_GROWTH = %s/%s/%s' % (
            f(fg['CITY_HOUSING_LEFT_50PCT_GROWTH']['value']), f(fg['CITY_HOUSING_LEFT_25PCT_GROWTH']['value']), f(fg['CITY_HOUSING_LEFT_ZERO_GROWTH']['value'])), 'E4：%s/%s 条吻合' % (ev['rows'][3]['ok'], ev['rows'][3]['n'])],
        ['饥荒时每回合忠诚度 %s' % f(food['starvation_loyalty']), 'IDENTITY_PER_TURN_FROM_STARVATION = %s' % f(food['starvation_loyalty']), 'E9（同人口的一对读数）']]))
    if ev['tables']['loyalty']:
        lo = ev['tables']['loyalty'][0]
        w('E9 的一对读数来自 P1（人口 %s，余粮 %s，每回合忠诚度 %s）与 P3（人口 %s，余粮 %s，每回合忠诚度 %s），差 %s，与官方参数一致；conclusions 的 P1_starvation 条目写「负食物不改变每回合忠诚度」，与这对读数不一致。两条读数来自不同对局，混有人口以外的差别，实现包按官方参数估计，列入 §7 的 T4 复测。\n'
          % (lo['pop'], lo['negative_surplus'], lo['negative'], lo['pop'], lo['nonnegative_surplus'], lo['nonnegative'], lo['diff']))

    w('### 2.2 自然增长停滞\n')
    mods = food['growth_modifiers']
    w('官方库里所有加城市增长的修正（`engine_ext.growth_modifiers`）：\n')
    w(table(['ModifierId', '增长修正%'], [[k, v] for k, v in sorted(mods.items(), key=lambda kv: -kv[1])]))
    w('正修正合计 %s%%，加欣喜若狂的 +%s%%，最坏情形多层相加为 +%s%%；总修正归零需要 GROWTH_STOP_PCT ≥ 100 + %s = %s。WC_RES_CITY_GROWTH_PENALTY 是 −20%% 的负修正，不计入。\n'
      % (f(food['worst_extra_pct'] - ecstatic_pct), f(ecstatic_pct), f(food['worst_extra_pct']), f(food['worst_extra_pct']), f(food['stop_pct_needed'])))
    state = {'HAPPY': '快乐', 'ECSTATIC': '欣喜若狂', 'ECSTATIC + HG + WC': '欣喜若狂 + 空中花园 + 世界议会增长决议', 'worst case': '最坏叠加'}
    w(table(['GROWTH_STOP_PCT', '状态', '修正合计%', '总修正', '余粮 4 时 6 人口长到下一人口的回合数'],
            [[r['stop_pct'], state[r['state']], r['extra_pct'], r['overall'], '不增长' if r['turns_to_grow_pop6'] is None else r['turns_to_grow_pop6']] for r in food['stop_rows']]))
    w('**方案 a（推荐，默认）**：数据层给所有塔尔隆德城挂 −GROWTH_STOP_PCT 的增长修正，取 %s。取 100 时欣喜若狂城市仍有约 0.2 的总修正（P2 实测 0.1992），取 120 只盖住欣喜若狂、不盖住叠加来源；取 %s 及以上时表中每个状态的总修正都是 0。叠加后的实际读数由 T1 复测。\n' % (
        f(S['GROWTH_STOP_PCT']), f(food['stop_pct_needed'])))
    w('**方案 b（备选）**：Gameplay Lua 每回合把余粮钳到 0。不依赖修正数值，但需要逐城每回合写属性，城内显示的余粮与钳制不同步；仅在方案 a 复测仍有残余增长时启用。\n')
    w('认领龙卵是增人口的唯一正向来源；自然增长停掉后，人口曲线只由 §3 的龙卵节奏决定。\n')

    w('### 2.3 雪地城与 FOOD_PER_POP\n')
    w('市中心食物至少 %s（YIELD_FOOD_CITY_TERRAIN_REPLACE）；雪地地块无食物产出。无补给时人口 2 起余粮为负，之后每多 1 人口再 −%s；挂 FOOD_PER_POP = %s 后余粮恒为市中心食物 %s，任意人口都不饿死。\n'
      % (f(food['center_food']), f(fg['CITY_FOOD_CONSUMPTION_PER_POPULATION']['value']), f(S['FOOD_PER_POP']), f(food['center_food'])))
    w(table(['人口', '无补给余粮', '补 FOOD_PER_POP 后余粮'], [[r['pop'], r['bare_surplus'], r['with_offset_surplus']] for r in food['snow_city'][:12]]))
    w('无补给的雪地城从人口 8 或 12 出发的逐次掉人口（存粮从 0 起）：\n')
    w(table(['起始人口', '掉人口的回合与新人口'],
            [[b['pop'], '；'.join('第 %s 回合 → %s（存粮 %s）' % (d['turn'], d['pop'], d['stock']) for d in b['drops'])] for b in food['bare_chain']]))
    w('「合理范围内已投放人口绝不因雪地缺粮饿死」由 FOOD_PER_POP 的覆盖范围保证：只要被覆盖的人口数不小于城内人口，余粮不小于市中心食物。覆盖上限与超出后的处理见 §2.4。\n')

    w('### 2.4 超出覆盖上限后的自然回落（备选机制）\n')
    w('认领不受住房限制，宜居度不足的惩罚是兜底。若方案 a 复测后人口仍需要回落，机制是：FOOD_PER_POP 只对前 cap 个人口生效（cap = 住房 + POP_OVER_HOUSING，POP_OVER_HOUSING = %s），超出的人口按 2 粮消耗：余粮 = F − 2 × max(0, n − cap)，F 为市中心加地块食物。余粮为负时按 F3 掉人口，直到余粮回到 0 以上。整体撤掉补粮会让城市整体崩溃，所以只撤超出部分。\n' % f(S['POP_OVER_HOUSING']))
    w('首次掉人口的回合数 X 是存粮 S 与缺口 d = 2n − 2·cap − F 的函数：X = ⌊S / d⌋ + 1（探针存粮 0 时下一回合就掉，吻合 +1）。下表按无补给计缺口（cap = 0）读 X 对存粮的依赖；cap 大于 0 时缺口按式子缩小，X 按同式重算。\n')
    w(table(['人口 n', '无补给缺口（F = %s）' % f(food['center_food']), '存粮占阈值', '存粮', '首次掉人口回合 X'],
            [[r['pop'], r['deficit_bare'], pct(r['stock_fraction']), r['stock'], r['first_drop_turn']] for r in food['first_drop']]))
    w('从存粮 0 起，cap 与超出人数对应的掉人口序列（F = %s）：\n' % f(food['center_food']))
    w(table(['cap', '人口', '缺口 d', '掉人口序列（回合 → 新人口，存粮）', '稳定在', '稳定用时'],
            [[r['cap'], r['pop'], r['deficit'], '；'.join('%s → %s（%s）' % (d['turn'], d['pop'], d['stock']) for d in r['drops']) or '不掉', r['settles_at'], r['turns_to_settle']] for r in food['chains']]))
    w('第二次掉人口相隔的回合数（存粮重置为 threshold(n−1) 加余粮后，按新缺口算）：\n')
    w(table(['cap', '超出人数', '缺口 d', '第二次掉人口相隔回合'], [[r['cap'], r['over'], r['deficit'], r['x_second']] for r in food['cap_x']]))
    w('超出 cap 的人口按每次约「阈值 / 缺口」回合回落一人，缺口 ≤ 0 时不再回落，所以 cap 是自然回落的起点，不是硬上限。POP_OVER_HOUSING 对 §3 的人口曲线没有影响（校准结果里闲置龙卵恒为 %s）。\n' % f(max(forms[k]['idle_180'] for k in FORMS)))

    w('### 2.5 边角情形\n')
    edge = {r['case']: r for r in food['edge']}
    dr = ext['drought']['events']['RANDOM_EVENT_DROUGHT_EXTREME']
    terr = '、'.join(t.replace('TERRAIN_', '') for t in dr['terrains'])
    w(table(['情形', '处理', '数值', '证据'], [
        ['无粮雪地城', '补 FOOD_PER_POP 覆盖全部人口', '余粮 = 市中心 %s；人口 12、cap 8 的城从存粮 0 起掉 %s 次后稳定在 %s' % (
            f(edge['snow']['food_before']), edge['snow']['drops_before'], edge['snow']['settles_before']), 'E8；P3；§2.3'],
        ['占领的肥沃城', '占领即挂数据层修正；食物高，覆盖外的人口也不掉', '食物 %s，人口 12、cap 8 时余粮 %s，%s 次掉人口' % (
            f(edge['captured']['food_before']), f(edge['captured']['food_before'] - 8), edge['captured']['drops_before']), 'F3'],
        ['易手（城的归属变化）', '修正挂在玩家作用域：城易手后随新主人的作用域生效或失效，失去的城不再计入', '占领所得按上一行计', 'P3：玩家作用域修正存读档后保持'],
        ['干旱', '只影响 %s，劫掠 %d 种改良设施；雪地与苔原不受影响。覆盖范围内的人口余粮仍不小于市中心食物' % (terr, len(dr['pillaged_improvements'])),
         '肥沃城的地块食物全部丢失：食物 %s → %s，人口 12、cap 8 的城掉 %s 次后稳定在 %s' % (
             f(edge['drought']['food_before']), f(edge['drought']['food_after']), edge['drought']['drops_after'], edge['drought']['settles_after']), 'engine_ext.drought'],
        ['超住房', '补粮后人口不因住房而掉；住房只影响自然增长，自然增长已被停掉', '无', 'P3'],
        ['商路或城邦的额外食物', '额外食物直接加在余粮上，缺口缩小', '雪地城加 3 食物：人口 12、cap 8 掉 %s 次后稳定在 %s（无额外食物稳定在 %s）' % (
            edge['trade']['drops_before'], edge['trade']['settles_before'], edge['snow']['settles_before']), 'F2'],
        ['围城', '被占或被劫的地块不产食物，同干旱的极端情形；覆盖范围内余粮不小于市中心食物', '同干旱行', 'F2；§2.4'],
    ]))

    w('### 2.6 游戏速度\n')
    rows = []
    for name, sp in res['speeds'].items():
        t = sp['turns']
        rows.append([name.replace('GAMESPEED_', ''), sp['cost_multiplier']] +
                    ['%s（%s）' % (f(t[k]['linear']), f(t[k]['half_table'])) for k in ('K_EGG', 'K_CITY', 'FESTIVAL_COOLDOWN', 'STIM_COOLDOWN', 'STIM_TURNS', 'WAVE_INTERVAL')])
    w(table(['速度', 'CostMultiplier', 'K_EGG', 'K_CITY', 'FESTIVAL_COOLDOWN', 'STIM_COOLDOWN', 'STIM_TURNS', 'WAVE_INTERVAL'], rows))
    w('括号外按 CostMultiplier 线性换算并取整；括号内是 GameSpeed_Durations 的 *_HALF 缩放表里该标准回合数对应的行（表里没有该回合数则为 —）。\n')

    # ------------------------------------------------------------------ 3
    w('## 3. 龙卵孵化与人口曲线\n')
    w('### 3.1 基线\n')
    brow = pop['baseline']['rows']
    w(table(['回合', '城数', '人口中位数', '最小–最大', '科研中位数', '文化中位数'],
            [[c, brow[c]['cities'], brow[c]['pop_median'], '%s–%s' % (brow[c]['pop_min'], brow[c]['pop_max']), brow[c]['science_median'], brow[c]['culture_median']] for c in cps]))
    w('基线是 %d 个 AI 的实测中位数，不含模拟值。\n' % pop['baseline']['ai_players'])
    w('### 3.2 模型\n')
    w('- 开局 N_START = %s 人口、N_START_EGGS 枚库存龙卵；新城建成消耗 %s 人口（官方 PopulationCost），由人口最多的城让出。' % (f(S['N_START']), f(food['settler_population_cost'])))
    w('- 保底：全国每 K_EGG 回合 1 枚（兜底）；按城每城每「K_CITY + 时代序号 × K_ERA_STEP」回合 1 枚，时代序号在第 %s 回合换档（换档回合是模型默认，实现包取玩家当前时代）。' % '、'.join(str(t) for t in ff['era_turns'][1:]))
    w('- 溢出：城龄满 %s 回合后，溢出点 = max(0, 宜居度供给 + 竞技场增益 − 需求 − %s)，每回合折成 R_OVERFLOW × 转化率的孵化进度，满 H_HATCH 得 1 枚。' % (f(sc['overflow_min_city_age']), f(sc['ecstatic_min_score'])))
    w('- 认领：每枚龙卵给人口最少的城加 1 人口，不受住房限制；闲置龙卵只在所有城都到 cap 时出现。')
    w('- 宜居度供给（点/城）按第 %s 回合取 %s，线性插值。AI 城的实测中位数是第 81/120/180 回合 %s/%s/%s 点，与需求持平；塔尔隆德以娱乐为主，参考打法的供给高于此。这是模型里缺实测的核心假设（A3），§3.6 给敏感度，T5 复测。\n'
      % ('/'.join(str(t) for t, _ in sc['amenity_supply_by_turn']), '/'.join(f(v) for _, v in sc['amenity_supply_by_turn']),
         f(pop['baseline']['snapshot']['81']['amenities_per_city_median']), f(pop['baseline']['snapshot']['120']['amenities_per_city_median']),
         f(pop['baseline']['snapshot']['180']['amenities_per_city_median'])))

    w('### 3.3 三种保底形式与组合\n')
    w('每种形式各自校准到能达到的最接近 %s–%s 倍基线的结果，下表是各形式的最优参数与表现：\n' % (f(pop['band'][0]), f(pop['band'][1])))
    rows = []
    for k in FORMS:
        fm = forms[k]
        p = fm['params']
        rs = [fm['rows'][c]['ratio'] for c in cps]
        rows.append([label[k], 'K_EGG %s，K_CITY %s，K_ERA_STEP %s，N_START_EGGS %s' % (
            p['K_EGG'] if k in ('empire', 'combined') else '—', p['K_CITY'] if k != 'empire' else '—', p['K_ERA_STEP'] if k in ('era', 'combined') else '—', p['N_START_EGGS']),
            ok(fm['in_band']), '%s – %s' % (f(min(rs)), f(max(rs))), fm['floor_eggs_180'], fm['overflow_eggs_180']])
    w(table(['形式', '参数', '九个检查点全部入带', '倍数最低 – 最高', '第 180 回合保底龙卵', '第 180 回合溢出龙卵'], rows))
    w('各形式每个检查点的人口与对基线倍数（含溢出）：\n')
    w(table(['形式'] + ['第 %s 回合' % c for c in cps],
            [[label[k]] + ['%s（%s×）' % (forms[k]['rows'][c]['pop'], f(forms[k]['rows'][c]['ratio'])) for c in cps] for k in FORMS]))
    w('只算保底（不含溢出）的倍数：\n')
    w(table(['形式'] + ['第 %s 回合' % c for c in cps], [[label[k]] + [f(forms[k]['rows'][c]['floor_only_ratio']) + '×' for c in cps] for k in FORMS]))
    inb = [label[k] for k in FORMS if forms[k]['in_band']]
    out_b = [label[k] for k in FORMS if not forms[k]['in_band']]
    w('入带的形式：%s。未入带的形式：%s。推荐形式：**%s**，K_EGG = %s、K_CITY = %s、K_ERA_STEP = %s、N_START_EGGS = %s；它保留 K_EGG 兜底、K_CITY 按城保底、溢出转化三种机制。\n'
      % ('；'.join(inb) or '无', '；'.join(out_b) or '无', label[chosen], f(cp['K_EGG']), f(cp['K_CITY']), f(cp['K_ERA_STEP']), f(cp['N_START_EGGS'])))
    w('**推荐形式的各项来源（累计龙卵）**\n')
    w(table(['回合', '城数', '人口', '对基线', '开局库存', '全国保底', '按城保底', '溢出转化', '闲置'],
            [[c, forms[chosen]['rows'][c]['cities'], forms[chosen]['rows'][c]['pop'], f(forms[chosen]['rows'][c]['ratio']) + '×', forms[chosen]['rows'][c]['eggs']['start'],
              forms[chosen]['rows'][c]['eggs']['empire'], forms[chosen]['rows'][c]['eggs']['city'], forms[chosen]['rows'][c]['eggs']['overflow'],
              forms[chosen]['rows'][c]['idle_eggs']] for c in cps]))

    w('### 3.4 开局额外龙卵 N_START_EGGS\n')
    w('推荐形式下，N_START_EGGS 从 0 取到 8 的人口倍数：\n')
    w(table(['N_START_EGGS'] + ['第 %s 回合' % c for c in cps], [[r['start_eggs']] + [f(r['ratios'][c]) + '×' for c in cps] for r in forms[chosen]['start_eggs_sweep']]))
    w('每多 1 枚库存龙卵，早期人口多 1；到后期被溢出与保底的叠加吸收。第 %s 回合及以前全部不低于 %s 倍的最小取值是 %s；推荐取 %s。\n'
      % (f(ff['early_turns_max']), f(pop['band'][0]), f(forms[chosen]['start_eggs_needed_early']), f(cp['N_START_EGGS'])))
    w('城数敏感（只改建城回合，其余不变）：\n')
    w(table(['形式', '少城（前 5 城）', '参考（%s 城）' % len(sc['city_founding_turns']), '多城（%s 城）' % len(ff['city_turns_wide'])],
            [[label[k]] + ['%s 城，%s（%s×）' % (forms[k]['wide'][l]['cities_180'], forms[k]['wide'][l]['pop_180'], f(forms[k]['wide'][l]['ratio_180'])) for l in ('tall', 'reference', 'wide')] for k in FORMS]))
    wd = forms[chosen]['wide']
    w('按城保底随城数线性增长，全国保底与城数无关。人口带只在城数等于 AI 中位数时成立：推荐形式少城时第 180 回合为 %s×，多城时为 %s×；实现包记录实际城数，再按 T5 重标。\n'
      % (f(wd['tall']['ratio_180']), f(wd['wide']['ratio_180'])))

    w('### 3.5 溢出转化与极限竞技场半径\n')
    col = next(r for r in eng['amenities']['entertainment_buildings']['rows'] if r['BuildingType'] == 'BUILDING_COLOSSEUM')
    w('官方竞技场 RegionalRange = %s，只覆盖本城；Colosseum 的先例是 Entertainment %s、RegionalRange %s。极限竞技场的覆盖半径 R_ARENA 进入溢出模型：覆盖概率 = 1 − (1 − h)^(1 + k)，h 为拥有竞技场的城占比，k = min(城数 − 1, 3R(R+1) / %s)，3R(R+1) 是半径 R 内的格数，%s 是每城占格。\n'
      % (f(eng['amenities']['BUILDING_ARENA_RegionalRange']['value']), f(col['Entertainment']), f(col['RegionalRange']), f(sc['arena']['tiles_per_city']), f(sc['arena']['tiles_per_city'])))
    w(table(['半径 R_ARENA', '第 120 回合覆盖', '第 180 回合覆盖', '第 180 回合溢出龙卵', '第 180 回合人口', '对基线'],
            [[r['radius'], pct(r['cover_120']), pct(r['cover_180']), r['overflow_eggs_180'], r['pop_180'], f(r['ratio_180']) + '×'] for r in pop['radius']]))
    w('覆盖概率表（竞技场所在城占 30%）：\n')
    w(table(['城数', '半径', '覆盖'], [[r['cities'], r['radius'], pct(r['cover'])] for r in pop['cover']]))
    w('取法对比（累计溢出龙卵）：竞技场的增益可作用于宜居度供给、转化率，或两者：\n')
    names = {'none': '无增强', 'supply': '只增强供给', 'conversion': '只增强转化率', 'both': '两者皆有（采用）'}
    w(table(['取法'] + ['第 %s 回合' % c for c in cps], [[names[m]] + [pop['arena_modes'][m][c]['overflow_eggs'] for c in cps] for m in ('none', 'supply', 'conversion', 'both')]))
    w('R_ARENA 推荐取 %s（Colosseum 的先例），第 180 回合覆盖 %s；半径取 0 即官方竞技场，只覆盖本城。RegionalRange 对宜居度类效果是否生效由 T6 验证。\n'
      % (f(S['R_ARENA']), pct(next(r['cover_180'] for r in pop['radius'] if r['radius'] == S['R_ARENA']))))

    w('### 3.6 敏感度\n')
    w('各符号取区间两端、其余取推荐值（推荐形式）：\n')
    w(table(['符号', '端点', '取值'] + ['第 %s 回合' % c for c in band],
            [[r['symbol'], side(r['end']), r['value']] + [f(r['ratios'][c]) + '×' for c in band] for r in pop['sensitivity']]))
    w('宜居度供给整体平移（点/城）：\n')
    w(table(['平移'] + ['第 %s 回合' % c for c in band] + ['第 180 回合溢出龙卵'],
            [[r['shift']] + [f(r['ratios'][c]) + '×' for c in band] + [r['overflow_eggs_180']] for r in pop['supply_sensitivity']]))
    sup = {r['shift']: r for r in pop['supply_sensitivity']}
    w('第 180 回合的新增人口主要来自溢出龙卵，所以人口带对宜居度供给双向敏感：供给 −2 点时 %s×，+2 点时 %s×。实现包用 T5 的实测供给重标 H_HATCH 或 R_OVERFLOW。\n'
      % (f(sup[-2]['ratios']['180']), f(sup[2]['ratios']['180'])))

    w('### 3.7 库存龙卵的存留\n')
    w('成年礼的献祭只能用库存龙卵（§5.5）。若玩家把一部分新龙卵存下不认领，人口会相应落后：\n')
    w(table(['存留比例', '回合', '人口', '存下龙卵', '相对全部认领的人口'],
            [[pct(r['bank_fraction']), r['turn'], r['pop'], r['banked_eggs'], f(r['pop_vs_full_claim'])] for r in pop['bank']]))

    # ------------------------------------------------------------------ 4
    w('## 4. 秘银保管金\n')
    w('### 4.1 规则\n')
    w('- 每分部每回合收入 = min(上限, 分档合计)；分档合计：件按单件值从大到小排序，每 TIER_N = %s 件为一档，权重 1 / 0.5 / 0.25（第三档及以后 0.25）。' % f(S['TIER_N']))
    w('- 单件固定值：世界奇观 G_WW = %s，自然奇观 G_NW = %s，巨作 G_GW = %s，遗物 G_RELIC = %s，文物 G_ARTIFACT = %s；单分部上限 CAP_BRANCH = %s。全部是固定值，不含乘积倍率。'
      % (f(S['G_WW']), f(S['G_NW']), f(S['G_GW']), f(S['G_RELIC']), f(S['G_ARTIFACT']), f(S['CAP_BRANCH'])))
    w('- 安达尔：单件 +ANDAR_ITEM_PLUS = %s，单分部上限 +ANDAR_CAP_PLUS = %s。' % (f(S['ANDAR_ITEM_PLUS']), f(S['ANDAR_CAP_PLUS'])))
    w('- 分部数由份额限制，按「每外国城限 1 家」计；§4.3 给每个检查点允许的最大分部数。\n')
    w('**边际收入（巨作逐件加入，单城）**\n')
    w(table(['件数', '本件增量', '收入', '安达尔增量', '安达尔收入'], [[r['items'], r['gain'], r['income'], r['gain_andar'], r['income_andar']] for r in cust['marginal']]))
    w('### 4.2 样本城\n')
    rows = []
    for s in cust['samples']:
        d = s['detail']
        rows.append([s['name'], s['items'], '%s/%s/%s/%s/%s' % (d['ww'], d['nw'], d['gw'], d['relic'], d['artifact']),
                     s['plain']['raw'], s['plain']['after_tiers'], s['plain']['income'], s['andar']['income'], f(s['andar_ratio']) + '×' if s['andar_ratio'] else '—',
                     f(s['payback_plain']), f(s['payback_andar'])])
    w(table(['样本', '件数', '世奇/自然/巨作/遗物/文物', '原始合计', '分档后', '收入', '安达尔收入', '安达尔倍数', '回本回合', '安达尔回本'], rows))
    w('AI 实测最富城取自存档快照；设计堆叠城是手造的极端样本。回本回合 = C_BRANCH_OPEN（%s 金币）/ 每回合收入。\n' % f(S['C_BRANCH_OPEN']))
    w('### 4.3 占 AI 金币的份额与分部数上限\n')
    w(table(['回合', '分部数', 'AI 毛收入中位数/最小/最大', '封顶总收入', '占中位数', '安达尔封顶总收入', '占中位数', '占最小', '份额上限'],
            [[r['turn'], r['branches'], '%s/%s/%s' % (f(r['gpt_median'], 1), f(r['gpt_min'], 1), f(r['gpt_max'], 1)), r['saturated_plain'], pct(r['share_sat_plain'], 1),
              r['saturated_andar'], pct(r['share_sat_andar'], 1), pct(r['share_sat_andar_vs_min'], 1), pct(r['share_max'])] for r in cust['timeline']]))
    w('分部数按情景假设取（第 %s 回合 %s 个，A5）；份额上限第 120 回合 %s、第 180 回合 %s。\n'
      % ('/'.join(str(t) for t, _ in sc['custody']['branches_by_turn']), '/'.join(str(b) for _, b in sc['custody']['branches_by_turn']),
         pct(th['custody_share_max_by_turn'][1][1]), pct(th['custody_share_max_by_turn'][2][1])))
    w('单分部总上限允许的最大值 = 份额上限 × AI 毛收入中位数 / 分部数：\n')
    w(table(['回合', '分部数', '份额上限', '允许的单分部总上限'], [[r['turn'], r['branches'], pct(r['share_max']), f(r['max_cap_total'], 1)] for r in cust['cap_bound']]))
    cap_t = S['CAP_BRANCH'] + S['ANDAR_CAP_PLUS']
    allc = tl[120]['all_cities_vault_share_andar'] * tl[120]['gpt_median'] / cap_t
    w('CAP_BRANCH + ANDAR_CAP_PLUS = %s，不超过第 120 回合的允许值 %s。分部数超出情景值时份额按比例上升：第 120 回合每座 AI 城（%s 座）都开分部，安达尔封顶收入占中位数的 %s，所以分部数必须由份额限制，单靠上限压不住。\n'
      % (f(cap_t), f(cust['cap_bound'][1]['max_cap_total'], 1), f(allc, 0), pct(tl[120]['all_cities_vault_share_andar'])))
    w('### 4.4 分部份额不等式\n')
    w('每分部每回合收入 ≤ CAP_BRANCH（安达尔 CAP_BRANCH + ANDAR_CAP_PLUS），所以分部数 B 须满足 B × (CAP_BRANCH + ANDAR_CAP_PLUS) ≤ 份额上限 × AI 毛收入中位数。第 120 回合 B ≤ ⌊%s × %s / %s⌋ = %s，第 180 回合 B ≤ %s。\n'
      % (f(tl[120]['share_max']), f(tl[120]['gpt_median'], 1), f(cap_t), int(tl[120]['share_max'] * tl[120]['gpt_median'] / cap_t), int(tl[180]['share_max'] * tl[180]['gpt_median'] / cap_t)))
    w('### 4.5 防套利：50 回合最大额外收益\n')
    w('套利环：把巨作卖给外邦、收保管费、再换回新的巨作继续卖。收入只由件数与上限决定，件数翻倍不翻收入，所以每个分部在 N 回合内最多多收 CAP_BRANCH × N。从空城（0 件）堆到上限：\n')
    w(table(['样本', '堆之前收入', '上限', '需再加巨作件数', '每回合多收', '50 回合最大额外收益', '安达尔 50 回合'],
            [[r['name'], f(r['income_before']), r['income_cap'], r['great_works_to_add'], f(r['extra_per_turn']), f(r['extra_50_turns']), f(r['extra_50_turns_andar'])] for r in cust['loop']]))
    w('AI 实测最富城的件数已经够封顶，再堆没有额外收益；额外收益只来自把空城堆到上限，每分部 %s 金币（安达尔 %s），%s 个分部相当于第 120 回合中位数毛收入的 %s 回合。\n'
      % (f(cust['loop'][0]['extra_50_turns']), f(cust['loop'][0]['extra_50_turns_andar']), tl[120]['branches'],
         f(cust['loop'][0]['extra_50_turns'] * tl[120]['branches'] / tl[120]['gpt_median'], 1)))
    w('### 4.6 安达尔加成的大小\n')
    w('单件加成与上限加成组合下，样本城最大倍数与份额（第 120/180 回合）：\n')
    w(table(['单件加成', '上限加成', '最大倍数（含 1–3 件的小城）', '上限倍数', '第 120 回合份额', '第 180 回合份额'],
            [[r['item_plus'], r['cap_plus'], f(r['max_ratio']) + '×', f(r['cap_ratio']) + '×', pct(r['share_120'], 1), pct(r['share_180'], 1)] for r in cust['trade']]))
    w('取 ANDAR_ITEM_PLUS = %s、ANDAR_CAP_PLUS = %s：样本与小城里最大倍数 %s×，上限倍数 %s×，不超过底座的 %s×；第 120/180 回合封顶总收入占中位数 %s/%s。\n'
      % (f(S['ANDAR_ITEM_PLUS']), f(S['ANDAR_CAP_PLUS']), f(next(r['max_ratio'] for r in cust['trade'] if r['item_plus'] == S['ANDAR_ITEM_PLUS'] and r['cap_plus'] == S['ANDAR_CAP_PLUS'])),
         f(cap_t / S['CAP_BRANCH']), f(th['andar_total_ratio_max']), pct(tl[120]['share_sat_andar'], 1), pct(tl[180]['share_sat_andar'], 1)))
    w('「1.5×」在这组取值下有两种读法且重合：单件加成使巨作与文物件（单件值 %s）的收入变为 %s×，上限加成使封顶总收入变为 %s×；世界奇观件（单件值 %s）按 %s× 计。\n'
      % (f(S['G_GW']), f((S['G_GW'] + S['ANDAR_ITEM_PLUS']) / S['G_GW']), f(cap_t / S['CAP_BRANCH']), f(S['G_WW']), f((S['G_WW'] + S['ANDAR_ITEM_PLUS']) / S['G_WW'])))
    w('### 4.7 开设分部与放贷\n')
    w('开设分部一次性补贴 C_BRANCH_OPEN = %s 金币：满上限的分部回本 %s 回合（安达尔 %s 回合），样本城回本见 §4.2。\n'
      % (f(S['C_BRANCH_OPEN']), f(S['C_BRANCH_OPEN'] / S['CAP_BRANCH']), f(S['C_BRANCH_OPEN'] / cap_t)))
    ln = sc['custody']['loan']
    w('放贷：本金 L = %s，期限 %s 回合，利差 ANDAR_INTEREST = %s；违约时平均有 %s 的本金没有归还，全额追讨的回收率 ρ 取 0 或 0.5。期望净收益 = (1 − q) × r × L − q × L × %s × (1 − ρ)，q 为违约概率：\n'
      % (f(ln['principal']), ln['term_turns'], f(S['ANDAR_INTEREST']), pct(ln['mean_unpaid_fraction']), f(ln['mean_unpaid_fraction'])))
    w(table(['违约概率 q', '回收率 ρ', '期望净收益'], [[pct(r['default_probability']), pct(r['recovery']), f(r['expected_net'], 1)] for r in cust['loans']]))
    w('盈亏平衡的违约概率 q* = r / (r + %s × (1 − ρ))：ρ = 0 时 %s，ρ = 0.5 时 %s；追讨回收一半时，对违约的容忍度明显提高。\n'
      % (f(ln['mean_unpaid_fraction']), pct(cust['loan_breakeven']['0.0'], 1), pct(cust['loan_breakeven']['0.5'], 1)))
    w('贷款额上限取债务国每回合还款不超过其毛收入的 %s：\n' % pct(ln['payment_share_of_debtor_gpt']))
    w(table(['回合', '最弱债务国毛收入', '每回合还款上限', '本金上限', '利差合计', '每回合利差'],
            [[r['turn'], f(r['weakest_debtor_gpt'], 1), f(r['max_payment_per_turn'], 1), f(r['max_principal'], 0), f(r['spread'], 1), f(r['spread_per_turn'], 2)] for r in cust['loan_cap']]))
    w('**保管金敏感度**（第 180 回合最富样本城，每次改一个符号）：\n')
    w(table(['符号', '端点', '取值', '收入', '安达尔收入', '回本回合'],
            [[r['symbol'], side(r['end']), r['value'], f(r['income']), f(r['income_andar']), f(r['payback'], 1)] for r in cust['sensitivity']]))

    # ------------------------------------------------------------------ 5
    w('## 5. 成年礼、献祭、赫拉戈尔、信条与恩雅\n')
    w('### 5.1 战力阶梯\n')
    w('近战型龙形态单位为基准；战力 = 同时代基准近战单位 + 战力差。龙：+%s（增效剂期间再 +%s）；怪群：+%s；Boss：+%s。Boss 的战力差必须大于龙加增效剂的战力差（%s > %s），否则 Boss 比增效剂龙还弱。\n'
      % (f(S['CS_DRAGON_DELTA']), f(S['STIM_CS']), f(S['MONSTER_CS_DELTA']), f(S['BOSS_CS_DELTA']), f(S['BOSS_CS_DELTA']), f(S['CS_DRAGON_DELTA'] + S['STIM_CS'])))
    w(table(['时代', '基准单位', '基准战力', '龙', '龙 + 增效剂', '怪群', 'Boss'],
            [[r['era'].replace('ERA_', ''), r['unit'].replace('UNIT_', ''), r['bench'], r['dragon'], r['dragon_stim'], r['monster'], r['boss']] for r in com['eras']]))
    wv = com['waves']
    w('分波：每 WAVE_INTERVAL = %s 回合刷 WAVE_SIZE = %s 个怪群，共 WAVE_COUNT = %s 波（%s 个，最后一波在第 %s 回合），清完后出 Boss（%s 阶段，每阶段 100 血，每回合回 %s）。每波要 %s 次攻击清完，每回合需要 %s 条龙才跟得上刷怪。\n'
      % (f(S['WAVE_INTERVAL']), f(S['WAVE_SIZE']), f(S['WAVE_COUNT']), wv['total_monsters'], wv['last_spawn_turn'], f(S['BOSS_PHASES']), f(S['BOSS_HEAL']),
         f(wv['budget']['attacks_per_wave'], 1), f(wv['budget']['dragons_to_keep_pace'], 1)))
    w('### 5.2 龙军兵力门槛\n')
    w('龙每回合攻击一次，怪群与 Boss 打血量最低的龙，血量低于 %s 的龙不出击，不出击的龙每回合回 %s 血。伤害按 F7，随机项 %s + U{0..%s} 取保守情形，每个兵力 %s 次试验，胜率阈值 %s。\n'
      % (f(sc['combat']['dragon_ready_hp']), f(sc['combat']['heal_per_turn']), f(eng['combat']['COMBAT_BASE_DAMAGE']['value']), f(eng['combat']['COMBAT_MAX_EXTRA_DAMAGE']['value']),
         sc['combat']['trials'], pct(sc['combat']['win_probability'])))
    m = com['main']
    w(table(['增效剂用法', '最少龙数 D_min', '胜率', '中位回合', '平均损失'],
            [['Boss 出现时注入（推荐）', m['boss_stim']['dragons'], pct(m['boss_stim']['win_probability']), m['boss_stim']['median_turns'], f(m['boss_stim']['mean_lost'])],
             ['战斗开始时注入', m['start_stim']['dragons'], pct(m['start_stim']['win_probability']), m['start_stim']['median_turns'], f(m['start_stim']['mean_lost'])],
             ['不用增效剂', m['no_stim']['dragons'], pct(m['no_stim']['win_probability']), m['no_stim']['median_turns'], f(m['no_stim']['mean_lost'])],
             ['只打 Boss（无怪群）', m['boss_only_stim']['dragons'], pct(m['boss_only_stim']['win_probability']), m['boss_only_stim']['median_turns'], f(m['boss_only_stim']['mean_lost'])],
             ['平均伤害（无随机）', m['mean_damage']['dragons'], pct(m['mean_damage']['win_probability']), m['mean_damage']['median_turns'], f(m['mean_damage']['mean_lost'])]]))
    w('平均伤害一行没有随机项，胜败各占 0 或 100%，平均损失是整数，只作参照。\n')
    w('兵力与胜率（Boss 出现时注入增效剂）：\n')
    w(table(['龙数', '胜率', '中位回合', '平均损失'], [[r['dragons'], pct(r['win_probability']), r['median_turns'], f(r['mean_lost'])] for r in com['by_n']]))
    w('不用增效剂：\n')
    w(table(['龙数', '胜率', '中位回合', '平均损失'], [[r['dragons'], pct(r['win_probability']), r['median_turns'], f(r['mean_lost'])] for r in com['by_n_no_stim']]))
    w('Boss 打一次龙的平均伤害 %s，龙打 Boss 的平均伤害 %s（增效剂期间 %s，Boss 反击降到 %s）。\n'
      % (f(wv['retaliation_per_attack'], 1), f(wv['boss_net_damage_per_attack'], 1), f(wv['boss_net_damage_per_attack_stim'], 1), f(wv['retaliation_per_attack_stim'], 1)))
    w('### 5.3 战力差网格与敏感度\n')
    w(table(['龙战力差', 'Boss 战力差', '最少龙数', '胜率', '平均损失'],
            [[r['dragon_delta'], r['boss_delta'], r['result']['dragons'], pct(r['result']['win_probability']), f(r['result']['mean_lost'])] for r in com['grid']]))
    w(table(['符号', '端点', '取值', '最少龙数', '胜率', '平均损失'],
            [[r['symbol'], side(r['end']), r['value'], r['dragons'], pct(r['win_probability']), f(r['mean_lost'])] for r in com['sensitivity']]))
    w('### 5.4 增效剂成本\n')
    w('每个龙形态单位注入一次花 STIM_COST_PER_DRAGON = %s 金币；冷却 %s 回合，持续 %s 回合。\n' % (f(S['STIM_COST_PER_DRAGON']), f(S['STIM_COOLDOWN']), f(S['STIM_TURNS'])))
    w(table(['龙数', '单次成本', '30 回合内次数', '30 回合成本', '相当于第 120 回合 AI 毛收入的回合数', '第 180 回合'],
            [[r['dragons'], r['cost_per_use'], r['uses_in_30_turns'], r['cost_30_turns'], f(r['turns_of_gpt_120'], 1), f(r['turns_of_gpt_180'], 2)] for r in com['stim_cost']]))

    w('### 5.5 献祭换算与赫拉戈尔的太空乘数\n')
    w('献祭库存龙卵换成终局生产力与科研加成：每枚 %s%%，封顶 %s%%（%s 枚封顶）。\n' % (f(S['SACRIFICE_YIELD_PER_EGG']), f(S['SACRIFICE_CAP']), f(end['eggs_to_sacrifice_cap'])))
    w(table(['存留比例', '回合', '存下龙卵', '库存龙卵合计', '人口', '献祭回报%'],
            [[pct(r['bank_fraction']), r['turn'], r['banked_eggs'], r['sacrificable_eggs'], r['pop'], f(r['yield_pct'])] for r in end['sacrifice']]))
    w('赫拉戈尔把献祭的龙卵折成太空项目生产力：每枚 %s%%，封顶 %s%%。四个太空项目合计成本 %s（跳过发射卫星后 %s）；以单城产能 %s 计：\n'
      % (f(S['HERAGOR_SPACE_PER_EGG']), f(S['HERAGOR_SPACE_CAP']), end['space']['total_cost'], end['space']['total_cost'] - end['space']['launch_skip'], sc['space']['city_production']))
    w(table(['献祭龙卵', '加成%', '产能', '全部项目回合', '跳过发射卫星后回合'],
            [[r['eggs'], r['bonus_pct'], f(r['production'], 0), f(r['turns_all'], 1), f(r['turns_after_launch_skip'], 1)] for r in end['space']['rows']]))
    w('### 5.6 赫拉戈尔的人口科研\n')
    w('人口每满 %s 加科研 HERAGOR_SCI_PER_POP_STEP = %s%%，封顶 HERAGOR_SCI_CAP = %s%%；人口取推荐形式的曲线，与 AI 科研中位数对比：\n' % (sc['heragor']['pop_step'], f(S['HERAGOR_SCI_PER_POP_STEP']), f(S['HERAGOR_SCI_CAP'])))
    w(table(['回合', '人口', '加成%', 'AI 科研中位数', '多出的科研'],
            [[r['turn'], r['pop'], f(r['bonus_pct']), f(r['baseline_science'], 0), f(r['science_gain'], 1)] for r in end['heragor_science']]))
    w('### 5.7 神圣祭典与欣喜若狂（信条）\n')
    mg = pr['measured_gaps']
    w('压力单位取实测：自然流入第 120 回合约 +%s/回合；每个信徒每回合输出 %s；官方战斗胜利一次 %s（%s 格内）。majority 的压力差实测：目标城 %s（第一名 %s、第二名 %s），邻城 %s（%s、%s）。\n'
      % (f(pr['natural_per_turn']), f(pr['per_follower']), f(pr['combat_victory']), f(pr['combat_victory_range']),
         f(mg['target0']['gap'], 0), f(mg['target0']['top'], 0), f(mg['target0']['second'], 0), f(mg['nb_base']['gap'], 0), f(mg['nb_base']['top'], 0), f(mg['nb_base']['second'], 0)))
    e8 = next(r for r in end['ecstatic'] if r['pct'] == S['ECSTATIC_PRESSURE_PCT'] and r['followers'] == 8)
    e8_50 = next(r for r in end['ecstatic'] if r['pct'] == 50 and r['followers'] == 8)
    w('**欣喜若狂城市的压力增幅（ECSTATIC_PRESSURE_PCT）**：压力修正只放大源城自己的输出（探针：邻城流入 11.0 → +50% 后 11.5 → 再叠 +100% 后 12.5，源城人口 2、输出约 1），不放大自然流入。源城有 F 个信徒时输出 F，增幅 p% 多出 F × p%：\n')
    w(table(['增幅%', '源城信徒', '源城输出', '每回合多出', '占自然流入'],
            [[r['pct'], r['followers'], f(r['source_output']), f(r['extra_per_turn'], 1), pct(r['share_of_natural_intake'])] for r in end['ecstatic']]))
    w('取 +%s%%（翻倍）：8 个信徒的源城每回合多出 %s，占自然流入的 %s，对每座范围内的城是增量，不会单独翻盘；+50%% 在同样条件下只多出 %s。\n'
      % (f(S['ECSTATIC_PRESSURE_PCT']), f(e8['extra_per_turn'], 1), pct(e8['share_of_natural_intake']), f(e8_50['extra_per_turn'], 1)))
    w('**神圣祭典脉冲（FESTIVAL_PULSE）**：对 FESTIVAL_RANGE = %s 格内每座城加一次压力，冷却 FESTIVAL_COOLDOWN = %s 回合；摇篮圣约合并在内，只有这一项祭典。\n' % (f(S['FESTIVAL_RANGE']), f(S['FESTIVAL_COOLDOWN'])))
    w(table(['脉冲', '范围内祭典城数', '相当于自然流入回合', '每回合多出', '流入倍数', '占战斗胜利', '翻盘典型差距所需次数'],
            [[r['pulse'], r['festival_cities'], f(r['turns_of_natural_intake'], 1), f(r['extra_per_turn'], 1), f(r['intake_multiplier']) + '×', pct(r['share_of_combat_victory']),
              r['cycles_to_flip_typical_gap']] for r in end['festival']]))
    w('翻盘典型差距取 %s（两个实测城中较大的，邻城第一名 %s、第二名 %s）：\n' % (f(sc['festival']['typical_majority_gap']), f(mg['nb_base']['top'], 0), f(mg['nb_base']['second'], 0)))
    w(table(['脉冲', '祭典城数', '压力差', '无祭典翻盘回合', '有祭典翻盘回合'],
            [[r['pulse'], r['festival_cities'], r['gap'], f(r['turns_without'], 1), f(r['turns_with'], 1)] for r in end['flip']]))
    w('取脉冲 %s：为一次战斗胜利（%s）的 %s，小于典型差距，单次不会翻盘；一座祭典城翻盘约 %s 回合，三座约 %s 回合，足以支撑娱乐加宗教的打法。\n'
      % (f(S['FESTIVAL_PULSE']), f(pr['combat_victory']), pct(S['FESTIVAL_PULSE'] / pr['combat_victory']),
         f(next(r['turns_with'] for r in end['flip'] if r['pulse'] == S['FESTIVAL_PULSE'] and r['festival_cities'] == 1), 0),
         f(next(r['turns_with'] for r in end['flip'] if r['pulse'] == S['FESTIVAL_PULSE'] and r['festival_cities'] == 3), 0)))
    w('### 5.8 恩雅\n')
    w('恩雅的旅游来自欣喜若狂城市的溢出宜居度（每点 ENYA_TOURISM_PER_OVERFLOW = %s）与分部国的单向旅游修正（ENYA_BRANCH_TOURISM_PCT = %s%%，按有分部的外国占比线性生效，外国 %s 个）。官方开放边界与国际商路的旅游加成都是 %s%%/%s%%。\n'
      % (f(S['ENYA_TOURISM_PER_OVERFLOW']), f(S['ENYA_BRANCH_TOURISM_PCT']), sc['enya']['foreign_civs'], f(end['enya_branch']['official_open_borders']), f(end['enya_branch']['official_trade_route'])))
    w(table(['回合', '欣喜若狂城', '每城溢出点', '溢出旅游', '分部覆盖', '恩雅合计', 'AI 旅游中位数', '对中位数', 'AI 最大', '对最大'],
            [[r['turn'], r['ecstatic_cities'], f(r['overflow_points_per_city']), f(r['enya_overflow_tourism'], 1), pct(r['branch_cover']), f(r['enya_total'], 1),
              f(r['baseline_tourism'], 0), pct(r['ratio_to_median']), f(r['baseline_tourism_max'], 0), pct(r['ratio_to_max'])] for r in end['enya']]))

    # ------------------------------------------------------------------ 6
    w('## 6. 参数总表\n')
    w('类别：实测、本文求得、任务种子、模型默认（见 §0）。依据一栏末尾的「任务给定」是卡片或 master-plan 的初值。\n')
    for pack, title in PACKS:
        rows = []
        for k, v in base['symbols'].items():
            if v['pack'] == pack:
                seed = '' if v.get('seed') is None or v['seed'] == v['value'] else '；任务给定 %s' % f(v['seed'])
                rows.append([k, v['value'], '%s – %s' % (f(v['range'][0]), f(v['range'][1])), '[%s] %s%s' % (v['origin'], v['basis'], seed), pack])
        if rows:
            w('### %s %s\n' % (pack, title))
            w(table(['符号', '推荐初值', '区间', '依据', '实现包'], rows))
    w('### 6.1 目标核对\n')
    w(table(['目标', '当前值', '要求', '结果'], _check_rows(checks)))
    w('### 6.2 取舍点\n')
    w(table(['取舍', '推荐', '备选与代价'], [
        ['保底形式', '%s；K_EGG = %s、K_CITY = %s、K_ERA_STEP = %s' % (label[chosen], f(cp['K_EGG']), f(cp['K_CITY']), f(cp['K_ERA_STEP'])),
         '入带的形式见 §3.3；去掉 K_EGG 兜底即「%s」，参数更少，保留三种机制则用推荐形式' % label['era']],
        ['开局额外龙卵 N_START_EGGS', f(cp['N_START_EGGS']), '§3.4 给 0–8 的人口倍数；取值与保底参数联动，每多 1 枚早期人口多 1'],
        ['停长方案', '方案 a：GROWTH_STOP_PCT = %s' % f(S['GROWTH_STOP_PCT']), '方案 b：Lua 钳余粮到 0；方案 a 复测仍有残余增长时启用（§2.2）'],
        ['安达尔加成', 'ANDAR_ITEM_PLUS = %s、ANDAR_CAP_PLUS = %s，总收入不超过底座 %s×' % (f(S['ANDAR_ITEM_PLUS']), f(S['ANDAR_CAP_PLUS']), f(th['andar_total_ratio_max'])),
         '第 120 回合份额 %s，贴近 %s 的上限；加成再大须同时压低 CAP_BRANCH 或分部数（§4.6）' % (pct(tl[120]['share_sat_andar'], 1), pct(th['custody_share_max_by_turn'][1][1]))],
        ['增效剂用法', 'Boss 出现时注入', '战斗开始注入会在清怪群时浪费冷却；不用增效剂时最少龙数多 %s 条（§5.2）' % f(m['no_stim']['dragons'] - m['boss_stim']['dragons'])],
    ]))

    # ------------------------------------------------------------------ 7
    w('## 7. 实现包测试点\n')
    w(table(['编号', '测试点', '要验证的假设', '判定', '实现包'], [
        ['T1', '停长叠加后的总修正', '挂 −%s 后，欣喜若狂加最坏情形多层修正的城每个状态总修正为 0' % f(S['GROWTH_STOP_PCT']), '读 GetGrowth 总修正，连续 5 回合为 0；否则启用方案 b', '#71'],
        ['T2', '首次掉人口的回合 ±1', '存粮 S、缺口 d 时首次掉人口在 ⌊S/d⌋ + 1 回合（§2.4）', '多组 (S, d) 读逐回合存粮，误差不超过 1 回合', '#71'],
        ['T3', '超出 cap 撤补粮的机制', '只撤超出部分的 FOOD_PER_POP 能做到；整体撤掉会让城崩溃', '人口 cap + %s 的城按 §2.4 序列回落并稳定' % f(S['POP_OVER_HOUSING']), '#71'],
        ['T4', '负食物与忠诚度', '负余粮时每回合忠诚度 %s（E9 的一对读数与 conclusions 不一致）' % f(food['starvation_loyalty']), '同一城余粮正负切换，读每回合忠诚度差', '#71'],
        ['T5', '宜居度供给的实际取值', '参考打法在第 %s 回合的每城宜居度接近 §3.2 的表' % '/'.join(str(t) for t, _ in sc['amenity_supply_by_turn'][1:]), '读存档中塔尔隆德城的宜居度，与表比；偏差大时按 §3.6 重标 H_HATCH 或 R_OVERFLOW', '#72'],
        ['T6', 'RegionalRange 对宜居度类效果', '官方竞技场 RegionalRange = 0；设为 %s 后效果类型是否随范围生效' % f(S['R_ARENA']), '范围内相邻城的宜居度来源出现该建筑效果', '#72'],
        ['T7', '巨作账本', 'Gameplay 能否收到 GreatWorkCreated / GreatWorkMoved；收不到时由 UI 读取、经 EXECUTE_SCRIPT 回传', '卖出、移动一件巨作后账本件数变化', '#72'],
        ['T8', 'LaunchBar 账本入口', '在 `LaunchBar` 的 ButtonStack 挂按钮不覆盖官方文件，且与其它 mod 的顶栏改动共存', '按钮出现在宗教、巨作之后，面板可开', '#72'],
        ['T9', '分部份额上限', '分部数不超过 §4.4 的上限', '第 120 回合已建分部数不超过上限', '#72'],
        ['T10', '增效剂与 Boss 战力', 'Boss 战力差大于龙加增效剂；伤害读 SimulateAttackVersus 与 F7 一致', 'Boss 与增效剂龙的战力差为正；伤害与 F7 相差不超过 1 点', '#73'],
        ['T11', '分波节奏与兵力', 'D_min 条龙在 §5.2 的设定下胜率不低于 %s' % pct(sc['combat']['win_probability']), '自动对局重复 20 次的胜率', '#74'],
        ['T12', '献祭回报', '库存龙卵献祭的回报与封顶', '献祭 N 枚后读终局生产力与科研加成', '#74'],
        ['T13', '放贷与违约', '债务账本按期核销，违约追讨触发', '正常到期核销；违约后外交态度与战斗力加成生效', '#75'],
        ['T14', '赫拉戈尔人口科研', '每 %s 人口的科研加成与封顶' % sc['heragor']['pop_step'], '读科研产出随人口台阶的变化', '#76'],
        ['T15', '恩雅旅游', '旅游读数只能在 UI 态读，Gameplay 只挂修正', '与 §5.8 的模型比较量级', '#77'],
        ['T16', '祭典脉冲与压力修正', '脉冲直接加到城压力；压力修正只放大源城输出', '读压力：脉冲前后差 = FESTIVAL_PULSE；修正后邻城流入增量约 F × p%', '#78'],
    ]))
    return '\n'.join(out) + '\n'


def _check_rows(checks):
    rows = []
    for c in checks:
        cid = c['id']
        if cid == 'growth_stop_covers_all':
            rows.append(['GROWTH_STOP_PCT 盖住最坏情形', f(c['value']), '≥ %s' % f(c['needed']), ok(c['ok'])])
        elif cid == 'population_ratio_in_band':
            rows.append(['人口 / AI 中位数（第 %s 回合）' % c['turn'], f(c['value']) + '×', '%s–%s×' % (f(c['low']), f(c['high'])), ok(c['ok'])])
        elif cid == 'custody_share_of_gpt':
            rows.append(['保管金封顶总收入占 AI 毛收入中位数（第 %s 回合，%s）' % (c['turn'], '安达尔' if c['variant'] == 'andar' else '底座'), pct(c['value'], 1), '≤ %s' % pct(c['max']), ok(c['ok'])])
        elif cid == 'andar_total_ratio':
            rows.append(['安达尔总收入 / 底座（样本与小城最大）', f(c['value']) + '×', '≤ %s×' % f(c['max']), ok(c['ok'])])
        elif cid == 'andar_cap_ratio':
            rows.append(['安达尔上限 / 底座上限', f(c['value']) + '×', '≤ %s×' % f(c['max']), ok(c['ok'])])
        elif cid == 'chosen_form_matches_symbols':
            rows.append(['推荐保底形式的参数与符号表一致', c['value'], '全部相同', ok(c['ok'])])
        elif cid == 'combat_min_dragons':
            rows.append(['最少龙数 D_min', f(c['value']), '%s–%s' % (f(c['low']), f(c['high'])), ok(c['ok'])])
        elif cid == 'combat_mean_lost':
            rows.append(['成年礼平均损失龙数', f(c['value']), '≤ %s' % f(c['max']), ok(c['ok'])])
        elif cid == 'boss_above_stimmed_dragon':
            rows.append(['Boss 战力差 > 龙 + 增效剂', f(c['value']), '> %s' % f(c['min_exclusive']), ok(c['ok'])])
        elif cid == 'combat_no_stim':
            rows.append(['不用增效剂的最少龙数', f(c['value']), '≤ %s' % f(c['max']), ok(c['ok'])])
    return rows


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--check', action='store_true', help='re-render and compare with the stored document, exit 1 on a difference')
    ap.add_argument('--baseline', default=str(DOCS / 'balance-baseline.json'))
    ap.add_argument('--results', default=str(DOCS / 'balance-results.json'))
    ap.add_argument('--out', default=str(OUT))
    args = ap.parse_args()
    base = json.loads(Path(args.baseline).read_text(encoding='utf-8'))
    res = json.loads(Path(args.results).read_text(encoding='utf-8'))
    text = render(base, res)
    out = Path(args.out)
    if args.check:
        if not out.is_file():
            print('balance-analysis.md is missing; run build_balance_analysis.py without --check')
            return 1
        if out.read_text(encoding='utf-8') != text:
            print('balance-analysis.md differs from the rendered output; run build_balance_analysis.py')
            return 1
        print('balance-analysis.md matches the rendered output')
        return 0
    out.write_text(text, encoding='utf-8')
    print('balance-analysis.md written (%d lines)' % text.count('\n'))
    return 0


if __name__ == '__main__':
    sys.exit(main())
