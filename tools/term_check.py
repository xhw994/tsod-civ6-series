#!/usr/bin/env python3
"""Check that proper names translate the same way across the series mods.

    python term_check.py <mod repo> [<mod repo> ...]             # conflicts across and within mods
    python term_check.py <repos...> --find 罗塞塔                 # every zh/en pair that mentions a name
    python term_check.py <repos...> --dump > terms.md            # merged table, for a new mod's ids.md §6

Sources per repo:
  docs/ids.md section 6 (the term table: | 中文 | English | rows, "A / B" cells pair up by position);
  every LocalizedText / BaseGameText insert in the repo's .sql files, using tags that name things
  (*_NAME, LOC_CITY_NAME_*, LOC_CITIZEN_NAME_*). BaseGameText counts as en_US.
A conflict is one Chinese name with two English spellings (or the reverse); the report lists where
each spelling comes from so a person can decide which one is right.
"""
from __future__ import annotations

import argparse
import re
import sys
from collections import defaultdict
from pathlib import Path

SKIP_DIRS = {".git", ".claude", "Cooked", "node_modules", "__pycache__", "art"}
TEXT_TABLES = {"localizedtext": None, "basegametext": "en_US", "englishtext": "en_US"}
NAME_TAG = re.compile(r"(_NAME$|^LOC_CITY_NAME_|^LOC_CITIZEN_NAME_)")
LANGS = {"en_US", "zh_Hans_CN", "zh_Hans", "zh_Hant_HK"}
CJK = re.compile(r"[一-鿿]")
CONTROL = re.compile(r"\[[A-Z_]+\]|\{[^}]*\}")

Pair = tuple[str, str]              # (zh, en)
Sources = dict[Pair, set[str]]


def sql_tokens(sql: str):
    """Yield ('str', value) for string literals and ('sym', text) for everything else; drops comments."""
    i, n = 0, len(sql)
    while i < n:
        c = sql[i]
        if c == "'":
            j, buf = i + 1, []
            while j < n:
                if sql[j] == "'" and j + 1 < n and sql[j + 1] == "'":
                    buf.append("'")
                    j += 2
                elif sql[j] == "'":
                    break
                else:
                    buf.append(sql[j])
                    j += 1
            yield "str", "".join(buf)
            i = j + 1
        elif sql.startswith("--", i):
            i = sql.find("\n", i)
            i = n if i < 0 else i
        elif sql.startswith("/*", i):
            i = sql.find("*/", i)
            i = n if i < 0 else i + 2
        else:
            m = re.compile(r"[A-Za-z_][A-Za-z0-9_]*|\S").match(sql, i)
            if m:
                yield "sym", m.group(0)
                i = m.end()
            else:
                i += 1


def text_rows(sql: str):
    """Yield (language, tag, text) from INSERT ... INTO <text table> (...) VALUES (...) statements."""
    toks = list(sql_tokens(sql))
    i = 0
    while i < len(toks):
        kind, val = toks[i]
        if not (kind == "sym" and val.upper() == "INTO" and i + 1 < len(toks)):
            i += 1
            continue
        table = toks[i + 1][1].lower()
        i += 2
        if table not in TEXT_TABLES:
            continue
        columns: list[str] = []
        if i < len(toks) and toks[i] == ("sym", "("):
            i += 1
            while i < len(toks) and toks[i] != ("sym", ")"):
                if toks[i][0] == "sym" and toks[i][1] != ",":
                    columns.append(toks[i][1].lower())
                i += 1
            i += 1
        while i < len(toks) and toks[i] != ("sym", ";"):
            if toks[i] == ("sym", "("):
                values, i = [], i + 1
                while i < len(toks) and toks[i] != ("sym", ")"):
                    if toks[i][0] == "str":
                        values.append(toks[i][1])
                    i += 1
                yield from classify(values, columns, TEXT_TABLES[table])
            i += 1


def classify(values: list[str], columns: list[str], fixed_lang: str | None):
    if columns and len(columns) == len(values):
        row = dict(zip(columns, values))
        lang = fixed_lang or row.get("language")
        tag, text = row.get("tag"), row.get("text")
    else:  # no column list: tag starts with LOC_, language is a known code, the rest is text
        tag = next((v for v in values if v.startswith("LOC_")), None)
        lang = fixed_lang or next((v for v in values if v in LANGS), None)
        rest = [v for v in values if v not in (tag, lang)]
        text = rest[0] if rest else None
    if lang and tag and text is not None:
        yield lang, tag, text


