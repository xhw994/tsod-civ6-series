#!/usr/bin/env python3
"""v2: only worked tiles produce, population by era as Dylan gave it. All numbers are ASSUMPTIONS, not measurements.

Population per city: Classical 4, Medieval/Renaissance 8, Industrial 14, Atomic 18.
Weights per turn: science 1, culture 1, production 1, food 0.6, gold 0.5, faith 0.5.
"""
W = dict(sci=1, cul=1, prod=1, food=.6, gold=.5, faith=.5)
ERA = ["L1 Classical", "L2 Medieval", "L3 Industrial", "L4 Atomic"]
POP    = [4, 8, 14, 18]
CITIES = [4, 7, 10, 12]
COAST  = [2, 4, 5, 6]      # coastal cities
HARBOR = [1, 3, 5, 6]      # coastal cities that already have harbor tier-1 building (tower / bonuses only there)
SEA    = [1.0, .7, .6, .55]  # share of the worked population on sea tiles in those cities (Dylan: 4 pop -> about +4)
SEARES = [1, 1.5, 2, 2]    # worked sea resource tiles per harbor city
EC1, EC2, EC3 = [.45, .75, .95, 1.0], [0, .15, .75, .95], [0, 0, .35, .8]  # share of cities covered by tier1/2/3 node, with the 6-tile spread
NURS   = [1, 2, 3, 4]      # worked bramble nurseries per city

def storm(i):
    h, p = HARBOR[i], POP[i]
    d = {"tower": h * 2 * W["sci"], "sea resources": h * SEARES[i] * W["sci"], "sea tiles food": h * p * SEA[i] * 1 * W["food"], "navy +1 move (utility)": 1}
    if i >= 1: d["rune clipper (unit value)"] = 8
    if i >= 2: d["storm immunity + free embark (utility)"] = 6
    if i >= 3: d["naga + civilian faith purchase (utility)"] = 10
    return d
def sleepers(i):
    n, p = CITIES[i], POP[i]
    half = n * p / 2
    # tier1: +1 sci per 2 pop; tier2: +1 cul per 2 pop; tier3 adds +1 sci +1 cul again
    sci = half * (EC1[i] + EC3[i]); cul = half * (EC2[i] + EC3[i])
    d = {"L1 all cities +1 amenity, +1 diplomatic visibility": n * 1.5}
    if i >= 1: d["mind-network nodes science"] = sci; d["mind-network nodes culture"] = cul
    if i >= 2: d["spies +2, espionage (value)"] = 14
    if i >= 3: d["Project Zero science (value)"] = 8
    return d
def oblivion(i):
    n, k = CITIES[i], NURS[i]
    d = {"nursery food+faith": n * k * (W["food"] + W["faith"])}
    if i >= 1: d["nursery +1 food"] = n * k * W["food"]; d["Great Evolution (unit value)"] = 8
    if i >= 2: d["nursery +1 production"] = n * k * W["prod"]; d["crystal giants (3 x unit value 8, minus 3 pop)"] = 24 - 3
    if i >= 3: d["nursery +2 science"] = n * k * 2 * W["sci"]; d["Final Defiance (value)"] = 12
    return d
# Guessed per-level increments for the official societies (NOT measured); cumulative is used as the yardstick.
official = {"Owls": [8, 14, 18, 20], "Hermetic": [5, 10, 14, 18], "Voidsingers": [8, 16, 18, 20], "Sanguine": [8, 12, 16, 20]}
def cum(v):
    t = 0; o = []
    for x in v: t += x; o.append(t)
    return o
offc = {k: cum(v) for k, v in official.items()}
med = [sorted(offc[k][i] for k in offc)[1] for i in range(4)]   # lower-middle of four

print("official cumulative (guess):", offc, "\nmedian used:", med)
for name, f in (("Storm", storm), ("Sleepers", sleepers), ("Oblivion", oblivion)):
    print(f"\n== {name}")
    per = []
    for i in range(4):
        d = f(i); tot = sum(d.values()); per.append(tot)
        print(f"  {ERA[i]}: total {tot:.1f}  = " + "; ".join(f"{k} {v:.1f}" for k, v in d.items()))
    # f() already lists the whole state at each level, so totals are cumulative states
    print("  ratio to official median:", [round(t / m, 2) for t, m in zip(per, med)])
