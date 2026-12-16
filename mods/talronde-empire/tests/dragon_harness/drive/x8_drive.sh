#!/bin/bash
# X8 driver (form-switch inheritance, T35). Fresh game with the harness (../RUN.txt, section X8). Phases:
#   bash .../x8_drive.sh world     picks the plots (x8_world.lua)
#   bash .../x8_drive.sh a         route A, change of unit type: dragon type -> envoy type -> dragon type, and the same with the XP/promotion stash
#   bash .../x8_drive.sh b         route B, one unit with mutually exclusive abilities; DECLARES WAR on the opponent (run t33_drive.sh first if the peace half is wanted)
#   bash .../x8_drive.sh all       world, a, b
# The rows of the whole run stay in $ALL (printed at the end); the full text is in Lua.log.
. "$(dirname "$0")/common.sh"
PHASE=${1:-all}
mark

world() {
    echo "=== world"
    run GameCore_Tuner x8_world.lua 60 >/dev/null || { echo "x8_world failed"; exit 1; }
    sleep 1; rows "TSODTL_PROBE x8 part=" | tee -a "$ALL"; mark
    [ "$(seen 'part=world ok=true')" -ge 1 ] || { echo "world not ready: need two majors with capitals and one border pair (see rows above)"; exit 1; }
}

route_a() {
    echo "=== route A: swap of unit type"
    prop TSODTL_X8_ROUTE '"A"'; prop TSODTL_X8_DMG 40; prop TSODTL_X8_MOVES 1; prop TSODTL_X8_STASH 0
    gp x8_unit.lua make
    ui x8_ui.lua snap
    if grep -q "what=promo_result form=none" "$ALL"; then
        echo "--- Gameplay SetPromotion gave no promotion: the UI PROMOTE command instead"
        ui x8_ui.lua promote
        ui x8_ui.lua snap
    fi
    prop TSODTL_X8_TARGET '"ENVOY"'
    gp x8_unit.lua swap
    ui x8_ui.lua snap
    prop TSODTL_X8_TARGET '"DRAGON"'
    gp x8_unit.lua swap
    ui x8_ui.lua snap
    gp x8_unit.lua kill
    echo "--- the same with XP and promotion carried in unit properties across the envoy leg"
    gp x8_unit.lua make
    prop TSODTL_X8_STASH 1
    prop TSODTL_X8_TARGET '"ENVOY"'
    gp x8_unit.lua swap
    prop TSODTL_X8_TARGET '"DRAGON"'
    gp x8_unit.lua swap
    ui x8_ui.lua snap
    prop TSODTL_X8_STASH 0
    gp x8_unit.lua kill
}

route_b() {
    echo "=== route B: one unit, mutually exclusive abilities (DECLARES WAR)"
    prop TSODTL_X8_ROUTE '"B"'; prop TSODTL_X8_DMG 40; prop TSODTL_X8_MOVES 1
    gp x8_unit.lua make
    ui x8_ui.lua snap
    gp x8_unit.lua war
    ui x8_ui.lua targets
    prop TSODTL_X8_TARGET '"ENVOY"'
    gp x8_unit.lua form
    ui x8_ui.lua snap
    ui x8_ui.lua targets
    ui x8_ui.lua attack
    sleep 3
    ui x8_ui.lua targets
    prop TSODTL_X8_TARGET '"DRAGON"'
    gp x8_unit.lua form
    ui x8_ui.lua targets
    ui x8_ui.lua attack
    sleep 3
    ui x8_ui.lua targets
    gp x8_unit.lua kill
}

case "$PHASE" in
    world) world ;;
    a) route_a ;;
    b) route_b ;;
    all) world; route_a; route_b ;;
    *) echo "phase: world | a | b | all"; exit 1 ;;
esac

echo "--- X8 inheritance table (true = inherited; attacks and idNew are information)"
printf '%-24s %-6s %-6s %-6s %-6s %-6s %-9s %-9s %-6s\n' label dmg moves xp promo props attacksOld attacksNew idNew
grep "part=cmp" "$ALL" | while read -r row; do
    f() { printf '%s' "$row" | field "$1"; }
    printf '%-24s %-6s %-6s %-6s %-6s %-6s %-9s %-9s %-6s\n' "$(f label)" "$(f dmgOk)" "$(f movesOk)" "$(f xpOk)" "$(f promoOk)" "$(f propsOk)" "$(f attacksOld)" "$(f attacksNew)" "$(f idNew)"
done
if grep "part=cmp" "$ALL" | grep -E "label=swap_(ENVOY|DRAGON) " | grep -qE "(dmg|moves|xp|promo|props)Ok=false"; then
    echo "verdict route A: NOT everything is inherited; read the false columns, then the route B rows, and put the two routes side by side"
elif [ "$(grep -c 'part=cmp' "$ALL")" -gt 0 ]; then
    echo "verdict route A: damage, moves, XP, promotions and FORM_* are inherited (attacks left has no setter, see the attacks columns)"
fi
echo "ui errors:"; uierrors || echo none
echo "all rows: $ALL"
