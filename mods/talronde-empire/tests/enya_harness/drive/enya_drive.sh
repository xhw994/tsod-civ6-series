#!/bin/bash
# Enya live checks (#77, T15, T45/T46 live half). Fresh game with the main mod and the harness (../RUN.txt), slot 0 = LEADER_TSOD_TALRONDE_ENYA, slot 1 = LEADER_TSOD_TALRONDE_ANDAR.
#   bash .../enya_drive.sh world       who is who (Enya's id, the foreign majors); the other stages run it themselves when needed
#   bash .../enya_drive.sh tourism     the tourism target probe: who gains from the percent modifiers, in which direction (T15, special deliverable of WP7); passes turns
#   bash .../enya_drive.sh sanct       overflow Amenities become culture and tourism of the city (ledger written by Scripts/TsoDTL_Enya.lua); passes turns
#   bash .../enya_drive.sh shield      the Eternal Great Shield: strength and healing inside and outside the borders; passes one turn
#   bash .../enya_drive.sh cold        snow and tundra yields and the appeal of cold cities; founds one city; passes one turn
#   bash .../enya_drive.sh projects    the ceremony is not offered to Enya (control: Andar)
#   bash .../enya_drive.sh sample      T15: passes TURNS (default 20) turns SAMPLES (default 1) times and prints Enya's tourism against the median of the other majors, to set beside
#                                      balance-analysis.md 5.8 (a long run on its own game; the stage never fails)
#   bash .../enya_drive.sh all         every stage in this order: projects, tourism, sanct, cold, shield (shield declares war, so it is last)
# Every stage prints the rows it read and then "verdict" lines: ok=true means the expected value was read, ok=false means it was not, unknown=true means the reading
# itself failed (nomethod, ERR, no row) and the stage proves nothing for that line. Rows and verdicts are in $ALL too (printed at the end).
. "$(dirname "$0")/common.sh"
STAGE=${1:-all}
mark
START=$LOGSTART
FAILS=0
UNKNOWN=0

# verdict <name> <ok|bad|unknown> <detail>
verdict() {
    case "$2" in
        ok) echo "verdict $1 ok=true $3" ;;
        bad) echo "verdict $1 ok=false $3"; FAILS=$((FAILS + 1)) ;;
        *) echo "verdict $1 unknown=true $3"; UNKNOWN=$((UNKNOWN + 1)) ;;
    esac
}
# near <value> <target> <tolerance>: yes when |value - target| <= tolerance, "nan" when value is not a number
near() { awk -v v="$1" -v t="$2" -v e="$3" 'BEGIN { if (v !~ /^-?[0-9.]+$/) { print "nan" } else { d = v - t; if (d < 0) d = -d; print (d <= e ? "yes" : "no") } }'; }
# judge <name> <value> <target> <tolerance>: verdict from near
judge() {
    case "$(near "$2" "$3" "$4")" in
        yes) verdict "$1" ok "value=$2 want=$3" ;;
        no) verdict "$1" bad "value=$2 want=$3" ;;
        *) verdict "$1" unknown "value=$2 want=$3" ;;
    esac
}

ENYA=""; FOREIGN=""
world() {
    step world
    ENYA=$(grep -F "TSODTL_PROBE enya part=world" "$ALL" | tail -n 1 | field enya)
    FOREIGN=$(grep -F "TSODTL_PROBE enya part=player id=" "$ALL" | grep -o " id=[0-9]*" | sed 's/ id=//' | awk -v e="$ENYA" '!s[$0]++ && $0 != e' | tr '\n' ' ')
    CAPCITY=$(grep -F "TSODTL_PROBE enya part=player id=$ENYA " "$ALL" | tail -n 1 | field capCity)
    echo "enya=$ENYA foreign=$FOREIGN capital city=$CAPCITY"
    [ -n "$ENYA" ] || { echo "no Enya player: slot 0 must be LEADER_TSOD_TALRONDE_ENYA and the main mod enabled"; exit 1; }
}

