"""Curate dialogue drafts and verify quoted fragments in the local novel."""
from pathlib import Path
import json,re
from balance_model_v0_3 import table

ROOT=Path(__file__).resolve().parents[1]
D=ROOT/'docs'
import sys
sys.path[:0] = [str(p / "tools") for p in ROOT.parents if (p / "AGENTS.md").is_file()][:1]
import paths
REF=paths.library()/'小说'

def run():
    text=(D/'research/court-dialogue-breadth.md').read_text(encoding='utf-8')
    block=text.split('## 四、')[1]
    quotes=[]
    volumes={i:next(REF.glob(f'{i}-*.txt')).read_text(encoding='utf-8-sig').splitlines() for i in range(1,7)}
    for line in block.splitlines():
        if not line.startswith('|') or '| 卷' not in line: continue
        fields=[x.strip() for x in line.strip('|').split('|')]
        match=re.search(r'卷([1-6])，第(\d+)章《(.+?)》，(\d+)行',fields[3])
        if not match: continue
        vol,chapter,title,n=int(match[1]),int(match[2]),match[3],int(match[4])
        quote=fields[1][1:-1] if fields[1].startswith('“') and fields[1].endswith('”') else fields[1]
        assert quote in volumes[vol][n-1],(vol,n,quote)
        header=next(x for x in reversed(volumes[vol][:n]) if re.match(r'^\s*第\d+章',x))
        assert int(re.search(r'第(\d+)章',header)[1])==chapter,(vol,n,header)
        quotes.append(dict(id=f'Q{len(quotes)+1:02}',quote=quote,context=fields[2],source=fields[3],volume=vol,line=n,speaker='贝尔塞提娅'))
    for quote,n,context in [
        ('帝国的根基不是群星圣殿，帝国的根基是每一个白银精灵。',14952,'回应老臣舍不得圣殿，强调人民才是国家根基'),
        ('执行撤离计划，这是白银女皇的命令',14955,'命令军民撤离，随后由自己留下操控圣殿'),
        ('我们是文明古国',14980,'伊莲询问值得与否，女皇以大国责任回应'),
        ('大国重任。',14980,'与上一句同一处，适合简短坠毁提示')]:
        assert quote in volumes[5][n-1]
        quotes.append(dict(id=f'Q{len(quotes)+1:02}',quote=quote,context=context,source=f'卷5第1310章《崛起》{n}行',volume=5,line=n,speaker='贝尔塞提娅'))
    # 2026-10-28: three quotes approved after the independent-plan comparison.
    for quote,vol,chapter,title,n,context in [
        ('原来背后没有站着神，我们也可以是正统。',5,1075,'不曾记载的历史',2445,'高文问皇室为何不像秘教那样造神；她答神明离开后才发现没有神也能保持正统'),
        ('学习并进步，这从来不是一件耻辱的事',6,1409,'善后与恢复联系',4878,'伊莲说众人对向塞西尔学回反重力引擎感到别扭，女皇如此回应'),
        ('高文叔叔，茶凉了。',5,1075,'不曾记载的历史',2450,'讲完皇室秘史后把红茶推向高文；只对高文使用')]:
        assert quote in volumes[vol][n-1],(vol,n,quote)
        header=next(x for x in reversed(volumes[vol][:n]) if re.match(r'^\s*第\d+章',x))
        assert int(re.search(r'第(\d+)章',header)[1])==chapter,(vol,n,header)
        quotes.append(dict(id=f'Q{len(quotes)+1:02}',quote=quote,context=context,source=f'卷{vol}第{chapter}章《{title}》{n}行',volume=vol,line=n,speaker='贝尔塞提娅'))
    assert len(quotes)==21
    # All following dialogue is new adaptation, not a quotation of the novel.
    drafts=[
        ('FIRST_MEET','初次见面','我是贝尔塞提娅·晨星，白银帝国的女皇。请不必拘束；我们有很多事情可以当面谈谈。','Q01/Q02/Q08','把与旧识重逢的礼节迁移到陌生领袖，不使用“高文叔叔”'),
        ('VISIT_RECIPIENT','邀请来首都','欢迎你来精灵王城。穿过林海，你会看见我们保留下来的过去，也会看见我们正在准备的未来。','王城景观：卷5第1043章645–648行','景观改写'),
        ('NO_MANS_INFO_EXCHANGE','交换首都位置','让我们的信使知道彼此的王庭在哪里。可靠的联络，是一切合作的开始。','塔网：卷2第304–305章','场景改写'),
        ('GREETING','问候','我在听。是前线的消息，还是新的合作提议？','Q03/Q13','日常外交改写'),
        ('NEAR_INITIATOR_POSITIVE','回礼','你的善意已经收到。白银帝国会郑重回应。','外交会议场景：卷5第1043章','无同构原句'),
        ('DECLARE_FRIEND_FROM_AI','提议友谊','面对未来的变化，我们没有必要各自独行。让两国先以一份友好宣言开始吧。','Q07/Q08','联盟讨论迁移到宣友'),
        ('ACCEPT_DECLARE_FRIEND_FROM_AI','玩家接受宣友','很好。愿这份承诺经得起时间的考验。','Q07/Q08','简短新写'),
        ('REJECT_DECLARE_FRIEND_FROM_AI','玩家拒绝宣友','我理解你的谨慎。白银帝国的提议仍有它的诚意。','Q07','简短新写'),
        ('ACCEPT_DECLARE_FRIEND_FROM_HUMAN','接受玩家宣友','我愿意接受。愿我们的后人记住，这是一段可靠关系的开端。','Q07/Q08','新写，不冒称原著友谊宣言'),
        ('REJECT_DECLARE_FRIEND_FROM_HUMAN','拒绝玩家宣友','在彼此的目的说清楚之前，我还不能作出这样的承诺。','Q07','从追问联盟动机改写'),
        ('MAKE_ALLIANCE_FROM_AI','提议结盟','这份盟约应当关乎双方的安全，也关乎文明共同的未来。如果你愿意承担这份责任，白银帝国愿与你结盟。','Q07/Q17/Q18','神圣盟约主题改写'),
        ('DECLARE_WAR_FROM_HUMAN','被宣战','你把战争带到了林海边缘。白银帝国会守住它的人民，也会让你明白这项决定的代价。','Q11/Q15','原著无对应正式宣战场面，防线场景迁移'),
        ('DECLARE_WAR_FROM_AI','主动宣战','我们已经不能再退让。为了阻止这场灾难继续扩大，白银帝国将采取行动。','Q11','危机防御语气改写，非原著对别国宣战'),
        ('DEFEAT_FROM_HUMAN','被玩家消灭','你摧毁了我们的王庭，却还不能抹去每一个白银精灵记得的历史。愿这份传承，仍有人带向未来。','Q15','原著未有白银帝国被灭亡场景，败亡台词为新写'),
        ('DEFEAT_FROM_AI','被AI消灭','圣殿与王庭终会成为遗迹。只愿仍有人记得，文明的根基从来不止是这些。','Q15','同上，不能暗示原著女皇就此战死'),
        ('ACCEPT_DELEGATION_FROM_HUMAN','接受代表团','请让使团留下。我们的信使会安排接待，也会让你们看到白银帝国的诚意。','卷5第1087章会议/使团','场景改写'),
        ('REJECT_DELEGATION_FROM_HUMAN','拒绝代表团','现在还不是合适的时候。请让你的使节等待进一步的安排。','Q02/Q07','无同构原句'),
        ('DELEGATION_FROM_AI','派出代表团','我派出了信使与使团，带着白银帝国的礼物和正式问候。希望这会成为一段长久交流的开始。','卷2第553章希瓦特使；第568章女皇问候','女皇口吻改写，不借希瓦原句当她的直引'),
        ('DENOUNCE_FROM_HUMAN','被谴责','如果你有需要我回答的问题，请当面说清楚。指责不能代替事实。','Q07/Q08/Q09','理性核实口吻新写'),
        ('DENOUNCE_FROM_AI','谴责玩家','你的行动正在破坏我们共同承担的责任。白银帝国不会对此保持沉默。','Q11/Q18','新写'),
        ('KUDO_EXIT','议程赞许','你愿意为盟约承担实际的责任。这比一场盛大的许诺，更值得白银帝国信任。','Q07/Q18','议程新写'),
        ('WARNING_EXIT','议程警告','盟约不是在安全时展示的装饰。若你只想享受它的庇护，却不愿承担责任，我们就必须重新考虑这段关系。','Q07/Q18','议程新写，不附隐藏玩家惩罚'),
        ('ACCEPT_MAKE_DEAL_FROM_AI','玩家接受交易','条件可以接受。让我们的使节把它落实吧。','卷5第1087章通商谈判','短句新写'),
        ('REJECT_MAKE_DEAL_FROM_AI','玩家拒绝交易','那么，我们还需要找到更合适的条件。','卷5第1087章3105–3120行','短句新写'),
        ('MAKE_PEACE_FROM_AI','提议和平','这场战争已经让文明失去了太多。停止进攻，让我们的使节谈一谈如何恢复和平。','Q11/Q15','无原著和谈同构，保全文明主题改写'),
        ('MAKE_PEACE_AI_ACCEPT_DEAL','接受和平','我接受。接下来，让我们把重建和守约都落实到行动上。','Q08/Q15','新写'),
        ('MAKE_PEACE_AI_REFUSE_DEAL','拒绝和平','危险还没有消除。现在停下，不能换来真正的安全。','Q11','防线逻辑迁移'),
        ('OPEN_BORDERS_FROM_AI','提议开放边界','信使、商旅与学者不应永远停在边境。让两国的往来正式开放吧。','卷5第1087章开港通商','不声称开放边界自动允许建任何塔'),
        ('ACCEPT_OPEN_BORDERS_FROM_HUMAN','接受开放边界','可以。请尊重我们的林地与城市，信使会为你们说明沿途的安排。','王城/外交场景','新写'),
        ('REJECT_OPEN_BORDERS_FROM_HUMAN','拒绝开放边界','我们还不能允许这样的通行。请先解决两国之间尚未说清的问题。','Q07','新写'),
        ('WARNING_TOO_MANY_TROOPS_NEAR_ME','边境驻军警告','你的军队为何停留在我们的边境？请给我一个直接的解释。','Q07/Q11','原著无同构，谨慎质询口吻'),
    ]
    (D/'dialogue-source-check.json').write_text(json.dumps(dict(verified_fragments=quotes,draft_count=len(drafts),all_drafts_are_adaptations=True),ensure_ascii=False,indent=2),encoding='utf-8')
    out=['# 贝尔塞提娅外交台词：原句、场景与Civ改写（初稿）\n',
        '2026-10-27，10-28补Q19–Q21三句原句及新内容的提示文本。参照提丰dialogue-draft的对照方式。**master的玩法已定稿，本表对白仍是内容初稿，尚未写入游戏。** 下文拟定台词全部为Civ情境改写，不冒充原著原句；原文短引独立列为Q编号。英文翻译后续校订。\n',
        '## 1. 口吻与边界\n',
        '正式场合有女皇威仪，私下能亲近、幽默；对国事会核实动机、谈条件、承认困难，关键时刻保全人民并承担共同责任。避免只写成泛泛的自然崇拜者。白银当代没有统一阿莫恩国教，女皇可以谈神明也会要求证据。\n',
        '面对陌生Civ领袖不沿用高文专用的亲属称呼；伊莲、首辅、薇兰妮亚、希瓦和高文的句子必须保留说话人。原著没有她向普通国家正式宣战、受到玩家宣战或白银被彻底灭亡的对应场景，这些台词明确为迁移创作。\n',
        f'## 2. 已逐字/章节回查的{len(quotes)}条女皇短引\n',
        table(['编号','贝尔塞提娅原句/连续片段','原场景','卷章行号'],[[q['id'],'“'+q['quote']+'”',q['context'],q['source']] for q in quotes]),
        '\n构建脚本实际从六卷文件按行读取，检查短引逐字包含及最近章节号。此检查只证明文字/位置匹配；说话人由相邻语境人工核对。Q17/Q18来自同一处发言，作为两个不同长度的展示选项，不算两段独立情节。\n',
        '## 3. 外交台词候选（全部为改写）\n',
        table(['场景/类型键','拟定中文','原句/场景参考','迁移说明'],[[label+' / '+key,word,source,note] for key,label,word,source,note in drafts]),
        '\n类型键参照提丰现用外交对照表；具体DiplomacyText登记与Leader/Statement引用在实现WP9核对，不能只生成LOC就算引擎会显示。默认玩家接收对象和代表团方向分别测试。\n',
        '## 4. 单位、项目与提示文本候选\n',
        table(['用途','文案','来源/性质'],[
            ['文明/遗产引言',quotes[9]['quote'],'Q10逐字片段；用作排印引语时保持原样，不能伪装成科技加成规则'],
            ['坠毁按钮名','群星的落幕','新写动作名；不增加额外机制'],
            ['坠毁确认','圣殿将坠毁，并清除当前格及相邻一格内的所有单位，包括己方、盟友与中立单位。是否继续？','准确规则提示，必须列友军风险；数量可动态补充'],
            ['坠毁叙事短引','我们是文明古国。大国重任。','Q17/Q18合并并改句号，属于排印改写'],
            ['花园安置完成','静谧花园已在本城安置。先祖的记忆与幸存者的故事，将由新的林地继续保存。','原著分离模块回王庭；本句为项目提示新写'],
            ['花园永久奖励','你的所有园林永久+2文化、+2信仰，包括以后建成的园林。此奖励全国只能获得一次。','规则文本，不借原著引语掩盖数值'],
            ['失去圣殿后的引言','帝国的根基不是群星圣殿，帝国的根基是每一个白银精灵。','Q15原句；女皇并未因圣殿坠毁当场灭亡'],
            ['监视塔完成','传讯节点已建立。信使与观察者会把消息带回帝国。','塔网场景改写；视野/收益按实际机制另写'],
            ['宗教相关引言/台词',quotes[18]['quote'],'Q19逐字原句；“无神的正统”只进台词，不加机制、不进百科（master §13）'],
            ['与他国交流（接受代表团、通商等）',quotes[19]['quote']+'。','Q20逐字片段加句号；原场景是向塞西尔学回反重力引擎'],
            ['系列定向问候（只对高文）',quotes[20]['quote'],'Q21逐字原句；先查外交台词能否按对方领袖区分，查不到只用于联动态度说明'],
            ['项目名：改造深层动力舱','借助新技术修复衰退中的群星圣殿。','新写项目说明；原作第1043章的改造事件，不写“唤醒”'],
            ['古精灵战吼（坠毁后通知）','群星圣殿已落幕。前线白银精灵发色由金转银，所有军事单位+5战斗力，持续10回合。','规则与叙事提示新写；依据原作第1311章'],
            ['誓约石环（奇观效果）','+2外交胜利点。所有同盟的同盟点数每回合额外增加。必须建在平坦、无地貌的陆地单元格上。','规则文本新写；同盟点数的具体增量以WP15实测为准']]),
        '## 5. 扩展素材与原著来源\n',
        '[王庭广搜](research/court-dialogue-breadth.md)另有26人物候选/24场景；[圣殿广搜](research/temple-nature-breadth.md)有40条军制/设施/宗教素材。[地名广搜](research/names-places-breadth.md)保留城市/旗色/民间音乐线索。没有把童谣长段歌词用作游戏对白。\n',
        '本地原文在 `C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/小说/`。机器可查的短引与出处为[dialogue-source-check.json](dialogue-source-check.json)，复查命令 `python tools/build_dialogue_document.py`。对白批准/改字时同时更新来源标签和英译，不能让“改写”在后续搬运时变成“逐字原句”。\n']
    (D/'dialogue-draft.md').write_text('\n'.join(out),encoding='utf-8')
    print(f'dialogue-draft.md: {len(quotes)} verified quote fragments; {len(drafts)} adapted diplomacy lines')

if __name__=='__main__': run()
