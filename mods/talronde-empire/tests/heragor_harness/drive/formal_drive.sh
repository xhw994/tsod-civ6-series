#!/bin/bash
# X12 and T44 through the shipped script (#76): the ceremony's end state is written the way Rite.Finish leaves it, the shipped Scripts/TsoDTL_Heragor.lua reacts at the next turn start.
# Needs the shipped mod and the harness in the game, Heragor in slot PID (default 0: start_game.sh MAPSIZE_SMALL LEADER_TSOD_TALRONDE_HERAGOR LEADER_VICTORIA).
#   bash .../formal_drive.sh                    EGGS=5 (default): state 2, 5 eggs, one turn passes, the launch steps are read; TURNS (default 4) turns then pass
#                                               and the current production is read each turn. The shipped UI script queues the satellite for a human player.
#   EGGS=20 bash .../formal_drive.sh            20 eggs
#   ENQUEUE=1 bash .../formal_drive.sh          the harness queues the satellite itself (UI request), for a shipped build without UI/TsoDTL_HeragorLaunch
#   PID=1 bash .../formal_drive.sh              an AI Heragor: the AI queues the satellite by itself or not
# The kill-event path (Boss kill, handler added at LoadScreenClose) needs a real ceremony: this drive covers the turn-start path and the properties it leaves.
# Route switches are edits of the shipped script (LAUNCH_ROUTE, GRANT_ROCKETRY at its top); redeploy and start a new game after an edit.
. "$(dirname "$0")/common.sh"
EGGS=${EGGS:-5}
TURNS=${TURNS:-4}
PID=${PID:-0}
setup_params
prop TSODTL_HERAGOR_EGGS "$EGGS"
mark
START=$LOGSTART
echo "--- prep"
hgp prep
echo "--- ceremony end state"
hgp rite
echo "--- turn start: the shipped script launches"
pass_turn
hgp props
hgp current
echo "script log:"; tail -n +$((START + 1)) "$LUALOG" 2>/dev/null | grep -F "[TsoDTL] Heragor" | sed 's/^.*\[TsoDTL\]/[TsoDTL]/'
if [ "$PID" = "0" ] && [ "${ENQUEUE:-0}" = "1" ]; then
    echo "--- the harness queues the satellite (UI), the next turn start finishes it"
    prop TSODTL_HERAGOR_PROJECT "\"PROJECT_LAUNCH_EARTH_SATELLITE\""
    hui enqueue
    pass_turn
else
    for _ in $(seq 1 "$TURNS"); do pass_turn; hgp current; done
fi
echo "--- after: properties, panel, ladder"
PR=$(hgp props)
echo "$PR"
[ "$PID" = "0" ] && hui read | grep -E "part=(panel|stats|progress) "
echo "script log:"; tail -n +$((START + 1)) "$LUALOG" 2>/dev/null | grep -F "[TsoDTL] Heragor" | sed 's/^.*\[TsoDTL\]/[TsoDTL]/'
expSpace=$(awk -v e="$EGGS" 'BEGIN{if (e > 20) e = 20; print e}')
echo "verdict launch=$(printf '%s' "$PR" | field launch) satellite=$(printf '%s' "$PR" | field satellite) space=$(printf '%s' "$PR" | field space) expectedSpace=$expSpace"
echo "ui errors:"; uierrors || echo none
