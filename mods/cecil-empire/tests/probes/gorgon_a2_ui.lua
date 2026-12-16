-- A2 API scan, UI half. State: InGame. Reads the Unit property the Gameplay half wrote, tests the open-borders getter and lists what the UI state has.
-- Precondition: gorgon_a2.lua ran (it stores the unit id in TSODCE_A2_UNIT) and player 1 exists.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_a2_ui.lua --timeout 30
-- Output: [TsoDCE-A2] step=unitprop readBack=7 ; step=borders call=true value=.. (UI PlayerDiplomacy:HasOpenBordersFrom) ; step=presence obj=.. present=.. missing=..
-- Reading: readBack=7 means a Unit property written in Gameplay is readable in the UI (H9); the borders line is the A3 fallback b (UI reports to Gameplay).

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

local pid = Game.GetLocalPlayer()
local player = Players[pid]
local uid = prop("TSODCE_A2_UNIT")
local unit = uid ~= nil and player:GetUnits():FindID(uid) or nil
emit("step", "unitprop", "unit", uid, "found", unit ~= nil, "readBack", call(unit, "GetProperty", "TSOD_CE_GORGON_PROBE_A2"))
local dip = player:GetDiplomacy()
presence("PlayerDiplomacy", dip, DIPLOMACY_NAMES)
presence("PlayerResources", player:GetResources(), RESOURCE_NAMES)
presence("Plot", Map.GetPlot(0, 0), { "GetWorkerCount", "GetProperty" })
presence("Cities", Cities, { "GetPlotPurchaseCity", "GetPlotWorkingCity" })
presence("Unit", unit, { "GetProperty", "GetAirSlots", "GetAirUnits", "GetAbility", "GetUpgradeCost" })
local other = pid == 0 and 1 or 0
if Players[other] ~= nil then
    local okb, fromOther = pcall(function() return dip:HasOpenBordersFrom(other) end)
    local okc, toOther = pcall(function() return Players[other]:GetDiplomacy():HasOpenBordersFrom(pid) end)
    emit("step", "borders", "local", pid, "other", other, "callFrom", okb, "otherToMe", okb and fromOther or tostring(fromOther):sub(1, 50),
        "callTo", okc, "meToOther", okc and toOther or tostring(toOther):sub(1, 50))
end
listMethods("PlayerDiplomacy", dip)
local cap = player:GetCities():GetCapitalCity()
if cap ~= nil then
    local plot = Map.GetPlot(cap:GetX(), cap:GetY())
    local okp, c = pcall(Cities.GetPlotPurchaseCity, plot)
    emit("step", "purchase", "call", okp, "value", okp and (c ~= nil and "city" or "nil") or tostring(c):sub(1, 50),
        "workers", call(plot, "GetWorkerCount"))
end
