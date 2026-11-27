"""Reproduce the v0.2 forest economy and starting-legacy arithmetic.

Uses the checked-in baseline snapshot after the first run. --refresh-baseline reads
the local game's cache in read-only mode; it never edits game or mod databases.
The model is a yield budget, not a simulation of AI play or victory timings.
"""
from __future__ import annotations

import argparse
import itertools
import json
import sqlite3
import statistics
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
SNAPSHOT = DOCS / "balance-baseline.json"
DEFAULT_DB = Path.home() / "AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Cache/DebugGameplay.sqlite"
FIELDS = ("food", "production", "culture", "faith", "science", "gold")
LABELS = ("食物", "生产力", "文化", "信仰", "科技", "金币")


def y(**kwargs):
    return {k: kwargs.get(k, 0) for k in FIELDS}


def add(*values):
    return {k: sum(v[k] for v in values) for k in FIELDS}


def times(value, n):
    return {k: value[k] * n for k in FIELDS}


def refresh(db):
    con = sqlite3.connect(db.resolve().as_uri() + "?mode=ro", uri=True)
    con.row_factory = sqlite3.Row

    def rows(sql):
        return [dict(r) for r in con.execute(sql)]

    data = {
        "source": str(db),
        "cross_check": "Official Base/Data, Expansion2/Data and KublaiKhan_Vietnam/Data XML, inspected 2026-10-26.",
        "terrain": rows("SELECT * FROM Terrain_YieldChanges WHERE TerrainType IN ('TERRAIN_GRASS','TERRAIN_GRASS_HILLS')"),
        "forest": rows("SELECT * FROM Feature_YieldChanges WHERE FeatureType='FEATURE_FOREST'"),
        "preserve": rows("SELECT * FROM Adjacent_AppealYieldChanges WHERE DistrictType='DISTRICT_PRESERVE'"),
        "lumber": rows("SELECT * FROM Improvement_YieldChanges WHERE ImprovementType='IMPROVEMENT_LUMBER_MILL'"),
        "lumber_growth": rows("SELECT * FROM Improvement_BonusYieldChanges WHERE ImprovementType='IMPROVEMENT_LUMBER_MILL'"),
        "district": rows("SELECT DistrictType,Cost,RequiresPopulation,CostProgressionModel,CostProgressionParam1 FROM Districts WHERE DistrictType='DISTRICT_PRESERVE'"),
        "buildings": rows("SELECT BuildingType,Cost,PrereqCivic FROM Buildings WHERE BuildingType IN ('BUILDING_GROVE','BUILDING_SANCTUARY')"),
        "techs": rows("SELECT TechnologyType AS id,Cost AS cost,EraType AS era FROM Technologies WHERE EraType IN ('ERA_ANCIENT','ERA_CLASSICAL')"),
        "civics": rows("SELECT CivicType AS id,Cost AS cost,EraType AS era FROM Civics WHERE EraType IN ('ERA_ANCIENT','ERA_CLASSICAL')"),
    }
    con.close()
    # Guard the specific native rows cross-checked against official XML.
    if data["lumber"] != [{"ImprovementType": "IMPROVEMENT_LUMBER_MILL", "YieldType": "YIELD_PRODUCTION", "YieldChange": 2}]:
        raise ValueError("Cache lumber-mill value differs from the inspected vanilla baseline.")
    SNAPSHOT.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    return data


def baseline_yield(data, terrain="TERRAIN_GRASS"):
    out = y()
    for r in data["terrain"]:
        if r["TerrainType"] == terrain:
            out[r["YieldType"][6:].lower()] += r["YieldChange"]
    for r in data["forest"]:
        out[r["YieldType"][6:].lower()] += r["YieldChange"]
    return out


def preserve_bonus(data, appeal, sanctuary=False):
    out = y()
    buildings = {"BUILDING_GROVE"}
    if sanctuary:
        buildings.add("BUILDING_SANCTUARY")
    for r in data["preserve"]:
        if r["BuildingType"] in buildings and r["MinimumValue"] <= appeal <= r["MaximumValue"]:
            out[r["YieldType"][6:].lower()] += r["YieldChange"]
    return out


def plot(data, civ="vanilla", covered=False, sanctuary=False, guilds=False,
         appeal=4, lumber=False, steel=False, cybernetics=False, terrain="TERRAIN_GRASS"):
    out = baseline_yield(data, terrain)
    if lumber:
        out["production"] += data["lumber"][0]["YieldChange"] + int(steel) + int(cybernetics)
    elif covered:
        out = add(out, preserve_bonus(data, appeal, sanctuary))
    if civ == "silver":
        # Residency applies to all forest; the production premium requires no improvement.
        out = add(out, y(food=1, culture=1, production=0 if lumber else 1))
        if covered and not lumber:
            out["production"] += 1 + int(guilds)
    elif civ == "old":
        out["production"] += 0 if lumber else 1
    elif civ == "teddy_max" and appeal >= 4:
        # Both appeal+adjacency clauses met, including on the improved outer plots.
        out = add(out, y(culture=2, science=2))
    elif civ == "maori" and not lumber:
        # Basic +1; Mercantilism +1; Conservation +2. Guilds stage is before Mercantilism.
        out["production"] += 1 + (3 if sanctuary else 0)
    return out


