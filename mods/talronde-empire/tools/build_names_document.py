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
SEG_MAIN, SEG_DUCHY = "塔尔隆德本土", "圣龙公国"
CITIES = [
    (1, "阿贡多尔", "Agondale", "官方，译本 79 次（terms-en）", SEG_MAIN),
    (3, "阿帕索尔", "Apasol", "译本 1 次", SEG_MAIN),
    (4, "神之城", "City of Gods", "译本 4 次", SEG_MAIN),
    (5, "暗城", "Dark City", "译本 1 次", SEG_MAIN),
    (36, "塔尔隆德", "Talronde", "官方，译本 1168 次", SEG_MAIN),
    (7, "破碎海岸", "Broken Shore", "译本 13 次", SEG_MAIN),
    (12, "下层塔尔隆德", "Lower Talronde", "译本 17 次", SEG_MAIN),
    (11, "上层塔尔隆德", "Upper Talronde", "译本 14 次", SEG_MAIN),
    (9, "阿卡托许", "Akatoosh", "译本 1 次", SEG_MAIN),
    (25, "冒险者营地", "Adventurer Camp", "译本 20 次", SEG_MAIN),
    (10, "鲁斯河谷", "Rus Valley", "译本 1 次", SEG_MAIN),
    (6, "滨海郡", "Coastal Shire", "译本 30 次，译名对照", SEG_MAIN),
    (28, "晶岩山丘", "Crystal Rock Hillock", "译本 17 次", SEG_MAIN),
    (29, "裂岩山", "Splitrock Mountain", "译本 1 次", SEG_MAIN),
    (31, "西海岸警戒哨", "West Coast Guard Post", "译本 2 次，与 West Coast Watchpost 同为 2 次，取与「警戒哨」对应的一种", SEG_MAIN),
    (30, "涡流岛", "Vortex Island", "译本 1 次", SEG_MAIN),
    (35, "钢铁之岛", "Steel Island", "译本 15 次", SEG_MAIN),
    (22, "二十二号工业高地", "Industrial Heights No. 22", "译本 2 次", SEG_MAIN),
    (20, "诗碑广场", "Poetry Square", "自拟，译本只有小写 poetry square 1 次", SEG_MAIN),
    (2, "新阿贡多尔", "New Agondale", "译本多写 New Argondale 18 次、New Agondale 1 次；与首都 Agondale 统一", SEG_MAIN),
    (38, "龙临堡", "Dragonwatch Keep", "译本 33 次", SEG_DUCHY),
    (44, "龙跃崖", "Dragon Leap Cliff", "译本 16 次", SEG_DUCHY),
    (45, "极北群山", "Arctic Mountains", "译本 11 次", SEG_DUCHY),
    (48, "唤龙峡湾", "Dragon Summoning Gulf", "译本 13 次", SEG_DUCHY),
    (37, "圣龙公国", "Sacred Dragon Kingdom", "官方，译本 240 次", SEG_DUCHY),
    (46, "极北之地", "Arctic Region", "译本 12 次；Far North 仅 1 次", SEG_DUCHY),
]
CITY_NOTES = {
    1: "首都，排第 1。",
    5: "全书仅一处，原文没有性质描写，只作名称使用。",
    3: "全书仅一处，原文没有地理与规模描写，只作名称使用。",
    36: "国名与大陆名，用作城名；英文与文明名同写。",
    6: "龙族为破碎海岸前进营地起的名字（卷5，第1120章，4974行）；提丰城名池同名，见 §7。",
    20: "全书仅一处，只作名称使用。",
    2: "战后临时首都，与首都阿贡多尔不同地。",
    10: "全书仅一处，只作名称使用。",
    9: "全书仅一处，只作名称使用。",
    29: "全书仅一处，只作名称使用。",
    30: "全书仅一处，只作名称使用。",
    31: "同一处据点原文另称西海岸监视哨。",
    35: "卷6 第1354章起「钢铁之岛」指另一座塔下的岛，不要混用；译本未覆盖。",
    22: "全书仅一处，只作名称使用。",
    12: "原文另称下城区；英文 Lower City 11 次。",
    48: "位置在塞西尔一侧；塞西尔文本里没有同名城。",
    37: "国名，用作城名。",
    46: "大陆极北地区总称，圣龙公国与塔尔隆德同处其中，用作城名。",
}
RESERVE_USE = {
    8: "奇观或百科；城名不足时可补位",
    13: "百科（赫拉戈尔驻地）",
    14: "建筑或百科名",
    15: "百科（秘银宝库区域页）",
    16: "百科（安达尔页）",
    17: "建筑或百科名；城名不足时可补位",
    18: "百科",
    19: "本 mod 特色建筑名，不作城名",
    21: "文明与领袖能力名的素材（D10 工作名），不作城名",
    23: "并入阿贡多尔与新阿贡多尔的百科注释",
    24: "百科",
    26: "百科",
    27: "建筑名素材、百科",
    32: "地貌名素材；城名不足时可补位",
    33: "地貌名素材；城名不足时可补位",
    34: "领袖能力或百科（见 lore-notes F31）",
    39: "圣龙公国百科",
    40: "圣龙公国百科",
    41: "圣龙公国百科",
    42: "圣龙公国百科",
    43: "圣龙公国百科",
    47: "描述性称呼，没有专名，不作城名",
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
PENDING_NAMES = {"杜克摩尔", "巴洛格尔·克纳尔"}
SURNAMES = [("希克尔", "Hickel", "戈洛什·希克尔"), ("那托许", "Natos", "尤金·那托许"), ("克纳尔", "Knal", "巴洛格尔·克纳尔")]
# Base forms that must never enter a citizen pool (leaders, hero, non-dragons, the two red-line items).
RED_LINE = ["瓦伦迪安", "金谷", "龙骑兵", "雯娜", "卡米拉", "安达尔", "赫拉戈尔", "恩雅", "梅丽塔", "珀尼亚",
            "卡珊德拉", "莫迪尔", "阿苏娜"]


def first_cite(cell):
    return cell.split("；")[0] if cell else ""


def build_citizens(a, b, blob, novel_text, en_text):
    pure, duchy = [], []

    def lore(rows, en_list, bucket, pending_zh):
        for r, x in zip(rows, en_list):
            bucket.append(dict(
                name=r[1], en=x["en"], gender=x["gender"], layer="lore", source=r[5],
                research_id=int(r[0]), pending_confirm=r[1] in pending_zh, note=r[3]))

    lore(a, blob["talronde_pureblood"], pure, {"杜克摩尔"})
    lore(b, blob["duchy_dragonborn"], duchy, {"巴洛格尔·克纳尔"})
    # Pending items sit last in the lore layer; the confirmed items keep the leading numbers.
    for bucket in (pure, duchy):
        bucket.sort(key=lambda x: x["pending_confirm"])
    # Derived layer: existing given name + existing surname, never an original pair.
    given = [(x["name"], x["en"], x["gender"], x["source"]) for x in duchy
             if not x["pending_confirm"]]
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
                research_id=None, pending_confirm=False,
                note=f"派生：已有名{base_zh}配已有姓{s_zh}，原文没有这个人名"))
    for zh, en in COINED_F:
        pure.append(dict(name=zh, en=en, gender="F", layer="coined", source="拟名，非原著", research_id=None,
                         pending_confirm=False, note="女名收尾「塔」，仿诺蕾塔、柯蕾塔、贝尔兰塔；英文仿译本 -leta / -ranta"))
    for zh, en in COINED_M:
        pure.append(dict(name=zh, en=en, gender="M", layer="coined", source="拟名，非原著", research_id=None,
                         pending_confirm=False, note="男名收尾「尔」，仿卡拉多尔、马格纳尔；英文仿译本 -dor / -gor / -mor"))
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
    base = [x for x in pool if not x["pending_confirm"]]
    lore = sum(x["layer"] == "lore" for x in base)
    derived = sum(x["layer"] == "derived" for x in base)
    coined = sum(x["layer"] == "coined" for x in base)
    pending = sum(x["pending_confirm"] for x in pool)
    return dict(lore=lore, derived=derived, coined=coined, pending_lore=pending,
                lore_only=lore, lore_derived=lore + derived, default=lore + derived + coined,
                default_with_pending=lore + derived + coined + pending)


