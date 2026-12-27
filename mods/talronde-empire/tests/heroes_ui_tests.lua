-- Tests for Melita's UI (#79): src/UI/TsoDTL_MelitaActions_Heroes.lua and the two probe-only replacements in tests/heroes_harness/replace/.
-- They prove the script logic only; whether the buttons, the tilted model, the popups and the flags look right needs a game.

local Stub = require('stub_engine')

local ACTIONS = 'src/UI/TsoDTL_MelitaActions_Heroes.lua'
local GAMEPLAY = 'src/Compat/TsoDTL_Compat_Heroes.lua'
local POPUP = 'tests/heroes_harness/replace/HeroesPopup_TsoDTL.lua'
local FLAGS = 'tests/heroes_harness/replace/UnitFlagManager_TsoDTL.lua'
local SILVER_FLAGS = '../silver-empire/src/UI/UnitFlagManager_TsoDSE.lua'

local HERO, DRAGON = 'UNIT_TSOD_TALRONDE_HERO_MELITA', 'UNIT_TSOD_TALRONDE_MELITA_DRAGON'
local CECIL = 'CIVILIZATION_TSOD_CECIL_EMPIRE'
local PK = 'TSOD_TALRONDE_MELITA_'
local FAIL = 'LOC_TSOD_TALRONDE_MELITA_FAIL_'
local BUTTONS = { 'SwitchDragon', 'SwitchEnvoy', 'Visit', 'Landing' }

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'rb'))
    local text = file:read('*a'):gsub('\r', '')
    file:close()
    return text
end

-- ---------------------------------------------------------------- The action buttons

local function control(name)
    local c = { id = name, hidden = name ~= 'FallbackStack', disabled = false, alpha = 1, sizeX = 0 }
    function c:SetHide(hidden) self.hidden = hidden end
    function c:SetDisabled(value) self.disabled = value end
    function c:SetAlpha(value) self.alpha = value end
    function c:SetToolTipString(text) self.tooltip = text end
    function c:SetIcon(icon) self.icon = icon end
    function c:ChangeParent(parent) self.parent = parent end
    function c:RegisterCallback(_, handler) self.click = handler end
    function c:CalculateSize() end
    function c:GetSizeX() return self.sizeX end
    function c:SetSizeX(value) self.sizeX = value end
    return c
end

local function distance(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return (math.abs(dx) + math.abs(dy) + math.abs(dx + dy)) / 2
end

local function add_player(W, id, civ, opts)
    opts = opts or {}
    local p = W.player(id, civ or 'CIVILIZATION_ROME', 'LEADER_X', { human = opts.human, major = opts.major })
    p.units, p.wars = {}, {}
    function p:IsBarbarian() return opts.barbarian == true end
    function p:GetUnits()
        local found = function(_, unitID) for _, u in ipairs(self.units) do if u.id == unitID then return u end end end
        return { FindID = found, Members = function() return ipairs(self.units) end }
    end
    function p:GetDiplomacy()
        return { IsAtWarWith = function(_, other) return self.wars[other] == true end }
    end
    function p:GetInfluence()
        return { CanReceiveInfluence = function() return opts.cityState == true end }
    end
    return p
end

local function add_unit(player, id, typeName, x, y)
    local u = { id = id, owner = player, typeName = typeName, x = x, y = y, moves = 3, attacks = 1, pitch = 0 }
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner.id end
    function u:GetType() return GameInfo.Units[self.typeName].Index end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
    function u:GetMovesRemaining() return self.moves end
    function u:GetAttacksRemaining() return self.attacks end
    table.insert(player.units, u)
    return u
end

local function record(player, values)
    for key, value in pairs(values) do player:SetProperty(PK .. key, value) end
end

-- opts: modeOff (no Melita rows), noStack, before(W, me) runs before the game view exists.
local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = 20 })
    print = function() end
    W.localPlayer = 0
    W.requests, W.selects, W.deselects, W.tilts, W.paths, W.selected = {}, {}, 0, 0, {}, nil
    local rows = { { UnitType = 'UNIT_BUILDER' }, { UnitType = 'UNIT_WARRIOR', Combat = 20 } }
    if not opts.modeOff then
        table.insert(rows, { UnitType = HERO, Combat = 20, RangedCombat = 32 })
        table.insert(rows, { UnitType = DRAGON, Combat = 20, RangedCombat = 32 })
    end
    GameInfo.Units = Stub.info_table(rows, 'UnitType')
    if not opts.noStack then
        for _, name in ipairs({ 'StandardActionsStack', 'ActionsStack', 'UnitPanelBaseContainer' }) do
            W.paths['/InGame/UnitPanel/' .. name] = control(name)
        end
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
    IconManager = { FindIconAtlas = function(_, name) return name:find('^ICON_UNITCOMMAND_') and {} or nil end }
    UI = {
        GetHeadSelectedUnit = function() return W.selected end,
        SelectUnit = function(unit) table.insert(W.selects, unit); W.selected = unit end,
        DeselectAllUnits = function() W.deselects = W.deselects + 1; W.selected = nil end,
    }
    Mouse = { eLClick = 'click' }
    UnitCommandTypes = { EXECUTE_SCRIPT = 'EXECUTE_SCRIPT', PARAM_NAME = 'PARAM_NAME' }
    UnitManager = { RequestCommand = function(unit, command, params) table.insert(W.requests, { unit = unit, command = command, event = params.PARAM_NAME }) end }
    Units = { GetUnitsInPlot = function(plot)
        local list = {}
        for _, p in pairs(W.players) do
            for _, u in ipairs(p.units or {}) do if u.x == plot:GetX() and u.y == plot:GetY() then table.insert(list, u) end end
        end
        return list
    end }
    SimUnitSystem = {
        GetVisMemberState = function(unit) return { Pitch = unit.pitch } end,
        SetVisMemberPitchRoll = function(unit, _, pitch) unit.pitch = pitch; W.tilts = W.tilts + 1 end,
    }
    Map.GetPlotDistance = distance
    Map.GetPlotXYWithRangeCheck = function(x, y, dx, dy, radius)
        if distance(0, 0, dx, dy) > radius then return nil end
        return Map.GetPlot(x + dx, y + dy)
    end
    PlayerManager.GetAliveIDs = function()
        local ids = {}
        for id = 0, 63 do if W.players[id] and W.players[id].alive then table.insert(ids, id) end end
        return ids
    end

    -- Cecil: the buttons must not depend on playing Talronde.
    W.me = add_player(W, 0, CECIL, { human = true })
    if opts.before then opts.before(W, W.me) end
    Stub.load_script(ACTIONS)
    W.fire('Events.LoadGameViewStateDone')
    return W
