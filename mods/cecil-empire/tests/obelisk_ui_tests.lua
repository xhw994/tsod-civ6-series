-- Pure-Lua tests for src/UI/TsoDCE_ObeliskConvert.lua against an asynchronous engine model: requests only queue up
-- (and are dropped outside the local turn), Flush applies them in order and then raises the matching events.
-- Run from the mod directory: luajit tests/obelisk_ui_tests.lua [script]
-- Whether the engine really raises these events, and in which order, only the in-game Lua.log shows.

local ROOT = (arg and arg[0] and arg[0]:match('^(.*)[/\\]tests[/\\]')) or '.'
local SCRIPT = (arg and arg[1]) or (ROOT .. '/src/UI/TsoDCE_ObeliskConvert.lua')
local failures, passes = 0, 0
local say = print

local function check(bCond, sName)
    if bCond then
        passes = passes + 1
    else
        failures = failures + 1
        say('FAIL: ' .. sName)
    end
end

local MANA, OLD, MONUMENT = 'BUILDING_TSOD_MANA_OBELISK', 'BUILDING_OLD_GOD_OBELISK', 'BUILDING_MONUMENT'
local PALACE, THEATER = 'BUILDING_PALACE', 'BUILDING_AMPHITHEATER'
local CONVERT_OLD, CONVERT_MONUMENT = 'PROJECT_TSOD_CE_CONVERT_OBELISK', 'PROJECT_TSOD_CE_CONVERT_MONUMENT'
local PRICE = { YIELD_GOLD = 240, YIELD_FAITH = 120 }
local SLOTS = {
    [PALACE] = { 'GREATWORKSLOT_PALACE' },
    [OLD] = { 'GREATWORKSLOT_PALACE' },
    [THEATER] = { 'GREATWORKSLOT_WRITING' },
}

-- GameInfo table: indexable by key, Index and Hash, and callable as an iterator.
local function InfoTable(aRows, sKey)
    local t = {}
    for i, row in ipairs(aRows) do
        row.Index = i - 1
        row.Hash = (sKey or 'row') .. ':' .. i
        if sKey then t[row[sKey]] = row end
        t[row.Index] = row
        t[row.Hash] = row
    end
    return setmetatable(t, { __call = function()
        local i = 0
        return function()
            i = i + 1
            return aRows[i]
        end
    end })
end

local World

local function Fire(sName, ...)
    for _, f in ipairs(World.handlers[sName] or {}) do f(...) end
end

local function EventSet(sPrefix)
    return setmetatable({}, { __index = function(t, k)
        local sName = sPrefix .. k
        local e = setmetatable({ Add = function(f)
            World.handlers[sName] = World.handlers[sName] or {}
            table.insert(World.handlers[sName], f)
        end }, { __call = function(_, ...) Fire(sName, ...) end })
        rawset(t, k, e)
        return e
    end })
end

local function Entry(sItem)
    local t = { BuildingType = -1, DistrictType = -1, UnitType = -1, ProjectType = -1 }
    if sItem:match('^BUILDING_') then
        t.Directive, t.BuildingType = CityProductionDirectives.CONSTRUCT, GameInfo.Buildings[sItem].Index
    elseif sItem:match('^PROJECT_') then
        t.Directive, t.ProjectType = CityProductionDirectives.PROJECT, GameInfo.Projects[sItem].Index
    else
        t.Directive, t.UnitType = CityProductionDirectives.TRAIN, GameInfo.Units[sItem].Index
    end
    return t
end

