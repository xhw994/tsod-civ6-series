# Shared settings and helpers of the retest harness drivers; sourced, not run. Needs ~/.civ6env (CIV6_LOGS_DIR, CIV6_USER_DIR, CIV6_PFX).
# TUNER, DEVBOX_START, MODGROUP, LUALOG, SAVE_DIR, RT_STATE and RT_DRY (no waits) are replaced by the dry run.
[ -f "$HOME/.civ6env" ] && . "$HOME/.civ6env"
export DISPLAY=${DISPLAY:-:0} XAUTHORITY=${XAUTHORITY:-/run/user/1000/gdm/Xauthority} XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/1000}
export DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/1000/bus}
HARNESS=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
MOD=$(cd "$HARNESS/../.." && pwd)
ROOT=$(cd "$MOD/../.." && pwd)
PROBES="$MOD/tests/probes"
TUNER=${TUNER:-"python3 $ROOT/vendor/civ6-modding-suite/scripts/check/tuner_client.py"}
DEVBOX_START=${DEVBOX_START:-"bash $ROOT/tools/devbox_start.sh"}
MODGROUP=${MODGROUP:-"python3 $ROOT/tools/devbox_modgroup.py"}
LUALOG=${LUALOG:-"$CIV6_LOGS_DIR/Lua.log"}
SAVE_DIR=${SAVE_DIR:-"$CIV6_USER_DIR/Saves/Single"}
RT_STATE=${RT_STATE:-"$HOME/Workspace/acceptance-talronde-retest"}   # results.tsv, screenshots, the owner of the running game
RESULTS="$RT_STATE/results.tsv"
GAME_SPEED=${GAME_SPEED:-GAMESPEED_ONLINE}
GAME_ID=${GAME_ID:-manual}
mkdir -p "$RT_STATE/shots"
touch "$RESULTS"
RUNFROM=$(wc -l < "$RESULTS")
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

nap() { [ -n "$RT_DRY" ] || sleep "$1"; }
say() { echo "[$GAME_ID] $*"; }

# ---------------------------------------------------------------- results
# res <item> <PASS|FAIL|INFO|SKIP> <text>
res() {
    printf '%s\t%s\t%s\t%s\t%s\n' "$(date +%H:%M:%S)" "$GAME_ID" "$1" "$2" "$3" >> "$RESULTS"
    say "$2 $1: $3"
}
# expect <item> <1 = pass> <text>
expect() { if [ "$2" = 1 ]; then res "$1" PASS "$3"; else res "$1" FAIL "$3"; fi; }
# summary: the result lines of this script
summary() {
    echo "---- $GAME_ID results (all of $RESULTS)"
    tail -n +$((RUNFROM + 1)) "$RESULTS" | awk -F'\t' '{ n[$4]++; print $4 "\t" $3 "\t" $5 } END { printf "PASS %d  FAIL %d  INFO %d  SKIP %d\n", n["PASS"], n["FAIL"], n["INFO"], n["SKIP"] }'
}

# ---------------------------------------------------------------- Lua.log
loglines() { local n; n=$(wc -l < "$LUALOG" 2>/dev/null); echo "${n:-0}"; }
# rows <fixed string> [from line]: the matching lines without the engine prefix
rows() {
    tail -n +$((${2:-$LOGMARK} + 1)) "$LUALOG" 2>/dev/null | grep -a -F -- "$1" | tr -d '\r' \
        | sed -e 's/.*\(TSODTL_PROBE \)/\1/' -e 's/.*\(\[TsoDTL\]\)/\1/'
}
count() { rows "$1" "$2" | grep -c . ; }
# uierrors [from line]: script error lines that name the mod or the probes
uierrors() {
    tail -n +$((${1:-$LOGMARK} + 1)) "$LUALOG" 2>/dev/null \
        | grep -iE '(runtime error|attempt to|error:).*(TSOD|TsoDTL)|(TSOD|TsoDTL).*(runtime error|attempt to|failed)'
}

# ---------------------------------------------------------------- the game process and the tuner
game_pid() { ps -eo pid,comm | awk '/CivilizationVI/ { print $1; exit }'; }
own_game() { local p; p=$(game_pid); [ -n "$p" ] && [ "$p" = "$(cat "$RT_STATE/owner" 2>/dev/null)" ]; }
# guard: exit 2 when the tuner port is in use, or a game runs that this harness did not start (another agent may be using it)
guard() {
    if ps -eo comm,args | awk '$1 ~ /^python/ && /tuner_client\.py/ { found = 1 } END { exit !found }'; then
        echo "STOP: a tuner client is already talking to the game"; exit 2
    fi
    [ -n "$FORCE" ] && return 0
    if [ -n "$(game_pid)" ] && ! own_game; then
        echo "STOP: a game is running (pid $(game_pid)) that this harness did not start; FORCE=1 only after checking that nobody else uses it"; exit 2
    fi
}
has_state() { $TUNER states 2>/dev/null | grep -q " $1\$"; }
ready_count() { grep -c 'OnLoadGameViewStateDone' "$LUALOG" 2>/dev/null; true; }

