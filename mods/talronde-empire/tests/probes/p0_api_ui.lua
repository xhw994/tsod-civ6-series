-- P0 interface presence in the UI state. State: InGame.
-- Precondition: a running match with at least one city of player 0.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/p0_api_ui.lua --timeout 30
-- Output: TSODTL_PROBE P0 state=InGame obj=<object> method=<name> type=<function|nil|noobj>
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
-- some getters exist in one state only: a missing one reads as nil
local function call(o, name)
    if type(o[name]) ~= "function" then return nil end
    return o[name](o)
end

local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function pickCity()
    local player = Players[prop("TSODTL_PLAYER") or 0]
    if player == nil then return nil, nil end
    local cities, city = call(player, "GetCities"), nil
    local want = prop("TSODTL_CITY_ID")
    if want ~= nil then city = cities:FindID(want) end
    if city == nil then city = cities:GetCapitalCity() end
    if city == nil then for _, c in cities:Members() do city = c break end end
    return city, player
end

local STATE = "InGame"
local city, player = pickCity()
local objs = {}
if city ~= nil then
    objs.City = city
    objs.CityGrowth = call(city, "GetGrowth")
    objs.CityBuildings = call(city, "GetBuildings")
    objs.CityCulture = call(city, "GetCulture")
    objs.CityCulturalIdentity = call(city, "GetCulturalIdentity")
    objs.CityReligion = call(city, "GetReligion")
end
if player ~= nil then
    objs.Player = player
    objs.PlayerCulture = call(player, "GetCulture")
    objs.PlayerStats = call(player, "GetStats")
    objs.PlayerTreasury = call(player, "GetTreasury")
    objs.PlayerReligion = call(player, "GetReligion")
    objs.PlayerTechs = call(player, "GetTechs")
    objs.PlayerCities = call(player, "GetCities")
end
local checks = {
    { "CityGrowth", "GetAmenitiesNeeded" }, { "CityGrowth", "GetAmenities" }, { "CityGrowth", "GetHappiness" },
    { "CityGrowth", "GetGrowthThreshold" }, { "CityGrowth", "GetFood" }, { "CityGrowth", "GetFoodSurplus" },
    { "CityGrowth", "GetTurnsUntilStarvation" }, { "CityGrowth", "GetTurnsUntilGrowth" }, { "CityGrowth", "GetHousing" },
    { "CityGrowth", "GetOverallGrowthModifier" }, { "CityGrowth", "GetHousingGrowthModifier" },
    { "CityGrowth", "GetHappinessGrowthModifier" }, { "CityGrowth", "GetOtherGrowthModifier" },
    { "CityGrowth", "GetOccupationGrowthModifier" }, { "CityGrowth", "GetLoyaltyGrowthModifier" },
    { "CityBuildings", "GetGreatWorkInSlot" }, { "CityBuildings", "GetNumGreatWorkSlots" },
    { "CityBuildings", "GetGreatWorkTypeFromIndex" }, { "CityBuildings", "HasBuilding" },
    { "CityCulture", "GetTourism" }, { "PlayerStats", "GetTourism" }, { "PlayerCulture", "GetTourismAt" },
    { "PlayerCulture", "GetCultureYield" }, { "PlayerTreasury", "GetGoldYield" }, { "PlayerReligion", "GetFaithYield" },
    { "PlayerTechs", "GetScienceYield" }, { "CityCulturalIdentity", "GetLoyalty" },
    { "CityCulturalIdentity", "GetLoyaltyPerTurn" },
    { "City", "ChangePopulation" }, { "City", "AttachModifierByID" }, { "City", "GetOwnedPlots" }, { "City", "GetYield" },
    { "Player", "AttachModifierByID" }, { "PlayerCities", "Create" }, { "PlayerCities", "IsValidFoundLocation" },
    { "CityReligion", "AddReligiousPressure" }, { "CityReligion", "GetReligionsInCity" },
    { "CityReligion", "GetTotalPressureOnCity" }, { "CityReligion", "GetNumFollowers" },
}
for _, c in ipairs(checks) do
    local o = objs[c[1]]
    emit("P0", "state", STATE, "obj", c[1], "method", c[2], "type", o ~= nil and type(o[c[2]]) or "noobj")
end
local statics = {
    { "UI", UI, "RequestAction" }, { "UI", UI, "GetHeadSelectedCity" }, { "Network", Network, "SaveGame" },
    { "Events", Events, "LocalPlayerTurnBegin" }, { "Events", Events, "CityPopulationChanged" },
    { "CombatManager", CombatManager, "SimulateAttackVersus" }, { "UnitManager", UnitManager, "InitUnit" },
    { "UnitManager", UnitManager, "Kill" }, { "Game", Game, "GetProperty" }, { "Game", Game, "SetProperty" },
    { "Game", Game, "GetReligion" }, { "Map", Map, "GetCityPlots" }, { "Map", Map, "GetNeighborPlots" },
    { "Map", Map, "GetPlotByIndex" }, { "PlayerManager", PlayerManager, "GetAliveMajors" },
}
for _, s in ipairs(statics) do
    emit("P0", "state", STATE, "obj", s[1], "method", s[3], "type", s[2] ~= nil and type(s[2][s[3]]) or "noobj")
end
for _, g in ipairs({ "UI", "Events", "GameEvents", "LuaEvents", "ContextPtr", "Network", "AutoplayManager", "GameInfo",
    "Locale", "CityManager", "YieldTypes", "CombatResultParameters", "WarTypes" }) do
    emit("P0", "state", STATE, "obj", "global", "method", g, "type", type(select(2, pcall(loadstring("return " .. g)))))
end
emit("P0", "state", STATE, "obj", "sample", "method", "city", "type", city ~= nil and "present" or "none",
    "turn", Game.GetCurrentGameTurn())
