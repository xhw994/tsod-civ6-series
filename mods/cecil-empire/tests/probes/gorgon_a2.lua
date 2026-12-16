-- A2 API scan, Gameplay half. State: GameCore_Tuner. Checks what the Gorgon design relies on: a way to read open borders, Unit:ChangeMovesRemaining,
-- Plot:GetWorkerCount, Cities.GetPlotPurchaseCity, every PlayerResources method, and Unit properties (the UI half reads them back).
-- Precondition: a running match with a city of player 0 (any mod set); player 1 is optional.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_a2.lua --timeout 30 ; then gorgon_a2_ui.lua in InGame.
-- Output: [TsoDCE-A2] step=presence obj=<object> present=.. missing=.. ; step=methods obj=.. names=.. (only when the metatable is readable) ;
--         step=moves / workers / purchase / unitprop with the measured values.
-- Reading: presence of HasOpenBordersFrom (or a sibling) in the PlayerDiplomacy line decides A3; the moves line shows whether ChangeMovesRemaining moved the value
-- and was restored; the purchase line shows which argument form of Cities.GetPlotPurchaseCity returns a city.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-A2]"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
end
local function emit(...)
    local a, parts = { ... }, {}
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = tostring(a[i]) .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end
-- a missing object, a missing method or an error comes back as a marker string, never as a Lua error
local function call(obj, name, ...)
    if type(obj) ~= "table" and type(obj) ~= "userdata" then return "noobj" end
    local okf, f = pcall(function() return obj[name] end)
    if not okf or type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR:" .. tostring(r):sub(1, 50) end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end
