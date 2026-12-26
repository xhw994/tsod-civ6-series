#!/bin/bash
# G5, the live items of #71 #73 #74 #75 #76 #77 and #72 that no other harness covers. Three games, one per seat leader:
#   a  human Andar     #71 claims in a snow city and in a grass city, #72 Vault and Extreme Arena through the queue, relic fee, #75 visibility and patronage
#   b  human Enya      #77 no ceremony, tourism and the culture screen with no open borders or routes, the branch percent read with and without it,
#                      a city sent away and taken back, #72 a branch city taken by Talronde, #71 AI Talronde population over autoplay
#   c  human Heragor   #73 Enhancer preview, #74 the Discipline card on both sides of the Boss and Heathen Conversion beside it and away from it,
#                      #76 launch on the Boss kill, space projects, science victory, and last the two Spaceport-under-construction cases, which may crash the game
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
first_unit() { gp units a=0 >/dev/null; grep -a -F " type=$1 " <<<"$OUT" | grep -o ' id=[0-9]*' | head -n 1 | cut -d= -f2; }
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
        local envoy; envoy=$(grep -a -F " id=$A " <<<"$OUT" | head -n 1)
        expect 73-envoy-not-expelled $(grep -q ' owner=1 ' <<<"$envoy" && echo 1 || echo 0) "the Envoy that opened the branch after the watched turns, in peace and without open borders: ${envoy:-gone}"
    fi
    errors_item
}

