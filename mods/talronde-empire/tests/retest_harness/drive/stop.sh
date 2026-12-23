#!/bin/bash
# Closes the game this harness started and puts back what deploy.sh changed: the Mods folder, TutorialLevel, the mod group, the TSODTL_RT_ saves.
# A game the harness did not start stays untouched (guard). Autosaves are left alone.
#   bash stop.sh
. "$(dirname "$0")/common.sh"
GAME_ID=stop
USERDIR="$CIV6_PFX/AppData/Local/Firaxis Games/Sid Meier's Civilization VI"
TARGET="$CIV6_USER_DIR/Mods/TSODTalrondeEmpire"

guard
if [ -n "$(game_pid)" ]; then
    if has_state InGame; then state=InGame; else state=MainMenu; fi
    $TUNER run $state -e 'Events.UserConfirmedClose()' --timeout 30 >/dev/null 2>&1
    for i in $(seq 1 40); do nap 3; [ -z "$(game_pid)" ] && break; done
    if [ -n "$(game_pid)" ]; then res stop FAIL "the game (pid $(game_pid)) did not close; nothing restored"; exit 1; fi
fi
rm -f "$RT_STATE/owner" "$SAVE_DIR"/TSODTL_RT_*.Civ6Save
if [ -d "$RT_STATE/mods-backup" ]; then
    rm -rf "$TARGET" && mv "$RT_STATE/mods-backup" "$TARGET" && res stop INFO "Mods folder put back"
elif [ -e "$RT_STATE/mods-absent" ]; then
    rm -rf "$TARGET" && rm -f "$RT_STATE/mods-absent" && res stop INFO "Mods folder removed (none before)"
fi
if [ -s "$RT_STATE/tutorial_before" ]; then
    sed -i "s/^TutorialLevel [-0-9]*/$(tr -d '\r' < "$RT_STATE/tutorial_before")/" "$USERDIR/UserOptions.txt" && rm -f "$RT_STATE/tutorial_before"
    res stop INFO "TutorialLevel put back"
fi
$MODGROUP "$USERDIR/Mods.sqlite" || res stop FAIL "devbox_modgroup.py"
res stop PASS "game closed, test saves removed"