-- tBuildings: { [BuildingType] = true | great work index held in its slot }
local function AddCity(iOwner, iID, tBuildings, aQueue)
    local city = { owner = iOwner, id = iID, has = {}, works = {}, queue = aQueue or {} }
    for sBuilding, v in pairs(tBuildings) do
        city.has[sBuilding] = true
        if v ~= true then city.works[sBuilding] = v end
    end
    local function Name(i) return GameInfo.Buildings[i].BuildingType end
    function city:GetID() return self.id end
    function city:GetBuildings()
        return {
            HasBuilding = function(_, i) return city.has[Name(i)] == true end,
            GetNumGreatWorkSlots = function(_, i)
                if World.unreadable[city.owner] or not city.has[Name(i)] then return 0 end
                return #(SLOTS[Name(i)] or {})
            end,
            GetGreatWorkInSlot = function(_, i) return city.works[Name(i)] or -1 end,
            GetGreatWorkSlotType = function(_, i, iSlot) return GameInfo.GreatWorkSlotTypes[SLOTS[Name(i)][iSlot + 1]].Index end,
            GetGreatWorkTypeFromIndex = function() return GameInfo.GreatWorks.GREATWORK_RELIC.Index end,
        }
    end
    function city:GetBuildQueue()
        return {
            GetSize = function() return #city.queue end,
            GetAt = function(_, i) return city.queue[i + 1] and Entry(city.queue[i + 1]) end,
            GetCurrentProductionTypeHash = function()
                local s = city.queue[1]
                if not s then return 0 end
                local sTable = s:match('^BUILDING_') and 'Buildings' or s:match('^PROJECT_') and 'Projects' or 'Units'
                return GameInfo[sTable][s].Hash
            end,
        }
    end
    function city:GetGold()
        return { GetPurchaseCost = function(_, iYield) return PRICE[GameInfo.Yields[iYield].YieldType] end }
    end
    table.insert(Players[iOwner].cities, city)
    return city
end

local function NewPlayer(iID, bHuman)
    local p = { id = iID, human = bHuman, cities = {}, balance = { YIELD_GOLD = 1066.5, YIELD_FAITH = 1032.796875 } }
    function p:IsHuman() return self.human end
    function p:IsTurnActive() return self.id == 0 and World.turnActive end
    function p:GetCities()
        local pl = self
        return { Members = function() return ipairs(pl.cities) end }
    end
    function p:GetTreasury()
        local pl = self
        return { GetGoldBalance = function() return pl.balance.YIELD_GOLD end }
    end
    function p:GetReligion()
        local pl = self
        return { GetFaithBalance = function() return pl.balance.YIELD_FAITH end }
    end
    return p
end

local function Load(bNoSecretSocieties)
    World = { handlers = {}, pending = {}, sent = {}, printed = {}, unreadable = {}, turn = 1, turnActive = true }
    Events = EventSet('Events.')
    LuaEvents = EventSet('LuaEvents.')
    print = function(s) table.insert(World.printed, s) end

    local aBuildings = { { BuildingType = PALACE }, { BuildingType = MONUMENT }, { BuildingType = THEATER }, { BuildingType = MANA } }
    if not bNoSecretSocieties then table.insert(aBuildings, { BuildingType = OLD }) end
    GameInfo = {
        Buildings = InfoTable(aBuildings, 'BuildingType'),
        Projects = InfoTable({ { ProjectType = CONVERT_OLD }, { ProjectType = CONVERT_MONUMENT } }, 'ProjectType'),
        Units = InfoTable({ { UnitType = 'UNIT_WARRIOR' }, { UnitType = 'UNIT_BUILDER' }, { UnitType = 'UNIT_SCOUT' } }, 'UnitType'),
        GreatWorks = InfoTable({ { GreatWorkType = 'GREATWORK_RELIC', GreatWorkObjectType = 'GREATWORKOBJECT_RELIC' } }, 'GreatWorkType'),
        GreatWorkSlotTypes = InfoTable({ { GreatWorkSlotType = 'GREATWORKSLOT_PALACE' }, { GreatWorkSlotType = 'GREATWORKSLOT_WRITING' } },
            'GreatWorkSlotType'),
        GreatWork_ValidSubTypes = InfoTable({
            { GreatWorkSlotType = 'GREATWORKSLOT_PALACE', GreatWorkObjectType = 'GREATWORKOBJECT_RELIC' },
        }),
        Yields = InfoTable({ { YieldType = 'YIELD_GOLD' }, { YieldType = 'YIELD_FAITH' } }, 'YieldType'),
    }
    CityProductionDirectives = { TRAIN = 0, CONSTRUCT = 1, PROJECT = 3 }
    CityOperationTypes = { BUILD = 'build', PARAM_INSERT_MODE = 'mode', VALUE_REMOVE_AT = 'removeAt', PARAM_QUEUE_LOCATION = 'at' }
    PlayerOperations = { EXECUTE_SCRIPT = 'script', MOVE_GREAT_WORK = 'move', PARAM_PLAYER_ONE = 'player', PARAM_CITY_SRC = 'src',
        PARAM_CITY_DEST = 'dest', PARAM_BUILDING_SRC = 'srcBuilding', PARAM_BUILDING_DEST = 'destBuilding',
        PARAM_GREAT_WORK_INDEX = 'work', PARAM_SLOT = 'slot' }
    Players = { [0] = NewPlayer(0, true), [1] = NewPlayer(1, false), [2] = NewPlayer(2, true) }
    PlayerManager = { GetAliveIDs = function() return { 0, 1, 2 } end }
    Game = { GetLocalPlayer = function() return 0 end, GetCurrentGameTurn = function() return World.turn end }
    DB = { MakeHash = function(s) return 'hash:' .. s end }

    local function Send(tRequest)
        table.insert(World.sent, tRequest)
        if World.turnActive then table.insert(World.pending, tRequest) end
    end
    UI = { RequestPlayerOperation = function(_, sOp, tParameters) Send({ kind = sOp, p = tParameters }) end }
    CityManager = {
        GetCity = function(iOwner, iID)
            for _, city in ipairs(Players[iOwner].cities) do
                if city.id == iID then return city end
            end
        end,
        RequestOperation = function(city, _, tParameters)
            Send({ kind = 'removeAt', city = city, at = tParameters[CityOperationTypes.PARAM_QUEUE_LOCATION] })
        end,
    }
    dofile(SCRIPT)
