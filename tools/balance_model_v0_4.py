"""v0.4 accounting model: worked forests, Teddy, Russia and extra tourism.

Not a game simulation. Uses the preserved v0.3 raw-data helpers and input.
"""
from pathlib import Path
import json
from balance_model_v0_3 import y, add, mul, native, legacy, table, FIELDS, LABELS

DOCS = Path(__file__).resolve().parents[1] / 'docs'


def plot(data, civ='vanilla', covered=False, sanctuary=False, guilds=False,
         mercantilism=False, appeal=4, lumber=False, steel=False, cyber=False):
    out = native(data, civ, appeal, covered, sanctuary, lumber, steel)
    if lumber and cyber:
        out['production'] += 1
    if civ == 'silver':
        out = add(out, y(food=1, culture=1, production=0 if lumber else 2))
        if not lumber:
            if sanctuary:
                out = add(out, y(culture=3, faith=2))
            if covered:
                out['production'] += 1 + int(guilds) + 5*int(sanctuary)
    elif civ == 'maori' and not lumber:
        out['production'] += 1 + int(mercantilism or sanctuary) + 2*int(sanctuary)
    elif civ == 'russia':
        out = add(out, y(production=1, faith=1))
    elif civ == 'teddy' and appeal >= 4:
        out = add(out, y(culture=2, science=2))
    return out


def city(data, civ, pop, core, production_outer=False, **kw):
    inside = plot(data, civ, covered=True, **kw)
    natural_outer = kw.get('sanctuary', False) and civ in ('maori', 'silver')
    lumber = not natural_outer or production_outer
    outside = plot(data, civ, lumber=lumber, **kw)
    out = add(y(food=2, production=1), mul(inside, core), mul(outside, pop-core))
    surplus = out['food'] - 2*pop
    return dict(civ=civ, population=pop, covered_workers=core, outer_lumber=lumber,
                **out, raw_sum=sum(out.values()), surplus=surplus,
                growth=round(max(0, surplus)*(.8 if civ=='silver' else 1), 2))


def tourism(woods, appeal, parks, towers=0, film=True):
    # Same Appeal before Teddy's +1. Park tiles can extend beyond Preserve ring.
    extra = 3 * woods * max(appeal, 0)
    silver_park = 4 * parks * appeal
    teddy = 4 * parks * (appeal + int(parks > 0)) * (2 if film else 1)
    silver = extra + silver_park + 6*towers
    return dict(woods=woods, appeal=appeal, parks=parks, towers=towers, film=film,
                extra_preserve=extra, silver_park=silver_park, silver_total=silver,
                teddy_total=teddy, ratio=round(silver/teddy, 3) if teddy else None)


