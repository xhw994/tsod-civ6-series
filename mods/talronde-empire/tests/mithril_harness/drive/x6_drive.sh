#!/bin/bash
# X6 driver (RegionalRange on amenities). Fresh game with the harness (../RUN.txt, section X6).
#   bash .../x6_drive.sh          control copy (range 0), test copy (range 6), one turn later; stops there
#   FALLBACK=1 bash .../x6_drive.sh   also runs the ARENA_COVER fallback after the test copy
. "$(dirname "$0")/common.sh"
mark
label() { prop TSODTL_X6_LABEL "\"$1\""; }
read_both() { label "$1"; run GameCore_Tuner x6_read.lua 30 >/dev/null; run InGame x6_read_ui.lua 30 >/dev/null; }
run GameCore_Tuner x6_setup.lua 60 || { echo "x6_setup failed"; exit 1; }
sleep 1
read_both base
prop TSODTL_X6_STAGE '"r0"'; run GameCore_Tuner x6_build.lua 30
read_both r0
prop TSODTL_X6_STAGE '"r6"'; run GameCore_Tuner x6_build.lua 30
read_both r6
pass_turn
read_both r6_turn
if [ "${FALLBACK:-0}" = "1" ]; then
    label cover; run GameCore_Tuner x6_cover.lua 30
    read_both cover
    pass_turn
    read_both cover_turn
fi
echo "--- rows (dAmenities against base)"
rows "TSODTL_PROBE x6 part=read"
echo "--- verdict inputs: after r6_turn city B dAmenities > 0 and city C 0 = T6 passes; after r0 B and C stay 0"
for L in r0 r6 r6_turn cover cover_turn; do
    for C in B C; do
        for S in gp ui; do
            v=$(rows "TSODTL_PROBE x6 part=read state=$S label=$L city=$C" | tail -n 1 | field dAmenities)
            [ -n "$v" ] && echo "label=$L city=$C state=$S dAmenities=$v"
        done
    done
done
echo "ui errors:"; uierrors || echo none
