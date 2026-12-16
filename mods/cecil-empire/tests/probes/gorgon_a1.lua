-- A1: can ChangeAbilityCount('ABILITY_OBSERVATION_STRENGTH_BONUS', -1) on the Gorgon remove the +1 range that adjacent siege units get? State: GameCore_Tuner.
-- First run builds the board (a Gorgon, a Catapult next to it, a Catapult far away) and reads the baseline; every later run flips the ability
-- (remove on the first flip, give back on the next) and reads before and after, so the "before" line of a run is the next-call reading of the previous run.
-- Precondition: a running match, player 0 with a capital or the starting settler, the Cecil mod enabled (the probe harness is not needed).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_a1.lua --timeout 30      (run it three times: build, remove, restore)
-- Output: [TsoDCE-A1] step=build|before|flip|after gorgonAbility=.. nearRange=.. farRange=.. nearBombard=.. farBombard=..
-- Pass (+1 range can be removed): after the remove run nearRange equals farRange and gorgonAbility=0; restoring brings nearRange back above farRange.
-- Fail: gorgonAbility drops to 0 but nearRange stays above farRange: the +1 is a fixed tag effect, write it into the base unit.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-A1]"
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
-- Gameplay-state helpers: found the capital with the starting settler, grant techs, create a unit
local function ensureCity(pid)
    local player = Players[pid]
    if player == nil then return nil end
    local cities = player:GetCities()
    if cities:GetCount() == 0 then
        for _, u in player:GetUnits():Members() do
            local info = GameInfo.Units[u:GetType()]
            if info ~= nil and info.FoundCity then
                local x, y = u:GetX(), u:GetY()
                if cities:Create(x, y) ~= nil then UnitManager.Kill(u) end
                break
            end
        end
    end
    return cities:GetCapitalCity()
end
local function grantPrereqs(player, techType)
    for row in GameInfo.TechnologyPrereqs() do
        if row.Technology == techType then
            local pre = GameInfo.Technologies[row.PrereqTech]
            if pre ~= nil and not player:GetTechs():HasTech(pre.Index) then
                grantPrereqs(player, row.PrereqTech)
                player:GetTechs():SetTech(pre.Index, true)
            end
        end
    end
end
local function grantTech(player, techType)
    local info = GameInfo.Technologies[techType]
    if info == nil then return false end
    grantPrereqs(player, techType)
    player:GetTechs():SetTech(info.Index, true)
    return true
end
local function make(pid, unitType, x, y)
    local ok, u = pcall(UnitManager.InitUnit, pid, unitType, x, y)
    if not ok then return nil, tostring(u):sub(1, 60) end
    if u == nil then return nil, "nil" end
    return u
end

local AB = "ABILITY_OBSERVATION_STRENGTH_BONUS"
local PID = 0
local player = Players[PID]
local cap = ensureCity(PID)
if cap == nil then emit("step", "a1", "err", "no_capital") return end

local function reads(label)
    local g = unitOf(PID, prop("TSODCE_A1_GORGON"))
    local near = unitOf(PID, prop("TSODCE_A1_NEAR"))
    local far = unitOf(PID, prop("TSODCE_A1_FAR"))
    emit("step", label, "turn", Game.GetCurrentGameTurn(), "gorgonAbility", call(call(g, "GetAbility"), "GetAbilityCount", AB),
        "nearAbility", call(call(near, "GetAbility"), "GetAbilityCount", AB),
        "nearRange", call(near, "GetRange"), "farRange", call(far, "GetRange"),
        "nearBombard", call(near, "GetBombardCombat"), "farBombard", call(far, "GetBombardCombat"),
        "nearAt", near ~= nil and (near:GetX() .. "," .. near:GetY()) or "gone", "gorgonAt", g ~= nil and (g:GetX() .. "," .. g:GetY()) or "gone")
end

if unitOf(PID, prop("TSODCE_A1_GORGON")) == nil then
    local cx, cy = cap:GetX(), cap:GetY()
    local gPlot
    for _, p in ipairs(ringPlots(cx, cy, 2)) do
        if walkable(p) and unitCountAt(p) == 0 then gPlot = p break end
    end
    if gPlot == nil then emit("step", "build", "err", "no_plot_for_gorgon") return end
    local gx, gy = gPlot:GetX(), gPlot:GetY()
    local g, e1 = make(PID, "UNIT_TSOD_GORGON_PLATFORM", gx, gy)
    local nearPlot, farPlot
    for _, p in ipairs(ringPlots(gx, gy, 1)) do
        if walkable(p) and unitCountAt(p) == 0 then nearPlot = p break end
    end
    for _, p in ipairs(ringPlots(gx, gy, 5)) do
        if walkable(p) and unitCountAt(p) == 0 then farPlot = p break end
    end
    local near, e2, far, e3
    if nearPlot ~= nil then near, e2 = make(PID, "UNIT_CATAPULT", nearPlot:GetX(), nearPlot:GetY()) end
    if farPlot ~= nil then far, e3 = make(PID, "UNIT_CATAPULT", farPlot:GetX(), farPlot:GetY()) end
    emit("step", "build", "gorgon", g and g:GetID(), "gorgonErr", g and "none" or e1, "near", near and near:GetID(),
        "nearErr", near and "none" or e2, "far", far and far:GetID(), "farErr", far and "none" or e3)
    if g then setProp("TSODCE_A1_GORGON", g:GetID()) end
    if near then setProp("TSODCE_A1_NEAR", near:GetID()) end
    if far then setProp("TSODCE_A1_FAR", far:GetID()) end
    setProp("TSODCE_A1_REMOVED", 0)
    reads("before")
    return
end

reads("before")
local g = unitOf(PID, prop("TSODCE_A1_GORGON"))
local ab = g:GetAbility()
local removed = prop("TSODCE_A1_REMOVED") == 1
local have = call(ab, "GetAbilityCount", AB)
local delta = removed and 1 or -(type(have) == "number" and have > 0 and have or 1)
local ok, err = pcall(function() ab:ChangeAbilityCount(AB, delta) end)
emit("step", "flip", "op", removed and "restore" or "remove", "delta", delta, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
if ok then setProp("TSODCE_A1_REMOVED", removed and 0 or 1) end
reads("after")
