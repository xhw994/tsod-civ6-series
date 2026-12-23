#!/bin/bash
# Live recheck of three fixes from test-log round 10:
#   heal    Enya's shield heals +10 inside her borders only (#77): per turn 25 for a damaged warrior at home, 10 for one on neutral land
#   dup     the Heragor launch project is queued once while popups hold the event queue and the end turn is asked again and again (#76)
#   nosite  a Heragor launch whose capital takes no Spaceport says so once, and places one as soon as another city has a plot (#76)
# Games: Tiny Pangaea, online speed; seat 0 (human) is Enya (heal) or Heragor (dup, nosite), seat 1 is Victoria.
#
# Runs on its own, from the repository root on the box, with the game closed and nobody else using it:
#   bash mods/talronde-empire/tests/retest_harness/drive/deploy.sh             # the shipped mod at HEAD (method A), Mods folder backed up
#   bash mods/talronde-empire/tests/enya_harness/drive/recheck_drive.sh         # all three games, or any of: heal dup nosite
#   bash mods/talronde-empire/tests/retest_harness/drive/stop.sh               # closes the game, restores Mods
# Guards and settings are those of retest_harness/drive/common.sh: a game this harness did not start and a busy tuner port stop the run (exit 2);
# results go to $RT_STATE/results.tsv under the game id rk. No save is written.
# Time = per game: start 3 to 4 minutes (Steam, host, loading screen) + tuner calls x 2 s + 1 s settle per probe + turns x 10 s:
#   heal about 30 calls and 2 turns, about 5 minutes; dup about 65 calls, 1 turn and HOLD_REQUESTS (10) x 4 s, about 7 minutes;
#   nosite about 60 calls and 3 to 6 turns, about 7 minutes. All three: about 17 to 20 minutes.
#
# Items: rk-heal-own (25), rk-heal-neutral (10), rk-heal-subjects (INFO); rk-dup-held (SKIP when no popup held the queue: rk-dup-once then says
#   nothing about repeated requests), rk-dup-once, rk-dup-launch; rk-nosite-once, rk-nosite-placed, rk-nosite-launch; rk-errors.
. "$(dirname "$0")/../../retest_harness/drive/common.sh"
GAME_ID=rk
GP_WAIT=${GP_WAIT:-1}
SETTLE=${SETTLE:-1}
HOLD_REQUESTS=${HOLD_REQUESTS:-10}
GAMES=${*:-heal dup nosite}
for g in $GAMES; do
    case $g in heal | dup | nosite) ;; *) echo "usage: recheck_drive.sh [heal] [dup] [nosite]"; exit 1 ;; esac
done

hgp() { probe GameCore_Tuner heragor_recheck_gp.lua "TSODTL_PROBE hrk" "$GP_WAIT" "$@"; }
hui() { probe InGame heragor_recheck_ui.lua "TSODTL_PROBE hrku" "$SETTLE" "$@"; }
egp() { probe GameCore_Tuner enya_recheck_heal.lua "TSODTL_PROBE erk" "$GP_WAIT" "$@"; }
# uval <role> <key>: the value of a test warrior's row in OUT
uval() { grep -F " part=unit role=$1 " <<<"$OUT" | head -n 1 | grep -o " $2=[^ ]*" | head -n 1 | sed "s/^ $2=//"; }
# diffn <a> <b>: a - b, "none" when either reading is missing
diffn() { awk -v a="$1" -v b="$2" 'BEGIN { if (a == "" || b == "") print "none"; else printf "%g", a - b }'; }
# popups_now: what holds the event queue, without closing it (the scan clear_popups of common.sh uses)
popups_now() { $TUNER run InGame "$PROBES/retest_popups.lua" --timeout 30 2>/dev/null | sed -n 's/.*TSODTL_PROBE rtpop visible=\([^ ]*\).*/\1/p' | head -n 1; }
# ask_turn: one end-turn request that leaves popups and talks alone (pass_turn closes them)
ask_turn() {
    local f="$TMP/ask.lua"
    { echo "local RT = { close=false }"; cat "$PROBES/retest_endturn.lua"; } > "$f"
    $TUNER run InGame "$f" --timeout 30 >/dev/null 2>&1
    nap "${HOLD_WAIT:-2}"
}
# new_game <item> <probe function with a world command> <leader of slot 0> <leader of slot 1>
new_game() {
    local item=$1 reader=$2
    shift 2
    start_game MAPSIZE_TINY "$@" || { res "$item" FAIL "the game did not start"; return 1; }
    "$reader" world >/dev/null
    if ! grep -qE "part=player id=0 leader=$1( |\$)" <<<"$OUT"; then res "$item" FAIL "seat 0 is not $1 (mod group without the mod?)"; return 1; fi
    if [ "$(count '[TsoDTL] Mithril: script loaded' "$START")" = 0 ]; then res "$item" FAIL "no 'Mithril: script loaded' line: the mod is not deployed or not enabled"; return 1; fi
}
errors_of() {
    local errors
    errors=$(uierrors "$START" | head -n 5 | tr '\n' ';')
    expect "rk-errors" $([ -z "$errors" ] && echo 1 || echo 0) "$1: script errors: ${errors:-none}"
}

