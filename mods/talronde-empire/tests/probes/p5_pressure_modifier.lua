-- P5 pressure modifiers: attach TSOD_TALRONDE_PROBE_PRESSURE_50, then _100 (one per run) to the probe city.
-- State: GameCore_Tuner. Precondition: the probe harness mod enabled; a religion is founded and the probe city belongs to its
-- founder (the official CARDINAL_BISHOP_PRESSURE is a city modifier of the owner). Use a save without pulses from
-- p5_pressure_pulse.lua, because pressure already added cannot be removed.
-- Run, read with p_read_city.lua (InGame, part=religion) over 2 turns, then run again for the second modifier:
--   tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p5_pressure_modifier.lua --timeout 30
-- Output: TSODTL_PROBE P5 step=mod<50|100> src=GP ok=true followers=..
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

local IDS = { "TSOD_TALRONDE_PROBE_PRESSURE_50", "TSOD_TALRONDE_PROBE_PRESSURE_100" }
local city = pickCity()
if city == nil then
    emit("P5", "step", "mod", "err", "no_city")
    return
end
local stage = (prop("TSODTL_P5_MOD") or 0) + 1
local modifier = IDS[stage]
if modifier == nil then
    emit("P5", "step", "mod", "err", "all_modifiers_done")
    return
end
local ok, err = pcall(function() city:AttachModifierByID(modifier) end)
if ok then setProp("TSODTL_P5_MOD", stage) end
local tag = modifier:match("(%d+)$")
setProp("TSODTL_LABEL", "P5:mod" .. tag)
local rel = city:GetReligion()
emit("P5", "step", "mod" .. tag, "src", "GP", "ok", ok, "err", ok and "none" or err, "modifier", modifier,
    "followers", call(rel, "GetNumFollowers"), "majority", call(rel, "GetMajorityReligion"))
