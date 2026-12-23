#!/bin/bash
# Live check of Andar's lending with real native deals (#75). One game: Andar (seat 0, human), Roosevelt (seat 1), Victoria (seat 2), standard speed.
# Andar's deals are made by round 10's scripted proposal (andar_x11_propose.lua); everything after that is the shipped mod's.
#
# Runs on its own, from the repository root on the box, with the game closed and nobody else using it:
#   bash mods/talronde-empire/tests/retest_harness/drive/deploy.sh         # the shipped mod at HEAD (method A), Mods folder backed up
#   bash mods/talronde-empire/tests/andar_harness/drive/loan_drive.sh      # leaves the game running
#   bash mods/talronde-empire/tests/retest_harness/drive/stop.sh           # closes the game, restores Mods, deletes the TSODTL_RT_ saves
# Guards and settings are those of retest_harness/drive/common.sh: a game this harness did not start and a busy tuner port stop the run (exit 2);
# results go to $RT_STATE/results.tsv under the game id loan; the only save written and deleted is TSODTL_RT_LOAN (KEEP_SAVE=1 keeps it).
# Time, about 9 to 13 minutes: game start 3 to 4 (Steam, host, loading screen), about 70 tuner calls at 2 to 4 s each (waits included), save and
# load 2, and 8 to 11 turns at about 15 s each (the 5-turn loan has to run out, then one to three turns after Andar's declaration).
#
# Items: loan-short (300 for a 5-turn payment), loan-second (200 to the same nation, 30 turns), loan-third (100 to a second nation), loan-active
#   (the active deals hold no one-time Gold), loan-once (one entry per deal), spread-<turn> (spread of each turn against the ledger before it), reload (ledger unchanged, nothing
#   recorded or written off by the load), war-default, pillage, war-kept (the payment leaves, the default stays), expiry (the short loan runs out, no
#   default), andar-war (Andar declares: the loan is written off, no default), events (INFO), errors.
export GAME_SPEED=${GAME_SPEED:-GAMESPEED_STANDARD}
. "$(dirname "$0")/../../retest_harness/drive/common.sh"
GAME_ID=loan
SAVE=TSODTL_RT_LOAN
GP_WAIT=${GP_WAIT:-1}

