-- Dry run of the X1, X2 and X3 probe files against a small model of the engine objects they call. Run from the mod root:
--   luajit tests/eggs_harness/dryrun/x_dryrun.lua [-v]
-- The model follows the engine facts recorded in docs/research/probe-results.json (growth modifiers add up, overall = housing x (1 + sum),
-- clamped at 0, attached modifiers show after the next turn, amenity needed = ceil(pop / 2)). It proves that the probe files run, print
-- parseable rows and judge as intended; it does not prove any engine behaviour: only Lua.log from a real game does.

local VERBOSE = arg and arg[1] == "-v"
local PROBES = "tests/probes/"
local failures, checks = 0, 0
local function check(cond, what)
    checks = checks + 1
    if not cond then failures = failures + 1 end
    print((cond and "PASS " or "FAIL ") .. what)
end

local WIDTH, HEIGHT = 40, 24
local GROWTH = {
    TSOD_TALRONDE_EGGS_PROBE_STOP_220_CITY = -2.2, TSOD_TALRONDE_EGGS_PROBE_STOP_120_CITY = -1.2,
    TSOD_TALRONDE_EGGS_PROBE_STOP_100_CITY = -1.0, SURPLUS_LOGISTICS_EXTRA_GROWTH = 0.2,
    TSOD_TALRONDE_EGGS_PROBE_MIMIC_COLONIAL_15 = 0.15, TSOD_TALRONDE_EGGS_PROBE_MIMIC_PALENQUE_15 = 0.15,
    TSOD_TALRONDE_EGGS_PROBE_MIMIC_FERTILITY_10 = 0.1,
}
local PLAYER_GROWTH = {
    TSOD_TALRONDE_EGGS_PROBE_STOP_220 = -2.2, TSOD_TALRONDE_EGGS_PROBE_STOP_120 = -1.2, TSOD_TALRONDE_EGGS_PROBE_STOP_100 = -1.0,
    HANGING_GARDEN_ADDGROWTH = 0.15, WC_RES_CITY_GROWTH_BONUS = 0.2,
}
local HAPPY_MOD = { [0] = -1, [1] = -1, [2] = -0.3, [3] = -0.15, [4] = 0, [5] = 0.1, [6] = 0.2 }
local HAPPY_NAMES = { [0] = "HAPPINESS_REVOLT", "HAPPINESS_UNREST", "HAPPINESS_UNHAPPY", "HAPPINESS_DISPLEASED", "HAPPINESS_CONTENT",
    "HAPPINESS_HAPPY", "HAPPINESS_ECSTATIC" }

