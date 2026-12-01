-- Stub tests for WP9 AI turn hooks, manual crash and WP6/WP8 integration.
-- Run from the mod root: luajit tests/wp9_ai_tests.lua
-- Follows the existing engine-stub rules (unset GetProperty returns no value; UnitRemovedFromMap arrives asynchronously after UnitManager.Kill).

local failures, passes = 0, 0
local function check(ok, name)
    if ok then
        passes = passes + 1
    else
        failures = failures + 1
        io.write('FAIL: ' .. name .. '\n')
    end
end

local W = {}

-- ------------------------------------------------------------------ GameInfo
local function MakeInfoTable(rows, key)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index = i - 1
        if key then t[row[key]] = row end
        t[row.Index] = row
    end
    return setmetatable(t, { __call = function()
        local i = 0
        return function() i = i + 1; return rows[i] end
    end })
end

local UNITS = {
    { UnitType = 'UNIT_SCOUT', PromotionClass = 'PROMOTION_CLASS_RECON', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 10, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_SKIRMISHER', PromotionClass = 'PROMOTION_CLASS_RECON', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 20, RangedCombat = 30, Bombard = 0 },
    { UnitType = 'UNIT_WARRIOR', PromotionClass = 'PROMOTION_CLASS_MELEE', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 20, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_SWORDSMAN', PromotionClass = 'PROMOTION_CLASS_MELEE', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 35, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_KNIGHT', PromotionClass = 'PROMOTION_CLASS_HEAVY_CAVALRY', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 50, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_TANK', PromotionClass = 'PROMOTION_CLASS_HEAVY_CAVALRY', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 85, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_DESTROYER', PromotionClass = 'PROMOTION_CLASS_NAVAL_MELEE', Domain = 'DOMAIN_SEA', FormationClass = 'FORMATION_CLASS_NAVAL', Combat = 55, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_BOMBER', PromotionClass = 'PROMOTION_CLASS_AIR_BOMBER', Domain = 'DOMAIN_AIR', FormationClass = 'FORMATION_CLASS_AIR', Combat = 85, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_BUILDER', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_CIVILIAN', Combat = 0, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_SETTLER', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_CIVILIAN', Combat = 0, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_GREAT_GENERAL', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_CIVILIAN', Combat = 0, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_TRADER', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_CIVILIAN', Combat = 0, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_BATTERING_RAM', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_SUPPORT', Combat = 15, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_TSOD_SILVER_STAR_TEMPLE', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 50, RangedCombat = 60, Bombard = 0 },
}

local function BuildGameInfo()
    return {
        Units = MakeInfoTable(UNITS, 'UnitType'),
        UnitUpgrades = MakeInfoTable({ { Unit = 'UNIT_SCOUT', UpgradeUnit = 'UNIT_SKIRMISHER' } }),
        Improvements = MakeInfoTable({ { ImprovementType = 'IMPROVEMENT_FARM' }, { ImprovementType = 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER' } }, 'ImprovementType'),
        Projects = MakeInfoTable({ { ProjectType = 'PROJECT_OTHER' }, { ProjectType = 'PROJECT_TSOD_SILVER_REFIT_TEMPLE' }, { ProjectType = 'PROJECT_TSOD_SILVER_SETTLE_GARDEN' } }, 'ProjectType'),
        Technologies = MakeInfoTable({ { TechnologyType = 'TECH_POTTERY' }, { TechnologyType = 'TECH_MACHINERY' } }, 'TechnologyType'),
        Buildings = MakeInfoTable({
            { BuildingType = 'BUILDING_PALACE' },
            { BuildingType = 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE' },
            { BuildingType = 'BUILDING_TSOD_SILVER_SERENE_GARDEN' },
            { BuildingType = 'BUILDING_TSOD_SILVER_GARDEN_RIGHT' },
            { BuildingType = 'BUILDING_TSOD_SILVER_GARDEN_LEGACY' },
        }, 'BuildingType'),
        CivilizationTraits = MakeInfoTable({ { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' } }),
        GameSpeeds = MakeInfoTable({
            { GameSpeedType = 'GAMESPEED_STANDARD', CostMultiplier = 100 },
            { GameSpeedType = 'GAMESPEED_QUICK', CostMultiplier = 67 },
        }, 'GameSpeedType'),
    }
end

-- ------------------------------------------------------------------ map (odd-r offset hex grid)
local MAP_W, MAP_H = 14, 14
local function ToCube(x, y)
    return x - (y - (y % 2)) / 2, y
end
local function HexDistance(x1, y1, x2, y2)
    local q1, r1 = ToCube(x1, y1)
    local q2, r2 = ToCube(x2, y2)
    local dq, dr = q1 - q2, r1 - r2
    return math.max(math.abs(dq), math.abs(dr), math.abs(dq + dr))
end
local function Neighbor(x, y, dir)
    local even_d = { {1,0}, {0,-1}, {-1,-1}, {-1,0}, {-1,1}, {0,1} }
    local odd_d  = { {1,0}, {1,-1}, {0,-1}, {-1,0}, {0,1}, {1,1} }
    local d = ((y % 2) == 1 and odd_d or even_d)[dir + 1]
    return x + d[1], y + d[2]
end

local function UnitCountAt(x, y)
    local n = 0
    for _, p in pairs(Players or {}) do
        for _, u in ipairs(p.units or {}) do
            if u.x == x and u.y == y then n = n + 1 end
        end
    end
    return n
end

local function BuildMap()
    local plots = {}
    for y = 0, MAP_H - 1 do
        for x = 0, MAP_W - 1 do
            local p = { x = x, y = y, owner = -1, improvement = -1, pillaged = false, city = false, district = -1, water = false, mountain = false, props = {}, index = y * MAP_W + x }
            function p:GetX() return self.x end
            function p:GetY() return self.y end
            function p:GetIndex() return self.index end
            function p:GetOwner() return self.owner end
            function p:IsCity() return self.city end
            function p:GetDistrictType() return self.district end
            function p:GetImprovementType() return self.improvement end
            function p:IsImprovementPillaged() return self.pillaged end
            function p:IsWater() return self.water end
            function p:IsMountain() return self.mountain end
            function p:IsImpassable() return self.mountain end
            function p:GetUnitCount() return UnitCountAt(self.x, self.y) end
            function p:GetProperty(k) local v = self.props[k]; if v == nil then return end; return v end
            function p:SetProperty(k, v) self.props[k] = v end
            plots[p.index] = p
        end
    end
    Map = {
        GetPlot = function(x, y) if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return nil end; return plots[y * MAP_W + x] end,
        GetPlotByIndex = function(i) return plots[i] end,
        GetAdjacentPlot = function(x, y, dir) local nx, ny = Neighbor(x, y, dir); return Map.GetPlot(nx, ny) end,
        GetPlotDistance = function(x1, y1, x2, y2) return HexDistance(x1, y1, x2, y2) end,
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, range)
            local p = Map.GetPlot(x + dx, y + dy)
            if p ~= nil and HexDistance(x, y, p.x, p.y) <= range then return p end
            return nil
        end,
    }
    return plots
end

-- ------------------------------------------------------------------ cities, units, players
local function NewCity(owner, id, x, y)
    local c = { id = id, owner = owner, x = x, y = y, buildings = {} }
    function c:GetID() return self.id end
    function c:GetX() return self.x end
    function c:GetY() return self.y end
    function c:GetBuildings()
        return {
            HasBuilding = function(_, i) return c.buildings[i] == true end,
            RemoveBuilding = function(_, i) c.buildings[i] = nil end,
        }
    end
    function c:GetBuildQueue()
        return { CreateBuilding = function(_, i) c.buildings[i] = true end }
    end
    table.insert(owner.cities, c)
    if owner.capital == nil then owner.capital = c end
    local plot = Map.GetPlot(x, y)
    if plot ~= nil then plot.city = true; plot.owner = owner.id end
    return c
end

local function NewUnit(owner, typeName, x, y, damage)
    W.nextUnit = W.nextUnit + 1
    local tRow = GameInfo.Units[typeName]
    local u = {
        id = W.nextUnit, owner = owner, type = tRow.Index,
        x = x, y = y, damage = damage or 0, maxDamage = 100,
        props = {}, abilities = {}, moves = 2,
    }
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner.id end
    function u:GetType() return self.type end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
    function u:GetDamage() return self.damage end
    function u:GetMaxDamage() return self.maxDamage end
    function u:GetMovesRemaining() return self.moves end
    function u:GetProperty(k) local v = self.props[k]; if v == nil then return end; return v end
    function u:SetProperty(k, v) self.props[k] = v end
    function u:GetAbility()
        local a = {}
        function a:GetAbilityCount(name) return u.abilities[name] or 0 end
        function a:ChangeAbilityCount(name, d) u.abilities[name] = (u.abilities[name] or 0) + d; if u.abilities[name] <= 0 then u.abilities[name] = nil end end
        return a
    end
    table.insert(owner.units, u)
    return u
end

local function NewPlayer(id, civ, major, human, barbarian)
    local p = {
        id = id, civ = civ, props = {}, units = {}, cities = {}, techs = {}, attached = {},
        alive = true, major = major ~= false, human = human == true, barbarian = barbarian == true,
        team = id, suzerain = -1,
        war = {}, allied = {}, friend = {}, openBorders = {},
    }
    W.config[id] = { GetCivilizationTypeName = function() return civ end }
    function p:GetID() return self.id end
    function p:IsAlive() return self.alive end
    function p:IsMajor() return self.major end
    function p:IsHuman() return self.human end
    function p:IsBarbarian() return self.barbarian end
    function p:GetTeam() return self.team end
    function p:GetProperty(k) local v = self.props[k]; if v == nil then return end; return v end
    function p:SetProperty(k, v) self.props[k] = v end
    function p:AttachModifierByID(m) table.insert(self.attached, m) end
    function p:GetTechs()
        return { HasTech = function(_, i) return p.techs[i] == true end }
    end
    function p:GetCities()
        return {
            GetCapitalCity = function() return p.capital end,
            Members = function()
                local i = 0
                return function() i = i + 1; local c = p.cities[i]; if c then return i, c end end
            end,
            FindID = function(_, cid)
                for _, c in ipairs(p.cities) do if c.id == cid then return c end end
            end,
        }
    end
    function p:GetUnits()
        return {
            Members = function()
                local i = 0
                return function() i = i + 1; local u = p.units[i]; if u then return i, u end end
            end,
            FindID = function(_, uid)
                for _, u in ipairs(p.units) do if u.id == uid then return u end end
            end,
        }
    end
    function p:GetDiplomacy()
        return {
            IsAtWarWith = function(_, o) return p.war[o] == true end,
            HasAllied = function(_, o) return p.allied[o] == true end,
            HasDeclaredFriendship = function(_, o) return p.friend[o] == true end,
            HasOpenBordersFrom = function(_, o) return p.openBorders[o] == true end,
        }
    end
    function p:GetInfluence()
        return { GetSuzerain = function() return p.suzerain end }
    end
    Players[id] = p
    return p
end

local function SetWar(a, b, v)
    local flag = v ~= false
    a.war[b.id] = flag
    b.war[a.id] = flag
end

-- ------------------------------------------------------------------ engine globals and plumbing
local function SetupWorld(bVerbose)
    W = {
        handlers = {}, queue = {}, config = {}, nextUnit = 100, kills = {}, turn = 10,
        speed = 'GAMESPEED_STANDARD', notifications = {}, flyovers = {}, logs = {}, verbose = bVerbose == true,
    }
    GameInfo = BuildGameInfo()
    Players = {}
    PlayerConfigurations = W.config
    W.plots = BuildMap()
    local function events(prefix)
        return setmetatable({}, { __index = function(t, k)
            local e = {
                Add = function(f) W.handlers[prefix .. k] = W.handlers[prefix .. k] or {}; table.insert(W.handlers[prefix .. k], f) end,
                Call = function(...) for _, f in ipairs(W.handlers[prefix .. k] or {}) do f(...) end end,
            }
            rawset(t, k, e); return e
        end })
    end
    Events, GameEvents = events('E:'), events('G:')
    ExposedMembers = {}
    NotificationTypes = { USER_DEFINED_6 = 106, USER_DEFINED_7 = 107 }
    NotificationManager = { SendNotification = function(p, t, msg, sum, x, y) table.insert(W.notifications, { player = p, type = t, msg = msg }) end }
    UnitCommandTypes = { PARAM_X = 'px', PARAM_Y = 'py', PARAM_NAME = 'pn', DELETE = 99 }
    GameDefines = { MAX_PLAYERS = 12 }
    GameConfiguration = { GetGameSpeedType = function() return GameInfo.GameSpeeds[W.speed].Index end }
    Locale = { Lookup = function(tag) return tag end }
    Game = {
        GetCurrentGameTurn = function() return W.turn end,
        AddWorldViewText = function(p, text, x, y) table.insert(W.flyovers, { player = p, text = text }) end,
    }
    ImprovementBuilder = {
        CanHaveImprovement = function() return true end,
        SetImprovementType = function(plot, idx, owner)
            plot.improvement = idx
            table.insert(W.queue, { 'E:ImprovementChanged', plot.x, plot.y, idx, owner, -1, plot.pillaged, false })
        end,
    }
    UnitManager = {
        InitUnit = function(playerID, unitType, x, y)
            local u = NewUnit(Players[playerID], unitType, x, y, 0)
            table.insert(W.queue, { 'E:UnitAddedToMap', playerID, u.id })
        end,
        Kill = function(u)
            for i, v in ipairs(u.owner.units) do
                if v == u then table.remove(u.owner.units, i); break end
            end
            table.insert(W.kills, u.id)
            table.insert(W.queue, { 'E:UnitRemovedFromMap', u.owner.id, u.id })
        end,
        FinishMoves = function(u) u.moves = 0 end,
    }
    PlayersVisibility = setmetatable({}, { __index = function(t, id)
        local v = { counts = {} }
        function v:ChangeVisibilityCount(idx, d) self.counts[idx] = (self.counts[idx] or 0) + d end
        function v:IsVisible(x, y)
            local p = Map.GetPlot(x, y)
            return p ~= nil and (self.counts[p.index] or 0) > 0
        end
        rawset(t, id, v); return v
    end })
    _G.print = function(msg)
        table.insert(W.logs, tostring(msg))
        if W.verbose then io.write(tostring(msg) .. '\n') end
    end
end

local function Fire(name, ...)
    for _, f in ipairs(W.handlers[name] or {}) do f(...) end
end

local function Flush()
    while #W.queue > 0 do
        local q = W.queue
        W.queue = {}
        for _, e in ipairs(q) do Fire(unpack(e)) end
    end
end

local function LoadScript(path)
    local f = assert(loadfile(path))
    f()
end

-- Exact alphabetical load order from src/TSODSilverEmpire.civ6proj AddGameplayScripts.
local function LoadAllGameplayModules()
    LoadScript('src/Scripts/TsoDSE_Commands.lua')
    LoadScript('src/Scripts/TsoDSE_SereneGarden.lua')
    LoadScript('src/Scripts/TsoDSE_StarTemple.lua')
    LoadScript('src/Scripts/TsoDSE_Watchtower.lua')
end

local function ReloadAll()
    W.handlers = {}
    ExposedMembers = {}
    LoadAllGameplayModules()
end

-- Builds an AI Silver world with real WP4/WP6/WP7/WP8 modules loaded and a landed Star Temple at (6,6).
local function AiBattleWorld(bHumanSilver)
    SetupWorld(false)
    local silver = NewPlayer(0, 'CIVILIZATION_TSOD_SILVER_EMPIRE', true, bHumanSilver == true, false)
    local enemy = NewPlayer(1, 'CIVILIZATION_ROME', true, false, false)
    local ally = NewPlayer(2, 'CIVILIZATION_GREECE', true, false, false)
    local friend = NewPlayer(3, 'CIVILIZATION_EGYPT', true, false, false)
    local neutral = NewPlayer(4, 'CIVILIZATION_JAPAN', true, false, false)
    local csOwn = NewPlayer(5, 'CIVILIZATION_STOCKHOLM', false, false, false)
    local csNeutral = NewPlayer(6, 'CIVILIZATION_GENEVA', false, false, false)
    local csWar = NewPlayer(7, 'CIVILIZATION_SPARTA_CS', false, false, false)
    local barb = NewPlayer(11, 'CIVILIZATION_BARBARIAN', false, false, true)

    SetWar(silver, enemy, true)
    SetWar(silver, csWar, true)
    SetWar(silver, barb, true)
    silver.allied[ally.id] = true
    ally.allied[silver.id] = true
    friend.friend[silver.id] = true         -- asymmetric on other side to test mutual reading
    csOwn.suzerain = silver.id
    csNeutral.suzerain = -1

    local cap = NewCity(silver, 1, 2, 2)
    silver.techs[GameInfo.Technologies['TECH_MACHINERY'].Index] = true

    LoadAllGameplayModules()

    -- Land the Star Temple legitimately through WP6 CityProjectCompleted, then relocate to (6,6) for combat staging.
    local refitIdx = GameInfo.Projects['PROJECT_TSOD_SILVER_REFIT_TEMPLE'].Index
    Fire('E:CityProjectCompleted', silver.id, cap.id, refitIdx, -1, cap.x, cap.y, false)
    Flush()
    local templeId = silver:GetProperty('TSOD_SILVER_TEMPLE_UNIT_ID')
    local temple = silver:GetUnits():FindID(templeId)
    temple.x, temple.y = 6, 6

    return {
        silver = silver, enemy = enemy, ally = ally, friend = friend, neutral = neutral,
        csOwn = csOwn, csNeutral = csNeutral, csWar = csWar, barb = barb,
        city = cap, temple = temple,
    }
end

local function PlaceRing(owner, unitType, count, startDir, damage)
    local list = {}
    for i = 0, count - 1 do
        local nx, ny = Neighbor(6, 6, (startDir + i) % 6)
        local u = NewUnit(owner, unitType, nx, ny, damage)
        Fire('E:UnitAddedToMap', owner.id, u.id)
        table.insert(list, u)
    end
    return list
end


-- AI evaluation stays private. Exercise the production turn hook.
local function Turn()
    Fire('G:PlayerTurnStarted', 0)
    Fire('E:PlayerTurnActivated', 0, true)
    Flush()
end

local function Alive(ctx)
    return ctx.silver:GetUnits():FindID(ctx.temple.id) ~= nil
end

local function GoodWindow(ctx)
    PlaceRing(ctx.enemy, 'UNIT_KNIGHT', 3, 0)
end

local A = 'ABILITY_TSOD_SILVER_ELDER_WARCRY'
local TXN = 'TSOD_SILVER_CRASH_TXN'
local TXN_TURN = 'TSOD_SILVER_CRASH_TXN_TURN'
local ctx = AiBattleWorld(false)
GoodWindow(ctx)
local survivor = NewUnit(ctx.silver, 'UNIT_WARRIOR', 12, 12)
local farEnemy = NewUnit(ctx.enemy, 'UNIT_KNIGHT', 10, 10)
Turn()
check(not Alive(ctx), 'three strong confirmed enemies trigger AI crash')
check(ExposedMembers.TsoDSE_StarTemple.GetState(0) == 'TERMINATED', 'crash completes the shared temple transition')
check(ctx.city.buildings[GameInfo.Buildings['BUILDING_TSOD_SILVER_GARDEN_RIGHT'].Index], 'AI crash unlocks the garden')
check(ctx.enemy:GetUnits():FindID(farEnemy.id) ~= nil, 'distant enemy survives')
check(survivor.abilities[A] == 1 and #W.notifications == 0, 'AI war cry applied without human notification')
check(ctx.silver:GetProperty(TXN) == ctx.temple.id, 'both turn hooks preserve the transaction')
ReloadAll()
Turn()
check(ctx.silver:GetProperty(TXN) == ctx.temple.id and survivor.abilities[A] == 1, 'same-turn reload preserves marker and single ability')
ctx.silver:SetProperty(TXN_TURN, nil)
ReloadAll()
Turn()
check(ctx.silver:GetProperty(TXN) == ctx.temple.id, 'legacy save preserves the same-turn marker')
W.turn = W.turn + 1
Turn()
check(ctx.silver:GetProperty(TXN) == nil, 'legacy marker clears next turn')
ctx.silver:SetProperty(TXN, ctx.temple.id)
ctx.silver:SetProperty(TXN_TURN, W.turn - 1)
Turn()
check(ctx.silver:GetProperty(TXN) == nil and ctx.silver:GetProperty(TXN_TURN) == nil, 'dated marker and date clear together')

local cases = {
    { 'eliminated Silver cannot auto-crash', function(t)
        GoodWindow(t)
        t.silver.alive = false
    end },
    { 'two knights are too few', function(t) PlaceRing(t.enemy, 'UNIT_KNIGHT', 2, 0) end },
    { 'three warriors are too weak', function(t) PlaceRing(t.enemy, 'UNIT_WARRIOR', 3, 0) end },
    { 'asymmetric war with ally vetoes', function(t)
        t.silver.war[t.ally.id] = true
        t.ally.war[t.silver.id] = false
        PlaceRing(t.ally, 'UNIT_KNIGHT', 3, 0)
    end },
    { 'uncertain diplomacy vetoes', function(t)
        GoodWindow(t)
        t.enemy.GetDiplomacy = function() error('unavailable') end
    end },
    { 'nonmajor vetoes even at war', function(t)
        GoodWindow(t)
        PlaceRing(t.csWar, 'UNIT_SCOUT', 1, 3)
    end },
    { 'known teammate vetoes despite reported war', function(t)
        GoodWindow(t)
        t.enemy.team = t.silver.team
    end },
    { 'neutral visitor vetoes', function(t)
        GoodWindow(t)
        PlaceRing(t.neutral, 'UNIT_BUILDER', 1, 3)
    end },
    { 'own support unit vetoes', function(t)
        GoodWindow(t)
        PlaceRing(t.silver, 'UNIT_BATTERING_RAM', 1, 3)
    end },
}
for _, case in ipairs(cases) do
    ctx = AiBattleWorld(false)
    case[2](ctx)
    Turn()
    check(Alive(ctx), case[1])
end

ctx = AiBattleWorld(true)
GoodWindow(ctx)
Turn()
check(Alive(ctx), 'human player has no automatic crash')
local civilian = PlaceRing(ctx.silver, 'UNIT_BUILDER', 1, 3)[1]
check(ExposedMembers.TsoDSE_Commands.Crash(0, ctx.temple.id), 'manual crash keeps the original collateral rules')
check(ctx.silver:GetUnits():FindID(civilian.id) == nil, 'manual crash can still remove own civilian')

ctx = AiBattleWorld(false)
local other = NewPlayer(8, 'CIVILIZATION_TSOD_SILVER_EMPIRE', true, false, false)
local otherCity = NewCity(other, 1, 10, 10)
other.techs[GameInfo.Technologies['TECH_MACHINERY'].Index] = true
local refit = GameInfo.Projects['PROJECT_TSOD_SILVER_REFIT_TEMPLE'].Index
Fire('E:CityProjectCompleted', 8, otherCity.id, refit, -1, otherCity.x, otherCity.y, false)
Flush()
local secondTemple = assert(other:GetProperty('TSOD_SILVER_TEMPLE_UNIT_ID'))
local otherSurvivor = NewUnit(other, 'UNIT_WARRIOR', 12, 12)
local captured = NewUnit(ctx.neutral, 'UNIT_WARRIOR', 12, 1)
captured.abilities[A] = 1
check(ExposedMembers.TsoDSE_Commands.Crash(0, ctx.temple.id), 'first mirror crash')
W.turn = 15
check(ExposedMembers.TsoDSE_Commands.Crash(8, secondTemple), 'second mirror crash')
check(otherSurvivor.abilities[A] == 1, 'second mirror starts with cry')
W.turn = 20
Turn()
check(otherSurvivor.abilities[A] == 1, 'first expiry preserves the second active war cry')
check(captured.abilities[A] == nil, 'first expiry removes stale cry on captured foreign unit')
W.turn = 25
Fire('G:PlayerTurnStarted', 8)
check(otherSurvivor.abilities[A] == nil, 'second cry expires on its own turn')

io.write(('WP9 AI: %d passed, %d failed\n'):format(passes, failures))
if failures ~= 0 then os.exit(1) end
