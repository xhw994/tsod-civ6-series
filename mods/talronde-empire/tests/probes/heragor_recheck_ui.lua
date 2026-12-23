-- Heragor recheck, UI side (#76): the capital's production queue. State: InGame.
-- Status: probe, not yet run in game.
-- Precondition: a running game with the shipped mod.
-- Run: drive/common.sh probe (tests/enya_harness/drive/recheck_drive.sh puts "local RT = { cmd=.. }" in front of the file).
-- Commands:
--   queue   the capital's queue: its length and how many entries are the Earth Satellite project, and GetNumProjectsAdvanced for it
-- Output: TSODTL_PROBE hrku part=.. k=v ...; every command ends with "part=done cmd=.. ok=.. why=..".
local P = RT or {}
local TAG = "TSODTL_PROBE hrku"
local function emit(part, ...)
    local parts, a = { "part=" .. part }, { ... }
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = a[i] .. "=" .. (tostring(a[i + 1]):gsub("[ \t\r\n]", "_")) end
    print(TAG .. " " .. table.concat(parts, " "))
end
local function done(ok, why) emit("done", "cmd", P.cmd, "ok", ok, "why", why or "none") end

local player = Players[Game.GetLocalPlayer()]

if P.cmd == "queue" then
    local capital = player:GetCities():GetCapitalCity()
    if capital == nil then done(false, "no_capital") return end
    local satellite = GameInfo.Projects["PROJECT_LAUNCH_EARTH_SATELLITE"]
    local queue = capital:GetBuildQueue()
    local size, copies = queue:GetSize(), 0
    for slot = 0, size - 1 do
        local entry = queue:GetAt(slot)
        local row = entry ~= nil and entry.Directive == CityProductionDirectives.PROJECT and GameInfo.Projects[entry.ProjectType] or nil
        if row ~= nil and row.ProjectType == satellite.ProjectType then copies = copies + 1 end
    end
    emit("queue", "city", capital:GetID(), "size", size, "satellite", copies, "advanced", player:GetStats():GetNumProjectsAdvanced(satellite.Index),
        "turn", Game.GetCurrentGameTurn())
    done(true)
else
    done(false, "unknown_command")
end
