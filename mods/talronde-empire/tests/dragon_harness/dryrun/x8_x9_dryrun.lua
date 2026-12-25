-- Stub-environment dry run of the X8, T33 and X9 probes and of the drive scripts. Run from the mod root (mods/talronde-empire):
--   luajit tests/dragon_harness/dryrun/x8_x9_dryrun.lua [-v]
-- It checks that every probe loads, calls only what the stub models, prints the rows the drive scripts and RUN.txt judge on, that the judging logic gives the
-- expected values on a hand-made world, and that the drive scripts run through a stand-in tuner. It does NOT prove engine behaviour: the stub's answers (what
-- SetPromotion accepts, whether the engine expels a unit, what the envoy state hides, the damage curve) are assumptions, only the game's Lua.log answers them.
local VERBOSE = arg and arg[1] == "-v"
local S = dofile("tests/dragon_harness/dryrun/stub_env.lua")
local PROBES = "tests/probes/"
local checks, fails = 0, 0
local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 print("FAIL  " .. msg) elseif VERBOSE then print("ok    " .. msg) end
end

local function parse(lines)
    local rows = {}
    for _, line in ipairs(lines) do
        local f = {}
        for k, v in line:gmatch("(%w+)=(%S+)") do f[k] = v end
        f.__id = line:match("TSODTL_PROBE (%S+)")
        rows[#rows + 1] = f
    end
    return rows
end
local function find(rows, part, pred)
    local out = {}
    for _, r in ipairs(rows) do if r.part == part and (pred == nil or pred(r)) then out[#out + 1] = r end end
    return out
end
local function first(rows, part, pred) return find(rows, part, pred)[1] end

-- a session: one world, probes run in order, every Gameplay / UI call returns its parsed rows
local function session(cfg)
    local W = S.new(cfg)
    local ses = { W = W }
    function ses.gp(file, cmd, props)
        for k, v in pairs(props or {}) do W.props[k] = v end
        if cmd then W.props.TSODTL_X8_CMD = cmd end
        local lines = S.run(W, PROBES .. file, "gp")
        if VERBOSE then for _, l in ipairs(lines) do print("    | " .. l) end end
        return parse(lines)
    end
    function ses.ui(file, cmd, props)
        for k, v in pairs(props or {}) do W.props[k] = v end
        if cmd then W.props.TSODTL_X8_CMD = cmd end
        local lines = S.run(W, PROBES .. file, "ui")
        if VERBOSE then for _, l in ipairs(lines) do print("    | " .. l) end end
        return parse(lines)
    end
    return ses
end

print("== X8 world")
local s = session()
local rows = s.gp("x8_world.lua")
check(first(rows, "players") ~= nil and first(rows, "players").pid == "0" and first(rows, "players").opp == "1", "world: players 0 and 1")
check(first(rows, "plot", function(r) return r.what == "a" end) ~= nil and first(rows, "plot", function(r) return r.what == "e" end) ~= nil, "world: plots a and e")
check(first(rows, "border").pairs == "3", "world: three border pairs")
check(first(rows, "plot", function(r) return r.what == "minor" end) ~= nil, "world: city-state plot found")
check(first(rows, "world").ok == "true", "world: ok=true")
local o1, i1 = first(rows, "plot", function(r) return r.what == "o1" end), first(rows, "plot", function(r) return r.what == "i1" end)
check(o1 and i1 and o1.owner ~= "1" and i1.owner == "1", "world: pair 1 is outside / inside the opponent's border")
check(tonumber(first(rows, "plot", function(r) return r.what == "a" end).x) <= 9, "world: plot a is near the capital")

print("== X8 route A (default stub: everything inherited)")
local r = s.gp("x8_unit.lua", "make", { TSODTL_X8_ROUTE = "A", TSODTL_X8_DMG = 40, TSODTL_X8_MOVES = 1, TSODTL_X8_STASH = 0 })
check(first(r, "make").ok == "true", "make: ok")
check(first(r, "step", function(x) return x.what == "damage" end).got == "40", "make: damage 40")
check(first(r, "step", function(x) return x.what == "moves" end).got == "1", "make: one move left")
check(first(r, "step", function(x) return x.what == "xp" end).after == "15", "make: xp granted")
check(first(r, "step", function(x) return x.what == "promo" end).has == "true", "make: promotion set")
check(first(r, "step", function(x) return x.what == "promo_result" end).form == "index", "make: SetPromotion index form works in the stub")
local snap = first(r, "snap")
check(snap.props:find("NUM:7") and snap.props:find("STR:abc"), "make: FORM_ properties on the unit")
local u = s.ui("x8_ui.lua", "snap")
check(first(u, "snap_ui").level == "2" and first(u, "snap_ui").promoList == "BATTLECRY", "ui snap: level 2 and promotion list")
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "ENVOY" })
local cmp = first(r, "cmp")
check(cmp.label == "swap_ENVOY" and cmp.dmgOk == "true" and cmp.movesOk == "true" and cmp.xpOk == "true" and cmp.promoOk == "true" and cmp.propsOk == "true", "swap ENVOY: all inherited")
check(cmp.idNew == "true", "swap ENVOY: the unit id changes")
u = s.ui("x8_ui.lua", "snap")
check(first(u, "snap_ui").promoList == "BATTLECRY", "ui snap after swap: promotion list kept")
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "DRAGON" })
cmp = first(r, "cmp")
check(cmp.label == "swap_DRAGON" and cmp.dmgOk == "true" and cmp.movesOk == "true" and cmp.xpOk == "true" and cmp.promoOk == "true", "swap DRAGON: all inherited")
r = s.gp("x8_unit.lua", "kill")
check(first(r, "kill").ok == "true", "kill: ok")

