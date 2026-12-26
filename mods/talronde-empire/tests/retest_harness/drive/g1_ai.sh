#!/bin/bash
# G1, one game: human Gawain, AI Andar / Heragor / Enya, two fixed non-series AI. Greetings of the three Gawain pairs, a save and load,
# #72 (AI opens a branch and keeps its Envoy, AI short-of-Gold line) and #73 (AI supply gaps, cap, morph in the same turn).
#   bash g1_ai.sh        G1_PASSES (default 20) sets the turns after currency is given
. "$(dirname "$0")/common.sh"
GAME_ID=g1
ANDAR=LEADER_TSOD_TALRONDE_ANDAR HERAGOR=LEADER_TSOD_TALRONDE_HERAGOR ENYA=LEADER_TSOD_TALRONDE_ENYA
SEGFILE="$RT_STATE/g1_segments.log"
AI_GAP=6      # AI_SUPPLY_INTERVAL 12 at online speed
GOLD_GAP=10   # GOLD_LOG_INTERVAL, not scaled

open_game MAPSIZE_SMALL LEADER_TSOD_GAWAIN_CECIL $ANDAR $HERAGOR $ENYA LEADER_T_ROOSEVELT LEADER_VICTORIA
greeting_ready "$START" greet-ready
greet 1 LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN greet-andar-gawain
greet 2 LOC_TSOD_TALRONDE_GREETING_HERAGOR_GAWAIN greet-heragor-gawain
greet 3 LOC_TSOD_TALRONDE_GREETING_ENYA_GAWAIN greet-enya-gawain

: > "$SEGFILE"
# seg_pass: one turn; the Dragon and Mithril lines of it go to SEGFILE, each with the turn that was ended
seg_pass() {
    local from
    from=$(loglines)
    pass_turn true || return 1
    rows '[TsoDTL] ' "$from" | grep -E '^\[TsoDTL\] (Dragon|Mithril): ' | sed "s/^/T$TURN0 /" >> "$SEGFILE"
    return 0
}

# Vaults first, without currency: shares exist when the supply starts, and this turn shows that nothing is supplied without the tech.
must setup gp vault a=1
must setup gp vault a=2
if seg_pass; then
    n=$(grep -c 'Dragon: AI player .* was given unit' "$SEGFILE")
    expect 73-ai-no-currency $([ "$n" = 0 ] && echo 1 || echo 0) "supply lines in the turn without TECH_CURRENCY: $n"
else
    res 73-ai-no-currency FAIL "the turn did not end"
fi
for p in 1 2 3; do must setup gp tech a=$p s=TECH_CURRENCY; done
must setup gp wonders a=0 n=2
for p in 1 2 3; do gp props a=$p; done

# Player 1's first Envoy is put just outside Gawain's border in pass 2, so the shipped script walks it in; after pass WALK_LIMIT without a
# branch it is put inside. The branch is judged when its line appears, the Envoy a turn after that.
E="" OPENED="" OPENED_AT=0 PUT_INSIDE=0 WALK_LIMIT=6
for k in $(seq 1 "${G1_PASSES:-20}"); do
    gp gold a=2 n=50 >/dev/null   # below the fee; not 0, so upkeep does not disband its units
    if [ "$k" = 2 ]; then
        gp units a=1
        E=$(grep -a -F "type=MITHRIL_ENVOY" <<<"$OUT" | head -n 1 | grep -o ' id=[0-9]*' | cut -d= -f2)
        if [ -z "$E" ]; then
            res 72-ai-branch FAIL "player 1 holds no Envoy to send abroad (supply lines: $(grep -c 'AI player 1 was given unit' "$SEGFILE"))"
        else
            gp place a=1 b=0 id="$E" out=1
            good || { PUT_INSIDE=1; must 72-ai-branch gp place a=1 b=0 id="$E"; }
        fi
    fi
    if [ -n "$E" ] && [ -z "$OPENED" ]; then
        gp gold a=1 n=500 >/dev/null
        if [ "$k" = "$WALK_LIMIT" ] && [ "$PUT_INSIDE" = 0 ]; then
            PUT_INSIDE=1
            gp place a=1 b=0 id="$E"
        fi
    fi
    if ! seg_pass; then res turns FAIL "turn pass stopped after $((k - 1)) of ${G1_PASSES:-20}: the AI items below cover only those turns"; break; fi
    if [ -n "$E" ] && [ -z "$OPENED" ]; then
        OPENED=$(grep -m 1 "Mithril: player 1 opened a branch in city .* of player 0, .* unit $E " "$SEGFILE")
        if [ -n "$OPENED" ]; then
            OPENED_AT=$k
            expect 72-ai-branch $(grep -q "unit $E stands" <<<"$OPENED" && echo 1 || echo 0) "$OPENED"
            if [ "$PUT_INSIDE" = 0 ]; then
                res 72-ai-walk PASS "walked in and opened: $(grep "envoy $E of player 1 ordered" "$SEGFILE" | tail -n 1)"
            else
                res 72-ai-walk INFO "did not walk in by itself and was put inside the territory; lines: $(grep "envoy $E of player 1" "$SEGFILE" | tail -n 3 | tr '\n' ';')"
            fi
        fi
    elif [ "$OPENED_AT" -gt 0 ] && [ "$k" = $((OPENED_AT + 1)) ]; then
        gp units a=1
        why=$(grep -E "(unit $E is now a dragon|branch unit $E of player 1 left the map)" "$SEGFILE" | tail -n 2 | tr '\n' ';')
        if grep -q "part=unit .* id=$E " <<<"$OUT"; then
            res 72-ai-envoy-kept PASS "Envoy $E still listed a turn after the branch: $(grep -a -F " id=$E " <<<"$OUT")"
        elif [ -n "$why" ]; then
            res 72-ai-envoy-kept INFO "Envoy $E gone and the log says why: $why"
        else
            res 72-ai-envoy-kept FAIL "Envoy $E gone with no morph or 'left the map' line"
        fi
    fi
