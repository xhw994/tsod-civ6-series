-- Stub tests for the v2.0 scripts: Forest Ranger cap (TsoDSE_Ranger) and Sacred Covenant (TsoDSE_Covenant). Run from the mod root: luajit tests/v2_tests.lua
-- They prove the arithmetic and the guards; that the engine honours the resource cost and the visibility level is checked in game (test-log).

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
    local w = { handlers = {}, turn = 5, props = {} }
    w.GameInfo = {
        Units = MakeInfoTable({ { UnitType = 'UNIT_WARRIOR' }, { UnitType = 'UNIT_TSOD_SILVER_RANGER' } }, 'UnitType'),
        Districts = MakeInfoTable({ { DistrictType = 'DISTRICT_CAMPUS' }, { DistrictType = 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE' } }, 'DistrictType'),
        Resources = MakeInfoTable({ { ResourceType = 'RESOURCE_IRON' }, { ResourceType = 'RESOURCE_TSOD_SILVER_RANGER_SLOT' } }, 'ResourceType'),
        Civics = MakeInfoTable({ { CivicType = 'CIVIC_CODE_OF_LAWS' }, { CivicType = 'CIVIC_DIPLOMATIC_SERVICE' } }, 'CivicType'),
        CivilizationTraits = MakeInfoTable({ { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' } }),
        LeaderTraits = MakeInfoTable({ { LeaderType = 'LEADER_TSOD_BELSETIA_MORNINGSTAR', TraitType = 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR' } }),
    }
    local function NewPlayer(id, civ, leader, human)
        local p = { id = id, human = human, props = {}, units = {}, districts = {}, res = {}, civics = {}, vis = {}, attached = {}, setVis = {} }
        function p:IsMajor() return true end
        function p:IsHuman() return self.human end
        function p:GetID() return self.id end
        function p:GetProperty(k) return self.props[k] end
        function p:SetProperty(k, v) self.props[k] = v end
        function p:AttachModifierByID(m) table.insert(self.attached, m) end
        function p:GetUnits() local me = self; return { Members = function() return ipairs(me.units) end,
            FindID = function(_, id) for _, u in ipairs(me.units) do if u.id == id then return u end end end } end
        function p:GetDistricts() local me = self; return { Members = function() return ipairs(me.districts) end } end
        function p:GetResources() local me = self; return {
            GetResourceAmount = function(_, i) return me.res[i] or 0 end,
            ChangeResourceAmount = function(_, i, d) me.res[i] = (me.res[i] or 0) + d end } end
        function p:GetCulture() local me = self; return { HasCivic = function(_, i) return me.civics[i] == true end } end
        function p:GetDiplomacy() local me = self; return {
            GetVisibilityOn = function(_, o) return me.vis[o] or 0 end,
            SetVisibilityOn = function(_, o, v) me.vis[o] = v; table.insert(me.setVis, { o, v }) end } end
        w.configs[id] = { GetCivilizationTypeName = function() return civ end, GetLeaderTypeName = function() return leader end }
        return p
    end
    w.configs = {}
    w.players = { [0] = NewPlayer(0, 'CIVILIZATION_TSOD_SILVER_EMPIRE', 'LEADER_TSOD_BELSETIA_MORNINGSTAR', true),
                  [1] = NewPlayer(1, 'CIVILIZATION_ROME', 'LEADER_TRAJAN', false),
                  [2] = NewPlayer(2, 'CIVILIZATION_EGYPT', 'LEADER_CLEOPATRA', false) }
    local function NewEvents()
        return setmetatable({}, { __index = function(t, name)
            local e = { Add = function(f) w.handlers[name] = w.handlers[name] or {}; table.insert(w.handlers[name], f) end,
                        Call = function(...) for _, f in ipairs(w.handlers[name] or {}) do f(...) end end }
            rawset(t, name, e); return e end })
    end
    w.Events, w.GameEvents = NewEvents(), NewEvents()
    w.exposed = {}
    local env = { print = function() end, pairs = pairs, ipairs = ipairs, pcall = pcall, tostring = tostring, tonumber = tonumber, type = type,
        math = math, string = string, table = table, setmetatable = setmetatable, next = next }
    env.GameInfo, env.Players, env.PlayerConfigurations = w.GameInfo, w.players, w.configs
    env.PlayerManager = { GetAliveMajors = function() return { w.players[0], w.players[1], w.players[2] } end, GetAlive = function() return { w.players[0], w.players[1], w.players[2] } end }
    env.Events, env.GameEvents, env.ExposedMembers = w.Events, w.GameEvents, w.exposed
    env.Game = { GetCurrentGameTurn = function() return w.turn end }
    env.Locale = { Lookup = function(k) return k end }
    env.NotificationTypes = { USER_DEFINED_7 = 7 }
    w.notes = {}
    env.NotificationManager = { SendNotification = function(p, t, m) table.insert(w.notes, m) end }
    env._G = env
    w.env = env
    return w
end

local function Load(w, path)
    local f = assert(io.open(path, 'rb')); local src = f:read('*a'); f:close()
    local chunk = assert(loadstring(src, '@' .. path)); setfenv(chunk, w.env); chunk()
end

local function Grove(p, complete, pillaged)
    local d = { type = 1, complete = complete ~= false, pillaged = pillaged == true }
    function d:GetType() return self.type end
    function d:IsComplete() return self.complete end
    function d:IsPillaged() return self.pillaged end
    table.insert(p.districts, d); return d
end
local function Ranger(p)
    local u = { type = 1, damage = 0, abilities = {}, id = #p.units + 1, owner = p.id }
    function u:GetType() return self.type end
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner end
    function u:GetDamage() return self.damage end
    function u:GetAbility() local me = self; return {
        GetAbilityCount = function(_, n) return me.abilities[n] or 0 end,
        ChangeAbilityCount = function(_, n, d) me.abilities[n] = (me.abilities[n] or 0) + d end } end
    table.insert(p.units, u); return u
end
local function Slots(w) return w.players[0].res[1] or 0 end

-- ------------------------------------------------------------------ Ranger cap
local function TestRanger()
    local w = NewWorld(); Load(w, 'src/Scripts/TsoDSE_Ranger.lua')
    local R, p = w.exposed.TsoDSE_Ranger, w.players[0]
    check(R ~= nil and R.Reconcile ~= nil, 'the Ranger module is exposed')
    R.Reconcile(0); check(Slots(w) == 0, 'no Grove, no place')
    Grove(p); Grove(p); Grove(p)
    R.Reconcile(0); check(Slots(w) == 3, 'three finished Groves give three places')
    Ranger(p)
    R.Reconcile(0); check(Slots(w) == 2, 'a living Ranger takes one place')
    Ranger(p); Ranger(p); Ranger(p)
    R.Reconcile(0); check(Slots(w) == 0, 'more Rangers than Groves leave no place, never a negative one')
    table.remove(p.units)   -- one Ranger dies
    table.remove(p.units)
    check(R.CountRangers(0) == 2 and R.CountGroves(0) == 3, 'counts follow the units and districts')
    R.Reconcile(0); check(Slots(w) == 1, 'a lost Ranger frees its place again')
    p.districts[1].complete = false
    R.Reconcile(0); check(Slots(w) == 0, 'an unfinished Grove gives no place')
    p.districts[1].complete = true; p.districts[2].pillaged = true
    R.Reconcile(0); check(Slots(w) == 0, 'a pillaged Grove gives no place')
    p.districts[2].pillaged = false
    p.districts[1].complete = true; p.districts[2].pillaged = false
    R.Reconcile(0); local before = p.res[1]
    R.Reconcile(0); R.Reconcile(0); check(p.res[1] == before and Slots(w) == 1, 'repeated passes change nothing')
    -- events and a load
    Grove(p)
    w.Events.DistrictAddedToMap.Call(0)
    check(Slots(w) == 2, 'a new Grove is counted at the district event')
    local w2 = NewWorld(); Load(w2, 'src/Scripts/TsoDSE_Ranger.lua')
    Grove(w2.players[0]); w2.players[0].res[1] = 7   -- a stale stockpile after a load
    w2.GameEvents.PlayerTurnStarted.Call(0)
    check(Slots(w2) == 1, 'the turn start rewrites a stale stockpile')
    check(w2.exposed.TsoDSE_Ranger.Reconcile(1) == nil and (w2.players[1].res[1] or 0) == 0, 'another civilization is never touched')
end

local function TestOverload()
    local w = NewWorld(); Load(w, 'src/Scripts/TsoDSE_Ranger.lua')
    local p = w.players[0]
    local u = Ranger(p)
    local B = 'ABILITY_TSOD_SILVER_SILVER_HAIR_BONUS'
    u.damage = 59; w.Events.UnitDamageChanged.Call(0, u.id, 59, 0)
    check((u.abilities[B] or 0) == 0, 'no bonus at 59 damage')
    u.damage = 60; w.Events.UnitDamageChanged.Call(0, u.id, 60, 59)
    check(u.abilities[B] == 1, 'the bonus comes at 60 damage')
    u.damage = 90; w.Events.UnitDamageChanged.Call(0, u.id, 90, 60); w.Events.UnitDamageChanged.Call(0, u.id, 90, 90)
    check(u.abilities[B] == 1, 'a repeated event does not stack it')
    u.damage = 30; w.Events.UnitDamageChanged.Call(0, u.id, 30, 90)
    check(u.abilities[B] == 0, 'healing above 40% takes it back')
    u.damage = 70; w.GameEvents.PlayerTurnStarted.Call(0)
    check(u.abilities[B] == 1, 'the turn start finds a unit that crossed the line without an event')
    local o = Ranger(w.players[1]); o.damage = 80; w.Events.UnitDamageChanged.Call(1, o.id, 80, 0)
    check((o.abilities[B] or 0) == 0, 'another civilization\'s unit never gets it')
    local warrior = { type = 0, damage = 80, id = 99, owner = 0 }
    function warrior:GetType() return self.type end
    function warrior:GetID() return self.id end
    function warrior:GetOwner() return self.owner end
    function warrior:GetDamage() return self.damage end
    function warrior:GetAbility() return { GetAbilityCount = function() return 0 end, ChangeAbilityCount = function() error('must not be called') end } end
    table.insert(p.units, warrior)
    w.Events.UnitDamageChanged.Call(0, 99, 80, 0)
    check(true, 'a non-Ranger of Silver is left alone')
end

-- ------------------------------------------------------------------ Covenant
local function TestCovenant()
    local w = NewWorld(); Load(w, 'src/Scripts/TsoDSE_Covenant.lua')
    local p = w.players[0]
    w.Events.DiplomacyDeclareWar.Call(1, 0)
    check(#p.attached == 1 and p.attached[1] == 'TSOD_SILVER_JUST_WAR_DVP_01', 'a war declared on her pays one point from the pool')
    w.Events.DiplomacyDeclareWar.Call(1, 0)
    check(#p.attached == 1, 'the same war pays once however often the event repeats')
    w.Events.DiplomacyDeclareWar.Call(0, 2)
    check(#p.attached == 2 and p.attached[2] == 'TSOD_SILVER_JUST_WAR_DVP_02', 'a second war pays the next pool entry')
    w.Events.DiplomacyMakePeace.Call(1, 0)
    w.Events.DiplomacyDeclareWar.Call(1, 0)
    check(#p.attached == 3, 'after peace a new war with the same civilization pays again')
    w.Events.DiplomacyDeclareWar.Call(1, 2)
    check(#p.attached == 3, 'a war between two others pays her nothing')
    check(w.players[1].attached[1] == nil, 'the other side gets nothing')
    check(#w.notes == 3, 'one notification per point')
    -- the pool is finite
    for i = 1, 40 do w.Events.DiplomacyMakePeace.Call(2, 0); w.Events.DiplomacyDeclareWar.Call(2, 0) end
    check(#p.attached == 32, 'the pool of 32 points is never exceeded')
end

local function TestVisibility()
    local w = NewWorld(); Load(w, 'src/Scripts/TsoDSE_Covenant.lua')
    local p, C = w.players[0], w.exposed.TsoDSE_Covenant
    local observed = { 1 }
    w.exposed.TsoDSE_Accounting = { GetObserved = function() return observed end, Refresh = function() end }
    p.vis[1] = 1
    C.SyncVisibility(0)
    check(p.vis[1] == 1, 'without Diplomatic Service nothing is added')
    p.civics[w.GameInfo.Civics['CIVIC_DIPLOMATIC_SERVICE'].Index] = true
    C.SyncVisibility(0)
    check(p.vis[1] == 2, 'a watched civilization gets +1 visibility')
    C.SyncVisibility(0)
    check(p.vis[1] == 2 and #p.setVis == 1, 'a level this script set is left alone')
    p.vis[1] = 1   -- the engine recomputes and drops the bonus
    C.SyncVisibility(0)
    check(p.vis[1] == 2, 'a recomputed level gets the bonus again')
    observed = {}
    C.SyncVisibility(0)
    check(p.vis[1] == 1, 'when the watch ends the bonus is taken back')
    p.vis[2] = 3
    C.SyncVisibility(0)
    check(p.vis[2] == 3, 'an unwatched civilization keeps what the engine gave')
end

TestRanger()
TestOverload()
TestCovenant()
TestVisibility()
io.write(string.format('v2: %d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
