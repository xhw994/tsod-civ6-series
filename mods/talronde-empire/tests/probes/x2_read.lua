-- X2 reader: UI view of the probe city (needed amenities against ceil(pop/2), happiness, marker effect). State: InGame.
-- Precondition: x2_init.lua ran. The call defines the global TSODTL_X2_READ(tag), which x1_watch.lua calls at every turn it records.
-- Run, one second after each x2_step.lua:
--   python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x2_read.lua --timeout 30
-- Judge: neededOk = true for population 1..16; markerOk = true (UI happiness ECSTATIC exactly when the marker is 1);
--   effectOk = true (faith minus faithBase is 107 when the marker is 1, 0 when it is 0). effect 7 or 100 alone means only the city row or only
--   the player row reads the marker; effect 0 with marker 1 means the plot property is not read by a city subject (suite card city-center-property).
-- Output: TSODTL_PROBE x2 part=ui|turn pop=.. needed=.. selfNeeded=.. neededOk=.. amenities=.. happiness=.. marker=.. faith=.. effect=.. effectOk=..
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

local KEY = "TSOD_TALRONDE_EGGS_PROBE_X2_ECSTATIC"
function TSODTL_X2_READ(tag)
    local pid = prop("TSODTL_PLAYER") or Game.GetLocalPlayer()
    local city = Players[pid]:GetCities():FindID(prop("TSODTL_CITY_ID") or -1)
    if city == nil then city = Players[pid]:GetCities():GetCapitalCity() end
    if city == nil then
        emit("x2", "part", tag, "err", "no_city")
        return
    end
    local g = city:GetGrowth()
    local pop = city:GetPopulation()
    local needed = call(g, "GetAmenitiesNeeded")
    local selfNeeded = math.ceil(pop / 2)
    local ok, happy = pcall(function() return GameInfo.Happinesses[g:GetHappiness()].HappinessType end)
    if not ok then happy = tostring(call(g, "GetHappiness")) end
    local okM, marker = pcall(function() return Map.GetPlot(city:GetX(), city:GetY()):GetProperty(KEY) end)
    if not okM then marker = "unreadable" end
    local faith = city:GetYield(YieldTypes.FAITH)
    local base = prop("TSODTL_X2_FAITH_BASE") or 0
    local effect = faith - base
    local ecstatic = (happy == "HAPPINESS_ECSTATIC")
    local markerNum = type(marker) == "number" and marker or nil
    -- when the UI cannot read plot properties the marker is taken from the UI happiness
    local on = (markerNum == 1) or (markerNum == nil and ecstatic)
    local markerOk = "n/a"
    if markerNum ~= nil then markerOk = ((markerNum == 1) == ecstatic) end
    emit("x2", "part", tag, "turn", Game.GetCurrentGameTurn(), "city", city:GetID(), "pop", pop, "needed", needed,
        "selfNeeded", selfNeeded, "neededOk", needed == selfNeeded, "amenities", call(g, "GetAmenities"), "happiness", happy,
        "marker", marker, "markerOk", markerOk, "faith", faith, "faithBase", base, "effect", effect,
        "effectOk", effect == (on and 107 or 0))
end
TSODTL_X2_READ("ui")
