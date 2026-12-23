-- P8 save snapshot: per major player and city population, amenities, wonders, great works by class and tourism; per player yields.
-- State: InGame. Precondition: a loaded save (any turn) with the local player able to see all players' cities (reveal the
-- map or use an observer seat); great works are readable in the UI state only.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/p8_snapshot.lua --timeout 120
-- Output: TSODTL_PROBE P8 kind=city player=.. city=.. pop=.. amenities=.. needed=.. happiness=.. worldWonders=.. naturalWonders=..
--   relics=.. artifacts=.. greatWorks=.. tourism=..   and   TSODTL_PROBE P8 kind=player player=.. gold=.. tourism=.. culture=..
--   faith=.. science=..   (relics, artifacts and greatWorks follow GreatWorkObjectType: RELIC, ARTIFACT, all the others)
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

local turn = Game.GetCurrentGameTurn()

local function purchased(city)
    local ok, plots = pcall(function() return Map.GetCityPlots():GetPurchasedPlots(city) end)
    if ok and type(plots) == "table" then return plots end
    ok, plots = pcall(function() return city:GetOwnedPlots() end)
    if ok and type(plots) == "table" then return plots end
    return {}
end

local function naturalWonders(city)
    local n = 0
    for _, v in ipairs(purchased(city)) do
        local plot = type(v) == "number" and Map.GetPlotByIndex(v) or v
        if plot ~= nil and plot:IsNaturalWonder() then n = n + 1 end
    end
    return n
end

local function buildingsAndWorks(city)
    local worlds, relics, artifacts, others = 0, 0, 0, 0
    local b = city:GetBuildings()
    for info in GameInfo.Buildings() do
        if b:HasBuilding(info.Index) then
            if info.IsWonder then worlds = worlds + 1 end
            local slots = call(b, "GetNumGreatWorkSlots", info.Index)
            if type(slots) == "number" then
                for s = 0, slots - 1 do
                    local gw = call(b, "GetGreatWorkInSlot", info.Index, s)
                    if type(gw) == "number" and gw ~= -1 then
                        local t = call(b, "GetGreatWorkTypeFromIndex", gw)
                        local row = type(t) == "number" and GameInfo.GreatWorks[t] or nil
                        local class = row and row.GreatWorkObjectType or "unknown"
                        if class == "GREATWORKOBJECT_RELIC" then relics = relics + 1
                        elseif class == "GREATWORKOBJECT_ARTIFACT" then artifacts = artifacts + 1
                        else others = others + 1 end
                    end
                end
            end
        end
    end
    return worlds, relics, artifacts, others
end

local nPlayers = 0
for _, player in ipairs(PlayerManager.GetAliveMajors()) do
    local pid = player:GetID()
    nPlayers = nPlayers + 1
    local cities, pop = 0, 0
    for _, city in player:GetCities():Members() do
        local g = city:GetGrowth()
        local happy = call(g, "GetHappiness")
        local happyName = happy
        local okName, name = pcall(function() return GameInfo.Happinesses[happy].HappinessType end)
        if okName then happyName = name end
        local worlds, relics, artifacts, others = buildingsAndWorks(city)
        cities, pop = cities + 1, pop + city:GetPopulation()
        emit("P8", "kind", "city", "turn", turn, "player", pid, "city", city:GetName(), "id", city:GetID(),
            "pop", city:GetPopulation(), "amenities", call(g, "GetAmenities"), "needed", call(g, "GetAmenitiesNeeded"),
            "happiness", happyName, "worldWonders", worlds, "naturalWonders", naturalWonders(city), "relics", relics,
            "artifacts", artifacts, "greatWorks", others, "tourism", call(city:GetCulture(), "GetTourism"))
    end
    emit("P8", "kind", "player", "turn", turn, "player", pid, "leader", PlayerConfigurations[pid]:GetLeaderTypeName(),
        "cities", cities, "pop", pop, "gold", call(player:GetTreasury(), "GetGoldYield"),
        "maintenance", call(player:GetTreasury(), "GetTotalMaintenance"), "tourism", call(player:GetStats(), "GetTourism"),
        "culture", call(player:GetCulture(), "GetCultureYield"), "faith", call(player:GetReligion(), "GetFaithYield"),
        "science", call(player:GetTechs(), "GetScienceYield"), "score", player:GetScore())
end
emit("P8", "kind", "summary", "turn", turn, "players", nPlayers)
