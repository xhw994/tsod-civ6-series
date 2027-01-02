#!/bin/bash
# Cross-mod shared test harness library for the TSOD Civ6 series; sourced, not executed.
# Provides game start/stop, tuner calls (--wait 30 for 10 fps), save/load, turn advance,
# autoplay with settle delay, window-cropped screenshots, log triage/summary, and Mods/ restore.

[ -f "$HOME/.civ6env" ] && . "$HOME/.civ6env"
export DISPLAY=${DISPLAY:-:0}
export XAUTHORITY=${XAUTHORITY:-/run/user/1000/gdm/Xauthority}
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/1000}
export DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/1000/bus}

HARNESS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
HARNESS_PROBES="$HARNESS_DIR/probes"
ROOT=${ROOT:-$(cd "$HARNESS_DIR/../.." && pwd)}

harness_resolve_suite() {
    local cand
    for cand in "${CIV6_MODDING:-}" "$ROOT/vendor/civ6-modding-suite" \
        "$HOME/Workspace/tsod-civ6-series/vendor/civ6-modding-suite" \
        "$HOME/Workspace/civ6-modding-suite-harness" \
        "$HOME/Workspace/Civ6 modding/civ6-modding-suite"; do
        if [ -n "$cand" ] && [ -f "$cand/scripts/check/tuner_client.py" ]; then
            echo "$cand"
            return 0
        fi
    done
    echo "$ROOT/vendor/civ6-modding-suite"
}

harness_resolve_test_summary() {
    local cand
    for cand in "$SUITE_DIR/scripts/check/test_summary.py" \
        "$HOME/Workspace/civ6-modding-suite-harness/scripts/check/test_summary.py"; do
        if [ -f "$cand" ]; then
            echo "$cand"
            return 0
        fi
    done
    return 1
}

SUITE_DIR=${SUITE_DIR:-$(harness_resolve_suite)}
TUNER_WAIT=${TUNER_WAIT:-30}
# At 10 fps the tuner port briefly stops listening between calls; --wait 30 avoids silent drops.
TUNER=${TUNER:-"python3 $SUITE_DIR/scripts/check/tuner_client.py --wait $TUNER_WAIT"}
DEVBOX_START=${DEVBOX_START:-"bash $ROOT/tools/devbox_start.sh"}
DEVBOX_SHOT=${DEVBOX_SHOT:-"bash $ROOT/tools/devbox_shot.sh"}
MODGROUP=${MODGROUP:-"python3 $ROOT/tools/devbox_modgroup.py"}
STEAM_BIN=${STEAM_BIN:-/usr/games/steam}
STEAM_ACCOUNT=${STEAM_ACCOUNT:-renkomei}
STEAM_WAIT=${STEAM_WAIT:-90}
STEAM_SETTLE=${STEAM_SETTLE:-8}
STEAM_STOP_WAIT=${STEAM_STOP_WAIT:-60}
WINDOW_ISSUE=${WINDOW_ISSUE:-81}
WINDOW_REPO=${WINDOW_REPO:-xhw994/tsod-civ6-series}
OOM_MARK=${OOM_MARK:-$(date '+%Y-%m-%d %H:%M:%S')}

LUALOG=${LUALOG:-"${CIV6_LOGS_DIR:-}/Lua.log"}
SAVE_DIR=${SAVE_DIR:-"${CIV6_USER_DIR:-}/Saves/Single"}
USERDIR=${USERDIR:-"${CIV6_PFX:-}/AppData/Local/Firaxis Games/Sid Meier's Civilization VI"}

PROBES=${PROBES:-"$HARNESS_PROBES"}
HARNESS_ENDTURN_LUA=${HARNESS_ENDTURN_LUA:-"$HARNESS_PROBES/endturn.lua"}
HARNESS_POPUPS_LUA=${HARNESS_POPUPS_LUA:-"$HARNESS_PROBES/popups.lua"}
HARNESS_SAVE_LUA=${HARNESS_SAVE_LUA:-"$HARNESS_PROBES/save.lua"}
HARNESS_LOAD_LUA=${HARNESS_LOAD_LUA:-"$HARNESS_PROBES/load.lua"}
HARNESS_CAPITALS_LUA=${HARNESS_CAPITALS_LUA:-"$HARNESS_PROBES/found_capitals.lua"}
HARNESS_AUTOPLAY_LUA=${HARNESS_AUTOPLAY_LUA:-"$HARNESS_PROBES/autoplay.lua"}

