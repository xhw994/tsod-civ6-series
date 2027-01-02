# Thin wrapper for archived enya_harness probe driver; delegates to tools/harness/common.sh.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
HARNESS_PASS_MODE=simple
ENDTURN_LUA=enya_endturn.lua
ERR_REGEX='(runtime error|error:|\[ERROR\]|attempt to).*(enya|TSODTL)|(enya|TSODTL).*(runtime error|attempt to)'
. "$ROOT/tools/harness/common.sh"

ALL=${ALL:-$(mktemp)}
step() {
    prop TSODTL_ENYA_CMD "\"$1\""; prop TSODTL_ENYA_A1 "${2:-0}"; prop TSODTL_ENYA_A2 "${3:-0}"
    run GameCore_Tuner enya_setup.lua 60 >/dev/null
    nap "${GP_WAIT:-1}"
    rows "TSODTL_PROBE enya part=" | tee -a "$ALL"
    mark
}
look() {
    prop TSODTL_ENYA_LABEL "\"$1\""
    run InGame enya_read.lua 30 >/dev/null
    nap "$SETTLE"
    rows "TSODTL_PROBE enya label=$1 " | tee -a "$ALL"
    mark
}
turns() { local k; for k in $(seq 1 "$1"); do pass_turn; done; }
val() { grep -F " label=$1 part=player id=$2 " "$ALL" | tail -n 1 | field "$3"; }
pairval() { grep -F " label=$1 part=pair a=$2 b=$3 " "$ALL" | tail -n 1 | field "$4"; }
cityval() { grep -F " label=$1 part=city id=$2 " "$ALL" | tail -n 1 | field "$3"; }
pct() { awk -v a="$1" -v b="$2" 'BEGIN { if (a == "" || b == "" || a + 0 == 0) { print "n/a" } else { printf "%.1f", (b - a) * 100 / a } }'; }
players() { grep -F "part=player id=" "$ALL" | grep -F " leader=" | grep -o " id=[0-9]*" | sed 's/ id=//' | awk '!seen[$0]++' | tr '\n' ' '; }