# ---------------------------------------------------------------- the shield heal
game_heal() {
    local own1 out1 own out ability
    new_game rk-heal-own egp LEADER_TSOD_TALRONDE_ENYA LEADER_VICTORIA || return 1
    egp make
    good || { res rk-heal-own FAIL "setup: $(val done why)"; return 1; }
    ability="$(uval own ability)/$(uval out ability)"
    # A new unit does not heal at its first turn start: the heal per turn is read between the next two.
    pass_turn true || { res rk-heal-own FAIL "the turn did not end"; return 1; }
    egp read
    own1=$(uval own damage) out1=$(uval out damage)
    pass_turn true || { res rk-heal-own FAIL "the second turn did not end"; return 1; }
    egp read
    own=$(diffn "$own1" "$(uval own damage)") out=$(diffn "$out1" "$(uval out damage)")
    expect rk-heal-own $([ "$own" = 25 ] && echo 1 || echo 0) "warrior inside the borders (owner $(uval own owner)) healed $own in one turn (15 official + 10; damage $own1 -> $(uval own damage)); shield ability on own/neutral: $ability"
    expect rk-heal-neutral $([ "$out" = 10 ] && echo 1 || echo 0) "warrior on neutral land (owner $(uval out owner)) healed $out in one turn (10 official; damage $out1 -> $(uval out damage))"
    egp subjects >/dev/null
    res rk-heal-subjects INFO "TSOD_TALRONDE_ENYA_SHIELD_HEAL active=$(val modifier active) subjects=$(val modifier subjects)"
    errors_of heal
}

