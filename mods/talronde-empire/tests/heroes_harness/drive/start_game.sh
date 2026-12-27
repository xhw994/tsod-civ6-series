#!/bin/bash
# Starts a Gathering Storm game with Heroes & Legends for the Melita probes (#79), founds the capitals and prints whether the mode is on.
#   bash mods/talronde-empire/tests/heroes_harness/drive/start_game.sh LEADER_TSOD_TALRONDE_HERAGOR [LEADER_TSOD_GAWAIN_CECIL ...]
# The first leader is the human slot. Env: HEROES=0 (mode off, P0), MAP_SIZE (MAPSIZE_SMALL), MAP_SCRIPT (Pangaea.lua), GAME_SPEED (GAMESPEED_STANDARD).
# Before the first start: no game process, the probe build deployed (deploy_art.sh) and in the mod group, TutorialLevel -1 in UserOptions.txt.
. "$(dirname "$0")/common.sh"
export DISPLAY=:0 XAUTHORITY=/run/user/1000/gdm/Xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
[ $# -ge 1 ] || { echo "give at least the leader of slot 0"; exit 1; }
HEROES=${HEROES:-1}
SIZE=${MAP_SIZE:-MAPSIZE_SMALL}
SCRIPT=${MAP_SCRIPT:-Pangaea.lua}
SPEED=${GAME_SPEED:-GAMESPEED_STANDARD}

bash "$DEVBOX_ROOT/tools/devbox_start.sh" || exit 1
sleep 25
ready() { grep -c 'OnLoadGameViewStateDone' "$CIV6_LOGS_DIR/Lua.log" 2>/dev/null || true; }
before=$(ready)
lua=$(mktemp)
{
    echo 'GameConfiguration.SetToDefaults()'
    echo 'GameConfiguration.SetRuleSet("RULESET_EXPANSION_2")'
    echo "GameConfiguration.SetGameSpeedType(\"$SPEED\")"
    [ "$HEROES" = 1 ] && echo 'GameConfiguration.SetValue("GAMEMODE_HEROES", true)'
    echo "MapConfiguration.SetScript(\"$SCRIPT\")"
    echo "MapConfiguration.SetMapSize(\"$SIZE\")"
    slot=0
    for leader in "$@"; do
        echo "PlayerConfigurations[$slot]:SetLeaderTypeName(\"$leader\")"
        slot=$((slot + 1))
    done
    echo 'print("TSODTL_PROBE start heroes=" .. tostring((GameConfiguration.GetValue("GAMEMODE_HEROES"))))'
    echo 'Network.HostGame(ServerType.SERVER_TYPE_NONE)'
} > "$lua"
timeout 90 $TUNER run MainMenu "$lua" | head -8
rm -f "$lua"
for _ in $(seq 1 80); do
    sleep 5
    [ "$(ready)" -gt "${before:-0}" ] && break
done
for _ in $(seq 1 10); do
    sleep 4
    # Escape goes to the focused window: take the focus only from an idle desktop, never type into another program
    W="Sid Meier's Civilization VI (DX12)"
    idle=$(gdbus call --session --dest org.gnome.Mutter.IdleMonitor --object-path /org/gnome/Mutter/IdleMonitor/Core --method org.gnome.Mutter.IdleMonitor.GetIdletime | sed 's/.*uint64 \([0-9]*\).*/\1/')
    [ "$(xdotool getactivewindow getwindowname)" != "$W" ] && [ "$idle" -gt 60000 ] && xdotool search --name "$W" windowactivate && sleep 1
    [ "$(xdotool getactivewindow getwindowname)" = "$W" ] && xdotool key Escape
    sleep 4
    timeout 60 $TUNER states | grep -q ' InGame$' && {
        timeout 90 $TUNER run GameCore_Tuner "$MOD/tests/probes/x0_found_capitals.lua" | grep -F TSODTL_PROBE
        gp heroes_p0_env.lua | grep -F TSODTL_PROBE
        echo "in game"; exit 0; }
done
echo "InGame state not seen"
exit 1
