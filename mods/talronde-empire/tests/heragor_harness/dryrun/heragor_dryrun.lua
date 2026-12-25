-- Dry run of the Heragor probes and drive scripts in the stub environment (stub_env.lua). Run from the mod root:
--   cd mods/talronde-empire && luajit tests/heragor_harness/dryrun/heragor_dryrun.lua
-- Expected: "N checks, 0 failed". The stub proves the probe logic and the drive scripts, never an engine behaviour (impl-plan 0.4).
local S = dofile("tests/heragor_harness/dryrun/stub_env.lua")
local PROBES = "tests/probes/"
local checks, failed = 0, 0
local function check(name, cond, detail)
    checks = checks + 1
    if not cond then
        failed = failed + 1
        print("FAIL " .. name .. (detail and (" : " .. tostring(detail)) or ""))
    end
end

-- rows of one probe id ("hx12", "hx12ui") out of printed lines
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
local function gp(W, cmd, props)
    W.props.TSODTL_HERAGOR_CMD = cmd
    for k, v in pairs(props or {}) do W.props["TSODTL_HERAGOR_" .. k] = v end
    return parse(S.run(W, PROBES .. "heragor_gp.lua", "gp"), "hx12")
end
local function ui(W, cmd, props)
    W.props.TSODTL_HERAGOR_UICMD = cmd
    for k, v in pairs(props or {}) do W.props["TSODTL_HERAGOR_" .. k] = v end
    return parse(S.run(W, PROBES .. "heragor_ui.lua", "ui"), "hx12ui")
end

-- every probe compiles and starts with its header
for _, f in ipairs({ "heragor_gp", "heragor_ui", "heragor_endturn" }) do
    local fh = io.open(PROBES .. f .. ".lua", "r")
    check(f .. " exists", fh ~= nil)
    if fh then
        local head = fh:read("*a")
        fh:close()
        check(f .. " header states State, Run and Output", head:find("State:", 1, true) and head:find("Run:", 1, true) and head:find("Output:", 1, true) ~= nil)
        check(f .. " compiles", loadfile(PROBES .. f .. ".lua") ~= nil)
    end
end

