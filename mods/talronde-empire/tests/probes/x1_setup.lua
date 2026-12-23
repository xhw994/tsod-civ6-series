-- X1 setup (growth stop, way a): found 14 scenario cities for the local player and attach the stage-A modifiers. State: GameCore_Tuner.
-- Precondition: fresh game (modifiers cannot be detached) with TSODTalrondeEggsProbe enabled, a map with snow plots (Pangaea small).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x1_setup.lua --timeout 120
-- Then x1_watch.lua (InGame) reads every city for 6 turns; x1_stage.lua (GameCore_Tuner) moves to the next stage; see eggs_harness/RUN.txt.
-- Cities (id: site, pop, stop, state): C0 control without stop; K220/K120/K100 + E/H: stop 220/120/100 with ecstatic (E) or happy (H) city,
--   +20 food and +10 housing so a residual growth modifier shows; RSNOW/RNORM: shipped form on a snow city and a fertile city;
--   P6..P14: snow city of that population with stop 220 (no population loss under FOOD_PER_POP).
-- Output: TSODTL_PROBE x1 part=setup scn=.. city=.. terrain=.. pop=.. amenities=.. needed=.. score=.. lift=.. ; part=setup_done n=..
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

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local player = Players[pid]
local cities = player:GetCities()
if prop("TSODTL_X1_N") ~= nil then
    emit("x1", "part", "setup", "err", "already_set_up", "n", prop("TSODTL_X1_N"))
    return
end

-- id, site kind, population, stop value, amenity state (E ecstatic score>=5, H happy score 3..4), flat food and housing
local SCENARIOS = {
    { "C0",    "poor", 2, nil, "E", true,  true },
    { "K220E", "poor", 2, 220, "E", true,  true },
    { "K220H", "poor", 2, 220, "H", true,  true },
    { "K120E", "poor", 2, 120, "E", true,  true },
    { "K120H", "poor", 2, 120, "H", true,  true },
    { "K100E", "poor", 2, 100, "E", true,  true },
    { "K100H", "poor", 2, 100, "H", true,  true },
    { "RSNOW", "poor", 2, 220, "E", false, false },
    { "RNORM", "rich", 2, 220, "E", false, false },
    { "P6",    "poor", 6, 220, nil, false, false },
    { "P8",    "poor", 8, 220, nil, false, false },
    { "P10",   "poor", 10, 220, nil, false, false },
    { "P12",   "poor", 12, 220, nil, false, false },
    { "P14",   "poor", 14, 220, nil, false, false },
}
local AMENITY_TARGET = { E = 7, H = 3 }

local function terrainIndex(name) return GameInfo.Terrains[name].Index end
local snow, tundra = terrainIndex("TERRAIN_SNOW"), terrainIndex("TERRAIN_TUNDRA")
local grass, plains = terrainIndex("TERRAIN_GRASS"), terrainIndex("TERRAIN_PLAINS")

local function foodSum(plot, radius)
    local sum, seen = 0, {}
    for r = 1, radius do
        for _, p in ipairs(Map.GetNeighborPlots(plot:GetX(), plot:GetY(), r)) do
            local i = p:GetIndex()
            if not seen[i] then
                seen[i] = true
                sum = sum + p:GetYield(YieldTypes.FOOD)
            end
        end
    end
    return sum
end

