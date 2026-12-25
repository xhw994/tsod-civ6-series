# Thin wrapper for archived dragon_harness drivers; delegates to tools/harness/common.sh.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
HARNESS_PASS_MODE=simple
ENDTURN_LUA=x6_endturn.lua
ERR_REGEX='(runtime error|error:|\[ERROR\]|attempt to).*(DragonProbe|TSODTL)|(DragonProbe|TSODTL).*(runtime error|attempt to)'
. "$ROOT/tools/harness/common.sh"

step_gp() { prop TSODTL_X8_CMD "\"$2\""; run GameCore_Tuner "$1" "${3:-60}"; }
step_ui() { prop TSODTL_X8_CMD "\"$2\""; run InGame "$1" "${3:-30}"; }
ALL=${ALL:-$(mktemp)}
gp() { step_gp "$@" >/dev/null; nap "${GP_WAIT:-1}"; rows "TSODTL_PROBE x8 part=" | tee -a "$ALL"; mark; }
ui() { step_ui "$@" >/dev/null; nap "${SETTLE:-3}"; rows "TSODTL_PROBE x8 part=" | tee -a "$ALL"; mark; }
seen() { grep -cF -- "$1" "$ALL"; }
