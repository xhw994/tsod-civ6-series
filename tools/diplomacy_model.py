"""v0.4: Sacred Covenant pays White Silver alone; tower rate fixed to one.
2026-10-28: adds the Oath Ring wonder's diplomatic victory points; favor numbers unchanged."""
from pathlib import Path
import json
from balance_model_v0_3 import table
DOCS = Path(__file__).resolve().parents[1] / 'docs'

DVP_REQUIRED = 20  # Expansion2_GlobalParameters.xml:72

def rate(friends, allies, nations):
    if not 0 <= allies <= min(5, friends):
        raise ValueError('Invalid relationship counts')
    return friends + 2*allies + nations

def run():
    rows=[]
    for label,f,a,b in [('初期',3,0,2),('中期',4,2,3),('后期',6,4,6),('标准8人理想上限',7,5,7),('巨大12人理想上限',11,5,11)]:
        rows.append(dict(name=label,friends=f,alliances=a,observed_nations=b,white_favor=rate(f,a,b),partner_bonus=0))
    dvp_sources=[
        dict(name='自由女神像（官方奇观）',dvp=4,unlock='官方奇观',note='STATUELIBERTY_DIPLOVP'),
        dict(name='誓约石环（本mod，所有文明可建）',dvp=2,unlock='外交事务',note='照摩诃菩提寺；另有同盟点数加速'),
        dict(name='摩诃菩提寺（官方奇观）',dvp=2,unlock='神学',note='MAHABODHI_DIPLOVP，另送2使徒'),
        dict(name='布达拉宫（官方奇观）',dvp=1,unlock='官方奇观',note='POTALA_DIPLOVP，另加1外交政策槽'),
        dict(name='全球变暖缓解（官方市政）',dvp=1,unlock='市政',note='CIVIC_MITIGATION_GRANT_DIPLOVP')]
    for s in dvp_sources: s['share_of_victory']=round(s['dvp']/DVP_REQUIRED,2)
    oath=dict(dvp=2,share_of_victory=round(2/DVP_REQUIRED,2),
              alliance_points_amount=1,alliance_points_text='+0.25/回合（照民主兵工厂官方文本）',
              official_alliance_params=dict(level_two_xp=320,level_three_xp=960,points_multiplier=4),
              recipient='builder only; any civilization can build')
    result=dict(version='0.4',ability_name='神圣盟约',formula='F_union + 2*A + B',recipient='White Silver player only',scenarios=rows,
                amendments=['2026-10-28 誓约石环：+2外交胜利点、同盟点数加速；外交支持度数字不变'],
                dvp_required=DVP_REQUIRED,dvp_sources=dvp_sources,oath_ring=oath)
    (DOCS/'diplomacy-results.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    report=['# 白银帝国 v0.4：神圣盟约外交支持模型\n',
        '**所有新增收益只归白银玩家；签约对象和盟友不因本能力获得奖励。** 原版联盟双方原有收益照常。\n',
        '`新增外交支持/回合 = F + 2A + B`。F是已宣布友谊或正式联盟的不同主要文明并集；A是其中盟友数；B是完好境外塔六邻格触及的不同存活外国主要文明数。盟友作为计数对象，为白银贡献1+2=3点；这不代表奖励发给盟友。\n',
        '塔固定每国1点，删除2点强化档。多塔同国只算一次，单塔邻两国可各算一次；城邦不计。\n',
        table(['场景','F','A','B','白银新增支持/回合','签约方新增奖励'],[[r['name'],r['friends'],r['alliances'],r['observed_nations'],r['white_favor'],r['partner_bonus']] for r in rows]),
        '\n只计领袖新增来源。原版政府、联盟等级、宗主、外交区、宝塔及外交惩罚另算；外交支持不是外交胜利点。加拿大每100旅游给1支持、瑞典标准速度招募伟人一次50、美国每万用槽1的基准沿用v0.3官方核验，详见机制审计。标准满配24仍属很强外交能力，无需再提高塔单价。\n',
        '## 誓约石环：外交胜利点（2026-10-28补）\n',
        f'风云变幻外交胜利需{DVP_REQUIRED}点。誓约石环给建造者+2，占{oath["share_of_victory"]:.0%}，与摩诃菩提寺同档；所有文明都能建，别人先建成时白银拿不到。上表外交支持度数字不变。\n',
        table(['来源','外交胜利点','占胜利所需','解锁','备注'],[[s['name'],s['dvp'],f"{s['share_of_victory']:.0%}",s['unlock'],s['note']] for s in dvp_sources]),
        '\n世界议会决议、援助请求与紧急事件的胜利点未计入；神圣盟约的大量支持度会通过议会投票间接转成胜利点，本表不重复折算。\n',
        f'同盟点数：每个同盟每回合额外Amount=1，官方文本为+0.25/回合。官方参数为同盟2级{oath["official_alliance_params"]["level_two_xp"]}、3级{oath["official_alliance_params"]["level_three_xp"]}、倍率{oath["official_alliance_params"]["points_multiplier"]}；每回合的基础增速不在参数表里，需实测，因此不折算成提前多少回合。\n']
    (DOCS/'diplomacy-model.md').write_text('\n'.join(report),encoding='utf-8')
    print(json.dumps(result,ensure_ascii=False))

if __name__=='__main__':
    run()