-- Builds one world and the two Lua states (Gameplay and UI) over it.
local function newWorld(opts)
    local W = { turn = 1, props = {}, cities = {}, serial = 0, pending = false, lines = {}, units = {}, unitSerial = 0,
        plotProps = {}, handlers = { begin = {}, blocking = {}, gpTurn = {} }, playerMods = { [0] = {}, [1] = {} } }
    local seed = 7
    -- fixed pseudo-random draw: the probes must not depend on the run
    local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648 return seed % n + 1 end

    local function terrainAt(x, y)
        if x == 0 or y == 0 or x == WIDTH - 1 or y == HEIGHT - 1 then return nil end
        if y <= 3 or y >= 20 then return 0 end
        if y == 4 or y == 19 then return 1 end
        return (y % 2 == 0) and 2 or 3
    end
    local FOOD = { [0] = 0, 1, 2, 1 }
    local TERRAINS = { [0] = "TERRAIN_SNOW", "TERRAIN_TUNDRA", "TERRAIN_GRASS", "TERRAIN_PLAINS" }
    local function dist(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
    local function ownerOf(x, y)
        for _, c in ipairs(W.cities) do if dist(c.x, c.y, x, y) <= 1 then return c.owner end end
        return -1
    end
    local plots = {}
    local function plotAt(x, y)
        if x < 0 or y < 0 or x >= WIDTH or y >= HEIGHT then return nil end
        local i = y * WIDTH + x
        if plots[i] then return plots[i] end
        local p = { x = x, y = y, i = i }
        function p:GetX() return x end
        function p:GetY() return y end
        function p:GetIndex() return i end
        function p:IsWater() return terrainAt(x, y) == nil end
        function p:GetOwner() return ownerOf(x, y) end
        function p:GetFeatureType() return -1 end
        function p:GetResourceType() return -1 end
        function p:GetTerrainType() return terrainAt(x, y) or 9 end
        function p:GetYield() local t = terrainAt(x, y); return t and FOOD[t] or 0 end
        function p:GetProperty(k) return W.plotProps[i .. k] end
        function p:SetProperty(k, v) W.plotProps[i .. k] = v end
        plots[i] = p
        return p
    end

    -- growth model
    local function cityMods(c, id) for _, m in ipairs(c.mods) do if m == id then return true end end return false end
    local function amenities(c) local a = 2 for _, m in ipairs(c.mods) do local b = m:match("EGGS_PROBE_AMENITY_(%d+)$") if b then a = a + tonumber(b) end end return a end
    local function happyIdx(c)
        local s = amenities(c) - math.ceil(c.pop / 2)
        if s >= 5 then return 6 elseif s >= 3 then return 5 elseif s >= 0 then return 4 elseif s >= -2 then return 3
        elseif s >= -4 then return 2 elseif s >= -6 then return 1 end
        return 0
    end
    local function housing(c) return 3 + (cityMods(c, "TSOD_TALRONDE_EGGS_PROBE_HOUSING_10") and 10 or 0) end
    local function housingMod(c)
        local hs = housing(c) - c.pop
        if hs >= 2 then return 1 elseif hs == 1 then return 0.5 elseif hs >= -4 then return 0.25 end
        return 0
    end
    local function other(c)
        local s = 0
        for _, m in ipairs(c.mods) do s = s + (GROWTH[m] or 0) end
        for _, m in ipairs(W.playerMods[c.owner]) do s = s + (PLAYER_GROWTH[m] or 0) end
        return s
    end
    local function liveOverall(c) return math.max(0, housingMod(c) * (1 + HAPPY_MOD[happyIdx(c)] + other(c))) end
    local function snap(c) c.snap = { overall = liveOverall(c), housing = housingMod(c), happy = HAPPY_MOD[happyIdx(c)], other = other(c) } end
    local function playerHas(c, id) for _, m in ipairs(W.playerMods[c.owner]) do if m == id then return true end end return false end
    local function foodYield(c)
        local f = 2 + (c.rich and 6 or 0)
        if playerHas(c, "TSOD_TALRONDE_EGGS_PROBE_FOOD_PER_POP") then f = f + 2 * c.pop end
        if cityMods(c, "TSOD_TALRONDE_EGGS_PROBE_FOOD_PLUS_20") then f = f + 20 end
        return f
    end
    local function surplus(c) return foodYield(c) - 2 * c.pop end
    local function threshold(c) local n = c.pop return math.floor(15 + 8 * (n - 1) + (n - 1) ^ 1.5) end
    local function faith(c)
        if (W.plotProps[plotAt(c.x, c.y).i .. "TSOD_TALRONDE_EGGS_PROBE_X2_ECSTATIC"] or 0) < 1 then return 0 end
        return (cityMods(c, "TSOD_TALRONDE_EGGS_PROBE_X2_FAITH_CITY") and 7 or 0) + (playerHas(c, "TSOD_TALRONDE_EGGS_PROBE_X2_FAITH_PLAYER") and 100 or 0)
    end

    -- city names: the pool of the owner's civilization, first `depth` unused entries, random inside that window
    local CIVS = { [0] = { type = "CIVILIZATION_AMERICA", depth = opts.depth0 or 1 }, [1] = { type = "CIVILIZATION_ENGLAND", depth = 5 } }
    local POOL = {}
    local POOL_PREFIX = "LOC_" .. "CITY_NAME_TSOD_TALRONDE_EGGS_PROBE"
    for i = 1, 20 do POOL[i] = string.format("%s_%03d", POOL_PREFIX, i) end
    local function takeName(owner)
        local depth, window = CIVS[owner].depth, {}
        for i, tag in ipairs(POOL) do
            local taken = false
            for _, c in ipairs(W.cities) do if c.owner == owner and c.name == tag then taken = true end end
            if not taken and #window < depth then window[#window + 1] = tag end
        end
        if #window == 0 then return "GENERIC_CITY_" .. (W.serial + 1) end
        return window[rnd(#window)]
    end

    local function foundCity(owner, x, y, name)
        W.serial = W.serial + 1
        local c = { id = W.serial * 65536 + (W.serial - 1), owner = owner, x = x, y = y, pop = 1, food = 0, mods = {}, queue = 0,
            rich = terrainAt(x, y) == 2 or terrainAt(x, y) == 3, name = name }
        c.name = name or takeName(owner)
        W.cities[#W.cities + 1] = c
        snap(c)
        return c
    end

    -- views: the same city model exposes different methods in the two Lua states
    local views = { gp = {}, ui = {} }
    local function cityView(c, state)
        if views[state][c] then return views[state][c] end
        local v, g = {}, {}
        function v:GetID() return c.id end
        function v:GetX() return c.x end
        function v:GetY() return c.y end
        function v:GetName() return c.name end
        function v:GetPopulation() return c.pop end
        function v:ChangePopulation(d) c.pop = math.max(1, c.pop + d); c.food = 0 end
        function v:GetOwner() return c.owner end
        function v:AttachModifierByID(id)
            if id:find("EGGS_PROBE") == nil and GROWTH[id] == nil then error("unknown modifier " .. id) end
            c.mods[#c.mods + 1] = id
        end
        function v:GetYield(yt) if yt == 0 then return foodYield(c) elseif yt == 5 then return faith(c) end return 0 end
        function v:GetGrowth() return g end
        function g:GetAmenities() return amenities(c) end
        function g:GetHappiness() return happyIdx(c) end
        function g:GetFoodSurplus() return surplus(c) end
        function g:GetHousing() return housing(c) end
        function g:GetTurnsUntilGrowth() return 99 end
        if state == "ui" then
            function g:GetOverallGrowthModifier() return c.snap.overall end
            function g:GetHousingGrowthModifier() return c.snap.housing end
            function g:GetHappinessGrowthModifier() return c.snap.happy end
            function g:GetOtherGrowthModifier() return c.snap.other end
            function g:GetOccupationGrowthModifier() return 0 end
            function g:GetLoyaltyGrowthModifier() return 0 end
            function g:GetFood() return c.food end
            function g:GetGrowthThreshold() return threshold(c) end
            function g:GetTurnsUntilStarvation() return 0 end
            function g:GetAmenitiesNeeded() return math.ceil(c.pop / 2) end
            function v:GetBuildQueue()
                local q = {}
                function q:GetSize() return c.queue end
                function q:CanProduce() return true end
                return q
            end
        end
        views[state][c] = v
        return v
    end

    local function playerView(pid, state)
        local p = {}
        local pc = {}
        local function list()
            local l = {}
            for _, c in ipairs(W.cities) do if c.owner == pid then l[#l + 1] = cityView(c, state) end end
            return l
        end
        function pc:Members() local l = list() local i = 0 return function() i = i + 1 if l[i] then return i, l[i] end end end
        function pc:FindID(id) for _, c in ipairs(W.cities) do if c.id == id and c.owner == pid then return cityView(c, state) end end end
        function pc:GetCapitalCity() return list()[1] end
        function pc:GetCount() return #list() end
        function pc:IsValidFoundLocation(x, y)
            local pl = plotAt(x, y)
            if pl == nil or pl:IsWater() then return false end
            local o = ownerOf(x, y)
            if o ~= -1 and o ~= pid then return false end
            for _, c in ipairs(W.cities) do if dist(c.x, c.y, x, y) < 4 then return false end end
            return true
        end
        function pc:Create(x, y)
            if not self:IsValidFoundLocation(x, y) then return nil end
            return cityView(foundCity(pid, x, y), state)
        end
        function p:GetCities() return pc end
        function p:AttachModifierByID(id) table.insert(W.playerMods[pid], id) end
        function p:GetCivilizationType() return pid end
        function p:GetCulture() return { CanProgress = function() return false end } end
        function p:GetTechs() return { CanResearch = function() return false end } end
        function p:GetUnits()
            local u = {}
            function u:Create(typeIndex, x, y)
                W.unitSerial = W.unitSerial + 1
                local unit = { id = W.unitSerial, t = typeIndex, x = x, y = y, owner = pid }
                W.units[#W.units + 1] = unit
                return { GetID = function() return unit.id end, GetX = function() return x end, GetY = function() return y end,
                    GetType = function() return typeIndex end }
            end
            function u:Members()
                local l = {}
                for _, unit in ipairs(W.units) do
                    if unit.owner == pid then
                        l[#l + 1] = { GetID = function() return unit.id end, GetX = function() return unit.x end,
                            GetY = function() return unit.y end, GetType = function() return unit.t end, raw = unit }
                    end
                end
                local i = 0
                return function() i = i + 1 if l[i] then return i, l[i] end end
            end
            return u
        end
        return p
    end

    local function event()
        local e = { fns = {} }
        function e.Add(f) e.fns[#e.fns + 1] = f end
        function e.Remove(f) for i, x in ipairs(e.fns) do if x == f then table.remove(e.fns, i) return end end end
        return e
    end
    local function iterator(rows) local i = 0 return function() i = i + 1 return rows[i] end end
    local function infoTable(rows, key)
        local t = {}
        for i, row in ipairs(rows) do row.Index = i - 1 t[row[key]] = row t[i - 1] = row end
        return setmetatable(t, { __call = function() return iterator(rows) end })
    end

    local function newEnv(state)
        local E = setmetatable({}, { __index = _G })
        E.print = function(...)
            local parts = {}
            for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
            local line = table.concat(parts, "\t")
            W.lines[#W.lines + 1] = line
            if VERBOSE then print("    | " .. line) end
        end
        local game = { GetLocalPlayer = function() return 0 end, GetCurrentGameTurn = function() return W.turn end }
        function game:GetProperty(k) return W.props[k] end
        function game:SetProperty(k, v) W.props[k] = v end
        -- the probes call Game.GetCurrentGameTurn() and Game:GetProperty(); one table serves both call styles
        E.Game = setmetatable({}, { __index = function(_, k)
            if k == "GetLocalPlayer" or k == "GetCurrentGameTurn" then return game[k] end
            return function(_, ...) return game[k](game, ...) end
        end })
        E.Players = { [0] = playerView(0, state), [1] = playerView(1, state) }
        E.PlayerConfigurations = { [0] = { GetCivilizationTypeName = function() return CIVS[0].type end },
            [1] = { GetCivilizationTypeName = function() return CIVS[1].type end } }
        local terr = {}
        for i = 0, 3 do terr[#terr + 1] = { TerrainType = TERRAINS[i] } end
        local civRows = { { CivilizationType = CIVS[0].type, RandomCityNameDepth = CIVS[0].depth },
            { CivilizationType = CIVS[1].type, RandomCityNameDepth = CIVS[1].depth } }
        local nameRows = {}
        for _, owner in ipairs({ 0, 1 }) do
            for i, tag in ipairs(POOL) do nameRows[#nameRows + 1] = { CivilizationType = CIVS[owner].type, CityName = tag, SortIndex = 0, ID = #nameRows + 1 } end
        end
        local units = { { UnitType = "UNIT_BUILDER", Hash = 11 }, { UnitType = "UNIT_SETTLER", Hash = 12 } }
        E.GameInfo = {
            Terrains = infoTable(terr, "TerrainType"),
            Happinesses = (function() local rows = {} for i = 0, 6 do rows[#rows + 1] = { HappinessType = HAPPY_NAMES[i] } end return infoTable(rows, "HappinessType") end)(),
            Civilizations = infoTable(civRows, "CivilizationType"),
            CityNames = function() return iterator(nameRows) end,
            Units = infoTable(units, "UnitType"),
            Civics = function() return iterator({}) end,
            Technologies = function() return iterator({}) end,
        }
        E.Map = { GetPlotCount = function() return WIDTH * HEIGHT end,
            GetPlotByIndex = function(i) return plotAt(i % WIDTH, math.floor(i / WIDTH)) end,
            GetPlot = function(x, y) return plotAt(x, y) end,
            GetPlotDistance = dist,
            GetNeighborPlots = function(x, y, r)
                local l = {}
                for dx = -r, r do for dy = -r, r do
                    if math.max(math.abs(dx), math.abs(dy)) == r then local p = plotAt(x + dx, y + dy) if p then l[#l + 1] = p end end
                end end
                return l
            end }
        E.YieldTypes = { FOOD = 0, PRODUCTION = 1, GOLD = 2, SCIENCE = 3, CULTURE = 4, FAITH = 5 }
        if state == "gp" then
            E.GameEvents = { PlayerTurnStarted = W.handlers.gpTurn }
            E.GameEvents.PlayerTurnStarted = event()
            W.gpTurn = E.GameEvents.PlayerTurnStarted
        else
            E.Events = { LocalPlayerTurnBegin = event(), EndTurnBlockingChanged = event() }
            W.uiEvents = E.Events
            E.ActionTypes = { ACTION_ENDTURN = 1 }
            E.UI = { RequestAction = function() W.pending = true end, RequestPlayerOperation = function() end }
            E.CityOperationTypes = { BUILD = 1, PARAM_UNIT_TYPE = 2, PARAM_INSERT_MODE = 3, VALUE_EXCLUSIVE_INSERT = 4 }
            E.CityManager = { RequestOperation = function(c) for _, m in ipairs(W.cities) do if m.id == c:GetID() then m.queue = 1 end end end }
            E.EndTurnBlockingTypes = { ENDTURN_BLOCKING_CIVIC = 1, ENDTURN_BLOCKING_RESEARCH = 2 }
            E.PlayerOperations = {}
            E.UnitOperationTypes = { FOUND_CITY = 1 }
            E.UnitManager = { RequestOperation = function(u)
                local raw = u.raw
                for i, unit in ipairs(W.units) do
                    if unit == raw then
                        table.remove(W.units, i)
                        foundCity(raw.owner, raw.x, raw.y)
                        return
                    end
                end
            end }
            E.Locale = { Lookup = function(tag) return "zh:" .. tostring(tag) end }
        end
        return E
    end

    W.gp, W.ui = newEnv("gp"), newEnv("ui")
    -- the capitals exist before the probes run
    foundCity(0, 20, 12, POOL[1])
    foundCity(1, 8, 12, POOL[1])

    function W.run(state, file)
        local chunk, err = loadfile(PROBES .. file)
        assert(chunk, err)
        setfenv(chunk, state == "gp" and W.gp or W.ui)
        W.lines = {}
        chunk()
        return W.lines
    end
    -- one engine turn: grow, snapshot the modifiers, fire the turn events; the UI end-turn request is answered once per call
    function W.advance()
        W.turn = W.turn + 1
        for _, c in ipairs(W.cities) do
            local gain = surplus(c) * c.snap.overall
            c.food = c.food + gain
            if c.food >= threshold(c) then c.pop = c.pop + 1 c.food = 0 end
            if c.food < 0 then c.food = 0 end
            snap(c)
        end
        for _, f in ipairs(W.gpTurn.fns) do f(0) end
        for _, f in ipairs(W.uiEvents.LocalPlayerTurnBegin.fns) do f() end
    end
    function W.drain(limit)
        local n = 0
        while W.pending and n < (limit or 40) do
            W.pending = false
            local before = #W.lines
            W.advance()
            n = n + 1
        end
        return n
    end
    function W.find(part, pred)
        local rows = {}
        for _, line in ipairs(W.lines) do
            local f = {}
            for k, v in line:gmatch("(%w+)=(%S+)") do f[k] = v end
            if f.part == part and (pred == nil or pred(f)) then rows[#rows + 1] = f end
        end
        return rows
    end
    function W.snapCity(id) for _, c in ipairs(W.cities) do if c.id == id then snap(c) end end end
    return W
end

-- X1 ---------------------------------------------------------------------------------------------------------------------------------
print("== X1")
do
    local W = newWorld({})
    W.run("gp", "x1_setup.lua")
    local setup = W.find("setup_done")
    check(#setup == 1 and setup[1].n == "14" and setup[1].missing == "none", "x1_setup founds the 14 scenario cities")
    local lines = {}
    local function collect() for _, l in ipairs(W.lines) do lines[#lines + 1] = l end end
    local verdicts = {}
    for _, stage in ipairs({ "A", "B", "C", "D" }) do
        if stage ~= "A" then
            W.run("gp", "x1_stage.lua")
            check(#W.find("stage_done") == 1, "x1_stage moves to stage " .. stage)
        end
        W.lines = {}
        W.run("ui", "x1_watch.lua")
        W.drain()
        local reads = #W.find("read")
        local v = {}
        for _, row in ipairs(W.find("verdict")) do v[row.scn] = row end
        verdicts[stage] = v
        check(reads == 14 * 6, "stage " .. stage .. ": 6 readings of 14 cities (" .. reads .. ")")
        check(#W.find("done") == 1, "stage " .. stage .. ": watcher stops with part=done")
    end
    for _, s in ipairs({ "K220E", "K220H", "RSNOW", "RNORM", "P6", "P14" }) do
        for _, stage in ipairs({ "A", "B", "C" }) do
            check(verdicts[stage][s] and verdicts[stage][s].pass == "true", "stop 220 city " .. s .. " passes in stage " .. stage)
        end
    end
    check(verdicts.A.C0.pass == "true" and verdicts.C.C0.pass == "true", "control C0 shows growth in stage A and C")
    check(verdicts.A.K120E.pass == "true" and verdicts.B.K120E.pass == "false" and verdicts.C.K120E.pass == "false",
        "stop 120 holds ecstatic alone, breaks with the garden and the world-congress resolution (table 2.2)")
    check(verdicts.A.K100E.pass == "false", "stop 100 leaves growth in an ecstatic city (table 2.2)")
    check(verdicts.D.C0.pass == "false" and verdicts.D.K220E.pass == "true", "stage D: the player-scope stop 220 also stops C0, so it no longer grows")
end

-- X2 ---------------------------------------------------------------------------------------------------------------------------------
print("== X2")
do
    local W = newWorld({})
    W.run("gp", "x2_init.lua")
    local init = W.find("init")
    check(#init == 1 and init[1].amenitiesAfter == "7" and init[1].faithCityOk == "true", "x2_init lifts the supply to 7 and attaches both readers")
    local agree, neededOk, markerOk, effectOk, pops = 0, 0, 0, 0, {}
    for _ = 1, 15 do
        W.run("gp", "x2_step.lua")
        local mark = W.find("mark")[1]
        if mark and mark.agree == "true" then agree = agree + 1 end
        local ui = W.run("ui", "x2_read.lua")
        local row = W.find("ui")[1]
        if row then
            if row.neededOk == "true" then neededOk = neededOk + 1 end
            if row.markerOk == "true" then markerOk = markerOk + 1 end
            if row.effectOk == "true" then effectOk = effectOk + 1 end
            pops[#pops + 1] = row.pop
        end
    end
    check(pops[#pops] == "16", "x2 steps reach population 16")
    check(agree == 15 and neededOk == 15 and markerOk == 15 and effectOk == 15, "x2 rows agree: mark " .. agree .. ", needed " .. neededOk .. ", marker " .. markerOk .. ", effect " .. effectOk)
    -- turn mode: the marker writer runs at every turn start while the population steps down
    W.props.TSODTL_X2_DOWN = 1
    W.run("gp", "x2_step.lua")
    W.run("ui", "x2_read.lua")
    W.lines = {}
    for _ = 1, 4 do W.advance() end
    check(#W.find("turnmark") == 4, "x2 marker writer runs at each turn start")
end

-- X3 ---------------------------------------------------------------------------------------------------------------------------------
print("== X3")
for _, depth in ipairs({ 1, 5 }) do
    local W = newWorld({ depth0 = depth })
    W.run("gp", "x3_found.lua")
    local sum = W.find("summary")[1]
    local found = W.find("found")
    check(sum ~= nil and sum.made == "24" and sum.depth == tostring(depth), "depth " .. depth .. ": 24 cities founded, depth read " .. tostring(sum and sum.depth))
    check(sum.exhaustedAt == "21", "depth " .. depth .. ": the 21st city (capital + 19 pool names + 1) is the first overflow, exhaustedAt=" .. tostring(sum.exhaustedAt))
    if depth == 1 then
        check(sum.maxRank == "1" and sum.notFirstRank == "0", "depth 1: every name is the first free one")
    else
        check(tonumber(sum.maxRank) <= 5 and tonumber(sum.maxRank) > 1, "depth 5: ranks stay inside the first five free names (maxRank " .. sum.maxRank .. ")")
    end
    local ui = W.run("ui", "x3_read.lua")
    check(#W.find("ui") == 25, "x3_read lists the 25 cities")
end
do
    local W = newWorld({})
    W.props.TSODTL_X3_COUNT = 5
    W.run("gp", "x3_settlers.lua")
    check(#W.find("settler") == 5, "x3_settlers puts 5 settlers on sites")
    for _ = 1, 5 do W.run("ui", "x3_settle.lua") end
    W.props.TSODTL_X3_COUNT = 0
    W.run("gp", "x3_found.lua")
    local sum = W.find("summary")[1]
    check(sum.existing == "6" and sum.made == "0", "x3_found with count 0 only reports the 6 existing cities")
end

print(string.format("%d checks, %d failed", checks, failures))
os.exit(failures == 0 and 0 or 1)