-- plots at exactly distance r, land that a unit can stand on, units on a plot
local function ringPlots(x, y, r)
    local out = {}
    for dx = -r, r do
        for dy = -r, r do
            local p = Map.GetPlot(x + dx, y + dy)
            if p ~= nil and Map.GetPlotDistance(x, y, p:GetX(), p:GetY()) == r then out[#out + 1] = p end
        end
    end
    return out
end
local function walkable(p)
    return p ~= nil and not p:IsWater() and not p:IsImpassable() and not p:IsMountain() and not p:IsCity()
end
local function unitCountAt(p)
    local ok, list = pcall(Units.GetUnitsInPlot, p)
    if ok and type(list) == "table" then return #list end
    return 0
end
local function unitOf(pid, id)
    if id == nil or Players[pid] == nil then return nil end
    return Players[pid]:GetUnits():FindID(id)
end

local DIPLOMACY_NAMES = { "HasOpenBordersFrom", "HasOpenBordersTo", "HasOpenBorders", "IsOpenBordersWith", "GetOpenBordersTurns",
    "HasOpenBordersAgreement", "HasMet", "IsAtWarWith", "HasEmbassyAt", "HasDelegationAt" }
local RESOURCE_NAMES = { "ChangeResourceAmount", "GetBonusResourcePerTurn", "GetCityResourceAllocations", "GetExportedResourceAmount",
    "GetPowerResourceDemandPerTurn", "GetReservedResourceAmount", "GetResourceAccumulationPerTurn", "GetResourceAllocationCities",
    "GetResourceAmount", "GetResourceImportPerTurn", "GetResourcesExtractedByCity", "GetResourceStockpileCap",
    "GetUnitResourceDemandPerTurn", "HasExportedResource", "HasResource", "IsResourceBanned", "IsResourceExtractableAt", "IsResourceVisible" }
local function presence(label, obj, names)
    local have, miss = {}, {}
    for _, n in ipairs(names) do
        local ok, f = pcall(function() return obj[n] end)
        if ok and type(f) == "function" then have[#have + 1] = n else miss[#miss + 1] = n end
    end
    emit("step", "presence", "obj", label, "present", #have > 0 and table.concat(have, ",") or "none",
        "missing", #miss > 0 and table.concat(miss, ",") or "none")
end
local function methodsOf(obj)
    local names = {}
    local okm, mt = pcall(getmetatable, obj)
    if okm and type(mt) == "table" and type(mt.__index) == "table" then
        for k, v in pairs(mt.__index) do
            if type(v) == "function" then names[#names + 1] = tostring(k) end
        end
    end
    table.sort(names)
    return names
end
local function listMethods(label, obj)
    local names = methodsOf(obj)
    emit("step", "methods", "obj", label, "count", #names)
    for i = 1, #names, 20 do
        local chunk = {}
        for j = i, math.min(i + 19, #names) do chunk[#chunk + 1] = names[j] end
        emit("step", "methods", "obj", label, "part", math.floor(i / 20) + 1, "names", table.concat(chunk, ","))
    end
end

local PID = 0
local player = Players[PID]
local cap = player ~= nil and player:GetCities():GetCapitalCity() or nil
if player == nil or cap == nil then emit("step", "a2", "err", "no_capital_for_player_0") return end
local dip = player:GetDiplomacy()
presence("PlayerDiplomacy", dip, DIPLOMACY_NAMES)
presence("Player", player, { "HasOpenBordersFrom", "GetDiplomacy", "GetResources", "GetTeam" })
presence("PlayerResources", player:GetResources(), RESOURCE_NAMES)
presence("Cities", Cities, { "GetPlotPurchaseCity", "GetPlotWorkingCity", "GetCityInPlot", "IsCityInPlot" })
presence("Plot", Map.GetPlot(cap:GetX(), cap:GetY()), { "GetWorkerCount", "GetProperty", "SetProperty", "GetAirUnits", "GetOwner" })
presence("UnitManager", UnitManager, { "ChangeMovesRemaining", "MoveUnit", "PlaceUnit", "InitUnit", "Kill", "FinishMoves" })
presence("Game", Game, { "GetProperty", "SetProperty", "GetGameDiplomacy" })
listMethods("PlayerDiplomacy", dip)
listMethods("PlayerResources", player:GetResources())
if Players[1] ~= nil then
    local okb, borders = pcall(function() return dip:HasOpenBordersFrom(1) end)
    emit("step", "borders", "call", okb, "value", okb and borders or tostring(borders):sub(1, 50))
end

-- a unit of player 0 for the moves and property readings
local unit
for _, u in player:GetUnits():Members() do unit = u break end
if unit ~= nil then
    local before = call(unit, "GetMovesRemaining")
    local okc, errc = pcall(function() unit:ChangeMovesRemaining(-1) end)
    local after = call(unit, "GetMovesRemaining")
    pcall(function() unit:ChangeMovesRemaining(1) end)
    emit("step", "moves", "unit", unit:GetID(), "type", GameInfo.Units[unit:GetType()].UnitType, "before", before, "call", okc,
        "err", okc and "none" or tostring(errc):sub(1, 50), "afterMinus1", after, "restored", call(unit, "GetMovesRemaining"),
        "maxMoves", call(unit, "GetMaxMoves"))
    local okp = pcall(function() unit:SetProperty("TSOD_CE_GORGON_PROBE_A2", 7) end)
    emit("step", "unitprop", "set", okp, "readBack", call(unit, "GetProperty", "TSOD_CE_GORGON_PROBE_A2"), "unit", unit:GetID())
    setProp("TSODCE_A2_UNIT", unit:GetID())
    setProp("TSODCE_A2_PID", PID)
end

-- workers on the capital's owned plots
local n, withWorkers, sample = 0, 0, {}
for _, p in ipairs(cap:GetOwnedPlots()) do
    n = n + 1
    local w = call(p, "GetWorkerCount")
    if type(w) == "number" and w > 0 then withWorkers = withWorkers + 1 end
    if n <= 6 then sample[#sample + 1] = p:GetX() .. "," .. p:GetY() .. ":" .. fmt(w) end
end
emit("step", "workers", "ownedPlots", n, "withWorkers", withWorkers, "sample", table.concat(sample, ";"))

-- Cities.GetPlotPurchaseCity: which argument form returns a city (plot object, plot index, x and y), for an owned and for an unowned plot
local function cityTag(c)
    if type(c) == "table" or type(c) == "userdata" then return "city" .. fmt(call(c, "GetID")) .. "_owner" .. fmt(call(c, "GetOwner")) end
    return fmt(c)
end
local owned, free = Map.GetPlot(cap:GetX(), cap:GetY()), nil
for _, p in ipairs(ringPlots(cap:GetX(), cap:GetY(), 5)) do
    if not p:IsWater() and not p:IsOwned() then free = p break end
end
for _, case in ipairs({ { "owned", owned }, { "unowned", free } }) do
    local p = case[2]
    if p ~= nil then
        local ok1, v1 = pcall(Cities.GetPlotPurchaseCity, p)
        local ok2, v2 = pcall(Cities.GetPlotPurchaseCity, p:GetIndex())
        local ok3, v3 = pcall(Cities.GetPlotPurchaseCity, p:GetX(), p:GetY())
        local ok4, v4 = pcall(Cities.GetPlotWorkingCity, p:GetX(), p:GetY())
        emit("step", "purchase", "plot", case[1], "at", p:GetX() .. "," .. p:GetY(), "byPlot", ok1 and cityTag(v1) or "ERR",
            "byIndex", ok2 and cityTag(v2) or "ERR", "byXY", ok3 and cityTag(v3) or "ERR", "workingXY", ok4 and cityTag(v4) or "ERR")
    end
end
