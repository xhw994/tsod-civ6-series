#!/bin/bash
# G4, one game: human Andar (Talronde), AI Roosevelt (hosts the branch), AI Victoria (the war). #72 ledger sync line, #73 no Envoy without
# currency and the switch in foreign land after the war, #74 pause, save and load during the ceremony, Boss damage, end notification.
#   bash g4_human.sh
. "$(dirname "$0")/common.sh"
GAME_ID=g4
ANDAR=LEADER_TSOD_TALRONDE_ANDAR
open_game MAPSIZE_TINY $ANDAR LEADER_T_ROOSEVELT LEADER_VICTORIA
ui listen

# line <pattern> [from]: the last matching mod line
line() { rows '[TsoDTL] ' "${2:-$LOGMARK}" | grep -E -- "$1" | tail -n 1; }
eggs_line() { line 'Eggs: turn [0-9]+ player 0:' "$1"; }
fee_line() { line 'Mithril: turn [0-9]+ player 0:' "$1"; }
hatch_of() { grep -o 'hatch [0-9]*\.[0-9]*' <<<"$1" | cut -d' ' -f2; }
unit_ids() { grep -a -F "type=$1 " <<<"$OUT" | grep -o ' id=[0-9]*' | cut -d= -f2; }

# ---------------------------------------------------------------- #73 currency
ui canproduce
c1=$(val canproduce can)
expect 73-no-envoy-without-currency $([ "$c1" = false ] && echo 1 || echo 0) "CanProduce Envoy without TECH_CURRENCY: $c1"
must setup gp tech a=0 s=TECH_CURRENCY
nap 3
ui canproduce
c2=$(val canproduce can)
expect 73-envoy-with-currency $([ "$c2" = true ] && echo 1 || echo 0) "CanProduce Envoy with TECH_CURRENCY: $c2"

# ---------------------------------------------------------------- setup of branch and war, one turn
must setup gp vault a=0
must setup gp wonders a=1 n=2
must setup gp lux a=1 n=2
gp gold a=0 n=500
must setup gp envoy a=0 n=2
pass_turn true || res turns FAIL "the first turn did not end"

# ---------------------------------------------------------------- #72 ledger line with every count 0
gp props a=0
items=$(val props ledger_items)
ui ledger_button
x=$(val button x) y=$(val button y)
if [ -n "$x" ]; then
    click "$x" "$y"; nap 3
    ui ledger_read
    shot ledger
    ok=0; [ "$(val ledger windowOpen)" = true ] && [ "$(val ledger isSynced)" = true ] && [ "$(val ledger isNone)" = false ] && ok=1
    expect 72-ledger-sync-line $ok "ledger counts=$items; window open=$(val ledger windowOpen), ledgerTurn=$(val ledger ledgerTurn), shows the sync turn=$(val ledger isSynced), shows 'not synced'=$(val ledger isNone) (screenshot g4-ledger)"
    click "$x" "$y"; nap 1
else
    res 72-ledger-sync-line FAIL "ledger button not found: $(val done why)"
fi

# ---------------------------------------------------------------- the branch (human side)
gp units a=0
A=$(unit_ids MITHRIL_ENVOY | head -n 1)
if [ -n "$A" ] && must 72-branch-human gp place a=0 b=1 id="$A"; then
    ui open id="$A"
    opened=$(line "Mithril: player 0 opened a branch in city .* of player 1, .* unit $A " )
    result=$(line "Mithril: open branch by player 0 unit $A: ")
    expect 72-branch-human $(grep -q "unit $A stands" <<<"$opened" && echo 1 || echo 0) "${opened:-no branch line}; ${result:-no result line; $(val done why)}"
elif [ -z "$A" ]; then
    res 72-branch-human FAIL "player 0 holds no Envoy"
fi
# ---------------------------------------------------------------- income before the ceremony
must setup gp lux a=0 n=10
gp age a=0
from=$(loglines)
pass_turn true
E0=$(eggs_line "$from") F0=$(fee_line "$from")
# progressed <hatch before> <eggs line>: the overflow added something in that turn
progressed() { [ "$(hatch_of "$2")" != "$1" ] || grep -qE 'cities \+[1-9]|hatched \+[1-9]' <<<"$2"; }

