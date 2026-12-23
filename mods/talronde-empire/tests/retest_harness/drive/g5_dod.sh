#!/bin/bash
# G5, the live items of #71 #73 #74 #75 #76 #77 and #72 that no other harness covers. Three games, one per seat leader:
#   a  human Andar     #71 claims in a snow city and in a grass city, #72 Vault and Extreme Arena through the queue, relic fee, #75 visibility and patronage
#   b  human Enya      #77 no ceremony, tourism and the culture screen with no open borders or routes, #71 AI Talronde population over autoplay
#   c  human Heragor   #73 #74 Enhancer preview, Discipline offset, Conversion on the Boss, #76 launch on the Boss kill, space projects, science victory,
#                      and last the two Spaceport-under-construction cases, which may crash the game
#   bash g5_dod.sh [a] [b] [c]     default all three, in this order (c last)
#   HOLD=8  turns the two cities are watched.  SAMPLES="31 61"  turns at which the AI populations are read.  RISK="a b"  risk cases of game c ('' = none).
. "$(dirname "$0")/common.sh"
HOLD=${HOLD:-8}
SAMPLES=${SAMPLES:-"31 61"}
RISK=${RISK-"a b"}
ANDAR=LEADER_TSOD_TALRONDE_ANDAR HERAGOR=LEADER_TSOD_TALRONDE_HERAGOR ENYA=LEADER_TSOD_TALRONDE_ENYA

dgp() { probe GameCore_Tuner retest_dod_gp.lua "TSODTL_PROBE rtd" "${GP_WAIT:-2}" "$@"; }
dui() { probe InGame retest_dod_ui.lua "TSODTL_PROBE rtdu" "${SETTLE:-3}" "$@"; }
# line <pattern> <from>: the last matching mod line
line() { rows '[TsoDTL] ' "$2" | grep -E -- "$1" | tail -n 1; }
# esc: closes the open screen; a second Escape closes the pause menu the first one opens when no screen was open
esc() {
    xdotool key Escape 2>/dev/null; nap 2
    dui menu >/dev/null
    if [ "$(val menu open)" = true ]; then xdotool key Escape 2>/dev/null; nap 2; fi
}
# screen <screen name> [player]: opens the screen, takes a screenshot of the same name and closes it
screen() { dui screen s="$1" a="${2:-1}"; nap 3; shot "$1"; esc; }
# num <a> <ge|gt|near> <b> [tolerance]: numbers, which may be fractions
num() { awk -v a="$1" -v op="$2" -v b="$3" -v e="${4:-0}" 'BEGIN { d = a - b; if (d < 0) d = -d
    exit !((op == "ge" && a + 0 >= b + 0) || (op == "gt" && a + 0 > b + 0) || (op == "near" && d <= e + 0)) }'; }
first_unit() { gp units a=0 >/dev/null; grep -F " type=$1 " <<<"$OUT" | grep -o ' id=[0-9]*' | head -n 1 | cut -d= -f2; }
# errors_item [item]: script error lines since the game started, and a copy of the log
errors_item() {
    local e; e=$(uierrors "$START" | head -n 5 | tr '\n' ';')
    expect "${1:-errors}" $([ -z "$e" ] && echo 1 || echo 0) "script errors: ${e:-none}"
    cp "$LUALOG" "$RT_STATE/${GAME_ID}_Lua.log" 2>/dev/null
}

