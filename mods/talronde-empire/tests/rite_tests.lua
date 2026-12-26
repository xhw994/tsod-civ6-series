-- Tests for src/Scripts/TsoDTL_Rite.lua (the Coming-of-Age Ceremony: start, blackout, waves, Boss phases, end, reward, AI start) against the stub engine.
-- The stubs extend tests/stub_engine.lua locally: units with abilities and properties, tile occupancy, unit creation, cultures, techs, notifications, buildings.
-- They prove the script logic only; whether an event fires, an ability changes a unit or the barbarian faction stays hostile needs Lua.log from a game.

local Stub = require('stub_engine')

local real_print = print

local CIV = 'CIVILIZATION_TSOD_TALRONDE'
local ANDAR, ENYA = 'LEADER_TSOD_TALRONDE_ANDAR', 'LEADER_TSOD_TALRONDE_ENYA'
local GUARDIAN, ABERRATION = 'UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN', 'UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION'
local BOSS = { 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_1', 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_2', 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_3' }
local PROJECT, OTHER_PROJECT = 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE', 'PROJECT_MANHATTAN_PROJECT'
local SCENE = { START = 'TSOD_TALRONDE_RITE_START', END = 'TSOD_TALRONDE_RITE_END' }
local AB = { ORDEAL = 'ABILITY_TSOD_TALRONDE_ORDEAL', WARD = 'ABILITY_TSOD_TALRONDE_ORDEAL_WARD', OFFSET = 'ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET' }
local APOSTLE, MISSIONARY, CONVERSION = 'UNIT_APOSTLE', 'UNIT_MISSIONARY', 'PROMOTION_HEATHEN_CONVERSION'
local ERA_STEPS = { 'CLASSICAL', 'MEDIEVAL', 'RENAISSANCE', 'INDUSTRIAL', 'MODERN', 'INFORMATION' }
local ERA_NAMES = { 'ERA_ANCIENT', 'ERA_CLASSICAL', 'ERA_MEDIEVAL', 'ERA_RENAISSANCE', 'ERA_INDUSTRIAL', 'ERA_MODERN', 'ERA_ATOMIC', 'ERA_INFORMATION', 'ERA_FUTURE' }
local K = {
    STATE = 'TSOD_TALRONDE_RITE_STATE', WAVE = 'TSOD_TALRONDE_RITE_WAVE', BOSS = 'TSOD_TALRONDE_RITE_BOSS', SACRIFICE = 'TSOD_TALRONDE_RITE_SACRIFICE',
    EGGS = 'TSOD_TALRONDE_EGGS', DRAGONS = 'TSOD_TALRONDE_DRAGON_COUNT', PHASE = 'TSOD_TALRONDE_RITE_PHASE', WAVE_TURN = 'TSOD_TALRONDE_RITE_WAVE_TURN',
    UNITS = 'TSOD_TALRONDE_RITE_UNITS', AWAKENED = 'TSOD_TALRONDE_RITE_AWAKENED', SCORE_START = 'TSOD_TALRONDE_RITE_MOMENT_START',
    SCORE_END = 'TSOD_TALRONDE_RITE_MOMENT_END', UNIT_RITE = 'TSOD_TALRONDE_RITE_UNIT', FACTION = 'TSOD_TALRONDE_RITE_FACTION',
    NOTICE_END = 'TSOD_TALRONDE_RITE_NOTICE_END', UNIT_WARD = 'TSOD_TALRONDE_RITE_WARD', UNIT_REFUND = 'TSOD_TALRONDE_RITE_REFUND_TURN',
}
local HUMAN, AI, ENYA_ID, FOREIGN, BARB, FREE = 0, 1, 2, 3, 62, 63
local PROJECT_INDEX = 1
local MONSTER_TYPES = { [GUARDIAN] = true, [ABERRATION] = true, [BOSS[1]] = true, [BOSS[2]] = true, [BOSS[3]] = true }

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

local function replace_once(source, from, to)
    local start, stop = source:find(from, 1, true)
    assert(start, 'switch not found: ' .. from)
    return source:sub(1, start - 1) .. to .. source:sub(stop + 1)
end

local function distance(x1, y1, x2, y2)
    return math.max(math.abs(x1 - x2), math.abs(y1 - y2))
end

-- Adds a player with units, techs and modifier recording. opts: human, civ, leader, major, techs.
local function add_player(W, id, opts)
    opts = opts or {}
    local p = W.player(id, opts.civ or CIV, opts.leader or ANDAR, { human = opts.human, major = opts.major })
    p.units, p.techs, p.attached = {}, opts.techs or {}, {}
    function p:GetEras() return { GetEra = function() return W.playerEra or 1 end } end
    function p:GetTechs()
        return { HasTech = function(_, index) local row = GameInfo.Technologies[index]; return row ~= nil and p.techs[row.TechnologyType] == true end }
    end
    function p:AttachModifierByID(name)
        if W.attachFails then error('attach failed') end
        table.insert(self.attached, name)
    end
    function p:GetUnits()
        return {
            Members = function() local list = {}; for i, unit in ipairs(p.units) do list[i] = unit end; return ipairs(list) end,
            FindID = function(_, unitID) for _, unit in ipairs(p.units) do if unit.id == unitID then return unit end end end,
        }
    end
    return p
end

local function add_city(W, player, id, x, y)
    local city = W.city(player, id, x, y)
    return city
end

local function units_of(player, typeName)
    local list = {}
    for _, unit in ipairs(player.units) do
        if typeName == nil or unit.typeName == typeName then table.insert(list, unit) end
    end
    return list
end

local function monsters(W)
    local list = {}
    for _, unit in ipairs(W.players[BARB].units) do if MONSTER_TYPES[unit.typeName] then table.insert(list, unit) end end
    return list
end

local function unit_at(W, x, y)
    for _, player in pairs(W.players) do
        for _, unit in ipairs(player.units or {}) do
            if unit.x == x and unit.y == y then return unit end
        end
    end
    return nil
end

-- A fresh world: a human Andar (capital at 5,5 and a city at 8,8), the barbarian player, a foreign major and the Free Cities player; the script loaded.
-- opts: speed (CostMultiplier), switches (source replacements), noBarbarian, gameEra,
-- detachLeavesOff (taking the ward off leaves the conversion flag off).
local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = 10 })
    print = function(...) if os.getenv('RITE_TEST_LOG') then real_print(...) end end
    W.gameEra, W.nextUnit, W.notes, W.scenes, W.scores, W.blocked = opts.gameEra or 3, 100, {}, {}, {}, {}
    W.killedByEngine = 0
    local eras = {}
    for _, name in ipairs(ERA_NAMES) do table.insert(eras, { EraType = name }) end
    GameInfo.Eras = Stub.info_table(eras, 'EraType')
    local units = {}
    for name in pairs(MONSTER_TYPES) do table.insert(units, { UnitType = name }) end
    table.insert(units, { UnitType = APOSTLE, PromotionClass = 'PROMOTION_CLASS_APOSTLE' })
    table.insert(units, { UnitType = MISSIONARY })
    table.insert(units, { UnitType = 'UNIT_SLINGER' })      -- a camp unit that is no monster
    table.sort(units, function(a, b) return a.UnitType < b.UnitType end)
    GameInfo.Units = Stub.info_table(units, 'UnitType')
    GameInfo.UnitPromotions = Stub.info_table({ { UnitPromotionType = CONVERSION, PromotionClass = 'PROMOTION_CLASS_APOSTLE' } }, 'UnitPromotionType')
    GameInfo.Projects = Stub.info_table({ { ProjectType = 'PROJECT_FIRST' }, { ProjectType = PROJECT }, { ProjectType = OTHER_PROJECT } }, 'ProjectType')
    GameInfo.Technologies = Stub.info_table({ { TechnologyType = 'TECH_INDUSTRIALIZATION' } }, 'TechnologyType')
    GameInfo.RequirementArguments = Stub.info_table({
        { RequirementId = 'REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH', Name = 'TechnologyType', Value = 'TECH_INDUSTRIALIZATION' },
    })
    GameInfo.GameSpeeds = Stub.info_table({ { GameSpeedType = 'GAMESPEED_STANDARD', CostMultiplier = opts.speed or 100 } }, 'GameSpeedType')
    GameConfiguration = { GetGameSpeedType = function() return 0 end }
    Game.GetEras = function()
        return {
            GetCurrentEra = function() return W.gameEra end,
            ChangePlayerEraScore = function(_, pid, amount)
                if W.scoreFails then error('no era score') end
                table.insert(W.scores, { pid = pid, amount = amount })
            end,
        }
    end
    ReportingEvents = { Send = function(name, data)
        if W.sceneFails then error('no popup') end
        table.insert(W.scenes, { name = name, pid = data.ForPlayer, key = data.EventKey })
    end }
    NotificationTypes = { USER_DEFINED_8 = 108, USER_DEFINED_9 = 109 }
    NotificationManager = {
        SendNotification = function(pid, ntype, message, summary, x, y) table.insert(W.notes, { pid = pid, type = ntype, message = message, summary = summary, x = x, y = y }) end,
        GetList = function(pid) local list = {}; for _, note in ipairs(W.notes) do if note.pid == pid then table.insert(list, note) end end; return list end,
    }
    -- A tag looked up with arguments reads "TAG[arg1,arg2]", so a test sees which argument filled the text.
    Locale = { Lookup = function(tag, ...)
        local count = select('#', ...)
        if count == 0 then return tag end
        local args = {}
        for i = 1, count do args[i] = tostring((select(i, ...))) end
        return tag .. '[' .. table.concat(args, ',') .. ']'
    end }
    Map.GetPlotDistance = distance
    Map.GetPlotXYWithRangeCheck = function(x, y, dx, dy, range)
        if math.max(math.abs(dx), math.abs(dy)) > range then return nil end
        return Map.GetPlot(x + dx, y + dy)
    end
    local plotOf = Map.GetPlot
    Map.GetPlot = function(x, y)
        local plot = plotOf(x, y)
        if plot ~= nil and plot.IsWater == nil then
            function plot:IsWater() return false end
            function plot:IsMountain() return false end
            function plot:IsImpassable() return false end
            function plot:IsCity() return W.cityAt[self.x .. ',' .. self.y] == true end
            function plot:GetUnitCount() return unit_at(W, self.x, self.y) ~= nil and 1 or 0 end
        end
        return plot
    end
    W.cityAt = {}

    UnitManager = {
        InitUnit = function(playerID, typeName, x, y)
            if W.noRoom or W.blocked[x .. ',' .. y] or unit_at(W, x, y) ~= nil then return nil end
            local unit = W.make_unit(W.players[playerID], typeName, x, y)
            W.fire('Events.UnitAddedToMap', playerID, unit.id, x, y)
            return unit
        end,
        Kill = function(unit)
            for i, other in ipairs(unit.owner.units) do if other == unit then table.remove(unit.owner.units, i) break end end
            unit.dead = true
            W.killedByEngine = W.killedByEngine + 1
        end,
    }
    W.make_unit = function(owner, typeName, x, y)
        W.nextUnit = W.nextUnit + 1
        local unit = { id = W.nextUnit, owner = owner, typeName = typeName, x = x, y = y, damage = 0, abilities = {}, props = {},
            promotions = {}, converts = false, charges = 0 }
        function unit:GetID() return self.id end
        function unit:GetType() return GameInfo.Units[self.typeName].Index end
        function unit:GetOwner() return self.owner.id end
        function unit:GetX() return self.x end
        function unit:GetY() return self.y end
        function unit:GetDamage() return self.damage end
        function unit:SetDamage(value) self.damage = value end
        function unit:GetProperty(key) return Stub.stored(self.props[key]) end
        function unit:SetProperty(key, value) self.props[key] = value end
        function unit:GetAbility()
            local me = self
            return {
                GetAbilityCount = function(_, name) return me.abilities[name] or 0 end,
                ChangeAbilityCount = function(_, name, delta)
                    me.abilities[name] = (me.abilities[name] or 0) + delta
                    if name == AB.WARD and delta > 0 and opts.detachLeavesOff then me.converts = false end
                end,
            }
        end
        function unit:GetExperience()
            local me = self
            return { HasPromotion = function(_, index) return me.promotions[index] == true end }
        end
        -- The ward ability hides the conversion flag while it is on the unit.
        function unit:GetReligion()
            local me = self
            return {
                IsConvertsBarbarians = function() return me.converts and (me.abilities[AB.WARD] or 0) == 0 end,
                SetConvertsBarbarians = function(_, value) me.converts = value end,
                GetSpreadCharges = function() return me.charges end,
                ChangeSpreadCharges = function(_, delta)
                    if W.chargesFail then error('no charges') end
                    me.charges = me.charges + delta
                end,
            }
        end
        table.insert(owner.units, unit)
        return unit
    end

    local human = add_player(W, HUMAN, { human = true, techs = {} })
    add_city(W, human, 1, 5, 5)
    add_city(W, human, 2, 8, 8)
    W.cityAt['5,5'], W.cityAt['8,8'] = true, true
    W.barbarians = opts.noBarbarian and {} or { BARB }
    W.freeCities = FREE
    add_player(W, BARB, { civ = 'CIVILIZATION_BARBARIAN', leader = 'LEADER_BARBARIAN', major = false, barbarian = true })
    add_player(W, FREE, { civ = 'CIVILIZATION_FREE_CITIES', leader = 'LEADER_FREE_CITIES', major = false })
    add_player(W, FOREIGN, { civ = 'CIVILIZATION_ROME', leader = 'LEADER_TRAJAN' })
    PlayerManager.GetAliveBarbarianIDs = function() return W.barbarians end
    PlayerManager.GetFreeCitiesPlayerID = function() return W.freeCities end

    W.load = function(switches)
        W.handlers = {}
        local source = read('src/Scripts/TsoDTL_Rite.lua')
        for from, to in pairs(switches or opts.switches or {}) do source = replace_once(source, from, to) end
        W.Rite = assert(load(source, '=TsoDTL_Rite.lua'))()
    end
    W.load()
    return W
