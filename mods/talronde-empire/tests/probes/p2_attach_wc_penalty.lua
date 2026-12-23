-- P2 growth modifier stacking: attach the official WC_RES_CITY_GROWTH_PENALTY (-20 growth) to the player, one more copy per run.
-- State: GameCore_Tuner. Precondition: the probe city (TSODTL_CITY_ID) on a fresh save; run it 5 times.
-- Run, then read the six growth modifiers and the surplus (wait one second between the two):
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p2_attach_wc_penalty.lua --timeout 30
--   tuner_client.py run InGame mods/talronde-empire/tests/probes/p_read_city.lua --timeout 30
-- Output: TSODTL_PROBE P2 step=wc<n> src=GP ok=true attached=<n> surplus=.. overall=.. (nomethod: UI-only)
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

local city, player = pickCity()
if city == nil then
    emit("P2", "step", "wc", "err", "no_city")
    return
end
local n = (prop("TSODTL_P2_WC") or 0) + 1
local ok, err = pcall(function() player:AttachModifierByID("WC_RES_CITY_GROWTH_PENALTY") end)
if ok then setProp("TSODTL_P2_WC", n) end
setProp("TSODTL_LABEL", "P2:wc" .. n)
local g = city:GetGrowth()
emit("P2", "step", "wc" .. n, "src", "GP", "ok", ok, "err", ok and "none" or err, "attached", n,
    "surplus", call(g, "GetFoodSurplus"), "overall", call(g, "GetOverallGrowthModifier"))
