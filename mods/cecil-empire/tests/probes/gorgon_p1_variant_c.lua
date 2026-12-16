-- P1 variant C: put aircraft on the Gorgon plot from Gameplay. State: GameCore_Tuner.
-- C1 moves the stationed plane with UnitManager.PlaceUnit; C2 creates a second Biplane on the Gorgon plot with UnitManager.InitUnit.
-- Precondition: gorgon_p1_setup.lua ran and the plane is not on the Gorgon plot yet (rebase failed or was not tried).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p1_variant_c.lua --timeout 30
-- Output: [TsoDCE-P1] step=variant_c case=C1|C2 ... at=.. onGorgon=..; then run gorgon_p1_read.lua (UI) for what the Gorgon reports as carried.
-- Pass: onGorgon=true for both cases, the UI read lists the planes in gorgonAirUnits or plotAirUnits, and the plane moves with the Gorgon (gorgon_p1_move.lua).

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

local PID = prop("TSODCE_P1_PID") or 0
local gorgon = unitOf(PID, prop("TSODCE_P1_GORGON"))
local plane = unitOf(PID, prop("TSODCE_P1_PLANE"))
if gorgon == nil then emit("step", "variant_c", "err", "no_gorgon") return end
local gx, gy = gorgon:GetX(), gorgon:GetY()
if plane ~= nil then
    local ok, err = pcall(UnitManager.PlaceUnit, plane, gx, gy)
    emit("step", "variant_c", "case", "C1", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60),
        "at", plane:GetX() .. "," .. plane:GetY(), "onGorgon", plane:GetX() == gx and plane:GetY() == gy)
end
local ok, u = pcall(UnitManager.InitUnit, PID, "UNIT_BIPLANE", gx, gy)
if ok and u ~= nil then
    setProp("TSODCE_P1_PLANE_C2", u:GetID())
    emit("step", "variant_c", "case", "C2", "ok", true, "id", u:GetID(), "at", u:GetX() .. "," .. u:GetY(),
        "onGorgon", u:GetX() == gx and u:GetY() == gy)
else
    emit("step", "variant_c", "case", "C2", "ok", false, "err", tostring(u):sub(1, 60))
end
