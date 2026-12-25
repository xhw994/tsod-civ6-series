#!/bin/bash
# On the Linux box: summarize the logs of the last or running game.
# Usage: devbox_logs.sh [mod_filter]
[ -f "$HOME/.civ6env" ] && . "$HOME/.civ6env"
root=$(cd "$(dirname "$0")/.." && pwd)
logs="${CIV6_LOGS_DIR:?CIV6_LOGS_DIR not set}"
cd "$logs" || exit 1

mod_filter="${1:-}"
lua_rx="${mod_filter:-TsoD(CE|TE|SE|TL)|DreamCity|TSOD}"

echo "--- version"; grep -m1 'Game Version' Startup.log 2>/dev/null || true
echo "--- series mods in Modding.log"
for entry in \
    "ee886c1e:silver" \
    "4883e185:cecil" \
    "1e55d0b1:typhon" \
    "286fcfa0:sorin" \
    "3b138c5a:dream-city" \
    "b2076a79:talronde"; do
    id="${entry%%:*}"; label="${entry#*:}"
    printf '%s (%s): ' "$id" "$label"
    grep -c -i "$id" Modding.log 2>/dev/null || true
done
echo "--- Lua.log: runtime errors"; grep -c -E 'Runtime Error' Lua.log 2>/dev/null || true
grep -E -A2 'Runtime Error' Lua.log 2>/dev/null | head -12 || true
echo "--- Lua.log: series scripts ($lua_rx)"; grep -E "$lua_rx" Lua.log 2>/dev/null | head -12 | cut -c1-170 || true
echo "--- Database.log errors"; grep -c -E 'ERROR|Failed Validation|Invalid Reference' Database.log 2>/dev/null || true
grep -E 'ERROR|Failed Validation|Invalid Reference' Database.log 2>/dev/null | head -8 | cut -c1-200 || true
echo "--- ArtDef / texture errors mentioning the series"
grep -h -i -E '(error|fail|missing|unable).*tsod|tsod.*(error|fail|missing|unable)' ArtDef.log UserInterface.log Modding.log 2>/dev/null | head -10 | cut -c1-200 || true
echo "--- BLPs of the series seen in ArtDef.log"
grep -o -i -E 'tsod[a-z0-9_]*\.blp' ArtDef.log 2>/dev/null | sort | uniq -c | head -12 || true

suite=""
for cand in "${CIV6_MODDING:-}" "$root/vendor/civ6-modding-suite" \
    "$HOME/Workspace/tsod-civ6-series/vendor/civ6-modding-suite" \
    "$HOME/Workspace/civ6-modding-suite-harness" \
    "$HOME/Workspace/Civ6 modding/civ6-modding-suite"; do
    if [ -n "$cand" ] && [ -f "$cand/scripts/check/log_triage.py" ]; then
        suite="$cand"; break
    fi
done
if [ -n "$suite" ]; then
    echo "--- log_triage.py"
    if [ -n "$mod_filter" ]; then
        python3 "$suite/scripts/check/log_triage.py" --logs "$logs" --mod "$mod_filter" || true
    else
        python3 "$suite/scripts/check/log_triage.py" --logs "$logs" || true
    fi
fi
