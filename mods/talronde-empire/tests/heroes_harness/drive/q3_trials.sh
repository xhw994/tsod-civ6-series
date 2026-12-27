#!/bin/bash
# Q3 probe B (#79): one subject's nine like-for-like melee trials and one control without cancel and waiting (RUN.txt 13).
#   bash mods/talronde-empire/tests/heroes_harness/drive/q3_trials.sh body|warrior|crossbow|sword      (after "heroes_q3_trials.lua init")
. "$(dirname "$0")/common.sh"
WHO=$1
case "$WHO" in body|warrior|crossbow|sword) ;; *) echo "usage: q3_trials.sh body|warrior|crossbow|sword"; exit 1 ;; esac
run() { "$@" | grep -F TSODTL_PROBE; }
seq_hits=
control_hit=
# a popup locks the event queue (orders do not run, reads go stale): close any with Escape before each trial
nopop() {
    local p _
    for _ in $(seq 1 8); do
        p=$(timeout 80 python3 "$SUITE/scripts/check/live_game.py" blockers 2>&1 | grep '^popup')
        [ -z "$p" ] && return 0
        echo "closing $p"
        xdotool key Escape
        sleep 2
    done
    echo "popups remain: $p"
    return 1
}
for n in 1 2 3 4 5 6 7 8 9 10; do
    control=; [ "$n" = 10 ] && control=1
    nopop || exit 1
    out=$(gp heroes_q3_trials.lua setup "{who='$WHO', n=$n}")
    echo "$out" | grep -F TSODTL_PROBE
    echo "$out" | grep -q 'trial ready' || { echo "trial $n of $WHO not set up, stopping"; exit 1; }
    if [ -z "$control" ]; then
        run ui heroes_p3_ui.lua cancel
        settle || exit 1
    fi
    run wi heroes_q3_rightclick.lua
    if [ -n "$control" ]; then
        echo "control: read at once, without waiting"
        run gp heroes_q3_trials.lua result
    fi
    settle || exit 1
    out=$(gp heroes_q3_trials.lua result)
    echo "$out" | grep -F TSODTL_PROBE
    verdict=$(echo "$out" | grep -oE 'HIT|MISS' | head -n 1)
    if [ -z "$control" ]; then seq_hits="$seq_hits ${verdict:-ERR}"; else control_hit=${verdict:-ERR}; fi
    run ui heroes_p3_ui.lua queue
    run gp heroes_q3_trials.lua clear
done
echo "TSODTL_PROBE heroes q3 summary who=$WHO trials1-9:$seq_hits control=$control_hit"
