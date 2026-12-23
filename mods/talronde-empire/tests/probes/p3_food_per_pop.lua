-- P3 no starvation: attach TSOD_TALRONDE_PROBE_FOOD_PER_POP (+2 food per population) to the player, then set the snow city
-- to its housing + 3 population, and arm p_turn_watch.lua for 3 turns (stop on the first population loss).
-- State: GameCore_Tuner. Precondition: the snow city from p1_setup_snow_city.lua; the probe harness mod enabled.
-- Expected: no population loss in the 3 turns. Then quick-save, reload, run p_read_city.lua: the surplus and the loss-free
-- result must hold after the load (the modifier is stored with the save).
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p3_food_per_pop.lua --timeout 30
--   tuner_client.py run InGame mods/talronde-empire/tests/probes/p_turn_watch.lua --timeout 30
-- Output: TSODTL_PROBE P3 step=fpp src=GP ok=true pop=.. housing=.. surplus=.. turnsStarve=..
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

local OVER = 3
local city, player = pickCity()
if city == nil then
    emit("P3", "step", "fpp", "err", "no_city")
    return
end
local ok, err = false, "already_attached"
if prop("TSODTL_P3_FPP") == nil then
    ok, err = pcall(function() player:AttachModifierByID("TSOD_TALRONDE_PROBE_FOOD_PER_POP") end)
    if ok then setProp("TSODTL_P3_FPP", 1) end
end
local g = city:GetGrowth()
local housing = call(g, "GetHousing")
if type(housing) == "number" then city:ChangePopulation(housing + OVER - city:GetPopulation()) end
setProp("TSODTL_LABEL", "P3:fpp")
setProp("TSODTL_WATCH_MAX", 3)
setProp("TSODTL_WATCH_DROPS", 1)
emit("P3", "step", "fpp", "src", "GP", "ok", ok, "err", ok and "none" or err, "pop", city:GetPopulation(), "housing", housing,
    "surplus", call(g, "GetFoodSurplus"), "food", call(g, "GetFood"), "turnsStarve", call(g, "GetTurnsUntilStarvation"),
    "foodYield", city:GetYield(YieldTypes.FOOD))