# ---------------------------------------------------------------- projects (T46)
stage_projects() {
    world
    local andar
    andar=$(grep -F "TSODTL_PROBE enya part=player id=" "$ALL" | grep -F "LEADER_TSOD_TALRONDE_ANDAR" | grep -o " id=[0-9]*" | sed 's/ id=//' | head -n 1)
    step tech "$ENYA"
    [ -n "$andar" ] && step tech "$andar"
    run InGame enya_projects.lua 30 >/dev/null
    sleep "$SETTLE"
    rows "TSODTL_PROBE enyap part=project" | tee -a "$ALL"
    mark
    local line
    line=$(grep -F "TSODTL_PROBE enyap part=project player=$ENYA " "$ALL" | tail -n 1)
    if [ "$(echo "$line" | field hasTech)" = "true" ] && [ "$(echo "$line" | field canProduce)" = "false" ] && [ "$(echo "$line" | field listed)" = "0" ]; then
        verdict "enya_no_ceremony" ok "(hasTech=true canProduce=false listed=0)"
    elif [ "$(echo "$line" | field hasTech)" != "true" ] || [ -z "$line" ]; then
        verdict "enya_no_ceremony" unknown "hasTech=$(echo "$line" | field hasTech) (the unlock tech did not arrive)"
    else
        verdict "enya_no_ceremony" bad "canProduce=$(echo "$line" | field canProduce) listed=$(echo "$line" | field listed)"
    fi
    if [ -n "$andar" ]; then
        line=$(grep -F "TSODTL_PROBE enyap part=project player=$andar " "$ALL" | tail -n 1)
        if [ "$(echo "$line" | field canProduce)" = "true" ]; then
            verdict "andar_control_has_ceremony" ok "(control: the unlock reaches another Talronde leader)"
        else
            verdict "andar_control_has_ceremony" unknown "canProduce=$(echo "$line" | field canProduce) hasTech=$(echo "$line" | field hasTech) (the control must be true or the Enya line proves nothing)"
        fi
    fi
}

