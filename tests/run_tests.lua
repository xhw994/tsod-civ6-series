-- Stub tests for the WP2/WP3/WP5 Gameplay scripts (Heritage, ForestRegistry, Accounting). Run from the mod root: luajit tests/run_tests.lua
-- The stubs follow the engine facts the scripts rely on (unset properties return no value, Members() yields index, object). They do not prove that events are delivered or modifiers apply in the game.

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local W = {}   -- the stub world, rebuilt for every test

-- ------------------------------------------------------------------ GameInfo
local function MakeInfoTable(rows, key)
    local t = {}
    for i, row in ipairs(rows) do row.Index = i - 1; if key then t[row[key]] = row end; t[row.Index] = row end
    return setmetatable(t, { __call = function()
        local i = 0
        return function() i = i + 1; return rows[i] end
    end })
end

local ANCIENT_TECHS = { {'TECH_POTTERY',25},{'TECH_ANIMAL_HUSBANDRY',25},{'TECH_MINING',25},{'TECH_SAILING',50},{'TECH_ASTROLOGY',50},{'TECH_IRRIGATION',50},
    {'TECH_ARCHERY',50},{'TECH_WRITING',50},{'TECH_MASONRY',80},{'TECH_BRONZE_WORKING',80},{'TECH_THE_WHEEL',80} }
local CLASSICAL_TECHS = { {'TECH_CELESTIAL_NAVIGATION',120},{'TECH_CURRENCY',120},{'TECH_HORSEBACK_RIDING',120},{'TECH_IRON_WORKING',120},
    {'TECH_SHIPBUILDING',200},{'TECH_MATHEMATICS',200},{'TECH_CONSTRUCTION',200},{'TECH_ENGINEERING',200} }
local ANCIENT_CIVICS = { {'CIVIC_CODE_OF_LAWS',20},{'CIVIC_CRAFTSMANSHIP',40},{'CIVIC_FOREIGN_TRADE',40},{'CIVIC_MILITARY_TRADITION',50},{'CIVIC_MYSTICISM',50},
    {'CIVIC_STATE_WORKFORCE',70},{'CIVIC_EARLY_EMPIRE',70} }
local CLASSICAL_CIVICS = { {'CIVIC_GAMES_RECREATION',110},{'CIVIC_POLITICAL_PHILOSOPHY',110},{'CIVIC_DRAMA_POETRY',110},{'CIVIC_MILITARY_TRAINING',120},
    {'CIVIC_THEOLOGY',120},{'CIVIC_DEFENSIVE_TACTICS',175},{'CIVIC_RECORDED_HISTORY',175} }

local FAMILY_BITS = { GROVE = 10, TOWER = 8, FAVOR = 7 }