end

-- Selects the unit and draws, as a selection in the game does.
local function select_unit(W, unit)
    W.selected = unit
    W.fire('Events.UnitSelectionChanged')
    W.update()
end

local function shown()
    local list = {}
    for _, id in ipairs(BUTTONS) do if not Controls[id .. 'Button'].hidden then table.insert(list, id) end end
    return table.concat(list, ',')
end

-- The refusal in the tooltip of an enabled or disabled button, 'none' when it is enabled.
local function refusal(id)
    local button = Controls[id .. 'Button']
    if not button.disabled then return 'none' end
    return button.tooltip:match('%[COLOR:Red%]([^%[|]+)')
end

-- A Melita in human form on the record; dragon = true adds the dragon body over the resting hero.
local function melita(W, dragon)
    local hero = add_unit(W.me, 100, HERO, 5, 5)
    local body = dragon and add_unit(W.me, 101, DRAGON, 5, 5) or hero
    record(W.me, { HERO = 100, BODY = body.id, FORM = dragon and 2 or 1, CHARGES = 6, LIFESPAN = 30 })
    return body, hero
end

test('buttons: mode off returns before the action row and any event', function()
    local W = world({ modeOff = true })
    local count = 0
    for _, list in pairs(W.handlers) do count = count + #list end
    check_eq(count, 0, 'no handler registered')
    check(W.update == nil, 'no per-frame update')
end)

test('buttons: moved into the Unit Panel row with the official icons until the art exists', function()
    local W = world()
    for _, id in ipairs(BUTTONS) do
        check(Controls[id .. 'Button'].parent == W.paths['/InGame/UnitPanel/StandardActionsStack'], id .. ' moved')
    end
    check_eq(Controls.SwitchDragonIcon.icon, 'ICON_UNITCOMMAND_UPGRADE', 'switch icon')
    check_eq(Controls.VisitIcon.icon, 'ICON_UNITCOMMAND_GRANT_ENVOY', 'visit icon')
    check_eq(Controls.LandingIcon.icon, 'ICON_UNITCOMMAND_RESTORE_UNIT_MOVES', 'landing icon')
    check(W.contextHidden == false, 'context shown, so it updates')
end)

