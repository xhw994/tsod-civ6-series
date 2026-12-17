#!/bin/bash
# Starts a Gathering Storm game with the given leaders (slot 0 is the human) on the given map size and script.
#   bash mods/talronde-empire/tests/enya_harness/drive/start_game.sh MAPSIZE_SMALL LEADER_TSOD_TALRONDE_ENYA LEADER_TSOD_TALRONDE_ANDAR LEADER_VICTORIA LEADER_T_ROOSEVELT
# MAP_SCRIPT (default Pangaea.lua) and GAME_SPEED (default GAMESPEED_STANDARD) can be set in the environment. Follows tools/devbox_start.sh:
# launches the game to the main menu, sets the configuration over the tuner port, hosts, and presses Escape on the loading screen.
# Before the first start: no game process (ps -eo comm | grep CivilizationVI), the main mod and the Enya harness deployed and in the mod group (../RUN.txt),
# TutorialLevel -1 in UserOptions.txt.
. "$HOME/.civ6env"
export DISPLAY=:0 XAUTHORITY=/run/user/1000/gdm/Xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
SIZE=${1:?map size, e.g. MAPSIZE_SMALL}
shift
[ $# -ge 1 ] || { echo "give at least the leader of slot 0"; exit 1; }
SCRIPT=${MAP_SCRIPT:-Pangaea.lua}
SPEED=${GAME_SPEED:-GAMESPEED_STANDARD}

bash "$ROOT/tools/devbox_start.sh" || exit 1
sleep 25
cd "$ROOT/vendor/civ6-modding-suite" || exit 1
tuner() { timeout 90 python3 scripts/check/tuner_client.py "$@" 2>&1; }
ready() { grep -c 'OnLoadGameViewStateDone' "$CIV6_LOGS_DIR/Lua.log" 2>/dev/null || true; }
before=$(ready)
lua=$(mktemp)
{
    echo 'GameConfiguration.SetToDefaults()'
    echo 'GameConfiguration.SetRuleSet("RULESET_EXPANSION_2")'
    echo "GameConfiguration.SetGameSpeedType(\"$SPEED\")"
    echo "MapConfiguration.SetScript(\"$SCRIPT\")"
    echo "MapConfiguration.SetMapSize(\"$SIZE\")"
    slot=0
    for leader in "$@"; do
        echo "PlayerConfigurations[$slot]:SetLeaderTypeName(\"$leader\")"
        slot=$((slot + 1))
    done
    echo 'Network.HostGame(ServerType.SERVER_TYPE_NONE)'
} > "$lua"
tuner run MainMenu "$lua" | head -6
rm -f "$lua"
for _ in $(seq 1 80); do
    sleep 5
    [ "$(ready)" -gt "${before:-0}" ] && break
done
for _ in $(seq 1 10); do
    sleep 4
    xdotool key Escape 2>/dev/null
    sleep 4
    tuner states | grep -q ' InGame$' && {
        # a new game has settlers, not cities: found the capitals so the probes have a city to read
        tuner run GameCore_Tuner "$ROOT/mods/talronde-empire/tests/probes/x0_found_capitals.lua" | grep -F TSODTL_PROBE
        echo "in game"; exit 0; }
done
echo "InGame state not seen"
exit 1