# ---------------------------------------------------------------- game a: Andar
scenario_a() {
    GAME_ID=g5a
    open_game MAPSIZE_TINY $ANDAR LEADER_T_ROOSEVELT LEADER_VICTORIA
    ui listen
    # #75: patronage costs equal the ones of an AI without any discount; read at the start, as the cost falls with the Great Person points a player holds
    dui gp a=1
    local n same
    n=$(val gp n) same=$(val gp same)
    expect 75-no-patronage-discount $([ "${n:-0}" != 0 ] && [ "$n" = "$same" ] && echo 1 || echo 0) "gold patronage cost equal to Roosevelt's for $same of $n people; differ: $(val gp differ)"
    screen greatpeople
    must setup gp tech a=0 s=TECH_CURRENCY
    gp gold a=0 n=2000

    # #71: a snow city and a grass city, egg claims beyond Housing and food
    local snow grass cap sfood scf from
    dgp settle a=0 s=snow; snow=$(val settled id); sfood=$(val settled foodPlots); scf=$(val settled centerFood)
    [ "${sfood:-x}" = 0 ] || res 71-snow-ground SKIP "the snow city $snow has ${sfood:-no reading of} food plots within 3: the zero-food ground of #71 was not staged"
    dgp settle a=0 s=grass; grass=$(val settled id)
    gp eggs a=0 n=30
    dgp city a=0; cap=$(val city id)
    local s0 g0
    dgp city a=0 id="${snow:-0}"; s0=$(val city pop)
    dgp city a=0 id="${grass:-0}"; g0=$(val city pop)
    from=$(loglines)
    dui claim id="${cap:-0}" n=5
    [ -n "$snow" ] && dui claim id="$snow" n=6
    [ -n "$grass" ] && dui claim id="$grass" n=4
    nap 3
    dgp city a=0 id="${snow:-0}"; local s1; s1=$(val city pop)
    dgp city a=0 id="${grass:-0}"; local g1; g1=$(val city pop)
    local claims
    claims=$(count "claim by player 0 city $snow: OK" "$from")
    expect 71-snow-claim $([ -n "$s1" ] && [ "$s1" = $((s0 + 6)) ] && echo 1 || echo 0) "snow city $snow ($sfood food plots within 3, center food $scf): pop $s0 -> $s1 after 6 claims, 'OK' claim lines $claims"

    # #72: the Vault and the Extreme Arena through the production queue
    local vault=DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT arena=BUILDING_TSOD_TALRONDE_EXTREME_ARENA
    dui show kind=district s=$vault
    local vc vcan; vc=$(val show cost) vcan=$(val show canProduce)
    dui show kind=district s=DISTRICT_COMMERCIAL_HUB
    local hc hcan; hc=$(val show cost) hcan=$(val show canProduce)
    expect 72-vault-price $(num "$((2 * ${vc:-0}))" near "${hc:-0}" 2 && [ "${vc:-0}" != 0 ] && echo 1 || echo 0) "Vault cost $vc, Commercial Hub cost $hc"
    expect 72-vault-replaces $([ "$vcan" = true ] && [ "$hcan" = false ] && echo 1 || echo 0) "CanProduce Vault=$vcan, Commercial Hub=$hcan"
    if dui queue kind=district s=$vault && good; then
        dgp complete a=0
        dui show kind=district s=$vault
        expect 72-vault-built $([ "$(val show stands)" = true ] && echo 1 || echo 0) "Vault queued and finished: stands=$(val show stands)"
    else
        res 72-vault-built FAIL "the Vault could not be queued: $(val done why)"
    fi
    must setup dgp civic a=0 s=CIVIC_GAMES_RECREATION
    dui queue kind=district s=DISTRICT_ENTERTAINMENT_COMPLEX
    dgp complete a=0
    dui show kind=building s=$arena
    local acan; acan=$(val show canProduce)
    dui show kind=building s=BUILDING_ARENA
    local bcan; bcan=$(val show canProduce)
    expect 72-arena-replaces $([ "$acan" = true ] && [ "$bcan" = false ] && echo 1 || echo 0) "CanProduce Extreme Arena=$acan, Arena=$bcan"
    if dui queue kind=building s=$arena && good; then
        dgp complete a=0
        dui show kind=building s=$arena
        expect 72-arena-built $([ "$(val show stands)" = true ] && echo 1 || echo 0) "Extreme Arena queued and finished: stands=$(val show stands)"
    else
        res 72-arena-built FAIL "the Extreme Arena could not be queued: $(val done why)"
    fi
    shot vault-arena

    gp envoy a=0 n=1
    local ai0; dgp city a=1; ai0=$(val city pop)
    local snows="" surplus="" grasses="" gsurplus="" turn_i=0
    # sample: one line of both cities per watched turn
    sample() {
        dgp city a=0 id="${snow:-0}"; snows+=" $(val city pop)"; surplus+=" $(val city surplus)"
        dgp city a=0 id="${grass:-0}"; grasses+=" $(val city pop)"; gsurplus+=" $(val city surplus)"
    }
    pass_turn true || res turns FAIL "the first turn did not end"; turn_i=$((turn_i + 1)); sample

    # #75: a real branch in Roosevelt's territory; the visibility on him rises, the one on Victoria does not
    local v1 v2 A
    dgp vis a=0 b=1; v1=$(val vis level)
    dgp vis a=0 b=2; v2=$(val vis level)
    A=$(first_unit MITHRIL_ENVOY)
    if [ -n "$A" ] && must 75-visibility gp place a=0 b=1 id="$A"; then
        ui open id="$A"
        nap 3
        res 75-branch INFO "$(line "Mithril: player 0 opened a branch" "$from"); $(line "Mithril: open branch by player 0 unit $A: " "$from")"
        pass_turn true; turn_i=$((turn_i + 1)); sample
        local w1 w2
        dgp vis a=0 b=1; w1=$(val vis level)
        dgp vis a=0 b=2; w2=$(val vis level)
        expect 75-visibility $([ -n "$w1" ] && num "$w1" near "$((${v1:-0} + 1))" && [ "$w2" = "$v2" ] && echo 1 || echo 0) "visibility on Roosevelt (branch) $v1 -> $w1, on Victoria (no branch) $v2 -> $w2"
        screen intel 1

        # #72: a relic in the branch city raises the fee
        local fee0 fee1
        fee0=$(line 'Mithril: turn [0-9]+ player 0:' "$from" | grep -o 'fees [0-9]*' | cut -d' ' -f2)
        dgp relic b=1
        from=$(loglines)
        pass_turn true; turn_i=$((turn_i + 1)); sample
        pass_turn true; turn_i=$((turn_i + 1)); sample
        dui relicslot b=1; local slot slots; slot=$(val relicslot relics) slots=$(val relicslot slots)
        dgp ledger b=1; local led; led=$(val ledger relic)
        fee1=$(line 'Mithril: turn [0-9]+ player 0:' "$from" | grep -o 'fees [0-9]*' | cut -d' ' -f2)
        if [ "${slot:-0}" = 0 ]; then
            res 72-relic-fee INFO "no relic reached a slot of Roosevelt's capital (slots $slots): the fee reading is void"
        else
            expect 72-relic-fee $([ "$led" = "$slot" ] && [ -n "$fee1" ] && num "$fee1" gt "${fee0:-0}" && echo 1 || echo 0) "relics in slots $slot, ledger $led, fee $fee0 -> $fee1 thousandths"
        fi
    else
        [ -n "$A" ] || res 75-visibility FAIL "player 0 holds no Envoy"
    fi

    while [ "$turn_i" -lt "$HOLD" ]; do pass_turn true || break; turn_i=$((turn_i + 1)); sample; done

    local p prev=$s1 ok=1
    for p in $snows; do num "$p" ge "$prev" || ok=0; prev=$p; done
    for p in $surplus; do num "$p" ge 0 || ok=0; done
    expect 71-snow-hold $([ "$turn_i" -ge "$HOLD" ] && [ $ok = 1 ] && echo 1 || echo 0) "snow city over $turn_i turns, pop:$snows; food surplus:$surplus"
    ok=1
    for p in $grasses; do [ "$p" = "$g1" ] || ok=0; done
    num "${gsurplus##* }" gt 0 || ok=0
    expect 71-grass-no-growth $([ "$turn_i" -ge "$HOLD" ] && [ $ok = 1 ] && echo 1 || echo 0) "grass city (claimed to $g1, was $g0) over $turn_i turns, pop:$grasses; food surplus:$gsurplus"
    dgp city a=1; res 71-control INFO "Roosevelt's capital over the same turns: pop $ai0 -> $(val city pop)"
    if [ -n "$A" ]; then
        gp units a=0 >/dev/null
        local envoy; envoy=$(grep -F " id=$A " <<<"$OUT" | head -n 1)
        expect 73-envoy-not-expelled $(grep -q ' owner=1 ' <<<"$envoy" && echo 1 || echo 0) "the Envoy that opened the branch after the watched turns, in peace and without open borders: ${envoy:-gone}"
    fi
    errors_item
}

