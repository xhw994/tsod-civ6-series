#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Rewrites the English strings of the mod to the official English translation of the novel
(Atlas Studios, "Sword of Dawnbreaker"; library: ../Civ6 modding/黎明之剑-素材/小说/英文版/).
Only English text values change; LOC tags, identifiers and the Chinese texts stay.

    python tools/en_terms_official.py            rewrite src/Texts/*.sql
    python tools/en_terms_official.py --docs     also rewrite the Workshop / GitHub READMEs
    python tools/en_terms_official.py --check    list what would change, write nothing
"""
import glob
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')

# (regex, replacement), applied in order to each English string.
RULES = [
    # --- the world ---
    (r"Kingdom of Ansu", "Anzu Kingdom"),
    (r"\bAnsu\b", "Anzu"),
    (r"Fog Moon Rebellion", "Fog Month turmoil"),
    (r'"Deity Catastrophe"', '"Divine Calamity"'),
    (r"the crystal-cluster monsters, and the War of the God Hunt", "the Crystal Cluster War, and the God Hunt Campaign"),
    (r"\b[Mm]ana [Tt]ide\b", "Dark Wave"),
    (r"Holy Spirit Plain\b", "Plains of the Holy Spirits"),
    (r"Theocra(?:tic|cy) Council", "Authority Council"),
    (r"from Baren", "from Balon"),
    (r"the Gate project", "the portal project"),
    (r"Dark Mountains\b", "Dark Mountain Range"),
    (r"Crushed Stone Ridge", "Broken Stone Ridge"),
    (r"Rockstone Fortress", "Rocky Ridges Fortress"),
    (r"Defiers' Fortress", "Defied Fortress"),
    (r"Tansan Town", "Tanzan Town"),
    (r"Government Office", "Administrative Office"),
    (r"Machinery Works", "Mechanical Manufacturing Facility"),
    (r"Grand Arcanist", "Great Arcanist"),
    (r"\bthe House of Moen\b", "the Moen family"),
    (r"\bHouse Gran\b", "the Gran family"),
    (r"\bHouse Cecil\b", "the Cecil Clan"),
    (r"the Night Goddess", "Lady Night"),
    (r"a Dream Lantern", "a dream lantern"),
    (r"mind network", "Mind Network"),
    # --- Magic Guide (魔导) / Magic Web (魔网) ---
    (r"Mana Obelisk", "Magic Obelisk"),
    (r"[Mm]ana obelisk", "Magic Obelisk"),
    (r"maginet technology", "Magic Web technology"),
    (r"the maginet", "the Magic Web"),
    (r"over the maginet", "over the Magic Web"),
    (r"Magitech Research Institute", "Magic Guide Technology Research Institute"),
    (r"Modern magitech theory", "Modern Magic Guide Technology"),
    (r"self-sustaining magitech device", "self-sustaining magic-guided device"),
    (r"magitech warship", "magic-guided warship"),
    (r"magitech flagship", "magic-guided flagship"),
    (r'"shadow plays," a new kind of drama', '"Shadow Drama," a new kind of performance'),
    (r"the first shadow play was shown", "the first Shadow Drama was shown"),
    (r"magitech components", "magic-guided components"),
    (r"magitech industry", "magic-guided industry"),
    (r"magitech", "Magic Guide Technology"),
    # --- titles ---
    (r"Great Governor of Cecil", "Grand Governor of Cecil"),
    (r"Great Governor/Great Scientist", "Grand Governor/Great Scientist"),
    (r"^The Sword of Dawn$", "Sword of Dawnbreaker"),
    (r"Ability: (\*?)The Sword of Dawn", r"Ability: \1Sword of Dawnbreaker"),
    (r"Great Patriarch", "Great Shepherd"),
    (r"Grand Patriarch", "Great Shepherd"),
    # --- people ---
    (r"Selena Gelfin", "Selena Gerfen"),
    (r"Hettie", "Heidi"),
    (r"\bFelm\b", "Philem"),
    (r"Jennie Perro", "Jenni Perot"),
    (r"\bJennie\b", "Jenni"),
    (r"Leite Aviken", "Wright Aiviken"),
    (r"\bLeite\b", "Wright"),
    (r"\bPitman\b", "Pittman"),
    (r"Santis Saide", "Santis Seid"),
    (r"Ravenkiss", "Ravencrest"),
    (r"Bodwin Franklin", "Baldwin Franklin"),
    (r"Elvin Franklin", "Elywen Franklin"),
    (r"Cromwell Whitemountain", "Cromwell Whiteshill"),
    (r"Sewen Terry", "Sevin Terry"),
    (r"Cody Baldwin", "Kode Baldwin"),
    (r"^'Scarface' Anton$", "Scarface Anton"),
    (r"^'Witch' Giply$", "Witch Giply"),
    (r"^Hamel$", "Hummel"),
    (r"^Holm$", "Holme"),
    (r"Rebecca crystal", "Rebecca Crystal"),
    # --- places (city names are bare, like the other Civ6 city names) ---
    (r"^Fertile Woodlands$", "Fertile Woods"),
    (r"^Frostwood Village$", "Frost Wood Village"),
    (r"^Slantwood Valley$", "Slanting Forest Valley"),
    (r"^Tamdulur$", "Tamdor"),
    (r"^Tenwoods$", "Sherlin"),
    (r"^Longstone Town$", "Feldspar Town"),
    (r"^Hall Shire$", "Hall County"),
    (r"^Luntatelle Shire$", "Runtatel County"),
    (r"^Saint Sunil$", "Soniel"),
    (r"^Rockstone$", "Rocky Ridges"),
    (r"^Megalith$", "The White City"),
]

NL = chr(10)
ASCII_ONLY = re.compile(r"^[\x20-\x7e‘’“”—–]*$")
TAGLIKE = re.compile(r"^[A-Z0-9_:\.]+$")
TOKEN = re.compile(r"--[^\n]*|'((?:[^']|'')*)'")


def rewrite(s):
    for rx, rep in RULES:
        s = re.sub(rx, rep, s)
    return s


def process_sql(raw, report, path):
    def sub(m):
        if m.group(1) is None:                      # a comment
            return m.group(0)
        body = m.group(1)
        text = body.replace("''", "'")
        if not text or TAGLIKE.match(text) or not ASCII_ONLY.match(text):
            return m.group(0)
        new = rewrite(text)
        if new == text:
            return m.group(0)
        report.append((path, text, new))
        return "'" + new.replace("'", "''") + "'"
    return TOKEN.sub(sub, raw)


def main():
    check = '--check' in sys.argv
    report = []
    for path in sorted(glob.glob(os.path.join(ROOT, 'src', 'Texts', '*.sql'))):
        raw = open(path, encoding='utf-8', newline='').read()
        out = process_sql(raw, report, os.path.basename(path))
        if out != raw and not check:
            open(path, 'w', encoding='utf-8', newline='').write(out)
    for rel in (('README.md', 'README_EN.md', os.path.join('src', 'README_EN.md')) if '--docs' in sys.argv else ()):
        path = os.path.join(ROOT, rel)
        raw = open(path, encoding='utf-8', newline='').read()
        out = rewrite(raw)
        if out != raw:
            for l1, l2 in zip(raw.split(NL), out.split(NL)):
                if l1 != l2:
                    report.append((rel, l1[:300], l2[:300]))
            if not check:
                open(path, 'w', encoding='utf-8', newline='').write(out)
    for path, old, new in report:
        print('%s\n  - %s\n  + %s' % (path, old, new))
    print('strings changed:', len(report))
    return 0


if __name__ == '__main__':
    sys.exit(main())
