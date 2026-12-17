#!/bin/bash
# Andar probes (X11, T41, T42, T13): one step per call, each prints the rows the probe wrote. RUN.txt explains the order and the judgement of every step.
#   bash .../andar_drive.sh listen                       install the event listeners in the Gameplay and the UI state, print which events could be bound
#   bash .../andar_drive.sh deals [label]                dump the deals and treasuries (Gameplay state; UI=1 also the UI state)
#   bash .../andar_drive.sh propose [principal perturn turns]   build and send the loan deal by script (defaults 300 8 30), then print the AI reply from the listener
#   bash .../andar_drive.sh accept | status | clear      send ACCEPTED for the AI's answer | show the working deals | empty the working deal
#   bash .../andar_drive.sh turn                         pass one turn
#   bash .../andar_drive.sh roundtrip                    property round-trip (0.5, strings, nil): set in Gameplay, read in Gameplay and UI
#   bash .../andar_drive.sh vis [set|read|undo]          diplomatic visibility +1 (default set)
#   bash .../andar_drive.sh buy_read                     district purchase offered / enabled for six districts (UI state)
#   bash .../andar_drive.sh buy_attach [probe|never|none]   gold, techs and the probe wrapper (Gameplay state; never = control, none = only gold and techs)
#   bash .../andar_drive.sh buy_do                       buy the first purchasable district on its first plot (UI state)
#   bash .../andar_drive.sh cs [war]                     simulated strength with and without the ability (war = 1 declares war on debtor and third player first)
#   bash .../andar_drive.sh ledger [label]               the shipped script's ledger, bonus and ability counts
#   bash .../andar_drive.sh war <debtor_war|andar_war|peace>   war and peace step
#   bash .../andar_drive.sh pillage_setup | pillage      plunder test: put a warrior on a plot of the debtor | pillage it
#   bash .../andar_drive.sh errors                       engine error lines that mention TSODTL since the start of this call
# The players are the local player (Andar's stand-in) and the first other major unless TSODTL_ANDAR_A, TSODTL_ANDAR_D, TSODTL_ANDAR_T are set (RUN.txt).
. "$(dirname "$0")/common.sh"
step=${1:?step, see the top of this file}
shift
stage() { prop TSODTL_ANDAR_STAGE "\"$1\""; }
show() { rows "$1" | sed 's/^TSODTL_PROBE //'; }
case "$step" in
    listen)
        mark
        run InGame andar_x11_listen.lua 30 >/dev/null
        run GameCore_Tuner andar_x11_listen.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE ax11 part=bind"
        show "TSODTL_PROBE ax11 part=ready"
        ;;
    deals)
        prop TSODTL_ANDAR_LABEL "\"${1:-r}\""
        mark
        run GameCore_Tuner andar_x11_deals.lua 30 >/dev/null
        [ -n "$UI" ] && run InGame andar_x11_deals.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE ax11d"
        ;;
    propose)
        prop TSODTL_ANDAR_PRINCIPAL "${1:-300}"
        prop TSODTL_ANDAR_PERTURN "${2:-8}"
        prop TSODTL_ANDAR_TURNS "${3:-30}"
        stage propose
        ui_step andar_x11_propose.lua
        show "TSODTL_PROBE ax11p"
        sleep 4
        echo "--- AI reply and events since the call (DiplomacyIncomingDeal a3 = the action number, compare part=enum)"
        show "TSODTL_PROBE ax11 part=event"
        ;;
    accept | status | clear)
        stage "$step"
        ui_step andar_x11_propose.lua
        show "TSODTL_PROBE ax11p"
        sleep 3
        show "TSODTL_PROBE ax11 part=event"
        show "TSODTL_PROBE ax11 part=deals"
        ;;
    turn)
        pass_turn
        ;;
    roundtrip)
        stage set
        mark
        run GameCore_Tuner andar_prop_roundtrip.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE apr"
        stage read
        ui_step andar_prop_roundtrip.lua
        show "TSODTL_PROBE apr"
        ;;
    vis)
        stage "${1:-set}"
        mark
        run GameCore_Tuner andar_visibility.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE avis"
        ;;
    buy_read)
        stage read
        ui_step andar_district_buy.lua
        show "TSODTL_PROBE adb"
        ;;
    buy_do)
        stage buy
        ui_step andar_district_buy.lua
        show "TSODTL_PROBE adb"
        ;;
    buy_attach)
        prop TSODTL_ANDAR_MODE "\"${1:-probe}\""
        stage attach
        mark
        run GameCore_Tuner andar_district_buy.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE adb"
        ;;
    cs)
        prop TSODTL_ANDAR_WAR "${1:-0}"
        mark
        run GameCore_Tuner andar_foreclosure_cs.lua 60 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE acs"
        ;;
    ledger)
        prop TSODTL_ANDAR_LABEL "\"${1:-r}\""
        mark
        run GameCore_Tuner andar_ledger_read.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE aled"
        ;;
    war)
        prop TSODTL_ANDAR_STEP "\"${1:?debtor_war | andar_war | peace}\""
        mark
        run GameCore_Tuner andar_war_step.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE awar"
        show "TSODTL_PROBE ax11 part=event"
        ;;
    pillage_setup)
        stage setup
        mark
        run GameCore_Tuner andar_pillage.lua 30 >/dev/null
        sleep "$GP_WAIT"
        show "TSODTL_PROBE apl"
        ;;
    pillage)
        stage pillage
        ui_step andar_pillage.lua
        show "TSODTL_PROBE apl"
        sleep 2
        show "TSODTL_PROBE ax11 part=event"
        ;;
    errors)
        uierrors || echo none
        ;;
    *)
        echo "unknown step $step, see the top of this file"
        exit 1
        ;;
esac
