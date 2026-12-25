-- Tests for src/Scripts/TsoDTL_Dragon.lua (form switching, era strength, the Enhancer, the AI path) and src/UI/TsoDTL_DragonActions.lua against the stub engine.
-- The script's default FORM_MODE 'TYPE' is what most tests run; the 'ABILITY' route is tested by switching the mode in the loaded source (opts.abilityMode).
-- The stubs extend tests/stub_engine.lua locally: units with abilities, experience and properties, unit creation, treasury, diplomacy, eras.
-- They prove the script logic only; whether an ability changes a unit, the engine honors the unit command and a swap inherits experience needs Lua.log from a game.

local Stub = require('stub_engine')

local real_print = print

local CIV, LEADER = 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR'
local ENVOY, DRAGON = 'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY', 'UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON'
local AB = {
    ENVOY = 'ABILITY_TSOD_TALRONDE_DRAGON_FORM_ENVOY', DRAGON = 'ABILITY_TSOD_TALRONDE_DRAGON_FORM_DRAGON', STIM = 'ABILITY_TSOD_TALRONDE_STIMULANT',
}
local ERA_STEPS = { 'CLASSICAL', 'MEDIEVAL', 'RENAISSANCE', 'INDUSTRIAL', 'MODERN', 'INFORMATION' }
local function era_ability(suffix) return 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_' .. suffix end
local K = {
    STATE = 'TSOD_TALRONDE_FORM_STATE', XP = 'TSOD_TALRONDE_FORM_XP', PROMOS = 'TSOD_TALRONDE_FORM_PROMOS', SELECT = 'TSOD_TALRONDE_FORM_SELECT',
    MODE = 'TSOD_TALRONDE_FORM_MODE', TURN = 'TSOD_TALRONDE_FORM_TURN', COUNT = 'TSOD_TALRONDE_DRAGON_COUNT', UNTIL = 'TSOD_TALRONDE_STIM_UNTIL',
    READY = 'TSOD_TALRONDE_STIM_READY', COST = 'TSOD_TALRONDE_STIM_COST', PARAMS = 'TSOD_TALRONDE_DRAGON_PARAMS',
}
local EV_SWITCH, EV_INJECT, EV_ADD = 'TSOD_TALRONDE_SWITCH_FORM', 'TSOD_TALRONDE_INJECT_STIMULANT', 'TSOD_TALRONDE_ADD_BRANCH_UNIT'
-- Era indexes as the engine numbers them: Ancient 0 ... Future 8.
local ERA_NAMES = { 'ERA_ANCIENT', 'ERA_CLASSICAL', 'ERA_MEDIEVAL', 'ERA_RENAISSANCE', 'ERA_INDUSTRIAL', 'ERA_MODERN', 'ERA_ATOMIC', 'ERA_INFORMATION', 'ERA_FUTURE' }
local DIRECTIONS = { { 1, 0 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { 0, -1 }, { 1, -1 } }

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

-- A fresh world with the Gameplay script loaded. opts: abilityMode (FORM_MODE 'ABILITY'), playerEra (ERA_SOURCE 'PLAYER'), speed (CostMultiplier).
-- One whole turn start: the turn-start half and, once unit moves are restored, the AI half.
local function turn_start(W, playerID)
    W.Dragon.ProcessTurn(playerID)
    W.Dragon.ProcessAiTurn(playerID)
end

local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = 5 })
    print = function(...) if os.getenv('DRAGON_TEST_LOG') then real_print(...) end end
    W.gameEra, W.minors, W.nextUnit, W.blocked, W.addCalls, W.abilityMode = 3, {}, 100, {}, {}, opts.abilityMode == true
    GameInfo.Units = Stub.info_table({
        { UnitType = ENVOY, Maintenance = 1, PrereqTech = 'TECH_CURRENCY' },
        { UnitType = DRAGON, Maintenance = 4, PromotionClass = 'PROMOTION_CLASS_MELEE', PrereqTech = 'TECH_CURRENCY' }, { UnitType = 'UNIT_BUILDER' },
    }, 'UnitType')
    GameInfo.Technologies = Stub.info_table({ { TechnologyType = 'TECH_POTTERY' }, { TechnologyType = 'TECH_CURRENCY' } }, 'TechnologyType')
    local eras = {}
    for _, name in ipairs(ERA_NAMES) do table.insert(eras, { EraType = name }) end
    GameInfo.Eras = Stub.info_table(eras, 'EraType')
    GameInfo.UnitPromotions = Stub.info_table({
        { UnitPromotionType = 'PROMOTION_BATTLECRY', PromotionClass = 'PROMOTION_CLASS_MELEE' },
        { UnitPromotionType = 'PROMOTION_TORTOISE', PromotionClass = 'PROMOTION_CLASS_MELEE' },
        { UnitPromotionType = 'PROMOTION_ELITE_GUARD', PromotionClass = 'PROMOTION_CLASS_RECON' },
    }, 'UnitPromotionType')
    GameInfo.GameSpeeds = Stub.info_table({ { GameSpeedType = 'GAMESPEED_STANDARD', CostMultiplier = opts.speed or 100 } }, 'GameSpeedType')
    GameConfiguration = { GetGameSpeedType = function() return 0 end }
    Game.GetEras = function() return { GetCurrentEra = function() return W.gameEra end } end
    PlayerManager.GetAliveMinors = function() return W.minors end

    Map.GetAdjacentPlot = function(x, y, direction)
        local step = DIRECTIONS[direction + 1]
        return step ~= nil and Map.GetPlot(x + step[1], y + step[2]) or nil
    end
    local plotOf = Map.GetPlot
    Map.GetPlot = function(x, y)
        local plot = plotOf(x, y)
        if plot ~= nil and plot.IsWater == nil then
            function plot:IsWater() return false end
            function plot:IsMountain() return false end
        end
        return plot
    end

    UnitManager = {
        InitUnit = function(playerID, typeName, x, y)
            if W.noRoom or W.blocked[x .. ',' .. y] then return nil end
            local unit = W.make_unit(W.players[playerID], typeName, x, y)
            W.fire('Events.UnitAddedToMap', playerID, unit.id, x, y)
            return unit
        end,
        Kill = function(unit)
            for i, other in ipairs(unit.owner.units) do if other == unit then table.remove(unit.owner.units, i) break end end
            unit.dead = true
        end,
    }
    W.make_unit = function(owner, typeName, x, y, uopts)
        uopts = uopts or {}
        W.nextUnit = W.nextUnit + 1
        local unit = { id = W.nextUnit, owner = owner, typeName = typeName, x = x, y = y, damage = 0, moves = 3, abilities = {}, props = {}, xp = 0, promos = {} }
        function unit:GetID() return self.id end
        function unit:GetType() return GameInfo.Units[self.typeName].Index end
        function unit:GetOwner() return self.owner.id end
        function unit:GetX() return self.x end
        function unit:GetY() return self.y end
        function unit:GetDamage() return self.damage end
        function unit:SetDamage(value) self.damage = value end
        function unit:GetMovesRemaining() return self.moves end
        function unit:ChangeMovesRemaining(delta) self.moves = self.moves + delta end
        function unit:GetProperty(key) return Stub.stored(self.props[key]) end
        function unit:SetProperty(key, value) self.props[key] = value end
        function unit:GetAbility()
            local me = self
            return {
                GetAbilityCount = function(_, name) return me.abilities[name] or 0 end,
                ChangeAbilityCount = function(_, name, delta) me.abilities[name] = (me.abilities[name] or 0) + delta end,
            }
        end
        function unit:GetExperience()
            local me = self
            if W.xpBroken then error('no experience object') end
            return {
                GetExperiencePoints = function() return me.xp end,
                ChangeExperience = function(_, delta) me.xp = me.xp + delta end,
                HasPromotion = function(_, index) return me.promos[index] == true end,
                SetPromotion = function(_, index) me.promos[index] = true end,
            }
        end
        table.insert(owner.units, unit)
        return unit
    end

    local source = read('src/Scripts/TsoDTL_Dragon.lua')
    if opts.abilityMode then source = replace_once(source, "local FORM_MODE = 'TYPE'", "local FORM_MODE = 'ABILITY'") end
    if opts.playerEra then source = replace_once(source, "local ERA_SOURCE = 'GAME'", "local ERA_SOURCE = 'PLAYER'") end
    GameEvents[EV_ADD] = { Call = function(name) table.insert(W.addCalls, name) end }
    W.Dragon = assert(load(source, '=TsoDTL_Dragon.lua'))()
    return W
end

