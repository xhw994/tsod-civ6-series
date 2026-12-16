-- Stub game environment for the rite harness dry run. Library: local S = dofile("tests/rite_harness/dryrun/stub_env.lua"), then
--   S.new(cfg) -> world W (plain data), S.env(W, "gp"|"ui") -> environment for setfenv, S.run(W, file, state) -> printed lines, S.endTurn(W).
-- Command line (the stand-in tuner of the drive scripts):
--   luajit stub_env.lua run <GameCore_Tuner|InGame|MainMenu> <file | -e code> [--timeout N]   (world in $STANDIN_STATE, rows appended to $LUALOG, config in $STANDIN_CFG)
-- It models only what the rite probes call: players 0 (human), 1 and 2 (majors), 3 (city-state), 62 (free cities), 63 (barbarians), a hex map, the harness units, abilities,
-- diplomacy, melee combat with the engine damage formula, apostle conversion, policy slots, city yields and Game properties. It proves no engine behaviour (impl-plan 0.4).
local S = {}

local GRID = 24
local FREE, BARB = 62, 63
local MAJORS, MINOR = { 0, 1, 2 }, 3
local T = "UNIT_TSOD_TALRONDE_RITE_PROBE_"
local AB = "ABILITY_TSOD_TALRONDE_RITE_PROBE_"
local UNIT_ROWS = {
    { UnitType = "UNIT_WARRIOR", Combat = 20, BaseMoves = 2 }, { UnitType = "UNIT_APOSTLE", Combat = 0, BaseMoves = 3, SpreadCharges = 3 },
    { UnitType = T .. "DRAGON", Combat = 28, BaseMoves = 3 }, { UnitType = T .. "MONSTER", Combat = 20, BaseMoves = 2 },
    { UnitType = T .. "MONSTER_ORDEAL", Combat = 20, BaseMoves = 2 }, { UnitType = T .. "BOSS", Combat = 39, BaseMoves = 2 },
}
local DEFAULT_CFG = { staleYield = false, convertWorks = true, policyWorks = true, disciplineBonus = 5, freeCanPeace = false, localSwitchLags = false, attackAnimationTicks = 0 }

local function byName(rows, key, base)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index = row.Index or (i - 1)
        row.Hash = row.Hash or (base + row.Index)
        t[row[key]], t[row.Index] = row, row
    end
    return setmetatable(t, { __call = function() local i = 0 return function() i = i + 1 return rows[i] end end })
end
local MODIFIER_ROWS = { { ModifierId = "TSOD_TALRONDE_RITE_PROBE_STIM_CS" }, { ModifierId = "TSOD_TALRONDE_RITE_PROBE_T12_BASE_PROD" } }
local GAMEINFO = {
    Units = byName(UNIT_ROWS, "UnitType", 5000),
    Civics = byName({ { CivicType = "CIVIC_CODE_OF_LAWS" } }, "CivicType", 3000),
    Policies = byName({ { PolicyType = "POLICY_DISCIPLINE" }, { PolicyType = "POLICY_OTHER" } }, "PolicyType", 4000),
    UnitPromotions = byName({ { UnitPromotionType = "PROMOTION_HEATHEN_CONVERSION" } }, "UnitPromotionType", 90000),
    UnitOperations = byName({ { UnitOperationType = "UNITOPERATION_CONVERT_BARBARIANS" } }, "UnitOperationType", 7000),
    GovernmentSlots = byName({ { GovernmentSlotType = "SLOT_MILITARY" }, { GovernmentSlotType = "SLOT_ECONOMIC" } }, "GovernmentSlotType", 8000),
    GlobalParameters = { COMBAT_BASE_DAMAGE = { Value = "24" }, COMBAT_POWER_SCALING = { Value = "0.04" }, COMBAT_MAX_EXTRA_DAMAGE = { Value = "12" },
        COMBAT_MINIMUM_DAMAGE = { Value = "1" }, COMBAT_MAX_HIT_POINTS = { Value = "100" }, COMBAT_WOUNDED_DAMAGE_MULTIPLIER = { Value = "10" } },
    Modifiers = setmetatable({}, { __call = function() local i = 0 return function() i = i + 1 return MODIFIER_ROWS[i] end end }),
}
local DISCIPLINE = GAMEINFO.Policies["POLICY_DISCIPLINE"]
local CONVERT = GAMEINFO.UnitOperations["UNITOPERATION_CONVERT_BARBARIANS"]
local CAPITALS = { [0] = { 5, 5 }, [1] = { 18, 5 }, [2] = { 5, 18 } }

