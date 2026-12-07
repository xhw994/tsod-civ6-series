-- Stub tests for the Heroes & Legends crossover (#45, Compat/TsoDSE_Compat_Heroes.lua). Run from the mod root: luajit tests/soldrin_hero_tests.lua
-- They prove who may summon him (#47), the directed form switch and its rules (movement #52), the resting hero travelling under the body (#53), the battlefield death and last-turn return, the three skills with their charge cost and guards, the daze expiry and the AI step.
-- That the engine honours the ability modifiers is checked in game (test-log).

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local function MakeInfoTable(rows, key)
    local t = {}
    for i, row in ipairs(rows) do row.Index = i - 1; if key then t[row[key]] = row end; t[row.Index] = row end
    return setmetatable(t, { __call = function() local i = 0; return function() i = i + 1; return rows[i] end end })
end

local function NewWorld()
    local w = { discovered = {}, gameProps = {}, civ = { [0] = 'CIVILIZATION_TSOD_SILVER_EMPIRE', [1] = 'CIVILIZATION_ROME', [2] = 'CIVILIZATION_ROME' },
        handlers = {}, turn = 10, boosts = {}, tokens = {}, floats = {}, killed = {}, places = {}, war = {}, nextId = 1, era = 0 }
    w.GameInfo = {
        Units = MakeInfoTable({ { UnitType = 'UNIT_TSOD_SILVER_HERO_SOLDRIN', Combat = 20, RangedCombat = 32, BaseMoves = 3 },
                                { UnitType = 'UNIT_TSOD_SILVER_SOLDRINA', Combat = 20, RangedCombat = 32, BaseMoves = 3 },
                                { UnitType = 'UNIT_TSOD_SILVER_DELIN', Combat = 20, RangedCombat = 32, BaseMoves = 3 },
                                { UnitType = 'UNIT_ARCHER', Combat = 15, RangedCombat = 25, BaseMoves = 2 },
                                { UnitType = 'UNIT_WARRIOR', Combat = 20, BaseMoves = 2 },
                                { UnitType = 'UNIT_BUILDER', BaseMoves = 2 } }, 'UnitType'),
        Technologies = MakeInfoTable({ { TechnologyType = 'TECH_MINING' }, { TechnologyType = 'TECH_POTTERY' } }, 'TechnologyType'),
        Civics = MakeInfoTable({ { CivicType = 'CIVIC_CODE_OF_LAWS' } }, 'CivicType'),
        Resources = MakeInfoTable({ { ResourceType = 'RESOURCE_IRON' }, { ResourceType = 'RESOURCE_TSOD_SILVER_SOLDRIN_PATRON' } }, 'ResourceType'),
        HeroClasses = MakeInfoTable({ { HeroClassType = 'HEROCLASS_ANANSI' }, { HeroClassType = 'HEROCLASS_TSOD_SILVER_SOLDRIN' } }, 'HeroClassType'),
    }
    local function NewUnit(owner, typeName, x, y)
        local u = { id = w.nextId, owner = owner, x = x, y = y, props = {}, abil = {}, damage = 0, moves = 2, charges = 6, attacks = 1, typeName = typeName }
        w.nextId = w.nextId + 1
        function u:GetID() return self.id end
        function u:GetOwner() return self.owner end
        function u:GetType() return w.GameInfo.Units[self.typeName].Index end
        function u:GetX() return self.x end
        function u:GetY() return self.y end
        function u:GetProperty(k) return self.props[k] end
        function u:SetProperty(k, v) self.props[k] = v end
        function u:GetDamage() return self.damage end
        function u:GetMaxDamage() return 100 end
        function u:ChangeDamage(d) self.damage = math.max(0, self.damage + d) end
        function u:SetDamage(d) self.damage = d end
        function u:SetActionCharges(c) self.charges = c end
        function u:GetMovesRemaining() return self.moves end
        function u:ChangeMovesRemaining(d) self.moves = self.moves + d end
        function u:GetActionCharges() return self.charges end
        function u:GetAttacksRemaining() return self.attacks end
        function u:ChangeActionCharges(d) self.charges = self.charges + d end
        function u:GetAbility() local me = self; return {
            GetAbilityCount = function(_, a) return me.abil[a] or 0 end,
            ChangeAbilityCount = function(_, a, d) me.abil[a] = (me.abil[a] or 0) + d end } end
        return u
    end
    w.NewUnit = NewUnit
    local function NewPlayer(id, major, human)
        local p = { id = id, units = {}, cities = {}, gold = 0, favor = 0, props = {}, res = {} }
        function p:GetResources() local me = self; return { GetResourceAmount = function(_, r) return me.res[r] or 0 end,
            ChangeResourceAmount = function(_, r, d) me.res[r] = (me.res[r] or 0) + d end } end
        function p:GetProperty(k) return self.props[k] end
        function p:SetProperty(k, v) self.props[k] = v end
        function p:GetID() return self.id end
        function p:GetEras() return { GetEra = function() return w.era end } end
        function p:IsAlive() return true end
        function p:IsMajor() return major end
        function p:IsHuman() return human end
        function p:GetUnits() local me = self; return { Members = function() return ipairs(me.units) end,
            FindID = function(_, uid) for _, u in ipairs(me.units) do if u.id == uid then return u end end end } end
        function p:GetCities() local me = self; return { Members = function() return ipairs(me.cities) end } end
        function p:GetTreasury() local me = self; return { ChangeGoldBalance = function(_, g) me.gold = me.gold + g end } end
        function p:GetInfluence() local me = self; return { GiveFreeTokenToPlayer = function(_, t) table.insert(w.tokens, { me.id, t }) end } end
        function p:GetDiplomacy() local me = self; return { ChangeFavor = function(_, f) me.favor = me.favor + f end,
            IsAtWarWith = function(_, o) return w.war[me.id .. '-' .. o] == true end } end
        function p:GetTechs() return { HasTech = function() return false end, HasBoostBeenTriggered = function(_, i) return w.boosts['t' .. i] == true end,
            TriggerBoost = function(_, i) w.boosts['t' .. i] = true end } end
        function p:GetCulture() return { HasCivic = function() return false end, HasBoostBeenTriggered = function(_, i) return w.boosts['c' .. i] == true end,
            TriggerBoost = function(_, i) w.boosts['c' .. i] = true end } end
        return p
    end
    w.players = { [0] = NewPlayer(0, true, true), [1] = NewPlayer(1, true, false), [2] = NewPlayer(2, false, false) }
    w.addUnit = function(owner, typeName, x, y) local u = NewUnit(owner, typeName, x, y); table.insert(w.players[owner].units, u); return u end
    w.addCity = function(owner, x, y) local c = { owner = owner, x = x, y = y, props = {} }
        function c:GetOwner() return self.owner end
        function c:GetX() return self.x end
        function c:GetY() return self.y end
        function c:GetProperty(k) return self.props[k] end
        function c:SetProperty(k, v) self.props[k] = v end
        table.insert(w.players[owner].cities, c); return c end
    local function NewEvents()
        return setmetatable({}, { __index = function(t, name)
            local e = { Add = function(f) w.handlers[name] = w.handlers[name] or {}; table.insert(w.handlers[name], f) end,
                        Call = function(...) local r; for _, f in ipairs(w.handlers[name] or {}) do r = f(...) end return r end }
            rawset(t, name, e); return e end })
    end
    w.Events, w.GameEvents = NewEvents(), NewEvents()
    w.exposed = {}
    local env = { print = function() end, pairs = pairs, ipairs = ipairs, pcall = pcall, tostring = tostring, tonumber = tonumber, type = type,
        math = math, string = string, table = table, setmetatable = setmetatable, next = next }
    env.GameInfo, env.Players = w.GameInfo, w.players
    env.Events, env.GameEvents, env.ExposedMembers = w.Events, w.GameEvents, w.exposed
    env.GameDefines = { MAX_PLAYERS = 3 }
    env.Game = { GetCurrentGameTurn = function() return w.turn end, GetRandNum = function(n) return 0 end,
                 AddWorldViewText = function(_, text) table.insert(w.floats, text) end, GetEras = function() return { GetCurrentEra = function() return w.era end } end }
    env.Game.GetProperty = function(_, k) return w.gameProps[k] end
    env.Game.SetProperty = function(_, k, v) w.gameProps[k] = v end
    env.Game.GetHeroesManager = function() return { SetHeroDiscovered = function(_, iPlayer, iClass, bOn) if bOn then w.discovered[iPlayer] = iClass end end } end
    env.PlayerConfigurations = setmetatable({}, { __index = function(_, i) if w.civ[i] == nil then return nil end
        return { GetCivilizationTypeName = function() return w.civ[i] end } end })
    env.Locale = { Lookup = function(k) return k end }
    env.Map = { GetPlot = function(x, y) return { x = x, y = y } end,
                GetAdjacentPlot = function(x, y, d) local dx = { 1, 1, 0, -1, -1, 0 }; local dy = { 0, 1, 1, 0, -1, -1 }
                    return { x = x + dx[d + 1], y = y + dy[d + 1], GetX = function(self) return self.x end, GetY = function(self) return self.y end,
                             IsWater = function() return false end, IsMountain = function() return false end } end,
                GetPlotDistance = function(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end }
    local function Remove(u)
        local list = w.players[u.owner].units
        for i, o in ipairs(list) do if o == u then table.remove(list, i) break end end
        w.Events.UnitRemovedFromMap.Call(u.owner, u.id)
    end
    w.Remove = Remove
    env.UnitManager = { Kill = function(u) table.insert(w.killed, u.id); u.dead = true; Remove(u) end,
        PlaceUnit = function(u, x, y) if w.refuse and w.refuse[x .. ',' .. y] then return end u.x, u.y = x, y; table.insert(w.places, u.id .. '@' .. x .. ',' .. y) end,
        InitUnit = function(owner, typeName, x, y)
            if w.blocked and w.blocked[x .. ',' .. y] then local u = w.NewUnit(owner, typeName, -9999, -9999); table.insert(w.players[owner].units, u); return u end
            local u = w.NewUnit(owner, typeName, x, y); table.insert(w.players[owner].units, u); w.Events.UnitAddedToMap.Call(owner, u.id); return u end, RestoreMovementToFormation = function(u) u.moves = 2 end }
    env._G = env
    w.env = env
    return w
end

local function Load(w, path)
    local f = assert(io.open(path, 'rb')); local src = f:read('*a'); f:close()
    local chunk = assert(loadstring(src, '@' .. path)); setfenv(chunk, w.env); chunk()
end

local function Fresh()
    local w = NewWorld()
    Load(w, 'src/Compat/TsoDSE_Compat_Heroes.lua')
    local S = w.exposed.TsoDSE_Soldrin
    w.addCity(0, 1, 1)
    local hero = w.addUnit(0, 'UNIT_TSOD_SILVER_HERO_SOLDRIN', 5, 5)
    w.Events.UnitAddedToMap.Call(0, hero.id)
    return w, S, hero
end
local F1, F2, F3 = 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN', 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRINA', 'ABILITY_TSOD_SOLDRIN_FORM_DELIN'
local function formsOn(u) return (u.abil[F1] or 0) .. (u.abil[F2] or 0) .. (u.abil[F3] or 0) end
local function rec(w, k) return w.players[0].props['TSOD_SOLDRIN_' .. k] end
local function ch(w) return rec(w, 'CHARGES') end
local function body(w) return w.players[0]:GetUnits():FindID(rec(w, 'BODY')) end
local function typeOf(w, u) return w.GameInfo.Units[u:GetType()].UnitType end
local function rest(w) body(w).moves = 2 end      -- a new turn's movement

-- 1. Wiring and registration of a new hero in the Player record
do
    local w, S, hero = Fresh()
    check(S ~= nil, 'module is exposed')
    local n = 0
    for f = 1, 3 do n = n + #(w.handlers['TSOD_SILVER_SOLDRIN_SWITCH_TO_' .. f] or {}) end
    check(n == 3 and #(w.handlers['TSOD_SILVER_SOLDRIN_CAST_SKILL'] or {}) == 1, 'three switch targets and the skill registered')
    check(rec(w, 'HERO') == hero.id and rec(w, 'BODY') == hero.id and rec(w, 'FORM') == 1 and ch(w) == 6, 'the new hero is recorded: hero, body, form 1, 6 charges')
    check(rec(w, 'BX') == 5 and rec(w, 'BY') == 5, 'the body tile is recorded')
    check(formsOn(hero) == '100' and hero.abil['ABILITY_TSOD_SOLDRIN_WIND_AURA'] == 1, 'form 1 ability and aura')
    check(hero.abil['ABILITY_TSOD_SOLDRIN_ERA_1'] == nil and (hero.abil['ABILITY_TSOD_SOLDRIN_PARKED'] or 0) == 0, 'the hero unit gets no era abilities and is not parked')
end

-- 2. Directed switches: body swap, hero under the body, numbers and charges carried over, no kill of the hero, movement used up
do
    local w, S, hero = Fresh()
    hero.damage = 30; hero.x, hero.y = 5, 5; hero.props.LIFESPAN = 17
    w.players[0].props.TSOD_SOLDRIN_CHARGES = 4
    w.era = 3
    check(w.GameEvents.TSOD_SILVER_SOLDRIN_SWITCH_TO_3.Call(0, hero.id) == true, 'switch 1 -> 3 directly')
    local c = body(w)
    check(c ~= nil and typeOf(w, c) == 'UNIT_TSOD_SILVER_DELIN' and c.id ~= hero.id, 'the body is now a Master Delin unit')
    check(c.x == 5 and c.y == 5 and c.damage == 30 and c.charges == 4, 'same tile; damage and charges carried over')
    check(c.moves == 0, 'the new body has no movement left')
    check(hero.x == 5 and hero.y == 5 and not hero.dead and #w.killed == 0, 'the hero rests under the body and is not killed')
    check(w.places[#w.places] == hero.id .. '@5,5' and w.places[#w.places - 1] ~= hero.id .. '@5,5', 'the hero stepped aside and came back after the body')
    check(hero.moves == 0 and hero.abil['ABILITY_TSOD_SOLDRIN_PARKED'] == 1, 'the resting hero has no movement and the parked ability')
    check(hero.abil['ABILITY_TSOD_SOLDRIN_WIND_AURA'] == 0 and formsOn(hero) == '000', 'the resting hero has no aura and no form ability')
    check(formsOn(c) == '001' and c.abil['ABILITY_TSOD_SOLDRIN_ERA_3'] == 1 and (c.abil['ABILITY_TSOD_SOLDRIN_ERA_4'] or 0) == 0, 'form 3 ability and era steps up to era 3')
    check(rec(w, 'FORM') == 3 and rec(w, 'BODY') == c.id and rec(w, 'SELECT') == c.id, 'the record names the new body and asks the UI to select it')
    check(rec(w, 'SPOT_X') == 5 and rec(w, 'SPOT_Y') == 5, 'the changing spot is recorded')
    rest(w)
    check(w.GameEvents.TSOD_SILVER_SOLDRIN_SWITCH_TO_3.Call(0, c.id) == false, 'switching to the current form is refused')
    c.moves = 0
    local ok, why = S.Switch(0, c.id, 2)
    check(ok == false and why == 'NO_MOVES' and body(w) == c, 'no movement left: refused')
    c.damage = 45; c.moves = 1
    check(w.GameEvents.TSOD_SILVER_SOLDRIN_SWITCH_TO_2.Call(0, c.id) == true, 'with movement left (3 -> 2) it is allowed')
    local b = body(w)
    check(typeOf(w, b) == 'UNIT_TSOD_SILVER_SOLDRINA' and b.damage == 45 and b.moves == 0 and c.dead == true and not hero.dead, 'form 2 body: numbers carried, old plain body killed')
    rest(w)
    check(S.Switch(0, b.id, 1) == true and body(w) == hero and hero.x == 5 and hero.damage == 45 and hero.moves == 0 and b.dead == true, 'back to form 1 on the tile, no movement')
    check(hero.props.LIFESPAN == 17 and #w.killed == 2 and hero.charges == 4 and (hero.abil['ABILITY_TSOD_SOLDRIN_PARKED'] or 0) == 0, 'lifespan untouched, only plain bodies killed, charges shown, parked ability off')
end

-- 2b. Switch rules: not after an attack, not after a skill, only form 1 on the last turn of lifespan
do
    local w, S, hero = Fresh()
    hero.attacks = 0
    local ok, why = S.Switch(0, hero.id, 2)
    check(ok == false and why == 'ATTACKED' and body(w) == hero, 'refused after attacking this turn')
    hero.attacks = 1
    w.players[0].props.TSOD_SOLDRIN_CAST_TURN = w.turn
    ok, why = S.Switch(0, hero.id, 2)
    check(ok == false and why == 'CAST', 'refused after a skill this turn')
    w.turn = 11
    w.players[0].props.TSOD_SOLDRIN_LIFESPAN = 1
    ok, why = S.Switch(0, hero.id, 3)
    check(ok == false and why == 'LAST_TURN', 'refused to leave form 1 on the last turn')
    local w2, S2, h2 = Fresh()
    w2.addCity(1, 5, 6)
    S2.Switch(0, h2.id, 2)
    local b = body(w2)
    local ok2, why2 = S2.Cast(0, b.id)
    check(ok2 == false and why2 == 'NO_MOVES' and ch(w2) == 6, 'right after a switch there is no movement for a skill')
    rest(w2)
    check(S2.Cast(0, b.id) == true and rec(w2, 'CAST_TURN') == w2.turn and b.charges == 5, 'a skill records the turn and the body shows the charge spent')
    check(b.moves == 0, 'the skill uses all movement')
end

-- 3. Carried values: charges spent in form 2 show on the hero in form 1; a blocked tile moves the body to a neighbour
do
    local w, S, hero = Fresh()
    S.Switch(0, hero.id, 2)
    w.players[0].props.TSOD_SOLDRIN_CHARGES = 3
    rest(w)
    S.Switch(0, body(w).id, 1)
    check(ch(w) == 3 and hero.charges == 3, 'charges from the record are written back to the hero')
    local w2, S2, h2 = Fresh()
    w2.blocked = { ['5,5'] = true }
    local ok = S2.Switch(0, h2.id, 2)
    local b = body(w2)
    check(ok == true and b ~= nil and (b.x ~= 5 or b.y ~= 5) and b.x ~= -9999, 'a tile that refuses the body: it appears on a neighbouring tile')
    check(h2.x == b.x and h2.y == b.y, 'and the hero rests under it there')
end

-- 3b. The resting hero travels with the body (#53): it holds no city and no tile of its own
do
    local w, S, hero = Fresh()
    hero.x, hero.y = 1, 1                       -- switching inside the city
    S.Switch(0, hero.id, 2)
    local b = body(w)
    check(hero.x == 1 and hero.y == 1, 'under the body in the city')
    b.x, b.y = 2, 3
    w.Events.UnitMoved.Call(0, b.id, 2, 3)
    check(hero.x == 2 and hero.y == 3, 'the body leaves the city and the hero leaves with it')
    check(rec(w, 'SPOT_X') == 1 and rec(w, 'SPOT_Y') == 1, 'the changing spot stays where the switch was')
    b.x, b.y = 4, 4                             -- moved without an event
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(hero.x == 4 and hero.y == 4, 'the turn start brings it back under the body')
    hero.x, hero.y = 4, 5                       -- pushed off the stack by the engine
    w.Events.UnitMoved.Call(0, hero.id, 4, 5)
    check(hero.x == 4 and hero.y == 4, 'pushed to a neighbour: it comes straight back')
    hero.x, hero.y = 4, 5
    w.Events.PlayerTurnDeactivated.Call(0)
    check(hero.x == 4 and hero.y == 4, 'and the turn end puts it back too')
    hero.x, hero.y = 1, 1                       -- a save from before #53: parked in a city
    w.Events.LoadScreenClose.Call()
    check(hero.x == 4 and hero.y == 4 and hero.moves == 0, 'a loaded game brings it under the body')
    local w2, S2, h2 = Fresh()
    w2.war['0-1'] = true
    S2.Switch(0, h2.id, 3)
    rest(w2)
    local foe = w2.addUnit(1, 'UNIT_WARRIOR', 20, 20)
    local list = w2.players[1].props
    list.TSOD_SOLDRIN_HERO, list.TSOD_SOLDRIN_BODY = foe.id, -1     -- an enemy's resting hero next to the monk
    foe.x, foe.y = 5, 6
    local ok, why = S2.Cast(0, body(w2).id)
    check(ok == false and why == 'NO_TARGET', 'a resting hero is never a skill target')
end

-- 4. Relics: only the hero dying drops them, on the battlefield (the stub counts kills of the hero unit)
do
    local w, S, hero = Fresh()
    S.Switch(0, hero.id, 2)
    local b = body(w)
    w.Events.UnitMoved.Call(0, b.id, 7, 8)
    b.x, b.y = 7, 8
    w.Remove(b)  -- the plain body dies in combat
    check(hero.dead == true and hero.x == 7 and hero.y == 8, 'a plain body killed in combat: the hero is moved to that tile and dies there')
    check(rec(w, 'HERO') == nil and rec(w, 'BODY') == nil, 'the record is cleared')
    local w5, S5, h5 = Fresh()
    S5.Switch(0, h5.id, 3)
    local b5 = body(w5)
    b5.x, b5.y = 9, 9
    w5.Events.UnitMoved.Call(0, b5.id, 9, 9)
    h5.x, h5.y = 3, 3
    w5.refuse = { ['9,9'] = true }
    w5.Remove(b5)
    check(h5.dead == true and (h5.x ~= 3 or h5.y ~= 3) and (h5.x ~= 9 or h5.y ~= 9), 'a tile that refuses the hero: it dies on a neighbouring tile')
    local w2, S2, h2 = Fresh()
    S2.Switch(0, h2.id, 2); rest(w2); S2.Switch(0, body(w2).id, 3)
    check(not h2.dead, 'switching alone never kills the hero')
    w2.Remove(h2)  -- the parked hero is killed
    check(body(w2) == nil and rec(w2, 'HERO') == nil, 'the hero ending takes the plain body with it')
    local w3, S3, h3 = Fresh()
    w3.Remove(h3)
    check(rec(w3, 'HERO') == nil, 'the hero dying in form 1 clears the record')
    local w4, S4, h4 = Fresh()
    S4.Switch(0, h4.id, 2)
    local b4 = body(w4)
    local list = w4.players[0].units
    for i, u in ipairs(list) do if u == b4 then table.remove(list, i) break end end   -- lost without an event
    w4.GameEvents.PlayerTurnStarted.Call(0)
    check(h4.dead == true and h4.x == 5, 'a body found missing at the turn start takes the hero with it, on the body tile')
end

-- 4a. The last turn of lifespan: back to form 1 on the body tile, at the turn start or at the turn end
do
    local w, S, hero = Fresh()
    S.Switch(0, hero.id, 3)
    body(w).x, body(w).y = 6, 7
    rest(w)
    hero.props.LIFESPAN = 1
    w.turn = 11
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(body(w) == hero and hero.x == 6 and hero.y == 7 and rec(w, 'FORM') == 1, 'lifespan 1 at the turn start: the hero is back on the body tile in form 1')
    check(hero.moves == 2, 'the forced return keeps the movement')
    check(w.floats[#w.floats] == 'LOC_TSOD_SOLDRIN_FLOAT_LAST', 'with the farewell line')
    local w2, S2, h2 = Fresh()
    S2.Switch(0, h2.id, 2)
    body(w2).attacks = 0
    body(w2).moves = 0
    h2.props.LIFESPAN = 1
    w2.Events.PlayerTurnDeactivated.Call(0)
    check(body(w2) == h2 and rec(w2, 'FORM') == 1, 'lifespan 1 at the turn end: back to form 1 even after an attack and with no movement')
end

-- 4b. Lifespan and damage mirrored in the record at the turn start
do
    local w, S, hero = Fresh()
    S.Switch(0, hero.id, 2)
    body(w).damage = 20; hero.props.LIFESPAN = 11
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(rec(w, 'LIFESPAN') == 11 and rec(w, 'DAMAGE') == 20, 'lifespan and damage are recorded')
end

-- 4d. The resting hero is inert
do
    local w, S, hero = Fresh()
    hero.moves = 3
    S.Switch(0, hero.id, 2)
    check(hero.moves == 0, 'the hero rests with no movement after the switch')
    hero.moves = 3
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(hero.moves == 0, 'and again at every turn start')
end

-- 4c. Bald Overload follows damage in form 3 only
do
    local w, S, hero = Fresh()
    local OVL = 'ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD'
    w.players[0].props.TSOD_SOLDRIN_FORM = 3
    hero.damage = 59; w.Events.UnitDamageChanged.Call(0, hero.id)
    check((hero.abil[OVL] or 0) == 0, 'no overload at 59 damage')
    hero.damage = 60; w.Events.UnitDamageChanged.Call(0, hero.id)
    check(hero.abil[OVL] == 1, 'overload at 60 damage')
    hero.damage = 30; w.Events.UnitDamageChanged.Call(0, hero.id)
    check(hero.abil[OVL] == 0, 'overload off again when healed')
    w.players[0].props.TSOD_SOLDRIN_FORM = 1; hero.damage = 70; w.Events.UnitDamageChanged.Call(0, hero.id)
    check(hero.abil[OVL] == 0, 'no overload in form 1')
end

-- 5. Skill 1: Wind's Blessing
do
    local w, S, hero = Fresh()
    local archer = w.addUnit(0, 'UNIT_ARCHER', 5, 6); archer.damage = 40
    local warrior = w.addUnit(0, 'UNIT_WARRIOR', 6, 5); warrior.damage = 40
    local far = w.addUnit(0, 'UNIT_ARCHER', 9, 9); far.damage = 40
    archer.moves = 0
    local ok = w.GameEvents.TSOD_SILVER_SOLDRIN_CAST_SKILL.Call(0, hero.id)
    check(ok == true and ch(w) == 5, 'wind costs one charge')
    check(archer.damage == 20 and archer.moves >= 2, 'the adjacent archer is healed and refreshed')
    check(warrior.damage == 40 and far.damage == 40, 'melee and distant units are left alone')
    check(hero.moves == 0, 'wind uses all movement')
    local lone = w.addUnit(0, 'UNIT_WARRIOR', 20, 20); lone.damage = 10
    hero.x, hero.y = 20, 21; archer.x = 0; hero.moves = 2
    local bOk, sWhy = S.Cast(0, hero.id)
    check(bOk == false and sWhy == 'NO_TARGET' and ch(w) == 5, 'no ranged unit next to it: refused and no charge')
    w.players[0].props.TSOD_SOLDRIN_CHARGES = 0
    local b2, s2 = S.Cast(0, hero.id)
    check(b2 == false and s2 == 'NO_CHARGES', 'no charges: refused')
end

-- 6. Skill 2: Tavern Gossip
do
    local w, S, hero = Fresh()
    w.players[0].props.TSOD_SOLDRIN_FORM = 2
    local bOk, sWhy = S.Cast(0, hero.id)
    check(bOk == false and sWhy == 'NO_CITY' and ch(w) == 6, 'no foreign city near: refused and no charge')
    local city = w.addCity(1, 6, 6)
    check(S.Cast(0, hero.id) == true and ch(w) == 5, 'gossip in a major civilization city')
    check(w.players[0].gold == 80 * (w.era + 1) and w.players[0].favor == 15, 'gold by era and 15 favor')
    check(w.boosts.t0 == true, 'one boost triggered')
    hero.moves = 2
    local b2, s2 = S.Cast(0, hero.id)
    check(b2 == false and s2 == 'GOSSIPED' and ch(w) == 5, 'the same city cannot be gossiped twice')
    local cs = w.addCity(2, 3, 5)
    hero.x, hero.y = 3, 4; city.x = 50; hero.moves = 2
    check(S.Cast(0, hero.id) == true and w.tokens[1] ~= nil and w.tokens[1][2] == 2 and ch(w) == 4, 'a city-state city gives +1 envoy')
    check(cs.props.TSOD_SOLDRINA_GOSSIP_0 == 1, 'the city-state city is marked')
end

-- 7. Skill 3: Winter Wind and its expiry
do
    local w, S, hero = Fresh()
    w.players[0].props.TSOD_SOLDRIN_FORM = 3
    w.war['0-1'] = true
    local foe = w.addUnit(1, 'UNIT_WARRIOR', 5, 6); foe.moves = 2
    local weak = w.addUnit(1, 'UNIT_WARRIOR', 6, 5); weak.damage = 75
    local civ = w.addUnit(1, 'UNIT_BUILDER', 4, 5)
    local friend = w.addUnit(2, 'UNIT_WARRIOR', 4, 4)
    check(S.Cast(0, hero.id) == true and ch(w) == 5, 'daze costs one charge')
    check(foe.damage == 30 and foe.moves == 0 and foe.abil['ABILITY_TSOD_SOLDRIN_DAZED'] == 1, 'an adjacent enemy: 30 damage, no movement, dazed')
    check(weak.dead == true, 'a wounded enemy dies of the 30 damage')
    check(civ.damage == 0 and friend.damage == 0, 'a civilian and a non-enemy are untouched')
    w.turn = 11; w.GameEvents.PlayerTurnStarted.Call(1)
    check(foe.abil['ABILITY_TSOD_SOLDRIN_DAZED'] == 1, 'still dazed on the next turn')
    w.turn = 12; w.GameEvents.PlayerTurnStarted.Call(1)
    check(foe.abil['ABILITY_TSOD_SOLDRIN_DAZED'] == 0 and foe.props.TSOD_SOLDRIN_DAZED_UNTIL == nil, 'the daze is cleared after that')
    foe.x, foe.y = 30, 30
    hero.moves = 2
    local b2, s2 = S.Cast(0, hero.id)
    check(b2 == false and s2 == 'NO_TARGET' and ch(w) == 5, 'no enemy adjacent: refused and no charge')
end

-- 8. AI step: close in as the monk with an enemy two tiles away, gossip in peace
do
    local w, S, hero = Fresh()
    w.players[0].IsHuman = function() return false end
    w.war['0-1'] = true
    w.addUnit(1, 'UNIT_WARRIOR', 5, 7)
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(rec(w, 'FORM') == 3 and not hero.dead, 'AI near an enemy takes form 3 (the hero rests, not killed)')
    local w2, S2, hero2 = Fresh()
    w2.players[0].IsHuman = function() return false end
    w2.addCity(1, 5, 6)
    w2.GameEvents.PlayerTurnStarted.Call(0)
    check(rec(w2, 'FORM') == 2 and ch(w2) == 6, 'AI in peace takes form 2; the switch uses its movement')
    rest(w2)
    w2.GameEvents.PlayerTurnStarted.Call(0)
    check(ch(w2) == 5, 'and gossips on a turn with movement')
end

-- 9. Who may summon him (#47): Silver and Cecil discover him and hold one patron resource until anyone claims him
do
    local w = NewWorld()
    Load(w, 'src/Compat/TsoDSE_Compat_Heroes.lua')
    local S = w.exposed.TsoDSE_Soldrin
    local function pact(i) return w.players[i].res[1] or 0 end
    w.Events.LoadScreenClose.Call()
    check(pact(0) == 1 and w.discovered[0] == 1, 'Silver: discovered and one patron resource at the game start')
    w.players[0].res[1] = 0
    w.Events.CityAddedToMap.Call(0, 1, 5, 5)
    check(pact(0) == 1, 'a new city tops the patron resource up')
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(pact(0) == 1, 'and so does a turn start')
    w.GameEvents.PlayerTurnStarted.Call(1)
    check(pact(1) == 0 and w.discovered[1] == nil and not S.IsPatronCiv(1), 'Rome: no patron resource, not discovered by the mod')
    w.civ[1] = 'CIVILIZATION_TSOD_CECIL_EMPIRE'
    w.GameEvents.PlayerTurnStarted.Call(1)
    check(pact(1) == 1 and w.discovered[1] == 1, 'Cecil: discovered and one patron resource')
    w.GameEvents.PlayerTurnStarted.Call(0); w.GameEvents.PlayerTurnStarted.Call(0)
    check(pact(0) == 1, 'repeated turns (and a reload) keep exactly one')
    w.players[0].res[1] = 0
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(pact(0) == 1, 'a lost resource is topped up to one')
    w.civ[2] = nil
    check(not S.IsPatronCiv(2) and S.GrantPatron(2) == false, 'a slot with no configuration is not eligible')
    local hero = w.addUnit(1, 'UNIT_TSOD_SILVER_HERO_SOLDRIN', 5, 5)
    w.Events.UnitAddedToMap.Call(1, hero.id)
    check(pact(0) == 0 and pact(1) == 0 and w.gameProps.TSOD_SOLDRIN_CLAIMED == 1, 'Cecil claims: both patron resources gone')
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(pact(0) == 0, 'after the claim Silver gets none back')
    local again = w.addUnit(1, 'UNIT_TSOD_SILVER_HERO_SOLDRIN', 6, 6)
    w.players[1].props.TSOD_SOLDRIN_HERO = nil
    w.Events.UnitAddedToMap.Call(1, again.id)
    check(w.gameProps.TSOD_SOLDRIN_CLAIMED == 1 and pact(0) == 0, 'a faith recall keeps the claim and grants nothing')
end

io.write(string.format('soldrin hero tests: %d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
