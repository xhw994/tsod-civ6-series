#!/usr/bin/env python3
"""Search the novel text and print every hit with a citation (volume, chapter, title, line).

    python novel_grep.py 罗塞塔                      # hits, newest volume last
    python novel_grep.py 罗塞塔 --chapters            # which chapters mention it, with hit counts
    python novel_grep.py "只要你活着" --verify       # is this quote verbatim in the book? exit 1 if not
    python novel_grep.py "冬[狼堡]" --regex --limit 50
    python novel_grep.py --chapter 1024 --lines 60    # read the opening of a chapter

Citation format: 卷4，第1024章《标题》，14827行 (the form the mods' docs use).
The library is found from --library, then $TSOD_LIBRARY, then the nearest ancestor folder that has
a 黎明之剑-素材 child; the novel is its 小说/ folder (six UTF-8 txt volumes).
"""
from __future__ import annotations

import argparse
import os
import re
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path

LIBRARY_NAME = "黎明之剑-素材"
NOVEL_DIR = "小说"
VOLUME_FILE = re.compile(r"^(\d+)-.*\.txt$")
CHAPTER_HEAD = re.compile(r"^\s*第(\d{1,4})章\s*(.*?)\s*$")


@dataclass
class Line:
    volume: int
    number: int          # 1-based line number in the volume file
    chapter: int         # 0 before the first chapter heading
    title: str
    text: str

    def cite(self) -> str:
        if not self.chapter:
            return f"卷{self.volume}，正文前，{self.number}行"
        return f"卷{self.volume}，第{self.chapter:04d}章《{self.title}》，{self.number}行"


def find_library(explicit: str | None) -> Path:
    if explicit:
        return Path(explicit)
    env = os.environ.get("TSOD_LIBRARY")
    if env:
        return Path(env)
    # realpath follows the skills-folder junction back to the repo, which sits next to the library.
    for parent in Path(os.path.realpath(__file__)).parents:
        candidate = parent / LIBRARY_NAME
        if candidate.is_dir():
            return candidate
    sys.exit(f"novel_grep: no {LIBRARY_NAME} folder found; pass --library or set TSOD_LIBRARY")


def load_volumes(library: Path) -> list[Line]:
    folder = library / NOVEL_DIR
    files = sorted(
        (int(m.group(1)), p) for p in folder.glob("*.txt") if (m := VOLUME_FILE.match(p.name))
    )
    if not files:
        sys.exit(f"novel_grep: no volume txt files in {folder}")
    lines: list[Line] = []
    for volume, path in files:
        chapter, title = 0, ""
        with path.open(encoding="utf-8", errors="replace") as fh:
            for number, raw in enumerate(fh, 1):
                text = raw.rstrip("\r\n")
                head = CHAPTER_HEAD.match(text)
                if head and not text.startswith(("　", " ")):
                    chapter, title = int(head.group(1)), head.group(2)
                lines.append(Line(volume, number, chapter, title, text))
    return lines


def excerpt(text: str, span: tuple[int, int], width: int) -> str:
    start, end = max(0, span[0] - width), min(len(text), span[1] + width)
    body = text[start:end].strip().replace("　", "")
    return ("…" if start else "") + body + ("…" if end < len(text) else "")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pattern", nargs="?", help="text to find (literal unless --regex)")
    ap.add_argument("--regex", action="store_true", help="treat the pattern as a Python regex")
    ap.add_argument("--verify", action="store_true", help="quote check: exit 0 and cite if found verbatim")
    ap.add_argument("--chapters", action="store_true", help="list matching chapters with hit counts")
    ap.add_argument("--chapter", type=int, help="print the opening of chapter N")
    ap.add_argument("--lines", type=int, default=40, help="lines to print with --chapter (default 40)")
    ap.add_argument("--limit", type=int, default=30, help="max hits to print (default 30, 0 = all)")
    ap.add_argument("--width", type=int, default=40, help="characters of context on each side (default 40)")
    ap.add_argument("--volume", type=int, action="append", help="only search these volumes (repeatable)")
    ap.add_argument("--library", help="path to the 黎明之剑-素材 folder")
    args = ap.parse_args()

    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    lines = load_volumes(find_library(args.library))
    if args.volume:
        lines = [ln for ln in lines if ln.volume in args.volume]

    if args.chapter is not None:
        body = [ln for ln in lines if ln.chapter == args.chapter]
        if not body:
            print(f"chapter {args.chapter} not found")
            return 1
        print(body[0].cite())
        for ln in body[: args.lines]:
            print(f"{ln.number:>7}  {ln.text}")
        return 0

    if not args.pattern:
        ap.error("give a pattern, or --chapter N")
    try:
        rx = re.compile(args.pattern if args.regex else re.escape(args.pattern))
    except re.error as exc:
        ap.error(f"bad regex: {exc}")

    hits = [(ln, m) for ln in lines for m in rx.finditer(ln.text)]

    if args.verify:
        if not hits:
            # Line-wrapped quotes and stray spaces are the usual reason for a miss.
            squeezed = re.sub(r"\s+", "", args.pattern)
            hits = [(ln, m) for ln in lines for m in re.finditer(re.escape(squeezed), re.sub(r"\s+", "", ln.text))]
        if not hits:
            print("NOT FOUND verbatim. Mark it as an adaptation, or search a shorter fragment.")
            return 1
        for ln, _ in hits[:5]:
            print(f"FOUND  {ln.cite()}")
        if len(hits) > 5:
            print(f"… {len(hits)} places in all")
        return 0

    if args.chapters:
        counts = Counter((ln.volume, ln.chapter, ln.title) for ln, _ in hits)
        for (volume, chapter, title), n in sorted(counts.items()):
            print(f"卷{volume} 第{chapter:04d}章《{title}》  {n}")
        print(f"{len(counts)} chapters, {len(hits)} hits")
        return 0 if hits else 1

    shown = hits if args.limit == 0 else hits[: args.limit]
    for ln, m in shown:
        print(f"{ln.cite()}\n    {excerpt(ln.text, m.span(), args.width)}")
    per_volume = Counter(ln.volume for ln, _ in hits)
    summary = "  ".join(f"卷{v}:{n}" for v, n in sorted(per_volume.items()))
    more = f" (showing {len(shown)}; --limit 0 for all)" if len(shown) < len(hits) else ""
    print(f"{len(hits)} hits{more}  {summary}")
    return 0 if hits else 1


if __name__ == "__main__":
    sys.exit(main())
