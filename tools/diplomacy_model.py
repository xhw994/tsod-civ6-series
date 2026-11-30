"""v0.4: Sacred Covenant pays White Silver alone; tower rate fixed to one.
2026-10-28: adds the Oath Ring wonder's diplomatic victory points; favor numbers unchanged."""
from pathlib import Path
import json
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
    print(json.dumps(result,ensure_ascii=False))

if __name__=='__main__':
    run()
