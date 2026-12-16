#!/bin/bash
# X3 driver: found COUNT cities for one player and print the names. Run on a fresh game with the three civilizations of the harness.
#   bash mods/talronde-empire/tests/eggs_harness/drive/x3_drive.sh <player id> <count>          # PlayerCities:Create
#   bash mods/talronde-empire/tests/eggs_harness/drive/x3_drive.sh <player id> <count> settlers # settlers founded through the UI (local player only)
# Player 0 is America (depth 1), 1 England (5), 2 France (10) when the game is started with start_game.sh as in ../RUN.txt.
. "$(dirname "$0")/common.sh"
P=${1:?player id}
N=${2:?count}
MODE=${3:-create}
run GameCore_Tuner -e 60 "Game:SetProperty('TSODTL_X3_PLAYER', $P) Game:SetProperty('TSODTL_X3_COUNT', $N)"
if [ "$MODE" = "settlers" ]; then
    run GameCore_Tuner x3_settlers.lua 120
    sleep 1
    for _ in $(seq 1 "$N"); do
        run InGame x3_settle.lua 30
        sleep 2
    done
    run GameCore_Tuner -e 60 "Game:SetProperty('TSODTL_X3_COUNT', 0)"
fi
before=$(count "TSODTL_PROBE x3 part=summary player=$P ")
run GameCore_Tuner x3_found.lua 180
sleep 1
run InGame x3_read.lua 30
echo "--- pool and names"
rows "TSODTL_PROBE x3 part=pool player=$P "
rows "TSODTL_PROBE x3 part=existing "  | tail -n 3
rows "TSODTL_PROBE x3 part=found "     | tail -n "$((N + 2))"
rows "TSODTL_PROBE x3 part=summary player=$P " | tail -n 1