# ---------------------------------------------------------------- game b: Enya and the AI populations
pop_of() { dgp pops a="$1" >/dev/null; val pops total; }
# #77: the branch percent against the same turn with its plot digits cleared, then written back
# The current tourism in the culture tooltip towards player a: it follows a ledger change at once, the stats value a turn later.
tip_now() { dui tourism a=3 b=4 >/dev/null; val tourism tipA | LC_ALL=C sed 's/^[^0-9]*//; s/[^0-9].*//'; }
branch_tourism() {
    local pct with cleared back gain want
    dgp bits a=0; pct=$(val bits pct)
    with=$(tip_now)
    dgp bits a=0 n=0
    cleared=$(tip_now)
    dgp bits a=0 n="${pct:-0}"
    back=$(tip_now)
    gain=$(awk -v a="${with:-0}" -v b="${cleared:-0}" 'BEGIN { print a - b }')
    want=$(awk -v p="${pct:-0}" -v b="${cleared:-0}" 'BEGIN { printf "%.2f", p * b / 100 }')
    expect 77-branch-tourism $(num "${pct:-0}" gt 0 && num "$gain" gt 0 && num "$gain" near "$want" 1.5 && num "${back:-0}" near "${with:-0}" 0.5 && echo 1 || echo 0) \
        "current tourism in the culture tooltip $with with the branch digits, $cleared with them cleared, $back written back; gain $gain, expected $pct percent of $cleared = $want"
}
# plot_read <x> <y>: owner and the ledger digits of the plot as "owner sanct cold turn"
plot_read() { dgp plot x="$1" y="$2" >/dev/null; echo "$(val plot owner) $(val plot sanct) $(val plot cold) $(val plot turn)"; }
# #77: a second city of Enya on snow is sent to Victoria and taken back within the turn
city_round_trip() {
    local cid x y from turn o s c t s0 k0 s1 k1 o1 s2 k2 o2 t2 s3 k3 s4 k4
    dgp settle a=0 s=snow; cid=$(val settled id) x=$(val settled x) y=$(val settled y)
    if [ -z "$cid" ]; then res 77-city-transfer SKIP "no second city for Enya: $(val done why)"; return; fi
    # the overflow digits of a new or newly taken city come a turn after its amenities: two turns before they are read
    pass_turn true; pass_turn true
    read -r o s0 k0 turn <<<"$(plot_read "$x" "$y")"
    from=$(loglines)
    must 77-city-transfer dgp give a=0 b=4 x="$x" y="$y" || return
    nap 3
    read -r o1 s1 k1 t <<<"$(plot_read "$x" "$y")"
    if num "${s0:-0}" gt 0 && [ "$k0" = 1 ]; then
        expect 77-city-sent $([ "$o1" = 4 ] && [ "$s1" = 0 ] && [ "$k1" = 0 ] && echo 1 || echo 0) \
            "city $cid SANCT $s0 COLD $k0 before, owner $o1 SANCT $s1 COLD $k1 after it was sent; $(line 'Enya: city change via CityTransfered' "$from")"
    else
        res 77-city-sent SKIP "no overflow digits or cold flag on the city before the transfer (SANCT $s0, COLD $k0): nothing to clear"
    fi
    must 77-city-transfer dgp give a=4 b=0 x="$x" y="$y" || return
    nap 3
    read -r o2 s2 k2 t2 <<<"$(plot_read "$x" "$y")"
    expect 77-city-back $([ "$o2" = 0 ] && [ "$k2" = 1 ] && [ "$t2" = "$turn" ] && echo 1 || echo 0) \
        "taken back in turn $t2 (sent in turn $turn): owner $o2 SANCT $s2 COLD $k2; $(line 'Enya: city change via CityTransfered' "$from")"
    pass_turn true; pass_turn true
    read -r o s3 k3 t <<<"$(plot_read "$x" "$y")"
    if rt_save TSODTL_RT_g5b_city && rt_load TSODTL_RT_g5b_city; then
        ui listen
        read -r o s4 k4 t <<<"$(plot_read "$x" "$y")"
        expect 77-city-reload $(num "${s3:-0}" gt 0 && [ "$k3" = 1 ] && [ "$s4" = "$s3" ] && [ "$k4" = "$k3" ] && echo 1 || echo 0) \
            "SANCT $s3 COLD $k3 a turn after it came back, SANCT $s4 COLD $k4 after save and load"
    else
        res 77-city-reload FAIL "save or load failed"
    fi
}
# #72: the city that hosts Enya's branch goes to Heragor, another Talronde player
branch_taken() {
    local opened cid x y from closed open
    opened=$(line 'Mithril: player 0 opened a branch in city' "$1")
    cid=$(grep -o 'opened a branch in city [0-9]*' <<<"$opened" | grep -o '[0-9]*$')
    if [ -z "$cid" ]; then res 72-branch-taken SKIP "no branch line to read the city from"; return; fi
    dgp city a=3 id="$cid"; x=$(val city x) y=$(val city y)
    must 72-branch-taken dgp settle a=3 s=grass || return      # Roosevelt keeps a city and is not eliminated
    from=$(loglines)
    must 72-branch-taken dgp give a=3 b=1 x="${x:-0}" y="${y:-0}" || return
    nap 3
    dgp pprop a=0 s=TSOD_TALRONDE_BRANCH_OPEN; open=$(val pprop value)
    closed=$(line 'Mithril: branch in city [0-9]+ of player 3 closed: city taken by Talronde' "$from")
    expect 72-branch-taken $([ -n "$closed" ] && [ "$open" = 0 ] && echo 1 || echo 0) "branches open $open; ${closed:-no close line}"
    dgp give a=1 b=3 x="${x:-0}" y="${y:-0}"      # given back, so the populations below are the seats' own
}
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
    branch_tourism
    city_round_trip
    branch_taken "$from"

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
        local last= same=0
        for k in $(seq 1 180); do
            nap 10
            dgp auto >/dev/null
            now=$(val auto turn)
            [ "$(val auto active)" = false ] && [ "${now:-0}" -ge "$target" ] && break
            # a popup or a diplomacy session holds the autoplay: close it when the turn has not moved for a minute
            if [ "$now" = "$last" ]; then same=$((same + 1)); else same=0 last=$now; fi
            if [ "$same" -ge 6 ]; then close_sessions; clear_popups talk; same=0; fi
        done
        now=$(val auto turn)
        local n1 n2; n1=$(pop_of 1); n2=$(pop_of 2)
        series1+=" t$now:$n1" series2+=" t$now:$n2" series0+=" t$now:$(pop_of 0)"
        num "${n1:-0}" ge "$h1" || mono1=0; num "${n2:-0}" ge "$h2" || mono2=0
        h1=${n1:-0} h2=${n2:-0}
        shot autoplay-$now
    done
    [ "$series1" = "t$t0:$s1" ] && res 71-ai-growth-heragor SKIP "no sample turn left to autoplay to (SAMPLES=$SAMPLES)" || expect 71-ai-growth-heragor $(num "$h1" gt "${s1:-0}" && [ $mono1 = 1 ] && echo 1 || echo 0) "AI Heragor total population: $series1 (never lower between samples: $mono1)"
    [ "$series2" = "t$t0:$s2" ] && res 71-ai-growth-andar SKIP "no sample turn left to autoplay to (SAMPLES=$SAMPLES)" || expect 71-ai-growth-andar $(num "$h2" gt "${s2:-0}" && [ $mono2 = 1 ] && echo 1 || echo 0) "AI Andar total population: $series2 (never lower between samples: $mono2)"
    res 71-ai-growth-enya INFO "Enya seat (autoplayed): $series0"
    errors_item
}

