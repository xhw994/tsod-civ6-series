-- Pure-Lua tests for src/Scripts/TsoDCE_Gorgon.lua. A stub world (hex map, players, cities, units, plot properties) stands in for the engine,
-- so this catches syntax errors, nil values and rule mistakes. It cannot tell whether a modifier reads a bit or whether the engine fires an event:
-- only the in-game Lua.log shows that.
-- Run from the repo root: luajit tests/gorgon_tests.lua   (or from the mod root: luajit tests/gorgon_tests.lua)

local ROOT = (arg and arg[0] and arg[0]:match('^(.*)[/\\]tests[/\\]')) or '.'
local SCRIPT = ROOT .. '/src/Scripts/TsoDCE_Gorgon.lua'
local failures, passes = 0, 0
local realPrint = print

local function check(bCond, sName)
    if bCond then
        passes = passes + 1
    else
        failures = failures + 1
        realPrint('FAIL: ' .. sName)
    end
end

local W   -- the current world

-- ---------------------------------------------------------------- info tables
local function InfoTable(aRows, sKey)
    local t = {}
    for i, row in ipairs(aRows) do
        row.Index = i - 1
        row.Hash = 1000 + i
        if sKey then t[row[sKey]] = row end
        t[row.Index] = row
    end
    return setmetatable(t, { __call = function()
        local i = 0
        return function()
            i = i + 1
            return aRows[i]
        end
    end })
end

local YIELD_NAMES = { 'FOOD', 'PRODUCTION', 'GOLD', 'SCIENCE', 'CULTURE', 'FAITH' }
local YIELD_INDEX = { FOOD = 0, PRODUCTION = 1, GOLD = 2, SCIENCE = 3, CULTURE = 4, FAITH = 5 }