-- Adds a player with a treasury, diplomacy, units, techs and eras. opts: human, civ, gold, war (set of player ids), era (the player's own era), techs (set of tech types).
local function add_player(W, id, opts)
    opts = opts or {}
    local p = W.player(id, opts.civ or CIV, LEADER, { human = opts.human })
    p.gold, p.war, p.units, p.era, p.techs = opts.gold or 0, opts.war or {}, {}, opts.era or 1, opts.techs or {}
    function p:IsBarbarian() return false end
    function p:GetTreasury()
        return { GetGoldBalance = function() return p.gold end, ChangeGoldBalance = function(_, delta) p.gold = p.gold + delta end }
    end
    function p:GetDiplomacy() return { IsAtWarWith = function(_, other) return p.war[other] == true end } end
    function p:GetEras() return { GetEra = function() return p.era end } end
    function p:GetTechs()
        return { HasTech = function(_, index) local row = GameInfo.Technologies[index]; return row ~= nil and p.techs[row.TechnologyType] == true end }
    end
    function p:GetUnits()
        return {
            Members = function() local list = {}; for i, unit in ipairs(p.units) do list[i] = unit end; return ipairs(list) end,
            FindID = function(_, unitID) for _, unit in ipairs(p.units) do if unit.id == unitID then return unit end end end,
        }
    end
    return p
end

local function foreign(W, id, opts)
    opts = opts or {}
    opts.civ = opts.civ or 'CIVILIZATION_ROME'
    return add_player(W, id, opts)
end

-- A Dragon unit as the engine delivers a built one: created, then the UnitAddedToMap event.
local function build(W, player, typeName, x, y)
    return UnitManager.InitUnit(player.id, typeName or DRAGON, x or 2, y or 2)
end

local function dragon_form(W, unit)
    unit.props[K.STATE] = 1
    W.Dragon.Sync(unit)
    return unit
end

-- The unit a switch made, as the script publishes it for the UI.
local function made_by_switch(player)
    return player:GetUnits():FindID(player.props[K.SELECT])
end

-- ---------------------------------------------------------------- Era strength

test('era: the active steps follow the game era, the Atomic era adds none and the Information era completes them', function()
    local W = world()
    local p = add_player(W, 0)
    local unit = dragon_form(W, build(W, p))
    local function active() local n = {}; for _, s in ipairs(ERA_STEPS) do n[#n + 1] = unit.abilities[era_ability(s)] or 0 end; return table.concat(n) end
    W.gameEra = 0; W.Dragon.Sync(unit); check_eq(active(), '000000', 'Ancient: no step')
    W.gameEra = 1; W.Dragon.Sync(unit); check_eq(active(), '100000', 'Classical: one step')
    W.gameEra = 3; W.Dragon.Sync(unit); check_eq(active(), '111000', 'Renaissance: three steps')
    W.gameEra = 6; W.Dragon.Sync(unit); check_eq(active(), '111110', 'Atomic: the Modern step only')
    W.gameEra = 7; W.Dragon.Sync(unit); check_eq(active(), '111111', 'Information: all steps')
    W.gameEra = 8; W.Dragon.Sync(unit); check_eq(active(), '111111', 'Future adds none')
    W.gameEra = 2; W.Dragon.Sync(unit); check_eq(active(), '110000', 'an earlier era takes steps back')
end)

test('era: ERA_SOURCE PLAYER reads the owner era, not the game era', function()
    local W = world({ playerEra = true })
    local p = add_player(W, 0, { era = 1 })
    W.gameEra = 5
    local unit = dragon_form(W, build(W, p))
    check_eq(unit.abilities[era_ability('CLASSICAL')], 1, 'player era 1 holds the Classical step')
    check_eq(unit.abilities[era_ability('MEDIEVAL')] or 0, 0, 'the game era 5 is not read')
    p.era = 4; W.Dragon.Sync(unit)
    check_eq(unit.abilities[era_ability('INDUSTRIAL')], 1, 'the owner era 4 holds the Industrial step')
    check_eq(W.Dragon.EraIndex(0), 4, 'EraIndex reads the owner era')
end)

test('era: a failing era reading counts as the start; the Envoy has no steps and the Dragon unit holds the dragon form and its steps', function()
    local W = world()
    local p = add_player(W, 0, { human = true })
    Game.GetEras = function() error('no eras') end
    check_eq(W.Dragon.EraIndex(0), 0, 'fallback to 0')
    Game.GetEras = function() return { GetCurrentEra = function() return 4 end } end
    local envoy, dragon = build(W, p, ENVOY), build(W, p, DRAGON)
    check_eq(next(envoy.abilities), nil, 'the Envoy carries no ability and no era step')
    check_eq(dragon.abilities[AB.DRAGON], 1, 'a Dragon unit carries the dragon ability')
    check_eq(dragon.abilities[AB.ENVOY] or 0, 0, 'and never the human ability')
    check_eq(dragon.abilities[era_ability('INDUSTRIAL')], 1, 'and the era steps')

    local W2 = world({ abilityMode = true })
    local human = build(W2, add_player(W2, 0, { human = true }))
    check_eq(human.abilities[era_ability('CLASSICAL')] or 0, 0, 'ability mode: human form carries no era step')
    check_eq(human.abilities[AB.ENVOY], 1, 'ability mode: human form carries the human ability')
end)

-- ---------------------------------------------------------------- Form: abilities in one unit (FORM_MODE 'ABILITY', not the default)

test('ability form: a built Dragon starts in human form for a human player and as a dragon for an AI', function()
    local W = world({ abilityMode = true })
    local human, ai = add_player(W, 0, { human = true }), add_player(W, 1)
    local mine, theirs = build(W, human), build(W, ai)
    check_eq(mine.props[K.STATE], 0, 'human player: human form')
    check_eq(mine.abilities[AB.ENVOY], 1, 'human ability granted')
    check_eq(mine.abilities[AB.DRAGON] or 0, 0, 'no dragon ability')
    check_eq(theirs.props[K.STATE], 1, 'AI player: dragon form')
    check_eq(theirs.abilities[AB.DRAGON], 1, 'dragon ability granted')
    local envoy = build(W, human, ENVOY)
    check_eq(envoy.props[K.STATE], 0, 'an Envoy unit is always the human form')
    check_eq(next(envoy.abilities), nil, 'an Envoy unit carries no ability')
end)

test('ability form: the switch swaps the two abilities, keeps the unit and spends one movement', function()
    local W = world({ abilityMode = true })
    local p = add_player(W, 0, { human = true })
    local unit = build(W, p)
    unit.damage = 30
    check_eq(W.Dragon.SwitchForm(0, unit.id), 'OK', 'to dragon form')
    check_eq(unit.props[K.STATE], 1, 'state')
    check_eq(unit.abilities[AB.DRAGON], 1, 'dragon ability')
    check_eq(unit.abilities[AB.ENVOY], 0, 'human ability taken back')
    check_eq(unit.abilities[era_ability('RENAISSANCE')], 1, 'era steps follow the dragon form')
    check_eq(unit.moves, 2, 'one movement spent')
    check_eq(unit.damage, 30, 'the same unit, damage untouched')
    check_eq(p.units[1], unit, 'no unit was replaced')
    check_eq(W.Dragon.SwitchForm(0, unit.id), 'OK', 'back to human form')
    check_eq(unit.abilities[AB.DRAGON], 0, 'dragon ability taken back')
    check_eq(unit.abilities[AB.ENVOY], 1, 'human ability')
    check_eq(unit.abilities[era_ability('CLASSICAL')], 0, 'era steps taken back')
    check_eq(unit.moves, 1, 'another movement spent')
end)

test('ability form: refusals change nothing', function()
    local W = world({ abilityMode = true })
    local p, other = add_player(W, 0, { human = true }), add_player(W, 1, { human = true })
    local rome = foreign(W, 2)
    local unit, envoy, theirs = build(W, p), build(W, p, ENVOY), build(W, other)
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'FIXED_FORM', 'the Envoy unit has no second form in ability mode')
    check_eq(W.Dragon.SwitchForm(0, theirs.id), 'NO_UNIT', "another player's unit")
    check_eq(W.Dragon.SwitchForm(0, 9999), 'NO_UNIT', 'no such unit')
    check_eq(W.Dragon.SwitchForm(0, nil), 'NO_UNIT', 'no unit id')
    check_eq(W.Dragon.SwitchForm(2, unit.id), 'NOT_TALRONDE', 'not a Talronde player')
    unit.moves = 0
    check_eq(W.Dragon.SwitchForm(0, unit.id), 'NO_MOVES', 'no movement left')
    unit.moves = 3
    check_eq(unit.props[K.STATE], 0, 'still human form')
    check_eq(unit.moves, 3, 'movement untouched')
    check_eq(rome.id, 2, 'scene check')
end)

test('ability form: dragon form is refused in foreign land at peace, allowed at war, and the way back is always open (T33)', function()
    local W = world({ abilityMode = true })
    local p = add_player(W, 0, { human = true })
    foreign(W, 1)
    Map.GetPlot(5, 5).owner = 1
    local unit = build(W, p, DRAGON, 5, 5)
    check_eq(W.Dragon.SwitchForm(0, unit.id), 'FOREIGN', 'peaceful foreign tile')
    check_eq(unit.props[K.STATE], 0, 'stays in human form')
    p.war[1] = true
    check_eq(W.Dragon.SwitchForm(0, unit.id), 'OK', 'the same tile at war')
    p.war[1] = nil
    check_eq(W.Dragon.SwitchForm(0, unit.id), 'OK', 'leaving dragon form on a peaceful foreign tile')
    check_eq(unit.props[K.STATE], 0, 'human form again')
    Map.GetPlot(2, 2).owner = 0
    local home = build(W, p, DRAGON, 2, 2)
    check_eq(W.Dragon.SwitchForm(0, home.id), 'OK', 'own territory')
    Map.GetPlot(3, 3).owner = -1
    local wild = build(W, p, DRAGON, 3, 3)
    check_eq(W.Dragon.SwitchForm(0, wild.id), 'OK', 'unowned land')
end)

-- ---------------------------------------------------------------- Form: two unit types (FORM_MODE 'TYPE', the default)

test('type form: the swap creates the other type first, inherits health, movement and state, and removes the old unit', function()
    local W = world()
    local p = add_player(W, 0, { human = true })
    local envoy = build(W, p, ENVOY, 4, 4)
    envoy.damage, envoy.moves = 30, 3
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'OK', 'Envoy to Dragon')
    check(envoy.dead == true and #p.units == 1, 'the Envoy is gone')
    local dragon = p.units[1]
    check_eq(dragon.typeName, DRAGON, 'a Dragon unit')
    check(dragon.x == 4 and dragon.y == 4, 'on the same tile')
    check_eq(dragon.damage, 30, 'damage inherited')
    check_eq(dragon.moves, 2, 'movement left, minus the switch cost')
    check_eq(dragon.props[K.STATE], 1, 'state')
    check_eq(dragon.abilities[AB.DRAGON], 1, 'dragon ability')
    check_eq(p.props[K.SELECT], dragon.id, 'the UI is told which unit to select')
    check(dragon.id ~= envoy.id, 'a switch always makes a new unit number')
    check_eq(W.Dragon.FormOf(dragon), 1, 'a Dragon unit is the dragon form in type mode')
    check_eq(p.props[K.COUNT], 1, 'the dragon-form count follows the new unit')
    check_eq(W.Dragon.SwitchForm(0, dragon.id), 'OK', 'Dragon to Envoy')
    local back = made_by_switch(p)
    check(back ~= dragon and back.typeName == ENVOY and back.id == p.props[K.SELECT], 'the way back makes another new unit, named for the UI')
    check_eq(p.props[K.COUNT], 0, 'the count drops with it')
    check_eq(back.props[K.STATE], 0, 'human form')
end)

test('type form: a built Dragon unit is a dragon form for every player and the Envoy is the human form', function()
    local W = world()
    local human, ai = add_player(W, 0, { human = true }), add_player(W, 1)
    for _, owner in ipairs({ human, ai }) do
        local dragon, envoy = build(W, owner, DRAGON), build(W, owner, ENVOY)
        check_eq(dragon.props[K.STATE], 1, 'a Dragon unit is a dragon form')
        check_eq(dragon.abilities[AB.DRAGON], 1, 'with the dragon ability')
        check_eq(dragon.abilities[AB.ENVOY] or 0, 0, 'and no human ability')
        check_eq(envoy.props[K.STATE], 0, 'an Envoy is the human form')
        check_eq(next(envoy.abilities), nil, 'with no ability at all')
    end
end)

test('type form: experience and promotions go through the human form and come back (X8 route A)', function()
    local W = world()
    local p = add_player(W, 0, { human = true })
    local dragon = build(W, p, DRAGON, 4, 4)
    dragon.xp, dragon.promos[GameInfo.UnitPromotions['PROMOTION_BATTLECRY'].Index] = 25, true
    dragon.promos[GameInfo.UnitPromotions['PROMOTION_ELITE_GUARD'].Index] = true
    check_eq(W.Dragon.SwitchForm(0, dragon.id), 'OK', 'Dragon to Envoy')
    local envoy = p.units[1]
    check_eq(envoy.typeName, ENVOY, 'an Envoy unit')
    check_eq(envoy.props[K.XP], 25, 'experience kept as a record on the Envoy')
    check_eq(envoy.props[K.PROMOS], ';PROMOTION_BATTLECRY;', 'only promotions of the Dragon class are recorded')
    check_eq(envoy.props[K.STATE], 0, 'human form')
    envoy.damage = 12
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'OK', 'Envoy to Dragon')
    local back = p.units[1]
    check_eq(back.typeName, DRAGON, 'a Dragon unit again')
    check_eq(back.xp, 25, 'experience restored')
    check(back.promos[GameInfo.UnitPromotions['PROMOTION_BATTLECRY'].Index] == true, 'promotion restored')
    check_eq(back.damage, 12, 'damage inherited')
    check_eq(back.props[K.XP], 0, 'the record is cleared')
end)