# close_sessions: during an autoplay a diplomacy session with player 0 holds the turn and shows no screen
close_sessions() {
    $TUNER run InGame -e 'for _, o in ipairs(PlayerManager.GetAliveMajors()) do local s = o:GetID() ~= 0 and DiplomacyManager.FindOpenSessionID(0, o:GetID()) if s then DiplomacyManager.CloseSession(s) print("TSODTL_AUTOPLAY closed the session with player " .. o:GetID()) end end' --timeout 30 2>/dev/null | grep -a -o "TSODTL_AUTOPLAY.*"
}

# ---------------------------------------------------------------- game c: Heragor
# net <sim arguments>: attacker strength minus defender strength of the preview
# the attacker's strength with every bonus: the difference of the two sides also moves with the damage of the defender
net() { dui sim "$@" >/dev/null; val sim a; }
# #74: discipline_checks <Dragon> <ordinary barbarian> <Roosevelt's Warrior> <Victoria's Warrior>: the same previews before and after the card, all in one turn.
# Victoria holds no card (one its AI slotted is cleared first); Roosevelt gets the card's two modifiers. The local player is never switched: after a
# switch the human's turn is not live and its later commands are refused.
discipline_checks() {
    local D=$1 W=$2 R=$3 V=$4 p
    local offset=ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET
    # a unit the monsters took during the turn is made again
    dgp bring a=1 id="$R"; good || { dgp foreign a=1; R=$(val foreign id); R1=$R; }
    dgp bring a=2 id="$V"; good || { dgp foreign a=2; V=$(val foreign id); V1=$V; }
    for p in 0 1 2; do dgp unpolicy a=$p; done
    dgp heal a=0
    local h0 hb0 r0 rb0 v0 h1 hb1 v1 h2 hb2 v2 r1 rb1 on0 on1 on2 lines0 lines1 line1 count1 count2
    dui sim id="$D"; h0=$(val sim a) lines0=$(val sim aLines)
    hb0=$(net id="$D" t="$W") r0=$(net id="$R" p=1) rb0=$(net id="$R" p=1 t="$W") v0=$(net id="$V" p=2)
    dgp discipline a=0
    dui policy; nap 3; dui policy; on0=$(val policy active)   # the card is slotted a moment after the request
    dui sim id="$D"; h1=$(val sim a) lines1=$(val sim aLines) line1=$(val sim offsetLine)
    hb1=$(net id="$D" t="$W") v1=$(net id="$V" p=2)
    dgp abil a=0 id="$D" s=$offset; count1=$(val abil count)
    expect 74-discipline-offset $([ "$on0" = true ] && [ -n "$h0" ] && num "$h1" near "$h0" 0.5 && [ "$line1" = true ] && echo 1 || echo 0) \
        "card active=$on0; Dragon against the Boss $h0 -> $h1, offset line shown=$line1, ability count $count1; attacker lines: $lines1"
    expect 74-discipline-barbarian $([ -n "$hb0" ] && num "$hb1" near "$(awk -v a="${hb0:-0}" 'BEGIN { print a + 5 }')" 0.5 && echo 1 || echo 0) \
        "Dragon against an ordinary barbarian $hb0 -> $hb1 with the card (+5 expected)"
    dgp card a=1; nap 2
    r1=$(net id="$R" p=1) rb1=$(net id="$R" p=1 t="$W")
    expect 74-discipline-second-holder $(num "$r1" near "$r0" 0.5 && num "$rb1" near "$(awk -v a="${rb0:-0}" 'BEGIN { print a + 5 }')" 0.5 && echo 1 || echo 0) \
        "Roosevelt holding the card (its two modifiers attached): against the Boss $r0 -> $r1, against an ordinary barbarian $rb0 -> $rb1 (+5 shows the card works)"
    v2=$(net id="$V" p=2)
    dgp abil a=2 id="$V" s=$offset; on2=$(val abil active)
    expect 74-discipline-non-holder $([ "$on2" = false ] && [ -n "$v0" ] && num "$v1" near "$v0" 0.5 && num "$v2" near "$v0" 0.5 && echo 1 || echo 0) \
        "Victoria without the card (active=$on2) against the Boss: $v0, after the card of player 0 $v1, after that of player 1 $v2"
    dgp unpolicy a=0
    if [ "$(val unpolicy active)" = true ]; then dgp discipline a=0; dui unpolicy; fi
    nap 2
    h2=$(net id="$D") hb2=$(net id="$D" t="$W")
    dgp abil a=0 id="$D" s=$offset; count2=$(val abil count); on2=$(val abil active)
    expect 74-discipline-removed $([ "$on2" = false ] && [ "$count2" = 0 ] && num "$h2" near "$h0" 0.5 && num "$hb2" near "$hb0" 0.5 && echo 1 || echo 0) \
        "card active=$on2 after removal, ability count $count2, Dragon against the Boss $h0 -> $h2, against an ordinary barbarian $hb0 -> $hb2 (attacker lines before the card: $lines0)"
    dgp unpolicy a=1
}
# canconvert <apostle>: whether the unit panel would let it convert
canconvert() { dui canconvert id="$1" >/dev/null; val canconvert can; }
# walk <apostle> <barbarian unit id, 0 = the Boss> [Boss damage]: two tiles from the target, then a move order to the tile beside it
walk() {
    local x y
    dgp approach a=0 id="$1" t="$2" n="${3:-0}"
    x=$(val approach sx) y=$(val approach sy)
    [ -n "$x" ] || return 1
    dui move id="$1" x="$x" y="$y"
    nap 4
    good
}
# apostle_read <apostle>: "ward converts charges distance-to-the-nearest-monster"
apostle_read() { dgp ward a=0 id="$1" >/dev/null; echo "$(val ward ward) $(val ward converts) $(val ward charges) $(val ward ordeal)"; }
# #74: conversion_checks <apostle> <barbarian away from the monsters>: blocked beside the Boss (also after save and load), taken back and refunded when
# the conversion goes through anyway, and back beside an ordinary barbarian (also after save and load)
conversion_checks() {
    local AP=$1 W=$2 from ward conv charges0 charges1 dist can canstart b0 b1 owner dmg stolen took back b
    dgp boss; b0=$(val boss id)
    if ! walk "$AP" 0 40; then
        res 74-conversion-blocked FAIL "the apostle could not be walked beside the Boss: $(val done why)"
        return
    fi
    read -r ward conv b dist <<<"$(apostle_read "$AP")"
    can=$(canconvert "$AP")
    shot apostle-before
    expect 74-conversion-blocked $([ "$dist" = 1 ] && [ "$ward" = 1 ] && [ "$can" = false ] && echo 1 || echo 0) \
        "apostle beside the Boss (distance $dist): ward $ward, converts $conv, CanStartOperation $can"
    if rt_save TSODTL_RT_g5c_ward && rt_load TSODTL_RT_g5c_ward; then
        ui listen; dui listen
        read -r ward conv b dist <<<"$(apostle_read "$AP")"
        can=$(canconvert "$AP")
        expect 74-conversion-blocked-reload $([ "$ward" = 1 ] && [ "$can" = false ] && echo 1 || echo 0) "after save and load: ward $ward, converts $conv, CanStartOperation $can"
    else
        res 74-conversion-blocked-reload FAIL "save or load failed"
    fi
    # the take-back and the refund have to work by themselves, so a ward that holds is taken off for them
    [ "$can" = false ] && dgp unward a=0 id="$AP"
    read -r ward conv charges0 dist <<<"$(apostle_read "$AP")"
    from=$(loglines)
    dui convert id="$AP"; canstart=$(val convert canStart)
    nap 5
    dgp boss; b1=$(val boss id) dmg=$(val boss damage) stolen=$(val boss stolen) owner=$(val boss owner)
    took=$(line 'a converted .*DERANGED_DRAGON.* was taken back' "$from")
    expect 74-boss-conversion $([ "$stolen" = 0 ] && [ "${b1:-0}" != 0 ] && [ "$owner" != 0 ] && [ "$dmg" = 40 ] && { { [ "$canstart" = false ] && [ "$b1" = "$b0" ]; } || [ -n "$took" ]; } && echo 1 || echo 0) \
        "conversion forced, available=$canstart; Boss $b0 -> $b1 owner $owner damage $dmg, Boss-type units held by a major=$stolen; ${took:-no take-back line}"
    if [ "$canstart" = true ]; then
        read -r ward conv charges1 dist <<<"$(apostle_read "$AP")"
        back=$(line "spread charge returned to unit $AP, " "$from")
        expect 74-conversion-refund $([ -n "$charges0" ] && [ "$charges1" = "$charges0" ] && [ -n "$back" ] && echo 1 || echo 0) \
            "spread charges of apostle $AP: $charges0 before the conversion, $charges1 after; ${back:-no refund line}"
    else
        res 74-conversion-refund INFO "the conversion could not start with the ward off either: the refund was not exercised"
    fi
    shot apostle-after
    pass_turn true
    if ! walk "$AP" "$W"; then
        res 74-conversion-restored FAIL "the apostle could not be walked beside an ordinary barbarian: $(val done why)"
        return
    fi
    read -r ward conv b dist <<<"$(apostle_read "$AP")"
    can=$(canconvert "$AP")
    expect 74-conversion-restored $([ "$ward" = 0 ] && [ "$conv" = true ] && [ "$can" = true ] && num "${dist:-0}" ge 2 && echo 1 || echo 0) \
        "apostle beside an ordinary barbarian (nearest monster at $dist): ward $ward, converts $conv, CanStartOperation $can"
    if rt_save TSODTL_RT_g5c_free && rt_load TSODTL_RT_g5c_free; then
        ui listen; dui listen
        read -r ward conv b dist <<<"$(apostle_read "$AP")"
        can=$(canconvert "$AP")
        expect 74-conversion-restored-reload $([ "$ward" = 0 ] && [ "$can" = true ] && echo 1 || echo 0) "after save and load: ward $ward, converts $conv, CanStartOperation $can"
    else
        res 74-conversion-restored-reload FAIL "save or load failed"
    fi
}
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

    local from rite i BOSS=0
    from=$(loglines) rite=$(loglines)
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
    # #74: the units of the Discipline and Conversion checks, made now so that the UI lists them after the turn
    local W1 W2 R1 V1 AP
    dgp barbarian a=0; W1=$(val barbarian id)
    dgp barbarian a=0; W2=$(val barbarian id)
    dgp foreign a=1; R1=$(val foreign id)
    dgp foreign a=2; V1=$(val foreign id)
    dgp apostle a=0; AP=$(val apostle id)
    pass_turn true

    # an AI visit on screen holds the requests the next checks send through the UI
    nap 5; close_sessions; clear_popups talk
    local D
    D=$(first_unit PUREBLOOD_DRAGON)
    discipline_checks "${D:-0}" "${W1:-0}" "${R1:-0}" "${V1:-0}"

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

    # #74: Heathen Conversion beside the Boss and away from the monsters
    conversion_checks "${AP:-0}" "${W2:-0}"
    dgp remove a=0 id="${AP:-0}"
    dgp remove a=1 id="${R1:-0}"
    dgp remove a=2 id="${V1:-0}"
    dgp remove a=barbarian id="${W1:-0}"
    dgp remove a=barbarian id="${W2:-0}"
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

    # #76: the moon landing eats the ladder (20 eggs or more sacrificed: +100 percent), then the later projects to the science victory
    dgp techs a=0 s=TECH_SATELLITES,TECH_NANOTECHNOLOGY,TECH_SMART_MATERIALS,TECH_OFFWORLD_MISSION
    pass_turn true
    # the end scene comes with the end notification, at the turn start after the kill
    local scene1 scene2; scene1=$(line 'Rite: scene TSOD_TALRONDE_RITE_START requested' "$rite") scene2=$(line 'Rite: scene TSOD_TALRONDE_RITE_END requested' "$rite")
    expect 74-scenes $([ -n "$scene1" ] && [ -n "$scene2" ] && echo 1 || echo 0) "$scene1; $scene2"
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
        # the request can be dropped right after a turn: ask until the project is the current production
        local try
        for try in 1 2 3; do
            [ "$name" = $moon ] && break
            [ "$try" -gt 1 ] && clear_popups talk     # a popup of the project just finished can hold the request
            dui queue kind=project s=$name
            dui space s=$name
            [ "$(val space building)" = "$name" ] && break
            nap 3
        done
        dgp complete a=0
        pass_turn true              # a city finishes one item a turn: the next completion is counted only after it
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
