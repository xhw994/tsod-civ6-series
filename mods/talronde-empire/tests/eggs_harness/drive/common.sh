# Thin wrapper for archived eggs_harness drivers; delegates to tools/harness/common.sh.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)
PROBES="$ROOT/mods/talronde-empire/tests/probes"
. "$ROOT/tools/harness/common.sh"
