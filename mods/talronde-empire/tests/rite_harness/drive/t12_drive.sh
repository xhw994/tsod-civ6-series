#!/bin/bash
# T12 sacrifice reward (#74): the egg stock steps, the reward read as capital production and science, against min(YIELD * eggs, CAP).
# Fresh game with the capital founded (RUN.txt, section T12). Run once per game: the modifiers stay attached.
#   bash .../t12_drive.sh
#   EGGS="0,5,50,60" YIELD=1 CAP=50 bash .../t12_drive.sh      other stock steps and parameters
#   AFTER_TURN=1 bash .../t12_drive.sh                         also passes one turn and reads again (the yields may refresh only at turn processing)
. "$(dirname "$0")/common.sh"
[ -n "$EGGS" ] && prop TSODTL_RITE_T12_EGGS "\"$EGGS\""
[ -n "$YIELD" ] && prop TSODTL_RITE_T12_YIELD "$YIELD"
[ -n "$CAP" ] && prop TSODTL_RITE_T12_CAP "$CAP"
gp_step rite_t12_sacrifice.lua TSODTL_RITE_T12_CMD run 90
OUT=$(rows "TSODTL_PROBE rt12")
echo "$OUT" | grep -E "part=(formal|base) "
printf '%-6s %-7s %-7s %-6s %-9s %-9s %-9s %-9s %-7s %-7s %-6s\n' eggs stock reward rungs prod expProd sci expSci prodOk sciOk stale
echo "$OUT" | grep "part=step " | while read -r row; do
    f() { printf '%s' "$row" | field "$1"; }
    printf '%-6s %-7s %-7s %-6s %-9s %-9s %-9s %-9s %-7s %-7s %-6s\n' "$(f eggs)" "$(f stock)" "$(f reward)" "$(f rungs)" "$(f prod)" "$(f expProd)" "$(f sci)" "$(f expSci)" "$(f prodOk)" "$(f sciOk)" "$(f stale)"
done
echo "$OUT" | grep -E "part=(final|step) .*err="
echo "$OUT" | grep "part=final "
if [ -n "$AFTER_TURN" ]; then
    pass_turn
    gp_step rite_t12_sacrifice.lua TSODTL_RITE_T12_CMD read 30
    rows "TSODTL_PROBE rt12 part=read"
fi
echo "ui errors:"; uierrors || echo none
