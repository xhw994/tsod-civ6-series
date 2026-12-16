#!/bin/bash
# X5 driver (top menu entry). Needs the game started with the SilverTest group plus the harness (../RUN.txt, section X5).
#   bash .../x5_drive.sh            LaunchBar mode: place, read the bar, click twice, pass a turn, read again
#   MODE=1 bash .../x5_drive.sh     fallback: independent button in /InGame/HUD
. "$(dirname "$0")/common.sh"
MODE=${MODE:-0}
mark
prop TSODTL_X5_MODE "$MODE"
echo "--- place (about a second after the game view is ready; the context retries up to 20 seconds)"
sleep 4
rows "part=place"
cmd() { prop TSODTL_X5_CMD_KIND "$1"; run GameCore_Tuner x5_cmd.lua 30 >/dev/null; sleep 2; }
cmd 4       # place again with the mode just set (a no-op when it is placed already in that mode)
sleep 3
rows "part=place" | tail -n 2
echo "--- bar read from the tuner's own context, then the probe's own view"
run InGame x5_read.lua 30
cmd 1
cmd 5
rows "part=state" | tail -n 1
rows "part=layout"
echo "--- click: panel opens, closes"
cmd 2; cmd 3
rows "part=click"
echo "--- one turn later: the official RealizeBacking (LaunchBar_Resize) must leave the button in the stack with the backing wide enough"
pass_turn
run InGame x5_read.lua 30
cmd 1
rows "part=resize"
echo "--- verdict inputs: check backing >= stack + 116 in every part=bar / part=resize row, LedgerButton after GreatWorksButton in part=child, no ui errors"
echo "ui errors:"; uierrors || echo none
echo "screenshot for the position (RUN.txt): DISPLAY=:0 XAUTHORITY=/run/user/1000/gdm/Xauthority import -window root x5_mode$MODE.png"
