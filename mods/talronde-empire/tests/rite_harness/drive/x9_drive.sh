#!/bin/bash
# X9 monster faction (T37): test groups of free cities, barbarians (plain and with the stand-in ability) and the exclusive faction, hostility table per faction.
# Fresh game with at least three major players (RUN.txt, section X9). Prints the roles, the groups, the table at t0 and again after TURNS game turns.
#   bash .../x9_drive.sh                 setup, read at t0, pass TURNS (default 2) turns, read again at t<TURNS>
#   SKIP_SETUP=1 bash .../x9_drive.sh    reads only (the setup of this game is done)
#   TURNS=0 bash .../x9_drive.sh         no turn passing
#   E_WAR=0 bash .../x9_drive.sh         the exclusive stand-in stays an ordinary AI player (no war, no never-peace): the control reading
. "$(dirname "$0")/common.sh"
TURNS=${TURNS:-2}
OUT=$(mktemp)   # every row of the readings, all labels
from() { grep -F -- "$1" "$OUT" | grep " label=$2 "; }   # from <fixed string> <label>
table() {   # the pair rows of one label as a table
    printf '%-6s %-9s %-7s %-7s %-8s %-6s %-6s %-6s %-6s %-6s\n' group role owner war peace met canWar change canAtk sim
    from "TSODTL_PROBE rx9 part=pair " "$1" | while read -r row; do
        f() { printf '%s' "$row" | field "$1"; }
        printf '%-6s %-9s %-7s %-7s %-8s %-6s %-6s %-6s %-6s %-6s\n' "$(f group)" "$(f role)" "$(f owner)" "$(f war)" "$(f peace)" "$(f met)" "$(f canWar)" "$(f change)" "$(f canAtk)" "$(f sim)"
    done
}
read_all() {   # read_all <label>: Gameplay readings, then the UI-only readings
    prop TSODTL_RITE_LABEL "\"$1\""
    mark
    run GameCore_Tuner rite_x9_read.lua 60 >/dev/null || { echo "rite_x9_read failed"; exit 1; }
    run InGame rite_x9_ui.lua 30 >/dev/null
    sleep "$SETTLE"
    rows "TSODTL_PROBE rx9" >> "$OUT"
}
report() {   # report <label>
    echo "--- $1 hostility table (war a/b = group owner at war with the target and back; peace = CanMakePeaceWith a/b; change = war declarations the sentinel's attack needs)"
    table "$1"
    echo "--- $1 verdict (hostileAll, noPeaceAll, attackableAll must be true for the qualifying faction; unknown > 0 = a call was not available)"
    from "TSODTL_PROBE rx9 part=verdict" "$1"
    echo "--- $1 units (alive, moved)"
    from "TSODTL_PROBE rx9 part=unit" "$1"
    echo "--- $1 UI readings (flags, human attack, barbarian tribe, loyalty)"
    from "TSODTL_PROBE rx9ui" "$1"
}
if [ -z "$SKIP_SETUP" ]; then
    [ -n "$E_WAR" ] && prop TSODTL_RITE_E_WAR "$E_WAR"
    mark
    run GameCore_Tuner rite_x9_setup.lua 90 >/dev/null || { echo "rite_x9_setup failed"; exit 1; }
    sleep "$GP_WAIT"
    rows "TSODTL_PROBE rx9 part=roles"
    rows "TSODTL_PROBE rx9 part=war_setup"
    rows "TSODTL_PROBE rx9 part=skip"
    rows "TSODTL_PROBE rx9 part=group"
    SETUP=$(rows "TSODTL_PROBE rx9 part=setup")
    echo "$SETUP"
    case "$SETUP" in *"ok=true"*) ;; *) echo "setup failed: no group was built (see the rows above)"; exit 2 ;; esac
fi
read_all t0
report t0
if [ "$TURNS" -gt 0 ]; then
    echo "--- passing $TURNS turn(s)"
    for _ in $(seq 1 "$TURNS"); do pass_turn; done
    read_all "t$TURNS"
    report "t$TURNS"
    echo "--- compare t0 and t$TURNS: the three flags of every group must be the same, the group units alive and still hostile"
fi
echo "ui errors:"; uierrors || echo none
