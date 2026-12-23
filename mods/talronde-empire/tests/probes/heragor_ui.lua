-- Heragor UI probe: X12 enqueue and the science victory panel read, T44 space progress (#76, impl-plan 4.3 X12, 5.2 T44). State: InGame.
-- Status: probe, not yet run in game.
-- Precondition: a running game with the harness mod TSODTalrondeHeragorProbe enabled, the capital of the player founded; for the satellite: TECH_ROCKETRY and a complete Spaceport
--   (heragor_gp.lua tech and spaceport); for the proxy project: its unlock modifier attached (heragor_gp.lua allow). One command per call:
--   Game property TSODTL_HERAGOR_UICMD (default "read"), written from the Gameplay state (drive/common.sh prop); TSODTL_HERAGOR_PID (default: the local player) and
--   TSODTL_HERAGOR_PROJECT (default PROJECT_LAUNCH_EARTH_SATELLITE) are the same properties heragor_gp.lua reads. The InGame state reads Game properties set in Gameplay.
-- Commands (each prints TSODTL_PROBE hx12ui part=<command> ...):
--   enqueue  the official production request for the project in the capital (CityManager.RequestOperation BUILD with PARAM_PROJECT_TYPE, VALUE_REPLACE_AT and queue slot 0, the single-slot request of ProductionPanel.lua GetBuildInsertMode),
--            after reading CanProduce and CanStartOperation; the request applies a moment later: read after the settle time
--   read     what the science victory panel and the production panel read: PlayerStats:GetNumProjectsAdvanced for the space projects, the panel's stage 1 and 2 flags,
--            light-years, the Spaceport district, CanProduce of every space project, the capital's current production, cost, progress, turns left and production yield
--   reveal   revealed plot count of the player
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/heragor_ui.lua --timeout 60
-- Judge: see RUN.txt, section "X12". enqueue: requested=true and a following read shows current=<project hash> in the same city. read: advSatellite >= 1 after the project finished = the panel counts it
--   (stage1 = true); advMoon etc. stay 0 until their own project finishes; canProduceMoon = true after the satellite finished (route 2) and false after the proxy project (route 1).
-- Output: TSODTL_PROBE hx12ui part=.. k=v ...
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emitList(id, a, n)
    local parts = {}
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. id .. " " .. table.concat(parts, " "))
end
local function emit(id, ...) emitList(id, { ... }, select("#", ...)) end
local function call(obj, name, ...)
    if obj == nil then return "noobj" end
    local f = obj[name]
    if type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR" end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function short(err) return tostring(err):gsub("[ \t\r\n]", "_"):sub(1, 70) end

local ID = "hx12ui"
local CMD = prop("TSODTL_HERAGOR_UICMD") or "read"
local PID = prop("TSODTL_HERAGOR_PID")
local PROJECT = prop("TSODTL_HERAGOR_PROJECT") or "PROJECT_LAUNCH_EARTH_SATELLITE"
local pid = PID
if type(pid) ~= "number" then pid = Game.GetLocalPlayer() end
local player = Players[pid]
if player == nil then emit(ID, "part", CMD, "err", "no_player") return end
local cap = player:GetCities():GetCapitalCity()
if cap == nil then emit(ID, "part", CMD, "err", "no_capital") return end
local project = GameInfo.Projects[PROJECT]
local SPACEPORT = GameInfo.Districts["DISTRICT_SPACEPORT"]
-- the projects the panel and the checks look at, with short names
local SPACE = {
    { "Satellite", "PROJECT_LAUNCH_EARTH_SATELLITE" }, { "Moon", "PROJECT_LAUNCH_MOON_LANDING" }, { "Mars", "PROJECT_LAUNCH_MARS_BASE" },
    { "Exoplanet", "PROJECT_LAUNCH_EXOPLANET_EXPEDITION" }, { "ProbeLaunch", "PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH" },
    { "ProbeSpace", "PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE" }, { "ShippedLaunch", "PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH" },
}

local function revealed()
    local vis = PlayersVisibility ~= nil and PlayersVisibility[pid] or nil
    local total = Map.GetPlotCount()
    if vis == nil or type(vis.IsRevealed) ~= "function" then return -1, total end
    local n = 0
    for i = 0, total - 1 do
        local ok, r = pcall(vis.IsRevealed, vis, i)
        if ok and r then n = n + 1 end
    end
    return n, total
end
-- the panel's own test: a complete district of the Spaceport type
local function hasSpaceport()
    local found = false
    pcall(function()
        for _, d in player:GetDistricts():Members() do
            if d ~= nil and d:IsComplete() and d:GetType() == SPACEPORT.Index then found = true break end
        end
    end)
    return found