# ---------------------------------------------------------------- tourism (T15, WP7 special deliverable)
# per-turn gain of tourists visiting a from b between two labels, as a number
tgain() { awk -v x="$(pairval "$1" "$3" "$4" touristsFrom)" -v y="$(pairval "$2" "$3" "$4" touristsFrom)" 'BEGIN { if (x == "" || y == "") print "nan"; else print y - x }'; }
stage_tourism() {
    world
    set -- $FOREIGN
    local f1=$1 f2=${2:-$1}
    echo "--- a: the same base for every player (+40 tourism per City Center), one turn"
    step base
    look a0
    turns 1
    look a1
    for p in $ENYA $FOREIGN; do echo "tourism a0 player=$p $(val a0 "$p" tourism)  a1 $(val a1 "$p" tourism)"; done
    echo "--- b: +25% of its own tourism on foreign player $f1 only (PROBE_PCT_25, no condition)"
    step pct "$f1"
    look b0
    turns 1
    look b1
    for p in $ENYA $FOREIGN; do
        echo "tourism player=$p a1=$(val a1 "$p" tourism) b0=$(val b0 "$p" tourism) b1=$(val b1 "$p" tourism)"
    done
    for p in $ENYA $FOREIGN; do
        if [ "$p" = "$f1" ]; then judge "b_pct_acts_on_owner_player_$p" "$(pct "$(val a1 "$p" tourism)" "$(val b1 "$p" tourism)")" 25 1.5
        else judge "b_pct_leaves_player_$p" "$(pct "$(val a1 "$p" tourism)" "$(val b1 "$p" tourism)")" 0 0.1; fi
    done
    echo "--- b: tourists per turn (visiting a, from b), the turn with the modifier against the turn without"
    for a in $ENYA $FOREIGN; do
        for b in $ENYA $FOREIGN; do
            [ "$a" = "$b" ] && continue
            echo "tourists visiting=$a from=$b base=$(tgain a0 a1 "$a" "$b") withPct=$(tgain a1 b1 "$a" "$b") ratio=$(awk -v x="$(tgain a0 a1 "$a" "$b")" -v y="$(tgain a1 b1 "$a" "$b")" 'BEGIN { if (x + 0 == 0) print "n/a"; else printf "%.2f", y / x }')"
        done
    done
    echo "--- c: the branch ledger on Enya's capital through the leader trait (digits written directly, then by the script)"
    step bits 25
    look c0
    step bits 0
    look c1
    judge "c_digits_on_enya_percent" "$(pct "$(val a1 "$ENYA" tourism)" "$(val c0 "$ENYA" tourism)")" 25 1.5
    judge "c_digits_off_back_to_base" "$(pct "$(val a1 "$ENYA" tourism)" "$(val c1 "$ENYA" tourism)")" 0 0.1
    for p in $FOREIGN; do judge "c_digits_leave_foreign_player_$p" "$(pct "$(val b1 "$p" tourism)" "$(val c0 "$p" tourism)")" 0 0.1; done
    local n=0
    for p in $FOREIGN; do n=$((n + 1)); done
    step nations "$n"
    turns 1
    look c2
    echo "script: nations=$n of $n foreign majors, branchPct read $(grep -F ' label=c2 part=enya' "$ALL" | tail -n 1 | field branchPct)"
    judge "c_script_full_coverage_percent" "$(pct "$(val a1 "$ENYA" tourism)" "$(val c2 "$ENYA" tourism)")" 25 1.5
    step nations 1
    turns 1
    look c3
    judge "c_script_one_nation_percent" "$(pct "$(val a1 "$ENYA" tourism)" "$(val c3 "$ENYA" tourism)")" "$(awk -v n="$n" 'BEGIN { if (n == 0) print 0; else printf "%d", 25 / n + 0.5 }')" 1.5
    step nations 0
    turns 1
    look c4
    judge "c_script_no_nation_back_to_base" "$(pct "$(val a1 "$ENYA" tourism)" "$(val c4 "$ENYA" tourism)")" 0 0.1
    for a in $ENYA $FOREIGN; do
        for b in $ENYA $FOREIGN; do
            [ "$a" = "$b" ] && continue
            echo "tourists visiting=$a from=$b c1_to_c2=$(tgain c1 c2 "$a" "$b") c2_to_c3=$(tgain c2 c3 "$a" "$b") c3_to_c4=$(tgain c3 c4 "$a" "$b")"
        done
    done
    echo "--- d: the same +25% switched by a plot property on foreign player $f2 (PROBE_GATE_PCT attached to a player, not a trait)"
    step gate "$f2" 0
    look d0
    step gate "$f2" 1
    # the engine re-evaluates a plot-property requirement at the next turn start, not at once
    turns 1
    look d1
    step gate "$f2" 0
    turns 1
    look d2
    judge "d_gate_on_percent" "$(pct "$(val d0 "$f2" tourism)" "$(val d1 "$f2" tourism)")" 25 1.5
    judge "d_gate_off_back" "$(pct "$(val d0 "$f2" tourism)" "$(val d2 "$f2" tourism)")" 0 0.1
    echo "--- e: no open borders or trade routes needed (T46): the pair rows of the Enya player after the last turn"
    for b in $FOREIGN; do
        echo "enya visiting from=$b touristsFrom=$(pairval c4 "$ENYA" "$b" touristsFrom) openBorders=$(pairval c4 "$ENYA" "$b" openBorders) embassy=$(pairval c4 "$ENYA" "$b" embassy) met=$(pairval c4 "$ENYA" "$b" met)"
        echo "foreign visiting from=enya to=$b touristsFrom=$(pairval c4 "$b" "$ENYA" touristsFrom) openBorders=$(pairval c4 "$b" "$ENYA" openBorders) routes=$(val c4 "$ENYA" routes)"
    done
    for b in $FOREIGN; do
        if awk -v v="$(pairval c4 "$b" "$ENYA" touristsFrom)" 'BEGIN { exit !(v ~ /^[0-9.]+$/ && v + 0 > 0) }'; then
            verdict "e_tourists_reach_player_${b}_without_open_borders" ok "openBorders=$(pairval c4 "$b" "$ENYA" openBorders) routes=$(val c4 "$ENYA" routes)"
        else
            verdict "e_tourists_reach_player_${b}_without_open_borders" bad "touristsFrom=$(pairval c4 "$b" "$ENYA" touristsFrom)"
        fi
    done
}

