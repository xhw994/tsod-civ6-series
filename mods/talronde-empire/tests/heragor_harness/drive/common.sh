# Shared settings of the Heragor harness drivers; sourced, not run. Needs ~/.civ6env (CIV6_LOGS_DIR, CIV6_USER_DIR) and a running game with the tuner port open.
. "$HOME/.civ6env"
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
# TUNER can be replaced by a stand-in command for a dry run of the drivers
TUNER=${TUNER:-"python3 $ROOT/vendor/civ6-modding-suite/scripts/check/tuner_client.py"}
LUALOG=${LUALOG:-"$CIV6_LOGS_DIR/Lua.log"}
SETTLE=${SETTLE:-3}   # seconds between a Gameplay step and the UI reaction (the listener waits half a second, then sends)
GP_WAIT=${GP_WAIT:-1} # seconds for the log line of a Gameplay step to appear
LOGSTART=${LOGSTART:-0}
ERRSTART=$(wc -l < "$LUALOG" 2>/dev/null || echo 0)
TMPDIR_HERAGOR=${TMPDIR_HERAGOR:-$(mktemp -d)}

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
# gpx <probe file> <property> <command> [timeout]: one Gameplay call that sets the Game property to the command string and then runs the probe file
gpx() {
    local f="$TMPDIR_HERAGOR/gpx_$$.lua"
    { echo "Game:SetProperty(\"$2\", \"$3\")"; cat "$PROBES/$1"; } > "$f"
    $TUNER run GameCore_Tuner "$f" --timeout "${4:-60}"
    local rc=$?
    rm -f "$f"
    return $rc
}
# mark: remember the end of Lua.log; rows then only shows what was written afterwards
mark() { LOGSTART=$(wc -l < "$LUALOG" 2>/dev/null || echo 0); }
# count <fixed string>: occurrences in Lua.log since mark
count() { local n; n=$(tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -cF -- "$1"); echo "${n:-0}"; }
# rows <fixed string>: matching rows since mark, without the log prefix
rows() { tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -F -- "$1" | sed 's/.*TSODTL_PROBE /TSODTL_PROBE /'; }
# field <key>: reads key=value out of rows on stdin
field() { grep -o " $1=[^ ]*" | sed "s/^ $1=//"; }
# uierrors: engine-side error lines that mention the probe, since ERRSTART (set at the start of a drive script; mark when unset)
uierrors() { tail -n +$((${ERRSTART:-$LOGSTART} + 1)) "$LUALOG" 2>/dev/null | grep -iE "(runtime error|error:|\[ERROR\]|attempt to).*(HeragorProbe|TSODTL)|(HeragorProbe|TSODTL).*(runtime error|attempt to)" ; }
# turn_now: the game turn number, read in the InGame state
turn_now() { $TUNER run InGame -e 'print("TSODTL_TURN " .. Game.GetCurrentGameTurn())' --timeout 15 2>/dev/null | grep -o "TSODTL_TURN [0-9]*" | tail -n 1 | cut -d' ' -f2; }
# dismiss_popup: one click on the advisor "OK" button (devbox.md, "挂机被弹窗卡住"); pass_turn sends it between retries only when DISMISS=1, because a click
# on the map with a unit selected would be a move order
dismiss_popup() { command -v xdotool >/dev/null 2>&1 && DISPLAY=${DISPLAY:-:0} XAUTHORITY=${XAUTHORITY:-/run/user/1000/gdm/Xauthority} xdotool mousemove 880 288 mousedown 1 sleep 0.5 mouseup 1 2>/dev/null; }
# pass_turn: asks for the end of the turn until the turn number moved (a blocker that clears late needs the request again), prints "turn: a -> b"
pass_turn() {
    local t0 t1
    t0=$(turn_now)
    for _ in 1 2 3 4 5 6; do
        run InGame heragor_endturn.lua 30 >/dev/null
        sleep "${PASS_WAIT:-6}"
        t1=$(turn_now)
        [ "$t1" != "$t0" ] && break
        [ -n "$DISMISS" ] && dismiss_popup
    done
    echo "turn: $t0 -> $t1"
}
# gp_step <probe file> <property> <command> [timeout]: Gameplay step, prints the rows it wrote; ui_step <probe file> [timeout]: InGame step, the same after SETTLE seconds
gp_step() { mark; gpx "$@" >/dev/null; sleep "$GP_WAIT"; }
ui_step() { mark; run InGame "$1" "${2:-30}" >/dev/null; sleep "$SETTLE"; }
# hgp <command> [timeout]: one heragor_gp.lua command in the Gameplay state, prints the rows it wrote (the property parameters are set with prop before)
hgp() {
    mark
    prop TSODTL_HERAGOR_CMD "\"$1\""
    run GameCore_Tuner heragor_gp.lua "${2:-60}" >/dev/null
    sleep "$GP_WAIT"
    rows "TSODTL_PROBE hx12 part=$1"
}
# hui <command> [timeout]: one heragor_ui.lua command in the InGame state (the command is passed as a Game property), prints the rows after SETTLE seconds
hui() {
    mark
    prop TSODTL_HERAGOR_UICMD "\"$1\""
    run InGame heragor_ui.lua "${2:-60}" >/dev/null
    sleep "$SETTLE"
    rows "TSODTL_PROBE hx12ui"
}
# setup_params: pushes the environment variables PID, PROJECT into the Game properties of the probes
setup_params() {
    [ -n "$PID" ] && prop TSODTL_HERAGOR_PID "$PID"
    [ -n "$PROJECT" ] && prop TSODTL_HERAGOR_PROJECT "\"$PROJECT\""
    return 0
}
