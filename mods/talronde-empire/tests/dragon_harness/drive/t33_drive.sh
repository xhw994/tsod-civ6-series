#!/bin/bash
# T33 driver: no dragon form on foreign land at peace, human form not expelled. Fresh game with the harness (../RUN.txt, section T33). The players start at peace;
# the last block declares war. Skip the world step with SKIP_WORLD=1 when x8_drive.sh world already ran in this game.
#   bash .../t33_drive.sh            (REAL_MEET=1 bash .../t33_drive.sh: the contact comes from the game, see x8_meet.lua)
. "$(dirname "$0")/common.sh"
mark
# REAL_MEET=1: the world step does not force the contact; a scout beside the opponent's border lets the game make it (turns pass until HasMet is true)
[ -n "$REAL_MEET" ] && prop TSODTL_X8_NOMEET 1
if [ -z "$SKIP_WORLD" ]; then
    echo "=== world"
    run GameCore_Tuner x8_world.lua 60 >/dev/null || { echo "x8_world failed"; exit 1; }
    sleep 1; rows "TSODTL_PROBE x8 part=" | tee -a "$ALL"; mark
fi
if [ -n "$REAL_MEET" ]; then
    echo "=== real contact"
    gp x8_meet.lua put
    for _ in 1 2 3 4 5 6; do
        seen "part=meet cmd=put hasMet=true" | grep -qx 0 || break
        pass_turn
        prop TSODTL_X8_CMD '"read"'; run GameCore_Tuner x8_meet.lua 30 >/dev/null; sleep 1
        rows "TSODTL_PROBE x8 part=meet" | tee -a "$ALL"; mark
        grep -q "part=meet cmd=read hasMet=true" "$ALL" && break
    done
fi

echo "=== 1. the gate at peace (forbid=true expected on the opponent's plot, false elsewhere)"
gp x8_t33.lua rule
ui x8_ui.lua diplo

echo "=== 2. a unit on foreign land at peace asks for a form switch"
prop TSODTL_X8_ROUTE '"A"'; prop TSODTL_X8_DMG 0; prop TSODTL_X8_MOVES 2; prop TSODTL_X8_STASH 0
gp x8_unit.lua make
prop TSODTL_X8_GOTO '"I1"'
gp x8_unit.lua goto
prop TSODTL_X8_TARGET '"DRAGON"'
gp x8_unit.lua swap
echo "--- the human form is always allowed"
prop TSODTL_X8_TARGET '"ENVOY"'
gp x8_unit.lua swap
gp x8_unit.lua kill

echo "=== 3. human form entering foreign land at peace (E envoy type, M military control, B dragon type with the envoy ability)"
gp x8_t33.lua units
ui x8_ui.lua reach
ui x8_ui.lua enter
gp x8_t33.lua entered
pass_turn
gp x8_t33.lua after
echo "--- scripted entry (PlaceUnit onto the inside plot), then one more turn"
gp x8_t33.lua place
pass_turn
gp x8_t33.lua after
gp x8_t33.lua clear

echo "=== 4. at war the gate opens"
gp x8_unit.lua war
gp x8_t33.lua rule
gp x8_unit.lua make
gp x8_unit.lua goto
prop TSODTL_X8_TARGET '"DRAGON"'
gp x8_unit.lua swap
gp x8_unit.lua kill

echo "--- T33 table"
grep -E "part=(rule|swap) " "$ALL" | grep -E "plot=|target=" | sed 's/^TSODTL_PROBE x8 //'
echo "--- expulsion (expelled=true for M and false for E and B is the pass)"
grep "part=after" "$ALL" | sed 's/^TSODTL_PROBE x8 //'
echo "ui errors:"; uierrors || echo none
echo "all rows: $ALL"
