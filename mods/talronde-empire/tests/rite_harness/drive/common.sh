# Thin wrapper for archived rite_harness drivers; delegates to tools/harness/common.sh.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
HARNESS_PASS_MODE=simple
ENDTURN_LUA=rite_endturn.lua
ERR_REGEX='(runtime error|error:|\[ERROR\]|attempt to).*(RiteProbe|TSODTL)|(RiteProbe|TSODTL).*(runtime error|attempt to)'
. "$ROOT/tools/harness/common.sh"
ERRSTART=$(loglines)

gp_step() { mark; gpx "$@" >/dev/null; nap "$GP_WAIT"; }
ui_step() { mark; run InGame "$1" "${2:-30}" >/dev/null; nap "$SETTLE"; }
