"""Assemble the initial-release balance document from current model outputs."""
from pathlib import Path
import json
from balance_model_v0_3 import table, FIELDS, LABELS

ROOT=Path(__file__).resolve().parents[1]
D=ROOT/'docs'


def run():
    b=json.loads((D/'balance-results.json').read_text(encoding='utf-8'))
    f=json.loads((D/'diplomacy-results.json').read_text(encoding='utf-8'))
    if b['version']!='0.4' or f['version']!='0.4':
        raise ValueError('Initial release requires the frozen v0.4 model outputs')
    names={'vanilla':'原版','maori':'毛利','russia':'俄国冻土','teddy':'文美双条件','silver':'白银'}
    def white(s): return next(r for r in s['rows'] if r['civ']=='silver')
    docs=[
        '# 白银帝国 · 模型与平衡计算（初版定稿）\n',
        '2026-10-27，10-28在§7补誓约石环的外交胜利点。将林地、俄罗斯、强化改良、文美、旅游、外交、人口与遗产预算合并到一个新文档。与[master plan](master-plan.md)相同，沿用已确认v0.4数字；不是新的平衡版本，也不是游戏实测报告。\n',
        '**读表须知**：本文表格按 v0.4 输入计算，与现行数值（[master plan](master-plan.md) §4、§6.2 与代码）有三处不同。现行是：①文明能力不给未改良林地生产力，相邻古树林 +3、行会再 +2、避难所再 +5；②未改良林地的 +3 文化 +2 信仰由“历史记录”触发（本文按保护地球）；③开局遗产全部随机、不送正在研究的法典，远古市政组合成本 200–290（本文 §8 按法典固定、180–250）。本文只用于看比较口径与量级，绝对数值以 master plan 为准。\n',
        '## 0. 复算与口径\n',
        '依次运行 `python tools/balance_model.py`、`python tools/diplomacy_model.py`、`python tools/build_balance_analysis.py`。前两者输出JSON，最后一条只从JSON构建本文。保存输入为[balance-baseline.json](balance-baseline.json)，输出为[balance-results.json](balance-results.json)与[diplomacy-results.json](diplomacy-results.json)。\n',
        '- 市中心统一固定2食物/1生产；只计实际工作地块，旅游另算未工作有效地块。\n'
        '- 森林本底/魅力建筑、伐木场科技成长均取保存的原版指定数据；俄国地块用冻土，不偷换成草原。\n'
        '- 六项收益直接相加仅为预算，不表示1金币等价1科技。旅游不是文化，也不是外国游客/回合。\n'
        '- 公共大地女神、人口自产、宫殿、总督、宜居度、圣地建筑、圣殿15%信仰和花园固定奖励未计入基础格比较。\n'
        '- 对比按独立对局可获得相应独占信条/奇观，不要求俄国和白银同局都拿职业道德。\n'
        '- 地图几何、实际科研/市政时点与建筑建造回合尚未模拟；相同高魅力/双邻接是假设，不是必定能排出的开局。\n',
        '## 1. 白银单格与成长\n',
        table(['状态',*LABELS,'六项合计'],[[r['name'],*(r[k] for k in FIELDS),r['raw_sum']] for r in b['tiles']]),
        '\n森林/雨林+1食物/+1文化，未改良+2生产；园林额外+1生产、行会提高至总额+2，避难所再+5。保护地球还给未改良林地+3文化/+2信仰。以上白银追加奖励每格各算一次。平草核心后期12锤、丘陵13锤；雨林另按本底及魅力，不直接套森林表。\n',
        '## 2. 4/7人口城市与区域机会成本\n',
        table(['布局',*names.values()],[[s['name'],*(next(r['production'] for r in s['rows'] if r['civ']==c) for c in names)] for s in b['scenarios']]),
        '\n表为生产力。4人口仅3格核心＋1格外围；7人口4核心＋3外围。白银后期外围选择未改良林地，文化/信仰更高，总生产58；仍可保留外围伐木场达到61，代价是该三格不再领取未改良奖励。毛利后期也选自然林，文美外围用符合双条件的伐木场。\n',
        '4人口通常可放两个计人口区域，7人口三个；先祖林地＋圣地已占两个。7人口的第三槽才可自由放学院/剧院等，因此不靠额外必建外交区域支撑本方案。文美电影厂路线还需剧院及其建筑投资；本比较给它完整旅游效果，未因建造成本把翻倍打折。\n',
        table(['建设项','俄国','白银'],[
            ['两区域基础成本','拉夫拉27＋保护区54＝81','圣地54＋先祖林地27＝81'],
            ['园林','150','150'],['避难所','440','440']]),
        '\n区域实际成本按进度上涨。避难所440不是保护地球一解锁就免费完成：建设期间核心仍用前一档生产；这是实机需记录的重要回收期。\n',
        '## 3. 完整俄罗斯核动力圣地\n',
        '六相邻冻土森林拉夫拉：极光之舞6＋森林相邻3＝9信仰；经典政策翻倍至18，职业道德镜像为18生产。白银4/6森林圣地分别4/6相邻，政策后8/12，职业道德对应8/12生产。\n',
        table(['布局','俄国土地＋18','白银土地＋8','白银土地＋12'],[[s['name'],s['russia_nuclear'],s['silver_four_woods'],s['silver_six_woods']] for s in b['scenarios']]),
        '\n前中期28/42对29/39为相近量级。后期白银林地产能更高，同时俄国仍有创教、伟人、扩地和不同城市经营优势。没有将“数学表相近”写成相同胜利回合。\n',
        '## 4. 强化矿山、采石场与伐木场\n',
        table(['终局样本',*LABELS,'地块合计','单独计鲁尔20%后的预算','白银31/预算'],[[r['name'],*(r[k] for k in FIELDS),r['raw_sum'],r['effective_budget'],r['silver_core_ratio']] for r in b['improved_plots']]),
        '\n高卢煤矿分解：平原丘陵2P＋煤2P＋满级矿4P＋鲁尔1P＋匠神1P＝10P，另1食/1文/1信；鲁尔城市20%单独给边际生产2，预算15。采石样本含石头、全部科技成长、银行业金币、石圈和鲁尔，预算13.2。白银核心31对这两种强叠加样本约2.07/2.35倍；没有再给白银加相同城市乘数。\n',
        '生产单项不是始终翻倍：加拿大强化矿早中期4/5P可与白银园林4/5P持平；后期7P对12P约1.71倍。含资源/鲁尔的极高锤矿可能更接近，白银靠食物、文化和信仰补足综合优势。只拿裸矿+1P做比较会低估原版。\n',
        '来源与成长节点见[强化改良研究](research-improvements-v0.4.md)，匠神+1P/+1信与城市百分比独立计算。\n',
        '## 5. 文美后期地块与城市\n',
        '文美采用较强的同格双条件：惊艳且邻森林/奇观+2文化，同时邻山/自然奇观+2科技。双方都计完整园林/避难所。\n',
        table(['后期7人口',*LABELS,'六项合计'],[[names[r['civ']],*(r[k] for k in FIELDS),r['raw_sum']] for r in b['scenarios'][-1]['rows'] if r['civ'] in ('teddy','silver')]),
        '\n核心森林31/19≈1.63，城市163/109≈1.495（约1.50）。白银科研低于文美，高生产/食物/文化/信仰维持外交文胜差异；不是每一类产出都乘1.5。若双方加相同公共收益，比例可能收敛。\n',
        '## 6. 额外旅游、公园与电影厂\n',
        '原版保护区及其建筑没有自身固定旅游。白银新增来源为 `P=Σ 3×max(林地魅力,0)`，每格只计一个先祖林地；国家公园旅游另按四格魅力相加。两种旅游均不要求工作，不把森林文化自动转换第二份旅游。\n',
        '标准布局每城4片合格邻林＋1座公园，园内部分地块可在保护区环外；双方原魅力A相同，文美有园城市再+1，并给电影厂+100%。按双方现代、电影厂已生效比较，时代具体判定对象见实现/审计，不从静态XML武断推断。\n',
        table(['共同A','白银保护区额外','白银公园','白银合计','文美公园含电影厂','比率'],[[r['appeal'],r['extra_preserve'],r['silver_park'],r['silver_total'],r['teddy_total'],r['ratio']] for r in b['tourism']]),
        '\n该布局为1.60–1.78倍。共同电脑/环保、开放边界/商路、巨作/独占奇观等未计；电影厂尚未生效时其对照值减半。\n',
        table(['魅力6：邻林数','公园数','白银旅游','文美含电影厂','比率'],[[r['woods'],r['parks'],r['silver_total'],r['teddy_total'],r['ratio'] if r['ratio'] is not None else '基准0'] for r in b['sensitivity']]),
        '\n目标1.5–2倍属于代表性布局。更多公园会提高共同来源，更多环林会提高白银专属来源，不能保证每种布局都落在区间。几何与同城归属也需要真实地图验证。\n',
        '## 7. 塔网经济与外交规模\n',
        '原版并非所有旅游改良都在保护地球统一成长：海滨/滑雪场按魅力，长城/城堡/莫艾等主要在飞行后转文化旅游，露天博物馆可达10文化/10旅游。白银固定在保护地球得到每塔6文化/6旅游，属中高档、不占人口的境外网络收益；损毁会暂停。\n',
        table(['城市','邻林/城','塔','保护区额外','每城一园','塔文化/旅游各','白银总旅游','文美同城公园含电影厂'],[[r['cities'],r['woods'],r['towers'],r['extra_preserve'],r['parks'],r['tower_tourism'],r['silver_total'],r['teddy_total']] for r in b['empire']]),
        '\n此表共同魅力6、每城一园。6城样本624/336≈1.86，更多环林更密集时可超过2；不据此追加上限或改动已定稿数值。塔数和外交观察国数独立。\n',
        '`神圣盟约支持/回合=F+2A+B`，F为宣友/盟友并集，A盟友数，B为完好境外塔邻接的不同外国主要文明数。只给白银；伙伴新增奖励0。\n',
        table(['情景','F','A','B','白银新增支持','伙伴新增'],[[r['name'],r['friends'],r['alliances'],r['observed_nations'],r['white_favor'],r['partner_bonus']] for r in f['scenarios']]),
        '\n原版政府/联盟等级/宗主/外交区/宝塔及惩罚另算。加拿大400旅游约4支持，瑞典标准速度每伟人一次50、每10回合一位相当于均值5，美国每万用槽1是比较量级，不代表外交胜利点。\n',
        f"**誓约石环（2026-10-28补）**：所有文明可建，建造者+{f['oath_ring']['dvp']}外交胜利点（胜利需{f['dvp_required']}点，占{f['oath_ring']['share_of_victory']:.0%}），并让每个同盟每回合额外获得同盟点数（{f['oath_ring']['alliance_points_text']}）。上表支持度数字不变。\n",
        table(['外交胜利点来源','点数','占胜利所需','备注'],[[s['name'],s['dvp'],f"{s['share_of_victory']:.0%}",s['note']] for s in f['dvp_sources']]),
        '\n议会决议、援助与紧急事件的胜利点未计；神圣盟约的支持度经议会投票间接转化，不重复折算。同盟基础增速需实测，暂不折算成提前回合。\n',
        '## 8. 人口制动与知识遗产\n',
        table(['布局','白银食物','消费后盈余','中性条件−20%后增长'],[[s['name'],white(s)['food'],white(s)['surplus'],white(s)['growth']] for s in b['scenarios']]),
        '\n−20%只是早期额外食物制动。真实增长与住房/宜居度/其他百分比叠加；不要求它限制整局城市数量，不追加移民罚价。马格努斯不耗人口晋升/纪念碑性照常。\n',
        table(['随机知识包','合格组合数','最小基础成本','最大基础成本','平均基础成本'],[[label,b['legacy'][key]['groups'],b['legacy'][key]['minimum'],b['legacy'][key]['maximum'],b['legacy'][key]['mean']] for key,label in [('science','2远古科技＋1古典'),('culture','法典＋1远古市政＋1古典')]]),
        '\n科技筛选220–300、市政180–250，排除政治哲学；法典固定20且占名额。组合均值不是实际领先回合；未补前置的完整节点价值、副奖励和开局地形相关性还需实机。\n',
        '## 9. 首版实机要补的模型\n',
        '按impl plan记录：神秘主义/园林/行会/保护地球/避难所/无线电真实到达回合；4/7人口工作分配；440锤避难所回收期；自然学家购买与公园几何；塔建造单位真实成本、到达外国边境的路程和损毁；圣殿500锤及花园30锤的机会成本；誓约石环的建成时点、被AI抢建的频率与同盟基础增速。单独测试0/1/2园、公园魅力4/6/8和标准/巨大地图支持交易。\n',
        '数学文档已复算，游戏运行结果仍为空。本轮保留已定玩法；实现验证后调整应写新记录，不覆盖历史输入伪装成一直如此。\n'
    ]
    (D/'balance-analysis.md').write_text('\n'.join(docs),encoding='utf-8')
    print('balance-analysis.md generated from frozen v0.4 JSON outputs')


if __name__=='__main__': run()
