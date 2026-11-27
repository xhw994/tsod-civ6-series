"""Reproduce the proposed friendship/alliance/foreign-watchtower Favor budget."""
from pathlib import Path
import json

ROOT=Path(__file__).resolve().parents[1]
DOCS=ROOT/'docs'

def table(h,rows):
    return '\n'.join(['| '+' | '.join(map(str,h))+' |','|'+'---|'*len(h)]+
                     ['| '+' | '.join(map(str,r))+' |' for r in rows])

def rate(friends,allies,nations,tower_rate):
    if not(0<=allies<=5 and allies<=friends):raise ValueError('Invalid relationship counts')
    return friends+2*allies+tower_rate*nations

def run():
    cases=[]
    for name,foreign,friends,allies,borders in [
        ('初期：3宣友、2国塔网',7,3,0,2),
        ('中期：4友好对象含2盟友、3国塔网',7,4,2,3),
        ('后期：6友好对象含4盟友、6国塔网',7,6,4,6),
        ('标准8人理想上限',7,7,5,7),
        ('巨大12人理想上限',11,11,5,11)]:
        a=rate(friends,allies,borders,1);b=rate(friends,allies,borders,2)
        cases.append(dict(name=name,foreign_major_count=foreign,friend_union=friends,alliances=allies,
                          monitored_nations=borders,relationships=friends+2*allies,
                          tower_one=a,tower_two=b,thirty_turn_one=30*a,thirty_turn_two=30*b))
    comparison=[
        dict(name='加拿大，100/400/1000基础旅游',ability_rates=[1,4,10],basis='每100旅游+1支持/回合，紧急事件/竞赛奖励另算'),
        dict(name='瑞典，每20/10/5回合招募一伟人',ability_rates=[2.5,5,10],basis='标准速度每伟人一次+50，表内为长期摊销'),
        dict(name='美国，2/3/4万用槽',ability_rates=[2,3,4],basis='每万用槽+1/回合，属于文明能力'),
        dict(name='外交区，3/5/7个外国使团或大使馆',ability_rates=[3,5,7],basis='普通区域原版来源，白银也可另建，不是其领袖独占')]
    result=dict(formula='F_union + 2*A + q*B',scenarios=cases,comparisons=comparison,
                baseline_excluded=['government','native alliance income','suzerains','diplomatic quarter','pagodas','penalties'],
                native_alliance_levels_note='parameter and text suggest level-scaled income; verify level 1/2/3 in game')
    (DOCS/'diplomacy-results.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    parts=['# 白银 v0.3 外交支持模型\n',
        '外交支持是议会货币，不是外交胜利点。此表只数白银领袖新增来源，原版政府、联盟、宗主、外交区等另算。\n',
        '## 1. 明确公式\n',
        '`新增支持/回合 = F + 2A + qB`。F为宣布友谊或正式联盟的不同主要文明并集，A为其中的盟友数量，B为仍完好的境外塔邻接到的不同存活外国主要文明数，q=1或2。一个盟友在F中计1，再额外计2，共3。多个塔观察同国只计一次；单塔观察两国可计两国。城邦不混入当前模型。\n',
        table(['情景','F','A','B','关系部分','塔每国1：合计','塔每国2：合计','30回合积累，1档/2档'],
              [[r['name'],r['friend_union'],r['alliances'],r['monitored_nations'],r['relationships'],r['tower_one'],r['tower_two'],str(r['thirty_turn_one'])+'/'+str(r['thirty_turn_two'])] for r in cases]),
        '## 2. 原版量级\n',
        table(['来源','三个参照情景的额外支持/回合','说明'],[[r['name'],' / '.join(map(str,r['ability_rates'])),r['basis']] for r in comparison]),
        '\n联盟按其原版规则已经提供支持；本提案的3/盟友属于额外加成，不抵扣原版。参数与文本支持联盟收益随等级变化，但本模型不将未实机核过的等级值混进领袖公式。\n',
        '## 3. 判断\n',
        '保留友谊1、联盟再2。标准图关系满配的17已高于多数直接给支持的原版能力；塔每国1的完整额外24属于很强外交文明。每国2则到31，巨大图可到43，前期售卖支持也可能强化经济。建议首测q=1，q=2作为同模型的强化档，不另加任意全国总上限。两档都不直接发外交胜利点。\n',
        '外交区、宝塔和旅游路线可继续叠加，属于用户要求的组合玩法；不把同一来源在两个栏目重复计算。先测试普通对局，AI宣友难度、玩家数、外交惩罚和支持交易会改变实际收益。\n',
        '## 4. 原版证据\n',
        '官方Expansion2 GlobalParameters给联盟和宗主的基础参数1；Canada/Sweden/America的英文能力描述与修正用于上表，Ethiopia包外交区文字明确使团/大使馆支持。甘地GS描述与静态数据的支持条目存在待核实差异，因此未拿来当已确认基准。美国条目是开国元勋文明能力，不是林肯个人能力。\n']
    (DOCS/'diplomacy-model.md').write_text('\n'.join(parts),encoding='utf-8')
    print(json.dumps({'scenarios':cases},ensure_ascii=False))

if __name__=='__main__':run()
