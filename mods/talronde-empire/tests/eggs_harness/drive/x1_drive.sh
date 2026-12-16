#!/bin/bash
# X1 driver: setup, then the four stacking stages A..D, each read for six turns. Run on a fresh game (see ../RUN.txt).
#   bash mods/talronde-empire/tests/eggs_harness/drive/x1_drive.sh
# Prints the verdict rows at the end; the full rows stay in Lua.log (copy it before the game restarts).
. "$(dirname "$0")/common.sh"
STAGES=${STAGES:-"A B C D"}
STUCK_AFTER=${STUCK_AFTER:-45}   # seconds without a new reading before the turn is pushed once more
LIMIT=${LIMIT:-900}              # seconds per stage

if [ -z "$SKIP_SETUP" ]; then   # SKIP_SETUP=1 resumes a run whose setup is done (e.g. after a popup blocked a stage)
    run GameCore_Tuner x1_setup.lua 120 || { echo "x1_setup failed"; exit 1; }
    rows "TSODTL_PROBE x1 part=setup_done"
    sleep 2
fi
for stage in $STAGES; do
    if [ "$stage" != "${FIRST_STAGE:-A}" ]; then
        run GameCore_Tuner x1_stage.lua 60 || { echo "x1_stage failed"; exit 1; }
        sleep 2
    fi
    before=$(count "TSODTL_PROBE x1 part=done stage=$stage ")
    reads=$(count "TSODTL_PROBE x1 part=read stage=$stage ")
    run InGame x1_watch.lua 30
    waited=0 idle=0
    while [ "$(count "TSODTL_PROBE x1 part=done stage=$stage ")" -le "$before" ]; do
        sleep 5; waited=$((waited + 5))
        now=$(count "TSODTL_PROBE x1 part=read stage=$stage ")
        if [ "$now" -gt "$reads" ]; then reads=$now; idle=0; else idle=$((idle + 5)); fi
        if [ "$idle" -ge "$STUCK_AFTER" ]; then
            echo "no new reading for ${idle}s in stage $stage: pushing the turn (a popup or a blocker may hold it)"
            run InGame -e 30 'TSODTL_X1_STEP()' >/dev/null 2>&1
            idle=0
        fi
        if [ "$waited" -ge "$LIMIT" ]; then echo "stage $stage did not finish in ${LIMIT}s"; exit 2; fi
    done
    echo "stage $stage done"
    rows "TSODTL_PROBE x1 part=summary stage=$stage "
done
echo "--- verdicts"
rows "TSODTL_PROBE x1 part=verdict"