end

local function Production(city)
    Fire('Events.CityProductionChanged', city.owner, city.id)
    Fire('Events.CityProductionQueueChanged', city.owner, city.id)
end

-- Applies the requests sent so far, in order, then raises what they changed.
local function Flush()
    local aBatch, aRaise = World.pending, {}
    World.pending = {}
    for _, r in ipairs(aBatch) do
        if r.kind == 'removeAt' then
            if r.city.queue[r.at + 1] then
                table.remove(r.city.queue, r.at + 1)
                table.insert(aRaise, function() Production(r.city) end)
            end
        elseif r.kind == 'move' then
            local src, dest = CityManager.GetCity(0, r.p.src), CityManager.GetCity(0, r.p.dest)
            local sFrom = GameInfo.Buildings[r.p.srcBuilding].BuildingType
            local sTo = GameInfo.Buildings[r.p.destBuilding].BuildingType
            if src.works[sFrom] == r.p.work then
                src.works[sFrom], dest.works[sTo] = dest.works[sTo], r.p.work
                table.insert(aRaise, function() Fire('Events.GreatWorkMoved') end)
            end
        elseif r.p.OnStart == 'TsoDCE_ObeliskBlocked' and (r.p.Remove == 1 or r.p.Gold) then
            -- The gameplay side, as far as this script can see it. Refunds are tested in run_tests.lua.
            local city = CityManager.GetCity(r.p.OwnerID or 0, r.p.CityID)
            if city and city.has[MANA] then city.has[OLD], city.works[OLD] = nil, nil end
        end
    end
    for _, f in ipairs(aRaise) do f() end
    Fire('Events.GameCoreEventPublishComplete')
end

local function Settle()
    for _ = 1, 10 do
        if #World.pending == 0 then return end
        Flush()
    end
end

local function TurnBegin()
    World.turn, World.turnActive = World.turn + 1, true
    Fire('Events.LocalPlayerTurnBegin')
end

local function LoadScreen() Fire('Events.LoadScreenClose') end

local function Sent(fMatch)
    local a = {}
    for _, r in ipairs(World.sent) do
        if fMatch(r) then table.insert(a, r) end
    end
    return a
end
local function Removals() return Sent(function(r) return r.kind == 'removeAt' end) end
local function Moves() return Sent(function(r) return r.kind == 'move' end) end
local function Scripts(sOnStart) return Sent(function(r) return r.kind == 'script' and r.p.OnStart == sOnStart end) end
local function NoSlots()
    return Sent(function(r) return r.kind == 'script' and r.p.OnStart == 'TsoDCE_ObeliskNoSlot' and r.p.Text == nil end)
end
local function Kept()
    return Sent(function(r) return r.kind == 'script' and r.p.Text == 'LOC_TSOD_CE_OBELISK_WORK_KEPT' end)
