-- Stub game environment for the Heragor harness dry run. Library: local S = dofile("tests/heragor_harness/dryrun/stub_env.lua"), then
--   S.new(cfg) -> world W (plain data), S.run(W, file, state) -> printed lines, S.endTurn(W).
-- Command line (the stand-in tuner of the drive scripts):
--   luajit stub_env.lua run <GameCore_Tuner|InGame|MainMenu> <file | -e code> [--timeout N]   (world in $STANDIN_STATE, rows appended to $LUALOG, config in $STANDIN_CFG)
-- It models only what the Heragor probes call: players 0 (human) and 1 (AI) with a capital each, a square map with ownership, techs, districts, build queues with projects, the space
-- projects with their prerequisites, modifiers (reveal, flat yields, science tiers, ladder rungs), visibility and the science victory counters. It proves no engine behaviour (impl-plan 0.4).
local S = {}

local GRID = 16
local CAPITALS = { [0] = { 5, 5 }, [1] = { 11, 11 } }
local DEFAULT_CFG = {
    createDistrictWorks = true, createIncompleteWorks = true, finishNeedsCurrent = true, enqueueWorks = true, revealWorks = true,
    satelliteCounts = true, aiQueues = false, currentReturns = "name", noSites = false,
}

local function byName(rows, key)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index = i - 1
        row.Hash = 1000000 + i - 1
        t[row[key]], t[row.Index] = row, row
    end
    return t
end
local PROJECTS = byName({
    { ProjectType = "PROJECT_LAUNCH_EARTH_SATELLITE", Cost = 900, PrereqTech = "TECH_ROCKETRY", PrereqDistrict = "DISTRICT_SPACEPORT", Reveal = true },
    { ProjectType = "PROJECT_LAUNCH_MOON_LANDING", Cost = 1500, PrereqTech = "TECH_SATELLITES", PrereqDistrict = "DISTRICT_SPACEPORT", PrereqProject = "PROJECT_LAUNCH_EARTH_SATELLITE" },
    { ProjectType = "PROJECT_LAUNCH_MARS_BASE", Cost = 1800, PrereqTech = "TECH_NANOTECHNOLOGY", PrereqDistrict = "DISTRICT_SPACEPORT", PrereqProject = "PROJECT_LAUNCH_MOON_LANDING" },
    { ProjectType = "PROJECT_LAUNCH_EXOPLANET_EXPEDITION", Cost = 2100, PrereqTech = "TECH_SMART_MATERIALS", PrereqDistrict = "DISTRICT_SPACEPORT", PrereqProject = "PROJECT_LAUNCH_MARS_BASE" },
    { ProjectType = "PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH", Cost = 1, NeedsAllow = true, Reveal = true },
    { ProjectType = "PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE", Cost = 100000 },
}, "ProjectType")
local TECHS = byName({ { TechnologyType = "TECH_ROCKETRY" }, { TechnologyType = "TECH_SATELLITES" }, { TechnologyType = "TECH_NANOTECHNOLOGY" },
    { TechnologyType = "TECH_SMART_MATERIALS" }, { TechnologyType = "TECH_OFFWORLD_MISSION" } }, "TechnologyType")
local DISTRICTS = byName({ { DistrictType = "DISTRICT_CITY_CENTER" }, { DistrictType = "DISTRICT_SPACEPORT" } }, "DistrictType")
local SPACEPORT = DISTRICTS["DISTRICT_SPACEPORT"].Index

function S.new(cfg)
    local W = { turn = 1, props = {}, localPlayer = 0, cfg = {}, players = {}, plots = {}, listening = false }
    for k, v in pairs(DEFAULT_CFG) do W.cfg[k] = v end
    for k, v in pairs(cfg or {}) do W.cfg[k] = v end
    for pid, c in pairs(CAPITALS) do
        W.players[pid] = { leader = pid == 0 and "LEADER_T_ROOSEVELT" or "LEADER_VICTORIA", techs = {}, mods = {}, props = {}, districts = {}, advanced = {}, revealed = false,
            cities = { { id = 100 + pid, x = c[1], y = c[2], pop = 3, mods = {}, queue = { current = nil, progress = {} }, pid = pid } } }
    end
    return W
end

local function plotKey(x, y) return x .. "," .. y end
local function plotOf(W, x, y)
    if x < 0 or y < 0 or x >= GRID or y >= GRID then return nil end
    local k = plotKey(x, y)
    W.plots[k] = W.plots[k] or { props = {} }
    return W.plots[k]
