#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Builds docs/names-pool.json, docs/names.md and docs/dialogue-source-check.json.

Inputs are the checked research tables under docs/research/ (place and people breadth
searches, quote table). Run from anywhere: python3 mods/talronde-empire/tools/build_names_document.py
"""
import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

M = Path(__file__).resolve().parents[1]
D = M / "docs"
R = M.parents[1]
sys.path.insert(0, str(R / "tools"))
import novel_grep  # noqa: E402

DATE = "2026-12-13"

# ----------------------------------------------------------------- parsing helpers


def table(head, rows):
    esc = lambda x: str(x).replace("|", "\\|").replace("\n", " ")
    out = ["| " + " | ".join(head) + " |", "|" + "|".join("---" for _ in head) + "|"]
    out += ["| " + " | ".join(esc(c) for c in r) + " |" for r in rows]
    return "\n".join(out) + "\n"


def rows_with_int_key(text):
    out = []
    for line in text.splitlines():
        if re.match(r"^\|\s*\d+\s*\|", line):
            out.append([x.strip() for x in line.strip().strip("|").split("|")])
    return out


def section(text, head):
    m = re.search(rf"^## {re.escape(head)}[^\n]*\n(.*?)(?=^## |\Z)", text, re.S | re.M)
    assert m, head
    return m.group(1)


def plain_rows(block, ncols):
    out = []
    for line in block.splitlines():
        if not line.startswith("|") or re.match(r"^\|\s*:?-{2,}", line):
            continue
        f = [x.strip() for x in line.strip().strip("|").split("|")]
        if len(f) == ncols:
            out.append(f)
    return out[1:]  # drop header row


def parse_places():
    text = (D / "research/names-places-breadth.md").read_text(encoding="utf-8")
    places = {int(f[0]): f for f in rows_with_int_key(text)}
    assert sorted(places) == list(range(1, 49)), "place table must hold 48 numbered rows"
    excluded = plain_rows(section(text, "不能用作塔尔隆德或圣龙公国地名的检查清单"), 3)
    return places, excluded


def parse_people():
    text = (D / "research/names-people-breadth.md").read_text(encoding="utf-8")
    a = rows_with_int_key(section(text, "A. 塔尔隆德纯血巨龙"))
    b = rows_with_int_key(section(text, "B. 圣龙公国龙裔"))
    c = rows_with_int_key(section(text, "C. 待核"))
    excl = plain_rows(section(text, "D. 不收与误收清单"), 3)
    titles = plain_rows(section(text, "E. 原文有身份但没有名字的龙"), 3)
    blob = json.loads(re.search(r"```json\n(.*?)\n```", text, re.S).group(1))
    for rows, key in ((a, "talronde_pureblood"), (b, "duchy_dragonborn")):
        assert [r[1] for r in rows] == [x["zh"] for x in blob[key]], key
        for r, x in zip(rows, blob[key]):
            assert (r[2] == "女") == (x["gender"] == "F"), r[1]
    return a, b, c, excl, titles, blob


# ----------------------------------------------------------------- city pool

# (research id, display name, English, English basis, segment)
SEG_A, SEG_B, SEG_C = "塔尔隆德·像城市名", "圣龙公国", "塔尔隆德·不太像城市名"
SEG_MAIN, SEG_DUCHY = SEG_A, SEG_B  # SEG_A and SEG_C are the Talronde segments
CITIES = [
    (1, "阿贡多尔", "Argondor", "Dylan 12-13 指定；译本 Agondale 79、Argondale 35、Argondor 1", SEG_A),
    (3, "阿帕索尔", "Apasol", "译本 1 次", SEG_A),
    (36, "塔尔隆德", "Talronde", "官方，译本 1168 次", SEG_A),
    (6, "滨海郡", "Coastal Shire", "译本 30 次，译名对照", SEG_A),
    (9, "阿卡托许", "Akatoosh", "译本 1 次", SEG_A),
    (38, "龙临堡", "Dragonwatch Keep", "译本 33 次", SEG_B),
    (48, "唤龙峡湾", "Dragon Summoning Gulf", "译本 13 次", SEG_B),
    (44, "龙跃崖", "Dragon Leap Cliff", "译本 16 次", SEG_B),
    (45, "极北群山", "Arctic Mountains", "译本 11 次", SEG_B),
    (46, "极北之地", "Arctic Region", "译本 12 次；Far North 仅 1 次", SEG_B),
    (7, "破碎海岸", "Broken Shore", "译本 13 次", SEG_C),
    (30, "涡流岛", "Vortex Island", "译本 1 次", SEG_C),
    (28, "晶岩山丘", "Crystal Rock Hillock", "译本 17 次", SEG_C),
    (29, "裂岩山", "Splitrock Mountain", "译本 1 次", SEG_C),
    (10, "鲁斯河谷", "Rus Valley", "译本 1 次", SEG_C),
    (20, "诗碑广场", "Poetry Square", "自拟，译本只有小写 poetry square 1 次", SEG_C),
]
CITY_NOTES = {
    1: "首都，排第 1。",
    3: "全书仅一处，原文没有地理与规模描写，只作名称使用。",
    36: "国名与大陆名，用作城名，并承接「上层塔尔隆德」「下层塔尔隆德」两项（Dylan 12-13：合并为一个）；英文与文明名同写。",
    6: "龙族为破碎海岸前进营地起的名字（卷5，第1120章，4974行）；提丰城名池同名，见 §7。",
    9: "全书仅一处，原文有工厂、掩体与深矿井的描写，其余只作名称使用。",
    38: "龙血大公的王座所在，圣龙公国的城市。",
    48: "位置在塞西尔一侧；塞西尔文本里没有同名城。",
    44: "悬崖，非聚居地。",
    45: "山地，非聚居地。",
    46: "大陆极北地区总称，圣龙公国与塔尔隆德同处其中，地域名。",
    7: "塔尔隆德东南沿海，战后安全区所在，地域名。",
    30: "全书仅一处，只作名称使用。",
    28: "龙族与冒险者打通安全路线的任务区域。",
    29: "全书仅一处，只作名称使用。",
    10: "全书仅一处，只作名称使用。",
    20: "全书仅一处，只作名称使用。",
}
# Items outside the pool, with the reason and what to do to restore them.
DYLAN_REMOVED = {
    2: ("新阿贡多尔", "Dylan 12-13 去除", "百科（战后临时首都）"),
    4: ("神之城", "Dylan 12-13 去除", "百科"),
    5: ("暗城", "Dylan 12-13 去除", "百科"),
    8: ("逆潮之塔", "Dylan 12-13 去除", "百科、单位或奇观素材"),
    11: ("上层塔尔隆德", "Dylan 12-13 去除，与下层塔尔隆德合并为「塔尔隆德」", "并入塔尔隆德"),
    12: ("下层塔尔隆德", "Dylan 12-13 去除，与上层塔尔隆德合并为「塔尔隆德」", "并入塔尔隆德"),
    13: ("上层圣殿", "Dylan 12-13 去除", "建筑或百科名"),
    14: ("评议团总部", "Dylan 12-13 去除", "建筑或百科名"),
    15: ("秘银宝库总部", "Dylan 12-13 去除", "百科（秘银宝库区域页）"),
    16: ("心灵王座", "Dylan 12-13 去除", "百科（安达尔页）"),
    17: ("孵化工厂", "Dylan 12-13 去除", "建筑或百科名"),
    18: ("母体工厂", "Dylan 12-13 去除", "百科"),
    19: ("极限竞技场", "Dylan 12-13 列了两次「18」，按序判为 19；本为特色建筑名，不作城名", "本 mod 特色建筑名"),
    21: ("永恒摇篮", "Dylan 12-13 去除", "文明与领袖能力名的素材（D10 工作名）"),
    22: ("二十二号工业高地", "Dylan 12-13 去除", "百科"),
    23: ("阿贡多尔营地", "Dylan 12-13 去除", "并入阿贡多尔的百科注释"),
    24: ("市政中心", "Dylan 12-13 去除", "百科"),
    25: ("冒险者营地", "Dylan 12-13 去除", "百科"),
    26: ("神殿群", "Dylan 12-13 去除", "百科"),
    27: ("龙巢", "Dylan 12-13 去除", "建筑名素材、百科"),
    31: ("西海岸警戒哨", "Dylan 12-13 去除", "百科"),
    33: ("元素裂口", "Dylan 12-13 去除", "地貌名素材"),
    34: ("塔尔隆德大护盾", "Dylan 12-13 去除", "领袖能力或百科（见 lore-notes F31）"),
    35: ("钢铁之岛", "Dylan 12-13 去除", "百科"),
    37: ("圣龙公国", "Dylan 12-13 去除（国名）", "文明名、百科"),
    39: ("御座大厅", "Dylan 12-13 去除", "圣龙公国百科"),
    40: ("龙血大厅", "Dylan 12-13 去除", "圣龙公国百科"),
    43: ("基因库", "Dylan 12-13 去除", "圣龙公国百科"),
}
# Dylan's "等": removed by his principle (obviously not city names), not by number.
PRINCIPLE_REMOVED = {
    32: ("灼热裂谷", "按原则去除：与同类的 33 元素裂口一并，地貌而非居住地；译本只有小写 blazing rift", "地貌名素材；恢复方法：在 CITIES 末段加入"),
    41: ("无名龙冢", "按原则去除：墓地，不是居住地", "圣龙公国百科"),
    42: ("龙印石柱", "按原则去除：廊道里的石柱，不是居住地", "圣龙公国百科"),
    47: ("入海半岛", "按原则去除：描述性称呼，没有专名", "圣龙公国百科"),
}

# ----------------------------------------------------------------- citizen pool

COINED_F = [  # (zh, en, construction)
    ("艾蕾塔", "Aleta"), ("索莉塔", "Solita"), ("奥蕾塔", "Oleta"), ("芙兰塔", "Franta"),
    ("塞伦塔", "Selenta"), ("伊兰塔", "Iranta"), ("菲蕾塔", "Feleta"), ("奈兰塔", "Neranta"),
    ("吉蕾塔", "Gileta"), ("莫蕾塔", "Moleta"), ("乌兰塔", "Uranta"), ("蒂兰塔", "Tilanta"),
    ("琳多塔", "Lindota"),
]
COINED_M = [
    ("厄尔索尔", "Ursol"), ("费兰多尔", "Ferandor"), ("努瓦格尔", "Nuagor"), ("斯卡莫尔", "Skamor"),
    ("特拉蒙尔", "Tramor"), ("乌尔塔尔", "Urtar"), ("佐拉多尔", "Zorador"), ("布兰多尔", "Brandor"),
    ("艾尔摩尔", "Elmor"), ("哈洛尔", "Halor"), ("费洛格尔", "Felogor"), ("伊格纳尔", "Ignar"),
    ("霍萨尔", "Hosar"),
]
# Names accepted in the lore layer although the race or gender is not stated in the novel.
RACE_UNCONFIRMED = {"格力斯多尔"}
# Leader-level people never enter the citizen pools; two further people hold a ruling post and are admitted
# on Dylan's instruction (12-13): the elder of the senate and the Dragon Blood Duke.
LEADER_LEVEL_EXCLUDED = ["安达尔", "赫拉戈尔", "恩雅", "梅丽塔·珀尼亚"]
RULING_POST_ADMITTED = ["杜克摩尔", "巴洛格尔·克纳尔"]
SURNAMES = [("希克尔", "Hickel", "戈洛什·希克尔"), ("那托许", "Natos", "尤金·那托许"), ("克纳尔", "Knal", "巴洛格尔·克纳尔")]
# Base forms that must never enter a citizen pool (leaders, hero, non-dragons, the two red-line items).
RED_LINE = ["瓦伦迪安", "金谷", "龙骑兵", "雯娜", "卡米拉", "安达尔", "赫拉戈尔", "恩雅", "梅丽塔", "珀尼亚",
            "卡珊德拉", "莫迪尔", "阿苏娜"]


def first_cite(cell):
    return cell.split("；")[0] if cell else ""


def build_citizens(a, b, c, blob, novel_text, en_text):
    pure, duchy = [], []

    def lore(rows, en_list, bucket):
        for r, x in zip(rows, en_list):
            bucket.append(dict(
                name=r[1], en=x["en"], gender=x["gender"], layer="lore", source=r[5],
                research_id=int(r[0]), note=r[3]))

    lore(a, blob["talronde_pureblood"], pure)
    lore(b, blob["duchy_dragonborn"], duchy)
    # Accepted by Dylan's rule "every name in the novel": a camp member whose race the text does not state.
    for r in c:
        if r[1] in RACE_UNCONFIRMED:
            pure.append(dict(
                name=r[1], en=r[4].split(" ")[0], gender="M", layer="lore", source=r[5], research_id=None,
                gender_inferred=True,
                note="原文没有写明种族与性别；随龙族营地出现，按名字收尾「尔」归男名"))
    # Derived layer: existing given name + existing surname, never an original pair.
    given = [(x["name"], x["en"], x["gender"], x["source"]) for x in duchy]
    originals = {x["name"] for x in duchy}
    surn_src = {zh: next(x["source"] for x in duchy if x["name"] == full) for zh, _en, full in SURNAMES}
    for zh_given, en_given, gender, src in given:
        base_zh, base_en = zh_given.split("·")[0], en_given.split(" ")[0]
        for s_zh, s_en, full in SURNAMES:
            name = f"{base_zh}·{s_zh}"
            if name in originals:
                continue
            duchy.append(dict(
                name=name, en=f"{base_en} {s_en}", gender=gender, layer="derived",
                source=f"名：{first_cite(src)}；姓（{full}）：{first_cite(surn_src[s_zh])}",
                research_id=None,
                note=f"派生：已有名{base_zh}配已有姓{s_zh}，原文没有这个人名"))
    for zh, en in COINED_F:
        pure.append(dict(name=zh, en=en, gender="F", layer="coined", source="拟名，非原著", research_id=None,
                         note="女名收尾「塔」，仿诺蕾塔、柯蕾塔、贝尔兰塔；英文仿译本 -leta / -ranta"))
    for zh, en in COINED_M:
        pure.append(dict(name=zh, en=en, gender="M", layer="coined", source="拟名，非原著", research_id=None,
                         note="男名收尾「尔」，仿卡拉多尔、马格纳尔；英文仿译本 -dor / -gor / -mor"))
    # Guards: nothing derived or coined exists in the novel, nothing hits the red-line list.
    for bucket in (pure, duchy):
        names = [x["name"] for x in bucket]
        assert len(names) == len(set(names)), "duplicate citizen name"
        for x in bucket:
            assert not any(k in x["name"] for k in RED_LINE), x["name"]
            if x["layer"] != "lore":
                assert x["name"] not in novel_text, ("name exists in the novel", x["name"])
                assert not re.search(rf"\b{re.escape(x['en'])}\b", en_text), ("English exists in translation", x["en"])
    n = 0
    for bucket in (pure, duchy):
        for x in bucket:
            n += 1
            x["proposed_loc"] = f"LOC_CITIZEN_NAME_TSOD_TALRONDE_{n:03}"
    return pure, duchy


def counts(pool):
    lore = sum(x["layer"] == "lore" for x in pool)
    derived = sum(x["layer"] == "derived" for x in pool)
    coined = sum(x["layer"] == "coined" for x in pool)
    return dict(lore=lore, derived=derived, coined=coined,
                lore_only=lore, lore_derived=lore + derived, default=lore + derived + coined)


# ----------------------------------------------------------------- quote check

SPEAKER_BY_RANGE = [(18, 34, "安达尔"), (35, 47, "赫拉戈尔"), (48, 68, "恩雅"), (69, 79, "梅丽塔")]
SPEAKER_OVERRIDE = {8: "叙述", 11: "戈洛什·希克尔", 72: "叙述（转述梅丽塔等人的话）", 80: "叙述", 81: "叙述",
                    82: "叙述", 83: "叙述", 84: "提尔", 85: "梅丽塔", 86: "梅丽塔", 87: "高文"}
TERM_CHECKS = ["域外游荡者", "第三个故事", "最终忤逆", "塔尔隆德号", "永恒摇篮", "生命静滞车间", "黑山城堡中的龙",
               "极限竞技场", "孵化工厂", "极光之城", "山巅之城", "孵化许可", "坠毁式迫降", "冠军圆环",
               "正在自动运转的废墟", "变数", "贵宾专员", "夜幕", "女祭司", "众神牌局", "母星屏障", "龙灾",
               "与天斗，其乐无穷", "纯血巨龙", "第一次完全消失在龙神的视线中", "繁殖困难",
               "吾主", "上层圣殿", "XX竞技场", "神圣祭典", "熄灯", "评议团", "大护盾", "永恒摇篮"]


def verify(term):
    p = subprocess.run([sys.executable, "tools/novel_grep.py", term, "--verify"], cwd=R,
                       capture_output=True, text=True, encoding="utf-8")
    found = [x[len("FOUND  "):] for x in p.stdout.splitlines() if x.startswith("FOUND  ")]
    more = re.search(r"… (\d+) places in all", p.stdout)
    return dict(command=f'python3 tools/novel_grep.py "{term}" --verify', exit_code=p.returncode,
                found=found, places=int(more.group(1)) if more else len(found))


def norm_en(t):
    return t.replace("’", "'").replace("‘", "'").replace("“", '"').replace("”", '"').lower()


def strip_edge(t):
    return re.sub(r"^[\s\W_]+|[\s\W_]+$", "", t)


def en_blocks(en_text):
    parts = re.split(r"^=== Chapter (\d+) ===\s*$", en_text, flags=re.M)
    return {int(parts[i]): norm_en(parts[i + 1]) for i in range(1, len(parts), 2)}


def md_rows(text, head_re):
    """Rows of the first table after the heading matching head_re; each row is a list of stripped cells."""
    m = re.search(head_re + r"[^\n]*\n(.*?)(?=^#{2,4} |\Z)", text, re.S | re.M)
    assert m, head_re
    rows = []
    for line in m.group(1).splitlines():
        if line.startswith("|") and not re.match(r"^\|\s*:?-{2,}", line):
            rows.append([x.strip() for x in line.strip().strip("|").split("|")])
    return rows[1:]


CITE = re.compile(r"卷(\d)，第(\d+)章《[^》]*》，(\d+)行")
LEADER_HEAD = {"A": r"^### 3\.1 ", "H": r"^### 3\.2 ", "E": r"^### 3\.3 "}


def build_dialogue_check(lines, en_text, text):
    """Verify the sentence library and every dialogue row built from it. Returns (library, rows)."""
    idx = {(l.volume, l.number): l for l in lines}
    blocks = en_blocks(en_text)
    lib_rows = md_rows(text, r"^### 2\.5 ")
    library = {}
    for r in lib_rows:
        sid, zh, speaker, src, en = r[0], r[1], r[2], r[3], r[4]
        m = CITE.fullmatch(src.split("；")[0])
        assert m, ("library citation", sid, src)
        vol, chap, ln = map(int, m.groups())
        actual = idx[(vol, ln)]
        assert actual.chapter == chap, ("library chapter mismatch", sid, actual.cite())
        assert zh in actual.text, ("library sentence not in cited line", sid, zh)
        block = chap if chap < 227 else chap + 1
        if en and not en.startswith("（"):
            assert block in blocks, ("official English missing", sid)
            assert norm_en(en) in blocks[block], ("library English not in the translation", sid, en)
        library[sid] = dict(id=sid, sentence=zh, speaker=speaker, source=f"卷{vol}，第{chap:04d}章《{actual.title}》，{ln}行",
                            volume=vol, chapter=chap, line=ln, english=en, cited_line_contains_sentence=True)
    with ThreadPoolExecutor(max_workers=6) as ex:
        results = list(ex.map(lambda e: verify(e["sentence"]), library.values()))
    for e, res in zip(library.values(), results):
        assert res["exit_code"] == 0, ("verify failed", e["id"], e["sentence"])
        e["verify"] = res

    rows_out = []
    for leader, head in LEADER_HEAD.items():
        rows = md_rows(text, head)
        assert len(rows) == 31, (leader, len(rows))
        for r in rows:
            key, zh, en, comp, kind = r[0], r[1], r[2], r[3], r[4]
            ids = re.findall(r"\b([AHEM]\d{2})\b", comp)
            assert ids and all(i in library for i in ids), ("unknown id", key, comp)
            for seg in re.findall(r"\*\*(.+?)\*\*", zh):
                assert any(strip_edge(seg) in library[i]["sentence"] for i in ids), ("zh segment not original", key, seg)
            for seg in re.findall(r"\*\*(.+?)\*\*", en):
                assert any(norm_en(strip_edge(seg)) in norm_en(library[i]["english"] or "") for i in ids), ("en segment", key, seg)
            rest = re.sub(r"\*\*.+?\*\*", "", zh)
            full = not re.search(r"[一-鿿A-Za-z0-9]", rest)
            assert kind == ("全原句" if full else "原句+补"), ("type label", key, kind)
            rows_out.append(dict(leader=leader, key=key.split(" ")[0], sentence_ids=ids, type=kind,
                                 all_original_segments_verified=True))
    links = md_rows(text, r"^### 4\.1 ")
    for r in links:
        key, zh, en, comp, kind = r[0], r[2], r[3], r[4], r[5]
        ids = re.findall(r"\b([AHEM]\d{2})\b", comp)
        assert ids and all(i in library for i in ids), ("unknown id", key, comp)
        for seg in re.findall(r"\*\*(.+?)\*\*", zh):
            assert any(strip_edge(seg) in library[i]["sentence"] for i in ids), ("zh segment not original", key, seg)
        for seg in re.findall(r"\*\*(.+?)\*\*", en):
            assert any(norm_en(strip_edge(seg)) in norm_en(library[i]["english"] or "") for i in ids), ("en segment", key, seg)
        rest = re.sub(r"\*\*.+?\*\*", "", zh)
        full = not re.search(r"[一-鿿A-Za-z0-9]", rest)
        assert kind == ("全原句" if full else "原句+补"), ("type label", key, kind)
        rows_out.append(dict(leader="LINK", key=key.split(" ")[0], sentence_ids=ids, type=kind,
                             all_original_segments_verified=True))
    # Every library id cited in section 5 (historical moments) must exist.
    sec5 = re.search(r"^## 5\. .*?(?=^## 6\. )", text, re.S | re.M).group(0)
    for i in set(re.findall(r"\b(M\d{2})\b", sec5)):
        assert i in library, ("moment sentence missing from library", i)
    return list(library.values()), rows_out


def build_quote_check(lines, en_text):
    idx = {(l.volume, l.number): l for l in lines}
    text = (D / "research/lore-quotes-breadth.md").read_text(encoding="utf-8")
    out = []
    for line in text.splitlines():
        m = re.match(r"^\|\s*Q(\d+)\s*\|", line)
        if not m:
            continue
        n = int(m.group(1))
        f = [x.strip() for x in line.strip().strip("|").split("|")]
        quote = f[1].strip("“”")
        src_i = next(i for i, x in enumerate(f) if re.search(r"卷\d，第\d+章，\d+行", x))
        vol, chap, ln = map(int, re.search(r"卷(\d)，第(\d+)章，(\d+)行", f[src_i]).groups())
        context = f[2] if src_i > 2 else ""
        if n <= 17:
            speaker = f[2].split("，")[0]
        else:
            speaker = next((s for a, z, s in SPEAKER_BY_RANGE if a <= n <= z), "")
        speaker = SPEAKER_OVERRIDE.get(n, speaker)
        res = verify(quote)
        actual = idx[(vol, ln)]
        assert res["exit_code"] == 0, ("verify failed", n, quote)
        assert quote in actual.text and actual.chapter == chap, ("cited line mismatch", n, actual.cite())
        out.append(dict(id=f"Q{n:02}", quote=quote, speaker=speaker, context=context,
                        source=f"卷{vol}，第{chap:04d}章《{actual.title}》，{ln}行", volume=vol, chapter=chap, line=ln,
                        verify=res, cited_line_contains_quote=True))
    assert [q["id"] for q in out] == [f"Q{i:02}" for i in range(1, len(out) + 1)]
    terms = [dict(term=t, verify=verify(t)) for t in TERM_CHECKS]
    assert all(t["verify"]["exit_code"] == 0 for t in terms)
    draft = (D / "dialogue-draft.md").read_text(encoding="utf-8")
    library, rows = build_dialogue_check(lines, en_text, draft)
    kinds = {k: sum(r["type"] == k for r in rows) for k in ("全原句", "原句+补")}
    payload = dict(
        verified_on=DATE, all_passed=True, quote_count=len(out), verified_fragments=out,
        sentence_library_count=len(library), sentence_library=library,
        dialogue_row_count=len(rows), dialogue_type_counts=kinds, dialogue_rows=rows,
        term_checks=terms)
    (D / "dialogue-source-check.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return len(out), len(library), len(rows)


# ----------------------------------------------------------------- documents


def run():
    places, place_excl = parse_places()
    a, b, c, people_excl, titles, blob = parse_people()
    lines = novel_grep.load_volumes(novel_grep.find_library(None))
    novel_text = "\n".join(l.text for l in lines)
    en_text = (novel_grep.find_library(None) / "小说/Sword_of_Dawnbreaker_Ch1-1319.txt").read_text(encoding="utf-8")

    # city pool -----------------------------------------------------------------
    order = [x[0] for x in CITIES]
    assert len(order) == len(set(order)), "duplicate city"
    assert order[0] == 1, "the capital must come first"
    cities = []
    for i, (rid, name, en, basis, seg) in enumerate(CITIES, 1):
        row = places[rid]
        assert name in row[1] or name == row[2], (rid, name, row[1])
        cities.append(dict(
            order=i, name=name, en=en, en_basis=basis, segment=seg, origin=row[1], kind=row[3],
            source=row[5], research_id=rid, note=CITY_NOTES.get(rid, ""),
            proposed_loc=f"LOC_CITY_NAME_TSOD_TALRONDE_{i:03}"))
    in_pool = set(order)
    removed = []
    for rid, (nm, why, use) in sorted({**DYLAN_REMOVED, **PRINCIPLE_REMOVED}.items()):
        removed.append(dict(name=places[rid][2], origin=places[rid][1], kind=places[rid][3], source=places[rid][5],
                            research_id=rid, reason=why, suggested_use=use,
                            decided_by="Dylan 12-13 编号" if rid in DYLAN_REMOVED else "Dylan 12-13 原则（等）"))
    assert in_pool | set(DYLAN_REMOVED) | set(PRINCIPLE_REMOVED) == set(places), "every place needs a status"
    assert not in_pool & (set(DYLAN_REMOVED) | set(PRINCIPLE_REMOVED)), "pool and removed overlap"
    banned_places = {x[0] for x in place_excl}
    assert not any(x["name"] in banned_places for x in cities)

    # citizen pool --------------------------------------------------------------
    pure, duchy = build_citizens(a, b, c, blob, novel_text, en_text)
    cnt = dict(pureblood=counts(pure), duchy=counts(duchy))
    assert cnt["pureblood"]["default"] >= 30 and cnt["duchy"]["default"] >= 20, cnt
    unverified = [dict(name=r[1], en=r[4], source=r[5], reason=r[6]) for r in c if r[1] not in RACE_UNCONFIRMED]
    pool = dict(
        status="draft naming pool; no game database changes",
        cities=cities, city_removed=removed,
        city_excluded=[dict(name=r[0], reason=r[1], source=r[2]) for r in place_excl],
        citizens=dict(
            layers=dict(lore="原著：原文给出的人名", derived="派生：已有名与已有姓的组合，原文没有这个人名",
                        coined="拟名：按原著命名规律新拟，非原著，英文待过目"),
            default_selection="lore + derived + coined；只取原著层时过滤 layer == 'lore'",
            leader_level_excluded=LEADER_LEVEL_EXCLUDED, ruling_post_admitted=RULING_POST_ADMITTED,
            pureblood=pure, duchy=duchy, counts=cnt, unverified=unverified,
            excluded=[dict(name=r[0], reason=r[1], source=r[2]) for r in people_excl],
            title_only=[dict(title=r[0], role=r[1], source=r[2]) for r in titles]))
    (D / "names-pool.json").write_text(json.dumps(pool, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # names.md ------------------------------------------------------------------
    def city_rows(seg):
        return [[x["order"], x["name"], x["en"], x["research_id"], first_cite(x["source"]), x["proposed_loc"]]
                for x in cities if x["segment"] == seg]

    n_a = sum(x["segment"] == SEG_A for x in cities)
    n_b = sum(x["segment"] == SEG_B for x in cities)
    n_c = sum(x["segment"] == SEG_C for x in cities)
    status = {}
    for x in cities:
        status[x["research_id"]] = f"实机 #{x['order']}（{x['segment']}）"
    for x in removed:
        status[x["research_id"]] = f"已去除：{x['reason']}"
    all48 = [[i, places[i][1], status[i], places[i][3], places[i][4], places[i][5]] for i in sorted(places)]

    def citizen_rows(bucket, layer):
        return [[x["name"], x["en"], "女" if x["gender"] == "F" else "男",
                 (x["source"] + ("；" + x["note"] if x.get("gender_inferred") else "")) if layer != "coined" else x["note"],
                 x["proposed_loc"]] for x in bucket if x["layer"] == layer]

    cp, cd = cnt["pureblood"], cnt["duchy"]
    n_lore_pure = cp["lore_only"]
    txt = [
        "# 塔尔隆德 · 城市与市民命名池\n",
        f"{DATE}。配套 [master-plan](master-plan.md) §11、[原著考据](lore-notes.md)。原著优先、地点原样取用、人名不借作城名；"
        f"本文是候选与来源，不是在声称原著有 {len(cities)} 座命名城市。尚未写入游戏数据库。\n",
        "## 1. 证据与使用边界\n",
        f"- 地名来自六卷原文的定向检索（{len(places)} 项，见[地名广搜](research/names-places-breadth.md)），不是通读；每条出处由 `tools/novel_grep.py` 逐行回查，格式「卷N，第M章《标题》，L行」。",
        f"- 人名来自[人名广搜](research/names-people-breadth.md)：原文给了名字、且上下文写明是龙族或龙裔的 14 人（纯血 7、龙裔 7），加上种族原文未写明的格力斯多尔 1 人，共 {len(pure) - cp['coined'] + len(duchy) - cd['coined'] - cd['derived']} 个原著人名（Dylan 12-13：接受原著里出现的所有人名，不收领袖级）。",
        "- 英文以官方英译本为准（核定见[英文专名核定](research/terms-en.md)），Dylan 12-13 指定的写法优先：阿贡多尔写 Argondor（译本多数写 Agondale）。城名英文照 `docs/writing.md`：译本有的照译本，自拟的标「自拟」。",
        "- 单次出现的地名（阿帕索尔、阿卡托许、鲁斯河谷、涡流岛、裂岩山、诗碑广场）原文没有规模、位置与性质描写，只作名称使用，不据此补设定。",
        "- 地点不等于可建城市。Dylan 12-13 点名去除 28 项，按同一原则再去除 4 项；排除明显不是城市名的地点，地域名保留（§4）。",
        "- 不借人名凑数：安达尔、赫拉戈尔、恩雅、梅丽塔、诺蕾塔等人名不作城名。",
        "- 塔尔隆德、极北之地是国名或大区名，用作城名（Dylan 12-13：地域名可以保留）；圣龙公国按 Dylan 点名的编号去除。",
        "- 误收红线：瓦伦迪安·金谷是白银首辅、龙骑兵-I型是塞西尔飞行器，均不属于龙族，全部池里没有。\n",
        f"## 2. 实机城名（{len(cities)} 个）\n",
        "顺序即引擎取名的先后，按「像不像城市名」排：塔尔隆德里像城市名的在先，圣龙公国次之，塔尔隆德里不太像城市名的在后（Dylan 12-13）。首都阿贡多尔排第 1；城名编号 `LOC_CITY_NAME_TSOD_TALRONDE_NNN` 与显示顺序一致，写入 SQL 时再核对。英文列待过目；原文性质与全部出处见 §3，这里只列首条出处。\n",
        f"**数量：{len(cities)} 个，低于 issue #68 要求的 20 个以上（「20+ 城名」）。** 原文里可用的非人名地点只有这些，不借人名凑数（§1）；池用尽后引擎的取名表现本任务没有验证。\n",
        f"### 2.1 塔尔隆德·像城市名（{n_a}）\n",
        table(["顺序", "显示名", "英文（拟）", "研究序", "首条出处", "拟定 LOC"], city_rows(SEG_A)),
        f"### 2.2 圣龙公国（{n_b}）\n",
        "圣龙公国的龙裔是被塔尔隆德放逐的后代（卷3，第0625章，3482行），本段名字取自公国境内与边境，排在塔尔隆德本土之后；海外拓殖的城可以先用这一段。\n",
        table(["顺序", "显示名", "英文（拟）", "研究序", "首条出处", "拟定 LOC"], city_rows(SEG_B)),
        f"### 2.3 塔尔隆德·不太像城市名（{n_c}）\n",
        "海岸、山丘、河谷、岛屿与广场，原文里是地貌或地点，不是聚居地的专名；排在最后。\n",
        table(["顺序", "显示名", "英文（拟）", "研究序", "首条出处", "拟定 LOC"], city_rows(SEG_C)),
        "### 2.4 英文依据与备注\n",
        table(["显示名", "英文", "依据", "备注"], [[x["name"], x["en"], x["en_basis"], x["note"]] for x in cities]),
        f"## 3. 完整候选池（{len(places)} 项）\n",
        f"全部 {len(places)} 个地名，带研究序号与卷章行；「状态」列标出它在实机池第几位，或去除的依据。研究序号对应[地名广搜](research/names-places-breadth.md)第一列，也是 Dylan 12-13 点名所用的编号。\n",
        table(["研究序", "原文名", "状态", "原文性质", "英文（译本/次数）", "出处（卷章行）"], all48),
        "## 4. 已去除的地点\n",
        f"### 4.1 Dylan 12-13 点名去除（{len(DYLAN_REMOVED)} 项）\n",
        "Dylan 的编号为：2、4、5、8、11、12、13、14、15、16、17、18、18、21、22、23、24、25、26、27、31、33、34、35、37、39、40、43 及「等」。核对结果：\n",
        "- 11 与 12（上层塔尔隆德、下层塔尔隆德）合并为一个「塔尔隆德」（研究序 36，保留在池中）。\n"
        "- 「18」写了两次：第一个对应 18 母体工厂；第二个按顺序判为 19 极限竞技场（本来就是特色建筑名，不作城名）。\n"
        "- 37 对应圣龙公国（国名），按编号去除；圣龙公国一段保留龙临堡、唤龙峡湾、龙跃崖、极北群山、极北之地。\n",
        table(["研究序", "原文名", "去除依据", "去除后的用途"],
              [[i, DYLAN_REMOVED[i][0], DYLAN_REMOVED[i][1], DYLAN_REMOVED[i][2]] for i in sorted(DYLAN_REMOVED)]),
        f"### 4.2 按「等」与同一原则去除（{len(PRINCIPLE_REMOVED)} 项）\n",
        "Dylan 的原则：排除明显不是城市名的地点，地域名保留。下列四项没有被点名，按该原则判断：\n",
        table(["研究序", "原文名", "去除依据", "去除后的用途"],
              [[i, PRINCIPLE_REMOVED[i][0], PRINCIPLE_REMOVED[i][1], PRINCIPLE_REMOVED[i][2]] for i in sorted(PRINCIPLE_REMOVED)]),
        "## 5. 不能当地名的清单\n",
        table(["原文名", "原因", "出处"], [[r[0], r[1], r[2]] for r in place_excl]),
        "## 6. 市民名池\n",
        "市民名池 `LOC_CITIZEN_NAME_TSOD_TALRONDE_*` 分两个群体：纯血巨龙（塔尔隆德本土）与圣龙公国龙裔，两池不混用。每个群体再分三层，层名写在每条记录的 `layer` 字段，**以原著层为主**；派生层与拟名层只因原著层达不到下限（纯血 30、公国 20）而保留，来源标记不去掉：\n",
        table(["层", "含义", "标记"], [
            ["原著", "原文给出的人名，出处到卷章行", "layer = lore"],
            ["派生", "已有名与已有姓的组合，原文没有这个人名", "layer = derived，标「派生」"],
            ["拟名", "按原著命名规律新拟，原文与译本都查无此名", "layer = coined，标「拟名，非原著」"]]),
        "取法：只取原著层 = 过滤 `layer == lore`；默认取法 = 三层全取。\n",
        "### 6.1 人数\n",
        table(["取法", "纯血巨龙", "圣龙公国龙裔"], [
            ["只取原著层", cp["lore_only"], cd["lore_only"]],
            ["原著 + 派生", cp["lore_derived"], cd["lore_derived"]],
            ["原著 + 派生 + 拟名（默认）", cp["default"], cd["default"]]]),
        f"目标下限：纯血 ≥ 30、公国 ≥ 20。只取原著层时两池分别只有 {cp['lore_only']} 人和 {cd['lore_only']} 人，达不到下限；超出下限的派生与拟名可按 `layer` 过滤随时去掉。\n",
        "### 6.2 纯血巨龙池\n",
        "#### 原著层\n",
        f"{n_lore_pure} 人。杜克摩尔是元老院之首，格力斯多尔种族与性别原文未写明（见 §6.5）。\n",
        table(["原名", "英文", "性别", "出处", "拟定 LOC"], citizen_rows(pure, "lore")),
        "#### 派生层\n",
        "空。纯血巨龙在原文里只有单名（有姓的梅丽塔·珀尼亚是英雄，不外借），没有姓可配；身份称谓（机械师、看护员、哨兵队长等）不是人名，见 §6.4。\n",
        "#### 拟名层\n",
        f"{len(COINED_F)} 个女名、{len(COINED_M)} 个男名，全部「拟名，非原著」，逐个过目。查重：六卷中文原文、官方英译本、本仓库各 mod 文档与文本均无同名。\n",
        table(["拟名", "英文", "性别", "构词", "拟定 LOC"], citizen_rows(pure, "coined")),
        "### 6.3 圣龙公国龙裔池\n",
        "#### 原著层\n",
        "7 人，含龙血大公巴洛格尔·克纳尔（Dylan 12-13：接受圣龙公国的原著人名）。\n",
        table(["原名", "英文", "性别", "出处", "拟定 LOC"], citizen_rows(duchy, "lore")),
        "#### 派生层\n",
        "已有名（玛姬、阿莎蕾娜、戈洛什、尤金、克西米尔、苏吉娜、巴洛格尔）与已有姓（希克尔、那托许、克纳尔）的组合，去掉三个原著原名（戈洛什·希克尔、尤金·那托许、巴洛格尔·克纳尔）。\n",
        table(["派生名", "英文", "性别", "名与姓的出处", "拟定 LOC"], citizen_rows(duchy, "derived")),
        "#### 拟名层\n",
        f"空。原著与派生两层已达 {cd['lore_derived']} 人，公国池不另拟名。\n",
        "### 6.4 待核、不收与称谓\n",
        "待核（原文没有写明种族，不入池）：\n",
        table(["原文名", "英文", "出处", "原因"], [[x["name"], x["en"], x["source"], x["reason"]] for x in unverified]) if unverified else "无。格力斯多尔按 Dylan 12-13 的规则收入原著层。\n",
        "不收与误收：\n",
        table(["名字", "原因", "出处"], [[r[0], r[1], r[2]] for r in people_excl]),
        "有身份没有名字的龙（只能作单位称号或百科素材，不当人名）：\n",
        table(["称谓", "身份", "出处"], [[r[0], r[1], r[2]] for r in titles]),
        "### 6.5 领袖级判定（供核对）\n",
        "Dylan 12-13：接受原著里出现的所有人名，不接受领袖级。判定如下，请核对：\n",
        table(["人物", "身份", "处理"], [
            ["安达尔", "评议团议长，本 mod 领袖", "不收"],
            ["赫拉戈尔", "高阶龙祭司，本 mod 领袖", "不收"],
            ["恩雅", "龙神，本 mod 领袖", "不收"],
            ["梅丽塔·珀尼亚", "蓝龙，英雄，本 mod 英雄能力的原型", "不收"],
            ["杜克摩尔", "元老院之首，老迈巨龙", "近于领袖级，按任务指示收入纯血池"],
            ["巴洛格尔·克纳尔", "龙血大公，圣龙公国统治者", "近于领袖级，按任务指示收入公国池，并作派生层的姓"],
            ["阿莎蕾娜", "龙印女巫，主要角色，不是任何一国领袖", "收入公国池"],
            ["格力斯多尔", "滨海郡营地成员，种族与性别原文未写明", "收入纯血池，按名字收尾「尔」归男名"]]),
        "## 7. 已定与待确认\n",
        "### 7.1 已定（Dylan 12-13）\n",
        "- 城名：去除 §4.1 所列编号；排序按像不像城市名（§2）；11 与 12 合并为「塔尔隆德」。\n"
        "- 人名：接受原著里出现的所有人名，包括圣龙公国；不收领袖级。\n"
        "- 英文专名：见下表；《恶龙与骑士》保留为巨作名；成年礼的暂停态中文名为「熄灯」。\n",
        table(["中文", "英文（Dylan 指定）", "译本情况"], [
            ["阿贡多尔", "Argondor", "译本 Agondale 79、Argondale 35、Argondor 1（只在首见章，指同一座城）"],
            ["安达尔议长", "Speaker Andar", "Speaker Andar 107"],
            ["赫拉戈尔", "Heragor", "Heragor 470；Heragol 仅 5 处，全在第1025章；Helagor 36 处（块 924–973）"],
            ["评议团", "Talronde Council", "译本 Talronde Council 7；Five Kings Council 30（原指奥古雷的五王评议团，译者在塔尔隆德语境也写了约 14 次）"],
            ["永恒大屏障", "Eternal Great Shield", "译本通称 Great Shield 61 次；Eternal Great Shield 为自拟"],
            ["神圣祭典", "Sacred Festival", "译本 divine festival 2、sacred festival 1（小写）；信条与项目共用这一个名字"],
            ["秘银龙使", "Mithril Dragon Envoy", "译本无此词，自拟"],
            ["熄灯", "Polar Night Blackout", "译本无此词，自拟；英文保留 Polar Night，原文该刻为极昼的黄昏（卷4，第1025章，14650行）"],
            ["失控神卫", "Uncontrolled Divine Guard", "译本无此词，自拟；「神卫」原著无，见 lore-notes F14"]]),
        "### 7.2 待确认\n",
        "编号接 [dialogue-draft](dialogue-draft.md) §8，两处合起来是同一份清单。\n",
        f"- 城名只有 {len(cities)} 个，低于 issue #68 的「20+」。可行的补法：恢复 §4.2 的灼热裂谷（地貌名）；或保持现状，池用尽后的引擎表现另行实测。\n",
        "- 滨海郡：提丰城名池也有「滨海郡 / Coastal Shire」（`mods/typhon-empire/src/Texts/TsoDTE_Text_CivLeader.sql`）。原著里 30 处全指龙族营地，归塔尔隆德；两个文明同局时可能出现两座同名城。是否保留（保留则位置已放在第 4 位）。\n",
        "- 唤龙峡湾：位置在塞西尔一侧，用作公国城名是否合适。\n",
        "- 格力斯多尔：原文没有写明他是龙，也没有写明性别（卷5，第1063章，1778行、1780行）。\n",
        "- 阿贡多尔的英文：Dylan 指定 Argondor；译本的多数写法是 Agondale（79 次），Argondor 只出现 1 次（卷3，第0689章，7630行，「Argondor, the City of Dragons」，指同一座城）。英文城名全列待过目，照 Dylan 指定。\n",
        "- 恩雅取消成年礼的理由（F30）、联动缺口：见 [dialogue-draft](dialogue-draft.md) §8。\n",
        "## 8. 本地原文与检索\n",
        "卷号对应 `library/小说/` 下六卷 txt，行号是对应文件的 1 起行号。英文取 `library/小说/Sword_of_Dawnbreaker_Ch1-1319.txt`，中文第 c 章在英文全本中为第 c 块（c < 227）或第 c+1 块（c ≥ 227）。\n",
        "```\npython3 tools/novel_grep.py \"阿贡多尔\" --chapters\npython3 mods/talronde-empire/tools/build_names_document.py   # 重建本文、names-pool.json、dialogue-source-check.json\n```\n",
    ]
    (D / "names.md").write_text("\n".join(txt), encoding="utf-8")

    nq, nlib, nlines = build_quote_check(lines, en_text)
    print(f"cities {len(cities)} ({n_a}+{n_b}+{n_c}); removed {len(removed)}")
    print(f"pureblood {cp}\nduchy {cd}")
    print(f"quotes verified {nq}; sentence library {nlib}; dialogue rows {nlines}")


if __name__ == "__main__":
    run()