end
-- Requests to remove an Old God Obelisk.
local function Demolitions() return Sent(function(r) return r.kind == 'script' and r.p.Remove == 1 end) end
-- What the requests ask to be paid back, as 'YIELD:amount'.
local function Claims()
    local a = {}
    for _, r in ipairs(Scripts('TsoDCE_ObeliskBlocked')) do
        if r.p.Yield then table.insert(a, r.p.Yield .. ':' .. r.p.Amount) end
        if r.p.Gold then table.insert(a, 'YIELD_GOLD:' .. r.p.Gold) end
    end
    return table.concat(a, ' ')
end
local function Queue(city) return table.concat(city.queue, ',') end

local function test(sName, f)
    local bOk, sError = pcall(f)
    if not bOk then check(false, sName .. ' raised ' .. tostring(sError)) end
end

-- Queue removals ------------------------------------------------------------------
test('queue', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true }, { OLD, 'UNIT_WARRIOR', 'UNIT_BUILDER' })
    Production(city)
    Fire('Events.GreatWorkMoved')
    Fire('Events.LocalPlayerTurnBegin')
    Production(city)
    check(#Removals() == 1, 'queue: repeated events before the removal lands send one request, sent ' .. #Removals())
    check(#Scripts('TsoDCE_ObeliskBlocked') == 1 and #Demolitions() == 0, 'queue: one BLOCKED notice that removes no building')
    Settle()
    check(Queue(city) == 'UNIT_WARRIOR,UNIT_BUILDER', 'queue: only the Old God Obelisk leaves, got ' .. Queue(city))
end)

test('other city', function()
    Load()
    local stuck = AddCity(0, 10, { [MANA] = true }, { OLD, 'UNIT_WARRIOR', 'UNIT_BUILDER' })
    local other = AddCity(0, 11, {}, { 'UNIT_SCOUT' })
    Production(stuck)
    Production(other)
    Production(other)
    check(#Removals() == 1, 'other city: its production events do not repeat the removal, sent ' .. #Removals())
    Settle()
    check(Queue(stuck) == 'UNIT_WARRIOR,UNIT_BUILDER' and Queue(other) == 'UNIT_SCOUT',
        'other city: the stuck queue keeps its later items, got ' .. Queue(stuck))
end)

test('queued again', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true }, { OLD })
    Production(city)
    Settle()
    city.queue = { OLD }
    Production(city)
    Settle()
    check(#Removals() == 2 and Queue(city) == '', 'queued again: the same queue later in the turn is handled again')
end)

test('outside the turn', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true }, { OLD, 'UNIT_WARRIOR' })
    World.turnActive = false
    Production(city)
    Fire('Events.GreatWorkMoved')
    check(#World.sent == 0, 'turn: nothing is sent outside the local turn')
    TurnBegin()
    Settle()
    check(#Removals() == 1 and Queue(city) == 'UNIT_WARRIOR', 'turn: handled at the next local turn')
end)

test('lost request', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true }, { OLD, 'UNIT_WARRIOR' })
    Production(city)
    World.pending = {}
    TurnBegin()
    Settle()
    check(Queue(city) == 'UNIT_WARRIOR', 'turn: a request that never landed is sent again next turn')
    Load()
    city = AddCity(0, 10, { [MANA] = true }, { OLD, 'UNIT_WARRIOR' })
    Production(city)
    World.pending = {}
    LoadScreen()
    Settle()
    check(Queue(city) == 'UNIT_WARRIOR', 'load: in-flight state is cleared')
end)