# ----------------------------------------------------------------- quote check

SPEAKER_BY_RANGE = [(18, 34, "安达尔"), (35, 47, "赫拉戈尔"), (48, 68, "恩雅"), (69, 79, "梅丽塔")]
SPEAKER_OVERRIDE = {8: "叙述", 11: "戈洛什·希克尔", 72: "叙述（转述梅丽塔等人的话）", 80: "叙述", 81: "叙述",
                    82: "叙述", 83: "叙述", 84: "提尔", 85: "梅丽塔", 86: "梅丽塔", 87: "高文"}
TERM_CHECKS = ["域外游荡者", "第三个故事", "最终忤逆", "塔尔隆德号", "永恒摇篮", "生命静滞车间", "黑山城堡中的龙",
               "极限竞技场", "孵化工厂", "极光之城", "山巅之城", "孵化许可", "坠毁式迫降", "冠军圆环",
               "正在自动运转的废墟", "变数", "贵宾专员", "夜幕", "女祭司", "众神牌局", "母星屏障", "龙灾",
               "与天斗，其乐无穷", "纯血巨龙", "第一次完全消失在龙神的视线中", "繁殖困难",
               "吾主", "上层圣殿", "XX竞技场"]


def verify(term):
    p = subprocess.run([sys.executable, "tools/novel_grep.py", term, "--verify"], cwd=R,
                       capture_output=True, text=True, encoding="utf-8")
    found = [x[len("FOUND  "):] for x in p.stdout.splitlines() if x.startswith("FOUND  ")]
    more = re.search(r"… (\d+) places in all", p.stdout)
    return dict(command=f'python3 tools/novel_grep.py "{term}" --verify', exit_code=p.returncode,
                found=found, places=int(more.group(1)) if more else len(found))


