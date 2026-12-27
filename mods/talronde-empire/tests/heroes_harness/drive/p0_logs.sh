#!/bin/bash
# P0 (#79): Melita lines in Lua.log, errors about the mod in Database.log, what Modding.log says about the Heroes actions; with a path argument
# also copies DebugGameplay.sqlite there (Heroes mode on: the cache for db_load_test --cache). Run while the game of that check is open or just closed.
. "$(dirname "$0")/common.sh"
L="$CIV6_LOGS_DIR"
echo "== Lua.log: Melita lines (mode off: none; mode on: 'script loaded')"
grep -n 'Melita' "$L/Lua.log" | head -30
echo "== Lua.log: runtime errors naming the mod (none)"
grep -n -i 'runtime error\|attempt to' "$L/Lua.log" | grep -i 'tsodtl\|talronde\|melita\|heroespopup\|unitflag' | head
echo "== Database.log: errors (none from TsoDTL)"
grep -n -i 'error\|constraint\|invalid' "$L/Database.log" | head -20
echo "== Modding.log: Heroes actions of the mod (mode on: applied; mode off: not applied)"
grep -n -i 'TsoDTL_IG_[A-Za-z_]*Heroes\|TsoDTL_HeroesMode\|TSOD_TALRONDE_HEROES_PROBE' "$L/Modding.log" | head -20
if [ -n "$1" ]; then
    cp "$LOCALDIR/Cache/DebugGameplay.sqlite" "$1" && echo "gameplay cache copied to $1"
fi