end
local function rungPercent(player)
    local pct = 0
    for _, id in ipairs(player.mods) do
        local n = id:match("SPACE_(%d+)$")
        if n then pct = pct + tonumber(n) * 5 end
    end
    return pct
end
local function hasMod(list, name) for _, id in ipairs(list) do if id == name then return true end end return false end
local function tiers(W, city)
    local plot = plotOf(W, city.x, city.y)
    local n = 0
    for k = 1, 10 do if plot.props["TSOD_TALRONDE_HERAGOR_SCI_" .. k] == 1 then n = n + 1 end end
    return n
end
local function cityYield(W, city, kind)
    local base = kind == "prod" and 5 or 3
    if hasMod(city.mods, kind == "prod" and "TSOD_TALRONDE_HERAGOR_PROBE_BASE_PROD" or "TSOD_TALRONDE_HERAGOR_PROBE_BASE_SCI") then base = base + 200 end
    if kind == "sci" then base = base * (1 + 0.04 * tiers(W, city)) end
    return base
end
local function hasDistrictType(player, index, complete)
    for _, d in ipairs(player.districts) do if d.type == index and (not complete or d.complete) then return true end end
    return false
end
local function canProduce(W, player, city, info)
    if info.PrereqTech and not player.techs[TECHS[info.PrereqTech].Index] then return false end
    if info.PrereqDistrict and not hasDistrictType(player, SPACEPORT, true) then return false end
    if info.PrereqProject and (player.advanced[PROJECTS[info.PrereqProject].Index] or 0) == 0 then return false end
    if info.NeedsAllow and not hasMod(player.mods, "TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_LAUNCH") then return false end
    return (player.advanced[info.Index] or 0) == 0 or info.ProjectType:find("PROBE_SPACE") ~= nil
end

