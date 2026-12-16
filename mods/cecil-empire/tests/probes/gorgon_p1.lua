-- P1 steps 1-3 on the land carrier. State: InGame (the air-slot and operation APIs exist only in the UI state).
-- Precondition: gorgon_p1_setup.lua ran, player 0 is the local player and it is player 0's turn.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p1.lua --timeout 30
-- Output: [TsoDCE-P1] step=1_slots (GetAirSlots), step=2_targets (REBASE targets of the Biplane), step=3_request (CanStartOperation, request sent).
-- Then wait two seconds and run gorgon_p1_read.lua. The request is applied by the game a moment after this call returns.
-- Pass (variant A): gorgonAirSlots=1 ; hasGorgonPlot=true ; after the read file the plane stands on the Gorgon plot (onGorgon=true).
-- Fail: gorgonAirSlots=0, or hasGorgonPlot=false, or onGorgon=false -> try gorgon_p1_variant_b.lua, then gorgon_p1_variant_c.lua.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P1]"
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

local PROBE_ABILITY = "ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT"
local PID = prop("TSODCE_P1_PID") or Game.GetLocalPlayer()
local gorgon = unitOf(PID, prop("TSODCE_P1_GORGON"))
local plane = unitOf(PID, prop("TSODCE_P1_PLANE"))
if gorgon == nil or plane == nil then emit("step", "1_slots", "err", "no_units_run_gorgon_p1_setup") return end
local gx, gy = gorgon:GetX(), gorgon:GetY()
local gIdx = Map.GetPlot(gx, gy):GetIndex()
local cap = Players[PID]:GetCities():GetCapitalCity()
local cIdx = cap ~= nil and Map.GetPlot(cap:GetX(), cap:GetY()):GetIndex() or -1

emit("step", "1_slots", "src", "UI", "turn", Game.GetCurrentGameTurn(), "local", Game.GetLocalPlayer(),
    "gorgonAirSlots", call(gorgon, "GetAirSlots"), "planeAirSlots", call(plane, "GetAirSlots"),
    "baseAirSlotsInDb", GameInfo.Units["UNIT_TSOD_GORGON_PLATFORM"].AirSlots,
    "probeAbilityCount", call(call(gorgon, "GetAbility"), "GetAbilityCount", PROBE_ABILITY),
    "gorgonAt", gx .. "," .. gy, "planeAt", plane:GetX() .. "," .. plane:GetY())

local op = UnitOperationTypes and UnitOperationTypes.REBASE
if op == nil then emit("step", "2_targets", "err", "no_REBASE_operation_type") return end
local ok, res = pcall(UnitManager.GetOperationTargets, plane, op)
local plots = ok and type(res) == "table" and res[UnitOperationResults.PLOTS] or nil
local n, hasG, hasC, hasS, first = 0, false, false, false, {}
local sIdx = prop("TSODCE_P1_STRIP_IDX")
if type(plots) == "table" then
    for i, v in ipairs(plots) do
        n = n + 1
        if v == gIdx then hasG = true end
        if v == cIdx then hasC = true end
        if sIdx ~= nil and v == sIdx then hasS = true end
        if i <= 8 then first[#first + 1] = tostring(v) end
    end
end
emit("step", "2_targets", "call", ok, "err", ok and "none" or tostring(res):sub(1, 60), "targets", n, "hasGorgonPlot", hasG,
    "hasCapitalPlot", hasC, "hasStripPlot", hasS, "first", #first > 0 and table.concat(first, ",") or "none")

local params = {}
params[UnitOperationTypes.PARAM_X] = gx
params[UnitOperationTypes.PARAM_Y] = gy
local okc, can = pcall(UnitManager.CanStartOperation, plane, op, nil, params)
local sent, err = false, "not_requested"
if okc and can then
    sent, err = pcall(UnitManager.RequestOperation, plane, op, params)
    err = sent and "none" or tostring(err):sub(1, 60)
end
emit("step", "3_request", "canStart", okc and can or false, "canErr", okc and "none" or tostring(can):sub(1, 60),
    "sent", sent, "err", err, "to", gx .. "," .. gy)