-- ---------------------------------------------------------------- route 2: Spaceport and the Earth Satellite
do
    local W = S.new({})
    local prep = find(gp(W, "prep"), "prep")
    check("prep reads the player and capital", prep and prep.player == "0" and prep.city == "100" and prep.hasRocketry == "false", prep and prep._raw)
    check("prep lists the data", find(gp(W, "prep"), "data").probeSpace == "true" and find(gp(W, "prep"), "data").shippedLaunch == "false")
    local rows = gp(W, "tech")
    check("tech sets Rocketry", find(rows, "tech").after == "true")
    rows = gp(W, "spaceport")
    check("sites found by ring", find(rows, "sites").count ~= "0" and find(rows, "sites").ring == "1", find(rows, "sites")._raw)
    check("CreateIncompleteDistrict places the Spaceport as a complete district", find(rows, "spaceport").form == "CreateIncompleteDistrict" and find(rows, "spaceport").complete == "true"
        and find(rows, "spaceport").hasDistrict == "true", find(rows, "spaceport") and find(rows, "spaceport")._raw)
    check("CreateDistrict is not called", W.crashingCalls == 0)
    local base = ui(W, "read")
    check("baseline panel: stage 1 off, Spaceport on, Moon not producible", find(base, "panel").stage1 == "false" and find(base, "panel").spaceport == "true" and find(base, "can").canMoon == "false", find(base, "panel")._raw)
    check("baseline can: Satellite producible", find(base, "can").canSatellite == "true")
    check("current with nothing queued", find(gp(W, "current"), "current").isName == "false")
    local add = gp(W, "addprogress")
    check("addprogress reports four forms", #add == 4 and add[1].ok == "false", #add)
    local enq = find(ui(W, "enqueue"), "enqueue")
    check("enqueue requested", enq.canProduce == "true" and enq.requested == "true", enq._raw)
    check("queued as the current production by type name", find(gp(W, "current"), "current").isName == "true")
    check("progress row says current", find(ui(W, "read"), "progress").isCurrent == "true")
    W.listening = false
    local fin = find(gp(W, "finish"), "finish")
    check("finish ok", fin.ok == "true" and fin.before == "PROJECT_LAUNCH_EARTH_SATELLITE" and fin.after == "nil", fin._raw)
    W.props.TSODTL_HERAGOR_LISTENING = 1
    local after = ui(W, "read")
    check("panel stage 1 on, satellite advanced, Moon producible after techs", find(after, "panel").stage1 == "true" and find(after, "stats").advSatellite == "1", find(after, "panel")._raw)
    check("map revealed after the project", find(ui(W, "reveal"), "reveal").all == "true")
    check("Moon needs its tech", find(after, "can").canMoon == "false")
    gp(W, "tech", { TECHS = "TECH_SATELLITES" })
    check("Moon producible with the tech after the satellite", find(ui(W, "read"), "can").canMoon == "true")
end

-- a refused placement is reported; no parameter value reaches CreateDistrict
do
    local W = S.new({ createIncompleteWorks = false })
    local rows = gp(W, "spaceport")
    check("refused placement: two rows, no district", #rows == 2 and find(rows, "spaceport").ok == "false" and find(rows, "spaceport").hasDistrict == "false")
    local W3 = S.new({ noSites = true })
    check("no site: only the sites row", #gp(W3, "spaceport") == 1 and find(gp(W3, "spaceport"), "sites").count == "0")
    local W4 = S.new({})
    check("FORM=none lists the sites only", #gp(W4, "spaceport", { FORM = "none" }) == 1)
    for _, form in ipairs({ "CreateDistrict", "both" }) do
        local W5 = S.new({})
        check("FORM=" .. form .. " places nothing and calls no CreateDistrict", #gp(W5, "spaceport", { FORM = form }) == 1 and W5.crashingCalls == 0)
    end
    for _, f in ipairs({ PROBES .. "heragor_gp.lua", PROBES .. "heragor_ui.lua", PROBES .. "heragor_endturn.lua" }) do
        local fh = assert(io.open(f, "r"))
        local source = fh:read("*a")
        fh:close()
        check(f .. " has no CreateDistrict call", source:find("CreateDistrict%s*%(") == nil and source:find('"CreateDistrict"', 1, true) == nil)
    end
end

-- finish without a current production is reported as an error; a hash-valued CurrentlyBuilding is recognised
do
    local W = S.new({})
    local fin = find(gp(W, "finish"), "finish")
    check("finish with nothing queued: ok=false", fin.ok == "false", fin._raw)
    local W2 = S.new({ currentReturns = "hash" })
    gp(W2, "tech")
    gp(W2, "spaceport")
    ui(W2, "enqueue")
    check("current by hash", find(gp(W2, "current"), "current").isHash == "true")
end

-- ---------------------------------------------------------------- route 1: the proxy project
do
    local W = S.new({})
    local base = ui(W, "read", { PROJECT = "PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH" })
    check("proxy not producible before the unlock", find(base, "can").canProbeLaunch == "false")
    check("allow attaches the unlock", find(gp(W, "allow", { PROJECT = "PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH" }), "allow").ok == "true")
    check("proxy producible after the unlock", find(ui(W, "read"), "can").canProbeLaunch == "true")
    local enq = find(ui(W, "enqueue"), "enqueue")
    check("proxy enqueued", enq.requested == "true" and enq.canProduce == "true")
    check("finish the proxy", find(gp(W, "finish"), "finish").ok == "true")
    local after = ui(W, "read")
    check("proxy completes: the panel's stage 1 stays off and Moon stays closed", find(after, "panel").stage1 == "false" and find(after, "can").canMoon == "false" and find(after, "stats").advProbeLaunch == "1",
        find(after, "panel")._raw)
    check("the proxy reveals the map", find(ui(W, "reveal"), "reveal").all == "true")
end

-- reveal modifier directly, and when the engine does not apply it
do
    local W = S.new({})
    local r = find(gp(W, "reveal"), "reveal")
    check("reveal changes the count", r.ok == "true" and r.changed == "true", r._raw)
    local W2 = S.new({ revealWorks = false })
    check("reveal that does not apply is flagged", find(gp(W2, "reveal"), "reveal").changed == "false")
end

-- ---------------------------------------------------------------- T44 ladder and T14 tiers
do
    local W = S.new({})
    gp(W, "basebuff")
    check("basebuff once", find(gp(W, "basebuff"), "basebuff").skipped == "true")
    local rows = gp(W, "rung", { RUNGS = "1,4" })
    check("rungs attached with the running sum", #rows == 2 and rows[2].rungSum == "5" and rows[2].percent == "25", rows[2] and rows[2]._raw)
    check("missing rung reported", find(gp(W, "rung", { RUNGS = "NOSUCH" , PREFIX = "NOSUCH_" }), "rung").ok == "false")
    local t = find(gp(W, "tier", { TIER = 5 }), "tier")
    check("tier 5 raises science by 20 percent", math.abs(tonumber(t.sci) - tonumber(t.sciBefore) * 1.2) < 0.01, t._raw)
    local pop = find(gp(W, "pop", { POP = 25 }), "pop")
    check("pop sets the population", pop.after == "25" and pop.ok == "true", pop._raw)
    check("rite writes the end state", find(gp(W, "rite", { EGGS = 7 }), "rite").sacrifice == "7")
    check("props reads them back", find(gp(W, "props"), "props").sacrifice == "7")
    check("unknown command reported", find(gp(W, "nosuch"), "nosuch").err == "unknown_command")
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
local lastState
-- CreateDistrict calls of the world the last drive left behind
local function crashingCalls()
    local fh = assert(io.open(lastState, "r"))
    local W = loadstring("return " .. fh:read("*a"))()
    fh:close()
    return W.crashingCalls
end
local function drive(script, extraEnv, cfg)
    local state = tmp .. "/state_" .. script .. ".lua"
    local log = tmp .. "/Lua_" .. script .. ".log"
    sh("rm -f " .. state .. " " .. log .. "; touch " .. log)
    lastState = state
    local env = string.format("HOME=%s/home STANDIN_STUB=tests/heragor_harness/dryrun/stub_env.lua STANDIN_STATE=%s LUALOG=%s STANDIN_CFG='%s' TUNER='bash ../../tools/harness/standin.sh' SETTLE=0 GP_WAIT=0 PASS_WAIT=0 %s",
        tmp, state, log, cfg or "{}", extraEnv or "")
    return sh(env .. " bash tests/heragor_harness/drive/" .. script .. ".sh")
end
for _, f in ipairs({ "common.sh", "x12_drive.sh", "t44_drive.sh", "t14_drive.sh", "formal_drive.sh" }) do
    check("bash -n " .. f, os.execute("bash -n tests/heragor_harness/drive/" .. f) == 0)
end
for _, f in ipairs({ "../../tools/harness/start_game.sh", "../../tools/harness/standin.sh" }) do
    check("bash -n " .. f, os.execute("bash -n " .. f) == 0)
end
check("devbox_modgroup.py compiles", os.execute("python3 -c \"import ast;ast.parse(open('../../tools/devbox_modgroup.py').read())\"") == 0)
do
    local out = drive("x12_drive", "ROUTE=2")
    check("x12 route 2: verdict line", out:find("verdict route=2 canProduce=true requested=true finishOk=true stage1=true advSatellite=1", 1, true), out:sub(-700))
    check("x12 route 2: reveal and Moon after LATER", out:find("revealed=%d+/%d+") ~= nil)
    check("x12 route 2: completed event printed", out:find("part=completed", 1, true) ~= nil)
    check("x12 route 2: CreateDistrict is not called and no AddProgress runs before the finish", crashingCalls() == 0 and out:find("part=addprogress", 1, true) == nil)
    check("x12 route 2: no ui errors", out:find("ui errors:\nnone", 1, true) ~= nil)
    local later = drive("x12_drive", "ROUTE=2 LATER=1")
    check("x12 route 2 LATER: Moon producible after its tech", later:find("canMoon=true", 1, true) ~= nil, later:sub(-400))
    local r1 = drive("x12_drive", "ROUTE=1")
    check("x12 route 1: the proxy completes but the panel does not light", r1:find("stage1=false advSatellite=0 advProbeLaunch=1", 1, true) and r1:find("canMoon=false", 1, true), r1:sub(-500))
    local refused = drive("x12_drive", "ROUTE=2", "{enqueueWorks=false}")
    check("x12 route 2 with refused enqueue: finish fails, panel off", refused:find("finishOk=false", 1, true) and refused:find("stage1=false", 1, true), refused:sub(-500))
    local ai = drive("x12_drive", "AI=1 PID=1 AI_TURNS=3", "{aiQueues=true}")
    check("x12 AI: queues by itself", ai:find("verdict aiQueues=true", 1, true) ~= nil, ai:sub(-400))
    local ai2 = drive("x12_drive", "AI=1 PID=1 AI_TURNS=3")
    check("x12 AI control: does not queue", ai2:find("verdict aiQueues=false", 1, true) ~= nil, ai2:sub(-300))
end
do
    local out = drive("t44_drive", "")
    local okRows = 0
    for line in out:gmatch("[^\n]+") do if line:match("^%S+%s+%d+%s+%d+%s+%d+%s+%d+%s+%d+%s+%S+%s+true%s*$") then okRows = okRows + 1 end end
    check("t44 drive: all six steps ok", okRows == 6, out:sub(-800))
    check("t44 drive: base progress per turn", out:find("base=205 per turn", 1, true) ~= nil, out:match("base=[^\n]*"))
    local cap = drive("t44_drive", 'STEPS="0 4,16"')
    check("t44 drive: cap composition doubles the production", cap:find("100%s+%d+%s+410", 1) ~= nil, cap:sub(-400))
end
do
    local out = drive("t14_drive", "")
    check("t14 drive tier: rows ok", out:find("tiers%s+immediate") and select(2, out:gsub("true%s+true", "")) == 6, out:sub(-700))
    local pops = drive("t14_drive", "MODE=pop POPS='5 25 130'")
    check("t14 drive pop: runs without the shipped script and says so in the flags", pops:find("stepsOk", 1, true) ~= nil, pops:sub(-500))
end
do
    local out = drive("formal_drive", "EGGS=5")
    check("formal drive: runs and prints a verdict", out:find("verdict launch=", 1, true) ~= nil and out:find("expectedSpace=5", 1, true) ~= nil, out:sub(-500))
    check("formal drive: no ui errors", out:find("ui errors:\nnone", 1, true) ~= nil, out:sub(-200))
end
sh("rm -rf " .. tmp)

print(string.format("%d checks, %d failed", checks, failed))
os.exit(failed == 0 and 0 or 1)
