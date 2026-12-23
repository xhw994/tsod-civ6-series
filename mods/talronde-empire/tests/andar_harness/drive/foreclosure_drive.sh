#!/bin/bash
# Live check that the Full Recovery counts only in fights between Andar and the defaulting nation (#75). One game: Andar (seat 0, human),
# Roosevelt (seat 1, the debtor), Victoria (seat 2, a third nation). The probe writes the loan into the ledger (recognising a real deal is
# andar_drive.sh's subject); the war, the default, the marks, the abilities and the combat preview are the shipped mod's. Each strength is the engine's
# CombatManager.SimulateAttackVersus read with the ability and with it switched off, so terrain, health and support cancel out.
#
# Runs on its own, from the repository root on the box, with the game closed and nobody else using it:
#   bash mods/talronde-empire/tests/retest_harness/drive/deploy.sh              # the shipped mod at HEAD (method A), Mods folder backed up
#   bash mods/talronde-empire/tests/andar_harness/drive/foreclosure_drive.sh    # leaves the game running
#   bash mods/talronde-empire/tests/retest_harness/drive/stop.sh                # closes the game, restores Mods, deletes the TSODTL_RT_ saves
# Guards and settings are those of retest_harness/drive/common.sh: a game this harness did not start and a busy tuner port stop the run (exit 2);
# results go to $RT_STATE/results.tsv under the game id fc; the only save written and deleted is TSODTL_RT_FC (KEEP_SAVE=1 keeps it).
# Time, about 8 to 10 minutes: game start 3 to 4 (Steam, host, loading screen), about 70 tuner calls at 2 s each (GP_WAIT=1 plus the tuner), save and
# load 2, and about 10 s for every turn passed until the peace is accepted (0 to 12 turns).
#
# Items: fc-default, fc-marks, fc-andar-debtor (+5), fc-andar-ranged (+5), fc-andar-third (0), fc-debtor-andar (-5), fc-andar-defends (0),
#   fc-third-andar (0), fc-city (+5 against a City Center without a garrison: the City Center plot has not been read this way in a game before),
#   fc-move (a real MOVE_TO of Andar's unit: its mark moves with it, the debtor still attacks it at -5), fc-reload (same marks and abilities
#   after save and load), fc-debtor-turn (the debtor's unit keeps its mark through its own turn), fc-peace (no mark and no ability left), fc-errors.
. "$(dirname "$0")/../../retest_harness/drive/common.sh"
GAME_ID=fc
SAVE=TSODTL_RT_FC
GP_WAIT=${GP_WAIT:-1}

fc() { probe GameCore_Tuner andar_foreclosure_sides.lua "TSODTL_PROBE fcs" "$GP_WAIT" "$@" a=0 d=1 t=2; }
# fcsim: the combat preview, read where the player reads it (GameCore_Tuner has neither CombatTypes nor a district's component id)
fcsim() { probe InGame andar_foreclosure_sides.lua "TSODTL_PROBE fcs" "$GP_WAIT" sim "$@" a=0 d=1 t=2; }
# uval <role> <key>: the value of a test unit's row in OUT
uval() { grep -a -F " part=unit role=$1 " <<<"$OUT" | head -n 1 | grep -a -o " $2=[^ ]*" | head -n 1 | sed "s/^ $2=//"; }
# diffn <a> <b>: a - b, "none" when either reading is missing
diffn() { awk -v a="$1" -v b="$2" 'BEGIN { if (a == "" || b == "") print "none"; else printf "%g", a - b }'; }
# delta <attacker> <target|city> <role holding the ability> <bonus|penalty> [1 = ranged]: DA and DD = attacker and target strength with the
# ability minus without it; PREVIEW = the modifier lines of the attacker's preview with the ability on
delta() {
    local att=$1 def=$2 role=$3 name=$4 ranged=${5:-0} a0 d0 a1 d1 old
    DA=none DD=none PREVIEW=
    fcsim att="$att" def="$def" ranged="$ranged" >/dev/null
    a1=$(val sim aEff) d1=$(val sim dEff) PREVIEW=$(val sim aLines)
    [ -n "$a1" ] || { say "no simulation $att -> $def: $(val done why)"; return 1; }
    fc ab role="$role" name="$name" n=0 >/dev/null
    old=$(val ab old)
    fcsim att="$att" def="$def" ranged="$ranged" >/dev/null
    a0=$(val sim aEff) d0=$(val sim dEff)
    fc ab role="$role" name="$name" n="${old:-0}" >/dev/null
    DA=$(diffn "$a1" "$a0") DD=$(diffn "$d1" "$d0")
    say "sim $att -> $def: attacker $a1, target $d1; without the $name of $role: $a0, $d0; lines: $PREVIEW"
}
# strength <item> <wanted attacker difference> <delta arguments ...>
strength() {
    local item=$1 want=$2
    shift 2
    delta "$@"
    expect "$item" $([ "$DA" = "$want" ] && echo 1 || echo 0) "$1 -> $2: the $4 of $3 changes the attacker's strength by $DA (wanted $want); preview: ${PREVIEW:-none}"
}
stop_here() { res "$1" FAIL "$2"; summary; exit 1; }
# snapshot: the marks, lists, abilities and test units, for the comparison across the load
snapshot() { fc read >/dev/null; grep -E " part=(ledger|unit|city|marks|lists|abilities) " <<<"$OUT"; }