print("== X8 route A (stub that loses XP on the envoy, refuses stacking, takes the promotion by hash)")
s = session({ envoyNoXp = true, refuseStack = true, promoByHash = true })
s.gp("x8_world.lua")
r = s.gp("x8_unit.lua", "make", { TSODTL_X8_ROUTE = "A", TSODTL_X8_DMG = 40, TSODTL_X8_MOVES = 1, TSODTL_X8_STASH = 0 })
check(first(r, "step", function(x) return x.what == "promo_result" end).form == "hash", "make: promotion by hash when the index form errors")
check(find(r, "step", function(x) return x.what == "promo" and x.call == "ERR" end)[1] ~= nil, "make: the failed index form is logged")
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "ENVOY" })
cmp = first(r, "cmp")
check(cmp.xpOk == "false" and cmp.promoOk == "true" and cmp.dmgOk == "true", "swap ENVOY: XP lost is reported as xpOk=false")
check(first(r, "step", function(x) return x.what == "place_on_old_tile" end) ~= nil or first(r, "spawn", function(x) return x.call == "InitUnitValidAdjacentHex" end) ~= nil, "swap: stack refusal goes through the adjacent-hex spawn")
s.gp("x8_unit.lua", "kill")
s.gp("x8_unit.lua", "make", { TSODTL_X8_STASH = 1 })
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "ENVOY", TSODTL_X8_STASH = 1 })
local envoy = first(r, "snap")
check(envoy.props:find("NUM:7"), "stash: FORM_ properties carried to the envoy")
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "DRAGON", TSODTL_X8_STASH = 1 })
cmp = first(r, "cmp")
check(first(r, "step", function(x) return x.what == "restore_from_props" end) ~= nil, "stash: restore step printed")
check(cmp.label == "swap_DRAGON_stash" and cmp.xpOk == "true" and cmp.promoOk == "true", "stash: XP and promotion restored on the dragon leg")

print("== X8 route B")
s = session()
s.gp("x8_world.lua")
r = s.gp("x8_unit.lua", "make", { TSODTL_X8_ROUTE = "B", TSODTL_X8_DMG = 40, TSODTL_X8_MOVES = 1 })
check(first(r, "snap").formDragon == "1", "route B make: the dragon-form ability is on")
r = s.gp("x8_unit.lua", "war")
check(first(r, "war").atWar == "true" and first(r, "war").enemy ~= nil, "war: declared, enemy unit on plot E")
u = s.ui("x8_ui.lua", "targets")
local t = first(u, "targets")
check(t.enemyInReachableTargets == "true" and t.moveToEnemy == "true", "targets (dragon form): the enemy can be attacked")
r = s.gp("x8_unit.lua", "form", { TSODTL_X8_TARGET = "ENVOY" })
cmp = first(r, "cmp")
check(cmp.label == "form_ENVOY" and cmp.dmgOk == "true" and cmp.xpOk == "true" and cmp.promoOk == "true" and cmp.propsOk == "true" and cmp.idNew == "false", "form ENVOY: one unit, everything kept")
check(cmp.combatOld == "20" and cmp.combatNew == "20" and cmp.maxMovesOld == "3" and cmp.maxMovesNew == "2", "form ENVOY: Combat unchanged, one move less")
check(cmp.simCSOld == "20", "form: preview strength read against the enemy")
u = s.ui("x8_ui.lua", "targets")
t = first(u, "targets")
check(t.enemyInReachableTargets == "false" and t.moveToEnemy == "false", "targets (envoy form): no attack target")
r = s.gp("x8_unit.lua", "form", { TSODTL_X8_TARGET = "DRAGON" })
check(first(r, "cmp").label == "form_DRAGON", "form DRAGON: back")

