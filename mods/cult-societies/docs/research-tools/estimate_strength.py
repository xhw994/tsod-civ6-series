#!/usr/bin/env python3
"""Order-of-magnitude comparison of society strength. Every number below is an ASSUMPTION, not a measurement.

Reference empire (snapshot around turn 150): 8 cities, average population 10, 5 coastal with a harbor,
4 campuses with a university, 4 holy sites, 3 commercial hubs with a bank, 5 cities with an Entertainment Complex
(arena + zoo + stadium reached in 3 of them). Change the constants and rerun.
"""
CITIES, POP, COASTAL, HARBORS = 8, 10, 5, 5
CAMPUS, HOLY, BANKS, EC_T1, EC_T2, EC_T3 = 4, 4, 3, 5, 4, 3
SEA_TILES, SEA_RES = 5, 2          # worked sea tiles / sea resource tiles per coastal city
W = dict(sci=1.0, cul=1.0, prod=1.0, food=0.6, gold=0.5, faith=0.5, amen=1.5, spy=6.0, slot=6.0, unit=8.0, cs=0.25)

def v(**k): return sum(W[n] * x for n, x in k.items())

official = {
  "Owls":      [v(slot=1, cul=3), v(sci=0, cul=0, gold=0, prod=0) + 3 * v(gold=0) + BANKS * v(cul=4, gold=2),
                v(slot=1, amen=0) + v(spy=2), v(sci=2, cul=2, gold=2)],
  "Hermetic":  [4 * v(sci=1.5), CAMPUS * v(prod=2, sci=1), v(cul=2, sci=2, gold=2), v(sci=6)],
  "Voidsingers": [CITIES * v(faith=4, cul=1), CITIES * v(sci=1, cul=1, gold=1) * 0.2 * 8 * 0.5, v(spy=0, cul=1) + v(unit=1), v(faith=6)],
  "Sanguine":  [v(unit=1), v(unit=2), v(unit=3), v(unit=4)],
}
# cumulative strength at each level: later levels keep earlier effects
def cumulate(levels):
    out, t = [], 0
    for x in levels: t += x; out.append(t)
    return out

new = {
  # Storm: tower (science per harbor), sea resources +1 science, sea tiles +1 food, fleet mobility
  "Storm":     [HARBORS * v(sci=2) + COASTAL * SEA_RES * v(sci=1) + COASTAL * SEA_TILES * v(food=1) + v(unit=0) + 2 * 0.5,
                v(unit=2), v(unit=1), v(unit=4)],
  "Sleepers":  [v(amen=CITIES), v(sci=EC_T1 * POP / 2 * 1.0), v(spy=2, sci=1) + EC_T2 * POP / 2 * v(cul=1), EC_T3 * POP / 2 * v(sci=1, cul=1)],
  "Oblivion":  [HOLY * v(food=1, faith=1) + CITIES * v(food=1, faith=0), v(unit=1, food=4), v(unit=2, prod=2), v(sci=8)],
}
def show(name, d, base):
    print(f"\n{name}")
    for k, lv in d.items():
        cum = cumulate(lv)
        print(f"  {k:12s} levels {[round(x,1) for x in lv]}  cumulative {[round(x,1) for x in cum]}  vs official {[round(c/b,2) for c,b in zip(cum,base)]}")
med = [sorted(cumulate(o)[i] for o in official.values())[len(official)//2 - 0] for i in range(4)]
print("official cumulative:")
for k, lv in official.items(): print(f"  {k:12s} {[round(x,1) for x in cumulate(lv)]}")
print("official median (upper of 4):", [round(x, 1) for x in med])
show("new designs (draft v0.2)", new, med)