# ---------------------------------------------------------------- sanctuary (T45 live half)
stage_sanct() {
    world
    echo "--- +10 Amenities (PROBE_AMENITY_10) push the capital past the Ecstatic threshold; Enya.lua turns the overflow into the ledger at the next turn start"
    look s0
    step amenity "$CAPCITY"
    turns 1
    look s1
    local pop amen need sanct expected
    pop=$(cityval s1 "$CAPCITY" pop); amen=$(cityval s1 "$CAPCITY" amenities); need=$(cityval s1 "$CAPCITY" needed); sanct=$(cityval s1 "$CAPCITY" sanct)
    expected=$(awk -v a="$amen" -v p="$pop" 'BEGIN { o = a - int((p + 1) / 2) - 5; if (o < 0) o = 0; v = 3 * o; if (v > 127) v = 127; print v }')
    echo "city $CAPCITY pop=$pop amenities=$amen needed=$need sanctValue=$sanct expectedBy3PerPoint=$expected"
    judge "sanct_value_is_3_per_overflow_point" "$sanct" "$expected" 0.1
    judge "sanct_culture_gain" "$(awk -v a="$(cityval s0 "$CAPCITY" cultureYield)" -v b="$(cityval s1 "$CAPCITY" cultureYield)" 'BEGIN { print b - a }')" "$expected" 0.6
    judge "sanct_tourism_gain" "$(awk -v a="$(cityval s0 "$CAPCITY" tourism)" -v b="$(cityval s1 "$CAPCITY" tourism)" 'BEGIN { print b - a }')" "$expected" 0.6
}

# ---------------------------------------------------------------- cold lands (T46)
cold() { prop TSODTL_ENYA_LABEL "\"$1\""; run "${2:-InGame}" enya_cold.lua 30 >/dev/null; sleep "$SETTLE"; rows "TSODTL_PROBE enyac label=$1 " | tee -a "$ALL"; mark; }
stage_cold() {
    world
    step cold_city
    local city
    city=$(grep -F "TSODTL_PROBE enya part=cold_city" "$ALL" | tail -n 1 | field city)
    step samples
    turns 1
    cold k0 InGame
    cold k0gp GameCore_Tuner
    local bad=0 seen=0
    for t in $(grep -F " label=k0 part=pair " "$ALL" | field terrain); do
        seen=$((seen + 1))
        line=$(grep -F " label=k0 part=pair terrain=$t " "$ALL" | tail -n 1)
        if [ "$(echo "$line" | field cultureOk)" = "true" ] && [ "$(echo "$line" | field productionOk)" = "true" ]; then
            verdict "cold_yield_$t" ok "cultureDiff=$(echo "$line" | field cultureDiff) productionDiff=$(echo "$line" | field productionDiff) foodDiff=$(echo "$line" | field foodDiff)"
        else
            verdict "cold_yield_$t" bad "cultureDiff=$(echo "$line" | field cultureDiff) productionDiff=$(echo "$line" | field productionDiff)"
        fi
    done
    [ "$seen" -gt 0 ] || verdict "cold_yield_pairs" unknown "no pair rows: samples did not set terrain (see part=sample rows), compare the part=scan rows instead"
    echo "cold flag of the new city $city after the turn start (Gameplay reading): $(grep -F ' label=k0gp part=appeal ' "$ALL" | grep -F " city=$city " | tail -n 1 | field cold)"
    step cold_flag "$city" 0
    cold k1 InGame
    step cold_flag "$city" 1
    cold k2 InGame
    local m1 m2
    m1=$(grep -F " label=k1 part=appeal city=$city " "$ALL" | tail -n 1 | field meanAppeal)
    m2=$(grep -F " label=k2 part=appeal city=$city " "$ALL" | tail -n 1 | field meanAppeal)
    echo "appeal of city $city: mean with flag 0 = $m1, with flag 1 = $m2"
    judge "cold_city_appeal_plus_2" "$(awk -v a="$m1" -v b="$m2" 'BEGIN { if (a == "" || b == "" || a == "nil" || b == "nil") print "nan"; else printf "%.2f", b - a }')" 2 0.1
}

