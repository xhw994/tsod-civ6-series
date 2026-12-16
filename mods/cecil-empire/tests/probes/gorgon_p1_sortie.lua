-- P1 step 5: the plane stationed on the Gorgon attacks the enemy Warrior; afterwards it should stand on the Gorgon plot again. State: InGame.
-- Precondition: the plane is stationed on the Gorgon (read file onGorgon=true), it is a later turn than the rebase (planes get their moves back),
-- the enemy Warrior from gorgon_p1_setup.lua is alive and visible. If the target is out of range, move the Gorgon closer first (gorgon_p1_move.lua).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p1_sortie.lua --timeout 30
-- Output: [TsoDCE-P1] step=5_sortie targets=.. hasEnemyPlot=.. visible=.. canStart=.. sent=..  Then wait five seconds and run gorgon_p1_read.lua.
-- Pass: hasEnemyPlot=true and sent=true, and the read file shows the plane with onGorgon=true again (damage on the enemy may show alive=false).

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
local plane = unitOf(PID, prop("TSODCE_P1_PLANE"))
local enemy = unitOf(prop("TSODCE_P1_ENEMY_PID") or 1, prop("TSODCE_P1_ENEMY"))
if plane == nil or enemy == nil then emit("step", "5_sortie", "err", "no_plane_or_no_enemy", "plane", plane ~= nil, "enemy", enemy ~= nil) return end
local ex, ey = enemy:GetX(), enemy:GetY()
local eIdx = Map.GetPlot(ex, ey):GetIndex()
local op = UnitOperationTypes.AIR_ATTACK
local ok, res = pcall(UnitManager.GetOperationTargets, plane, op)
local plots = ok and type(res) == "table" and res[UnitOperationResults.PLOTS] or nil
local n, hasE = 0, false
if type(plots) == "table" then
    for _, v in ipairs(plots) do
        n = n + 1
        if v == eIdx then hasE = true end
    end
end
local okv, vis = pcall(function() return PlayersVisibility[PID]:IsVisible(ex, ey) end)
local params = {}
params[UnitOperationTypes.PARAM_X] = ex
params[UnitOperationTypes.PARAM_Y] = ey
local okc, can = pcall(UnitManager.CanStartOperation, plane, op, nil, params)
local sent, err = false, "not_requested"
if okc and can then
    sent, err = pcall(UnitManager.RequestOperation, plane, op, params)
    err = sent and "none" or tostring(err):sub(1, 60)
end
emit("step", "5_sortie", "turn", Game.GetCurrentGameTurn(), "planeAt", plane:GetX() .. "," .. plane:GetY(), "enemyAt", ex .. "," .. ey,
    "distance", Map.GetPlotDistance(plane:GetX(), plane:GetY(), ex, ey), "targets", n, "hasEnemyPlot", hasE,
    "visible", okv and vis or "n/a", "canStart", okc and can or false, "canErr", okc and "none" or tostring(can):sub(1, 60),
    "sent", sent, "err", err)