# ---------------------------------------------------------------- one queued project behind popups
game_dup() {
    local i t0 t1 before after queued twice copies advanced launch
    new_game rk-dup-once hgp LEADER_TSOD_TALRONDE_HERAGOR LEADER_VICTORIA || return 1
    hgp flat
    good || { res rk-dup-once FAIL "setup: $(val done why)"; return 1; }
    hgp rite
    # The launch turn is passed with plain requests: the popups it raises have to stay.
    clear_popups talk
    t0=$(turn_now)
    for i in 1 2 3 4 5 6 7 8; do
        ask_turn
        [ "$(turn_now)" != "$t0" ] && break
    done
    nap 5
    [ "$(turn_now)" != "$t0" ] || { res rk-dup-once FAIL "the turn after the ceremony did not end"; return 1; }
    t0=$(turn_now)
    before=$(popups_now)
    for i in $(seq 1 "$HOLD_REQUESTS"); do ask_turn; done
    t1=$(turn_now)
    after=$(popups_now)
    shot dup-held
    if [ -n "$before" ] && [ "$before" != none ] && [ "$t0" = "$t1" ]; then
        res rk-dup-held PASS "$HOLD_REQUESTS end-turn requests behind popups ($before, then $after), the turn stayed $t0"
    else
        res rk-dup-held SKIP "no popup held the queue (popups $before, then $after; turn $t0 -> $t1): rk-dup-once says nothing about repeated requests"
    fi
    for i in 1 2 3 4 5 6; do
        clear_popups talk
        nap 3
        hgp read >/dev/null
        launch=$(val launch launch)
        [ "$launch" = 2 ] && break
        [ "$i" = 4 ] && pass_turn true
    done
    hui queue
    copies=$(val queue satellite) advanced=$(val queue advanced)
    queued=$(count '[TsoDTL] HeragorLaunch: queued ' "$START")
    twice=$(rows '[TsoDTL] HeragorLaunch: moving ' "$START" | sort | uniq -d | grep -c .)
    expect rk-dup-once $([ "$queued" = 1 ] && [ "$twice" = 0 ] && [[ $copies =~ ^[01]$ ]] && echo 1 || echo 0) "'queued' lines $queued (wanted 1), repeated 'moving' lines $twice, satellite entries left in the capital's queue $copies of $(val queue size)"
    expect rk-dup-launch $([ "$launch" = 2 ] && [ "${advanced:-0}" -ge 1 ] && echo 1 || echo 0) "launch=$launch, satellite projects advanced=$advanced"
    errors_of dup
}

# ---------------------------------------------------------------- no plot, then a plot
game_nosite() {
    local i none ports second placed launch city
    new_game rk-nosite-once hgp LEADER_TSOD_TALRONDE_HERAGOR LEADER_VICTORIA || return 1
    hgp hills
    good || { res rk-nosite-once FAIL "setup: $(val done why)"; return 1; }
    hgp rite
    # The launch starts at the first turn start and is checked again at the second.
    pass_turn true && pass_turn true || { res rk-nosite-once FAIL "the turns after the ceremony did not end"; return 1; }
    hgp read
    none=$(count 'no plot for a Spaceport in any city' "$START") ports=$(val launch spaceports) launch=$(val launch launch)
    expect rk-nosite-once $([ "$none" = 1 ] && [ "$ports" = none ] && [ "$launch" = 1 ] && echo 1 || echo 0) "capital all hills, two turn starts: 'no plot' lines $none (wanted 1), Spaceports $ports, launch=$launch"
    hgp city
    good || { res rk-nosite-placed FAIL "setup: $(val done why)"; return 1; }
    second=$(val city id)
    pass_turn true || { res rk-nosite-placed FAIL "the turn after founding the second city did not end"; return 1; }
    hgp read
    ports=$(val launch spaceports) city=$(val launch launchCity)
    placed=$(count "next to city $second: placed" "$START")
    expect rk-nosite-placed $([ "$placed" = 1 ] && [ "$ports" = "$second" ] && [ "$city" = "$second" ] && [ "$(count 'no plot for a Spaceport in any city' "$START")" = 1 ] && echo 1 || echo 0) "second city $second has a flat plot: 'placed' lines for it $placed, Spaceports in city $ports, launch city $city, 'no plot' lines $(count 'no plot for a Spaceport in any city' "$START")"
    for i in 1 2 3 4 5 6; do
        clear_popups talk
        nap 3
        hgp read >/dev/null
        launch=$(val launch launch)
        [ "$launch" = 2 ] && break
        [ $((i % 2)) = 0 ] && pass_turn true
    done
    expect rk-nosite-launch $([ "$launch" = 2 ] && echo 1 || echo 0) "launch=$launch ('HeragorLaunch: queued' lines $(count '[TsoDTL] HeragorLaunch: queued ' "$START"))"
    errors_of nosite
}

for g in $GAMES; do
    say "---- game $g"
    "game_$g"
    cp "$LUALOG" "$RT_STATE/${GAME_ID}_${g}_Lua.log" 2>/dev/null
done
summary
say "the game is left running; stop.sh closes it and restores the Mods folder"