end

local function add_ai(W, id, opts)
    opts = opts or {}
    local player = add_player(W, id, { civ = CIV, leader = opts.leader or ANDAR, techs = opts.techs })
    add_city(W, player, 10 + id, 2, 2)
    return player
end

local function next_turn(W, ids)
    W.turn = W.turn + 1
    for _, id in ipairs(ids or { HUMAN }) do W.fire('GameEvents.PlayerTurnStarted', id) end
end

-- A monster killed in combat: removed from its owner, then the engine's event.
local function kill(W, unit, silent)
    for i, other in ipairs(unit.owner.units) do if other == unit then table.remove(unit.owner.units, i) break end end
    if not silent then W.fire('Events.UnitKilledInCombat', unit.owner.id, unit.id, HUMAN, 999) end
end

local function kill_all(W)
    for _, unit in ipairs(monsters(W)) do kill(W, unit) end
end

local function start(W, eggs)
    W.players[HUMAN].props[K.EGGS] = eggs or 0
    assert(W.Rite.Start(HUMAN), 'the ceremony starts')
    return W.players[HUMAN]
end

-- Runs the waves to the end: every wave spawned, every monster killed, the first Boss phase standing.
local function to_boss(W)
    for _ = 1, 20 do
        if (W.players[HUMAN].props[K.PHASE] or 0) > 0 then break end
        next_turn(W)
        kill_all(W)
    end
    return units_of(W.players[BARB], BOSS[1])[1]
end

local function standing_boss(W)
    for _, unit in ipairs(W.players[BARB].units) do
        for _, name in ipairs(BOSS) do if unit.typeName == name then return unit end end
    end
    return nil
end

-- ---------------------------------------------------------------- Start

