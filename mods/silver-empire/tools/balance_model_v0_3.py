"""v0.3: strong forest economy, Russia's Work Ethic engine, and tourism budgets.

Read-only baseline input. Writes reports inside this project's docs directory.
All assembly comparisons are counterfactual separate games, not shared beliefs.
"""
from pathlib import Path
import json
import itertools
import statistics

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / 'docs'
FIELDS = ('food','production','culture','faith','science','gold')
LABELS = ('食物','生产力','文化','信仰','科技','金币')

def y(**kw):
    return {k:kw.get(k,0) for k in FIELDS}

def add(*args):
    return {k:sum(a[k] for a in args) for k in FIELDS}

def mul(a,n):
    return {k:a[k]*n for k in FIELDS}

def table(head,rows):
    return '\n'.join(['| '+' | '.join(map(str,head))+' |','|'+'---|'*len(head)]+
                     ['| '+' | '.join(map(str,r))+' |' for r in rows])

def native(data,civ,appeal,covered,sanctuary,lumber,steel):
    terrain='TERRAIN_TUNDRA' if civ=='russia' else 'TERRAIN_GRASS'
    out=y()
    found=False
    for r in data['terrain']:
        if r['TerrainType']==terrain:
            found=True
            out[r['YieldType'][6:].lower()]+=r['YieldChange']
    if not found:
        raise ValueError('Missing terrain baseline: '+terrain)
    for r in data['forest']:
        out[r['YieldType'][6:].lower()]+=r['YieldChange']
    if lumber:
        out['production']+=data['lumber'][0]['YieldChange']+int(steel)
    elif covered:
        allowed={'BUILDING_GROVE','BUILDING_SANCTUARY'} if sanctuary else {'BUILDING_GROVE'}
        for r in data['preserve']:
            if r['BuildingType'] in allowed and r['MinimumValue']<=appeal<=r['MaximumValue']:
                out[r['YieldType'][6:].lower()]+=r['YieldChange']
    return out

def plot(data,civ='vanilla',covered=False,sanctuary=False,guilds=False,
         mercantilism=False,appeal=4,lumber=False,steel=False):
    out=native(data,civ,appeal,covered,sanctuary,lumber,steel)
    if civ in ('silver','silver_v02'):
        out=add(out,y(food=1,culture=1,production=0 if lumber else (2 if civ=='silver' else 1)))
        if covered and not lumber:
            out['production']+=1+int(guilds)
            if sanctuary and civ=='silver': out['production']+=5
    elif civ=='maori' and not lumber:
        out['production']+=1+int(mercantilism or sanctuary)+2*int(sanctuary)
    elif civ=='russia':
        out=add(out,y(production=1,faith=1))
    elif civ=='teddy_max' and appeal>=4:
        out=add(out,y(culture=2,science=2))
    return out

def city(data,civ,pop,core,**kw):
    inside=plot(data,civ,covered=True,**kw)
    outer_lumber=not(civ=='maori' and kw.get('sanctuary'))
    outside=plot(data,civ,lumber=outer_lumber,**kw)
    total=add(y(food=2,production=1),mul(inside,core),mul(outside,pop-core))
    surplus=total['food']-2*pop
    return dict(civ=civ,population=pop,covered_workers=core,**total,
                surplus=surplus,effective_growth=round(max(0,surplus)*(.8 if civ.startswith('silver') else 1),2))

def legacy(data):
    at=[r for r in data['techs'] if r['era']=='ERA_ANCIENT']
    ct=[r for r in data['techs'] if r['era']=='ERA_CLASSICAL']
    ac=[r for r in data['civics'] if r['era']=='ERA_ANCIENT' and r['id']!='CIVIC_CODE_OF_LAWS']
    cc=[r for r in data['civics'] if r['era']=='ERA_CLASSICAL' and r['id']!='CIVIC_POLITICAL_PHILOSOPHY']
    tech=[a['cost']+b['cost']+c['cost'] for a,b in itertools.combinations(at,2) for c in ct]
    civic=[20+a['cost']+c['cost'] for a in ac for c in cc]
    def stat(v):return dict(groups=len(v),minimum=min(v),maximum=max(v),mean=round(statistics.mean(v),2))
    return dict(science=stat([v for v in tech if 220<=v<=300]),culture=stat([v for v in civic if 180<=v<=250]))