test('buttons: only the body on record gets them, two for each form', function()
    local W = world()
    local hero = melita(W)
    local other = add_unit(W.me, 7, 'UNIT_WARRIOR', 1, 1)
    select_unit(W, nil)
    check_eq(shown(), '', 'nothing selected')
    select_unit(W, hero)
    check_eq(shown(), 'SwitchDragon,Visit', 'human form')
    select_unit(W, other)
    check_eq(shown(), '', 'another unit')
    local dragon = add_unit(W.me, 101, DRAGON, 5, 5)
    record(W.me, { BODY = 101, FORM = 2 })
    select_unit(W, dragon)
    check_eq(shown(), 'SwitchEnvoy,Landing', 'dragon form')
    W.selected = hero
    W.update()
    check_eq(shown(), '', 'the resting hero is not the body')
end)

test('buttons: none without a Melita on record or for a foreign selection', function()
    local W = world()
    local unit = add_unit(W.me, 100, HERO, 5, 5)
    select_unit(W, unit)
    check_eq(shown(), '', 'no record')
    record(W.me, { HERO = 100, BODY = 100, FORM = 1 })
    local rome = add_player(W, 1)
    select_unit(W, add_unit(rome, 100, HERO, 2, 2))
    check_eq(shown(), '', 'another player\'s unit')
    W.localPlayer = -1
    select_unit(W, unit)
    check_eq(shown(), '', 'no local player')
end)