GAME_SPEED=${GAME_SPEED:-GAMESPEED_ONLINE}
MAP_SCRIPT=${MAP_SCRIPT:-Pangaea.lua}
GAME_ID=${GAME_ID:-manual}
SETTLE=${SETTLE:-3}
GP_WAIT=${GP_WAIT:-1}
PASS_WAIT=${PASS_WAIT:-6}
AUTOPLAY_SETTLE=${AUTOPLAY_SETTLE:-4}
AUTOPLAY_POLL=${AUTOPLAY_POLL:-10}
ERR_REGEX=${ERR_REGEX:-'(runtime error|attempt to|error:|\[ERROR\]).*(TSOD|TsoD)|(TSOD|TsoD).*(runtime error|attempt to|failed)'}

LOGSTART=${LOGSTART:-0}
# Never reuse an inherited TMP (Git Bash sets it): it is removed on exit.
TMP=$(mktemp -d)
if [ -z "${HARNESS_NO_TMP_TRAP:-}" ]; then
    trap 'rm -rf "$TMP"' EXIT
fi

nap() { [ -n "${RT_DRY:-}" ] || sleep "$1"; }
say() { echo "[$GAME_ID] $*"; }

harness_init_state() {
    RT_STATE=${RT_STATE:-"$HOME/Workspace/acceptance-harness"}
    RESULTS=${RESULTS:-"$RT_STATE/results.tsv"}
    mkdir -p "$RT_STATE/shots"
    touch "$RESULTS"
    RUNFROM=${RUNFROM:-$(wc -l < "$RESULTS")}
}

# ---------------------------------------------------------------- results
# res <item> <PASS|FAIL|INFO|SKIP> <text>
res() {
    [ -n "${RESULTS:-}" ] || harness_init_state
    printf '%s\t%s\t%s\t%s\t%s\n' "$(date +%H:%M:%S)" "$GAME_ID" "$1" "$2" "$3" >> "$RESULTS"
    say "$2 $1: $3"
}

# expect <item> <1 = pass> <text>
expect() { if [ "$2" = 1 ]; then res "$1" PASS "$3"; else res "$1" FAIL "$3"; fi; }

summary() {
    [ -n "${RESULTS:-}" ] || harness_init_state
    echo "---- $GAME_ID results (all of $RESULTS)"
    tail -n +$((${RUNFROM:-0} + 1)) "$RESULTS" \
        | awk -F'\t' '{ n[$4]++; print $4 "\t" $3 "\t" $5 } END { printf "PASS %d  FAIL %d  INFO %d  SKIP %d\n", n["PASS"], n["FAIL"], n["INFO"], n["SKIP"] }'
}