# ---------------------------------------------------------------- probes
# lua_params <cmd> [key=value ...]: the line that goes in front of a probe
lua_params() {
    local out="cmd='$1'" kv k v
    shift
    for kv in "$@"; do
        k=${kv%%=*}; v=${kv#*=}
        if [[ $v =~ ^-?[0-9]+$ ]]; then out+=", $k=$v"; else out+=", $k='$v'"; fi
    done
    echo "local RT = { $out }"
}
# probe <state> <probe file> <tag> <settle> <cmd> [key=value ...]: runs it, leaves the rows it wrote in OUT and prints them
probe() {
    local state=$1 file=$2 tag=$3 wait=$4 f reply
    shift 4
    f="$TMP/$file"
    { lua_params "$@"; cat "$PROBES/$file"; } > "$f"
    LOGMARK=$(loglines)
    reply=$($TUNER run "$state" "$f" --timeout 90 2>&1)
    nap "$wait"
    OUT=$(rows "$tag part=")
    if [ -n "$OUT" ]; then echo "$OUT"; fi
    if ! grep -q " part=done " <<<"$OUT"; then echo "no done line from $file $1; tuner reply:"; tail -n 3 <<<"$reply"; fi
}
gp() { probe GameCore_Tuner retest_gp.lua "TSODTL_PROBE rt" "${GP_WAIT:-2}" "$@"; }
ui() { probe InGame retest_ui.lua "TSODTL_PROBE rtu" "${SETTLE:-3}" "$@"; }
good() { grep -q " part=done .*ok=true" <<<"$OUT"; }
# val <part> <key>: the value in the first row of that part in OUT
val() { grep -a -F " part=$1 " <<<"$OUT" | head -n 1 | grep -a -o " $2=[^ ]*" | head -n 1 | sed "s/^ $2=//"; }
# must <item> <gp|ui> <cmd> [...]: a setup step; a failure is recorded with its reason and returns 1
must() {
    local item=$1
    shift
    "$@"
    if good; then return 0; fi
    res "$item" FAIL "setup '$*' did not work: $(val done why)"
    return 1
}

# ---------------------------------------------------------------- turns
turn_now() { $TUNER run InGame -e 'print("TSODTL_TURN " .. Game.GetCurrentGameTurn())' --timeout 20 2>/dev/null | grep -o 'TSODTL_TURN [0-9]*' | tail -n 1 | cut -d' ' -f2; }
# pass_turn [true = end open diplomacy sessions first]: asks until the turn number moved; TURN0 holds the ended turn, TURN the new one
# clear_popups [talk]: closes whatever holds the event queue (wonder built, historic moment, boost, advisor, options menu); with "talk"
# the diplomacy screen too. The screen is read first: Escape on a bare map opens the options menu.
press_escape() {
    if [ -n "$MANUAL" ]; then say "press Escape in the game window, then press Enter"; read -r _ </dev/tty; return; fi
    xdotool search --name "Civilization VI" windowactivate >/dev/null 2>&1
    xdotool key Escape
}
# HistoricMoments can claim to be visible when it is not, and a second Escape would then open the menu: it gets one press until it has
# gone away. Any other name still reported is a second popup of the same kind queued behind the first.
POPUP_TRIED=" "
clear_popups() {
    local i names n one kept
    for i in 1 2 3 4 5 6 7 8; do
        names=$($TUNER run InGame "$PROBES/retest_popups.lua" --timeout 30 2>/dev/null | sed -n 's/.*TSODTL_PROBE rtpop visible=\([^ ]*\).*/\1/p' | head -n 1)
        names=" $(tr , ' ' <<<"$names") "
        kept=" "
        for n in $POPUP_TRIED; do [[ "$names" == *" $n "* ]] && kept="$kept$n "; done
        POPUP_TRIED=$kept
        one=
        for n in $names; do
            [ "$n" = none ] && continue
            [ "$1" != talk ] && [[ "$n" == Diplomacy* ]] && continue
            [ "$n" = HistoricMoments ] && [[ "$POPUP_TRIED" == *" $n "* ]] && continue
            one=$n
            [ "$n" = TopOptionsMenu ] && break
        done
        [ -n "$one" ] || return 0
        say "popup: $one"
        POPUP_TRIED="$POPUP_TRIED$one "
        case "$one" in
            ProjectBuiltPopup) $TUNER run ProjectBuiltPopup -e 'Close()' >/dev/null 2>&1 ;;
            DiplomacyActionView) $TUNER run DiplomacyActionView -e 'Close()' >/dev/null 2>&1 ;;
            *) press_escape ;;
        esac
        nap 2
    done
}
pass_turn() {
    local t0 t1 i f="$TMP/endturn.lua"
    t0=$(turn_now); TURN0=$t0
    [ -n "$t0" ] || { say "no turn number from the InGame state (game or tuner gone)"; return 1; }
    { echo "local RT = { close=${1:-false} }"; cat "$PROBES/retest_endturn.lua"; } > "$f"
    for i in 1 2 3 4 5 6 7 8; do
        if [ "${1:-false}" = true ]; then clear_popups talk; else clear_popups; fi
        $TUNER run InGame "$f" --timeout 30 >/dev/null 2>&1
        nap "${PASS_WAIT:-6}"
        t1=$(turn_now)
        if [ -n "$t1" ] && [ "$t1" != "$t0" ]; then nap 2; clear_popups; TURN=$t1; say "turn $t0 -> $t1"; return 0; fi
        [ "$i" = 4 ] && shot "stuck-turn-$t0"
    done
    say "turn $t0 did not end after 8 requests: see the screenshot stuck-turn-$t0"
    return 1
}