print("== T33 gate and expulsion")
s = session()
s.gp("x8_world.lua")
r = s.gp("x8_t33.lua", "rule")
local rules = {}
for _, row in ipairs(find(r, "rule")) do rules[row.plot] = row end
check(rules.opponent.forbid == "true" and rules.own_free.forbid == "false" and rules.neutral.forbid == "false" and rules.own_city.forbid == "false", "rule at peace: only the opponent's plot is forbidden")
check(rules.minor.forbid == "true" and rules.minor.ownerKind == "minor", "rule at peace: city-state land is forbidden too")
check(rules.opponent.openBorders == "nomethod", "rule: open borders print nomethod, not an error")
u = s.ui("x8_ui.lua", "diplo")
check(first(u, "diplo", function(x) return x.what == "opponent" end).openBordersFromOpp == "nomethod", "ui diplo: the unreadable fields are logged")
s.gp("x8_unit.lua", "make", { TSODTL_X8_ROUTE = "A", TSODTL_X8_DMG = 0, TSODTL_X8_MOVES = 2 })
r = s.gp("x8_unit.lua", "goto", { TSODTL_X8_GOTO = "I1" })
check(first(r, "goto").owner == "1" and first(r, "goto").onTarget == "true", "goto: the unit stands on the opponent's plot")
local before = 0
for _ in pairs(s.W.units) do before = before + 1 end
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "DRAGON" })
local after = 0
for _ in pairs(s.W.units) do after = after + 1 end
check(first(r, "swap").forbid == "true" and first(r, "swap").ownerKind == "major" and before == after, "swap DRAGON on foreign land at peace: refused, no unit made")
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "ENVOY" })
check(first(r, "cmp") ~= nil, "swap ENVOY on foreign land at peace: allowed")
s.gp("x8_unit.lua", "kill")
r = s.gp("x8_t33.lua", "units")
check(#find(r, "units", function(x) return x.placed == "true" end) == 3, "t33 units: three units placed")
local reach = s.ui("x8_ui.lua", "reach")
local byUnit = {}
for _, row in ipairs(find(reach, "reach")) do byUnit[row.unit] = row end
check(tonumber(byUnit.E.foreignPlots) > 0 and byUnit.M.foreignPlots == "0", "t33 reach: the envoy reaches foreign plots, the military control does not")
local enter = s.ui("x8_ui.lua", "enter")
local ent = {}
for _, row in ipairs(find(enter, "enter")) do ent[row.unit] = row end
check(ent.E.request == "true" and ent.M.canMove == "false", "t33 enter: the envoy moves in, the military control is refused")
r = s.gp("x8_t33.lua", "entered")
local inside = {}
for _, row in ipairs(find(r, "entered")) do inside[row.unit] = row.inside end
check(inside.E == "true" and inside.M == "false" and inside.B == "true", "t33 entered: E and B inside, M outside")
S.endTurn(s.W)
r = s.gp("x8_t33.lua", "after")
local ex = {}
for _, row in ipairs(find(r, "after")) do ex[row.unit] = row.expelled end
check(ex.E == "false" and ex.B == "false" and ex.M == "never_entered", "t33 after (real move): human forms stay, M never entered")
s.gp("x8_t33.lua", "place")
S.endTurn(s.W)
r = s.gp("x8_t33.lua", "after")
ex = {}
for _, row in ipairs(find(r, "after")) do ex[row.unit] = row.expelled end
check(ex.E == "false" and ex.B == "false" and ex.M == "true", "t33 after (placed): M expelled, E and B stay")
s.gp("x8_t33.lua", "clear")
local s2 = session({ expelB = true })
s2.gp("x8_world.lua")
s2.gp("x8_t33.lua", "units")
s2.gp("x8_t33.lua", "place")
S.endTurn(s2.W)
r = s2.gp("x8_t33.lua", "after")
ex = {}
for _, row in ipairs(find(r, "after")) do ex[row.unit] = row.expelled end
check(ex.B == "true" and ex.E == "false", "t33 after: a route-B unit that is expelled shows expelled=true")
s.gp("x8_unit.lua", "war")
r = s.gp("x8_t33.lua", "rule")
rules = {}
for _, row in ipairs(find(r, "rule")) do rules[row.plot] = row end
check(rules.opponent.forbid == "false" and rules.opponent.atWar == "true", "rule at war: the opponent's plot is open")
s.gp("x8_unit.lua", "make", { TSODTL_X8_ROUTE = "A", TSODTL_X8_DMG = 0, TSODTL_X8_MOVES = 2 })
s.gp("x8_unit.lua", "goto", { TSODTL_X8_GOTO = "I1" })
r = s.gp("x8_unit.lua", "swap", { TSODTL_X8_TARGET = "DRAGON" })
check(first(r, "swap").forbid == "false" and first(r, "cmp") ~= nil, "swap DRAGON at war on foreign land: allowed")
r = s.gp("x8_unit.lua", "bogus")
check(first(r, "unit").err == "unknown_cmd", "unknown command reported")

print("== X9 dragon and stimulant strength")
s = session()
r = s.gp("x9_cs_eras.lua")
check(first(r, "summary").cases == "28" and first(r, "summary").bad == "0", "x9: 28 cases, bad=0 with the F7 stub")
check(#find(r, "eras") == 9, "x9: nine eras listed")
check(first(r, "era").gameEra == "0" and first(r, "era").playerEraA == "0" and first(r, "era").same == "true", "x9: both era readings")
check(first(r, "moves").moveGain == "1", "x9: the stimulant gives one move")
local c = first(r, "case", function(x) return x.step == "6" and x.mode == "stim" end)
check(c.aCS == "93" and c.aMod == "7" and c.dCS == "85", "x9 step 6 stim: 85 + 8 base, 7 modifier, defender 85")
c = first(r, "case", function(x) return x.step == "3" and x.mode == "mod" end)
check(c.aCS == "55" and c.aMod == "8" and c.dmgToD == c.expD, "x9 step 3 mod: base 55, modifier 8")
c = first(r, "case", function(x) return x.step == "0" and x.mode == "anchor" end)
check(c.dmgToD == "30" and c.dmgToA == "30", "x9 anchor: equal strength gives 30 / 30")
s = session({ f7Skew = 3 })
r = s.gp("x9_cs_eras.lua")
check(tonumber(first(r, "summary").bad) > 0, "x9: a damage curve that is off by 3 is caught")
s = session()
r = s.gp("x9_cs_eras.lua", nil, { TSODTL_X9_SETERA = 2 })
check(first(r, "era_set").call == "ok" and first(r, "era_set").playerEraA == "2" and first(r, "era_set").gameEra == "0", "x9: SETERA moves the player era only")
check(s.W.eraPlayer[0] == 0, "x9: the player era is restored at the end")
local w2 = session()
w2.W.war = true
w2.W.met["0:1"], w2.W.met["1:0"] = true, true
r = w2.gp("x9_cs_eras.lua")
check(first(r, "setup").atWar == "true", "x9: war already on is fine")

print("== drive scripts through the stand-in tuner")
local function sh(cmd)
    local p = io.popen(cmd .. " 2>&1")
    local text = p:read("*a")
    p:close()
    return text
end
local tmp = os.tmpname()
os.remove(tmp)
os.execute("mkdir -p " .. tmp)
local function drive(script, extraCfg)
    local env = string.format("STANDIN_STUB=%s/tests/dragon_harness/dryrun/stub_env.lua TUNER='bash ../../tools/harness/standin.sh' STANDIN_STATE=%s/state.lua LUALOG=%s/Lua.log ALL=%s/all.txt SETTLE=0 GP_WAIT=0 PASS_WAIT=0 STANDIN_CFG='%s' ",
        ".", tmp, tmp, tmp, extraCfg or "{}")
    os.remove(tmp .. "/state.lua") os.remove(tmp .. "/all.txt") os.execute("> " .. tmp .. "/Lua.log")
    return sh(env .. "bash tests/dragon_harness/drive/" .. script)
end
local out = drive("x8_drive.sh all")
check(out:find("verdict route A: damage, moves, XP, promotions and FORM_%* are inherited", 1) ~= nil, "x8_drive: verdict line for the default stub")
check(out:find("swap_ENVOY") and out:find("swap_DRAGON_stash") and out:find("form_ENVOY") and out:find("form_DRAGON"), "x8_drive: the table lists all four swap and form rows")
check(out:find("ui errors:\nnone", 1, true) ~= nil, "x8_drive: no ui errors")
out = drive("x8_drive.sh all", "{envoyNoXp=true}")
check(out:find("NOT everything is inherited", 1, true) ~= nil, "x8_drive: a lost field turns the verdict")
out = drive("t33_drive.sh")
check(out:find("expelled=true", 1, true) ~= nil and out:find("unit=M", 1, true) ~= nil, "t33_drive: expulsion rows printed")
check(out:find("plot=opponent") and out:find("forbid=true") and out:find("forbid=false"), "t33_drive: gate rows printed")
out = drive("x9_drive.sh")
check(out:find("part=summary cases=28 bad=0", 1, true) ~= nil, "x9_drive: summary")
check(select(2, out:gsub("part=eras ", "")) == 9, "x9_drive: each era row printed once")
check(out:find("moveGain=1", 1, true) ~= nil, "x9_drive: move gain row")
os.execute("rm -rf " .. tmp)

print(string.format("%d checks, %d failed", checks, fails))
os.exit(fails == 0 and 0 or 1)
