#!/bin/bash
# X12 rocket launch (#76, impl-plan 4.3 X12, T44): the engine reads for the two launch routes, then one verdict line.
#   ROUTE=2 bash .../x12_drive.sh                 route 2 (default): TECH_ROCKETRY, a free Spaceport next to the capital, the official Earth Satellite project enqueued and finished
#   ROUTE=1 bash .../x12_drive.sh                 route 1: the harness proxy project unlocked by its modifier, enqueued and finished; no district, no tech
#   LATER=1 bash .../x12_drive.sh                 afterwards also gives the techs of the later space projects and reads whether Moon Landing, Mars Base and Exoplanet can be produced
#   AI=1 PID=1 AI_TURNS=6 bash .../x12_drive.sh   an AI player (PID): tech and Spaceport as in route 2, then AI_TURNS turns pass and each turn the current production of its cities is read;
#                                                 aiQueues=true means the AI put the satellite into its queue by itself
# Fresh game with the capital founded (RUN.txt section 2), human in slot 0. Run each route in its own game: modifiers and projects cannot be taken back.
. "$(dirname "$0")/common.sh"
ROUTE=${ROUTE:-2}
setup_params
SAT=PROJECT_LAUNCH_EARTH_SATELLITE
PROBE=PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH

echo "--- prep"
hgp prep
if [ -n "$AI" ]; then
    echo "--- AI player ${PID:-?}: tech and Spaceport, then turns"
    [ -n "$PID" ] || { echo "AI=1 needs PID"; exit 1; }
    prop TSODTL_HERAGOR_PROJECT "\"$SAT\""
    hgp tech
    SP=$(hgp spaceport)
    echo "$SP"
    queued=false
    for t in $(seq 1 "${AI_TURNS:-6}"); do
        pass_turn
        CUR=$(hgp current)
        echo "$CUR"
        echo "$CUR" | grep -qE "isName=true|isIndex=true|isHash=true" && queued=true
    done
    echo "verdict aiQueues=$queued player=$PID spaceport=$(echo "$SP" | grep -c 'part=spaceport .*complete=true')"
    echo "ui errors:"; uierrors || echo none
    exit 0
fi

if [ "$ROUTE" = "1" ]; then
    PROJECT=$PROBE
    prop TSODTL_HERAGOR_PROJECT "\"$PROBE\""
    echo "--- route 1: unlock the proxy project"
    hgp allow
else
    PROJECT=$SAT
    prop TSODTL_HERAGOR_PROJECT "\"$SAT\""
    echo "--- route 2: tech and Spaceport"
    hgp tech
    SP=$(hgp spaceport)
    echo "$SP"
fi

echo "--- baseline (UI): panel, CanProduce, current production"
BASE=$(hui read)
echo "$BASE" | grep -E "part=(panel|can|stats) "
echo "--- not queued yet: current, AddProgress forms"
hgp current
hgp addprogress

echo "--- enqueue (UI request), then read"
ENQ=$(hui enqueue)
echo "$ENQ"
CUR=$(hgp current)
echo "$CUR"
hui read | grep -E "part=(progress|panel) "

echo "--- finish (Gameplay FinishProgress)"
FINMARK=$(wc -l < "$LUALOG" 2>/dev/null || echo 0)
FIN=$(hgp finish)
echo "$FIN"
sleep "$SETTLE"
hgp current
echo "--- after the finish (UI): panel, stats, reveal"
AFTER=$(hui read)
echo "$AFTER" | grep -E "part=(panel|can|stats|progress) "
REV=$(hui reveal)
echo "$REV"
echo "--- one turn later"
pass_turn
LATERROWS=$(hui read)
echo "$LATERROWS" | grep -E "part=(panel|can|stats) "
echo "completed events since the finish:"
tail -n +$((FINMARK + 1)) "$LUALOG" 2>/dev/null | grep -F "TSODTL_PROBE hx12 part=completed" | sed 's/.*TSODTL_PROBE /TSODTL_PROBE /'

if [ -n "$LATER" ]; then
    echo "--- later projects: techs, then CanProduce"
    prop TSODTL_HERAGOR_TECHS "\"TECH_SATELLITES,TECH_NANOTECHNOLOGY,TECH_SMART_MATERIALS,TECH_OFFWORLD_MISSION\""
    hgp tech
    LATERROWS=$(hui read)
    echo "$LATERROWS" | grep -E "part=can "
fi

panel=$(printf '%s\n' "$LATERROWS" | grep "part=panel " | head -n 1)
stats=$(printf '%s\n' "$LATERROWS" | grep "part=stats " | head -n 1)
can=$(printf '%s\n' "$LATERROWS" | grep "part=can " | head -n 1)
enq=$(printf '%s\n' "$ENQ" | grep "part=enqueue " | head -n 1)
fin=$(printf '%s\n' "$FIN" | grep "part=finish " | head -n 1)
echo "verdict route=$ROUTE canProduce=$(printf '%s' "$enq" | field canProduce) requested=$(printf '%s' "$enq" | field requested) finishOk=$(printf '%s' "$fin" | field ok)" \
     "stage1=$(printf '%s' "$panel" | field stage1) advSatellite=$(printf '%s' "$stats" | field advSatellite) advProbeLaunch=$(printf '%s' "$stats" | field advProbeLaunch)" \
     "revealed=$(printf '%s' "$panel" | field revealed)/$(printf '%s' "$panel" | field total) canMoon=$(printf '%s' "$can" | field canMoon)"
echo "ui errors:"; uierrors || echo none
