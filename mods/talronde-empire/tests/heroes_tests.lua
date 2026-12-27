-- Tests for src/Compat/TsoDTL_Compat_Heroes.lua (Melita, Heroes & Legends, #79) against the stub engine.
-- They prove the script logic only; whether abilities change units, relics drop and the engine honors the commands needs Lua.log from a game.

local Stub = require('stub_engine')

local real_print = print

local TALRONDE, CECIL, ROME = 'CIVILIZATION_TSOD_TALRONDE', 'CIVILIZATION_TSOD_CECIL_EMPIRE', 'CIVILIZATION_ROME'
local HERO, DRAGON = 'UNIT_TSOD_TALRONDE_HERO_MELITA', 'UNIT_TSOD_TALRONDE_MELITA_DRAGON'
local PK = 'TSOD_TALRONDE_MELITA_'
local FORM_ENVOY, FORM_DRAGON = 'ABILITY_TSOD_TALRONDE_MELITA_FORM_ENVOY', 'ABILITY_TSOD_TALRONDE_MELITA_FORM_DRAGON'
local DAZED, PARKED = 'ABILITY_TSOD_TALRONDE_MELITA_DAZED', 'ABILITY_TSOD_TALRONDE_MELITA_PARKED'
local function ERA(step) return 'ABILITY_TSOD_TALRONDE_MELITA_ERA_' .. step end
local TO_DRAGON, TO_ENVOY = 'GameEvents.TSOD_TALRONDE_MELITA_SWITCH_DRAGON', 'GameEvents.TSOD_TALRONDE_MELITA_SWITCH_ENVOY'
local CAST = 'GameEvents.TSOD_TALRONDE_MELITA_CAST_SKILL'
local EV_ADD = 'TSOD_TALRONDE_ADD_BRANCH_UNIT'
local DIRECTIONS = { { 1, 0 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { 0, -1 }, { 1, -1 } }

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

-- Hex distance on the layout of DIRECTIONS.
local function distance(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return math.max(math.abs(dx), math.abs(dy), math.abs(dx + dy))
end

-- A fresh world with the Gameplay script loaded. opts.modeOff leaves the Heroes rows out of the database.
local function world(opts)
    opts = opts or {}
    local units = {
        { UnitType = HERO, Combat = 20, RangedCombat = 32 }, { UnitType = DRAGON, Combat = 37, RangedCombat = 32 },
        { UnitType = 'UNIT_ARCHER', Combat = 15, RangedCombat = 25 }, { UnitType = 'UNIT_WARRIOR', Combat = 20 },
        { UnitType = 'UNIT_BUILDER' },
    }
    if opts.modeOff then units = { { UnitType = 'UNIT_WARRIOR', Combat = 20 } } end
    local gameinfo = {
        Units = Stub.info_table(units, 'UnitType'),
        Technologies = Stub.info_table({ { TechnologyType = 'TECH_MINING' }, { TechnologyType = 'TECH_POTTERY' } }, 'TechnologyType'),
        Civics = Stub.info_table({ { CivicType = 'CIVIC_CODE_OF_LAWS' } }, 'CivicType'),
        Resources = Stub.info_table({ { ResourceType = 'RESOURCE_IRON' }, { ResourceType = 'RESOURCE_TSOD_TALRONDE_MELITA_PATRON' } }, 'ResourceType'),
    }
    if not opts.modeOff then
        gameinfo.HeroClasses = Stub.info_table({ { HeroClassType = 'HEROCLASS_ANANSI' }, { HeroClassType = 'HEROCLASS_TSOD_TALRONDE_MELITA' } }, 'HeroClassType')
    end
    local W = Stub.reset({ turn = 10, gameinfo = gameinfo })
    W.log, W.floats, W.discovered, W.tokens, W.boosts, W.killed, W.places, W.addCalls = {}, {}, {}, {}, {}, {}, {}, {}
    W.gameEra, W.nextUnit, W.blocked, W.refuse, W.water, W.mountain, W.favor = 1, 100, {}, {}, {}, {}, {}
    print = function(...)
        table.insert(W.log, table.concat({ ... }, ' '))
        if os.getenv('HEROES_TEST_LOG') then real_print(...) end
    end
    Locale = { Lookup = function(tag) return tag end }
    Game.GetEras = function() return { GetCurrentEra = function() return W.gameEra end } end
    Game.AddWorldViewText = function(_, text) table.insert(W.floats, text) end
    Game.GetHeroesManager = function()
        return { SetHeroDiscovered = function(_, id, class, on) W.discovered[id] = { class = class, on = on } end }
    end
    PlayerManager.GetAliveIDs = function()
        local list = {}
        for id = 0, 63 do
            local player = W.players[id]
            if player ~= nil and player.alive then table.insert(list, id) end
        end
        return list
    end
    Map.GetPlotDistance = distance
    local plotOf = Map.GetPlot
    Map.GetPlot = function(x, y)
        local plot = plotOf(x, y)
        if plot ~= nil and plot.IsWater == nil then
            function plot:IsWater() return W.water[self.x .. ',' .. self.y] == true end
            function plot:IsMountain() return W.mountain[self.x .. ',' .. self.y] == true end
        end
        return plot
    end
    Map.GetAdjacentPlot = function(x, y, direction)
        local step = DIRECTIONS[direction + 1]
        return Map.GetPlot(x + step[1], y + step[2])
    end

    -- What a script's own PlaceUnit and Kill cause is delivered only after the running handler returns (live round 20).
    local fire, queue, depth = W.fire, {}, 0
    local function post(...) table.insert(queue, { ... }) end
    W.fire = function(...)
        depth = depth + 1
        local n = fire(...)
        while depth == 1 and #queue > 0 do fire(unpack(table.remove(queue, 1))) end
        depth = depth - 1
        return n
    end

    W.make_unit = function(playerID, typeName, x, y)
        local owner = W.players[playerID]
        W.nextUnit = W.nextUnit + 1
        local unit = { id = W.nextUnit, owner = owner, typeName = typeName, x = x, y = y, damage = 0, moves = 3, attacks = 1, charges = 6,
            abilities = {}, props = {} }
        function unit:GetID() return self.id end
        function unit:GetType() return GameInfo.Units[self.typeName].Index end
        function unit:GetOwner() return self.owner.id end
        function unit:GetX() return self.x end
        function unit:GetY() return self.y end
        function unit:GetDamage() return self.damage end
        function unit:GetMaxDamage() return 100 end
        function unit:SetDamage(value) self.damage = value end
        function unit:ChangeDamage(delta) self.damage = math.max(0, self.damage + delta) end
        function unit:GetMovesRemaining() return self.moves end
        function unit:ChangeMovesRemaining(delta) self.moves = self.moves + delta end
        function unit:GetAttacksRemaining() return self.attacks end
        function unit:GetActionCharges() return self.charges end
        function unit:SetActionCharges(value) self.charges = value end
        function unit:GetProperty(key) return Stub.stored(self.props[key]) end
        function unit:SetProperty(key, value) self.props[key] = value end
        function unit:GetAbility()
            local me = self
            return {
                GetAbilityCount = function(_, name) return me.abilities[name] or 0 end,
                ChangeAbilityCount = function(_, name, delta) me.abilities[name] = (me.abilities[name] or 0) + delta end,
            }
        end
        table.insert(owner.units, unit)
        return unit
    end
    local function take(unit)
        for i, other in ipairs(unit.owner.units) do
            if other == unit then table.remove(unit.owner.units, i) break end
        end
        unit.dead = true
    end
    -- What the engine does when a unit leaves the map on its own (combat, lifespan).
    W.remove = function(unit)
        take(unit)
        W.fire('Events.UnitRemovedFromMap', unit.owner.id, unit.id)
    end
    UnitManager = {
        InitUnit = function(playerID, typeName, x, y)
            if W.blocked[x .. ',' .. y] then return nil end
            local unit = W.make_unit(playerID, typeName, x, y)
            W.fire('Events.UnitAddedToMap', playerID, unit.id, x, y)
            return unit
        end,
        PlaceUnit = function(unit, x, y)
            if W.refuse[x .. ',' .. y] then return end
            unit.x, unit.y = x, y
            table.insert(W.places, unit.id .. '@' .. x .. ',' .. y)
            post('Events.UnitTeleported', unit.owner.id, unit.id, x, y)     -- never UnitMoved
        end,
        Kill = function(unit)
            table.insert(W.killed, unit.id)
            take(unit)
            post('Events.UnitRemovedFromMap', unit.owner.id, unit.id)
        end,
    }
    GameEvents[EV_ADD] = { Call = function(name) table.insert(W.addCalls, name) end }
    W.Melita = assert(load(read('src/Compat/TsoDTL_Compat_Heroes.lua'), '=TsoDTL_Compat_Heroes.lua'))()
    return W
end

-- Adds a player. opts: civ, human, major (default true), alive, war (set of player ids), cityState.
local function add_player(W, id, opts)
    opts = opts or {}
    local p = W.player(id, opts.civ or TALRONDE, 'LEADER_X', { human = opts.human, major = opts.major, alive = opts.alive })
    p.units, p.war, p.gold, p.favor, p.res, p.techs = {}, opts.war or {}, 0, 0, {}, {}
    function p:IsBarbarian() return opts.barbarian == true end
    function p:GetUnits()
        return {
            Members = function() local list = {}; for i, unit in ipairs(p.units) do list[i] = unit end; return ipairs(list) end,
            FindID = function(_, unitID) for _, unit in ipairs(p.units) do if unit.id == unitID then return unit end end end,
        }
    end
    function p:GetResources()
        return {
            GetResourceAmount = function(_, index) return p.res[index] or 0 end,
            ChangeResourceAmount = function(_, index, delta) p.res[index] = (p.res[index] or 0) + delta end,
        }
    end
    function p:GetTreasury() return { ChangeGoldBalance = function(_, delta) p.gold = p.gold + delta end } end
    function p:GetInfluence()
        return {
            CanReceiveInfluence = function() return opts.cityState == true end,
            GiveFreeTokenToPlayer = function(_, other) table.insert(W.tokens, other) end,
        }
    end
    function p:GetDiplomacy()
        return {
            IsAtWarWith = function(_, other) return p.war[other] == true end,
            ChangeFavor = function(_, delta) p.favor = p.favor + delta end,
        }
    end
    function p:GetTechs()
        return {
            HasTech = function() return false end,
            HasBoostBeenTriggered = function(_, index) return W.boosts['t' .. index] == true end,
            TriggerBoost = function(_, index) W.boosts['t' .. index] = true end,
        }
    end
    function p:GetCulture()
        return {
            HasCivic = function() return false end,
            HasBoostBeenTriggered = function(_, index) return W.boosts['c' .. index] == true end,
            TriggerBoost = function(_, index) W.boosts['c' .. index] = true end,
        }
    end
    return p
end

local function rec(player, key) return player.props[PK .. key] end
local function body(player) return player:GetUnits():FindID(rec(player, 'BODY')) end
local function type_of(unit) return unit.typeName end
local function patron(player) return player.res[1] or 0 end
local function forms(unit) return (unit.abilities[FORM_ENVOY] or 0) .. (unit.abilities[FORM_DRAGON] or 0) end

-- A hero built by the project (or recalled): the unit, then the UnitAddedToMap event.
local function hero_unit(W, player, x, y)
    local unit = W.make_unit(player.id, HERO, x or 5, y or 5)
    unit.props.LIFESPAN = 30
    W.fire('Events.UnitAddedToMap', player.id, unit.id, unit.x, unit.y)
    return unit
end

-- World with a Talronde owner (id 0) and her hero on 5,5.
local function claimed(opts)
    local W = world()
    local p = add_player(W, 0, opts or { human = true })
    return W, p, hero_unit(W, p)
end

-- Switches to the dragon and gives it movement again, as a new turn would.
local function as_dragon(W, p)
    W.fire(TO_DRAGON, p.id, body(p).id)
    local unit = body(p)
    unit.moves = 3
    return unit
end

local function no_errors(W)
    for _, line in ipairs(W.log) do
        check(not line:find(' failed') and not line:find('not available') and not line:find('not reachable'), 'logged: ' .. line)
    end
end

-- ---------------------------------------------------------------- 1. Wiring

test('wiring: without the Heroes rows the script registers nothing', function()
    local W = world({ modeOff = true })
    local n = 0
    for _, list in pairs(W.handlers) do n = n + #list end
    check_eq(n, 0, 'no handlers')
end)

test('wiring: events, commands and the branch unit', function()
    local W = world()
    for _, name in ipairs({ 'Events.LoadScreenClose', 'Events.CityAddedToMap', 'GameEvents.PlayerTurnStarted',
        'GameEvents.PlayerTurnStartComplete', 'Events.PlayerTurnDeactivated', 'Events.UnitAddedToMap', 'Events.UnitMoved',
        'Events.UnitTeleported', 'Events.UnitDamageChanged', 'Events.UnitRemovedFromMap', TO_DRAGON, TO_ENVOY, CAST }) do
        check_eq(#(W.handlers[name] or {}), 1, name)
    end
    W.fire('Events.LoadScreenClose')
    check_eq(#W.addCalls, 1, 'branch list told once')
    check_eq(W.addCalls[1], HERO, 'the human form joins the branch list')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 2. Claim and summon right

test('claim: Talronde and Cecil discover her and hold one patron resource, others nothing', function()
    local W = world()
    local tal, cecil, rome = add_player(W, 0), add_player(W, 1, { civ = CECIL }), add_player(W, 2, { civ = ROME })
    W.fire('Events.LoadScreenClose')
    check_eq(patron(tal), 1, 'Talronde holds one')
    check_eq(patron(cecil), 1, 'Cecil holds one')
    check_eq(patron(rome), 0, 'Rome holds none')
    check_eq(W.discovered[0] and W.discovered[0].on, true, 'Talronde discovers her, third argument true')
    check_eq(W.discovered[1] and W.discovered[1].class, 1, 'Cecil discovers the hero class')
    check_eq(W.discovered[2], nil, 'Rome discovers nothing')
    W.fire('Events.CityAddedToMap', 0, 1, 3, 3)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(patron(tal), 1, 'repeated grants keep exactly one')
    no_errors(W)
end)

test('claim: the first claim takes every patron resource, and no turn gives it back', function()
    local W = world()
    local tal, cecil = add_player(W, 0), add_player(W, 1, { civ = CECIL })
    W.fire('Events.LoadScreenClose')
    hero_unit(W, cecil)
    check_eq(W.fire and Game:GetProperty('TSOD_TALRONDE_MELITA_CLAIMED'), 1, 'claimed by Cecil')
    check_eq(patron(tal), 0, 'Talronde loses it')
    check_eq(patron(cecil), 0, 'Cecil loses it')
    W.fire('GameEvents.PlayerTurnStarted', 0)
    W.fire('Events.CityAddedToMap', 0, 2, 4, 4)
    check_eq(patron(tal), 0, 'and it stays gone')
    no_errors(W)
end)

test('claim: a dead player and an empty slot are never read', function()
    local W = world()
    local dead = add_player(W, 5, { alive = false })
    function dead:GetProperty() error('a property of an unused slot was read') end
    W.fire('Events.LoadScreenClose')
    for _, id in ipairs({ 5, 9 }) do
        W.fire('GameEvents.PlayerTurnStarted', id)
        W.fire('Events.PlayerTurnDeactivated', id)
        W.fire('Events.UnitAddedToMap', id, 1, 0, 0)
        W.fire('Events.UnitMoved', id, 1, 0, 0)
        W.fire('Events.UnitTeleported', id, 1, 0, 0)
        W.fire('Events.UnitDamageChanged', id, 1)
        W.fire('Events.UnitRemovedFromMap', id, 1)
    end
    W.Melita.FollowAll()
    no_errors(W)
end)

-- ---------------------------------------------------------------- 3. Switch to the dragon

test('switch: the dragon takes the tile and the numbers, the hero rests under it', function()
    local W, p, hero = claimed()
    hero.damage, hero.moves = 30, 2
    p.props[PK .. 'CHARGES'] = 4
    check_eq(rec(p, 'HERO'), hero.id, 'registered')
    check_eq(forms(hero), '10', 'the human form ability')
    W.fire(TO_DRAGON, 0, hero.id)
    local dragon = body(p)
    check(dragon ~= nil and type_of(dragon) == DRAGON, 'a dragon body')
    check(dragon.x == 5 and dragon.y == 5, 'on the same tile')
    check_eq(dragon.damage, 30, 'damage carried over')
    check_eq(dragon.charges, 4, 'charges carried over')
    check_eq(dragon.moves, 0, 'a switch uses all movement')
    check_eq(forms(dragon), '01', 'the dragon form ability')
    check_eq(#W.killed, 0, 'the hero is not killed')
    check(hero.x == 5 and hero.y == 5, 'the hero rests on the same tile')
    check_eq(hero.abilities[PARKED], 1, 'parked')
    check_eq(forms(hero), '00', 'no form ability while resting')
    check_eq(hero.moves, 0, 'no movement while resting')
    check_eq(W.places[#W.places], hero.id .. '@5,5', 'the hero arrived last')
    check(W.places[#W.places - 1] ~= hero.id .. '@5,5', 'after stepping aside')
    check_eq(rec(p, 'FORM'), 2, 'form recorded')
    check_eq(rec(p, 'SELECT'), dragon.id, 'the UI selects the new body')
    no_errors(W)
end)

test('switch: a tile that refuses the new body puts it on a neighbour, with the hero under it', function()
    local W, p, hero = claimed()
    W.blocked['5,5'] = true
    W.fire(TO_DRAGON, 0, hero.id)
    local dragon = body(p)
    check(dragon ~= nil and type_of(dragon) == DRAGON and (dragon.x ~= 5 or dragon.y ~= 5), 'on a neighbour')
    check(hero.x == dragon.x and hero.y == dragon.y, 'the hero follows there')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 4. Switch rules

local function block(W, p, target)
    return W.Melita.SwitchBlock(p, body(p), target)
end

test('switch rules: moves, attack, skill, last turn, foreign land, in that order', function()
    local W, p, hero = claimed()
    add_player(W, 1, { civ = ROME })
    check_eq(block(W, p, 1), 'SAME_FORM', 'already in that form')
    hero.moves = 0
    hero.attacks = 0
    check_eq(block(W, p, 2), 'NO_MOVES', 'no movement')
    hero.moves = 3
    check_eq(block(W, p, 2), 'ATTACKED', 'attacked this turn')
    hero.attacks = 1
    p.props[PK .. 'CAST_TURN'] = W.turn
    check_eq(block(W, p, 2), 'CAST', 'used a skill this turn')
    p.props[PK .. 'CAST_TURN'] = W.turn - 1
    p.props[PK .. 'LIFESPAN'] = 1
    check_eq(block(W, p, 2), 'LAST_TURN', 'the last turn allows the human form only')
    p.props[PK .. 'LIFESPAN'] = 2
    Map.GetPlot(5, 5).owner = 1
    check_eq(block(W, p, 2), 'FOREIGN', 'peaceful foreign land')
    local ok, why = W.Melita.Switch(0, hero.id, 2)
    check(ok == false and why == 'FOREIGN' and body(p) == hero, 'refused and unchanged')
    p.war[1] = true
    check_eq(block(W, p, 2), nil, 'land of an enemy is allowed')
    p.war[1] = nil
    add_player(W, 63, { civ = 'CIVILIZATION_BARBARIAN', barbarian = true, major = false })
    Map.GetPlot(5, 5).owner = 63
    check_eq(block(W, p, 2), nil, 'barbarian land is allowed')
    Map.GetPlot(5, 5).owner = 0
    check_eq(block(W, p, 2), nil, 'own land is allowed')
    ok, why = W.Melita.Switch(0, hero.id + 1000, 2)
    check(ok == false and why == 'NO_UNIT', 'only the body switches')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 5. Switch back

test('switch back: the numbers return to the hero and the script\'s own kill is ignored', function()
    local W, p, hero = claimed()
    hero.props.LIFESPAN = 17
    local dragon = as_dragon(W, p)
    dragon.damage = 45
    p.props[PK .. 'CHARGES'] = 3
    W.fire(TO_ENVOY, 0, dragon.id)
    check_eq(body(p), hero, 'the hero is the body again')
    check_eq(dragon.dead, true, 'the dragon body is removed')
    check_eq(#W.killed, 1, 'only it')
    check_eq(hero.damage, 45, 'damage back on the hero')
    check_eq(hero.charges, 3, 'charges back on the hero')
    check_eq(hero.moves, 0, 'no movement')
    check_eq(hero.abilities[PARKED], 0, 'not parked')
    check_eq(forms(hero), '10', 'human form ability')
    check_eq(hero.props.LIFESPAN, 17, 'lifespan untouched')
    check_eq(rec(p, 'HERO'), hero.id, 'the record survives the script kill')
    check_eq(rec(p, 'SELECT'), hero.id, 'the UI selects the hero')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 6. Following

test('follow: the hero travels under the dragon', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.x, dragon.y = 3, 4
    W.fire('Events.UnitMoved', 0, dragon.id, 3, 4)
    check(hero.x == 3 and hero.y == 4, 'on the move event')
    check(rec(p, 'BX') == 3 and rec(p, 'BY') == 4, 'the body tile is recorded')
    dragon.x, dragon.y = 6, 6
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check(hero.x == 6 and hero.y == 6, 'at the turn start')
    hero.x, hero.y = 6, 7
    W.fire('Events.UnitMoved', 0, hero.id, 6, 7)
    check(hero.x == 6 and hero.y == 6, 'pushed off the stack, it comes back')
    hero.x, hero.y = 6, 7
    W.fire('Events.PlayerTurnDeactivated', 0)
    check(hero.x == 6 and hero.y == 6, 'at the turn end')
    hero.x, hero.y, hero.moves = 1, 1, 3
    W.fire('Events.LoadScreenClose')
    check(hero.x == 6 and hero.y == 6 and hero.moves == 0, 'after a load')
    no_errors(W)
end)

-- One melee kill as the engine reports it (live round 20): no UnitMoved, and the body is on the new tile from the first event.
local function advance(W, unit, x, y)
    local owner, id = unit:GetOwner(), unit.id
    unit.x, unit.y = x, y
    W.fire('GameEvents.OnCombatOccurred', owner, id, 1, 999)
    W.fire('Events.UnitDamageChanged', owner, id, unit.damage, 0, 100)
    W.fire('Events.UnitKilledInCombat', 1, 999, owner, id)
    W.fire('Events.UnitMovementPointsChanged', owner, id, unit.moves)
    W.fire('Events.UnitTeleported', owner, id, x, y)
end

test('follow: a melee advance sends no UnitMoved, the hero goes with the body on its teleport', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    local placed = #W.places
    advance(W, dragon, 6, 5)
    check(hero.x == 6 and hero.y == 5, 'the hero is on the new tile')
    check(rec(p, 'BX') == 6 and rec(p, 'BY') == 5, 'the new tile is recorded')
    check_eq(W.places[#W.places], hero.id .. '@6,5', 'the hero arrived after the body')
    check_eq(#W.places - placed, 1, 'one placement: its own teleport asks for nothing more')
    check_eq(hero.moves, 0, 'no movement while resting')
    no_errors(W)
end)

test('follow: into a captured city, the body is still outside at CityConquered', function()
    local W, p, hero = claimed()
    add_player(W, 1, { civ = ROME })
    local dragon = as_dragon(W, p)
    W.fire('GameEvents.CityConquered', 0, 1, 1, 5, 6)
    check(hero.x == 5 and hero.y == 5, 'nothing to follow yet')
    dragon.x, dragon.y = 5, 6
    W.fire('GameEvents.OnCombatOccurred', 0, dragon.id, -1, -1)
    W.fire('Events.UnitDamageChanged', 0, dragon.id, 9, 0, 100)
    W.fire('Events.UnitMovementPointsChanged', 0, dragon.id, 2)
    W.fire('Events.UnitTeleported', 0, dragon.id, 5, 6)
    check(hero.x == 5 and hero.y == 6, 'the hero is in the city')
    check(rec(p, 'BX') == 5 and rec(p, 'BY') == 6, 'the city tile is recorded')
    check_eq(W.places[#W.places], hero.id .. '@5,6', 'the hero arrived after the body')
    no_errors(W)
end)

test('follow: a queued event names an old tile, the units themselves are read', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.x, dragon.y = 7, 5
    W.fire('Events.UnitMoved', 0, dragon.id, 6, 5)
    check(hero.x == 7 and hero.y == 5, 'after a move event')
    check(rec(p, 'BX') == 7 and rec(p, 'BY') == 5, 'its tile is recorded')
    dragon.x, dragon.y = 8, 5
    W.fire('Events.UnitTeleported', 0, dragon.id, 6, 5)
    check(hero.x == 8 and hero.y == 5, 'after a teleport event')
    check(rec(p, 'BX') == 8 and rec(p, 'BY') == 5, 'its tile is recorded too')
    no_errors(W)
end)

test('follow: the turn end and a load record the tile no event told', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.x, dragon.y = 3, 3
    W.fire('Events.PlayerTurnDeactivated', 0)
    check(hero.x == 3 and hero.y == 3, 'the hero at the turn end')
    check(rec(p, 'BX') == 3 and rec(p, 'BY') == 3, 'the record at the turn end')
    dragon.x, dragon.y = 4, 3
    W.fire('Events.LoadScreenClose')
    check(hero.x == 4 and hero.y == 3, 'the hero after a load')
    check(rec(p, 'BX') == 4 and rec(p, 'BY') == 3, 'the record after a load')
    no_errors(W)
end)

test('follow: nothing is realigned while the script places its own units', function()
    local W, p, hero = claimed()
    local init = UnitManager.InitUnit
    UnitManager.InitUnit = function(...)
        -- a handler running in the middle of the switch: the hero has stepped aside and is still the recorded body
        W.fire('Events.UnitMoved', 0, hero.id, hero.x, hero.y)
        W.fire('Events.UnitTeleported', 0, hero.id, hero.x, hero.y)
        check(rec(p, 'BX') == 5 and rec(p, 'BY') == 5, 'the tile stepped aside to is not the body tile')
        return init(...)
    end
    W.fire(TO_DRAGON, 0, hero.id)
    check(body(p) ~= hero and hero.x == 5 and hero.y == 5, 'switched, the hero under the dragon')
    no_errors(W)
end)

test('follow: a teleport of the resting hero is not answered, so a placement cannot ask for the next', function()
    local W, p, hero = claimed()
    as_dragon(W, p)
    hero.x, hero.y = 6, 7
    local placed = #W.places
    W.fire('Events.UnitTeleported', 0, hero.id, 6, 7)
    check_eq(#W.places, placed, 'no placement')
    W.fire('Events.PlayerTurnDeactivated', 0)
    check(hero.x == 5 and hero.y == 5, 'the turn end brings it back')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 7. Death

test('death: a dragon killed in combat takes the hero down on that tile, once', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.x, dragon.y = 7, 8
    W.fire('Events.UnitMoved', 0, dragon.id, 7, 8)
    W.remove(dragon)
    check_eq(hero.dead, true, 'the hero is killed')
    check(hero.x == 7 and hero.y == 8, 'where the body fell')
    check_eq(#W.killed, 1, 'killed once')
    check_eq(rec(p, 'HERO'), nil, 'the record is cleared')
    check_eq(rec(p, 'BODY'), nil, 'body too')
    no_errors(W)
end)

test('death: after an advance the hero falls on the new tile; a dying body is already off the map', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    advance(W, dragon, 6, 5)
    dragon.x, dragon.y = -9999, -9999
    W.fire('GameEvents.OnCombatOccurred', 1, 999, 0, dragon.id)
    W.fire('Events.UnitDamageChanged', 0, dragon.id, 100, 99, 100)
    W.fire('Events.UnitTeleported', 0, dragon.id, -9999, -9999)
    W.fire('Events.PlayerTurnDeactivated', 0)
    W.fire('Events.LoadScreenClose')
    check(hero.x == 6 and hero.y == 5, 'the hero is not taken off the map')
    check(rec(p, 'BX') == 6 and rec(p, 'BY') == 5, 'the last tile is kept')
    W.remove(dragon)
    check_eq(hero.dead, true, 'killed')
    check(hero.x == 6 and hero.y == 5, 'where the body last stood')
    check_eq(rec(p, 'HERO'), nil, 'record cleared')
    no_errors(W)
end)

test('death: a move reported after the body left the map still names its last tile', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.x, dragon.y = -9999, -9999
    W.fire('Events.UnitMoved', 0, dragon.id, 6, 6)
    W.remove(dragon)
    check(hero.dead == true and hero.x == 6 and hero.y == 6, 'the hero falls there')
    no_errors(W)
end)

test('death: a tile that refuses the hero puts it on a land neighbour', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.x, dragon.y = 9, 9
    W.fire('Events.UnitMoved', 0, dragon.id, 9, 9)
    hero.x, hero.y = 2, 2
    W.refuse['9,9'] = true
    W.water['10,9'] = true
    W.remove(dragon)
    check_eq(hero.dead, true, 'killed')
    check_eq(distance(hero.x, hero.y, 9, 9), 1, 'next to the fallen body')
    check(not (hero.x == 10 and hero.y == 9), 'not on water')
    no_errors(W)
end)

test('death: the hero dying in human form only clears the record', function()
    local W, p, hero = claimed()
    W.remove(hero)
    check_eq(rec(p, 'HERO'), nil, 'record cleared')
    check_eq(#W.killed, 0, 'no kill by the script')
    no_errors(W)
end)

test('death: the resting hero ending takes the dragon body with it', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    W.remove(hero)
    check_eq(dragon.dead, true, 'body removed')
    check_eq(rec(p, 'HERO'), nil, 'record cleared')
    no_errors(W)
end)

test('death: a body found missing at the turn start takes the hero with it', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    for i, unit in ipairs(p.units) do if unit == dragon then table.remove(p.units, i) break end end
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(hero.dead, true, 'killed')
    check_eq(rec(p, 'HERO'), nil, 'record cleared')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 8. Last turn

test('lifespan: on the last turn the hero returns to human form on the body tile, keeping movement', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.x, dragon.y = 6, 7
    W.fire('Events.UnitMoved', 0, dragon.id, 6, 7)
    dragon.moves, dragon.attacks = 2, 0
    hero.props.LIFESPAN = 1
    W.turn = 11
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(body(p), hero, 'at the turn start')
    check(hero.x == 6 and hero.y == 7, 'on the body tile')
    check_eq(hero.moves, 2, 'the forced return keeps the movement')
    check_eq(rec(p, 'FORM'), 1, 'human form')
    no_errors(W)
end)

test('lifespan: the turn end returns it too, even with no movement', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    dragon.moves = 0
    hero.props.LIFESPAN = 1
    W.fire('Events.PlayerTurnDeactivated', 0)
    check_eq(body(p), hero, 'back to human form')
    check_eq(dragon.dead, true, 'the dragon is gone')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 9. Era abilities

test('era: the dragon body adds one step per game era, the hero none', function()
    local W, p, hero = claimed()
    local dragon = as_dragon(W, p)
    for era = 0, 8 do
        W.gameEra = era
        W.Melita.Sync(dragon)
        W.Melita.Sync(hero)
        for step = 1, 8 do
            check_eq(dragon.abilities[ERA(step)] or 0, step <= era and 1 or 0, 'era ' .. era .. ' step ' .. step)
            check_eq(hero.abilities[ERA(step)] or 0, 0, 'hero has no step ' .. step)
        end
    end
    no_errors(W)
end)

-- ---------------------------------------------------------------- 10. Visit

test('visit: a peaceful major city within two tiles gives gold, favor, a boost and uses a charge', function()
    local W, p, hero = claimed()
    local rome = add_player(W, 1, { civ = ROME })
    local city = W.city(rome, 1, 5, 7)
    W.gameEra = 2
    W.fire(CAST, 0, hero.id)
    check_eq(p.gold, 80 * 3, '80 x (era + 1)')
    check_eq(p.favor, 15, 'favor')
    check(W.boosts.t0 or W.boosts.t1 or W.boosts.c0, 'one boost')
    check_eq(rec(p, 'CHARGES'), 5, 'a charge')
    check_eq(hero.charges, 5, 'shown on the unit')
    check_eq(hero.moves, 0, 'movement used')
    check_eq(rec(p, 'CAST_TURN'), W.turn, 'turn recorded')
    check_eq(city.props['TSOD_TALRONDE_MELITA_VISITED_0'], 1, 'city marked')
    hero.moves = 3
    local ok, why = W.Melita.Cast(0, hero.id)
    check(ok == false and why == 'VISITED', 'the same city is not visited twice')
    check_eq(rec(p, 'CHARGES'), 5, 'and costs nothing')
    no_errors(W)
end)

test('visit: war, distance and no charges refuse; a city-state gives an envoy', function()
    local W, p, hero = claimed()
    local rome = add_player(W, 1, { civ = ROME })
    W.city(rome, 1, 5, 6)
    W.city(rome, 2, 5, 8)
    p.war[1] = true
    local ok, why = W.Melita.Cast(0, hero.id)
    check(ok == false and why == 'NO_CITY', 'at war: ' .. tostring(why))
    p.war[1] = nil
    table.remove(rome.cities, 1)
    ok, why = W.Melita.Cast(0, hero.id)
    check(ok == false and why == 'NO_CITY', 'three tiles away: ' .. tostring(why))
    W.fire(CAST, 0, hero.id)
    check_eq(W.floats[#W.floats], 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_CITY', 'the refusal floats')
    local minor = add_player(W, 2, { civ = 'CIVILIZATION_GENEVA', major = false, cityState = true })
    local free = add_player(W, 62, { civ = 'CIVILIZATION_FREE_CITIES', major = false })
    W.city(free, 9, 5, 4)
    ok, why = W.Melita.Cast(0, hero.id)
    check(ok == false and why == 'NO_CITY', 'a free city is no target: ' .. tostring(why))
    W.city(minor, 3, 4, 5)
    check_eq(W.Melita.Cast(0, hero.id), true, 'city-state visit')
    check_eq(W.tokens[1], 2, 'one envoy to it')
    check_eq(p.gold, 0, 'no gold from a city-state')
    hero.moves, p.props[PK .. 'CHARGES'] = 3, 0
    ok, why = W.Melita.Cast(0, hero.id)
    check(ok == false and why == 'NO_CHARGES' and #W.tokens == 1 and hero.moves == 3, 'no charges change nothing')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 11. Hard landing

test('landing: adjacent enemy soldiers lose health and movement and are dazed', function()
    local W, p = claimed()
    local rome = add_player(W, 1, { civ = ROME })
    local bystander = add_player(W, 2, { civ = ROME })
    p.war[1] = true
    local dragon = as_dragon(W, p)
    local foe = W.make_unit(1, 'UNIT_WARRIOR', 5, 6)
    local weak = W.make_unit(1, 'UNIT_WARRIOR', 6, 5)
    weak.damage = 75
    local far = W.make_unit(1, 'UNIT_WARRIOR', 5, 7)
    local civilian = W.make_unit(1, 'UNIT_BUILDER', 4, 5)
    local friend = W.make_unit(2, 'UNIT_WARRIOR', 5, 4)
    W.fire(CAST, 0, dragon.id)
    check_eq(foe.damage, 30, '30 damage')
    check_eq(foe.moves, 0, 'no movement')
    check_eq(foe.abilities[DAZED], 1, 'dazed')
    check_eq(foe.props.TSOD_TALRONDE_MELITA_DAZED_UNTIL, W.turn + 1, 'until the end of next turn')
    check_eq(weak.dead, true, 'a lethal hit kills')
    check_eq(far.damage, 0, 'two tiles away is safe')
    check_eq(civilian.damage, 0, 'civilians are safe')
    check_eq(friend.damage, 0, 'units of a player at peace are safe')
    check_eq(rec(p, 'CHARGES'), 5, 'a charge')
    check_eq(dragon.moves, 0, 'movement used')
    check_eq(W.floats[#W.floats], 'LOC_TSOD_TALRONDE_MELITA_LANDING_FLOAT_1', 'the first line')
    W.turn = 11
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(foe.abilities[DAZED], 1, 'still dazed the next turn')
    W.turn = 12
    W.fire('GameEvents.PlayerTurnStarted', 2)
    check_eq(foe.abilities[DAZED], 1, 'another player\'s turn start does not clear it')
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(foe.abilities[DAZED], 0, 'cleared')
    check_eq(foe.props.TSOD_TALRONDE_MELITA_DAZED_UNTIL, nil, 'mark removed')
    check_eq(bystander.id, 2, 'bystander')
    for i = 2, 4 do
        dragon.moves = 3
        W.fire(CAST, 0, dragon.id)
        check_eq(W.floats[#W.floats], 'LOC_TSOD_TALRONDE_MELITA_LANDING_FLOAT_' .. ((i - 1) % 3 + 1), 'the lines rotate, cast ' .. i)
    end
    no_errors(W)
end)

test('landing: nothing adjacent refuses without a charge', function()
    local W, p = claimed()
    local dragon = as_dragon(W, p)
    local ok, why = W.Melita.Cast(0, dragon.id)
    check(ok == false and why == 'NO_TARGET', tostring(why))
    check_eq(rec(p, 'CHARGES'), 6, 'no charge spent')
    check_eq(dragon.moves, 3, 'movement kept')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 12. Recall

test('recall: a new hero unit rebuilds the record and grants no resource', function()
    local W = world()
    local p = add_player(W, 0)
    W.fire('Events.LoadScreenClose')
    local first = hero_unit(W, p)
    W.remove(first)
    local again = W.make_unit(0, HERO, 3, 3)
    again.charges, again.props.LIFESPAN = 5, 30
    W.fire('Events.UnitAddedToMap', 0, again.id, 3, 3)
    check_eq(rec(p, 'HERO'), again.id, 'new record')
    check_eq(rec(p, 'BODY'), again.id, 'body')
    check_eq(rec(p, 'FORM'), 1, 'human form')
    check_eq(rec(p, 'CHARGES'), 5, 'the unit\'s charges')
    check_eq(rec(p, 'LIFESPAN'), 30, 'the unit\'s lifespan')
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(patron(p), 0, 'no resource again')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 13. AI

local function ai_world()
    local W, p, hero = claimed({ human = false })
    local rome = add_player(W, 1, { civ = ROME })
    return W, p, hero, rome
end

test('AI: an enemy within two tiles turns her into the dragon, which lands when it is adjacent', function()
    local W, p, hero = ai_world()
    p.war[1] = true
    local foe = W.make_unit(1, 'UNIT_WARRIOR', 5, 7)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    local dragon = body(p)
    check(dragon ~= hero and type_of(dragon) == DRAGON, 'switched')
    W.turn, dragon.moves, foe.x, foe.y = 11, 3, 5, 6
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(foe.damage, 30, 'landed')
    check_eq(rec(p, 'CHARGES'), 5, 'a charge')
    W.turn, dragon.moves, foe.x, foe.y = 12, 3, 10, 10
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(body(p), hero, 'back to human form with no enemy within three')
    no_errors(W)
end)

test('AI: in peace she visits a city', function()
    local W, p, hero, rome = ai_world()
    W.city(rome, 1, 5, 6)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(body(p), hero, 'stays human')
    check_eq(rec(p, 'CHARGES'), 5, 'visited')
    hero.moves = 3
    local city = W.city(rome, 2, 4, 5)
    W.fire('GameEvents.PlayerTurnStartComplete', 0)
    check_eq(city.props['TSOD_TALRONDE_MELITA_VISITED_0'], nil, 'once per turn')
    no_errors(W)
end)

test('AI: a human owner is left alone', function()
    local W, p, hero = claimed({ human = true })
    local rome = add_player(W, 1, { civ = ROME })
    W.city(rome, 1, 5, 6)
    p.war[1] = true
    W.make_unit(1, 'UNIT_WARRIOR', 5, 7)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(body(p), hero, 'no switch')
    check_eq(rec(p, 'CHARGES'), 6, 'no skill')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 14. Property round trip

test('properties: every record value is a number, so it reads back unchanged', function()
    local W, p = claimed()
    local rome = add_player(W, 1, { civ = ROME })
    W.city(rome, 1, 5, 6)
    W.fire(CAST, 0, body(p).id)
    W.turn = 11
    body(p).moves = 3
    as_dragon(W, p)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    local n = 0
    for key, value in pairs(p.props) do
        n = n + 1
        check_eq(type(value), 'number', key)
    end
    check(n >= 9, 'the record is written')
    no_errors(W)
end)

-- ---------------------------------------------------------------- 15. Data

test('data: the dragon body is a ranged unit whose melee is 5 above its ranged strength, in every era', function()
    local rows = Stub.rows('src/Compat/TsoDTL_Compat_Heroes.sql')
    local dragon = Stub.find_row(rows.Units, { UnitType = DRAGON })
    check_eq(dragon.Combat - dragon.RangedCombat, 5, 'melee above ranged at the start')
    check_eq(dragon.PromotionClass, 'PROMOTION_CLASS_RANGED', 'ranged promotions')
    for _, ai in ipairs({ 'UNITTYPE_MELEE', 'UNITTYPE_RANGED' }) do
        check(Stub.find_row(rows.UnitAiInfos, { UnitType = DRAGON, AiType = ai }), 'AI type ' .. ai)
    end
    for step = 1, 8 do
        local id = 'TSOD_TALRONDE_MELITA_ERA_' .. step
        local melee = Stub.find_row(rows.ModifierArguments, { ModifierId = id .. '_MELEE', Name = 'Amount' })
        local ranged = Stub.find_row(rows.ModifierArguments, { ModifierId = id .. '_RANGED', Name = 'Amount' })
        check(melee ~= nil and ranged ~= nil and melee.Value == ranged.Value, 'era step ' .. step .. ' is the same for both')
        check(Stub.find_row(rows.ModifierStrings, { ModifierId = id .. '_RANGED', Context = 'Preview' }), 'preview text of ranged step ' .. step)
    end
end)

test('data: the dragon form ability changes no combat strength', function()
    local rows = Stub.rows('src/Compat/TsoDTL_Compat_Heroes.sql')
    local ids = {}
    for _, row in ipairs(rows.UnitAbilityModifiers) do
        if row.UnitAbilityType == FORM_DRAGON then table.insert(ids, row.ModifierId) end
    end
    table.sort(ids)
    check_eq(table.concat(ids, ' '), 'IGNOREZOC_IGNORE_ZOC SAMURAI_NO_REDUCTION_DAMAGE TSOD_TALRONDE_MELITA_DRAGON_IGNORE_TERRAIN'
        .. ' TSOD_TALRONDE_MELITA_DRAGON_KILL_HEAL', 'form modifiers')
    for _, id in ipairs(ids) do
        local own = Stub.find_row(rows.Modifiers, { ModifierId = id })
        check(own == nil or not own.ModifierType:find('COMBAT_STRENGTH'), id .. ' is not a strength modifier')
    end
end)