# ---------------------------------------------------------------- the ceremony starts
must setup gp tech a=0 s=TECH_INDUSTRIALIZATION
gp eggs a=0 n=30
from=$(loglines)
pass_turn true
E_pre=$(eggs_line "$from")
H0=$(hatch_of "$E_pre")
ok=0
[ -n "$E0" ] && [ -n "$E_pre" ] && ! grep -q paused <<<"$E_pre" && progressed "$(hatch_of "$E0")" "$E_pre" && grep -qE 'fees [1-9][0-9]*/1000' <<<"$F0" && ok=1
expect 74-before $ok "branch fees and overflow hatching run before the ceremony: ${E0:-no Eggs line} | ${E_pre:-no Eggs line} | ${F0:-no Mithril line}"
S=$(loglines)
must 74-start ui enqueue s=PROJECT_TSOD_TALRONDE_COMING_OF_AGE
must 74-start gp finish a=0
nap 3
started=$(line 'Rite: player 0 starts the ceremony' "$S")
wave=$(line 'Rite: player 0 wave 1: ' "$S")
if [ -z "$started" ]; then
    res 74-start FAIL "no 'starts the ceremony' line: $(line 'Rite: ' "$S")"
    for i in 74-pause 74-midsave 74-boss-damage 74-finish-combat 74-notice-sent 74-notice-body 74-reward-log 74-resume; do res $i SKIP "the ceremony did not start"; done