al() { probe GameCore_Tuner andar_loan_gp.lua "TSODTL_PROBE aloan" "$GP_WAIT" "$@" a=0; }
# entry <debtor> <term> <key>: that value in the ledger entry of this debtor and term in OUT
entry() { grep -F " part=entry " <<<"$OUT" | grep -F " debtor=$1 " | grep -F " term=$2 " | head -n 1 | grep -o " $3=[^ ]*" | sed "s/^ $3=//"; }
# pay <other> <key>: that value in the payments row of the player in OUT
pay() { grep -F " part=pay with=$1 " <<<"$OUT" | grep -o " $2=[^ ]*" | head -n 1 | sed "s/^ $2=//"; }
stop_here() { res "$1" FAIL "$2"; summary; exit 1; }
# x <state> <probe file> <row prefix> [Game property=Lua value ...]: a probe that reads Game properties; its rows and the script lines go to XOUT
x() {
    local state=$1 file=$2 tag=$3 f="$TMP/props.lua" kv
    shift 3
    : > "$f"
    for kv in "$@"; do printf 'Game:SetProperty("TSODTL_ANDAR_%s", %s)\n' "${kv%%=*}" "${kv#*=}" >> "$f"; done
    $TUNER run GameCore_Tuner "$f" --timeout 60 >/dev/null 2>&1
    LOGMARK=$(loglines)
    $TUNER run "$state" "$PROBES/$file" --timeout 60 >/dev/null 2>&1
    nap "${SETTLE:-4}"
    XOUT=$(rows "$tag"; rows "[TsoDTL] Andar:")
    echo "$XOUT"
}
# propose <borrower> <principal> <per turn> <turns> <wanted ledger count>: the local player's deal; the AI's answer is accepted if it did not enact it
propose() {
    local args=(STAGE='"propose"' BORROWER="$1" PRINCIPAL="$2" PERTURN="$3" TURNS="$4")
    ui close >/dev/null
    x InGame andar_x11_propose.lua "TSODTL_PROBE ax11p" "${args[@]}"
    # the amount as the engine clamped it to the borrower's income
    OFFERED=$(grep -F " part=item " <<<"$XOUT" | grep -F " from=$1 " | grep -o " amount=[^ ]*" | head -n 1 | cut -d= -f2)
    al state >/dev/null
    if [ "$(val head count)" != "$5" ]; then
        say "not enacted yet (ledger count $(val head count)): accept the AI's answer"
        x InGame andar_x11_propose.lua "TSODTL_PROBE ax11p" STAGE='"accept"' "${args[@]:1}"
    fi
    al state
}
# loan <item> <borrower> <principal> <per turn asked> <turns> <wanted ledger count>
loan() {
    local item=$1 b=$2 p=$3 t=$5 turn ok=0
    propose "$b" "$p" "$4" "$t" "$6"
    turn=$(val head turn)
    [ "$(val head count)" = "$6" ] && [ "$(entry "$b" "$t" principal)" = "$p" ] && [ "$(entry "$b" "$t" perTurn)" = "$OFFERED" ] \
        && [ "$(entry "$b" "$t" enacted)" = "$turn" ] && [ "$(entry "$b" "$t" state)" = 0 ] && [[ ",$(pay "$b" list)," == *",$turn:$t:$OFFERED,"* ]] && ok=1
    expect "$item" $ok "ledger count $(val head count) (wanted $6), entry of player $b: principal $(entry "$b" "$t" principal) (wanted $p), per turn $(entry "$b" "$t" perTurn) (offered ${OFFERED:-none}), enacted $(entry "$b" "$t" enacted) (turn $turn), eligible $(entry "$b" "$t" eligible); payments $(pay "$b" list)"
    [ $ok = 1 ]
}
# due <turn>: thousandths of Gold the spread of that turn has to add, from the ledger rows in BEFORE
due() {
    grep -a -F " part=entry " <<<"$BEFORE" | awk -v T="$1" '{ for (i = 1; i <= NF; i++) { split($i, kv, "="); v[kv[1]] = kv[2] }
        if (v["state"] == 0 && v["enacted"] < T && T <= v["enacted"] + v["term"]) s += int(0.1 * v["eligible"] * 1000 / v["term"]) } END { print s + 0 }'
}
# tick: passes a turn and checks the spread of every turn that went by (an end-turn request held back by a popup can carry a second one with
# it): each turn's line of the script, the remainder after all of them, and that no entry appeared
tick() {
    local mark old count t want=0 milli=0 paid=0 one got new ok=1 lines=""
    al state >/dev/null
    BEFORE=$OUT old=$(val head remainder) count=$(val head count)
    mark=$(loglines)
    pass_turn true || stop_here turn "the turn did not end"
    al state
    for t in $(seq $((TURN0 + 1)) "$TURN"); do
        one=$(due "$t")
        got=$(rows "Andar: turn $t: spread " "$mark" | sed -n 's/.*spread \([0-9]*\)\/1000, paid \([0-9]*\).*/\1 \2/p' | tail -n 1)
        [ "${got%% *}" = "$one" ] || ok=0
        lines+=" turn $t: ${got%% *}/1000 (wanted $one)"
        want=$((want + one))
        [ -n "$got" ] && paid=$((paid + ${got##* }))
    done
    new=$(val head remainder)
    [ "$paid" = $(((old + want) / 1000)) ] && [ "$new" = $(((old + want) % 1000)) ] && [ "$(val head count)" -le "$count" ] \
        && [ "$(count '[TsoDTL] Andar: new loan' "$mark")" = 0 ] || ok=0
    expect "spread-$TURN" $ok "spread$lines, paid $paid, remainder $old -> $new, ledger entries $count -> $(val head count)"
}

# ---------------------------------------------------------------- the game
start_game MAPSIZE_TINY LEADER_TSOD_TALRONDE_ANDAR LEADER_T_ROOSEVELT LEADER_VICTORIA || stop_here start "the game did not start"
al world
good || stop_here start "$(val done why)"
grep -q "part=player id=0 leader=LEADER_TSOD_TALRONDE_ANDAR " <<<"$OUT" || stop_here start "seat 0 is not Andar (mod group without the mod)"
[ "$(count '[TsoDTL] Andar: script loaded' "$START")" -ge 1 ] || stop_here start "no 'Andar: script loaded' line: the mod is not deployed or not enabled"
res start PASS "seats and script present, speed $(val world speed)"
$TUNER run GameCore_Tuner "$PROBES/andar_x11_listen.lua" --timeout 60 >/dev/null 2>&1
al meet gold=2000
good || stop_here meet "$(val done why)"
ui close >/dev/null
pass_turn true || stop_here turn "the turn did not end"

# ---------------------------------------------------------------- three loans
loan loan-short 1 300 3 5 1 || stop_here loan-short "no entry for the first deal; see the 'deal enacted' line of the script above"
loan loan-second 1 200 2 30 2
loan loan-third 2 100 3 30 3
al state >/dev/null
expect loan-active $([ "$(pay 1 once)" = 0 ] && [ "$(pay 2 once)" = 0 ] && [ -n "$(pay 1 list)" ] && echo 1 || echo 0) "active deals: one-time items of Andar with player 1 $(pay 1 once), with player 2 $(pay 2 once) (the reason the principal is taken at enactment); payments $(pay 1 list) / $(pay 2 list)"
e1=$(entry 1 5 enacted)
expect loan-once $([ "$(count '[TsoDTL] Andar: new loan' "$START")" = 3 ] && echo 1 || echo 0) "'new loan' lines: $(count '[TsoDTL] Andar: new loan' "$START") (wanted 3)"

tick

# ---------------------------------------------------------------- save and load
snapshot() { grep -E " part=(head|entry) " <<<"$OUT" | sed 's/ turn=[0-9]*//'; }
al state >/dev/null
before=$(snapshot)
if rt_save "$SAVE" && rt_load "$SAVE"; then
    al state
    after=$(snapshot)
    new=$(count '[TsoDTL] Andar: new loan' "$LOADMARK") off=$(count 'written off' "$LOADMARK")
    expect reload $([ -n "$before" ] && [ "$before" = "$after" ] && [ "$new" = 0 ] && [ "$off" = 0 ] && echo 1 || echo 0) "ledger, gold and remainder after the load $([ "$before" = "$after" ] && echo 'are the same' || echo "differ: $(diff <(echo "$before") <(echo "$after") | tr '\n' ' ')"); new loan lines $new, written off lines $off"
else
    res reload FAIL "save or load did not work"
fi

# ---------------------------------------------------------------- Victoria declares war: default and plunder
mark=$(loglines)
al war by=2 o=0
good || stop_here war-default "the declaration did not take"
nap 3
al state
if [ "$(entry 2 30 state)" != 1 ]; then
    res war-default-event INFO "no default right after the declaration: one turn start to let the scan find it"
    pass_turn true || stop_here turn "the turn did not end"
    al state
fi
[ "$(entry 2 30 state)" = 1 ] || stop_here war-default "player 2 declared war and the loan is state '$(entry 2 30 state)'"
per=$(entry 2 30 perTurn) pool=$(entry 2 30 pool) slice=$(entry 2 30 slice)
want=$((per * ($(entry 2 30 enacted) + 30 - $(val head turn)) / 2))
expect war-default $([ "$pool" = "$want" ] && [ "$slice" = $(((pool + 4) / 5)) ] && [ "$(entry 1 30 state)" = 0 ] && [ "$(entry 1 5 state)" != 1 ] && echo 1 || echo 0) "default of player 2: pool $pool (wanted $want), slice $slice; loans of player 1 stay open ($(entry 1 30 state), $(entry 1 5 state)); declaration lines $(count 'declared war inside the term' "$mark")"

gold=$(val head gold)
x GameCore_Tuner andar_pillage.lua "TSODTL_PROBE apl" STAGE='"setup"' D=2
if grep -q " part=setup x=" <<<"$XOUT"; then
    x InGame andar_pillage.lua "TSODTL_PROBE apl" STAGE='"pillage"' D=2
    al state
    paid=$((pool < slice ? pool : slice))
    expect pillage $([ "$(entry 2 30 pool)" = $((pool - paid)) ] && [ "$(val head gold)" = $((gold + paid)) ] && [ "$paid" -gt 0 ] && echo 1 || echo 0) "pool $pool -> $(entry 2 30 pool), gold $gold -> $(val head gold) (wanted +$paid)"
else
    res pillage FAIL "no plunder target: $(grep -F ' apl ' <<<"$XOUT" | tail -n 1)"
fi

al state >/dev/null
pool=$(entry 2 30 pool)
tick
expect war-kept $([ "$(entry 2 30 state)" = 1 ] && [ "$(entry 2 30 pool)" = "$pool" ] && echo 1 || echo 0) "one turn after the declaration: payments of player 2 [$(pay 2 list)], the default stays (state $(entry 2 30 state), pool $(entry 2 30 pool))"

# ---------------------------------------------------------------- the short loan runs out
gone=
while [ "$TURN" -le $((e1 + 5)) ]; do
    tick
    [ -z "$gone" ] && [[ ",$(pay 1 list)," != *",$e1:5:"* ]] && gone=$TURN
done
al state
ran=$(count "loan to player 1 enacted turn $e1 ran out its term" "$START")
early=$(count "loan to player 1 enacted turn $e1 ended before its term" "$START")
expect expiry $([ -z "$(entry 1 5 state)" ] && [ "$ran" = 1 ] && [ "$early" = 0 ] && [ "$(entry 1 30 state)" = 0 ] && echo 1 || echo 0) "loan of turn $e1 for 5 turns: its payment left the active deals on turn ${gone:-never}; 'ran out' lines $ran, 'ended before its term' lines $early; the 30-turn loan stays state $(entry 1 30 state)"

# ---------------------------------------------------------------- Andar declares war: no default
mark=$(loglines)
al war by=0 o=1
good || stop_here andar-war "the declaration did not take"
al state >/dev/null
at_war=$(entry 1 30 state)
for _ in 1 2 3; do
    pass_turn true || break
    al state
    [ -z "$(entry 1 30 state)" ] && break
done
expect andar-war $([ "$at_war" = 0 ] && [ -z "$(entry 1 30 state)" ] && [ "$(count 'default, pool' "$mark")" = 0 ] && [ "$(count 'loan to player 1 ' "$mark")" -ge 1 ] && echo 1 || echo 0) "state at the declaration $at_war; afterwards the entry is '$(entry 1 30 state)' (empty = written off), default lines $(count 'default, pool' "$mark"); $(rows 'loan to player 1 ' "$mark" | tail -n 1)"

res events INFO "DiplomacyDealEnacted lines $(count 'name=DiplomacyDealEnacted' "$START"), DiplomacyDealExpired $(count 'name=DiplomacyDealExpired' "$START") (listener up to the load)"
rows '[TsoDTL] Andar: deal enacted with player' "$START"
errors=$(uierrors "$START" | head -n 5 | tr '\n' ';')
unread=$(count 'not readable' "$START")
expect errors $([ -z "$errors" ] && [ "$unread" = 0 ] && echo 1 || echo 0) "script errors: ${errors:-none}; 'not readable' lines: $unread"
cp "$LUALOG" "$RT_STATE/${GAME_ID}_Lua.log" 2>/dev/null
[ -n "$KEEP_SAVE" ] || rm -f "$SAVE_DIR/$SAVE.Civ6Save"
summary
say "the game is left running; stop.sh closes it and restores the Mods folder"
