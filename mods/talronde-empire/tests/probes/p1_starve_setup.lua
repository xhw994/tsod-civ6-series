-- P1 starvation set-up: set the city to 6 population and arm p_turn_watch.lua for up to 30 turns or 2 population losses.
-- State: GameCore_Tuner. Precondition: the snow city from p1_setup_snow_city.lua (negative food surplus at 6 population).
-- Run, then start the watcher:
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p1_starve_setup.lua --timeout 30
--   tuner_client.py run InGame mods/talronde-empire/tests/probes/p_turn_watch.lua --timeout 30
-- Output: TSODTL_PROBE P1 step=starve6 src=GP ... (the per-turn lines come from p_turn_watch.lua)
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

local TARGET = 6
local city = pickCity()
if city == nil then
    emit("P1", "step", "starve6", "err", "no_city")
    return
end
city:ChangePopulation(TARGET - city:GetPopulation())
local g = city:GetGrowth()
setProp("TSODTL_LABEL", "P1:starve")
setProp("TSODTL_WATCH_MAX", 30)
setProp("TSODTL_WATCH_DROPS", 2)
emit("P1", "step", "starve6", "src", "GP", "pop", city:GetPopulation(), "surplus", call(g, "GetFoodSurplus"),
    "food", call(g, "GetFood"), "turnsStarve", call(g, "GetTurnsUntilStarvation"), "foodYield", city:GetYield(YieldTypes.FOOD),
    "housing", call(g, "GetHousing"))