# triage_logs [mod_filter] [extra test_summary args...]: compact verdict via test_summary.py or log_triage.py
triage_logs() {
    local mod_filter="${1:-}"
    [ $# -gt 0 ] && shift
    local logs_dir
    logs_dir=$(dirname "$LUALOG")
    local ts_py
    if ts_py=$(harness_resolve_test_summary); then
        local args=(--logs "$logs_dir")
        if [ -n "${RESULTS:-}" ] && [ -f "$RESULTS" ]; then
            args+=(--results "$RESULTS" --from-line "${RUNFROM:-0}")
        fi
        [ -n "$mod_filter" ] && args+=(--mod "$mod_filter")
        python3 "$ts_py" "${args[@]}" "$@"
        return $?
    fi
    if [ -f "$SUITE_DIR/scripts/check/log_triage.py" ]; then
        local args=(--logs "$logs_dir")
        [ -n "$mod_filter" ] && args+=(--mod "$mod_filter")
        python3 "$SUITE_DIR/scripts/check/log_triage.py" "${args[@]}"
        return $?
    fi
    echo "triage_logs: neither test_summary.py nor log_triage.py found under $SUITE_DIR" >&2
    return 2
}

# ---------------------------------------------------------------- Lua.log
loglines() { local n; n=$(wc -l < "$LUALOG" 2>/dev/null); echo "${n:-0}"; }
mark() { LOGSTART=$(loglines); LOGMARK=$LOGSTART; }

# rows <fixed string> [from line]: matching lines without engine prefixes
rows() {
    local from="${2:-${LOGMARK:-${LOGSTART:-0}}}"
    tail -n +$((from + 1)) "$LUALOG" 2>/dev/null | grep -a -F -- "$1" | tr -d '\r' \
        | sed -e 's/.*\(TSODTL_PROBE \)/\1/' -e 's/.*\(\[TsoDTL\]\)/\1/' -e 's/.*\(TSOD_HARNESS \)/\1/'
}

count() {
    local n
    n=$(rows "$1" "${2:-}" | grep -c . || true)
    echo "${n:-0}"
}

field() { grep -o " $1=[^ ]*" | sed "s/^ $1=//"; }

uierrors() {
    local from="${1:-${ERRSTART:-${LOGMARK:-${LOGSTART:-0}}}}"
    tail -n +$((from + 1)) "$LUALOG" 2>/dev/null | grep -iE "$ERR_REGEX"
}

# ---------------------------------------------------------------- game process, Steam lifecycle & OOM guard
game_pid() { ps -eo pid,comm | awk '/CivilizationVI/ { print $1; exit }'; }
steam_main_pid() { ps -eo pid,comm | awk '$2 == "steam" { print $1; exit }'; }
steam_pids() { ps -eo pid,comm | awk '$2 == "steam" || $2 == "steamwebhelper" { print $1 }'; }
own_game() {
    local p
    p=$(game_pid)
    [ -n "$p" ] && [ -n "${RT_STATE:-}" ] && [ "$p" = "$(cat "$RT_STATE/owner" 2>/dev/null)" ]
}

tuner_client_busy() {
    ps -eo comm,args | awk '$1 ~ /^python/ && /(tuner_client|live_game)\.py/ { found = 1 } END { exit !found }'
}

# guard: exit 2 when port 4318 is busy or a foreign Civ6 instance is running
guard() {
    if tuner_client_busy; then
        echo "STOP: a tuner client is already talking to the game"
        exit 2
    fi
    [ -n "${FORCE:-}" ] && return 0
    if [ -n "$(game_pid)" ] && ! own_game; then
        echo "STOP: a game is running (pid $(game_pid)) that this harness did not start; FORCE=1 only after checking that nobody else uses it"
        exit 2
    fi
}

# detect_oom [since]: returns 0 if kernel OOM killed Civ6/Steam since timestamp (prints lines), 1 if clean.
detect_oom() {
    local since="${1:-${OOM_MARK:-10 minutes ago}}"
    if [ -n "${RT_DRY:-}" ]; then
        if [ -n "${DRY_OOM_HIT:-}" ]; then
            echo "$DRY_OOM_HIT"
            return 0
        fi
        return 1
    fi
    local hits=""
    if command -v journalctl >/dev/null 2>&1; then
        hits=$(journalctl -k --since "$since" --no-pager 2>/dev/null \
            | grep -E '(Out of memory: Killed process|oom-kill:).*(CivilizationVI|steam|steamwebhelper)' || true)
    fi
    if [ -n "$hits" ]; then
        echo "$hits"
        return 0
    fi
    return 1
}

# abort_if_oom [since]: hard stop (exit 3) when OOM killed Civ6/Steam; never auto-restart.
abort_if_oom() {
    local hits
    if hits=$(detect_oom "${1:-}"); then
        say "OOM STOP: OS OOM killer terminated Civ6 or Steam; DO NOT auto-restart. Report in #89 and stop."
        echo "$hits" >&2
        if [ -n "${RESULTS:-}" ] && [ -f "$RESULTS" ]; then
            res "oom-kill" FAIL "OOM killed Civ6/Steam (no auto-restart; report in #89)"
        fi
        exit 3
    fi
}

mem_snapshot() {
    local label="${1:-mem}"
    local avail swap_free civ_mb steam_mb steam_n
    avail=$(awk '/^MemAvailable:/ {printf "%d", $2/1024}' /proc/meminfo 2>/dev/null || echo 0)
    swap_free=$(awk '/^SwapFree:/ {printf "%d", $2/1024}' /proc/meminfo 2>/dev/null || echo 0)
    civ_mb=$(ps -eo rss,comm | awk '/CivilizationVI/ {s+=$1} END {printf "%d", s/1024}')
    steam_mb=$(ps -eo rss,comm | awk '$2 == "steam" || $2 == "steamwebhelper" {s+=$1} END {printf "%d", s/1024}')
    steam_n=$(steam_pids | grep -c . || true)
    say "mem[$label]: MemAvailable=${avail}MiB SwapFree=${swap_free}MiB Civ6=${civ_mb}MiB Steam=${steam_mb}MiB(${steam_n} procs)"
}

verify_steam_offline_config() {
    [ -n "${RT_DRY:-}" ] && return 0
    local vdf="${STEAM_LOGINUSERS:-$HOME/.steam/steam/config/loginusers.vdf}"
    [ -f "$vdf" ] || { say "STOP: Steam loginusers.vdf not found ($vdf)"; return 1; }
    python3 - "$vdf" "$STEAM_ACCOUNT" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
acct = sys.argv[2]
for m in re.finditer(r'"\d+"\s*\{([^}]*)\}', text, re.S):
    blk = m.group(1)
    if re.search(r'"AccountName"\s+"' + re.escape(acct) + r'"', blk):
        if re.search(r'"WantsOfflineMode"\s+"1"', blk):
            sys.exit(0)
        sys.exit(f"STOP: Steam account '{acct}' does not have WantsOfflineMode=1")
sys.exit(f"STOP: Steam account '{acct}' not found in {sys.argv[1]}")
PY
}

# ensure_steam_offline: launch Steam silently in offline mode only if not running, and wait until IPC is ready.
ensure_steam_offline() {
    [ -n "${RT_DRY:-}" ] && return 0
    abort_if_oom "$OOM_MARK"
    if command -v xdpyinfo >/dev/null 2>&1 && ! xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
        say "STOP: cannot open X display $DISPLAY (is the desktop session logged in?)"
        return 1
    fi
    if [ -n "$(steam_main_pid)" ] && pgrep -x steamwebhelper >/dev/null 2>&1 && [ -p "$HOME/.steam/steam.pipe" ]; then
        return 0
    fi
    verify_steam_offline_config || return 1
    if [ -z "$(steam_main_pid)" ]; then
        say "starting Steam offline (-silent, account $STEAM_ACCOUNT)"
        setsid -f "$STEAM_BIN" -silent >/dev/null 2>&1
    fi
    local waited=0 spid="" scomm=""
    while [ "$waited" -lt "$STEAM_WAIT" ]; do
        abort_if_oom "$OOM_MARK"
        if [ -f "$HOME/.steam/steam.pid" ]; then
            spid=$(tr -d '[:space:]' < "$HOME/.steam/steam.pid" 2>/dev/null || true)
            scomm=$(ps -p "$spid" -o comm= 2>/dev/null | tr -d '[:space:]' || true)
            # Require live steam binary + steamwebhelper so a stale steam.pipe from a prior shutdown cannot fool readiness.
            if [ "$scomm" = "steam" ] && pgrep -x steamwebhelper >/dev/null 2>&1 && [ -p "$HOME/.steam/steam.pipe" ]; then
                nap "$STEAM_SETTLE"
                abort_if_oom "$OOM_MARK"
                say "Steam ready (pid $spid)"
                return 0
            fi
        fi
        nap 2
        waited=$((waited + 2))
    done
    abort_if_oom "$OOM_MARK"
    say "Steam did not become ready within ${STEAM_WAIT}s"
    return 1
}

# window_released_on_81: returns 0 only when the latest comment on #81 confirms '窗口已释放'.
window_released_on_81() {
    if [ -n "${RT_DRY:-}" ]; then
        [ "${DRY_WINDOW_RELEASED:-1}" = 1 ] && return 0
        return 1
    fi
    command -v gh >/dev/null 2>&1 || { say "gh not found; refusing Steam shutdown without #81 check"; return 1; }
    local latest
    latest=$(timeout 20 gh issue view "$WINDOW_ISSUE" --repo "$WINDOW_REPO" \
        --json comments --jq '.comments[-1].body' 2>/dev/null || true)
    if [[ "$latest" == *"窗口已释放"* ]]; then
        return 0
    fi
    say "skipping Steam shutdown: #$WINDOW_ISSUE latest comment does not say '窗口已释放'"
    return 1
}

# stop_steam: cleanly shut down Steam after Civ6 exits and #81 confirms window release; verify 0 steamwebhelper remain.
stop_steam() {
    if [ -n "$(game_pid)" ]; then
        say "skipping Steam shutdown: Civ6 is still running (pid $(game_pid))"
        return 1
    fi
    if tuner_client_busy; then
        say "skipping Steam shutdown: another tuner/live_game client is active"
        return 1
    fi
    if [ "${STEAM_SHUTDOWN_SKIP_81:-0}" != 1 ]; then
        window_released_on_81 || return 1
    fi
    if [ -n "${RT_DRY:-}" ] && [ -z "${DRY_TEST_STEAM:-}" ]; then
        return 0
    fi
    if [ -z "$(steam_pids)" ]; then
        say "Steam already stopped (0 steam/steamwebhelper processes)"
        return 0
    fi
    say "shutting down Steam ($STEAM_BIN -shutdown)"
    "$STEAM_BIN" -shutdown >/dev/null 2>&1 || true
    local waited=0 rem
    while [ "$waited" -lt "$STEAM_STOP_WAIT" ]; do
        rem=$(steam_pids)
        if [ -z "$rem" ]; then
            say "Steam stopped cleanly (0 steam/steamwebhelper processes)"
            return 0
        fi
        nap 2
        waited=$((waited + 2))
    done
    say "Steam did not exit within ${STEAM_STOP_WAIT}s; remaining: $(ps -eo pid,comm | awk '$2 == "steam" || $2 == "steamwebhelper" { printf "%s:%s ", $1, $2 }')"
    return 1
}

has_state() { $TUNER states 2>/dev/null | grep -q " $1\$"; }
ready_count() { grep -c 'OnLoadGameViewStateDone' "$LUALOG" 2>/dev/null; true; }

# ---------------------------------------------------------------- tuner & probes
_resolve_probe_file() {
    local what="$1"
    if [ -f "$what" ]; then echo "$what"
    elif [ -f "$PROBES/$what" ]; then echo "$PROBES/$what"
    elif [ -f "$HARNESS_PROBES/$what" ]; then echo "$HARNESS_PROBES/$what"
    else echo "$PROBES/$what"
    fi
}

# run <GameCore_Tuner|InGame|MainMenu> <probe file | -e> [timeout | code] [code]
run() {
    local state=$1 what=$2
    if [ "$what" = "-e" ]; then
        if [ $# -ge 4 ]; then
            $TUNER run "$state" -e "$4" --timeout "${3:-120}"
        else
            $TUNER run "$state" -e "$3" --timeout 120
        fi
    else
        local t=${3:-120}
        local pf
        pf=$(_resolve_probe_file "$what")
        $TUNER run "$state" "$pf" --timeout "$t"
    fi
}

prop() { $TUNER run GameCore_Tuner -e "Game:SetProperty(\"$1\", $2)" --timeout 30 >/dev/null; }

gpx() {
    local pf
    pf=$(_resolve_probe_file "$1")
    local f="$TMP/gpx_$$.lua"
    { echo "Game:SetProperty(\"$2\", \"$3\")"; cat "$pf"; } > "$f"
    $TUNER run GameCore_Tuner "$f" --timeout "${4:-60}"
    local rc=$?
    rm -f "$f"
    return $rc
}

lua_params() {
    local out="cmd='$1'" kv k v
    shift
    for kv in "$@"; do
        k=${kv%%=*}; v=${kv#*=}
        if [[ $v =~ ^-?[0-9]+$ ]]; then out+=", $k=$v"; else out+=", $k='$v'"; fi
    done
    echo "local RT = { $out }"
}

probe() {
    local state=$1 file=$2 tag=$3 wait=$4 pf f reply
    shift 4
    pf=$(_resolve_probe_file "$file")
    f="$TMP/$(basename "$file")"
    { lua_params "$@"; cat "$pf"; } > "$f"
    LOGMARK=$(loglines)
    reply=$($TUNER run "$state" "$f" --timeout 90 2>&1)
    nap "$wait"
    OUT=$(rows "$tag part=")
    if [ -n "$OUT" ]; then echo "$OUT"; fi
    if ! grep -q " part=done " <<<"$OUT"; then
        echo "no done line from $file $1; tuner reply:"
        tail -n 3 <<<"$reply"
    fi
}

good() { grep -q " part=done .*ok=true" <<<"$OUT"; }
val() { grep -a -F " part=$1 " <<<"$OUT" | head -n 1 | grep -a -o " $2=[^ ]*" | head -n 1 | sed "s/^ $2=//"; }

must() {
    local item=$1
    shift
    "$@"
    if good; then return 0; fi
    res "$item" FAIL "setup '$*' did not work: $(val done why)"
    return 1
}

# ---------------------------------------------------------------- turns, popups, autoplay
turn_now() {
    $TUNER run InGame -e 'print("TSODTL_TURN " .. Game.GetCurrentGameTurn())' --timeout 20 2>/dev/null \
        | grep -o 'TSODTL_TURN [0-9]*' | tail -n 1 | cut -d' ' -f2
}

dismiss_popup() {
    command -v xdotool >/dev/null 2>&1 \
        && xdotool mousemove 880 288 mousedown 1 sleep 0.5 mouseup 1 2>/dev/null
}

press_escape() {
    if [ -n "${MANUAL:-}" ]; then
        say "press Escape in the game window, then press Enter"
        read -r _ </dev/tty
        return
    fi
    xdotool search --name "Civilization VI" windowactivate >/dev/null 2>&1
    xdotool key Escape
}

POPUP_TRIED=" "
clear_popups() {
    local i names n one kept
    for i in 1 2 3 4 5 6 7 8; do
        names=$($TUNER run InGame "$HARNESS_POPUPS_LUA" --timeout 30 2>/dev/null \
            | sed -n 's/.*visible=\([^ ]*\).*/\1/p' | head -n 1)
        names=" $(tr , ' ' <<<"$names") "
        kept=" "
        for n in $POPUP_TRIED; do [[ "$names" == *" $n "* ]] && kept="$kept$n "; done
        POPUP_TRIED=$kept
        one=
        for n in $names; do
            [ "$n" = none ] && continue
            [ "${1:-}" != talk ] && [[ "$n" == Diplomacy* ]] && continue
            [ "$n" = HistoricMoments ] && [[ "$POPUP_TRIED" == *" $n "* ]] && continue
            one=$n
            [ "$n" = TopOptionsMenu ] && break
        done
        [ -n "$one" ] || return 0
        say "popup: $one"
        POPUP_TRIED="$POPUP_TRIED$one "
        case "$one" in
            ProjectBuiltPopup) $TUNER run ProjectBuiltPopup -e 'Close()' >/dev/null 2>&1 ;;
            DiplomacyActionView) $TUNER run DiplomacyActionView -e 'Close()' >/dev/null 2>&1 ;;
            *) press_escape ;;
        esac
        nap 2
    done
}