-- hex geometry: odd-r offset coordinates, like the game map
local function axial(x, y) return x - (y - (y % 2)) / 2, y end
local function dist(x1, y1, x2, y2)
    local q1, r1 = axial(x1, y1)
    local q2, r2 = axial(x2, y2)
    local dq, dr = q1 - q2, r1 - r2
    return (math.abs(dq) + math.abs(dr) + math.abs(dq + dr)) / 2
end
local function terrain(x, y)   -- water column, one mountain, nothing else
    if x == 12 and y ~= 12 then return "water" end
    if x == 7 and y == 7 then return "mountain" end
    return "land"
end

function S.new(cfg)
    local W = { turn = 1, props = {}, pprops = {}, units = {}, nextId = 100, met = {}, war = {}, never = {}, localPlayer = 0, globals = {}, seed = 12345, cityMods = {}, playerMods = {},
        civics = {}, unlocked = {}, slots = {}, pendingYield = {}, cfg = {} }
    for k, v in pairs(DEFAULT_CFG) do W.cfg[k] = v end
    for k, v in pairs(cfg or {}) do W.cfg[k] = v end
    for _, p in ipairs(MAJORS) do W.slots[p] = { [0] = -1, [1] = -1 } end
    return W
end

local function rnd(W, n)   -- Park-Miller generator in [0, n); the product stays below 2^53
    W.seed = (W.seed * 16807) % 2147483647
    return math.floor(W.seed / 7) % n
end
local function row(u) return GAMEINFO.Units[u.type] end
local function isMajor(p) return p == 0 or p == 1 or p == 2 end
local function hasAb(u, name) return (u.ab[AB .. name] or 0) > 0 end
local function maxMoves(u) return row(u).BaseMoves end
local function key(a, b) return math.min(a, b) .. "_" .. math.max(a, b) end