def from_texts(repo: Path, label: str, out: Sources) -> None:
    by_tag: dict[str, dict[str, str]] = defaultdict(dict)
    for path in repo.rglob("*.sql"):
        if SKIP_DIRS.intersection(path.relative_to(repo).parts):
            continue
        for lang, tag, text in text_rows(path.read_text(encoding="utf-8-sig", errors="replace")):
            by_tag[tag][lang] = text
    for tag, texts in by_tag.items():
        zh, en = texts.get("zh_Hans_CN"), texts.get("en_US")
        if zh and en and NAME_TAG.search(tag):
            zh, en = CONTROL.sub("", zh).strip(), CONTROL.sub("", en).strip()
            if zh and en and len(zh) <= 24:
                out[(zh, en)].add(f"{label}:text")


def from_ids(repo: Path, label: str, out: Sources) -> None:
    ids = repo / "docs" / "ids.md"
    if not ids.is_file():
        return
    section = re.search(r"^##\s*6\b.*?(?=^##\s|\Z)", ids.read_text(encoding="utf-8"), re.M | re.S)
    if not section:
        return
    for row in section.group(0).splitlines():
        cells = [c.strip() for c in row.strip().strip("|").split("|")]
        if len(cells) < 2 or not CJK.search(cells[0]) or CJK.search(cells[1]) or "---" in cells[1]:
            continue
        zhs = [z.strip() for z in re.split(r"\s*/\s*", cells[0])]
        ens = [e.strip() for e in re.split(r"\s*/\s*", cells[1])]
        pairs = zip(zhs, ens) if len(zhs) == len(ens) else [(cells[0], cells[1])]
        for zh, en in pairs:
            zh = re.sub(r"（[^）]*）", "", zh).strip()
            if zh and en:
                out[(zh, en)].add(f"{label}:ids§6")


def conflicts(pairs: Sources, key: int) -> list[tuple[str, dict[str, set[str]]]]:
    grouped: dict[str, dict[str, set[str]]] = defaultdict(lambda: defaultdict(set))
    for pair, src in pairs.items():
        grouped[pair[key]][pair[1 - key]] |= src
    return sorted((k, v) for k, v in grouped.items() if len(v) > 1)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("repos", nargs="*", help="mod folders; default is every mods/* in this repo")
    ap.add_argument("--find", help="show pairs whose zh or en contains this text")
    ap.add_argument("--dump", action="store_true", help="print the merged table as Markdown")
    args = ap.parse_args()
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")

    repos = [Path(p) for p in args.repos]
    if not repos:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import paths
        repos = paths.mods()
        if not repos:
            sys.exit("term_check: no mods/ directory and no folders were given")
    pairs: Sources = defaultdict(set)
    for repo in repos:
        if not repo.is_dir():
            sys.exit(f"term_check: not a folder: {repo}")
        from_ids(repo, repo.name, pairs)
        from_texts(repo, repo.name, pairs)

    if args.find:
        for (zh, en), src in sorted(pairs.items()):
            if args.find.lower() in zh.lower() or args.find.lower() in en.lower():
                print(f"{zh} = {en}    [{', '.join(sorted(src))}]")
        return 0
    if args.dump:
        print("| 中文 | English | 出处 |\n|---|---|---|")
        for (zh, en), src in sorted(pairs.items()):
            print(f"| {zh} | {en} | {', '.join(sorted(src))} |")
        return 0

    found = 0
    for title, key in (("One Chinese name, several English spellings", 0),
                       ("One English name, several Chinese names", 1)):
        rows = conflicts(pairs, key)
        if rows:
            print(f"## {title} ({len(rows)})")
        for name, variants in rows:
            found += 1
            print(f"- {name}")
            for other, src in sorted(variants.items()):
                print(f"    {other}    [{', '.join(sorted(src))}]")
    print(f"{len(pairs)} name pairs from {len(repos)} repos; {found} to review")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