# ---------------------------------------------------------------- the screen
shot() { if scrot -o "$RT_STATE/shots/$GAME_ID-$1.png" 2>/dev/null; then say "screenshot $RT_STATE/shots/$GAME_ID-$1.png"; else say "screenshot $1 failed"; fi; }
# The game window's origin on the screen: from xdotool when it finds the 1440x900 window, else docs/devbox.md (+273,120).
win_origin() {
    [ -n "$WIN_X" ] && return 0
    local g
    g=$(xdotool search --name "Civilization VI" getwindowgeometry --shell 2>/dev/null)
    if grep -q '^WIDTH=1440' <<<"$g"; then
        WIN_X=$(grep -m 1 '^X=' <<<"$g" | cut -d= -f2); WIN_Y=$(grep -m 1 '^Y=' <<<"$g" | cut -d= -f2)
    else
        WIN_X=273; WIN_Y=120
    fi
}
# click <x> <y> (game window pixels, from the control's screen offset): press and release half a second apart. MANUAL=1 asks a person to do it.
click() {
    win_origin
    if [ -n "$MANUAL" ]; then say "click the game window at ($1, $2), then press Enter"; read -r _ </dev/tty; return; fi
    xdotool mousemove $((WIN_X + $1)) $((WIN_Y + $2)); nap 0.3; xdotool mousedown 1; nap 0.5; xdotool mouseup 1
}

