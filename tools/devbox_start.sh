#!/bin/bash
# On the Linux box: launch Civ VI and, optionally, start a small Gathering Storm game through the tuner port.
# Usage: devbox_start.sh                 stop at the main menu
#        devbox_start.sh <LeaderType>    start a duel-size game as that leader
. "$HOME/.civ6env"
export DISPLAY=${DISPLAY:-:0} XAUTHORITY=${XAUTHORITY:-/run/user/1000/gdm/Xauthority} XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/1000} DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/1000/bus}
root=$(cd "$(dirname "$0")/.." && pwd)
suite=""
for cand in "${CIV6_MODDING:-}" "$root/vendor/civ6-modding-suite" \
    "$HOME/Workspace/tsod-civ6-series/vendor/civ6-modding-suite" \
    "$HOME/Workspace/civ6-modding-suite-harness" \
    "$HOME/Workspace/Civ6 modding/civ6-modding-suite"; do
    if [ -n "$cand" ] && [ -f "$cand/scripts/check/tuner_client.py" ]; then
        suite="$cand"; break
    fi
done
[ -n "$suite" ] || { echo "tuner_client.py not found; set CIV6_MODDING" >&2; exit 1; }
cd "$suite" || exit 1
tuner() { timeout 90 python3 scripts/check/tuner_client.py --wait "${TUNER_WAIT:-30}" "$@" 2>&1; }
running() { ps -eo comm | grep -q CivilizationVI; }

running || setsid -f /usr/games/steam -applaunch 289070 >/dev/null 2>&1
for _ in $(seq 1 50); do
    tuner states | grep -q ' MainMenu$' && break
    sleep 6
done
tuner states | grep -q ' MainMenu$' || { echo "main menu not reached"; exit 1; }
sleep 20
echo "main menu reached"
[ -n "$1" ] || exit 0
# Hosting right after the menu appears can drop back to the menu.
sleep 25

ready() { grep -c 'OnLoadGameViewStateDone' "$CIV6_LOGS_DIR/Lua.log" 2>/dev/null || true; }
before=$(ready)
lua=$(mktemp)
cat > "$lua" <<EOF
GameConfiguration.SetToDefaults()
GameConfiguration.SetRuleSet("RULESET_EXPANSION_2")
MapConfiguration.SetMapSize("MAPSIZE_DUEL")
PlayerConfigurations[0]:SetLeaderTypeName("$1")
print("ruleset", GameConfiguration.GetRuleSet(), "leader", PlayerConfigurations[0]:GetLeaderTypeName())
Network.HostGame(ServerType.SERVER_TYPE_NONE)
EOF
tuner run MainMenu "$lua" | head -6
rm -f "$lua"

# The loading screen waits for input once the log reports the view is ready; Escape continues.
# Escape before that cancels the load and returns to the main menu.
for _ in $(seq 1 80); do
    sleep 5
    [ "$(ready)" -gt "${before:-0}" ] && break
done
for _ in $(seq 1 10); do
    sleep 4
    xdotool key Escape 2>/dev/null
    sleep 4
    tuner states | grep -q ' InGame$' && { echo "in game"; exit 0; }
done
echo "InGame state not seen"
exit 1
