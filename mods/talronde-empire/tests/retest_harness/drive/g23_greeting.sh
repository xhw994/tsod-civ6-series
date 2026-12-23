#!/bin/bash
# G2 and G3, the greetings that need another human seat: AI Andar / Heragor / Enya against a human Rosetta or Belsetia, turn 1 only.
#   bash g23_greeting.sh Rosetta     pairs Andar and Enya, control Heragor
#   bash g23_greeting.sh Belsetia    pair Andar, controls Heragor and Enya
. "$(dirname "$0")/common.sh"
case $1 in
    Rosetta)
        GAME_ID=g2 HUMAN=LEADER_TSOD_ROSETTA_AUGUSTUS
        TAGS=(LOC_TSOD_TALRONDE_GREETING_ANDAR_ROSETTA none LOC_TSOD_TALRONDE_GREETING_ENYA_ROSETTA)
        ITEMS=(greet-andar-rosetta greet-control-heragor-rosetta greet-enya-rosetta) ;;
    Belsetia)
        GAME_ID=g3 HUMAN=LEADER_TSOD_BELSETIA_MORNINGSTAR
        TAGS=(LOC_TSOD_TALRONDE_GREETING_ANDAR_BELSETIA none none)
        ITEMS=(greet-andar-belsetia greet-control-heragor-belsetia greet-control-enya-belsetia) ;;
    *) echo "usage: g23_greeting.sh Rosetta|Belsetia"; exit 1 ;;
esac
open_game MAPSIZE_TINY $HUMAN LEADER_TSOD_TALRONDE_ANDAR LEADER_TSOD_TALRONDE_HERAGOR LEADER_TSOD_TALRONDE_ENYA
greeting_ready "$START" greet-ready
for i in 0 1 2; do greet $((i + 1)) "${TAGS[$i]}" "${ITEMS[$i]}"; done
errs=$(uierrors "$START" | head -n 5 | tr '\n' ';')
expect errors $([ -z "$errs" ] && echo 1 || echo 0) "script errors: ${errs:-none}"
cp "$LUALOG" "$RT_STATE/${GAME_ID}_Lua.log" 2>/dev/null
summary
