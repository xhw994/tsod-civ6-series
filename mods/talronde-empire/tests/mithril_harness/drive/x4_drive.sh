#!/bin/bash
# X4 driver (ledger listener, EXECUTE_SCRIPT write, persistence). Phases, run in this order on one game (see ../RUN.txt, section X4):
#   bash .../x4_drive.sh build      setup, recount, relics, great works, one move; prints the judging rows
#   bash .../x4_drive.sh save       saves TSODTL_X4 (then leave the game as RUN.txt says)
#   bash .../x4_drive.sh check      after the load: Gameplay and UI read the same cities again
#   bash .../x4_drive.sh transfer   LAST, guarded: gifts city B to the AI (engine crash risk); run only after save
. "$(dirname "$0")/common.sh"
PHASE=${1:-build}
mark

# recount <kind>: asks the listener (kind 1 changed cities, 2 every city, 3 print only), waits for its answer
recount() {
    prop TSODTL_MP_CMD_KIND "$1"
    run GameCore_Tuner x4_cmd.lua 30 >/dev/null
    sleep "$SETTLE"
}
reads() {
    run InGame x4_read_ui.lua 30 >/dev/null
    run GameCore_Tuner x4_read_gp.lua 30 >/dev/null
}

case "$PHASE" in
build)
    run GameCore_Tuner x4_setup.lua 60 || { echo "x4_setup failed"; exit 1; }
    sleep "$SETTLE"
    echo "--- listener subscriptions (a missing event is a gap that the turn-start recount covers)"
    rows "part=ui_listen"
    recount 2
    reads
    for n in 1 2; do
        run GameCore_Tuner x4_relic.lua 30
        sleep "$SETTLE"
    done
    recount 1
    prop TSODTL_X4_CLASS '"GREAT_PERSON_CLASS_WRITER"'
    run GameCore_Tuner x4_person.lua 30
    sleep 1
    run InGame x4_activate.lua 30
    sleep "$SETTLE"
    recount 1
    prop TSODTL_X4_MOVE_RELIC 1
    run InGame x4_move.lua 30
    sleep "$SETTLE"
    prop TSODTL_X4_MOVE_RELIC 0
    run InGame x4_move.lua 30
    sleep "$SETTLE"
    recount 1
    reads
    echo "--- events that fired (n counts every firing)"
    rows "part=ui_event" | field name | sort | uniq -c
    echo "--- commands received by Gameplay"
    rows "part=gp_sync" | tail -n 8
    echo "--- compare UI counts with the written properties (match=false is a miss)"
    rows "part=ui_read"
    rows "part=ui_summary" | tail -n 3
    echo "--- verdict inputs"
    echo "ownMatch / own: $(rows 'part=ui_summary' | tail -n 1 | field ownMatch) / $(rows 'part=ui_summary' | tail -n 1 | field own)"
    echo "foreignReadable / foreign: $(rows 'part=ui_summary' | tail -n 1 | field foreignReadable) / $(rows 'part=ui_summary' | tail -n 1 | field foreign)"
    echo "localIsTalronde (false = T7: the listener reports with a non-Talronde local player): $(rows 'part=ui_summary' | tail -n 1 | field localIsTalronde)"
    echo "ui errors:"; uierrors || echo none
    ;;
save)
    run InGame x4_save.lua 30
    sleep 5
    ls -l "$CIV6_USER_DIR/Saves/Single/" | grep TSODTL_X4 || echo "no TSODTL_X4 save file: advisor popup open?"
    ;;
check)
    reads
    echo "--- after the load: every own city must show match=true and the same counts as before the save"
    rows "part=ui_read"
    rows "part=gp_read"
    rows "part=gp_player"
    rows "part=ui_summary" | tail -n 1
    ;;
transfer)
    prop TSODTL_X4_ALLOW_TRANSFER 1
    run GameCore_Tuner x4_transfer.lua 30
    sleep "$SETTLE"
    recount 1
    reads
    rows "part=ui_event" | grep -E "name=(CityTransfered|CityRemovedFromMap|CityAddedToMap|CityOccupationChanged)"
    rows "part=ui_count" | tail -n 8
    ;;
*) echo "phase: build | save | check | transfer"; exit 1 ;;
esac