pass_turn() {
    if [ "${HARNESS_PASS_MODE:-}" = simple ]; then
        local t0 t1
        t0=$(turn_now)
        for _ in 1 2 3 4 5 6; do
            run InGame "${ENDTURN_LUA:-$HARNESS_ENDTURN_LUA}" 30 >/dev/null
            nap "$PASS_WAIT"
            t1=$(turn_now)
            [ "$t1" != "$t0" ] && break
            [ -n "${DISMISS:-}" ] && dismiss_popup
        done
        echo "turn: $t0 -> $t1"
        return 0
    fi
    local t0 t1 i f="$TMP/endturn.lua"
    t0=$(turn_now); TURN0=$t0
    [ -n "$t0" ] || { say "no turn number from the InGame state (game or tuner gone)"; return 1; }
    { echo "local RT = { close=${1:-false} }"; cat "$HARNESS_ENDTURN_LUA"; } > "$f"
    for i in 1 2 3 4 5 6 7 8; do
        if [ "${1:-false}" = true ]; then clear_popups talk; else clear_popups; fi
        $TUNER run InGame "$f" --timeout 30 >/dev/null 2>&1
        nap "$PASS_WAIT"
        t1=$(turn_now)
        if [ -n "$t1" ] && [ "$t1" != "$t0" ]; then
            nap 2
            clear_popups
            TURN=$t1
            say "turn $t0 -> $t1"
            return 0
        fi
        [ "$i" = 4 ] && shot "stuck-turn-$t0"
    done
    say "turn $t0 did not end after 8 requests: see the screenshot stuck-turn-$t0"
    return 1
}

