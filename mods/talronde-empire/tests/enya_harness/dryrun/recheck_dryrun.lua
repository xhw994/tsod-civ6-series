-- Dry run of drive/recheck_drive.sh and its probes against the stand-in world (recheck_stub.lua). Run from the mod root:
--   cd mods/talronde-empire && luajit tests/enya_harness/dryrun/recheck_dryrun.lua
-- Expected: "N checks, 0 failed". The stand-in proves the driver and probe logic and their verdicts, never an engine behaviour (impl-plan 0.4).
-- Isolation as in tests/retest_harness/dryrun: env -i, a temporary HOME with its own .civ6env, TUNER and DEVBOX_START stand-ins, and ps, xdotool, scrot,
-- steam, setsid and python3 resolving to that harness's standin.sh first, which records and refuses anything that could reach the game or port 4318.
local DRIVE = "tests/enya_harness/drive/recheck_drive.sh"
local checks, failed = 0, 0
local function check(name, cond, detail)
    checks = checks + 1
    if not cond then
        failed = failed + 1
        print("FAIL " .. name .. (detail and (" : " .. tostring(detail)) or ""))
    end
end
local function sh(cmd)
    local p = io.popen(cmd .. " 2>&1")
    local out = p:read("*a")
    p:close()
    return out
end
local function read(path)
    local f = io.open(path, "r")
    if f == nil then return "" end
    local text = f:read("*a")
    f:close()
    return text
end
local function run(cmd) return os.execute(cmd) == 0 end

local MOD = sh("pwd"):gsub("%s+$", "")
local TMP = sh("mktemp -d"):gsub("%s+$", "")
local REAL_PYTHON3 = sh("command -v python3"):gsub("%s+$", "")
local LUAJIT = sh("command -v luajit"):gsub("%s+$", "")

assert(run("mkdir -p " .. TMP .. "/bin " .. TMP .. "/stub"))
assert(run("cp tests/retest_harness/dryrun/standin.sh " .. TMP .. "/stub/ && chmod +x " .. TMP .. "/stub/standin.sh"))
assert(run("cp tests/enya_harness/dryrun/recheck_stub.lua " .. TMP .. "/stub/stub_env.lua"))
for _, name in ipairs({ "ps", "xdotool", "scrot", "python3", "steam", "setsid" }) do
    assert(run("ln -s " .. TMP .. "/stub/standin.sh " .. TMP .. "/bin/" .. name))
end

for _, f in ipairs({ "tests/probes/heragor_recheck_gp.lua", "tests/probes/heragor_recheck_ui.lua", "tests/probes/enya_recheck_heal.lua" }) do
    check("luajit -bl " .. f, run("luajit -bl " .. f .. " > /dev/null"))
    local head = read(f):sub(1, 900)
    check(f .. " header states State and Output", head:find("State:", 1, true) and read(f):find("-- Output:", 1, true) ~= nil)
end
check("bash -n " .. DRIVE, run("bash -n " .. DRIVE))

-- the log lines, property and type names the driver, the probes and the stand-in rely on exist in the sources
local SHAPES = {
    ["src/Lib/TsoDTL_Lib.lua"] = { "print('[TsoDTL] ' .. name .. ': '" },      -- the prefix of every script that calls T.Kit(name)
    ["src/UI/TsoDTL_HeragorLaunch.lua"] = { "'[TsoDTL] HeragorLaunch: '", "'queued ' .. project.ProjectType", "'moving ' .. project.ProjectType .. ' from slot '",
        "'asked Gameplay to finish '" },
    ["src/Scripts/TsoDTL_Heragor.lua"] = { "T.Kit('Heragor')", "no plot for a Spaceport in any city", "' next to city ' .. city:GetID() .. ': ' .. (placed and 'placed'",
        "'TSOD_TALRONDE_HERAGOR_NO_SITE'", "'TSOD_TALRONDE_HERAGOR_LAUNCH'", "'TSOD_TALRONDE_HERAGOR_LAUNCH_CITY'", "'TSOD_TALRONDE_HERAGOR_SATELLITE'",
        "'TSOD_TALRONDE_RITE_STATE'", "'TSOD_TALRONDE_RITE_SACRIFICE'" },
    ["src/Scripts/TsoDTL_Mithril.lua"] = { "Log('script loaded')" },
    ["src/Core/TsoDTL_Enya.sql"] = { "'TSOD_TALRONDE_ENYA_SHIELD_HEAL'", "'ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD'" },
}
for file, shapes in pairs(SHAPES) do
    local text = read(file)
    for _, shape in ipairs(shapes) do check("source shape " .. file .. " " .. shape, text:find(shape, 1, true) ~= nil) end
end

