-- P3 setup. State: GameCore_Tuner. Capital with at least 3 population, a worked plot with a farm, a long production item, the four P3 modifiers attached
-- to player 0 (they stay idle until their plot property is >= 1) and all four property keys at 0.
-- Precondition: a running Gathering Storm match, local player 0 = Gawain with the starting settler or a capital, TSODCecilGorgonProbe enabled.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p3_setup.lua --timeout 60
-- Output: [TsoDCE-P3] step=setup pop=.. worked=<x,y> improved=.. ; step=attach modifier=.. ok=.. ; step=baseline ... (the first reading).
-- Pass: pop >= 3, worked is not none, every attach line ok=true. If worked=none, end one turn (gorgon_turn.lua) and run this file again.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P3]"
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

local PID = 0
local player = Players[PID]
local cap = ensureCity(PID)
if player == nil or cap == nil then emit("step", "setup", "err", "no_capital") return end
if cap:GetPopulation() < 3 then pcall(function() cap:ChangePopulation(3 - cap:GetPopulation()) end) end
pcall(function() cap:GetBuildQueue():CreateBuilding(GameInfo.Buildings["BUILDING_MONUMENT"].Index) end)

local worked
local farm = GameInfo.Improvements["IMPROVEMENT_FARM"]
for _, p in ipairs(cap:GetOwnedPlots()) do
    if not p:IsCity() and call(p, "GetWorkerCount") ~= "nomethod" and (p:GetWorkerCount() or 0) > 0 then
        if worked == nil or p:GetImprovementType() ~= -1 then worked = p end
    end
end
local improved = false
if worked ~= nil and worked:GetImprovementType() == -1 and farm ~= nil then
    local ok = pcall(ImprovementBuilder.SetImprovementType, worked, farm.Index, PID)
    improved = ok and worked:GetImprovementType() == farm.Index
elseif worked ~= nil then
    improved = true
end
local center = Map.GetPlot(cap:GetX(), cap:GetY())
for _, key in ipairs({ "TSOD_CE_GORGON_PROBE_P3_DIST", "TSOD_CE_GORGON_PROBE_P3A_PLOT", "TSOD_CE_GORGON_PROBE_P3C_CITY" }) do
    center:SetProperty(key, 0)
end
if worked ~= nil then
    worked:SetProperty("TSOD_CE_GORGON_PROBE_P3B_PROD", 0)
    setProp("TSODCE_P3_WORKED_IDX", worked:GetIndex())
end
setProp("TSODCE_P3_PID", PID)
emit("step", "setup", "pop", cap:GetPopulation(), "capital", cap:GetX() .. "," .. cap:GetY(),
    "worked", worked ~= nil and (worked:GetX() .. "," .. worked:GetY()) or "none", "improved", improved)

if prop("TSODCE_P3_ATTACHED") == nil then
    for _, id in ipairs({ "TSOD_CE_GORGON_PROBE_P3_DIST_FOOD", "TSOD_CE_GORGON_PROBE_P3A_PLOT_FOOD",
        "TSOD_CE_GORGON_PROBE_P3C_CITY_FOOD", "TSOD_CE_GORGON_PROBE_P3B_PLOT_PROD" }) do
        local ok, err = pcall(function() player:AttachModifierByID(id) end)
        emit("step", "attach", "modifier", id, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
    end
    setProp("TSODCE_P3_ATTACHED", 1)
end
local g = cap:GetGrowth()
emit("step", "baseline", "turn", Game.GetCurrentGameTurn(), "cityFood", cap:GetYield(YieldTypes.FOOD),
    "surplus", call(g, "GetFoodSurplus"), "stock", call(g, "GetFood"), "centerFood", center:GetYield(YieldTypes.FOOD),
    "workedProd", worked ~= nil and worked:GetYield(YieldTypes.PRODUCTION) or "none", "cityProd", cap:GetYield(YieldTypes.PRODUCTION))
