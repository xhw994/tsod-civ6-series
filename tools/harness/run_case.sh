#!/bin/bash
# Unified cross-mod test case runner for the TSOD Civ6 series.
# Usage:
#   tools/harness/run_case.sh --list
#   tools/harness/run_case.sh <mod> --list
#   tools/harness/run_case.sh <mod> <case> [options...]
#
# Mods: cecil | silver | typhon | talronde | dream-city | sorin-giant-tree (full dir names also work)
# Built-in cases (all mods):
#   unit        run offline LuaJIT tests/run_tests.lua (when present)
#   dryrun      run offline harness dryruns (talronde / cecil)
#   smoke       live Civ6 smoke: start -> verify seat -> pass 1 turn -> optional reload/shot -> triage -> stop & restore Mods/
#   <script>    run a named mod driver case or path to a custom .sh script under the shared harness
#
# Smoke options:
#   --shot              capture one window-cropped screenshot (1024..1280) via tools/devbox_shot.sh
#   --reload            also verify save -> MainMenu -> load cycle
#   --turns N           advance N turns (default 1)
#   --autoplay N        run AutoplayManager for N turns (waits AUTOPLAY_SETTLE before IsActive check)
#   --also GUID         enable an extra mod/harness GUID via devbox_modgroup.py (repeatable)
#   --map SIZE          map size (default MAPSIZE_SMALL)
#   --leader LEADER     override slot 0 leader
#   --keep-open         do not close game or Steam on exit (still skips restore while running)
#   --keep-steam        close game and restore Mods/, but keep Steam running for another case
#   --skip-81-check     allow steam -shutdown without checking #81 (only for isolated manual runs)
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
HARNESS_NO_TMP_TRAP=1
. "$HERE/common.sh"

usage() {
    sed -n '2,23p' "$0"
}

resolve_mod() {
    case "$1" in
        cecil|cecil-empire)
            MOD_KEY=cecil; MOD_DIR=cecil-empire; MOD_FOLDER=TSODCecilEmpire
            MOD_PREFIX=TsoDCE; MOD_LEADER=LEADER_TSOD_GAWAIN_CECIL
            MOD_GUID=4883e185-c2d7-4031-aae3-b67e4e885a24 ;;
        silver|silver-empire)
            MOD_KEY=silver; MOD_DIR=silver-empire; MOD_FOLDER=TSODSilverEmpire
            MOD_PREFIX=TsoDSE; MOD_LEADER=LEADER_TSOD_BELSETIA_MORNINGSTAR
            MOD_GUID=ee886c1e-b449-4f75-8fd6-c130914b33d6 ;;
        typhon|typhon-empire)
            MOD_KEY=typhon; MOD_DIR=typhon-empire; MOD_FOLDER=TSODTyphonEmpire
            MOD_PREFIX=TsoDTE; MOD_LEADER=LEADER_TSOD_ROSETTA_AUGUSTUS
            MOD_GUID=1e55d0b1-f5d9-48d4-a9b4-32e488b7bf21 ;;
        talronde|talronde-empire)
            MOD_KEY=talronde; MOD_DIR=talronde-empire; MOD_FOLDER=TSODTalrondeEmpire
            MOD_PREFIX=TsoDTL; MOD_LEADER=LEADER_TSOD_TALRONDE_ANDAR
            MOD_GUID=b2076a79-a97c-4a10-9bf3-f3249ae961fd ;;
        dream|dream-city)
            MOD_KEY=dream-city; MOD_DIR=dream-city; MOD_FOLDER=DreamCity
            MOD_PREFIX=DreamCity; MOD_LEADER=LEADER_T_ROOSEVELT
            MOD_GUID=3b138c5a-bb00-42ce-9ae2-2186fbd5595b ;;
        sorin|sorin-giant-tree)
            MOD_KEY=sorin-giant-tree; MOD_DIR=sorin-giant-tree; MOD_FOLDER=TSODSorinGiantTree
            MOD_PREFIX=TSOD_SORIN; MOD_LEADER=LEADER_T_ROOSEVELT
            MOD_GUID=286fcfa0-3cbe-4b1b-a917-66e252b6e986 ;;
        *)
            echo "run_case: unknown mod '$1' (use --list)" >&2
            return 2 ;;
    esac
    MOD_PATH="$ROOT/mods/$MOD_DIR"
}