# ---------------------------------------------------------------- the game and the fight
start_game MAPSIZE_TINY LEADER_TSOD_TALRONDE_ANDAR LEADER_T_ROOSEVELT LEADER_VICTORIA || stop_here start "the game did not start"
fc world
good || stop_here start "$(val done why)"
grep -q "part=player id=0 leader=LEADER_TSOD_TALRONDE_ANDAR " <<<"$OUT" || stop_here start "seat 0 is not Andar (mod group without the mod)"
[ "$(count '[TsoDTL] Andar: script loaded' "$START")" -ge 1 ] || stop_here start "no 'Andar: script loaded' line: the mod is not deployed or not enabled"
res start PASS "seats and abilities present"

fc setup
good || stop_here setup "$(val done why)"
a2distance=$(val units a2distance)

fc loan >/dev/null
good || stop_here loan "$(val done why)"
fc war by=0 o=2
good || stop_here war "Andar could not declare war on the third nation"
fc war by=1 o=0
good || stop_here war "the debtor could not declare war on Andar"
nap 3
fc read
if [[ $(val ledger entries) != 1:default ]]; then
    res fc-default INFO "no default right after the declaration (ledger $(val ledger entries)): one turn start to let the scan find it"
    pass_turn true
    fc read
fi
[[ $(val ledger entries) == 1:default ]] || stop_here fc-default "the debtor's war did not open the recovery: ledger $(val ledger entries)"
res fc-default PASS "ledger $(val ledger entries), units with the bonus $(val abilities bonusUnits), with the penalty $(val abilities penaltyUnits)"

ok=1
for role in a1 a2 a3; do
    [ "$(uval $role bonus) $(uval $role penalty) $(uval $role creditor)" = "1 0 1" ] || ok=0
done
[ "$(uval d1 bonus) $(uval d1 penalty) $(uval d1 debtor)" = "0 1 1" ] || ok=0
[ "$(uval t1 bonus) $(uval t1 penalty) $(uval t1 debtor) $(uval t1 creditor)" = "0 0 0 0" ] || ok=0
[ "$(val city debtor)" = 1 ] || ok=0
expect fc-marks $ok "Andar units bonus/creditor mark $(uval a1 bonus)/$(uval a1 creditor), debtor unit penalty/debtor mark $(uval d1 penalty)/$(uval d1 debtor), third unit $(uval t1 bonus)/$(uval t1 penalty)/$(uval t1 debtor)/$(uval t1 creditor), City Center debtor mark $(val city debtor); marked: debtor $(val marks debtor), creditor $(val marks creditor)"

# ---------------------------------------------------------------- the four fights and their controls
strength fc-andar-debtor 5 a1 d1 a1 bonus
strength fc-andar-ranged 5 a3 d1 a3 bonus 1
strength fc-andar-third 0 a1 t1 a1 bonus
strength fc-debtor-andar -5 d1 a1 d1 penalty
delta d1 a1 a1 bonus
expect fc-andar-defends $([ "$DD" = 0 ] && [ "$DA" = 0 ] && echo 1 || echo 0) "debtor attacks Andar: Andar's own ability changes the defender by $DD (wanted 0, the +5 is for attacking), the attacker by $DA"
delta t1 a1 a1 bonus
third=$([ "$DA" = 0 ] && [ "$DD" = 0 ] && echo 1 || echo 0)
fc read >/dev/null
expect fc-third-andar $([ "$third" = 1 ] && [ "$(uval t1 penalty)" = 0 ] && echo 1 || echo 0) "third nation attacks Andar: difference attacker $DA, defender $DD, penalty on the third unit $(uval t1 penalty)"
delta a2 city a2 bonus
expect fc-city $([ "$DA" = 5 ] && echo 1 || echo 0) "Andar (distance $a2distance) against the debtor capital's City Center without a garrison: difference $DA (wanted 5); preview: ${PREVIEW:-none}"