local function MakeGameInfo(tOpts)
    local aReq = { { RequirementId = 'REQ_X', Name = 'PropertyName', Value = 'SOMETHING_ELSE' } }
    local function Carrier(sKey) aReq[#aReq + 1] = { RequirementId = 'REQ_' .. sKey, Name = 'PropertyName', Value = sKey } end
    if tOpts.carriers ~= 'none' then
        for _, sRes in ipairs({ 'IRON', 'COAL', 'HORSES' }) do Carrier('TSOD_CE_GORGON_STRAT_' .. sRes .. '_0') end
        for _, sRes in ipairs({ 'SILK', 'WINE' }) do Carrier('TSOD_CE_GORGON_LUX_' .. sRes) end
    end
    return {
        Units = InfoTable({
            { UnitType = 'UNIT_SETTLER', Domain = 'DOMAIN_LAND' },
            { UnitType = 'UNIT_WARRIOR', Domain = 'DOMAIN_LAND', Combat = 20 },
            { UnitType = 'UNIT_ARCHER', Domain = 'DOMAIN_LAND', Combat = 15, RangedCombat = 25 },
            { UnitType = 'UNIT_BUILDER', Domain = 'DOMAIN_LAND' },
            { UnitType = 'UNIT_FIGHTER', Domain = 'DOMAIN_AIR', Combat = 50 },
            { UnitType = 'UNIT_TSOD_GORGON_PLATFORM', Domain = 'DOMAIN_LAND' },
            { UnitType = 'UNIT_CATAPULT', Domain = 'DOMAIN_LAND', Combat = 25, Bombard = 40 },
            { UnitType = 'UNIT_BIPLANE', Domain = 'DOMAIN_AIR', Combat = 60 },
            { UnitType = 'UNIT_OBSERVATION_BALLOON', Domain = 'DOMAIN_LAND' },
            { UnitType = 'UNIT_DRONE', Domain = 'DOMAIN_LAND' },
        }, 'UnitType'),
        TypeTags = InfoTable({
            { Type = 'ABILITY_TSOD_CE_GORGON_MOD_COMBAT', Tag = 'CLASS_TSOD_GORGON_PLATFORM' },
            { Type = 'ABILITY_TSOD_CE_GORGON_AURA_M1', Tag = 'CLASS_MELEE' },
            { Type = 'ABILITY_TSOD_CE_GORGON_AURA_M1', Tag = 'CLASS_RANGED' },
            { Type = 'ABILITY_TSOD_CE_GORGON_AURA_M1_AIR', Tag = 'CLASS_AIRCRAFT' },
            { Type = 'ABILITY_TSOD_CE_GORGON_AURA_M2', Tag = 'CLASS_ALL_UNITS' },
            { Type = 'ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS', Tag = 'CLASS_SIEGE' },
            { Type = 'ABILITY_TSOD_CE_GORGON_AURA_RANGE', Tag = 'CLASS_FORWARD_OBSERVER' },
            { Type = 'UNIT_WARRIOR', Tag = 'CLASS_MELEE' },
            { Type = 'UNIT_ARCHER', Tag = 'CLASS_RANGED' },
            { Type = 'UNIT_FIGHTER', Tag = 'CLASS_AIRCRAFT' },
            { Type = 'UNIT_BIPLANE', Tag = 'CLASS_AIRCRAFT' },
            { Type = 'UNIT_CATAPULT', Tag = 'CLASS_SIEGE' },
            { Type = 'UNIT_CATAPULT', Tag = 'CLASS_FORWARD_OBSERVER' },
            { Type = 'UNIT_TSOD_GORGON_PLATFORM', Tag = 'CLASS_OBSERVATION' },
            { Type = 'UNIT_OBSERVATION_BALLOON', Tag = 'CLASS_OBSERVATION' },
            { Type = 'UNIT_DRONE', Tag = 'CLASS_OBSERVATION' },
            { Type = 'UNIT_SETTLER', Tag = 'CLASS_CIVILIAN' },
            { Type = 'UNIT_BUILDER', Tag = 'CLASS_CIVILIAN' },
            { Type = 'UNIT_TSOD_GORGON_PLATFORM', Tag = 'CLASS_TSOD_GORGON_PLATFORM' },
        }),
        Resources = InfoTable({
            { ResourceType = 'RESOURCE_IRON', ResourceClassType = 'RESOURCECLASS_STRATEGIC', PrereqTech = 'TECH_BRONZE_WORKING', Frequency = 10, SeaFrequency = 0 },
            { ResourceType = 'RESOURCE_COAL', ResourceClassType = 'RESOURCECLASS_STRATEGIC', PrereqTech = 'TECH_INDUSTRIALIZATION', Frequency = 10, SeaFrequency = 0 },
            { ResourceType = 'RESOURCE_HORSES', ResourceClassType = 'RESOURCECLASS_STRATEGIC', PrereqTech = 'TECH_ANIMAL_HUSBANDRY', Frequency = 11, SeaFrequency = 0 },
            { ResourceType = 'RESOURCE_SILK', ResourceClassType = 'RESOURCECLASS_LUXURY', Frequency = 3, SeaFrequency = 0 },
            { ResourceType = 'RESOURCE_WINE', ResourceClassType = 'RESOURCECLASS_LUXURY', Frequency = 2, SeaFrequency = 0 },
            { ResourceType = 'RESOURCE_INCENSE', ResourceClassType = 'RESOURCECLASS_LUXURY', Frequency = 2, SeaFrequency = 0 },
            { ResourceType = 'RESOURCE_JADE', ResourceClassType = 'RESOURCECLASS_LUXURY', Frequency = 0, SeaFrequency = 0 },
            { ResourceType = 'RESOURCE_WHEAT', ResourceClassType = 'RESOURCECLASS_BONUS', Frequency = 8, SeaFrequency = 0 },
        }, 'ResourceType'),
        Technologies = InfoTable({ { TechnologyType = 'TECH_BRONZE_WORKING' }, { TechnologyType = 'TECH_INDUSTRIALIZATION' }, { TechnologyType = 'TECH_ANIMAL_HUSBANDRY' } }, 'TechnologyType'),
        Improvements = InfoTable({ { ImprovementType = 'IMPROVEMENT_FARM' }, { ImprovementType = 'IMPROVEMENT_FORT' }, { ImprovementType = 'IMPROVEMENT_AIRSTRIP' } }, 'ImprovementType'),
        Routes = InfoTable({ { RouteType = 'ROUTE_ANCIENT_ROAD' }, { RouteType = 'ROUTE_RAILROAD' } }, 'RouteType'),
        UnitAbilities = InfoTable({
            { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_MOD_COMBAT' }, { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_MOD_SUPPORT' },
            { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_MOD_FARM' }, { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_DAWN_LINKED' },
            { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_AURA_M1' }, { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_AURA_M1_AIR' },
            { UnitAbilityType = 'ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS' }, { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_AURA_RANGE' },
        }, 'UnitAbilityType'),
        Yields = InfoTable({ { YieldType = 'YIELD_FOOD' }, { YieldType = 'YIELD_PRODUCTION' } }, 'YieldType'),
        CivilizationTraits = InfoTable({ { CivilizationType = 'CIVILIZATION_TSOD_CECIL_EMPIRE', TraitType = 'TRAIT_UNIT_TSOD_GORGON_PLATFORM' } }),
        LeaderTraits = InfoTable({}),
        RequirementArguments = (not tOpts.noRequirementTable) and InfoTable(aReq) or nil,
    }
end

-- ---------------------------------------------------------------- hex map (odd-r offset)
local MAP_W, MAP_H = 26, 26
local function ToCube(x, y) return x - (y - (y % 2)) / 2, y end
local function HexDistance(x1, y1, x2, y2)
    local q1, r1 = ToCube(x1, y1)
    local q2, r2 = ToCube(x2, y2)
    local dq, dr = q1 - q2, r1 - r2
    return math.max(math.abs(dq), math.abs(dr), math.abs(dq + dr))
end

local function PlotBits(pPlot, sPrefix, iBits)
    local iValue = 0
    for iBit = 0, iBits - 1 do
        if (pPlot.props[sPrefix .. iBit] or 0) >= 1 then iValue = iValue + 2 ^ iBit end
    end
    return iValue
end

local function BuildPlot(x, y)
    local p = { x = x, y = y, index = y * MAP_W + x, owner = -1, improvement = -1, pillaged = false, district = -1, wonder = -1, resource = -1,
        workers = 0, water = false, impassable = false, route = -1, props = {}, base = { 1, 0, 0, 0, 0, 0 }, yieldReads = 0 }
    function p:GetX() return self.x end
    function p:GetY() return self.y end
    function p:GetIndex() return self.index end
    function p:GetOwner() return self.owner end
    function p:IsCity() return self.cityObj ~= nil end
    function p:IsWater() return self.water end
    function p:IsImpassable() return self.impassable end
    function p:GetDistrictType() return self.district end
    function p:GetWonderType() return self.wonder end
    function p:GetImprovementType() return self.improvement end
    function p:IsImprovementPillaged() return self.pillaged end
    function p:GetWorkerCount() return self.workers end
    function p:GetResourceType() return self.resource end
    function p:GetRouteType() return self.route end
    function p:GetProperty(sKey) local v = self.props[sKey]; if v == nil then return end; return v end
    function p:SetProperty(sKey, vValue) self.props[sKey] = vValue; W.sets = W.sets + 1; W.setCount[sKey] = (W.setCount[sKey] or 0) + 1 end
    function p:GetYield(iYield)
        self.yieldReads = self.yieldReads + 1
        local iValue = self.base[iYield + 1]
        if W.yieldMode == 'include' then
            iValue = iValue + PlotBits(self, 'TSOD_CE_GORGON_PY_' .. YIELD_NAMES[iYield + 1] .. '_', 4)
        end
        return iValue
    end
    return p
end

-- ---------------------------------------------------------------- the official observer bonus, as measured in game
-- RECEIVE_RANGE_BONUS gives a siege unit +1 with an own observation unit on or beside its plot. The engine looks again when the siege unit
-- moves or when an observation unit appears or moves, never when one is removed: the bonus outlives a deleted observer.
local function HasTag(rec, sTag)
    local sType = GameInfo.Units[rec.type].UnitType
    for row in GameInfo.TypeTags() do
        if row.Type == sType and row.Tag == sTag then return true end
    end
    return false
end

-- The requirements the mod adds to the official RANGE_BONUS_REQUIREMENTS, read once from its SQL.
local tAddedRequirements
local function AddedRangeRequirements()
    if tAddedRequirements ~= nil then return tAddedRequirements end
    local hFile = assert(io.open(ROOT .. '/src/Core/TsoDCE_Units.sql', 'r'))
    local sSql = hFile:read('*a'):gsub('%-%-[^\n]*', '')
    hFile:close()
    local tList = {}
    for sReq in sSql:gmatch("%(%s*'RANGE_BONUS_REQUIREMENTS'%s*,%s*'([%w_]+)'%s*%)") do
        local sType, sInverse = sSql:match("%(%s*'" .. sReq .. "'%s*,%s*'(REQUIREMENT_[%w_]+)'%s*,%s*(%d)%s*%)")
        local sName, sValue = sSql:match("%(%s*'" .. sReq .. "'%s*,%s*'(%w+)'%s*,%s*'([%w_]+)'%s*%)")
        tList[#tList + 1] = { id = sReq, type = sType, inverse = sInverse == '1', name = sName, value = sValue }
    end
    tAddedRequirements = tList
    return tList
end

-- What a player requirement answers for a unit subject, as measured in game with a one-requirement range ability on a Cecil and a Brazilian gun.
local SUBJECT_ANSWER = {
    REQUIREMENT_PLAYER_HAS_CIVILIZATION_OR_LEADER_TRAIT = function() return false end, -- never met, even for the trait's holder
    REQUIREMENT_PLAYER_TYPE_MATCHES = function(tReq, sCiv) return tReq.name == 'CivilizationType' and tReq.value == sCiv end,
}

local function OfficialAllows(iPlayer)
    for _, tReq in ipairs(AddedRangeRequirements()) do
        local fAnswer = assert(SUBJECT_ANSWER[tReq.type], 'not measured in game: ' .. tostring(tReq.type) .. ' of ' .. tReq.id)
        if fAnswer(tReq, W.players[iPlayer].civ) == tReq.inverse then return false end
    end
    return true
end

local function EvaluateOfficial(rec)
    local bOn = false
    if HasTag(rec, 'CLASS_FORWARD_OBSERVER') and OfficialAllows(rec.owner) then
        for _, other in pairs(W.units) do
            if other.owner == rec.owner and other ~= rec and HasTag(other, 'CLASS_OBSERVATION')
                and HexDistance(rec.x, rec.y, other.x, other.y) <= 1 then
                bOn = true
            end
        end
    end
    rec.official = bOn
end

-- A unit appeared or moved: the engine evaluates it, and the siege units around the old and new plot of an observation unit.
local function EngineSaw(rec)
    if HasTag(rec, 'CLASS_OBSERVATION') then
        for _, other in pairs(W.units) do
            if other.owner == rec.owner and (HexDistance(other.x, other.y, rec.x, rec.y) <= 1
                or (rec.seenX ~= nil and HexDistance(other.x, other.y, rec.seenX, rec.seenY) <= 1)) then
                EvaluateOfficial(other)
            end
        end
    end
    EvaluateOfficial(rec)
    rec.seenX, rec.seenY = rec.x, rec.y
end

-- ---------------------------------------------------------------- the world
local function NewWorld(tOpts)
    tOpts = tOpts or {}
    W = { turn = 10, plots = {}, units = {}, nextUnit = 100, handlers = {}, log = {}, sets = 0, setCount = {}, yieldMode = tOpts.yieldMode or 'exclude',
        listCalls = {}, passes = {}, players = {}, finishFails = false }
    print = function(...)
        local t = {}
        for i = 1, select('#', ...) do t[#t + 1] = tostring((select(i, ...))) end
        W.log[#W.log + 1] = table.concat(t, ' ')
    end
    GameInfo = MakeGameInfo(tOpts)
    YieldTypes = YIELD_INDEX
    for y = 0, MAP_H - 1 do
        for x = 0, MAP_W - 1 do
            local p = BuildPlot(x, y)
            W.plots[p.index] = p
        end
    end
    Map = {
        GetPlot = function(x, y) if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return nil end return W.plots[y * MAP_W + x] end,
        GetPlotByIndex = function(i) return W.plots[i] end,
        GetPlotDistance = HexDistance,
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, r)
            local p = Map.GetPlot(x + dx, y + dy)
            if p ~= nil and HexDistance(x, y, p.x, p.y) <= r then return p end
            return nil
        end,
    }
    Game = { GetCurrentGameTurn = function() return W.turn end }
    local function EventTable(sName)
        return setmetatable({}, { __index = function(t, k)
            local e = { Add = function(f)
                local sFull = sName .. '.' .. k
                W.handlers[sFull] = W.handlers[sFull] or {}
                table.insert(W.handlers[sFull], f)
            end }
            rawset(t, k, e)
            return e
        end })
    end
    Events, GameEvents = EventTable('Events'), EventTable('GameEvents')
    ExposedMembers = {}
    Cities = {
        GetPlotPurchaseCity = function(p) return p.ownerCity end,
        GetCityInPlot = function(x, y) local p = Map.GetPlot(x, y); return p ~= nil and p.cityObj or nil end,
    }
    Units = { GetUnitsInPlot = function(p)
        local t = {}
        for _, u in pairs(W.units) do if u.x == p.x and u.y == p.y then t[#t + 1] = u.obj end end
        table.sort(t, function(a, b) return a:GetID() < b:GetID() end)
        return t
    end }
    UnitManager = { FinishMoves = function(u) if not W.finishFails then W.units[u:GetID()].moves = 0 end end }
    ImprovementBuilder = {
        CanHaveImprovement = function(p) return not p.water and p.improvement == -1 and not p.blockImprovement end,
        SetImprovementType = function(p, idx) p.improvement = idx end,
    }
    RouteBuilder = { SetRouteType = function(p, idx) p.route = idx end }
    PlayerManager = { GetWasEverAliveIDs = function() local t = {} for i = 0, 7 do t[#t + 1] = i end return t end }
    PlayerConfigurations = {}
    Players = {}
    return W
end

local function NewPlayer(iID, tOpts)
    tOpts = tOpts or {}
    local P = { id = iID, human = tOpts.human == true, major = tOpts.major ~= false, props = {}, cities = {}, techs = {}, resources = {}, war = {}, met = {}, noUnits = tOpts.noUnits }
    W.players[iID] = P
    P.civ = tOpts.cecil and 'CIVILIZATION_TSOD_CECIL_EMPIRE' or 'CIVILIZATION_OTHER'
    PlayerConfigurations[iID] = {
        GetCivilizationTypeName = function() return P.civ end,
        GetLeaderTypeName = function() return 'LEADER_OF_' .. P.civ end,
    }
    local pl = {}
    function pl:GetID() return iID end
    function pl:IsHuman() return P.human end
    function pl:IsAlive() return true end
    function pl:IsMajor() return P.major end
    function pl:GetTeam() return iID end
    function pl:GetProperty(sKey) local v = P.props[sKey]; if v == nil then return end; return v end
    function pl:SetProperty(sKey, vValue) P.props[sKey] = vValue end
    function pl:GetTechs() return { HasTech = function(_, i) return P.techs[i] == true end } end
    function pl:GetResources()
        return { HasResource = function(_, i) return (P.resources[i] or 0) > 0 end, GetResourceAmount = function(_, i) return P.resources[i] or 0 end }
    end
    function pl:GetDiplomacy()
        return { IsAtWarWith = function(_, i) return P.war[i] == true end, HasMet = function(_, i) return P.met[i] == true end }
    end
    function pl:GetCities()
        return {
            GetCapitalCity = function() W.passes[iID] = (W.passes[iID] or 0) + 1; return P.cities[1] end,
            Members = function() return ipairs(P.cities) end,
        }
    end
    function pl:GetUnits()
        if P.noUnits then return nil end
        W.listCalls[iID] = (W.listCalls[iID] or 0) + 1
        return {
            Members = function()
                local t = {}
                for _, u in pairs(W.units) do if u.owner == iID then t[#t + 1] = u.obj end end
                table.sort(t, function(a, b) return a:GetID() < b:GetID() end)
                return ipairs(t)
            end,
            FindID = function(_, id) local u = W.units[id]; if u ~= nil and u.owner == iID then return u.obj end end,
        }
    end
    Players[iID] = pl
    P.obj = pl
    return P
end

local function AddCity(P, iID, x, y, iRadius)
    local C = { id = iID, owner = P.id, x = x, y = y, plots = {}, base = { 0, 0, 0, 0, 0, 0 } }
    local c = {}
    function c:GetID() return iID end
    function c:GetOwner() return C.owner end
    function c:GetX() return x end
    function c:GetY() return y end
    function c:GetOwnedPlots() return C.plots end
    function c:GetYield(iYield)
        local iName = YIELD_NAMES[iYield + 1]
        local iTotal = C.base[iYield + 1]
        for _, p in ipairs(C.plots) do
            if p.cityObj ~= nil then
                iTotal = iTotal + p.base[iYield + 1] + PlotBits(p, 'TSOD_CE_GORGON_CC_' .. iName .. '_', 7)
            elseif p.workers > 0 then
                iTotal = iTotal + p.base[iYield + 1] + PlotBits(p, 'TSOD_CE_GORGON_PY_' .. iName .. '_', 4)
            end
        end
        return iTotal
    end
    C.obj = c
    for _, p in pairs(W.plots) do
        if HexDistance(x, y, p.x, p.y) <= iRadius and p.owner == -1 then
            p.owner, p.ownerCity = P.id, c
            table.insert(C.plots, p)
        end
    end
    table.sort(C.plots, function(a, b) return a.index < b.index end)
    W.plots[y * MAP_W + x].cityObj = c
    W.plots[y * MAP_W + x].owner = P.id
    W.plots[y * MAP_W + x].ownerCity = c
    table.insert(P.cities, c)
    return C
end

local function NewUnit(P, sType, x, y, tProps)
    local rec = { id = W.nextUnit, owner = P.id, type = GameInfo.Units[sType].Index, x = x, y = y, moves = 3, props = tProps or {}, abilities = {}, damage = 0, abilityCalls = 0 }
    W.nextUnit = W.nextUnit + 1
    local u = {}
    function u:GetID() return rec.id end
    function u:GetType() return rec.type end
    function u:GetX() return rec.x end
    function u:GetY() return rec.y end
    function u:GetOwner() return rec.owner end
    function u:GetMovesRemaining() return rec.moves end
    function u:ChangeMovesRemaining(d) rec.moves = math.max(0, rec.moves + d) end
    function u:GetProperty(sKey) local v = rec.props[sKey]; if v == nil then return end; return v end
    function u:SetProperty(sKey, vValue) rec.props[sKey] = vValue end
    function u:GetDamage() return rec.damage end
    function u:ChangeDamage(d) rec.damage = rec.damage + d end
    function u:GetAbility()
        return {
            GetAbilityCount = function(_, sAbility) return rec.abilities[sAbility] or 0 end,
            ChangeAbilityCount = function(_, sAbility, d)
                rec.abilities[sAbility] = (rec.abilities[sAbility] or 0) + d
                rec.abilityCalls = rec.abilityCalls + 1
            end,
        }
    end
    rec.obj = u
    W.units[rec.id] = rec
    EngineSaw(rec)
    return u, rec
end

local GORGON = 'UNIT_TSOD_GORGON_PLATFORM'
local function AddGorgon(P, x, y, iModule, tProps)
    local tAll = tProps or {}
    if iModule ~= nil then tAll['TSOD_CE_GORGON_MOD'] = iModule end
    return NewUnit(P, GORGON, x, y, tAll)
end

local function PlotAt(x, y) return Map.GetPlot(x, y) end

-- an improved plot: worked or not, with base yields (FOOD, PRODUCTION)
local function Farm(x, y, bWorked, iFood, iProd)
    local p = PlotAt(x, y)
    p.improvement = 0
    p.workers = bWorked and 1 or 0
    p.base = { iFood or 3, iProd or 1, 0, 0, 0, 0 }
    return p
end

local function Resource(x, y, sType)
    local p = PlotAt(x, y)
    p.resource = GameInfo.Resources[sType].Index
    return p
end

-- Standard scene: player 0 (human Cecil, capital A at 6,6 radius 3 and city B at 6,12 radius 2), AI major 1 (city C at 18,6 radius 1),
-- minor 2 (city D at 6,20 radius 1), an unused slot 5 whose GetUnits() is nil.
local function Scene(tOpts)
    NewWorld(tOpts)
    local P0 = NewPlayer(0, { human = true, cecil = true })
    local P1 = NewPlayer(1, { cecil = tOpts ~= nil and tOpts.cecilAI == true })
    local P2 = NewPlayer(2, { major = false })
    NewPlayer(5, { noUnits = true })
    local A = AddCity(P0, 1, 6, 6, 3)
    local B = tOpts ~= nil and tOpts.noB and nil or AddCity(P0, 2, 6, 12, 2)
    local C = AddCity(P1, 1, 18, 6, 1)
    local D = AddCity(P2, 1, 6, 20, 1)
    for _, idx in ipairs({ 'TECH_BRONZE_WORKING', 'TECH_INDUSTRIALIZATION', 'TECH_ANIMAL_HUSBANDRY' }) do
        P0.techs[GameInfo.Technologies[idx].Index] = true
        P1.techs[GameInfo.Technologies[idx].Index] = true
    end
    P0.met[1], P0.met[2] = true, true
    P1.met[0], P1.met[2] = true, true
    dofile(SCRIPT)
    return { P0 = P0, P1 = P1, P2 = P2, A = A, B = B, C = C, D = D, api = ExposedMembers.TsoDCE_Gorgon }
end

-- The engine raises Events.UnitAddedToMap for a unit that appears; GameEvents.UnitAddedToMap never fired in game.
local function Fire(sName, ...)
    if sName == 'Events.UnitAddedToMap' or sName == 'Events.UnitMoveComplete' or sName == 'Events.UnitTeleported' then
        local iPlayer, iUnit = ...
        local rec = W.units[iUnit]
        if rec ~= nil and rec.owner == iPlayer then EngineSaw(rec) end
    end
    for _, f in ipairs(W.handlers[sName] or {}) do f(...) end
end
local function Publish() Fire('Events.GameCoreEventPublishComplete') end
local function Refresh(S, iPlayer) return S.api.Refresh(iPlayer or 0) end

local function Bits(p, sPrefix, iBits) return PlotBits(p, sPrefix, iBits) end
local function PyOf(p, sYield) return Bits(p, 'TSOD_CE_GORGON_PY_' .. sYield .. '_', 4) end
local function CcOf(p, sYield) return Bits(p, 'TSOD_CE_GORGON_CC_' .. sYield .. '_', 7) end
local function GoldOf(p) return Bits(p, 'TSOD_CE_GORGON_GOLD_', 8) end
local function FavorOf(p) return Bits(p, 'TSOD_CE_GORGON_FAVOR_', 7) end
local function StratOf(p, sRes) return Bits(p, 'TSOD_CE_GORGON_STRAT_' .. sRes .. '_', 4) end
local function Center(C) return PlotAt(C.obj:GetX(), C.obj:GetY()) end
local function Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function LogHas(sPart)
    for _, sLine in ipairs(W.log) do if sLine:find(sPart, 1, true) then return true end end
    return false
end
local function Prop(u, sKey) return u:GetProperty('TSOD_CE_GORGON_' .. sKey) end
local function Resource_(sType) return GameInfo.Resources[sType].Index end

-- ================================================================ loading
do
    local S = Scene({})
    check(S.api ~= nil and ExposedMembers.TsoDCE_Gorgon == S.api, 'load: ExposedMembers.TsoDCE_Gorgon is published')
    check(#(W.handlers['GameEvents.TsoDCE_GorgonSwitch'] or {}) == 1 and #(W.handlers['GameEvents.TsoDCE_GorgonEngineer'] or {}) == 1
        and #(W.handlers['GameEvents.TsoDCE_GorgonBorders'] or {}) == 1, 'load: the three commands are registered once')
    check(#(W.handlers['GameEvents.PlayerTurnStarted'] or {}) == 1 and #(W.handlers['GameEvents.PlayerTurnStartComplete'] or {}) == 1 and #(W.handlers['Events.GameCoreEventPublishComplete'] or {}) == 1, 'load: turn start, turn start complete, and publish-complete hooks')
end

-- ================================================================ unused player slot, empty player
do
    local S = Scene({})
    local bOk = pcall(function()
        Fire('GameEvents.PlayerTurnStarted', 5)
        Fire('GameEvents.PlayerTurnStarted', 6)
        Fire('GameEvents.PlayerTurnStarted', 0)
        S.api.Refresh(5)
        S.api.Refresh(6)
        Fire('Events.PlayerDefeat', 5)
        Fire('Events.CityTransfered', 0, 1)
        Publish()
    end)
    check(bOk, 'unused slot: a player slot whose GetUnits() is nil (and a missing slot) cause no error')
    check(not LogHas('reconcile failed'), 'unused slot: no reconcile failure is logged')
    check(S.api.Refresh(0) == nil, 'no platform and no marks: nothing is written')
    check(W.sets == 0, 'no platform: no property is touched')
end

-- ================================================================ defaults and ability sync
do
    local S = Scene({})
    local u = AddGorgon(S.P0, 7, 6, nil)
    Refresh(S)
    check(Prop(u, 'MOD') == 1 and Prop(u, 'ENG_CHARGES') == 2, 'defaults: module 1 and 2 engineering charges are written on first sight')
    local rec = W.units[u:GetID()]
    check(rec.abilities.ABILITY_TSOD_CE_GORGON_MOD_COMBAT == 1 and (rec.abilities.ABILITY_TSOD_CE_GORGON_MOD_SUPPORT or 0) == 0
        and (rec.abilities.ABILITY_TSOD_CE_GORGON_MOD_FARM or 0) == 0, 'defaults: only the combat ability is on')
    check((rec.abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED or 0) == 0, 'defaults: the DAWN ability is off')
    check(S.P0.props['TSOD_CE_GORGON_ACTIVE_COUNT'] == 1, 'defaults: ACTIVE_COUNT is 1')
    local iSets = W.sets
    Refresh(S)
    Refresh(S)
    check(W.sets == iSets, 'idempotence: a repeated pass writes no property')
    local u2 = AddGorgon(S.P0, 8, 6, 2)
    Fire('Events.UnitAddedToMap', 0, u2:GetID())
    Publish()
    check(W.units[u2:GetID()].abilities.ABILITY_TSOD_CE_GORGON_MOD_SUPPORT == 1 and S.P0.props['TSOD_CE_GORGON_ACTIVE_COUNT'] == 2,
        'new platform: abilities follow its module and ACTIVE_COUNT counts it after the publish-complete flush')
end

-- ================================================================ throttle
do
    local S = Scene({})
    local u = AddGorgon(S.P0, 7, 6, 3)
    Refresh(S)
    local iBefore = W.passes[0]
    for i = 1, 5 do Fire('Events.UnitMoveComplete', 0, u:GetID(), 7, 6) end
    check(W.passes[0] == iBefore, 'throttle: moves alone run no pass')
    Publish()
    check(W.passes[0] == iBefore + 1, 'throttle: five moves cause exactly one pass at publish-complete')
    Publish()
    check(W.passes[0] == iBefore + 1, 'throttle: nothing dirty, nothing run')
    local w = NewUnit(S.P0, 'UNIT_WARRIOR', 9, 9)
    Fire('Events.UnitMoveComplete', 0, w:GetID(), 9, 9)
    Publish()
    check(W.passes[0] == iBefore + 1, 'throttle: a move by another kind of unit runs no pass')
    local g1 = AddGorgon(S.P1, 17, 6, 1)
    Fire('Events.UnitMoveComplete', 1, g1:GetID(), 17, 6)
    Publish()
    check(W.passes[1] == nil, 'throttle: a platform no add event has announced is ignored on move')
    Fire('Events.UnitAddedToMap', 1, g1:GetID())
    Publish()
    check(W.passes[1] == 1, 'throttle: the add event registers it and one pass runs')
end

-- ================================================================ farming: snapshot formula
for _, sMode in ipairs({ 'exclude', 'include' }) do
    local S = Scene({ yieldMode = sMode })
    local u = AddGorgon(S.P0, 7, 6, 3)
    local p1 = Farm(8, 6, true, 3, 1)      -- worked
    local p2 = Farm(7, 7, true, 2, 0)      -- worked
    local before = { S.A.obj:GetYield(0), S.A.obj:GetYield(1) }
    Refresh(S)
    local after1 = { S.A.obj:GetYield(0), S.A.obj:GetYield(1) }
    check(PyOf(p1, 'FOOD') == 2 and PyOf(p1, 'PRODUCTION') == 1 and PyOf(p2, 'FOOD') == 1 and PyOf(p2, 'PRODUCTION') == 0,
        sMode .. ': +50% rounds half up (3 -> 2, 1 -> 1, 2 -> 1, 0 -> 0)')
    check(after1[1] - before[1] == S.api.CityLedger(S.A.obj, 'FOOD') and after1[2] - before[2] == S.api.CityLedger(S.A.obj, 'PRODUCTION'),
        sMode .. ': the city yield grows by exactly the ledger value')
    local iReads = p1.yieldReads + p2.yieldReads
    for i = 1, 4 do
        Refresh(S)
        Fire('GameEvents.PlayerTurnStarted', 0)
    end
    local after2 = { S.A.obj:GetYield(0), S.A.obj:GetYield(1) }
    check(PyOf(p1, 'FOOD') == 2 and PyOf(p1, 'PRODUCTION') == 1 and PyOf(p2, 'FOOD') == 1, sMode .. ': five more passes do not snowball the bits')
    check(after2[1] == after1[1] and after2[2] == after1[2], sMode .. ': the city yield stays put over repeated passes')
    check(p1.yieldReads + p2.yieldReads == iReads, sMode .. ': once bits are written the base is not read from the plot again')
    check(p1.props.TSOD_CE_GORGON_BASE_FOOD == 3 and p2.props.TSOD_CE_GORGON_BASE_FOOD == 2, sMode .. ': the snapshot is stored as the base')
end
do
    -- both simulations end on identical bits
    local tResult = {}
    for _, sMode in ipairs({ 'exclude', 'include' }) do
        local S = Scene({ yieldMode = sMode })
        AddGorgon(S.P0, 7, 6, 3)
        Farm(8, 6, true, 5, 2); Farm(7, 7, true, 3, 1); Farm(6, 6, true, 1, 1)
        for i = 1, 3 do Refresh(S) end
        local t = {}
        for _, idx in ipairs({ 8 + 6 * MAP_W, 7 + 7 * MAP_W, 6 + 6 * MAP_W }) do
            t[#t + 1] = PyOf(W.plots[idx], 'FOOD') .. '/' .. PyOf(W.plots[idx], 'PRODUCTION')
        end
        tResult[sMode] = table.concat(t, ',')
    end
    check(tResult.exclude == tResult.include and tResult.exclude == '3/1,2/1,0/0', 'GetYield with and without the bits gives the same bits (' .. tostring(tResult.exclude) .. ' / ' .. tostring(tResult.include) .. ')')
end

-- ================================================================ farming: invalidation
do
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 3)
    local p = Farm(8, 6, true, 3, 1)
    Refresh(S)
    check(PyOf(p, 'FOOD') == 2, 'invalidate: start bonus 2 on base 3')
    p.base[1] = 5
    Refresh(S)
    check(PyOf(p, 'FOOD') == 2, 'invalidate: without an event the stored base is reused')
    Fire('Events.ImprovementChanged', 8, 6, 0, 0, -1, false, true)
    Publish()
    check(PyOf(p, 'FOOD') == 3 and p.props.TSOD_CE_GORGON_BASE_FOOD == 5, 'invalidate: an improvement event clears the bits and snapshots the new base (5 -> 3)')
    p.base[1] = 7
    Fire('Events.ResearchCompleted', 0, 1)
    Publish()
    check(PyOf(p, 'FOOD') == 4, 'invalidate: a research event re-snapshots every worked plot (7 -> 4)')
    p.base[1] = 9
    Fire('Events.ImprovementChanged', 9, 9, 0, 0, -1, false, true)
    Publish()
    check(PyOf(p, 'FOOD') == 4, 'invalidate: an event on another plot leaves this plot alone')
    p.workers = 0
    Refresh(S)
    check(PyOf(p, 'FOOD') == 0 and p.props.TSOD_CE_GORGON_BASE_FOOD == 0, 'invalidate: a plot that stops being worked loses its bits and its base')
end

-- ================================================================ classification: worked, unworked, nothing
do
    local S = Scene({})
    S.P0.props.TSOD_CE_GORGON_DAWN = 1                 -- radius 2 and 100%: nineteen plots to place the cases on
    AddGorgon(S.P0, 7, 6, 3)
    local worked = Farm(8, 6, true, 3, 1)
    local idle = Farm(7, 7, false, 3, 1)
    local city = Farm(6, 6, true, 3, 1)                -- the centre of city A: never a farm plot
    local pil = Farm(7, 5, true, 3, 1); pil.pillaged = true
    local unimproved = PlotAt(6, 5); unimproved.workers = 1
    local dist = Farm(6, 7, true, 3, 1); dist.district = 3
    local wond = Farm(8, 5, true, 3, 1); wond.wonder = 4
    local foreign = Farm(8, 7, true, 3, 1); foreign.owner = 1
    Refresh(S)
    local br = S.api.GetBreakdown(0)
    check(br.py == 1 and PyOf(worked, 'FOOD') == 2, 'classify: only the improved, worked, intact, own, plain plot is +50% (py=' .. tostring(br.py) .. ')')
    check(br.cc == 1, 'classify: only the improved, unworked plot is credited to a city (cc=' .. tostring(br.cc) .. ')')
    check(PyOf(city, 'FOOD') == 0 and PyOf(unimproved, 'FOOD') == 0 and PyOf(pil, 'FOOD') == 0 and PyOf(dist, 'FOOD') == 0
        and PyOf(wond, 'FOOD') == 0 and PyOf(foreign, 'FOOD') == 0 and PyOf(idle, 'FOOD') == 0,
        'classify: city centre, unimproved, pillaged, district, wonder, foreign and unworked plots hold no +50% bits')
    check(CcOf(Center(S.A), 'FOOD') == 3 and CcOf(Center(S.A), 'PRODUCTION') == 1, 'classify: the unworked plot (3 food, 1 prod) is credited in full at dawn (3, 1)')
    check(Bits(Center(S.A), 'TSOD_CE_GORGON_PY_FOOD_', 4) == 0, 'classify: the city centre carries no +50% bits')
end

-- ================================================================ farm credit: rates, target city, fallback
do
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 3)
    Farm(8, 6, false, 3, 1); Farm(7, 7, false, 3, 1)
    Refresh(S)
    check(CcOf(Center(S.A), 'FOOD') == 5 and CcOf(Center(S.A), 'PRODUCTION') == 2, 'credit: 6 food and 2 production at 75% round to 5 and 2')
    check(S.api.GetBreakdown(0).cc == 2, 'credit: both unworked plots are counted')
    check(S.api.CityLedger(S.A.obj, 'FOOD') == 5, 'credit: the ledger reads the city centre bits')
    local before = S.A.obj:GetYield(0)
    check(before - 0 >= 5, 'credit: the city yield includes the credit')
    -- a plot with no purchase city goes to the nearest own city
    local S2 = Scene({})
    AddGorgon(S2.P0, 7, 6, 3)
    local o = Farm(8, 6, false, 4, 0)
    o.ownerCity = nil
    Refresh(S2)
    check(CcOf(Center(S2.A), 'FOOD') == 3, 'credit: a plot with no purchase city is credited to the nearest city (4 food -> 3)')
    -- a plot owned by city B goes to B
    local S3 = Scene({})
    local pB = Farm(6, 10, false, 4, 0)
    check(pB.ownerCity == S3.B.obj, 'credit setup: plot belongs to city B')
    AddGorgon(S3.P0, 6, 9, 3)
    Refresh(S3)
    check(CcOf(Center(S3.B), 'FOOD') == 3 and CcOf(Center(S3.A), 'FOOD') == 0, 'credit: the credit lands in the owning city, not in the capital')
end

-- ================================================================ overlap de-duplication
do
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 3)
    AddGorgon(S.P0, 8, 6, 3)
    local shared = Farm(7, 5, true, 4, 2)          -- within 1 of both (7,6) and (8,6)
    local shared2 = Farm(7, 7, false, 4, 0)
    local only1 = Farm(6, 5, false, 4, 0)
    Refresh(S)
    check(PyOf(shared, 'FOOD') == 2 and PyOf(shared, 'PRODUCTION') == 1, 'overlap: a plot covered by two platforms gets the bonus once')
    local br = S.api.GetBreakdown(0)
    check(br.py == 1 and br.cc == 2, 'overlap: every plot is counted once (py=' .. tostring(br.py) .. ', cc=' .. tostring(br.cc) .. ')')
    check(CcOf(Center(S.A), 'FOOD') == 6, 'overlap: the credit is the union of the two platforms, 8 food at 75% (' .. tostring(CcOf(Center(S.A), 'FOOD')) .. ')')
    local S2 = Scene({})
    AddGorgon(S2.P0, 7, 6, 3)
    Farm(7, 5, true, 4, 2); Farm(7, 7, false, 4, 0); Farm(6, 5, false, 4, 0)
    Refresh(S2)
    check(CcOf(Center(S2.A), 'FOOD') == CcOf(Center(S.A), 'FOOD') and PyOf(PlotAt(7, 5), 'FOOD') == PyOf(shared, 'FOOD'), 'overlap: a second platform over the same plots changes nothing')
end
do
    local S = Scene({})
    local g1 = AddGorgon(S.P0, 7, 6, 1)
    local g2 = AddGorgon(S.P0, 8, 6, 1)
    Refresh(S)
    local iUnion = 0
    for _, p in pairs(W.plots) do
        if (p.props.TSOD_CE_GORGON_AURA_M1 or 0) == 1 then iUnion = iUnion + 1 end
        check((p.props.TSOD_CE_GORGON_AURA_M2 or 0) == 0, 'aura: module 1 never writes AURA_M2 (plot ' .. p.index .. ')')
    end
    local tWant = {}
    for _, g in ipairs({ { 7, 6 }, { 8, 6 } }) do
        for _, p in pairs(W.plots) do if HexDistance(g[1], g[2], p.x, p.y) <= 2 then tWant[p.index] = true end end
    end
    check(iUnion == Count(tWant), 'aura: AURA_M1 is set on exactly the union of the two radius-2 discs (' .. iUnion .. ' vs ' .. Count(tWant) .. ')')
    check(PlotAt(7, 6).props.TSOD_CE_GORGON_AURA_M1 == 1 and PlotAt(8, 6).props.TSOD_CE_GORGON_AURA_M1 == 1, 'aura: the platforms\' own plots are marked')
    check(W.setCount.TSOD_CE_GORGON_AURA_M1 == Count(tWant), 'aura: each plot is written once however many platforms cover it (' .. tostring(W.setCount.TSOD_CE_GORGON_AURA_M1) .. ')')
    -- one platform leaves: its exclusive plots clear, the shared plots stay
    W.units[g2:GetID()].x, W.units[g2:GetID()].y = 16, 6
    Refresh(S)
    check(PlotAt(9, 6).props.TSOD_CE_GORGON_AURA_M1 == 1 and PlotAt(10, 6).props.TSOD_CE_GORGON_AURA_M1 == 0, 'aura: a plot still covered by the other platform stays marked, an uncovered one is cleared')
    check(PlotAt(16, 6).props.TSOD_CE_GORGON_AURA_M1 == 1, 'aura: the moved platform marks its new disc')
    W.units[g2:GetID()].x, W.units[g2:GetID()].y = 7, 7
    g2:SetProperty('TSOD_CE_GORGON_MOD', 2)
    Refresh(S)
    check(PlotAt(7, 7).props.TSOD_CE_GORGON_AURA_M2 == 1 and PlotAt(16, 6).props.TSOD_CE_GORGON_AURA_M1 == 0, 'aura: module 2 writes AURA_M2 and the old disc is cleared')
    check(S.P0.props.TSOD_CE_GORGON_MARKS ~= nil and S.P0.props.TSOD_CE_GORGON_MARKS ~= '', 'aura: MARKS lists the marked plots')
    -- the module auras reach two plots, and Project 115 does not widen them
    for _, iDawn in ipairs({ 0, 1 }) do
        S.P0.props.TSOD_CE_GORGON_DAWN = iDawn
        Refresh(S)
        check(PlotAt(9, 6).props.TSOD_CE_GORGON_AURA_M1 == 1 and (PlotAt(10, 6).props.TSOD_CE_GORGON_AURA_M1 or 0) == 0,
            'aura: module 1 reaches two plots and not three (DAWN ' .. iDawn .. ')')
    end
end
do
    -- module 2: the heal, heal-after-action and defense modifiers all read AURA_M2, so the mark is their reach
    local S = Scene({})
    local g1 = AddGorgon(S.P0, 7, 6, 2)
    local g2 = AddGorgon(S.P0, 8, 6, 2)
    for _, iDawn in ipairs({ 0, 1 }) do
        S.P0.props.TSOD_CE_GORGON_DAWN = iDawn
        Refresh(S)
        check(PlotAt(5, 6).props.TSOD_CE_GORGON_AURA_M2 == 1 and PlotAt(10, 6).props.TSOD_CE_GORGON_AURA_M2 == 1,
            'aura M2: two plots from either platform is marked (DAWN ' .. iDawn .. ')')
        check((PlotAt(4, 6).props.TSOD_CE_GORGON_AURA_M2 or 0) == 0 and (PlotAt(11, 6).props.TSOD_CE_GORGON_AURA_M2 or 0) == 0,
            'aura M2: three plots away is not (DAWN ' .. iDawn .. ')')
        check(PlotAt(7, 5).props.TSOD_CE_GORGON_AURA_M2 == 1, 'aura M2: a plot under both platforms holds 1, so the heal is granted once')
    end
    W.units[g1:GetID()] = nil
    W.units[g2:GetID()] = nil
    Refresh(S)
    check(PlotAt(7, 5).props.TSOD_CE_GORGON_AURA_M2 == 0, 'aura M2: no platform left, no mark')
end

-- ================================================================ switching
do
    local S = Scene({})
    local u = AddGorgon(S.P0, 7, 6, 1)            -- (7,6) is inside city A's territory
    Refresh(S)
    local id = u:GetID()
    local bOk, sWhy = S.api.TrySwitch(0, id, 3)
    check(bOk == true and Prop(u, 'MOD') == 3, 'switch: own land, moves left, module 3 accepted')
    check(u:GetMovesRemaining() == 0, 'switch: the remaining moves are spent')
    check(Prop(u, 'COOLDOWN_UNTIL') == nil, 'switch: own land sets no cooldown')
    local rec = W.units[id]
    check(rec.abilities.ABILITY_TSOD_CE_GORGON_MOD_FARM == 1 and rec.abilities.ABILITY_TSOD_CE_GORGON_MOD_COMBAT == 0, 'switch: the abilities follow the module')
    bOk, sWhy = S.api.TrySwitch(0, id, 1)
    check(bOk == false and sWhy == 'moves', 'switch: no moves left refuses (' .. tostring(sWhy) .. ')')
    rec.moves = 2
    bOk, sWhy = S.api.TrySwitch(0, id, 3)
    check(bOk == false and sWhy == 'same', 'switch: the current module is refused')
    bOk, sWhy = S.api.TrySwitch(0, id, 4)
    check(bOk == false and sWhy == 'module', 'switch: an unknown module is refused')
    bOk = S.api.TrySwitch(0, id, 2)
    check(bOk == true and Prop(u, 'MOD') == 2, 'switch: own land allows a second switch the same turn once moves are back')

    -- outside own land: 3 turns of cooldown
    rec.x, rec.y, rec.moves = 12, 6, 3
    rec.props.TSOD_CE_GORGON_COOLDOWN_UNTIL = nil
    bOk = S.api.TrySwitch(0, id, 1)
    check(bOk == true and Prop(u, 'COOLDOWN_UNTIL') == W.turn + 3, 'cooldown: a switch outside own land sets COOLDOWN_UNTIL = turn + 3')
    rec.moves = 3
    bOk, sWhy = S.api.TrySwitch(0, id, 2)
    check(bOk == false and sWhy == 'cooldown', 'cooldown: refused while it runs (' .. tostring(sWhy) .. ')')
    W.turn = W.turn + 2
    bOk, sWhy = S.api.TrySwitch(0, id, 2)
    check(bOk == false and sWhy == 'cooldown', 'cooldown: still refused two turns later')
    W.turn = W.turn + 1
    bOk = S.api.TrySwitch(0, id, 2)
    check(bOk == true and Prop(u, 'COOLDOWN_UNTIL') == W.turn + 3, 'cooldown: allowed on the third turn and the next cooldown starts')
    rec.x, rec.y, rec.moves = 7, 6, 3
    bOk = S.api.TrySwitch(0, id, 3)
    check(bOk == true, 'cooldown: own land ignores a running cooldown')

    -- the command path
    rec.moves = 3
    Fire('GameEvents.TsoDCE_GorgonSwitch', 0, { UnitID = id, Module = 1 })
    check(Prop(u, 'MOD') == 1, 'command: TsoDCE_GorgonSwitch switches')
    rec.moves = 3
    Fire('GameEvents.TsoDCE_GorgonSwitch', 1, { UnitID = id, Module = 2 })
    check(Prop(u, 'MOD') == 1, 'command: another player cannot switch the platform')
    Fire('GameEvents.TsoDCE_GorgonSwitch', 0, { UnitID = 99999, Module = 2 })
    Fire('GameEvents.TsoDCE_GorgonSwitch', 0, nil)
    Fire('GameEvents.TsoDCE_GorgonSwitch', 0, { UnitID = 'x', Module = 2 })
    check(Prop(u, 'MOD') == 1, 'command: bad parameters change nothing and raise nothing')
    local w = NewUnit(S.P0, 'UNIT_WARRIOR', 7, 7)
    Fire('GameEvents.TsoDCE_GorgonSwitch', 0, { UnitID = w:GetID(), Module = 2 })
    check(w:GetProperty('TSOD_CE_GORGON_MOD') == nil, 'command: a unit that is not a platform is refused')
    -- FinishMoves failing falls back on ChangeMovesRemaining
    W.finishFails = true
    rec.moves = 3
    S.api.TrySwitch(0, id, 3)
    check(u:GetMovesRemaining() == 0, 'switch: the moves are spent even when FinishMoves does nothing')
end

-- ================================================================ engineering
do
    local S = Scene({})
    local u = AddGorgon(S.P0, 7, 6, 2)
    local id = u:GetID()
    Refresh(S)
    local function Eng(x, y, sKind) Fire('GameEvents.TsoDCE_GorgonEngineer', 0, { UnitID = id, X = x, Y = y, Kind = sKind }) end
    check(Prop(u, 'ENG_CHARGES') == 2, 'engineer: two charges to start')
    Eng(8, 6, 'FORT')
    check(PlotAt(8, 6).improvement == GameInfo.Improvements['IMPROVEMENT_FORT'].Index and Prop(u, 'ENG_CHARGES') == 1, 'engineer: a fort is built on a neighbouring plot and costs a charge')
    Eng(7, 6, 'railroad')
    check(PlotAt(7, 6).route == GameInfo.Routes['ROUTE_RAILROAD'].Index and Prop(u, 'ENG_CHARGES') == 0, 'engineer: a railroad on the own plot (kind is case-insensitive) costs the last charge')
    Eng(7, 7, 'AIRSTRIP')
    check(PlotAt(7, 7).improvement == -1 and Prop(u, 'ENG_CHARGES') == 0, 'engineer: no charges, no build')
    -- switching modules never refills the charges
    W.units[id].moves = 3
    S.api.TrySwitch(0, id, 1)
    W.units[id].moves = 3
    S.api.TrySwitch(0, id, 2)
    check(Prop(u, 'ENG_CHARGES') == 0, 'engineer: switching away and back does not refill the charges')
    Refresh(S)
    check(Prop(u, 'ENG_CHARGES') == 0, 'engineer: a later pass does not refill them either')

    local S2 = Scene({})
    local u2 = AddGorgon(S2.P0, 7, 6, 2)
    local id2 = u2:GetID()
    Refresh(S2)
    local function Eng2(x, y, sKind) Fire('GameEvents.TsoDCE_GorgonEngineer', 0, { UnitID = id2, X = x, Y = y, Kind = sKind }) end
    Eng2(9, 6, 'FORT')
    check(Prop(u2, 'ENG_CHARGES') == 2 and PlotAt(9, 6).improvement == -1, 'engineer: out of range (2 plots away) is refused and keeps the charge')
    Eng2(8, 6, 'BRIDGE')
    check(Prop(u2, 'ENG_CHARGES') == 2, 'engineer: an unknown kind is refused')
    PlotAt(8, 6).blockImprovement = true
    Eng2(8, 6, 'FORT')
    check(Prop(u2, 'ENG_CHARGES') == 2 and PlotAt(8, 6).improvement == -1, 'engineer: the engine refusing the improvement keeps the charge')
    local pForeign = PlotAt(8, 7); pForeign.owner = 1
    Eng2(8, 7, 'AIRSTRIP')
    check(Prop(u2, 'ENG_CHARGES') == 2 and pForeign.improvement == -1, 'engineer: foreign land is refused')
    RouteBuilder.SetRouteType = function() error('no route builder') end
    Eng2(7, 7, 'RAILROAD')
    check(Prop(u2, 'ENG_CHARGES') == 2 and PlotAt(7, 7).route == -1, 'engineer: a failing route call keeps the charge')
    u2:SetProperty('TSOD_CE_GORGON_MOD', 1)
    Eng2(8, 6 - 1, 'FORT')
    check(Prop(u2, 'ENG_CHARGES') == 2, 'engineer: only the support module builds')
    u2:SetProperty('TSOD_CE_GORGON_MOD', 2)
    Eng2(7, 5, 'IMPROVEMENT_AIRSTRIP')
    check(Prop(u2, 'ENG_CHARGES') == 1 and PlotAt(7, 5).improvement == GameInfo.Improvements['IMPROVEMENT_AIRSTRIP'].Index, 'engineer: the full improvement name is accepted too')
    Fire('GameEvents.TsoDCE_GorgonEngineer', 1, { UnitID = id2, X = 7, Y = 6, Kind = 'FORT' })
    check(Prop(u2, 'ENG_CHARGES') == 1, 'engineer: another player cannot use the platform')
end

-- ================================================================ air-lifted resources
do
    local S = Scene({})
    S.P0.props.TSOD_CE_GORGON_DAWN = 1                                -- radius 2: nineteen plots to place the cases on
    local u = AddGorgon(S.P0, 7, 6, 3)
    local id = u:GetID()
    local iron = Resource(8, 6, 'RESOURCE_IRON')                     -- own plot, no improvement
    local coalA = Resource(7, 7, 'RESOURCE_COAL')
    local coalB = Resource(6, 5, 'RESOURCE_COAL')
    local coalImp = Resource(7, 5, 'RESOURCE_COAL'); coalImp.improvement = 0   -- own plot with a mine: left to the city
    local horses = Resource(6, 7, 'RESOURCE_HORSES')
    local silk = Resource(9, 6, 'RESOURCE_SILK')
    local wine = Resource(5, 6, 'RESOURCE_WINE')
    local incense = Resource(8, 7, 'RESOURCE_INCENSE')               -- no carrier rows: skipped
    local wheat = Resource(7, 6, 'RESOURCE_WHEAT')                   -- a bonus resource: not air-lifted
    S.P0.resources[Resource_('RESOURCE_WINE')] = 1                   -- the empire already owns wine
    Refresh(S)
    local cap = Center(S.A)
    check(StratOf(cap, 'IRON') == 2 and StratOf(cap, 'COAL') == 4 and StratOf(cap, 'HORSES') == 2, 'resources: 2 per turn per extractable plot (iron ' .. StratOf(cap, 'IRON') .. ', coal ' .. StratOf(cap, 'COAL') .. ', horses ' .. StratOf(cap, 'HORSES') .. ')')
    check(cap.props.TSOD_CE_GORGON_LUX_SILK == 1, 'resources: an unowned luxury opens its import switch')
    check((cap.props.TSOD_CE_GORGON_LUX_WINE or 0) == 0 and GoldOf(cap) == 6, 'resources: an owned luxury folds into 6 gold on the nearest city instead')
    check(W.setCount['TSOD_CE_GORGON_LUX_INCENSE'] == nil and W.setCount['TSOD_CE_GORGON_STRAT_INCENSE_0'] == nil, 'resources: a luxury without carrier rows is skipped')
    check(coalImp.props.TSOD_CE_GORGON_STRAT_COAL_0 == nil, 'resources: the carriers sit on the capital centre only')
    local br = S.api.GetBreakdown(0)
    check(br.strat.IRON == 2 and br.lux.SILK == 1 and br.fold.WINE == 6, 'resources: the breakdown lists them')

    -- unknown tech: no strategic extraction
    S.P0.techs[GameInfo.Technologies['TECH_BRONZE_WORKING'].Index] = nil
    Refresh(S)
    check(StratOf(cap, 'IRON') == 0 and StratOf(cap, 'COAL') == 4, 'resources: a strategic resource whose tech is unknown is not extracted')
    S.P0.techs[GameInfo.Technologies['TECH_BRONZE_WORKING'].Index] = true

    -- enemy land: only at war
    horses.owner = 1
    Refresh(S)
    check(StratOf(cap, 'HORSES') == 0, 'resources: a plot owned by a civilization at peace is left alone')
    S.P0.war[1] = true
    Refresh(S)
    check(StratOf(cap, 'HORSES') == 2, 'resources: a plot owned by an enemy at war can be air-lifted')
    S.P0.war[1] = false
    horses.owner = -1
    Refresh(S)
    check(StratOf(cap, 'HORSES') == 2, 'resources: a neutral plot can be air-lifted')

    -- the owned luxury is lost: import instead of gold
    S.P0.resources[Resource_('RESOURCE_WINE')] = 0
    Refresh(S)
    check(cap.props.TSOD_CE_GORGON_LUX_WINE == 1 and GoldOf(cap) == 0, 'resources: when the owned luxury goes away the platform imports it')

    -- leaving: everything returns to zero
    W.units[id].x, W.units[id].y = 14, 12
    Refresh(S)
    check(StratOf(cap, 'IRON') == 0 and StratOf(cap, 'COAL') == 0 and (cap.props.TSOD_CE_GORGON_LUX_SILK or 0) == 0
        and (cap.props.TSOD_CE_GORGON_LUX_WINE or 0) == 0 and GoldOf(cap) == 0, 'resources: leaving the plots clears every carrier')
    W.units[id].x, W.units[id].y = 7, 6
    Refresh(S)
    check(StratOf(cap, 'COAL') == 4, 'resources: back on the plots the carriers return')
    S.api.TrySwitch(0, id, 1)
    check(StratOf(cap, 'COAL') == 0 and (cap.props.TSOD_CE_GORGON_LUX_SILK or 0) == 0, 'resources: switching to another module clears the carriers at once')
    -- a platform that is gone
    W.units[id] = nil
    Refresh(S)
    check(StratOf(cap, 'COAL') == 0 and S.P0.props.TSOD_CE_GORGON_MARKS == '' and S.P0.props.TSOD_CE_GORGON_ACTIVE_COUNT == 0, 'resources: a lost platform leaves nothing behind')
    check(S.api.GetBreakdown(0) ~= nil, 'resources: the pass that cleaned up still reports')
end
do
    -- without dawn the reach is one plot
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 3)
    Resource(8, 6, 'RESOURCE_IRON')      -- one plot away
    Resource(9, 6, 'RESOURCE_COAL')      -- two plots away
    Refresh(S)
    check(StratOf(Center(S.A), 'IRON') == 2 and StratOf(Center(S.A), 'COAL') == 0, 'resources: the default reach is one plot')
end

-- ================================================================ no requirement table, no carriers
do
    local S = Scene({ noRequirementTable = true })
    AddGorgon(S.P0, 7, 6, 3)
    Resource(8, 6, 'RESOURCE_INCENSE')
    Refresh(S)
    check(not LogHas('reconcile failed'), 'carriers: no failure without the requirement table')
    check(S.api.GetBreakdown(0).lux.INCENSE == 1, 'carriers: with the table unreadable every luxury is assumed to have a carrier')
end

-- ================================================================ truncation
do
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 3)
    local p = Farm(8, 6, true, 40, 0)
    local idle = Farm(7, 7, false, 200, 0)
    Refresh(S)
    check(PyOf(p, 'FOOD') == 15 and LogHas('of PY'), 'truncation: a +50% bonus above 15 is cut to 15 and logged')
    check(CcOf(Center(S.A), 'FOOD') == 127 and LogHas('of CC'), 'truncation: a credit above 127 is cut to 127 and logged')
    check(S.api.GetBreakdown(0) ~= nil, 'truncation: the pass completes')
end
do
    local S = Scene({})
    S.P0.props.TSOD_CE_GORGON_DAWN = 1
    AddGorgon(S.P0, 7, 6, 3)
    for _, xy in ipairs({ { 8, 6 }, { 7, 5 }, { 6, 5 }, { 6, 7 }, { 7, 7 }, { 5, 6 }, { 9, 6 }, { 8, 5 } }) do
        Resource(xy[1], xy[2], 'RESOURCE_COAL')
    end
    Refresh(S)
    check(StratOf(Center(S.A), 'COAL') == 15 and LogHas('of STRAT'), 'truncation: eight coal plots (16 per turn) are cut to 15 and logged')
end

-- ================================================================ signal station
local function StationScene(tOpts)
    local S = Scene(tOpts or {})
    -- the AI city C sits at (18,6) with land one plot around it; a platform at (16,6) is two plots away and outside that land
    S.u = AddGorgon(S.P0, 16, 6, 2)
    S.id = S.u:GetID()
    return S
end
do
    local S = StationScene({})
    Refresh(S)
    check(S.api.GetBreakdown(0).cities == 0, 'station: no open borders reported yet, no coverage')
    Fire('GameEvents.TsoDCE_GorgonBorders', 0, { OtherID = 1, Open = 1 })
    check(S.P0.props.TSOD_CE_GORGON_OB_1 == W.turn, 'station: the report is stored as the turn it was made')
    Publish()
    local br = S.api.GetBreakdown(0)
    check(br.cities == 1 and br.favor == 2 and br.gold == 8, 'station: a city two plots away with open borders gives 2 support and 8 gold (' .. tostring(br.cities) .. ',' .. tostring(br.favor) .. ',' .. tostring(br.gold) .. ')')
    check(FavorOf(Center(S.A)) == 2, 'station: the support sits on the capital centre')
    check(GoldOf(Center(S.A)) + GoldOf(Center(S.B)) == 8, 'station: the gold sits on a city centre')
    check(S.u:GetProperty('TSOD_CE_GORGON_PREVIEW'):find('M2_CITIES=1;M2_FAVOR=2;M2_GOLD=8', 1, true) ~= nil, 'station: the preview shows the covered city')
    Fire('GameEvents.TsoDCE_GorgonBorders', 0, { OtherID = 1, Open = 0 })
    Publish()
    check(S.P0.props.TSOD_CE_GORGON_OB_1 == 0 and FavorOf(Center(S.A)) == 0 and GoldOf(Center(S.A)) + GoldOf(Center(S.B)) == 0, 'station: closed borders switch it off and clear the bits')
    Fire('GameEvents.TsoDCE_GorgonBorders', 0, { OtherID = 1, Open = true })
    Publish()
    check(FavorOf(Center(S.A)) == 2, 'station: a boolean Open is accepted')
    S.P0.war[1] = true
    Refresh(S)
    check(FavorOf(Center(S.A)) == 0, 'station: at war the station does nothing even with open borders')
    S.P0.war[1] = false
    S.P0.met[1] = false
    Refresh(S)
    check(FavorOf(Center(S.A)) == 0, 'station: an unmet civilization is not covered')
    S.P0.met[1] = true
    W.units[S.id].x = 15
    Refresh(S)
    check(FavorOf(Center(S.A)) == 0, 'station: three plots from the city is out of range')
    W.units[S.id].x = 16
    W.units[S.id].props.TSOD_CE_GORGON_MOD = 1
    Refresh(S)
    check(FavorOf(Center(S.A)) == 0, 'station: only the support module runs it')
    -- reports from the wrong place
    Fire('GameEvents.TsoDCE_GorgonBorders', 0, { OtherID = 0, Open = 1 })
    Fire('GameEvents.TsoDCE_GorgonBorders', 0, { OtherID = 77, Open = 1 })
    Fire('GameEvents.TsoDCE_GorgonBorders', 0, { Open = 1 })
    Fire('GameEvents.TsoDCE_GorgonBorders', 0, nil)
    Fire('GameEvents.TsoDCE_GorgonBorders', 1, { OtherID = 0, Open = 1 })
    check(S.P0.props.TSOD_CE_GORGON_OB_0 == nil and S.P0.props.TSOD_CE_GORGON_OB_77 == nil and S.P1.props.TSOD_CE_GORGON_OB_0 == nil,
        'station: reports about oneself, an unknown player, a missing player or from an AI are ignored')
end
do
    -- minor civilization: no report needed, and de-duplication across two stations
    local S = Scene({})
    local u1 = AddGorgon(S.P0, 6, 18, 2)       -- two plots from city D at (6,20)
    local u2 = AddGorgon(S.P0, 7, 18, 2)
    Refresh(S)
    check(S.api.GetBreakdown(0).cities == 1, 'station: a city-state is covered without a report, and by two platforms only once (cities=' .. tostring(S.api.GetBreakdown(0).cities) .. ')')
    check(FavorOf(Center(S.A)) == 2, 'station: the support is paid once for the shared city')
    S.P0.met[2] = false
    Refresh(S)
    check(S.api.GetBreakdown(0).cities == 0, 'station: a city-state not met is not covered')
end
do
    -- an AI must stand inside the owner's land; a stored report counts for nothing
    local S = Scene({})
    S.P0.human = false
    S.P0.props.TSOD_CE_GORGON_OB_1 = 5
    local v = AddGorgon(S.P0, 16, 6, 2)
    Refresh(S)
    check(S.api.GetBreakdown(0).cities == 0, 'station AI: next to the city but outside its land, a stored report does not count')
    PlotAt(16, 6).owner = 1
    Refresh(S)
    check(S.api.GetBreakdown(0).cities == 1 and FavorOf(Center(S.A)) == 2, 'station AI: standing inside the owner land counts')
    local S2 = Scene({})
    S2.P0.human = false
    AddGorgon(S2.P0, 6, 18, 2)
    Refresh(S2)
    check(S2.api.GetBreakdown(0).cities == 0, 'station AI: a city-state needs the same standing inside its land')
    PlotAt(6, 18).owner = 2
    Refresh(S2)
    check(S2.api.GetBreakdown(0).cities == 1, 'station AI: inside the city-state land it counts')
end

-- ================================================================ DAWN
do
    local S = Scene({})
    local u = AddGorgon(S.P0, 7, 6, 3)
    local far = Farm(9, 6, false, 4, 0)         -- two plots away: outside R = 1
    local near = Farm(8, 6, false, 4, 0)
    Refresh(S)
    check(CcOf(Center(S.A), 'FOOD') == 3 and S.api.GetBreakdown(0).cc == 1, 'dawn off: radius 1 and 75% (4 food -> 3)')
    check(Bits(Center(S.A), 'TSOD_CE_GORGON_FLEET_', 4) == 0 and (W.units[u:GetID()].abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED or 0) == 0, 'dawn off: no fleet bits and no linked ability')
    S.P0.props.TSOD_CE_GORGON_DAWN = 1
    AddGorgon(S.P0, 9, 9, 1)
    Refresh(S)
    check(S.api.GetBreakdown(0).cc == 2 and CcOf(Center(S.A), 'FOOD') == 8, 'dawn on: radius 2 and 100% (two plots of 4 food -> 8)')
    check(W.units[u:GetID()].abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED == 1, 'dawn on: the linked ability is switched on for every platform')
    check(Bits(Center(S.A), 'TSOD_CE_GORGON_FLEET_', 4) == 2, 'dawn on: the fleet size is written to the capital centre')
    local newcomer = AddGorgon(S.P0, 5, 6, 1)
    Fire('Events.UnitAddedToMap', 0, newcomer:GetID())
    Publish()
    check(W.units[newcomer:GetID()].abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED == 1 and Bits(Center(S.A), 'TSOD_CE_GORGON_FLEET_', 4) == 3,
        'dawn on: a new platform gets the ability and joins the fleet count')
    for i = 1, 12 do AddGorgon(S.P0, 4 + (i % 3), 2 + math.floor(i / 3), 1) end
    Refresh(S)
    check(Bits(Center(S.A), 'TSOD_CE_GORGON_FLEET_', 4) == 12 and S.P0.props.TSOD_CE_GORGON_ACTIVE_COUNT == 15, 'dawn on: the fleet bits cap at 12 while ACTIVE_COUNT keeps the real number')
    check(LogHas('of FLEET') == false, 'dawn on: the cap is not a truncation')
    S.P0.props.TSOD_CE_GORGON_DAWN = 0
    Refresh(S)
    check(Bits(Center(S.A), 'TSOD_CE_GORGON_FLEET_', 4) == 0 and (W.units[u:GetID()].abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED or 0) == 0, 'dawn off again: fleet bits and ability are removed')
end

-- ================================================================ city loss and MARKS
do
    local S = Scene({})
    AddGorgon(S.P0, 6, 10, 3)
    local idle = Farm(6, 11, false, 4, 0)       -- owned by city B (6,12)
    local worked = Farm(5, 11, true, 4, 0)
    Refresh(S)
    check(CcOf(Center(S.B), 'FOOD') == 3 and PyOf(worked, 'FOOD') == 2, 'city loss setup: city B carries a credit and its worked plot a bonus')
    local sMarks = S.P0.props.TSOD_CE_GORGON_MARKS
    check(sMarks:find(tostring(Center(S.B).index)) ~= nil, 'city loss: MARKS lists the centre of city B')
    -- city B changes hands
    for _, p in ipairs(S.B.plots) do p.owner = 1 end
    S.B.owner = 1
    table.remove(S.P0.cities, 2)
    table.insert(S.P1.cities, S.B.obj)
    Fire('Events.CityTransfered', 1, 2)
    Publish()
    check(CcOf(Center(S.B), 'FOOD') == 0 and PyOf(worked, 'FOOD') == 0 and worked.props.TSOD_CE_GORGON_BASE_FOOD == 0, 'city loss: the centre and the plots of the lost city are cleared')
    check(S.P0.props.TSOD_CE_GORGON_MARKS:find(tostring(Center(S.B).index)) == nil, 'city loss: the lost centre leaves MARKS')
    check(not LogHas('reconcile failed'), 'city loss: no failure')
    -- a destroyed city
    local S2 = Scene({})
    AddGorgon(S2.P0, 6, 10, 3)
    Farm(6, 11, false, 4, 0)
    Refresh(S2)
    for _, p in ipairs(S2.B.plots) do p.owner = -1; p.ownerCity = nil end
    Center(S2.B).cityObj = nil
    table.remove(S2.P0.cities, 2)
    Fire('Events.CityRemovedFromMap', 0, 2)
    Publish()
    check(CcOf(Center(S2.B), 'FOOD') == 0, 'city loss: a razed city centre is cleared')
    -- capital moves
    local S3 = Scene({})
    AddGorgon(S3.P0, 7, 6, 3)
    Resource(8, 6, 'RESOURCE_IRON')
    Refresh(S3)
    check(StratOf(Center(S3.A), 'IRON') == 2, 'capital move setup: the capital carries the extraction')
    S3.P0.cities[1], S3.P0.cities[2] = S3.P0.cities[2], S3.P0.cities[1]
    Fire('Events.CapitalCityChanged', 0, 2)
    Publish()
    check(StratOf(Center(S3.B), 'IRON') == 2 and StratOf(Center(S3.A), 'IRON') == 0, 'capital move: the carriers follow the new capital and the old one is cleared')
end

-- ================================================================ AI automatic switching
local function AiScene()
    local S = Scene({})
    S.P0.human = false
    return S
end
do
    local S = AiScene()
    local u = AddGorgon(S.P0, 7, 6, 1)
    Farm(8, 6, true, 3, 1); Farm(7, 7, false, 3, 1)
    W.units[u:GetID()].moves = 0
    Fire('GameEvents.PlayerTurnStarted', 0)
    check(Prop(u, 'MOD') == 1, 'AI: PlayerTurnStarted (moves=0 before restore) does not switch')
    W.units[u:GetID()].moves = 3
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u, 'MOD') == 3, 'AI: a lone platform with farm plots around switches to the farm module')
    check(u:GetMovesRemaining() == 0, 'AI: the switch spends its moves')
end
do
    local S = AiScene()
    local u = AddGorgon(S.P0, 7, 6, 3)
    NewUnit(S.P0, 'UNIT_WARRIOR', 8, 6); NewUnit(S.P0, 'UNIT_ARCHER', 7, 7)
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u, 'MOD') == 1, 'AI: with an army next to it the platform goes back to the combat module')
end
do
    local S = AiScene()
    local u = AddGorgon(S.P0, 16, 6, 1)
    PlotAt(16, 6).owner = 1
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u, 'MOD') == 2, 'AI: next to a foreign city, inside its land, the platform takes the station module')
end
do
    local S = AiScene()
    local u = AddGorgon(S.P0, 7, 6, 1)
    Farm(8, 6, true, 3, 1)
    W.units[u:GetID()].moves = 0
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u, 'MOD') == 1 or Prop(u, 'MOD') == nil, 'AI: no moves left, no switch')
    local S2 = AiScene()
    local u2 = AddGorgon(S2.P0, 12, 6, 1, { TSOD_CE_GORGON_COOLDOWN_UNTIL = W.turn + 2 })
    Resource(12, 6, 'RESOURCE_IRON')
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u2, 'MOD') == 1, 'AI: outside own land a running cooldown blocks the switch')
    local S3 = AiScene()
    local u3 = AddGorgon(S3.P0, 7, 6, 1, { TSOD_CE_GORGON_COOLDOWN_UNTIL = W.turn + 2 })
    Farm(8, 6, true, 3, 1)
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u3, 'MOD') == 3, 'AI: on own land the cooldown does not matter')
end
do
    local S = AiScene()
    local u = AddGorgon(S.P0, 7, 6, 3)
    Farm(8, 6, true, 3, 1)                            -- farm score 2
    NewUnit(S.P0, 'UNIT_WARRIOR', 8, 7)               -- army score 3: lead of 1 is below the margin of 2
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u, 'MOD') == 3, 'AI: a lead smaller than the margin does not switch')
    local S2 = Scene({})
    local h = AddGorgon(S2.P0, 7, 6, 1)
    Farm(8, 6, true, 3, 1)
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(h, 'MOD') == 1, 'AI: a human player\'s platform never switches by itself')
end

