#!/bin/bash
# On the Linux box: summarize the logs of the last or running game.
. "$HOME/.civ6env"
cd "$CIV6_LOGS_DIR" || exit 1
echo "--- version"; grep -m1 'Game Version' Startup.log
echo "--- series mods in Modding.log"
for id in ee886c1e 4883e185 1e55d0b1 286fcfa0 3b138c5a; do
    printf '%s: ' "$id"; grep -c -i "$id" Modding.log
done
echo "--- Lua.log: runtime errors"; grep -c -E 'Runtime Error' Lua.log
grep -E -A2 'Runtime Error' Lua.log | head -12
echo "--- Lua.log: Silver scripts"; grep -E 'TsoDSE' Lua.log | head -12 | cut -c1-170
echo "--- Database.log errors"; grep -c -E 'ERROR|Failed Validation|Invalid Reference' Database.log
grep -E 'ERROR|Failed Validation|Invalid Reference' Database.log | head -8 | cut -c1-200
echo "--- ArtDef / texture errors mentioning the series"; grep -h -i -E '(error|fail|missing|unable).*tsod|tsod.*(error|fail|missing|unable)' ArtDef.log UserInterface.log Modding.log 2>/dev/null | head -10 | cut -c1-200
echo "--- BLPs of the series seen in ArtDef.log"; grep -o -i -E 'tsod[a-z0-9_]*\.blp' ArtDef.log | sort | uniq -c | head -12
