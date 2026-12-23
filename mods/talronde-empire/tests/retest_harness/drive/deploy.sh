#!/bin/bash
# Deploys the mod by method A of impl-plan 0.4 (a modinfo generated from a scratch copy of .civ6proj) and builds the mod group with it.
# The sources are those of a commit, so uncommitted work in a shared tree stays out: REV (default HEAD), or REV=worktree for the files on disk.
# The Mods folder and TutorialLevel found before are kept in RT_STATE for stop.sh. The game is closed again at the end.
#   bash deploy.sh
. "$(dirname "$0")/common.sh"
GAME_ID=deploy
GUID=b2076a79-a97c-4a10-9bf3-f3249ae961fd
USERDIR="$CIV6_PFX/AppData/Local/Firaxis Games/Sid Meier's Civilization VI"
TARGET="$CIV6_USER_DIR/Mods/TSODTalrondeEmpire"

fail() { res deploy FAIL "$1"; exit 1; }
guard
[ -z "$(game_pid)" ] || fail "close the running game first (stop.sh)"
[ -d "$CIV6_USER_DIR/Mods" ] && [ -f "$USERDIR/UserOptions.txt" ] || fail "CIV6_USER_DIR or CIV6_PFX does not point at the game"

W="$TMP/work" REV=${REV:-HEAD} REL=mods/talronde-empire
mkdir -p "$W/tools" "$W/src"
if [ "$REV" = worktree ]; then
    cp "$MOD/tools/gen_civ6proj.py" "$W/tools/" && cp -r "$MOD/src/." "$W/src/" || fail "copying the sources"
    build="working tree at $(git -C "$ROOT" rev-parse --short HEAD), $(git -C "$ROOT" status --porcelain -- "$REL/src" | grep -c .) changed files under src"
else
    build="commit $(git -C "$ROOT" rev-parse --short "$REV")" || fail "no commit $REV"
    mkdir -p "$TMP/rev"
    git -C "$ROOT" archive "$REV" "$REL/src" "$REL/tools/gen_civ6proj.py" | tar -x -C "$TMP/rev" || fail "reading the sources of $REV"
    cp "$TMP/rev/$REL/tools/gen_civ6proj.py" "$W/tools/" && cp -r "$TMP/rev/$REL/src/." "$W/src/" || fail "copying the sources"
fi
python3 "$W/tools/gen_civ6proj.py" >/dev/null || fail "gen_civ6proj.py in the scratch copy"
python3 "$ROOT/tools/scratch_modinfo.py" "$W/src/TSODTalrondeEmpire.civ6proj" --out "$W/out" >/dev/null || fail "scratch_modinfo.py"
[ -f "$W/out/TSODTalrondeEmpire.modinfo" ] || fail "no modinfo generated"

# what was there before, saved once
if [ ! -e "$RT_STATE/mods-backup" ] && [ ! -e "$RT_STATE/mods-absent" ]; then
    if [ -d "$TARGET" ]; then cp -a "$TARGET" "$RT_STATE/mods-backup" || fail "backup of $TARGET"; else touch "$RT_STATE/mods-absent"; fi
fi
[ -e "$RT_STATE/tutorial_before" ] || grep -m 1 '^TutorialLevel ' "$USERDIR/UserOptions.txt" > "$RT_STATE/tutorial_before"
rm -rf "$TARGET" && cp -r "$W/out" "$TARGET" || fail "copying to $TARGET"
sed -i 's/^TutorialLevel [-0-9]*/TutorialLevel -1/' "$USERDIR/UserOptions.txt"
echo "$build" > "$RT_STATE/build.txt"

# one start so the game reads the new modinfo, then close and build the group
$DEVBOX_START || fail "main menu not reached"
game_pid > "$RT_STATE/owner"
$TUNER run MainMenu -e 'Events.UserConfirmedClose()' --timeout 30 >/dev/null 2>&1
for i in $(seq 1 40); do nap 3; [ -z "$(game_pid)" ] && break; done
[ -z "$(game_pid)" ] || fail "the game did not close"
$MODGROUP "$USERDIR/Mods.sqlite" --also $GUID || fail "devbox_modgroup.py"
res deploy PASS "deployed from $(cat "$RT_STATE/build.txt"); backup and TutorialLevel kept in $RT_STATE"