# autoplay_turns <n> [max_polls]: starts AutoplayManager, waits AUTOPLAY_SETTLE before checking IsActive()
autoplay_turns() {
    local n="${1:?turns required}" max_polls="${2:-120}"
    local t0 target f_start="$TMP/ap_start.lua" f_stat="$TMP/ap_stat.lua" line active cur i
    t0=$(turn_now)
    [ -n "$t0" ] || { say "autoplay_turns: cannot read current turn"; return 1; }
    target=$((t0 + n))
    { echo "local RT = { cmd='start', turns=$n, player=${AUTOPLAY_PLAYER:-0} }"; cat "$HARNESS_AUTOPLAY_LUA"; } > "$f_start"
    { echo "local RT = { cmd='status' }"; cat "$HARNESS_AUTOPLAY_LUA"; } > "$f_stat"
    $TUNER run GameCore_Tuner "$f_start" --timeout 60 >/dev/null 2>&1
    # At 10 fps AutoplayManager.SetActive(true) takes effect on the next frame; wait before polling IsActive().
    nap "$AUTOPLAY_SETTLE"
    for i in $(seq 1 "$max_polls"); do
        line=$($TUNER run GameCore_Tuner "$f_stat" --timeout 30 2>/dev/null | grep -F 'TSOD_HARNESS part=autoplay' | tail -n 1)
        cur=$(sed -n 's/.* turn=\([0-9]*\).*/\1/p' <<<"$line")
        active=$(sed -n 's/.* active=\([a-z]*\).*/\1/p' <<<"$line")
        if [ "$active" = false ] && [ "${cur:-0}" -ge "$target" ]; then
            TURN=$cur
            say "autoplay done: $t0 -> $cur"
            return 0
        fi
        nap "$AUTOPLAY_POLL"
    done
    say "autoplay timed out at turn ${cur:-?} (target $target, active=${active:-?})"
    return 1
}

