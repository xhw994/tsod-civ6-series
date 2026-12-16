# Shared settings of the eggs harness drivers; sourced, not run. Needs ~/.civ6env (CIV6_LOGS_DIR) and a running game with the tuner port open.
. "$HOME/.civ6env"
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
# TUNER can be replaced by a stand-in command for a dry run of the drivers
TUNER=${TUNER:-"python3 $ROOT/vendor/civ6-modding-suite/scripts/check/tuner_client.py"}
LUALOG=${LUALOG:-"$CIV6_LOGS_DIR/Lua.log"}

# run <GameCore_Tuner|InGame> <probe file name | -e code> [timeout]
run() {
    local state=$1 what=$2 t=${3:-120}
    if [ "$what" = "-e" ]; then
        $TUNER run "$state" -e "$4" --timeout "$t"
    else
        $TUNER run "$state" "$PROBES/$what" --timeout "$t"
    fi
}
# count <fixed string>: occurrences in Lua.log
count() { local n; n=$(grep -cF -- "$1" "$LUALOG" 2>/dev/null); echo "${n:-0}"; }
# rows <fixed string>: matching rows without the log prefix
rows() { grep -F -- "$1" "$LUALOG" | sed 's/.*TSODTL_PROBE /TSODTL_PROBE /'; }
