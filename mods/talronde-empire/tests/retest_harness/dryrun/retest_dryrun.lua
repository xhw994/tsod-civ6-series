-- Dry run of the retest probes and drive scripts against the stand-in world (stub_env.lua). Run from the mod root:
--   cd mods/talronde-empire && luajit tests/retest_harness/dryrun/retest_dryrun.lua
-- Expected: "N checks, 0 failed". The stand-in proves the driver and probe logic and their verdicts, never an engine behaviour (impl-plan 0.4).
-- Isolation: HOME holds a .civ6env that points into the temporary folder; TUNER, DEVBOX_START and MODGROUP are stand-ins; ps, xdotool, scrot,
-- steam, setsid and python3 resolve to standin.sh first, which records and refuses anything that could reach the game or port 4318.

local DRY = "tests/retest_harness/dryrun"
local DRIVE = "tests/retest_harness/drive/"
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
assert(run("cp " .. DRY .. "/stub_env.lua ../../tools/harness/standin.sh " .. TMP .. "/stub/ && chmod +x " .. TMP .. "/stub/standin.sh"))
for _, name in ipairs({ "ps", "xdotool", "scrot", "python3", "steam", "setsid" }) do
    assert(run("ln -s " .. TMP .. "/stub/standin.sh " .. TMP .. "/bin/" .. name))
end

-- ---------------------------------------------------------------- static checks
local luas = { "tests/probes/retest_gp.lua", "tests/probes/retest_ui.lua", "tests/probes/retest_endturn.lua", "tests/probes/retest_save.lua",
    "tests/probes/retest_load.lua", "tests/probes/retest_dod_gp.lua", "tests/probes/retest_dod_ui.lua", DRY .. "/stub_env.lua", DRY .. "/stub_g5.lua",
    DRY .. "/retest_dryrun.lua" }
for _, f in ipairs(luas) do
    check("luajit -bl " .. f, run("luajit -bl " .. f .. " > /dev/null"))
    if f:find("probes/") then
        local head = read(f):sub(1, 900)
        check(f .. " header states State and Output", head:find("State:", 1, true) and head:find("Output:", 1, true) ~= nil)
    end
end
for _, f in ipairs({ "common.sh", "g1_ai.sh", "g23_greeting.sh", "g4_human.sh", "g5_dod.sh", "deploy.sh", "stop.sh", "run_all.sh" }) do
    check("bash -n " .. f, run("bash -n " .. DRIVE .. f))
end
check("bash -n ../../tools/harness/standin.sh", run("bash -n ../../tools/harness/standin.sh"))