local function BuildGameInfo()
    local techs, civics = {}, {}
    for _, t in ipairs(ANCIENT_TECHS) do table.insert(techs, { TechnologyType = t[1], EraType = 'ERA_ANCIENT', Cost = t[2] }) end
    for _, t in ipairs(CLASSICAL_TECHS) do table.insert(techs, { TechnologyType = t[1], EraType = 'ERA_CLASSICAL', Cost = t[2] }) end
    table.insert(techs, { TechnologyType = 'TECH_TSOD_X', EraType = 'ERA_ANCIENT', Cost = 25 })   -- another series mod's tech must never be drawn
    for _, t in ipairs(ANCIENT_CIVICS) do table.insert(civics, { CivicType = t[1], EraType = 'ERA_ANCIENT', Cost = t[2] }) end
    for _, t in ipairs(CLASSICAL_CIVICS) do table.insert(civics, { CivicType = t[1], EraType = 'ERA_CLASSICAL', Cost = t[2] }) end
    table.insert(civics, { CivicType = 'CIVIC_CONSERVATION', EraType = 'ERA_MODERN', Cost = 1540 })
    table.insert(civics, { CivicType = 'CIVIC_GUILDS', EraType = 'ERA_MEDIEVAL', Cost = 420 })
    table.insert(civics, { CivicType = 'CIVIC_TSOD_SILVER_TREE_PLANTING', EraType = 'ERA_ANCIENT', Cost = 99999 })
    local buildings = {}
    for fam, bits in pairs(FAMILY_BITS) do
        for b = 0, bits - 1 do table.insert(buildings, { BuildingType = 'BUILDING_TSOD_SILVER_LEDGER_' .. fam .. '_' .. b }) end
    end
    return {
        Technologies = MakeInfoTable(techs, 'TechnologyType'),
        Civics = MakeInfoTable(civics, 'CivicType'),
        Eras = MakeInfoTable({ { EraType = 'ERA_ANCIENT' }, { EraType = 'ERA_CLASSICAL' }, { EraType = 'ERA_MEDIEVAL' } }, 'EraType'),
        Governments = MakeInfoTable({ { GovernmentType = 'GOVERNMENT_CHIEFDOM', PrereqCivic = 'CIVIC_CODE_OF_LAWS' } }, 'GovernmentType'),
        Buildings = MakeInfoTable(buildings, 'BuildingType'),
        Districts = MakeInfoTable({ { DistrictType = 'DISTRICT_CITY_CENTER' }, { DistrictType = 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE' } }, 'DistrictType'),
        Features = MakeInfoTable({ { FeatureType = 'FEATURE_FOREST' }, { FeatureType = 'FEATURE_JUNGLE' }, { FeatureType = 'FEATURE_MARSH' } }, 'FeatureType'),
        CivilizationTraits = MakeInfoTable({ { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' } }),
        LeaderTraits = MakeInfoTable({ { LeaderType = 'LEADER_TSOD_BELSETIA_MORNINGSTAR', TraitType = 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR' } }),
    }
end

-- ------------------------------------------------------------------ map (odd-r offset hex grid)
local MAP_W, MAP_H = 12, 12
local function Neighbor(x, y, dir)
    local odd = (y % 2) == 1
    local even_d = { {1,0}, {0,-1}, {-1,-1}, {-1,0}, {-1,1}, {0,1} }
    local odd_d  = { {1,0}, {1,-1}, {0,-1}, {-1,0}, {0,1}, {1,1} }
    local d = (odd and odd_d or even_d)[dir + 1]
    return x + d[1], y + d[2]
end

local function BuildMap()
    local plots = {}
    for y = 0, MAP_H - 1 do
        for x = 0, MAP_W - 1 do
            local p = { x = x, y = y, owner = -1, feature = -1, improvement = -1, district = -1, appeal = 0, props = {} }
            p.index = y * MAP_W + x
            function p:GetX() return self.x end
            function p:GetY() return self.y end
            function p:GetIndex() return self.index end
            function p:GetOwner() return self.owner end
            function p:GetFeatureType() return self.feature end
            function p:GetImprovementType() return self.improvement end
            function p:GetDistrictType() return self.district end
            function p:GetProperty(k) return self.props[k] end
            function p:SetProperty(k, v)
                if string.find(k, 'TSOD_SILVER_LEDGER_', 1, true) == 1 and (self.props[k] or 0) ~= v then
                    if v >= 1 then W.created = W.created + 1 else W.removed = W.removed + 1 end
                end
                self.props[k] = v
            end
            function p:GetAppeal() return self.appeal end
            plots[p.index] = p
        end
    end
    Map = {
        GetPlot = function(x, y) if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return nil end; return plots[y * MAP_W + x] end,
        GetPlotByIndex = function(i) return plots[i] end,
        GetAdjacentPlot = function(x, y, dir) local nx, ny = Neighbor(x, y, dir); return Map.GetPlot(nx, ny) end,
    }
    return plots
end

-- ------------------------------------------------------------------ players, cities, districts
local function NewPlayer(id, civ, leader, major)
    local p = { id = id, props = {}, cities = {}, districts = {}, techs = {}, civics = {}, allied = {}, friend = {}, favorPaid = 0, alive = true, major = major ~= false }
    W.config[id] = { GetCivilizationTypeName = function() return civ end, GetLeaderTypeName = function() return leader end }
    function p:GetID() return self.id end
    function p:IsAlive() return self.alive end
    function p:IsMajor() return self.major end
    function p:GetProperty(k) local v = self.props[k]; if v == nil then return end; return v end
    function p:SetProperty(k, v) self.props[k] = v end
    p.techObj = { HasTech = function(_, i) return p.techs[i] == true end, SetTech = function(_, i, v) p.techs[i] = v end,
        GetResearchingTech = function() return p.researching or -1 end }
    p.cultureObj = { HasCivic = function(_, i) return p.civics[i] == true end, SetCivic = function(_, i, v) p.civics[i] = v end,
        UnlockGovernment = function(_, i) p.props['_gov' .. i] = true end,
        GetProgressingCivic = function() return p.progressing or 0 end }
    p.diploObj = { HasAllied = function(_, o) return p.allied[o] == true end, HasDeclaredFriendship = function(_, o) return p.friend[o] == true end,
        ChangeFavor = function(_, n) p.favorPaid = p.favorPaid + n end }
    function p:GetTechs() return self.techObj end
    function p:GetCulture() return self.cultureObj end
    function p:GetDiplomacy() return self.diploObj end
    local citiesObj = {}
    function citiesObj:Members() return ipairs(p.cities) end
    function citiesObj:GetCapitalCity() return p.capital end
    function p:GetCities() return citiesObj end
    local distObj = {}
    function distObj:Members() return ipairs(p.districts) end
    function p:GetDistricts() return distObj end
    return p
end

local function NewCity(p, id, x, y)
    local c = { id = id, owner = p, props = {}, built = {}, x = x, y = y }
    function c:GetID() return self.id end
    function c:GetX() return self.x end
    function c:GetY() return self.y end
    function c:GetProperty(k) local v = self.props[k]; if v == nil then return end; return v end
    function c:SetProperty(k, v) self.props[k] = v end
    function c:GetBuildings() return { HasBuilding = function(_, i) return c.built[i] == true end, RemoveBuilding = function(_, i) c.built[i] = nil; W.removed = W.removed + 1 end } end
    function c:GetBuildQueue() return { CreateBuilding = function(_, i) c.built[i] = true; W.created = W.created + 1 end } end
    table.insert(p.cities, c)
    return c
end

local function NewGrove(p, city, x, y, complete, pillaged)
    local d = { city = city, x = x, y = y, complete = complete ~= false, pillaged = pillaged == true }
    function d:GetType() return GameInfo.Districts['DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE'].Index end
    function d:GetX() return self.x end
    function d:GetY() return self.y end
    function d:IsComplete() return self.complete end
    function d:IsPillaged() return self.pillaged end
    function d:GetCity() return self.city end
    table.insert(p.districts, d)
    return d
end

local function SetupWorld()
    W = { handlers = {}, config = {}, players = {}, created = 0, removed = 0, turn = 5, rand = {}, randCalls = 0 }
    GameInfo = BuildGameInfo()
    BuildMap()
    local function event(prefix)
        return setmetatable({}, { __index = function(t, k)
            local e = { Add = function(f) W.handlers[prefix .. k] = W.handlers[prefix .. k] or {}; table.insert(W.handlers[prefix .. k], f) end }
            rawset(t, k, e); return e
        end })
    end
    Events, GameEvents = event(''), event('GE:')
    PlayerConfigurations = W.config
    ExposedMembers = {}
    Players = setmetatable({}, { __index = function(t, k) return W.players[k] end })
    PlayerManager = { GetAlive = function() local l = {}; for i = 0, 15 do if W.players[i] and W.players[i].alive then table.insert(l, W.players[i]) end end; return l end }
    Game = { GetCurrentGameTurn = function() return W.turn end,
             GetEras = function() return { GetCurrentEra = function() return 0 end } end,
             GetRandNum = function(n, reason) W.randCalls = W.randCalls + 1; local v = (W.randCursor or 0) % n; W.randCursor = (W.randCursor or 0) + 7; return v end }
    print = function() end
    W.silver = NewPlayer(0, 'CIVILIZATION_TSOD_SILVER_EMPIRE', 'LEADER_TSOD_BELSETIA_MORNINGSTAR')
    W.other1 = NewPlayer(1, 'CIVILIZATION_ROME', 'LEADER_TRAJAN')
    W.other2 = NewPlayer(2, 'CIVILIZATION_EGYPT', 'LEADER_CLEOPATRA')
    W.minor = NewPlayer(3, 'CIVILIZATION_STOCKHOLM', 'LEADER_MINOR_CIV_STOCKHOLM', false)
    W.players = { [0] = W.silver, [1] = W.other1, [2] = W.other2, [3] = W.minor }
end

local function Fire(name, ...) for _, f in ipairs(W.handlers[name] or {}) do f(...) end end
local function LoadScript(name, patch)
    local fh = assert(io.open('src/Scripts/' .. name, 'r')); local src = fh:read('*a'); fh:close()
    if patch then src = patch(src) end
    assert(loadstring(src, name))()
end

local function Bits(city, fam) return ExposedMembers.TsoDSE_Accounting.ReadCity(city, fam) end

-- ------------------------------------------------------------------ Heritage
local function TestHeritage()
    SetupWorld(); LoadScript('TsoDSE_Heritage.lua')
    Fire('GE:PlayerTurnStarted', 0)
    local p = W.silver
    check(p:GetProperty('TSOD_SILVER_HERITAGE_PACKAGE') == 1, 'package drawn and saved')
    check(p:GetProperty('TSOD_SILVER_HERITAGE_GRANTED') == 63, 'all six slots received')
    check(W.randCalls == 2, 'two synced draws (tech package, civic package)')
    -- package content
    local techCost, civicCost, techs, civics = 0, 0, {}, {}
    for i = 1, 3 do
        local t = GameInfo.Technologies[p:GetProperty('TSOD_SILVER_HERITAGE_TECH_' .. i) - 1]
        local c = GameInfo.Civics[p:GetProperty('TSOD_SILVER_HERITAGE_CIVIC_' .. i) - 1]
        techCost = techCost + t.Cost; civicCost = civicCost + c.Cost; techs[i] = t; civics[i] = c
        check(p.techs[t.Index] == true, 'tech granted ' .. t.TechnologyType)
        check(p.civics[c.Index] == true, 'civic granted ' .. c.CivicType)
    end
    check(techCost >= 220 and techCost <= 300, 'tech cost band 220-300 (' .. techCost .. ')')
    check(civicCost >= 200 and civicCost <= 290, 'civic cost band 200-290 (' .. civicCost .. ')')
    check(techs[1].EraType == 'ERA_ANCIENT' and techs[2].EraType == 'ERA_ANCIENT' and techs[3].EraType == 'ERA_CLASSICAL', 'techs: two Ancient, one Classical')
    check(civics[1].EraType == 'ERA_ANCIENT' and civics[2].EraType == 'ERA_ANCIENT' and civics[3].EraType == 'ERA_CLASSICAL' and civics[1] ~= civics[2], 'civics: two Ancient, one Classical')
    check(civics[1].CivicType ~= 'CIVIC_CODE_OF_LAWS' and civics[2].CivicType ~= 'CIVIC_CODE_OF_LAWS', 'the civic being researched is not granted')
    check(civics[3].CivicType ~= 'CIVIC_POLITICAL_PHILOSOPHY', 'Political Philosophy is never drawn')
    check(not string.find(techs[1].TechnologyType .. techs[2].TechnologyType, 'TSOD'), 'foreign-mod tech is never drawn')
    -- no prerequisite filling: only six items owned
    local nT, nC = 0, 0
    for _ in pairs(p.techs) do nT = nT + 1 end
    for _ in pairs(p.civics) do nC = nC + 1 end
    check(nT == 3 and nC == 4, 'no prerequisites added: three drawn civics plus the planting civic')
    -- reload: same properties, script loaded again, event fires again
    local saved = p.props
    local snapshotTech = p:GetProperty('TSOD_SILVER_HERITAGE_TECH_1')
    local calls = W.randCalls
    local pkg = {}
    for i = 1, 3 do pkg[i] = p:GetProperty('TSOD_SILVER_HERITAGE_CIVIC_' .. i) end
    p.techs, p.civics = {}, {}   -- a load restores the engine's own tech/civic state, so this models a fresh start
    p.props = saved
    W.handlers = {}; LoadScript('TsoDSE_Heritage.lua')
    Fire('GE:PlayerTurnStarted', 0)
    check(W.randCalls == calls, 'reload does not redraw')
    check(p:GetProperty('TSOD_SILVER_HERITAGE_TECH_1') == snapshotTech and p:GetProperty('TSOD_SILVER_HERITAGE_CIVIC_3') == pkg[3], 'saved package unchanged after reload')
    -- non-Silver players are ignored
    Fire('GE:PlayerTurnStarted', 1)
    check(W.other1:GetProperty('TSOD_SILVER_HERITAGE_PACKAGE') == nil, 'other civilizations get no package')
end

local function TestPlantingCivic()
    local function Index() return GameInfo.Civics['CIVIC_TSOD_SILVER_TREE_PLANTING'].Index end
    local function Counting(p)
        local n = { calls = 0 }
        local set = p.cultureObj.SetCivic
        p.cultureObj.SetCivic = function(self, i, v) if i == Index() then n.calls = n.calls + 1 end; set(self, i, v) end
        return n
    end
    SetupWorld()
    local n = Counting(W.silver)
    LoadScript('TsoDSE_Heritage.lua')
    check(W.silver.civics[Index()] == true, 'planting civic granted when the script loads')
    check(W.other1.civics[Index()] and W.other2.civics[Index()] and W.minor.civics[Index()], 'every player owns it, so nobody researches it')
    for i = 0, 3 do Fire('GE:PlayerTurnStarted', i); Fire('PlayerTurnActivated', i) end
    check(n.calls == 1, 'planting civic is set once')
    check(W.other1:GetProperty('TSOD_SILVER_HERITAGE_PACKAGE') == nil, 'the grant gives others no heritage package')
    W.handlers = {}; LoadScript('TsoDSE_Heritage.lua'); Fire('GE:PlayerTurnStarted', 0)
    check(n.calls == 1, 'reload does not set it again')
    -- missing after a load (older save): the turn event repairs it
    W.silver.civics[Index()] = nil
    Fire('GE:PlayerTurnStarted', 0)
    check(W.silver.civics[Index()] == true, 'the turn event grants a missing planting civic')
    -- a player that appears later (free cities) is covered by its turn event
    local late = NewPlayer(5, 'CIVILIZATION_FREE_CITIES', 'LEADER_FREE_CITIES', false)
    W.players[5] = late
    Fire('GE:PlayerTurnStarted', 5)
    check(late.civics[Index()] == true, 'a later player gets it on its turn')
    Fire('PlayerTurnActivated', 9)   -- no such player: ignored
    -- later start eras, and any random number: granted, never part of the package
    for era = 0, 2 do
        for seed = 0, 20 do
            SetupWorld()
            Game.GetEras = function() return { GetCurrentEra = function() return era end } end
            Game.GetRandNum = function(k) return (seed * 7) % k end
            LoadScript('TsoDSE_Heritage.lua')
            W.silver.civics = {}   -- even while it is not owned the draw must skip it
            ExposedMembers.TsoDSE_Heritage.Process(0)
            check(W.silver.civics[Index()] == true, 'granted in era ' .. era)
            for i = 1, 3 do
                check(W.silver:GetProperty('TSOD_SILVER_HERITAGE_CIVIC_' .. i) ~= Index() + 1, 'draw never picks the planting civic')
            end
        end
    end
end

local function TestHeritageCounts()
    SetupWorld()
    local logs = {}
    LoadScript('TsoDSE_Heritage.lua')
    print = function(s) table.insert(logs, s) end
    Fire('GE:PlayerTurnStarted', 0)
    local joined = table.concat(logs, '\n')
    check(string.find(joined, '260 tech and 78 civic combinations', 1, true) ~= nil, 'enumerates 260 tech and 78 civic combinations')
    print = function() end
end

local function TestHeritageReceiptRepair()
    -- the package is saved but only some slots were received, one of them already owned: the rest is granted, nothing is redrawn
    SetupWorld(); LoadScript('TsoDSE_Heritage.lua')
    local p = W.silver
    p:SetProperty('TSOD_SILVER_HERITAGE_PACKAGE', 1)
    p:SetProperty('TSOD_SILVER_HERITAGE_GRANTED', 1)   -- slot 1 tech only
    p:SetProperty('TSOD_SILVER_HERITAGE_TECH_1', 1); p:SetProperty('TSOD_SILVER_HERITAGE_TECH_2', 4); p:SetProperty('TSOD_SILVER_HERITAGE_TECH_3', 13)
    p:SetProperty('TSOD_SILVER_HERITAGE_CIVIC_1', 1); p:SetProperty('TSOD_SILVER_HERITAGE_CIVIC_2', 5); p:SetProperty('TSOD_SILVER_HERITAGE_CIVIC_3', 10)
    p.civics[4] = true   -- civic slot 2 (Index 4) already owned at game start
    Fire('GE:PlayerTurnStarted', 0)
    check(W.randCalls == 0, 'no draw when a package exists')
    check(p:GetProperty('TSOD_SILVER_HERITAGE_GRANTED') == 63, 'missing slots are granted, owned ones counted')
    check(p.techs[0] == nil, 'slot 1 tech is not granted a second time')
    check(p.techs[3] == true and p.civics[0] == true and p.civics[9] == true, 'pending items granted')
end

local function TestHeritageRandomAndEras()
    -- whatever the random number, the package never holds the current research target
    local seen = {}
    for seed = 0, 40 do
        SetupWorld(); LoadScript('TsoDSE_Heritage.lua')
        Game.GetRandNum = function(n) return (seed * 7) % n end
        W.silver.progressing = GameInfo.Civics['CIVIC_MYSTICISM'].Index
        W.silver.civics[GameInfo.Civics['CIVIC_CODE_OF_LAWS'].Index] = true
        Fire('GE:PlayerTurnStarted', 0)
        for i = 1, 3 do
            local v = W.silver:GetProperty('TSOD_SILVER_HERITAGE_CIVIC_' .. i)
            seen[GameInfo.Civics[v - 1].CivicType] = true
        end
    end
    check(not seen['CIVIC_MYSTICISM'] and not seen['CIVIC_CODE_OF_LAWS'], 'current target and owned civics are never drawn')
    check(seen['CIVIC_RECORDED_HISTORY'] == true, 'Recorded History stays drawable')
    local n = 0 for _ in pairs(seen) do n = n + 1 end
    check(n >= 8, 'draws vary with the random number (' .. n .. ' civics seen)')
    -- a classical start draws classical and medieval items, without the ancient cost band
    SetupWorld(); LoadScript('TsoDSE_Heritage.lua')
    Game.GetEras = function() return { GetCurrentEra = function() return 1 end } end
    Fire('GE:PlayerTurnStarted', 0)
    local p = W.silver
    local function era(key, i, tbl) local v = p:GetProperty(key .. i) return v > 0 and GameInfo[tbl][v - 1].EraType or nil end
    check(era('TSOD_SILVER_HERITAGE_CIVIC_', 1, 'Civics') == 'ERA_CLASSICAL' and era('TSOD_SILVER_HERITAGE_CIVIC_', 2, 'Civics') == 'ERA_CLASSICAL', 'later start: civics of the starting era')
    check(era('TSOD_SILVER_HERITAGE_TECH_', 1, 'Technologies') == 'ERA_CLASSICAL', 'later start: techs of the starting era')
    check(p:GetProperty('TSOD_SILVER_HERITAGE_GRANTED') == 63, 'empty slots count as received')
end

-- ------------------------------------------------------------------ Registry
local FOREST, JUNGLE = 0, 1
local function TestRegistry()
    SetupWorld(); local plots = BuildMap()
    LoadScript('TsoDSE_ForestRegistry.lua')
    local R = ExposedMembers.TsoDSE_ForestRegistry
    local p = W.silver
    p.civics[GameInfo.Civics['CIVIC_CONSERVATION'].Index] = true
    local c1 = NewCity(p, 10, 2, 2); local c2 = NewCity(p, 11, 6, 2)
    local g1 = NewGrove(p, c1, 4, 4); local g2 = NewGrove(p, c2, 6, 4)
    -- plots around g1 (4,4): row even -> neighbors (5,4)(4,3)(3,3)(3,4)(3,5)(4,5)
    local function put(x, y, feat, appeal, owner, imp)
        local pl = Map.GetPlot(x, y); pl.feature = feat; pl.appeal = appeal; pl.owner = owner == nil and 0 or owner; pl.improvement = imp or -1
    end
    put(5, 4, FOREST, 4)           -- adjacent to g1 only? (5,4) is also adjacent to g2 (6,4): shared -> lowest plot index grove (g1: index 52 vs g2: 54)
    put(4, 3, JUNGLE, 6)           -- g1
    put(3, 3, FOREST, -3)          -- negative appeal counts as 0
    put(3, 4, FOREST, 5, 0, 1)     -- improved: no
    put(3, 5, FOREST, 5, 1)        -- foreign owner: no
    put(4, 5, FOREST, 2)           -- g1
    local res = R.Scan(0)
    check(#res.groves == 2, 'two completed groves found')
    check(res.groves[1].plotIndex < res.groves[2].plotIndex, 'groves sorted by plot index')
    check(res.byCity[10].sum == 4 + 6 + 0 + 2, 'grove 1 sum counts shared plot once: ' .. tostring(res.byCity[10].sum))
    check(res.byCity[11].sum == 0, 'grove 2 gets nothing for the shared plot')
    check(res.total == 12, 'total sum 12')
    -- conservation gate
    p.civics[GameInfo.Civics['CIVIC_CONSERVATION'].Index] = nil
    check(R.Scan(0).total == 0, 'no tourism before Conservation')
    p.civics[GameInfo.Civics['CIVIC_CONSERVATION'].Index] = true
    -- incomplete / pillaged groves are skipped
    g1.complete = false
    local r2 = R.Scan(0)
    check(#r2.groves == 1 and r2.byCity[10] == nil, 'unfinished grove is not registered')
    check(r2.byCity[11].sum == 2 * 0 + 4, 'the shared plot moves to the remaining grove: ' .. tostring(r2.byCity[11].sum))
    g1.complete = true; g1.pillaged = true
    check(#R.Scan(0).groves == 1, 'pillaged grove is skipped')
    -- marsh is not a forest
    g1.pillaged = false; put(4, 3, 2, 9)
    check(R.Scan(0).byCity[10].sum == 4 + 0 + 2, 'marsh does not count')
    -- a district that keeps the woods on its tile does not stop it from counting
    local before = R.Scan(0).byCity[10].sum
    Map.GetPlot(4, 5).district = 3
    check(R.Scan(0).byCity[10].sum == before, 'a district tile with woods still counts')
    Map.GetPlot(4, 5).district = -1
end

-- ------------------------------------------------------------------ Accounting
local function SilverWithGrove()
    local plots = BuildMap()
    LoadScript('TsoDSE_ForestRegistry.lua')
    local p = W.silver
    local cap = NewCity(p, 10, 2, 2); p.capital = cap
    local city = NewCity(p, 11, 6, 2)
    local g = NewGrove(p, city, 6, 6)
    p.civics[GameInfo.Civics['CIVIC_CONSERVATION'].Index] = true
    return cap, city, g
end

local function SetAppeals(sumAppeal, plots)
    -- gives the grove at (6,6) neighbours (7,6)(6,5)(5,5)(5,6)(5,7)(6,7) with the wanted appeal total, all unimproved woods owned by Silver
    local cells = { {7,6},{6,5},{5,5},{5,6},{5,7},{6,7} }
    local rest = sumAppeal
    for i, c in ipairs(cells) do
        local pl = Map.GetPlot(c[1], c[2]); pl.owner = 0; pl.feature = FOREST; pl.improvement = -1
        local v = math.min(rest, 300); pl.appeal = v; rest = rest - v
    end
end

local function TestLedgerBits()
    SetupWorld(); local cap, city = SilverWithGrove()
    LoadScript('TsoDSE_Accounting.lua')
    local A = ExposedMembers.TsoDSE_Accounting
    -- the sequence of P0 #1: 2 -> 3 -> 0 -> 72 on the same city
    for _, v in ipairs({ 2, 3, 0, 72 }) do
        SetAppeals(v)
        A.Refresh(0)
        check(Bits(city, 'GROVE') == v, 'grove bits hold ' .. v .. ' (got ' .. tostring(Bits(city, 'GROVE')) .. ')')
        check(city:GetProperty('TSOD_SILVER_LEDGER_GROVE') == v, 'city property mirrors ' .. v)
    end
    check(Bits(cap, 'GROVE') == 0, 'city without a grove holds nothing')
    -- test hook: pin the value, the sequence of the in-game prototype
    for _, v in ipairs({ 2, 3, 0, 72 }) do
        ExposedMembers.TsoDSE_Accounting.DebugOverride(0, 11, 'GROVE', v)
        check(Bits(city, 'GROVE') == v, 'override pins the bits to ' .. v)
    end
    ExposedMembers.TsoDSE_Accounting.DebugOverride(0, 11, 'GROVE', nil)
    SetAppeals(72); A.Refresh(0)
    check(Bits(city, 'GROVE') == 72, 'releasing the override returns to the computed value')
    -- idempotent: a second pass changes nothing
    local before = W.created + W.removed
    A.Refresh(0)
    check(W.created + W.removed == before, 'second pass creates and removes nothing')
    -- 72 -> 3: only the differing bits move (72 = 64 + 8; 3 = 2 + 1)
    SetAppeals(3); local c0, r0 = W.created, W.removed
    A.Refresh(0)
    check(W.created - c0 == 2 and W.removed - r0 == 2, 'bit diff 72->3 is 2 created, 2 removed')
    -- reload: engine keeps plot properties, script state is lost; the same pass must not add anything
    local keep = city.built
    W.handlers = {}; LoadScript('TsoDSE_Accounting.lua')
    local b2 = W.created + W.removed
    ExposedMembers.TsoDSE_Accounting.Refresh(0)
    check(W.created + W.removed == b2 and Bits(city, 'GROVE') == 3, 'reload keeps the bits, no duplicate grants')
    -- overflow is clamped
    SetAppeals(1200)
    ExposedMembers.TsoDSE_Accounting.Refresh(0)
    check(Bits(city, 'GROVE') == 1023, 'values above 1023 are clamped to 1023')
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_GROVE_TOTAL') == 3 * 1200, 'player total keeps the true amount')
end

local function TestLedgerConservationAndGroveLoss()
    SetupWorld(); local cap, city, g = SilverWithGrove()
    LoadScript('TsoDSE_Accounting.lua')
    local A = ExposedMembers.TsoDSE_Accounting
    SetAppeals(20)
    A.Refresh(0); check(Bits(city, 'GROVE') == 20, 'bits set with Conservation')
    W.silver.civics[GameInfo.Civics['CIVIC_CONSERVATION'].Index] = nil
    A.Refresh(0); check(Bits(city, 'GROVE') == 0, 'carrier removed when the condition is not met')
    W.silver.civics[GameInfo.Civics['CIVIC_CONSERVATION'].Index] = true
    g.pillaged = true
    A.Refresh(0); check(Bits(city, 'GROVE') == 0, 'pillaged grove holds no tourism')
    g.pillaged = false
    A.Refresh(0); check(Bits(city, 'GROVE') == 20, 'repaired grove gets its amount back (target state, not an accumulation)')
end

local function TestLedgerFavor()
    SetupWorld(); local cap = SilverWithGrove()
    LoadScript('TsoDSE_Accounting.lua')
    local A = ExposedMembers.TsoDSE_Accounting
    W.silver.friend[1] = true            -- friendship with Rome
    W.other2.allied[0] = true            -- Egypt allied (read from the other side)
    W.silver.friend[3] = true            -- a city-state never counts
    A.Refresh(0)
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_F') == 2, 'F counts friends and allies once each')
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_A') == 1, 'A counts allies')
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_TOTAL') == 2 + 2 * 1 + 0, 'support = F + 2A + B')
    check(Bits(cap, 'FAVOR') == 4, 'support bits sit on the capital')
    -- friendship also holds an alliance: F must not double count
    W.silver.friend[2] = true
    A.Refresh(0)
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_F') == 2, 'friend + ally on the same civilization counts once')
    -- friendship expires, alliance stays
    W.silver.friend = {}
    A.Refresh(0)
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_TOTAL') == 1 + 2, 'only the ally remains: 1 + 2')
    -- capital moves: the carriers follow
    local other = W.silver.cities[2]
    W.silver.capital = other
    A.Refresh(0)
    check(Bits(cap, 'FAVOR') == 0 and Bits(other, 'FAVOR') == 3, 'support bits move to the new capital')
    -- a non-Silver leader never gets the support
    Fire('GE:PlayerTurnStarted', 1)
    check(W.other1:GetProperty('TSOD_SILVER_LEDGER_FAVOR_TOTAL') == nil, 'other players are not touched')
end

local function TestLedgerTowers()
    SetupWorld(); local cap = SilverWithGrove()
    LoadScript('TsoDSE_Accounting.lua')
    local A = ExposedMembers.TsoDSE_Accounting
    -- neighbours of the tower plots belong to Rome (1) and Egypt (2); a second tower touches Rome again
    local function own(x, y, who) Map.GetPlot(x, y).owner = who end
    own(9, 9, 1); own(10, 9, 2); own(2, 9, 1)
    local towers = {
        { plotIndex = Map.GetPlot(9, 8).index, founderID = 0, generation = 1, intact = true },      -- (9,8) odd/even neighbours include (9,9)? checked below
        { plotIndex = Map.GetPlot(10, 8).index, founderID = 0, generation = 1, intact = true },
        { plotIndex = Map.GetPlot(2, 8).index, founderID = 0, generation = 1, intact = false },     -- destroyed: not counted
        { plotIndex = Map.GetPlot(5, 9).index, founderID = 2, generation = 1, intact = true },      -- someone else's tower: not counted
    }
    A.SetTowerProvider(function(pid) return towers end)
    A.Refresh(0)
    local t1 = {}
    for dir = 0, 5 do local n = Map.GetAdjacentPlot(9, 8, dir); t1[#t1 + 1] = n and (n.x .. ',' .. n.y) end
    local count = W.silver:GetProperty('TSOD_SILVER_LEDGER_TOWER_COUNT')
    check(count == 2, 'two intact own towers (' .. tostring(count) .. ')')
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_TOWER_YIELD') == 12, 'tower culture/tourism 6 each after Conservation')
    check(Bits(cap, 'TOWER') == 2, 'tower count carried on the capital')
    local B = W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_B')
    check(B == 2, 'B = civilizations touched, counted once each (' .. tostring(B) .. ')')
    -- before Conservation: no culture/tourism, but the observation support stays
    W.silver.civics[GameInfo.Civics['CIVIC_CONSERVATION'].Index] = nil
    A.Refresh(0)
    check(Bits(cap, 'TOWER') == 0 and W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_B') == 2, 'tower yield waits for Conservation, support does not')
    -- a tower registry that fails is logged and treated as empty
    A.SetTowerProvider(function() error('registry broken') end)
    A.Refresh(0)
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_TOWER_COUNT') == 0, 'broken tower source gives an empty list')
    -- dead civilization no longer counts
    A.SetTowerProvider(function() return towers end)
    W.other1.alive = false
    A.Refresh(0)
    check(W.silver:GetProperty('TSOD_SILVER_LEDGER_FAVOR_B') == 1, 'a dead civilization is not observed')
end

local function TestLedgerCapture()
    SetupWorld(); local cap, city = SilverWithGrove()
    LoadScript('TsoDSE_Accounting.lua')
    local A = ExposedMembers.TsoDSE_Accounting
    SetAppeals(9); A.Refresh(0)
    check(Bits(city, 'GROVE') == 9, 'setup: grove bits present')
    -- Rome captures the city: the city object changes owner, the carriers are still on it
    table.remove(W.silver.cities, 2); table.insert(W.other1.cities, city)
    Fire('CityTransfered', 1, 11)
    Fire('GameCoreEventPublishComplete')
    check(Bits(city, 'GROVE') == 0, 'captured city loses the Silver carriers')
end

local function TestBalanceRoute()
    SetupWorld(); local cap = SilverWithGrove()
    LoadScript('TsoDSE_Accounting.lua', function(src)
        local out, n = string.gsub(src, "local FAVOR_ROUTE = 'CARRIER'", "local FAVOR_ROUTE = 'BALANCE'")
        assert(n == 1)
        return out
    end)
    W.silver.friend[1] = true
    Fire('GE:PlayerTurnStarted', 0)
    Fire('GE:PlayerTurnStarted', 0)   -- reload / second activation in the same turn
    check(W.silver.favorPaid == 1, 'BALANCE route pays once per turn')
    check(Bits(cap, 'FAVOR') == 0, 'BALANCE route leaves the carrier bits empty')
    W.turn = W.turn + 1
    Fire('GE:PlayerTurnStarted', 0)
    check(W.silver.favorPaid == 2, 'BALANCE route pays again next turn')
end

local function TestDirtyFlush()
    SetupWorld(); local cap, city = SilverWithGrove()
    LoadScript('TsoDSE_Accounting.lua')
    SetAppeals(5)
    Fire('FeatureAddedToMap')
    check(Bits(city, 'GROVE') == 0, 'map events only mark, nothing is rebuilt yet')
    Fire('GameCoreEventPublishComplete')
    check(Bits(city, 'GROVE') == 5, 'dirty players are rebuilt at the publish-complete point')
end

local function TestLedgerRazedCapital()
    SetupWorld(); BuildMap()
    LoadScript('TsoDSE_ForestRegistry.lua'); LoadScript('TsoDSE_Accounting.lua')
    local p = W.silver
    local cap = NewCity(p, 10, 2, 2); local second = NewCity(p, 11, 6, 6); p.capital = cap
    W.other1.friend[0] = true; p.friend[1] = true
    local A = ExposedMembers.TsoDSE_Accounting
    A.Refresh(0)
    local old = Map.GetPlot(2, 2)
    check(old:GetProperty('TSOD_SILVER_LEDGER_FAVOR_0') == 1, 'setup: support bit on the capital plot')
    p.cities = { second }; p.capital = second          -- the capital is razed: its city object is gone
    A.Refresh(0)
    check(old:GetProperty('TSOD_SILVER_LEDGER_FAVOR_0') == 0, 'the razed capital plot is cleared')
    check(Map.GetPlot(6, 6):GetProperty('TSOD_SILVER_LEDGER_FAVOR_0') == 1, 'the bit moves to the new capital plot')
    p.alive = false
    A.Refresh(0)
    check(Map.GetPlot(6, 6):GetProperty('TSOD_SILVER_LEDGER_FAVOR_0') == 0, 'a defeated player leaves no bits behind')
end

for _, t in ipairs({ TestLedgerRazedCapital, TestHeritage, TestPlantingCivic, TestHeritageCounts, TestHeritageReceiptRepair, TestHeritageRandomAndEras, TestRegistry, TestLedgerBits, TestLedgerConservationAndGroveLoss,
                     TestLedgerFavor, TestLedgerTowers, TestLedgerCapture, TestBalanceRoute, TestDirtyFlush }) do
    local ok, err = pcall(t)
    if not ok then failures = failures + 1; io.write('ERROR: ' .. tostring(err) .. '\n') end
end
io.write(string.format('%d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