test('type form: an engine without experience access still switches, and a switch with no free tile loses nothing', function()
    local W = world()
    local p = add_player(W, 0, { human = true })
    local dragon = build(W, p, DRAGON, 4, 4)
    W.xpBroken = true
    check_eq(W.Dragon.SwitchForm(0, dragon.id), 'OK', 'switch without experience access')
    check_eq(p.units[1].typeName, ENVOY, 'the Envoy exists')
    W.xpBroken = false
    W.noRoom = true
    local envoy = p.units[1]
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'FAILED', 'no tile takes the new unit')
    check(not envoy.dead and #p.units == 1, 'the old unit is untouched')
    W.noRoom = false
    W.blocked['4,4'] = true
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'OK', 'a neighbouring tile takes it')
    local moved = p.units[1]
    check(moved.typeName == DRAGON and (moved.x ~= 4 or moved.y ~= 4), 'the new Dragon stands beside the old tile')
end)

test('type form: refusals change nothing', function()
    local W = world()
    local p, other = add_player(W, 0, { human = true }), add_player(W, 1, { human = true })
    foreign(W, 2)
    local envoy, theirs = build(W, p, ENVOY), build(W, other, ENVOY)
    check_eq(W.Dragon.SwitchForm(0, theirs.id), 'NO_UNIT', "another player's unit")
    check_eq(W.Dragon.SwitchForm(0, nil), 'NO_UNIT', 'no unit id')
    check_eq(W.Dragon.SwitchForm(2, envoy.id), 'NOT_TALRONDE', 'not a Talronde player')
    envoy.moves = 0
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'NO_MOVES', 'no movement left')
    check(not envoy.dead and #p.units == 1 and p.props[K.SELECT] == nil, 'nothing was created, nothing named')
end)

test('type form: dragon form is refused in foreign land at peace, and the way back is always open (T33)', function()
    local W = world()
    local p = add_player(W, 0, { human = true })
    foreign(W, 1)
    Map.GetPlot(6, 6).owner = 1
    local envoy = build(W, p, ENVOY, 6, 6)
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'FOREIGN', 'refused')
    check(not envoy.dead and #p.units == 1, 'nothing was created')
    p.war[1] = true
    check_eq(W.Dragon.SwitchForm(0, envoy.id), 'OK', 'allowed at war')
    local dragon = made_by_switch(p)
    p.war[1] = nil
    check_eq(W.Dragon.SwitchForm(0, dragon.id), 'OK', 'leaving dragon form on a peaceful foreign tile')
    check_eq(made_by_switch(p).typeName, ENVOY, 'the Envoy again')
end)

-- ---------------------------------------------------------------- Enhancer