-- ---------------------------------------------------------------- the log shapes the drivers search for exist in the sources
local SHAPES = {
    ["src/Lib/TsoDTL_Lib.lua"] = { "print('[TsoDTL] ' .. name .. ': '" },      -- the prefix of every script that calls T.Kit(name)
    ["src/Scripts/TsoDTL_Dragon.lua"] = { "T.Kit('Dragon')", "'AI player ' .. playerID .. ' was given unit '", "'), units ' .. (have + 1) .. ' of ' .. cap",
        "' unit ' .. unitID .. ' is now ' .. (target == STATE_DRAGON and 'a dragon' or 'human')", "switch form by player ", "'script loaded'" },
    ["src/Scripts/TsoDTL_Mithril.lua"] = { "T.Kit('Mithril')", "' opens no branch: Gold '", "' is below the fee ' .. C_BRANCH_OPEN .. ', shares '",
        "' opened a branch in city '", "' of player ' .. ownerID", "' of player ' .. playerID .. ' ordered from ('", "' stands' or ' is gone'", "open branch by player ", "' left the map in turn '",
        "'turn ' .. turn .. ' player ' .. player:GetID() .. ': '", "' branches, fees ' .. milli .. '/' .. FEE_SCALE .. ', paid '", "Log('script loaded')" },
    ["src/Scripts/TsoDTL_Rite.lua"] = { "T.Kit('Rite')", "' starts the ceremony, sacrificed '", "' wave ' .. (wave + 1) .. ': ' .. made .. ' monsters'",
        "' Boss phase ' .. phase .. ' arrives as unit '", "' ends the ceremony'", "' percent production and science, ' .. attached .. ' modifiers'",
        "'notification ' .. messageTag .. ' sent to player ' .. playerID .. ', list '", "'LOC_TSOD_TALRONDE_RITE_END_MESSAGE'", "USER_DEFINED_9" },
    ["src/Scripts/TsoDTL_Eggs.lua"] = { "T.Kit('Eggs')", "'turn ' .. turn .. ' player ' .. playerID .. ': national +'", "', hatch ' .. GetNum(player, KEY_HATCH)", "', paused'" },
    ["src/UI/TsoDTL_Greeting.lua"] = { "'[TsoDTL] Greeting shown: ' .. sTag .. ' to player '", "'[TsoDTL] Greeting ready, ' .. m_LineCount .. ' pair(s) registered'",
        "/InGame/DiplomacyActionView/LeaderResponseText" },
    ["src/UI/TsoDTL_Ledger.lua"] = { "Controls.SyncLabel:SetText", "LOC_TSOD_TALRONDE_LEDGER_SYNC_TURN", "LOC_TSOD_TALRONDE_LEDGER_SYNC_NONE" },
}
-- what g5_dod.sh and its probes read
local G5_SHAPES = {
    ["src/Scripts/TsoDTL_Heragor.lua"] = { "T.Kit('Heragor')", "' ends the ceremony and launches, route '", "' finishes the launch in city ' .. unfinished:GetID() .. ', whose Spaceport is under construction'",
        "' Spaceport step ' .. step .. ' in city '", "' Spaceport step ' .. step .. ' returned ' .. (ok and 'without error'", "', complete '", "' stays unfinished, the launch waits for the city to build it'",
        "' completed ' .. ROUTE.project .. ' in city '", "'TSOD_TALRONDE_HERAGOR_SPACE'" },
    ["src/Scripts/TsoDTL_Eggs.lua"] = { "'claim by player ' .. tostring(playerID) .. ' city '", "TSOD_TALRONDE_CLAIM_EGG" },
    ["src/Scripts/TsoDTL_Dragon.lua"] = { "' injected the Enhancer into '", "TSOD_TALRONDE_INJECT_STIMULANT", "'ABILITY_TSOD_TALRONDE_STIMULANT'" },
    ["src/Scripts/TsoDTL_Rite.lua"] = { "': a converted '", "' was taken back as unit '", "': spread charge returned to unit '", "'ABILITY_TSOD_TALRONDE_ORDEAL_WARD'",
        "'PROMOTION_HEATHEN_CONVERSION'", "Register(Events, 'UnitMoved'" },
    ["src/Core/TsoDTL_Rite.sql"] = { "'ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET'", "'TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET'", "'DISCIPLINE_BARBARIANCOMBAT'" },
    ["src/Texts/TsoDTL_Text_Rite.sql"] = { "'LOC_ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET_NAME'" },
    ["src/Scripts/TsoDTL_Enya.lua"] = { "'TSOD_TALRONDE_ENYA_BRANCH_PCT'", "'TSOD_TALRONDE_ENYA_ANCHOR'", "'TSOD_TALRONDE_ENYA_SANCT_'", "'TSOD_TALRONDE_ENYA_BRANCH_'",
        "'TSOD_TALRONDE_ENYA_COLD'", "'city change via '", "'CityTransfered'" },
    ["src/Scripts/TsoDTL_Mithril.lua"] = { "TSOD_TALRONDE_LEDGER_", "' closed: ' .. reason", "'city taken by Talronde'", "'TSOD_TALRONDE_BRANCH_OPEN'" },
}
for file, shapes in pairs(G5_SHAPES) do
    local text = read(file)
    for _, shape in ipairs(shapes) do
        check("source shape " .. file .. " " .. shape, text:find(shape, 1, true) ~= nil)
    end
