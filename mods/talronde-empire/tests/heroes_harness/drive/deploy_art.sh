#!/bin/bash
# Build the mod as it is now into a scratch folder, overlay the cooked art of a Windows build (and, for C/D, the two probe replacements), check it,
# and deploy it to Mods/TSODTalrondeEmpire with the mod group of that config (game closed). Usage: deploy_art.sh A|B|C|D
#   A  Talronde alone, no replacement      B  with Silver, no replacement      C  Talronde alone, replacement      D  with Silver, replacement
# Env: MODEL=himiko|spy (P4, another human model; default: the build's own), LOOSE_DDS=1 (P6), SKIP_CHECKS=1, HANDOVER=<cooked Talronde build folder>,
#      PROBE_UNITS=1 (Q3 A2/B: probe variants of base units), HERO_STACK=stackable|both|support (Q3: a candidate fix on Melita's types).
# The installed folder is moved to $BACKUP first; restore it when the probes are done (RUN.txt, cleanup).
. "$(dirname "$0")/common.sh"
case "$1" in A) REPLACE=; SERIES=talronde ;; B) REPLACE=; SERIES=silver ;; C) REPLACE=--replace; SERIES=talronde ;;
    D) REPLACE=--replace; SERIES=silver ;; *) echo "usage: deploy_art.sh A|B|C|D"; exit 1 ;; esac
running && { echo "the game is running; close it first"; exit 1; }
HANDOVER=${HANDOVER:-$HOME/Workspace/handover-2026-12-25/TSODTalrondeEmpire}
[ -f "$HANDOVER/TSODTalrondeEmpire.dep" ] || { echo "no cooked build at $HANDOVER (set HANDOVER)"; exit 1; }
BACKUP=${BACKUP:-$HOME/Workspace/tsod-probe-backup/TSODTalrondeEmpire}
DEST="$CIV6_USER_DIR/Mods/TSODTalrondeEmpire"

W=$(mktemp -d)
mkdir "$W/tools"
cp "$MOD/tools/gen_civ6proj.py" "$W/tools/" && cp -r "$MOD/src" "$W/src" && python3 "$W/tools/gen_civ6proj.py" || exit 1
D="$W/TSODTalrondeEmpire"
python3 "$ROOT/tools/scratch_modinfo.py" "$W/src/TSODTalrondeEmpire.civ6proj" --out "$D" || exit 1
if [ -z "$SKIP_CHECKS" ]; then
    for check in validate_mod loc_audit modifier_lint lua_lint; do
        echo "== $check"
        python3 "$SUITE/scripts/check/$check.py" "$D" | tail -n 4
    done
fi
python3 "$HARNESS/drive/overlay.py" "$D" --art "$HANDOVER" $REPLACE --model "${MODEL:-merchant}" ${LOOSE_DDS:+--loose-dds} \
    ${PROBE_UNITS:+--probe-units} ${HERO_STACK:+--hero-stack "$HERO_STACK"} || exit 1

# back up the installed build once: a second deploy must not overwrite it with a probe build
if [ ! -e "$BACKUP" ] && [ ! -e "$BACKUP.absent" ]; then
    mkdir -p "$(dirname "$BACKUP")" || exit 1
    if [ -d "$DEST" ]; then cp -a "$DEST" "$BACKUP" || exit 1; else touch "$BACKUP.absent"; fi
fi
rm -rf "$DEST" && cp -a "$D" "$DEST" && rm -rf "$W" && echo "deployed config $1 to $DEST (backup: $BACKUP)"

# the game scans Mods at the start; then the group of the config is written with the game closed
bash "$DEVBOX_ROOT/tools/devbox_start.sh" || exit 1
sleep 10
$TUNER run MainMenu -e 'Events.UserConfirmedClose()'
for _ in $(seq 1 30); do running || break; sleep 4; done
running && { echo "the game did not close"; exit 1; }
python3 "$HARNESS/drive/modgroup.py" "$LOCALDIR/Mods.sqlite" "$SERIES"
