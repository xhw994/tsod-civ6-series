# Shared settings of the Enya harness drivers; sourced, not run. Needs ~/.civ6env (CIV6_LOGS_DIR, CIV6_USER_DIR) and a running game with the tuner port open.
. "$HOME/.civ6env"
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
# TUNER can be replaced by a stand-in command for a dry run of the drivers
TUNER=${TUNER:-"python3 $ROOT/vendor/civ6-modding-suite/scripts/check/tuner_client.py"}
LUALOG=${LUALOG:-"$CIV6_LOGS_DIR/Lua.log"}
SETTLE=${SETTLE:-3}   # seconds between a Gameplay step and the UI reading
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
# rows <fixed string>: matching rows since mark, without the log prefix
rows() { tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -F -- "$1" | sed 's/.*TSODTL_PROBE /TSODTL_PROBE /'; }
# field <key>: reads key=value out of rows on stdin
field() { grep -o " $1=[^ ]*" | sed "s/^ $1=//"; }
# uierrors: engine-side error lines that mention the probes, since mark
uierrors() { tail -n +$((LOGSTART + 1)) "$LUALOG" 2>/dev/null | grep -iE "(runtime error|error:|\[ERROR\]|attempt to).*(enya|TSODTL)|(enya|TSODTL).*(runtime error|attempt to)"; }
# turn_now: the game turn number, read in the InGame state
turn_now() { $TUNER run InGame -e 'print("TSODTL_TURN " .. Game.GetCurrentGameTurn())' --timeout 15 2>/dev/null | grep -o "TSODTL_TURN [0-9]*" | tail -n 1 | cut -d' ' -f2; }
# pass_turn: asks for the end of the turn until the turn number moved (a blocker that clears late needs the request again), prints "turn: a -> b"
pass_turn() {
    local t0 t1
    t0=$(turn_now)
    for _ in 1 2 3 4 5 6; do
        run InGame enya_endturn.lua 30 >/dev/null
        sleep "${PASS_WAIT:-6}"
        t1=$(turn_now)
        [ "$t1" != "$t0" ] && break
        [ -n "$DISMISS" ] && dismiss_popup
    done
    echo "turn: $t0 -> $t1"
}
# dismiss_popup: one click on the advisor "OK" button (devbox.md, "挂机被弹窗卡住"); pass_turn sends it between retries only when DISMISS=1, because a click
# on the map with a unit selected would be a move order
dismiss_popup() { command -v xdotool >/dev/null 2>&1 && DISPLAY=${DISPLAY:-:0} XAUTHORITY=${XAUTHORITY:-/run/user/1000/gdm/Xauthority} xdotool mousemove 880 288 mousedown 1 sleep 0.5 mouseup 1 2>/dev/null; }

# every printed row of a run also goes to $ALL, where the verdict helpers read it
ALL=${ALL:-$(mktemp)}
# step <command> [A1] [A2]: one enya_setup.lua command (Gameplay); prints and records its rows
step() {
    prop TSODTL_ENYA_CMD "\"$1\""; prop TSODTL_ENYA_A1 "${2:-0}"; prop TSODTL_ENYA_A2 "${3:-0}"
    run GameCore_Tuner enya_setup.lua 60 >/dev/null
    sleep "${GP_WAIT:-1}"
    rows "TSODTL_PROBE enya part=" | tee -a "$ALL"
    mark
}
# look <label>: enya_read.lua in the InGame state under that label
look() {
    prop TSODTL_ENYA_LABEL "\"$1\""
    run InGame enya_read.lua 30 >/dev/null
    sleep "$SETTLE"
    rows "TSODTL_PROBE enya label=$1 " | tee -a "$ALL"
    mark
}
# turns <n>: pass n turns
turns() { local k; for k in $(seq 1 "$1"); do pass_turn; done; }
# val <label> <player> <key>: one number from a part=player row of $ALL
val() { grep -F " label=$1 part=player id=$2 " "$ALL" | tail -n 1 | field "$3"; }
# pairval <label> <a> <b> <key>: one number from a part=pair row of $ALL
pairval() { grep -F " label=$1 part=pair a=$2 b=$3 " "$ALL" | tail -n 1 | field "$4"; }
# cityval <label> <city> <key>: one number from a part=city row of $ALL
cityval() { grep -F " label=$1 part=city id=$2 " "$ALL" | tail -n 1 | field "$3"; }
# pct <old> <new>: the change from old to new in percent, one decimal ("n/a" when old is 0 or empty)
pct() { awk -v a="$1" -v b="$2" 'BEGIN { if (a == "" || b == "" || a + 0 == 0) { print "n/a" } else { printf "%.1f", (b - a) * 100 / a } }'; }
# players: the player ids that took part, in order (Enya first), read from the world rows of $ALL
players() { grep -F "part=player id=" "$ALL" | grep -F " leader=" | grep -o " id=[0-9]*" | sed 's/ id=//' | awk '!seen[$0]++' | tr '\n' ' '; }