end
for file, shapes in pairs(SHAPES) do
    local text = read(file)
    for _, shape in ipairs(shapes) do
        check("source shape " .. file .. " " .. shape, text:find(shape, 1, true) ~= nil)
    end
end
for _, id in ipairs({ { "src/UI/TsoDTL_DragonActions.xml", 'ID="SwitchButton"' }, { "src/UI/TsoDTL_Ledger.xml", 'ID="LedgerButton"' },
    { "src/UI/TsoDTL_Ledger.xml", 'ID="SyncLabel"' }, { "src/UI/TsoDTL_Ledger.xml", 'ID="Window"' } }) do
    check("control " .. id[1] .. " " .. id[2], read(id[1]):find(id[2], 1, true) ~= nil)
end

-- ---------------------------------------------------------------- the drivers against the stand-in
local serial = 0
local function scene(cfg)
    serial = serial + 1
    local d = TMP .. "/s" .. serial
    local userdir = d .. "/pfx/AppData/Local/Firaxis Games/Sid Meier's Civilization VI"
    assert(run("mkdir -p \"" .. userdir .. "\" " .. d .. "/home " .. d .. "/user/Mods/TSODTalrondeEmpire " .. d .. "/user/Saves/Single " .. d .. "/logs"))
    assert(run("echo old-build > " .. d .. "/user/Mods/TSODTalrondeEmpire/marker.txt"))
    assert(run("printf 'TutorialLevel 2\\n' > \"" .. userdir .. "/UserOptions.txt\""))
    local env = assert(io.open(d .. "/home/.civ6env", "w"))
    env:write("export CIV6_LOGS_DIR='" .. d .. "/logs'\nexport CIV6_USER_DIR='" .. d .. "/user'\nexport CIV6_PFX='" .. d .. "/pfx'\nexport CIV6_GAME_DIR='" .. d .. "/game'\n")
    env:close()
    local S = { dir = d, state = d .. "/world", log = d .. "/logs/Lua.log", rt = d .. "/rt", userdir = userdir }
    function S.run(command, extra)
        local vars = table.concat({
            "env -i", "HOME=" .. d .. "/home", "PATH=" .. TMP .. "/bin:" .. LUAJIT:gsub("/[^/]+$", "") .. ":/usr/bin:/bin", "LANG=C.UTF-8",
            "STANDIN_HOME=" .. TMP .. "/stub", "STANDIN_STATE=" .. S.state, "REAL_PYTHON3=" .. REAL_PYTHON3, "PROBES=" .. MOD .. "/tests/probes",
            "STANDIN_CFG='" .. (cfg or "{}") .. "'", "LUALOG=" .. S.log, "SAVE_DIR=" .. d .. "/user/Saves/Single", "RT_STATE=" .. S.rt, "RT_DRY=1",
            "TUNER='" .. TMP .. "/stub/standin.sh'", "DEVBOX_START='" .. TMP .. "/stub/standin.sh devbox'", "MODGROUP='" .. TMP .. "/stub/standin.sh modgroup'",
            extra or "",
        }, " ")
        local out = sh(vars .. " bash " .. command)
        return out
    end
    function S.results() return read(S.rt .. "/results.tsv") end
    -- status of one item: the last line of that item
    function S.status(game, item)
        local status, text
        for line in S.results():gmatch("[^\n]+") do
            local g, i, s, t = line:match("^%S+\t([^\t]+)\t([^\t]+)\t([^\t]+)\t(.*)$")
            if g == game and i == item then status, text = s, t end
        end
        return status, text
    end
    function S.calls() return read(S.state .. ".calls") end
    return S
end
local function expectStatus(S, game, item, wanted, label)
    local status, text = S.status(game, item)
    check((label or "") .. game .. " " .. item .. " = " .. wanted, status == wanted, tostring(status) .. " " .. tostring(text))
end