test('mana appears late', function()
    Load()
    local city = AddCity(0, 10, {}, { OLD, 'UNIT_WARRIOR' })
    Production(city)
    check(#Removals() == 0, 'late mana: nothing to block without the Magic Obelisk')
    city.has[MANA] = true
    Fire('Events.BuildingAddedToMap')
    Fire('Events.GameCoreEventPublishComplete')
    Settle()
    check(Queue(city) == 'UNIT_WARRIOR', 'late mana: the queued Old God Obelisk leaves once the Magic Obelisk shows up')
end)

-- Conversion projects ----------------------------------------------------------------
test('full slots', function()
    for _, sProject in ipairs({ CONVERT_OLD, CONVERT_MONUMENT }) do
        Load()
        local city = AddCity(0, 10, { [PALACE] = 1, [OLD] = 2, [MONUMENT] = true }, { sProject, 'UNIT_WARRIOR', 'UNIT_BUILDER' })
        Production(city)
        Production(city)
        Fire('Events.GreatWorkMoved')
        check(#Removals() == 1 and #NoSlots() == 1, 'no slot: one withdrawal and one notice for ' .. sProject)
        Settle()
        check(Queue(city) == 'UNIT_WARRIOR,UNIT_BUILDER', 'no slot: later items stay, got ' .. Queue(city))
        check(city.works[OLD] == 2 and #Moves() == 0, 'no slot: the work stays where it is')
    end
end)

test('one move', function()
    for _, sProject in ipairs({ CONVERT_OLD, CONVERT_MONUMENT }) do
        Load()
        local city = AddCity(0, 10, { [OLD] = 7, [MONUMENT] = true }, { sProject })
        local dest = AddCity(0, 11, { [PALACE] = true }, {})
        Production(city)
        Production(city)
        Fire('Events.GreatWorkCreated')
        check(#Moves() == 1, 'move: one request per work for ' .. sProject .. ', sent ' .. #Moves())
        check(#NoSlots() == 0 and #Removals() == 0, 'move: no "no slot" while the move is on its way')
        Settle()
        check(dest.works[PALACE] == 7 and city.works[OLD] == nil and Queue(city) == sProject,
            'move: the work arrives and the project goes on')
    end
end)

test('two cities, one slot', function()
    Load()
    local a = AddCity(0, 10, { [OLD] = 1 }, { CONVERT_OLD })
    local b = AddCity(0, 11, { [OLD] = 2 }, { CONVERT_OLD, 'UNIT_WARRIOR' })
    local c = AddCity(0, 12, { [PALACE] = true }, {})
    Production(a)
    Production(b)
    Production(a)
    Production(b)
    check(#Moves() == 1 and #Removals() == 1 and #NoSlots() == 1,
        'competing: one move and one withdrawal, got ' .. #Moves() .. ' and ' .. #Removals())
    Settle()
    check(c.works[PALACE] == 1 and b.works[OLD] == 2, 'competing: neither work is swapped back or lost')
    check(Queue(a) == CONVERT_OLD and Queue(b) == 'UNIT_WARRIOR', 'competing: only the city without a slot is withdrawn')
end)

test('leaving destinations', function()
    local aCases = {
        { { [OLD] = true }, { CONVERT_OLD }, 'one about to be consumed' },
        { { [OLD] = true, [MONUMENT] = true }, { CONVERT_MONUMENT }, 'one in a city upgrading its Monument' },
        { { [OLD] = true, [MANA] = true }, {}, 'one beside a Magic Obelisk' },
    }
    for _, case in ipairs(aCases) do
        Load()
        local city = AddCity(0, 10, { [OLD] = 1 }, { CONVERT_OLD })
        AddCity(0, 11, case[1], case[2])
        Production(city)
        check(#Moves() == 0 and #NoSlots() == 1, 'destination: not ' .. case[3])
    end
end)

-- Both obelisks in one city --------------------------------------------------------
test('coexist empty', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true, [OLD] = true }, {})
    TurnBegin()
    Fire('Events.GreatWorkMoved')
    Fire('Events.GreatWorkCreated')
    check(#Demolitions() == 1 and Demolitions()[1].p.OwnerID == nil and Claims() == '', 'coexist: one plain removal request')
    Settle()
    check(not city.has[OLD] and city.has[MANA], 'coexist: the empty Old God Obelisk goes')
end)

test('coexist with work', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true, [OLD] = 5 }, {})
    local dest = AddCity(0, 11, { [PALACE] = true }, {})
    TurnBegin()
    check(#Moves() == 1 and #Demolitions() == 0, 'coexist: the work moves before any removal request')
    Settle()
    check(dest.works[PALACE] == 5 and not city.has[OLD] and #Demolitions() == 1, 'coexist: moved, then removed once')
end)

test('coexist without a slot', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true, [OLD] = 5, [PALACE] = 6 }, {})
    TurnBegin()
    Fire('Events.GreatWorkMoved')
    Fire('Events.CityProductionCompleted')
    Fire('Events.GameCoreEventPublishComplete')
    Settle()
    check(#Kept() == 1 and #Demolitions() == 0 and city.works[OLD] == 5 and city.has[OLD],
        'coexist: with no slot both stay and the notice shows once, shown ' .. #Kept())
    TurnBegin()
    check(#Kept() == 2, 'coexist: once more the next turn')
end)

test('great person', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true }, {})
    LoadScreen()
    -- In game the activation arrives first, the granted building afterwards.
    Fire('Events.UnitGreatPersonActivated', 0)
    city.has[OLD] = true
    Fire('Events.BuildingAddedToMap')
    Fire('Events.CityProductionCompleted')
    Fire('Events.GameCoreEventPublishComplete')
    Settle()
    check(not city.has[OLD] and #Demolitions() == 1, 'great person: the extra Old God Obelisk is removed')
end)

test('production completes', function()
    Load()
    local city = AddCity(0, 10, { [MANA] = true }, {})
    LoadScreen()
    city.has[OLD] = true
    Fire('Events.CityProductionCompleted')
    Fire('Events.GameCoreEventPublishComplete')
    Settle()
    check(not city.has[OLD] and #Demolitions() == 1, 'completion: a produced Old God Obelisk is removed in the same turn')
end)

test('after the Monument project', function()
    Load()
    local city = AddCity(0, 10, { [OLD] = true, [MONUMENT] = true }, { CONVERT_MONUMENT })
    LoadScreen()
    city.has[MANA], city.has[MONUMENT], city.queue = true, nil, {}
    Fire('Events.BuildingAddedToMap')
    check(#Demolitions() == 0, 'upgrade: a new building is judged after the event batch')
    Fire('Events.GameCoreEventPublishComplete')
    Settle()
    check(not city.has[OLD] and city.has[MANA], 'upgrade: the empty Old God Obelisk goes after the project')
end)

test('AI cities', function()
    Load()
    local empty = AddCity(1, 20, { [MANA] = true, [OLD] = true }, {})
    local full = AddCity(1, 21, { [MANA] = true, [OLD] = 9 }, {})
    AddCity(1, 22, { [OLD] = true }, {})
    AddCity(2, 30, { [MANA] = true, [OLD] = true }, {})
    AddCity(0, 10, { [PALACE] = true }, {})
    TurnBegin()
    local a = Demolitions()
    check(#a == 1 and a[1].p.OwnerID == 1 and a[1].p.CityID == 20, 'AI: only its empty one, with OwnerID')
    Settle()
    check(not empty.has[OLD] and full.has[OLD] and full.works[OLD] == 9 and #Moves() == 0, 'AI: one holding a work is left alone')
    Load()
    AddCity(1, 20, { [MANA] = true, [OLD] = true }, {})
    LoadScreen()
    check(#Demolitions() == 1, 'AI: evaluated at load too')
    Load()
    AddCity(1, 20, { [MANA] = true, [OLD] = 9 }, {})
    World.unreadable[1] = true
    TurnBegin()
    check(#Demolitions() == 0, 'AI: slots that cannot be read are not empty')
end)

-- Purchases ----------------------------------------------------------------------
-- tOptions: balanceLast, addedLast, split (the batch ends before the purchase is reported), silent (nothing paid)
local function Purchase(city, sYield, tOptions)
    tOptions = tOptions or {}
    if not tOptions.silent then Players[0].balance[sYield] = Players[0].balance[sYield] - PRICE[sYield] end
    city.has[OLD] = true
    local sEvent = sYield == 'YIELD_GOLD' and 'Events.TreasuryChanged' or 'Events.FaithChanged'
    local function Balance()
        if not tOptions.silent then Fire(sEvent, 0, 0, Players[0].balance[sYield]) end
    end
    local function Added() Fire('Events.BuildingAddedToMap', 0, 0, GameInfo.Buildings[OLD].Index, 0) end
    local function Bought()
        Fire('Events.CityMadePurchase', 0, city.id, 0, 0, DB.MakeHash('BUILDING'), GameInfo.Buildings[OLD].Index)
    end
    if not tOptions.addedLast then Added() end
    if tOptions.split then Fire('Events.GameCoreEventPublishComplete') end
    if tOptions.balanceLast then Bought(); Balance() else Balance(); Bought() end
    if tOptions.addedLast then Added() end
    Fire('Events.GameCoreEventPublishComplete')
end

local function Shop()
    Load()
    local city = AddCity(0, 10, { [MANA] = true }, {})
    LoadScreen()
    return city
end

test('purchases', function()
    for _, sYield in ipairs({ 'YIELD_GOLD', 'YIELD_FAITH' }) do
        for _, bBalanceLast in ipairs({ false, true }) do
            for _, bAddedLast in ipairs({ false, true }) do
                local city = Shop()
                Purchase(city, sYield, { balanceLast = bBalanceLast, addedLast = bAddedLast })
                local sCase = sYield .. (bBalanceLast and ', balance event last' or ', balance event first')
                    .. (bAddedLast and ', building added last' or '')
                check(Claims() == sYield .. ':' .. PRICE[sYield], 'purchase: refunds what was paid (' .. sCase .. '), got ' .. Claims())
                check(#Scripts('TsoDCE_ObeliskBlocked') == 1 and #Demolitions() == 1,
                    'purchase: one request, carrying the removal and the refund (' .. sCase .. ')')
                Settle()
                check(not city.has[OLD] and #Demolitions() == 1, 'purchase: removed (' .. sCase .. ')')
            end
        end
    end
end)

test('purchase after the batch ended', function()
    local city = Shop()
    Purchase(city, 'YIELD_FAITH', { split = true })
    check(Claims() == 'YIELD_FAITH:120', 'purchase: the refund is sent although a plain removal went first, got ' .. Claims())
end)

test('repeated purchases', function()
    local city = Shop()
    Purchase(city, 'YIELD_FAITH')
    Settle()
    Purchase(city, 'YIELD_GOLD', { balanceLast = true })
    Settle()
    Purchase(city, 'YIELD_FAITH', { balanceLast = true })
    Settle()
    check(Claims() == 'YIELD_FAITH:120 YIELD_GOLD:240 YIELD_FAITH:120', 'purchase: each one is matched on its own, got ' .. Claims())
end)

test('earlier spending', function()
    for _, bBalanceLast in ipairs({ false, true }) do
        local city = Shop()
        Players[0].balance.YIELD_GOLD = Players[0].balance.YIELD_GOLD - 240
        Fire('Events.TreasuryChanged', 0, 0, Players[0].balance.YIELD_GOLD)
        LuaEvents.ProductionPanel_ListModeChanged(3)
        Purchase(city, 'YIELD_FAITH', { balanceLast = bBalanceLast })
        check(Claims() == 'YIELD_FAITH:120', 'purchase: gold spent earlier does not turn it into a gold refund, got ' .. Claims())
    end
end)

test('panel fallback', function()
    for iMode, sYield in pairs({ [2] = 'YIELD_GOLD', [3] = 'YIELD_FAITH' }) do
        local city = Shop()
        LuaEvents.ProductionPanel_ListModeChanged(iMode)
        Purchase(city, sYield, { silent = true })
        check(Claims() == sYield .. ':' .. PRICE[sYield], 'purchase: the panel tab decides when the balances cannot, got ' .. Claims())
    end
end)

test('unknown currency', function()
    local city = Shop()
    LuaEvents.ProductionPanel_ListModeChanged(1)
    Purchase(city, 'YIELD_FAITH', { silent = true })
    check(Claims() == '' and #Demolitions() == 1, 'purchase: unknown currency removes without a refund, got ' .. Claims())
    check(#World.printed == 1, 'purchase: and says so in the log')
end)

test('no faith price', function()
    local city = Shop()
    PRICE.YIELD_FAITH = 0
    Purchase(city, 'YIELD_GOLD', { balanceLast = true })
    PRICE.YIELD_FAITH = 120
    check(Claims() == 'YIELD_GOLD:240', 'purchase: an unchanged balance does not match a zero price, got ' .. Claims())
end)

test('other purchases', function()
    local city = Shop()
    city.has[OLD] = true
    Fire('Events.CityMadePurchase', 0, city.id, 0, 0, DB.MakeHash('UNIT'), GameInfo.Buildings[OLD].Index)
    check(#World.sent == 0, 'purchase: a unit with the same index is not the Old God Obelisk')
    Load()
    city = AddCity(0, 10, {}, {})
    LoadScreen()
    Purchase(city, 'YIELD_FAITH')
    Settle()
    check(#World.sent == 0 and city.has[OLD], 'purchase: a city without the Magic Obelisk keeps it')
end)

test('no Secret Societies', function()
    Load(true)
    check(next(World.handlers) == nil, 'mode off: the script registers nothing')
end)

say(string.format('%d passed, %d failed', passes, failures))
os.exit(failures == 0 and 0 or 1)
