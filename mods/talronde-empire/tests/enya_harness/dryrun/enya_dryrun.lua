-- Dry run of the Enya harness without the game: runs drive/enya_drive.sh through the stand-in tuner (stub_env.lua) against the stub world and checks the verdicts.
-- Run from the mod root (mods/talronde-empire):  luajit tests/enya_harness/dryrun/enya_dryrun.lua
-- Proves the probes, the drivers and their verdict arithmetic are consistent with one another on a stub that models a one-way tourism world; it proves nothing about the engine.
local checks, failed = 0, 0
local function check(cond, label)
    checks = checks + 1
    if not cond then failed = failed + 1 print("FAIL: " .. label) end
end

local root = io.popen("cd ../.. && pwd"):read("*l")
local here = "tests/enya_harness"
local function exists(path) local f = io.open(path, "r") if f then f:close() return true end return false end
check(exists(here .. "/dryrun/stub_env.lua"), "run from mods/talronde-empire")

-- static look at the files the tester copies into the game
local function slurp(path) local f = assert(io.open(path, "r")) local t = f:read("*a") f:close() return t end
local modinfo = slurp(here .. "/TSODTalrondeEnyaProbe.modinfo")
check(modinfo:find('AffectsSavedGames>1<', 1, true) ~= nil, "modinfo: AffectsSavedGames 1")
check(modinfo:find('RULESET_EXPANSION_2', 1, true) ~= nil, "modinfo: Expansion2 criteria")
check(modinfo:find('<File>TsoDTL_EnyaProbe.sql</File>', 1, true) ~= nil, "modinfo lists the SQL file")
check(modinfo:match('<Mod id="([0-9a-f%-]+)"') ~= nil and #modinfo:match('<Mod id="([0-9a-f%-]+)"') == 36, "modinfo: GUID")
local sql = slurp(here .. "/TsoDTL_EnyaProbe.sql")
for id in sql:gmatch("'([A-Z_]+ENYA_PROBE[A-Z_0-9]*)'") do
    check(id:find("TALRONDE", 1, true) ~= nil, "probe id has TALRONDE: " .. id)
end
-- every modifier the probes attach by id is defined by the harness SQL, and the stub knows it
for _, file in ipairs({ "enya_setup.lua", "enya_shield.lua", "enya_cold.lua", "enya_read.lua", "enya_projects.lua" }) do
    local text = slurp("tests/probes/" .. file)
    for id in text:gmatch('AttachModifierByID%("([A-Z_0-9]+)"%)') do
        check(sql:find("'" .. id .. "'", 1, true) ~= nil, file .. " attaches " .. id .. ", defined in the harness SQL")
    end
end

local function drive(stage, cfg)
    local state, log = os.tmpname(), os.tmpname()
    os.remove(state)
    local cmd = string.format('STANDIN_STUB=%s/dryrun/stub_env.lua STANDIN_STATE=%s LUALOG=%s STANDIN_CFG=%q ALL=%s PASS_WAIT=0 SETTLE=0 GP_WAIT=0 TUNER="bash %s/tools/harness/standin.sh" bash %s/drive/enya_drive.sh %s 2>&1; echo "exit=$?"',
        here, state, log, cfg or "{}", os.tmpname(), root, here, stage)
    local out = io.popen(cmd):read("*a")
    os.remove(state)
    os.remove(log)
    return out
end
local function count(text, pattern) local n = 0 for _ in text:gmatch(pattern) do n = n + 1 end return n end

-- the honest stub: every stage passes, nothing is unknown
for _, stage in ipairs({ "projects", "tourism", "sanct", "cold", "shield" }) do
    local out = drive(stage)
    check(out:find("exit=0", 1, true) ~= nil, stage .. ": exit 0")
    check(count(out, "ok=false") == 0, stage .. ": no false verdict")
    check(count(out, "unknown=true") == 0, stage .. ": no unknown verdict")
    check(count(out, "verdict [%w_]+ ok=true") >= 1, stage .. ": at least one true verdict")
    check(out:find("engine-side errors that mention the probes: 0", 1, true) ~= nil, stage .. ": no probe error line")
    if stage == "tourism" then
        check(count(out, "verdict [%w_]+ ok=true") >= 14, "tourism: the full verdict set (got " .. count(out, "verdict [%w_]+ ok=true") .. ")")
        check(out:find("b_pct_leaves_player_0 ok=true", 1, true) ~= nil, "tourism: Enya untouched by the foreign percent")
        check(out:find("c_script_full_coverage_percent ok=true", 1, true) ~= nil, "tourism: full branch coverage reads +25")
    end
    if stage == "shield" then check(count(out, "verdict [%w_]+ ok=true") >= 6, "shield: the full verdict set") end
end

-- the T15 sampling stage prints its line and never fails
local sample = drive("sample")
check(sample:find("T15 turn=", 1, true) ~= nil and sample:find("exit=0", 1, true) ~= nil, "sample: one T15 line, exit 0")

-- negative controls: the broken variants must make the driver say so
local leak = drive("tourism", "{leakPct=true}")
check(leak:find("ok=false", 1, true) ~= nil and leak:find("exit=1", 1, true) ~= nil, "negative control: a percent that reaches everybody fails the tourism stage")
check(leak:find("b_pct_leaves_player_0 ok=false", 1, true) ~= nil, "negative control: it is named as Enya gaining")
local noheal = drive("shield", "{noHeal=true}")
check(noheal:find("shield_heal_gap_own_vs_neutral ok=false", 1, true) ~= nil, "negative control: no healing bonus is caught")
check(noheal:find("shield_strength_in_own_territory_dir_def ok=true", 1, true) ~= nil, "negative control: the strength line still passes")

print(string.format("%d checks, %d failed", checks, failed))
os.exit(failed == 0 and 0 or 1)
