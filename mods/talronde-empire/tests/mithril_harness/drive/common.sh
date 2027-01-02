# Thin wrapper for archived mithril_harness drivers; delegates to tools/harness/common.sh.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
HARNESS_PASS_MODE=simple
ENDTURN_LUA=x6_endturn.lua
ERR_REGEX='(runtime error|error:|\[ERROR\]|attempt to).*(MithrilProbe|TSODTL)|(MithrilProbe|TSODTL).*(runtime error|attempt to)'
. "$ROOT/tools/harness/common.sh"
