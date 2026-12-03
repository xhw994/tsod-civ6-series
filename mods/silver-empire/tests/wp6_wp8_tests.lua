-- Stub tests for the WP6 / WP8 Gameplay scripts (StarTemple, SereneGarden). Run from the mod root: luajit tests/wp6_wp8_tests.lua
-- The stubs follow the engine facts the scripts rely on (unset properties return no value, removal events arrive after the call that removed the unit).
-- They do not prove that the project unlocks, that the carriers' modifiers act, or that the combat events reach Gameplay; those need the game.

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local W = {}   -- the stub world

-- ------------------------------------------------------------------ database
local function MakeInfoTable(rows, key)
    local t = {}
    for i, row in ipairs(rows) do row.Index = i - 1; if key then t[row[key]] = row end; t[row.Index] = row end
    return setmetatable(t, { __call = function()
        local i = 0
        return function() i = i + 1; return rows[i] end
    end })
end

local function BuildGameInfo()
    return {
        Units = MakeInfoTable({ { UnitType = 'UNIT_WARRIOR' }, { UnitType = 'UNIT_TSOD_SILVER_STAR_TEMPLE' } }, 'UnitType'),
        Projects = MakeInfoTable({ { ProjectType = 'PROJECT_OTHER' }, { ProjectType = 'PROJECT_TSOD_SILVER_REFIT_TEMPLE' }, { ProjectType = 'PROJECT_TSOD_SILVER_SETTLE_GARDEN' } }, 'ProjectType'),
        Technologies = MakeInfoTable({ { TechnologyType = 'TECH_POTTERY' }, { TechnologyType = 'TECH_MACHINERY' }, { TechnologyType = 'TECH_BALLISTICS' }, { TechnologyType = 'TECH_ADVANCED_BALLISTICS' },
            { TechnologyType = 'TECH_MINING' }, { TechnologyType = 'TECH_WRITING' }, { TechnologyType = 'TECH_ASTROLOGY' } }, 'TechnologyType'),
        GameSpeeds = MakeInfoTable({ { GameSpeedType = 'GAMESPEED_STANDARD', CostMultiplier = 100 }, { GameSpeedType = 'GAMESPEED_ONLINE', CostMultiplier = 50 } }, 'GameSpeedType'),
        Buildings = MakeInfoTable({ { BuildingType = 'BUILDING_PALACE' }, { BuildingType = 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5' }, { BuildingType = 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10' }, { BuildingType = 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15' },
            { BuildingType = 'BUILDING_TSOD_SILVER_SERENE_GARDEN' }, { BuildingType = 'BUILDING_TSOD_SILVER_GARDEN_RIGHT' },
            { BuildingType = 'BUILDING_TSOD_SILVER_GARDEN_LEGACY' } }, 'BuildingType'),
        CivilizationTraits = MakeInfoTable({ { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' } }),
    }
end

-- ------------------------------------------------------------------ map (odd-r offset hex grid)
local MAP_W, MAP_H = 12, 12
local function ToCube(x, y) return x - (y - (y % 2)) / 2, y end
local function HexDistance(x1, y1, x2, y2)
    local q1, r1 = ToCube(x1, y1)
    local q2, r2 = ToCube(x2, y2)
    local dq, dr = q1 - q2, r1 - r2
    return math.max(math.abs(dq), math.abs(dr), math.abs(dq + dr))
end

local function NewPlot(x, y)
    local p = { x = x, y = y, owner = -1, water = false, mountain = false, units = {} }
    function p:GetX() return self.x end
    function p:GetY() return self.y end
    function p:GetOwner() return self.owner end
    function p:IsWater() return self.water end
    function p:IsMountain() return self.mountain end
    function p:IsImpassable() return self.mountain end
    function p:GetUnitCount() return #self.units end
    return p
end

-- ------------------------------------------------------------------ players, cities, units
local function NewCity(world, owner, id, x, y)
    local city = { id = id, x = x, y = y, owner = owner, buildings = {}, created = {} }
    function city:GetID() return self.id end
    function city:GetX() return self.x end
    function city:GetY() return self.y end
    function city:GetOwner() return self.owner end
    function city:GetBuildings()
        local c = self
        return {
            HasBuilding = function(_, i) return c.buildings[i] == true end,
            RemoveBuilding = function(_, i) c.buildings[i] = nil end,
        }
    end
    function city:GetBuildQueue()
        local c = self
        return { CreateBuilding = function(_, i) c.buildings[i] = true; table.insert(c.created, i) end }
    end
    return city
end

local function NewPlayer(world, id, civ, human)
    local p = { id = id, civ = civ, human = human, props = {}, cities = {}, units = {}, techs = {}, attached = {}, nextUnit = 100 + id * 100, capital = nil }
    function p:IsMajor() return true end
    function p:GetID() return self.id end
    function p:IsHuman() return self.human end
    function p:GetProperty(k) return self.props[k] end
    function p:SetProperty(k, v) self.props[k] = v end
    function p:AttachModifierByID(m) table.insert(self.attached, m) end
    function p:GetTechs()
        local me = self
        me.boosted = me.boosted or {}
        return {
            HasTech = function(_, i) return me.techs[i] == true end,
            HasBoostBeenTriggered = function(_, i) return me.boosted[i] == true end,
            TriggerBoost = function(_, i) me.boosted[i] = true; me.boostLog = me.boostLog or {}; table.insert(me.boostLog, i) end,
        }
    end
    function p:GetCities()
        local me = self
        return {
            GetCapitalCity = function() return me.capital end,
            Members = function() return ipairs(me.cities) end,
            FindID = function(_, cid)
                for _, c in ipairs(me.cities) do if c.id == cid then return c end end
                return nil
            end,
        }
    end
    function p:GetUnits()
        local me = self
        return {
            Members = function() return ipairs(me.units) end,
            FindID = function(_, uid)
                for _, u in ipairs(me.units) do if u.id == uid then return u end end
                return nil
            end,
        }
    end
    return p
end

local function AddUnit(world, owner, typeName, x, y)
    local p = world.players[owner]
    local u = { id = p.nextUnit, owner = owner, x = x, y = y, typeIndex = world.GameInfo.Units[typeName].Index }
    p.nextUnit = p.nextUnit + 1
    function u:GetID() return self.id end
    function u:GetType() return self.typeIndex end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
    table.insert(p.units, u)
    table.insert(world.plots[y * MAP_W + x].units, u)
    return u
end

local function DropUnit(world, unit)
    local p = world.players[unit.owner]
    for i, u in ipairs(p.units) do if u == unit then table.remove(p.units, i); break end end
    local plot = world.plots[unit.y * MAP_W + unit.x]
    for i, u in ipairs(plot.units) do if u == unit then table.remove(plot.units, i); break end end
end

-- ------------------------------------------------------------------ events
local function NewEventTable(log)
    local handlers = {}
    return setmetatable({}, { __index = function(t, name)
        local entry = {
            Add = function(fn) handlers[name] = handlers[name] or {}; table.insert(handlers[name], fn) end,
            Call = function(...) for _, fn in ipairs(handlers[name] or {}) do fn(...) end end,
        }
        rawset(t, name, entry)
        return entry
    end }), handlers
end

-- ------------------------------------------------------------------ world and script loading
local function ReadFile(path)
    local f = assert(io.open(path, 'rb'))
    local s = f:read('*a')
    f:close()
    return s
end

local function LoadScript(path, env, patch)
    local src = ReadFile(path)
    if patch then src = patch(src) end
    local chunk = assert(loadstring(src, '@' .. path))
    setfenv(chunk, env)
    chunk()
end

local function MakeEnv(world)
    local env = { print = function(...) if world.verbose then print(...) end end }
    env.pairs, env.ipairs, env.pcall, env.tostring, env.tonumber, env.type, env.math, env.string, env.table, env.setmetatable, env.next =
        pairs, ipairs, pcall, tostring, tonumber, type, math, string, table, setmetatable, next
    env.GameInfo = world.GameInfo
    env.Players = world.players
    env.PlayerManager = { GetAlive = function() local t = {} for i = 0, 2 do table.insert(t, world.players[i]) end return t end }
    env.PlayerConfigurations = world.configs
    env.Events = world.Events
    env.GameEvents = world.GameEvents
    env.ExposedMembers = world.exposed
    env.UnitManager = world.UnitManager
    env.Map = world.Map
    env.Game = world.Game
    env.GameConfiguration = world.GameConfiguration
    env.Locale = { Lookup = function(k) return k end }
    env.NotificationTypes = { USER_DEFINED_6 = 6, USER_DEFINED_7 = 7 }
    env.NotificationManager = { SendNotification = function(p, t, m, s, x, y) table.insert(world.notes, { player = p, slot = t, message = m }) end }
    env.UnitCommandTypes = { DELETE = 'DELETE', MOVE_TO = 'MOVE_TO' }
    env._G = env
    return env
end

-- opts.keep: reuse the world, i.e. a load (new script environments, same saved state)
local function NewWorld(prev, opts)
    local world = prev or {}
    opts = opts or {}
    if not prev then
        world.GameInfo = BuildGameInfo()
        world.turn = 10
        world.notes = {}
        world.plots = {}
        for y = 0, MAP_H - 1 do for x = 0, MAP_W - 1 do world.plots[y * MAP_W + x] = NewPlot(x, y) end end
        world.players = {}
        world.configs = {}
        local function Add(id, civ, human)
            world.players[id] = NewPlayer(world, id, civ, human)
            world.configs[id] = { GetCivilizationTypeName = function() return civ end, GetLeaderTypeName = function() return 'LEADER_X' end }
        end
        Add(0, 'CIVILIZATION_TSOD_SILVER_EMPIRE', true)
        Add(1, 'CIVILIZATION_OTHER', false)
        Add(2, 'CIVILIZATION_TSOD_SILVER_EMPIRE', false)
        -- Player 0: capital (id 1) at (4,4), second city (id 2) at (9,9); player 2: one city at (9,2)
        local c1 = NewCity(world, 0, 1, 4, 4); local c2 = NewCity(world, 0, 2, 9, 9)
        world.players[0].cities = { c1, c2 }; world.players[0].capital = c1
        local c3 = NewCity(world, 2, 5, 9, 2)
        world.players[2].cities = { c3 }; world.players[2].capital = c3
        local c4 = NewCity(world, 1, 7, 1, 8)
        world.players[1].cities = { c4 }; world.players[1].capital = c4
    end
    world.Game = { GetCurrentGameTurn = function() return world.turn end, GetRandNum = function(n) world.rand = ((world.rand or 0) + 1) % n; return world.rand end }
    world.GameConfiguration = { GetGameSpeedType = function() return world.speed or 0 end }
    world.Events, world.eventHandlers = NewEventTable()
    world.GameEvents = NewEventTable()
    world.exposed = {}
    world.verbose = opts.verbose
    world.Map = {
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, r)
            local nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx >= MAP_W or ny >= MAP_H then return nil end
            if HexDistance(x, y, nx, ny) > r then return nil end
            return world.plots[ny * MAP_W + nx]
        end,
        GetPlotDistance = function(x1, y1, x2, y2) return HexDistance(x1, y1, x2, y2) end,
    }
    world.UnitManager = {
        InitUnit = function(owner, typeName, x, y)
            if world.initFails then return end
            AddUnit(world, owner, typeName, x, y)
        end,
        Kill = function(unit) DropUnit(world, unit) end,
    }
    local env = MakeEnv(world)
    world.env = env
    LoadScript('src/Scripts/TsoDSE_SereneGarden.lua', env)
    LoadScript('src/Scripts/TsoDSE_StarTemple.lua', env, opts.patchTemple)
    return world
end

local TEMPLE_TYPE = 'UNIT_TSOD_SILVER_STAR_TEMPLE'
local function BuildingIndex(w, name) return w.GameInfo.Buildings[name].Index end
local function ProjectIndex(w, name) return w.GameInfo.Projects[name].Index end
local function Count(w, pid, name)
    local n, idx = 0, BuildingIndex(w, name)
    for _, c in ipairs(w.players[pid].cities) do if c.buildings[idx] then n = n + 1 end end
    return n
end
local function Temples(w, pid)
    local n = 0
    for _, u in ipairs(w.players[pid].units) do if u.typeIndex == w.GameInfo.Units[TEMPLE_TYPE].Index then n = n + 1 end end
    return n
end
local function State(w, pid) return w.exposed.TsoDSE_StarTemple.GetState(pid) end
local function CompleteRefit(w, pid, cityID, cancelled)
    local c = w.players[pid]:GetCities():FindID(cityID)
    w.Events.CityProjectCompleted.Call(pid, cityID, ProjectIndex(w, 'PROJECT_TSOD_SILVER_REFIT_TEMPLE'), -1, c.x, c.y, cancelled or false)
end
local function CompleteGarden(w, pid, cityID, cancelled)
    local c = w.players[pid]:GetCities():FindID(cityID)
    w.Events.CityProjectCompleted.Call(pid, cityID, ProjectIndex(w, 'PROJECT_TSOD_SILVER_SETTLE_GARDEN'), -1, c.x, c.y, cancelled or false)
end
local function TurnStart(w, pid)
    w.GameEvents.PlayerTurnStarted.Call(pid)
end
local function TheTemple(w, pid)
    for _, u in ipairs(w.players[pid].units) do if u.typeIndex == w.GameInfo.Units[TEMPLE_TYPE].Index then return u end end
end
-- The engine removes the unit first and delivers the event after the removing call returned.
local function RemoveTemple(w, pid)
    local u = TheTemple(w, pid)
    DropUnit(w, u)
    w.Events.UnitRemovedFromMap.Call(pid, u.id)
    return u
end
local function LandTemple(w)
    TurnStart(w, 0)
    w.players[0].techs[w.GameInfo.Technologies['TECH_MACHINERY'].Index] = true
    TurnStart(w, 0)
    CompleteRefit(w, 0, 1)
end

-- ------------------------------------------------------------------ tests
local function TestInitAndContract()
    local w = NewWorld()
    local t = w.exposed.TsoDSE_StarTemple
    check(t ~= nil and t.GetState and t.IsAliveTemple and t.OnTempleTerminated and t.MarkGardenSettled, 'StarTemple exposes the agreed contract')
    check(w.exposed.TsoDSE_SereneGarden ~= nil and w.exposed.TsoDSE_SereneGarden.Sync ~= nil, 'SereneGarden exposes Sync')
    check(State(w, 0) == 'LOCKED', 'a new Silver player starts LOCKED')
    check(t.IsAliveTemple(0, 1) == false and t.IsAliveTemple(1, 1) == false, 'IsAliveTemple is false without a temple')
    check(t.OnTempleTerminated(0, 'CRASH') == false and State(w, 0) == 'LOCKED', 'a crash report without a living temple changes nothing')
    check(t.MarkGardenSettled(0) == false, 'GARDEN_SETTLED cannot be reached from LOCKED')
end

local function TestUnlockAndLanding()
    local w = NewWorld()
    TurnStart(w, 0)
    check(State(w, 0) == 'LOCKED', 'no Machinery, still LOCKED')
    w.players[0].techs[w.GameInfo.Technologies['TECH_MACHINERY'].Index] = true
    TurnStart(w, 0)
    check(State(w, 0) == 'AVAILABLE', 'Machinery known: AVAILABLE at the next turn start')
    check(w.exposed.TsoDSE_StarTemple.IsAliveTemple(0, 100) == false, 'AVAILABLE is not alive')
    CompleteRefit(w, 0, 2)
    local u = TheTemple(w, 0)
    check(u ~= nil and Temples(w, 0) == 1, 'completing the Refit lands exactly one temple')
    check(u.x == 9 and u.y == 9, 'the temple lands on the completing city when its tile is free')
    check(State(w, 0) == 'ALIVE', 'state is ALIVE after landing')
    check(w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_UNIT_ID') == u.id and w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_GENERATION') == 1, 'unit id and generation are saved')
    check(w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_PENDING') == nil, 'the pending right is spent')
    check(w.exposed.TsoDSE_StarTemple.IsAliveTemple(0, u.id) == true, 'IsAliveTemple is true for the unit')
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 1 and w.players[0].capital.buildings[BuildingIndex(w, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5')], 'the faith carrier is created once, in the capital')
    check(#w.notes == 1 and w.notes[1].message == 'LOC_TSOD_SILVER_TEMPLE_READY_MESSAGE' and w.notes[1].slot == 7, 'one ready notification on slot 7 for the human')
    -- repeats
    CompleteRefit(w, 0, 1)
    CompleteRefit(w, 0, 2, true)
    TurnStart(w, 0); TurnStart(w, 0); w.Events.PlayerTurnActivated.Call(0, false)
    check(Temples(w, 0) == 1 and w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_GENERATION') == 1, 'a second completion, a cancelled one and repeated turn events add no temple')
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 1, 'repeated sync keeps one carrier')
    -- another civ and a Silver AI
    w.Events.CityProjectCompleted.Call(1, 7, ProjectIndex(w, 'PROJECT_TSOD_SILVER_REFIT_TEMPLE'), -1, 1, 8, false)
    check(Temples(w, 1) == 0 and State(w, 1) == 'LOCKED', 'a non-Silver player gets nothing')
end

local function TestNoRoomAndInterrupted()
    local w = NewWorld()
    -- fill the city tile and both rings with units, water, mountains and a foreign border; one free tile far enough out stays free at range 2
    w.players[0].techs[w.GameInfo.Technologies['TECH_MACHINERY'].Index] = true
    TurnStart(w, 0)
    for y = 0, MAP_H - 1 do for x = 0, MAP_W - 1 do
        if HexDistance(9, 9, x, y) <= 2 then
            local k = (x + y) % 4
            if k == 0 then AddUnit(w, 1, 'UNIT_WARRIOR', x, y)
            elseif k == 1 then w.plots[y * MAP_W + x].water = true
            elseif k == 2 then w.plots[y * MAP_W + x].mountain = true
            else w.plots[y * MAP_W + x].owner = 1 end
        end
    end end
    CompleteRefit(w, 0, 2)
    check(Temples(w, 0) == 0 and State(w, 0) == 'AVAILABLE', 'no free tile: no temple, still AVAILABLE')
    check(w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_PENDING') == 2, 'the landing right is saved with the city id')
    check(w.notes[#w.notes].message == 'LOC_TSOD_SILVER_TEMPLE_WAITING_MESSAGE', 'the human is told the landing waits')
    local before = #w.notes
    TurnStart(w, 0)
    check(Temples(w, 0) == 0 and #w.notes == before, 'a retry without room stays quiet')
    CompleteRefit(w, 0, 1)
    check(Temples(w, 0) == 0, 'a second completion while pending is ignored')
    -- a load in between keeps the right
    w = NewWorld(w)
    TurnStart(w, 0)
    check(Temples(w, 0) == 0 and w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_PENDING') == 2, 'a load keeps the pending right')
    -- clear one tile on ring 2
    local freed = false
    for y = 0, MAP_H - 1 do for x = 0, MAP_W - 1 do
        if not freed and HexDistance(9, 9, x, y) == 2 then
            local p = w.plots[y * MAP_W + x]
            p.water, p.mountain, p.owner = false, false, -1
            for i = #p.units, 1, -1 do DropUnit(w, p.units[i]) end
            freed = true
        end
    end end
    TurnStart(w, 0)
    check(Temples(w, 0) == 1 and State(w, 0) == 'ALIVE', 'the next turn start lands the temple once a tile is free')
    TurnStart(w, 0)
    check(Temples(w, 0) == 1, 'and only once')

    -- interrupted landing: the unit exists but the state was not written
    local w2 = NewWorld()
    w2.players[0].techs[w2.GameInfo.Technologies['TECH_MACHINERY'].Index] = true
    TurnStart(w2, 0)
    w2.players[0]:SetProperty('TSOD_SILVER_TEMPLE_PENDING', 1)
    AddUnit(w2, 0, TEMPLE_TYPE, 5, 5)
    TurnStart(w2, 0)
    check(Temples(w2, 0) == 1 and State(w2, 0) == 'ALIVE' and w2.players[0]:GetProperty('TSOD_SILVER_TEMPLE_UNIT_ID') == TheTemple(w2, 0).id, 'an interrupted landing adopts the existing unit instead of making a second')

    -- InitUnit that produces nothing keeps the right
    local w3 = NewWorld()
    w3.initFails = true
    w3.players[0].techs[w3.GameInfo.Technologies['TECH_MACHINERY'].Index] = true
    TurnStart(w3, 0)
    CompleteRefit(w3, 0, 1)
    check(State(w3, 0) == 'AVAILABLE' and w3.players[0]:GetProperty('TSOD_SILVER_TEMPLE_PENDING') == 1, 'a failed InitUnit keeps the pending right')
end

local function TestLandingOrder()
    local w = NewWorld()
    w.players[0].techs[w.GameInfo.Technologies['TECH_MACHINERY'].Index] = true
    TurnStart(w, 0)
    AddUnit(w, 1, 'UNIT_WARRIOR', 4, 4)    -- the capital tile is taken
    CompleteRefit(w, 0, 1)
    local u = TheTemple(w, 0)
    check(u ~= nil and HexDistance(4, 4, u.x, u.y) == 1, 'a taken city tile moves the landing to the first ring')
end

local function TestDeaths()
    -- combat death, receipt first
    local w = NewWorld(); LandTemple(w)
    local u = TheTemple(w, 0)
    w.Events.UnitKilledInCombat.Call(0, u.id, 1, 55)
    RemoveTemple(w, 0)
    check(State(w, 0) == 'TERMINATED', 'combat death (receipt, then removal) terminates')
    check(w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 2, 'reason code DEATH is saved')
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 0, 'the faith carrier goes with the temple')
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 1 and #w.players[0].attached == 1, 'the garden project is opened by both routes')
    check(w.exposed.TsoDSE_StarTemple.IsAliveTemple(0, u.id) == false, 'no longer alive')
    TurnStart(w, 0); TurnStart(w, 0)
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 1 and #w.players[0].attached == 1, 'repeated turns keep one RIGHT carrier and attach once per session')

    -- removal first, receipt after
    local w2 = NewWorld(); LandTemple(w2)
    local u2 = TheTemple(w2, 0)
    RemoveTemple(w2, 0)
    check(State(w2, 0) == 'ALIVE' and w2.players[0]:GetProperty('TSOD_SILVER_TEMPLE_REMOVED_TURN') ~= nil, 'a removal without a receipt waits')
    w2.Events.UnitKilledInCombat.Call(0, u2.id, 1, 55)
    check(State(w2, 0) == 'TERMINATED', 'the combat receipt arriving later terminates')

    -- disband: the engine reports nothing, so a removal with no battle behind it is a disband: no termination, no garden, carrier gone
    local w3 = NewWorld(); LandTemple(w3)
    RemoveTemple(w3, 0)
    TurnStart(w3, 0); TurnStart(w3, 0)
    check(State(w3, 0) == 'ALIVE' and w3.players[0]:GetProperty('TSOD_SILVER_TEMPLE_UNIT_ID') == nil, 'disbanding does not terminate')
    check(Count(w3, 0, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 0 and #w3.players[0].attached == 0, 'disbanding opens no garden project')
    check(Count(w3, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 0, 'disbanding drops the faith carrier')
    CompleteRefit(w3, 0, 1)
    check(Temples(w3, 0) == 0, 'no second temple after a disband')

    check(w3.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 4, 'reason code DISBAND is saved')

    -- a combat event naming the temple, then a removal with no kill receipt: a battle death, found at the next turn start
    for _, side in ipairs({ 'attacker', 'defender' }) do
        local wc = NewWorld(); LandTemple(wc)
        local uc = TheTemple(wc, 0)
        if side == 'attacker' then
            wc.GameEvents.OnCombatOccurred.Call(0, uc.id, 1, 77)
        else
            wc.GameEvents.OnCombatOccurred.Call(1, 77, 0, uc.id)
        end
        RemoveTemple(wc, 0)
        check(State(wc, 0) == 'TERMINATED' and wc.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 2, 'the temple as ' .. side .. ' in a combat and then removed is a battle death')
        check(Count(wc, 0, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 1, 'the battle death opens the garden project (' .. side .. ')')
    end

    -- the combat happened during the enemy turn, the removal is found at the owner's next turn start
    local wn = NewWorld(); LandTemple(wn)
    local un = TheTemple(wn, 0)
    wn.GameEvents.OnCombatOccurred.Call(1, 77, 0, un.id)
    DropUnit(wn, un)
    wn.turn = wn.turn + 1
    TurnStart(wn, 0)
    check(State(wn, 0) == 'TERMINATED' and wn.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 2, 'a combat one turn back still explains the removal')

    -- an old battle does not turn a later disband into a death; the combat marker is saved with the player
    local wo = NewWorld(); LandTemple(wo)
    local uo = TheTemple(wo, 0)
    wo.GameEvents.OnCombatOccurred.Call(0, uo.id, 1, 77)
    wo.turn = wo.turn + 5
    wo = NewWorld(wo)
    RemoveTemple(wo, 0)
    TurnStart(wo, 0)
    check(State(wo, 0) == 'ALIVE' and wo.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 4, 'a battle five turns back does not make a disband a death')

    -- combat events about other units or other players leave the temple alone
    local wm = NewWorld(); LandTemple(wm)
    local um = TheTemple(wm, 0)
    wm.GameEvents.OnCombatOccurred.Call(0, um.id + 50, 1, 77)
    wm.GameEvents.OnCombatOccurred.Call(2, um.id, 1, 77)
    wm.GameEvents.OnCombatOccurred.Call(-1, -1, 0, -1)
    wm.GameEvents.OnCombatOccurred.Call(nil, nil, nil, nil)
    RemoveTemple(wm, 0)
    TurnStart(wm, 0)
    check(State(wm, 0) == 'ALIVE' and wm.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 4, 'combats of other units or players do not explain the removal')

    -- the removal-without-receipt default can be flipped to death
    local w5 = NewWorld(nil, { patchTemple = function(s) return (s:gsub('UNEXPLAINED_AS_DEATH = false', 'UNEXPLAINED_AS_DEATH = true')) end })
    LandTemple(w5)
    RemoveTemple(w5, 0)
    TurnStart(w5, 0)
    check(State(w5, 0) == 'TERMINATED' and w5.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 3, 'with the default flipped an unexplained removal ends as UNKNOWN at the next turn start')

    -- unit lost while the game was not running the events (a load): detected at the turn start
    local w6 = NewWorld(); LandTemple(w6)
    DropUnit(w6, TheTemple(w6, 0))
    w6 = NewWorld(w6)
    TurnStart(w6, 0)
    check(State(w6, 0) == 'ALIVE' and w6.players[0]:GetProperty('TSOD_SILVER_TEMPLE_UNIT_ID') == nil, 'a missing unit with no event is resolved at the turn start after a load (a disband by default)')

    -- a removal that does not remove the unit is ignored
    local w7 = NewWorld(); LandTemple(w7)
    w7.Events.UnitRemovedFromMap.Call(0, TheTemple(w7, 0).id)
    check(State(w7, 0) == 'ALIVE' and Temples(w7, 0) == 1, 'a removal event while the unit still exists is ignored')
end

local function TestCrash()
    local w = NewWorld(); LandTemple(w)
    local u = TheTemple(w, 0)
    -- what TsoDSE_Commands does: marker, delete, tell the temple module, then the removal event is delivered
    w.players[0]:SetProperty('TSOD_SILVER_CRASH_TXN', u.id)
    DropUnit(w, u)
    local ok = w.exposed.TsoDSE_StarTemple.OnTempleTerminated(0, 'CRASH')
    w.Events.UnitRemovedFromMap.Call(0, u.id)
    check(ok == true and State(w, 0) == 'TERMINATED', 'the crash call terminates')
    check(w.players[0]:GetProperty('TSOD_SILVER_TEMPLE_END_REASON') == 1, 'reason code CRASH is saved')
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 0 and Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 1, 'carriers follow at once, no turn needed')
    local notes = #w.notes
    check(w.exposed.TsoDSE_StarTemple.OnTempleTerminated(0, 'CRASH') == false and #w.notes == notes, 'a second crash call does nothing')
    check(w.notes[#w.notes].message == 'LOC_TSOD_SILVER_TEMPLE_CRASHED_MESSAGE', 'the crash notification is the garden-open line')

    -- the removal event inside the crash window is ignored even before the call arrives
    local w2 = NewWorld(); LandTemple(w2)
    local u2 = TheTemple(w2, 0)
    w2.players[0]:SetProperty('TSOD_SILVER_CRASH_TXN', u2.id)
    DropUnit(w2, u2)
    w2.Events.UnitRemovedFromMap.Call(0, u2.id)
    check(State(w2, 0) == 'ALIVE' and w2.players[0]:GetProperty('TSOD_SILVER_TEMPLE_REMOVED_TURN') == nil, 'a removal during the crash window is left to the crash path')
    w2.GameEvents.TSOD_SILVER_TEMPLE_TERMINATED.Call(0, 'CRASH')
    check(State(w2, 0) == 'TERMINATED', 'the GameEvents fallback ends the temple too')
end

local function TestGarden()
    local w = NewWorld(); LandTemple(w)
    local g = w.exposed.TsoDSE_SereneGarden
    CompleteGarden(w, 0, 2)
    check(not g.IsClaimed(0) and Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 0, 'a garden completion before the temple ended gives nothing')
    local u = TheTemple(w, 0)
    w.Events.UnitKilledInCombat.Call(0, u.id, 1, 55)
    RemoveTemple(w, 0)
    check(State(w, 0) == 'TERMINATED' and Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 1, 'terminated: the RIGHT carrier is there')
    -- two cities finish in the same turn
    local notes = #w.notes
    CompleteGarden(w, 0, 2, true)
    check(not g.IsClaimed(0), 'a cancelled completion does not claim')
    CompleteGarden(w, 0, 2)
    CompleteGarden(w, 0, 1)
    check(g.IsClaimed(0) and g.GetClaimCityID(0) == 2, 'the first city holds the claim')
    check(State(w, 0) == 'GARDEN_SETTLED', 'state moves to GARDEN_SETTLED')
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 1 and Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 0, 'LEGACY replaces RIGHT')
    check(w.players[0]:GetCities():FindID(2).buildings[BuildingIndex(w, 'BUILDING_TSOD_SILVER_SERENE_GARDEN')] == true and Count(w, 0, 'BUILDING_TSOD_SILVER_SERENE_GARDEN') == 1, 'one display building, in the claiming city')
    check(#w.notes == notes + 1 and w.notes[#w.notes].message == 'LOC_TSOD_SILVER_GARDEN_SETTLED_MESSAGE', 'one settled notification')
    TurnStart(w, 0); TurnStart(w, 0)
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 1 and Count(w, 0, 'BUILDING_TSOD_SILVER_SERENE_GARDEN') == 1, 'turns change nothing')
    check(w.exposed.TsoDSE_StarTemple.OnTempleTerminated(0, 'CRASH') == false, 'a settled garden cannot be reopened')

    -- the receiving city is captured: the engine removes the unique building, the script puts it back for the new owner
    do
        local wc = NewWorld(w)
        local iDisplay = BuildingIndex(wc, 'BUILDING_TSOD_SILVER_SERENE_GARDEN')
        local city = wc.players[0]:GetCities():FindID(2)
        for i, c in ipairs(wc.players[0].cities) do if c == city then table.remove(wc.players[0].cities, i); break end end
        city.buildings[iDisplay] = nil
        city.owner = 1; city.id = 77
        table.insert(wc.players[1].cities, city)
        wc.Events.CityTransfered.Call(1, 77)
        check(city.buildings[iDisplay] == true, 'a captured garden city keeps its display building')
        TurnStart(wc, 1); TurnStart(wc, 0)
        check(Count(wc, 1, 'BUILDING_TSOD_SILVER_SERENE_GARDEN') == 1 and Count(wc, 0, 'BUILDING_TSOD_SILVER_SERENE_GARDEN') == 0, 'one display building, with the new owner')
        check(Count(wc, 1, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 0, 'the new owner gets no garden bonus')
        for i, c in ipairs(wc.players[1].cities) do if c == city then table.remove(wc.players[1].cities, i); break end end
        city.buildings[iDisplay] = nil
        table.insert(wc.players[0].cities, city); city.owner = 0; city.id = 2
        city.buildings[iDisplay] = true
    end

    -- the receiving city is gone: the legacy stays, nothing is rebuilt elsewhere
    local lost = w.players[0]:GetCities():FindID(2)
    for i, c in ipairs(w.players[0].cities) do if c == lost then table.remove(w.players[0].cities, i); break end end
    w.players[0].capital = w.players[0].cities[1]
    -- the carrier sat in the capital (city 1), which is still ours
    TurnStart(w, 0)
    check(g.IsClaimed(0) and State(w, 0) == 'GARDEN_SETTLED' and Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 1, 'losing the display city keeps the national bonus')
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_SERENE_GARDEN') == 0, 'a lost display building is not replaced')
    -- the carrier's city is lost too: it is rebuilt in the remaining city
    local cap = w.players[0].capital
    local extra = NewCity(w, 0, 9, 7, 7)
    table.insert(w.players[0].cities, extra)
    for i, c in ipairs(w.players[0].cities) do if c == cap then table.remove(w.players[0].cities, i); break end end
    w.players[0].capital = extra
    TurnStart(w, 0)
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 1 and extra.buildings[BuildingIndex(w, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY')], 'losing the carrier city moves the carrier to a city we hold')
end

local function TestGardenGuards()
    -- an unclaimed Silver player that captured a city holding the carriers loses them
    local w = NewWorld()
    local c = w.players[2].cities[1]
    c.buildings[BuildingIndex(w, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY')] = true
    c.buildings[BuildingIndex(w, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT')] = true
    TurnStart(w, 2)
    check(Count(w, 2, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 0 and Count(w, 2, 'BUILDING_TSOD_SILVER_GARDEN_RIGHT') == 0, 'carriers that came with a captured city are removed from an unclaimed player')
    -- a claim interrupted before the display building is made is finished after a load
    local w2 = NewWorld(); LandTemple(w2)
    w2.Events.UnitKilledInCombat.Call(0, TheTemple(w2, 0).id, 1, 55)
    RemoveTemple(w2, 0)
    w2.players[0]:SetProperty('TSOD_SILVER_GARDEN_CLAIMED', 1)
    w2.players[0]:SetProperty('TSOD_SILVER_GARDEN_CITY_ID', 2)
    w2 = NewWorld(w2)
    TurnStart(w2, 0)
    check(Count(w2, 0, 'BUILDING_TSOD_SILVER_SERENE_GARDEN') == 1 and Count(w2, 0, 'BUILDING_TSOD_SILVER_GARDEN_LEGACY') == 1, 'a claim cut off after the lock is completed after a load')
    -- the property fallback: StarTemple not reachable
    local w3 = NewWorld(); LandTemple(w3)
    w3.Events.UnitKilledInCombat.Call(0, TheTemple(w3, 0).id, 1, 55)
    RemoveTemple(w3, 0)
    w3.exposed.TsoDSE_StarTemple = nil
    CompleteGarden(w3, 0, 1)
    check(w3.exposed.TsoDSE_SereneGarden.IsClaimed(0) and w3.players[0]:GetProperty('TSOD_SILVER_TEMPLE_STATE') == 4, 'without ExposedMembers the GameEvents fallback still settles the state')
end

-- A captured city keeps its buildings; the carriers' bonuses follow the owner, so a civ that is not Silver must lose them.
local function TestCapturedByForeigner()
    local names = { 'BUILDING_TSOD_SILVER_GARDEN_LEGACY', 'BUILDING_TSOD_SILVER_GARDEN_RIGHT', 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5' }
    local function Give(w)
        for _, n in ipairs(names) do w.players[1].cities[1].buildings[BuildingIndex(w, n)] = true end
    end
    local function Held(w) return Count(w, 1, names[1]) + Count(w, 1, names[2]) + Count(w, 1, names[3]) end
    local w = NewWorld()
    Give(w)
    w.Events.CityTransfered.Call(1, 7)
    check(Held(w) == 0, 'a captured city loses the Silver carriers as soon as it changes hands')
    Give(w)
    TurnStart(w, 1)
    check(Held(w) == 0, 'a foreign owner that already holds carriers loses them at its turn start')
    local w2 = NewWorld(); LandTemple(w2)
    w2.Events.CityTransfered.Call(0, 1)
    check(Count(w2, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 1, 'a Silver city keeps its carrier')
end

local function TestLoad()
    local w = NewWorld(); LandTemple(w)
    local id = TheTemple(w, 0).id
    w = NewWorld(w)
    check(State(w, 0) == 'ALIVE' and w.exposed.TsoDSE_StarTemple.IsAliveTemple(0, id), 'a load keeps the state and the unit')
    TurnStart(w, 0)
    check(Temples(w, 0) == 1 and Count(w, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 1, 'a load does not rebuild the temple or duplicate the carrier')
    -- a lost carrier is rebuilt, a surplus one removed
    w.players[0].capital.buildings[BuildingIndex(w, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5')] = nil
    TurnStart(w, 0)
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 1, 'a lost carrier is rebuilt at the turn start')
    w.players[0].cities[2].buildings[BuildingIndex(w, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5')] = true
    TurnStart(w, 0)
    check(Count(w, 0, 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 1, 'a surplus carrier is removed')
end

-- Repair stages and the eureka clock: faith carrier 5/10/15%, a random eureka every 20/15/10 turns (scaled by game speed), none after the temple ends, none twice in a turn.
local function TestStagesAndEureka()
    local w = NewWorld(); LandTemple(w)
    local T = w.exposed.TsoDSE_StarTemple
    local P = w.players[0]
    local function Tech(name) return w.GameInfo.Technologies[name].Index end
    local function Carrier(name) return Count(w, 0, name) end
    local stage, interval = T.GetStage(0)
    check(stage == 1 and interval == 20, 'stage 1 and 20 turns after the Refit: ' .. tostring(stage) .. '/' .. tostring(interval))
    check(Carrier('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 1 and Carrier('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10') == 0, 'stage 1 holds the 5% carrier')
    -- the landing counts as the first grant: nothing before 20 turns
    for i = 1, 19 do w.turn = w.turn + 1; TurnStart(w, 0) end
    check(P.boostLog == nil, 'no eureka before 20 turns')
    w.turn = w.turn + 1; TurnStart(w, 0)
    check(P.boostLog ~= nil and #P.boostLog == 1, 'one eureka on turn 20')
    TurnStart(w, 0); w.Events.PlayerTurnActivated.Call(0, false)
    check(#P.boostLog == 1, 'a second activation in the same turn grants nothing')
    check(w.notes[#w.notes].message == 'LOC_TSOD_SILVER_TEMPLE_EUREKA_MESSAGE', 'the grant is announced')
    -- Ballistics: 10% and every 15 turns
    P.techs[Tech('TECH_BALLISTICS')] = true
    w.turn = w.turn + 1; TurnStart(w, 0)
    stage, interval = T.GetStage(0)
    check(stage == 2 and interval == 15, 'stage 2 with Ballistics')
    check(Carrier('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10') == 1 and Carrier('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5') == 0, 'the carrier changes to 10%, one carrier only')
    local n = #P.boostLog
    for i = 1, 13 do w.turn = w.turn + 1; TurnStart(w, 0) end
    check(#P.boostLog == n, 'no eureka before 15 turns at stage 2')
    w.turn = w.turn + 1; TurnStart(w, 0)
    check(#P.boostLog == n + 1, 'eureka after 15 turns at stage 2')
    -- Advanced Ballistics: 15% and every 10 turns
    P.techs[Tech('TECH_ADVANCED_BALLISTICS')] = true
    w.turn = w.turn + 1; TurnStart(w, 0)
    stage, interval = T.GetStage(0)
    check(stage == 3 and interval == 10, 'stage 3 with Advanced Ballistics')
    check(Carrier('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15') == 1 and Carrier('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10') == 0, 'the carrier changes to 15%')
    -- a technology already researched or already boosted is never picked
    local before = {}
    for k in pairs(P.boosted) do before[k] = true end
    P.techs[Tech('TECH_MINING')] = true; P.boosted[Tech('TECH_MINING')] = nil
    for i = 1, 40 do w.turn = w.turn + 1; TurnStart(w, 0) end
    check(P.boosted[Tech('TECH_MINING')] == nil, 'a researched technology gets no eureka')
    local dup = false
    for _, i in ipairs(P.boostLog) do local c = 0 for _, j in ipairs(P.boostLog) do if i == j then c = c + 1 end end if c > 1 then dup = true end end
    check(not dup, 'no technology is boosted twice')
    -- the temple dies: carrier and clock stop
    RemoveTemple(w, 0)
    w.Events.UnitKilledInCombat.Call(0, TheTemple(w, 0) and TheTemple(w, 0).id or 0)
    local m = #P.boostLog
    for i = 1, 30 do w.turn = w.turn + 1; TurnStart(w, 0) end
    check(#P.boostLog == m, 'no eureka without the temple')
    check(Carrier('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15') == 0, 'no carrier without the temple')
    -- game speed scaling: online speed halves the interval
    local w2 = NewWorld(); w2.speed = 1; LandTemple(w2)
    local _, i2 = w2.exposed.TsoDSE_StarTemple.GetStage(0)
    check(i2 == 10, 'online speed: 20 turns become 10 (' .. tostring(i2) .. ')')
end

TestInitAndContract()
TestStagesAndEureka()
TestUnlockAndLanding()
TestNoRoomAndInterrupted()
TestLandingOrder()
TestDeaths()
TestCrash()
TestGarden()
TestGardenGuards()
TestCapturedByForeigner()
TestLoad()

io.write(string.format('%d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
