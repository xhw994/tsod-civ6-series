#!/bin/bash
# The whole retest: deploy, G1 to G4, stop. A step that fails is recorded and the next one runs; exit status 2 of a step (the game is not ours
# or the tuner port is taken) ends the run without touching the game. DEPLOY=0 skips deploy.sh, KEEP=1 skips stop.sh.
#   bash run_all.sh [g1 g2 g3 g4 g5]      without arguments g1 to g4
# g5 (drive/g5_dod.sh, the remaining DoD items) runs when named, or after the others with G5=1; G5_GAMES="a b c" picks its games (default all).
HERE=$(cd "$(dirname "$0")" && pwd)
export RT_STATE=${RT_STATE:-"$HOME/Workspace/acceptance-talronde-retest"}
mkdir -p "$RT_STATE"
touch "$RT_STATE/results.tsv"
from=$(wc -l < "$RT_STATE/results.tsv")
games=("$@")
[ ${#games[@]} -gt 0 ] || games=(g1 g2 g3 g4)
[ "${G5:-0}" = 1 ] && [[ " ${games[*]} " != *" g5 "* ]] && games+=(g5)

step() {
    echo "==== $* ($(date +%H:%M:%S))"
    bash "$HERE/$1" "${@:2}"
    local rc=$?
    [ $rc = 2 ] && { echo "run stopped: see the STOP line above"; exit 2; }
    return $rc
}

if [ "${DEPLOY:-1}" = 1 ]; then step deploy.sh || { echo "deploy failed, no game run"; exit 1; }; fi
for g in "${games[@]}"; do
    case $g in
        g1) step g1_ai.sh ;;
        g2) step g23_greeting.sh Rosetta ;;
        g3) step g23_greeting.sh Belsetia ;;
        g4) step g4_human.sh ;;
        g5) step g5_dod.sh $G5_GAMES ;;
        *) echo "unknown game $g" ;;
    esac
done
[ -n "$KEEP" ] || step stop.sh

echo "==== all results of this run"
tail -n +$((from + 1)) "$RT_STATE/results.tsv" | awk -F'\t' '{ n[$4]++; print $2 "\t" $4 "\t" $3 "\t" $5 } END { printf "PASS %d  FAIL %d  INFO %d  SKIP %d\n", n["PASS"], n["FAIL"], n["INFO"], n["SKIP"] }'
echo "files in $RT_STATE: results.tsv, g1_segments.log, g1..g4_Lua.log (g5a..g5c_Lua.log with g5), shots/"
