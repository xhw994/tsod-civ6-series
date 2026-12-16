-- Stub game environment for the dragon harness dry run. Library: local S = dofile("tests/dragon_harness/dryrun/stub_env.lua"), then
--   S.new(cfg) -> world W (plain data: turn, props, units, war, eras), S.env(W, "gp"|"ui") -> environment for setfenv, S.run(W, file, state) -> printed lines,
--   S.endTurn(W) -> the end-of-turn rules (military expulsion). Command line (the stand-in tuner of the drive scripts):
--   luajit stub_env.lua run <GameCore_Tuner|InGame|MainMenu> <file | -e code> [--timeout N]   (state in $STANDIN_STATE, rows appended to $LUALOG)
-- The stub models only what the probes call; it does not prove any engine behaviour (impl-plan 0.4).
local S = {}

local BASELINES = { "UNIT_WARRIOR", "UNIT_SWORDSMAN", "UNIT_MAN_AT_ARMS", "UNIT_MUSKETMAN", "UNIT_LINE_INFANTRY", "UNIT_INFANTRY", "UNIT_MECHANIZED_INFANTRY" }
local UNIT_ROWS = {
    { UnitType = "UNIT_WARRIOR", Combat = 20, BaseMoves = 2 }, { UnitType = "UNIT_SWORDSMAN", Combat = 35, BaseMoves = 2 },
    { UnitType = "UNIT_MAN_AT_ARMS", Combat = 45, BaseMoves = 2 }, { UnitType = "UNIT_MUSKETMAN", Combat = 55, BaseMoves = 2 },
    { UnitType = "UNIT_LINE_INFANTRY", Combat = 65, BaseMoves = 2 }, { UnitType = "UNIT_INFANTRY", Combat = 75, BaseMoves = 2 },
    { UnitType = "UNIT_MECHANIZED_INFANTRY", Combat = 85, BaseMoves = 3 },
    { UnitType = "UNIT_TSOD_TALRONDE_DRAGON_PROBE_ENVOY", Combat = 0, BaseMoves = 2 },
    { UnitType = "UNIT_TSOD_TALRONDE_DRAGON_PROBE_DRAGON", Combat = 20, BaseMoves = 3 },
}
local PROMO_ROWS = { { UnitPromotionType = "PROMOTION_BATTLECRY" }, { UnitPromotionType = "PROMOTION_TORTOISE" }, { UnitPromotionType = "PROMOTION_COMMANDO" } }
local ERA_ROWS = { "ERA_ANCIENT", "ERA_CLASSICAL", "ERA_MEDIEVAL", "ERA_RENAISSANCE", "ERA_INDUSTRIAL", "ERA_MODERN", "ERA_ATOMIC", "ERA_INFORMATION", "ERA_FUTURE" }
local AB = "ABILITY_TSOD_TALRONDE_DRAGON_PROBE_"
local GRID = 20
local DEFAULT_CFG = { promoByHash = false, envoyNoXp = false, refuseStack = false, expelB = false, expelMilitary = true, f7Skew = 0, cannotAttackWorks = true }

local function byName(rows, key, base)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index = row.Index or (i - 1)
        row.Hash = row.Hash or (base + row.Index)
        t[row[key]], t[row.Index] = row, row
    end
    return setmetatable(t, { __call = function() local i = 0 return function() i = i + 1 return rows[i] end end })