def city(data, civ, population, covered_count, **kwargs):
    # Fixed workable layout; no specialist is simultaneously counted as a forest worker.
    core = plot(data, civ, covered=True, **kwargs)
    # Late Maori's unimproved woods are better in production than an ordinary mill.
    maori_outer = civ == "maori" and kwargs.get("sanctuary", False)
    outer = plot(data, civ, covered=False, lumber=not maori_outer, **kwargs)
    out = add(y(food=2, production=1), times(core, covered_count),
              times(outer, population - covered_count))
    surplus = out["food"] - 2 * population
    growth = max(surplus, 0) * (0.8 if civ == "silver" else 1)
    return {"civ": civ, "population": population, "covered_workers": covered_count,
            **out, "food_surplus": surplus, "effective_growth": round(growth, 2)}


def legacy_budget(data):
    techs = data["techs"]
    civics = data["civics"]
    ancient_t = [r for r in techs if r["era"] == "ERA_ANCIENT"]
    classical_t = [r for r in techs if r["era"] == "ERA_CLASSICAL"]
    ancient_c = [r for r in civics if r["era"] == "ERA_ANCIENT" and r["id"] != "CIVIC_CODE_OF_LAWS"]
    classical_c = [r for r in civics if r["era"] == "ERA_CLASSICAL" and r["id"] != "CIVIC_POLITICAL_PHILOSOPHY"]
    tech_groups = [(a["id"], b["id"], c["id"], a["cost"]+b["cost"]+c["cost"])
                   for a,b in itertools.combinations(ancient_t, 2) for c in classical_t]
    civic_groups = [("CIVIC_CODE_OF_LAWS", a["id"], c["id"], 20+a["cost"]+c["cost"])
                    for a in ancient_c for c in classical_c]

    def stats(groups):
        costs = [r[-1] for r in groups]
        return {"groups": len(groups), "min": min(costs), "max": max(costs),
                "mean": round(statistics.mean(costs), 2)}

    return {"unfiltered_science": stats(tech_groups), "unfiltered_culture": stats(civic_groups),
            "filtered_science": stats([r for r in tech_groups if 220 <= r[-1] <= 300]),
            "filtered_culture": stats([r for r in civic_groups if 180 <= r[-1] <= 250]),
            "notes": "Base-cost sums only; not actual saved research after boosts, era rules or speed scaling. No prerequisite closure."}


def md_table(headers, rows):
    return "\n".join(["| " + " | ".join(map(str, headers)) + " |",
                       "|" + "---|"*len(headers)] +
                      ["| " + " | ".join(map(str, row)) + " |" for row in rows])


