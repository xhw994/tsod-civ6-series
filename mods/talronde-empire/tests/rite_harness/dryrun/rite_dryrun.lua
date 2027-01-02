-- Dry run of the rite probes and drive scripts in the stub environment (stub_env.lua). Run from the mod root:
--   cd mods/talronde-empire && luajit tests/rite_harness/dryrun/rite_dryrun.lua
-- Expected: "N checks, 0 failed". The stub proves the probe logic and the drive scripts, never an engine behaviour (impl-plan 0.4).
local S = dofile("tests/rite_harness/dryrun/stub_env.lua")
local PROBES = "tests/probes/"
local checks, failed = 0, 0
local function check(name, cond, detail)
    checks = checks + 1
    if not cond then
        failed = failed + 1
        print("FAIL " .. name .. (detail and (" : " .. tostring(detail)) or ""))
    end
end

-- rows of one probe id ("rx9", "rt11" ...) out of printed lines
local function parse(lines, id)
    local out = {}
    for _, l in ipairs(lines) do
        local rest = l:match("^TSODTL_PROBE " .. id .. " (.*)$")
        if rest then
            local r = { _raw = rest }
            for k, v in rest:gmatch("(%S+)=(%S+)") do r[k] = v end
            out[#out + 1] = r
        end
    end
    return out
end
local function find(rows, part, k, v)
    for _, r in ipairs(rows) do
        if r.part == part and (k == nil or r[k] == v) then return r end
    end
end
local function all(rows, part)
    local l = {}
    for _, r in ipairs(rows) do if r.part == part then l[#l + 1] = r end end
    return l
end
local function go(W, file, state, props)
    for k, v in pairs(props or {}) do W.props[k] = v end
    return S.run(W, PROBES .. file, state or "gp")
end

-- every probe compiles and starts with its header
for _, f in ipairs({ "rite_x9_setup", "rite_x9_read", "rite_x9_ui", "rite_x10_gp", "rite_x10_ui", "rite_t11_model", "rite_t11_step", "rite_t11_attack", "rite_t12_sacrifice", "rite_endturn" }) do
    local fh = io.open(PROBES .. f .. ".lua", "r")
    check(f .. " exists", fh ~= nil)
    if fh then
        local head = fh:read("*a")
        fh:close()
        check(f .. " header states State, Run and Output", head:find("State:", 1, true) and head:find("Run:", 1, true) and head:find("Output:", 1, true) ~= nil)
        check(f .. " compiles", loadfile(PROBES .. f .. ".lua") ~= nil)
    end
end

-- ---------------------------------------------------------------- X9
do
    local W = S.new({})
    local rows = parse(go(W, "rite_x9_setup.lua"), "rx9")
    check("x9 setup ok", find(rows, "setup") and find(rows, "setup").ok == "true")
    check("x9 four groups", find(rows, "setup").groups == "4")
    check("x9 war setup against everybody else", find(rows, "war_setup").warDeclared == "3" and find(rows, "war_setup").neverPeaceSet == "3")
    check("x9 roles", find(rows, "roles").human == "0" and find(rows, "roles").exclusive == "2" and find(rows, "roles").free == "62" and find(rows, "roles").barb == "63")
    for _, name in ipairs({ "FREE", "BARB", "BARBI", "HORDE" }) do
        local g = find(rows, "group", "group", name)
        check("x9 group " .. name .. " placed", g and g.placed == "true")
    end
    check("x9 group properties", W.props["TSODTL_RITE_GROUPS"] == "FREE,BARB,BARBI,HORDE" and W.props["TSODTL_RITE_G_HORDE"] ~= nil)
    local read = parse(go(W, "rite_x9_read.lua"), "rx9")
    for _, name in ipairs({ "FREE", "BARB", "BARBI", "HORDE" }) do
        local v = find(read, "verdict", "group", name)
        check("x9 verdict " .. name, v and v.hostileAll == "true" and v.noPeaceAll == "true" and v.attackableAll == "true" and v.unknown == "0", v and v._raw)
    end
    check("x9 pairs per group", #all(read, "pair") == 15)
    check("x9 pair fields", find(read, "pair").war == "true/true" and find(read, "pair").sim == "true" and find(read, "pair").dmgToGroup ~= nil)
    local ui = parse(go(W, "rite_x9_ui.lua", "ui"), "rx9ui")
    check("x9 ui flags free", find(ui, "flags", "group", "FREE").isFree == "true")
    check("x9 ui flags minor/barbarian", find(ui, "flags", "group", "BARB").isBarbarian == "true" and find(ui, "flags", "group", "HORDE").isMajor == "true")
    check("x9 ui attack", find(ui, "attack_ui", "group", "HORDE").moveTo == "true" and find(ui, "attack_ui", "group", "HORDE").inReachable == "true")
    check("x9 ui loyalty", find(ui, "loyalty") ~= nil)

    -- control: the exclusive stand-in stays an ordinary AI (no war): the verdict must turn false
    local W2 = S.new({})
    W2.props["TSODTL_RITE_E_WAR"] = 0
    go(W2, "rite_x9_setup.lua")
    local r2 = parse(go(W2, "rite_x9_read.lua"), "rx9")
    local h = find(r2, "verdict", "group", "HORDE")
    check("x9 control without war: not hostile, attack needs a declaration", h.hostileAll == "false" and h.attackNowAll == "false", h._raw)
    check("x9 control: free cities still hostile", find(r2, "verdict", "group", "FREE").hostileAll == "true")
    -- a one-player-short game: no exclusive slot, the group is skipped
    local W3 = S.new({})
    W3.props["TSODTL_RITE_NOTHING"] = 1
end

-- ---------------------------------------------------------------- X10
do
    local W = S.new({})
    go(W, "rite_x9_setup.lua")
    local prep = parse(go(W, "rite_x10_gp.lua", "gp", { TSODTL_RITE_X10_CMD = "prepare" }), "rx10")
    check("x10 prepare: apostles placed with the conversion flag", #all(prep, "apostle") == 4 and find(prep, "apostle", "group", "BARB").convertsBarb == "true"
        and find(prep, "apostle", "group", "BARB").placed == "true" and find(prep, "apostle", "group", "BARB").adjacent == "true", find(prep, "apostle", "group", "BARB") and find(prep, "apostle", "group", "BARB")._raw)
    check("x10 prepare: card unlocked", find(prep, "prep").unlocked == "true" and find(prep, "prep").hasCivic == "true", find(prep, "prep") and find(prep, "prep")._raw)
    check("x10 prepare: before readings", #all(prep, "sim") == 4)
    local pol = parse(go(W, "rite_x10_ui.lua", "ui", { TSODTL_RITE_X10_CMD = "policy" }), "rx10ui")
    check("x10 policy equipped", find(pol, "policy").active == "true" and find(pol, "policy").slotUsed == "0", find(pol, "policy") and find(pol, "policy")._raw)
    check("x10 slots listed", #all(pol, "slots") == 2 and find(pol, "slots", "slot", "0").type == "SLOT_MILITARY")
    local sim = parse(go(W, "rite_x10_gp.lua", "gp", { TSODTL_RITE_X10_CMD = "sim" }), "rx10")
    local function delta(g) return tonumber(find(sim, "delta", "group", g).dAttEff) end
    check("x10 Discipline +5 against barbarians only", delta("BARB") == 5 and delta("BARBI") == 5 and delta("FREE") == 0 and delta("HORDE") == 0,
        table.concat({ delta("BARB"), delta("BARBI"), delta("FREE"), delta("HORDE") }, ","))
    check("x10 net strength difference with the card: 5 on plain barbarians, 0 with the stand-in ability", find(sim, "delta", "group", "BARB").netAfter == "5"
        and find(sim, "delta", "group", "BARBI").netAfter == "0" and find(sim, "delta", "group", "FREE").netAfter == "0")
    W.localPlayer = 0
    local conv = parse(go(W, "rite_x10_ui.lua", "ui", { TSODTL_RITE_X10_CMD = "convert" }), "rx10ui")
    check("x10 convert only starts next to barbarians", find(conv, "convert", "group", "BARB").canStart == "true" and find(conv, "convert", "group", "FREE").canStart == "false"
        and find(conv, "convert", "group", "HORDE").canStart == "false")
    local res = parse(go(W, "rite_x10_gp.lua", "gp", { TSODTL_RITE_X10_CMD = "result" }), "rx10")
    check("x10 result: barbarian group converted, others not", find(res, "result", "group", "BARB").converted == "true" and find(res, "result", "group", "FREE").converted == "false"
        and find(res, "result", "group", "HORDE").converted == "false", find(res, "result", "group", "BARB")._raw)
    check("x10 result: charge spent", find(res, "result", "group", "BARB").charges == "2")

    -- control: a faction that blocks both (the stub switches the conversion and the card off)
    local W2 = S.new({ convertWorks = false, policyWorks = false })
    go(W2, "rite_x9_setup.lua")
    go(W2, "rite_x10_gp.lua", "gp", { TSODTL_RITE_X10_CMD = "prepare" })
    go(W2, "rite_x10_ui.lua", "ui", { TSODTL_RITE_X10_CMD = "policy" })
    local s2 = parse(go(W2, "rite_x10_gp.lua", "gp", { TSODTL_RITE_X10_CMD = "sim" }), "rx10")
    check("x10 control: no bonus when the card does nothing", tonumber(find(s2, "delta", "group", "BARB").dAttEff) == 0)
end

-- ---------------------------------------------------------------- T11 model
do
    local W = S.new({})
    local rows = parse(go(W, "rite_t11_model.lua", "gp", { TSODTL_RITE_T11_RUNS = 300, TSODTL_RITE_T11_DRAGONS = "4,5,6,8" }), "rt11")
    local v = find(rows, "verdict")
    check("t11 model engine strengths", find(rows, "cs", "what", "dragon").eff == "28" and find(rows, "cs", "what", "dragon_stim").eff == "35"
        and find(rows, "cs", "what", "monster").eff == "20" and find(rows, "cs", "what", "boss").eff == "39")
    check("t11 model duels in the F7 band", find(rows, "duel", "pair", "dragon_v_monster").inRange == "true" and find(rows, "duel", "pair", "boss_v_dragon").inRange == "true")
    local rate = {}
    for _, r in ipairs(all(rows, "result")) do rate[tonumber(r.dragons)] = tonumber(r.winRate) end
    check("t11 model 4 dragons lose", rate[4] ~= nil and rate[4] <= 0.05, rate[4])
    check("t11 model 5 dragons near 0.85", rate[5] ~= nil and rate[5] >= 0.7 and rate[5] <= 0.97, rate[5])
    check("t11 model 6 dragons pass", rate[6] ~= nil and rate[6] >= 0.95, rate[6])
    check("t11 model verdict", v and v.ok == "true" and v.dMin == "6", v and v._raw)
    check("t11 model median turns at 6 dragons", find(rows, "result", "dragons", "6").medianTurns == "9" or find(rows, "result", "dragons", "6").medianTurns == "10", find(rows, "result", "dragons", "6")._raw)
    check("t11 model done row", find(rows, "done") ~= nil)
    local none = parse(go(S.new({}), "rite_t11_model.lua", "gp", { TSODTL_RITE_T11_RUNS = 100, TSODTL_RITE_T11_DRAGONS = "6", TSODTL_RITE_T11_STIM = "none" }), "rt11")
    check("t11 model without the stimulant wins less often at 6 dragons", tonumber(find(none, "result").winRate) < 0.8, find(none, "result")._raw)
end

-- ---------------------------------------------------------------- T11 engine (state machine against the stub combat)
do
    local W = S.new({})
    local function step(cmd, extra) return parse(go(W, "rite_t11_step.lua", "gp", extra or { TSODTL_RITE_T11_CMD = cmd }), "rt11") end
    W.props["TSODTL_RITE_T11_D"] = 6
    local st = step("start", { TSODTL_RITE_T11_CMD = "start" })
    check("t11 engine start", find(st, "start") and find(st, "start").ok == "true" and find(st, "start").dragons == "6", find(st, "start") and find(st, "start")._raw)
    local attacks, inRangeBad, guard, finished = 0, 0, 0, nil
    while guard < 2000 do
        guard = guard + 1
        local rows = step("next", { TSODTL_RITE_T11_CMD = "next" })
        local order = find(rows, "order")
        if order and order.done == "true" then finished = order break end
        if order == nil or order.err ~= nil then check("t11 engine next gave an order", false, order and order._raw) break end
        attacks = attacks + 1
        local atk = parse(S.run(W, PROBES .. "rite_t11_attack.lua", "ui"), "rt11ui")
        check("t11 engine attack requested", find(atk, "attack") and find(atk, "attack").request == "true", find(atk, "attack") and find(atk, "attack")._raw)
        local res = step("resolve", { TSODTL_RITE_T11_CMD = "resolve" })
        local a = find(res, "attack")
        if a == nil or a.pending == "true" then check("t11 engine resolved", false, a and a._raw) break end
        if a.inRange == "false" then inRangeBad = inRangeBad + 1 end
    end
    check("t11 engine finished a run", finished ~= nil, guard)
    check("t11 engine every observed damage in the F7 band", inRangeBad == 0, inRangeBad)
    check("t11 engine plausible attack count", attacks >= 20 and attacks <= 400, attacks)
    local rep = step("report", { TSODTL_RITE_T11_CMD = "report" })
    check("t11 engine report row", find(rep, "report", "dragons", "6") ~= nil and find(rep, "report", "dragons", "6").runs == "1", find(rep, "report", "dragons", "6") and find(rep, "report", "dragons", "6")._raw)
    -- no units left over after the run
    local left = 0
    for _, u in pairs(W.units) do if u.alive and u.props.TSODTL_RITE then left = left + 1 end end
    check("t11 engine run cleaned up", left == 0, left)
    check("t11 engine local player back to the human", W.localPlayer == 0)
    -- several short runs: the win rate with 6 dragons is high, with 3 dragons it is zero
    local function runs(d, n)
        local wins = 0
        for _ = 1, n do
            W.props["TSODTL_RITE_T11_D"] = d
            step("start", { TSODTL_RITE_T11_CMD = "start" })
            for _ = 1, 3000 do
                local rows = step("next", { TSODTL_RITE_T11_CMD = "next" })
                local order = find(rows, "order")
                if order == nil or order.done == "true" then
                    if order and order.won == "true" then wins = wins + 1 end
                    break
                end
                S.run(W, PROBES .. "rite_t11_attack.lua", "ui")
                step("resolve", { TSODTL_RITE_T11_CMD = "resolve" })
            end
        end
        return wins / n
    end
    check("t11 engine six dragons usually win", runs(6, 6) >= 0.66)
    check("t11 engine three dragons never win", runs(3, 3) == 0)
    -- a run that is aborted removes its units
    W.props["TSODTL_RITE_T11_D"] = 6
    step("start", { TSODTL_RITE_T11_CMD = "start" })
    step("abort", { TSODTL_RITE_T11_CMD = "abort" })
    local left2 = 0
    for _, u in pairs(W.units) do if u.alive and u.props.TSODTL_RITE then left2 = left2 + 1 end end
    check("t11 engine abort cleans up", left2 == 0, left2)
end

-- ---------------------------------------------------------------- T12
do
    local W = S.new({})
    local rows = parse(go(W, "rite_t12_sacrifice.lua"), "rt12")
    local steps = all(rows, "step")
    check("t12 seven steps", #steps == 7, #steps)
    local want = { ["0"] = 0, ["1"] = 1, ["10"] = 10, ["25"] = 25, ["50"] = 50, ["51"] = 50, ["80"] = 50 }
    local ok = true
    for _, r in ipairs(steps) do
        if tonumber(r.reward) ~= want[r.eggs] or tonumber(r.rungs) ~= want[r.eggs] or r.prodOk ~= "true" or r.sciOk ~= "true" or r.stale ~= "false" then ok = false end
    end
    check("t12 reward = min(eggs, 50), yields = base * (1 + reward)", ok)
    check("t12 sacrifice moved the stock", steps[3].eggsAfter == "0" and steps[3].sacrificeAfter == "10", steps[3]._raw)
    check("t12 cap step reads the same as 50 eggs", find(rows, "step", "eggs", "80").prod == find(rows, "step", "eggs", "50").prod)
    check("t12 base modifiers attached", find(rows, "base").attachProd == "true" and find(rows, "base").attachSci == "true")
    check("t12 formal list empty without the shipped data", find(rows, "formal").count == "0")
    check("t12 final", find(rows, "final").rungs == "50")
    -- stale yields: the same call reads nothing new, the read after a turn does
    local W2 = S.new({ staleYield = true })
    local r2 = parse(go(W2, "rite_t12_sacrifice.lua"), "rt12")
    check("t12 stale yields are flagged", find(r2, "step", "eggs", "25").stale == "true" and find(r2, "step", "eggs", "25").prodOk == "false", find(r2, "step", "eggs", "25")._raw)
    S.endTurn(W2)
    local r3 = parse(go(W2, "rite_t12_sacrifice.lua", "ui", { TSODTL_RITE_T12_CMD = "read" }), "rt12")
    check("t12 read after the turn matches the reward", find(r3, "read", "prodOk", "true") ~= nil and find(r3, "read", "sciOk", "true") ~= nil, r3[#r3] and r3[#r3]._raw)
    -- other parameters
    local W3 = S.new({})
    local r4 = parse(go(W3, "rite_t12_sacrifice.lua", "gp", { TSODTL_RITE_T12_EGGS = "5,30", TSODTL_RITE_T12_YIELD = 2, TSODTL_RITE_T12_CAP = 40 }), "rt12")
    check("t12 parameters: yield 2, cap 40", find(r4, "step", "eggs", "5").reward == "10" and find(r4, "step", "eggs", "30").reward == "40" and find(r4, "step", "eggs", "30").prodOk == "true")
end

-- ---------------------------------------------------------------- drive scripts through the stand-in tuner
local function sh(cmd)
    local p = io.popen(cmd .. " 2>&1")
    local out = p:read("*a")
    p:close()
    return out
end
local tmp = sh("mktemp -d"):gsub("%s+$", "")
sh("mkdir -p " .. tmp .. "/home; printf 'CIV6_LOGS_DIR=%s\\nCIV6_USER_DIR=%s\\n' " .. tmp .. " " .. tmp .. " > " .. tmp .. "/home/.civ6env")
local function drive(script, extraEnv, cfg)
    local state = tmp .. "/state_" .. script .. ".lua"
    local log = tmp .. "/Lua_" .. script .. ".log"
    sh("rm -f " .. state .. " " .. log .. "; touch " .. log)
    local env = string.format("HOME=%s/home STANDIN_STUB=tests/rite_harness/dryrun/stub_env.lua STANDIN_STATE=%s LUALOG=%s STANDIN_CFG='%s' TUNER='bash ../../tools/harness/standin.sh' SETTLE=0 GP_WAIT=0 ATTACK_WAIT=0 PASS_WAIT=0 %s",
        tmp, state, log, cfg or "{}", extraEnv or "")
    return sh(env .. " bash tests/rite_harness/drive/" .. script .. ".sh")
end
for _, f in ipairs({ "common.sh", "x9_drive.sh", "x10_drive.sh", "t11_drive.sh", "t12_drive.sh" }) do
    check("bash -n " .. f, os.execute("bash -n tests/rite_harness/drive/" .. f) == 0)
end
for _, f in ipairs({ "../../tools/harness/start_game.sh", "../../tools/harness/standin.sh" }) do
    check("bash -n " .. f, os.execute("bash -n " .. f) == 0)
end
do
    local out = drive("x9_drive", "TURNS=1")
    check("x9 drive: setup and both labels", out:find("part=setup ok=true", 1, true) and out:find("--- t0 hostility table", 1, true) and out:find("--- t1 hostility table", 1, true), out:sub(1, 600))
    check("x9 drive: table rows", select(2, out:gsub("minor", "")) >= 4 and out:find("hostileAll=true", 1, true))
    check("x9 drive: turn passed", out:find("turn: 1 -> 2", 1, true))
    check("x9 drive: no ui errors", out:find("ui errors:\nnone", 1, true))
    local out2 = drive("x9_drive", "TURNS=0 E_WAR=0")
    check("x9 drive control: exclusive faction without war is not hostile", out2:find("group=HORDE hostileAll=false", 1, true), out2:sub(1, 400))
end
do
    local out = drive("x10_drive", "")
    check("x10 drive: all five steps", out:find("--- 1 prepare", 1, true) and out:find("--- 5 result", 1, true) and out:find("--- summary per group", 1, true), out:sub(1, 500))
    local bar = out:match("\nBARB%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)")
    check("x10 drive: summary line of the barbarian group", bar == "5", out:match("\nBARB[^\n]*") or "none")
    local hor = out:match("\nHORDE[^\n]*") or ""
    check("x10 drive: exclusive faction untouched", hor:find("%s0%s") ~= nil and hor:find("true", 1, true) == nil, hor)
end
do
    local out = drive("t11_drive", "RUNS=40 DRAGONS=5,6")
    check("t11 drive model: table and verdict", out:find("part=verdict ok=true", 1, true) and out:find("winRate", 1, true) and out:find("target", 1, true), out:sub(1, 700))
    local engine = drive("t11_drive", "MODE=engine RUNS=2 DRAGONS=6 ATTACK_POLLS=3")
    check("t11 drive engine: two runs reported", engine:find("run 2 of 2 (6 dragons)", 1, true) and engine:find("part=report dragons=6 runs=2", 1, true), engine:sub(-900))
    check("t11 drive engine: ui rows present", engine:find("request=true", 1, true))
end
do
    local out = drive("t12_drive", "")
    check("t12 drive: table", out:find("prodOk", 1, true) and out:find("part=final", 1, true), out:sub(1, 500))
    local _, okRows = out:gsub("\n%d+%s+%d+%s+%d+%s+%d+%s+%S+%s+%S+%s+%S+%s+%S+%s+true%s+true%s+false", "")
    check("t12 drive: all seven step rows ok and not stale", okRows == 7, out)
    local out2 = drive("t12_drive", "AFTER_TURN=1", '{staleYield=true}')
    check("t12 drive stale: flagged and re-read after the turn", out2:find("true", 1, true) and out2:find("part=read", 1, true) and out2:find("prodOk=true", 1, true), out2:sub(-500))
end
sh("rm -rf " .. tmp)

print(string.format("%d checks, %d failed", checks, failed))
os.exit(failed == 0 and 0 or 1)