done
if [ -n "$E" ] && [ -z "$OPENED" ]; then
    res 72-ai-branch FAIL "no branch line for unit $E; last lines of player 1: $(grep -E 'player 1[ ,:]' "$SEGFILE" | tail -n 4 | tr '\n' ';')"
fi

# ---------------------------------------------------------------- verdicts from the segments
# supply_rows <player>: "turn unit held cap" of every supply line
supply_rows() {
    sed -n "s/^T\([0-9]*\) .*Dragon: AI player $1 was given unit \([0-9]*\) ([A-Z_]*), units \([0-9]*\) of \([0-9]*\).*/\1 \2 \3 \4/p" "$SEGFILE"
}
for p in 1 2 3; do
    prev="" gaps="" bad_gap=0 bad_cap=0 n=0 list="" nomorph="" morphed=0
    while read -r t id held cap; do
        n=$((n + 1)); list+="T$t:$held/$cap "
        if [ -n "$prev" ]; then gaps+="$((t - prev)) "; [ $((t - prev)) -lt $AI_GAP ] && bad_gap=1; fi
        [ "$held" -gt "$cap" ] && bad_cap=1
        if grep -q "^T$t .*Dragon: player $p unit $id is now a dragon" "$SEGFILE"; then morphed=$((morphed + 1)); else nomorph+="T$t:unit$id "; fi
        prev=$t
    done < <(supply_rows $p)
    expect "73-supply-p$p" $([ $n -ge 2 ] && [ $bad_gap = 0 ] && [ $bad_cap = 0 ] && echo 1 || echo 0) "supplies (turn:held/cap) $list; gaps ${gaps:-none} (>= $AI_GAP); over cap=$bad_cap"
    case $p in
        3) expect 73-morph-p3 $([ $n -ge 1 ] && [ -z "$nomorph" ] && echo 1 || echo 0) "no share: every supplied Envoy a dragon in the same turn ($morphed of $n); not morphed: ${nomorph:-none}" ;;
        2) expect 73-morph-p2 $([ $morphed -ge 1 ] && echo 1 || echo 0) "one share: the first Envoy stays, later ones morph in the same turn ($morphed of $n); kept: ${nomorph:-none}" ;;
        *) res 73-morph-p1 INFO "$morphed of $n supplies morphed in the same turn; kept: ${nomorph:-none}" ;;
    esac
    last=$(supply_rows $p | tail -n 1)
    read -r t id held cap <<<"$last"
    if [ -n "$last" ] && [ "$held" = "$cap" ]; then
        res "73-cap-p$p" INFO "cap $cap reached in turn $t; turns played after it: $((${TURN:-$t} - t - 1)) (a supply within $AI_GAP turns would be early anyway)"
    else
        res "73-cap-p$p" INFO "cap not reached (last: ${held:-none}/${cap:-none})"
    fi
done
expect 73-no-human-supply $([ "$(grep -c 'AI player 0 ' "$SEGFILE")" = 0 ] && echo 1 || echo 0) "lines naming AI player 0: $(grep -c 'AI player 0 ' "$SEGFILE")"

# Gold line of player 2 (Gold set to 50 before every turn, one share in hand)
prev="" gaps="" bad=0 n=0
while read -r t gold shares; do
    n=$((n + 1))
    if [ -n "$prev" ]; then gaps+="$((t - prev)) "; [ $((t - prev)) -lt $GOLD_GAP ] && bad=1; fi
    [ "$gold" -ge 100 ] && bad=1
    prev=$t
done < <(sed -n 's/^T\([0-9]*\) .*Mithril: AI player 2 opens no branch: Gold \(-\{0,1\}[0-9]*\) is below the fee 100, shares \([0-9]*\).*/\1 \2 \3/p' "$SEGFILE")
expect 72-ai-gold-line $([ $n -ge 1 ] && [ $bad = 0 ] && echo 1 || echo 0) "$n short-of-Gold lines of player 2, gaps ${gaps:-none} (>= $GOLD_GAP): $(grep -m 1 'AI player 2 opens no branch' "$SEGFILE")"
for p in 1 2 3; do gp units a=$p; done

# ---------------------------------------------------------------- the greetings stay silent after a load
if rt_save TSODTL_RT_g1 && rt_load TSODTL_RT_g1; then
    greeting_ready "$LOADMARK" greet-ready-after-load
    ui diplo tag=none
    opened=$(val diplo open)
    shot greet-after-load
    pass_turn true
    n=$(count '[TsoDTL] Greeting shown: ' "$LOADMARK")
    expect greet-not-again $([ "$n" = 0 ] && [ "$opened" != true ] && echo 1 || echo 0) "after the load: greeting lines=$n, diplomacy screen open=$opened (screenshot g1-greet-after-load)"
else
    res greet-not-again FAIL "save or load did not work"
fi
errs=$(uierrors "$START" | head -n 5 | tr '\n' ';')
expect errors $([ -z "$errs" ] && echo 1 || echo 0) "script errors: ${errs:-none}"
cp "$LUALOG" "$RT_STATE/g1_Lua.log" 2>/dev/null
summary
