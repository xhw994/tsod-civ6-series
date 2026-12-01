#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Rewrites the en_US strings of the mod to the official English translation of the novel (Atlas Studios, Sword of Dawnbreaker).
Only the text values change; tags and identifiers stay. Run from the repository root: python tools/en_terms_official.py [--check]
"""
import glob
import re
import sys

PAT = re.compile(r"(\(\s*'en_US'\s*,\s*'[A-Z0-9_]+'\s*,\s*')((?:[^']|'')*)(')", re.S)

RULES = [
    # Names of places and things (official forms from the novel)
    (r"Sacred Covenant", "Sacred Alliance"),
    (r"Keeper of the Covenant", "Keeper of the Sacred Alliance"),
    (r"Star Temple", "Sacred Stars Temple"),
    (r"Oath Ring", "Oath Stone Circle"),
    (r"Serene Garden", "Tranquil Garden"),
    (r"Ancestral Groves", "Ancestral Forests"),
    (r"Ancestral Grove", "Ancestral Forest"),
    (r"([Ee]very) Grove gets", r"\1 Ancestral Forest gets"),
    (r"including Groves built later", "including Ancestral Forests built later"),
    (r"kept by the new groves", "kept by the new Ancestral Forests"),
    (r"Faith\] Faith of every Grove", "Faith] Faith of every Ancestral Forest"),
    (r"Primal Elves", "Primordial Elves"),
    (r"Everdark Sea", "Sea of Eternal Darkness"),
    (r"Tenwoods Pact", "Sherlin Pact"),
    (r"Theocratic Council", "Theocracy Council"),
    (r"Alliance of Mortal Civilizations", "Alliance of Common Civilizations"),
    (r"Homecomer''s Bridge", "Homeward Bridge"),
    (r"Grayeye Coast", "Grey-eyed Coast"),
    (r"Thuland Duman", "Serandu"),
    (r"Moonvalley", "Moon Valley"),
    (r"Windvalley City", "Wind Valley City"),
    (r"Silverwood", "Silver Forest"),
    (r"Amorn", "Amon"),
    (r"Nature God Faith", "God of Nature Faith"),
    (r"Windtalkers", "Wind Speakers"),
    (r"Windlisteners", "Wind Listeners"),
    (r"Millennial Warriors", "Thousand-Year Warriors"),
    (r"Millennial Legion", "Thousand-Year Legion"),
    (r"the Kingdom of Highridge", "the Highmountain Kingdom"),
    (r"pushed Highridge", "pushed the Highmountain Kingdom"),
    (r"Throne of Dominion", "Hall of Domination"),
    (r"Hall of Dominion", "Hall of Domination"),
    # People
    (r"Chief Minister Valendian Goldvalley", "Prime Minister Valendian Gold Valley"),
    (r"Minister Valendian Goldvalley", "Prime Minister Valendian Gold Valley"),
    (r"Grand Astromancer Velania Silverstar", "Grand Astrologer Vilanya"),
    (r"Grand Astromancer Velania", "Grand Astrologer Vilanya"),
    (r"Velania", "Vilanya"),
    (r"([Aa])stromancers", r"\1strologers"),
    (r"([Aa])stromancer", r"\1strologer"),
    (r"Ilene Vanna", "Elaine"),
    (r"Ilene", "Elaine"),
]


def main():
    check = "--check" in sys.argv
    total = 0
    left = []
    for path in sorted(glob.glob("src/Texts/*.sql") + glob.glob("src/Core/*.sql") + glob.glob("src/Compat/*.sql")):
        raw = open(path, "r", encoding="utf-8", newline="").read()
        changes = []

        def fix(m):
            old = m.group(2)
            new = old
            for rx, rep in RULES:
                new = re.sub(rx, rep, new)
            if new != old:
                changes.append(1)
            return m.group(1) + new + m.group(3)

        out = PAT.sub(fix, raw)
        if out != raw:
            total += len(changes)
            if not check:
                open(path, "w", encoding="utf-8", newline="").write(out)
            print(f"{path}: {len(changes)} strings")
    print("strings changed:", total)
    return 1 if (check and total) else 0


if __name__ == "__main__":
    sys.exit(main())