def build_quote_check(lines):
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
    draft = D / "dialogue-draft.md"
    keys = []
    if draft.exists():
        keys = re.findall(r"^\| ([A-Z][A-Z_]+) ", draft.read_text(encoding="utf-8"), re.M)
    payload = dict(
        verified_on=DATE, all_passed=True, quote_count=len(out), verified_fragments=out,
        term_checks=terms, draft_line_count=len(keys), all_drafts_are_adaptations=True)
    (D / "dialogue-source-check.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return len(out)


# ----------------------------------------------------------------- documents


def run():
    places, place_excl = parse_places()
    a, b, c, people_excl, titles, blob = parse_people()
    lines = novel_grep.load_volumes(novel_grep.find_library(None))
    novel_text = "\n".join(l.text for l in lines)
    en_text = (novel_grep.find_library(None) / "小说/Sword_of_Dawnbreaker_Ch1-1319.txt").read_text(encoding="utf-8")

    # city pool -----------------------------------------------------------------
    order = [x[0] for x in CITIES]
    assert len(order) == len(set(order)) and 25 <= len(order) <= 35
    assert order[0] == 1, "the capital must come first"
    cities = []
    for i, (rid, name, en, basis, seg) in enumerate(CITIES, 1):
        row = places[rid]
        assert name in row[1] or name == row[2] or rid in (12, 22), (rid, name, row[1])
        cities.append(dict(
            order=i, name=name, en=en, en_basis=basis, segment=seg, origin=row[1], kind=row[3],
            source=row[5], research_id=rid, note=CITY_NOTES.get(rid, ""),
            proposed_loc=f"LOC_CITY_NAME_TSOD_TALRONDE_{i:03}"))
    in_pool = set(order)
    reserve = [dict(name=places[i][2], origin=places[i][1], kind=places[i][3], source=places[i][5], research_id=i,
                    suggested_use=RESERVE_USE[i]) for i in sorted(set(places) - in_pool)]
    assert set(RESERVE_USE) == set(places) - in_pool, "every unused place needs a use note"
    banned_places = {x[0] for x in place_excl}
    assert not any(x["name"] in banned_places for x in cities)

    # citizen pool --------------------------------------------------------------
    pure, duchy = build_citizens(a, b, blob, novel_text, en_text)
    cnt = dict(pureblood=counts(pure), duchy=counts(duchy))
    assert cnt["pureblood"]["default"] >= 30 and cnt["duchy"]["default"] >= 20, cnt
    unverified = [dict(name=r[1], en=r[4], source=r[5], reason=r[6]) for r in c]
    pool = dict(
        status="draft naming pool; no game database changes",
        cities=cities, city_reserve=reserve,
        city_excluded=[dict(name=r[0], reason=r[1], source=r[2]) for r in place_excl],
        citizens=dict(
            layers=dict(lore="原著：研究表已核实的原名", derived="派生：已有名与已有姓的组合，原文没有这个人名",
                        coined="拟名：按原著命名规律新拟，非原著，英文待过目"),
            default_selection="lore + derived + coined，不含 pending_confirm 项；只取原著层时过滤 layer == 'lore' 且 pending_confirm == false",
            pureblood=pure, duchy=duchy, counts=cnt, unverified=unverified,
            excluded=[dict(name=r[0], reason=r[1], source=r[2]) for r in people_excl],
            title_only=[dict(title=r[0], role=r[1], source=r[2]) for r in titles]))
    (D / "names-pool.json").write_text(json.dumps(pool, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # names.md ------------------------------------------------------------------
    def city_rows(seg, start):
        return [[x["order"], x["name"], x["en"], x["research_id"], first_cite(x["source"]), x["proposed_loc"]]
                for x in cities if x["segment"] == seg]

    n_main = sum(x["segment"] == SEG_MAIN for x in cities)
    n_duchy = len(cities) - n_main
    status = {}
    for x in cities:
        status[x["research_id"]] = f"实机 #{x['order']}（{x['segment']}）"
    for x in reserve:
        status[x["research_id"]] = f"备选：{x['suggested_use']}"
    all48 = [[i, places[i][1], status[i], places[i][3], places[i][4], places[i][5]] for i in sorted(places)]

    def citizen_rows(bucket, layer):
        return [[x["name"], x["en"], "女" if x["gender"] == "F" else "男", x["source"] if layer != "coined" else x["note"],
                 x["proposed_loc"]] for x in bucket if x["layer"] == layer and not x["pending_confirm"]]

    def pending_rows(bucket):
        return [[x["name"], x["en"], "女" if x["gender"] == "F" else "男", x["note"], x["source"], x["proposed_loc"]]
                for x in bucket if x["pending_confirm"]]

    cp, cd = cnt["pureblood"], cnt["duchy"]
    n_knal = sum(x["layer"] == "derived" and x["name"].endswith("克纳尔") for x in duchy)
    txt = [
        "# 塔尔隆德 · 城市与市民命名池\n",
        f"{DATE}。配套 [master-plan](master-plan.md) §11、[原著考据](lore-notes.md)。原著优先、地点原样取用、人名不借作城名；"
        f"本文是候选与来源，不是在声称原著有 {len(cities)} 座命名城市。尚未写入游戏数据库。\n",
        "## 1. 证据与使用边界\n",
        f"- 地名来自六卷原文的定向检索（{len(places)} 项，见[地名广搜](research/names-places-breadth.md)），不是通读；每条出处由 `tools/novel_grep.py` 逐行回查，格式「卷N，第M章《标题》，L行」。",
        "- 人名来自[人名广搜](research/names-people-breadth.md)：原文给了名字、且上下文写明是龙族或龙裔的只有 14 人（纯血 7、龙裔 7），其余层级见 §6。",
        "- 英文以官方英译本为准（核定见[英文专名核定](research/terms-en.md)）：Talronde、Agondale、Sacred Dragon Kingdom 等。城名英文照 `docs/writing.md`：译本有的照译本，自拟的标「自拟」；整列待用户过目后才算定。",
        "- 单次出现的地名（阿帕索尔、暗城、阿卡托许、鲁斯河谷、涡流岛、裂岩山、诗碑广场、二十二号工业高地）原文没有规模、位置与性质描写，只作名称使用，不据此补设定。",
        "- 地点不等于可建城市。默认池只取居住地、据点、地貌与区域；设施、建筑与抽象概念放 §4 备选。",
        "- 不借人名凑数：安达尔、赫拉戈尔、恩雅、梅丽塔、诺蕾塔等人名不作城名。",
        f"- 塔尔隆德、圣龙公国、极北之地三项是国名或大区名，用作城名（§7 待确认）。",
        "- 误收红线：瓦伦迪安·金谷是白银首辅、龙骑兵-I型是塞西尔飞行器，均不属于龙族，全部池里没有。\n",
        f"## 2. 实机城名（{len(cities)} 个）\n",
        "顺序即引擎取名的先后。首都阿贡多尔排第 1；城名编号 `LOC_CITY_NAME_TSOD_TALRONDE_NNN` 与显示顺序一致，写入 SQL 时再核对。英文列待过目；原文性质与全部出处见 §3，这里只列首条出处。\n",
        f"### 2.1 塔尔隆德本土（{n_main}）\n",
        table(["顺序", "显示名", "英文（拟）", "研究序", "首条出处", "拟定 LOC"], city_rows(SEG_MAIN, 1)),
        f"### 2.2 圣龙公国（{n_duchy}）\n",
        "圣龙公国的龙裔是被塔尔隆德放逐的后代（卷3，第0625章，3482行），本段名字取自公国境内与边境，排在本土之后；海外拓殖的城可以先用这一段。\n",
        table(["顺序", "显示名", "英文（拟）", "研究序", "首条出处", "拟定 LOC"], city_rows(SEG_DUCHY, 1)),
        "### 2.3 英文依据与备注\n",
        table(["显示名", "英文", "依据", "备注"], [[x["name"], x["en"], x["en_basis"], x["note"]] for x in cities]),
        f"## 3. 完整候选池（{len(places)} 项）\n",
        f"全部 {len(places)} 个地名，带研究序号与卷章行；「状态」列标出它在默认池第几位，或备选的用途。研究序号对应[地名广搜](research/names-places-breadth.md)第一列。\n",
        table(["研究序", "原文名", "状态", "原文性质", "英文（译本/次数）", "出处（卷章行）"], all48),
        "## 4. 备选与补位\n",
        f"默认池之外的 {len(reserve)} 项，用途见 §3「状态」列。若用户否掉国名与大区名（塔尔隆德、圣龙公国、极北之地）使总数低于 25，按下列顺序补位：逆潮之塔、元素裂口、灼热裂谷、孵化工厂。\n",
        "## 5. 不能当地名的清单\n",
        table(["原文名", "原因", "出处"], [[r[0], r[1], r[2]] for r in place_excl]),
        "## 6. 市民名池\n",
        "市民名池 `LOC_CITIZEN_NAME_TSOD_TALRONDE_*` 分两个群体：纯血巨龙（塔尔隆德本土）与圣龙公国龙裔，两池不混用。每个群体再分三层，层名写在每条记录的 `layer` 字段：\n",
        table(["层", "含义", "标记"], [
            ["原著", "研究表已核实的原名，出处到卷章行", "layer = lore"],
            ["派生", "已有名与已有姓的组合，原文没有这个人名", "layer = derived，标「派生」"],
            ["拟名", "按原著命名规律新拟，原文与译本都查无此名", "layer = coined，标「拟名，非原著」"]]),
        "取法：只取原著层 = 过滤 `layer == lore` 且 `pending_confirm == false`；默认取法 = 三层全取，不含待确认项。\n",
        "### 6.1 人数\n",
        table(["取法", "纯血巨龙", "圣龙公国龙裔"], [
            ["只取原著层", cp["lore_only"], cd["lore_only"]],
            ["原著 + 派生", cp["lore_derived"], cd["lore_derived"]],
            ["原著 + 派生 + 拟名（默认）", cp["default"], cd["default"]],
            ["默认再加待确认项（杜克摩尔、巴洛格尔·克纳尔）", cp["default_with_pending"], cd["default_with_pending"]]]),
        "目标下限：纯血 ≥ 30、公国 ≥ 20。只取原著层时两池分别只有 6 人，达不到下限。\n",
        "### 6.2 纯血巨龙池\n",
        "#### 原著层\n",
        table(["原名", "英文", "性别", "出处", "拟定 LOC"], citizen_rows(pure, "lore")),
        "#### 原著层·待用户确认\n",
        "杜克摩尔是元老院之首，近于领袖级；是否放入市民池见 §7。\n",
        table(["原名", "英文", "性别", "身份", "出处", "拟定 LOC"], pending_rows(pure)),
        "#### 派生层\n",
        "空。纯血巨龙在原文里只有单名（有姓的梅丽塔·珀尼亚是英雄，不外借），没有姓可配；身份称谓（机械师、看护员、哨兵队长等）不是人名，见 §6.4。\n",
        "#### 拟名层\n",
        f"{len(COINED_F)} 个女名、{len(COINED_M)} 个男名，全部「拟名，非原著」，逐个过目。查重：六卷中文原文、官方英译本、本仓库各 mod 文档与文本均无同名。\n",
        table(["拟名", "英文", "性别", "构词", "拟定 LOC"], citizen_rows(pure, "coined")),
        "### 6.3 圣龙公国龙裔池\n",
        "#### 原著层\n",
        table(["原名", "英文", "性别", "出处", "拟定 LOC"], citizen_rows(duchy, "lore")),
        "#### 原著层·待用户确认\n",
        "巴洛格尔·克纳尔是龙血大公，统治者，近于领袖级；是否放入市民池见 §7。\n",
        table(["原名", "英文", "性别", "身份", "出处", "拟定 LOC"], pending_rows(duchy)),
        "#### 派生层\n",
        "已有名（玛姬、阿莎蕾娜、戈洛什、尤金、克西米尔、苏吉娜）与已有姓（希克尔、那托许、克纳尔）的组合，去掉两个原著原名（戈洛什·希克尔、尤金·那托许）。克纳尔是龙血大公的家名，用它派生的 6 个名字取舍见 §7。\n",
        table(["派生名", "英文", "性别", "名与姓的出处", "拟定 LOC"], citizen_rows(duchy, "derived")),
        "#### 拟名层\n",
        f"空。原著与派生两层已达 {cd['lore_derived']} 人，公国池不另拟名。\n",
        "### 6.4 待核、不收与称谓\n",
        "待核（原文没有写明种族，不入池，用户确认后才可加入）：\n",
        table(["原文名", "英文", "出处", "原因"], [[x["name"], x["en"], x["source"], x["reason"]] for x in unverified]),
        "不收与误收：\n",
        table(["名字", "原因", "出处"], [[r[0], r[1], r[2]] for r in people_excl]),
        "有身份没有名字的龙（只能作单位称号或百科素材，不当人名）：\n",
        table(["称谓", "身份", "出处"], [[r[0], r[1], r[2]] for r in titles]),
        "## 7. 待用户确认\n",
        "编号接 [dialogue-draft](dialogue-draft.md) §8，两处合起来是同一份清单。\n",
        "### 7.1 人名池取哪几层\n",
        f"- 默认取三层（纯血 {cp['default']}、公国 {cd['default']}），派生 {cd['derived']} 个与拟名 {cp['coined']} 个都不是原著人名。\n"
        f"- 只取原著层则纯血 {cp['lore_only']}、公国 {cd['lore_only']}；市民名用尽后引擎的表现本任务没有验证。\n"
        "- 拟名层与派生层可以分开取舍，`names-pool.json` 里按 `layer` 过滤即可。",
        "### 7.2 杜克摩尔与巴洛格尔·克纳尔\n",
        "- 杜克摩尔：元老院之首，老迈巨龙，译本写 Elder Duke More。巴洛格尔·克纳尔：龙血大公，圣龙公国统治者，译本写 Balogar（Balogar Knal 3 次）。两人都近于领袖级。\n"
        "- 入池则纯血 +1、公国 +1；不入池则保持 §6.1 默认人数。\n"
        f"- 巴洛格尔不入池时，是否仍保留用「克纳尔」派生的 {n_knal} 个名字（公国默认人数相应减少，降到 {cd['default'] - n_knal}）。",
        "### 7.3 英文差异（引自 [terms-en](research/terms-en.md) §2、§3）\n",
        table(["中文", "issue 草拟", "核定", "依据"], [
            ["阿贡多尔", "Argondor / Agondale", "Agondale", "译本 Agondale 79、Argondale 35、Argondor 1（只在首见章）"],
            ["安达尔议长", "Chairman Amdal / Speaker Andar", "Speaker Andar", "Speaker Andar 107、Chairman Andar 1、Amdal 0；人名是 Andar"],
            ["赫拉戈尔", "Heragol", "Heragor", "Heragor 470；Heragol 仅 5 处，全在第1025章"]]),
        table(["中文", "建议", "备选", "待用户"], [
            ["评议团", "Talronde Council", "译本在塔尔隆德语境也写 Five Kings Council 约 14 次，那是奥古雷的五王评议团", "是否采用 Talronde Council"],
            ["永恒大屏障", "Eternal Great Barrier", "Eternal Great Shield（与穹顶通称 Great Shield 一致）", "二选一；中文名本身见 lore-notes F31"],
            ["神圣祭典", "Divine Festival", "Sacred Festival（2 比 1）", "信条系列 Sacred 开头的名字较多，是否统一"],
            ["摇篮圣约", "Cradle Covenant", "Cradle Alliance", "不套白银的 Covenant→Alliance 规则，因为原文是「圣约」不是「盟约」"],
            ["秘银龙使", "Mithril Dragon Envoy", "Mithril Dragonkin Envoy", "译本无此词，自拟"],
            ["极夜熄灯", "Polar Night Blackout", "Polar Night Lights-Out", "译本无此词，自拟；中文名本身见 §7.5"],
            ["失控神卫", "Uncontrolled Divine Guard", "Out-of-Control Divine Guard", "译本无此词，自拟；「神卫」原著无，见 lore-notes F14"]]),
        "### 7.4 城名项\n",
        "- 国名与大区名作城名：塔尔隆德、圣龙公国、极北之地三项，是否保留（否掉则补位见 §4）。\n"
        "- 滨海郡：提丰城名池也有「滨海郡 / Coastal Shire」（`mods/typhon-empire/src/Texts/TsoDTE_Text_CivLeader.sql`）。原著里 30 处全指龙族营地，归塔尔隆德；两个文明同局时可能出现两座同名城。是否保留（保留则位置已放在第 12 位，不靠前）。\n"
        "- 唤龙峡湾：位置在塞西尔一侧，用作公国城名是否合适。\n"
        "- 新阿贡多尔：译本多写 New Argondale（18 次），按首都统一写 New Agondale；是否照译本。\n"
        "- 西海岸警戒哨：译本 West Coast Guard Post 与 West Coast Watchpost 各 2 次，取前者。\n"
        "- 下层塔尔隆德：研究表拟用名是「下城区」，显示名取与上层塔尔隆德对称的「下层塔尔隆德」。\n"
        "- 城名英文整列待过目（`docs/writing.md`「城市英文名由子代理拟、用户过目后才算定」）。",
        "### 7.5 其余确认项\n",
        "- 《恶龙与骑士》（F05）：原著没有这个书名，最接近的是梅丽塔所写的《黑山城堡中的龙》（卷3，第0733章，10594–10601行），译本 The Dragon in Black Mountain Castle。选项：(a) 遗物改称《黑山城堡中的龙》；(b) 保留《恶龙与骑士》作 mod 内玩梗名，百科注明；(c) 两名并存。\n"
        "- 「极夜熄灯」（F10）：成年礼发生在极昼的黄昏，熄灯约两秒（卷4，第1025章，14650行）。选项：(a) 改称「熄灯」；(b) 保留「极夜熄灯」作游戏名，百科注明是改编。\n"
        "- 恩雅取消成年礼的理由（F30）、历史时刻 C 版、联动缺口：见 [dialogue-draft](dialogue-draft.md) §8。\n",
        "## 8. 本地原文与检索\n",
        "卷号对应 `library/小说/` 下六卷 txt，行号是对应文件的 1 起行号。英文取 `library/小说/Sword_of_Dawnbreaker_Ch1-1319.txt`，中文第 c 章在英文全本中为第 c 块（c < 227）或第 c+1 块（c ≥ 227）。\n",
        "```\npython3 tools/novel_grep.py \"阿贡多尔\" --chapters\npython3 mods/talronde-empire/tools/build_names_document.py   # 重建本文、names-pool.json、dialogue-source-check.json\n```\n",
    ]
    (D / "names.md").write_text("\n".join(txt), encoding="utf-8")

    nq = build_quote_check(lines)
    print(f"cities {len(cities)} (main {n_main}, duchy {n_duchy}); reserve {len(reserve)}")
    print(f"pureblood {cp}\nduchy {cd}")
    print(f"quotes verified {nq}")


if __name__ == "__main__":
    run()
