-- Stub tests for TsoDSE_FeatureKeep (Gameplay). Run from the mod root: luajit tests/featurekeep_tests.lua
-- The stubs follow what a live test showed: the engine has already removed the feature when the placement event fires, and the snapshot taken at the turn start still knows it.
-- They do not prove that the engine accepts a feature on a city centre; the live log "feature before 3, now 3" does.

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local FOREST, JUNGLE = 3, 2
local handlers, plots, setCalls

local function NewPlot(x, y)
    local p = { x = x, y = y, index = y * 10 + x, feature = -1 }
    function p:GetX() return self.x end
    function p:GetY() return self.y end
    function p:GetIndex() return self.index end
    function p:GetFeatureType() return self.feature end
    function p:GetDistrictType() return self.district or -1 end
    function p:IsCity() return self.city == true end
    function p:GetOwner() return -1 end
    return p
end

local function Setup(civ, prepare)
    handlers, setCalls, plots = {}, {}, {}
    for y = 0, 9 do for x = 0, 9 do plots[y * 10 + x] = NewPlot(x, y) end end
    local function events()
        return setmetatable({}, { __index = function(t, k)
            local e = { Add = function(f) handlers[k] = handlers[k] or {}; table.insert(handlers[k], f) end }
            rawset(t, k, e); return e
        end })
    end
    Events, GameEvents = events(), events()
    local function rows(list, key)
        local t = {}
        for i, r in ipairs(list) do r.Index = i - 1; if key then t[r[key]] = r end; t[r.Index] = r end
        return setmetatable(t, { __call = function() local i = 0; return function() i = i + 1; return list[i] end end })
    end
    GameInfo = {
        CivilizationTraits = rows({ { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' } }),
        Features = rows({ { FeatureType = 'FEATURE_JUNGLE' }, { FeatureType = 'FEATURE_FLOODPLAINS' }, { FeatureType = 'FEATURE_FOREST' } }, 'FeatureType'),
        Units = rows({ { UnitType = 'UNIT_SETTLER', FoundCity = true }, { UnitType = 'UNIT_SCOUT' } }, 'UnitType'),
        Districts = rows({ { DistrictType = 'DISTRICT_CITY_CENTER' }, { DistrictType = 'DISTRICT_CAMPUS' } }, 'DistrictType'),
        Improvements = rows({ { ImprovementType = 'IMPROVEMENT_FARM' }, { ImprovementType = 'IMPROVEMENT_TSOD_SILVER_LUMBER_MILL' } }, 'ImprovementType'),
        Technologies = rows({ { TechnologyType = 'TECH_MASONRY' }, { TechnologyType = 'TECH_MASS_PRODUCTION' } }, 'TechnologyType'),
    }
    -- feature index in this stub: JUNGLE 0 would clash with "no feature" (-1) only for -1, so the stub indices are used as they are.
    FOREST, JUNGLE = GameInfo.Features['FEATURE_FOREST'].Index, GameInfo.Features['FEATURE_JUNGLE'].Index
    local settlers = {}
    local techs = { has = {}, boosted = {}, calls = {} }
    function techs:HasTech(i) return self.has[i] == true end
    function techs:HasBoostBeenTriggered(i) return self.boosted[i] == true end
    function techs:TriggerBoost(i) self.boosted[i] = true; table.insert(self.calls, i) end
    local pPlayer = { id = 0, techs = techs }
    function pPlayer:IsMajor() return true end
    function pPlayer:GetTechs() return self.techs end
    function pPlayer:GetCities()
        return { Members = function() return function() end end }
    end
    function pPlayer:GetUnits()
        return { Members = function()
            local i = 0
            return function() i = i + 1; local u = settlers[i]; if u then return i, u end end
        end }
    end
    PlayerConfigurations = { [0] = { GetCivilizationTypeName = function() return civ end } }
    Players = { [0] = pPlayer }
    Map = {
        GetPlot = function(x, y) return plots[y * 10 + x] end,
        GetPlotByIndex = function(i) return plots[i] end,
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, r)
            local nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx > 9 or ny > 9 or math.max(math.abs(dx), math.abs(dy)) > r then return nil end
            return plots[ny * 10 + nx]
        end,
    }
    TerrainBuilder = { SetFeatureType = function(p, f) table.insert(setCalls, { p, f }); p.feature = f end }
    PlayerManager = { GetAliveMajorIDs = function() return { 0 } end }
    if prepare then prepare(settlers) end
    local f = assert(loadfile('src/Scripts/TsoDSE_FeatureKeep.lua'))
    f()
    return settlers
end

local function Fire(name, ...) for _, f in ipairs(handlers[name] or {}) do f(...) end end
local function AddSettler(settlers, x, y)
    local u = { x = x, y = y }
    function u:GetType() return GameInfo.Units['UNIT_SETTLER'].Index end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
    table.insert(settlers, u)
end

-- A settler's surroundings are remembered at the turn start; the city founded there gets its woods back.
local settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
plots[33].feature = JUNGLE
AddSettler(settlers, 3, 2)
Fire('PlayerTurnStarted', 0)
plots[33].feature = -1                       -- the engine removed the feature while founding
Fire('CityBuilt', 0, 1, 3, 3)
check(plots[33].feature == JUNGLE and #setCalls == 1, 'city on rainforest: feature restored once')

-- A district placed on woods inside the snapshot gets its woods back; the event carries the district type.
settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
plots[44].feature = FOREST
AddSettler(settlers, 4, 4)
Fire('PlayerTurnStarted', 0)
plots[44].feature = -1
Fire('DistrictAddedToMap', 0, 7, 1, 4, 4, GameInfo.Districts['DISTRICT_CAMPUS'].Index, 0)
check(plots[44].feature == FOREST, 'district on woods: feature restored')

-- Nothing to restore when the feature is still there, and a plot that was never woods stays bare.
settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
plots[55].feature = FOREST
AddSettler(settlers, 5, 5)
Fire('PlayerTurnStarted', 0)
Fire('CityBuilt', 0, 1, 5, 5)
Fire('CityBuilt', 0, 2, 6, 6)
check(#setCalls == 0, 'feature still present or plot never woods: no write')

-- A plot outside every snapshot (no settler near, no city) is left alone.
settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
plots[99].feature = FOREST
AddSettler(settlers, 1, 1)
Fire('PlayerTurnStarted', 0)
plots[99].feature = -1
Fire('CityBuilt', 0, 1, 9, 9)
check(#setCalls == 0, 'plot outside the snapshot: not restored')

-- Another civilization gets no special handling.
settlers = Setup('CIVILIZATION_ENGLAND')
plots[33].feature = JUNGLE
AddSettler(settlers, 3, 2)
Fire('PlayerTurnStarted', 0)
plots[33].feature = -1
Fire('CityBuilt', 0, 1, 3, 3)
check(#setCalls == 0 and plots[33].feature == -1, 'other civilization: untouched')

-- A Builder chops the woods after the turn start: the snapshot is corrected, so a city founded there the same turn does not get the woods back.
settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
plots[33].feature = JUNGLE
AddSettler(settlers, 3, 2)
Fire('PlayerTurnStarted', 0)
plots[33].feature = -1
Fire('FeatureRemovedFromMap', 3, 3)          -- chop: no district or city on the plot
Fire('CityBuilt', 0, 1, 3, 3)
check(#setCalls == 0 and plots[33].feature == -1, 'chopped earlier in the turn: no restore')

-- The removal event of the placement itself (district already on the plot) keeps the snapshot.
settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
plots[44].feature = FOREST
AddSettler(settlers, 4, 4)
Fire('PlayerTurnStarted', 0)
plots[44].feature = -1
plots[44].district = 1
Fire('FeatureRemovedFromMap', 4, 4)
Fire('DistrictAddedToMap', 0, 7, 1, 4, 4, GameInfo.Districts['DISTRICT_CAMPUS'].Index, 0)
check(plots[44].feature == FOREST, 'removal event of a district placement: still restored')

-- Woods planted after the turn start enter the snapshot and are kept like the rest.
settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
AddSettler(settlers, 6, 6)
Fire('PlayerTurnStarted', 0)
plots[66].feature = FOREST
Fire('FeatureAddedToMap', 6, 6)
plots[66].feature = -1
Fire('CityBuilt', 0, 1, 6, 6)
check(plots[66].feature == FOREST, 'planted earlier in the turn: restored')

-- The snapshot rebuild at the turn start does not drop woods the feature events already know (planted by a Builder; the second turn-start event rebuilds the snapshot).
settlers = Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
AddSettler(settlers, 6, 6)
Fire('PlayerTurnStarted', 0)
plots[66].feature = FOREST
Fire('FeatureAddedToMap', 6, 6)
plots[88].feature = FOREST                   -- stale entry: woods gone later without a district or city on the plot
Fire('FeatureAddedToMap', 8, 8)
plots[88].feature = -1
Fire('PlayerTurnActivated', 0)               -- rebuild
plots[66].feature = -1
plots[66].district = 1
Fire('DistrictAddedToMap', 0, 7, 1, 6, 6, GameInfo.Districts['DISTRICT_CAMPUS'].Index, 0)
check(plots[66].feature == FOREST, 'rebuild keeps woods known from events: restored')
plots[88].district = 1
Fire('DistrictAddedToMap', 0, 8, 1, 8, 8, GameInfo.Districts['DISTRICT_CAMPUS'].Index, 0)
check(plots[88].feature == -1, 'rebuild drops entries whose woods are gone')

-- A loaded save has no turn start before the player acts: the snapshot taken when the script loads still restores the woods.
settlers = nil
Setup('CIVILIZATION_TSOD_SILVER_EMPIRE', function(list)
    plots[55].feature = FOREST
    local u = { x = 5, y = 5 }
    function u:GetType() return GameInfo.Units['UNIT_SETTLER'].Index end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
    table.insert(list, u)
end)
plots[55].feature = -1
plots[55].district = 1
Fire('DistrictAddedToMap', 0, 9, 1, 5, 5, GameInfo.Districts['DISTRICT_CAMPUS'].Index, 0)
check(plots[55].feature == FOREST, 'placement right after loading a save: restored')

-- Building an Ancient Fabricator triggers the Mass Production eureka once (not for other improvements, and not if already boosted or researched).
Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
local iFab = GameInfo.Improvements['IMPROVEMENT_TSOD_SILVER_LUMBER_MILL'].Index
local iFarm = GameInfo.Improvements['IMPROVEMENT_FARM'].Index
local iMass = GameInfo.Technologies['TECH_MASS_PRODUCTION'].Index
Fire('ImprovementAddedToMap', 2, 2, iFarm, 0)
check(#Players[0].techs.calls == 0, 'unrelated improvement does not boost Mass Production')
Fire('ImprovementAddedToMap', 2, 3, iFab, 0)
check(#Players[0].techs.calls == 1 and Players[0].techs.calls[1] == iMass, 'Ancient Fabricator triggers Mass Production boost')
Fire('ImprovementAddedToMap', 2, 4, iFab, 0)
check(#Players[0].techs.calls == 1, 'second Ancient Fabricator does not re-trigger Mass Production boost')

Setup('CIVILIZATION_TSOD_SILVER_EMPIRE')
iFab = GameInfo.Improvements['IMPROVEMENT_TSOD_SILVER_LUMBER_MILL'].Index
iMass = GameInfo.Technologies['TECH_MASS_PRODUCTION'].Index
Players[0].techs.has[iMass] = true
Fire('ImprovementAddedToMap', 2, 3, iFab, 0)
check(#Players[0].techs.calls == 0, 'already researched Mass Production is not boosted again')

io.write(string.format('featurekeep_tests: %d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
