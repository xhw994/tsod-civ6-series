-- P1: destroy the Gorgon and record what happens to the planes it carried. State: GameCore_Tuner. Run it last; it removes the Gorgon.
-- Precondition: at least one plane stands on the Gorgon plot (gorgon_p1_read.lua showed onGorgon=true).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p1_kill.lua --timeout 30
-- Output: [TsoDCE-P1] step=kill ok=.. gorgonPlot=.. ; one step=kill plane=<n> id=.. before=<x,y> after=alive|gone at=.. line per plane; then run gorgon_p1_read.lua once more.
-- This only records: no pass or fail, the result decides what the rework text says about a lost carrier.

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
if gorgon == nil then emit("step", "kill", "err", "no_gorgon") return end
local gx, gy = gorgon:GetX(), gorgon:GetY()
local planes = { prop("TSODCE_P1_PLANE"), prop("TSODCE_P1_PLANE2"), prop("TSODCE_P1_PLANE_C2") }
local before = {}
for i, id in ipairs(planes) do
    local u = unitOf(PID, id)
    before[i] = u ~= nil and (u:GetX() .. "," .. u:GetY()) or "gone"
end
local ok, err = pcall(UnitManager.Kill, gorgon)
emit("step", "kill", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60), "gorgonPlot", gx .. "," .. gy)
for i, id in ipairs(planes) do
    local u = unitOf(PID, id)
    emit("step", "kill", "plane", i, "id", id, "before", before[i], "after", u ~= nil and "alive" or "gone",
        "at", u ~= nil and (u:GetX() .. "," .. u:GetY()) or "none", "damage", u ~= nil and call(u, "GetDamage") or "none")
end