# ---------------------------------------------------------------- game start, save, load
# finish_loading <ready lines before>: waits for the loading screen, then Escape until the InGame state is there
finish_loading() {
    local i
    for i in $(seq 1 80); do nap 5; [ "$(ready_count)" -gt "${1:-0}" ] && break; done
    for i in $(seq 1 10); do
        nap 4; xdotool key Escape 2>/dev/null; nap 4
        has_state InGame && return 0
    done
    return 1
}
at_menu() { local s; s=$($TUNER states 2>/dev/null); grep -q ' MainMenu$' <<<"$s" && ! grep -q ' InGame$' <<<"$s"; }
to_menu() {
    local i
    if has_state InGame; then
        $TUNER run InGame -e 'Events.ExitToMainMenu()' --timeout 30 >/dev/null 2>&1
        nap 10
    fi
    for i in $(seq 1 40); do at_menu && { nap 25; return 0; }; nap 3; done
    return 1
}
# start_game <map size> <leader of slot 0> [more leaders]: a new game with founded capitals; START = log line where it began
start_game() {
    local size=$1 f="$TMP/host.lua" slot=0 leader before
    shift
    guard
    if [ -n "$(game_pid)" ]; then to_menu || { say "main menu not reached"; return 1; }; fi
    $DEVBOX_START || { say "devbox_start failed"; return 1; }
    game_pid > "$RT_STATE/owner"
    nap 25
    START=$(loglines)
    before=$(ready_count)
    {
        echo 'GameConfiguration.SetToDefaults()'
        echo 'GameConfiguration.SetRuleSet("RULESET_EXPANSION_2")'
        echo "GameConfiguration.SetGameSpeedType(\"$GAME_SPEED\")"
        echo 'MapConfiguration.SetScript("Pangaea.lua")'
        echo "MapConfiguration.SetMapSize(\"$size\")"
        for leader in "$@"; do
            echo "PlayerConfigurations[$slot]:SetLeaderTypeName(\"$leader\")"
            slot=$((slot + 1))
        done
        echo 'Network.HostGame(ServerType.SERVER_TYPE_NONE)'
    } > "$f"
    $TUNER run MainMenu "$f" --timeout 90 >/dev/null 2>&1
    finish_loading "$before" || { say "InGame state not seen"; return 1; }
    $TUNER run GameCore_Tuner "$PROBES/x0_found_capitals.lua" --timeout 60 2>&1 | grep -F TSODTL_PROBE
    nap 5
}
# check_seats <leader of slot 0> [more]: the players of the running game are the ones asked for
check_seats() {
    local slot=0 leader bad=0
    gp world
    for leader in "$@"; do
        grep -q "part=player id=$slot leader=$leader " <<<"$OUT" || bad=1
        slot=$((slot + 1))
    done
    return $bad
}
# open_game <map size> <leaders ...>: start_game and the checks every scenario needs; the script ends when they fail
open_game() {
    if ! start_game "$@"; then res start FAIL "the game did not start"; summary; exit 1; fi
    shift
    if ! check_seats "$@"; then res start FAIL "seats differ from $* (mod group without one of the series mods)"; summary; exit 1; fi
    if [ "$(count '[TsoDTL] Mithril: script loaded' "$START")" = 0 ]; then res start FAIL "no 'Mithril: script loaded' line: the mod is not deployed or not enabled"; summary; exit 1; fi
    res start PASS "seats $*"
}
# rt_save <name> / rt_load <name>: LOADMARK = log line where the load began
rt_save() {
    local i f="$TMP/save.lua"
    rm -f "$SAVE_DIR/$1.Civ6Save"
    clear_popups talk
    { echo "local RT = { name='$1' }"; cat "$PROBES/retest_save.lua"; } > "$f"
    $TUNER run InGame "$f" --timeout 60 >/dev/null 2>&1
    for i in 1 2 3 4 5 6 7 8 9 10; do nap 2; [ -f "$SAVE_DIR/$1.Civ6Save" ] && return 0; done
    say "no file $SAVE_DIR/$1.Civ6Save after the save call"
    return 1
}
rt_load() {
    local before f="$TMP/load.lua"
    to_menu || { say "main menu not reached"; return 1; }
    LOADMARK=$(loglines)
    before=$(ready_count)
    { echo "local RT = { name='$1' }"; cat "$PROBES/retest_load.lua"; } > "$f"
    $TUNER run MainMenu "$f" --timeout 90 >/dev/null 2>&1
    finish_loading "$before" || { say "InGame state not seen after the load"; return 1; }
    nap 10
}