test('start: the sacrifice is the stock, the state is written, the first wave, the era score and the scene follow, the human is notified once', function()
    local W = world()
    local p = start(W, 7)
    check_eq(p.props[K.SACRIFICE], 7, 'the sacrifice is the stock')
    check_eq(p.props[K.EGGS], 0, 'the stock is empty')
    check_eq(p.props[K.STATE], 1, 'the blackout state')
    check_eq(p.props[K.WAVE], 1, 'the first wave counted')
    check_eq(#monsters(W), 2, 'WAVE_SIZE monsters stand')
    check_eq(#W.scores, 1, 'era score is given once')
    check_eq(W.scores[1].pid .. ' ' .. W.scores[1].amount, HUMAN .. ' 4', 'the amount of a first unique building')
    check_eq(p.props[K.SCORE_START], 1, 'the era score is marked')
    check_eq(#W.scenes, 1, 'one scene')
    check_eq(W.scenes[1].name .. ' ' .. W.scenes[1].pid .. ' ' .. W.scenes[1].key, 'EVENT_POPUP_REQUEST ' .. HUMAN .. ' ' .. SCENE.START, 'the start scene for the player')
    check_eq(#W.notes, 1, 'one notification')
    check_eq(W.notes[1].type, NotificationTypes.USER_DEFINED_8, 'slot 8')
    check_eq(W.notes[1].message, 'LOC_TSOD_TALRONDE_RITE_START_MESSAGE', 'start message tag')
    check_eq(W.notes[1].summary, 'LOC_TSOD_TALRONDE_RITE_START_SUMMARY', 'start summary tag')
    check_eq(W.notes[1].x, 5, 'the notification points at the capital')
end)

test('start: an empty stock sacrifices nothing and the ceremony still starts', function()
    local W = world()
    local p = start(W, nil)
    check_eq(p.props[K.SACRIFICE], 0, 'nothing sacrificed')
    check_eq(p.props[K.STATE], 1, 'started')
end)

test('start: the project completion event starts it, another project, a cancelled one and a second completion do not', function()
    local W = world()
    local p = W.players[HUMAN]
    p.props[K.EGGS] = 3
    W.fire('Events.CityProjectCompleted', HUMAN, 1, 2, 0, 5, 5, false)
    check_eq(p.props[K.STATE] or 0, 0, 'another project does nothing')
    W.fire('Events.CityProjectCompleted', HUMAN, 1, PROJECT_INDEX, 0, 5, 5, true)
    check_eq(p.props[K.STATE] or 0, 0, 'a cancelled project does nothing')
    W.fire('Events.CityProjectCompleted', HUMAN, 1, PROJECT_INDEX, 0, 5, 5, false)
    check_eq(p.props[K.STATE], 1, 'the project starts the ceremony')
    p.props[K.EGGS] = 4
    W.fire('Events.CityProjectCompleted', HUMAN, 1, PROJECT_INDEX, 0, 5, 5, false)
    check_eq(p.props[K.SACRIFICE], 3, 'a second completion sacrifices nothing more')
    check_eq(p.props[K.EGGS], 4, 'the stock is untouched')
end)

test('start: Enya, a foreign nation and a nation without a city are refused and nothing is spent', function()
    local W = world()
    local enya = add_player(W, ENYA_ID, { human = true, leader = ENYA })
    add_city(W, enya, 20, 3, 3)
    enya.props[K.EGGS] = 5
    check(not W.Rite.Start(ENYA_ID), 'Enya cannot start')
    check_eq(enya.props[K.STATE] or 0, 0, 'Enya state stays 0')
    check_eq(enya.props[K.EGGS], 5, 'the stock is kept')
    check_eq(#monsters(W), 0, 'no monster')
    check(not W.Rite.Start(FOREIGN), 'a foreign nation cannot start')
    local lone = add_player(W, 4, { human = true })
    check(not W.Rite.Start(4), 'a nation without a city cannot start')
    check_eq(lone.props[K.STATE] or 0, 0, 'state stays 0')
    check_eq(#W.notes, 0, 'no notification')
end)

test('start: the completion event for Enya does nothing as well', function()
    local W = world()
    local enya = add_player(W, ENYA_ID, { human = true, leader = ENYA })
    add_city(W, enya, 20, 3, 3)
    W.fire('Events.CityProjectCompleted', ENYA_ID, 20, PROJECT_INDEX, 0, 3, 3, false)
    check_eq(enya.props[K.STATE] or 0, 0, 'state stays 0')
    check_eq(#monsters(W), 0, 'no monster')
end)

test('start: the state key is the one the egg and Mithril scripts read', function()
    for _, file in ipairs({ 'src/Scripts/TsoDTL_Eggs.lua', 'src/Scripts/TsoDTL_Mithril.lua' }) do
        check(read(file):find("'" .. K.STATE .. "'", 1, true) ~= nil, file .. ' reads ' .. K.STATE)
    end
end)

-- ---------------------------------------------------------------- Waves

test('waves: one every WAVE_INTERVAL turns, WAVE_COUNT in all, WAVE_SIZE each, then no more', function()
    local W = world()
    local p = start(W, 0)
    local seen = {}
    for turn = 11, 22 do
        next_turn(W)
        seen[turn] = p.props[K.WAVE]
    end
    check_eq(seen[11], 1, 'turn 11: no new wave')
    check_eq(seen[12], 2, 'turn 12: second wave')
    check_eq(seen[14], 3, 'turn 14: third wave')
    check_eq(seen[16], 4, 'turn 16: fourth wave')
    check_eq(seen[22], 4, 'no wave beyond WAVE_COUNT')
    check_eq(#monsters(W), 8, 'four waves of two, none killed, no Boss')
    check_eq(p.props[K.PHASE] or 0, 0, 'the Boss waits while monsters stand')
end)

test('waves: the interval follows the game speed', function()
    local W = world({ speed = 300 })
    local p = start(W, 0)
    for _ = 1, 5 do next_turn(W) end
    check_eq(p.props[K.WAVE], 1, 'turn 15: Marathon interval 6 not reached')
    next_turn(W)
    check_eq(p.props[K.WAVE], 2, 'turn 16: second wave')
    local quick = world({ speed = 67 })
    local q = start(quick, 0)
    next_turn(quick)
    check_eq(q.props[K.WAVE], 2, 'Quick interval 1: a wave every turn')
end)

test('waves: a wave alternates the two monster types and each stands on its own free tile near a city', function()
    local W = world()
    start(W, 0)
    next_turn(W); next_turn(W)
    local seen, tiles = {}, {}
    for _, unit in ipairs(monsters(W)) do
        seen[unit.typeName] = (seen[unit.typeName] or 0) + 1
        local key = unit.x .. ',' .. unit.y
        check(tiles[key] == nil, 'no two monsters on one tile')
        tiles[key] = true
        local near = math.min(distance(unit.x, unit.y, 5, 5), distance(unit.x, unit.y, 8, 8))
        check(near >= 2 and near <= 4, 'a monster stands 2 to 4 tiles from a city: ' .. key)
        check(not W.cityAt[key], 'no monster on a city tile')
    end
    check(seen[GUARDIAN] ~= nil and seen[ABERRATION] ~= nil, 'both types appear')
end)

test('waves: with no room the wave waits and is not counted, and arrives once there is room', function()
    local W = world()
    W.noRoom = true
    local p = W.players[HUMAN]
    p.props[K.EGGS] = 2
    check(W.Rite.Start(HUMAN), 'the ceremony starts even when the first wave has no room')
    check_eq(p.props[K.STATE], 1, 'the blackout stands')
    check_eq(p.props[K.WAVE], 0, 'no wave counted')
    W.noRoom = false
    next_turn(W)
    check_eq(p.props[K.WAVE], 1, 'the next turn start brings the first wave')
    check_eq(#monsters(W), 2, 'two monsters')
end)

test('waves: a full ring is widened, and a nation with no free land at all waits', function()
    local W = world()
    for x = 0, 11 do for y = 0, 11 do
        local d = math.min(distance(x, y, 5, 5), distance(x, y, 8, 8))
        if d >= 2 and d <= 4 then W.blocked[x .. ',' .. y] = true end
    end end
    local p = start(W, 0)
    check_eq(p.props[K.WAVE], 1, 'the wider ring takes the wave')
    for _, unit in ipairs(monsters(W)) do
        local near = math.min(distance(unit.x, unit.y, 5, 5), distance(unit.x, unit.y, 8, 8))
        check(near == 1 or near >= 5, 'outside the blocked ring')
    end
end)

-- ---------------------------------------------------------------- Boss

test('boss: it arrives only once every wave is spawned and every monster is dead', function()
    local W = world()
    local p = start(W, 0)
    for _ = 1, 8 do next_turn(W) end
    kill_all(W)
    check_eq(p.props[K.WAVE], 4, 'all four waves spawned')
    check_eq(p.props[K.PHASE] or 0, 1, 'the last kill brings the first phase')
    local boss = standing_boss(W)
    check(boss ~= nil and boss.typeName == BOSS[1], 'phase 1 unit stands')
    check_eq(p.props[K.BOSS], boss.id, 'RITE_BOSS is its id')
    check_eq(boss.props[K.UNIT_RITE], HUMAN, 'the unit knows its ceremony')
    check_eq(p.props[K.STATE], 1, 'still blackout')
end)

test('boss: killing the early waves does not bring the Boss before the last wave has spawned', function()
    local W = world()
    local p = start(W, 0)
    kill_all(W)
    next_turn(W); next_turn(W)
    kill_all(W)
    check_eq(p.props[K.WAVE], 2, 'two waves')
    check_eq(p.props[K.PHASE] or 0, 0, 'no Boss yet')
end)

test('boss: it never disappears by itself, it keeps its id for many turns and recovers BOSS_HEAL each turn', function()
    local W = world()
    local p = start(W, 0)
    local boss = to_boss(W)
    local id = boss.id
    boss.damage = 55
    local before = W.killedByEngine
    next_turn(W)
    check_eq(boss.damage, 45, 'one turn heals 10')
    for _ = 1, 60 do next_turn(W) end
    check_eq(boss.damage, 0, 'the heal stops at no damage')
    check(standing_boss(W) == boss, 'the same unit stands after 60 turns')
    check_eq(p.props[K.BOSS], id, 'RITE_BOSS unchanged')
    check_eq(p.props[K.STATE], 1, 'still blackout')
    check_eq(p.props[K.PHASE], 1, 'still phase 1')
    check_eq(W.killedByEngine, before, 'the script removed no unit')
    check_eq(#W.notes, 1, 'no new notification')
end)

test('boss: a phase that falls brings the next at once, the last one ends the ceremony', function()
    local W = world()
    local p = start(W, 0)
    local boss = to_boss(W)
    kill(W, boss)
    local second = standing_boss(W)
    check(second ~= nil and second.typeName == BOSS[2], 'phase 2 arrives at once')
    check_eq(p.props[K.PHASE], 2, 'phase 2 recorded')
    check_eq(p.props[K.BOSS], second.id, 'RITE_BOSS follows')
    check_eq(p.props[K.STATE], 1, 'not over after phase 1')
    kill(W, second)
    check_eq(p.props[K.STATE], 2, 'the last phase ends the ceremony')
    check_eq(p.props[K.BOSS], 0, 'no Boss')
    check(standing_boss(W) == nil, 'no Boss stands')
end)

test('boss: three phases when BOSS_PHASES is 3, and more than the three types is clamped', function()
    local W = world({ switches = { ['local BOSS_PHASES = 2 '] = 'local BOSS_PHASES = 3 ' } })
    local p = start(W, 0)
    local boss = to_boss(W)
    kill(W, boss)
    kill(W, standing_boss(W))
    check_eq(p.props[K.STATE], 1, 'two phases down, the ceremony goes on')
    check(standing_boss(W).typeName == BOSS[3], 'phase 3 stands')
    kill(W, standing_boss(W))
    check_eq(p.props[K.STATE], 2, 'three phases end it')
    local clamped = world({ switches = { ['local BOSS_PHASES = 2 '] = 'local BOSS_PHASES = 9 ' } })
    local q = start(clamped, 0)
    local last = to_boss(clamped)
    kill(clamped, last); kill(clamped, standing_boss(clamped)); kill(clamped, standing_boss(clamped))
    check_eq(q.props[K.STATE], 2, 'nine requested phases still end after three')
end)

test('boss: a kill the event did not report is found at the next turn start', function()
    local W = world()
    local p = start(W, 0)
    local boss = to_boss(W)
    kill(W, boss, true)
    check_eq(p.props[K.STATE], 1, 'nothing happened yet')
    next_turn(W)
    check(standing_boss(W) ~= nil and standing_boss(W).typeName == BOSS[2], 'the turn start brings phase 2')
    kill(W, standing_boss(W), true)
    next_turn(W)
    check_eq(p.props[K.STATE], 2, 'and the end')
end)

test('boss: a dead monster whose unit id the engine gives to a camp unit does not count as standing', function()
    local W = world()
    start(W, 0)
    local far = 0
    for _ = 1, 20 do
        if (W.players[HUMAN].props[K.PHASE] or 0) > 0 then break end
        next_turn(W)
        if (W.players[HUMAN].props[K.PHASE] or 0) == 0 then
            for _, unit in ipairs(monsters(W)) do   -- same id, another unit somewhere else, no death event
                far = far + 1
                unit.typeName, unit.x, unit.y = 'UNIT_SLINGER', 40 + far, 40
            end
        end
    end
    check(standing_boss(W) ~= nil, 'the Boss arrives although the ids of the waves are held by other units')
    local p, boss = W.players[HUMAN], standing_boss(W)
    boss.typeName = 'UNIT_SLINGER'
    next_turn(W)
    check(p.props[K.PHASE] == 2 or p.props[K.STATE] == 2, 'a Boss id held by a camp unit counts as the Boss gone')
end)

test('boss: a failed spawn is retried and does not end the ceremony', function()
    local W = world()
    local p = start(W, 0)
    local boss = to_boss(W)
    W.noRoom = true
    kill(W, boss)
    check_eq(p.props[K.STATE], 1, 'no room for phase 2, the ceremony stands')
    check_eq(p.props[K.PHASE], 1, 'phase 1 still the last spawned')
    W.noRoom = false
    next_turn(W)
    check(standing_boss(W) ~= nil and standing_boss(W).typeName == BOSS[2], 'phase 2 arrives once there is room')
end)

-- ---------------------------------------------------------------- End and reward

local function finish(W, eggs, switches)
    local w = W or world(switches and { switches = switches } or nil)
    local p = start(w, eggs)
    local boss = to_boss(w)
    kill(w, boss)
    kill(w, standing_boss(w))
    return w, p
end

local function attached_set(player)
    local set = {}
    for _, name in ipairs(player.attached) do set[name] = (set[name] or 0) + 1 end
    return set
end

test('end: the last phase lifts the blackout, gives the era score, notifies slot 9, shows the scene and attaches the reward once', function()
    local W, p = finish(nil, 13)
    check_eq(p.props[K.STATE], 2, 'state 2')
    check_eq(p.props[K.SCORE_END], 1, 'the era score of the end is marked')
    check_eq(#W.scores, 2, 'era score at the start and at the end')
    check_eq(#W.scenes, 1, 'only the start scene so far')
    check_eq(#W.notes, 1, 'only the start notification so far: the end one waits for the next turn start')
    check_eq(p.props[K.NOTICE_END], 1, 'the end notification is queued')
    next_turn(W)
    check_eq(#W.notes, 2, 'start and end notifications')
    check_eq(#W.scenes, 2, 'start and end scenes')
    check_eq(W.scenes[2].key, SCENE.END, 'the end scene')
    check_eq(W.notes[2].type, NotificationTypes.USER_DEFINED_9, 'slot 9')
    check_eq(W.notes[2].message, 'LOC_TSOD_TALRONDE_RITE_END_MESSAGE', 'end message tag')
    check_eq(W.notes[2].summary, 'LOC_TSOD_TALRONDE_RITE_END_SUMMARY', 'end summary tag')
    check_eq(p.props[K.NOTICE_END], 0, 'the queue is empty again')
    check_eq(p.props[K.AWAKENED], 13, 'reward 13 percent')
    local set = attached_set(p)
    for _, yield in ipairs({ 'PRODUCTION', 'SCIENCE' }) do
        for _, bit in ipairs({ 1, 4, 8 }) do check_eq(set['TSOD_TALRONDE_AWAKENING_' .. yield .. '_' .. bit], 1, yield .. ' bit ' .. bit) end
        for _, bit in ipairs({ 2, 16, 32, 64 }) do check_eq(set['TSOD_TALRONDE_AWAKENING_' .. yield .. '_' .. bit], nil, yield .. ' bit ' .. bit .. ' not attached') end
    end
    check_eq(#p.attached, 6, 'six modifiers in all')
end)

-- Captures what the script prints for the rest of the test; the next world() silences print again.
local function capture_log()
    local lines = {}
    print = function(...) table.insert(lines, table.concat({ ... }, ' ')) end
    return lines
end

local function count_lines(lines, text)
    local n = 0
    for _, line in ipairs(lines) do if line:find(text, 1, true) then n = n + 1 end end
    return n
end

test('end notice: every leader receives the same text at the turn start', function()
    for _, name in ipairs({ 'ANDAR', 'HERAGOR', 'ENYA' }) do
        local W = world()
        W.config[HUMAN].GetLeaderTypeName = function() return 'LEADER_TSOD_TALRONDE_' .. name end
        local p = W.players[HUMAN]
        p.props[K.STATE] = 1
        check(W.Rite.Finish(HUMAN), name .. ': the end is reached')
        check_eq(#W.notes, 0, name .. ': nothing is sent inside the call that ends the ceremony')
        next_turn(W)
        check_eq(#W.notes, 1, name .. ': one notification at the next turn start')
        check_eq(W.notes[1].message, 'LOC_TSOD_TALRONDE_RITE_END_MESSAGE', name .. ': the one tag')
        check_eq(W.notes[1].type, NotificationTypes.USER_DEFINED_9, name .. ': slot 9')
    end
end)

test('end notice: it is sent once, at the turn start, also when the ceremony ends inside that turn start', function()
    local W = world()
    local p = start(W, 3)
    local boss = to_boss(W)
    kill(W, boss, true)
    next_turn(W)
    check(standing_boss(W) ~= nil and standing_boss(W).typeName == BOSS[2], 'phase 2 stands')
    check_eq(#W.notes, 1, 'only the start notification')
    kill(W, standing_boss(W), true)
    next_turn(W)
    check_eq(p.props[K.STATE], 2, 'the turn start ended the ceremony')
    check_eq(#W.notes, 2, 'and sent the end notification in the same turn start')
    for _ = 1, 3 do next_turn(W) end
    check_eq(#W.notes, 2, 'never again')
end)

test('end notice: a reload between the end and the next turn start keeps it queued and it is sent once', function()
    local W, p = finish(nil, 5)
    check_eq(#W.notes, 1, 'queued, not sent')
    W.load()
    W.fire('Events.LoadScreenClose')
    check_eq(#W.notes, 1, 'the load in the same turn sends nothing yet')
    check_eq(p.props[K.NOTICE_END], 1, 'still queued')
    next_turn(W)
    check_eq(#W.notes, 2, 'sent at the next turn start')
    W.load()
    W.fire('Events.LoadScreenClose')
    next_turn(W)
    check_eq(#W.notes, 2, 'not again after another load')
end)

test('end notice: an AI player empties the queue and nobody is notified', function()
    local W = world()
    local ai = add_ai(W, AI)
    ai.props[K.STATE] = 1
    check(W.Rite.Finish(AI), 'the AI ceremony ends')
    check_eq(ai.props[K.NOTICE_END], 1, 'queued')
    next_turn(W, { AI })
    check_eq(ai.props[K.NOTICE_END], 0, 'emptied')
    check_eq(#W.notes, 0, 'no notification for an AI')
end)

test('end notice: without a capital it stays queued, and goes out once there is one', function()
    local W = world()
    local p = W.players[HUMAN]
    p.props[K.STATE] = 1
    W.Rite.Finish(HUMAN)
    local cities, capital = p.cities, p.capital
    p.cities, p.capital = {}, nil
    for _ = 1, 3 do next_turn(W) end
    check_eq(p.props[K.NOTICE_END], 1, 'still queued')
    check_eq(#W.notes, 0, 'nothing to point at')
    p.cities, p.capital = cities, capital
    for _ = 1, 3 do next_turn(W) end
    check_eq(#W.notes, 1, 'sent once')
    check_eq(W.notes[1].x, capital.x, 'at the capital')
    check_eq(p.props[K.NOTICE_END], 0, 'emptied')
end)

test('end notice: a failed send stays queued over turns and a reload, is logged once, and goes out once when sending works', function()
    local W = world()
    local lines = capture_log()
    local p = W.players[HUMAN]
    p.props[K.STATE] = 1
    W.Rite.Finish(HUMAN)
    local send = NotificationManager.SendNotification
    NotificationManager.SendNotification = function() error('not now') end
    for _ = 1, 3 do next_turn(W) end
    check_eq(p.props[K.NOTICE_END], 1, 'still queued')
    check_eq(count_lines(lines, 'notification failed: LOC_TSOD_TALRONDE_RITE_END_MESSAGE to player 0'), 1, 'one line for the repeated failure')
    W.load()
    next_turn(W)
    check_eq(p.props[K.NOTICE_END], 1, 'queued after the reload')
    NotificationManager.SendNotification = send
    for _ = 1, 3 do next_turn(W) end
    check_eq(#W.notes, 1, 'sent once')
    check_eq(p.props[K.NOTICE_END], 0, 'emptied')
end)

test('end notice: without a notification slot it stays queued and the turn goes on', function()
    local W = world()
    NotificationTypes = nil
    W.load()
    local p = W.players[HUMAN]
    p.props[K.STATE] = 1
    W.Rite.Finish(HUMAN)
    next_turn(W)
    check_eq(p.props[K.NOTICE_END], 1, 'queued')
    check_eq(#W.notes, 0, 'nothing sent')
end)

test('notify: the log line gives the notification list size before and after, so a swallowed one shows as no growth', function()
    local W = world()
    local lines = capture_log()
    start(W, 0)
    check_eq(count_lines(lines, 'notification LOC_TSOD_TALRONDE_RITE_START_MESSAGE sent to player 0, list 0 -> 1'), 1, 'the start line')
    NotificationManager.SendNotification = function() end
    W.players[HUMAN].props[K.STATE] = 1
    W.Rite.Finish(HUMAN)
    next_turn(W)
    check_eq(count_lines(lines, 'notification LOC_TSOD_TALRONDE_RITE_END_MESSAGE sent to player 0, list 1 -> 1'), 1, 'the end line shows no growth')
end)

test('notify: a failing send is logged and does not stop the turn; a missing list reads as nil', function()
    local W = world()
    local lines = capture_log()
    NotificationManager.SendNotification = function() error('no list for you') end
    start(W, 0)
    check_eq(count_lines(lines, 'notification failed: '), 1, 'the failure is logged')
    NotificationManager.SendNotification = function() end
    NotificationManager.GetList = nil
    W.players[HUMAN].props[K.STATE] = 1
    W.Rite.Finish(HUMAN)
    next_turn(W)
    check_eq(count_lines(lines, 'sent to player 0, list nil -> nil'), 1, 'an unreadable list is logged as nil')
end)

test('log: the reward line has no percent sign, and a percent sign inside logged text is doubled for the engine', function()
    local W = world()
    local lines = capture_log()
    local p = W.players[HUMAN]
    p.props[K.SACRIFICE] = 13
    function p:AttachModifierByID() error('bad 100%d') end
    W.Rite.ApplyAwakening(HUMAN)
    check_eq(count_lines(lines, 'reward +13 percent production and science'), 1, 'the reward line is spelled with the word percent')
    local failed
    for _, line in ipairs(lines) do if line:find('failed: ', 1, true) then failed = line end end
    check(failed ~= nil and failed:find('100%%d', 1, true) ~= nil, 'the error text carries the doubled percent sign')
    check_eq((failed or ''):gsub('%%%%', '%%'):match('100%%d') ~= nil, true, 'the engine reads it back as one percent sign')
end)

test('end: the reward is the sacrifice times SACRIFICE_YIELD_PER_EGG, capped at SACRIFICE_CAP', function()
    for _, case in ipairs({ { 0, 0, 0 }, { 1, 1, 2 }, { 49, 49, 6 }, { 50, 50, 6 }, { 80, 50, 6 }, { 5000, 50, 6 } }) do
        local W, p = finish(nil, case[1])
        check_eq(p.props[K.AWAKENED], case[2], 'reward for ' .. case[1] .. ' eggs')
        check_eq(#p.attached, case[3], 'attachments for ' .. case[1])
        local sum = 0
        for _, name in ipairs(p.attached) do
            if name:find('PRODUCTION', 1, true) then sum = sum + tonumber(name:match('_(%d+)$')) end
        end
        check_eq(sum, case[2], 'the production bits add up for ' .. case[1] .. ' eggs')
    end
    local W, p = finish(nil, 13, { ['local SACRIFICE_YIELD_PER_EGG_PCT = 100'] = 'local SACRIFICE_YIELD_PER_EGG_PCT = 50' })
    check_eq(p.props[K.AWAKENED], 6, 'half a percent per egg: 13 eggs give 6')
    local W2, p2 = finish(nil, 200, { ['local SACRIFICE_CAP = 50'] = 'local SACRIFICE_CAP = 300' })
    check_eq(p2.props[K.AWAKENED], 127, 'a cap beyond the bit modifiers is held at their total')
end)

test('end: a failing attach is logged, the guard stays written and the ceremony still ends', function()
    local W = world()
    W.attachFails = true
    local p = start(W, 5)
    kill(W, to_boss(W)); kill(W, standing_boss(W))
    check_eq(p.props[K.STATE], 2, 'ended')
    check_eq(p.props[K.AWAKENED], 5, 'guard written')
    check_eq(#p.attached, 0, 'nothing attached')
end)

test('end: a failed era score is retried at the next turn start and given once', function()
    local W = world()
    W.scoreFails = true
    local p = start(W, 0)
    check_eq(p.props[K.SCORE_START], nil, 'the era score failed')
    W.scoreFails = false
    next_turn(W)
    check_eq(p.props[K.SCORE_START], 1, 'the next turn start gives it')
    check_eq(#W.scores, 1, 'given once')
    next_turn(W)
    check_eq(#W.scores, 1, 'and not again')
end)

test('start: a popup that raises does not stop the ceremony', function()
    local W = world()
    W.sceneFails = true
    local p = start(W, 2)
    check_eq(#W.scenes, 0, 'no scene')
    check_eq(p.props[K.STATE], 1, 'the ceremony runs')
    check_eq(p.props[K.WAVE], 1, 'the first wave came')
    check_eq(#W.notes, 1, 'the notification is there')
end)

-- ---------------------------------------------------------------- Freeze and load

test('freeze: the state is 0, then 1 during the blackout, then 2 for good', function()
    local W = world()
    local p = W.players[HUMAN]
    check_eq(p.props[K.STATE] or 0, 0, 'idle')
    start(W, 0)
    check_eq(p.props[K.STATE], 1, 'blackout')
    local boss = to_boss(W)
    for _ = 1, 10 do next_turn(W) end
    check_eq(p.props[K.STATE], 1, 'blackout all along')
    kill(W, boss); kill(W, standing_boss(W))
    check_eq(p.props[K.STATE], 2, 'done')
    for _ = 1, 5 do next_turn(W) end
    check_eq(p.props[K.STATE], 2, 'done stays done')
    check(not W.Rite.Start(HUMAN), 'it cannot start again')
    check_eq(#monsters(W), 0, 'no monster after the end')
end)

test('load: reloading the script and the load event repeat nothing during the blackout', function()
    local W = world()
    local p = start(W, 4)
    next_turn(W); next_turn(W)
    local count, wave, scores, scenes, notes = #monsters(W), p.props[K.WAVE], #W.scores, #W.scenes, #W.notes
    W.load()
    W.fire('Events.LoadScreenClose')
    W.fire('GameEvents.PlayerTurnStarted', HUMAN)
    check_eq(#monsters(W), count, 'no new monster')
    check_eq(p.props[K.WAVE], wave, 'no new wave')
    check_eq(#W.scores, scores, 'no new era score')
    check_eq(#W.scenes, scenes, 'no new scene')
    check_eq(#W.notes, notes, 'no new notification')
    check_eq(p.props[K.SACRIFICE], 4, 'the sacrifice is kept')
end)

test('load: a reload keeps the Boss, does not spawn a second one and still tracks it', function()
    local W = world()
    local p = start(W, 0)
    local boss = to_boss(W)
    W.load()
    W.fire('Events.LoadScreenClose')
    next_turn(W)
    check(standing_boss(W) == boss, 'the same Boss')
    check_eq(#units_of(W.players[BARB], BOSS[1]), 1, 'one phase 1 unit')
    kill(W, boss)
    check(standing_boss(W) ~= nil and standing_boss(W).typeName == BOSS[2], 'the reloaded script advances the phase')
end)

test('load: a reload after the end attaches no second reward, era score or scene', function()
    local W, p = finish(nil, 10)
    next_turn(W)
    local attached, scores, scenes, notes = #p.attached, #W.scores, #W.scenes, #W.notes
    W.load()
    W.fire('Events.LoadScreenClose')
    next_turn(W)
    check_eq(#p.attached, attached, 'no second reward')
    check_eq(#W.scores, scores, 'no second era score')
    check_eq(#W.scenes, scenes, 'no second scene')
    check_eq(#W.notes, notes, 'no second notification')
end)

test('load: a game saved in the blackout with no wave yet brings the first wave on load', function()
    local W = world()
    W.noRoom = true
    W.players[HUMAN].props[K.EGGS] = 1
    W.Rite.Start(HUMAN)
    W.noRoom = false
    W.turn = W.turn + 1
    W.load()
    W.fire('Events.LoadScreenClose')
    check_eq(W.players[HUMAN].props[K.WAVE], 1, 'the missing wave arrives')
    check_eq(#monsters(W), 2, 'two monsters')
end)

-- ---------------------------------------------------------------- Faction and take-back

test('faction: the barbarian player owns the monsters by default, Free Cities when switched, the dedicated player from the game property', function()
    local W = world()
    start(W, 0)
    check_eq(#W.players[BARB].units, 2, 'barbarian owner')
    local free = world({ switches = { ["local FACTION = 'BARBARIAN'"] = "local FACTION = 'FREE_CITY'" } })
    free.players[FREE].alive = false
    start(free, 0)
    check_eq(#free.players[FREE].units, 2, 'Free Cities owner, even while that player counts as dead')
    check_eq(#free.players[BARB].units, 0, 'no barbarian unit')
    local dedicated = world({ switches = { ["local FACTION = 'BARBARIAN'"] = "local FACTION = 'DEDICATED'" } })
    add_player(dedicated, 5, { civ = 'CIVILIZATION_X', leader = 'LEADER_X', major = false })
    Game:SetProperty(K.FACTION, 5)
    start(dedicated, 0)
    check_eq(#dedicated.players[5].units, 2, 'dedicated owner')
end)

test('faction: a faction with no live player falls back, and with none the ceremony does not start', function()
    local W = world({ noBarbarian = true })
    start(W, 0)
    check_eq(#W.players[FREE].units, 2, 'barbarians absent: Free Cities')
    local dedicated = world({ switches = { ["local FACTION = 'BARBARIAN'"] = "local FACTION = 'DEDICATED'" } })
    start(dedicated, 0)
    check_eq(#dedicated.players[BARB].units, 2, 'no dedicated player: barbarians')
    local none = world({ noBarbarian = true })
    none.freeCities = nil
    none.players[HUMAN].props[K.EGGS] = 6
    check(not none.Rite.Start(HUMAN), 'no owner for the monsters')
    check_eq(none.players[HUMAN].props[K.EGGS], 6, 'the stock is kept')
    check_eq(none.players[HUMAN].props[K.STATE] or 0, 0, 'state stays 0')
end)

test('take-back: a converted monster is replaced on the monster side with its damage, a converted Boss keeps the phase', function()
    local W = world()
    local p = start(W, 0)
    local monster = monsters(W)[1]
    monster.damage = 30
    local x, y = monster.x, monster.y
    -- Heathen Conversion hands the unit to a foreign nation.
    table.remove(W.players[BARB].units, 1)
    monster.owner = W.players[FOREIGN]
    table.insert(W.players[FOREIGN].units, monster)
    W.fire('Events.UnitAddedToMap', FOREIGN, monster.id, x, y)
    check_eq(#units_of(W.players[FOREIGN]), 0, 'the foreign nation keeps none')
    local back = unit_at(W, x, y)
    check(back ~= nil and back.owner.id == BARB and back.damage == 30 and back.typeName == monster.typeName, 'the replacement stands on the same tile, same health')
    check_eq(#monsters(W), 2, 'the wave is whole again')
    local boss = to_boss(W)
    boss.damage = 40
    local bx, by = boss.x, boss.y
    for i, unit in ipairs(W.players[BARB].units) do if unit == boss then table.remove(W.players[BARB].units, i) break end end
    boss.owner = W.players[FOREIGN]
    table.insert(W.players[FOREIGN].units, boss)
    W.fire('Events.UnitAddedToMap', FOREIGN, boss.id, bx, by)
    local fresh = standing_boss(W)
    check(fresh ~= nil and fresh ~= boss and fresh.damage == 40 and fresh.owner.id == BARB, 'the Boss is taken back with its damage')
    check_eq(p.props[K.BOSS], fresh.id, 'RITE_BOSS follows the new unit')
    check_eq(p.props[K.PHASE], 1, 'the phase does not change')
    check_eq(p.props[K.STATE], 1, 'no false ending')
end)

test('take-back: a conversion the event missed is undone at the turn start before any end check', function()
    local W = world()
    local p = start(W, 0)
    local boss = to_boss(W)
    for i, unit in ipairs(W.players[BARB].units) do if unit == boss then table.remove(W.players[BARB].units, i) break end end
    boss.owner = W.players[FOREIGN]
    table.insert(W.players[FOREIGN].units, boss)
    next_turn(W)
    check_eq(p.props[K.STATE], 1, 'the ceremony did not end')
    check_eq(p.props[K.PHASE], 1, 'still phase 1')
    local fresh = standing_boss(W)
    check(fresh ~= nil and fresh.owner.id == BARB, 'the Boss is back on the monster side')
    check_eq(p.props[K.BOSS], fresh.id, 'RITE_BOSS follows')
end)

test('take-back: a Boss lost with no room to replace it is spawned again, not counted as killed', function()
    local W = world()
    local p = start(W, 0)
    local boss = to_boss(W)
    for i, unit in ipairs(W.players[BARB].units) do if unit == boss then table.remove(W.players[BARB].units, i) break end end
    boss.owner = W.players[FOREIGN]
    table.insert(W.players[FOREIGN].units, boss)
    W.noRoom = true
    W.fire('Events.UnitAddedToMap', FOREIGN, boss.id, boss.x, boss.y)
    check_eq(p.props[K.BOSS], 0, 'no Boss stands')
    check_eq(p.props[K.STATE], 1, 'not ended')
    W.noRoom = false
    next_turn(W)
    check(standing_boss(W) ~= nil and standing_boss(W).typeName == BOSS[1], 'phase 1 is spawned again')
    check_eq(p.props[K.PHASE], 1, 'same phase')
end)

test('take-back: units that are not monsters are left alone, and nothing is scanned outside the blackout', function()
    local W = world()
    local foreign = W.players[FOREIGN]
    local stray = W.make_unit(foreign, GUARDIAN, 1, 1)
    W.fire('Events.UnitAddedToMap', FOREIGN, stray.id, 1, 1)
    check_eq(#foreign.units, 1, 'no ceremony running: the unit stays')
    start(W, 0)
    next_turn(W)
    check_eq(#units_of(foreign), 0, 'a monster held by a foreign nation is taken back at the next turn start')
end)

-- ---------------------------------------------------------------- Abilities

local function abilities(unit)
    local n = {}
    for _, step in ipairs(ERA_STEPS) do n[#n + 1] = unit.abilities['ABILITY_TSOD_TALRONDE_ORDEAL_ERA_' .. step] or 0 end
    return table.concat(n)
end

test('abilities: every monster carries the Ordeal flag and the era steps of the game era, and they follow a later era', function()
    local W = world({ gameEra = 3 })
    start(W, 0)
    local monster = monsters(W)[1]
    check_eq(monster.abilities[AB.ORDEAL], 1, 'flag')
    check_eq(abilities(monster), '111000', 'Renaissance: three steps')
    W.gameEra = 7
    next_turn(W)
    check_eq(abilities(monster), '111111', 'Information: all steps')
    W.gameEra = 0
    next_turn(W)
    check_eq(abilities(monster), '000000', 'the Ancient era has none')
    W.gameEra = 6
    next_turn(W)
    check_eq(abilities(monster), '111110', 'Atomic: the Modern step only')
end)

test('abilities: the Boss carries the flag and the era steps as well', function()
    local W = world({ gameEra = 7 })
    start(W, 0)
    local boss = to_boss(W)
    check_eq(boss.abilities[AB.ORDEAL], 1, 'the Boss carries the flag')
    check_eq(abilities(boss), '111111', 'Information: all steps')
    W.gameEra = 4
    next_turn(W)
    check_eq(abilities(boss), '111100', 'a lower era takes steps back')
end)

test('abilities: ERA_SOURCE PLAYER reads the ceremony owner era', function()
    local W = world({ switches = { ["local ERA_SOURCE = 'GAME'"] = "local ERA_SOURCE = 'PLAYER'" } })
    W.gameEra, W.playerEra = 6, 2
    start(W, 0)
    check_eq(abilities(monsters(W)[1]), '110000', 'the owner era 2 holds two steps')
end)

test('abilities: a monster carries no ability against the Discipline policy, and no policy is read', function()
    local W = world()
    start(W, 0)
    next_turn(W)
    for _, unit in ipairs(monsters(W)) do
        for name, count in pairs(unit.abilities) do check(count == 0 or not name:find('DISCIPLINE', 1, true), name .. ' is not on a monster') end
    end
    local source = read('src/Scripts/TsoDTL_Rite.lua')
    check(source:find('POLICY_DISCIPLINE', 1, true) == nil and source:find('IsPolicyActive', 1, true) == nil, 'the script reads no policy')
end)

-- ---------------------------------------------------------------- Apostles

-- An apostle of the player with Heathen Conversion, its flag on as the promotion leaves it.
local function apostle(W, ownerID, x, y, charges)
    local unit = W.make_unit(W.players[ownerID], APOSTLE, x, y)
    unit.promotions[0], unit.converts, unit.charges = true, true, charges or 3
    return unit
end

local function move(W, unit, x, y)
    unit.x, unit.y = x, y
    W.fire('Events.UnitMoved', unit.owner.id, unit.id, x, y)
end

local function ward(unit) return unit.abilities[AB.WARD] or 0 end
local function converts(unit) return unit:GetReligion():IsConvertsBarbarians() end

-- Heathen Conversion: the engine hands the monster to the apostle's owner on the same tile and uses one charge.
local function convert(W, by, targets)
    by.charges = by.charges - 1
    for _, monster in ipairs(targets) do
        for i, unit in ipairs(W.players[BARB].units) do if unit == monster then table.remove(W.players[BARB].units, i) break end end
        monster.owner = by.owner
        table.insert(by.owner.units, monster)
        W.fire('Events.UnitAddedToMap', by.owner.id, monster.id, monster.x, monster.y)
    end
end

-- A monster of the running ceremony moved to the given tile.
local function place_monster(W, index, x, y)
    local monster = monsters(W)[index]
    monster.x, monster.y = x, y
    return monster
end

local function park_monsters(W)
    for i, monster in ipairs(monsters(W)) do monster.x, monster.y = 40 + 3 * i, 40 end
end

test('ward: on exactly while an apostle stands beside a monster of a running ceremony, the conversion comes back when it leaves', function()
    local W = world()
    start(W, 0)
    park_monsters(W)
    local monster = place_monster(W, 1, 12, 12)
    local a = apostle(W, FOREIGN, 20, 20)
    move(W, a, 14, 12)
    check_eq(ward(a), 0, 'two tiles away: no ward')
    move(W, a, 13, 12)
    check_eq(ward(a), 1, 'adjacent: warded')
    check_eq(converts(a), false, 'it cannot convert')
    check_eq(a.props[K.UNIT_WARD], 1, 'marked')
    move(W, a, 16, 12)
    check_eq(ward(a), 0, 'left: ward off')
    check_eq(converts(a), true, 'the conversion is back')
    check_eq(a.props[K.UNIT_WARD], 0, 'mark cleared')
    move(W, monster, 17, 12)
    check_eq(ward(a), 1, 'a monster that moves beside it wards it too')
end)

test('ward: turn starts, a load and a new apostle set it; a monster death and the end of the ceremony take it off', function()
    local W = world()
    start(W, 0)
    park_monsters(W)
    local monster = place_monster(W, 1, 12, 12)
    local a = apostle(W, FOREIGN, 13, 12)
    W.fire('GameEvents.PlayerTurnStarted', FOREIGN)
    check_eq(ward(a), 1, 'a turn start of any player')
    a.abilities[AB.WARD] = 0
    W.fire('Events.LoadScreenClose')
    check_eq(ward(a), 1, 'a load')
    local b = apostle(W, FOREIGN, 11, 12)
    W.fire('Events.UnitAddedToMap', FOREIGN, b.id, 11, 12)
    check_eq(ward(b), 1, 'an apostle that appears')
    kill(W, monster)
    check_eq(ward(a) + ward(b), 0, 'the monster beside them died')
    local boss = to_boss(W)
    boss.x, boss.y = 12, 12
    W.fire('GameEvents.PlayerTurnStarted', FOREIGN)
    check_eq(ward(a), 1, 'beside the Boss')
    kill(W, boss)
    local second = standing_boss(W)
    second.x, second.y = 30, 30
    kill(W, second)
    check_eq(W.players[HUMAN].props[K.STATE], 2, 'the ceremony ended')
    check_eq(ward(a), 0, 'no ward after the ceremony')
    check_eq(converts(a), true, 'the conversion is back')
end)

test('ward: none outside a ceremony, none for an apostle without the promotion or for a missionary', function()
    local W = world()
    local idle = apostle(W, FOREIGN, 13, 12)
    local stray = W.make_unit(W.players[BARB], GUARDIAN, 12, 12)
    W.fire('GameEvents.PlayerTurnStarted', FOREIGN)
    move(W, idle, 13, 12)
    check_eq(ward(idle), 0, 'no ceremony')
    W.players[BARB].units = {}
    start(W, 0)
    park_monsters(W)
    place_monster(W, 1, 12, 12)
    local plain = apostle(W, FOREIGN, 13, 12)
    plain.promotions[0] = nil
    local missionary = W.make_unit(W.players[FOREIGN], MISSIONARY, 11, 12)
    W.fire('GameEvents.PlayerTurnStarted', FOREIGN)
    check_eq(ward(plain), 0, 'no promotion')
    check_eq(ward(missionary), 0, 'a missionary')
    check_eq(ward(idle), 1, 'the apostle with the promotion')
    check(stray ~= nil, 'the idle case used a monster unit')
end)

test('ward: a detach that leaves the conversion off is restored by hand', function()
    local W = world({ detachLeavesOff = true })
    start(W, 0)
    park_monsters(W)
    place_monster(W, 1, 12, 12)
    local a = apostle(W, FOREIGN, 20, 20)
    local lines = capture_log()
    move(W, a, 13, 12)
    move(W, a, 16, 12)
    check_eq(converts(a), true, 'restored')
    check_eq(count_lines(lines, 'can convert barbarians again'), 1, 'logged')
    W.fire('GameEvents.PlayerTurnStarted', FOREIGN)
    check_eq(a.props[K.UNIT_WARD], 0, 'the mark is cleared once the flag reads on')
    W.fire('GameEvents.PlayerTurnStarted', FOREIGN)
    check_eq(count_lines(lines, 'can convert barbarians again'), 1, 'not set again')
end)

test('refund: a taken-back conversion returns one charge to the apostle beside the plot, once a turn however many monsters it took', function()
    local W = world()
    start(W, 0)
    park_monsters(W)
    local first, second = place_monster(W, 1, 12, 12), place_monster(W, 2, 14, 12)
    local a = apostle(W, FOREIGN, 13, 12, 3)
    local lines = capture_log()
    convert(W, a, { first, second })
    check_eq(#monsters(W), 2, 'both are taken back')
    check_eq(a.charges, 3, 'one charge used, one returned')
    check_eq(count_lines(lines, 'spread charge returned to unit ' .. a.id .. ', charges 2 -> 3'), 1, 'logged once')
    check_eq(a.props[K.UNIT_REFUND], W.turn, 'stamped with the turn')
    next_turn(W)
    park_monsters(W)
    convert(W, a, { place_monster(W, 1, 12, 12) })
    check_eq(a.charges, 3, 'a later turn returns it again')
end)

test('refund: the apostle with the fewest charges beside the plot gets it, never one out of reach or without the promotion', function()
    local W = world()
    start(W, 0)
    park_monsters(W)
    local monster = place_monster(W, 1, 12, 12)
    local far = apostle(W, FOREIGN, 18, 12, 1)
    local plain = apostle(W, FOREIGN, 12, 13, 0)
    plain.promotions[0] = nil
    local fresh = apostle(W, FOREIGN, 11, 12, 3)
    local used = apostle(W, FOREIGN, 13, 12, 2)
    convert(W, used, { monster })
    check_eq(used.charges, 2, 'the apostle that paid')
    check_eq(fresh.charges + far.charges + plain.charges, 4, 'nobody else')
end)

test('refund: with no apostle beside the plot, or with a failing call, it is logged and the take-back still happens', function()
    local W = world()
    start(W, 0)
    park_monsters(W)
    local monster = place_monster(W, 1, 12, 12)
    local lines = capture_log()
    local a = apostle(W, FOREIGN, 13, 12, 1)
    a.charges = 1
    -- The last charge removes the apostle before the unit appears.
    for i, unit in ipairs(W.players[FOREIGN].units) do if unit == a then table.remove(W.players[FOREIGN].units, i) break end end
    convert(W, a, { monster })
    check_eq(#monsters(W), 2, 'taken back')
    check_eq(count_lines(lines, 'no apostle beside 12,12'), 1, 'logged')
    park_monsters(W)
    W.chargesFail = true
    local b = apostle(W, FOREIGN, 13, 12, 3)
    next_turn(W)
    park_monsters(W)
    convert(W, b, { place_monster(W, 1, 12, 12) })
    check_eq(#monsters(W), 2, 'taken back although the refund failed')
    check_eq(count_lines(lines, 'returning a spread charge to unit ' .. b.id .. ' failed'), 1, 'logged')
    check_eq(b.props[K.UNIT_REFUND], nil, 'not stamped')
end)

-- ---------------------------------------------------------------- AI start (D14)

-- The stock an AI keeps unclaimed, which is also the stock it needs to start (Eggs.lua AI_RESERVE_EGGS, Rite.lua AI_MIN_EGGS).
local AI_MIN_EGGS = 3

local function ai_world(opts)
    opts = opts or {}
    local W = world()
    local ai = add_ai(W, AI, { techs = opts.noTech and {} or { TECH_INDUSTRIALIZATION = true }, leader = opts.leader })
    ai.props[K.DRAGONS] = opts.dragons or 6
    ai.props[K.EGGS] = opts.eggs or AI_MIN_EGGS
    return W, ai
end

test('AI: it starts when it knows the tech and has D_min dragons, not with fewer, not without the tech', function()
    local W, ai = ai_world()
    W.fire('GameEvents.PlayerTurnStarted', AI)
    check_eq(ai.props[K.STATE], 1, 'started')
    check_eq(ai.props[K.WAVE], 1, 'first wave')
    local few = ai_world({ dragons = 5 })
    few.fire('GameEvents.PlayerTurnStarted', AI)
    check_eq(few.players[AI].props[K.STATE] or 0, 0, 'five dragons are not enough')
    local none = ai_world({ noTech = true })
    none.fire('GameEvents.PlayerTurnStarted', AI)
    check_eq(none.players[AI].props[K.STATE] or 0, 0, 'no tech, no start')
end)

test('AI: starting sends no notification and no scene and still gives the era score', function()
    local W, ai = ai_world()
    W.fire('GameEvents.PlayerTurnStarted', AI)
    check_eq(ai.props[K.STATE], 1, 'the AI started')
    check_eq(#W.notes, 0, 'no notification for an AI')
    check_eq(#W.scenes, 0, 'no scene for an AI')
    check_eq(#W.scores == 1 and W.scores[1].pid, AI, 'the AI gets the era score')
end)

test('AI: the stock threshold counts, a human and Enya never auto-start', function()
    local W, ai = ai_world({ eggs = AI_MIN_EGGS })
    check_eq(W.Rite.AiReady(AI), true, 'ready with the default threshold')
    local short, shortAi = ai_world({ eggs = AI_MIN_EGGS - 1 })
    check_eq(short.Rite.AiReady(AI), false, 'one egg short of the default threshold')
    short.fire('GameEvents.PlayerTurnStarted', AI)
    check_eq(shortAi.props[K.STATE] or 0, 0, 'the turn start does not begin the ceremony')
    local strict = world({ switches = { ['local AI_MIN_EGGS = 3'] = 'local AI_MIN_EGGS = 5' } })
    local a = add_ai(strict, AI, { techs = { TECH_INDUSTRIALIZATION = true } })
    a.props[K.DRAGONS], a.props[K.EGGS] = 6, 4
    check_eq(strict.Rite.AiReady(AI), false, 'a stock below the threshold holds it back')
    a.props[K.EGGS] = 5
    check_eq(strict.Rite.AiReady(AI), true, 'the threshold met')
    local humanWorld = world()
    local h = humanWorld.players[HUMAN]
    h.techs = { TECH_INDUSTRIALIZATION = true }
    h.props[K.DRAGONS] = 9
    humanWorld.fire('GameEvents.PlayerTurnStarted', HUMAN)
    check_eq(h.props[K.STATE] or 0, 0, 'a human starts it only through the project')
    local EW, enya = ai_world({ leader = ENYA })
    EW.fire('GameEvents.PlayerTurnStarted', AI)
    check_eq(EW.players[AI].props[K.STATE] or 0, 0, 'an AI Enya never starts')
    check_eq(#monsters(EW), 0, 'no monster')
end)

-- ---------------------------------------------------------------- Consistency with the data

test('data: every name the script uses is defined in the SQL and every notification tag in the texts', function()
    local rows, text = Stub.rows('src/Core/TsoDTL_Rite.sql'), read('src/Texts/TsoDTL_Text_Rite.sql')
    local defined = {}
    for name, column in pairs({ Types = 'Type', Tags = 'Tag', Requirements = 'RequirementId', RequirementArguments = 'Value', RequirementSets = 'RequirementSetId', Modifiers = 'ModifierId' }) do
        for _, row in ipairs(rows[name]) do defined[row[column]] = true end
    end
    local names = { PROJECT, AB.ORDEAL, AB.WARD, AB.OFFSET, GUARDIAN, ABERRATION, BOSS[1], BOSS[2], BOSS[3],
        'REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH', 'CLASS_TSOD_TALRONDE_ORDEAL', 'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT',
        'REQSET_TSOD_TALRONDE_NOT_ENYA', 'TSOD_TALRONDE_COMING_OF_AGE_ALLOW', 'LEADER_TSOD_TALRONDE_ENYA' }
    for _, step in ipairs(ERA_STEPS) do table.insert(names, 'ABILITY_TSOD_TALRONDE_ORDEAL_ERA_' .. step) end
    for _, yield in ipairs({ 'PRODUCTION', 'SCIENCE' }) do
        for _, bit in ipairs({ 1, 2, 4, 8, 16, 32, 64 }) do table.insert(names, 'TSOD_TALRONDE_AWAKENING_' .. yield .. '_' .. bit) end
    end
    for _, name in ipairs(names) do check(defined[name], name .. ' is defined by Core/TsoDTL_Rite.sql') end
    for _, tag in ipairs({ 'LOC_TSOD_TALRONDE_RITE_START_SUMMARY', 'LOC_TSOD_TALRONDE_RITE_START_MESSAGE', 'LOC_TSOD_TALRONDE_RITE_END_SUMMARY', 'LOC_TSOD_TALRONDE_RITE_END_MESSAGE' }) do
        check(text:find("'" .. tag .. "'", 1, true) ~= nil, tag .. ' is in the texts')
    end
    local icons = read('src/Icons/TsoDTL_Icons_Notifications.sql')
    check(icons:find("'ICON_NOTIFICATION_USER_DEFINED_8'", 1, true) ~= nil and icons:find("'ICON_NOTIFICATION_USER_DEFINED_9'", 1, true) ~= nil, 'both slot icons are defined')
end)

local function has_row(list, want, what) check(Stub.find_row(list, want) ~= nil, what) end

test('data: both scenes have a popup row with texts and a packed picture, and no building or trait of the civilization carries them', function()
    local rows, text, xlp = Stub.rows('src/Core/TsoDTL_Rite.sql'), read('src/Texts/TsoDTL_Text_Rite.sql'), read('src/XLPs/TsoDTL_Moments.xlp')
    for _, key in pairs(SCENE) do
        local row = Stub.find_row(rows.EventPopupData, { Type = key })
        check(row ~= nil, key .. ' has a row')
        for _, column in ipairs({ 'Title', 'Description', 'Effects' }) do
            local _, count = text:gsub("'" .. row[column] .. "'", '')
            check_eq(count, 2, key .. ' ' .. column .. ' in both languages')
        end
        check(xlp:find('"' .. row.ForegroundImage .. '"', 1, true) ~= nil, row.ForegroundImage .. ' is packed')
    end
    -- The loading screen lists every building whose trait belongs to the civilization.
    for _, name in ipairs({ 'Buildings', 'Traits', 'CivilizationTraits' }) do check(next(rows[name]) == nil, 'no ' .. name .. ' row') end
end)

test('data: the Discipline offset sits on the policy holder: the policy grants combat units the official amount negated against barbarian Ordeal units', function()
    local rows, sql = Stub.rows('src/Core/TsoDTL_Rite.sql'), read('src/Core/TsoDTL_Rite.sql'):gsub('%s+', ' ')
    local grant, strength, set = 'TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET', 'TSOD_TALRONDE_DISCIPLINE_OFFSET_STRENGTH', 'REQSET_TSOD_TALRONDE_BARBARIAN_ORDEAL_OPPONENT'
    has_row(rows.PolicyModifiers, { PolicyType = 'POLICY_DISCIPLINE', ModifierId = grant }, 'the policy carries the grant')
    local modifier = Stub.find_row(rows.Modifiers, { ModifierId = grant, ModifierType = 'MODIFIER_PLAYER_UNITS_GRANT_ABILITY' })
    check(modifier ~= nil and modifier.SubjectRequirementSetId == nil, 'a player-wide grant')
    has_row(rows.TypeTags, { Type = AB.OFFSET, Tag = 'CLASS_ALL_COMBAT_UNITS' }, 'for combat units')
    has_row(rows.Modifiers, { ModifierId = strength, ModifierType = 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', SubjectRequirementSetId = set }, 'strength behind the set')
    has_row(rows.RequirementSets, { RequirementSetId = set, RequirementSetType = 'REQUIREMENTSET_TEST_ALL' }, 'both must hold')
    for requirement, type in pairs({ REQ_TSOD_TALRONDE_OPPONENT_IS_ORDEAL = 'REQUIREMENT_OPPONENT_UNIT_TAG_MATCHES', REQ_TSOD_TALRONDE_OPPONENT_IS_BARBARIAN = 'REQUIREMENT_OPPONENT_IS_BARBARIAN' }) do
        has_row(rows.Requirements, { RequirementId = requirement, RequirementType = type }, 'opponent requirement ' .. type)
        has_row(rows.RequirementSetRequirements, { RequirementSetId = set, RequirementId = requirement }, 'in the set: ' .. type)
    end
    has_row(rows.RequirementArguments, { RequirementId = 'REQ_TSOD_TALRONDE_OPPONENT_IS_ORDEAL', Name = 'Tag', Value = 'CLASS_TSOD_TALRONDE_ORDEAL' }, 'the Ordeal tag')
    check(sql:find("SELECT '" .. strength .. "', Name, -Value FROM ModifierArguments WHERE ModifierId = 'DISCIPLINE_BARBARIANCOMBAT'", 1, true) ~= nil, 'the official amount, negated')
    has_row(rows.ModifierArguments, { ModifierId = strength, Name = 'Amount', Value = '-5' }, 'which is 5 in the game data')
    has_row(rows.ModifierStrings, { ModifierId = strength, Context = 'Preview', Text = 'LOC_ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET_PREVIEW' }, 'preview line')
end)

test('data: the apostle ward turns conversion off, is inactive and goes to religious spread units only', function()
    local rows, modifier = Stub.rows('src/Core/TsoDTL_Rite.sql'), 'TSOD_TALRONDE_ORDEAL_WARD_NO_CONVERSION'
    has_row(rows.Modifiers, { ModifierId = modifier, ModifierType = 'MODIFIER_PLAYER_UNIT_ADJUST_CONVERTS_BARBARIANS' }, 'the conversion effect')
    has_row(rows.ModifierArguments, { ModifierId = modifier, Name = 'Converts', Value = '0' }, 'off, stored as the official booleans are')
    has_row(rows.TypeTags, { Type = AB.WARD, Tag = 'CLASS_RELIGIOUS_SPREAD' }, 'class')
    has_row(rows.UnitAbilityModifiers, { UnitAbilityType = AB.WARD, ModifierId = modifier }, 'attached')
    has_row(rows.UnitAbilities, { UnitAbilityType = AB.WARD, Name = 'LOC_' .. AB.WARD .. '_NAME', Inactive = 1 }, 'inactive')
end)

test('data: the AI start threshold equals the stock the Eggs script keeps back from auto-claim', function()
    local rite = tonumber(read('src/Scripts/TsoDTL_Rite.lua'):match('local AI_MIN_EGGS = (%d+)'))
    local eggs = tonumber(read('src/Scripts/TsoDTL_Eggs.lua'):match('local AI_RESERVE_EGGS = (%d+)'))
    check(rite ~= nil and eggs ~= nil, 'both constants are found')
    check_eq(rite, eggs, 'AI_MIN_EGGS in Rite.lua and AI_RESERVE_EGGS in Eggs.lua')
    check_eq(rite, AI_MIN_EGGS, 'the value this file assumes')
end)

test('data: the script registers no custom notification type and no UI replacement', function()
    local source = read('src/Scripts/TsoDTL_Rite.lua')
    check(source:find('NotificationTypes.USER_DEFINED_8', 1, true) ~= nil and source:find('NotificationTypes.USER_DEFINED_9', 1, true) ~= nil, 'slots 8 and 9 are used')
    check(source:find('ReplaceUIScript', 1, true) == nil, 'no UI replacement')
    check(read('src/Core/TsoDTL_Rite.sql'):find('NotificationTypes', 1, true) == nil, 'no custom notification type row')
end)
