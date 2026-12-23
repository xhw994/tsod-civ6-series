#!/bin/bash
# Stand-in for the commands a driver reaches outside the repository; retest_dryrun.lua links it into a PATH folder under these names.
# tuner (the TUNER variable), xdotool, scrot, ps, python3 (refuses the real tuner client and mod group tool), steam and setsid (refused).
STUB="$STANDIN_HOME/stub_env.lua"
name=$(basename "$0")
trip() { echo "$name $*" >> "$STANDIN_STATE.trip"; exit 99; }
case $name in
    standin.sh) exec luajit "$STUB" "$@" ;;
    ps) exec luajit "$STUB" ps "$@" ;;
    scrot) echo "$*" >> "$STANDIN_STATE.shots" ;;
    xdotool)
        case $1 in
            search) printf 'WINDOW=1\nX=273\nY=120\nSCREEN=0\nWIDTH=1440\nHEIGHT=900\n' ;;
            mousemove) echo "$2 $3" > "$STANDIN_STATE.mouse" ;;
            mousedown) ;;
            mouseup) read -r x y < "$STANDIN_STATE.mouse"; exec luajit "$STUB" click "$x" "$y" ;;
            key) exec luajit "$STUB" key "$2" ;;
        esac ;;
    python3)
        case "$*" in *tuner_client*|*devbox_modgroup*) trip "$@" ;; esac
        exec "$REAL_PYTHON3" "$@" ;;
    *) trip "$@" ;;
esac
