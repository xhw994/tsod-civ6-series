#!/bin/bash
# X10 / P7: apostle conversion ("Heathen Conversion") and the Discipline policy card against each faction candidate (T37).
# Fresh game with at least three major players (RUN.txt, section X10); builds the groups itself when rite_x9_setup.lua has not run in this game.
#   bash .../x10_drive.sh
# Steps: prepare (unlock the card, build one apostle next to each group unit, read the preview before) -> equip Discipline in the UI -> read the preview after
#        -> request the conversion in the UI -> read what changed hands. Prints one summary line per group.
. "$(dirname "$0")/common.sh"
OUT=$(mktemp)
log() { rows "TSODTL_PROBE rx10" | tee -a "$OUT"; }
have=$($TUNER run GameCore_Tuner -e 'print("TSODTL_GROUPS " .. tostring(Game:GetProperty("TSODTL_RITE_GROUPS")))' --timeout 30 2>/dev/null | grep -o "TSODTL_GROUPS .*" | tail -n 1)
case "$have" in
    "TSODTL_GROUPS nil"|"TSODTL_GROUPS "|"") echo "no groups in this game: running rite_x9_setup.lua first"
        mark; run GameCore_Tuner rite_x9_setup.lua 90 >/dev/null || { echo "rite_x9_setup failed"; exit 1; }
        sleep "$GP_WAIT"; rows "TSODTL_PROBE rx9 part=group"; rows "TSODTL_PROBE rx9 part=setup" ;;
esac
echo "--- 1 prepare: civic and card, apostles, preview before"
gp_step rite_x10_gp.lua TSODTL_RITE_X10_CMD prepare 90; log
echo "--- 2 equip POLICY_DISCIPLINE (UI)"
prop TSODTL_RITE_X10_CMD '"policy"'
mark; run InGame rite_x10_ui.lua 30 >/dev/null; sleep "$SETTLE"; rows "TSODTL_PROBE rx10ui" | tee -a "$OUT"
sleep "${POLICY_WAIT:-3}"
echo "--- 3 preview after the card"
gp_step rite_x10_gp.lua TSODTL_RITE_X10_CMD sim 60; log
echo "--- 4 conversion request (UI)"
prop TSODTL_RITE_X10_CMD '"convert"'
mark; run InGame rite_x10_ui.lua 30 >/dev/null; sleep "$SETTLE"; rows "TSODTL_PROBE rx10ui" | tee -a "$OUT"
sleep "${CONVERT_WAIT:-5}"
echo "--- events the conversion raised (listeners of prepare)"; rows "TSODTL_PROBE rx10 part=ev" | tee -a "$OUT"
echo "--- 5 result"
gp_step rite_x10_gp.lua TSODTL_RITE_X10_CMD result 60; log
echo "--- summary per group (dAttEff 5 = the card reaches the faction, netAfter = attacker minus defender strength with the card, converted=true = the unit changed hands, canStart = the operation was available)"
printf '%-6s %-9s %-9s %-9s %-10s %-10s\n' group dAttEff netAfter canStart converted ownerAfter
for g in $(grep -o "part=delta group=[A-Z]*" "$OUT" | sed 's/.*group=//' | sort -u); do
    d=$(grep "part=delta group=$g " "$OUT" | tail -n 1)
    c=$(grep "part=convert group=$g " "$OUT" | tail -n 1)
    r=$(grep "part=result group=$g " "$OUT" | tail -n 1)
    printf '%-6s %-9s %-9s %-9s %-10s %-10s\n' "$g" "$(printf '%s' "$d" | field dAttEff)" "$(printf '%s' "$d" | field netAfter)" "$(printf '%s' "$c" | field canStart)" \
        "$(printf '%s' "$r" | field converted)" "$(printf '%s' "$r" | field ownerAfter)"
done
echo "ui errors:"; uierrors || echo none