# ---------------------------------------------------------------- game b: Enya and the AI populations
pop_of() { dgp pops a="$1" >/dev/null; val pops total; }
scenario_b() {
    GAME_ID=g5b
    open_game MAPSIZE_SMALL $ENYA $HERAGOR $ANDAR LEADER_T_ROOSEVELT LEADER_VICTORIA
    ui listen
    must setup gp tech a=0 s=TECH_CURRENCY
    # #77: the other leaders unlock the ceremony with Industrialization (game c starts it), so Enya is read holding it
    must setup gp tech a=0 s=TECH_INDUSTRIALIZATION
    must setup gp vault a=0
    gp envoy a=0 n=1
    gp gold a=0 n=1000
    gp lux a=0 n=12
    pass_turn true || res turns FAIL "the first turn did not end"
    # the ceremony project is in neither tree (it has no prerequisite tech or civic) and not in the queue
    dui show kind=project s=PROJECT_TSOD_TALRONDE_COMING_OF_AGE
    local can pt pc; can=$(val show canProduce) pt=$(val show prereqTech) pc=$(val show prereqCivic)
    expect 77-no-ceremony $([ "$can" = false ] && [ "$pt" = nil ] && [ "$pc" = nil ] && echo 1 || echo 0) "Coming of Age for Enya with Industrialization: CanProduce $can, PrereqTech $pt, PrereqCivic $pc (screenshots g5b-techtree, g5b-civics)"
    screen techtree; screen civics
    local A from
    from=$(loglines)
    A=$(first_unit MITHRIL_ENVOY)
    if [ -n "$A" ] && must 77-branch gp place a=0 b=3 id="$A"; then
        ui open id="$A"
        nap 3
        res 77-branch INFO "$(line "Mithril: player 0 opened a branch" "$from"); $(line "Mithril: open branch by player 0 unit $A: " "$from")"
    else
        res 77-branch FAIL "no Envoy or it could not be placed"
    fi
    pass_turn true
    dui tourism a=3 b=4
    local tip0 per0 from0
    tip0=$(val tourism tipA) per0=$(val tourism perTurn) from0=$(val tourism fromA)
    local i series="$per0" open="$(val tourism openA)$(val tourism openB)" routes; routes=$(val tourism routes)
    for i in 1 2 3 4 5 6; do
        pass_turn true || break
        dui tourism a=3 b=4
        series+=" $(val tourism perTurn)"; open+="$(val tourism openA)$(val tourism openB)"; routes+=" $(val tourism routes)"
    done
    local tip1 from1 ok=1 p
    tip1=$(val tourism tipA) from1=$(val tourism fromA)
    local tipb; tipb=$(val tourism tipB)
    dgp pprop a=0 s=TSOD_TALRONDE_ENYA_BRANCH_PCT; local pct; pct=$(val pprop value)
    # the last three readings of seven: the overflow tourism starts a turn or two after the luxuries
    [ "$(wc -w <<<"$series")" = 7 ] || ok=0
    for p in $(awk '{ print $(NF - 2), $(NF - 1), $NF }' <<<"$series"); do num "$p" gt 0 || ok=0; done
    grep -q true <<<"$open" && ok=0
    for p in $routes; do [ "$p" = 0 ] || ok=0; done
    { [ "$tip1" != "$tip0" ] || num "$from1" gt "$from0"; } || ok=0
    num "${pct:-0}" gt 0 || ok=0
    expect 77-culture-progress $([ $ok = 1 ] && echo 1 || echo 0) "tourism per turn: $series; branch percent $pct; open borders seen: $(grep -q true <<<"$open" && echo yes || echo no); routes: $routes; tourists from the branch nation $from0 -> $from1; culture tooltip changed=$([ "$tip1" != "$tip0" ] && echo yes || echo no)"
    res 77-culture-tooltip INFO "branch nation: $tip1 | nation without branch: $tipb"
    screen culture

    # #71: AI Talronde populations over autoplay; seats 1 Heragor, 2 Andar, 0 Enya (informational, the AI plays it)
    local t0; t0=$(turn_now)
    local s1 s2 s0 series1 series2 series0 target k
    s1=$(pop_of 1) s2=$(pop_of 2) s0=$(pop_of 0)
    series1="t$t0:$s1" series2="t$t0:$s2" series0="t$t0:$s0"
    local h1=$s1 h2=$s2 mono1=1 mono2=1
    for target in $SAMPLES; do
        local now; now=$(turn_now)
        [ -n "$now" ] && [ "$target" -gt "$now" ] || continue
        dgp autoplay n=$((target - now))
        for k in $(seq 1 180); do
            nap 10
            dgp auto >/dev/null
            now=$(val auto turn)
            [ "$(val auto active)" = false ] && [ "${now:-0}" -ge "$target" ] && break
        done
        now=$(val auto turn)
        local n1 n2; n1=$(pop_of 1); n2=$(pop_of 2)
        series1+=" t$now:$n1" series2+=" t$now:$n2" series0+=" t$now:$(pop_of 0)"
        num "${n1:-0}" ge "$h1" || mono1=0; num "${n2:-0}" ge "$h2" || mono2=0
        h1=${n1:-0} h2=${n2:-0}
        shot autoplay-$now
    done
    expect 71-ai-growth-heragor $(num "$h1" gt "${s1:-0}" && [ $mono1 = 1 ] && echo 1 || echo 0) "AI Heragor total population: $series1 (never lower between samples: $mono1)"
    expect 71-ai-growth-andar $(num "$h2" gt "${s2:-0}" && [ $mono2 = 1 ] && echo 1 || echo 0) "AI Andar total population: $series2 (never lower between samples: $mono2)"
    res 71-ai-growth-enya INFO "Enya seat (autoplayed): $series0"
    errors_item
}

