-- P1 population ladder, one step: ChangePopulation(+1) up to 10, then print what the gameplay state can read. State: GameCore_Tuner.
-- Precondition: the snow city from p1_setup_snow_city.lua (or any city; set TSODTL_CITY_ID with Game:SetProperty).
-- Run level 1 first with p_read_city.lua, then repeat 9 times (wait one second between the two):
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p1_pop_step.lua --timeout 30
--   tuner_client.py run InGame mods/talronde-empire/tests/probes/p_read_city.lua --timeout 30
-- Output: TSODTL_PROBE P1 step=pop<n> src=GP threshold=.. surplus=.. food=.. turnsStarve=.. (nomethod: the method is UI-only)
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

local MAXPOP = 10
local city = pickCity()
if city == nil then
    emit("P1", "step", "pop", "err", "no_city")
    return
end
local pop = city:GetPopulation()
if pop < MAXPOP then
    city:ChangePopulation(1)
    pop = city:GetPopulation()
end
local g = city:GetGrowth()
setProp("TSODTL_LABEL", "P1:pop" .. pop)
emit("P1", "step", "pop" .. pop, "src", "GP", "pop", pop, "threshold", call(g, "GetGrowthThreshold"),
    "surplus", call(g, "GetFoodSurplus"), "food", call(g, "GetFood"), "turnsStarve", call(g, "GetTurnsUntilStarvation"),
    "turnsGrow", call(g, "GetTurnsUntilGrowth"), "foodYield", city:GetYield(YieldTypes.FOOD), "housing", call(g, "GetHousing"))
