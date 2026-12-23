-- X2 init (ecstatic marker): raise the amenity supply of the probe city to a fixed value, attach the two marker-reading modifiers and
-- install the marker writer. State: GameCore_Tuner.
-- Precondition: fresh game with TSODTalrondeEggsProbe enabled; the probe city is the capital of the local player (or the city id in the
-- game property TSODTL_CITY_ID). Game property TSODTL_X2_SUPPLY sets the target amenity supply (default 7: ecstatic up to
-- population 4, happy 5..8, content 9..14, displeased 15..16).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x2_init.lua --timeout 60
-- The marker writer TSODTL_X2_MARK(tag) stays defined in this state: it reads CityGrowth:GetHappiness() of every city of the player and writes
-- the plot property TSOD_TALRONDE_EGGS_PROBE_X2_ECSTATIC (1 when ECSTATIC, else 0) on the city-centre plot. It also runs at every
-- GameEvents.PlayerTurnStarted of the player; with game property TSODTL_X2_DOWN = 1 each turn first removes one population (min 1).
-- Output: TSODTL_PROBE x2 part=init ... ; part=mark|turnmark pop=.. amenities=.. selfNeeded=.. score=.. selfState=.. gpHappiness=.. marker=..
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
local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local player = Players[pid]
local cities = player:GetCities()

local city
local want = prop("TSODTL_CITY_ID")
if want ~= nil then city = cities:FindID(want) end
if city == nil then city = cities:GetCapitalCity() end
if city == nil then for _, c in cities:Members() do city = c break end end
if city == nil then
    emit("x2", "part", "init", "err", "no_city")
    return
end
if prop("TSODTL_X2_INIT") ~= nil then
    emit("x2", "part", "init", "err", "already_initialised")
    return
end

local function happyName(h)
    local ok, r = pcall(function() return GameInfo.Happinesses[h].HappinessType end)
    if ok and r ~= nil then return r end
    return tostring(h)
end
-- state from the amenity score (supply minus needed) with the thresholds of Happinesses.MinimumAmenityScore
local function scoreState(score)
    if score >= 5 then return "HAPPINESS_ECSTATIC" end
    if score >= 3 then return "HAPPINESS_HAPPY" end
    if score >= 0 then return "HAPPINESS_CONTENT" end
    if score >= -2 then return "HAPPINESS_DISPLEASED" end
    if score >= -4 then return "HAPPINESS_UNHAPPY" end
    if score >= -6 then return "HAPPINESS_UNREST" end
    return "HAPPINESS_REVOLT"
end

function TSODTL_X2_MARK(tag)
    for _, c in Players[pid]:GetCities():Members() do
        local g = c:GetGrowth()
        local gp = happyName(g:GetHappiness())
        local flag = (gp == "HAPPINESS_ECSTATIC") and 1 or 0
        local plot = Map.GetPlot(c:GetX(), c:GetY())
        plot:SetProperty(KEY, flag)
        local pop, amen = c:GetPopulation(), call(g, "GetAmenities")
        local needed = math.ceil(pop / 2)
        local score = type(amen) == "number" and amen - needed or nil
        -- every city gets its marker; only the probe city is printed
        if c:GetID() == prop("TSODTL_CITY_ID") then
            emit("x2", "part", tag or "mark", "turn", Game.GetCurrentGameTurn(), "city", c:GetID(), "pop", pop, "amenities", amen,
                "selfNeeded", needed, "score", score, "selfState", score and scoreState(score) or nil, "gpHappiness", gp,
                "marker", flag, "agree", score ~= nil and ((scoreState(score) == "HAPPINESS_ECSTATIC") == (flag == 1)) or nil)
        end
    end
end

local supply = prop("TSODTL_X2_SUPPLY") or 7
local g = city:GetGrowth()
local pop = city:GetPopulation()
local before = call(g, "GetAmenities")
local faithBase = city:GetYield(YieldTypes.FAITH)
local delta = type(before) == "number" and supply - before or nil
local bits = ""
if delta ~= nil and delta > 0 then
    for _, bit in ipairs({ 16, 8, 4, 2, 1 }) do
        if delta >= bit then
            local ok = pcall(function() city:AttachModifierByID("TSOD_TALRONDE_EGGS_PROBE_AMENITY_" .. bit) end)
            bits = bits .. bit .. (ok and "" or "!") .. ","
            delta = delta - bit
        end
    end
end
local okCity, errCity = pcall(function() city:AttachModifierByID("TSOD_TALRONDE_EGGS_PROBE_X2_FAITH_CITY") end)
local okPlayer, errPlayer = pcall(function() player:AttachModifierByID("TSOD_TALRONDE_EGGS_PROBE_X2_FAITH_PLAYER") end)
setProp("TSODTL_PLAYER", pid)
setProp("TSODTL_CITY_ID", city:GetID())
setProp("TSODTL_X2_INIT", 1)
setProp("TSODTL_X2_FAITH_BASE", faithBase)
setProp("TSODTL_LABEL", "x2:init")

if TSODTL_X2_TURN_HANDLER ~= nil then pcall(GameEvents.PlayerTurnStarted.Remove, TSODTL_X2_TURN_HANDLER) end
TSODTL_X2_TURN_HANDLER = function(playerID)
    if playerID ~= pid then return end
    if prop("TSODTL_X2_DOWN") == 1 then
        local c = Players[pid]:GetCities():FindID(prop("TSODTL_CITY_ID"))
        if c ~= nil and c:GetPopulation() > 1 then c:ChangePopulation(-1) end
    end
    TSODTL_X2_MARK("turnmark")
end
local okHook, errHook = pcall(function() GameEvents.PlayerTurnStarted.Add(TSODTL_X2_TURN_HANDLER) end)

emit("x2", "part", "init", "city", city:GetID(), "pop", pop, "amenitiesBefore", before, "supply", supply, "bits", bits,
    "amenitiesAfter", call(g, "GetAmenities"), "faithBase", faithBase, "faithCityOk", okCity, "faithPlayerOk", okPlayer,
    "err", (okCity and okPlayer) and "none" or (okCity and errPlayer or errCity), "turnHook", okHook, "turnHookErr", okHook and "none" or errHook)
TSODTL_X2_MARK("mark0")
