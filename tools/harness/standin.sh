#!/bin/bash
# Shared dry-run stand-in for tuner_client.py and external commands (ps, xdotool, scrot, python3, steam, setsid).
# Two modes:
#   1. Invoked directly (or via TUNER="STANDIN_STUB=... bash tools/harness/standin.sh"):
#      strips optional leading --wait N / --port N flags and execs luajit on $STUB.
#   2. Symlinked into a temp PATH dir under ps/xdotool/scrot/python3/steam/setsid:
#      intercepts and forwards to $STUB or trips on forbidden live commands (tuner_client, devbox_modgroup, steam).
STUB="${STANDIN_STUB:-${STANDIN_HOME:+$STANDIN_HOME/stub_env.lua}}"
name=$(basename "$0")

strip_tuner_flags() {
    TUNER_ARGS=()
    while [ $# -gt 0 ]; do
        case "$1" in
            --wait|--port) shift 2 ;;
            *) TUNER_ARGS+=("$1"); shift ;;
        esac
    done
}

trip() { echo "$name $*" >> "${STANDIN_STATE:-/tmp/standin}.trip"; exit 99; }

case "$name" in
    standin.sh|standin_tuner.sh)
        strip_tuner_flags "$@"
        exec luajit "$STUB" "${TUNER_ARGS[@]}"
        ;;
    ps)
        exec luajit "$STUB" ps "$@"
        ;;
    scrot)
        echo "$*" >> "$STANDIN_STATE.shots"
        ;;
    xdotool)
        case "${1:-}" in
            search) printf 'WINDOW=1\nX=273\nY=120\nSCREEN=0\nWIDTH=1440\nHEIGHT=900\n' ;;
            mousemove) echo "$2 $3" > "$STANDIN_STATE.mouse" ;;
            mousedown) ;;
            mouseup) read -r x y < "$STANDIN_STATE.mouse"; exec luajit "$STUB" click "$x" "$y" ;;
            key) exec luajit "$STUB" key "$2" ;;
        esac
        ;;
    python3)
        case "$*" in *tuner_client*|*devbox_modgroup*) trip "$@" ;; esac
        exec "$REAL_PYTHON3" "$@"
        ;;
    *)
        trip "$@"
        ;;
esac
