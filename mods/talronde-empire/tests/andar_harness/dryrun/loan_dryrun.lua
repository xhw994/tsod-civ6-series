-- Dry run of drive/loan_drive.sh against loan_standin.lua. Run from the mod root:  luajit tests/andar_harness/dryrun/loan_dryrun.lua
-- Expected: "N checks, 0 failed". It proves the driver and probe logic and their verdicts with the shipped script, never an engine behaviour.
-- Isolation: HOME holds a .civ6env into a temporary folder; TUNER and DEVBOX_START are stand-ins; ps, xdotool, scrot, steam, setsid and python3 resolve to
-- wrappers in that folder, which answer from the stand-in or refuse, so nothing reaches the game, port 4318 or a Mods folder.
local MOD = io.popen("pwd"):read("*l")
local DRY = MOD .. "/tests/andar_harness/dryrun"
local TMP = io.popen("mktemp -d"):read("*l")
local LUAJIT = io.popen("command -v luajit"):read("*l")
local checks, failed = 0, 0
local function check(name, cond, detail)
    checks = checks + 1
    if not cond then
        failed = failed + 1
        print("FAIL " .. name .. (detail and ("\n" .. detail) or ""))
    end
end
local function sh(command) return os.execute(command) == 0 end
local function write(path, text)
    local f = assert(io.open(path, "w"))
    f:write(text)
    f:close()
end
local function read(path)
    local f = io.open(path, "r")
    if f == nil then return "" end
    local text = f:read("*a")
    f:close()
    return text
end

for _, file in ipairs({ "tests/probes/andar_loan_gp.lua", "tests/andar_harness/dryrun/loan_standin.lua" }) do
    check("luajit -bl " .. file, sh("luajit -bl " .. file .. " > /dev/null"))
end
check("bash -n loan_drive.sh", sh("bash -n tests/andar_harness/drive/loan_drive.sh"))

assert(sh("mkdir -p " .. TMP .. "/bin"))
local standin = LUAJIT .. " " .. DRY .. "/loan_standin.lua"
local wrappers = {
    ps = "exec " .. standin .. " ps \"$@\"",
    xdotool = "case $1 in key) exec " .. standin .. " key \"$2\" ;; *) exit 0 ;; esac",
    scrot = "exit 0",
    steam = "exit 99", setsid = "exit 99", python3 = "exit 99",
}
for name, body in pairs(wrappers) do
    write(TMP .. "/bin/" .. name, "#!/bin/bash\n" .. body .. "\n")
    assert(sh("chmod +x " .. TMP .. "/bin/" .. name))
end

local serial = 0
local function drive(cfg)
    serial = serial + 1
    local d = TMP .. "/s" .. serial
    assert(sh("mkdir -p " .. d .. "/home " .. d .. "/user/Saves/Single " .. d .. "/logs && touch " .. d .. "/logs/Lua.log"))
    write(d .. "/home/.civ6env", "export CIV6_LOGS_DIR='" .. d .. "/logs'\nexport CIV6_USER_DIR='" .. d .. "/user'\nexport CIV6_PFX='" .. d .. "/pfx'\n")
    local command = table.concat({
        "env -i", "HOME=" .. d .. "/home", "PATH=" .. TMP .. "/bin:" .. LUAJIT:gsub("/[^/]+$", "") .. ":/usr/bin:/bin", "LANG=C.UTF-8", "RT_DRY=1",
        "TUNER='" .. standin .. "'", "DEVBOX_START='" .. standin .. " devbox'", "MODGROUP=false", "STANDIN_STATE=" .. d .. "/world",
        "LUALOG=" .. d .. "/logs/Lua.log", "SAVE_DIR=" .. d .. "/user/Saves/Single", "RT_STATE=" .. d .. "/rt", "MOD=" .. MOD, "STANDIN_CFG='" .. cfg .. "'",
        "bash tests/andar_harness/drive/loan_drive.sh", ">" .. d .. "/out 2>&1",
    }, " ")
    os.execute(command)
    local results, out = {}, read(d .. "/out")
    for line in read(d .. "/rt/results.tsv"):gmatch("[^\n]+") do
        local _, _, item, status, text = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
        if item then results[item] = { status = status, text = text } end
    end
    return results, out, d
end

local function failures(results)
    local list = {}
    for item, r in pairs(results) do
        if r.status == "FAIL" then list[#list + 1] = item .. ": " .. r.text end
    end
    table.sort(list)
    return table.concat(list, "\n")
end
local function status(results, item) return results[item] and results[item].status or "absent" end

local ALL = { "start", "loan-short", "loan-second", "loan-third", "loan-active", "loan-once", "reload", "war-default", "pillage", "war-kept", "expiry",
    "andar-war", "errors" }
local function passes(name, cfg)
    local results, out, d = drive(cfg)
    check(name .. ": no FAIL", failures(results) == "", failures(results) .. "\n" .. out:sub(-3000))
    for _, item in ipairs(ALL) do check(name .. ": " .. item .. " passes", status(results, item) == "PASS", item .. " is " .. status(results, item)) end
    local spreads = 0
    for item, r in pairs(results) do
        if item:find("^spread%-") and r.status == "PASS" then spreads = spreads + 1 end
    end
    check(name .. ": a spread check for each turn until the short loan ran out", spreads >= 5, "spread checks: " .. spreads)
    return results, out, d
end

local results, out, d = passes("engine as seen", "{}")
check("the save is removed", read(d .. "/user/Saves/Single/TSODTL_RT_LOAN.Civ6Save") == "")
check("the deal lines are printed", out:find("deal enacted with player 1", 1, true) ~= nil)
passes("the AI answers without enacting: accepted by the driver", "{ aiAdjusts = true }")
passes("the payment stays one turn past the term: no extra spread", "{ expiryShift = 1 }")

results = drive("{ noWorkingDeal = true }")
check("no working deal: the first loan fails and the run stops", status(results, "loan-short") == "FAIL" and status(results, "loan-second") == "absent",
    failures(results))
results = drive("{ expiryShift = -1 }")
check("a payment gone before the term is reported by expiry", status(results, "expiry") == "FAIL", failures(results))
results = drive("{ noPillageEvent = true }")
check("no pillage event is reported", status(results, "pillage") == "FAIL" and status(results, "war-default") == "PASS", failures(results))

os.execute("rm -rf " .. TMP)
print(checks .. " checks, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
