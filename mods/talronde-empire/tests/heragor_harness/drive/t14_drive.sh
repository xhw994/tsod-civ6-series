#!/bin/bash
# T14 Heragor population science (#76, impl-plan 5.2 T14): the capital's science against base * (1 + 4 percent per step), steps = min(10, population / 10), cap 40 percent.
# Needs the shipped mod (TSODTalrondeEmpire) and the harness in the game, Heragor in slot 0 (start_game.sh MAPSIZE_SMALL LEADER_TSOD_TALRONDE_HERAGOR LEADER_VICTORIA).
#   bash .../t14_drive.sh                  MODE=tier (default): writes the tier plot properties directly for TIERS (default 0 1 2 3 5 10), reads science at once and again a second later
#   MODE=pop bash .../t14_drive.sh         the shipped path: sets the capital's population to each of POPS (default 5 10 20 40 70 100 130), passes a turn, reads the script's steps and the science
# The capital gets a flat +200 science first (one percent is 2 points). TOL (default 1) is the allowed gap in science points.
. "$(dirname "$0")/common.sh"
MODE=${MODE:-tier}
TOL=${TOL:-1}
setup_params
echo "--- prep (the leader must be LEADER_TSOD_TALRONDE_HERAGOR)"
hgp prep
hgp basebuff
sci() { printf '%s' "$1" | field sci; }
ok() { awk -v d="$1" -v e="$2" -v t="$TOL" 'BEGIN{x = d - e; if (x < 0) x = -x; print (x <= t) ? "true" : "false"}'; }

if [ "$MODE" = "tier" ]; then
    prop TSODTL_HERAGOR_TIER 0
    BASE=$(sci "$(hgp tier)")
    sleep 1
    BASE_LATE=$(sci "$(hgp yields)")
    echo "base science: immediate $BASE, a second later $BASE_LATE"
    printf '%-7s %-10s %-10s %-10s %-9s %-9s\n' tiers immediate late expected immOk lateOk
    for n in ${TIERS:-0 1 2 3 5 10}; do
        prop TSODTL_HERAGOR_TIER "$n"
        IMM=$(sci "$(hgp tier)")
        sleep 1
        LATE=$(sci "$(hgp yields)")
        EXP=$(awk -v b="$BASE_LATE" -v n="$n" 'BEGIN{printf "%.2f", b * (1 + 0.04 * n)}')
        printf '%-7s %-10s %-10s %-10s %-9s %-9s\n' "$n" "$IMM" "$LATE" "$EXP" "$(ok "$IMM" "$EXP")" "$(ok "$LATE" "$EXP")"
    done
    echo "immOk=false with lateOk=true means the yield refreshes later than the property write: repeat with MODE=pop, which passes a turn between write and read"
else
    echo "--- warm-up turn"
    pass_turn
    echo "base science at the start: $(sci "$(hgp yields)")"
    # a population change moves the city's own yields and its other percent modifiers (the 4 percent per step adds to them), so every row reads the same city with the tier
    # properties at 0 and at 1 right after the read; the step is linear when science = sci0 + stacks * (sci1 - sci0)
    printf '%-7s %-7s %-8s %-9s %-9s %-10s %-10s %-10s %-8s %-8s\n' target pop stacks tiers science sci0 sci1 expected stepsOk sciOk
    for p in ${POPS:-5 10 20 40 70 100 130}; do
        prop TSODTL_HERAGOR_POP "$p"
        hgp pop >/dev/null
        pass_turn >/dev/null
        Y=$(hgp yields)
        PR=$(hgp props)
        pop=$(printf '%s' "$Y" | field pop)
        stacks=$(printf '%s' "$PR" | field stacks)
        [ -z "$stacks" ] || [ "$stacks" = "nil" ] && stacks=0
        tiers=$(printf '%s' "$PR" | field tiers)
        science=$(sci "$Y")
        prop TSODTL_HERAGOR_TIER 0
        SCI0=$(sci "$(hgp tier)")
        prop TSODTL_HERAGOR_TIER 1
        SCI1=$(sci "$(hgp tier)")
        prop TSODTL_HERAGOR_TIER "$stacks"
        hgp tier >/dev/null
        expSteps=$(awk -v p="$pop" 'BEGIN{s = int(p / 10); if (s > 10) s = 10; print s}')
        EXP=$(awk -v b="$SCI0" -v o="$SCI1" -v n="$stacks" 'BEGIN{printf "%.2f", b + n * (o - b)}')
        printf '%-7s %-7s %-8s %-9s %-9s %-10s %-10s %-10s %-8s %-8s\n' "$p" "$pop" "$stacks" "$tiers" "$science" "$SCI0" "$SCI1" "$EXP" "$([ "$stacks" = "$expSteps" ] && echo true || echo false)" "$(ok "$science" "$EXP")"
    done
    echo "stepsOk: the script's steps equal min(10, population / 10) of the population read after the turn; sciOk: science is linear in the steps (sci0 + stacks * (sci1 - sci0))"
fi
echo "ui errors:"; uierrors || echo none
