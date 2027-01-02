#!/bin/bash
# Shared Gathering Storm game starter for all TSOD mod harnesses.
# Starts Steam offline silently (steam -silent, renkomei offline) only if not running,
# waits until Steam is ready, then launches Civ6. Never auto-restarts on OOM (exits 3).
# Usage:
#   bash tools/harness/start_game.sh <MapSize> <LeaderSlot0> [LeaderSlot1 ...]
# Environment:
#   MAP_SCRIPT (default Pangaea.lua), GAME_SPEED (default GAMESPEED_STANDARD),
#   GAME_DIFFICULTY (optional), FOUND_CAPITALS (default 1), TUNER_WAIT (default 30).
set -euo pipefail
GAME_SPEED=${GAME_SPEED:-GAMESPEED_STANDARD}
. "$(dirname "$0")/common.sh"

SIZE=${1:?map size required, e.g. MAPSIZE_SMALL}
shift
[ $# -ge 1 ] || { echo "give at least the leader of slot 0" >&2; exit 1; }

GAME_ID=${GAME_ID:-start}
harness_init_state
start_game "$SIZE" "$@"
echo "in game"