# ---------------------------------------------------------------- game c: Heragor
# the Boss falls to an attack (the kill event), else to UnitManager.Kill and the turn start; DONE_BY = attack|kill|none, K = log line before
kill_boss() {
    local try bx by
    DONE_BY=none K=$(loglines)
    for try in 1 2 3; do
        gp dragons a=0 n=2
        gp weaken
        bx=$(val weaken x) by=$(val weaken y)
        ui attack x="${bx:-0}" y="${by:-0}"
        nap 4
        own_game || return 1
        if [ -n "$(line 'Rite: player 0 ends the ceremony' "$K")" ]; then DONE_BY=attack; return 0; fi
        say "attack $try did not end the ceremony ($(val done why)); next turn"
        pass_turn true || break
        own_game || return 1
    done
    gp killboss
    pass_turn true
    own_game || return 1
    [ -n "$(line 'Rite: player 0 ends the ceremony' "$K")" ] && DONE_BY=kill
    return 0
}
# alive <item>: the game process is still the one this harness started, else the crash with the last log lines
alive() {
    own_game && return 0
    cp "$LUALOG" "$RT_STATE/g5c_crash_$1.log" 2>/dev/null
    res "$1" FAIL "CRASH: the game process is gone; last Lua.log lines: $(tail -n 3 "$LUALOG" | tr '\n\r\t' ';  ') (copy g5c_crash_$1.log)"
    return 1
}
heragor_log() { rows '[TsoDTL] Heragor: ' "$1" | tr '\n' ';'; }
# satellite <from>: passes up to 3 turns until the satellite project is complete or the Spaceport stays unfinished
satellite() {
    local i
    for i in 1 2 3; do
        [ -n "$(line 'Heragor: player 0 completed PROJECT_LAUNCH_EARTH_SATELLITE|stays unfinished' "$1")" ] && return 0
        pass_turn true || return 1
        own_game || return 1
    done
    return 0
}
# risk_case <item> <a|b>: the ceremony ends with a Spaceport under construction; a = it is the current production, b = it is not
risk_case() {
    local item=$1 which=$2 step save=TSODTL_RT_g5c_sp pre from
    say "risk case $which: a Spaceport under construction when the ceremony ends"
    rt_load $save || { res "$item" SKIP "the save $save did not load"; return; }
    ui listen
    if [ "$which" = b ]; then
        dui queue kind=unit s=UNIT_BUILDER
        nap 3
    fi
    dgp city a=0
    pre="current=$(val city building) spaceport=$(val city spaceport) finished=$(val city spaceportDone) currentIsSpaceport=$(val city spaceportCurrent)"
    local want=true; [ "$which" = b ] && want=false
    if [ "$(val city spaceport)" != true ] || [ "$(val city spaceportDone)" != false ] || [ "$(val city spaceportCurrent)" != $want ]; then
        res "$item" SKIP "the state was not reached: $pre"
        return
    fi
    rt_save "TSODTL_RT_g5c_case_$which" || res "$item" INFO "no save of the state before the kill"
    from=$(loglines)
    [ "$which" = a ] && step=1 || step=2
    kill_boss; alive "$item" || return
    [ "$DONE_BY" != none ] || { res "$item" FAIL "the ceremony did not end"; return; }
    satellite "$from"; alive "$item" || return
    local under run back done_line bad
    under=$(line 'finishes the launch in city [0-9]+, whose Spaceport is under construction' "$from")
    run=$(line "Heragor: player 0 Spaceport step $step in city" "$from")
    back=$(line "Heragor: player 0 Spaceport step $step returned without error, complete true" "$from")
    done_line=$(line 'Heragor: player 0 completed PROJECT_LAUNCH_EARTH_SATELLITE' "$from")
    bad=$(line 'stays unfinished' "$from")
    expect "$item" $([ -n "$under" ] && [ -n "$run" ] && [ -n "$back" ] && [ -n "$done_line" ] && [ -z "$bad" ] && echo 1 || echo 0) \
        "ended by $DONE_BY; before: $pre; Heragor lines: $(heragor_log "$from")"
}
scenario_c() {
    GAME_ID=g5c
    open_game MAPSIZE_TINY $HERAGOR LEADER_T_ROOSEVELT LEADER_VICTORIA
    ui listen; dui listen
    must setup gp tech a=0 s=TECH_INDUSTRIALIZATION
    gp eggs a=0 n=30
    gp gold a=0 n=3000
    pass_turn true || res turns FAIL "the first turn did not end"
    dui loyalty; local L0; L0="$(val loyalty all)"; local m0; m0=$(val loyalty minPerTurn)

    local from i BOSS=0
    from=$(loglines)
    must 74-start ui enqueue s=PROJECT_TSOD_TALRONDE_COMING_OF_AGE
    must 74-start gp finish a=0
    nap 3
    if [ -z "$(line 'Rite: player 0 starts the ceremony' "$from")" ]; then
        res 74-start FAIL "the ceremony did not start: $(line 'Rite: ' "$from")"
        return
    fi
    res 74-start PASS "$(line 'Rite: player 0 starts the ceremony' "$from")"
    esc
    for i in $(seq 1 12); do
        gp monsters a=0
        BOSS=$(val monstercount boss)
        [ "${BOSS:-0}" != 0 ] && break
        gp killwave
        pass_turn true || break
    done
    if [ "${BOSS:-0}" = 0 ]; then res 74-boss FAIL "no Boss after 12 turns"; return; fi
    dui loyalty; local L1 m1; L1="$(val loyalty all)" m1=$(val loyalty minPerTurn)
    gp dragons a=0 n=2
    pass_turn true

    # #74: the Discipline offset on the Boss. The same Dragon and Boss on the same plots at full health: the net strength of the preview without the card,
    # with the card (the script grants the offset at the turn start) and with the offset taken off again
    local D n0 n1 n2 off count at bx by
    D=$(first_unit PUREBLOOD_DRAGON)
    gp units a=0 >/dev/null
    local at; at=$(grep -F " id=$D " <<<"$OUT" | head -n 1)
    local dx dy; dx=$(grep -o ' x=[0-9]*' <<<"$at" | cut -d= -f2) dy=$(grep -o ' y=[0-9]*' <<<"$at" | cut -d= -f2)
    dgp boss; bx=$(val boss x) by=$(val boss y)
    dgp heal a=0
    dui sim id="${D:-0}"; n0=$(val sim net)
    dgp discipline a=0
    dui policy; local active; active=$(val policy active)
    pass_turn true
    dgp restore a=0 id="${D:-0}" x="${dx:-0}" y="${dy:-0}" bx="${bx:-0}" by="${by:-0}"; local same; same=$(val restore same)
    dgp boss; count=$(val boss offset)
    dgp heal a=0
    dui sim id="${D:-0}"; n1=$(val sim net); local lines_on; lines_on="attacker: $(val sim aLines) | Boss: $(val sim dLines)"
    dgp offset n=0
    dui sim id="${D:-0}"; n2=$(val sim net)
    dgp offset n=1
    off=$(awk -v a="${n2:-0}" -v b="${n1:-0}" 'BEGIN { print a - b }')
    expect 74-discipline-offset $([ "$count" = 1 ] && [ "$same" = true ] && [ -n "$n0" ] && num "$n1" near "$n0" 0.5 && num "$off" near 5 && echo 1 || echo 0) \
        "card active=$active, offset ability on the Boss=$count, same plots=$same; preview net without card $n0, with card and offset $n1, offset removed $n2 (difference $off); $lines_on"

    # #73: the Enhancer in the preview and on the unit panel
    gp gold a=0 n=3000
    from=$(loglines)
    dui inject id="${D:-0}"
    nap 3
    dui sim id="${D:-0}"
    local stim; stim=$(val sim stimulant)
    local alines; alines=$(val sim aLines)
    dgp stim a=0
    expect 73-stimulant-national $([ "$(val stim dragons)" != 0 ] && [ "$(val stim with)" = "$(val stim dragons)" ] && echo 1 || echo 0) "Dragons with the Enhancer: $(val stim with) of $(val stim dragons)"
    expect 73-stimulant-preview $([ "$stim" = true ] && [ -n "$(line 'injected the Enhancer' "$from")" ] && echo 1 || echo 0) \
        "$(line 'injected the Enhancer' "$from"); preview lists the Enhancer: $stim; attacker lines: $alines"
    ui select id="${D:-0}"; nap 2; shot panel-enhancer

    # #74: Heathen Conversion against the Boss; the apostle is made a turn before, so the UI lists it and the waves had no time to kill it
    local b0 b1 dmg stolen canstart took AP
    dgp apostle a=0; AP=$(val apostle id)
    pass_turn true
    dgp boss; b0=$(val boss id)
    from=$(loglines)
    if [ -n "$AP" ] && must 74-boss-conversion dgp nextboss a=0 id="$AP" n=40; then
        shot apostle-before
        dui convert id="$AP"; canstart=$(val convert canStart)
        nap 5
        dgp boss; b1=$(val boss id) dmg=$(val boss damage) stolen=$(val boss stolen)
        local owner; owner=$(val boss owner)
        took=$(line 'a converted .*DERANGED_DRAGON.* was taken back' "$from")
        expect 74-boss-conversion $([ "$stolen" = 0 ] && [ "${b1:-0}" != 0 ] && [ "$owner" != 0 ] && [ "$dmg" = 40 ] && { { [ "$canstart" = false ] && [ "$b1" = "$b0" ]; } || [ -n "$took" ]; } && echo 1 || echo 0) \
            "conversion available=$canstart; Boss $b0 -> $b1 owner $owner damage $dmg, Boss-type units held by a major=$stolen; ${took:-no take-back line}"
        shot apostle-after
    fi
    dui loyalty; local L2 m2; L2="$(val loyalty all)" m2=$(val loyalty minPerTurn)
    expect 74-no-free-city $([ -n "$m0" ] && [ -n "$m1" ] && [ -n "$m2" ] && num "$m0" ge 0 && num "$m1" ge 0 && num "$m2" ge 0 && echo 1 || echo 0) \
        "loyalty/per turn of the human cities: before $L0; Boss phase 1 $L1; after $L2"

    # phase 2, two dragons beside it; the save for the risk cases
    gp killboss
    pass_turn true
    gp dragons a=0 n=2
    pass_turn true
    gp monsters a=0
    if [ "$(val monstercount boss)" = 0 ] || [ -z "$(val monstercount boss)" ]; then res 74-boss-phase2 FAIL "no Boss after phase 1"; return; fi
    rt_save TSODTL_RT_g5c_boss2 || res save FAIL "the phase 2 save failed"

    # #76: the launch on the real kill
    kill_boss; alive 76-kill-launch || return
    nap 3; shot after-kill; esc
    local kfrom=$K
    satellite "$kfrom"; alive 76-kill-launch || return
    local launched satdone
    launched=$(line 'Heragor: player 0 ends the ceremony and launches' "$kfrom")
    satdone=$(line 'Heragor: player 0 completed PROJECT_LAUNCH_EARTH_SATELLITE' "$kfrom")
    expect 76-kill-launch $([ "$DONE_BY" = attack ] && [ -n "$launched" ] && [ -n "$satdone" ] && echo 1 || echo 0) "ceremony ended by $DONE_BY; $(heragor_log "$kfrom")"
    dui space s=PROJECT_LAUNCH_EARTH_SATELLITE
    local adv; adv=$(val space advanced)
    expect 76-science-stage $(num "${adv:-0}" ge 1 && echo 1 || echo 0) "satellite projects the science victory panel counts: ${adv:-none} (screenshot g5c-rankings)"
    screen rankings
    dui reveal
    local rv tt; rv=$(val reveal revealed) tt=$(val reveal total)
    expect 76-map-revealed $([ -n "$rv" ] && [ "$rv" = "$tt" ] && echo 1 || echo 0) "revealed plots $rv of $tt"
    dui moments
    expect 74-moments $(num "$(val moments start)" ge 1 && num "$(val moments ended)" ge 1 && echo 1 || echo 0) "start moment $(val moments start), end moment $(val moments ended) (screenshots g5c-after-kill, g5c-timeline)"
    screen timeline

    # #76: the moon landing eats the ladder (20 eggs or more sacrificed: +100 percent), then the later projects to the science victory
    dgp techs a=0 s=TECH_SATELLITES,TECH_NANOTECHNOLOGY,TECH_SMART_MATERIALS,TECH_OFFWORLD_MISSION
    pass_turn true
    local moon=PROJECT_LAUNCH_MOON_LANDING p1 p2 prod ratio
    must 76-moon-multiplier dui queue kind=project s=$moon
    pass_turn true
    dui space s=$moon; p1=$(val space progress)
    pass_turn true
    dui space s=$moon; p2=$(val space progress); prod=$(val space production)
    ratio=$(awk -v a="${p1:-0}" -v b="${p2:-0}" -v p="${prod:-0}" 'BEGIN { if (p > 0) printf "%.3f", (b - a) / p; else print 0 }')
    dgp pprop a=0 s=TSOD_TALRONDE_HERAGOR_SPACE; local rungs; rungs=$(val pprop value)
    local expected; expected=$(awk -v r="${rungs:-0}" 'BEGIN { print 1 + r * 5 / 100 }')
    expect 76-moon-multiplier $(num "$ratio" near "$expected" 0.11 && num "$rungs" gt 0 && echo 1 || echo 0) \
        "one turn of the moon landing added $p1 -> $p2 with $prod production: $ratio of it, expected $expected (ladder rungs $rungs x 5 percent)"
    local name chain=1
    for name in $moon PROJECT_LAUNCH_MARS_BASE PROJECT_LAUNCH_EXOPLANET_EXPEDITION; do
        [ "$name" = $moon ] || dui queue kind=project s=$name
        dgp complete a=0
        good || pass_turn true      # the engine may apply a completion with the next turn
        dui space s=$name
        num "$(val space advanced)" ge 1 || chain=0
    done
    expect 76-later-projects $([ $chain = 1 ] && echo 1 || echo 0) "moon landing, Mars base and exoplanet expedition queued and finished (advanced counts read above)"
    for i in $(seq 1 9); do
        dgp resource a=0 s=RESOURCE_ALUMINUM n=50
        dui queue kind=project s=PROJECT_ORBITAL_LASER
        dgp complete a=0
        good || pass_turn true
    done
    local vfrom; vfrom=$(loglines)
    dui points; res 76-points INFO "after the projects: points $(val points points) of $(val points needed), $(val points perTurn) per turn"
    for i in $(seq 1 10); do
        [ -n "$(rows 'TSODTL_PROBE rtdu part=victory ' "$vfrom")" ] && break
        pass_turn true || break
        own_game || break
    done
    alive 76-science-victory || return
    local v; v=$(rows 'TSODTL_PROBE rtdu part=victory ' "$vfrom" | head -n 1)
    expect 76-science-victory $(grep -q 'type=VICTORY_TECHNOLOGY' <<<"$v" && [ "$(grep -o ' team=[0-9]*' <<<"$v" | cut -d= -f2)" = "$(grep -o ' myTeam=[0-9]*' <<<"$v" | cut -d= -f2)" ] && echo 1 || echo 0) "${v:-no TeamVictory event}"
    nap 5; shot victory
    errors_item errors-main

    # ------------------------------------------------------------ last: the Spaceport under construction (may crash the game)
    [ -n "$RISK" ] || return 0
    rt_load TSODTL_RT_g5c_boss2 || { res 76-spaceport-setup SKIP "the phase 2 save did not load"; return; }
    ui listen
    gp tech a=0 s=TECH_ROCKETRY
    dui queue kind=district s=DISTRICT_SPACEPORT
    local asked; asked=$(val done why)
    dui show kind=district s=DISTRICT_SPACEPORT
    if [ "$(val show building)" != DISTRICT_SPACEPORT ]; then
        res 76-spaceport-setup SKIP "the real build request did not make the Spaceport the current production (current $(val show building), request: $asked)"
        return
    fi
    pass_turn true
    rt_save TSODTL_RT_g5c_sp || { res 76-spaceport-setup SKIP "the save with the Spaceport failed"; return; }
    res 76-spaceport-setup INFO "Spaceport queued by the build request and saved (TSODTL_RT_g5c_sp)"
    local r item
    for r in $RISK; do
        [ "$r" = a ] && item=76-spaceport-current || item=76-spaceport-other
        if ! own_game; then
            $DEVBOX_START || { res "$item" SKIP "the game did not start again after the crash"; return; }
            game_pid > "$RT_STATE/owner"; nap 25
        fi
        risk_case "$item" "$r"
    done
    own_game && errors_item
}

for scenario in ${@:-a b c}; do
    case $scenario in
        a) scenario_a ;;
        b) scenario_b ;;
        c) scenario_c ;;
        *) echo "unknown game: $scenario"; exit 2 ;;
    esac
done
GAME_ID=g5
summary