test('buttons: a click sends the unit command of the button, a disabled one sends nothing', function()
    local W = world()
    local hero = melita(W)
    W.me.wars[1] = true
    add_unit(add_player(W, 1), 9, 'UNIT_WARRIOR', 6, 5)
    W.city(add_player(W, 2), 1, 5, 6)
    select_unit(W, hero)
    Controls.SwitchDragonButton.click()
    Controls.VisitButton.click()
    check_eq(W.requests[1].event, 'TSOD_TALRONDE_MELITA_SWITCH_DRAGON', 'switch to dragon')
    check_eq(W.requests[2].event, 'TSOD_TALRONDE_MELITA_CAST_SKILL', 'visit')
    check(W.requests[1].unit == hero and W.requests[1].command == 'EXECUTE_SCRIPT', 'unit command on the body')

    local dragon = add_unit(W.me, 101, DRAGON, 5, 5)
    record(W.me, { BODY = 101, FORM = 2 })
    select_unit(W, dragon)
    Controls.SwitchEnvoyButton.click()
    Controls.LandingButton.click()
    check_eq(W.requests[3].event, 'TSOD_TALRONDE_MELITA_SWITCH_ENVOY', 'switch back')
    check_eq(W.requests[4].event, 'TSOD_TALRONDE_MELITA_CAST_SKILL', 'landing')

    dragon.moves = 0
    W.update()
    Controls.SwitchEnvoyButton.click()
    Controls.LandingButton.click()
    check_eq(#W.requests, 4, 'disabled buttons send nothing')
end)

test('buttons: tooltips carry the name, the description and the turns left', function()
    local W = world()
    select_unit(W, (melita(W)))
    for id, tags in pairs({ SwitchDragon = { 'SWITCH_TO_DRAGON', 'SWITCH_DESCRIPTION' }, Visit = { 'VISIT_NAME', 'VISIT_DESCRIPTION' } }) do
        for _, tag in ipairs(tags) do
            check(Controls[id .. 'Button'].tooltip:find('LOC_TSOD_TALRONDE_MELITA_' .. tag, 1, true), id .. ': ' .. tag)
        end
        check(Controls[id .. 'Button'].tooltip:find('LIFESPAN_LEFT|30', 1, true), id .. ': lifespan')
    end
end)

test('switch: refusals in the order of the Gameplay rules', function()
    local W = world()
    local hero = melita(W)
    local rome = add_player(W, 1)
    select_unit(W, hero)
    check_eq(refusal('SwitchDragon'), 'none', 'free tile')

    Map.GetPlot(5, 5).owner = 1
    select_unit(W, hero)
    check_eq(refusal('SwitchDragon'), FAIL .. 'FOREIGN', 'peaceful foreign land')
    W.me.wars[1] = true
    W.fire('Events.DiplomacyDeclareWar', 0, 1)
    W.update()
    check_eq(refusal('SwitchDragon'), 'none', 'a declaration of war redraws the buttons')
    W.me.wars[1] = nil
    W.fire('Events.DiplomacyMakePeace', 0, 1)
    W.update()
    check_eq(refusal('SwitchDragon'), FAIL .. 'FOREIGN', 'and so does peace')
    W.me.wars[1] = nil
    function rome:IsBarbarian() return true end
    select_unit(W, hero)
    check_eq(refusal('SwitchDragon'), 'none', 'barbarian land')
    function rome:IsBarbarian() return false end

    record(W.me, { LIFESPAN = 1 })
    W.update()
    check_eq(refusal('SwitchDragon'), FAIL .. 'LAST_TURN', 'last turn before foreign land')
    record(W.me, { CAST_TURN = 20 })
    W.update()
    check_eq(refusal('SwitchDragon'), FAIL .. 'CAST', 'skill cast this turn')
    hero.attacks = 0
    W.update()
    check_eq(refusal('SwitchDragon'), FAIL .. 'ATTACKED', 'attacked')
    hero.moves = 0
    W.update()
    check_eq(refusal('SwitchDragon'), FAIL .. 'NO_MOVES', 'no movement comes first')
end)

test('switch: leaving dragon form is allowed on the last turn and in foreign land', function()
    local W = world()
    local dragon = melita(W, true)
    add_player(W, 1)
    Map.GetPlot(5, 5).owner = 1
    record(W.me, { LIFESPAN = 1 })
    select_unit(W, dragon)
    check_eq(refusal('SwitchEnvoy'), 'none', 'back to human form')
end)

test('visit: a city at peace within two tiles that she has not visited', function()
    local W = world()
    local hero = melita(W)
    local rome = add_player(W, 1)
    local far = W.city(rome, 1, 8, 5)
    select_unit(W, hero)
    check_eq(refusal('Visit'), FAIL .. 'NO_CITY', 'three tiles away')
    far.x = 7
    select_unit(W, hero)
    check_eq(refusal('Visit'), 'none', 'two tiles away')
    far:SetProperty(PK .. 'VISITED_0', 1)
    select_unit(W, hero)
    check_eq(refusal('Visit'), FAIL .. 'VISITED', 'visited')
    far:SetProperty(PK .. 'VISITED_0', nil)
    W.me.wars[1] = true
    select_unit(W, hero)
    check_eq(refusal('Visit'), FAIL .. 'NO_CITY', 'at war')

    W.city(add_player(W, 2, nil, { major = false }), 2, 5, 6)
    select_unit(W, hero)
    check_eq(refusal('Visit'), FAIL .. 'NO_CITY', 'a minor that takes no envoys (Free Cities, barbarians)')
    W.city(add_player(W, 3, nil, { major = false, cityState = true }), 3, 4, 5)
    select_unit(W, hero)
    check_eq(refusal('Visit'), 'none', 'a city-state')

    record(W.me, { CHARGES = 0 })
    hero.moves = 0
    W.update()
    check_eq(refusal('Visit'), FAIL .. 'NO_CHARGES', 'charges first')
    record(W.me, { CHARGES = 1 })
    W.update()
    check_eq(refusal('Visit'), FAIL .. 'NO_MOVES', 'then movement')
end)

test('visit: her own city is no target', function()
    local W = world()
    local hero = melita(W)
    W.city(W.me, 1, 5, 6)
    select_unit(W, hero)
    check_eq(refusal('Visit'), FAIL .. 'NO_CITY', 'own city')
end)

test('landing: needs an adjacent enemy military unit', function()
    local W = world()
    local dragon = melita(W, true)
    local rome = add_player(W, 1)
    local enemy = add_unit(rome, 9, 'UNIT_WARRIOR', 6, 5)
    select_unit(W, dragon)
    check_eq(refusal('Landing'), FAIL .. 'NO_TARGET', 'at peace')
    W.me.wars[1] = true
    select_unit(W, dragon)
    check_eq(refusal('Landing'), 'none', 'adjacent enemy')
    enemy.x = 7
    select_unit(W, dragon)
    check_eq(refusal('Landing'), FAIL .. 'NO_TARGET', 'two tiles away')
    enemy.x, W.me.wars[1] = 6, nil
    select_unit(W, dragon)
    W.me.wars[1] = true
    W.fire('Events.DiplomacyDeclareWar', 0, 1)
    W.update()
    check_eq(refusal('Landing'), 'none', 'war declared while she is selected')
    enemy.typeName = 'UNIT_BUILDER'
    select_unit(W, dragon)
    check_eq(refusal('Landing'), FAIL .. 'NO_TARGET', 'a civilian')
end)

test('new body: selected once, when the UI knows the unit', function()
    local W = world()
    local hero = melita(W)
    select_unit(W, hero)
    record(W.me, { SELECT = 101, BODY = 101, FORM = 2 })
    W.update()
    check_eq(#W.selects, 0, 'not known yet')
    local dragon = add_unit(W.me, 101, DRAGON, 5, 5)
    W.update()
    check(W.selects[1] == dragon, 'the new body is selected')
    check_eq(shown(), 'SwitchEnvoy,Landing', 'and gets its buttons')
    W.selected = nil
    W.update()
    W.update()
    check_eq(#W.selects, 1, 'one time')
end)

test('new body: the id a save holds is not selected again', function()
    local W = world({ before = function(W, me)
        add_unit(me, 100, HERO, 5, 5)
        record(me, { HERO = 100, BODY = 100, FORM = 1, SELECT = 100 })
    end })
    W.update()
    check_eq(#W.selects, 0, 'kept as loaded')
end)

test('resting hero: the model is tipped while another unit is the body, and tipped back', function()
    local W = world()
    local _, hero = melita(W, true)
    W.update()
    check_eq(hero.pitch, math.pi, 'tipped')
    W.update()
    check_eq(W.tilts, 1, 'no second call while tipped')
    hero.pitch = 0
    W.update()
    check_eq(hero.pitch, math.pi, 'tipped again after a move reset the tilt')
    record(W.me, { BODY = 100, FORM = 1 })
    W.update()
    check_eq(hero.pitch, 0, 'tipped back')
    W.update()
    check_eq(W.tilts, 3, 'an upright body is left alone')
end)

test('resting hero: a selection passes to the body', function()
    local W = world()
    local body, hero = melita(W, true)
    local function pick(playerID, unit, isSelected)
        W.selected = unit
        W.fire('Events.UnitSelectionChanged', playerID, unit.id, unit.x, unit.y, 0, isSelected, true)
    end
    pick(0, body, true)
    pick(0, hero, false)
    pick(1, hero, true)
    check_eq(W.deselects, 0, 'the body, a deselection and another player are left alone')
    pick(0, hero, true)
    check_eq(W.deselects, 1, 'the hero is deselected')
    check(W.selected == body, 'the body is selected')
    record(W.me, { BODY = 100, FORM = 1 })
    pick(0, hero, true)
    check_eq(W.deselects, 1, 'the hero in human form stays selected')
end)

-- ---------------------------------------------------------------- The same situation on both sides

-- Each situation changes a fresh world with Rome (player 1) as the only other player.
local SWITCH_SITUATIONS = {
    free = function() end,
    ['no movement'] = function(_, body) body.moves = 0 end,
    attacked = function(_, body) body.attacks = 0 end,
    ['skill cast'] = function(W) record(W.me, { CAST_TURN = 20 }) end,
    ['last turn'] = function(W) record(W.me, { LIFESPAN = 1 }) end,
    ['foreign land'] = function() Map.GetPlot(5, 5).owner = 1 end,
    ['foreign land at war'] = function(W) Map.GetPlot(5, 5).owner = 1; W.players[1].wars[0] = true end,
    ['barbarian land'] = function(W) Map.GetPlot(5, 5).owner = 1; W.players[1].IsBarbarian = function() return true end end,
    ['everything at once'] = function(W, body)
        Map.GetPlot(5, 5).owner = 1
        record(W.me, { CAST_TURN = 20, LIFESPAN = 1 })
        body.attacks = 0
    end,
}
local CAST_SITUATIONS = {
    free = function() end,
    ['no charge'] = function(W) record(W.me, { CHARGES = 0 }) end,
    ['charges never written'] = function(W) W.me:SetProperty(PK .. 'CHARGES', nil) end,
    ['no movement'] = function(_, body) body.moves = 0 end,
    ['city in range'] = function(W) W.city(W.players[1], 1, 6, 5) end,
    ['city out of range'] = function(W) W.city(W.players[1], 1, 8, 5) end,
    ['city visited'] = function(W) W.city(W.players[1], 1, 6, 5):SetProperty(PK .. 'VISITED_0', 1) end,
    ['one city visited, one not'] = function(W)
        W.city(W.players[1], 1, 6, 5):SetProperty(PK .. 'VISITED_0', 1)
        W.city(W.players[1], 2, 5, 6)
    end,
    ['city at war'] = function(W) W.city(W.players[1], 1, 6, 5); W.players[1].wars[0] = true end,
    ['city-state'] = function(W) W.city(add_player(W, 3, nil, { major = false, cityState = true }), 3, 6, 5) end,
    ['free city'] = function(W) W.city(add_player(W, 4, nil, { major = false }), 4, 6, 5) end,
    ['enemy soldier adjacent'] = function(W) W.me.wars[1] = true; add_unit(W.players[1], 9, 'UNIT_WARRIOR', 6, 5) end,
    ['enemy soldier two tiles away'] = function(W) W.me.wars[1] = true; add_unit(W.players[1], 9, 'UNIT_WARRIOR', 7, 5) end,
    ['enemy civilian adjacent'] = function(W) W.me.wars[1] = true; add_unit(W.players[1], 9, 'UNIT_BUILDER', 6, 5) end,
    ['soldier at peace adjacent'] = function(W) add_unit(W.players[1], 9, 'UNIT_WARRIOR', 6, 5) end,
}

-- check_one(W, gameplay, body) for every situation in each form, with the Gameplay script loaded next to the UI.
local function both_sides(situations, check_one)
    for name, change in pairs(situations) do
        for _, dragon in ipairs({ false, true }) do
            local W = world()
            add_player(W, 1)
            local body = melita(W, dragon)
            change(W, body)
            select_unit(W, body)
            check_one(W, Stub.load_script(GAMEPLAY), body, dragon, name .. (dragon and ', dragon' or ', human'))
        end
    end
end

test('switch: the button and Melita.SwitchBlock refuse alike', function()
    both_sides(SWITCH_SITUATIONS, function(W, gameplay, body, dragon, name)
        local block = gameplay.SwitchBlock(W.me, body, dragon and 1 or 2)
        check_eq(refusal(dragon and 'SwitchEnvoy' or 'SwitchDragon'), block and FAIL .. block or 'none', name)
    end)
end)

test('skill: the button and Melita.CastBlock refuse alike', function()
    both_sides(CAST_SITUATIONS, function(W, gameplay, body, dragon, name)
        local block = gameplay.CastBlock(W.me, body)
        check_eq(refusal(dragon and 'Landing' or 'Visit'), block and FAIL .. block or 'none', name)
    end)
end)

-- ---------------------------------------------------------------- Text tags

-- The tags docs ids and the text file share; Cast refusals and names that the UI may show.
local KNOWN_TAGS = {
    SWITCH_TO_DRAGON = true, SWITCH_TO_ENVOY = true, SWITCH_DESCRIPTION = true, VISIT_NAME = true, VISIT_DESCRIPTION = true,
    LANDING_NAME = true, LANDING_DESCRIPTION = true, LIFESPAN_LEFT = true, FAIL_NO_MOVES = true, FAIL_ATTACKED = true, FAIL_CAST = true,
    FAIL_LAST_TURN = true, FAIL_FOREIGN = true, FAIL_NO_CHARGES = true, FAIL_NO_TARGET = true, FAIL_NO_CITY = true, FAIL_VISITED = true,
}

test('tags: the UI names only agreed tags, and the text file has both languages for them', function()
    local text = io.open(MOD_ROOT .. '/src/Texts/TsoDTL_Text_Heroes.sql', 'rb')
    local sql = text and text:read('*a') or nil
    if text then text:close() end
    local count = 0
    for tag in read(ACTIONS):gmatch("'(LOC_[%u%d_]+)'") do
        count = count + 1
        check(KNOWN_TAGS[tag:match('^LOC_TSOD_TALRONDE_MELITA_(.+)$') or ''], tag .. ' is an agreed tag')
        if sql then
            local rows = select(2, sql:gsub("'" .. tag .. "'", ''))
            check(rows >= 2, tag .. ': zh and en rows in TsoDTL_Text_Heroes.sql (' .. rows .. ')')
        end
    end
    check(count >= 17, 'checked ' .. count .. ' tags')
end)

-- ---------------------------------------------------------------- Probe replacement: the hero popup

test('popup: compiles and reads every portrait through the fallback', function()
    local chunk, err = loadfile(MOD_ROOT .. '/' .. POPUP)
    check(chunk, tostring(err))
    local source = read(POPUP)
    check(source:find('m_kHeroPortraits["HEROCLASS_TSOD_TALRONDE_MELITA"]', 1, true), 'Melita row')
    check(source:find('m_kHeroPortraits["HEROCLASS_TSOD_SILVER_SOLDRIN"] = {Normal = "Heroes_Soldrin", Expired = "Heroes_Soldrin_Expired"};', 1, true),
        'Soldrin row as in Silver')
    check(not source:find('m_kHeroPortraits[kHeroDef.HeroClassType]', 1, true), 'no direct lookup left')
    check_eq(select(2, source:gsub('TsoDTL_Portrait%(kHeroDef%.HeroClassType%)', '')), 3, 'three lookups')
end)

-- Runs the popup script against stand-ins and returns its globals and the textures it sets.
local function popup()
    local textures = {}
    local anything = setmetatable({}, { __index = function() return function() end end })
    local controls = setmetatable({}, { __index = function(t, name)
        local c = setmetatable({}, { __index = function() return function() return 0 end end })
        if name == 'HeroImage' then c.SetTexture = function(_, texture) table.insert(textures, texture) end end
        rawset(t, name, c)
        return c
    end })
    local classes = {}
    for index, name in ipairs({ 'HEROCLASS_TSOD_TALRONDE_MELITA', 'HEROCLASS_TSOD_SILVER_SOLDRIN', 'HEROCLASS_OTHER_MOD' }) do
        classes[index] = { Index = index, HeroClassType = name, Name = name, Description = name, UnitType = 'UNIT_X' }
    end
    local env = {
        include = function() end,
        InstanceManager = { new = function() return anything end },
        Controls = controls, ContextPtr = anything, Mouse = {}, UIManager = anything, PopupPriority = {}, HeroDiscoverySources = {},
        Game = {
            GetLocalPlayer = function() return 0 end,
            GetHeroesManager = function()
                return { GetPlayerHeroOriginBuildingType = function() return 0 end, GetHeroClaimPlayer = function() return -1 end }
            end,
        },
        GameInfo = { HeroClasses = classes, Buildings = { [0] = { Name = 'B' } }, Units = { UNIT_X = { Domain = 'DOMAIN_LAND' } } },
        Locale = { Lookup = function(key) return key end, ToUpper = function(s) return s end },
        Players = {}, PlayerConfigurations = {},
        GetHeroClassUnitAbilities = function() return {} end,
        GetHeroClassUnitCommands = function() return {} end,
    }
    env.Players[0] = { GetUnits = function()
        return { FindID = function(_, class) return { GetHeroClassType = function() return class end, GetX = function() return 0 end, GetY = function() return 0 end } end }
    end }
    setmetatable(env, { __index = _G })
    local chunk = assert(loadfile(MOD_ROOT .. '/' .. POPUP))
    setfenv(chunk, env)
    chunk()
    return env, textures
end

test('popup: discovered, expired and killed show the right portrait for each class', function()
    local want = {
        { 'Heroes_Himiko', 'Heroes_Himiko_Expired' }, { 'Heroes_Soldrin', 'Heroes_Soldrin_Expired' }, { 'Heroes_Anansi', 'Heroes_Anansi_Expired' },
    }
    for class, names in ipairs(want) do
        local env, textures = popup()
        env.OnPlayerDiscoveredHero(0, class, -1, -1)
        env.OnUnitKilledLifespanExpired(0, class, 1, 1)
        env.OnUnitDamageChanged(0, class, 100)
        check_eq(table.concat(textures, ','), names[1] .. ',' .. names[2] .. ',' .. names[2], 'class ' .. class)
    end
end)

test('popup: only the header, two rows and the fallback differ from the official file', function()
    local game = os.getenv('CIV6_GAME_DIR')
    local file = game and io.open(game .. '/DLC/Babylon/UI/Additions/HeroesPopup.lua', 'rb')
    if not file then
        io.write('skipped: popup comparison, CIV6_GAME_DIR is not set or has no HeroesPopup.lua\n')
        return
    end
    local official = file:read('*a'):gsub('\r', '')
    file:close()
    for _, word in ipairs({ 'table', 'string', 'number', 'boolean', 'object' }) do
        official = official:gsub('[ \t]*:[ \t]*' .. word .. '%f[^%w_]', '')
    end
    local mine = read(POPUP):gsub('TsoDTL_Portrait%(kHeroDef%.HeroClassType%)', 'm_kHeroPortraits[kHeroDef.HeroClassType]')

    local function lines(text)
        local list = {}
        for line in (text .. '\n'):gsub('\n\n$', '\n'):gmatch('([^\n]*)\n') do table.insert(list, line) end
        return list
    end
    local theirs, matched, extra = lines(official), 1, {}
    for _, line in ipairs(lines(mine)) do
        if line == theirs[matched] then matched = matched + 1 else table.insert(extra, line) end
    end
    check_eq(matched - 1, #theirs, 'every official line is there, in order')
    check_eq(#extra, 7, 'added lines')
    for _, line in ipairs(extra) do
        check(line:find('^%-%-') or line:find('^m_kHeroPortraits%["HEROCLASS_TSOD_') or line:find('^local function TsoDTL_Portrait'), line)
    end
end)

-- ---------------------------------------------------------------- Probe replacement: the unit flags

-- opts: silver (its wrapper is imported), charges (Better Builder Charges Tracking), clans (Barbarian Clans mode).
local function flags(opts)
    local env = { pcall = pcall, included = {} }
    local function base()
        env.Initialize = function() end
        env.ShouldHideFlag = function(unit) return unit.hiddenByBase == true end
        env.UnitFlag = { UpdateVisibility = function(flag) flag.baseRuns = (flag.baseRuns or 0) + 1 end }
    end
    local function run(relpath)
        local chunk = assert(loadfile(MOD_ROOT .. '/' .. relpath))
        setfenv(chunk, env)
        chunk()
    end
    env.include = function(name)
        table.insert(env.included, name)
        if name == 'UnitFlagManager_TsoDSE' then
            if opts.silver then run(SILVER_FLAGS) end
        elseif name == 'UnitFlagManager_BuilderCharges' then
            if opts.charges then base() end
        else
            base()
        end
    end
    env.GameConfiguration = { GetValue = function(key) return key == 'GAMEMODE_BARBARIAN_CLANS' and opts.clans or nil end }
    env.props = { TSOD_TALRONDE_MELITA_HERO = 7, TSOD_TALRONDE_MELITA_BODY = 8 }
    if opts.soldrin then env.props.TSOD_SOLDRIN_HERO, env.props.TSOD_SOLDRIN_BODY = 3, 4 end
    local players = { [0] = { GetProperty = function(_, key) return env.props[key] end }, [1] = { GetProperty = function() end } }
    env.Players = players
    run(FLAGS)
    return env
end

local function flag_unit(owner, id, hiddenByBase)
    return { hiddenByBase = hiddenByBase, GetOwner = function() return owner end, GetID = function() return id end }
end

-- Whether a visibility update hides the flag's anchor, and how often the base update ran.
local function update(env, unit)
    local flag = { hidden = false, GetUnit = function() return unit end }
    flag.m_Instance = { Anchor = { SetHide = function(_, hidden) flag.hidden = hidden end } }
    env.UnitFlag.UpdateVisibility(flag)
    return flag.hidden, flag.baseRuns
end

local FLAG_CASES = {
    { name = 'Silver', silver = true, includes = 'UnitFlagManager_TsoDSE,UnitFlagManager_BuilderCharges,UnitFlagManager' },
    { name = 'Better Builder Charges', charges = true, includes = 'UnitFlagManager_TsoDSE,UnitFlagManager_BuilderCharges' },
    { name = 'Barbarian Clans', clans = true,
      includes = 'UnitFlagManager_TsoDSE,UnitFlagManager_BuilderCharges,UnitFlagManager_BarbarianClansMode' },
    { name = 'official', includes = 'UnitFlagManager_TsoDSE,UnitFlagManager_BuilderCharges,UnitFlagManager' },
    { name = 'Silver with a parked Soldrin', silver = true, soldrin = true,
      includes = 'UnitFlagManager_TsoDSE,UnitFlagManager_BuilderCharges,UnitFlagManager' },
}

test('flags: the include chain, the resting Melita hidden, everything else left to the script underneath', function()
    for _, case in ipairs(FLAG_CASES) do
        local env = flags(case)
        local name = case.name
        check_eq(table.concat(env.included, ','), case.includes, name .. ': includes')
        check(env.ShouldHideFlag(flag_unit(0, 7)), name .. ': resting hero')
        check(not env.ShouldHideFlag(flag_unit(0, 8)), name .. ': the body keeps its flag')
        check(not env.ShouldHideFlag(flag_unit(1, 7)), name .. ': another player\'s unit with the same id')
        check(env.ShouldHideFlag(flag_unit(0, 9, true)), name .. ': the base rule still applies')
        local hidden, runs = update(env, flag_unit(0, 7))
        check(hidden and runs == 1, name .. ': the update keeps the resting hero hidden')
        hidden, runs = update(env, flag_unit(0, 8))
        check(not hidden and runs == 1, name .. ': the update leaves the body')
        env.props.TSOD_TALRONDE_MELITA_BODY = 7
        check(not env.ShouldHideFlag(flag_unit(0, 7)), name .. ': in human form the hero has a flag')
        if case.soldrin then
            check(env.ShouldHideFlag(flag_unit(0, 3)), name .. ': Soldrin stays hidden by Silver\'s layer')
            check(update(env, flag_unit(0, 3)), name .. ': and on an update')
            check(not env.ShouldHideFlag(flag_unit(0, 4)), name .. ': his body keeps its flag')
        end
    end
end)
