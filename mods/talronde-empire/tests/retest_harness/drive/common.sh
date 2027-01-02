# Shared settings and Talronde-specific helpers of the retest harness drivers; sourced, not run.
# Generic game lifecycle, tuner (--wait 30), popups, turns, save/load, screenshots and results live in tools/harness/common.sh.
HARNESS=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
MOD=$(cd "$HARNESS/../.." && pwd)
ROOT=$(cd "$MOD/../.." && pwd)
PROBES="$MOD/tests/probes"
RT_STATE=${RT_STATE:-"$HOME/Workspace/acceptance-talronde-retest"}
GP_WAIT=${GP_WAIT:-2}
HARNESS_ENDTURN_LUA="$PROBES/retest_endturn.lua"
HARNESS_POPUPS_LUA="$PROBES/retest_popups.lua"
HARNESS_SAVE_LUA="$PROBES/retest_save.lua"
HARNESS_LOAD_LUA="$PROBES/retest_load.lua"
HARNESS_CAPITALS_LUA="$PROBES/x0_found_capitals.lua"
ERR_REGEX='(runtime error|attempt to|error:).*(TSOD|TsoDTL)|(TSOD|TsoDTL).*(runtime error|attempt to|failed)'

. "$ROOT/tools/harness/common.sh"
harness_init_state

gp() { probe GameCore_Tuner retest_gp.lua "TSODTL_PROBE rt" "${GP_WAIT:-2}" "$@"; }
ui() { probe InGame retest_ui.lua "TSODTL_PROBE rtu" "${SETTLE:-3}" "$@"; }

# check_seats <leader of slot 0> [more]: verify the players of the running game match
check_seats() {
    local slot=0 leader bad=0
    gp world
    for leader in "$@"; do
        grep -q "part=player id=$slot leader=$leader " <<<"$OUT" || bad=1
        slot=$((slot + 1))
    done
    return $bad
}

# open_game <map size> <leaders ...>: start_game + seat and script-loaded checks
open_game() {
    if ! start_game "$@"; then res start FAIL "the game did not start"; summary; exit 1; fi
    shift
    if ! check_seats "$@"; then res start FAIL "seats differ from $* (mod group without one of the series mods)"; summary; exit 1; fi
    if [ "$(count '[TsoDTL] Mithril: script loaded' "$START")" = 0 ]; then
        res start FAIL "no 'Mithril: script loaded' line: the mod is not deployed or not enabled"
        summary
        exit 1
    fi
    res start PASS "seats $*"
}

# ---------------------------------------------------------------- Talronde first-meet greeting helpers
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

other_talk() {
    local who
    who=$(val diplo sessions)
    [ "$(val diplo open)" = true ] && [ "$who" != none ] && [[ ",$who," != *",$1,"* ]]
}

close_other() {
    other_talk "$1" || return 1
    say "met player $(val diplo sessions) on the way to player $1: closing that screen"
    close_dialog "$2"
    MEET_MARK=$(loglines)
}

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
            [ "$met" = true ] || clear_popups
            ui diplo tag=none >/dev/null
            close_other "$p" "$item"
            if [ "$met" = true ]; then MEET_HOW="on foot:$trail"; return 0; fi
        done
    done
    res "$item" FAIL "no contact with player $p on foot:$trail; stopped: $why"
    return 1
}

greet() {
    local p=$1 tag=$2 item=$3 i before text expected pair voice shown mine ok=0
    walk_to_meet "$p" "$item" || return 1
    for i in 1 2 3 4 5 6; do
        ui diplo tag="$tag" >/dev/null
        close_other "$p" "$item" && continue
        [ "$(val diplo open)" = true ] && break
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

greeting_ready() {
    local n
    n=$(count '[TsoDTL] Greeting ready, 6 pair(s) registered' "$1")
    expect "$2" $([ "$n" -ge 1 ] && echo 1 || echo 0) "'Greeting ready, 6 pair(s) registered' lines: $n ($(rows '[TsoDTL] Greeting ready' "$1" | tail -n 1))"
}
