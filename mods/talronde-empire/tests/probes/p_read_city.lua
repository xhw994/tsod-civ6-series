-- Shared city reader: growth, growth modifiers, amenities, loyalty, yields and religion of the probe city. State: InGame
-- (also runs in GameCore_Tuner; UI-only methods then print nomethod). Used after the steps of P1, P2, P3, P4 and P5.
-- Precondition: the probe city (game property TSODTL_CITY_ID) or the capital of player 0.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/p_read_city.lua --timeout 30
-- Output: TSODTL_PROBE <id> step=<step> part=growth|gmod|amenity|loyalty|yield|religion ... ; id and step come from the
-- game property TSODTL_LABEL ("P2:wc3") that the last step file wrote.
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
local function pickCity()
    local player = Players[prop("TSODTL_PLAYER") or 0]
    if player == nil then return nil, nil end
    local cities, city = player:GetCities(), nil
    local want = prop("TSODTL_CITY_ID")
    if want ~= nil then city = cities:FindID(want) end
    if city == nil then city = cities:GetCapitalCity() end
    if city == nil then for _, c in cities:Members() do city = c break end end
    return city, player
end

local STATE = (type(UI) == "table" and type(UI.RequestAction) == "function") and "InGame" or "GameCore_Tuner"
local label = prop("TSODTL_LABEL") or "PR:read"
local id, step = label:match("^([^:]+):?(.*)$")
local city = pickCity()
if city == nil then
    emit(id, "step", step, "state", STATE, "err", "no_city")
    return
end
local g = city:GetGrowth()
local ident = city:GetCulturalIdentity()
local cult = city:GetCulture()
local rel = city:GetReligion()
local turn = Game.GetCurrentGameTurn()
local function happinessName(h)
    local ok, r = pcall(function() return GameInfo.Happinesses[h].HappinessType end)
    if ok and r ~= nil then return r end
    return h
end

emit(id, "step", step, "part", "growth", "state", STATE, "turn", turn, "city", city:GetID(), "pop", city:GetPopulation(),
    "food", call(g, "GetFood"), "threshold", call(g, "GetGrowthThreshold"), "surplus", call(g, "GetFoodSurplus"),
    "foodYield", city:GetYield(YieldTypes.FOOD), "turnsGrow", call(g, "GetTurnsUntilGrowth"),
    "turnsStarve", call(g, "GetTurnsUntilStarvation"))
emit(id, "step", step, "part", "gmod", "state", STATE, "overall", call(g, "GetOverallGrowthModifier"),
    "housingMod", call(g, "GetHousingGrowthModifier"), "happinessMod", call(g, "GetHappinessGrowthModifier"),
    "loyaltyMod", call(g, "GetLoyaltyGrowthModifier"), "occupationMod", call(g, "GetOccupationGrowthModifier"),
    "otherMod", call(g, "GetOtherGrowthModifier"), "housing", call(g, "GetHousing"))
local happy = call(g, "GetHappiness")
emit(id, "step", step, "part", "amenity", "state", STATE, "amenities", call(g, "GetAmenities"),
    "needed", call(g, "GetAmenitiesNeeded"), "happiness", happy, "happinessType", happinessName(happy),
    "fromLuxuries", call(g, "GetAmenitiesFromLuxuries"), "fromEntertainment", call(g, "GetAmenitiesFromEntertainment"),
    "fromCivics", call(g, "GetAmenitiesFromCivics"), "fromReligion", call(g, "GetAmenitiesFromReligion"))
emit(id, "step", step, "part", "loyalty", "state", STATE, "loyalty", call(ident, "GetLoyalty"),
    "perTurn", call(ident, "GetLoyaltyPerTurn"), "level", call(ident, "GetLoyaltyLevel"),
    "maxLoyalty", call(ident, "GetMaxLoyalty"))
emit(id, "step", step, "part", "yield", "state", STATE, "production", city:GetYield(YieldTypes.PRODUCTION),
    "gold", city:GetYield(YieldTypes.GOLD), "science", city:GetYield(YieldTypes.SCIENCE),
    "culture", city:GetYield(YieldTypes.CULTURE), "faith", city:GetYield(YieldTypes.FAITH),
    "tourism", call(cult, "GetTourism"))
local fields, n = {}, 0
local function add(k, v)
    fields[n + 1], fields[n + 2], n = k, v, n + 2
end
add("step", step) add("part", "religion") add("state", STATE)
add("majority", call(rel, "GetMajorityReligion"))
add("totalPressure", call(rel, "GetTotalPressureOnCity"))
add("followersGP", call(rel, "GetNumFollowers"))
local entries = call(rel, "GetReligionsInCity")
if type(entries) == "table" then
    for i, e in ipairs(entries) do
        local keys = {}
        for k in pairs(e) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        for _, k in ipairs(keys) do add("r" .. i .. "_" .. k, e[k]) end
    end
end
emitList(id, fields, n)
