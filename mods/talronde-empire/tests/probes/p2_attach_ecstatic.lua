-- P2 ecstatic city: attach TSOD_TALRONDE_PROBE_AMENITY_10 (+10 amenities, once) to the probe city. State: GameCore_Tuner.
-- Precondition: the probe harness mod is enabled; the city has low population (needed amenities below 10).
-- Run, then read with p_read_city.lua (InGame): happiness should read HAPPINESS_ECSTATIC and the growth modifier +20%.
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p2_attach_ecstatic.lua --timeout 30
-- Output: TSODTL_PROBE P2 step=ecstatic src=GP ok=true amenities=.. happiness=..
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

local city = pickCity()
if city == nil then
    emit("P2", "step", "ecstatic", "err", "no_city")
    return
end
local ok, err = pcall(function() city:AttachModifierByID("TSOD_TALRONDE_PROBE_AMENITY_10") end)
setProp("TSODTL_LABEL", "P2:ecstatic")
local g = city:GetGrowth()
emit("P2", "step", "ecstatic", "src", "GP", "ok", ok, "err", ok and "none" or err, "amenities", call(g, "GetAmenities"),
    "happiness", call(g, "GetHappiness"), "surplus", call(g, "GetFoodSurplus"))