else
    res 74-start PASS "$started; ${wave:-no wave line}"
    ui notes
    res 74-start-notice INFO "$(grep -a -F ' slot=8 ' <<<"$OUT" | head -n 1)"

    # ------------------------------------------------------------ pause during the ceremony
    from=$(loglines)
    pass_turn true
    E1=$(eggs_line "$from") F1=$(fee_line "$from")
    H1=$(hatch_of "$E1")
    ok=0; grep -q ', paused' <<<"$E1" && grep -q 'fees 0/1000, paid 0' <<<"$F1" && [ "$H1" = "$H0" ] && ok=1
    expect 74-pause $ok "hatch before $H0, in the ceremony $H1 | ${E1:-no Eggs line} | ${F1:-no Mithril line}"
    gp props a=0
    h_a="$(val props HATCH).$(val props HATCH_FRAC)"
    from=$(loglines)
    pass_turn true
    gp props a=0
    h_b="$(val props HATCH).$(val props HATCH_FRAC)"
    expect 74-pause-hatch $([ "$h_a" = "$h_b" ] && echo 1 || echo 0) "hatch over one more ceremony turn: $h_a -> $h_b ($(eggs_line "$from"))"

    # ------------------------------------------------------------ save and load in the middle
    gp snapshot a=0
    S1=$(val snapshot text)
    if rt_save TSODTL_RT_g4 && rt_load TSODTL_RT_g4; then
        ui listen
        gp snapshot a=0
        S2=$(val snapshot text)
        nw=$(count '[TsoDTL] Rite: player 0 wave ' "$LOADMARK")
        expect 74-midsave $([ -n "$S1" ] && [ "$S1" = "$S2" ] && [ "$nw" = 0 ] && echo 1 || echo 0) "new wave lines at load=$nw; before $S1 | after $S2"
        shot after-load
    else
        res 74-midsave FAIL "save or load did not work"
    fi

    # ------------------------------------------------------------ waves down, Boss phase 1 with no dragon beside it
    BOSS=0
    for i in 1 2 3 4 5 6 7 8; do
        gp monsters a=0
        BOSS=$(val monstercount boss)
        [ "${BOSS:-0}" != 0 ] && break
        gp killwave
        BFROM=$(loglines)
        pass_turn true || break
    done
    if [ "${BOSS:-0}" = 0 ]; then
        res 74-boss FAIL "no Boss after 8 turns: $(line 'Rite: turn ' "$START")"
        for i in 74-boss-damage 74-finish-combat 74-notice-sent 74-notice-body 74-reward-log 74-resume; do res $i SKIP "no Boss"; done
    else
        at() { grep -a -F " id=$BOSS " <<<"$OUT" | head -n 1; }   # the Boss row of the last monsters read
        at1=$(at)
        res 74-boss1-arrives INFO "$(line 'Boss phase 1 arrives' "${BFROM:-$START}"); at arrival: $at1"
        events() { rows 'TSODTL_PROBE rtu part=listen_' "$1" | grep -E 'DERANGED|listen_combat' | head -n 12 | sed 's/TSODTL_PROBE rtu part=//' | tr '\n' ';'; }
        from=$(loglines)
        pass_turn true
        gp monsters a=0
        res 74-boss1-next INFO "one turn later: $(at); events: $(events "$from")"

        # -------------------------------------------------------- phase 2, then two dragons beside it
        gp killboss
        from=$(loglines)
        pass_turn true
        gp monsters a=0
        BOSS=$(val monstercount boss)
        at2=$(at)
        res 74-boss2-arrives INFO "$(line 'Boss phase 2 arrives' "$from"); at arrival: $at2; events: $(events "$from")"
        d0=$(grep -o ' damage=[0-9]*' <<<"$at2" | cut -d= -f2)
        gp dragons a=0 n=2
        from=$(loglines)
        pass_turn true
        gp monsters a=0
        at3=$(at)
        d1=$(grep -o ' damage=[0-9]*' <<<"$at3" | cut -d= -f2)
        ev=$(events "$from")
        res 74-boss2-next INFO "with dragons beside it, one turn later: $at3; events: $ev"
        d0a=$(grep -o ' damage=[0-9]*' <<<"$at1" | cut -d= -f2)
        res 74-boss-damage INFO "damage at arrival: phase 1 ${d0a:-?}, phase 2 ${d0:-?}; a turn later beside dragons ${d1:-?}. Damage above 0 at arrival = spawn side; damage with listen_combat rows = the Boss attacked and was hit back (HealBoss heals 10 at the next turn start)"

        # -------------------------------------------------------- the last Boss falls to an attack
        K=$(loglines) done_by=""
        for try in 1 2 3; do
            gp dragons a=0 n=2
            gp weaken
            bx=$(val weaken x) by=$(val weaken y)
            ui attack x="${bx:-0}" y="${by:-0}"
            for _ in 1 2 3 4 5; do   # the attack resolves when its animation has run
                nap 4
                [ -n "$(line 'Rite: player 0 ends the ceremony' "$K")" ] && break
            done
            if [ -n "$(line 'Rite: player 0 ends the ceremony' "$K")" ]; then done_by=attack; break; fi
            say "attack $try did not end the ceremony ($(val done why)); next turn"
            pass_turn true
        done
        if [ -z "$done_by" ]; then
            gp killboss
            K=$(loglines)
            pass_turn true
            [ -n "$(line 'Rite: player 0 ends the ceremony' "$K")" ] && done_by=kill
        fi
        ended=$(line 'Rite: player 0 ends the ceremony' "$K")
        reward=$(line 'Rite: player 0 reward ' "$K")
        # end notification lines that follow the end of the ceremony with no turn start in between
        sent=$(rows '[TsoDTL] ' "$K" | awk '/Rite: player 0 ends the ceremony/ { on = 1 } /Eggs: turn [0-9]+ player 0:/ { on = 0 }
            on && /notification LOC_TSOD_TALRONDE_RITE_END_MESSAGE sent/ { n++ } END { print n + 0 }')
        case $done_by in
            attack) res 74-finish-combat PASS "the last Boss fell to an attack: $ended"
                    expect 74-notice-waits $([ "$sent" = 0 ] && echo 1 || echo 0) "end notification lines before the next turn start: $sent (expected 0)"
                    from=$K; pass_turn true ;;
            kill)   res 74-finish-combat INFO "attack did not work three times; ended through UnitManager.Kill and the turn-start check: the kill-event path is not verified"
                    from=$K ;;
            *)      res 74-finish-combat FAIL "the ceremony did not end"; from=$K ;;
        esac
        expect 74-reward-log $(grep -qE 'reward \+[0-9]+ percent production and science, [0-9]+ modifiers$' <<<"$reward" && echo 1 || echo 0) "${reward:-no reward line}"
        note=$(line 'Rite: notification LOC_TSOD_TALRONDE_RITE_END_MESSAGE sent to player 0, list ' "$from")
        read -r a b < <(sed -n 's/.*list \([0-9]*\) -> \([0-9]*\).*/\1 \2/p' <<<"$note")
        expect 74-notice-sent $([ -n "$a" ] && [ "$b" -gt "$a" ] && echo 1 || echo 0) "${note:-no end notification line}"
        ui notes
        shot end-notification
        row=$(grep -a -F " slot=9 " <<<"$OUT" | head -n 1)
        expect 74-notice-body $(grep -q 'endBody=true' <<<"$row" && echo 1 || echo 0) "${row:-no slot 9 notification in the list} (screenshot g4-end-notification: the slot 9 icon in the notification rail)"

        # -------------------------------------------------------- income resumes
        H0=$(hatch_of "$(eggs_line "$from")")
        from=$(loglines)
        pass_turn true
        E2=$(eggs_line "$from") F2=$(fee_line "$from")
        ok=0; [ -n "$E2" ] && ! grep -q paused <<<"$E2" && progressed "$H0" "$E2" && grep -qE 'fees [1-9][0-9]*/1000' <<<"$F2" && ok=1
        expect 74-resume $ok "hatch $H0 -> $(hatch_of "$E2") | ${E2:-no Eggs line} | ${F2:-no Mithril line}"
    fi
