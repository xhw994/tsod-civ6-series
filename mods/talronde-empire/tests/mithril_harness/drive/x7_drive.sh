#!/bin/bash
# X7 driver (tradeability of the share resource and the copies, T28). Fresh game with the harness and at least one AI major (../RUN.txt, section X7).
#   bash .../x7_drive.sh
. "$(dirname "$0")/common.sh"
mark
run GameCore_Tuner x7_grant.lua 30 || { echo "x7_grant failed"; exit 1; }
sleep 2
echo "--- grants"
rows "TSODTL_PROBE x7 part=grant"
rows "TSODTL_PROBE x7 part=meet"
rows "TSODTL_PROBE x7 part=amenity"
run InGame x7_deal_items.lua 30 >/dev/null
echo "--- listing (listed=false for every harness resource in both directions, listed=true for the two controls)"
rows "TSODTL_PROBE x7 part=dir"
rows "TSODTL_PROBE x7 part=item"
rows "TSODTL_PROBE x7 part=stock"
echo "--- summary (harnessListed=0 and valid=true is the pass of T28)"
rows "TSODTL_PROBE x7 part=summary"
echo "--- amenities from luxuries per resource (removes the granted stock; run last)"
run GameCore_Tuner x7_lux_by_class.lua 30 >/dev/null
rows "TSODTL_PROBE x7b"
echo "ui errors:"; uierrors || echo none