function S.env(W, state)
    local E = setmetatable({}, { __index = _G })
    local out = {}
    E.__lines = out
    E.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        out[#out + 1] = table.concat(parts, "\t")
    end
    local gp = state == "gp"
    local function only(isGp, name, f)   -- a method that exists in one state only
        if isGp == gp then return f end
        return nil
    end
    local function live(x, y) local l = {} for _, u in pairs(W.units) do if u.alive and u.x == x and u.y == y then l[#l + 1] = u end end table.sort(l, function(a, b) return a.id < b.id end) return l end
    local function atWar(a, b)
        if a == b then return false end
        if a == FREE or a == BARB or b == FREE or b == BARB then return true end
        return W.war[key(a, b)] == true
    end
    local function disciplineActive(pid)
        local s = W.slots[pid]
        if s == nil or not W.cfg.policyWorks then return false end
        for _, h in pairs(s) do if h == DISCIPLINE.Hash then return true end end
        return false
    end
    -- strength of u against o: base (COMBAT_STRENGTH) and modifier (STRENGTH_MODIFIER)
    local function strength(u, o)
        local base = row(u).Combat
        local mod = 0
        if hasAb(u, "STIM") then mod = mod + 7 end
        if u.type == T .. "MONSTER_ORDEAL" then mod = mod + 5 end
        if o ~= nil and o.owner == BARB and disciplineActive(u.owner) then mod = mod + W.cfg.disciplineBonus end
        mod = mod - 10 * u.dmg / 100
        return base, mod
    end
    local function eff(u, o) local b, m = strength(u, o) return b + m end
    local function dmgPair(a, d, ua, ud)
        local delta = eff(a, d) - eff(d, a)
        local toD = math.min(100, math.max(1, math.floor((24 + ua) * math.exp(0.04 * delta))))
        local toA = math.min(100, math.max(1, math.floor((24 + ud) * math.exp(-0.04 * delta))))
        return toD, toA
    end
    local function plotOk(x, y) return x >= 0 and y >= 0 and x < GRID and y < GRID end
    local function isCity(x, y) for _, c in pairs(CAPITALS) do if c[1] == x and c[2] == y then return true end end return false end
    local plotCache = {}
    local function plotObj(x, y)
        if not plotOk(x, y) then return nil end
        local idx = y * GRID + x
        if plotCache[idx] then return plotCache[idx] end
        local p = {}
        function p:GetX() return x end
        function p:GetY() return y end
        function p:GetIndex() return idx end
        function p:IsWater() return terrain(x, y) == "water" end
        function p:IsMountain() return terrain(x, y) == "mountain" end
        function p:IsImpassable() return terrain(x, y) == "mountain" end
        function p:IsCity() return isCity(x, y) end
        function p:GetOwner() return -1 end
        function p:GetUnitCount() return #live(x, y) end
        plotCache[idx] = p
        return p
    end

    local unitView
    local function comp(u) return { player = u.owner, id = u.id, type = 1 } end
    unitView = function(u)
        if u == nil then return nil end
        local v = { __u = u }
        function v:GetID() return u.id end
        function v:GetOwner() return u.owner end
        function v:GetType() return row(u).Index end
        function v:GetX() return u.x end
        function v:GetY() return u.y end
        function v:GetDamage() return u.dmg end
        function v:GetMaxDamage() return 100 end
        function v:GetCombat() return row(u).Combat end
        function v:GetMovesRemaining() return u.moves end
        function v:IsDead() return not u.alive end
        function v:IsDelayedDeath() return false end
        function v:GetComponentID() return comp(u) end
        function v:GetProperty(k) return u.props[k] end
        function v:GetAbility()
            local a = {}
            function a:GetAbilityCount(name) return u.ab[name] or 0 end
            function a:ChangeAbilityCount(name, n) u.ab[name] = (u.ab[name] or 0) + n end
            return a
        end
        function v:GetExperience()
            local e = {}
            function e:GetExperiencePoints() return 0 end
            function e:HasPromotion(i) return u.promos[i] == true end
            if gp then
                function e:SetPromotion(i)
                    if GAMEINFO.UnitPromotions[i] == nil then error("bad promotion argument") end
                    u.promos[i] = true
                    if i == GAMEINFO.UnitPromotions["PROMOTION_HEATHEN_CONVERSION"].Index and W.cfg.convertWorks then u.converts = true end
                end
            end
            return e
        end
        if gp then
            function v:SetProperty(k, val) u.props[k] = val end
            function v:SetDamage(n) u.dmg = math.max(0, math.min(100, n)) end
            function v:GetReligion()
                local r = {}
                function r:IsConvertsBarbarians() return u.converts == true end
                function r:SetConvertsBarbarians(b) u.converts = b end
                function r:GetSpreadCharges() return u.charges end
                function r:ChangeSpreadCharges(n) u.charges = u.charges + n end
                function r:GetReligionType() return -1 end
                return r
            end
        else
            function v:GetBarbarianTribeIndex() return u.owner == BARB and 0 or -1 end
            function v:GetBarbarianTargetPlayer() return -1 end
        end
        return v
    end
    local function newUnit(pid, typeName, x, y)
        local r = GAMEINFO.Units[typeName]
        if r == nil then error("unknown unit type " .. tostring(typeName)) end
        local placed = plotOk(x, y) and terrain(x, y) == "land" and #live(x, y) == 0
        local u = { id = W.nextId, owner = pid, type = typeName, x = placed and x or -9999, y = placed and y or -9999, dmg = 0, moves = r.BaseMoves, alive = true, ab = {}, props = {},
            promos = {}, converts = false, charges = r.SpreadCharges or 0 }
        W.nextId = W.nextId + 1
        W.units[u.id] = u
        return u
    end
    local function unitOf(c) return c ~= nil and W.units[c.id] or nil end
    local function findAt(x, y, notOwner) for _, u in ipairs(live(x, y)) do if u.owner ~= notOwner then return u end end end

    -- players -----------------------------------------------------------------------------------------------------------------------------------------
    local function isAlive(pid) return pid == 0 or pid == 1 or pid == 2 or pid == MINOR or pid == FREE or pid == BARB end
    local cityViews = {}
    local function cityOf(pid)
        local c = CAPITALS[pid]
        if c == nil then return nil end
        if cityViews[pid] then return cityViews[pid] end
        local cv = {}
        local function mods() return W.cityMods[pid] or {} end
        local function amountOf(kind, flat)
            local n = 0
            for _, id in ipairs(W.playerMods[pid] or {}) do if id:find("_T12_" .. kind .. "_") and not id:find("BASE") then n = n + 1 end end
            return n
        end
        function cv:GetID() return pid + 1 end
        function cv:GetX() return c[1] end
        function cv:GetY() return c[2] end
        function cv:GetYield(yt)
            local flat, pct = 0, 0
            local kind = yt == 1 and "PROD" or (yt == 2 and "SCI" or nil)
            if kind == nil then return 5 end
            local base = yt == 1 and 10 or 8
            for _, id in ipairs(mods()) do if id:find("BASE_" .. kind) then flat = flat + 200 end end
            local rungs = 0
            for _, id in ipairs(W.playerMods[pid] or {}) do if id:find("_T12_" .. kind .. "_") then rungs = rungs + 1 end end
            if W.cfg.staleYield then rungs = (W.pendingYield[pid] and W.pendingYield[pid][kind]) or 0 end
            return (base + flat) * (1 + rungs / 100)
        end
        if gp then
            function cv:AttachModifierByID(id)
                W.cityMods[pid] = W.cityMods[pid] or {}
                W.cityMods[pid][#W.cityMods[pid] + 1] = id
            end
        else
            function cv:GetCulturalIdentity()
                local ci = {}
                function ci:GetLoyalty() return 100 end
                function ci:GetLoyaltyPerTurn() return 1.5 end
                function ci:GetLoyaltyLevel() return 3 end
                return ci
            end
        end
        cityViews[pid] = cv
        return cv
    end
    local playerViews = {}
    local function playerView(pid)
        if not isAlive(pid) then return nil end
        if playerViews[pid] then return playerViews[pid] end
        local p = {}
        function p:IsAlive() return true end
        function p:IsMajor() return isMajor(pid) end
        function p:IsHuman() return pid == 0 end
        function p:IsBarbarian() return pid == BARB end
        if not gp then
            function p:IsMinor() return pid == MINOR end
            function p:IsFreeCities() return pid == FREE end
        end
        function p:GetUnits()
            local pu = {}
            function pu:Members()
                local l = {}
                for _, u in pairs(W.units) do if u.alive and u.owner == pid then l[#l + 1] = u end end
                table.sort(l, function(a, b) return a.id < b.id end)
                local views = {}
                for i, u in ipairs(l) do views[i] = unitView(u) end
                return ipairs(views)
            end
            function pu:FindID(id) local u = W.units[id] return (u ~= nil and u.alive and u.owner == pid) and unitView(u) or nil end
            function pu:GetCount() local n = 0 for _, u in pairs(W.units) do if u.alive and u.owner == pid then n = n + 1 end end return n end
            return pu
        end
        function p:GetCities()
            local pc = {}
            function pc:GetCapitalCity() return cityOf(pid) end
            function pc:GetCount() return CAPITALS[pid] and 1 or 0 end
            function pc:Members() local c = cityOf(pid) local l = c and { c } or {} return ipairs(l) end
            return pc
        end
        function p:GetProperty(k) return (W.pprops[pid] or {})[k] end
        function p:GetTechs()
            local t = {}
            function t:GetScienceYield() local c = cityOf(pid) return c and c:GetYield(2) or 0 end
            return t
        end
        function p:GetCulture()
            local c = {}
            W.civics[pid] = W.civics[pid] or {}
            W.unlocked[pid] = W.unlocked[pid] or {}
            local slots = W.slots[pid] or { [0] = -1, [1] = -1 }
            W.slots[pid] = slots
            function c:HasCivic(i) return W.civics[pid][i] == true end
            function c:IsPolicyUnlocked(i) return W.unlocked[pid][i] == true end
            function c:IsPolicyActive(i) local r = GAMEINFO.Policies[i] for _, h in pairs(slots) do if r and h == r.Hash then return true end end return false end
            function c:GetNumPolicySlots() return 2 end
            function c:GetSlotPolicy(i) return slots[i] end
            if gp then
                function c:SetCivic(i, b) W.civics[pid][i] = b end
                function c:UnlockPolicy(i) W.unlocked[pid][i] = true end
                function c:SetCivicCompletedThisTurn(b) end
                function c:ClearPolicySlot(i) slots[i] = -1 end
            else
                function c:GetSlotType(i) return GAMEINFO.GovernmentSlots[i == 0 and "SLOT_MILITARY" or "SLOT_ECONOMIC"].Index end
                function c:GetCurrentGovernment() return 0 end
                function c:CanSlotPolicy(hash, i) return W.unlocked[pid][DISCIPLINE.Index] == true and i == 0 end
                function c:RequestPolicyChanges(clearList, addList)
                    for i in pairs(clearList or {}) do slots[i] = -1 end
                    for i, h in pairs(addList or {}) do
                        if h == DISCIPLINE.Hash and W.unlocked[pid][DISCIPLINE.Index] and i == 0 then slots[i] = h end
                    end
                end
                function c:RequestEnactPolicy(hash, i) if hash == DISCIPLINE.Hash and W.unlocked[pid][DISCIPLINE.Index] and i == 0 then slots[i] = hash end end
            end
            return c
        end
        function p:GetDiplomacy()
            local d = {}
            if gp then
                function d:IsAtWarWith(t) return atWar(pid, t) end
                function d:CanMakePeaceWith(t)
                    if t == BARB or pid == BARB then return false end
                    if (t == FREE or pid == FREE) then return W.cfg.freeCanPeace end
                    return W.war[key(pid, t)] == true and not W.never[key(pid, t)]
                end
                function d:CanDeclareWarOn(t) return not atWar(pid, t) and t ~= pid end
                function d:DeclareWarOn(t, wt, b) if wt == nil then error("no war type") end W.war[key(pid, t)] = true end
                function d:MakePeaceWith(t) W.war[key(pid, t)] = nil end
                function d:NeverMakePeaceWith(t) W.never[key(pid, t)] = true end
                function d:SetHasMet(t) W.met[pid .. "_" .. t] = true W.met[t .. "_" .. pid] = true end
                function d:HasMet(t) return W.met[pid .. "_" .. t] == true end
            end
            return d
        end
        if gp then
            function p:SetProperty(k, v) W.pprops[pid] = W.pprops[pid] or {} W.pprops[pid][k] = v end
            function p:AttachModifierByID(id)
                W.playerMods[pid] = W.playerMods[pid] or {}
                W.playerMods[pid][#W.playerMods[pid] + 1] = id
                if W.cfg.staleYield then W.pendingYield[pid] = W.pendingYield[pid] or {} end
            end
        end
        playerViews[pid] = p
        return p
    end
    E.Players = setmetatable({}, { __index = function(_, pid) return playerView(pid) end })
    E.PlayersVisibility = setmetatable({}, { __index = function(_, pid) return { RevealAllPlots = function() end, IsVisible = function() return true end } end })
    E.PlayerManager = {
        GetAliveMajorIDs = function() return { 0, 1, 2 } end, GetAliveMinorIDs = function() return { MINOR } end, GetAliveIDs = function() return { 0, 1, 2, MINOR } end,
        GetAliveBarbarianIDs = function() return { BARB } end, GetAliveMajors = function() return { playerView(0), playerView(1), playerView(2) } end,
    }
    if gp then
        E.PlayerManager.GetFreeCitiesPlayerID = function() return FREE end
        E.PlayerManager.SetLocalPlayerAndObserver = function(pid) W.localPlayer = pid end
    end
    E.WarTypes = { FORMAL_WAR = 1, SURPRISE_WAR = 2 }
    E.YieldTypes = { PRODUCTION = 1, SCIENCE = 2, GOLD = 3 }
    E.CombatResultParameters = { ATTACKER = "A", DEFENDER = "D", COMBAT_STRENGTH = "CS", STRENGTH_MODIFIER = "SM", DAMAGE_TO = "DT", COMBAT_TYPE = "CT" }
    E.UnitOperationTypes = { MOVE_TO = 1, CONVERT_BARBARIANS = CONVERT.Hash, PARAM_X = "x", PARAM_Y = "y", PARAM_MODIFIERS = "mods" }
    E.UnitOperationMoveModifiers = { NONE = 0, ATTACK = 1, MOVE_IGNORE_UNEXPLORED_DESTINATION = 2 }
    E.GameInfo = GAMEINFO
    E.Events = setmetatable({}, { __index = function(t, k) local ev = { Add = function(f) W.listeners = (W.listeners or 0) + 1 end } rawset(t, k, ev) return ev end })

    E.Game = {
        GetLocalPlayer = function() return W.localPlayer end,
        GetCurrentGameTurn = function() return W.turn end,
        GetProperty = function(self, k) if type(self) == "table" then return W.props[k] end return nil end,
    }
    if gp then
        E.Game.SetProperty = function(_, k, v) W.props[k] = v end
        E.Game.GetRandNum = function(n, tag) return rnd(W, n) end
    end
    E.Map = {
        GetPlot = function(x, y) return plotObj(x, y) end,
        GetPlotByIndex = function(i) return plotObj(i % GRID, math.floor(i / GRID)) end,
        GetPlotCount = function() return GRID * GRID end,
        GetPlotDistance = function(x1, y1, x2, y2) return dist(x1, y1, x2, y2) end,
        GetNeighborPlots = function(x, y, r)
            local l = {}
            for yy = y - r, y + r do
                for xx = x - r - 1, x + r + 1 do
                    if plotOk(xx, yy) and (xx ~= x or yy ~= y) and dist(x, y, xx, yy) <= r then l[#l + 1] = plotObj(xx, yy) end
                end
            end
            return l
        end,
    }
    E.Units = { GetUnitsInPlot = function(p) local l = {} for _, u in ipairs(live(p:GetX(), p:GetY())) do l[#l + 1] = unitView(u) end return l end }

    E.CombatManager = {
        SimulateAttackVersus = function(ac, dc)
            local a, d = unitOf(ac), unitOf(dc)
            if a == nil or d == nil or not a.alive or not d.alive then error("dead component") end
            local aB, aM = strength(a, d)
            local dB, dM = strength(d, a)
            local toD, toA = dmgPair(a, d, 6, 6)
            return { A = { CS = aB, SM = aM, DT = toA }, D = { CS = dB, SM = dM, DT = toD }, CT = 0 }
        end,
        IsAttackChangeWarState = function(ac, x, y)
            local a = unitOf(ac)
            local t = findAt(x, y, a.owner)
            if t == nil or atWar(a.owner, t.owner) then return {} end
            return { t.owner }
        end,
        CanAttackTarget = function(ac, dc, ct)
            local a, d = unitOf(ac), unitOf(dc)
            return a ~= nil and d ~= nil and a.owner ~= d.owner
        end,
    }

    if gp then
        E.UnitManager = {
            InitUnit = function(pid, typeName, x, y) return unitView(newUnit(pid, typeName, x, y)) end,
            PlaceUnit = function(v, x, y)
                local u = v.__u
                if not plotOk(x, y) or terrain(x, y) ~= "land" or #live(x, y) > 0 then error("plot refuses the unit") end
                u.x, u.y = x, y
            end,
            Kill = function(v) v.__u.alive = false v.__u.x, v.__u.y = -9999, -9999 end,
            RestoreMovement = function(v) v.__u.moves = maxMoves(v.__u) end,
            RestoreUnitAttacks = function(v) end,
            GetUnit = function(pid, id) local u = W.units[id] return u and u.alive and unitView(u) or nil end,
        }
    else
        local function adjacentBarbs(u)
            local l = {}
            for _, o in pairs(W.units) do if o.alive and o.owner == BARB and dist(u.x, u.y, o.x, o.y) == 1 then l[#l + 1] = o end end
            return l
        end
        local function canStart(v, op, params)
            local u = v.__u
            if u == nil or not u.alive then return false end
            if op == CONVERT.Hash then return u.converts and u.charges > 0 and #adjacentBarbs(u) > 0 end
            if op ~= 1 or params == nil or params.x == nil then return false end
            if u.moves <= 0 then return false end
            local tgt = findAt(params.x, params.y, u.owner)
            if tgt ~= nil then return dist(u.x, u.y, params.x, params.y) == 1 and atWar(u.owner, tgt.owner) end
            return #live(params.x, params.y) == 0 and terrain(params.x, params.y) == "land" and dist(u.x, u.y, params.x, params.y) <= u.moves
        end
        E.UnitManager = {
            CanStartOperation = function(v, op, _, params) return canStart(v, op, params), {} end,
            GetReachableTargets = function(v)
                local u, l = v.__u, {}
                for _, o in pairs(W.units) do if o.alive and o.owner ~= u.owner and dist(u.x, u.y, o.x, o.y) == 1 and atWar(u.owner, o.owner) then l[#l + 1] = o.y * GRID + o.x end end
                return l
            end,
            RequestOperation = function(v, op, params)
                local u = v.__u
                if W.localPlayer ~= u.owner or not canStart(v, op, params) then return end
                if op == CONVERT.Hash then
                    for _, o in ipairs(adjacentBarbs(u)) do o.owner = u.owner end
                    u.charges = u.charges - 1
                    return
                end
                local tgt = findAt(params.x, params.y, u.owner)
                if tgt == nil then u.x, u.y, u.moves = params.x, params.y, u.moves - 1 return end
                local toD, toA = dmgPair(u, tgt, rnd(W, 13), rnd(W, 13))
                tgt.dmg, u.dmg = tgt.dmg + toD, u.dmg + toA
                u.moves = 0
                for _, x in ipairs({ tgt, u }) do
                    if x.dmg >= 100 then x.alive = false x.x, x.y = -9999, -9999 end
                end
            end,
        }
    end
    -- persisted globals of earlier calls
    local baseline = {}
    for k in pairs(E) do baseline[k] = true end
    for k, v in pairs(W.globals or {}) do E[k] = v end
    E.__baseline = baseline
    return E
end

-- keeps the globals a probe assigned (the game keeps them between tuner calls)
local function saveGlobals(W, E)
    W.globals = {}
    for k, v in pairs(E) do
        if not E.__baseline[k] and k ~= "__baseline" and type(v) ~= "function" then W.globals[k] = v end
    end
end

function S.run(W, file, state)
    local E = S.env(W, state)
    local chunk, err = loadfile(file)
    assert(chunk, err)
    setfenv(chunk, E)
    chunk()
    saveGlobals(W, E)
    return E.__lines
end

function S.runCode(W, code, state)
    local E = S.env(W, state)
    local chunk, err = loadstring(code)
    assert(chunk, err)
    setfenv(chunk, E)
    chunk()
    saveGlobals(W, E)
    return E.__lines
end

-- end of the local player's turn: the turn number rises, moves come back, stale yields refresh
function S.endTurn(W)
    W.turn = W.turn + 1
    for _, u in pairs(W.units) do
        if u.alive then u.moves = GAMEINFO.Units[u.type].BaseMoves end
    end
    if W.cfg.staleYield then
        for pid, mods in pairs(W.playerMods) do
            W.pendingYield[pid] = { PROD = 0, SCI = 0 }
            for _, id in ipairs(mods) do
                if id:find("_T12_PROD_") then W.pendingYield[pid].PROD = W.pendingYield[pid].PROD + 1 end
                if id:find("_T12_SCI_") then W.pendingYield[pid].SCI = W.pendingYield[pid].SCI + 1 end
            end
        end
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
        lines = S.runCode(W, arg[4], state)
    elseif arg[3]:match("rite_endturn%.lua$") then
        S.endTurn(W)
        lines = { "TSODTL_PROBE rend part=endturn turn=" .. W.turn .. " request=true" }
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