-- the stand-ins are in front of the real commands, and a call of the real tuner client is refused before it runs
do
    local S = scene()
    local out = S.run("-c 'command -v ps xdotool scrot python3 steam setsid; python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py states; echo rc=$?'")
    check("isolation: every outside command resolves to a stand-in", select(2, out:gsub(TMP:gsub("%p", "%%%0") .. "/bin/", "")) == 6, out)
    check("isolation: the real tuner client is refused", out:find("rc=99", 1, true) and read(S.state .. ".trip"):find("tuner_client.py", 1, true) ~= nil, out)
end

-- the stand-in's contact and movement rules, on which the walk of greet() rests: a scout a script builds within sight meets without a leader
-- screen, and a move request for a plot two turns away is dropped
do
    local S = scene()
    local script = assert(io.open(S.dir .. "/rules.sh", "w"))
    script:write([=[
. tests/retest_harness/drive/common.sh
GAME_ID=rules
open_game MAPSIZE_TINY LEADER_TSOD_ROSETTA_AUGUSTUS LEADER_TSOD_TALRONDE_ANDAR >/dev/null
clear_popups >/dev/null
move() {   # move <plots to the west>: a raw move request of the starting Warrior, then where it stands
    $TUNER run InGame -e "for _, u in Players[0]:GetUnits():Members() do if GameInfo.Units[u:GetType()].UnitType == 'UNIT_WARRIOR' then
        local p = {} p[UnitOperationTypes.PARAM_X], p[UnitOperationTypes.PARAM_Y] = u:GetX() - $1, u:GetY()
        UnitManager.RequestOperation(u, UnitOperationTypes.MOVE_TO, p)
        print('RULES warrior after $1: ' .. u:GetX() .. ',' .. u:GetY()) end end"
}
move 3
move 1
$TUNER run GameCore_Tuner -e 'UnitManager.InitUnit(0, "UNIT_SCOUT", 23, 8) print("RULES scripted met=" .. tostring(Players[0]:GetDiplomacy():HasMet(1)))'
ui diplo tag=none
]=])
    script:close()
    local out = S.run(S.dir .. "/rules.sh")
    check("stand-in: a two-turn move request is dropped", out:find("RULES warrior after 3: 7,8", 1, true) ~= nil, out)
    check("stand-in: a one-turn move request is carried out", out:find("RULES warrior after 1: 6,8", 1, true) ~= nil, out)
    check("stand-in: a scripted scout within sight meets the player", out:find("RULES scripted met=true", 1, true) ~= nil, out)
    check("stand-in: its session is open and no leader screen shows", out:find("part=diplo open=false sessions=1 ", 1, true) ~= nil, out)
end