do
    -- the AI counts the army over the two-plot aura
    local S = AiScene()
    local u = AddGorgon(S.P0, 7, 6, 3)
    NewUnit(S.P0, 'UNIT_WARRIOR', 9, 6); NewUnit(S.P0, 'UNIT_ARCHER', 5, 6)
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u, 'MOD') == 1, 'AI: an army two plots away counts for the combat module')
    local S2 = AiScene()
    local u2 = AddGorgon(S2.P0, 7, 6, 3)
    NewUnit(S2.P0, 'UNIT_WARRIOR', 10, 6); NewUnit(S2.P0, 'UNIT_ARCHER', 4, 6)
    Fire('GameEvents.PlayerTurnStartComplete', 0)
    check(Prop(u2, 'MOD') == 3, 'AI: an army three plots away does not')
end

-- ================================================================ preview
local function ParsePreview(s)
    local t = {}
    for k, v in string.gmatch(s, '([%w_]+)=([^;]*)') do t[k] = v end
    return t
end
do
    local S = Scene({})
    local u = AddGorgon(S.P0, 7, 6, 3)
    Farm(8, 6, true, 3, 1); Farm(7, 7, false, 3, 1)
    Resource(6, 5, 'RESOURCE_COAL'); Resource(7, 5, 'RESOURCE_SILK'); Resource(6, 7, 'RESOURCE_WINE')
    S.P0.resources[Resource_('RESOURCE_WINE')] = 1
    NewUnit(S.P0, 'UNIT_WARRIOR', 7, 5)
    Refresh(S)
    local s = u:GetProperty('TSOD_CE_GORGON_PREVIEW')
    check(type(s) == 'string', 'preview: a string is written')
    local t = ParsePreview(s)
    check(t.X == '7' and t.Y == '6' and t.COOLDOWN == '3' and t.ENG == '2' and t.ENG_MAX == '2', 'preview: position, cooldown and charges (' .. s .. ')')
    check(t.M3_BOOST == '1' and t.M3_PROXY == '1' and t.M3_RATE == '75', 'preview: farm counts and rate')
    check(t.M3_FOOD == '4' and t.M3_PRODUCTION == '2' and t.M3_GOLD == '0' and t.M3_SCIENCE == '0' and t.M3_CULTURE == '0' and t.M3_FAITH == '0',
        'preview: extra yield is the +50% part plus the credited part (food 2 + 2, production 1 + 1)')
    check(t.M3_STRAT == 'RESOURCE_COAL' and t.M3_LUX == 'RESOURCE_SILK' and t.M3_LUXGOLD == '6', 'preview: resource lists and the gold for an owned luxury')
    check(t.M1_UNITS == '1' and t.M2_UNITS == '1' and t.M2_CITIES == '0' and t.M2_FAVOR == '0' and t.M2_GOLD == '0', 'preview: aura units and station fields')
    check(t.ENG_KINDS == 'RAILROAD,FORT,AIRSTRIP', 'preview: all three kinds can be built on a free own plot')
    PlotAt(7, 6).improvement = 0
    PlotAt(7, 6).route = GameInfo.Routes['ROUTE_RAILROAD'].Index
    Refresh(S)
    check(ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW')).ENG_KINDS == '', 'preview: no kind can be built on an improved plot that already has a railroad')
    PlotAt(7, 6).improvement = -1
    PlotAt(7, 6).owner = 1
    Refresh(S)
    check(ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW')).ENG_KINDS == '', 'preview: foreign land takes no engineering')
    PlotAt(7, 6).owner = 0
    -- the plot the preview belongs to follows the unit
    W.units[u:GetID()].x, W.units[u:GetID()].y = 12, 6
    Refresh(S)
    local t2 = ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW'))
    check(t2.X == '12' and t2.Y == '6' and t2.M3_BOOST == '0' and t2.M3_STRAT == '' and t2.M3_LUX == '', 'preview: moving the platform rewrites it for the new plot (empty lists stay as empty values)')
    local iSets = W.sets
    Refresh(S)
    check(W.sets == iSets, 'preview: an unchanged preview is not rewritten')
    PlotAt(12, 6).owner = 0
    Refresh(S)
    local sNow = u:GetProperty('TSOD_CE_GORGON_PREVIEW')
    check(sNow:find('M3_STRAT=;M3_LUX=;M3_LUXGOLD=0', 1, true) ~= nil, 'preview: the empty lists end with the empty-value form the window reads as none')
end
do
    local S = Scene({})
    S.P0.props.TSOD_CE_GORGON_DAWN = 1
    local u = AddGorgon(S.P0, 7, 6, 3)
    Farm(7, 7, false, 3, 1)
    Refresh(S)
    local t = ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW'))
    check(t.M3_RATE == '100' and t.M3_FOOD == '3', 'preview: at dawn the rate is 100 and the credit is whole')
end
do
    -- the aura counts use two plots while the farm counts keep the logistics reach
    local S = Scene({})
    local u = AddGorgon(S.P0, 7, 6, 1)
    NewUnit(S.P0, 'UNIT_WARRIOR', 9, 6); NewUnit(S.P0, 'UNIT_BUILDER', 5, 6); NewUnit(S.P0, 'UNIT_WARRIOR', 10, 6)
    Farm(9, 6, true, 3, 1)
    Refresh(S)
    local t = ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW'))
    check(t.M1_UNITS == '1' and t.M2_UNITS == '2', 'preview: units two plots away are counted, three are not (' .. t.M1_UNITS .. '/' .. t.M2_UNITS .. ')')
    check(t.M3_BOOST == '0', 'preview: a farm two plots away is out of the logistics reach')
    S.P0.props.TSOD_CE_GORGON_DAWN = 1
    Refresh(S)
    check(ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW')).M3_BOOST == '1', 'preview: and inside it after Project 115')
end

-- ================================================================ module 1 receivers and the aircraft heal
local function AbilityOf(u, sAbility) return W.units[u:GetID()].abilities[sAbility] or 0 end
local function BuffOf(u) return u:GetProperty('TSOD_CE_GORGON_M1_BUFF') end
local function Land(u) return AbilityOf(u, 'ABILITY_TSOD_CE_GORGON_AURA_M1') end
local function Air(u) return AbilityOf(u, 'ABILITY_TSOD_CE_GORGON_AURA_M1_AIR') end
local function Siege(u) return AbilityOf(u, 'ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS') end
local function Range(u) return AbilityOf(u, 'ABILITY_TSOD_CE_GORGON_AURA_RANGE') end
local function RangeBuffOf(u) return u:GetProperty('TSOD_CE_GORGON_RANGE_BUFF') end
-- the attack range the unit really has above its base: the official observer bonus plus ours
local function RangeBonus(u) return (W.units[u:GetID()].official and 1 or 0) + Range(u) end
local function MoveTo(u, x, y)
    W.units[u:GetID()].x, W.units[u:GetID()].y = x, y
    Fire('Events.UnitMoveComplete', W.units[u:GetID()].owner, u:GetID(), x, y)
end
do
    local S = Scene({})
    local g = AddGorgon(S.P0, 7, 6, 1)
    local inW = NewUnit(S.P0, 'UNIT_WARRIOR', 7, 5)
    local inA = NewUnit(S.P0, 'UNIT_ARCHER', 8, 6)
    local inF = NewUnit(S.P0, 'UNIT_FIGHTER', 7, 7)
    local inC = NewUnit(S.P0, 'UNIT_CATAPULT', 6, 6)
    local inB = NewUnit(S.P0, 'UNIT_BUILDER', 6, 5)
    local out = NewUnit(S.P0, 'UNIT_WARRIOR', 12, 6)
    local foreign = NewUnit(S.P1, 'UNIT_WARRIOR', 6, 7)
    Refresh(S)
    check(Land(inW) == 1 and Land(inA) == 1 and BuffOf(inW) == 1 and BuffOf(inA) == 1, 'receivers: melee and ranged units inside the module 1 aura get the land ability and M1_BUFF=1')
    check(Air(inF) == 1 and Land(inF) == 0 and BuffOf(inF) == 1, 'receivers: an aircraft gets the air ability only')
    check(Land(inC) == 0 and Air(inC) == 0 and Siege(inC) == 1 and BuffOf(inC) == 1, 'receivers: a siege unit gets the siege bonus and neither of the other two')
    check(RangeBonus(inC) == 1, 'receivers: next to the platform the gun has one +1')
    check(Siege(inW) == 0 and Range(inW) == 0, 'receivers: a melee unit gets neither siege ability')
    check(Land(inB) == 0 and BuffOf(inB) == nil, 'receivers: a civilian gets nothing')
    check(Land(out) == 0 and BuffOf(out) == nil, 'receivers: a unit outside the aura gets nothing')
    check(Land(foreign) == 0 and BuffOf(foreign) == nil, 'receivers: a unit of another player in the aura gets nothing')
    check(Land(g) == 0 and Air(g) == 0, 'receivers: the platform itself carries none of the receiver tags')
    check(S.api.GetBreakdown(0).buffs == 4 and S.api.GetBreakdown(0).rangeBuffs == 1, 'receivers: the breakdown counts the units with the buff on (' .. tostring(S.api.GetBreakdown(0).buffs) .. ')')

    -- repeating a pass adds and removes nothing
    local iCalls = W.units[inW:GetID()].abilityCalls
    for i = 1, 3 do Refresh(S) end
    Publish()
    check(Land(inW) == 1 and W.units[inW:GetID()].abilityCalls == iCalls, 'receivers: repeated passes never add the ability twice')

    -- moves go through the light path: no full pass, applied at publish-complete
    local iPasses = W.passes[0]
    MoveTo(inW, 12, 7)
    check(Land(inW) == 1, 'receivers: nothing changes before the publish-complete flush')
    Publish()
    check(Land(inW) == 0 and BuffOf(inW) == 0, 'receivers: a unit that left the aura loses the ability at the flush and M1_BUFF reads 0')
    check(W.passes[0] == iPasses, 'receivers: a unit move runs no full pass')
    MoveTo(out, 8, 5)
    MoveTo(out, 7, 5)
    Publish()
    check(Land(out) == 1 and BuffOf(out) == 1 and W.passes[0] == iPasses, 'receivers: a unit that walked into the aura gets the ability, one flush for two moves')
    local iAdded = W.units[out:GetID()].abilityCalls
    MoveTo(out, 6, 5)
    Publish()
    check(Land(out) == 1 and W.units[out:GetID()].abilityCalls == iAdded, 'receivers: moving inside the aura changes nothing')

    -- a new unit built inside the aura
    local fresh = NewUnit(S.P0, 'UNIT_ARCHER', 6, 7)
    Fire('Events.UnitAddedToMap', 0, fresh:GetID())
    Publish()
    check(Land(fresh) == 1 and BuffOf(fresh) == 1 and W.passes[0] == iPasses, 'receivers: a unit that appears inside the aura gets the ability at the flush')

    -- a move by a unit of a player with no platform does nothing
    local iLists = W.listCalls[1] or 0
    MoveTo(foreign, 12, 12)
    Publish()
    check((W.listCalls[1] or 0) == iLists, 'receivers: a move by a player without a platform costs nothing')

    -- the platform switches module: everything goes off, and back on
    check(S.api.TrySwitch(0, g:GetID(), 2), 'receivers: setup, switching to module 2')
    check(Land(inA) == 0 and Air(inF) == 0 and BuffOf(inA) == 0 and BuffOf(inF) == 0 and Land(fresh) == 0, 'receivers: switching away from module 1 turns every receiver off in the same call')
    W.units[g:GetID()].moves = 3
    check(S.api.TrySwitch(0, g:GetID(), 1), 'receivers: setup, switching back to module 1')
    check(Land(inA) == 1 and Air(inF) == 1 and BuffOf(inA) == 1, 'receivers: switching back turns them on')

    -- the platform moves: the aura follows
    W.units[g:GetID()].x, W.units[g:GetID()].y = 12, 6
    Fire('Events.UnitMoveComplete', 0, g:GetID(), 12, 6)
    Publish()
    check(Land(inA) == 0 and Land(out) == 0 and Land(inW) == 1, 'receivers: when the platform moves the receivers follow it (the unit at 12,7 is inside now)')
    W.units[g:GetID()].x, W.units[g:GetID()].y = 7, 6

    -- the platform is destroyed
    Refresh(S)
    check(Land(inA) == 1, 'receivers: setup, back in the old place')
    W.units[g:GetID()] = nil
    Fire('Events.UnitRemovedFromMap', 0, g:GetID())
    Publish()
    check(Land(inA) == 0 and Air(inF) == 0 and BuffOf(inA) == 0 and BuffOf(inF) == 0 and Land(fresh) == 0, 'receivers: when the last platform is destroyed every receiver goes off')
    local iBefore = W.units[inA:GetID()].abilityCalls
    MoveTo(inA, 7, 5)
    Publish()
    check(Land(inA) == 0 and W.units[inA:GetID()].abilityCalls == iBefore, 'receivers: afterwards moves cost nothing and change nothing')
    check(not LogHas('failed'), 'receivers: no failure on the way')
end
do
    -- two platforms: a unit stays buffed while any module 1 platform covers it; module 2 platforms do not count
    local S = Scene({})
    local g1 = AddGorgon(S.P0, 7, 6, 1)
    local g2 = AddGorgon(S.P0, 12, 6, 1)
    local g3 = AddGorgon(S.P0, 9, 9, 2)
    local u1 = NewUnit(S.P0, 'UNIT_WARRIOR', 12, 7)
    local u3 = NewUnit(S.P0, 'UNIT_WARRIOR', 9, 8)
    Refresh(S)
    check(Land(u1) == 1 and Land(u3) == 0, 'receivers: any module 1 platform covers a unit, a module 2 platform does not')
    W.units[g1:GetID()].x = 3
    Fire('Events.UnitMoveComplete', 0, g1:GetID(), 3, 6)
    Publish()
    check(Land(u1) == 1, 'receivers: a unit still covered by the other platform keeps its ability')
    W.units[g2:GetID()] = nil
    Fire('Events.UnitRemovedFromMap', 0, g2:GetID())
    Publish()
    check(Land(u1) == 0 and BuffOf(u1) == 0, 'receivers: when the second platform goes too, the unit loses it')
end
do
    -- the module 1 receivers reach two plots, with or without Project 115
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 1)
    local near = NewUnit(S.P0, 'UNIT_WARRIOR', 9, 6)
    local far = NewUnit(S.P0, 'UNIT_WARRIOR', 10, 6)
    local nearAir = NewUnit(S.P0, 'UNIT_FIGHTER', 5, 6)
    local farAir = NewUnit(S.P0, 'UNIT_FIGHTER', 4, 6)
    for _, iDawn in ipairs({ 0, 1, 0 }) do
        S.P0.props.TSOD_CE_GORGON_DAWN = iDawn
        Refresh(S)
        check(Land(near) == 1 and Air(nearAir) == 1, 'receivers: a unit two plots away is inside (DAWN ' .. iDawn .. ')')
        check(Land(far) == 0 and Air(farAir) == 0 and BuffOf(far) == nil, 'receivers: a unit three plots away is outside (DAWN ' .. iDawn .. ')')
    end
end

-- ================================================================ siege units: +5 strength and +1 range
do
    -- distances from (7,6): same plot, (8,6) one, (9,6) two, (10,6) three
    local S = Scene({})
    local g = AddGorgon(S.P0, 7, 6, 1)
    local on = NewUnit(S.P0, 'UNIT_CATAPULT', 7, 6)
    local one = NewUnit(S.P0, 'UNIT_CATAPULT', 8, 6)
    local two = NewUnit(S.P0, 'UNIT_CATAPULT', 9, 6)
    local three = NewUnit(S.P0, 'UNIT_CATAPULT', 10, 6)
    local foreign = NewUnit(S.P1, 'UNIT_CATAPULT', 5, 6)
    for _, iDawn in ipairs({ 0, 1, 0 }) do
        S.P0.props.TSOD_CE_GORGON_DAWN = iDawn
        Refresh(S)
        check(Siege(on) == 1 and Siege(one) == 1 and Siege(two) == 1 and Siege(three) == 0, 'siege +5: module 1 reaches two plots, not three (DAWN ' .. iDawn .. ')')
        check(RangeBonus(on) == 1 and RangeBonus(one) == 1 and RangeBonus(two) == 1 and RangeBonus(three) == 0,
            'siege range: +1 out to two plots, not three (DAWN ' .. iDawn .. ')')
    end
    check(BuffOf(two) == 1 and RangeBuffOf(two) == 1 and RangeBuffOf(one) == 1 and RangeBuffOf(three) == nil, 'siege: the unit properties record both states')
    check(Land(two) == 0, 'siege: no land receiver on top, so the +5 is not doubled')
    check(Siege(foreign) == 0 and Range(foreign) == 0, 'siege: another player\'s catapult gets nothing')
    check(S.api.GetBreakdown(0).rangeBuffs == 3, 'siege: the breakdown counts the range buffs (' .. tostring(S.api.GetBreakdown(0).rangeBuffs) .. ')')
    local iCalls = W.units[two:GetID()].abilityCalls
    for i = 1, 3 do Refresh(S) end
    check(W.units[two:GetID()].abilityCalls == iCalls, 'siege: repeated passes never add an ability twice')

    -- module 2: the range reaches two plots, no strength bonus
    check(S.api.TrySwitch(0, g:GetID(), 2), 'siege: setup, module 2')
    check(Siege(on) == 0 and Siege(two) == 0 and BuffOf(two) == 0, 'siege +5: switching to module 2 removes it')
    check(RangeBonus(on) == 1 and RangeBonus(one) == 1 and RangeBonus(two) == 1 and RangeBonus(three) == 0, 'siege range: module 2 covers two plots, not three')
    -- module 3: only the one-plot observer reach is left, even after Project 115
    W.units[g:GetID()].moves = 3
    S.P0.props.TSOD_CE_GORGON_DAWN = 1
    check(S.api.TrySwitch(0, g:GetID(), 3), 'siege: setup, module 3')
    check(RangeBonus(two) == 0 and RangeBuffOf(two) == 0 and Siege(one) == 0 and RangeBonus(one) == 1, 'siege: a module 3 platform reaches one plot only, with or without dawn')
    S.P0.props.TSOD_CE_GORGON_DAWN = 0
    W.units[g:GetID()].moves = 3
    check(S.api.TrySwitch(0, g:GetID(), 1), 'siege: setup, module 1 again')
    check(Siege(two) == 1 and Range(two) == 1, 'siege: both come back')

    -- moves take the light path: no full pass (the first flush drains what the switches left)
    Publish()
    local iPasses = W.passes[0]
    MoveTo(two, 7, 5); Publish()
    check(RangeBonus(two) == 1 and Siege(two) == 1, 'siege range: stepping next to the platform keeps one +1')
    MoveTo(two, 9, 6); Publish()
    check(RangeBonus(two) == 1, 'siege range: and back')
    MoveTo(two, 10, 6); Publish()
    check(Range(two) == 0 and Siege(two) == 0 and RangeBuffOf(two) == 0, 'siege: leaving the aura removes both')
    MoveTo(two, 9, 6); Publish()
    check(W.passes[0] == iPasses, 'siege: a unit move runs no full pass')

    -- an own observation balloon or drone next to the unit adds nothing on top of the aura
    for _, sType in ipairs({ 'UNIT_OBSERVATION_BALLOON', 'UNIT_DRONE' }) do
        local balloon = NewUnit(S.P0, sType, 11, 6)
        Fire('Events.UnitAddedToMap', 0, balloon:GetID()); Publish()
        check(RangeBonus(two) == 1, 'siege range: ' .. sType .. ' two plots away reaches nothing, the aura gives +1')
        MoveTo(balloon, 10, 6); Publish()
        check(RangeBonus(two) == 1 and Siege(two) == 1, 'siege range: ' .. sType .. ' next to the unit adds no second +1')
        MoveTo(balloon, 9, 6); Publish()
        check(RangeBonus(two) == 1, 'siege range: ' .. sType .. ' on the unit\'s plot adds none either')
        MoveTo(balloon, 11, 6); Publish()
        check(RangeBonus(two) == 1, 'siege range: ' .. sType .. ' leaving keeps the aura +1')
        W.units[balloon:GetID()] = nil
        Fire('Events.UnitRemovedFromMap', 0, balloon:GetID()); Publish()
    end
    local theirs = NewUnit(S.P1, 'UNIT_OBSERVATION_BALLOON', 10, 6)
    Refresh(S)
    check(RangeBonus(two) == 1, 'siege range: another player\'s balloon adds nothing')
    W.units[theirs:GetID()] = nil

    -- another own platform of any module next to the unit is an observation unit too
    local g3 = AddGorgon(S.P0, 10, 6, 3)
    Refresh(S)
    check(RangeBonus(two) == 1 and Siege(two) == 1 and RangeBonus(three) == 1, 'siege range: next to a module 3 platform inside a module 1 aura, one +1')
    W.units[g3:GetID()] = nil
    Refresh(S)
    check(RangeBonus(two) == 1 and RangeBonus(three) == 0, 'siege range: that platform gone, the aura +1 stays and the outside unit loses it')

    -- the platform is destroyed
    W.units[g:GetID()] = nil
    Fire('Events.UnitRemovedFromMap', 0, g:GetID()); Publish()
    check(Siege(on) == 0 and Siege(two) == 0 and Range(two) == 0 and BuffOf(two) == 0 and RangeBuffOf(two) == 0, 'siege: no platform left, everything is taken back')
    check(not LogHas('failed'), 'siege: no failure on the way')
end
do
    -- overlapping module 1 and module 2 platforms: one count of each ability
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 1)
    AddGorgon(S.P0, 11, 6, 1)
    AddGorgon(S.P0, 9, 8, 2)
    local mid = NewUnit(S.P0, 'UNIT_CATAPULT', 9, 6)
    for i = 1, 3 do Refresh(S) end
    check(Siege(mid) == 1 and Range(mid) == 1, 'siege: under three platforms each ability is held exactly once (' .. Siege(mid) .. '/' .. Range(mid) .. ')')
    -- a saved state with the abilities still on and no platform in the save
    for id, u in pairs(W.units) do
        if u.type == GameInfo.Units[GORGON].Index then W.units[id] = nil end
    end
    W.handlers = {}
    ExposedMembers = {}
    dofile(SCRIPT)
    Publish()
    check(Siege(mid) == 0 and Range(mid) == 0, 'siege: a loaded game without platforms takes both back')
end
do
    -- the AI owner gets the same
    local S = Scene({})
    AddGorgon(S.P1, 17, 6, 1)
    local u = NewUnit(S.P1, 'UNIT_WARRIOR', 17, 7)
    local mine = NewUnit(S.P0, 'UNIT_WARRIOR', 17, 5)
    Fire('Events.UnitAddedToMap', 1, 100)
    Publish()
    Fire('GameEvents.PlayerTurnStarted', 1)
    check(Land(u) == 1 and Land(mine) == 0, 'receivers: an AI platform buffs its own units and nobody else\'s')
end
do
    -- a saved game: the state in the engine and in the properties is picked up again after loading
    local S = Scene({})
    local g = AddGorgon(S.P0, 7, 6, 1)
    local w = NewUnit(S.P0, 'UNIT_WARRIOR', 7, 5)
    local f = NewUnit(S.P0, 'UNIT_FIGHTER', 7, 7)
    local stay = NewUnit(S.P0, 'UNIT_WARRIOR', 8, 6)
    local gone = NewUnit(S.P0, 'UNIT_WARRIOR', 12, 6)
    Refresh(S)
    local function Reload()
        W.handlers = {}
        ExposedMembers = {}
        dofile(SCRIPT)
        S.api = ExposedMembers.TsoDCE_Gorgon
    end
    -- 1. everything was saved as it stands
    local iCalls = W.units[w:GetID()].abilityCalls
    Reload()
    Publish()
    check(Land(w) == 1 and Air(f) == 1 and W.units[w:GetID()].abilityCalls == iCalls, 'load: a saved state is accepted as it is, nothing added twice')
    -- 2. the abilities were not saved with the properties
    W.units[w:GetID()].abilities, W.units[f:GetID()].abilities = {}, {}
    Reload()
    Publish()
    check(Land(w) == 1 and Air(f) == 1, 'load: abilities missing from the save are restored from the position')
    -- 3. the platform was in another module in the save, the units still hold the ability
    W.units[g:GetID()].props.TSOD_CE_GORGON_MOD = 2
    Reload()
    Publish()
    check(Land(w) == 0 and Air(f) == 0 and BuffOf(w) == 0, 'load: a platform in module 2 turns the receivers off after loading')
    -- 4. the platform is gone from the save, the units still hold the ability
    W.units[g:GetID()].props.TSOD_CE_GORGON_MOD = 1
    Refresh(S)
    check(Land(w) == 1, 'load: setup, receivers on again')
    W.units[g:GetID()] = nil
    Reload()
    Publish()
    check(Land(w) == 0 and Land(stay) == 0 and Air(f) == 0, 'load: no platform left and every receiver off after loading')
end

-- aircraft heal
do
    local S = Scene({})
    local g = AddGorgon(S.P0, 7, 6, 1)
    local hurt = NewUnit(S.P0, 'UNIT_FIGHTER', 7, 7); W.units[hurt:GetID()].damage = 60
    local scratch = NewUnit(S.P0, 'UNIT_BIPLANE', 8, 6); W.units[scratch:GetID()].damage = 4
    local whole = NewUnit(S.P0, 'UNIT_FIGHTER', 7, 5)
    local outside = NewUnit(S.P0, 'UNIT_FIGHTER', 12, 6); W.units[outside:GetID()].damage = 60
    local walker = NewUnit(S.P0, 'UNIT_WARRIOR', 6, 5); W.units[walker:GetID()].damage = 50
    local enemy = NewUnit(S.P1, 'UNIT_FIGHTER', 6, 7); W.units[enemy:GetID()].damage = 60
    local onGorgon = NewUnit(S.P0, 'UNIT_FIGHTER', 7, 6); W.units[onGorgon:GetID()].damage = 30
    Refresh(S)
    check(W.units[hurt:GetID()].damage == 60, 'heal: a pass alone does not heal')
    Fire('GameEvents.PlayerTurnStarted', 1)
    check(W.units[hurt:GetID()].damage == 60, 'heal: another player\'s turn start heals nothing of mine')
    Fire('GameEvents.PlayerTurnStarted', 0)
    check(W.units[hurt:GetID()].damage == 50, 'heal: a damaged aircraft in the aura regains 10 at its owner\'s turn start')
    check(W.units[scratch:GetID()].damage == 0, 'heal: the damage never goes below 0 (4 -> 0)')
    check(W.units[whole:GetID()].damage == 0, 'heal: an undamaged aircraft is left alone')
    check(W.units[outside:GetID()].damage == 60, 'heal: an aircraft outside the aura is not healed')
    check(W.units[walker:GetID()].damage == 50, 'heal: a land unit is not healed')
    check(W.units[enemy:GetID()].damage == 60, 'heal: another player\'s aircraft in the aura is not healed')
    check(W.units[onGorgon:GetID()].damage == 20, 'heal: an aircraft based on the platform\'s own plot is healed')
    check(LogHas('3 aircraft inside a module 1 aura healed 24 damage'), 'heal: the log line carries the count and the total')
    local iLines = 0
    for _, sLine in ipairs(W.log) do if sLine:find('aircraft inside a module 1 aura healed', 1, true) then iLines = iLines + 1 end end
    check(iLines == 1, 'heal: exactly one line per turn start (' .. iLines .. ')')
    for i = 1, 6 do Fire('GameEvents.PlayerTurnStarted', 0) end
    check(W.units[hurt:GetID()].damage == 0 and W.units[onGorgon:GetID()].damage == 0, 'heal: repeated turns heal to 0 and stop there')
    -- module 2 heals no aircraft
    W.units[hurt:GetID()].damage = 40
    S.api.TrySwitch(0, g:GetID(), 2)
    Fire('GameEvents.PlayerTurnStarted', 0)
    check(W.units[hurt:GetID()].damage == 40, 'heal: a module 2 platform gives no aircraft heal')
    W.units[g:GetID()].moves = 3
    S.api.TrySwitch(0, g:GetID(), 1)
    W.units[g:GetID()].moves = 3
    -- the heal reaches two plots, not three, with or without Project 115
    local third = NewUnit(S.P0, 'UNIT_FIGHTER', 10, 6)
    W.units[outside:GetID()].x, W.units[outside:GetID()].y = 9, 6
    for _, iDawn in ipairs({ 0, 1 }) do
        S.P0.props.TSOD_CE_GORGON_DAWN = iDawn
        W.units[outside:GetID()].damage, W.units[third:GetID()].damage = 20, 20
        Fire('GameEvents.PlayerTurnStarted', 0)
        check(W.units[outside:GetID()].damage == 10, 'heal: two plots away is inside (DAWN ' .. iDawn .. ')')
        check(W.units[third:GetID()].damage == 20, 'heal: three plots away is outside (DAWN ' .. iDawn .. ')')
    end
    check(not LogHas('failed'), 'heal: no failure on the way')
end
do
    -- no platform at all: the turn start touches no unit
    local S = Scene({})
    local f = NewUnit(S.P0, 'UNIT_FIGHTER', 7, 7); W.units[f:GetID()].damage = 60
    Fire('GameEvents.PlayerTurnStarted', 0)
    check(W.units[f:GetID()].damage == 60 and BuffOf(f) == nil and Air(f) == 0, 'heal: without a platform nothing is healed or buffed')
end

-- ================================================================ siege range: one +1, never two
do
    -- measured in game: the observer beside a gun two plots from a module 1 platform is deleted (range went to +2)
    for _, sEye in ipairs({ 'UNIT_OBSERVATION_BALLOON', 'UNIT_DRONE', GORGON }) do
        local S = Scene({})
        AddGorgon(S.P0, 7, 6, 1)
        local gun = NewUnit(S.P0, 'UNIT_CATAPULT', 9, 6)
        local eye = sEye == GORGON and AddGorgon(S.P0, 10, 6, 3) or NewUnit(S.P0, sEye, 10, 6)
        Refresh(S)
        check(RangeBonus(gun) == 1, 'one +1: ' .. sEye .. ' beside a gun inside the aura (' .. RangeBonus(gun) .. ')')
        W.units[eye:GetID()] = nil
        Fire('Events.UnitRemovedFromMap', 0, eye:GetID()); Publish()
        check(RangeBonus(gun) == 1, 'one +1: ' .. sEye .. ' deleted (' .. RangeBonus(gun) .. ')')
        W.turn = W.turn + 1
        Fire('GameEvents.PlayerTurnStarted', 0); Publish()
        check(RangeBonus(gun) == 1, 'one +1: ' .. sEye .. ' deleted, next turn (' .. RangeBonus(gun) .. ')')
        MoveTo(gun, 8, 7); Publish()
        check(RangeBonus(gun) == 1, 'one +1: ' .. sEye .. ' deleted, the gun moved inside the aura')
        MoveTo(gun, 12, 6); Publish()
        check(RangeBonus(gun) == 0, 'one +1: ' .. sEye .. ' deleted, the gun left the aura')
    end
end
do
    -- no platform anywhere: a Cecil gun still gets the observer +1, and loses it with the observer
    local S = Scene({})
    local gun = NewUnit(S.P0, 'UNIT_CATAPULT', 9, 6)
    local balloon = NewUnit(S.P0, 'UNIT_OBSERVATION_BALLOON', 12, 6)
    Publish()
    check(RangeBonus(gun) == 0, 'observer: too far, no range')
    MoveTo(balloon, 10, 6); Publish()
    check(RangeBonus(gun) == 1, 'observer: a balloon walking up gives +1 without any platform')
    MoveTo(balloon, 12, 6); Publish()
    check(RangeBonus(gun) == 0, 'observer: and walking away takes it back')
    MoveTo(gun, 12, 6); Publish()
    check(RangeBonus(gun) == 1, 'observer: the same plot counts')
    W.units[balloon:GetID()] = nil
    Fire('Events.UnitRemovedFromMap', 0, balloon:GetID()); Publish()
    check(RangeBonus(gun) == 0 and RangeBuffOf(gun) == 0, 'observer: deleting it takes the +1 back at once (' .. RangeBonus(gun) .. ')')
    local second = NewUnit(S.P0, 'UNIT_OBSERVATION_BALLOON', 13, 6)
    Fire('Events.UnitAddedToMap', 0, second:GetID(), 13, 6); Publish()
    check(RangeBonus(gun) == 1, 'observer: one that appears beside the gun gives +1')
    W.units[gun:GetID()].abilities = {}
    W.handlers = {}
    ExposedMembers = {}
    dofile(SCRIPT)
    Publish()
    check(RangeBonus(gun) == 1, 'observer: a loaded game gives it again')
    local late = NewUnit(S.P0, 'UNIT_CATAPULT', 13, 7)
    Fire('GameEvents.PlayerTurnStarted', 0)
    check(RangeBonus(late) == 1, 'observer: the turn start covers a gun no event announced')
end
do
    -- another civilization keeps the official bonus; on a captured platform the script adds no range
    local S = Scene({})
    AddGorgon(S.P1, 12, 16, 1)
    local near = NewUnit(S.P1, 'UNIT_CATAPULT', 13, 16)
    local far = NewUnit(S.P1, 'UNIT_CATAPULT', 14, 16)
    Refresh(S, 1)
    check(Siege(far) == 1 and RangeBonus(near) == 1 and Range(near) == 0 and RangeBonus(far) == 0,
        'other civ: only the official adjacent +1 beside a captured platform')
    local balloon = NewUnit(S.P1, 'UNIT_OBSERVATION_BALLOON', 15, 16)
    MoveTo(balloon, 15, 16); Publish()
    check(RangeBonus(far) == 1 and Range(far) == 0, 'other civ: its balloon works as in the base game')
    W.units[balloon:GetID()] = nil
    Fire('Events.UnitRemovedFromMap', 1, balloon:GetID()); Publish()
    check(RangeBonus(far) == 1 and Range(far) == 0, 'other civ: the base game leftover is all it has, still +1')
end
do
    -- an AI Cecil gets the range from the script as well
    local S = Scene({ cecilAI = true })
    AddGorgon(S.P1, 12, 16, 2)
    local gun = NewUnit(S.P1, 'UNIT_CATAPULT', 14, 16)
    local lone = NewUnit(S.P1, 'UNIT_CATAPULT', 20, 20)
    NewUnit(S.P1, 'UNIT_OBSERVATION_BALLOON', 21, 20)
    Fire('GameEvents.PlayerTurnStarted', 1)
    check(RangeBonus(gun) == 1 and RangeBonus(lone) == 1, 'AI Cecil: +1 from the aura and from its balloon')
end

-- ================================================================ the first platform works the turn it appears
for _, tCase in ipairs({
    { sName = 'bought or trained in the capital', x = 6, y = 6 },      -- both raise Events.UnitAddedToMap (inferred)
    { sName = 'granted by a script out in the field', x = 12, y = 9 },
}) do
    local S = Scene({})
    local gun = NewUnit(S.P0, 'UNIT_CATAPULT', tCase.x + 1, tCase.y)
    Publish()
    local g = AddGorgon(S.P0, tCase.x, tCase.y, nil)
    Fire('Events.UnitAddedToMap', 0, g:GetID(), tCase.x, tCase.y)
    Publish()
    check(AbilityOf(g, 'ABILITY_TSOD_CE_GORGON_MOD_COMBAT') == 1, 'first platform ' .. tCase.sName .. ': module ability the same turn')
    check(Siege(gun) == 1 and BuffOf(gun) == 1 and RangeBonus(gun) == 1, 'first platform ' .. tCase.sName .. ': the adjacent gun is buffed')
    check(PlotAt(tCase.x, tCase.y):GetProperty('TSOD_CE_GORGON_AURA_M1') == 1, 'first platform ' .. tCase.sName .. ': the aura is marked')
end
do
    -- an observation balloon upgraded into the first platform
    local S = Scene({})
    local u = NewUnit(S.P0, 'UNIT_OBSERVATION_BALLOON', 7, 6)
    local w = NewUnit(S.P0, 'UNIT_WARRIOR', 8, 6)
    Publish()
    W.units[u:GetID()].type = GameInfo.Units[GORGON].Index
    Fire('Events.UnitUpgraded', 0, u:GetID())
    Publish()
    check(AbilityOf(u, 'ABILITY_TSOD_CE_GORGON_MOD_COMBAT') == 1 and Land(w) == 1, 'first platform by upgrade: takes effect the same turn')
end

-- ================================================================ improvement yields omitted by Gameplay Plot:GetYield (7df2911)
do
    local function SetupImpScene(tOpts)
        tOpts = tOpts or {}
        NewWorld(tOpts)
        GameInfo.Improvements = InfoTable({
            { ImprovementType = 'IMPROVEMENT_FARM' },
            { ImprovementType = 'IMPROVEMENT_MINE' },
            { ImprovementType = 'IMPROVEMENT_FORT' },
            { ImprovementType = 'IMPROVEMENT_AIRSTRIP' },
        }, 'ImprovementType')
        GameInfo.Technologies = InfoTable({
            { TechnologyType = 'TECH_BRONZE_WORKING' },
            { TechnologyType = 'TECH_INDUSTRIALIZATION' },
            { TechnologyType = 'TECH_ANIMAL_HUSBANDRY' },
            { TechnologyType = 'TECH_APPRENTICESHIP' },
            { TechnologyType = 'TECH_REPLACEABLE_PARTS' },
        }, 'TechnologyType')
        GameInfo.Civics = InfoTable({
            { CivicType = 'CIVIC_FEUDALISM' },
        }, 'CivicType')
        GameInfo.Improvement_YieldChanges = InfoTable({
            { ImprovementType = 'IMPROVEMENT_FARM', YieldType = 'YIELD_FOOD', YieldChange = 1 },
            { ImprovementType = 'IMPROVEMENT_FARM', YieldType = 'YIELD_PRODUCTION', YieldChange = 0 },
            { ImprovementType = 'IMPROVEMENT_MINE', YieldType = 'YIELD_PRODUCTION', YieldChange = 1 },
            -- no YIELD_GOLD base row on mine: bonus gold row below must be ignored
        })
        GameInfo.Improvement_BonusYieldChanges = InfoTable({
            { Id = 6, ImprovementType = 'IMPROVEMENT_MINE', YieldType = 'YIELD_PRODUCTION', BonusYieldChange = 1, PrereqTech = 'TECH_APPRENTICESHIP' },
            { Id = 7, ImprovementType = 'IMPROVEMENT_MINE', YieldType = 'YIELD_PRODUCTION', BonusYieldChange = 1, PrereqTech = 'TECH_INDUSTRIALIZATION' },
            { Id = 99, ImprovementType = 'IMPROVEMENT_MINE', YieldType = 'YIELD_GOLD', BonusYieldChange = 5, PrereqTech = 'TECH_APPRENTICESHIP' },
            { Id = 100, ImprovementType = 'IMPROVEMENT_FARM', YieldType = 'YIELD_PRODUCTION', BonusYieldChange = 1, PrereqCivic = 'CIVIC_FEUDALISM' },
        })
        GameInfo.Adjacency_YieldChanges = InfoTable({
            { ID = 'Farms_MedievalAdjacency', YieldType = 'YIELD_FOOD', YieldChange = 1, TilesRequired = 2,
                AdjacentImprovement = 'IMPROVEMENT_FARM', PrereqCivic = 'CIVIC_FEUDALISM', ObsoleteTech = 'TECH_REPLACEABLE_PARTS' },
            { ID = 'Farms_MechanizedAdjacency', YieldType = 'YIELD_FOOD', YieldChange = 1, TilesRequired = 1,
                AdjacentImprovement = 'IMPROVEMENT_FARM', PrereqTech = 'TECH_REPLACEABLE_PARTS' },
        }, 'ID')
        GameInfo.Improvement_Adjacencies = InfoTable({
            { ImprovementType = 'IMPROVEMENT_FARM', YieldChangeId = 'Farms_MedievalAdjacency' },
            { ImprovementType = 'IMPROVEMENT_FARM', YieldChangeId = 'Farms_MechanizedAdjacency' },
        })

        local P0 = NewPlayer(0, { human = true, cecil = true })
        local P1 = NewPlayer(1, { human = false, cecil = true })
        P0.civics, P1.civics = {}, {}
        local origGetObj0 = Players[0]
        local origGetObj1 = Players[1]
        function origGetObj0:GetCulture() return { HasCivic = function(_, i) return P0.civics[i] == true end } end
        function origGetObj1:GetCulture() return { HasCivic = function(_, i) return P1.civics[i] == true end } end
        -- Only give Apprenticeship (not Industrialization) to match 7df2911 mine (1/2 base -> 1/4 total)
        P0.techs[GameInfo.Technologies.TECH_APPRENTICESHIP.Index] = true
        P1.techs[GameInfo.Technologies.TECH_APPRENTICESHIP.Index] = true
        local A = AddCity(P0, 1, 6, 6, 3)
        local C = AddCity(P1, 1, 18, 6, 3)
        dofile(SCRIPT)
        return { P0 = P0, P1 = P1, A = A, C = C, api = ExposedMembers.TsoDCE_Gorgon }
    end

    local iFarm = 0
    local iMine = 1

    -- Worked farm (base 2/0 + farm 1/0 = 3/0 -> +50% = +2 food) and mine (base 1/2 + mine 1 + App 1 = 1/4 -> +50% = +1 food, +2 prod)
    for _, sMode in ipairs({ 'exclude', 'include' }) do
        local S = SetupImpScene({ yieldMode = sMode })
        local u = AddGorgon(S.P0, 6, 6, 3)
        local pFarm = PlotAt(7, 6); pFarm.improvement = iFarm; pFarm.workers = 1; pFarm.base = { 2, 0, 0, 0, 0, 0 }
        local pMine = PlotAt(6, 7); pMine.improvement = iMine; pMine.workers = 1; pMine.base = { 1, 2, 0, 0, 0, 0 }
        local pUnimp = PlotAt(5, 6); pUnimp.improvement = -1; pUnimp.workers = 1; pUnimp.base = { 2, 2, 0, 0, 0, 0 }
        local pPill = PlotAt(5, 7); pPill.improvement = iMine; pPill.pillaged = true; pPill.workers = 1; pPill.base = { 1, 2, 0, 0, 0, 0 }
        Refresh(S)
        check(PyOf(pFarm, 'FOOD') == 2 and PyOf(pFarm, 'PRODUCTION') == 0 and pFarm.props.TSOD_CE_GORGON_BASE_FOOD == 3,
            'imp(' .. sMode .. '): worked grassland farm 2+1=3 -> +2 food')
        check(PyOf(pMine, 'FOOD') == 1 and PyOf(pMine, 'PRODUCTION') == 2 and pMine.props.TSOD_CE_GORGON_BASE_PRODUCTION == 4,
            'imp(' .. sMode .. '): worked plains hills mine 2+1+1=4 -> +2 prod, +1 food')
        check(PyOf(pMine, 'GOLD') == 0, 'imp(' .. sMode .. '): bonus row without base row is ignored')
        check(PyOf(pUnimp, 'FOOD') == 0 and PyOf(pUnimp, 'PRODUCTION') == 0, 'imp(' .. sMode .. '): unimproved plot gets nothing')
        check(PyOf(pPill, 'FOOD') == 0 and PyOf(pPill, 'PRODUCTION') == 0, 'imp(' .. sMode .. '): pillaged improvement gets nothing')
        local t = ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW'))
        check(t.M3_FOOD == '3' and t.M3_PRODUCTION == '2' and t.M3_GOLD == '0',
            'imp(' .. sMode .. '): preview matches ledger (M3_FOOD=3, M3_PRODUCTION=2)')
        -- Repeated passes must never double-count improvement yields or PY bits
        for i = 1, 3 do Refresh(S) end
        check(PyOf(pFarm, 'FOOD') == 2 and PyOf(pMine, 'PRODUCTION') == 2,
            'imp(' .. sMode .. '): repeated passes never snowball improvement yields')
    end

    -- Unworked farm + mine: 75% before Project 115, 100% after (7df2911)
    do
        local S = SetupImpScene({})
        local u = AddGorgon(S.P0, 6, 6, 3)
        local pFarm = PlotAt(7, 6); pFarm.improvement = iFarm; pFarm.workers = 0; pFarm.base = { 2, 0, 0, 0, 0, 0 }
        local pMine = PlotAt(6, 7); pMine.improvement = iMine; pMine.workers = 0; pMine.base = { 1, 2, 0, 0, 0, 0 }
        local pPill = PlotAt(5, 6); pPill.improvement = iFarm; pPill.pillaged = true; pPill.workers = 0; pPill.base = { 2, 0, 0, 0, 0, 0 }
        local pUnimp = PlotAt(5, 7); pUnimp.improvement = -1; pUnimp.workers = 0; pUnimp.base = { 2, 2, 0, 0, 0, 0 }
        Refresh(S)
        -- Total unworked: 4 food, 4 prod -> 75% = 3 food, 3 prod
        check(S.api.CityLedger(S.A.obj, 'FOOD') == 3 and S.api.CityLedger(S.A.obj, 'PRODUCTION') == 3,
            'imp idle 75%: farm(3/0)+mine(1/4)=4/4 -> city +3 food, +3 prod')
        local t75 = ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW'))
        check(t75.M3_PROXY == '2' and t75.M3_FOOD == '3' and t75.M3_PRODUCTION == '3',
            'imp idle 75%: preview matches ledger')
        S.P0.props.TSOD_CE_GORGON_DAWN = 1
        Refresh(S)
        check(S.api.CityLedger(S.A.obj, 'FOOD') == 4 and S.api.CityLedger(S.A.obj, 'PRODUCTION') == 4,
            'imp idle 100%: farm(3/0)+mine(1/4)=4/4 -> city +4 food, +4 prod')
        local t100 = ParsePreview(u:GetProperty('TSOD_CE_GORGON_PREVIEW'))
        check(t100.M3_FOOD == '4' and t100.M3_PRODUCTION == '4',
            'imp idle 100%: preview matches ledger')
    end

    -- Tech/civic unlocks & Feudalism farm adjacency + neighbor invalidation
    do
        local S = SetupImpScene({})
        AddGorgon(S.P0, 6, 6, 3)
        local pMine = PlotAt(7, 6); pMine.improvement = iMine; pMine.workers = 1; pMine.base = { 1, 2, 0, 0, 0, 0 }
        -- Farm triangle: (6,7) adjacent to (5,7) and (7,7) — wait check odd-r distance: (6,7) to (5,7) is 1, (6,7) to (7,7) is 1
        local pF1 = PlotAt(6, 7); pF1.improvement = iFarm; pF1.workers = 1; pF1.base = { 2, 0, 0, 0, 0, 0 }
        local pF2 = PlotAt(5, 7); pF2.improvement = iFarm; pF2.workers = 0; pF2.base = { 2, 0, 0, 0, 0, 0 }
        local pF3 = PlotAt(7, 7); pF3.improvement = -1; pF3.workers = 0; pF3.base = { 2, 0, 0, 0, 0, 0 }
        Refresh(S)
        check(PyOf(pMine, 'PRODUCTION') == 2 and PyOf(pF1, 'FOOD') == 2, 'imp civic: before Feudalism farm is 3/0 (+2)')
        -- Unlock Industrialization (+1 mine prod) and Feudalism (+1 farm prod via base-0 row + adjacency once 2 adjacent farms)
        S.P0.techs[GameInfo.Technologies.TECH_INDUSTRIALIZATION.Index] = true
        Fire('Events.ResearchCompleted', 0, GameInfo.Technologies.TECH_INDUSTRIALIZATION.Index)
        Publish()
        check(pMine.props.TSOD_CE_GORGON_BASE_PRODUCTION == 5 and PyOf(pMine, 'PRODUCTION') == 3,
            'imp tech: Industrialization raises mine 4->5 (+3 prod)')
        S.P0.civics[GameInfo.Civics.CIVIC_FEUDALISM.Index] = true
        Fire('Events.CivicCompleted', 0, GameInfo.Civics.CIVIC_FEUDALISM.Index)
        Publish()
        check(pF1.props.TSOD_CE_GORGON_BASE_PRODUCTION == 1 and PyOf(pF1, 'PRODUCTION') == 1,
            'imp civic: Feudalism unlocks farm bonus prod on base-0 row')
        check(pF1.props.TSOD_CE_GORGON_BASE_FOOD == 3, 'imp adj: only 1 adjacent farm gives +0 adjacency')
        -- Build second adjacent farm at (7,7): neighbor invalidation refreshes (6,7)
        pF3.improvement = iFarm
        Fire('Events.ImprovementAddedToMap', 7, 7, iFarm, 0)
        Publish()
        check(pF1.props.TSOD_CE_GORGON_BASE_FOOD == 4 and PyOf(pF1, 'FOOD') == 2,
            'imp adj: 2 adjacent farms with Feudalism raise food 3->4')
        -- Pillage one adjacent farm: adjacency drops back to 0
        pF3.pillaged = true
        Fire('Events.ImprovementChanged', 7, 7, iFarm, 0, -1, false, true)
        Publish()
        check(pF1.props.TSOD_CE_GORGON_BASE_FOOD == 3,
            'imp adj: pillaged neighbor no longer grants farm adjacency')
    end

    -- AI Cecil (no UI) gets the exact same improvement yields
    do
        local S = SetupImpScene({})
        AddGorgon(S.P1, 18, 6, 3)
        local pMine = PlotAt(19, 6); pMine.improvement = iMine; pMine.workers = 1; pMine.base = { 1, 2, 0, 0, 0, 0 }
        Fire('GameEvents.PlayerTurnStarted', 1)
        check(pMine.props.TSOD_CE_GORGON_BASE_PRODUCTION == 4 and PyOf(pMine, 'PRODUCTION') == 2,
            'imp AI: AI Cecil gets full improvement yields without UI')
    end
end

-- ================================================================ turn start path
do
    local S = Scene({})
    AddGorgon(S.P0, 7, 6, 3)
    local p = Farm(8, 6, true, 3, 1)
    Fire('GameEvents.PlayerTurnStarted', 0)
    check(PyOf(p, 'FOOD') == 2, 'turn start: the human player\'s ledger is brought up to date')
    Fire('GameEvents.PlayerTurnStarted', 1)
    check(not LogHas('failed'), 'turn start: another player\'s turn does no harm')
end

print = realPrint
io.write(string.format('%d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
