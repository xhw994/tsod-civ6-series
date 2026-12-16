-- Dry run of the Gorgon probe files against a small stub world: proves syntax, nil calls and branch logic, nothing about the engine.
-- Run from the repository root: luajit mods/cecil-empire/tests/probes/gorgon_dryrun.lua   (prints every probe line, then "dry run: N files, M lines, 0 errors")
-- The order below follows RUN.txt. The stub knows only the calls the probes make; a call it does not know stops the run with the missing name.

local DIR = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local W, H = 24, 24

local function info_table(rows, key)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index, row.Hash = i - 1, 1000 + i
        if key then t[row[key]] = row end
        t[row.Index] = row
    end
    return setmetatable(t, { __call = function() local i = 0 return function() i = i + 1 return rows[i] end end })
end

local world
local function reset()
    world = { turn = 1, props = {}, units = {}, nextUnit = 100, plots = {}, players = {}, local_player = 0 }
    GameInfo = {
        Units = info_table({
            { UnitType = "UNIT_SETTLER", FoundCity = true }, { UnitType = "UNIT_WARRIOR" }, { UnitType = "UNIT_BIPLANE", Cost = 430 },
            { UnitType = "UNIT_FIGHTER" }, { UnitType = "UNIT_BOMBER" }, { UnitType = "UNIT_CATAPULT" },
            { UnitType = "UNIT_OBSERVATION_BALLOON", PrereqTech = "TECH_FLIGHT", Cost = 240 }, { UnitType = "UNIT_DRONE", PrereqTech = "TECH_COMPUTERS", Cost = 420 },
            { UnitType = "UNIT_TSOD_GORGON_PLATFORM", PrereqTech = "TECH_FLIGHT", Cost = 280, AirSlots = 1, CanTrain = true },
            { UnitType = "UNIT_BUILDER" }, { UnitType = "UNIT_SCOUT" } }, "UnitType"),
        Technologies = info_table({ { TechnologyType = "TECH_INDUSTRIALIZATION" }, { TechnologyType = "TECH_FLIGHT" },
            { TechnologyType = "TECH_ADVANCED_FLIGHT" }, { TechnologyType = "TECH_COMPUTERS" }, { TechnologyType = "TECH_BRONZE_WORKING" } }, "TechnologyType"),
        TechnologyPrereqs = info_table({ { Technology = "TECH_FLIGHT", PrereqTech = "TECH_INDUSTRIALIZATION" },
            { Technology = "TECH_ADVANCED_FLIGHT", PrereqTech = "TECH_FLIGHT" }, { Technology = "TECH_COMPUTERS", PrereqTech = "TECH_ADVANCED_FLIGHT" } }),
        Improvements = info_table({ { ImprovementType = "IMPROVEMENT_AIRSTRIP" }, { ImprovementType = "IMPROVEMENT_FARM" },
            { ImprovementType = "IMPROVEMENT_PLANTATION" } }, "ImprovementType"),
        Improvement_ValidResources = info_table({ { ImprovementType = "IMPROVEMENT_PLANTATION", ResourceType = "RESOURCE_SILK" },
            { ImprovementType = "IMPROVEMENT_PLANTATION", ResourceType = "RESOURCE_WINE" } }),
        Buildings = info_table({ { BuildingType = "BUILDING_MONUMENT" } }, "BuildingType"),
        Resources = info_table({ { ResourceType = "RESOURCE_SILK" }, { ResourceType = "RESOURCE_WINE" }, { ResourceType = "RESOURCE_IRON" },
            { ResourceType = "RESOURCE_COFFEE" } }, "ResourceType"),
        Civics = info_table({ { CivicType = "CIVIC_CODE_OF_LAWS" } }, "CivicType"),
    }
    local function plot(x, y)
        local p = { x = x, y = y, props = {}, improvement = -1, owner = -1, resource = -1, city = nil }
        p.water = x < 2 or y < 2 or x > W - 3 or y > H - 3
        p.mountain = (x * 7 + y * 3) % 23 == 0
        return setmetatable(p, { __index = function(t, k)
            local P = {}
            function P.GetX(s) return s.x end
            function P.GetY(s) return s.y end
            function P.GetIndex(s) return s.y * W + s.x end
            function P.IsWater(s) return s.water end
            function P.IsMountain(s) return s.mountain end
            function P.IsImpassable(s) return false end
            function P.IsHills(s) return false end
            function P.IsCity(s) return s.city ~= nil end
            function P.IsOwned(s) return s.owner ~= -1 end
            function P.GetOwner(s) return s.owner end
            function P.GetImprovementType(s) return s.improvement end
            function P.GetResourceType(s) return s.resource end
            function P.GetProperty(s, k2) local v = s.props[k2] if v == nil then return end return v end
            function P.SetProperty(s, k2, v) s.props[k2] = v end
            function P.GetWorkerCount(s) return (s.worked and 1 or 0) end
            function P.GetYield(s, y)
                if y == 1 then return 2 + ((s.props.TSOD_CE_GORGON_PROBE_P3A_PLOT or 0) >= 1 and 4 or 0) end
                return 1 + ((s.props.TSOD_CE_GORGON_PROBE_P3B_PROD or 0) >= 1 and 2 or 0)
            end
            function P.GetAirUnits(s)
                local out = {}
                for _, u in pairs(world.units) do if u.air and u.x == s.x and u.y == s.y then out[#out + 1] = u.obj end end
                return out
            end
            return P[k]
        end })
    end
    for y = 0, H - 1 do for x = 0, W - 1 do world.plots[y * W + x] = plot(x, y) end end
end

local function dist(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
local function unitIndex(name) return GameInfo.Units[name].Index end
local function typeName(u) return GameInfo.Units[u.type].UnitType end

local function newUnit(owner, name, x, y)
    local rec = { id = world.nextUnit, owner = owner, type = unitIndex(name), x = x, y = y, damage = 0, moves = 2, props = {}, abilities = {} }
    world.nextUnit = world.nextUnit + 1
    rec.air = name == "UNIT_BIPLANE" or name == "UNIT_FIGHTER" or name == "UNIT_BOMBER"
    local O = {}
    function O.GetID() return rec.id end
    function O.GetType() return rec.type end
    function O.GetX() return rec.x end
    function O.GetY() return rec.y end
    function O.GetOwner() return rec.owner end
    function O.GetDamage() return rec.damage end
    function O.GetMovesRemaining() return rec.moves end
    function O.GetMaxMoves() return 2 end
    function O.ChangeMovesRemaining(_, d) rec.moves = rec.moves + d end
    function O.GetProperty(_, k) local v = rec.props[k] if v == nil then return end return v end
    function O.SetProperty(_, k, v) rec.props[k] = v end
    function O.GetRange() return typeName(rec) == "UNIT_CATAPULT" and (rec.near and 3 or 2) or 0 end
    function O.GetBombardCombat() return 35 end
    function O.GetUpgradeCost() return 100 end
    function O.GetAirSlots() return typeName(rec) == "UNIT_TSOD_GORGON_PLATFORM" and 1 + (rec.abilities.ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT or 0) or 0 end
    function O.GetAirUnits()
        local out = {}
        for _, u in pairs(world.units) do if u.air and u.x == rec.x and u.y == rec.y and rec ~= u then out[#out + 1] = u.obj end end
        return #out > 0, out
    end
    function O.GetAbility()
        return {
            GetAbilityCount = function(_, a) return rec.abilities[a] or (a == "ABILITY_OBSERVATION_STRENGTH_BONUS" and typeName(rec) == "UNIT_TSOD_GORGON_PLATFORM" and 1 or 0) end,
            ChangeAbilityCount = function(_, a, d) rec.abilities[a] = (rec.abilities[a] or 0) + d end,
        }
    end
    rec.obj = O
    world.units[rec.id] = rec
    return O
end

local function members(list) return function() return ipairs(list) end end

local function newPlayer(id)
    local P = { id = id, cities = {}, techs = {}, gold = 0, resources = {}, props = {}, mods = {} }
    local pl = {}
    function pl.GetID() return id end
    function pl.AttachModifierByID(_, m) P.mods[#P.mods + 1] = m end
    function pl.GetProperty(_, k) local v = P.props[k] if v == nil then return end return v end
    function pl.SetProperty(_, k, v) P.props[k] = v end
    function pl.GetTreasury() return { ChangeGoldBalance = function(_, d) P.gold = P.gold + d end } end
    function pl.GetDiplomacy()
        return { SetHasMet = function() end, DeclareWarOn = function() end, HasOpenBordersFrom = function() return false end,
            HasMet = function() return true end, IsAtWarWith = function() return false end }
    end
    function pl.GetTechs()
        return { HasTech = function(_, i) return P.techs[i] == true end, SetTech = function(_, i, v) P.techs[i] = v end,
            CanResearch = function() return true end }
    end
    function pl.GetCulture() return { CanProgress = function() return true end } end
    function pl.GetResources()
        return { GetResourceAmount = function(_, i) return P.resources[i] or 0 end,
            ChangeResourceAmount = function(_, i, d) P.resources[i] = (P.resources[i] or 0) + d end,
            HasResource = function(_, i) return (P.resources[i] or 0) > 0 end }
    end
    function pl.GetUnits()
        return {
            Members = function() local l = {} for _, u in pairs(world.units) do if u.owner == id then l[#l + 1] = u.obj end end table.sort(l, function(a, b) return a.GetID() < b.GetID() end) return ipairs(l) end,
            FindID = function(_, uid) local u = world.units[uid] if u and u.owner == id then return u.obj end end,
        }
    end
    function pl.GetCities()
        return {
            GetCount = function() return #P.cities end,
            GetCapitalCity = function() return P.cities[1] end,
            Members = function() return ipairs(P.cities) end,
            FindID = function(_, cid) return P.cities[1] end,
            Create = function(_, x, y)
                local pop, plot = 1, world.plots[y * W + x]
                local C = {}
                function C.GetID() return 65536 + #P.cities end
                function C.GetX() return x end
                function C.GetY() return y end
                function C.GetOwner() return id end
                function C.GetPopulation() return pop end
                function C.ChangePopulation(_, d) pop = pop + d end
                function C.GetYield(_, y2)
                    local base = y2 == 1 and 4 or 3
                    if y2 == 1 then
                        local c = world.plots[y * W + x]
                        for _, k in ipairs({ "TSOD_CE_GORGON_PROBE_P3_DIST", "TSOD_CE_GORGON_PROBE_P3C_CITY" }) do
                            if (c.props[k] or 0) >= 1 then base = base + 4 end
                        end
                    end
                    return base
                end
                function C.GetBuildQueue() return { CreateBuilding = function() end, GetSize = function() return 1 end, CanProduce = function() return true end,
                    GetUnitCost = function() return 0 end } end
                function C.GetGrowth() return { GetFoodSurplus = function() return C.GetYield(nil, 1) - 2 end, GetFood = function() return 10 end,
                    GetAmenities = function() return 2 end, GetAmenitiesFromLuxuries = function() return 0 end, GetHappiness = function() return 1 end,
                    GetAmenitiesNeeded = function() return 1 end } end
                function C.GetOwnedPlots()
                    local out = {}
                    for dx = -2, 2 do for dy = -2, 2 do
                        local p = world.plots[(y + dy) * W + (x + dx)]
                        if p then p.owner = id; p.worked = (dx == 1 and dy == 0); out[#out + 1] = p end
                    end end
                    return out
                end
                plot.city = C
                P.cities[#P.cities + 1] = C
                return C
            end,
        }
    end
    return pl
end

local function install()
    reset()
    local out = {}
    PlayerConfigurations = setmetatable({}, { __index = function(_, i) return { GetCivilizationTypeName = function() return "CIVILIZATION_TSOD_CECIL" end } end })
    Players = { [0] = newPlayer(0), [1] = newPlayer(1) }
    -- every player starts with a settler
    newUnit(0, "UNIT_SETTLER", 10, 10)
    newUnit(1, "UNIT_SETTLER", 16, 16)
    Game = setmetatable({}, { __index = function(_, k)
        local G = {
            GetProperty = function(_, key) local v = world.props[key] if v == nil then return end return v end,
            SetProperty = function(_, key, v) world.props[key] = v end,
        }
        if G[k] then return G[k] end
        if k == "GetCurrentGameTurn" then return function() return world.turn end end
        if k == "GetLocalPlayer" then return function() return world.local_player end end
    end })
    Map = {
        GetPlot = function(x, y) if x < 0 or y < 0 or x >= W or y >= H then return nil end return world.plots[y * W + x] end,
        GetPlotByIndex = function(i) return world.plots[i] end,
        GetPlotDistance = dist,
    }
    Units = { GetUnitsInPlot = function(p)
        local out = {}
        for _, u in pairs(world.units) do if u.x == p:GetX() and u.y == p:GetY() then out[#out + 1] = u.obj end end
        return out
    end }
    UnitManager = {
        InitUnit = function(pid, name, x, y) return newUnit(pid, name, x, y) end,
        Kill = function(u) world.units[u.GetID()] = nil end,
        PlaceUnit = function(u, x, y) local r = world.units[u.GetID()] r.x, r.y = x, y end,
        CanStartOperation = function() return true end,
        CanStartCommand = function() return true, { [UnitCommandResults.UNIT_TYPE] = GameInfo.Units["UNIT_TSOD_GORGON_PLATFORM"].Index } end,
        RequestOperation = function(u, op, params)
            local r = world.units[u.GetID()]
            if op == UnitOperationTypes.REBASE or op == UnitOperationTypes.MOVE_TO then
                r.x, r.y = params[UnitOperationTypes.PARAM_X], params[UnitOperationTypes.PARAM_Y]
            end
        end,
        GetOperationTargets = function(u, op)
            local list, r = {}, world.units[u.GetID()]
            for idx, p in pairs(world.plots) do
                if dist(r.x, r.y, p.x, p.y) <= 6 and (p.city or p.improvement == 0 or op == UnitOperationTypes.AIR_ATTACK) then list[#list + 1] = idx end
            end
            return { [UnitOperationResults.PLOTS] = list }
        end,
    }
    ImprovementBuilder = { CanHaveImprovement = function() return true end,
        SetImprovementType = function(p, idx) p.improvement = idx end }
    Cities = { GetPlotPurchaseCity = function() return nil end, GetPlotWorkingCity = function() return nil end }
    PlayersVisibility = setmetatable({}, { __index = function() return { IsVisible = function() return true end } end })
    DealManager = { GetWorkingDeal = function() return {} end,
        GetPossibleDealItems = function() return { { ForType = 0, MaxAmount = 1, IsValid = true } } end }
    YieldTypes = { FOOD = 1, PRODUCTION = 2 }
    UnitOperationTypes = { REBASE = 1, MOVE_TO = 2, AIR_ATTACK = 3, PARAM_X = "X", PARAM_Y = "Y" }
    UnitOperationResults = { PLOTS = "PLOTS" }
    UnitCommandTypes = { UPGRADE = 5 }
    UnitCommandResults = { UNIT_TYPE = "UNIT_TYPE" }
    WarTypes = { SURPRISE_WAR = 1 }
    MilitaryFormationTypes = { STANDARD_MILITARY_FORMATION = 0 }
    DealDirection = { OUTGOING = 1 }
    DealItemTypes = { RESOURCES = 1 }
    ActionTypes = { ACTION_ENDTURN = 1 }
    CityOperationTypes = { BUILD = 1, PARAM_UNIT_TYPE = "U", PARAM_INSERT_MODE = "I", VALUE_EXCLUSIVE_INSERT = 1 }
    PlayerOperations = { PARAM_CIVIC_TYPE = 1, PARAM_INSERT_MODE = 2, VALUE_EXCLUSIVE = 3, PROGRESS_CIVIC = 4, PARAM_TECH_TYPE = 5, RESEARCH = 6 }
    EndTurnBlockingTypes = { ENDTURN_BLOCKING_CIVIC = 1, ENDTURN_BLOCKING_RESEARCH = 2 }
    local hooks = {}
    local function ev(name) return { Add = function(f) hooks[name] = hooks[name] or {} table.insert(hooks[name], f) end,
        Remove = function() end } end
    Events = { LocalPlayerTurnBegin = ev("begin"), EndTurnBlockingChanged = ev("block") }
    UI = { RequestAction = function() world.turn = world.turn + 1 for _, f in ipairs(hooks.begin or {}) do f() end end,
        RequestPlayerOperation = function() end }
    CityManager = { RequestOperation = function() end }
    PlayerManager = { SetLocalPlayerAndObserver = function(i) world.local_player = i end }
    return out
end

local sequence = {
    { "gorgon_p1_setup.lua" }, { "gorgon_p1.lua" }, { "gorgon_p1_read.lua" }, { "gorgon_p1_move.lua" }, { "gorgon_p1_sortie.lua" },
    { "gorgon_p1_variant_b.lua" }, { "gorgon_p1_variant_b.lua" }, { "gorgon_p1_variant_c.lua" }, { "gorgon_p1_read.lua" }, { "gorgon_p1_kill.lua" },
    { "gorgon_turn.lua" },
    { "gorgon_p2_setup.lua" }, { "gorgon_p2.lua" }, { "gorgon_p2_tech.lua" }, { "gorgon_p2.lua" }, { "gorgon_p2_tech.lua" }, { "gorgon_p2.lua" },
    { "gorgon_p2_upgrade.lua" },
    { "gorgon_p3_setup.lua" }, { "gorgon_p3.lua" }, { "gorgon_p3_read.lua" }, { "gorgon_p3_ui.lua" }, { "gorgon_turn.lua" }, { "gorgon_p3_ui.lua" },
    { "gorgon_p3.lua" }, { "gorgon_p3_read.lua" },
    { "gorgon_p3.lua", "PLOT" }, { "gorgon_p3.lua", "CITY" }, { "gorgon_p3.lua", "PROD" }, { "gorgon_p3_read.lua", "PROD" },
    { "gorgon_p4_setup.lua" }, { "gorgon_p4.lua" }, { "gorgon_p4_read.lua" }, { "gorgon_p4_ui.lua" }, { "gorgon_p4.lua" }, { "gorgon_p4.lua", "IRON" },
    { "gorgon_p4_ctrl.lua" }, { "gorgon_p4_variant_d.lua" }, { "gorgon_p4_variant_d.lua" },
    { "gorgon_a1.lua" }, { "gorgon_a1.lua" }, { "gorgon_a1.lua" },
    { "gorgon_a2.lua" }, { "gorgon_a2_ui.lua" },
}

install()
local real_print, lines, errors, files = print, 0, 0, 0
local function run(name, kindOverride)
    if kindOverride then
        local key = name:match("^gorgon_p3") and "TSODCE_P3_KIND" or "TSODCE_P4_KEY"
        world.props[key] = kindOverride
    end
    local chunk, err = loadfile(DIR .. "/" .. name)
    if not chunk then errors = errors + 1 real_print("LOAD ERROR " .. name .. ": " .. tostring(err)) return end
    local seen = 0
    print = function(...)
        local s = table.concat({ ... }, " ")
        seen = seen + 1
        lines = lines + 1
        if not s:match("^%[TsoDCE%-%u%d?%u*%] ") then errors = errors + 1 real_print("BAD PREFIX in " .. name .. ": " .. s) end
        real_print("  " .. s)
    end
    real_print("== " .. name .. (kindOverride and (" (" .. kindOverride .. ")") or ""))
    local ok, e = pcall(chunk)
    print = real_print
    files = files + 1
    if not ok then errors = errors + 1 real_print("RUNTIME ERROR in " .. name .. ": " .. tostring(e)) end
    if ok and seen == 0 then errors = errors + 1 real_print("NO OUTPUT from " .. name) end
end
for _, item in ipairs(sequence) do run(item[1], item[2]) end
real_print(string.format("dry run: %d runs, %d lines, %d errors", files, lines, errors))
os.exit(errors == 0 and 0 or 1)
