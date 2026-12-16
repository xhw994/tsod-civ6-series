-- P1 variant B (also the proof for the #82 slot loading): grant the probe Inactive ability on the Gorgon, or take it back on the second run. State: GameCore_Tuner.
-- Precondition: gorgon_p1_setup.lua ran. The probe database gives the Gorgon AirSlots=1 already, so a working grant shows as 1 -> 2 slots.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p1_variant_b.lua --timeout 30
-- Output: [TsoDCE-P1] step=variant_b op=grant|remove countBefore=.. countAfter=.. ; then run gorgon_p1_read.lua (UI) and read airSlots.
-- Pass: countAfter=1 after a grant, and the UI airSlots rises by one (2) and falls back to 1 after the removal run.
-- If the base AirSlots is not honoured for land units, airSlots stays 0 or 1 whatever the grant does: record that, it settles variant A vs B.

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

local ABILITY = "ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT"
local PID = prop("TSODCE_P1_PID") or 0
local gorgon = unitOf(PID, prop("TSODCE_P1_GORGON"))
if gorgon == nil then emit("step", "variant_b", "err", "no_gorgon") return end
local ab = gorgon:GetAbility()
local before = call(ab, "GetAbilityCount", ABILITY)
local op, delta = "grant", 1
if type(before) == "number" and before > 0 then op, delta = "remove", -before end
local ok, err = pcall(function() ab:ChangeAbilityCount(ABILITY, delta) end)
emit("step", "variant_b", "op", op, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60), "countBefore", before,
    "countAfter", call(ab, "GetAbilityCount", ABILITY), "airSlotsGP", call(gorgon, "GetAirSlots"))