def run():
    data = json.loads((DOCS/'balance-baseline.json').read_text(encoding='utf-8'))
    tiles = []
    for name, kw in [
        ('白银开局裸林', dict(civ='silver')),
        ('白银园林，惊艳', dict(civ='silver', covered=True)),
        ('白银行会后园林', dict(civ='silver', covered=True, guilds=True)),
        ('文美双条件园林＋避难所', dict(civ='teddy', covered=True, sanctuary=True)),
        ('白银保护地球后外围裸林', dict(civ='silver', sanctuary=True)),
        ('白银园林＋避难所，惊艳', dict(civ='silver', covered=True, sanctuary=True, guilds=True)),
        ('毛利园林＋避难所，惊艳', dict(civ='maori', covered=True, sanctuary=True))]:
        value = plot(data, **kw)
        tiles.append(dict(name=name, **value, raw_sum=sum(value.values())))
    scenarios = []
    for name, pop, core, kw in [
        ('4人口，3核心＋1外围', 4, 3, {}),
        ('7人口，行会，4核心＋3外围', 7, 4, dict(guilds=True)),
        ('7人口，保护地球＋钢铁，4核心＋3外围', 7, 4, dict(guilds=True, sanctuary=True, steel=True))]:
        rows = [city(data, c, pop, core, **kw) for c in ('vanilla','maori','russia','teddy','silver')]
        ru, te, si = [next(r for r in rows if r['civ']==c) for c in ('russia','teddy','silver')]
        scenarios.append(dict(name=name, rows=rows, ratio=round(si['raw_sum']/te['raw_sum'],3),
            russia_nuclear=ru['production']+18,
            silver_four_woods=si['production']+8, silver_six_woods=si['production']+12))
    variant = city(data,'silver',7,4,production_outer=True,guilds=True,sanctuary=True,steel=True)
    tourists = [tourism(4, appeal, 1) for appeal in (4,6,8)]
    sensitivity = [tourism(woods,6,parks) for woods,parks in ((4,0),(4,1),(6,1),(6,2),(4,2))]
    empire = []
    for cities, woods, towers in ((4,4,4),(6,4,8),(8,5,12),(10,6,20)):
        t = tourism(woods,6,1)
        empire.append(dict(cities=cities, woods=woods, towers=towers,
            extra_preserve=cities*t['extra_preserve'], parks=cities*t['silver_park'],
            tower_culture=6*towers, tower_tourism=6*towers,
            silver_total=cities*t['silver_total']+6*towers, teddy_total=cities*t['teddy_total']))
    # Independently checked official values, with explicit terrain/resource and
    # city layers. The city factor is NOT a literal tile-yield modification.
    improvements = []
    for name, value, factor in [
        ('加拿大冻土丘陵满级矿，无资源', y(food=1, production=7), 1),
        ('加拿大平冻土满级伐木场', y(food=1, production=7), 1),
        ('高卢平原丘陵煤矿＋鲁尔＋匠神', y(food=1, production=10, culture=1, faith=1), 1.2),
        ('草原石头采石场＋石圈＋鲁尔', y(food=2, production=6, gold=2, faith=2), 1.2)]:
        effective = sum(value.values()) + value['production']*(factor-1)
        improvements.append(dict(name=name, **value, raw_sum=sum(value.values()),
            isolated_city_production_factor=factor, effective_budget=round(effective,2),
            silver_core_ratio=round(31/effective,3)))
    result = dict(version='0.4', tiles=tiles, scenarios=scenarios, production_variant=variant,
        tourism=tourists, sensitivity=sensitivity, empire=empire,
        improved_plots=improvements, legacy=legacy(data),
        assumptions=dict(center='2 food / 1 production', raw_sum='unweighted bookkeeping, not power score',
            teddy='both adjacency bonuses on every worked breathtaking tile',
            conservation_unimproved_bonus='3 culture +2 faith',
            extra_preserve_tourism='3 * max(appeal,0) per forest, unique across Preserves',
            tower_culture_tourism=6, no_workforce_for_tourism=True,
            garden_and_earth_goddess_excluded=True, actual_map_geometry_not_simulated=True))
    (DOCS/'balance-results.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    names = dict(vanilla='原版',maori='毛利',russia='俄国冻土',teddy='文美双条件',silver='白银v0.4')
    report = ['# 白银帝国 v0.4：林地、文美与额外旅游模型\n',
        '由 `tools/balance_model.py` / `balance_model_v0_4.py` 重算。相同工作人口、地块数，分时代核算。强化改良另见[研究表](research-improvements-v0.4.md)。未模拟实际地图几何和胜利回合。\n',
        '## 1. 单格收益\n',table(['状态',*LABELS,'六项未加权合计'],[[r['name'],*(r[k] for k in FIELDS),r['raw_sum']] for r in tiles]),
        '\n文美按同格双条件+2文化/+2科技计算。白银在保护地球后为未改良森林/雨林再+3文化/+2信仰，保留原生产阶梯。后期核心31/19＝1.63倍。六项之和只是预算检查，粮食、金币、科研并非同等价值；大地女神等公共奖励双方均未计。\n',
        '## 1a. 强化改良终局对照\n',
        table(['样本',*LABELS,'地块六项合计','仅鲁尔20%后的比较预算','白银核心31/比较预算'],[[r['name'],*(r[k] for k in FIELDS),r['raw_sum'],r['effective_budget'],r['silver_core_ratio']] for r in improvements]),
        '\n高卢煤矿：平原丘陵2锤＋煤2＋满级矿4＋鲁尔1＋匠神1＝10锤，另1食物/1文化/1信仰；只有该对照再单独按鲁尔20%得到12边际生产，非地块显示12。石头采石场含资源、石圈、银行业金币与鲁尔。白银未加同类城市乘数。于是强叠加样本综合预算约2.07–2.35倍，较简单的加拿大强化格约3.88倍；不是所有单项或所有时代都严格两倍。来源见研究表与机制审计。\n',
        '## 2. 4/7人口城市生产\n',table(['阶段',*names.values()],[[s['name'],*(next(r['production'] for r in s['rows'] if r['civ']==c) for c in names)] for s in scenarios]),
        '\n白银后期外围改用未改良森林：总生产58，同时提高文化与信仰。保留外围伐木场可得原方案61生产，六项总额151；改用未改良林地为163。文美外围仍用惊艳双条件伐木场。毛利后期外围选未改良。\n',
        table(['后期7人口',*LABELS,'六项合计'],[[names[r['civ']],*(r[k] for k in FIELDS),r['raw_sum']] for r in scenarios[-1]['rows'] if r['civ'] in ('teddy','silver')]),
        '\n同布局白银163/文美109＝1.495（约1.50倍）。白银科技较少，食物/生产/文化/信仰较高；不是每种收益都乘1.5。静谧花园、圣殿信仰百分比、宫殿、人口自产和圣地建筑未计。\n',
        '## 3. 完整核动力圣地基准\n',table(['阶段','俄国＋18核动力','白银＋4森林职业道德','白银＋6森林职业道德'],[[s['name'],s['russia_nuclear'],s['silver_four_woods'],s['silver_six_woods']] for s in scenarios]),
        '\n俄国六冻土森林：(极光6＋森林3)×经典2＝18，再由职业道德镜像生产。白银圣地4/6森林政策后为8/12生产。都按能获得职业道德的独立对局比较，两区域基础成本合计均81。\n',
        '## 4. 旅游是额外的\n',
        '原版保护区、园林、避难所本身没有固定旅游。白银保护地球后，每片相邻、己方未改良森林/雨林提供 **3×max(魅力,0)额外旅游**，记在先祖林地上，同格仅归一个区域；不要求工作。国家公园照常另算，不把文化自动变旅游。\n',
        '标准对照：每城4片有效林地和1座四格国家公园，双方原魅力相同，文美加城市+1魅力，并计电影制片厂+100%（双方现代且已生效）。园区部分地块可在保护区环外，不要求四格全邻接保护区。\n',
        table(['共同魅力','白银保护区额外','白银公园','白银总旅游','文美公园×电影厂','倍数'],[[r['appeal'],r['extra_preserve'],r['silver_park'],r['silver_total'],r['teddy_total'],r['ratio']] for r in tourists]),
        '\n标准布局1.60–1.78倍，尚不含监视塔。共同电脑/环保/开放边界/商路等修正不计；不假定双方同时拥有独占奇观。电影厂未生效时其比较值减半。\n',
        '## 5. 布局敏感性\n',table(['有效林地','公园数','白银旅游，魅力6','文美含电影厂','倍数'],[[r['woods'],r['parks'],r['silver_total'],r['teddy_total'],r['ratio'] if r['ratio'] is not None else '基准为0'] for r in sensitivity]),
        '\n1.5–2倍是代表性布局目标，不是每种地图保证。相同环林、多建公园会提高文美的共同基数；六片环林只配一园又会提高白银比值。实际公园菱形、地块归属和布局成本需实机核实。\n',
        '## 6. 国家规模\n',
        '各城示例一座公园、共同魅力6。监视塔每座6文化＋6旅游，按建造者收取，不需工作。外交另按不同观察国家去重，每国1。\n',
        table(['城市','林地/城','塔','保护区额外','公园','塔文化/旅游各','白银总旅游','文美同城公园＋电影厂'],[[r['cities'],r['woods'],r['towers'],r['extra_preserve'],r['parks'],r['tower_tourism'],r['silver_total'],r['teddy_total']] for r in empire]),
        '\n以上为旅游压力预算，不是外国游客/回合。需比较真实保护地球/无线电解锁、自然学家信仰、电影厂投入、魅力工程和塔损毁。\n',
        '## 7. 增长与来源\n',table(['阶段','白银食物','消费后盈余','−20%有效增长'],[[s['name'],next(r['food'] for r in s['rows'] if r['civ']=='silver'),next(r['surplus'] for r in s['rows'] if r['civ']=='silver'),next(r['growth'] for r in s['rows'] if r['civ']=='silver')] for s in scenarios]),
        '\n−20%只作为早期高食物制动。输入在 `balance-baseline.json`，来源与限制见机制审计、三份v0.4定向研究。没有修改游戏数据或宣称实机生效。\n']
    (DOCS/'balance-model.md').write_text('\n'.join(report),encoding='utf-8')
    print(json.dumps(dict(version='0.4',production=[next(r['production'] for r in s['rows'] if r['civ']=='silver') for s in scenarios],late_city_ratio=scenarios[-1]['ratio'],tourism=tourists),ensure_ascii=False))


if __name__ == '__main__':
    run()
