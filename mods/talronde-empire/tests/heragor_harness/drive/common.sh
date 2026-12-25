# Thin wrapper for archived heragor_harness drivers; delegates to tools/harness/common.sh.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
HARNESS_PASS_MODE=simple
ENDTURN_LUA=heragor_endturn.lua
ERR_REGEX='(runtime error|error:|\[ERROR\]|attempt to).*(HeragorProbe|TSODTL)|(HeragorProbe|TSODTL).*(runtime error|attempt to)'
. "$ROOT/tools/harness/common.sh"
ERRSTART=$(loglines)

gp_step() { mark; gpx "$@" >/dev/null; nap "$GP_WAIT"; }
ui_step() { mark; run InGame "$1" "${2:-30}" >/dev/null; nap "$SETTLE"; }
hgp() {
    mark
    prop TSODTL_HERAGOR_CMD "\"$1\""
    run GameCore_Tuner heragor_gp.lua "${2:-60}" >/dev/null
    nap "$GP_WAIT"
    rows "TSODTL_PROBE hx12 part=$1"
}
hui() {
    mark
    prop TSODTL_HERAGOR_UICMD "\"$1\""
    run InGame heragor_ui.lua "${2:-60}" >/dev/null
    nap "$SETTLE"
    rows "TSODTL_PROBE hx12ui"
}
setup_params() {
    [ -n "${PID:-}" ] && prop TSODTL_HERAGOR_PID "$PID"
    [ -n "${PROJECT:-}" ] && prop TSODTL_HERAGOR_PROJECT "\"$PROJECT\""
    return 0
}
