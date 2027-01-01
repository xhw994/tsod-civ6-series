-- LuaJIT stub tests for Project 115: Dawn of the Mortal World (#82).
-- Verifies project completion handling, era score & notification, DAWN_LINKED ability,
-- R=1->2 scan & 75%->100% farming upgrade, all-city FLEET_0..3 ledger bits, and Air/Siege FLEET_STR_0..2 bits.
-- Run from mods/cecil-empire: luajit tests/dawn115_tests.lua

local SCRIPT = 'src/Scripts/TsoDCE_Gorgon.lua'
local realPrint = print
local passed, failed = 0, 0

local function check(cond, msg)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        realPrint('FAIL: ' .. msg)
    end
end

local W, nextId, nextCityId

local function NewProps() return {} end
local function PropStore(t)
    return {
        GetProperty = function(_, k) return t[k] end,
        SetProperty = function(_, k, v) t[k] = v end,
    }
end

local function MakeInfoTable(rows, keyField)
    local byKey, byIdx = {}, {}
    for i, row in ipairs(rows) do
        row.Index = row.Index or (i - 1)
        byIdx[row.Index] = row
        if keyField and row[keyField] then byKey[row[keyField]] = row end
    end
    local mt = {
        __call = function()
            local i = 0
            return function() i = i + 1; return rows[i] end
        end,
        __index = function(_, k)
            if type(k) == 'number' then return byIdx[k] end
            return byKey[k]
        end,
    }
    return setmetatable({}, mt)
end

local function Dist(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    if (dx >= 0 and dy >= 0) or (dx <= 0 and dy <= 0) then
        return math.max(math.abs(dx), math.abs(dy))
    end
    return math.abs(dx) + math.abs(dy)
end

local function PlotKey(x, y) return y * 30 + x end
local function PlotAt(x, y) return W.plots[PlotKey(x, y)] end

local function SetupWorld()
    nextId, nextCityId = 100, 1
    W = {
        turn = 10,
        plots = {},
        units = {},
        players = {},
        handlers = {},
        eraCalls = {},
        notifications = {},
        logs = {},
    }
    for y = 0, 29 do
        for x = 0, 29 do
            local idx = PlotKey(x, y)
            local p = {
                index = idx, x = x, y = y, owner = -1, ownerCity = nil,
                imp = -1, workers = 0, pillaged = false, cityObj = nil,
                district = -1, wonder = -1, resource = -1,
                yields = { [0] = 2, [1] = 2, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
                props = NewProps(),
            }
            p.obj = {
                GetIndex = function() return p.index end,
                GetX = function() return p.x end,
                GetY = function() return p.y end,
                GetOwner = function() return p.owner end,
                GetImprovementType = function() return p.imp end,
                IsImprovementPillaged = function() return p.pillaged end,
                GetWorkerCount = function() return p.workers end,
                IsCity = function() return p.cityObj ~= nil end,
                GetDistrictType = function() return p.district end,
                GetWonderType = function() return p.wonder end,
                GetResourceType = function() return p.resource end,
                GetYield = function(_, yIdx) return p.yields[yIdx] or 0 end,
                IsWater = function() return false end,
                IsImpassable = function() return false end,
                IsMountain = function() return false end,
                GetProperty = function(_, k) return p.props[k] end,
                SetProperty = function(_, k, v) p.props[k] = v end,
            }
            W.plots[idx] = p
        end
    end

    local unitRows = {
        { Index = 0, UnitType = 'UNIT_TSOD_GORGON_PLATFORM', Combat = 0, RangedCombat = 0, Bombard = 0 },
        { Index = 1, UnitType = 'UNIT_WARRIOR', Combat = 20, RangedCombat = 0, Bombard = 0 },
        { Index = 2, UnitType = 'UNIT_FIGHTER', Combat = 100, RangedCombat = 0, Bombard = 0 },
        { Index = 3, UnitType = 'UNIT_BOMBER', Combat = 0, RangedCombat = 110, Bombard = 0 },
        { Index = 4, UnitType = 'UNIT_ARTILLERY', Combat = 70, RangedCombat = 0, Bombard = 80 },
    }
    local abilityRows = {
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_MOD_COMBAT' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_MOD_SUPPORT' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_MOD_FARM' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_DAWN_LINKED' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_AURA_M1' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_AURA_M1_AIR' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_0' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_1' },
        { UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_2' },
    }
    local typeTagRows = {
        { Type = 'ABILITY_TSOD_CE_GORGON_AURA_M1', Tag = 'CLASS_MELEE' },
        { Type = 'ABILITY_TSOD_CE_GORGON_AURA_M1_AIR', Tag = 'CLASS_AIRCRAFT' },
        { Type = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_0', Tag = 'CLASS_AIRCRAFT' },
        { Type = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_0', Tag = 'CLASS_SIEGE' },
        { Type = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_1', Tag = 'CLASS_AIRCRAFT' },
        { Type = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_1', Tag = 'CLASS_SIEGE' },
        { Type = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_2', Tag = 'CLASS_AIRCRAFT' },
        { Type = 'ABILITY_TSOD_CE_GORGON_FLEET_STR_2', Tag = 'CLASS_SIEGE' },
        { Type = 'UNIT_WARRIOR', Tag = 'CLASS_MELEE' },
        { Type = 'UNIT_FIGHTER', Tag = 'CLASS_AIRCRAFT' },
        { Type = 'UNIT_BOMBER', Tag = 'CLASS_AIRCRAFT' },
        { Type = 'UNIT_ARTILLERY', Tag = 'CLASS_SIEGE' },
    }
    local projectRows = {
        { Index = 7, ProjectType = 'PROJECT_TSOD_CE_DAWN_115' },
        { Index = 8, ProjectType = 'PROJECT_OTHER' },
    }
    local yieldRows = {
        { Index = 0, YieldType = 'YIELD_FOOD' },
        { Index = 1, YieldType = 'YIELD_PRODUCTION' },
        { Index = 2, YieldType = 'YIELD_GOLD' },
        { Index = 3, YieldType = 'YIELD_SCIENCE' },
        { Index = 4, YieldType = 'YIELD_CULTURE' },
        { Index = 5, YieldType = 'YIELD_FAITH' },
    }

    GameInfo = {
        Units = MakeInfoTable(unitRows, 'UnitType'),
        UnitAbilities = MakeInfoTable(abilityRows, 'UnitAbilityType'),
        TypeTags = MakeInfoTable(typeTagRows),
        Projects = MakeInfoTable(projectRows, 'ProjectType'),
        Yields = MakeInfoTable(yieldRows, 'YieldType'),
        Resources = MakeInfoTable({}, 'ResourceType'),
        Improvements = MakeInfoTable({}, 'ImprovementType'),
        Routes = MakeInfoTable({}, 'RouteType'),
        Technologies = MakeInfoTable({}, 'TechnologyType'),
        RequirementArguments = MakeInfoTable({}),
    }
    YieldTypes = { FOOD = 0, PRODUCTION = 1, GOLD = 2, SCIENCE = 3, CULTURE = 4, FAITH = 5 }
    NotificationTypes = { USER_DEFINED_5 = 505 }
    NotificationManager = {
        SendNotification = function(pid, ntype, msg, sum, x, y)
            table.insert(W.notifications, { pid = pid, ntype = ntype, msg = msg, sum = sum, x = x, y = y })
        end,
    }
    Locale = { Lookup = function(tag) return tag end }
    print = function(s) table.insert(W.logs, s) end

    Map = {
        GetPlot = function(x, y) return PlotAt(x, y) and PlotAt(x, y).obj or nil end,
        GetPlotByIndex = function(idx) return W.plots[idx] and W.plots[idx].obj or nil end,
        GetPlotDistance = Dist,
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, r)
            local p = PlotAt(x + dx, y + dy)
            if p ~= nil and Dist(x, y, x + dx, y + dy) <= r then return p.obj end
            return nil
        end,
    }
    Units = {
        GetUnitsInPlot = function(pObj)
            local out = {}
            for _, u in pairs(W.units) do
                if u.x == pObj:GetX() and u.y == pObj:GetY() then table.insert(out, u.obj) end
            end
            return out
        end,
    }
    Cities = {
        GetPlotPurchaseCity = function(pObj)
            local p = W.plots[pObj:GetIndex()]
            return p and p.ownerCity or nil
        end,
        GetCityInPlot = function(x, y)
            local p = PlotAt(x, y)
            return p and p.cityObj or nil
        end,
    }
    UnitManager = {
        GetUnit = function(pid, uid)
            local u = W.units[uid]
            return (u and u.owner == pid) and u.obj or nil
        end,
        FinishMoves = function(uObj)
            W.units[uObj:GetID()].moves = 0
        end,
    }
    local function EventSet(prefix)
        return setmetatable({}, {
            __index = function(_, name)
                local key = prefix .. name
                W.handlers[key] = W.handlers[key] or {}
                return { Add = function(_, fn) table.insert(W.handlers[key], fn) end }
            end,
        })
    end
    -- Civ6 passes no self on `.Add(fn)`
    local function EventSetNoSelf(prefix)
        return setmetatable({}, {
            __index = function(_, name)
                local key = prefix .. name
                W.handlers[key] = W.handlers[key] or {}
                return { Add = function(fn) table.insert(W.handlers[key], fn) end }
            end,
        })
    end
    Events = EventSetNoSelf('Events.')
    GameEvents = EventSetNoSelf('GameEvents.')
    Game = {
        GetCurrentGameTurn = function() return W.turn end,
        GetEras = function()
            return {
                ChangePlayerEraScore = function(_, pid, amt)
                    table.insert(W.eraCalls, { pid = pid, amt = amt })
                end,
            }
        end,
    }
    PlayerManager = {
        GetWasEverAliveIDs = function()
            local ids = {}
            for pid in pairs(W.players) do table.insert(ids, pid) end
            table.sort(ids)
            return ids
        end,
    }
    Players = setmetatable({}, { __index = function(_, pid) return W.players[pid] and W.players[pid].obj or nil end })
    PlayerConfigurations = setmetatable({}, { __index = function() return { GetCivilizationTypeName = function() return 'CIVILIZATION_TSOD_CECIL_EMPIRE' end } end })
    ExposedMembers = {}
end

local function Fire(key, ...)
    for _, fn in ipairs(W.handlers[key] or {}) do fn(...) end
end

local function AddPlayer(pid, human)
    local P = { id = pid, human = human, props = NewProps(), cities = {}, unitIds = {} }
    P.obj = {
        GetID = function() return pid end,
        IsAlive = function() return true end,
        IsHuman = function() return P.human end,
        IsMajor = function() return true end,
        GetProperty = function(_, k) return P.props[k] end,
        SetProperty = function(_, k, v) P.props[k] = v end,
        GetCities = function()
            return {
                GetCapitalCity = function() return P.cities[1] and P.cities[1].obj or nil end,
                Members = function()
                    local i = 0
                    return function() i = i + 1; local c = P.cities[i]; if c then return i, c.obj end end
                end,
            }
        end,
        GetUnits = function()
            return {
                FindID = function(_, uid) local u = W.units[uid]; return (u and u.owner == pid) and u.obj or nil end,
                Members = function()
                    local list = {}
                    for _, u in pairs(W.units) do if u.owner == pid then table.insert(list, u) end end
                    table.sort(list, function(a, b) return a.id < b.id end)
                    local i = 0
                    return function() i = i + 1; if list[i] then return i, list[i].obj end end
                end,
            }
        end,
        GetResources = function()
            return {
                HasResource = function() return false end,
                GetResourceAmount = function() return 0 end,
            }
        end,
        GetTechs = function() return { HasTech = function() return true end } end,
        GetDiplomacy = function()
            return {
                IsAtWarWith = function() return false end,
                HasMet = function() return true end,
            }
        end,
    }
    W.players[pid] = P
    return P
end

local function AddCity(P, x, y)
    local cid = nextCityId; nextCityId = nextCityId + 1
    local C = { id = cid, owner = P.id, x = x, y = y }
    C.obj = {
        GetID = function() return cid end,
        GetOwner = function() return C.owner end,
        GetX = function() return C.x end,
        GetY = function() return C.y end,
    }
    local p = PlotAt(x, y)
    p.owner = P.id
    p.ownerCity = C.obj
    p.cityObj = C.obj
    p.district = 0
    table.insert(P.cities, C)
    return C
end

local function AddUnit(P, unitType, x, y, mod)
    local uid = nextId; nextId = nextId + 1
    local tRow = GameInfo.Units[unitType]
    local u = { id = uid, owner = P.id, typeIdx = tRow.Index, x = x, y = y, moves = 3, damage = 0, props = NewProps(), abilities = {} }
    if mod then u.props.TSOD_CE_GORGON_MOD = mod end
    u.obj = {
        GetID = function() return uid end,
        GetOwner = function() return u.owner end,
        GetType = function() return u.typeIdx end,
        GetX = function() return u.x end,
        GetY = function() return u.y end,
        GetMovesRemaining = function() return u.moves end,
        GetDamage = function() return u.damage end,
        ChangeDamage = function(_, d) u.damage = u.damage + d end,
        ChangeMovesRemaining = function(_, d) u.moves = u.moves + d end,
        GetProperty = function(_, k) return u.props[k] end,
        SetProperty = function(_, k, v) u.props[k] = v end,
        GetAbility = function()
            return {
                GetAbilityCount = function(_, name) return u.abilities[name] or 0 end,
                ChangeAbilityCount = function(_, name, delta) u.abilities[name] = (u.abilities[name] or 0) + delta end,
            }
        end,
    }
    W.units[uid] = u
    return u
end

local function Bits(plotObj, prefix, width)
    local v = 0
    for b = 0, width - 1 do
        if (plotObj:GetProperty(prefix .. b) or 0) >= 1 then v = v + 2 ^ b end
    end
    return v
end

local function FleetStrBits(u)
    local v = 0
    for b = 0, 2 do
        v = v + (u.abilities['ABILITY_TSOD_CE_GORGON_FLEET_STR_' .. b] or 0) * (2 ^ b)
    end
    return v
end

-- ================================================================ Test 1: Project completion, idempotency, era score, notification
do
    SetupWorld()
    local P0 = AddPlayer(0, true)
    local C1 = AddCity(P0, 5, 5)
    local C2 = AddCity(P0, 15, 5)
    local g = AddUnit(P0, 'UNIT_TSOD_GORGON_PLATFORM', 5, 5, 3)
    local fighter = AddUnit(P0, 'UNIT_FIGHTER', 5, 5)
    local warrior = AddUnit(P0, 'UNIT_WARRIOR', 5, 5)
    -- Unworked improved tile at distance 2 (outside R=1, inside R=2!)
    local farm = PlotAt(7, 5)
    farm.owner = 0; farm.ownerCity = C1.obj; farm.imp = 1; farm.workers = 0
    farm.yields = { [0] = 4, [1] = 2, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }

    dofile(SCRIPT)
    local api = ExposedMembers.TsoDCE_Gorgon
    api.Refresh(0)
    check((P0.props.TSOD_CE_GORGON_DAWN or 0) == 0, 'pre-dawn: DAWN is 0')
    check((g.abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED or 0) == 0, 'pre-dawn: DAWN_LINKED off')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_CC_FOOD_', 7) == 0, 'pre-dawn: dist-2 farm not reached at R=1')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 0, 'pre-dawn: FLEET bits 0 on capital')
    check(Bits(PlotAt(15, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 0, 'pre-dawn: FLEET bits 0 on city 2')

    -- Wrong project or cancelled project must do nothing
    Fire('Events.CityProjectCompleted', 0, C1.id, 8, -1, 5, 5, false)
    Fire('Events.CityProjectCompleted', 0, C1.id, 7, -1, 5, 5, true)
    check((P0.props.TSOD_CE_GORGON_DAWN or 0) == 0 and #W.eraCalls == 0 and #W.notifications == 0, 'wrong/cancelled project ignored')

    -- Complete Project 115!
    Fire('Events.CityProjectCompleted', 0, C1.id, 7, -1, 5, 5, false)
    check(P0.props.TSOD_CE_GORGON_DAWN == 1, 'completion: sets DAWN=1')
    check(#W.eraCalls == 1 and W.eraCalls[1].pid == 0 and W.eraCalls[1].amt == 4, 'completion: grants +4 era score once')
    check(#W.notifications == 1 and W.notifications[1].ntype == 505, 'completion: notifies human via USER_DEFINED_5')
    check(g.abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED == 1, 'completion: activates DAWN_LINKED on existing Gorgon')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_CC_FOOD_', 7) == 4, 'completion: R=2 reaches dist-2 farm at 100% credit (4 food)')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_CC_PRODUCTION_', 7) == 2, 'completion: dist-2 farm gives 100% prod (2)')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 1, 'completion: FLEET=1 written on capital')
    check(Bits(PlotAt(15, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 1, 'completion: FLEET=1 written on city 2 too')
    check(P0.props.TSOD_CE_GORGON_FLEET_LIST == 'M3(5,5)', 'completion: FLEET_LIST populated')
    check(FleetStrBits(fighter) == 0, '1 ship: floor(1/2) = +0 CS')
    check(FleetStrBits(warrior) == 0, 'warrior never gets fleet CS')

    -- Duplicate completion event (e.g., replay/reload) is strictly idempotent
    Fire('Events.CityProjectCompleted', 0, C2.id, 7, -1, 15, 5, false)
    check(#W.eraCalls == 1 and #W.notifications == 1, 'duplicate completion does not double era score or notification')
end

-- ================================================================ Test 2: AI completion sends no UI notification
do
    SetupWorld()
    local P1 = AddPlayer(1, false)
    AddCity(P1, 5, 5)
    local g = AddUnit(P1, 'UNIT_TSOD_GORGON_PLATFORM', 5, 5, 1)
    dofile(SCRIPT)
    Fire('Events.CityProjectCompleted', 1, 1, 7, -1, 5, 5, false)
    check(P1.props.TSOD_CE_GORGON_DAWN == 1, 'AI completion: sets DAWN=1')
    check(#W.eraCalls == 1 and W.eraCalls[1].pid == 1 and W.eraCalls[1].amt == 4, 'AI completion: grants era score')
    check(#W.notifications == 0, 'AI completion: no UI notification sent')
    check(g.abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED == 1, 'AI completion: activates DAWN_LINKED')
end

-- ================================================================ Test 3: 12-ship fleet scaling, clamp, Air+Siege CS, loss & city transfer
do
    SetupWorld()
    local P0 = AddPlayer(0, true)
    local C1 = AddCity(P0, 5, 5)
    local C2 = AddCity(P0, 20, 5)
    local fighter = AddUnit(P0, 'UNIT_FIGHTER', 10, 20)
    local bomber = AddUnit(P0, 'UNIT_BOMBER', 10, 20)
    local artillery = AddUnit(P0, 'UNIT_ARTILLERY', 10, 20)
    local warrior = AddUnit(P0, 'UNIT_WARRIOR', 10, 20)
    local gorgons = {}
    for i = 1, 14 do
        table.insert(gorgons, AddUnit(P0, 'UNIT_TSOD_GORGON_PLATFORM', 2 + (i % 10), 2 + math.floor(i / 10), 1))
    end
    dofile(SCRIPT)
    local api = ExposedMembers.TsoDCE_Gorgon
    Fire('Events.CityProjectCompleted', 0, C1.id, 7, -1, 5, 5, false)

    check(P0.props.TSOD_CE_GORGON_ACTIVE_COUNT == 14, '14 ships: ACTIVE_COUNT tracks real count')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 12, '14 ships: FLEET bits clamped to 12 on capital')
    check(Bits(PlotAt(20, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 12, '14 ships: FLEET bits clamped to 12 on city 2')
    check(FleetStrBits(fighter) == 6, '14 ships: fighter gets clamped +6 CS (bits 0110)')
    check(FleetStrBits(bomber) == 6, '14 ships: bomber gets +6 CS')
    check(FleetStrBits(artillery) == 6, '14 ships: artillery (CLASS_SIEGE) gets +6 CS')
    check(FleetStrBits(warrior) == 0, '14 ships: warrior gets +0 CS')

    -- Count fleet list entries capped at 12
    local count = 0
    for _ in string.gmatch(P0.props.TSOD_CE_GORGON_FLEET_LIST, '%S+') do count = count + 1 end
    check(count == 12, '14 ships: FLEET_LIST capped at 12 entries')

    -- Remove 9 ships -> 5 active -> FLEET=5, CS=floor(5/2)=2
    for i = 1, 9 do W.units[gorgons[i].id] = nil end
    api.Refresh(0)
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 5, '5 ships: FLEET bits drop to 5')
    check(Bits(PlotAt(20, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 5, '5 ships: city 2 drops to 5')
    check(FleetStrBits(fighter) == 2 and FleetStrBits(artillery) == 2, '5 ships: Air & Siege drop to +2 CS')

    -- Lose city 2 -> its center's FLEET bits must clear
    table.remove(P0.cities, 2)
    PlotAt(20, 5).owner = 1
    api.Refresh(0)
    check(Bits(PlotAt(20, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 0, 'lost city: FLEET bits cleared')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 5, 'capital: FLEET bits remain 5')

    -- Remove remaining ships -> FLEET=0, CS=0, FLEET_LIST empty
    for i = 10, 14 do W.units[gorgons[i].id] = nil end
    api.Refresh(0)
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 0, '0 ships: FLEET bits cleared')
    check(FleetStrBits(fighter) == 0 and FleetStrBits(artillery) == 0, '0 ships: Air & Siege CS cleared')
    check(P0.props.TSOD_CE_GORGON_FLEET_LIST == '', '0 ships: FLEET_LIST cleared')

    -- Newly trained Gorgon after reload picks up DAWN_LINKED and +0/+1 fleet bits
    W.handlers = {}
    ExposedMembers = {}
    dofile(SCRIPT)
    local newcomer = AddUnit(P0, 'UNIT_TSOD_GORGON_PLATFORM', 5, 5, 2)
    AddUnit(P0, 'UNIT_TSOD_GORGON_PLATFORM', 6, 5, 1)
    Fire('Events.UnitAddedToMap', 0, newcomer.id)
    Fire('Events.GameCoreEventPublishComplete')
    check(newcomer.abilities.ABILITY_TSOD_CE_GORGON_DAWN_LINKED == 1, 'reload: new Gorgon gets DAWN_LINKED')
    check(Bits(PlotAt(5, 5).obj, 'TSOD_CE_GORGON_FLEET_', 4) == 2, 'reload: 2 ships restore FLEET=2')
    check(FleetStrBits(fighter) == 1 and FleetStrBits(artillery) == 1, 'reload: 2 ships grant +1 CS to Air & Siege')
end

realPrint(string.format('%d passed, %d failed', passed, failed))
if failed > 0 then os.exit(1) end
