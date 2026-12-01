-- Stub tests for the WP7 / WP4 Gameplay scripts (Commands, Watchtower). Run from the mod root: luajit tests/wp7_wp4_tests.lua
-- The stubs follow the engine facts the scripts rely on (unset properties return no value, removal events arrive after the call that removed the unit).
-- They do not prove that the unit command reaches Gameplay, that placement on foreign land works, or that visibility references survive a load.

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local W = {}   -- the stub world, rebuilt for every test

-- ------------------------------------------------------------------ database
local function MakeInfoTable(rows, key)
    local t = {}
    for i, row in ipairs(rows) do row.Index = i - 1; if key then t[row[key]] = row end; t[row.Index] = row end
    return setmetatable(t, { __call = function()
        local i = 0
        return function() i = i + 1; return rows[i] end
    end })
end

local UNITS = {
    { UnitType = 'UNIT_SCOUT',  PromotionClass = 'PROMOTION_CLASS_RECON', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 10, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_SKIRMISHER', PromotionClass = 'PROMOTION_CLASS_RECON', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 25, RangedCombat = 30, Bombard = 0 },
    { UnitType = 'UNIT_RANGER', PromotionClass = 'PROMOTION_CLASS_RECON', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 45, RangedCombat = 60, Bombard = 0 },
    { UnitType = 'UNIT_WARRIOR', PromotionClass = 'PROMOTION_CLASS_MELEE', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 20, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_DESTROYER', PromotionClass = 'PROMOTION_CLASS_NAVAL_MELEE', Domain = 'DOMAIN_SEA', FormationClass = 'FORMATION_CLASS_NAVAL', Combat = 55, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_BOMBER', PromotionClass = 'PROMOTION_CLASS_AIR_BOMBER', Domain = 'DOMAIN_AIR', FormationClass = 'FORMATION_CLASS_AIR', Combat = 85, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_BUILDER', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_CIVILIAN', Combat = 0, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_GREAT_GENERAL', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_CIVILIAN', Combat = 0, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_TRADER', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_CIVILIAN', Combat = 0, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_BATTERING_RAM', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_SUPPORT', Combat = 15, RangedCombat = 0, Bombard = 0 },
    { UnitType = 'UNIT_TSOD_SILVER_STAR_TEMPLE', Domain = 'DOMAIN_LAND', FormationClass = 'FORMATION_CLASS_LAND_COMBAT', Combat = 50, RangedCombat = 60, Bombard = 0 },
}

local function BuildGameInfo()
    return {
        Units = MakeInfoTable(UNITS, 'UnitType'),
        UnitUpgrades = MakeInfoTable({ { Unit = 'UNIT_SCOUT', UpgradeUnit = 'UNIT_SKIRMISHER' }, { Unit = 'UNIT_SKIRMISHER', UpgradeUnit = 'UNIT_RANGER' } }),
        Improvements = MakeInfoTable({ { ImprovementType = 'IMPROVEMENT_FARM' }, { ImprovementType = 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER' } }, 'ImprovementType'),
        CivilizationTraits = MakeInfoTable({ { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' } }),
        GameSpeeds = MakeInfoTable({ { GameSpeedType = 'GAMESPEED_MARATHON', CostMultiplier = 300 }, { GameSpeedType = 'GAMESPEED_STANDARD', CostMultiplier = 100 },
            { GameSpeedType = 'GAMESPEED_QUICK', CostMultiplier = 67 }, { GameSpeedType = 'GAMESPEED_ONLINE', CostMultiplier = 50 } }, 'GameSpeedType'),
    }
end

-- ------------------------------------------------------------------ map (odd-r offset hex grid)
local MAP_W, MAP_H = 14, 14
local function ToCube(x, y)
    local q = x - (y - (y % 2)) / 2
    return q, y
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

local function BuildMap()
    local plots = {}
    for y = 0, MAP_H - 1 do
        for x = 0, MAP_W - 1 do
            local p = { x = x, y = y, owner = -1, improvement = -1, pillaged = false, city = false, district = -1, props = {}, index = y * MAP_W + x }
            function p:GetX() return self.x end
            function p:GetY() return self.y end
            function p:GetIndex() return self.index end
            function p:GetOwner() return self.owner end
            function p:IsCity() return self.city end
            function p:GetDistrictType() return self.district end
            function p:GetImprovementType() return self.improvement end
            function p:IsImprovementPillaged() return self.pillaged end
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

-- ------------------------------------------------------------------ players and units
local function NewUnit(owner, typeName, x, y)
    W.nextUnit = W.nextUnit + 1
    local u = { id = W.nextUnit, owner = owner, type = GameInfo.Units[typeName].Index, x = x, y = y, props = {}, abilities = {}, moves = 2 }
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner.id end
    function u:GetType() return self.type end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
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

local function NewPlayer(id, civ, major, human)
    local p = { id = id, props = {}, units = {}, alive = true, major = major ~= false, human = human == true, war = {}, allied = {}, openBorders = {} }
    W.config[id] = { GetCivilizationTypeName = function() return civ end }
    function p:GetID() return self.id end
    function p:IsAlive() return self.alive end
    function p:IsMajor() return self.major end
    function p:IsHuman() return self.human end
    function p:GetTeam() return self.id end
    function p:GetProperty(k) local v = self.props[k]; if v == nil then return end; return v end
    function p:SetProperty(k, v) self.props[k] = v end
    local units = {}
    function units:Members() local i = 0; return function() i = i + 1; local u = p.units[i]; if u then return i, u end end end
    function units:FindID(id2) for _, u in ipairs(p.units) do if u.id == id2 then return u end end end
    function p:GetUnits() return units end
    function p:GetDiplomacy()
        return {
            IsAtWarWith = function(_, o) return p.war[o] == true end,
            HasAllied = function(_, o) return p.allied[o] == true end,
            HasOpenBordersFrom = function(_, o) return p.openBorders[o] == true end,
        }
    end
    Players[id] = p
    return p
end

-- ------------------------------------------------------------------ engine globals and event plumbing
local function SetupWorld()
    W = { handlers = {}, queue = {}, config = {}, nextUnit = 100, kills = {}, turn = 5, placeFails = false, killFails = {}, speed = 'GAMESPEED_STANDARD',
        visibility = {}, seen = {}, flyovers = {}, notifications = {}, dropVisibility = false, terminated = {}, visibleKnown = true, plotInvalid = {} }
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
    NotificationTypes = { USER_DEFINED_6 = 106 }
    NotificationManager = { SendNotification = function(p, t, msg, sum, x, y) table.insert(W.notifications, { player = p, msg = msg, sum = sum }) end }
    UnitCommandTypes = { PARAM_X = 'px', PARAM_Y = 'py', PARAM_NAME = 'pn' }
    GameDefines = { MAX_PLAYERS = 8 }
    GameConfiguration = { GetGameSpeedType = function() return GameInfo.GameSpeeds[W.speed].Index end }
    Locale = { Lookup = function(tag, ...) return tag end }
    Game = { GetCurrentGameTurn = function() return W.turn end,
        AddWorldViewText = function(p, text, x, y) table.insert(W.flyovers, { player = p, text = text }) end }
    ImprovementBuilder = {
        CanHaveImprovement = function(plot, idx, team)
            if W.plotInvalid[plot.index] then return false end
            if W.needsTeam and team == -1 and plot.owner >= 0 then return false end
            return true
        end,
        SetImprovementType = function(plot, idx, owner)
            if W.placeFails then return end
            plot.improvement = idx
            table.insert(W.queue, { 'E:ImprovementChanged', plot.x, plot.y, idx, owner, -1, plot.pillaged, false })
        end,
    }
    UnitManager = {
        Kill = function(u)
            if W.killFails[u.id] then return end
            for i, v in ipairs(u.owner.units) do if v == u then table.remove(u.owner.units, i); break end end
            table.insert(W.kills, u.id)
            table.insert(W.queue, { 'E:UnitRemovedFromMap', u.owner.id, u.id })
        end,
        FinishMoves = function(u) u.moves = 0 end,
    }
    PlayersVisibility = setmetatable({}, { __index = function(t, id)
        local v = { counts = {} }
        function v:ChangeVisibilityCount(idx, d) self.counts[idx] = (self.counts[idx] or 0) + d end
        function v:IsVisible(x, y)
            local idx = Map.GetPlot(x, y).index
            return (self.counts[idx] or 0) > 0 or W.seen[id .. ':' .. idx] == true
        end
        rawset(t, id, v); return v
    end })
end

local function Fire(name, ...) for _, f in ipairs(W.handlers[name] or {}) do f(...) end end
local function Flush()
    local q = W.queue
    W.queue = {}
    for _, e in ipairs(q) do Fire(unpack(e)) end
end
local function LoadScript(path) local f = assert(loadfile(path)); f() end
local function LoadModules()
    LoadScript('src/Scripts/TsoDSE_Watchtower.lua')
    LoadScript('src/Scripts/TsoDSE_Commands.lua')
end

-- A load starts a fresh script state: the old handlers are gone, the world (properties, units, plots) stays.
local function Reload()
    W.handlers = {}
    LoadModules()
end

local function SilverWorld()
    SetupWorld()
    local silver = NewPlayer(0, 'CIVILIZATION_TSOD_SILVER_EMPIRE', true, true)
    local other = NewPlayer(1, 'CIVILIZATION_ROME', true, false)
    local minor = NewPlayer(2, 'CIVILIZATION_CITY_STATE', false, false)
    LoadModules()
    return silver, other, minor
end

local function Tower(plot) return plot.improvement == GameInfo.Improvements['IMPROVEMENT_TSOD_SILVER_WATCHTOWER'].Index end
local function Build(silver, unit) return ExposedMembers.TsoDSE_Watchtower.TryBuild(silver.id, unit.id, { X = unit.x, Y = unit.y }) end
local function CountVision(id)
    local n, plots = 0, 0
    for _, c in pairs(PlayersVisibility[id].counts) do if c ~= 0 then plots = plots + 1; n = n + c end end
    return n, plots
end
local function Scout(silver, x, y)
    local u = NewUnit(silver, 'UNIT_SCOUT', x, y)
    Fire('E:UnitAddedToMap', silver.id, u.id)
    return u
end

-- ------------------------------------------------------------------ tests
local function TestInterface()
    local silver = SilverWorld()
    check(type(ExposedMembers.TsoDSE_Watchtower) == 'table' and type(ExposedMembers.TsoDSE_Watchtower.GetTowers) == 'function', 'Watchtower exposes GetTowers')
    check(type(ExposedMembers.TsoDSE_Commands) == 'table' and type(ExposedMembers.TsoDSE_Commands.Crash) == 'function', 'Commands exposes Crash')
    check(#W.handlers['G:TSOD_SILVER_BUILD_WATCHTOWER'] == 1 and #W.handlers['G:TSOD_SILVER_CRASH_TEMPLE'] == 1, 'both command events are registered once')
    check(#ExposedMembers.TsoDSE_Watchtower.GetTowers(silver.id) == 0, 'no towers at the start')
end

local function TestCharges()
    local silver, other = SilverWorld()
    local s = Scout(silver, 3, 3)
    check(s:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 1, 'a new Silver Scout carries one charge')
    local w = NewUnit(silver, 'UNIT_WARRIOR', 4, 4)
    Fire('E:UnitAddedToMap', silver.id, w.id)
    check(w:GetProperty('TSOD_SILVER_TOWER_CHARGES') == nil, 'a Warrior gets no charge')
    local o = NewUnit(other, 'UNIT_SCOUT', 5, 5)
    Fire('E:UnitAddedToMap', other.id, o.id)
    check(o:GetProperty('TSOD_SILVER_TOWER_CHARGES') == nil, 'another civilization\'s Scout gets no charge')
    -- a repeated add event (load) keeps the spent state
    s:SetProperty('TSOD_SILVER_TOWER_CHARGES', 0)
    Fire('E:UnitAddedToMap', silver.id, s.id)
    check(s:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 0, 'the add event on load does not refill a spent Scout')
    -- upgrade in place: id and property stay
    s.type = GameInfo.Units['UNIT_SKIRMISHER'].Index
    Fire('E:UnitUpgraded', silver.id, s.id, s.type)
    check(s:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 0, 'upgrade keeps the spent charge')
    -- upgrade that replaces the unit with a new id in the same turn and place
    local old = Scout(silver, 6, 6)
    old:SetProperty('TSOD_SILVER_TOWER_CHARGES', 0)
    Fire('E:UnitUpgraded', silver.id, old.id, 1)
    Fire('E:UnitRemovedFromMap', silver.id, old.id)
    for i, v in ipairs(silver.units) do if v == old then table.remove(silver.units, i) break end end
    local new = NewUnit(silver, 'UNIT_SKIRMISHER', 6, 6)
    Fire('E:UnitAddedToMap', silver.id, new.id)
    check(new:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 0, 'a replacing upgrade carries the spent charge over')
    -- the same after the unit walked away from where it was first seen (the removal comes before the new unit is added)
    local walker = Scout(silver, 2, 2)
    walker:SetProperty('TSOD_SILVER_TOWER_CHARGES', 0)
    walker.x, walker.y = 2, 4
    Fire('E:UnitMoveComplete', silver.id, walker.id, 2, 4)
    Fire('E:UnitRemovedFromMap', silver.id, walker.id)
    for i, v in ipairs(silver.units) do if v == walker then table.remove(silver.units, i) break end end
    local walked = NewUnit(silver, 'UNIT_SKIRMISHER', 2, 4)
    Fire('E:UnitAddedToMap', silver.id, walked.id)
    check(walked:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 0, 'a replacing upgrade after a move carries the spent charge over')
    -- a move with no move event is picked up at the turn start
    local quiet = Scout(silver, 4, 2)
    quiet:SetProperty('TSOD_SILVER_TOWER_CHARGES', 0)
    quiet.x, quiet.y = 4, 4
    Fire('G:PlayerTurnStarted', silver.id)
    Fire('E:UnitRemovedFromMap', silver.id, quiet.id)
    for i, v in ipairs(silver.units) do if v == quiet then table.remove(silver.units, i) break end end
    local rested = NewUnit(silver, 'UNIT_SKIRMISHER', 4, 4)
    Fire('E:UnitAddedToMap', silver.id, rested.id)
    check(rested:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 0, 'a replacing upgrade after a turn-start refresh carries the spent charge over')
    -- an unrelated new Scout on another tile is fresh
    local fresh = Scout(silver, 9, 9)
    check(fresh:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 1, 'an unrelated Scout is fresh')
    -- a new recon unit on the same tile that is not an upgrade of the removed one is fresh
    local old2 = Scout(silver, 7, 7)
    old2:SetProperty('TSOD_SILVER_TOWER_CHARGES', 0)
    Fire('E:UnitRemovedFromMap', silver.id, old2.id)
    for i, v in ipairs(silver.units) do if v == old2 then table.remove(silver.units, i) break end end
    local trained = NewUnit(silver, 'UNIT_SCOUT', 7, 7)
    Fire('E:UnitAddedToMap', silver.id, trained.id)
    check(trained:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 1, 'a freshly trained Scout is not an upgrade')
end

local function TestBuildLegality()
    local silver, other, minor = SilverWorld()
    local tower = GameInfo.Improvements['IMPROVEMENT_TSOD_SILVER_WATCHTOWER'].Index
    local cases = {}

    -- own land: refused, nothing spent
    local s = Scout(silver, 3, 3)
    W.plots[3 * MAP_W + 3].owner = 0
    local ok, why = Build(silver, s)
    check(ok == false and why == 'OWN_LAND', 'own territory is refused')
    check(s:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 1 and not Tower(W.plots[3 * MAP_W + 3]), 'a refusal spends nothing')
    check(#W.flyovers == 1 and W.flyovers[1].text == 'LOC_TSOD_SILVER_TOWER_FAIL_OWN_LAND', 'the human player is told why')

    -- neutral land: built
    local s2 = Scout(silver, 5, 5)
    ok = Build(silver, s2)
    local p = W.plots[5 * MAP_W + 5]
    check(ok == true and Tower(p), 'neutral land takes a tower')
    check(s2:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 0 and s2.moves == 0, 'the charge and the movement are spent')
    check(p:GetProperty('TSOD_SILVER_TOWER_FOUNDER') == 0 and p:GetProperty('TSOD_SILVER_TOWER_GENERATION') == 1, 'founder and generation are written')
    local list = ExposedMembers.TsoDSE_Watchtower.GetTowers(0)
    check(#list == 1 and list[1].plotIndex == p.index and list[1].founderID == 0 and list[1].generation == 1 and list[1].intact == true, 'GetTowers lists the tower')

    -- second command for the same unit: refused (no charge, no moves)
    s2.moves = 2
    ok, why = Build(silver, s2)
    check(ok == false and why == 'NO_CHARGES', 'a repeated command finds no charge')

    -- occupied by a tower, by another improvement, a city, a district
    local s3 = Scout(silver, 5, 5)
    ok, why = Build(silver, s3)
    check(ok == false and why == 'DUPLICATE', 'a plot with a tower is refused')
    local s4 = Scout(silver, 6, 5)
    W.plots[5 * MAP_W + 6].improvement = 0
    ok, why = Build(silver, s4)
    check(ok == false and why == 'OCCUPIED', 'another improvement is not replaced')
    local s5 = Scout(silver, 7, 5)
    W.plots[5 * MAP_W + 7].city = true
    ok, why = Build(silver, s5)
    check(ok == false and why == 'BLOCKED', 'a city plot is refused')
    local s6 = Scout(silver, 8, 5)
    W.plots[5 * MAP_W + 8].district = 3
    ok, why = Build(silver, s6)
    check(ok == false and why == 'BLOCKED', 'a district plot is refused')
    local s7 = Scout(silver, 9, 5)
    W.plotInvalid[W.plots[5 * MAP_W + 9].index] = true
    ok, why = Build(silver, s7)
    check(ok == false and why == 'INVALID_PLOT', 'terrain the engine rejects is refused')

    -- no movement, stale plot
    local s8 = Scout(silver, 3, 7)
    s8.moves = 0
    ok, why = Build(silver, s8)
    check(ok == false and why == 'NO_MOVES', 'a unit without movement is refused')
    local s9 = Scout(silver, 4, 7)
    ok, why = ExposedMembers.TsoDSE_Watchtower.TryBuild(0, s9.id, { X = 1, Y = 1 })
    check(ok == false and why == 'STALE_PLOT', 'a plot that differs from the unit\'s own is refused')

    -- foreign land: a major civilization, war, an ally, a minor power. The scout standing there is the permission, so no open borders data is read.
    local f1 = Scout(silver, 3, 9)
    W.plots[9 * MAP_W + 3].owner = 1
    ok = Build(silver, f1)
    check(ok == true and Tower(W.plots[9 * MAP_W + 3]), 'a major civilization\'s land is allowed when not at war')
    check(W.plots[9 * MAP_W + 3].owner == 1, 'the tile keeps its owner')
    local f2 = Scout(silver, 4, 9)
    W.plots[9 * MAP_W + 4].owner = 1
    silver.war[1] = true
    ok, why = Build(silver, f2)
    check(ok == false and why == 'AT_WAR', 'land of a civilization at war is refused')
    silver.war[1] = nil
    silver.allied[1] = true
    ok = Build(silver, f2)
    check(ok == true, 'an ally\'s land is allowed')
    local f3 = Scout(silver, 5, 9)
    W.plots[9 * MAP_W + 5].owner = 2
    ok = Build(silver, f3)
    check(ok == true, 'a minor power\'s land is allowed when not at war')

    -- an engine that only accepts foreign land when it is given the builder's team
    W.needsTeam = true
    local f4 = Scout(silver, 6, 9)
    W.plots[9 * MAP_W + 6].owner = 2
    ok = Build(silver, f4)
    check(ok == true and Tower(W.plots[9 * MAP_W + 6]), 'foreign land is accepted when the engine wants the team')
    W.needsTeam = false

    -- not a Silver player / not a recon unit
    local o = NewUnit(other, 'UNIT_SCOUT', 10, 10)
    Fire('E:UnitAddedToMap', other.id, o.id)
    ok, why = ExposedMembers.TsoDSE_Watchtower.TryBuild(1, o.id, nil)
    check(ok == false and why == 'NOT_SILVER', 'another civilization cannot build')
    local w = NewUnit(silver, 'UNIT_WARRIOR', 10, 11)
    ok, why = Build(silver, w)
    check(ok == false and why == 'NOT_RECON', 'a non-recon unit cannot build')

    -- placement that does not take: nothing is spent or written
    W.placeFails = true
    local fail = Scout(silver, 11, 11)
    ok, why = Build(silver, fail)
    check(ok == false and why == 'PLACE_FAILED', 'a failed placement is reported')
    check(fail:GetProperty('TSOD_SILVER_TOWER_CHARGES') == 1 and W.plots[11 * MAP_W + 11]:GetProperty('TSOD_SILVER_TOWER_FOUNDER') == nil, 'a failed placement spends and writes nothing')
    W.placeFails = false
end

local function TestRegistryLifecycle()
    local silver, other = SilverWorld()
    local acc = {}
    ExposedMembers.TsoDSE_Accounting = { MarkDirty = function(id) table.insert(acc, id) end }
    local s = Scout(silver, 5, 5)
    Build(silver, s)
    local p = W.plots[5 * MAP_W + 5]
    check(#acc >= 1 and acc[#acc] == 0, 'the ledger is told about a new tower')
    Flush()

    -- pillage pauses, repair resumes
    p.pillaged = true
    Fire('E:ImprovementChanged', 5, 5, p.improvement, -1, -1, true, false)
    local list = ExposedMembers.TsoDSE_Watchtower.GetTowers(0)
    check(#list == 1 and list[1].intact == false, 'a pillaged tower is registered but not intact')
    p.pillaged = false
    Fire('E:ImprovementChanged', 5, 5, p.improvement, -1, -1, false, false)
    check(ExposedMembers.TsoDSE_Watchtower.GetTowers(0)[1].intact == true, 'a repaired tower is intact again')

    -- owner of the land changes: founder stays
    p.owner = 1
    Fire('G:PlotOwnershipChanged')
    check(p:GetProperty('TSOD_SILVER_TOWER_FOUNDER') == 0 and ExposedMembers.TsoDSE_Watchtower.GetTowers(0)[1].founderID == 0, 'a change of land owner does not change the founder')
    check(#ExposedMembers.TsoDSE_Watchtower.GetTowers(1) == 0, 'the new land owner gets no tower')

    -- tower removed: the entry goes
    p.improvement = -1
    Fire('E:ImprovementRemovedFromMap', 5, 5, 1)
    check(#ExposedMembers.TsoDSE_Watchtower.GetTowers(0) == 0, 'a removed tower leaves the registry')

    -- rebuilt on the same tile: new generation, one entry
    local s2 = Scout(silver, 5, 5)
    p.owner = -1
    Build(silver, s2)
    local list2 = ExposedMembers.TsoDSE_Watchtower.GetTowers(0)
    check(#list2 == 1 and list2[1].generation == 2, 'a rebuilt tower is a new generation')

    -- replaced by another improvement: entry goes at the next turn check
    p.improvement = 0
    Fire('E:PlayerTurnActivated', 0, true)
    check(#ExposedMembers.TsoDSE_Watchtower.GetTowers(0) == 0, 'a replaced tower is dropped at turn start')

    -- save/load: a fresh script state reads the same registry
    local s3 = Scout(silver, 8, 8)
    Build(silver, s3)
    Reload()
    local list3 = ExposedMembers.TsoDSE_Watchtower.GetTowers(0)
    check(#list3 == 1 and list3[1].plotIndex == 8 * MAP_W + 8 and list3[1].intact == true, 'the registry survives a reload')
end

local function TestVision()
    local silver = SilverWorld()
    local s = Scout(silver, 6, 6)
    Build(silver, s)
    local p = W.plots[6 * MAP_W + 6]
    local n, plots = CountVision(0)
    check(plots == 19 and n == 19, 'an empty tower holds vision of the 19 plots within radius 2 once each')
    -- repeated syncs add nothing
    Fire('E:PlayerTurnActivated', 0, true)
    Fire('G:PlayerTurnStarted', 0)
    n = CountVision(0)
    check(n == 19, 'repeated turn syncs do not stack references')
    -- pillage removes, repair restores
    p.pillaged = true
    Fire('E:ImprovementChanged', 6, 6, p.improvement, -1, -1, true, false)
    n = CountVision(0)
    check(n == 0, 'a pillaged tower gives no vision')
    p.pillaged = false
    Fire('E:ImprovementChanged', 6, 6, p.improvement, -1, -1, false, false)
    n = CountVision(0)
    check(n == 19, 'a repaired tower gives vision again')
    -- removal clears
    p.improvement = -1
    Fire('E:ImprovementRemovedFromMap', 6, 6, 0)
    n = CountVision(0)
    check(n == 0, 'a removed tower leaves no references behind')
    check(p:GetProperty('TSOD_SILVER_TOWER_VISION') == nil, 'the plot marker is cleared with the references')

    -- reload where the engine kept the references: no doubling
    local s2 = Scout(silver, 9, 9)
    Build(silver, s2)
    W.seen['0:' .. (9 * MAP_W + 9)] = nil
    Reload()
    Fire('E:PlayerTurnActivated', 0, true)
    n = CountVision(0)
    check(n == 19, 'a reload that kept the references does not add them again')
    -- reload where the engine dropped them: added again
    PlayersVisibility[0].counts = {}
    Reload()
    Fire('E:PlayerTurnActivated', 0, true)
    n = CountVision(0)
    check(n == 19, 'a reload that dropped the references adds them again')
    -- a later turn finds the tower unseen although references are recorded: added once more
    PlayersVisibility[0].counts = {}
    W.turn = W.turn + 1
    Fire('E:PlayerTurnActivated', 0, true)
    n = CountVision(0)
    check(n == 19, 'a tower that is not seen on a later turn gets its references again')
    Fire('E:PlayerTurnActivated', 0, true)
    check(CountVision(0) == 19, 'and only once')

    -- founder defeated: vision released
    silver.alive = false
    Fire('E:PlayerDefeat', 0, 0, 0)
    check(CountVision(0) == 0, 'a defeated founder holds no vision')
end

local function TestAutoBuild()
    local silver, other = SilverWorld()
    silver.human = false
    local s = Scout(silver, 5, 5)
    Fire('G:PlayerTurnStarted', 0)
    check(not Tower(W.plots[5 * MAP_W + 5]), 'the AI scout does not build where nothing is watched')
    local nx, ny = Neighbor(5, 5, 0)
    W.plots[ny * MAP_W + nx].owner = 1
    Fire('G:PlayerTurnStarted', 0)
    check(Tower(W.plots[5 * MAP_W + 5]), 'the AI scout builds beside a foreign major\'s land')
    check(#W.flyovers == 0, 'no flyover for the computer player')
end

local function Crowd(silver, other, minor)
    local temple = NewUnit(silver, 'UNIT_TSOD_SILVER_STAR_TEMPLE', 6, 6)
    local crowd = {}
    crowd.centerOwn = NewUnit(silver, 'UNIT_WARRIOR', 6, 6)
    crowd.centerEnemy = NewUnit(other, 'UNIT_WARRIOR', 6, 6)
    local nx, ny = Neighbor(6, 6, 2)
    crowd.ringBuilder = NewUnit(silver, 'UNIT_BUILDER', nx, ny)
    crowd.ringMinor = NewUnit(minor, 'UNIT_WARRIOR', nx, ny)
    local rx, ry = Neighbor(6, 6, 5)
    crowd.ringSea = NewUnit(other, 'UNIT_DESTROYER', rx, ry)
    crowd.ringAir = NewUnit(silver, 'UNIT_BOMBER', rx, ry)
    local fx, fy = Neighbor(nx, ny, 2)
    crowd.far = NewUnit(other, 'UNIT_WARRIOR', fx, fy)
    crowd.farSilver = NewUnit(silver, 'UNIT_WARRIOR', fx, fy)
    crowd.offMap = NewUnit(other, 'UNIT_TRADER', -9999, -9999)
    return temple, crowd
end

local function FakeTempleModule(log)
    ExposedMembers.TsoDSE_StarTemple = {
        GetState = function() return 'ALIVE' end,
        IsAliveTemple = function() return true end,
        OnTempleTerminated = function(p, reason) table.insert(log, { p, reason, templeGone = true }) end,
    }
end

local function TestCrash()
    local silver, other, minor = SilverWorld()
    local log = {}
    FakeTempleModule(log)
    local temple, c = Crowd(silver, other, minor)
    -- remember whether the temple was already gone when the temple module was told
    ExposedMembers.TsoDSE_StarTemple.OnTempleTerminated = function(p, reason)
        table.insert(log, { p, reason, goneAlready = silver:GetUnits():FindID(temple.id) == nil, killedBefore = #W.kills })
    end
    local alive = {}
    local ok = ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    check(ok == true, 'the crash runs')
    check(ExposedMembers.TsoDSE_CrashFx ~= nil and ExposedMembers.TsoDSE_CrashFx.seq == 1 and ExposedMembers.TsoDSE_CrashFx.x == temple:GetX() and ExposedMembers.TsoDSE_CrashFx.y == temple:GetY(), 'the blast effect counter and tile are set for the UI')
    for name, u in pairs(c) do alive[name] = u.owner:GetUnits():FindID(u.id) ~= nil end
    check(not alive.centerOwn and not alive.centerEnemy and not alive.ringBuilder and not alive.ringMinor and not alive.ringSea and not alive.ringAir,
        'every unit within one tile goes, whoever owns it and whatever it is')
    check(alive.far and alive.farSilver and alive.offMap, 'units two tiles away and off the map stay')
    check(W.kills[#W.kills] == temple.id, 'the temple is removed last')
    check(#log == 1 and log[1][1] == 0 and log[1][2] == 'CRASH' and log[1].goneAlready == true, 'the temple module is told CRASH after the temple is gone')
    check(log[1].killedBefore == 7, 'it is told after all seven other units')
    -- removal events arrive after the handler returned: the marker is still up
    check(ExposedMembers.TsoDSE_Commands.IsCrashing(0) == true, 'the crash marker outlives the handler')
    Flush()
    check(ExposedMembers.TsoDSE_Commands.IsCrashing(0) == true, 'and the removal events find it set')
    -- a second command finds no temple
    local ok2, why = ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    check(ok2 == false and why == 'NO_TEMPLE', 'a repeated crash command does nothing')
    check(#log == 1, 'the temple module is told once')
    -- next turn start clears the marker
    W.turn = W.turn + 1
    Fire('G:PlayerTurnStarted', 0)
    check(ExposedMembers.TsoDSE_Commands.IsCrashing(0) == false, 'the marker is cleared at the next turn start')
end

local function TestCrashRefusals()
    local silver, other, minor = SilverWorld()
    local log = {}
    FakeTempleModule(log)
    local temple, c = Crowd(silver, other, minor)
    -- not the owner
    local ok, why = ExposedMembers.TsoDSE_Commands.Crash(1, temple.id)
    check(ok == false, 'another player cannot crash it')
    -- a unit that is not the temple
    ok, why = ExposedMembers.TsoDSE_Commands.Crash(0, c.centerOwn.id)
    check(ok == false and why == 'NO_TEMPLE', 'a unit of another type is refused')
    -- the temple module says it is not alive
    ExposedMembers.TsoDSE_StarTemple.IsAliveTemple = function() return false end
    ok, why = ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    check(ok == false and why == 'NOT_ALIVE', 'the module state gates the crash')
    check(c.far.owner:GetUnits():FindID(c.far.id) ~= nil and c.centerOwn.owner:GetUnits():FindID(c.centerOwn.id) ~= nil, 'a refusal removes nothing')
    ExposedMembers.TsoDSE_StarTemple.IsAliveTemple = function() return true end
    -- the temple cannot be removed: abandoned cleanly
    W.killFails[temple.id] = true
    ok, why = ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    check(ok == false and why == 'KILL_FAILED', 'a temple that cannot be removed abandons the crash')
    check(#log == 0 and silver.props['TSOD_SILVER_WARCRY_UNTIL'] == nil and ExposedMembers.TsoDSE_Commands.IsCrashing(0) == false, 'no termination, no war cry, no lock left')
    W.killFails[temple.id] = nil
    -- the lock blocks a second entry while one is running
    temple:SetProperty('TSOD_SILVER_CRASH_IN_PROGRESS', 1)
    ok, why = ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    check(ok == false and why == 'BUSY', 'a locked temple is refused')
    temple:SetProperty('TSOD_SILVER_CRASH_IN_PROGRESS', nil)
    -- the command entry point reaches the same code
    Fire('G:TSOD_SILVER_CRASH_TEMPLE', 0, temple.id, {})
    check(temple.owner:GetUnits():FindID(temple.id) == nil, 'the registered command event crashes the temple')
end

local function TestCrashWithoutTempleModule()
    local silver, other, minor = SilverWorld()
    local temple = NewUnit(silver, 'UNIT_TSOD_SILVER_STAR_TEMPLE', 6, 6)
    local got
    GameEvents.TSOD_SILVER_TEMPLE_TERMINATED.Add(function(p, reason) got = { p, reason } end)
    local ok = ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    check(ok == true and got ~= nil and got[1] == 0 and got[2] == 'CRASH', 'without the module the fallback event carries the crash')
end

local function TestWarcry()
    local silver, other, minor = SilverWorld()
    FakeTempleModule({})
    local temple, c = Crowd(silver, other, minor)
    local land = NewUnit(silver, 'UNIT_WARRIOR', 1, 1)
    local sea = NewUnit(silver, 'UNIT_DESTROYER', 2, 1)
    local air = NewUnit(silver, 'UNIT_BOMBER', 3, 1)
    local builder = NewUnit(silver, 'UNIT_BUILDER', 4, 1)
    local general = NewUnit(silver, 'UNIT_GREAT_GENERAL', 5, 1)
    local ram = NewUnit(silver, 'UNIT_BATTERING_RAM', 7, 1)
    local foreign = NewUnit(other, 'UNIT_WARRIOR', 8, 1)
    ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    local A = 'ABILITY_TSOD_SILVER_ELDER_WARCRY'
    check(land.abilities[A] == 1 and sea.abilities[A] == 1 and air.abilities[A] == 1, 'land, sea and air military units get the cry')
    check(builder.abilities[A] == nil and general.abilities[A] == nil and ram.abilities[A] == nil, 'civilian and support units do not')
    check(foreign.abilities[A] == nil, "other players' units do not")
    check(silver.props['TSOD_SILVER_WARCRY_UNTIL'] == 15, 'it lasts 10 turns at standard speed')
    check(#W.notifications == 1 and W.notifications[1].player == 0, 'the human player is notified')

    -- a unit built during the cry
    local fresh = NewUnit(silver, 'UNIT_DESTROYER', 9, 1)
    Fire('E:UnitAddedToMap', silver.id, fresh.id)
    check(fresh.abilities[A] == 1, 'a new military unit is covered')
    local freshCivil = NewUnit(silver, 'UNIT_BUILDER', 9, 2)
    Fire('E:UnitAddedToMap', silver.id, freshCivil.id)
    check(freshCivil.abilities[A] == nil, 'a new civilian is not')

    -- reload: no second attach
    Reload()
    W.turn = W.turn + 1
    Fire('E:PlayerTurnActivated', 0, true)
    Fire('G:PlayerTurnStarted', 0)
    check(land.abilities[A] == 1 and fresh.abilities[A] == 1, 'a reload and repeated turn starts leave the count at 1')
    -- a unit that lost the ability meanwhile is restored by the rebuild
    land.abilities[A] = nil
    Fire('G:PlayerTurnStarted', 0)
    check(land.abilities[A] == 1, 'the turn start rebuilds a missing ability inside the window')

    -- an unused player slot: the engine returns nil units and crashes on GetProperty, so the expiry must not touch it
    Players[6] = { GetUnits = function() return nil end, GetProperty = function() error('unused slot: GetProperty would crash the engine') end }

    -- expiry
    W.turn = 14
    Fire('G:PlayerTurnStarted', 0)
    check(land.abilities[A] == 1, 'still on one turn before the end')
    W.turn = 15
    Fire('G:PlayerTurnStarted', 0)
    check(land.abilities[A] == nil and sea.abilities[A] == nil and air.abilities[A] == nil and fresh.abilities[A] == nil, 'all removed at the end turn')
    check(silver.props['TSOD_SILVER_WARCRY_UNTIL'] == nil, 'the end turn is cleared')
    Fire('G:PlayerTurnStarted', 0)
    check(land.abilities[A] == nil, 'and nothing comes back')
end

local function TestWarcrySpeedsAndCapture()
    for sSpeed, iExpected in pairs({ GAMESPEED_MARATHON = 30, GAMESPEED_STANDARD = 10, GAMESPEED_QUICK = 7, GAMESPEED_ONLINE = 5 }) do
        local silver, other, minor = SilverWorld()
        W.speed = sSpeed
        FakeTempleModule({})
        local temple = NewUnit(silver, 'UNIT_TSOD_SILVER_STAR_TEMPLE', 6, 6)
        ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
        check(silver.props['TSOD_SILVER_WARCRY_UNTIL'] == W.turn + iExpected, sSpeed .. ' lasts ' .. iExpected .. ' turns')
    end
    -- a Silver unit that changed hands loses the cry too
    local silver, other, minor = SilverWorld()
    FakeTempleModule({})
    local temple = NewUnit(silver, 'UNIT_TSOD_SILVER_STAR_TEMPLE', 6, 6)
    local land = NewUnit(silver, 'UNIT_WARRIOR', 1, 1)
    ExposedMembers.TsoDSE_Commands.Crash(0, temple.id)
    for i, v in ipairs(silver.units) do if v == land then table.remove(silver.units, i) break end end
    land.owner = other
    table.insert(other.units, land)
    W.turn = W.turn + 10
    Fire('G:PlayerTurnStarted', 0)
    check(land.abilities['ABILITY_TSOD_SILVER_ELDER_WARCRY'] == nil, 'a captured unit is cleared at the end as well')
end

local function TestOrdinaryDeathsAreNotCrashes()
    local silver, other, minor = SilverWorld()
    local log = {}
    FakeTempleModule(log)
    local temple, c = Crowd(silver, other, minor)
    local land = NewUnit(silver, 'UNIT_WARRIOR', 1, 1)
    -- a battle death and a disband both end as removals with no command
    Fire('E:UnitKilledInCombat', 0, temple.id, 1, c.centerEnemy.id)
    UnitManager.Kill(temple)
    Flush()
    check(c.far.owner:GetUnits():FindID(c.far.id) ~= nil and c.centerEnemy.owner:GetUnits():FindID(c.centerEnemy.id) ~= nil, 'an ordinary death removes no neighbours')
    check(silver.props['TSOD_SILVER_WARCRY_UNTIL'] == nil and land.abilities['ABILITY_TSOD_SILVER_ELDER_WARCRY'] == nil, 'an ordinary death starts no war cry')
    check(#log == 0 and ExposedMembers.TsoDSE_Commands.IsCrashing(0) == false, 'and tells the temple module nothing (that is its own business)')
end

local function TestCommandEntryForTower()
    local silver = SilverWorld()
    local s = Scout(silver, 5, 5)
    local tParams = {}
    tParams[UnitCommandTypes.PARAM_X] = 5
    tParams[UnitCommandTypes.PARAM_Y] = 5
    Fire('G:TSOD_SILVER_BUILD_WATCHTOWER', 0, s.id, tParams)
    check(Tower(W.plots[5 * MAP_W + 5]), 'the registered command event builds the tower')
    local s2 = Scout(silver, 6, 6)
    local tWrong = {}
    tWrong[UnitCommandTypes.PARAM_X] = 1
    tWrong[UnitCommandTypes.PARAM_Y] = 1
    Fire('G:TSOD_SILVER_BUILD_WATCHTOWER', 0, s2.id, tWrong)
    check(not Tower(W.plots[6 * MAP_W + 6]), 'the plot the UI named must be the unit\'s own')
end

local tests = {
    TestInterface, TestCharges, TestBuildLegality, TestRegistryLifecycle, TestVision, TestAutoBuild,
    TestCrash, TestCrashRefusals, TestCrashWithoutTempleModule, TestWarcry, TestWarcrySpeedsAndCapture,
    TestOrdinaryDeathsAreNotCrashes, TestCommandEntryForTower,
}
for i, fTest in ipairs(tests) do
    local ok, err = pcall(fTest)
    if not ok then failures = failures + 1; io.write('ERROR in test ' .. i .. ': ' .. tostring(err) .. '\n') end
end
io.write(string.format('%d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