-- the whole run: deploy, four games, stop
do
    local S = scene()
    local out = S.run(DRIVE .. "run_all.sh")
    local tail = out:sub(-3000)
    check("run_all reaches the summary", out:find("==== all results of this run", 1, true) ~= nil, tail)
    local results = S.results()
    check("run_all: no FAIL and no SKIP", not results:find("\tFAIL\t") and not results:find("\tSKIP\t"),
        table.concat((function()
            local t = {}
            for line in results:gmatch("[^\n]+") do
                if line:find("\tFAIL\t") or line:find("\tSKIP\t") then t[#t + 1] = line end
            end
            return t
        end)(), "\n") .. "\n" .. tail)
    for _, item in ipairs({ "start", "greet-ready", "greet-andar-gawain", "greet-andar-gawain-once", "greet-heragor-gawain", "greet-enya-gawain",
        "73-ai-no-currency", "72-ai-branch", "72-ai-walk", "72-ai-envoy-kept", "73-supply-p1", "73-supply-p2", "73-supply-p3", "73-morph-p3", "73-morph-p2",
        "73-no-human-supply", "72-ai-gold-line", "greet-ready-after-load", "greet-not-again", "errors" }) do
        expectStatus(S, "g1", item, "PASS")
    end
    for _, item in ipairs({ "greet-andar-rosetta", "greet-control-heragor-rosetta", "greet-enya-rosetta" }) do expectStatus(S, "g2", item, "PASS") end
    for _, item in ipairs({ "greet-andar-belsetia", "greet-control-heragor-belsetia", "greet-control-enya-belsetia" }) do expectStatus(S, "g3", item, "PASS") end
    for _, item in ipairs({ "73-no-envoy-without-currency", "73-envoy-with-currency", "72-ledger-sync-line", "72-branch-human", "73-peace-switch-refused",
        "73-war-switch", "74-before", "74-start", "74-pause", "74-pause-hatch", "74-midsave", "74-finish-combat", "74-notice-waits", "74-reward-log",
        "74-notice-sent", "74-notice-body", "74-resume", "errors" }) do
        expectStatus(S, "g4", item, "PASS")
    end
    expectStatus(S, "g4", "74-boss-damage", "INFO")
    local _, boss = S.status("g4", "74-boss-damage")
    check("g4 boss damage line carries the three readings", boss and boss:find("phase 1 0, phase 2 0; a turn later beside dragons 11", 1, true), boss)
    local _, supply = S.status("g1", "73-supply-p3")
    check("g1 supplies of the shareless player: three, six turns apart, then capped", supply and supply:find(":1/3 .*:2/3 .*:3/3 ; gaps 6 6 ") ~= nil, supply)
    expectStatus(S, "deploy", "deploy", "PASS")
    local _, built = S.status("deploy", "deploy")
    check("deploy takes the committed sources", built and built:find("deployed from commit " .. sh("git rev-parse --short HEAD"):gsub("%s+$", ""), 1, true), built)
    expectStatus(S, "stop", "stop", "PASS")
    check("stop puts the old Mods folder back", read(S.dir .. "/user/Mods/TSODTalrondeEmpire/marker.txt"):find("old-build", 1, true) ~= nil)
    check("stop puts TutorialLevel back", read(S.userdir .. "/UserOptions.txt"):find("TutorialLevel 2", 1, true) ~= nil)
    check("stop removes the owner marker and the test saves", read(S.rt .. "/owner") == "" and sh("ls " .. S.dir .. "/user/Saves/Single") == "")
    local calls = S.calls()
    check("the mod group is built with the mod and rebuilt without it", calls:find("--also b2076a79%-a97c%-4a10%-9bf3%-f3249ae961fd") ~= nil
        and select(2, calls:gsub("modgroup ", "")) == 2, calls:match("modgroup[^\n]*"))
    check("the stand-in served the run", select(2, calls:gsub("\nrun ", "")) > 200)
    check("real mouse events reached the stand-in: eight talks and the ledger button", select(2, calls:gsub("\nclick ", "")) >= 11, select(2, calls:gsub("\nclick ", "")))
    check("nothing tried to reach the real client or Steam", read(S.state .. ".trip") == "", read(S.state .. ".trip"))
    check("screenshots asked for", read(S.state .. ".shots"):find("g1%-greet%-andar%-gawain%.png") ~= nil and read(S.state .. ".shots"):find("g4%-end%-notification%.png") ~= nil)
end

-- a running game that is not ours: nothing is sent to it
for _, case in ipairs({ { "{ foreignGame = true }", "foreign game" }, { "{ otherTuner = true }", "tuner in use" } }) do
    local S = scene(case[1])
    local out = S.run(DRIVE .. "run_all.sh")
    check(case[2] .. ": the run stops at the guard", out:find("STOP:", 1, true) ~= nil and out:find("run stopped", 1, true) ~= nil, out:sub(-600))
    check(case[2] .. ": no tuner call, no click, no mod group", S.calls() == "", S.calls())
    check(case[2] .. ": Mods folder untouched", read(S.dir .. "/user/Mods/TSODTalrondeEmpire/marker.txt"):find("old-build", 1, true) ~= nil)
    local out2 = S.run(DRIVE .. "stop.sh")
    check(case[2] .. ": stop.sh leaves it alone", out2:find("STOP:", 1, true) ~= nil and S.calls() == "", out2)
end

-- run_all.sh takes g5 only when asked: G5=1 adds it after the named games
do
    local S = scene()
    local out = S.run(DRIVE .. "run_all.sh g2", "STANDIN_G5=1 G5=1 G5_GAMES=b DEPLOY=0 KEEP=1")
    check("run_all with G5=1 runs g2, then g5", out:find("==== g23_greeting.sh Rosetta", 1, true) ~= nil and out:find("==== g5_dod.sh b", 1, true) ~= nil, out:sub(-800))
    expectStatus(S, "g5b", "77-culture-progress", "PASS", "run_all G5=1: ")
    check("run_all without G5 never names g5", not read(DRIVE .. "run_all.sh"):find("games=(g1 g2 g3 g4 g5)", 1, true))
end

local function fault(cfg, script, game, item, wanted, later, extra)
    local S = scene(cfg)
    local out = S.run(DRIVE .. script, extra)
    expectStatus(S, game, item, wanted or "FAIL", cfg .. ": ")
    if later then
        check(cfg .. ": the script goes on to " .. later, S.status(game, later) ~= nil, out:sub(-1500))
    end
    check(cfg .. ": nothing tried to reach the real client", read(S.state .. ".trip") == "", read(S.state .. ".trip"))
    return S, out
end
fault("{ noHook = true }", "g23_greeting.sh Rosetta", "g2", "greet-andar-rosetta", "FAIL", "greet-enya-rosetta")
-- the walk of greet(): a third player met on the way, requests that move nothing, no plot to start from, a contact made by the placement
do
    local S, out = fault("{ meetThird = 3 }", "g23_greeting.sh Rosetta", "g2", "greet-andar-rosetta", "PASS")
    check("meetThird: the third player's screen is closed on the way", out:find("met player 3 on the way to player 1", 1, true) ~= nil, out:sub(-1500))
    expectStatus(S, "g2", "greet-control-heragor-rosetta", "PASS", "meetThird: ")
    expectStatus(S, "g2", "greet-enya-rosetta", "INFO", "meetThird: ")
end
do
    local S = fault("{ moveIgnored = true }", "g23_greeting.sh Belsetia", "g3", "greet-andar-belsetia", "FAIL", "greet-control-enya-belsetia",
        "MEET_STEPS=2")
    local _, text = S.status("g3", "greet-andar-belsetia")
    check("moveIgnored: three walks from three starts, the unit never leaving them", text and select(2, text:gsub("%[start ", "")) == 3
        and text:find("(unit at ", 1, true) ~= nil and text:find("stopped: no contact after 2 steps", 1, true) ~= nil, text)
end
do
    local S = fault("{ meetNoPlot = true }", "g23_greeting.sh Belsetia", "g3", "greet-andar-belsetia", "FAIL", "greet-control-enya-belsetia")
    local _, text = S.status("g3", "greet-andar-belsetia")
    check("meetNoPlot: the reason is in the result", text and text:find("no_flat_free_plot", 1, true) ~= nil, text)
    S = fault("{ scriptSight = 6 }", "g23_greeting.sh Belsetia", "g3", "greet-andar-belsetia", "FAIL", "greet-control-enya-belsetia")
    _, text = S.status("g3", "greet-andar-belsetia")
    check("scriptSight: the result says the placement made the contact", text and text:find("made by placing the unit at", 1, true) ~= nil, text)
end
fault("{ clickIgnored = true }", "g23_greeting.sh Belsetia", "g3", "greet-andar-belsetia-close", "INFO", "greet-control-enya-belsetia")
fault("{ aiEnvoyVanishes = true }", "g1_ai.sh", "g1", "72-ai-envoy-kept", "FAIL", "72-ai-gold-line", "G1_PASSES=4")
fault("{ noWalk = true }", "g1_ai.sh", "g1", "72-ai-walk", "INFO", "72-ai-envoy-kept", "G1_PASSES=8")
fault("{ aiMorphLate = true }", "g1_ai.sh", "g1", "73-morph-p3", "FAIL", "greet-not-again", "G1_PASSES=8")
fault("{ aiGap = 3 }", "g1_ai.sh", "g1", "73-supply-p3", "FAIL", "72-ai-gold-line", "G1_PASSES=8")
fault("{ modMissing = true }", "g1_ai.sh", "g1", "start", "FAIL")
fault("{ seatMissing = true }", "g4_human.sh", "g4", "start", "FAIL")
fault("{ noEndNotice = true }", "g4_human.sh", "g4", "74-notice-sent", "FAIL", "74-resume")
fault("{ waveDupOnLoad = true }", "g4_human.sh", "g4", "74-midsave", "FAIL", "74-notice-body")
fault("{ saveFails = true }", "g4_human.sh", "g4", "74-midsave", "FAIL", "74-notice-body")
do
    local S = fault("{ attackFails = true }", "g4_human.sh", "g4", "74-finish-combat", "INFO", "74-notice-sent")
    expectStatus(S, "g4", "74-notice-sent", "PASS", "{ attackFails = true }: ")
    fault("{ bossArrivesHurt = 11 }", "g4_human.sh", "g4", "74-boss-damage", "INFO")
end

-- g5_dod.sh: the three games, then its faults (STANDIN_G5 loads stub_g5.lua)
local G5 = "STANDIN_G5=1"
do
    local S = scene()
    local out = S.run(DRIVE .. "g5_dod.sh", G5)
    local results = S.results()
    check("g5: no FAIL and no SKIP", not results:find("\tFAIL\t") and not results:find("\tSKIP\t") and out:find("g5 results", 1, true), results .. out:sub(-1500))
    for _, item in ipairs({ "start", "75-no-patronage-discount", "71-snow-claim", "72-vault-price", "72-vault-replaces", "72-vault-built", "72-arena-replaces",
        "72-arena-built", "75-visibility", "72-relic-fee", "71-snow-hold", "71-grass-no-growth", "73-envoy-not-expelled", "errors" }) do
        expectStatus(S, "g5a", item, "PASS")
    end
    for _, item in ipairs({ "start", "77-no-ceremony", "77-culture-progress", "77-branch-tourism", "77-city-sent", "77-city-back", "77-city-reload", "72-branch-taken",
        "71-ai-growth-heragor", "71-ai-growth-andar", "errors" }) do
        expectStatus(S, "g5b", item, "PASS")
    end
    for _, item in ipairs({ "start", "74-start", "74-discipline-offset", "74-discipline-barbarian", "74-discipline-second-holder", "74-discipline-non-holder",
        "74-discipline-removed", "73-stimulant-national", "73-stimulant-preview", "74-conversion-blocked", "74-conversion-blocked-reload", "74-boss-conversion",
        "74-conversion-refund", "74-conversion-restored", "74-conversion-restored-reload", "74-no-free-city",
        "76-kill-launch", "76-science-stage", "76-map-revealed", "74-moments", "76-moon-multiplier", "76-later-projects", "76-science-victory", "errors-main", "76-spaceport-current",
        "76-spaceport-other", "errors" }) do
        expectStatus(S, "g5c", item, "PASS")
    end
    local _, other = S.status("g5c", "76-spaceport-other")
    check("g5 the second risk case runs the second completion step", other and other:find("Spaceport step 2 in city", 1, true) ~= nil, other)
    local shots = read(S.state .. ".shots")
    for _, name in ipairs({ "g5a%-intel", "g5b%-techtree", "g5b%-civics", "g5b%-culture", "g5c%-panel%-enhancer", "g5c%-rankings", "g5c%-timeline", "g5c%-victory" }) do
        check("g5 screenshot " .. name, shots:find(name) ~= nil)
    end
    check("g5 nothing tried to reach the real client or Steam", read(S.state .. ".trip") == "", read(S.state .. ".trip"))
end
local function faults(cfg, games, wanted, extra)
    local S = scene(cfg)
    local out = S.run(DRIVE .. "g5_dod.sh " .. games, G5 .. " " .. (extra or ""))
    for _, w in ipairs(wanted) do expectStatus(S, w[1], w[2], w[3], cfg .. ": ") end
    check(cfg .. ": nothing tried to reach the real client", read(S.state .. ".trip") == "", read(S.state .. ".trip"))
    return S, out
end
faults("{ g5Starve = true, g5GrassGrows = true, g5NoVisibility = true, g5Patronage = true, g5NoRelicFee = true }", "a", {
    { "g5a", "71-snow-hold", "FAIL" }, { "g5a", "71-grass-no-growth", "FAIL" }, { "g5a", "75-visibility", "FAIL" },
    { "g5a", "75-no-patronage-discount", "FAIL" }, { "g5a", "72-relic-fee", "FAIL" }, { "g5a", "errors", "PASS" } })
faults("{ g5NoRelicSlot = true }", "a", { { "g5a", "72-relic-fee", "INFO" } })
faults("{ g5NoAIGrowth = true, g5EnyaCeremony = true, g5NoTourism = true }", "b", {
    { "g5b", "71-ai-growth-heragor", "FAIL" }, { "g5b", "71-ai-growth-andar", "FAIL" }, { "g5b", "77-no-ceremony", "FAIL" },
    { "g5b", "77-culture-progress", "FAIL" }, { "g5b", "errors", "PASS" } })
faults("{ g5NoBranchPct = true, g5NoPlotClear = true, g5NoBranchClose = true }", "b", {
    { "g5b", "77-branch-tourism", "FAIL" }, { "g5b", "77-city-sent", "FAIL" }, { "g5b", "72-branch-taken", "FAIL" }, { "g5b", "77-city-back", "PASS" },
    { "g5b", "errors", "PASS" } })
faults("{ g5NoOffset = true, g5NoLadder = true, g5NoVictory = true, g5NoSpaceportBuild = true, g5CannotConvert = true }", "c", {
    { "g5c", "74-discipline-offset", "FAIL" }, { "g5c", "74-discipline-second-holder", "FAIL" }, { "g5c", "74-conversion-blocked", "PASS" },
    { "g5c", "74-boss-conversion", "PASS" }, { "g5c", "74-conversion-refund", "INFO" }, { "g5c", "74-conversion-restored", "FAIL" }, { "g5c", "76-moon-multiplier", "FAIL" },
    { "g5c", "76-science-victory", "FAIL" }, { "g5c", "76-spaceport-setup", "SKIP" }, { "g5c", "errors-main", "PASS" } })
faults("{ g5NoTakeBack = true, g5StimOne = true }", "c", {
    { "g5c", "73-stimulant-national", "FAIL" }, { "g5c", "74-boss-conversion", "FAIL" } })
faults("{ g5NoWard = true, g5NoRefund = true, g5OffsetEverywhere = true, g5OffsetSticky = true }", "c", {
    { "g5c", "74-discipline-barbarian", "FAIL" }, { "g5c", "74-discipline-removed", "FAIL" }, { "g5c", "74-conversion-blocked", "FAIL" },
    { "g5c", "74-conversion-blocked-reload", "FAIL" }, { "g5c", "74-boss-conversion", "PASS" }, { "g5c", "74-conversion-refund", "FAIL" },
    { "g5c", "74-conversion-restored", "PASS" } })
faults("{ g5WardStuck = true, g5OffsetAll = true, g5NoAIPolicy = true }", "c", {
    { "g5c", "74-discipline-non-holder", "FAIL" }, { "g5c", "74-discipline-second-holder", "PASS" }, { "g5c", "74-conversion-restored", "FAIL" },
    { "g5c", "74-conversion-restored-reload", "FAIL" } })
do
    local S = faults("{ g5Crash = true }", "c", { { "g5c", "76-spaceport-other", "FAIL" }, { "g5c", "76-spaceport-current", "PASS" } }, "RISK='b a'")
    local _, crash = S.status("g5c", "76-spaceport-other")
    check("g5 a crash is reported as one, with the last log lines and a copy of the log", crash and crash:find("CRASH", 1, true)
        and read(S.rt .. "/g5c_crash_76-spaceport-other.log") ~= "", crash)
end

print(checks .. " checks, " .. failed .. " failed")
if os.getenv("KEEP") then print("kept: " .. TMP) else os.execute("rm -rf " .. TMP) end
os.exit(failed == 0 and 0 or 1)
