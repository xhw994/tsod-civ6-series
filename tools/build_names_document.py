"""Curate the default naming pool from the checked breadth-search report."""
from pathlib import Path
import json,re
D=Path(__file__).resolve().parents[1]/'docs'

def run():
    source=(D/'research/names-places-breadth.md').read_text(encoding='utf-8')
    records={}
    for line in source.splitlines():
        if re.match(r'^\|\s*\d+\s*\|',line):
            fields=[x.strip() for x in line.strip('|').split('|')]
            records[int(fields[0])]=fields
    chosen=[3,1,2,5,6,7,9,10,11,12,13,14,15,16,36,38,42,47,40,37,39,41,43,46,44,45,48,49,50,51,54,52,53,55,56]
    pool=[]
    overrides={2:'回流',13:'112号哨站'}
    for n in chosen:
        row=records[n]
        kind=row[3].replace('同上；',f'人物姓名借用（{row[1]}）；')
        pool.append(dict(name=overrides.get(n,row[2]),origin=row[1],kind=kind,source=row[5],research_id=n))
    pool.append(dict(name='克罗南',origin='克罗南卿',kind='白银王庭大臣姓名借用；非原著城市',source='卷5第1310章《崛起》14938–14950行；见王庭对白报告',research_id=None))
    for name,n in [('蕾尔娜',60),('菲尔娜',59),('白霜',59)]:
        row=records[n]
        pool.append(dict(name=name,origin=row[1],kind='用户授权借名；原文未确证白银国籍/亚种，不写作当代王庭成员',source=row[5],research_id=n))
    assert len(pool)==39 and len({x['name'] for x in pool})==39
    for i,row in enumerate(pool,1): row['proposed_loc']=f'LOC_CITY_NAME_TSOD_SILVER_{i:03}'
    # 2026-10-28: hand-drawn island map names go right after the two confirmed cities.
    # Original 39 keep LOC 001-039; map names take 040+; display order is independent of LOC.
    map_src='素材库`徽记与地图/49ffcccf….jpg`白银主岛手绘地图'
    map_names=[
        ('风谷城','主岛城市，地图圆点（Wind-Valley City）','王城以西'),
        ('蓝港','主岛北岸港口，地图圆点；航线通往提丰莫比乌斯（Blue Port）','北岸东段'),
        ('劳瑞林','主岛城市，地图圆点（Laurelin）','东北'),
        ('法拉斯','主岛北岸港口，地图圆点；航线另一端为海崖港（Falas）','北岸中段'),
        ('瑟兰杜门','主岛城市，地图圆点（Thuland Duman）','北部，近归乡者长桥南端'),
        ('埃斯提兰德','主岛城市，地图圆点（Esteland）','西北'),
        ('月亮谷',None,'中部'),
        ('黛眉鸟城','主岛城市，地图标City（Black-Bird City）','西南'),
        ('诺多','主岛南岸城市，地图圆点（Noido）','南岸，移民海岸以东'),
        ('南海城','主岛南岸城市，地图圆点（South-Sea City）','南岸'),
        ('鲸歌城','主岛城市，地图圆点（Whale-Song City）','东南'),
        ('白湖','主岛湖泊名借用，地图无城市圆点（White Lake）','南部'),
        ('海崖港','航线另一端的港口，不在主岛，归属未标（Sea-Cliff Port）','地图左上角边缘')]
    existing={r['name']:r for r in pool}
    mapped=[]
    next_loc=40
    for name,kind,where in map_names:
        if name in existing:
            row=existing[name]
            row['source']+=f'；亦见{map_src}（{where}）'
        else:
            row=dict(name=name,origin=name,kind=kind,source=f'{map_src}（{where}）',research_id=None,
                     proposed_loc=f'LOC_CITY_NAME_TSOD_SILVER_{next_loc:03}')
            next_loc+=1
        mapped.append(row)
    taken={r['name'] for r in mapped}
    pool=pool[:2]+mapped+[r for r in pool[2:] if r['name'] not in taken]
    assert len(pool)==51 and len({x['name'] for x in pool})==51
    (D/'names-pool.json').write_text(json.dumps(dict(status='draft naming pool; no game database changes',cities=pool),ensure_ascii=False,indent=2),encoding='utf-8')
    from balance_model_v0_3 import table
    rows=[[i,r['name'],r['kind'],r['source']] for i,r in enumerate(pool,1)]
    reserve=[records[n] for n in (4,22,23,25,26,27,28,29,30,31,32,33,34)]
    text=['# 白银帝国 · 城市、人物与风味命名池\n',
        '2026-10-27，10-28补入主岛手绘地图。配套master §11。原著优先、地点可借、人物可拆；这里是内容候选及来源，不是在声称原著有51座命名城市。默认顺序：两处明确城市，再接主岛手绘地图的地名，再用原著地理/据点与姓名补足。尚未写入游戏数据库。\n',
        '## 1. 证据与使用边界\n',
        '广搜报告共60项：21地点、13设施/编制、22人物姓名成分、4外支系/未定国籍借名。全文见[地名广搜](research/names-places-breadth.md)，另有[王庭人物](research/court-dialogue-breadth.md)与[军制/自然题材](research/temple-nature-breadth.md)。代理报告115处地名卷章行引证经程序回溯标题检查，已修正卷号/跨章/徽记出处等错配。未把广搜称为逐章精读。\n',
        '- 精灵王城是原文称法，未找到另一个正式首都专名；精灵王庭是宫廷/建筑，不自动等于城市正式名。\n'
        '- 归乡者之桥与归乡者长桥为同一地标，默认只取前者。回流街区缩为回流属于借名，不是发现另一座城。\n'
        '- 林海防线/蓝岩丘陵等保留共用边境标签，远行者/112号哨站保留境外驻地标签。\n'
        '- 白霜姐妹按用户授权可拆名，不因其反派经历排除借名；也不伪造白银亚种/籍贯或当代王庭任职。\n'
        '- 泛称南部海峡/北湖/王城河等未有正式专名，放研究报告，不优先挤入默认池；不造古精灵语名称凑数。\n'
        '- 主岛手绘地图（同人图，用户10-28确认可用）提供12个新地名，排在两处明确城市之后；月亮谷原著与地图都有，挪到地图组。圆点城市、湖名（白湖）与航线另一端（海崖港，不在主岛）分别标注。地图上的英文只作参考，不当英译定稿。\n',
        '## 2. 默认城市名候选（51个）\n',table(['顺序','显示名','原文性质/归属','来源'],rows),
        '\n机读池为[names-pool.json](names-pool.json)。原39个保持LOC 001–039，10-28加入的地图名接040–051；显示顺序与LOC编号无关。英文翻译和音译后续逐项校订，不从同人图上的英文直接推导所有原著地名。\n',
        '## 3. 备用：设施、组织和编制意象\n',
        '下列适合扩充城市名、军团名、项目/百科和市民人名；不是新增特色单位的承诺，也不是小说已存在的行政城市。当前未纳入默认城市池，以免圣殿/花园和玩法实体混淆。\n',
        table(['原文名','性质','来源'],[[r[1],r[3],r[5]] for r in reserve]),
        '## 4. 人物池与身份\n',
        table(['人物/姓名','确认身份','使用建议'],[
            ['贝尔塞提娅·晨星','白银女皇','领袖；晨星已借作城名'],
            ['瓦伦迪安·金谷','首辅大臣','内政/外交引言；不是龙族'],
            ['薇兰妮亚·白银之星','大星术师','遗产/工程/花园说明'],
            ['伊莲·凡娜','女皇近侍，陪同留守','忠诚与战场温度；她的台词不冒充女皇'],
            ['索尼娅·霜叶、希瓦·远行者','高阶信使/大使、女王特使','外交/塔网人物'],
            ['索尔德林·霜叶、贝尔娜·轻风','游侠/旅人，白银出身','侦察/归乡风味；分别有漫长游历'],
            ['洛玛尔、莎娜','将军','将领/军团命名，不补造封地'],
            ['赛丽亚、奎尔多安','女伯爵、伯爵，正文提及较少','只借名字与已知爵位'],
            ['基多恩、姬莉叶','贤者、信使长','市民/信使姓名'],
            ['克罗南','危机中提出亲赴地表断后的王庭大臣','保留卿称，不擅升首辅'],
            ['荆棘之心','德鲁伊导师/贤者称号','可借人名；不是确证内阁官员'],
            ['班纳','魔导师，塔故障调查资料回传相关','候选人名；更多履历未展开'],
            ['蕾尔娜/菲尔娜·白霜','古代精灵德鲁伊姐妹，亚种/国籍未证','授权借名；非现役王庭人物']]),
        '\n市民男/女池若引擎要求分开，只按原文性别证据填，未明者暂存中性候选。军队/将军名可借给市民命名，但百科仍说明原身份；不新增伟人机制。\n',
        '## 5. 不放入默认白银本土池\n',
        table(['素材','原因','仍可用在哪'],[
            ['风歌城、苔木林','灰精灵/奥古雷来源，非白银本土','异支系百科或外交背景'],
            ['奥德里斯、洛林、卡尔','高岭国王/王储/将领','盟军与防线场景'],
            ['罗塞塔、裴迪南、玛蒂尔达','提丰人物','系列定向对白'],
            ['贝尔提拉','万物终亡会人物；与贝尔塞提娅不是同人','排雷；不替女皇配图'],
            ['索林卫队/远征军、尘世黎明号','塞西尔体系','盟军及时代对照']]),
        '## 6. 美术/音乐词汇池\n',
        '绿底银纹、魔法丝线光尘；白色流线城体、河道、高架桥和悬空王庭；轻合金桥梁；浅蓝/淡白反重力光环、银白覆甲与升降天线；叶枝徽记用于德鲁伊身份；乡野童谣有森林风、孤塔与鸟意象。叶枝徽记不自动等于国徽，童谣不是确证国歌。来源详见广搜报告末节与[素材缺口](assets-needed.md)。\n',
        '## 7. 本地原文\n',
        '卷号映射到 `C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/小说/1-《黎明之剑》（校对版全本）作者：远瞳.txt` 至6卷对应文件。表内行号为对应文件1-based，不能把跨卷总行号混入。\n']
    (D/'names.md').write_text('\n'.join(text),encoding='utf-8')
    print(f'names.md: {len(pool)} unique default candidates; {len(reserve)} reserve entries')

if __name__=='__main__': run()