function S.env(W, state)
    local E = setmetatable({}, { __index = _G })
    local out = {}
    E.__lines = out
    E.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        out[#out + 1] = table.concat(parts, "\t")
    end
    local gp = state == "gp"
    E.GameInfo = { Projects = PROJECTS, Technologies = TECHS, Districts = DISTRICTS, Modifiers = {} }
    E.YieldTypes = { PRODUCTION = 1, SCIENCE = 2 }
    E.CityOperationTypes = { BUILD = 1, PARAM_PROJECT_TYPE = "P", PARAM_INSERT_MODE = "M", VALUE_EXCLUSIVE_INSERT = 1, VALUE_REPLACE_AT = 2, PARAM_QUEUE_DESTINATION_LOCATION = "D" }
    E.Game = {}
    function E.Game.GetLocalPlayer() return W.localPlayer end
    function E.Game.GetCurrentGameTurn() return W.turn end
    function E.Game.SetProperty(_, k, v) W.props[k] = v end
    function E.Game.GetProperty(a, b)
        local k = b
        if type(a) == "string" then k = a end
        return W.props[k]
    end
    E.Map = {}
    function E.Map.GetPlotCount() return GRID * GRID end
    local function plotObj(x, y)
        local p = plotOf(W, x, y)
        if p == nil then return nil end
        local o = {}
        function o:GetX() return x end
        function o:GetY() return y end
        function o:GetIndex() return y * GRID + x end
        function o:GetOwner()
            for pid, c in pairs(CAPITALS) do if math.max(math.abs(x - c[1]), math.abs(y - c[2])) <= 3 then return pid end end
            return -1
        end
        function o:GetProperty(k) return p.props[k] end
        function o:SetProperty(k, v) p.props[k] = v end
        function o:GetDistrictType() return p.district or -1 end
        function o:CanHaveDistrict(index, pid)
            if W.cfg.noSites or p.district ~= nil or self:GetOwner() ~= pid then return false end
            for _, city in ipairs(W.players[pid].cities) do if city.x == x and city.y == y then return false end end
            return true
        end
        return o
    end
    function E.Map.GetPlot(x, y) return plotObj(x, y) end
    E.PlayerConfigurations = setmetatable({}, { __index = function(_, pid)
        return { GetLeaderTypeName = function() return W.players[pid].leader end }
    end })
    E.PlayersVisibility = setmetatable({}, { __index = function(_, pid)
        return { IsRevealed = function(_, i) return W.players[pid].revealed or (i % 7 == 0) end }
    end })
    E.PlayerManager = { SetLocalPlayerAndObserver = function(pid) W.localPlayer = pid end }
    E.Events = { CityProjectCompleted = { Add = function() W.listening = true end } }
    E.CityManager = {}
    function E.CityManager.CanStartOperation() return true end
    -- the BUILD request of the UI: queues the project when the city can produce it (the engine applies it a moment later; the stub at once)
    function E.CityManager.RequestOperation(cityObj, op, params)
        local hash = params[E.CityOperationTypes.PARAM_PROJECT_TYPE]
        local player = W.players[cityObj:GetOwner()]
        for index = 0, 5 do
            local p = PROJECTS[index]
            if p.Hash == hash and W.cfg.enqueueWorks and canProduce(W, player, nil, p) then
                for _, city in ipairs(player.cities) do if city.id == cityObj:GetID() then city.queue.current = p.Index end end
            end
        end
    end

    local function reveal(player) if W.cfg.revealWorks then player.revealed = true end end
    local function complete(city, info)
        local player = W.players[city.pid]
        local counts = not (info.ProjectType:find("SATELLITE") and W.cfg.satelliteCounts == false)
        player.advanced[info.Index] = (player.advanced[info.Index] or 0) + (counts and 1 or 0)
        city.queue.progress[info.Index] = info.Cost
        city.queue.current = nil
        if info.Reveal then reveal(player) end
        if W.listening then E.print("TSODTL_PROBE hx12 part=completed player=" .. city.pid .. " city=" .. city.id .. " project=" .. info.Index .. " cancelled=false") end
    end
    local function queueObj(city)
        local player = W.players[city.pid]
        local q = {}
        function q:CurrentlyBuilding()
            local cur = city.queue.current
            if cur == nil then return nil end
            return W.cfg.currentReturns == "hash" and PROJECTS[cur].Hash or PROJECTS[cur].ProjectType
        end
        function q:FinishProgress()
            if city.queue.current == nil and W.cfg.finishNeedsCurrent then error("nothing is being built") end
            complete(city, PROJECTS[city.queue.current])
        end
        local function create(complete_flag)
            return function(_, index, plotIndex, percent)
                local x, y = plotIndex % GRID, math.floor(plotIndex / GRID)
                if complete_flag == "full" and not W.cfg.createDistrictWorks then error("CreateDistrict is not available") end
                if complete_flag == "incomplete" and not W.cfg.createIncompleteWorks then error("CreateIncompleteDistrict is not available") end
                plotOf(W, x, y).district = index
                table.insert(player.districts, { type = index, complete = true, x = x, y = y, city = city.id })
            end
        end
        q.CreateDistrict = create("full")
        q.CreateIncompleteDistrict = create("incomplete")
        function q:AddProgress(a, b) if W.cfg.addProgressWorks ~= true then error("AddProgress needs a queued item") end end
        function q:GetTurnsLeft() return city.queue.current and 10 or -1 end
        if not gp then
            function q:CanProduce(hash) for index = 0, 5 do if PROJECTS[index].Hash == hash then return canProduce(W, player, city, PROJECTS[index]) end end return false end
            function q:GetCurrentProductionTypeHash() return city.queue.current and PROJECTS[city.queue.current].Hash or 0 end
            function q:GetProjectCost(index) return PROJECTS[index].Cost end
            function q:GetProjectProgress(index) return city.queue.progress[index] or 0 end
            function q:GetProductionYield() return cityYield(W, city, "prod") end
            local gt = q.GetTurnsLeft
            function q:GetTurnsLeft(name)
                local cur = city.queue.current
                if cur == nil or type(name) == "string" and PROJECTS[name].Index ~= cur then return -1 end
                return gt(self)
            end
        end
        return q
    end
    local function cityObj(city)
        local c = {}
        function c:GetID() return city.id end
        function c:GetOwner() return city.pid end
        function c:GetX() return city.x end
        function c:GetY() return city.y end
        function c:GetPopulation() return city.pop end
        function c:ChangePopulation(d) city.pop = city.pop + d end
        function c:GetYield(kind) return cityYield(W, city, kind == 1 and "prod" or "sci") end
        function c:AttachModifierByID(id) table.insert(city.mods, id) end
        function c:GetBuildQueue() return queueObj(city) end
        function c:GetDistricts()
            return { HasDistrict = function(_, index) for _, d in ipairs(W.players[city.pid].districts) do if d.type == index and d.city == city.id then return true end end return false end }
        end
        return c
    end
    E.Players = setmetatable({}, { __index = function(_, pid)
        local player = W.players[pid]
        if player == nil then return nil end
        local p = {}
        function p:GetCities()
            return {
                GetCapitalCity = function() return cityObj(player.cities[1]) end,
                GetCount = function() return #player.cities end,
                Members = function()
                    local i = 0
                    return function() i = i + 1 if player.cities[i] then return i, cityObj(player.cities[i]) end end
                end,
            }
        end
        function p:GetTechs()
            return {
                HasTech = function(_, index) return player.techs[index] == true end,
                SetTech = function(_, index, v) player.techs[index] = v end,
                GetScienceYield = function() return cityYield(W, player.cities[1], "sci") end,
            }
        end
        function p:AttachModifierByID(id)
            if id == "" or id:find("NOSUCH") then error("no such modifier") end
            table.insert(player.mods, id)
            if id:find("REVEAL") then reveal(player) end
        end
        function p:GetProperty(k) return player.props[k] end
        function p:SetProperty(k, v) player.props[k] = v end
        function p:GetDistricts()
            return { Members = function()
                local i = 0
                return function()
                    i = i + 1
                    local d = player.districts[i]
                    if d then return i, { GetType = function() return d.type end, IsComplete = function() return d.complete end } end
                end
            end }
        end
        function p:GetStats()
            return {
                GetNumProjectsAdvanced = function(_, index) return player.advanced[index] or 0 end,
                GetScienceVictoryPoints = function() return 0 end, GetScienceVictoryPointsTotalNeeded = function() return 50 end,
            }
        end
        return p
    end })
    local base = {}
    for k in pairs(E) do base[k] = true end
    E.__baseline = base
    return E
end

function S.run(W, file, state)
    local E = S.env(W, state)
    local chunk, err = loadfile(file)
    assert(chunk, err)
    setfenv(chunk, E)
    chunk()
    return E.__lines
end

function S.runCode(W, code, state)
    local E = S.env(W, state)
    local chunk, err = loadstring(code)
    assert(chunk, err)
    setfenv(chunk, E)
    chunk()
    return E.__lines
end

-- end of the local player's turn: the turn rises, projects in production gain their production times the ladder, an AI may queue the satellite
function S.endTurn(W)
    W.turn = W.turn + 1
    for pid, player in pairs(W.players) do
        for _, city in ipairs(player.cities) do
            local cur = city.queue.current
            if cur ~= nil and PROJECTS[cur].ProjectType:find("PROBE_SPACE") then
                local gain = math.floor(cityYield(W, city, "prod") * (1 + rungPercent(player) / 100))
                city.queue.progress[cur] = (city.queue.progress[cur] or 0) + gain
            end
            if W.cfg.aiQueues and pid ~= 0 and cur == nil and canProduce(W, player, city, PROJECTS[0]) then city.queue.current = PROJECTS[0].Index end
        end
    end
end

-- text serialisation of the world for the stand-in tuner
local function ser(v)
    if type(v) == "table" then
        local parts = {}
        for k, x in pairs(v) do parts[#parts + 1] = "[" .. ser(k) .. "]=" .. ser(x) end
        return "{" .. table.concat(parts, ",") .. "}"
    elseif type(v) == "string" then return string.format("%q", v)
    else return tostring(v) end
end
S.serialize = ser

if arg and arg[0] and arg[0]:match("stub_env%.lua$") then
    local statePath = os.getenv("STANDIN_STATE") or "/tmp/standin_heragor_state.lua"
    local logPath = os.getenv("LUALOG") or "/tmp/standin_heragor_Lua.log"
    local f = io.open(statePath, "r")
    local W
    if f then
        local text = f:read("*a")
        f:close()
        W = loadstring("return " .. text)()
    else
        W = S.new(loadstring("return " .. (os.getenv("STANDIN_CFG") or "{}"))())
    end
    local state = arg[2] == "InGame" and "ui" or "gp"
    local lines
    if arg[3] == "-e" then
        lines = S.runCode(W, arg[4], state)
    elseif arg[3]:match("heragor_endturn%.lua$") then
        S.endTurn(W)
        lines = { "TSODTL_PROBE hend part=endturn turn=" .. W.turn .. " request=true" }
    else
        lines = S.run(W, arg[3], state)
    end
    local log = io.open(logPath, "a")
    for _, line in ipairs(lines) do
        print(line)
        log:write("[00:00:00.000] ", line, "\n")
    end
    log:close()
    local o = io.open(statePath, "w")
    o:write(ser(W))
    o:close()
end

return S