# ---------------------------------------------------------------- Eternal Great Shield (T45 live half)
shield() { prop TSODTL_ENYA_SH "\"$1\""; run GameCore_Tuner enya_shield.lua 60 >/dev/null; sleep "${GP_WAIT:-1}"; rows "TSODTL_PROBE enyas part=" | tee -a "$ALL"; mark; }
srow() { grep -F "TSODTL_PROBE enyas part=$1 case=$2 " "$ALL" | { [ -n "$3" ] && grep -F -- "$3" || cat; } | tail -n 1; }
stage_shield() {
    world
    shield make
    shield sim
    if grep -F "TSODTL_PROBE enyas part=sim" "$ALL" | grep -qv "err=none"; then
        echo "--- the preview did not answer; declaring war (Enya on the first foreign major) and again"
        shield war
        shield sim
    fi
    for c in in out foreign; do
        echo "ability $c: $(srow unit $c | field ability)"
    done
    turns 1
    shield read
    for d in def att; do
        local ein eout efor
        ein=$(srow sim in " dir=$d" | field eMod); eout=$(srow sim out " dir=$d" | field eMod); efor=$(srow sim foreign " dir=$d" | field eMod)
        judge "shield_strength_in_own_territory_dir_$d" "$(awk -v a="$ein" -v b="$eout" 'BEGIN { if (a == "" || b == "") print "nan"; else print a - b }')" 5 0.1
        judge "shield_no_strength_in_foreign_territory_dir_$d" "$(awk -v a="$efor" -v b="$eout" 'BEGIN { if (a == "" || b == "") print "nan"; else print a - b }')" 0 0.1
    done
    local hin hout hfor
    hin=$(srow read in | field healed); hout=$(srow read out | field healed); hfor=$(srow read foreign | field healed)
    echo "healed in=$hin out=$hout foreign=$hfor (official rates: own 15, neutral 10, enemy 5)"
    judge "shield_heal_gap_own_vs_neutral" "$(awk -v a="$hin" -v b="$hout" 'BEGIN { if (a == "" || b == "") print "nan"; else print a - b }')" 15 0.1
    judge "shield_heal_in_own_territory" "$hin" 25 0.1
    shield clean
}

# ---------------------------------------------------------------- T15 sampling
stage_sample() {
    world
    local i t n ecstatic sanct median
    for i in $(seq 1 "${SAMPLES:-1}"); do
        turns "${TURNS:-20}"
        t=$(turn_now)
        look "t$t"
        median=$(for p in $FOREIGN; do val "t$t" "$p" tourism; done | sort -n | awk '{ a[NR] = $1 } END { if (NR == 0) print "n/a"; else if (NR % 2) print a[(NR + 1) / 2]; else print (a[NR / 2] + a[NR / 2 + 1]) / 2 }')
        ecstatic=$(grep -F " label=t$t part=city " "$ALL" | grep -c ' sanct=[1-9]')
        sanct=$(grep -F " label=t$t part=city " "$ALL" | field sanct | awk '{ s += $1 } END { print s + 0 }')
        echo "T15 turn=$t enyaTourism=$(val "t$t" "$ENYA" tourism) medianOfOthers=$median ratio=$(awk -v a="$(val "t$t" "$ENYA" tourism)" -v b="$median" 'BEGIN { if (b + 0 == 0 || b == "n/a") print "n/a"; else printf "%.2f", a / b }') citiesWithOverflow=$ecstatic sanctuaryValueSum=$sanct branchPct=$(grep -F " label=t$t part=enya" "$ALL" | tail -n 1 | field branchPct)"
    done
}

case "$STAGE" in
    world) world ;;
    projects) stage_projects ;;
    tourism) stage_tourism ;;
    sanct) stage_sanct ;;
    cold) stage_cold ;;
    shield) stage_shield ;;
    sample) stage_sample ;;
    all) stage_projects; stage_tourism; stage_sanct; stage_cold; stage_shield ;;
    *) echo "stage: world | projects | tourism | sanct | cold | shield | sample | all"; exit 1 ;;
esac
LOGSTART=$START
echo "--- engine-side errors that mention the probes: $(uierrors | wc -l)"
uierrors | head -n 8
echo "--- summary: failed=$FAILS unknown=$UNKNOWN (rows of this run: $ALL)"
[ "$FAILS" -eq 0 ]
