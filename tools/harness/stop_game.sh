#!/bin/bash
# Shared teardown for live TSOD tests: close our Civ6 instance, clean temporary saves,
# restore Mods/ & TutorialLevel, then shut down Steam (steam -shutdown) once #81 confirms
# '窗口已释放' and no other session holds the game window or tuner port.
# Usage:
#   bash tools/harness/stop_game.sh [--keep-steam] [--skip-81-check]
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"

KEEP_STEAM=0
while [ $# -gt 0 ]; do
    case "$1" in
        --keep-steam) KEEP_STEAM=1; shift ;;
        --skip-81-check) STEAM_SHUTDOWN_SKIP_81=1; shift ;;
        -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
        *) echo "stop_game.sh: unknown option '$1'" >&2; exit 2 ;;
    esac
done

GAME_ID=${GAME_ID:-stop}
stop_game
rm -f "$SAVE_DIR"/TSOD_CASE_*.Civ6Save
restore_mods

if [ "$KEEP_STEAM" != 1 ]; then
    stop_steam
fi
mem_snapshot "after-stop"