# ---------------------------------------------------------------- Andar's unit moves by a real request: its mark goes with it
fc restore role=a1 >/dev/null
probe InGame andar_foreclosure_sides.lua "TSODTL_PROBE fcs" "${SETTLE:-3}" step role=a1 a=0 d=1 t=2
fx=$(val step fromx) fy=$(val step fromy) sx=$(val step x) sy=$(val step y)
moved=0
for i in 1 2 3 4 5; do
    fc read >/dev/null
    [ -n "$sx" ] && [ "$(uval a1 x),$(uval a1 y)" = "$sx,$sy" ] && { moved=1; break; }
    nap 2
done
newmark=$(uval a1 creditor)
fc plot x="${fx:-0}" y="${fy:-0}" >/dev/null
oldmark=$(val plot creditor)
delta d1 a1 d1 penalty
expect fc-move $([ "$moved" = 1 ] && [ "$newmark" = 1 ] && [ "$oldmark" = 0 ] && [ "$DA" = -5 ] && echo 1 || echo 0) "Andar unit ($fx,$fy) -> ($sx,$sy) reached=$moved, mark on the new plot $newmark, on the old plot $oldmark, the debtor attacks it at $DA"

# ---------------------------------------------------------------- save and load
before=$(snapshot)
if rt_save "$SAVE" && rt_load "$SAVE"; then
    after=$(snapshot)
    expect fc-reload $([ -n "$before" ] && [ "$before" = "$after" ] && echo 1 || echo 0) "marks, lists, abilities and test units after the load $([ "$before" = "$after" ] && echo 'are the same' || echo "differ: $(diff <(echo "$before") <(echo "$after") | tr '\n' ' ')")"
    delta a1 d1 a1 bonus
    up=$DA
    delta d1 a1 d1 penalty
    expect fc-reload-strength $([ "$up" = 5 ] && [ "$DA" = -5 ] && echo 1 || echo 0) "after the load: Andar attacks the debtor $up, the debtor attacks Andar $DA"
else
    res fc-reload FAIL "save or load did not work"
fi

# ---------------------------------------------------------------- the debtor's own turn: its unit keeps the mark of where it stands
fc read >/dev/null
from="$(uval d1 x),$(uval d1 y)"
if [ "$from" != "," ] && pass_turn true; then
    nap 3
    fc read >/dev/null
    to="$(uval d1 x),$(uval d1 y)"
    if [ "$to" = "," ]; then
        res fc-debtor-turn SKIP "the debtor's test unit did not survive its turn"
    else
        expect fc-debtor-turn $([ "$(uval d1 debtor)" = 1 ] && echo 1 || echo 0) "debtor unit $from -> $to on its own turn, mark at its plot $(uval d1 debtor)"
    fi
else
    res fc-debtor-turn SKIP "no debtor test unit or the turn did not end"
fi

# ---------------------------------------------------------------- peace
fc peace >/dev/null
turns=0
while [ "$(val peace atWar)" != false ] && [ "$turns" -lt 12 ]; do
    pass_turn true || break
    turns=$((turns + 1))
    fc peace >/dev/null
done
nap 3
fc read
if [ "$(val ledger war)" != false ]; then
    res fc-peace FAIL "no peace after $turns turns"
else
    left="$(val ledger count)/$(val marks debtor)/$(val marks creditor)/$(val lists debtorPlots)/$(val lists creditorPlots)/$(val lists foreclosed)/$(val abilities bonusUnits)/$(val abilities penaltyUnits)"
    expect fc-peace $([ "$left" = "0/none/none/nil/nil/nil/0/0" ] && echo 1 || echo 0) "after $turns turns: ledger/debtor marks/creditor marks/debtor list/creditor list/foreclosed/bonus units/penalty units = $left"
fi

errors=$(uierrors "$START" | head -n 5 | tr '\n' ';')
unread=$(count 'Andar: districts of player' "$START")
expect fc-errors $([ -z "$errors" ] && [ "$unread" = 0 ] && echo 1 || echo 0) "script errors: ${errors:-none}; district lists the script could not read: $unread"
cp "$LUALOG" "$RT_STATE/${GAME_ID}_Lua.log" 2>/dev/null
[ -n "$KEEP_SAVE" ] || rm -f "$SAVE_DIR/$SAVE.Civ6Save"
summary
say "the game is left running; stop.sh closes it and restores the Mods folder"
