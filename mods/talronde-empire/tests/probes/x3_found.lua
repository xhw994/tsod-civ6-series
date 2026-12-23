-- X3 city-name pool: found cities for one player in a row and print every name with its place in the pool. State: GameCore_Tuner.
-- Precondition: fresh game with TSODTalrondeEggsProbe enabled; the player is a CIVILIZATION_AMERICA (RandomCityNameDepth 1),
-- CIVILIZATION_ENGLAND (5) or CIVILIZATION_FRANCE (10) leader, whose pool the harness replaces by the 20 Talronde names with the
-- capital as name 001; a map with room for count more cities (Pangaea small holds about 40). Game properties (set before the call, e.g.
-- tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X3_PLAYER", 1)'): TSODTL_X3_PLAYER (default the local player),
-- TSODTL_X3_COUNT (default 24; 0 only reports the cities that exist, used after x3_settle.lua).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x3_found.lua --timeout 120
-- Judge: part=found rows in order. rank = place of the taken name among the pool names still unused (1 = the first free name).
--   depth 1 should give rank 1 every time; a larger depth shows which ranks are drawn. inPool=false marks the first name taken after the
--   pool is used up; part=summary has exhaustedAt (city number) and the raw tags of the overflow names.
-- Output: TSODTL_PROBE x3 part=pool|existing|found|summary civ=.. depth=.. n=.. name=.. poolIdx=.. rank=.. inPool=..
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emitList(id, a, n)
    local parts = {}
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. id .. " " .. table.concat(parts, " "))
end
local function emit(id, ...) emitList(id, { ... }, select("#", ...)) end
local function call(obj, name, ...)
    if obj == nil then return "noobj" end
    local f = obj[name]
    if type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR" end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = prop("TSODTL_X3_PLAYER") or Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local count = prop("TSODTL_X3_COUNT")
if count == nil then count = 24 end
local player = Players[pid]
local cities = player:GetCities()

local civ
local okC, r = pcall(function() return PlayerConfigurations[pid]:GetCivilizationTypeName() end)
if okC and r ~= nil then
    civ = r
else
    pcall(function() civ = GameInfo.Civilizations[player:GetCivilizationType()].CivilizationType end)
end
local depth
pcall(function() depth = GameInfo.Civilizations[civ].RandomCityNameDepth end)

-- the pool in the order the rows were inserted (SortIndex, then ID)
local pool, index = {}, {}
for row in GameInfo.CityNames() do
    if row.CivilizationType == civ then
        pool[#pool + 1] = { tag = row.CityName, sort = row.SortIndex or 0, id = row.ID or #pool }
    end
end
table.sort(pool, function(a, b)
    if a.sort ~= b.sort then return a.sort < b.sort end
    return a.id < b.id
end)
for i, e in ipairs(pool) do index[e.tag] = i end
emit("x3", "part", "pool", "player", pid, "civ", civ, "depth", depth, "size", #pool, "first", pool[1] and pool[1].tag,
    "last", pool[#pool] and pool[#pool].tag)

local used, order, overflow = {}, {}, {}
local exhaustedAt, repeats, maxRank, notFirst = nil, 0, 0, 0

-- records the name of a city: pool position, rank among the unused names, reuse
local function note(city, n, part)
    local name = city:GetName()
    local at = index[name]
    local rank
    if at ~= nil then
        rank = 1
        for i = 1, at - 1 do
            if not used[pool[i].tag] then rank = rank + 1 end
        end
        if used[name] then repeats = repeats + 1 end
        used[name] = true
        order[#order + 1] = at
        if rank > maxRank then maxRank = rank end
        if rank ~= 1 then notFirst = notFirst + 1 end
    else
        overflow[#overflow + 1] = name
        if exhaustedAt == nil then exhaustedAt = n end
    end
    emit("x3", "part", part, "n", n, "city", city:GetID(), "x", city:GetX(), "y", city:GetY(), "name", name, "poolIdx", at,
        "rank", rank, "inPool", at ~= nil, "pop", city:GetPopulation())
end

-- cities that exist before this call, in creation order
local existing = {}
for _, c in cities:Members() do existing[#existing + 1] = c end
table.sort(existing, function(a, b) return a:GetID() < b:GetID() end)
for i, c in ipairs(existing) do note(c, i, "existing") end

local made = 0
if count > 0 then
    local capital = cities:GetCapitalCity() or existing[1]
    local cand = {}
    for i = 0, Map.GetPlotCount() - 1 do
        local p = Map.GetPlotByIndex(i)
        local owner = p:GetOwner()
        if not p:IsWater() and (owner == -1 or owner == pid) then
            local d = capital and Map.GetPlotDistance(capital:GetX(), capital:GetY(), p:GetX(), p:GetY()) or 0
            cand[#cand + 1] = { plot = p, d = d }
        end
    end
    table.sort(cand, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        return a.plot:GetIndex() < b.plot:GetIndex()
    end)
    for _ = 1, count do
        local site
        for _, e in ipairs(cand) do
            local p = e.plot
            local owner = p:GetOwner()
            if (owner == -1 or owner == pid) and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then site = p break end
        end
        if site == nil then
            emit("x3", "part", "found", "err", "no_site", "made", made)
            break
        end
        local city = cities:Create(site:GetX(), site:GetY())
        if city == nil then
            emit("x3", "part", "found", "err", "create_failed", "x", site:GetX(), "y", site:GetY(), "made", made)
            break
        end
        made = made + 1
        note(city, #existing + made, "found")
    end
end
setProp("TSODTL_LABEL", "x3:found")
emit("x3", "part", "summary", "player", pid, "civ", civ, "depth", depth, "poolSize", #pool, "existing", #existing, "made", made,
    "order", table.concat(order, ","), "maxRank", maxRank, "notFirstRank", notFirst, "reusedPoolNames", repeats,
    "exhaustedAt", exhaustedAt, "overflow", #overflow > 0 and table.concat(overflow, ",") or "none")