# ---------------------------------------------------------------- screen & window screenshots
# shot <name_or_path> [extra devbox_shot.sh args...]: window-cropped 1024..1280 screenshot.
# Use ONLY for checks that require visual inspection.
shot() {
    local target="$1"
    shift
    if [[ "$target" != */* && "$target" != *.png ]]; then
        [ -n "${RT_STATE:-}" ] || harness_init_state
        mkdir -p "$RT_STATE/shots"
        target="$RT_STATE/shots/$GAME_ID-$target.png"
    fi
    if $DEVBOX_SHOT "$target" "$@" >/dev/null 2>&1; then
        say "screenshot $target"
    else
        say "screenshot $target failed"
        return 1
    fi
}

win_origin() {
    [ -n "${WIN_X:-}" ] && return 0
    local g
    g=$(xdotool search --name "Civilization VI" getwindowgeometry --shell 2>/dev/null)
    if grep -q '^WIDTH=1440' <<<"$g"; then
        WIN_X=$(grep -m 1 '^X=' <<<"$g" | cut -d= -f2)
        WIN_Y=$(grep -m 1 '^Y=' <<<"$g" | cut -d= -f2)
    else
        WIN_X=273
        WIN_Y=120
    fi
}

click() {
    win_origin
    if [ -n "${MANUAL:-}" ]; then
        say "click the game window at ($1, $2), then press Enter"
        read -r _ </dev/tty
        return
    fi
    xdotool mousemove $((WIN_X + $1)) $((WIN_Y + $2))
    nap 0.3
    xdotool mousedown 1
    nap 0.5
    xdotool mouseup 1
}

# ---------------------------------------------------------------- game start, stop, save, load
finish_loading() {
    local i
    for i in $(seq 1 80); do
        nap 5
        [ "$(ready_count)" -gt "${1:-0}" ] && break
    done
    for i in $(seq 1 10); do
        nap 4
        xdotool search --name "Civilization VI" windowactivate >/dev/null 2>&1 || true
        xdotool key Escape 2>/dev/null
        nap 4
        has_state InGame && return 0
    done
    return 1
}

at_menu() {
    local s
    s=$($TUNER states 2>/dev/null)
    grep -q ' MainMenu$' <<<"$s" && ! grep -q ' InGame$' <<<"$s"
}

to_menu() {
    local i
    if has_state InGame; then
        $TUNER run InGame -e 'Events.ExitToMainMenu()' --timeout 30 >/dev/null 2>&1
        nap 10
    fi
    for i in $(seq 1 40); do
        at_menu && { nap 25; return 0; }
        nap 3
    done
    return 1
}

start_game() {
    local size=$1 f="$TMP/host.lua" slot=0 leader before
    shift
    [ -n "${RT_STATE:-}" ] || harness_init_state
    guard
    abort_if_oom "$OOM_MARK"
    if [ -n "$(game_pid)" ]; then
        to_menu || { abort_if_oom "$OOM_MARK"; say "main menu not reached"; return 1; }
    else
        ensure_steam_offline || return 1
    fi
    $DEVBOX_START || { abort_if_oom "$OOM_MARK"; say "devbox_start failed"; return 1; }
    game_pid > "$RT_STATE/owner"
    nap 25
    START=$(loglines)
    before=$(ready_count)
    {
        echo 'GameConfiguration.SetToDefaults()'
        echo 'GameConfiguration.SetRuleSet("RULESET_EXPANSION_2")'
        echo "GameConfiguration.SetGameSpeedType(\"$GAME_SPEED\")"
        if [ -n "${GAME_DIFFICULTY:-}" ]; then
            echo "GameConfiguration.SetValue(\"GAME_HANDICAP\", DB.MakeHash(\"$GAME_DIFFICULTY\"))"
        fi
        echo "MapConfiguration.SetScript(\"$MAP_SCRIPT\")"
        echo "MapConfiguration.SetMapSize(\"$size\")"
        for leader in "$@"; do
            echo "PlayerConfigurations[$slot]:SetLeaderTypeName(\"$leader\")"
            slot=$((slot + 1))
        done
        echo 'Network.HostGame(ServerType.SERVER_TYPE_NONE)'
    } > "$f"
    $TUNER run MainMenu "$f" --timeout 90 >/dev/null 2>&1
    finish_loading "$before" || { abort_if_oom "$OOM_MARK"; say "InGame state not seen"; return 1; }
    if [ "${FOUND_CAPITALS:-1}" = 1 ]; then
        $TUNER run GameCore_Tuner "$HARNESS_CAPITALS_LUA" --timeout 60 2>&1 | grep -E 'TSODTL_PROBE|TSOD_HARNESS' || true
    fi
    nap 5
}

stop_game() {
    local state i
    guard
    if [ -n "$(game_pid)" ]; then
        if has_state InGame; then state=InGame; else state=MainMenu; fi
        $TUNER run "$state" -e 'Events.UserConfirmedClose()' --timeout 30 >/dev/null 2>&1
        for i in $(seq 1 40); do
            nap 3
            [ -z "$(game_pid)" ] && break
        done
        if [ -n "$(game_pid)" ]; then
            say "the game (pid $(game_pid)) did not close"
            return 1
        fi
    fi
    [ -n "${RT_STATE:-}" ] && rm -f "$RT_STATE/owner"
    return 0
}

rt_save() {
    local i f="$TMP/save.lua"
    rm -f "$SAVE_DIR/$1.Civ6Save"
    clear_popups talk
    { echo "local RT = { name='$1' }"; cat "$HARNESS_SAVE_LUA"; } > "$f"
    $TUNER run InGame "$f" --timeout 60 >/dev/null 2>&1
    for i in 1 2 3 4 5 6 7 8 9 10; do
        nap 2
        [ -f "$SAVE_DIR/$1.Civ6Save" ] && return 0
    done
    say "no file $SAVE_DIR/$1.Civ6Save after the save call"
    return 1
}

rt_load() {
    local before f="$TMP/load.lua"
    to_menu || { say "main menu not reached"; return 1; }
    LOADMARK=$(loglines)
    before=$(ready_count)
    { echo "local RT = { name='$1' }"; cat "$HARNESS_LOAD_LUA"; } > "$f"
    $TUNER run MainMenu "$f" --timeout 90 >/dev/null 2>&1
    finish_loading "$before" || { say "InGame state not seen after the load"; return 1; }
    nap 10
}

# ---------------------------------------------------------------- Mods/ & UserOptions backup/restore
backup_mod_dir() {
    local mod_dir="$1"
    local target="$CIV6_USER_DIR/Mods/$mod_dir"
    [ -n "${RT_STATE:-}" ] || harness_init_state
    local bdir="$RT_STATE/mod-backups/$mod_dir"
    mkdir -p "$RT_STATE/mod-backups"
    if [ ! -e "$bdir" ] && [ ! -e "$bdir.absent" ]; then
        if [ -d "$target" ]; then
            cp -a "$target" "$bdir" || return 1
        else
            touch "$bdir.absent"
        fi
    fi
    if [ -f "$USERDIR/UserOptions.txt" ] && [ ! -e "$RT_STATE/tutorial_before" ]; then
        grep -m 1 '^TutorialLevel ' "$USERDIR/UserOptions.txt" > "$RT_STATE/tutorial_before" || true
    fi
}

restore_mods() {
    [ -n "${RT_STATE:-}" ] || return 0
    if [ -d "$RT_STATE/mod-backups" ]; then
        local entry name target
        for entry in "$RT_STATE/mod-backups"/*; do
            [ -e "$entry" ] || continue
            name=$(basename "$entry")
            if [[ "$name" == *.absent ]]; then
                target="$CIV6_USER_DIR/Mods/${name%.absent}"
                rm -rf "$target" "$entry"
            else
                target="$CIV6_USER_DIR/Mods/$name"
                rm -rf "$target" && mv "$entry" "$target"
            fi
        done
        rmdir "$RT_STATE/mod-backups" 2>/dev/null || true
    fi
    if [ -s "$RT_STATE/tutorial_before" ] && [ -f "$USERDIR/UserOptions.txt" ]; then
        sed -i "s/^TutorialLevel [-0-9]*/$(tr -d '\r' < "$RT_STATE/tutorial_before")/" "$USERDIR/UserOptions.txt" \
            && rm -f "$RT_STATE/tutorial_before"
    fi
    if [ -f "$USERDIR/Mods.sqlite" ] && [ -z "$(game_pid)" ]; then
        $MODGROUP "$USERDIR/Mods.sqlite" >/dev/null || true
    fi
}