-- poor: snow first, tundra second, fewest food around first; rich: grass and plains, most food around first
local poor, rich = {}, {}
for i = 0, Map.GetPlotCount() - 1 do
    local p = Map.GetPlotByIndex(i)
    local owner = p:GetOwner()
    if not p:IsWater() and (owner == -1 or owner == pid) and p:GetFeatureType() == -1 and p:GetResourceType() == -1 then
        local t = p:GetTerrainType()
        if t == snow or t == tundra then
            poor[#poor + 1] = { plot = p, rank = (t == snow) and 0 or 1, score = foodSum(p, 3) }
        elseif t == grass or t == plains then
            rich[#rich + 1] = { plot = p, rank = 0, score = foodSum(p, 2) }
        end
    end
end
table.sort(poor, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.score ~= b.score then return a.score < b.score end
    return a.plot:GetIndex() < b.plot:GetIndex()
end)
table.sort(rich, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.plot:GetIndex() < b.plot:GetIndex()
end)
emit("x1", "part", "sites", "poor", #poor, "rich", #rich, "player", pid)

local function pick(list)
    for _, e in ipairs(list) do
        local p = e.plot
        local owner = p:GetOwner()
        if (owner == -1 or owner == pid) and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then return e end
    end
end

local function attach(obj, id)
    local ok, err = pcall(function() obj:AttachModifierByID(id) end)
    return ok, err
end

-- adds the missing amenity points with one modifier per bit; returns the numbers it saw
local function lift(city, state)
    local g = city:GetGrowth()
    local before = call(g, "GetAmenities")
    local needed = math.ceil(city:GetPopulation() / 2)
    if type(before) ~= "number" then return { before = before, needed = needed, delta = "n/a" } end
    local score = before - needed
    local delta = AMENITY_TARGET[state] - score
    if state == "H" and score >= 3 and score <= 4 then delta = 0 end
    local res = { before = before, needed = needed, score = score, delta = delta, bits = "" }
    if delta < 0 then
        res.delta = "too_high"
        return res
    end
    for _, bit in ipairs({ 16, 8, 4, 2, 1 }) do
        if delta >= bit then
            local ok = attach(city, "TSOD_TALRONDE_EGGS_PROBE_AMENITY_" .. bit)
            res.bits = res.bits .. bit .. (ok and "" or "!") .. ","
            delta = delta - bit
        end
    end
    res.after = call(g, "GetAmenities")
    return res
end

local fpp, fppErr = attach(player, "TSOD_TALRONDE_EGGS_PROBE_FOOD_PER_POP")
emit("x1", "part", "setup", "scn", "player", "foodPerPop", fpp, "err", fpp and "none" or fppErr)

local made, missing = 0, {}
for _, s in ipairs(SCENARIOS) do
    local id, kind, pop, stop, state, flat, housing = s[1], s[2], s[3], s[4], s[5], s[6], s[7]
    local site = pick(kind == "poor" and poor or rich) or pick(kind == "poor" and rich or poor)
    if site == nil then
        missing[#missing + 1] = id
        emit("x1", "part", "setup", "scn", id, "err", "no_valid_site")
    else
        local plot = site.plot
        local city = cities:Create(plot:GetX(), plot:GetY())
        if city == nil then
            missing[#missing + 1] = id
            emit("x1", "part", "setup", "scn", id, "err", "create_failed", "x", plot:GetX(), "y", plot:GetY())
        else
            city:ChangePopulation(pop - city:GetPopulation())
            local okStop = "none"
            if stop ~= nil then okStop = attach(city, "TSOD_TALRONDE_EGGS_PROBE_STOP_" .. stop .. "_CITY") end
            local okFood = flat and attach(city, "TSOD_TALRONDE_EGGS_PROBE_FOOD_PLUS_20") or "none"
            local okHouse = housing and attach(city, "TSOD_TALRONDE_EGGS_PROBE_HOUSING_10") or "none"
            local lifted = state and lift(city, state) or {}
            made = made + 1
            setProp("TSODTL_X1_CITY_" .. made, city:GetID())
            setProp("TSODTL_X1_SCN_" .. made, id)
            setProp("TSODTL_X1_STOP_" .. made, stop or 0)
            setProp("TSODTL_X1_N", made)
            local g = city:GetGrowth()
            local okT, terrain = pcall(function() return GameInfo.Terrains[plot:GetTerrainType()].TerrainType end)
            if not okT then terrain = "unknown" end
            emit("x1", "part", "setup", "scn", id, "city", city:GetID(), "x", city:GetX(), "y", city:GetY(), "terrain", terrain,
                "foodTiles", site.score, "pop", city:GetPopulation(), "stop", stop or 0, "stopOk", okStop, "flatFood", okFood,
                "housing", okHouse, "state", state or "none", "amenities", lifted.before, "needed", lifted.needed,
                "score", lifted.score, "lift", lifted.delta, "bits", lifted.bits, "amenitiesAfter", lifted.after,
                "happiness", call(g, "GetHappiness"), "surplus", call(g, "GetFoodSurplus"), "foodYield", city:GetYield(YieldTypes.FOOD))
        end
    end
end
setProp("TSODTL_PLAYER", pid)
setProp("TSODTL_X1_STAGE", "A")
setProp("TSODTL_LABEL", "x1:setup")
emit("x1", "part", "setup_done", "n", made, "missing", #missing > 0 and table.concat(missing, ",") or "none", "stage", "A",
    "turn", Game.GetCurrentGameTurn())
