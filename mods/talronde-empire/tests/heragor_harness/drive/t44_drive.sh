#!/bin/bash
# T44 space production multiplier (#76, impl-plan 5.2 T44, balance-analysis 5.6): the ladder rungs against the production a space project really gets.
#   bash .../t44_drive.sh                                       harness rungs, steps 0 1 2 4 8 16 (cumulative percent 0 5 15 35 75 155)
#   STEPS="0 4,16" bash .../t44_drive.sh                        other steps; a step with a comma attaches several rungs (4,16 is the 100 percent cap of 20 eggs, fresh game only)
#   PREFIX=TSOD_TALRONDE_HERAGOR_SPACE_ bash .../t44_drive.sh   the shipped rungs instead of the harness copies (needs the shipped mod in the game)
# Fresh game with the capital founded. The capital gets +200 production, the space project PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE (cost 100000, never completes)
# is queued, one warm-up turn passes, then every step attaches its rungs, passes one turn and compares the progress gained with base * (1 + percent / 100).
# base is the progress one turn gives before any rung. TOL (default 2) is the allowed rounding gap in progress points.
. "$(dirname "$0")/common.sh"
PROJECT=PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE
setup_params
prop TSODTL_HERAGOR_PROJECT "\"$PROJECT\""
[ -n "$PREFIX" ] && prop TSODTL_HERAGOR_PREFIX "\"$PREFIX\""
STEPS=${STEPS:-"0 1 2 4 8 16"}
TOL=${TOL:-2}

echo "--- prep, flat production, enqueue"
hgp prep
hgp basebuff
hui enqueue
hgp current
progress() { hui read | grep "part=progress " | head -n 1; }
echo "--- warm-up turn"
pass_turn
P0=$(progress)
echo "$P0"
base=""
sum=0
printf '%-8s %-9s %-9s %-9s %-9s %-9s %-10s %-6s\n' step percent progress delta expected yield turnsLeft ok
for step in $STEPS; do
    if [ "$step" != "0" ]; then
        prop TSODTL_HERAGOR_RUNGS "\"$step\""
        ROWS=$(hgp rung)
        for r in $(echo "$step" | tr ',' ' '); do sum=$((sum + r)); done
        echo "$ROWS" | grep -E "ok=false" && echo "rung attach failed: $step"
    fi
    before=$(progress)
    pass_turn >/dev/null
    after=$(progress)
    now=$(printf '%s' "$after" | field progress)
    prev=$(printf '%s' "$before" | field progress)
    delta=$(awk -v a="$now" -v b="$prev" 'BEGIN{printf "%d", a - b}')
    [ -z "$base" ] && base=$delta
    pct=$((sum * 5))
    exp=$(awk -v b="$base" -v p="$pct" 'BEGIN{printf "%d", b * (1 + p / 100) + 0.5}')
    ok=$(awk -v d="$delta" -v e="$exp" -v t="$TOL" 'BEGIN{x = d - e; if (x < 0) x = -x; print (x <= t) ? "true" : "false"}')
    printf '%-8s %-9s %-9s %-9s %-9s %-9s %-10s %-6s\n' "$step" "$pct" "$now" "$delta" "$exp" "$(printf '%s' "$after" | field productionYield)" "$(printf '%s' "$after" | field turnsLeft)" "$ok"
done
echo "base=$base per turn; yield and turnsLeft are the UI reads after the turn"
echo "ui errors:"; uierrors || echo none
