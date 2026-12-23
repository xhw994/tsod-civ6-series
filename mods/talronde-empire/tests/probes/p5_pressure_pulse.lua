-- P5 religious pressure pulses: AddReligiousPressure(8, religion, x, owner) with x = 100, 300, 1000, one more pulse per run.
-- Arguments follow the official Khmer scenario (Indonesia_KhmerScenario IndonesiaKhmerScenario.lua: 300 per influence token).
-- State: GameCore_Tuner. Precondition: a religion is founded; the probe city (TSODTL_CITY_ID) follows no or another religion.
-- Run, read with p_read_city.lua (InGame, part=religion), run the next pulse; wait one turn between pulses if the totals change per turn:
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p5_pressure_pulse.lua --timeout 30
--   tuner_client.py run InGame mods/talronde-empire/tests/probes/p_read_city.lua --timeout 30
-- Output: TSODTL_PROBE P5 step=pulse<x> src=GP ok=true religion=.. owner=.. followers=..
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

local AMOUNTS = { 100, 300, 1000 }
local city, player = pickCity()
if city == nil then
    emit("P5", "step", "pulse", "err", "no_city")
    return
end
local stage = (prop("TSODTL_P5_PULSE") or 0) + 1
local x = AMOUNTS[stage]
if x == nil then
    emit("P5", "step", "pulse", "err", "all_pulses_done")
    return
end
local religion = call(player:GetReligion(), "GetReligionTypeCreated")
if type(religion) ~= "number" or religion < 0 then
    for _, r in pairs(Game.GetReligion():GetReligions()) do
        religion = r.Religion
        break
    end
end
local rel = city:GetReligion()
local ok, err = pcall(function() rel:AddReligiousPressure(8, religion, x, player:GetID()) end)
if ok then setProp("TSODTL_P5_PULSE", stage) end
setProp("TSODTL_LABEL", "P5:pulse" .. x)
emit("P5", "step", "pulse" .. x, "src", "GP", "ok", ok, "err", ok and "none" or err, "religion", religion,
    "owner", player:GetID(), "followers", call(rel, "GetNumFollowers"), "majority", call(rel, "GetMajorityReligion"))
