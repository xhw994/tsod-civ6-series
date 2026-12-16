#!/bin/bash
# X2 driver: init, then population 1..16 on the capital, one UI read per step. Run on a fresh game (see ../RUN.txt).
#   bash mods/talronde-empire/tests/eggs_harness/drive/x2_drive.sh
. "$(dirname "$0")/common.sh"
SETTLE=${SETTLE:-1.5}   # seconds between the Gameplay step and the UI read

run GameCore_Tuner x2_init.lua 60 || { echo "x2_init failed"; exit 1; }
sleep "$SETTLE"
run InGame x2_read.lua 30
for _ in $(seq 1 15); do
    run GameCore_Tuner x2_step.lua 30
    sleep "$SETTLE"
    run InGame x2_read.lua 30
done
echo "--- rows"
rows "TSODTL_PROBE x2 part=ui "
echo "--- not matching (needed, marker or effect, or an error row)"
rows "TSODTL_PROBE x2 part=ui " | grep -E "neededOk=false|markerOk=false|effectOk=false|err=" || echo none
