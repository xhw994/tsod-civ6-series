-- P1 state dump: where the probe units are and what the Gorgon plot and the Gorgon report. State: InGame. Read-only, run it after every action
-- (rebase, move, sortie, save and load, kill). After a save and a reload run it again: it answers whether the plane survived the load.
-- Precondition: gorgon_p1_setup.lua ran (the unit ids are game properties and survive a save).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p1_read.lua --timeout 30
-- Output: [TsoDCE-P1] step=read unit=<role> ... and step=read_gorgon / read_plot lines with air units listed.
-- Reading: onGorgon=true means the plane stands on the Gorgon plot; gorgonAirUnits lists the plane ids the Gorgon reports as carried.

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

local PID = prop("TSODCE_P1_PID") or Game.GetLocalPlayer()
local roles = { gorgon = "TSODCE_P1_GORGON", plane = "TSODCE_P1_PLANE", plane2 = "TSODCE_P1_PLANE2", enemy = "TSODCE_P1_ENEMY" }
local gorgon = unitOf(PID, prop(roles.gorgon))
local gx, gy
if gorgon ~= nil then gx, gy = gorgon:GetX(), gorgon:GetY() end
for _, role in ipairs({ "gorgon", "plane", "plane2", "enemy" }) do
    local pid = role == "enemy" and (prop("TSODCE_P1_ENEMY_PID") or 1) or PID
    local u = unitOf(pid, prop(roles[role]))
    if u == nil then
        emit("step", "read", "unit", role, "alive", false, "id", prop(roles[role]))
    else
        emit("step", "read", "unit", role, "alive", true, "id", u:GetID(), "type", GameInfo.Units[u:GetType()].UnitType,
            "at", u:GetX() .. "," .. u:GetY(), "damage", call(u, "GetDamage"), "moves", call(u, "GetMovesRemaining"),
            "onGorgon", gx ~= nil and u:GetX() == gx and u:GetY() == gy)
    end
end
if gorgon ~= nil then
    local ids = {}
    local okA, has, list = pcall(function() return gorgon:GetAirUnits() end)
    if okA and type(list) == "table" then
        for _, u in ipairs(list) do ids[#ids + 1] = tostring(u:GetID()) end
    end
    emit("step", "read_gorgon", "turn", Game.GetCurrentGameTurn(), "airSlots", call(gorgon, "GetAirSlots"),
        "airUnitsCall", okA, "hasAir", okA and has or "n/a", "gorgonAirUnits", #ids > 0 and table.concat(ids, ",") or "none",
        "probeAbilityCount", call(call(gorgon, "GetAbility"), "GetAbilityCount", "ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT"),
        "damage", call(gorgon, "GetDamage"), "moves", call(gorgon, "GetMovesRemaining"))
    local plot = Map.GetPlot(gx, gy)
    local pids = {}
    local okP, plist = pcall(function() return plot:GetAirUnits() end)
    if okP and type(plist) == "table" then
        for _, u in ipairs(plist) do pids[#pids + 1] = tostring(u:GetID()) end
    end
    emit("step", "read_plot", "plot", gx .. "," .. gy, "plotAirUnits", #pids > 0 and table.concat(pids, ",") or "none",
        "unitsOnPlot", unitCountAt(plot))
end