# ---------------------------------------------------------------- the first-meet screen
# Ends the talk with real clicks on the last enabled choice; DiplomacyManager.CloseSession when that does not close it.
close_dialog() {
    local item=$1 i x y
    for i in 1 2 3 4; do
        ui diplo tag=none >/dev/null
        [ "$(val diplo open)" = true ] || return 0
        read -r x y < <(grep -a -F " part=choice " <<<"$OUT" | grep -a -F "disabled=false" | tail -n 1 | sed 's/.* x=\([0-9]*\) y=\([0-9]*\).*/\1 \2/')
        [ -n "$x" ] || break
        click "$x" "$y"
        nap 2
    done
    ui diplo tag=none >/dev/null
    if [ "$(val diplo open)" = true ]; then
        res "$item-close" INFO "the screen stayed open after clicks (check the screenshot and the choice coordinates); closed through CloseSession"
        ui close >/dev/null
        nap 2
    fi
}
# other_talk <slot>: the screen "ui diplo" just read is a talk with somebody else than that player
other_talk() {
    local who
    who=$(val diplo sessions)
    [ "$(val diplo open)" = true ] && [ "$who" != none ] && [[ ",$who," != *",$1,"* ]]
}
# close_other <slot> <item>: closes such a talk, raised on the way to that player; MEET_MARK (greeting lines count from that log line) moves past it
close_other() {
    other_talk "$1" || return 1
    say "met player $(val diplo sessions) on the way to player $1: closing that screen"
    close_dialog "$2"
    MEET_MARK=$(loglines)
}
# walk_to_meet <slot> <item>: the first-meet screen comes up for a contact made on foot. A Scout or Warrior of player 0 starts out of sight
# of that player's capital and walks towards it one plot at a time until the two have met; a walk that gets nowhere starts again elsewhere
# (MEET_STARTS walks of MEET_STEPS steps). Sets MEET_MARK and MEET_HOW (how the contact came about, for the result text).
walk_to_meet() {
    local p=$1 item=$2 start step id cx cy at seen met starts="" trail="" why="no walk"
    clear_popups
    MEET_MARK=$(loglines)
    for start in $(seq 1 "${MEET_STARTS:-3}"); do
        gp meetstart a=0 b="$p" s="$starts"
        if [ "$(val met before)" = true ]; then
            if [ "$start" != 1 ]; then MEET_HOW="after the walk:$trail"; return 0; fi
            res "$item" INFO "player $p was met before the walk: the first-meet screen cannot be read in this game"
            return 1
        fi
        if ! good; then why=$(val done why); break; fi
        id=$(val start id); cx=$(val start cx); cy=$(val start cy); at="$(val start x),$(val start y)"
        starts+="$at;"; seen="$at;"; trail+=" [start $at, distance $(val start dist)]"
        if [ "$(val start met)" = true ]; then MEET_HOW="made by placing the unit at $at, not by a step"; return 0; fi
        why="no contact after ${MEET_STEPS:-6} steps"
        for step in $(seq 1 "${MEET_STEPS:-6}"); do
            ui walk id="$id" x="$cx" y="$cy" s="$seen"
            if ! good; then why=$(val done why); break; fi
            at="$(val walk x),$(val walk y)"
            seen+="$at;"
            gp meetrest a=0 b="$p" id="$id"
            if ! good; then why=$(val done why); break; fi
            trail+=" >$at (unit at $(val step x),$(val step y))"
            met=$(val step met)
            [ "$met" = true ] || clear_popups   # after the contact no Escape goes out while the leader screen may be up
            ui diplo tag=none >/dev/null
            close_other "$p" "$item"
            if [ "$met" = true ]; then MEET_HOW="on foot:$trail"; return 0; fi
        done
    done
    res "$item" FAIL "no contact with player $p on foot:$trail; stopped: $why"
    return 1
}
# greet <other slot> <pair text tag | none> <item>: a unit of player 0 walks into contact; the screen is read, shot and closed
greet() {
    local p=$1 tag=$2 item=$3 i before text expected pair voice shown mine ok=0
    walk_to_meet "$p" "$item" || return 1
    for i in 1 2 3 4 5 6; do
        ui diplo tag="$tag" >/dev/null
        close_other "$p" "$item" && continue
        [ "$(val diplo open)" = true ] && break
        # A popup (founding the capital raises a Historic Moment) can sit on top of the talk.
        [ "$(val diplo sessions)" != none ] && clear_popups
        nap 2
    done
    before=$MEET_MARK
    if [ "$(val diplo open)" != true ]; then
        res "$item" FAIL "no first-meet screen although player $p was met (Greeting shown lines: $(count '[TsoDTL] Greeting shown: ' "$before")); contact $MEET_HOW"
        return 1
    fi
    shot "$item"
    echo "$OUT"
    text=$(val diplo text); expected=$(val diplo isExpected); pair=$(val diplo isPairLine); voice=$(val diplo voiceover)
    shown=$(count '[TsoDTL] Greeting shown: ' "$before")
    if [ "$tag" = none ]; then
        [ "$pair" = false ] && [ -n "$text" ] && [ "$text" != nil ] && [ "$shown" = 0 ] && ok=1
        expect "$item" $ok "control pair keeps the official line '$text' (isPairLine=$pair, Greeting shown lines=$shown)"
        close_dialog "$item"
    else
        mine=$(count "[TsoDTL] Greeting shown: $tag to player 0" "$before")
        [ "$expected" = true ] && [ "$voice" = false ] && [ "$mine" = 1 ] && [ "$shown" = 1 ] && ok=1
        expect "$item" $ok "pair line on screen=$expected voiceover=$voice 'Greeting shown: $tag' lines=$mine (all greeting lines=$shown) text='$text'"
        close_dialog "$item"
        mine=$(count "[TsoDTL] Greeting shown: $tag to player 0" "$before")
        expect "$item-once" $([ "$mine" = 1 ] && echo 1 || echo 0) "greeting lines for $tag after the talk ended: $mine"
    fi
}
# greeting_ready <from line> <item>
greeting_ready() {
    local n
    n=$(count '[TsoDTL] Greeting ready, 6 pair(s) registered' "$1")
    expect "$2" $([ "$n" -ge 1 ] && echo 1 || echo 0) "'Greeting ready, 6 pair(s) registered' lines: $n ($(rows '[TsoDTL] Greeting ready' "$1" | tail -n 1))"
}
