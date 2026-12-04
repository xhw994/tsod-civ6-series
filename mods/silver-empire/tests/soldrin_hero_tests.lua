-- Stub tests for the Heroes & Legends crossover (#45, Compat/TsoDSE_Compat_Heroes.lua). Run from the mod root: luajit tests/soldrin_hero_tests.lua
-- They prove the form cycle, the cooldown, the save-load rebuild, the three skills with their charge cost and guards, the daze expiry and the AI step.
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
    local w = { handlers = {}, turn = 10, boosts = {}, tokens = {}, floats = {}, killed = {}, war = {}, nextId = 1 }
    w.GameInfo = {
        Units = MakeInfoTable({ { UnitType = 'UNIT_TSOD_SILVER_HERO_SOLDRIN', Combat = 20, RangedCombat = 32, BaseMoves = 3 },
                                { UnitType = 'UNIT_ARCHER', Combat = 15, RangedCombat = 25, BaseMoves = 2 },
                                { UnitType = 'UNIT_WARRIOR', Combat = 20, BaseMoves = 2 },
                                { UnitType = 'UNIT_BUILDER', BaseMoves = 2 } }, 'UnitType'),
        Technologies = MakeInfoTable({ { TechnologyType = 'TECH_MINING' }, { TechnologyType = 'TECH_POTTERY' } }, 'TechnologyType'),
        Civics = MakeInfoTable({ { CivicType = 'CIVIC_CODE_OF_LAWS' } }, 'CivicType'),
    }
    local function NewUnit(owner, typeName, x, y)
        local u = { id = w.nextId, owner = owner, x = x, y = y, props = {}, abil = {}, damage = 0, moves = 0, charges = 6, typeName = typeName }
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
        function u:GetMovesRemaining() return self.moves end
        function u:ChangeMovesRemaining(d) self.moves = self.moves + d end
        function u:GetActionCharges() return self.charges end
        function u:ChangeActionCharges(d) self.charges = self.charges + d end
        function u:GetAbility() local me = self; return {
            GetAbilityCount = function(_, a) return me.abil[a] or 0 end,
            ChangeAbilityCount = function(_, a, d) me.abil[a] = (me.abil[a] or 0) + d end } end
        return u
    end
    w.NewUnit = NewUnit
    local function NewPlayer(id, major, human)
        local p = { id = id, units = {}, cities = {}, gold = 0, favor = 0 }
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
                 AddWorldViewText = function(_, text) table.insert(w.floats, text) end, GetEras = function() return { GetCurrentEra = function() return 2 end } end }
    env.Locale = { Lookup = function(k) return k end }
    env.Map = { GetPlot = function(x, y) return { x = x, y = y } end,
                GetPlotDistance = function(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end }
    env.UnitManager = { Kill = function(u) table.insert(w.killed, u.id); u.dead = true
        local list = w.players[u.owner].units
        for i, o in ipairs(list) do if o == u then table.remove(list, i) break end end end, RestoreMovementToFormation = function(u) u.moves = 2 end }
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
    local hero = w.addUnit(0, 'UNIT_TSOD_SILVER_HERO_SOLDRIN', 5, 5)
    return w, S, hero
end
local F1, F2, F3 = 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN', 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRINA', 'ABILITY_TSOD_SOLDRIN_FORM_DELIN'
local function formsOn(u) return (u.abil[F1] or 0) .. (u.abil[F2] or 0) .. (u.abil[F3] or 0) end

-- 1. Module wiring, default form, exact-one form ability
do
    local w, S, hero = Fresh()
    check(S ~= nil, 'module is exposed')
    check(#(w.handlers['TSOD_SILVER_SOLDRIN_SWITCH_FORM'] or {}) == 1 and #(w.handlers['TSOD_SILVER_SOLDRIN_CAST_SKILL'] or {}) == 1, 'both commands registered')
    check(S.GetForm(hero) == 1, 'default form is 1')
    w.Events.UnitAddedToMap.Call(0, hero.id)
    check(formsOn(hero) == '100' and hero.abil['ABILITY_TSOD_SOLDRIN_WIND_AURA'] == 1, 'a new hero gets form 1 and the aura')
end

-- 2. Form cycle, one switch a turn, no charge spent, float text
do
    local w, S, hero = Fresh()
    w.Events.UnitAddedToMap.Call(0, hero.id)
    check(w.GameEvents.TSOD_SILVER_SOLDRIN_SWITCH_FORM.Call(0, hero.id) == true and S.GetForm(hero) == 2 and formsOn(hero) == '010', 'switch 1 -> 2')
    check(hero.abil['ABILITY_TSOD_SOLDRIN_WIND_AURA'] == 0, 'the aura goes with form 1')
    check(w.GameEvents.TSOD_SILVER_SOLDRIN_SWITCH_FORM.Call(0, hero.id) == false and S.GetForm(hero) == 2, 'a second switch the same turn is refused')
    w.turn = 11
    S.Switch(0, hero.id)
    check(S.GetForm(hero) == 3 and formsOn(hero) == '001', 'switch 2 -> 3 next turn')
    w.turn = 12
    S.Switch(0, hero.id)
    check(S.GetForm(hero) == 1 and formsOn(hero) == '100' and hero.charges == 6, 'switch 3 -> 1, no charge spent')
    check(#w.floats == 3 and w.floats[1] == 'LOC_TSOD_SOLDRIN_FLOAT_2', 'one float text per switch')
    check(select(1, S.Switch(0, 999)) == false, 'an unknown unit is refused')
end

-- 3. Save and load: the form comes back from the property, abilities rebuilt at the turn start
do
    local w, S, hero = Fresh()
    hero.props.TSOD_SOLDRIN_FORM = 3
    hero.abil = {}   -- a loaded game keeps properties; counts are rebuilt by the sync
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(formsOn(hero) == '001', 'form 3 rebuilt after load')
    hero.abil[F1] = 1; hero.abil[F2] = 1   -- a stale extra count
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(formsOn(hero) == '001', 'stale counts are corrected')
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(formsOn(hero) == '001', 'a repeated sync changes nothing')
end

-- 4. Bald Overload follows damage in form 3 only
do
    local w, S, hero = Fresh()
    local OVL = 'ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD'
    hero.props.TSOD_SOLDRIN_FORM = 3
    hero.damage = 59; w.Events.UnitDamageChanged.Call(0, hero.id)
    check((hero.abil[OVL] or 0) == 0, 'no overload at 59 damage')
    hero.damage = 60; w.Events.UnitDamageChanged.Call(0, hero.id)
    check(hero.abil[OVL] == 1, 'overload at 60 damage')
    hero.damage = 30; w.Events.UnitDamageChanged.Call(0, hero.id)
    check(hero.abil[OVL] == 0, 'overload off again when healed')
    hero.props.TSOD_SOLDRIN_FORM = 1; hero.damage = 70; w.Events.UnitDamageChanged.Call(0, hero.id)
    check(hero.abil[OVL] == 0, 'no overload in form 1')
end

-- 5. Skill 1: Wind's Blessing
do
    local w, S, hero = Fresh()
    local archer = w.addUnit(0, 'UNIT_ARCHER', 5, 6); archer.damage = 40
    local warrior = w.addUnit(0, 'UNIT_WARRIOR', 6, 5); warrior.damage = 40
    local far = w.addUnit(0, 'UNIT_ARCHER', 9, 9); far.damage = 40
    local ok = w.GameEvents.TSOD_SILVER_SOLDRIN_CAST_SKILL.Call(0, hero.id)
    check(ok == true and hero.charges == 5, 'wind costs one charge')
    check(archer.damage == 20 and archer.moves >= 2, 'the adjacent archer is healed and refreshed')
    check(warrior.damage == 40 and far.damage == 40, 'melee and distant units are left alone')
    local lone = w.addUnit(0, 'UNIT_WARRIOR', 20, 20); lone.damage = 10
    hero.x, hero.y = 20, 21; archer.x = 0
    local bOk, sWhy = S.Cast(0, hero.id)
    check(bOk == false and sWhy == 'NO_TARGET' and hero.charges == 5, 'no ranged unit next to it: refused and no charge')
    hero.charges = 0
    local b2, s2 = S.Cast(0, hero.id)
    check(b2 == false and s2 == 'NO_CHARGES', 'no charges: refused')
end

-- 6. Skill 2: Tavern Gossip
do
    local w, S, hero = Fresh()
    hero.props.TSOD_SOLDRIN_FORM = 2
    local bOk, sWhy = S.Cast(0, hero.id)
    check(bOk == false and sWhy == 'NO_CITY' and hero.charges == 6, 'no foreign city near: refused and no charge')
    local city = w.addCity(1, 6, 6)
    check(S.Cast(0, hero.id) == true and hero.charges == 5, 'gossip in a major civilization city')
    check(w.players[0].gold == 80 * 3 and w.players[0].favor == 15, 'gold by era and 15 favor')
    check(w.boosts.t0 == true, 'one boost triggered')
    local b2, s2 = S.Cast(0, hero.id)
    check(b2 == false and s2 == 'GOSSIPED' and hero.charges == 5, 'the same city cannot be gossiped twice')
    local cs = w.addCity(2, 3, 5)
    hero.x, hero.y = 3, 4; city.x = 50
    check(S.Cast(0, hero.id) == true and w.tokens[1] ~= nil and w.tokens[1][2] == 2 and hero.charges == 4, 'a city-state city gives +1 envoy')
    check(cs.props.TSOD_SOLDRINA_GOSSIP_0 == 1, 'the city-state city is marked')
end

-- 7. Skill 3: Winter Wind and its expiry
do
    local w, S, hero = Fresh()
    hero.props.TSOD_SOLDRIN_FORM = 3
    w.war['0-1'] = true
    local foe = w.addUnit(1, 'UNIT_WARRIOR', 5, 6); foe.moves = 2
    local weak = w.addUnit(1, 'UNIT_WARRIOR', 6, 5); weak.damage = 75
    local civ = w.addUnit(1, 'UNIT_BUILDER', 4, 5)
    local friend = w.addUnit(2, 'UNIT_WARRIOR', 4, 4)
    check(S.Cast(0, hero.id) == true and hero.charges == 5, 'daze costs one charge')
    check(foe.damage == 30 and foe.moves == 0 and foe.abil['ABILITY_TSOD_SOLDRIN_DAZED'] == 1, 'an adjacent enemy: 30 damage, no movement, dazed')
    check(weak.dead == true, 'a wounded enemy dies of the 30 damage')
    check(civ.damage == 0 and friend.damage == 0, 'a civilian and a non-enemy are untouched')
    w.turn = 11; w.GameEvents.PlayerTurnStarted.Call(1)
    check(foe.abil['ABILITY_TSOD_SOLDRIN_DAZED'] == 1, 'still dazed on the next turn')
    w.turn = 12; w.GameEvents.PlayerTurnStarted.Call(1)
    check(foe.abil['ABILITY_TSOD_SOLDRIN_DAZED'] == 0 and foe.props.TSOD_SOLDRIN_DAZED_UNTIL == nil, 'the daze is cleared after that')
    foe.x, foe.y = 30, 30
    local b2, s2 = S.Cast(0, hero.id)
    check(b2 == false and s2 == 'NO_TARGET' and hero.charges == 5, 'no enemy adjacent: refused and no charge')
end

-- 8. AI step: close in as the monk with an enemy two tiles away, gossip in peace
do
    local w, S, hero = Fresh()
    w.players[0].IsHuman = function() return false end
    w.war['0-1'] = true
    w.addUnit(1, 'UNIT_WARRIOR', 5, 7)
    w.GameEvents.PlayerTurnStarted.Call(0)
    check(S.GetForm(hero) == 3, 'AI near an enemy takes form 3')
    local w2, S2, hero2 = Fresh()
    w2.players[0].IsHuman = function() return false end
    w2.addCity(1, 5, 6)
    w2.GameEvents.PlayerTurnStarted.Call(0)
    check(S2.GetForm(hero2) == 2 and hero2.charges == 5, 'AI in peace takes form 2 and gossips')
end

io.write(string.format('soldrin hero tests: %d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
