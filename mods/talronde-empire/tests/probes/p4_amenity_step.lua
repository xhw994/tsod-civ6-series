-- P4 amenities by population: ChangePopulation(+1) up to 16, then print the gameplay view of amenities and happiness.
-- State: GameCore_Tuner. Precondition: any probe city (the snow city or a normal one); record level 1 first with p_read_city.lua.
-- Repeat 15 times, reading the UI side (GetAmenitiesNeeded is UI-only) one second after each step:
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p4_amenity_step.lua --timeout 30
--   tuner_client.py run InGame mods/talronde-empire/tests/probes/p_read_city.lua --timeout 30
-- Output: TSODTL_PROBE P4 step=pop<n> src=GP pop=.. amenities=.. happiness=.. housing=..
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

local MAXPOP = 16
local city = pickCity()
if city == nil then
    emit("P4", "step", "pop", "err", "no_city")
    return
end
local pop = city:GetPopulation()
if pop < MAXPOP then
    city:ChangePopulation(1)
    pop = city:GetPopulation()
end
local g = city:GetGrowth()
setProp("TSODTL_LABEL", "P4:pop" .. pop)
emit("P4", "step", "pop" .. pop, "src", "GP", "pop", pop, "amenities", call(g, "GetAmenities"),
    "happiness", call(g, "GetHappiness"), "needed", call(g, "GetAmenitiesNeeded"), "housing", call(g, "GetHousing"),
    "fromLuxuries", call(g, "GetAmenitiesFromLuxuries"), "fromEntertainment", call(g, "GetAmenitiesFromEntertainment"),
    "fromCivics", call(g, "GetAmenitiesFromCivics"))
