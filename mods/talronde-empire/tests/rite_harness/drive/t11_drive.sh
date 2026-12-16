#!/bin/bash
# T11 wave pacing and army size (#74): D dragons against the waves and the Boss, RUNS times, win rate against balance-analysis.
# Fresh game with two major players and the capitals founded (RUN.txt, section T11).
#   bash .../t11_drive.sh                                  MODE=model: strengths read from the engine, the encounter played in Lua; seconds
#   MODE=engine bash .../t11_drive.sh                      real engine attacks, DRAGONS (default "6"), RUNS (default 20) runs each; about 10 s per attack, 5 to 13 min per run
#   RUNS=3 DRAGONS="5 6" MODE=engine bash .../t11_drive.sh   a short engine check (sizes separated by spaces for the engine mode, commas for the model)
# Other parameters: STIM=boss|start|none, ATTACK_POLLS (default 10) polls of 2 s per attack, RETRIES (default 2) repeated requests when an attack is not applied, MAX_ATTACKS (default 400) attacks per run before the run is dropped.
. "$(dirname "$0")/common.sh"
MODE=${MODE:-model}
RUNS=${RUNS:-20}
STIM=${STIM:-boss}
prop TSODTL_RITE_T11_RUNS "$RUNS"
prop TSODTL_RITE_T11_STIM "\"$STIM\""
if [ "$MODE" = "model" ]; then
    D=${DRAGONS:-4,5,6,7,8}
    prop TSODTL_RITE_T11_DRAGONS "\"${D// /,}\""
    mark
    run GameCore_Tuner rite_t11_model.lua 180 >/dev/null || { echo "rite_t11_model failed"; exit 1; }
    sleep "$GP_WAIT"
    rows "TSODTL_PROBE rt11 part=params"
    echo "--- strengths read from the engine (eff = COMBAT_STRENGTH + STRENGTH_MODIFIER at full HP; expected for the ancient era)"
    rows "TSODTL_PROBE rt11 part=cs"
    rows "TSODTL_PROBE rt11 part=duel"
    echo "--- $RUNS runs per army size (target = win probability of balance-analysis, 120 trials; inBand = within two standard errors)"
    printf '%-8s %-5s %-5s %-8s %-8s %-8s %-8s %-8s %-8s %-6s\n' dragons runs wins winRate target medTurns tgtMed meanLost tgtLost inBand
    rows "TSODTL_PROBE rt11 part=result" | while read -r row; do
        f() { printf '%s' "$row" | field "$1"; }
        printf '%-8s %-5s %-5s %-8s %-8s %-8s %-8s %-8s %-8s %-6s\n' "$(f dragons)" "$(f runs)" "$(f wins)" "$(f winRate)" "$(f target)" "$(f medianTurns)" "$(f targetMedian)" "$(f meanLost)" "$(f targetLost)" "$(f inBand)"
    done
    rows "TSODTL_PROBE rt11 part=verdict"
    rows "TSODTL_PROBE rt11 part=done"
    echo "ui errors:"; uierrors || echo none
    exit 0
fi

# engine mode: gp start -> loop { gp next -> ui attack -> gp resolve until done } -> gp report
POLLS=${ATTACK_POLLS:-10}
MAX_ATTACKS=${MAX_ATTACKS:-400}
t11() { gp_step rite_t11_step.lua TSODTL_RITE_T11_CMD "$1" "${2:-60}"; rows "TSODTL_PROBE rt11 "; }
for d in ${DRAGONS:-6}; do
    d=${d//,/ }
    for d1 in $d; do
        prop TSODTL_RITE_T11_D "$d1"
        for run_no in $(seq 1 "$RUNS"); do
            t0=$SECONDS
            out=$(t11 start)
            echo "$out"
            case "$out" in *"part=start ok=true"*) ;; *) echo "start failed, giving up on this size"; break ;; esac
            attacks=0
            while [ "$attacks" -lt "$MAX_ATTACKS" ]; do
                out=$(t11 next)
                echo "$out" | grep -E "part=(plan|order|run) " | sed 's/^/  /'
                case "$out" in *"part=order done=true"*) break ;; *"part=order err="*) t11 abort >/dev/null; echo "order failed: run dropped"; break ;; esac
                attacks=$((attacks + 1))
                sleep "$SETTLE"
                # the engine sometimes ignores a request (the attacker keeps its moves): the request is sent again, up to RETRIES more times
                for try in $(seq 0 "${RETRIES:-2}"); do
                    [ "$try" -gt 0 ] && echo "  attack request not applied, sending it again ($try)"
                    mark; run InGame rite_t11_attack.lua 30 >/dev/null; sleep 1
                    rows "TSODTL_PROBE rt11ui" | sed 's/^/  /'
                    settled=
                    for _ in $(seq 1 "$POLLS"); do
                        sleep "${ATTACK_WAIT:-2}"
                        res=$(t11 resolve)
                        case "$res" in *"part=attack pending=true"*) continue ;; esac
                        echo "$res" | sed 's/^/  /'
                        settled=1
                        break
                    done
                    [ -n "$settled" ] && break
                done
            done
            [ "$attacks" -ge "$MAX_ATTACKS" ] && { echo "run dropped after $MAX_ATTACKS attacks"; t11 abort >/dev/null; }
            echo "run $run_no of $RUNS ($d1 dragons): $((SECONDS - t0)) s, $attacks attacks"
        done
    done
done
echo "--- report (target = balance-analysis win probability; pass = winRate >= 0.9 for 6 dragons)"
t11 report
echo "total wall time: ${SECONDS} s"
echo "ui errors:"; uierrors || echo none