local serial = 0
local function scene(cfg)
    serial = serial + 1
    local d = TMP .. "/s" .. serial
    assert(run("mkdir -p " .. d .. "/home " .. d .. "/logs " .. d .. "/user/Saves/Single " .. d .. "/pfx && touch " .. d .. "/logs/Lua.log"))
    local env = assert(io.open(d .. "/home/.civ6env", "w"))
    env:write("export CIV6_LOGS_DIR='" .. d .. "/logs'\nexport CIV6_USER_DIR='" .. d .. "/user'\nexport CIV6_PFX='" .. d .. "/pfx'\nexport CIV6_GAME_DIR='" .. d .. "/game'\n")
    env:close()
    local S = { dir = d, state = d .. "/world", rt = d .. "/rt" }
    function S.run(command)
        local vars = table.concat({
            "env -i", "HOME=" .. d .. "/home", "PATH=" .. TMP .. "/bin:" .. LUAJIT:gsub("/[^/]+$", "") .. ":/usr/bin:/bin", "LANG=C.UTF-8",
            "STANDIN_HOME=" .. TMP .. "/stub", "STANDIN_STATE=" .. S.state, "REAL_PYTHON3=" .. REAL_PYTHON3, "STANDIN_CFG='" .. (cfg or "{}") .. "'",
            "LUALOG=" .. d .. "/logs/Lua.log", "RT_STATE=" .. S.rt, "RT_DRY=1", "TUNER='" .. TMP .. "/stub/standin.sh'", "DEVBOX_START='" .. TMP .. "/stub/standin.sh devbox'",
        }, " ")
        return sh(vars .. " bash " .. command .. "; echo \"exit=$?\"")
    end
    function S.status(item)
        local status, text
        for line in read(S.rt .. "/results.tsv"):gmatch("[^\n]+") do
            local i, s, t = line:match("^%S+\trk\t([^\t]+)\t([^\t]+)\t(.*)$")
            if i == item then status, text = s, t end
        end
        return status, text
    end
    function S.calls() return read(S.state .. ".calls") end
    function S.trip() return read(S.state .. ".trip") end
    return S
end
local function expectStatus(S, item, wanted, label)
    local status, text = S.status(item)
    check((label or "") .. item .. " = " .. wanted, status == wanted, tostring(status) .. " " .. tostring(text))
end

do
    local S = scene()
    local out = S.run("-c 'command -v ps xdotool scrot python3 steam setsid; python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py states; echo rc=$?'")
    check("isolation: every outside command resolves to a stand-in", select(2, out:gsub(TMP:gsub("%p", "%%%0") .. "/bin/", "")) == 6, out)
    check("isolation: the real tuner client is refused", out:find("rc=99", 1, true) ~= nil and S.trip():find("tuner_client.py", 1, true) ~= nil, out)
end

-- the honest world: all three games, every item passes
do
    local S = scene()
    local out = S.run(DRIVE)
    local tail = out:sub(-4000)
    check("all games: exit 0", out:find("exit=0", 1, true) ~= nil, tail)
    for _, item in ipairs({ "rk-heal-own", "rk-heal-neutral", "rk-dup-held", "rk-dup-once", "rk-dup-launch", "rk-nosite-once", "rk-nosite-placed", "rk-nosite-launch",
        "rk-errors" }) do
        expectStatus(S, item, "PASS")
    end
    expectStatus(S, "rk-heal-subjects", "INFO")
    check("all games: no FAIL or SKIP", not read(S.rt .. "/results.tsv"):find("\tFAIL\t") and not read(S.rt .. "/results.tsv"):find("\tSKIP\t"), tail)
    check("three games were hosted", select(2, S.calls():gsub("run MainMenu ", "")) == 3, S.calls():sub(1, 2000))
    check("popups were closed the way common.sh closes them", S.calls():find("key Escape", 1, true) ~= nil and S.calls():find("run ProjectBuiltPopup ", 1, true) ~= nil)
    check("nothing tried to reach the real client or Steam", S.trip() == "", S.trip())
    check("a log per game is kept", read(S.rt .. "/rk_heal_Lua.log") ~= "" and read(S.rt .. "/rk_dup_Lua.log") ~= "" and read(S.rt .. "/rk_nosite_Lua.log") ~= "")
end

-- negative controls: each fault turns the matching item
for _, case in ipairs({
    { "{ healBug = true }", "heal", { ["rk-heal-own"] = "FAIL", ["rk-heal-neutral"] = "PASS" } },
    { "{ healEverywhere = true }", "heal", { ["rk-heal-own"] = "PASS", ["rk-heal-neutral"] = "FAIL" } },
    { "{ dupBug = true }", "dup", { ["rk-dup-held"] = "PASS", ["rk-dup-once"] = "FAIL", ["rk-dup-launch"] = "PASS" } },
    { "{ noPopup = true }", "dup", { ["rk-dup-held"] = "SKIP", ["rk-dup-once"] = "PASS" } },
    { "{ noRetry = true }", "nosite", { ["rk-nosite-once"] = "PASS", ["rk-nosite-placed"] = "FAIL", ["rk-nosite-launch"] = "FAIL" } },
    { "{ chatty = true }", "nosite", { ["rk-nosite-once"] = "FAIL" } },
}) do
    local S = scene(case[1])
    S.run(DRIVE .. " " .. case[2])
    for item, wanted in pairs(case[3]) do expectStatus(S, item, wanted, case[1] .. " ") end
end

-- guards
do
    local S = scene("{ foreign = true }")
    local out = S.run(DRIVE .. " heal")
    check("a game this harness did not start stops the run", out:find("exit=2", 1, true) ~= nil and out:find("did not start", 1, true) ~= nil, out)
    check("and nothing was sent to it", S.calls() == "", S.calls())
    local T = scene()
    out = T.run(DRIVE .. " heals")
    check("an unknown game name stops before anything", out:find("exit=1", 1, true) ~= nil and T.calls() == "", out)
end

os.execute("rm -rf " .. TMP)
print(checks .. " checks, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