fi
# ---------------------------------------------------------------- #73 the switch in foreign land, in peace and after the declaration
# Last in the game, so that the war cannot disturb the ceremony. B is an Envoy other than the one holding the branch.
gp units a=0
B=$(unit_ids MITHRIL_ENVOY | grep -v -x "${A:-none}" | head -n 1)
if [ -z "$B" ]; then
    gp envoy a=0 n=2
    pass_turn true
    gp units a=0
    B=$(unit_ids MITHRIL_ENVOY | grep -v -x "${A:-none}" | head -n 1)
fi
if [ -n "$B" ] && must 73-war-switch gp place a=0 b=2 id="$B"; then
    ui select id="$B"
    ui panel
    d1=$(val panel disabled)
    ui switch id="$B"
    r1=$(line "Dragon: switch form by player 0 unit $B: ")
    expect 73-peace-switch-refused $([ "$d1" = true ] && grep -q ': FOREIGN' <<<"$r1" && echo 1 || echo 0) "in peace in Victoria's land: button disabled=$d1; ${r1:-no result line}"
    shot switch-peace
    must 73-war-switch gp war a=0 b=2
    must 73-war-switch gp place a=0 b=2 id="$B"   # the declaration moves the declarer's units out
    ui select id="$B"
    ui panel
    d2=$(val panel disabled)
    shot switch-war
    ui switch id="$B"
    r2=$(line "Dragon: switch form by player 0 unit $B: ")
    m2=$(line "Dragon: player 0 unit $B is now a dragon")
    expect 73-war-switch $([ "$d2" = false ] && grep -q ': OK' <<<"$r2" && [ -n "$m2" ] && echo 1 || echo 0) "at war in Victoria's land: button disabled=$d2; ${r2:-no result line}; ${m2:-no morph line}"
else
    res 73-war-switch FAIL "no second Envoy or it could not be placed"
fi

errs=$(uierrors "$START" | head -n 5 | tr '\n' ';')
expect errors $([ -z "$errs" ] && echo 1 || echo 0) "script errors: ${errs:-none}"
cp "$LUALOG" "$RT_STATE/g4_Lua.log" 2>/dev/null
summary