def run():
    data=json.loads((DOCS/'balance-baseline.json').read_text(encoding='utf-8'))
    definitions=[('原版裸林',{}),('白银v0.3裸林',{'civ':'silver'}),
        ('原版园林，惊艳',{'covered':True}),
        ('白银v0.3园林，魅力',{'civ':'silver','covered':True,'appeal':2}),
        ('白银v0.3园林，惊艳',{'civ':'silver','covered':True}),
        ('白银行会后园林',{'civ':'silver','covered':True,'guilds':True}),
        ('毛利保护地球后园林＋避难所',{'civ':'maori','covered':True,'sanctuary':True}),
        ('白银v0.2园林＋避难所',{'civ':'silver_v02','covered':True,'guilds':True,'sanctuary':True}),
        ('白银v0.3园林＋避难所',{'civ':'silver','covered':True,'guilds':True,'sanctuary':True})]
    tiles=[dict(name=name,**plot(data,**kw)) for name,kw in definitions]
    scenarios=[]
    for name,pop,core,kw in [
        ('4人口，3核心园林森林＋1外围伐木场',4,3,{}),
        ('7人口，行会后，4核心＋3外围伐木场',7,4,{'guilds':True}),
        ('7人口，保护地球＋钢铁后，4核心＋3外围',7,4,{'guilds':True,'sanctuary':True,'steel':True})]:
        rows=[city(data,c,pop,core,**kw) for c in ('vanilla','maori','russia','silver_v02','silver')]
        ru=next(r for r in rows if r['civ']=='russia')
        white=next(r for r in rows if r['civ']=='silver')
        assembly=dict(russia_base=ru['production'],russia_aurora_faith=18,
                      russia_work_ethic_production=ru['production']+18,
                      silver_four_woods_work_ethic=white['production']+8,
                      silver_six_woods_work_ethic=white['production']+12)
        scenarios.append(dict(name=name,rows=rows,assembly=assembly))
    tourist=[]
    for cities,woods,towers in [(4,4,4),(6,4,8),(8,5,12),(10,6,20)]:
        tourist.append(dict(cities=cities,eligible_forests_per_preserve=woods,towers=towers,
                            preserve_tourism=3*cities*woods,tower_culture=2*towers,
                            tower_tourism=2*towers,total_raw_tourism=3*cities*woods+2*towers))
    out=dict(version='0.3',tiles=tiles,scenarios=scenarios,tourism=tourist,legacy=legacy(data),
        assumptions=dict(center='fixed 2 food / 1 production for all',
            silver_growth=-20,holy_sites_excluded_from_land_only=True,
            russia_tundra_forest_lavra='6 tundra + 6 woods: (6+3)*2=18',
            tourism_requires_worked_population=False,tower_tourism_after_conservation=2,
            preserve_tourism_per_eligible_forest_after_conservation=3))
    (DOCS/'balance-results.json').write_text(json.dumps(out,ensure_ascii=False,indent=2),encoding='utf-8')
    names=dict(vanilla='原版',maori='毛利',russia='俄罗斯冻土',silver_v02='白银v0.2',silver='白银v0.3')
    sections=['# 白银帝国 v0.3：林地、核动力圣地与旅游模型\n',
        '由 `tools/balance_model.py` 或 `balance_model_v0_3.py` 从保存的原版输入重算。目标为外交＋文化胜利、强势经营文明；毛利保留为次级对照，俄罗斯优化宗教组合为主要机制基准。没有以数学表代替实机胜利节奏。\n',
        '## 1. 单格收益\n',table(['状态',*LABELS],[[r['name'],*(r[k] for k in FIELDS)] for r in tiles]),
        '\n白银未改良林地基础生产奖励由+1升为+2；园林保持额外+1、行会后总额+2；避难所再给相邻未改良林地额外+5生产力，保留原版全部收益。同一白银额外奖励每格只计一次。\n',
        '## 2. 同布局土地生产力\n',
        table(['阶段','原版','毛利','俄罗斯冻土，仅土地','白银v0.2','白银v0.3'],
              [[s['name'],*(next(r for r in s['rows'] if r['civ']==c)['production'] for c in names)] for s in scenarios]),
        '\n4人口只工作3格核心＋1格外围，7人口只工作4格核心＋3格外围。没有把6格全算成工作格。相邻都按惊艳设定；额外生产力本身不要求惊艳。地块基础用平坦草原，俄罗斯用平坦冻土及其+1生产/+1信仰能力。市中心各固定2食物1生产力；不另假设俄罗斯中心的地形/能力处理顺序。晚期毛利外围用产能更优的未改良林地。行会阶段在重商主义前，后者会再给毛利4格核心各+1生产力。\n',
        '## 3. 核动力圣地，明确加进组合\n',
        '俄罗斯6个相邻冻土格有极光之舞+6信仰；这6格同时为森林再+3，基础相邻9；经典政策+100%后18，职业道德再给18生产力。白银正常圣地4森林为4、政策后8；6森林为6、政策后12。下表各自都有保护区＋圣地，按独立对局均能获得职业道德的反事实对照；不声称两国能同时创立该独占信条。\n',
        table(['阶段','俄国土地','俄国＋核动力圣地','白银＋4森林职业道德','白银＋6森林职业道德'],
              [[s['name'],s['assembly']['russia_base'],s['assembly']['russia_work_ethic_production'],
                s['assembly']['silver_four_woods_work_ethic'],s['assembly']['silver_six_woods_work_ethic']] for s in scenarios]),
        '\n两套都需要宗教和政策。俄罗斯半价拉夫拉＋普通保护区的区域基础成本27+54；白银普通圣地＋半价先祖林地是54+27，基础合计相同，园林均150。实际成本随进度变化。俄国另有创教、伟人及土地优势，白银另有额外食物文化、知识遗产、先植树和外交；表格没有将这些强行折算成生产力。\n',
        '## 4. 有效人口增长\n',
        table(['阶段','白银食物','消费后盈余','-20%后有效增长'],
              [[s['name'],next(r for r in s['rows'] if r['civ']=='silver')['food'],
                next(r for r in s['rows'] if r['civ']=='silver')['surplus'],
                next(r for r in s['rows'] if r['civ']=='silver')['effective_growth']] for s in scenarios]),
        '\n-20%定位为初期额外食物的制动，不要求它限制整局城市数量。马格努斯相关晋升和纪念碑性等扩张手段不在这里重复扣除；不再据其无法阻止晚期扩张否定这项特色。\n',
        '## 5. 保护地球后的旅游\n',
        '候选：先祖林地本体每相邻一格己方未改良森林/雨林产生3旅游，最多计6格，同一林地不跨多个保护区重复计入；有效境外塔各给建造者2文化和2旅游。两者不要求人口工作。塔经济归属须原型验证并显式归集给建造者。\n',
        table(['保护区城市','每区有效林地','塔数','保护区旅游','塔文化','塔旅游','合计基础旅游'],
              [[r['cities'],r['eligible_forests_per_preserve'],r['towers'],r['preserve_tourism'],r['tower_culture'],r['tower_tourism'],r['total_raw_tourism']] for r in tourist]),
        '\n这是基础旅游，不含国家公园、巨作、奇观、摇滚乐队、电脑/环保等修正及对每个文明的边界/商路修正。不是每回合外国游客数，也没有将防御文化等同旅游。领地林地数和工作林地数分别记账。\n',
        '## 6. 输入与复算边界\n',
        '原版输入来自只读缓存并与官方XML指定行核对，见 `balance-baseline.json`。俄罗斯组合另由作者本人撰写的Steam攻略及官方信条/政策数据交叉确认。所有原版魅力档收益、伐木场时代成长都保留。零住房/宜居度等额外修正只用于固定横向预算；实际强度需带完整叠加进游戏测试。\n']
    (DOCS/'balance-model.md').write_text('\n'.join(sections),encoding='utf-8')
    print(json.dumps({'version':'0.3','land_production':[next(r['production'] for r in s['rows'] if r['civ']=='silver') for s in scenarios],
                      'russia_nuclear':[s['assembly']['russia_work_ethic_production'] for s in scenarios],
                      'tourism':tourist},ensure_ascii=False))

if __name__=='__main__':run()