list_cases() {
    local m="${1:-}"
    if [ -z "$m" ]; then
        echo "Mods: cecil, silver, typhon, talronde, dream-city, sorin-giant-tree"
        echo "Common cases: unit, dryrun, smoke, <path/to/case.sh>"
        return 0
    fi
    resolve_mod "$m"
    echo "Cases for $MOD_DIR:"
    [ -f "$MOD_PATH/tests/run_tests.lua" ] && echo "  unit        luajit tests/run_tests.lua"
    case "$MOD_KEY" in
        cecil)
            echo "  dryrun      luajit tests/probes/gorgon_dryrun.lua"
            echo "  smoke       live game smoke (LEADER_TSOD_GAWAIN_CECIL)"
            echo "  gorgon      smoke with TSODCecilGorgonProbe enabled"
            ;;
        silver)
            echo "  smoke       live game smoke (LEADER_TSOD_BELSETIA_MORNINGSTAR)"
            ;;
        typhon)
            echo "  smoke       live game smoke (LEADER_TSOD_ROSETTA_AUGUSTUS)"
            echo "  congress    smoke with TSODTyphonCongressTest enabled"
            ;;
        talronde)
            echo "  dryrun      all *_dryrun.lua (or pass filter: dryrun retest)"
            echo "  smoke       live game smoke (LEADER_TSOD_TALRONDE_ANDAR)"
            echo "  g1|g2|g3|g4|g5|all   retest_harness live drivers"
            echo "  loan|foreclosure     andar_harness live deal drivers"
            echo "  recheck              enya_harness live recheck driver"
            ;;
        *)
            echo "  smoke       live game smoke (LEADER_T_ROOSEVELT)"
            ;;
    esac
}

