-- Stub game environment for the Enya harness dry run. Library: local S = dofile("tests/enya_harness/dryrun/stub_env.lua"), then
--   S.new(cfg) -> world W (cfg: leakPct = the percent reaches every player, noHeal = no Enya healing bonus; both are broken variants for the negative controls) (plain data), S.env(W, "gp"|"ui") -> environment for setfenv, S.run(W, file, state) -> printed lines, S.endTurn(W) -> turn rules.
-- Command line (the stand-in tuner of the drive scripts): luajit stub_env.lua run <GameCore_Tuner|InGame|MainMenu> <file | -e code> [--timeout N]
--   (world in $STANDIN_STATE, rows appended to $LUALOG).
-- The stub models what the probes call and a one-way tourism world (percent modifiers act on the owner's own tourism only), so that the drive scripts have numbers
-- to compare; it does not prove any engine behaviour (impl-plan 0.4).
local S = {}

local GRID = 16
local TERRAIN_ROWS = { "TERRAIN_GRASS", "TERRAIN_PLAINS", "TERRAIN_SNOW", "TERRAIN_SNOW_HILLS", "TERRAIN_TUNDRA", "TERRAIN_TUNDRA_HILLS" }
local COLD = { [2] = true, [3] = true, [4] = true, [5] = true }
local LEADERS = { [0] = "LEADER_TSOD_TALRONDE_ENYA", "LEADER_TSOD_TALRONDE_ANDAR", "LEADER_VICTORIA", "LEADER_T_ROOSEVELT" }
local CAPS = { [0] = { 4, 4 }, { 11, 4 }, { 4, 11 }, { 11, 11 } }
local YIELD_INDEX = { FOOD = 0, PRODUCTION = 1, GOLD = 2, SCIENCE = 3, CULTURE = 4, FAITH = 5 }

local function byName(rows, key, base)
    local t = {}
    for i, name in ipairs(rows) do
        local row = { [key] = name, Index = i - 1, Hash = base + i - 1 }
        t[name], t[i - 1] = row, row
    end
    return setmetatable(t, { __call = function() local i = 0 return function() i = i + 1 return t[i - 1] end end })
end
local GAMEINFO = {
    Terrains = byName(TERRAIN_ROWS, "TerrainType", 100),
    Technologies = byName({ "TECH_INDUSTRIALIZATION" }, "TechnologyType", 200),
    Projects = byName({ "PROJECT_TSOD_TALRONDE_COMING_OF_AGE", "PROJECT_TSOD_TALRONDE_OTHER" }, "ProjectType", 300),
}

local function dist(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end

function S.new(cfg)
    local W = { cfg = cfg or {}, turn = 1, props = {}, players = {}, cities = {}, units = {}, plots = {}, nextUnit = 100, tourists = {} }
    for i = 0, 3 do
        W.players[i] = { id = i, leader = LEADERS[i], props = {}, met = {}, war = {}, techs = {}, mods = {}, cities = {} }
    end
    for i = 0, GRID * GRID - 1 do
        local x, y = i % GRID, math.floor(i / GRID)
        local terrain = ((x + y) % 7 == 0) and 4 or ((x * 3 + y) % 5 == 0 and 2 or 0)
        W.plots[i] = { terrain = terrain, owner = -1, feature = -1, resource = -1, improvement = -1, district = -1, props = {} }
    end
    for i = 0, 3 do S.found(W, i, CAPS[i][1], CAPS[i][2]) end
    return W
end

function S.found(W, owner, x, y)
    local id = #W.players[owner].cities
    local city = { id = id, owner = owner, x = x, y = y, pop = 3, amenities = 4, mods = {} }
    W.players[owner].cities[id + 1] = city
    W.plots[y * GRID + x].district = 0
    for index, plot in pairs(W.plots) do
        local px, py = index % GRID, math.floor(index / GRID)
        if dist(px, py, x, y) <= 2 and plot.owner == -1 then plot.owner = owner end
    end
    return city
end

local function plotAt(W, x, y) if x < 0 or y < 0 or x >= GRID or y >= GRID then return nil end return W.plots[y * GRID + x] end
local function isEnya(W, pid) return W.players[pid] ~= nil and W.players[pid].leader == LEADERS[0] end
local function digits(plot, prefix, count)
    local v = 0
    for k = 0, count - 1 do if (plot.props[prefix .. k] or 0) == 1 then v = v + 2 ^ k end end
    return v
end
local function capital(W, pid) return W.players[pid].cities[1] end
local function sanctOf(W, city) return digits(plotAt(W, city.x, city.y), "TSOD_TALRONDE_ENYA_SANCT_", 7) end

-- tourism per turn of a player: the base of +40 per City Center, scaled by the percent modifiers of the owner, plus the flat sanctuary tourism
local function tourism(W, pid)
    local p = W.players[pid]
    local base = (p.mods.base and 40 or 0) * #p.cities
    local pct = (p.mods.pct and 25 or 0)
    local cap = capital(W, pid)
    if p.mods.gate and cap ~= nil and (plotAt(W, cap.x, cap.y).props.TSOD_TALRONDE_ENYA_PROBE_GATE or 0) >= 1 then pct = pct + 25 end
    if isEnya(W, pid) and cap ~= nil then pct = pct + digits(plotAt(W, cap.x, cap.y), "TSOD_TALRONDE_ENYA_BRANCH_", 5) end
    if W.cfg.leakPct and not p.mods.pct then
        for _, q in pairs(W.players) do if q.mods.pct then pct = pct + 25 end end   -- broken variant for the negative control: the percent reaches everybody
    end
    local flat = 0
    if isEnya(W, pid) then for _, c in ipairs(p.cities) do flat = flat + sanctOf(W, c) end end
    return math.floor(base * (1 + pct / 100)) + flat
end

local function writeDigits(plot, prefix, count, value)
    local v = value
    for k = 0, count - 1 do plot.props[prefix .. k] = v % 2 v = math.floor(v / 2) end
end

-- end of the local player's turn: Enya's script (overflow, branch percent, cold flags), healing, tourists
function S.endTurn(W)
    W.turn = W.turn + 1
    local enya
    for pid, p in pairs(W.players) do if isEnya(W, pid) then enya = p end end
    if enya ~= nil then
        for _, c in ipairs(enya.cities) do
            local plot = plotAt(W, c.x, c.y)
            local amenities = c.amenities + (c.mods.amenity and 10 or 0)
            local overflow = math.max(0, amenities - math.ceil(c.pop / 2) - 5)
            writeDigits(plot, "TSOD_TALRONDE_ENYA_SANCT_", 7, math.min(127, 3 * overflow))
            plot.props.TSOD_TALRONDE_ENYA_COLD = COLD[plot.terrain] and 1 or 0
        end
        local cap = enya.cities[1]
        if cap ~= nil then
            local nations = enya.props.TSOD_TALRONDE_BRANCH_NATIONS or 0
            local pct = math.floor(25 * math.min(nations, 3) / 3 + 0.5)
            writeDigits(plotAt(W, cap.x, cap.y), "TSOD_TALRONDE_ENYA_BRANCH_", 5, pct)
            enya.props.TSOD_TALRONDE_ENYA_BRANCH_PCT = pct
        end
    end
    for _, u in pairs(W.units) do
        if u.alive and u.dmg > 0 then
            local owner = plotAt(W, u.x, u.y).owner
            local heal = (owner == u.owner) and 15 or (owner == -1 and 10 or 5)
            if owner == u.owner and isEnya(W, u.owner) and not W.cfg.noHeal then heal = heal + 10 end
            u.dmg = math.max(0, u.dmg - heal)
        end
    end
    for a = 0, 3 do
        for b = 0, 3 do
            if a ~= b then W.tourists[a .. ":" .. b] = (W.tourists[a .. ":" .. b] or 0) + tourism(W, b) end
        end
    end
end

function S.env(W, state)
    local E = setmetatable({}, { __index = _G })
    local out = {}
    E.__lines = out
    E.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        out[#out + 1] = table.concat(parts, "\t")
    end
    E.GameInfo = GAMEINFO
    E.YieldTypes = { FOOD = 0, PRODUCTION = 1, GOLD = 2, SCIENCE = 3, CULTURE = 4, FAITH = 5 }
    E.WarTypes = { SURPRISE_WAR = 1 }
    E.CombatResultParameters = { ATTACKER = 1, DEFENDER = 2, COMBAT_STRENGTH = 3, STRENGTH_MODIFIER = 4, DAMAGE_TO = 5 }
    local plotObj, cityObj, playerObj, unitObj

    local function prop(store, key) local v = store[key] return v end
    function plotObj(x, y)
        local plot = plotAt(W, x, y)
        if plot == nil then return nil end
        local p = {}
        function p:GetX() return x end
        function p:GetY() return y end
        function p:GetIndex() return y * GRID + x end
        function p:IsWater() return false end
        function p:IsMountain() return false end
        function p:IsImpassable() return false end
        function p:IsCity() return plot.district == 0 end
        function p:GetOwner() return plot.owner end
        function p:GetTerrainType() return plot.terrain end
        function p:GetFeatureType() return plot.feature end
        function p:GetResourceType() return plot.resource end
        function p:GetImprovementType() return plot.improvement end
        function p:GetDistrictType() return plot.district end
        function p:GetUnitCount() local n = 0 for _, u in pairs(W.units) do if u.alive and u.x == x and u.y == y then n = n + 1 end end return n end
        function p:SetProperty(k, v) plot.props[k] = v end
        function p:GetProperty(k) return prop(plot.props, k) end
        function p:GetYield(index)
            local culture = (plot.owner >= 0 and isEnya(W, plot.owner) and COLD[plot.terrain]) and 1 or 0
            local production = (plot.terrain == 4 and 1 or 0) + ((plot.owner >= 0 and isEnya(W, plot.owner) and COLD[plot.terrain]) and 1 or 0)
            if index == YIELD_INDEX.CULTURE then return culture end
            if index == YIELD_INDEX.PRODUCTION then return production end
            return 0
        end
        function p:GetAppeal()
            if plot.owner < 0 or not isEnya(W, plot.owner) then return 0 end
            for _, c in ipairs(W.players[plot.owner].cities) do
                if dist(x, y, c.x, c.y) <= 2 and (plotAt(W, c.x, c.y).props.TSOD_TALRONDE_ENYA_COLD or 0) >= 1 then return 2 end
            end
            return 0
        end
        return p
    end

    function cityObj(c)
        local v = {}
        function v:GetID() return c.id end
        function v:GetX() return c.x end
        function v:GetY() return c.y end
        function v:GetOwner() return c.owner end
        function v:GetPopulation() return c.pop end
        function v:AttachModifierByID(id) if id == "TSOD_TALRONDE_ENYA_PROBE_AMENITY_10" then c.mods.amenity = true else error("unknown modifier " .. id) end end
        function v:GetGrowth()
            local g = {}
            function g:GetAmenities() return c.amenities + (c.mods.amenity and 10 or 0) end
            function g:GetAmenitiesNeeded() return math.ceil(c.pop / 2) end
            return g
        end
        function v:GetYield(index)
            if index == YIELD_INDEX.CULTURE then return 2 + (isEnya(W, c.owner) and sanctOf(W, c) or 0) end
            return 3
        end
        function v:GetCulture()
            local cc = {}
            function cc:GetTourism() return (W.players[c.owner].mods.base and 40 or 0) + (isEnya(W, c.owner) and sanctOf(W, c) or 0) end
            return cc
        end
        function v:GetOwnedPlots()
            local list = {}
            for index, plot in pairs(W.plots) do
                local px, py = index % GRID, math.floor(index / GRID)
                if plot.owner == c.owner and dist(px, py, c.x, c.y) <= 2 then list[#list + 1] = plotObj(px, py) end
            end
            return list
        end
        function v:GetBuildQueue()
            local q = {}
            function q:CanProduce(hash)
                local p = W.players[c.owner]
                if hash == GAMEINFO.Projects["PROJECT_TSOD_TALRONDE_COMING_OF_AGE"].Hash then return p.techs.TECH_INDUSTRIALIZATION == true and not isEnya(W, c.owner) end
                return false
            end
            return q
        end
        return v
    end

    function unitObj(u)
        local v = {}
        function v:GetID() return u.id end
        function v:GetOwner() return u.owner end
        function v:GetX() return u.x end
        function v:GetY() return u.y end
        function v:GetDamage() return u.dmg end
        function v:SetDamage(n) u.dmg = n end
        function v:GetCombat() return 20 end
        function v:GetComponentID() return { id = u.id } end
        function v:GetAbility()
            local a = {}
            function a:GetAbilityCount(name) return (name == "ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD" and isEnya(W, u.owner)) and 1 or 0 end
            return a
        end
        return v
    end

    function playerObj(pid)
        local p = W.players[pid]
        local v = {}
        function v:GetID() return pid end
        function v:IsAlive() return true end
        function v:IsMajor() return true end
        function v:SetProperty(k, val) p.props[k] = val end
        function v:GetProperty(k) return p.props[k] end
        function v:AttachModifierByID(id)
            local map = { TSOD_TALRONDE_ENYA_PROBE_BASE_TOURISM = "base", TSOD_TALRONDE_ENYA_PROBE_PCT_25 = "pct", TSOD_TALRONDE_ENYA_PROBE_GATE_PCT = "gate" }
            if map[id] == nil then error("unknown modifier " .. id) end
            p.mods[map[id]] = true
        end
        function v:GetCities()
            local c = {}
            function c:GetCount() return #p.cities end
            function c:GetCapitalCity() return p.cities[1] and cityObj(p.cities[1]) or nil end
            function c:FindID(id) return p.cities[id + 1] and cityObj(p.cities[id + 1]) or nil end
            function c:Members() local i = 0 return function() i = i + 1 if p.cities[i] then return i - 1, cityObj(p.cities[i]) end end end
            function c:IsValidFoundLocation(x, y)
                local plot = plotAt(W, x, y)
                if plot == nil or plot.district ~= -1 then return false end
                for _, other in pairs(W.players) do for _, city in ipairs(other.cities) do if dist(x, y, city.x, city.y) < 3 then return false end end end
                return true
            end
            function c:Create(x, y) return cityObj(S.found(W, pid, x, y)) end
            return c
        end
        function v:GetDiplomacy()
            local d = {}
            function d:SetHasMet(o) p.met[o] = true end
            function d:HasMet(o) return p.met[o] == true end
            function d:IsAtWarWith(o) return p.war[o] == true end
            function d:DeclareWarOn(o) p.war[o] = true W.players[o].war[pid] = true end
            if state == "ui" then
                function d:HasOpenBordersFrom() return false end
            end
            return d
        end
        function v:GetTechs()
            local t = {}
            function t:HasTech(i) return p.techs[GAMEINFO.Technologies[i].TechnologyType] == true end
            function t:SetTech(i, on) if state ~= "gp" then error("gameplay only") end p.techs[GAMEINFO.Technologies[i].TechnologyType] = on end
            return t
        end
        function v:GetUnits()
            local u = {}
            function u:FindID(id) local unit = W.units[id] return (unit and unit.alive and unit.owner == pid) and unitObj(unit) or nil end
            return u
        end
        if state == "ui" then
            function v:GetStats() return { GetTourism = function() return tourism(W, pid) end } end
            function v:GetTrade() return { GetNumOutgoingRoutes = function() return 0 end } end
            function v:GetCulture()
                local c = {}
                function c:GetCultureYield() local n = 0 for _, city in ipairs(p.cities) do n = n + 2 + (isEnya(W, pid) and sanctOf(W, city) or 0) end return n end
                function c:GetTouristsTo() local n = 0 for a = 0, 3 do n = n + (W.tourists[a .. ":" .. pid] or 0) end return n end
                function c:GetStaycationers() return 0 end
                function c:GetTouristsFrom(o) return W.tourists[pid .. ":" .. o] or 0 end
                return c
            end
        else
            function v:GetCulture() return { GetCultureYield = function() return 0 end } end
            function v:GetStats() return {} end
        end
        return v
    end

    E.Players = setmetatable({}, { __index = function(_, k) return W.players[k] and playerObj(k) or nil end })
    E.PlayerConfigurations = setmetatable({}, { __index = function(_, k) return W.players[k] and { GetLeaderTypeName = function() return W.players[k].leader end } or nil end })
    E.PlayerManager = { GetAliveMajors = function() local l = {} for i = 0, 3 do l[#l + 1] = playerObj(i) end return l end }
    E.Map = {
        GetPlot = plotObj, GetPlotCount = function() return GRID * GRID end,
        GetPlotByIndex = function(i) return plotObj(i % GRID, math.floor(i / GRID)) end,
        GetNeighborPlots = function(x, y, r)
            local l = {}
            for dy = -r, r do for dx = -r, r do
                if math.max(math.abs(dx), math.abs(dy)) <= r and (dx ~= 0 or dy ~= 0) then local p = plotObj(x + dx, y + dy) if p then l[#l + 1] = p end end
            end end
            return l
        end,
        GetCityPlots = function() return { GetPurchasedPlots = function(_, city) local l = {} for _, p in ipairs(city:GetOwnedPlots()) do l[#l + 1] = p:GetIndex() end return l end } end,
    }
    E.Game = {
        GetCurrentGameTurn = function() return W.turn end,
        GetProperty = function(a, b) local key = b or a return W.props[key] end,
        SetProperty = function(_, k, v) W.props[k] = v end,
    }
    E.TerrainBuilder = { SetTerrainType = function(plot, index) W.plots[plot:GetIndex()].terrain = index end }
    E.UnitManager = {
        InitUnit = function(pid, unitType, x, y)
            local id = W.nextUnit
            W.nextUnit = id + 1
            W.units[id] = { id = id, owner = pid, type = unitType, x = x, y = y, dmg = 0, alive = true }
            return unitObj(W.units[id])
        end,
        Kill = function(v) W.units[v:GetID()].alive = false end,
    }
    E.CombatManager = {
        SimulateAttackVersus = function(a, d)
            local ua, ud = W.units[a.id], W.units[d.id]
            local function mod(u) return (isEnya(W, u.owner) and plotAt(W, u.x, u.y).owner == u.owner) and 5 or 0 end
            local R = E.CombatResultParameters
            return { [R.ATTACKER] = { [R.COMBAT_STRENGTH] = 20, [R.STRENGTH_MODIFIER] = mod(ua), [R.DAMAGE_TO] = 30 },
                [R.DEFENDER] = { [R.COMBAT_STRENGTH] = 20, [R.STRENGTH_MODIFIER] = mod(ud), [R.DAMAGE_TO] = 30 } }
        end,
    }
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
    local statePath = os.getenv("STANDIN_STATE") or "/tmp/enya_standin_state.lua"
    local logPath = os.getenv("LUALOG") or "/tmp/enya_standin_Lua.log"
    local f = io.open(statePath, "r")
    local W
    if f then
        W = loadstring("return " .. f:read("*a"))()
        f:close()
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
    elseif arg[3]:match("enya_endturn%.lua$") then
        S.endTurn(W)
        lines = { "TSODTL_PROBE eend part=endturn turn=" .. W.turn .. " request=true" }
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