end
local GAMEINFO = { Units = byName(UNIT_ROWS, "UnitType", 5000), UnitPromotions = byName(PROMO_ROWS, "UnitPromotionType", 90000), Eras = byName((function()
    local r = {} for _, n in ipairs(ERA_ROWS) do r[#r + 1] = { EraType = n } end return r end)(), "EraType", 700) }

local function dist(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
local function ownerOf(x, y)
    if x >= 12 then return 1 end
    if x <= 1 and y >= 15 then return 2 end
    return -1
end
local CAPS = { [0] = { 5, 5 }, [1] = { 15, 5 } }

function S.new(cfg)
    local W = { turn = 1, props = {}, units = {}, nextId = 100, met = {}, war = false, eraGame = 0, eraPlayer = { [0] = 0, [1] = 0 }, cfg = {} }
    for k, v in pairs(DEFAULT_CFG) do W.cfg[k] = v end
    for k, v in pairs(cfg or {}) do W.cfg[k] = v end
    return W
end

local function row(u) return GAMEINFO.Units[u.type] end
local function hasAb(u, name) return (u.ab[AB .. name] or 0) > 0 end
local function maxMoves(u)
    local m = row(u).BaseMoves
    if hasAb(u, "STIM") then m = m + 1 end
    if hasAb(u, "FORM_ENVOY") then m = m - 1 end
    return m
end
-- strength: base (GetCombat) and modifier (STRENGTH_MODIFIER), the abilities of the probe SQL
local function strength(u)
    local base = row(u).Combat
    for k = 1, 6 do
        if hasAb(u, "ERA_" .. k) then base = base + GAMEINFO.Units[BASELINES[k + 1]].Combat - GAMEINFO.Units[BASELINES[k]].Combat end
    end
    if hasAb(u, "DELTA_BASE") then base = base + 8 end
    local mod = (hasAb(u, "DELTA_MOD") and 8 or 0) + (hasAb(u, "STIM") and 7 or 0)
    return base, mod
end
local function military(u) return row(u).Combat > 0 end

function S.env(W, state)
    local E = setmetatable({}, { __index = _G })
    local out = {}
    E.__lines = out
    E.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        out[#out + 1] = table.concat(parts, "\t")
    end
    local function liveAt(x, y) local n = 0 for _, u in pairs(W.units) do if u.alive and u.x == x and u.y == y then n = n + 1 end end return n end
    local function plotObj(x, y)
        if x < 0 or y < 0 or x >= GRID or y >= GRID then return nil end
        local p = {}
        function p:GetX() return x end
        function p:GetY() return y end
        function p:GetIndex() return y * GRID + x end
        function p:IsWater() return false end
        function p:IsMountain() return false end
        function p:IsImpassable() return false end
        function p:IsCity() return (x == 5 and y == 5) or (x == 15 and y == 5) end
        function p:GetOwner() return ownerOf(x, y) end
        function p:IsOwned() return ownerOf(x, y) >= 0 end
        function p:GetUnitCount() return liveAt(x, y) end
        return p
    end
    local function atWar(a, b) return W.war and ((a == 0 and b == 1) or (a == 1 and b == 0)) end
    local function stackRefused(u, x, y)
        for _, o in pairs(W.units) do
            if o.alive and o ~= u and o.x == x and o.y == y then
                if o.owner ~= u.owner then return true end
                if W.cfg.refuseStack or military(o) == military(u) then return true end
            end
        end
        return false
    end

    local experience = function(u)
        local e = {}
        local level = function() return 1 + ((u.xp >= 15) and 1 or 0) end
        function e:GetExperiencePoints() return u.xp end
        function e:GetExperienceForNextLevel() return 15 end
        function e:ChangeExperience(n) if W.cfg.envoyNoXp and u.type:find("ENVOY") then return end u.xp = u.xp + n end
        function e:SetExperienceLocked() end
        function e:CanPromote() return u.xp >= 15 and next(u.promos) == nil end
        function e:HasPromotion(i) local r = GAMEINFO.UnitPromotions[i] return r ~= nil and u.promos[r.UnitPromotionType] == true end
        function e:SetPromotion(arg)
            local r = GAMEINFO.UnitPromotions[arg]
            if W.cfg.promoByHash then
                for _, pr in ipairs(PROMO_ROWS) do if pr.Hash == arg then r = pr end end
                if r ~= nil and r.Index == arg then r = nil end
            else
                if r ~= nil and r.Hash == arg then r = nil end
            end
            if r == nil then error("bad promotion argument") end
            u.promos[r.UnitPromotionType] = true
        end
        if state == "ui" then
            function e:GetLevel() return level() end
            function e:GetPromotions() local l = {} for name in pairs(u.promos) do l[#l + 1] = GAMEINFO.UnitPromotions[name].Index end table.sort(l) return l end
        end
        return e
    end
    local function unitView(u)
        if u == nil then return nil end
        local v = {}
        function v:GetID() return u.id end
        function v:GetOwner() return u.owner end
        function v:GetType() return row(u).Index end
        function v:GetX() return u.x end
        function v:GetY() return u.y end
        function v:GetDamage() return u.dmg end
        function v:SetDamage(n) u.dmg = n end
        function v:GetMaxDamage() return 100 end
        function v:GetMovesRemaining() return u.moves end
        function v:ChangeMovesRemaining(n) u.moves = u.moves + n end
        function v:GetMaxMoves() return maxMoves(u) end
        function v:GetAttacksRemaining() return 1 end
        function v:GetCombat() local b = strength(u) return b end
        function v:GetRangedCombat() return 0 end
        function v:GetComponentID() return { id = u.id, type = 1 } end
        function v:GetProperty(k) return u.props[k] end
        function v:SetProperty(k, val) u.props[k] = val end
        function v:GetProperties() local t = {} for k, val in pairs(u.props) do t[k] = val end return t end
        function v:GetExperience() return experience(u) end
        function v:GetAbility()
            local a = {}
            function a:GetAbilityCount(name) return u.ab[name] or 0 end
            function a:ChangeAbilityCount(name, n)
                u.ab[name] = (u.ab[name] or 0) + n
                if name == AB .. "STIM" or name == AB .. "FORM_ENVOY" then u.moves = math.min(u.moves + (name == AB .. "STIM" and n or -n), maxMoves(u)) end
            end
            return a
        end
        return v
    end
    local function newUnit(pid, typeName, x, y)
        local u = { id = W.nextId, owner = pid, type = typeName, x = x, y = y, dmg = 0, xp = 0, promos = {}, props = {}, ab = {}, alive = true }
        W.nextId = W.nextId + 1
        u.moves = GAMEINFO.Units[typeName].BaseMoves
        W.units[u.id] = u
        return u
    end

    local function diplomacy(pid)
        local d = {}
        function d:SetHasMet(o) W.met[pid .. ":" .. o] = true end
        function d:HasMet(o) return W.met[pid .. ":" .. o] == true or o == pid end
        function d:IsAtWarWith(o) return atWar(pid, o) end
        function d:DeclareWarOn(o) if W.met[pid .. ":" .. o] then W.war = true end end
        function d:HasEmbassyAt() return false end
        function d:GetResources() return nil end
        return d
    end
    local function playerView(pid)
        local p = {}
        function p:IsAlive() return true end
        function p:IsMajor() return pid <= 1 end
        function p:IsBarbarian() return false end
        function p:GetDiplomacy() return diplomacy(pid) end
        function p:GetEras()
            local e = {}
            function e:GetEra() return W.eraPlayer[pid] or 0 end
            function e:SetEra(n) W.eraPlayer[pid] = n end
            return e
        end
        function p:GetCities()
            local c = {}
            local function city()
                local cp = CAPS[pid]
                if cp == nil then return nil end
                return { GetX = function() return cp[1] end, GetY = function() return cp[2] end, GetID = function() return 1 end }
            end
            function c:GetCapitalCity() return city() end
            function c:GetCount() return city() and 1 or 0 end
            function c:Members() local l = { city() } local i = 0 return function() i = i + 1 if l[i] then return i, l[i] end end end
            return c
        end
        function p:GetUnits()
            local g = {}
            function g:FindID(id) local u = W.units[id] if u and u.alive and u.owner == pid then return unitView(u) end end
            function g:Members()
                local l = {}
                for _, u in pairs(W.units) do if u.alive and u.owner == pid then l[#l + 1] = u end end
                table.sort(l, function(a, b) return a.id < b.id end)
                local i = 0
                return function() i = i + 1 if l[i] then return i, unitView(l[i]) end end
            end
            return g
        end
        return p
    end
    E.Players = setmetatable({}, { __index = function(_, pid) if type(pid) == "number" and pid >= 0 and pid <= 2 then return playerView(pid) end end })

    local gm = {}
    function gm.GetLocalPlayer() return 0 end
    function gm.GetCurrentGameTurn() return W.turn end
    function gm.GetProperty(a, b) local k = type(a) == "table" and b or a return W.props[k] end
    function gm.SetProperty(a, b, c)
        if state ~= "gp" then error("UI cannot set properties") end
        local k, v = b, c
        if type(a) ~= "table" then k, v = a, b end
        W.props[k] = v
    end
    function gm.GetEras() return { GetCurrentEra = function() return W.eraGame end } end
    E.Game = gm
    E.GameInfo = GAMEINFO
    E.Map = {
        GetPlotCount = function() return GRID * GRID end,
        GetPlotByIndex = function(i) return plotObj(i % GRID, math.floor(i / GRID)) end,
        GetPlot = function(x, y) return plotObj(x, y) end,
        GetPlotDistance = dist,
        GetNeighborPlots = function(x, y, r)
            local l = {}
            for dy = -r, r do for dx = -r, r do
                if math.max(math.abs(dx), math.abs(dy)) == r then local p = plotObj(x + dx, y + dy) if p then l[#l + 1] = p end end
            end end
            return l
        end,
    }
    E.WarTypes = { SURPRISE_WAR = 1 }
    E.CombatResultParameters = { ATTACKER = 1, DEFENDER = 2, COMBAT_STRENGTH = 3, STRENGTH_MODIFIER = 4, DAMAGE_TO = 5 }
    E.CombatManager = { SimulateAttackVersus = function(ca, cd)
        local a, d = W.units[ca.id], W.units[cd.id]
        local ab, am = strength(a)
        local db, dm = strength(d)
        local delta = (ab + am) - (db + dm)
        local toD = math.min(math.floor(30 * math.exp(0.04 * delta)) + W.cfg.f7Skew, 100 - d.dmg)
        local toA = math.min(math.floor(30 * math.exp(-0.04 * delta)), 100 - a.dmg)
        return { [1] = { [3] = ab, [4] = am, [5] = toA }, [2] = { [3] = db, [4] = dm, [5] = toD } }
    end }
    E.UnitManager = {
        InitUnit = function(pid, typeName, x, y)
            if GAMEINFO.Units[typeName] == nil then error("no unit type " .. typeName) end
            local u = newUnit(pid, typeName, x, y)
            if stackRefused(u, x, y) then u.x, u.y = -9999, -9999 end
            return unitView(u)
        end,
        InitUnitValidAdjacentHex = function(pid, typeName, x, y, r)
            local u = newUnit(pid, typeName, -9999, -9999)
            for _, p in ipairs(E.Map.GetNeighborPlots(x, y, r or 1)) do
                if not stackRefused(u, p:GetX(), p:GetY()) then u.x, u.y = p:GetX(), p:GetY() break end
            end
        end,
        Kill = function(v) W.units[v:GetID()].alive = false end,
        PlaceUnit = function(v, x, y) local u = W.units[v:GetID()] u.x, u.y = x, y end,
    }
    if state == "ui" then
        E.UnitCommandTypes = { PROMOTE = 1, PARAM_PROMOTION_TYPE = "promo" }
        E.UnitCommandResults = { PROMOTIONS = "promos" }
        E.UnitOperationTypes = { MOVE_TO = 1, RANGE_ATTACK = 2, PARAM_X = "x", PARAM_Y = "y", PARAM_MODIFIERS = "mod" }
        E.UnitOperationMoveModifiers = { ATTACK = 1 }
        E.UnitOperationResults = { PLOTS = "plots", MODIFIERS = "mods", MODIFIER_IS_TARGET = "target" }
        local function canEnter(u, x, y)
            local o = ownerOf(x, y)
            if o >= 0 and o ~= u.owner and not atWar(u.owner, o) and military(u) and not (hasAb(u, "FORM_ENVOY") and not W.cfg.expelB) then return false end
            return true
        end
        local function reach(u)
            local l = {}
            for i = 0, GRID * GRID - 1 do
                local x, y = i % GRID, math.floor(i / GRID)
                if dist(u.x, u.y, x, y) <= math.max(u.moves, 0) and not (x == u.x and y == u.y) and canEnter(u, x, y) then l[#l + 1] = i end
            end
            return l
        end
        local function enemyPlots(u)
            local l = {}
            if not military(u) or hasAb(u, "FORM_ENVOY") and W.cfg.cannotAttackWorks then return l end
            for _, o in pairs(W.units) do
                if o.alive and o.owner ~= u.owner and atWar(u.owner, o.owner) and dist(u.x, u.y, o.x, o.y) == 1 then l[#l + 1] = o.y * GRID + o.x end
            end
            return l
        end
        E.UnitManager.GetReachableMovement = function(v) return reach(W.units[v:GetID()]) end
        E.UnitManager.GetReachableTargets = function(v) return enemyPlots(W.units[v:GetID()]) end
        E.UnitManager.GetOperationTargets = function() return { plots = {}, mods = {} } end
        E.UnitManager.CanStartOperation = function(v, op, _, params)
            local u = W.units[v:GetID()]
            local x, y = params.x, params.y
            if dist(u.x, u.y, x, y) > u.moves then return false end
            for _, idx in ipairs(enemyPlots(u)) do if idx == y * GRID + x then return true end end
            for _, o in pairs(W.units) do if o.alive and o.x == x and o.y == y and o.owner ~= u.owner then return false end end
            return canEnter(u, x, y)
        end
        E.UnitManager.RequestOperation = function(v, op, params)
            local u = W.units[v:GetID()]
            if E.UnitManager.CanStartOperation(v, op, nil, params) then u.x, u.y, u.moves = params.x, params.y, u.moves - 1 end
        end
        E.UnitManager.CanStartCommand = function(v)
            local u = W.units[v:GetID()]
            local ok = u.xp >= 15 and next(u.promos) == nil
            return ok, { promos = ok and { 0, 1, 2 } or {} }
        end
        E.UnitManager.RequestCommand = function(v, cmd, params)
            local u = W.units[v:GetID()]
            local r = GAMEINFO.UnitPromotions[params.promo]
            if r == nil then error("no promotion index") end
            u.promos[r.UnitPromotionType] = true
        end
    end
    return E
end

function S.run(W, file, state)
    local E = S.env(W, state)
    local chunk, err = loadfile(file)
    assert(chunk, err)
    setfenv(chunk, E)
    chunk()
    return E.__lines
end

-- end of the local player's turn: the turn number rises, military units that stand on foreign land at peace are moved out (the stub's guess at the engine rule)
function S.endTurn(W)
    W.turn = W.turn + 1
    for _, u in pairs(W.units) do
        local o = ownerOf(u.x, u.y)
        local expel = military(u) and (not hasAb(u, "FORM_ENVOY") or W.cfg.expelB)
        if u.alive and W.cfg.expelMilitary and expel and o >= 0 and o ~= u.owner and not (W.war and ((u.owner == 0 and o == 1) or (u.owner == 1 and o == 0))) then u.x = 11 end
        u.moves = maxMoves(u)
    end
end

-- text serialisation of the world for the stand-in tuner
local function ser(v)
    if type(v) == "table" then
        local parts = {}
        for k, x in pairs(v) do parts[#parts + 1] = "[" .. ser(k) .. "]=" .. ser(x) end
        return "{" .. table.concat(parts, ",") .. "}"
    elseif type(v) == "string" then return string.format("%q", v)
    else return tostring(v) end
end
S.serialize = ser

if arg and arg[0] and arg[0]:match("stub_env%.lua$") then
    local statePath = os.getenv("STANDIN_STATE") or "/tmp/standin_state.lua"
    local logPath = os.getenv("LUALOG") or "/tmp/standin_Lua.log"
    local f = io.open(statePath, "r")
    local W
    if f then
        local text = f:read("*a")
        f:close()
        W = loadstring("return " .. text)()
    else
        W = S.new(loadstring("return " .. (os.getenv("STANDIN_CFG") or "{}"))())
    end
    local state = arg[2] == "InGame" and "ui" or "gp"
    local lines
    if arg[3] == "-e" then
        local E = S.env(W, state)
        local chunk, err = loadstring(arg[4])
        assert(chunk, err)
        setfenv(chunk, E)
        chunk()
        lines = E.__lines
    elseif arg[3]:match("x6_endturn%.lua$") then
        S.endTurn(W)
        lines = { "TSODTL_PROBE x6 part=endturn turn=" .. W.turn .. " request=true" }
    else
        lines = S.run(W, arg[3], state)
    end
    local log = io.open(logPath, "a")
    for _, line in ipairs(lines) do
        print(line)
        log:write("[00:00:00.000] ", line, "\n")
    end
    log:close()
    local o = io.open(statePath, "w")
    o:write(ser(W))
    o:close()
end

return S
