#!/bin/bash
# On the Linux box: launch Steam offline silently (only if not running), then launch Civ VI
# and optionally start a duel Gathering Storm game through the tuner port.
# Never auto-restarts if Civ6 or Steam is killed by the OS OOM killer (exits 3).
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
steam_running() { ps -eo comm | awk '$1 == "steam" { found = 1 } END { exit !found }'; }
oom_since=$(date '+%Y-%m-%d %H:%M:%S')
check_oom_abort() {
    local hits
    hits=$(journalctl -k --since "$oom_since" --no-pager 2>/dev/null \
        | grep -E '(Out of memory: Killed process|oom-kill:).*(CivilizationVI|steam|steamwebhelper)' || true)
    if [ -n "$hits" ]; then
        echo "OOM STOP: Civ6 or Steam was killed by OS OOM killer; do NOT auto-restart (report in #89 and stop)." >&2
        echo "$hits" >&2
        exit 3
    fi
}

if ! running; then
    if command -v xdpyinfo >/dev/null 2>&1 && ! xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
        echo "STOP: cannot open X display $DISPLAY (is the desktop session logged in?)" >&2
        exit 1
    fi
    if ! steam_running || ! pgrep -x steamwebhelper >/dev/null 2>&1; then
        vdf="$HOME/.steam/steam/config/loginusers.vdf"
        acct="${STEAM_ACCOUNT:-renkomei}"
        python3 - "$vdf" "$acct" <<'PY' || exit 1
import re, sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
acct = sys.argv[2]
for m in re.finditer(r'"\d+"\s*\{([^}]*)\}', text, re.S):
    blk = m.group(1)
    if re.search(r'"AccountName"\s+"' + re.escape(acct) + r'"', blk):
        if re.search(r'"WantsOfflineMode"\s+"1"', blk):
            sys.exit(0)
        sys.exit(f"STOP: Steam account '{acct}' is not set to WantsOfflineMode=1")
sys.exit(f"STOP: Steam account '{acct}' missing from {sys.argv[1]}")
PY
        steam_running || setsid -f /usr/games/steam -silent >/dev/null 2>&1
        waited=0
        steam_ready=0
        while [ "$waited" -lt "${STEAM_WAIT:-90}" ]; do
            check_oom_abort
            if [ -f "$HOME/.steam/steam.pid" ]; then
                spid=$(tr -d '[:space:]' < "$HOME/.steam/steam.pid" 2>/dev/null || true)
                scomm=$(ps -p "$spid" -o comm= 2>/dev/null | tr -d '[:space:]' || true)
                if [ "$scomm" = "steam" ] && pgrep -x steamwebhelper >/dev/null 2>&1 && [ -p "$HOME/.steam/steam.pipe" ]; then
                    sleep "${STEAM_SETTLE:-8}"
                    check_oom_abort
                    steam_ready=1
                    break
                fi
            fi
            sleep 2
            waited=$((waited + 2))
        done
        [ "$steam_ready" = 1 ] || { check_oom_abort; echo "Steam did not become ready" >&2; exit 1; }
    fi
    setsid -f /usr/games/steam -applaunch 289070 >/dev/null 2>&1
fi

for _ in $(seq 1 50); do
    check_oom_abort
    tuner states | grep -q ' MainMenu$' && break
    sleep 6
done
tuner states | grep -q ' MainMenu$' || { check_oom_abort; echo "main menu not reached"; exit 1; }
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
    check_oom_abort
    sleep 5
    [ "$(ready)" -gt "${before:-0}" ] && break
done
for _ in $(seq 1 10); do
    check_oom_abort
    sleep 4
    xdotool key Escape 2>/dev/null
    sleep 4
    tuner states | grep -q ' InGame$' && { echo "in game"; exit 0; }
done
check_oom_abort
echo "InGame state not seen"
exit 1
