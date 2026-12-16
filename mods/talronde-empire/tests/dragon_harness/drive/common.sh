# Shared settings of the dragon harness drivers; sourced, not run. Needs ~/.civ6env (CIV6_LOGS_DIR, CIV6_USER_DIR) and a running game with the tuner port open.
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
uierrors() { tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -iE "(runtime error|error:|\[ERROR\]|attempt to).*(DragonProbe|TSODTL)|(DragonProbe|TSODTL).*(runtime error|attempt to)" ; }
# turn_now: the game turn number, read in the InGame state
turn_now() { $TUNER run InGame -e 'print("TSODTL_TURN " .. Game.GetCurrentGameTurn())' --timeout 15 2>/dev/null | grep -o "TSODTL_TURN [0-9]*" | tail -n 1 | cut -d' ' -f2; }
# pass_turn: asks for the end of the turn until the turn number moved (a blocker that clears late needs the request again), prints "turn: a -> b"
pass_turn() {
    local t0 t1
    t0=$(turn_now)
    for _ in 1 2 3 4 5 6; do
        run InGame x6_endturn.lua 30 >/dev/null
        sleep "${PASS_WAIT:-6}"
        t1=$(turn_now)
        [ "$t1" != "$t0" ] && break
        [ -n "$DISMISS" ] && dismiss_popup
    done
    echo "turn: $t0 -> $t1"
}
# step_gp <probe file> <cmd> [timeout]: sets the probe command (Game property TSODTL_X8_CMD) and runs a Gameplay probe file; extra Game properties go in with prop first
step_gp() { prop TSODTL_X8_CMD "\"$2\""; run GameCore_Tuner "$1" "${3:-60}"; }
# step_ui <probe file> <cmd>: the same for an InGame probe
step_ui() { prop TSODTL_X8_CMD "\"$2\""; run InGame "$1" "${3:-30}"; }
# dismiss_popup: one click on the advisor "OK" button (devbox.md, "挂机被弹窗卡住"); pass_turn sends it between retries only when DISMISS=1, because a click
# on the map with a unit selected would be a move order
dismiss_popup() { command -v xdotool >/dev/null 2>&1 && DISPLAY=${DISPLAY:-:0} XAUTHORITY=${XAUTHORITY:-/run/user/1000/gdm/Xauthority} xdotool mousemove 880 288 mousedown 1 sleep 0.5 mouseup 1 2>/dev/null; }
# gp <probe file> <cmd> [timeout]: Gameplay step; ui <probe file> <cmd> [timeout]: InGame step. Both print the new x8 rows (also appended to $ALL) and move the mark.
ALL=${ALL:-$(mktemp)}
gp() { step_gp "$@" >/dev/null; sleep "${GP_WAIT:-1}"; rows "TSODTL_PROBE x8 part=" | tee -a "$ALL"; mark; }
ui() { step_ui "$@" >/dev/null; sleep "${SETTLE:-3}"; rows "TSODTL_PROBE x8 part=" | tee -a "$ALL"; mark; }
# seen <fixed string>: how many rows of this run (in $ALL) contain it
seen() { grep -cF -- "$1" "$ALL"; }
