# Shared settings of the mithril harness drivers; sourced, not run. Needs ~/.civ6env (CIV6_LOGS_DIR, CIV6_USER_DIR) and a running game with the tuner port open.
. "$HOME/.civ6env"
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
# TUNER can be replaced by a stand-in command for a dry run of the drivers
TUNER=${TUNER:-"python3 $ROOT/vendor/civ6-modding-suite/scripts/check/tuner_client.py"}
LUALOG=${LUALOG:-"$CIV6_LOGS_DIR/Lua.log"}
SETTLE=${SETTLE:-3}   # seconds between a Gameplay step and the UI reaction (the listener waits half a second, then sends)
LOGSTART=${LOGSTART:-0}

# run <GameCore_Tuner|InGame|MainMenu> <probe file name | -e code> [timeout]
run() {
    local state=$1 what=$2 t=${3:-120}
    if [ "$what" = "-e" ]; then
        $TUNER run "$state" -e "$4" --timeout "$t"
    else
        $TUNER run "$state" "$PROBES/$what" --timeout "$t"
    fi
}
# prop <name> <value>: sets a Game property in the Gameplay state (number or "string")
prop() { $TUNER run GameCore_Tuner -e "Game:SetProperty(\"$1\", $2)" --timeout 30 >/dev/null; }
# mark: remember the end of Lua.log; rows then only shows what was written afterwards
mark() { LOGSTART=$(wc -l < "$LUALOG" 2>/dev/null || echo 0); }
# count <fixed string>: occurrences in Lua.log since mark
count() { local n; n=$(tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -cF -- "$1"); echo "${n:-0}"; }
# rows <fixed string>: matching rows since mark, without the log prefix
rows() { tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -F -- "$1" | sed 's/.*TSODTL_PROBE /TSODTL_PROBE /'; }
# field <key>: reads key=value out of rows on stdin
field() { grep -o " $1=[^ ]*" | sed "s/^ $1=//"; }
# uierrors: engine-side error lines that mention the probe, since mark
uierrors() { tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -iE "(runtime error|error:|\[ERROR\]|attempt to).*(MithrilProbe|TSODTL)|(MithrilProbe|TSODTL).*(runtime error|attempt to)" ; }
# turn_now: the game turn number, read in the InGame state
turn_now() { $TUNER run InGame -e 'print("TSODTL_TURN " .. Game.GetCurrentGameTurn())' --timeout 15 2>/dev/null | grep -o "TSODTL_TURN [0-9]*" | tail -n 1 | cut -d' ' -f2; }
# pass_turn: asks for the end of the turn until the turn number moved (a blocker that clears late needs the request again), prints "turn: a -> b"
pass_turn() {
    local t0 t1
    t0=$(turn_now)
    for _ in 1 2 3 4 5 6; do
        run InGame x6_endturn.lua 30 >/dev/null
        sleep 6
        t1=$(turn_now)
        [ "$t1" != "$t0" ] && break
    done
    echo "turn: $t0 -> $t1"
}