[ $# -ge 1 ] || { usage; exit 2; }
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then usage; exit 0; fi
if [ "$1" = "--list" ]; then list_cases; exit 0; fi

MOD_ARG="$1"
shift
[ $# -ge 1 ] || { list_cases "$MOD_ARG"; exit 2; }
if [ "$1" = "--list" ]; then list_cases "$MOD_ARG"; exit 0; fi

CASE_ARG="$1"
shift

resolve_mod "$MOD_ARG"
GAME_ID="${MOD_KEY}-${CASE_ARG//\//_}"
RT_STATE="${RT_STATE:-$HOME/Workspace/acceptance-harness/$MOD_KEY}"
harness_init_state
RUNFROM=$(wc -l < "$RESULTS")

cleanup_run_case() {
    rm -rf "$TMP"
    if [ "${LIVE_STARTED:-0}" = 1 ] && [ "${KEEP_OPEN:-0}" != 1 ]; then
        stop_game || true
        rm -f "$SAVE_DIR"/TSOD_CASE_*.Civ6Save
        restore_mods
        if [ "${KEEP_STEAM:-0}" != 1 ]; then
            stop_steam || true
        fi
    fi
}
trap cleanup_run_case EXIT

run_unit() {
    if [ ! -f "$MOD_PATH/tests/run_tests.lua" ]; then
        res "unit" SKIP "no tests/run_tests.lua in $MOD_DIR"
        return 0
    fi
    local out rc=0
    out=$(cd "$MOD_PATH" && luajit tests/run_tests.lua "$@" 2>&1) || rc=$?
    echo "$out"
    local last
    last=$(tail -n 1 <<<"$out")
    expect "unit" $([ "$rc" -eq 0 ] && echo 1 || echo 0) "$last"
    return "$rc"
}

run_dryrun() {
    local filter="${1:-}" rc=0 ran=0 f out last
    if [ "$MOD_KEY" = cecil ]; then
        f="$MOD_PATH/tests/probes/gorgon_dryrun.lua"
        out=$(cd "$MOD_PATH" && luajit "$f" 2>&1) || rc=$?
        last=$(tail -n 1 <<<"$out")
        expect "gorgon_dryrun" $([ "$rc" -eq 0 ] && echo 1 || echo 0) "$last"
        return "$rc"
    fi
    for f in "$MOD_PATH"/tests/*_harness/dryrun/*_dryrun.lua; do
        [ -f "$f" ] || continue
        local rel="${f#"$MOD_PATH/"}"
        if [ -n "$filter" ] && [[ "$rel" != *"$filter"* ]]; then continue; fi
        ran=$((ran + 1))
        local frc=0
        out=$(cd "$MOD_PATH" && luajit "$rel" 2>&1) || frc=$?
        last=$(tail -n 1 <<<"$out")
        expect "$(basename "$f" .lua)" $([ "$frc" -eq 0 ] && echo 1 || echo 0) "$last"
        [ "$frc" -ne 0 ] && rc=1
    done
    if [ "$ran" -eq 0 ]; then
        res "dryrun" SKIP "no matching dryrun scripts in $MOD_DIR (filter='$filter')"
    fi
    return "$rc"
}

run_smoke() {
    local do_shot=0 do_reload=0 turns=1 autoplay_n=0 map_size="MAPSIZE_SMALL"
    local leader="$MOD_LEADER" leader2="LEADER_VICTORIA"
    local extra_guids=()
    KEEP_OPEN=0
    KEEP_STEAM=0

    while [ $# -gt 0 ]; do
        case "$1" in
            --shot) do_shot=1; shift ;;
            --reload) do_reload=1; shift ;;
            --turns) turns="$2"; shift 2 ;;
            --autoplay) autoplay_n="$2"; shift 2 ;;
            --also) extra_guids+=("$2"); shift 2 ;;
            --map) map_size="$2"; shift 2 ;;
            --leader) leader="$2"; shift 2 ;;
            --opponent) leader2="$2"; shift 2 ;;
            --keep-open) KEEP_OPEN=1; shift ;;
            --keep-steam) KEEP_STEAM=1; shift ;;
            --skip-81-check) STEAM_SHUTDOWN_SKIP_81=1; shift ;;
            *) echo "run_case smoke: unknown option '$1'" >&2; return 2 ;;
        esac
    done

    OOM_MARK=$(date '+%Y-%m-%d %H:%M:%S')
    guard
    mem_snapshot "before-start"
    [ -d "$CIV6_USER_DIR/Mods/$MOD_FOLDER" ] || {
        res "smoke-mod" FAIL "$CIV6_USER_DIR/Mods/$MOD_FOLDER not installed"
        return 1
    }

    backup_mod_dir "$MOD_FOLDER"
    if [ -f "$USERDIR/UserOptions.txt" ]; then
        sed -i 's/^TutorialLevel [-0-9]*/TutorialLevel -1/' "$USERDIR/UserOptions.txt"
    fi
    if [ -f "$USERDIR/Mods.sqlite" ]; then
        local mg_args=("$USERDIR/Mods.sqlite")
        if [ "${#extra_guids[@]}" -gt 0 ]; then
            mg_args+=(--also "${extra_guids[@]}")
        fi
        local mg_out g
        mg_out=$($MODGROUP "${mg_args[@]}") || { res "smoke-modgroup" FAIL "$mg_out"; restore_mods; return 1; }
        echo "$mg_out"
        for g in "${extra_guids[@]}"; do
            if [[ "$mg_out" == *"'${g,,}'"* ]]; then
                res "smoke-also" FAIL "extra mod $g is not registered: copy it into Mods/ and start the game once"
                restore_mods
                summary
                return 1
            fi
        done
    fi

    LIVE_STARTED=1
    if ! start_game "$map_size" "$leader" "$leader2"; then
        abort_if_oom "$OOM_MARK"
        res "smoke-start" FAIL "game failed to start for $leader"
        return 1
    fi
    mem_snapshot "in-game"
    local seat0
    seat0=$($TUNER run GameCore_Tuner -e 'print("SEAT0=" .. tostring(PlayerConfigurations[0]:GetLeaderTypeName()))' --timeout 30 2>/dev/null \
        | sed -n 's/.*SEAT0=\([^[:space:]]*\).*/\1/p' | tail -n 1)
    expect "smoke-seat" $([ "$seat0" = "$leader" ] && echo 1 || echo 0) "slot 0=$seat0 (wanted $leader)"

    local t0 t1 i
    t0=$(turn_now)
    for i in $(seq 1 "$turns"); do
        pass_turn true || { abort_if_oom "$OOM_MARK"; res "smoke-turn" FAIL "pass_turn failed at step $i (turn $t0)"; return 1; }
    done
    t1=$(turn_now)
    expect "smoke-turn" $([ -n "$t1" ] && [ "$t1" -ge $((t0 + turns)) ] && echo 1 || echo 0) "turn $t0 -> $t1"

    if [ "$autoplay_n" -gt 0 ]; then
        if autoplay_turns "$autoplay_n"; then
            res "smoke-autoplay" PASS "autoplayed $autoplay_n turn(s) to turn ${TURN:-?}"
        else
            abort_if_oom "$OOM_MARK"
            res "smoke-autoplay" FAIL "autoplay did not finish $autoplay_n turn(s)"
        fi
    fi

    if [ "$do_reload" = 1 ]; then
        local sname="TSOD_CASE_${MOD_KEY}_SMOKE"
        if rt_save "$sname" && rt_load "$sname"; then
            res "smoke-reload" PASS "saved and reloaded $sname (turn $(turn_now))"
        else
            abort_if_oom "$OOM_MARK"
            res "smoke-reload" FAIL "save/load failed for $sname"
        fi
        rm -f "$SAVE_DIR/$sname.Civ6Save"
    fi

    if [ "$do_shot" = 1 ]; then
        local spath="$RT_STATE/shots/${GAME_ID}.png"
        if shot "$spath"; then
            res "smoke-shot" PASS "captured $spath"
        else
            res "smoke-shot" FAIL "devbox_shot.sh failed for $spath"
        fi
    fi

    local errs
    errs=$(uierrors "$START" | head -n 5 || true)
    expect "smoke-errors" $([ -z "$errs" ] && echo 1 || echo 0) "${errs:-0 matching Lua errors}"

    if [ "$KEEP_OPEN" != 1 ]; then
        stop_game
        LIVE_STARTED=0
        rm -f "$SAVE_DIR"/TSOD_CASE_*.Civ6Save
        restore_mods
        if [ "$KEEP_STEAM" != 1 ]; then
            stop_steam || true
        fi
        mem_snapshot "after-stop"
    fi

    triage_logs "$MOD_PREFIX" || true
    summary
}

case "$CASE_ARG" in
    unit)
        run_unit "$@"
        ;;
    dryrun)
        run_dryrun "$@"
        ;;
    smoke)
        run_smoke "$@"
        ;;
    gorgon)
        [ "$MOD_KEY" = cecil ] || { echo "gorgon case is only for cecil" >&2; exit 2; }
        run_smoke --also f205baa8-94a1-4bb2-b4ca-8523f68b2428 "$@"
        ;;
    congress)
        [ "$MOD_KEY" = typhon ] || { echo "congress case is only for typhon" >&2; exit 2; }
        run_smoke --also 8c810569-c6bb-45dc-bf4f-296699a9998b "$@"
        ;;
    g1|g2|g3|g4|g5|all)
        [ "$MOD_KEY" = talronde ] || { echo "$CASE_ARG case is only for talronde" >&2; exit 2; }
        if [ "$CASE_ARG" = all ]; then
            bash "$MOD_PATH/tests/retest_harness/drive/run_all.sh" "$@"
        else
            bash "$MOD_PATH/tests/retest_harness/drive/run_all.sh" "$CASE_ARG" "$@"
        fi
        ;;
    loan)
        [ "$MOD_KEY" = talronde ] || { echo "loan case is only for talronde" >&2; exit 2; }
        bash "$MOD_PATH/tests/andar_harness/drive/loan_drive.sh" "$@"
        ;;
    foreclosure)
        [ "$MOD_KEY" = talronde ] || { echo "foreclosure case is only for talronde" >&2; exit 2; }
        bash "$MOD_PATH/tests/andar_harness/drive/foreclosure_drive.sh" "$@"
        ;;
    recheck)
        [ "$MOD_KEY" = talronde ] || { echo "recheck case is only for talronde" >&2; exit 2; }
        bash "$MOD_PATH/tests/enya_harness/drive/recheck_drive.sh" "$@"
        ;;
    *)
        if [ -f "$CASE_ARG" ]; then
            bash "$CASE_ARG" "$@"
        elif [ -f "$MOD_PATH/tests/$CASE_ARG" ]; then
            bash "$MOD_PATH/tests/$CASE_ARG" "$@"
        else
            echo "run_case: unknown case '$CASE_ARG' for $MOD_DIR (use: $0 $MOD_KEY --list)" >&2
            exit 2
        fi
        ;;
esac
