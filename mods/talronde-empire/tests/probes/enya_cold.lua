-- Enya cold lands (#77, T46): yields of snow and tundra plots and the appeal of Enya's cities. State: InGame (also runs in GameCore_Tuner). Status: probe, not yet run in game.
-- Precondition: enya_setup.lua world ran; for the paired reading also enya_setup.lua samples (four terrain samples on Enya's capital land and on the first foreign capital's land,
--   Game property TSODTL_ENYA_SAMPLES). TSODTL_ENYA_LABEL names the reading.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/enya_cold.lua --timeout 30
-- Rows (all carry label=):
--   part=sample   one row per sample plot: owner, terrain, the six yields (Plot:GetYield) and the appeal (Plot:GetAppeal)
--   part=pair     per terrain: the Enya plot against the foreign plot of the same terrain: cultureDiff, productionDiff (Enya minus foreign), the expected +1 and +1 of Core/TsoDTL_Enya.sql
--                 (TUNING comment there), foodDiff and the other yields (expected 0)
--   part=scan     natural plots: for owner class enya or other and each cold terrain, the plots with no feature, resource, improvement or district: count and the min and max of
--                 culture and production (Enya's range should sit one above the others' when both exist)
--   part=appeal   every city of Enya: the plot property cold (1 on snow or tundra city centers), the appeal of the center plot, the mean appeal of the plots the city owns;
--                 read it once as it is and, with enya_setup.lua cold_flag A1=<city> A2=0 / 1, once per flag value: the mean should differ by the appeal amount (+2) of the modifier
-- Judge: pair rows with cultureOk=true and productionOk=true and every other yield diff 0; appeal mean differs by 2 between flag 0 and flag 1 (the modifier is city-wide, gated by the flag).
-- Output: TSODTL_PROBE enyac label=.. part=sample|pair|scan|appeal ...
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
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end

local function ownedPlots(city)
    local list = {}
    local ok, plots = pcall(function() return Map.GetCityPlots():GetPurchasedPlots(city) end)
    if not ok or type(plots) ~= "table" then ok, plots = pcall(function() return city:GetOwnedPlots() end) end
    for _, v in ipairs(ok and type(plots) == "table" and plots or {}) do
        local plot = type(v) == "number" and Map.GetPlotByIndex(v) or v
        if plot ~= nil then list[#list + 1] = plot end
    end
    return list
end

local ID = "enyac"
local label = prop("TSODTL_ENYA_LABEL") or "unlabeled"
local E = prop("TSODTL_ENYA_P")
if E == nil then emit(ID, "label", label, "part", "sample", "err", "no_enya_run_enya_setup_world") return end

local YIELDS = { "FOOD", "PRODUCTION", "GOLD", "SCIENCE", "CULTURE", "FAITH" }
local function yieldsOf(plot)
    local out = {}
    for k, name in ipairs(YIELDS) do out[k] = call(plot, "GetYield", YieldTypes[name]) end
    return out
end
local function terrainOf(plot)
    local row = GameInfo.Terrains[plot:GetTerrainType()]
    return row and row.TerrainType or "unknown"
end

-- paired samples
local byTerrain = {}
local samples = prop("TSODTL_ENYA_SAMPLES")
for owner, index in tostring(samples or ""):gmatch("(%d+):(%d+)") do
    local plot = Map.GetPlotByIndex(tonumber(index))
    if plot ~= nil then
        local y, terrain = yieldsOf(plot), terrainOf(plot)
        local isEnya = tonumber(owner) == E
        emit(ID, "label", label, "part", "sample", "owner", owner, "enya", isEnya, "plot", tonumber(index), "terrain", terrain, "realOwner", plot:GetOwner(),
            "food", y[1], "production", y[2], "gold", y[3], "science", y[4], "culture", y[5], "faith", y[6], "appeal", call(plot, "GetAppeal"))
        byTerrain[terrain] = byTerrain[terrain] or {}
        byTerrain[terrain][isEnya and "enya" or "other"] = y
    end
end
for terrain, pair in pairs(byTerrain) do
    if pair.enya ~= nil and pair.other ~= nil then
        local d = {}
        for k = 1, #YIELDS do d[k] = (pair.enya[k] or 0) - (pair.other[k] or 0) end
        emit(ID, "label", label, "part", "pair", "terrain", terrain, "cultureDiff", d[5], "cultureOk", d[5] == 1, "productionDiff", d[2], "productionOk", d[2] == 1,
            "foodDiff", d[1], "goldDiff", d[3], "scienceDiff", d[4], "faithDiff", d[6])
    end
end

-- natural cold plots, grouped by owner class
local cold = { TERRAIN_SNOW = true, TERRAIN_SNOW_HILLS = true, TERRAIN_TUNDRA = true, TERRAIN_TUNDRA_HILLS = true }
local groups = {}
for i = 0, Map.GetPlotCount() - 1 do
    local plot = Map.GetPlotByIndex(i)
    local owner = plot:GetOwner()
    local terrain = terrainOf(plot)
    if owner >= 0 and cold[terrain] and not plot:IsCity() and plot:GetFeatureType() == -1 and plot:GetResourceType() == -1
        and plot:GetImprovementType() == -1 and plot:GetDistrictType() == -1 then
        local key = (owner == E and "enya" or "other") .. "/" .. terrain
        local g = groups[key]
        local y = yieldsOf(plot)
        if g == nil then
            g = { n = 0, cMin = 99, cMax = -99, pMin = 99, pMax = -99 }
            groups[key] = g
        end
        g.n = g.n + 1
        if type(y[5]) == "number" then g.cMin, g.cMax = math.min(g.cMin, y[5]), math.max(g.cMax, y[5]) end
        if type(y[2]) == "number" then g.pMin, g.pMax = math.min(g.pMin, y[2]), math.max(g.pMax, y[2]) end
    end
end
local keys = {}
for k in pairs(groups) do keys[#keys + 1] = k end
table.sort(keys)
for _, k in ipairs(keys) do
    local g = groups[k]
    emit(ID, "label", label, "part", "scan", "group", k, "n", g.n, "cultureMin", g.cMin, "cultureMax", g.cMax, "productionMin", g.pMin, "productionMax", g.pMax)
end

-- appeal of Enya's cities
for _, city in Players[E]:GetCities():Members() do
    local center = Map.GetPlot(city:GetX(), city:GetY())
    local sum, n = 0, 0
    for _, p in ipairs(ownedPlots(city)) do
        local a = call(p, "GetAppeal")
        if type(a) == "number" then sum, n = sum + a, n + 1 end
    end
    emit(ID, "label", label, "part", "appeal", "city", city:GetID(), "terrain", terrainOf(center), "cold", call(center, "GetProperty", "TSOD_TALRONDE_ENYA_COLD"),
        "centerAppeal", call(center, "GetAppeal"), "ownedPlots", n, "meanAppeal", n > 0 and sum / n or "nil")
end