-- dragons: dragon-form units; humans: human-form units (Envoys, or Dragon units in human form in ability mode).
local function with_dragons(W, p, dragons, humans)
    local list = {}
    for i = 1, dragons do list[#list + 1] = dragon_form(W, build(W, p, DRAGON, i, 1)) end
    for i = 1, humans or 0 do build(W, p, W.abilityMode and DRAGON or ENVOY, i, 2) end
    return list
end

test('enhancer: the injection costs Gold per dragon-form unit, marks them, and writes the two turns', function()
    local W = world()
    local p = add_player(W, 0, { human = true, gold = 1000 })
    local dragons = with_dragons(W, p, 3, 1)
    local envoy = build(W, p, ENVOY)
    check_eq(p.units[4].typeName, ENVOY, 'scene check: the fourth unit is a human form')
    check_eq(W.Dragon.Inject(0), 'OK', 'injected')
    check_eq(p.gold, 1000 - 3 * 40, '40 Gold for each of the 3 dragon-form units')
    check_eq(p.props[K.UNTIL], 5 + 3, 'lasts 3 turns')
    check_eq(p.props[K.READY], 5 + 10, 'next injection after the 10 turn cooldown')
    for _, unit in ipairs(dragons) do check_eq(unit.abilities[AB.STIM], 1, 'dragon-form unit marked') end
    check_eq(p.units[4].abilities[AB.STIM] or 0, 0, 'a human-form unit is not')
    check_eq(envoy.abilities[AB.STIM] or 0, 0, 'the Envoy is not')
    check_eq(p.props[K.COUNT], 3, 'dragon-form count mirrored')
    check_eq(p.props[K.COST], 120, 'next cost mirrored')
end)

test('enhancer: refusals change nothing and follow the UI order', function()
    local W = world()
    local p = add_player(W, 0, { human = true, gold = 100 })
    check_eq(W.Dragon.Inject(0), 'NO_DRAGON', 'no dragon-form unit')
    with_dragons(W, p, 3)
    check_eq(W.Dragon.Inject(0), 'NO_GOLD', 'not enough Gold')
    check_eq(p.gold, 100, 'Gold untouched')
    check_eq(p.props[K.UNTIL], nil, 'no turn written')
    p.gold = 500
    check_eq(W.Dragon.Inject(0), 'OK', 'enough Gold')
    check_eq(W.Dragon.Inject(0), 'ACTIVE', 'again while it lasts')
    W.turn = 8
    check_eq(W.Dragon.Inject(0), 'COOLDOWN', 'after it ran out, still cooling down')
    W.turn = 15
    check_eq(W.Dragon.Inject(0), 'OK', 'ready from the READY turn')
    check_eq(W.Dragon.Inject(2), 'NOT_TALRONDE', 'not a Talronde player')
end)

test('enhancer: it is taken back when it runs out and given to units that arrive while it lasts', function()
    local W = world()
    local p = add_player(W, 0, { human = true, gold = 1000 })
    local dragons = with_dragons(W, p, 2, 1)
    W.Dragon.Inject(0)
    local late = build(W, p, ENVOY, 5, 5)
    check_eq(late.abilities[AB.STIM] or 0, 0, 'a new Envoy has none')
    check_eq(W.Dragon.SwitchForm(0, late.id), 'OK', 'it takes dragon form during the Enhancer')
    late = made_by_switch(p)
    check_eq(late.typeName, DRAGON, 'as a new Dragon unit')
    check_eq(late.abilities[AB.STIM], 1, 'which is marked at once')
    W.turn = 7; turn_start(W, 0)
    check_eq(dragons[1].abilities[AB.STIM], 1, 'still on at the last turn')
    W.turn = 8; turn_start(W, 0)
    check_eq(dragons[1].abilities[AB.STIM], 0, 'taken back on the expiry turn')
    check_eq(late.abilities[AB.STIM], 0, 'for every unit')
    local after = dragon_form(W, build(W, p, DRAGON, 6, 6))
    check_eq(after.abilities[AB.STIM] or 0, 0, 'a unit arriving after it ran out gets none')
end)

test('enhancer (ability mode): a unit that takes dragon form during the Enhancer is marked at once, a human-form unit is not', function()
    local W = world({ abilityMode = true })
    local p = add_player(W, 0, { human = true, gold = 1000 })
    with_dragons(W, p, 2, 1)
    W.Dragon.Inject(0)
    check_eq(p.units[3].abilities[AB.STIM] or 0, 0, 'scene check: the third unit is in human form')
    local late = build(W, p, DRAGON, 5, 5)
    check_eq(late.abilities[AB.STIM] or 0, 0, 'a new unit in human form has none')
    check_eq(W.Dragon.SwitchForm(0, late.id), 'OK', 'it takes dragon form during the Enhancer')
    check_eq(late.abilities[AB.STIM], 1, 'and is marked at once')
    check_eq(p.props[K.COUNT], 3, 'three dragon-form units')
end)

test('enhancer: a load recovers from the properties and does not mark again or pay again', function()
    local W = world()
    local p = add_player(W, 0, { human = true, gold = 1000 })
    local dragons = with_dragons(W, p, 2)
    W.Dragon.Inject(0)
    local gold, until_turn = p.gold, p.props[K.UNTIL]
    for _, unit in ipairs(dragons) do unit.abilities[AB.STIM] = nil end
    W.fire('Events.LoadScreenClose')
    check_eq(dragons[1].abilities[AB.STIM], 1, 'marked again from STIM_UNTIL')
    check_eq(p.gold, gold, 'no new payment')
    check_eq(p.props[K.UNTIL], until_turn, 'no new turn written')
    W.fire('Events.LoadScreenClose')
    check_eq(dragons[1].abilities[AB.STIM], 1, 'a second load keeps one mark')
end)

test('enhancer: turns follow the game speed (Epic 150%)', function()
    local W = world({ speed = 150 })
    local p = add_player(W, 0, { human = true, gold = 1000 })
    with_dragons(W, p, 1)
    W.Dragon.Inject(0)
    check_eq(p.props[K.UNTIL], 5 + 4, '3 turns scale to 4')
    check_eq(p.props[K.READY], 5 + 15, '10 turns scale to 15')
    check_eq(p.props[K.PARAMS], '1;4;15;40', 'the numbers the button text shows')
    check_eq(W.Dragon.Scale(1), 1, 'never below 1 turn')
end)

-- ---------------------------------------------------------------- AI

test('ai: injects with six dragon-form units at war, never with five, never at peace, once a turn', function()
    local W = world()
    local ai, enemy = add_player(W, 1, { gold = 1000 }), foreign(W, 2)
    for i = 1, 6 do build(W, ai, DRAGON, i, 1) end
    turn_start(W, 1)
    check_eq(ai.props[K.UNTIL], nil, 'six dragons at peace: no injection')
    ai.war[2] = true
    turn_start(W, 1)
    check_eq(ai.props[K.UNTIL], nil, 'the turn already ran its round')
    W.turn = 6
    turn_start(W, 1)
    check_eq(ai.props[K.UNTIL], 6 + 3, 'six dragons at war: injected')
    check_eq(ai.gold, 1000 - 6 * 40, 'paid')
    check_eq(enemy.id, 2, 'scene check')

    local W2 = world()
    local ai2 = add_player(W2, 1, { gold = 1000, war = { [2] = true } })
    foreign(W2, 2)
    for i = 1, 5 do build(W2, ai2, DRAGON, i, 1) end
    turn_start(W2, 1)
    check_eq(ai2.props[K.UNTIL], nil, 'five dragons at war: below the threshold')
end)

test('ai: war with a city-state counts, a human player is never injected for, and Gold short skips the round', function()
    local W = world()
    local ai = add_player(W, 1, { gold = 100 })
    local minor = foreign(W, 8)
    W.minors = { minor }
    ai.war[8] = true
    for i = 1, 6 do build(W, ai, DRAGON, i, 1) end
    turn_start(W, 1)
    check_eq(ai.props[K.UNTIL], nil, 'short of Gold: nothing happens')
    ai.gold = 1000
    W.turn = 6
    turn_start(W, 1)
    check_eq(ai.props[K.UNTIL], 9, 'at war with a city-state: injected')

    local W2 = world()
    local human = add_player(W2, 0, { human = true, gold = 1000, war = { [2] = true } })
    foreign(W2, 2)
    for i = 1, 8 do dragon_form(W2, build(W2, human, DRAGON, i, 1)) end
    turn_start(W2, 0)
    check_eq(human.props[K.UNTIL], nil, 'a human player decides for itself')
end)

test('ai (type mode): a trained Envoy becomes a Dragon at the next turn start, with its health, and the count is published', function()
    local W = world()
    local ai = add_player(W, 1)
    local envoy = build(W, ai, ENVOY, 4, 4)
    envoy.damage = 25
    turn_start(W, 1)
    check(envoy.dead == true and #ai.units == 1, 'the Envoy was replaced')
    local dragon = ai.units[1]
    check(dragon.typeName == DRAGON and dragon.x == 4 and dragon.y == 4, 'by a Dragon on the same tile')
    check_eq(dragon.damage, 25, 'health inherited')
    check_eq(dragon.abilities[AB.DRAGON], 1, 'dragon ability')
    check_eq(ai.props[K.COUNT], 1, 'the dragon-form count is published')
    check_eq(W.Dragon.AiMorph(1), 0, 'nothing left to change')
end)

test('ai (type mode): with a branch share left the lowest-numbered Envoy stays human, the others become Dragons', function()
    local W = world()
    local ai = add_player(W, 1)
    local first, second, third = build(W, ai, ENVOY, 1, 1), build(W, ai, ENVOY, 2, 1), build(W, ai, ENVOY, 3, 1)
    ai.props['TSOD_TALRONDE_BRANCH_SHARES'] = 2
    turn_start(W, 1)
    check(not first.dead, 'the first Envoy is kept for the branch round')
    check(second.dead and third.dead, 'the others were replaced')
    check_eq(ai.props[K.COUNT], 2, 'two Dragons')
    W.turn = 6
    ai.props['TSOD_TALRONDE_BRANCH_SHARES'] = 0
    turn_start(W, 1)
    check(first.dead, 'with no share left the last Envoy becomes a Dragon too')
    check_eq(ai.props[K.COUNT], 3, 'three Dragons')
end)

test('ai (type mode): a refused switch is retried the next turn, and a human player keeps its Envoys', function()
    local W = world()
    local ai, human = add_player(W, 1), add_player(W, 0, { human = true })
    foreign(W, 2)
    Map.GetPlot(7, 7).owner = 2
    local abroad, spent, mine = build(W, ai, ENVOY, 7, 7), build(W, ai, ENVOY, 1, 1), build(W, human, ENVOY, 2, 2)
    spent.moves = 0
    turn_start(W, 1)
    turn_start(W, 0)
    check(not abroad.dead, 'peaceful foreign land: stays an Envoy')
    check(not spent.dead, 'no movement: stays an Envoy')
    check(not mine.dead, 'a human player decides for itself')
    W.turn = 6
    spent.moves, ai.war[2] = 3, true
    turn_start(W, 1)
    check(abroad.dead and spent.dead, 'both become Dragons once the way is open')
    check_eq(ai.props[K.COUNT], 2, 'two Dragons')
end)

test('ai (type mode): Envoys turn into Dragons before the injection check, so the same turn can inject', function()
    local W = world()
    local ai = add_player(W, 1, { gold = 1000, war = { [2] = true } })
    foreign(W, 2)
    for i = 1, 6 do build(W, ai, ENVOY, i, 1) end
    turn_start(W, 1)
    check_eq(ai.props[K.COUNT], 6, 'six Dragons')
    check_eq(ai.props[K.UNTIL], 5 + 3, 'injected in the same turn')
    check_eq(ai.gold, 1000 - 6 * 40, 'paid for all six')
end)

test('ai (ability mode): a trained Dragon unit is a dragon form at once, and Envoys are left alone', function()
    local W = world({ abilityMode = true })
    local ai = add_player(W, 1)
    local dragon, envoy = build(W, ai, DRAGON), build(W, ai, ENVOY)
    check_eq(dragon.props[K.STATE], 1, 'dragon form')
    check_eq(dragon.abilities[AB.DRAGON], 1, 'dragon ability')
    check_eq(W.Dragon.AiMorph(1), 0, 'no swap in ability mode')
    turn_start(W, 1)
    check(not envoy.dead and #ai.units == 2, 'the Envoy stays')
end)

-- ---------------------------------------------------------------- AI supply

-- An AI with the Currency tech and a capital at (3,3).
local function supplied_ai(W, opts)
    opts = opts or {}
    local ai = add_player(W, opts.id or 1, { techs = opts.techs or { TECH_CURRENCY = true }, human = opts.human, gold = 100 })
    if not opts.noCapital then W.city(ai, 1, 3, 3) end
    return ai
end

local function capture_log()
    local lines = {}
    print = function(...) table.insert(lines, table.concat({ ... }, ' ')) end
    return lines
end

test('ai supply: an AI that holds the tech is given one Envoy at its capital, free of charge', function()
    local W = world()
    W.gameEra = 0
    local ai = supplied_ai(W)
    local lines = capture_log()
    check(W.Dragon.AiSupply(1), 'a unit was given')
    check_eq(#ai.units, 1, 'one unit')
    check(ai.units[1].typeName == ENVOY and ai.units[1].x == 3 and ai.units[1].y == 3, 'an Envoy on the capital tile')
    check_eq(ai.gold, 100, 'no Gold taken')
    check_eq(ai.props['TSOD_TALRONDE_AI_SUPPLY_TURN'], 5, 'the turn is stamped')
    check_eq(#lines, 1, 'one log line')
    check(lines[1]:find('AI player 1 was given unit', 1, true) ~= nil and lines[1]:find('units 1 of 3', 1, true) ~= nil, 'it names the count and the cap')
end)

test('ai supply: the tech is the one the Envoy unit needs; without it, and for another tech, nothing is given', function()
    local W = world()
    W.gameEra = 0
    local none, other = supplied_ai(W, { id = 1, techs = {} }), supplied_ai(W, { id = 2, techs = { TECH_POTTERY = true } })
    check(not W.Dragon.AiSupply(1) and not W.Dragon.AiSupply(2), 'no gift')
    check_eq(#none.units + #other.units, 0, 'no unit')
    check_eq(none.props['TSOD_TALRONDE_AI_SUPPLY_TURN'], nil, 'no stamp')
    other.techs.TECH_CURRENCY = true
    check(W.Dragon.AiSupply(2), 'with the Currency tech the gift comes')
end)

test('ai supply: one gift per interval of 12 turns, and the interval scales with the game speed', function()
    local W = world()
    W.gameEra = 5
    local ai = supplied_ai(W)
    check(W.Dragon.AiSupply(1), 'turn 5: the first gift')
    for t = 6, 16 do
        W.turn = t
        check(not W.Dragon.AiSupply(1), 'turn ' .. t .. ': inside the interval')
    end
    W.turn = 17
    check(W.Dragon.AiSupply(1), 'turn 17: twelve turns after the first')
    check_eq(#ai.units, 2, 'two units in all')
    local W2 = world({ speed = 150 })
    W2.gameEra = 5
    local ai2 = supplied_ai(W2)
    check(W2.Dragon.AiSupply(1), 'slow speed: the first gift')
    W2.turn = 22
    check(not W2.Dragon.AiSupply(1), 'turn 22 is only 17 turns on (the interval is 18 at 150 percent)')
    W2.turn = 23
    check(W2.Dragon.AiSupply(1), 'turn 23: eighteen turns on')
    check_eq(#ai2.units, 2, 'two units')
end)

test('ai supply: the cap is 3 plus 2 per game era, counts Envoys and Dragons together, and stops the gift', function()
    local W = world()
    local ai = supplied_ai(W)
    for era, cap in pairs({ [0] = 3, [1] = 5, [3] = 9, [7] = 17 }) do
        W.gameEra = era
        check_eq(W.Dragon.SupplyCap(1), cap, 'cap in era ' .. era)
    end
    W.gameEra = 0
    build(W, ai, ENVOY, 1, 1); build(W, ai, DRAGON, 2, 1); build(W, ai, DRAGON, 2, 2)
    check(not W.Dragon.AiSupply(1), 'three units at cap 3: nothing')
    check_eq(ai.props['TSOD_TALRONDE_AI_SUPPLY_TURN'], nil, 'and no stamp')
    build(W, ai, 'UNIT_BUILDER', 4, 4)
    check(not W.Dragon.AiSupply(1), 'other unit types do not count toward the cap, nor reduce it')
    W.gameEra = 1
    check(W.Dragon.AiSupply(1), 'the next era raises the cap to 5: a gift')
    check(not W.Dragon.AiSupply(1), 'a second gift in the same turn is stopped by the interval')
end)

test('ai supply: a human player is never given a unit, and neither is a player without a capital', function()
    local W = world()
    W.gameEra = 0
    local human = supplied_ai(W, { id = 0, human = true })
    local homeless = supplied_ai(W, { id = 1, noCapital = true })
    check(not W.Dragon.AiSupply(0), 'a human player')
    check(not W.Dragon.AiSupply(1), 'no capital')
    check_eq(#human.units + #homeless.units, 0, 'no unit')
    check_eq(homeless.props['TSOD_TALRONDE_AI_SUPPLY_TURN'], nil, 'no stamp without a capital')
    W.turn = 6
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(#human.units, 0, 'the turn start gives a human player nothing either')
end)

test('ai supply: a blocked capital tile puts the unit on a free land tile next to it; no room at all is retried next turn', function()
    local W = world()
    W.gameEra = 0
    local ai = supplied_ai(W)
    W.blocked['3,3'] = true
    check(W.Dragon.AiSupply(1), 'a gift')
    local unit = ai.units[1]
    check(unit ~= nil and math.max(math.abs(unit.x - 3), math.abs(unit.y - 3)) == 1, 'on a tile next to the capital')

    local W2 = world()
    W2.gameEra = 0
    local ai2 = supplied_ai(W2)
    local lines = capture_log()
    W2.noRoom = true
    check(not W2.Dragon.AiSupply(1), 'no room')
    check_eq(ai2.props['TSOD_TALRONDE_AI_SUPPLY_TURN'], nil, 'not stamped, so the next turn retries')
    check(lines[1] ~= nil and lines[1]:find('could not be given a unit', 1, true) ~= nil, 'the failure is logged')
    W2.noRoom = false
    W2.turn = 6
    check(W2.Dragon.AiSupply(1), 'the retry works')
end)

test('ai supply: the turn start runs it once a turn, before the morph, and the Envoy given becomes a Dragon unless a branch share is held', function()
    local W = world()
    W.gameEra = 0
    local ai = supplied_ai(W)
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(#ai.units, 1, 'one unit')
    check_eq(ai.units[1].typeName, DRAGON, 'it became a Dragon in the same turn start')
    check_eq(ai.props[K.COUNT], 1, 'the dragon count is published')
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(#ai.units, 1, 'the same turn again gives nothing more')

    local W2 = world()
    W2.gameEra = 0
    local ai2 = supplied_ai(W2)
    ai2.props['TSOD_TALRONDE_BRANCH_SHARES'] = 1
    W2.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(ai2.units[1].typeName, ENVOY, 'with a branch share the lowest-numbered Envoy stays human for the branch round')
end)

test('ai supply: ABILITY mode gives the Dragon unit, which is the one unit type there', function()
    local W = world({ abilityMode = true })
    W.gameEra = 0
    local ai = supplied_ai(W)
    check(W.Dragon.AiSupply(1), 'a gift')
    check_eq(ai.units[1].typeName, DRAGON, 'the Dragon unit')
    check_eq(ai.units[1].props[K.STATE], 1, 'an AI Dragon unit is a dragon form at once')
end)

test('ai supply: the three numbers sit in one block at the top of the script', function()
    local source = read('src/Scripts/TsoDTL_Dragon.lua')
    check(source:find('local AI_SUPPLY_INTERVAL = 12', 1, true) ~= nil, 'interval')
    check(source:find('local AI_SUPPLY_CAP_BASE = 3', 1, true) ~= nil, 'cap base')
    check(source:find('local AI_SUPPLY_CAP_PER_ERA = 2', 1, true) ~= nil, 'cap per era')
    local _, uses = source:gsub('AI_SUPPLY_INTERVAL', '')
    check_eq(uses, 3, 'the interval is written once and read once (plus its comment)')
end)

-- ---------------------------------------------------------------- Per turn and load

test('turn: human-form Dragon units cost the Envoy upkeep, refunded once a turn, in ability mode only', function()
    local W = world({ abilityMode = true })
    local p = add_player(W, 0, { human = true, gold = 100 })
    with_dragons(W, p, 1, 2)
    build(W, p, ENVOY)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(p.gold, 100 + 2 * (4 - 1), 'two human-form units: the gap to the Envoy upkeep each')
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(p.gold, 106, 'the same turn again pays nothing more')
    W.turn = 6
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(p.gold, 112, 'next turn')
    check_eq(p.props[K.MODE], 'ABILITY', 'the mode is published for the UI')

    local W2 = world()
    local p2 = add_player(W2, 0, { human = true, gold = 100 })
    build(W2, p2, ENVOY)
    dragon_form(W2, build(W2, p2, DRAGON))
    W2.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(p2.gold, 100, 'type mode: each type pays its own upkeep, no refund')
    check_eq(p2.props[K.MODE], 'TYPE', 'the mode is published for the UI')
end)

test('turn: other players are left alone', function()
    local W = world()
    local rome = foreign(W, 3, { gold = 50 })
    W.make_unit(rome, DRAGON, 1, 1)
    W.fire('GameEvents.PlayerTurnStarted', 3)
    check_eq(rome.gold, 50, 'no refund')
    check_eq(rome.props[K.MODE], nil, 'nothing written')
end)

test('load: the branch list gets the Envoy, and the Dragon unit in ability mode; units are synced', function()
    local W = world()
    local p = add_player(W, 0, { human = true })
    local unit = W.make_unit(p, DRAGON, 1, 1)
    W.fire('Events.LoadScreenClose')
    check_eq(table.concat(W.addCalls, ','), ENVOY, 'type mode: the Envoy only')
    check_eq(unit.abilities[AB.DRAGON], 1, 'a Dragon unit gets its ability')
    check_eq(p.props[K.COUNT], 1, 'count mirrored')

    local W2 = world({ abilityMode = true })
    local p2 = add_player(W2, 0, { human = true })
    local unit2 = W2.make_unit(p2, DRAGON, 1, 1)
    unit2.props[K.STATE] = 1
    W2.fire('Events.LoadScreenClose')
    check_eq(table.concat(W2.addCalls, ','), ENVOY .. ',' .. DRAGON, 'ability mode: both unit types are added')
    check_eq(unit2.abilities[AB.DRAGON], 1, 'abilities restored from the state property')
end)

test('load: an unreachable branch list does not stop the script', function()
    local W = world()
    local p = add_player(W, 0, { human = true })
    GameEvents[EV_ADD] = nil
    rawset(GameEvents, EV_ADD, { Call = function() error('no handler') end })
    local unit = W.make_unit(p, DRAGON, 1, 1)
    unit.props[K.STATE] = 1
    W.fire('Events.LoadScreenClose')
    check_eq(unit.abilities[AB.DRAGON], 1, 'the units are still synced')
end)

test('commands: both events reach the rules with the unit command signature and the player operation signature', function()
    local W = world()
    local p = add_player(W, 0, { human = true, gold = 500 })
    local envoy = build(W, p, ENVOY)
    check_eq(W.fire('GameEvents.' .. EV_SWITCH, 0, envoy.id, {}), 1, 'one SWITCH_FORM handler')
    check(envoy.dead and p.units[1].typeName == DRAGON and p.units[1].props[K.STATE] == 1, 'switched to a new Dragon unit')
    check_eq(W.fire('GameEvents.' .. EV_INJECT, 0, p.units[1].id, {}), 1, 'one INJECT_STIMULANT handler')
    check_eq(p.props[K.UNTIL], 8, 'injected by the unit command')
    W.turn = 20
    check_eq(W.fire('GameEvents.' .. EV_INJECT, 0, { OnStart = EV_INJECT }), 1, 'the player operation form')
    check_eq(p.props[K.UNTIL], 23, 'injected by the player operation')

    local W2 = world({ abilityMode = true })
    local p2 = add_player(W2, 0, { human = true, gold = 500 })
    local unit = build(W2, p2)
    check_eq(W2.fire('GameEvents.' .. EV_SWITCH, 0, unit.id, {}), 1, 'ability mode: one SWITCH_FORM handler')
    check_eq(unit.props[K.STATE], 1, 'switched in place')
end)

-- ---------------------------------------------------------------- Files agree with each other

local function has_row(list, want, what) check(Stub.find_row(list, want) ~= nil, what) end

test('files: every ability and unit the script names is defined in the SQL, tagged, and every text tag exists', function()
    local lua, rows = read('src/Scripts/TsoDTL_Dragon.lua'), Stub.rows('src/Core/TsoDTL_Dragon.sql')
    local lib = read('src/Lib/TsoDTL_Lib.lua')
    local ui, text = read('src/UI/TsoDTL_DragonActions.lua'), read('src/Texts/TsoDTL_Text_Dragon.sql')
    for name in lua:gmatch("'(ABILITY_TSOD_TALRONDE_[%u%d_]*[%u%d])'") do
        has_row(rows.Types, { Type = name, Kind = 'KIND_ABILITY' }, 'Types row of ' .. name)
        has_row(rows.TypeTags, { Type = name, Tag = 'CLASS_TSOD_TALRONDE_DRAGON' }, 'class tag of ' .. name)
    end
    for _, suffix in ipairs(ERA_STEPS) do
        has_row(rows.UnitAbilities, { UnitAbilityType = era_ability(suffix) }, 'era ability ' .. suffix)
        check(lib:find("'" .. suffix .. "'", 1, true), 'the era steps of the library name the era ' .. suffix)
    end
    check(lua:find("local ERA_ABILITY_PREFIX = '" .. era_ability('') .. "'", 1, true) and lua:find('T.SyncEraSteps(unit, ERA_ABILITY_PREFIX,', 1, true),
        'the script applies the era steps of the library to its own abilities')
    for _, name in ipairs({ ENVOY, DRAGON }) do has_row(rows.Types, { Type = name, Kind = 'KIND_UNIT' }, 'Types row of ' .. name) end
    local tags = {}
    for tag in ui:gmatch("'(LOC_[%u%d_]+)'") do tags[tag] = true end
    for _, list in ipairs({ rows.Traits, rows.Units, rows.UnitAbilities, rows.ModifierStrings }) do
        for _, row in ipairs(list) do
            for _, value in pairs(row) do if tostring(value):find('^LOC_') then tags[value] = true end end
        end
    end
    local checked = 0
    for tag in pairs(tags) do
        checked = checked + 1
        check(text:find("'zh_Hans_CN', '" .. tag .. "'", 1, true), 'zh text of ' .. tag)
        check(text:find("'en_US',      '" .. tag .. "'", 1, true), 'en text of ' .. tag)
    end
    check(checked >= 20, 'checked ' .. checked .. ' text tags')
end)

test('files: the default mode is TYPE, so the Envoy is trained and the Dragon is not', function()
    local lua, units = read('src/Scripts/TsoDTL_Dragon.lua'), Stub.rows('src/Core/TsoDTL_Dragon.sql').Units
    check(lua:find("local FORM_MODE = 'TYPE'", 1, true), 'FORM_MODE defaults to TYPE')
    has_row(units, { UnitType = ENVOY, PrereqTech = 'TECH_CURRENCY', CanTrain = 1, MustPurchase = 0 }, 'the Envoy has CanTrain 1')
    has_row(units, { UnitType = DRAGON, PrereqTech = 'TECH_CURRENCY', CanTrain = 0, MustPurchase = 0 }, 'the Dragon has CanTrain 0')
    has_row(units, { UnitType = ENVOY, FormationClass = 'FORMATION_CLASS_CIVILIAN' }, 'the Envoy is a civilian')
end)

test('files: the strength numbers appear once and the era steps are derived from official rows', function()
    local sql = read('src/Core/TsoDTL_Dragon.sql')
    local _, deltas = sql:gsub("'UNIT_WARRIOR'%) %+ 8,", '')
    check_eq(deltas, 1, 'CS_DRAGON_DELTA is written once')
    local _, strength = sql:gsub("'TSOD_TALRONDE_STIM_STRENGTH',[^()]*'Amount', '7'", '')
    check_eq(strength, 1, 'STIM_CS is written once')
    local _, move = sql:gsub("'TSOD_TALRONDE_STIM_MOVE',[^()]*'Amount', '1'", '')
    check_eq(move, 1, 'STIM_MOVE is written once')
    local _, literals = sql:gsub("_STRENGTH',[^()]*'Amount', '%d", '')
    check_eq(literals, 1, 'only the Enhancer writes a strength amount as a literal')
    check(sql:find('hi.Combat - lo.Combat', 1, true), 'era steps are differences of official Combat values')
end)

-- ---------------------------------------------------------------- UI

local function control(id)
    local c = { id = id, calls = {}, hidden = false, disabled = false, alpha = 1, sizeX = 0 }
    function c:SetHide(hidden) self.hidden = hidden end
    function c:IsHidden() return self.hidden end
    function c:SetDisabled(value) self.disabled = value end
    function c:SetAlpha(value) self.alpha = value end
    function c:SetToolTipString(text) self.tooltip = text end
    function c:SetIcon(name) self.icon = name end
    function c:ChangeParent(parent) self.parent, self.moves = parent, (self.moves or 0) + 1 end
    function c:RegisterCallback(message, handler) self.callbacks = self.callbacks or {}; self.callbacks[message] = handler end
    function c:GetSizeX() return self.sizeX end
    function c:SetSizeX(value) self.sizeX = value end
    return setmetatable(c, { __index = function(t, name)
        if name:match('^[A-Z]') then
            local f = function(self) self.calls[name] = (self.calls[name] or 0) + 1 end
            rawset(t, name, f)
            return f
        end
    end })
end

-- opts: mode (the published FORM_MODE, 'TYPE' unless 'ABILITY'), noStack, playerChannel (INJECT_CHANNEL 'PLAYER'), civ.
local function ui_world(opts)
    opts = opts or {}
    local W = world({ abilityMode = opts.mode == 'ABILITY' })
    W.requests, W.selects, W.paths, W.selected = {}, {}, {}, nil
    if not opts.noStack then
        W.paths['/InGame/UnitPanel/StandardActionsStack'] = control('StandardActionsStack')
        W.paths['/InGame/UnitPanel/ActionsStack'] = control('ActionsStack')
        W.paths['/InGame/UnitPanel/UnitPanelBaseContainer'] = control('UnitPanelBaseContainer')
    end
    Controls = setmetatable({}, { __index = function(t, name) local c = control(name); rawset(t, name, c); return c end })
    ContextPtr = {
        LookUpControl = function(_, path) return W.paths[path] end,
        SetUpdate = function(_, handler) W.update = handler end,
        SetHide = function(_, hidden) W.contextHidden = hidden end,
    }
    Locale = { Lookup = function(key, ...)
        local args = { ... }
        for i, value in ipairs(args) do args[i] = tostring(value) end
        return #args == 0 and key or key .. '|' .. table.concat(args, '|')
    end }
    IconManager = { FindIconAtlas = function(_, name) return name == 'ICON_UNITCOMMAND_UPGRADE' and {} or nil end }
    UI = {
        GetHeadSelectedUnit = function() return W.selected end,
        SelectUnit = function(unit) table.insert(W.selects, unit) end,
        RequestPlayerOperation = function(id, operation, params) table.insert(W.requests, { channel = 'player', id = id, op = operation, params = params }) end,
    }
    UnitCommandTypes = { EXECUTE_SCRIPT = 'EXECUTE_SCRIPT', PARAM_NAME = 'PARAM_NAME' }
    UnitManager.RequestCommand = function(unit, command, params) table.insert(W.requests, { channel = 'unit', unit = unit, command = command, params = params }) end
    PlayerOperations = { EXECUTE_SCRIPT = 'PLAYEROP' }
    Mouse = { eLClick = 'click' }
    local me = add_player(W, 0, { human = true, gold = 500, civ = opts.civ })
    me.props[K.MODE] = opts.mode or 'TYPE'
    me.props[K.PARAMS] = '1;3;10;40'
    W.localPlayer = 0
    local source = read('src/UI/TsoDTL_DragonActions.lua')
    if opts.playerChannel then source = replace_once(source, "local INJECT_CHANNEL = 'UNIT'", "local INJECT_CHANNEL = 'PLAYER'") end
    W.load_ui = function()
        assert(load(source, '=TsoDTL_DragonActions.lua'))()
        W.fire('Events.LoadGameViewStateDone')
        W.refresh()
    end
    W.refresh = function() W.update(); return Controls end
    return W, me
end

local function select_unit(W, unit)
    W.selected = unit
    W.fire('Events.UnitSelectionChanged')
    return W.refresh()
end

test('ui: the buttons show for an own Envoy or Dragon unit only, and both have the switch in type mode', function()
    local W, me = ui_world()
    W.load_ui()
    check(Controls.SwitchButton:IsHidden() and Controls.InjectButton:IsHidden(), 'nothing selected: both hidden')
    local dragon, envoy = build(W, me, DRAGON), build(W, me, ENVOY)
    select_unit(W, dragon)
    check(not Controls.SwitchButton:IsHidden() and not Controls.InjectButton:IsHidden(), 'a Dragon unit: both shown')
    select_unit(W, envoy)
    check(not Controls.SwitchButton:IsHidden() and not Controls.InjectButton:IsHidden(), 'an Envoy unit: both shown')
    select_unit(W, W.make_unit(add_player(W, 4, { civ = 'CIVILIZATION_ROME' }), DRAGON, 1, 1))
    check(Controls.SwitchButton:IsHidden() and Controls.InjectButton:IsHidden(), "another player's unit: hidden")
    select_unit(W, W.make_unit(me, 'UNIT_BUILDER', 1, 1))
    check(Controls.SwitchButton:IsHidden() and Controls.InjectButton:IsHidden(), 'any other unit: hidden')
end)

test('ui (ability mode): the Dragon unit has the switch, the Envoy unit has only the Enhancer button', function()
    local W, me = ui_world({ mode = 'ABILITY' })
    W.load_ui()
    select_unit(W, build(W, me, DRAGON))
    check(not Controls.SwitchButton:IsHidden() and not Controls.InjectButton:IsHidden(), 'a Dragon unit: both shown')
    select_unit(W, build(W, me, ENVOY))
    check(Controls.SwitchButton:IsHidden(), 'an Envoy unit in ability mode has no switch')
    check(not Controls.InjectButton:IsHidden(), 'but the Enhancer button')
end)

test('ui: in type mode the Envoy unit has the switch; the tooltip names the form it leads to', function()
    local W, me = ui_world()
    W.load_ui()
    local envoy, dragon = build(W, me, ENVOY), build(W, me, DRAGON)
    select_unit(W, envoy)
    check(not Controls.SwitchButton:IsHidden(), 'the Envoy: switch shown')
    check(Controls.SwitchButton.tooltip:find('SWITCH_TO_DRAGON_NAME', 1, true), 'leads to dragon form')
    select_unit(W, dragon)
    check(Controls.SwitchButton.tooltip:find('SWITCH_TO_ENVOY_NAME', 1, true), 'a Dragon unit leads to human form')
end)

test('ui: the Envoy switch is disabled with a reason without movement or in foreign land at peace, and the click sends the unit command', function()
    local W, me = ui_world()
    W.load_ui()
    foreign(W, 1)
    local unit = build(W, me, ENVOY)
    select_unit(W, unit)
    check(not Controls.SwitchButton.disabled, 'enabled at home')
    Controls.SwitchButton.callbacks.click()
    check_eq(#W.requests, 1, 'one request')
    check_eq(W.requests[1].params.PARAM_NAME, EV_SWITCH, 'the event name travels in PARAM_NAME')
    check_eq(W.requests[1].unit, unit, 'with the selected unit')
    unit.moves = 0
    select_unit(W, unit)
    check(Controls.SwitchButton.disabled and Controls.SwitchButton.tooltip:find('FAIL_NO_MOVES', 1, true), 'no movement: disabled with the reason')
    unit.moves, unit.x, unit.y = 3, 5, 5
    Map.GetPlot(5, 5).owner = 1
    select_unit(W, unit)
    check(Controls.SwitchButton.disabled and Controls.SwitchButton.tooltip:find('FAIL_FOREIGN', 1, true), 'peaceful foreign land: disabled with the reason')
    me.war[1] = true
    select_unit(W, unit)
    check(not Controls.SwitchButton.disabled, 'at war: enabled')
    me.war[1] = nil
    select_unit(W, build(W, me, DRAGON, 5, 5))
    check(not Controls.SwitchButton.disabled, 'a Dragon unit may leave dragon form in foreign land at peace')
end)

test('ui (ability mode): the switch is disabled with a reason without movement or in foreign land at peace, and the click sends the unit command', function()
    local W, me = ui_world({ mode = 'ABILITY' })
    W.load_ui()
    foreign(W, 1)
    local unit = build(W, me)
    select_unit(W, unit)
    check(not Controls.SwitchButton.disabled, 'enabled at home')
    Controls.SwitchButton.callbacks.click()
    check_eq(#W.requests, 1, 'one request')
    check_eq(W.requests[1].channel, 'unit', 'a unit command')
    check_eq(W.requests[1].command, 'EXECUTE_SCRIPT', 'EXECUTE_SCRIPT')
    check_eq(W.requests[1].params.PARAM_NAME, EV_SWITCH, 'the event name travels in PARAM_NAME')
    check_eq(W.requests[1].unit, unit, 'with the selected unit')
    unit.moves = 0
    select_unit(W, unit)
    check(Controls.SwitchButton.disabled and Controls.SwitchButton.tooltip:find('FAIL_NO_MOVES', 1, true), 'no movement: disabled with the reason')
    Controls.SwitchButton.callbacks.click()
    check_eq(#W.requests, 1, 'a disabled button sends nothing')
    unit.moves, unit.x, unit.y = 3, 5, 5
    Map.GetPlot(5, 5).owner = 1
    select_unit(W, unit)
    check(Controls.SwitchButton.disabled and Controls.SwitchButton.tooltip:find('FAIL_FOREIGN', 1, true), 'peaceful foreign land: disabled with the reason')
    me.war[1] = true
    select_unit(W, unit)
    check(not Controls.SwitchButton.disabled, 'at war: enabled')
    unit.props[K.STATE] = 1
    me.war[1] = nil
    select_unit(W, unit)
    check(not Controls.SwitchButton.disabled, 'leaving dragon form is allowed in foreign land at peace')
end)

test('ui: the Enhancer button follows the same refusal order as the script and sends its command', function()
    local W, me = ui_world()
    W.load_ui()
    local unit = build(W, me)
    select_unit(W, unit)
    check(Controls.InjectButton.disabled and Controls.InjectButton.tooltip:find('FAIL_NO_DRAGON', 1, true), 'no dragon-form unit')
    me.props[K.COUNT], me.props[K.COST], me.gold = 3, 120, 100
    select_unit(W, unit)
    check(Controls.InjectButton.disabled and Controls.InjectButton.tooltip:find('FAIL_NO_GOLD', 1, true), 'not enough Gold')
    check(Controls.InjectButton.tooltip:find('LOC_TSOD_TALRONDE_STIM_DESCRIPTION|3|10|40', 1, true), 'the description carries the published numbers')
    check(Controls.InjectButton.tooltip:find('LOC_TSOD_TALRONDE_STIM_STATUS|3|120', 1, true), 'the status line carries count and cost')
    me.gold = 500
    select_unit(W, unit)
    check(not Controls.InjectButton.disabled, 'enabled')
    Controls.InjectButton.callbacks.click()
    check_eq(W.requests[1].channel, 'unit', 'a unit command')
    check_eq(W.requests[1].params.PARAM_NAME, EV_INJECT, 'the Enhancer event')
    me.props[K.UNTIL], me.props[K.READY] = 8, 15
    select_unit(W, unit)
    check(Controls.InjectButton.disabled and Controls.InjectButton.tooltip:find('FAIL_ACTIVE|8', 1, true), 'active: disabled, with the end turn')
    W.turn = 9
    select_unit(W, unit)
    check(Controls.InjectButton.disabled and Controls.InjectButton.tooltip:find('FAIL_COOLDOWN|15', 1, true), 'cooling down: disabled, with the ready turn')
    W.turn = 15
    select_unit(W, unit)
    check(not Controls.InjectButton.disabled, 'ready again')
end)

test('ui: INJECT_CHANNEL PLAYER sends a player operation instead', function()
    local W, me = ui_world({ playerChannel = true })
    W.load_ui()
    local unit = build(W, me)
    me.props[K.COUNT], me.props[K.COST] = 1, 40
    select_unit(W, unit)
    Controls.InjectButton.callbacks.click()
    check_eq(W.requests[1].channel, 'player', 'a player operation')
    check_eq(W.requests[1].op, 'PLAYEROP', 'EXECUTE_SCRIPT operation')
    check_eq(W.requests[1].params.OnStart, EV_INJECT, 'OnStart names the event')
end)

test('ui: the buttons move into the Unit Panel row, or stay in the fallback stack when the row is missing', function()
    local W = ui_world()
    W.load_ui()
    check(Controls.SwitchButton.parent == W.paths['/InGame/UnitPanel/StandardActionsStack'], 'switch moved')
    check(Controls.InjectButton.parent == W.paths['/InGame/UnitPanel/StandardActionsStack'], 'Enhancer moved')
    check_eq(Controls.SwitchButton.moves, 1, 'moved once')
    check_eq(Controls.SwitchIcon.icon, 'ICON_UNITCOMMAND_UPGRADE', 'the first icon the game knows')
    check_eq(Controls.InjectIcon.icon, 'ICON_UNITCOMMAND_PROMOTE', 'the last icon is the fallback')

    local W2 = ui_world({ noStack = true })
    W2.load_ui()
    check_eq(Controls.SwitchButton.parent, nil, 'no row: the button stays')
    check(Controls.FallbackStack.calls.CalculateSize ~= nil, 'the fallback stack is laid out')
end)

test('ui: a local player that is not Talronde sees nothing; a swap selects the new unit once', function()
    local W, me = ui_world({ civ = 'CIVILIZATION_ROME' })
    W.load_ui()
    select_unit(W, build(W, me))
    check(Controls.SwitchButton:IsHidden() and Controls.InjectButton:IsHidden(), 'hidden for another civilization')

    local W2, me2 = ui_world()
    W2.load_ui()
    local body = build(W2, me2, DRAGON)
    me2.props[K.SELECT] = body.id
    W2.refresh()
    W2.refresh()
    check_eq(#W2.selects, 1, 'selected once')
    check_eq(W2.selects[1], body, 'the unit Gameplay named')
end)

test('ai (type mode): an Envoy with no movement at the turn start becomes a Dragon once the moves are restored', function()
    local W = world()
    local ai = add_player(W, 1)
    local envoy = build(W, ai, ENVOY, 1, 1)
    envoy.moves = 0
    W.fire('GameEvents.PlayerTurnStartComplete', 1)
    check(not envoy.dead, 'still no movement: stays an Envoy')
    W.Dragon.ProcessTurn(1)
    check(not envoy.dead, 'the turn-start half switches nothing')
    W.turn = 6
    envoy.moves = 3
    W.fire('GameEvents.PlayerTurnStartComplete', 1)
    check(envoy.dead, 'switched once the moves are back')
end)