def run(data):
    definitions = [
        ("原版裸森林", {}),
        ("白银裸森林", {"civ":"silver"}),
        ("原版伐木场，建筑学", {"lumber":True}),
        ("原版伐木场，钢铁", {"lumber":True,"steel":True}),
        ("原版伐木场，控制论", {"lumber":True,"steel":True,"cybernetics":True}),
        ("原版园林，魅力", {"covered":True,"appeal":2}),
        ("白银园林，魅力", {"civ":"silver","covered":True,"appeal":2}),
        ("原版园林，惊艳", {"covered":True}),
        ("旧提案叠原版园林，惊艳", {"civ":"old","covered":True}),
        ("文美园林，双条件全满足", {"civ":"teddy_max","covered":True}),
        ("白银园林，惊艳", {"civ":"silver","covered":True}),
        ("白银园林，行会后，惊艳", {"civ":"silver","covered":True,"guilds":True}),
        ("原版园林＋避难所，惊艳", {"covered":True,"sanctuary":True}),
        ("文美园林＋避难所，双条件", {"civ":"teddy_max","covered":True,"sanctuary":True}),
        ("毛利园林＋避难所，保护地球后", {"civ":"maori","covered":True,"sanctuary":True}),
        ("白银园林＋避难所，行会后", {"civ":"silver","covered":True,"sanctuary":True,"guilds":True}),
    ]
    tiles = [{"name": name, **plot(data, **opts)} for name,opts in definitions]
    cities = []
    for label,pop,cov,opts in [
        ("4人口，园林期：3核心林地＋1外围伐木场",4,3,{}),
        ("4人口，魅力档保底：3核心林地＋1外围伐木场",4,3,{"appeal":2}),
        ("7人口，行会期：4核心林地＋3外围伐木场",7,4,{"guilds":True}),
        ("7人口，保护地球＋钢铁：4核心＋3外围",7,4,{"guilds":True,"sanctuary":True,"steel":True}),
    ]:
        rows = [city(data,c,pop,cov,**opts) for c in ("vanilla","teddy_max","maori","silver")]
        cities.append({"scenario":label,"rows":rows})
    heritage = legacy_budget(data)
    results = {"tile_rows": tiles, "city_scenarios":cities, "legacy_budget":heritage,
               "holy_site": {"four_forests_vanilla":2,"four_forests_silver":4,
                             "scripture_silver":8,"optional_work_ethic_production":8},
               "assumptions": {"city_center":{"food":2,"production":1},
                               "growth_modifier":-20,"one_preserve_cover":True,
                               "housing_amenity_growth_modifiers_excluded":True,
                               "free_worker_or_settler":False}}
    (DOCS/"balance-results.json").write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding="utf-8")
    parts = ["# 白银帝国 v0.2 林地模型\n",
             "由 `tools/balance_model.py` 生成。只计算实际工作地块；未加入宜居度百分比、住房惩罚、专家、总督、城邦、政策、信条和圣殿收益，除非单列说明。数值是预算，不是实机平衡结论。\n",
             "## 单格基准：平坦草原＋森林\n",
             md_table(["情形",*LABELS], [[r["name"],*(r[k] for k in FIELDS)] for r in tiles]),
             "\n草原丘陵在这些格子上再 +1 生产力。原版魅力档园林没有文化、魅力档避难所没有生产力。表中‘白银园林’额外生产力只作用于相邻、未改良森林；行会后再 +1。原版园林/避难所全部收益保留。\n",
             "## 4／7人口城市\n",
             "每座城只计一个保护区的覆盖；外围地块不吃园林/避难所。外围伐木场已使用建筑学/钢铁相应增益，白银在这些改良森林仍有 +1食物、+1文化。晚期毛利外围采用更有利的未改良森林。市中心固定2食物1生产力；每人口消费2食物；白银有效增长＝剩余粮食×0.8，其余文明不设增长修正。文美在惊艳场景采用所有工作格均满足两种条件的上限，魅力档不触发其能力。只计工作地块与市中心，不是城市面板完整总量；未计相同人口自带的科技/文化、宫殿、纪念碑、圣地或其建筑。行会场景在重商主义之前，毛利到重商主义后每个未改良林地再+1生产力，故该7人口布局会由18升到22生产力。\n"]
    names={"vanilla":"原版","teddy_max":"文美理想上限","maori":"毛利","silver":"白银 v0.2"}
    for section in cities:
        parts += ["\n### "+section["scenario"]+"\n",
                  md_table(["文明",*LABELS,"粮食盈余","有效增长"],
                           [[names[r["civ"]],*(r[k] for k in FIELDS),r["food_surplus"],r["effective_growth"]] for r in section["rows"]])]
    parts += ["\n## 圣地与信条单列\n",
              "4片森林：原版森林相邻2信仰，白银4信仰；挂经典翻倍相邻政策后为8。若玩家另有职业道德，则可再产生8生产力。这些数值未叠进城市表，不能当作无条件附赠。相邻普通区域、山脉及圣地建筑另算。\n",
              "## 随机遗产的名义成本\n",
              "2远古科技＋1古典科技；2远古市政中固定包含法典，另1项随机；另1古典市政随机，排除政治哲学。科技/市政分别抽整组；筛选带只计算本体成本，不补齐前置。\n",
              md_table(["池", "可选整组数", "最低", "最高", "平均"],
                       [[k,v["groups"],v["min"],v["max"],v["mean"]] for k,v in heritage.items() if isinstance(v,dict)]),
              "\n筛选目标：科技220–300，文化180–250基础成本。不能把基础成本总和直接换算为实际领先回合，尤里卡/鼓舞、时代、速度与解锁内容会改变收益。官方维京场景已有跳前置直接授予的先例；随机奖励的完整副作用仍待游戏原型。\n",
              "## 投资、重叠与边界\n",
              "原保护区基础54，白银候选27；实际区域成本随游戏进度增长，不能按27锤恒定计算。园林150、避难所440保持原价。三座保护区重复覆盖同一块地时，原版建筑收益可能按来源叠加；白银额外园林生产力设计为每地块最多一份，并需实机验证。低人口不能同时工作全部环形地块；新增林地、塔与工人充能也有投入。\n",
              "\n-20%增长没有抵消高食物带来的总体人口增长：本模型中白银有效增长仍高于原版。它是风格限制，不能独自承担平衡；也不限制纪念碑性购买移民。开局科技、先植树、圣殿和监视塔未纳入此张地块表的长期综合强度。\n"]
    (DOCS/"balance-model.md").write_text("\n".join(parts),encoding="utf-8")
    print(json.dumps({"tiles":len(tiles),"city_scenarios":cities,"legacy":heritage},ensure_ascii=False))


if __name__ == "__main__":
    ap=argparse.ArgumentParser()
    ap.add_argument("--refresh-baseline",action="store_true")
    ap.add_argument("--db",type=Path,default=DEFAULT_DB)
    args=ap.parse_args()
    data=refresh(args.db) if args.refresh_baseline or not SNAPSHOT.exists() else json.loads(SNAPSHOT.read_text(encoding="utf-8"))
    run(data)
