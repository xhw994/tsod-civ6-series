#!/bin/bash
# X9 dragon and stimulant strength by era (T10 dragon side). Fresh game with the harness (../RUN.txt, section X9); needs no other step.
#   bash .../x9_drive.sh           the 28 strength readings, the move gain and the two era readings
#   ERA=2 bash .../x9_drive.sh     also moves the attacker's player era to 2 for the run (the game era stays) and prints both
. "$(dirname "$0")/common.sh"
mark
[ -n "$ERA" ] && prop TSODTL_X9_SETERA "$ERA"
run GameCore_Tuner x9_cs_eras.lua 180 >/dev/null || { echo "x9_cs_eras failed"; exit 1; }
sleep 1
rows "TSODTL_PROBE x9cs part=setup"
echo "--- era readings (game era and player era, impl-plan 2.7)"
rows "TSODTL_PROBE x9cs part=era "
rows "TSODTL_PROBE x9cs part=era_set "
rows "TSODTL_PROBE x9cs part=eras "
echo "--- strength readings (good=true for every row is the pass; dmgDiffD and dmgDiffA at most 1)"
printf '%-4s %-20s %-7s %-6s %-6s %-6s %-6s %-6s %-6s %-6s %-6s %-6s\n' step era mode aCS aMod dCS dMod dmgToD expD dmgToA expA good
rows "TSODTL_PROBE x9cs part=case" | while read -r row; do
    f() { printf '%s' "$row" | field "$1"; }
    printf '%-4s %-20s %-7s %-6s %-6s %-6s %-6s %-6s %-6s %-6s %-6s %-6s\n' "$(f step)" "$(f era)" "$(f mode)" "$(f aCS)" "$(f aMod)" "$(f dCS)" "$(f dMod)" "$(f dmgToD)" "$(f expD)" "$(f dmgToA)" "$(f expA)" "$(f good)"
done
rows "TSODTL_PROBE x9cs part=case" | grep -E "err=" 
echo "--- stimulant move"
rows "TSODTL_PROBE x9cs part=moves"
echo "--- summary (bad=0 is the pass)"
rows "TSODTL_PROBE x9cs part=summary"
echo "ui errors:"; uierrors || echo none