end
local function canProduce(q, info)
    if info == nil then return "none" end
    return call(q, "CanProduce", info.Hash, true)
end

if CMD == "enqueue" then
    if project == nil then emit(ID, "part", "enqueue", "err", "unknown_project") return end
    if pid ~= Game.GetLocalPlayer() then
        local ok = pcall(PlayerManager.SetLocalPlayerAndObserver, pid)
        emit(ID, "part", "local", "switched", ok, "now", Game.GetLocalPlayer())
    end
    local q = cap:GetBuildQueue()
    local params = {}
    params[CityOperationTypes.PARAM_PROJECT_TYPE] = project.Hash
    params[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_REPLACE_AT
    params[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = 0
    local can = canProduce(q, project)
    local canStart = call(CityManager, "CanStartOperation", cap, CityOperationTypes.BUILD, params, true)
    local ok, err = pcall(CityManager.RequestOperation, cap, CityOperationTypes.BUILD, params)
    emit(ID, "part", "enqueue", "city", cap:GetID(), "project", PROJECT, "canProduce", can, "canStart", canStart, "requested", ok, "err", ok and "none" or short(err),
        "currentBefore", call(q, "GetCurrentProductionTypeHash"), "projectHash", project.Hash)
elseif CMD == "reveal" then
    local n, total = revealed()
    emit(ID, "part", "reveal", "player", pid, "revealed", n, "total", total, "all", n == total)
else
    local stats = player:GetStats()
    local q = cap:GetBuildQueue()
    local adv = {}
    local fields = { "part", "stats", "player", pid, "turn", Game.GetCurrentGameTurn() }
    for _, entry in ipairs(SPACE) do
        local info = GameInfo.Projects[entry[2]]
        local n = info ~= nil and call(stats, "GetNumProjectsAdvanced", info.Index) or "none"
        adv[entry[1]] = n
        fields[#fields + 1] = "adv" .. entry[1]
        fields[#fields + 1] = n
    end
    fields[#fields + 1] = "lightYears"
    fields[#fields + 1] = call(stats, "GetScienceVictoryPoints")
    fields[#fields + 1] = "lightYearsNeeded"
    fields[#fields + 1] = call(stats, "GetScienceVictoryPointsTotalNeeded")
    emitList(ID, fields, #fields)
    -- the panel's stage flags (WorldRankings_Expansion2.lua): a project counts as finished when the player advanced it or its progress equals its cost
    local function done(shortName, typeName)
        local info = GameInfo.Projects[typeName]
        if info == nil then return "none" end
        if type(adv[shortName]) == "number" and adv[shortName] > 0 then return true end
        local cost = call(q, "GetProjectCost", info.Index)
        return type(cost) == "number" and cost > 0 and call(q, "GetProjectProgress", info.Index) == cost
    end
    local n, total = revealed()
    emit(ID, "part", "panel", "stage1", done("Satellite", "PROJECT_LAUNCH_EARTH_SATELLITE"), "stage2", done("Moon", "PROJECT_LAUNCH_MOON_LANDING"), "spaceport", hasSpaceport(),
        "revealed", n, "total", total, "hasRocketry", call(player:GetTechs(), "HasTech", GameInfo.Technologies["TECH_ROCKETRY"].Index), "currentHash", call(q, "GetCurrentProductionTypeHash"),
        "satelliteHash", GameInfo.Projects["PROJECT_LAUNCH_EARTH_SATELLITE"].Hash)
    local fields2 = { "part", "can", "city", cap:GetID() }
    for _, entry in ipairs(SPACE) do
        fields2[#fields2 + 1] = "can" .. entry[1]
        fields2[#fields2 + 1] = canProduce(q, GameInfo.Projects[entry[2]])
    end
    emitList(ID, fields2, #fields2)
    if project ~= nil then
        emit(ID, "part", "progress", "city", cap:GetID(), "project", PROJECT, "cost", call(q, "GetProjectCost", project.Index), "progress", call(q, "GetProjectProgress", project.Index),
            "turnsLeft", call(q, "GetTurnsLeft", project.ProjectType), "productionYield", call(q, "GetProductionYield"), "cityProduction", call(cap, "GetYield", YieldTypes.PRODUCTION), "citySci", call(cap, "GetYield", YieldTypes.SCIENCE),
            "isCurrent", call(q, "GetCurrentProductionTypeHash") == project.Hash, "turn", Game.GetCurrentGameTurn())
    end
end
