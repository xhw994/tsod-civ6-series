# Shared settings of the Melita probes (#79); sourced, not run. Needs ~/.civ6env and a running game with the tuner port open.
. "$HOME/.civ6env"
HARNESS=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
MOD=$(cd "$HARNESS/../.." && pwd)
ROOT=$(cd "$MOD/../.." && pwd)
PROBES="$HARNESS/probes"
# The suite submodule is empty in a bare worktree: take the main checkout's copy then.
SUITE=${CIV6_MODDING:-$ROOT/vendor/civ6-modding-suite}
[ -f "$SUITE/scripts/check/tuner_client.py" ] || SUITE="$HOME/Workspace/tsod-civ6-series/vendor/civ6-modding-suite"
export CIV6_MODDING="$SUITE"
# tools/devbox_start.sh uses the suite next to it, so it runs from a checkout that has the submodule
DEVBOX_ROOT=${DEVBOX_ROOT:-$ROOT}
[ -f "$DEVBOX_ROOT/vendor/civ6-modding-suite/scripts/check/tuner_client.py" ] || DEVBOX_ROOT="$HOME/Workspace/tsod-civ6-series"
TUNER=${TUNER:-"python3 $SUITE/scripts/check/tuner_client.py"}
LOCALDIR="$CIV6_PFX/AppData/Local/Firaxis Games/Sid Meier's Civilization VI"

# probe <p0|...> <GameCore_Tuner|InGame> <probe file> [command] [number]: runs one probe; the command and number reach it as the globals CMD and ARG
probe() {
    local state=$1 file=$2 tmp
    tmp=$(mktemp)
    { [ -n "$3" ] && echo "CMD='$3'"; [ -n "$4" ] && echo "ARG=$4"; cat "$PROBES/$file"; } > "$tmp"
    $TUNER run "$state" "$tmp" --timeout 60
    rm -f "$tmp"
}
gp() { probe GameCore_Tuner "$@"; }   # gp <probe file> [command] [number]
ui() { probe InGame "$@"; }           # ui <probe file> [command] [number]
# endturn: asks once for the end of the local turn (tests/probes/x6_endturn.lua); the turn changes a few seconds later, a late blocker needs it again
endturn() { $TUNER run InGame "$MOD/tests/probes/x6_endturn.lua" --timeout 30; }
running() { ps -eo comm | grep -q CivilizationVI; }
