-- P1 step 4: move the Gorgon two plots and see whether the stationed plane follows. State: InGame.
-- Precondition: the plane stands on the Gorgon plot (gorgon_p1.lua then gorgon_p1_read.lua showed onGorgon=true) and it is player 0's turn.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p1_move.lua --timeout 30
-- Output: [TsoDCE-P1] step=4_move from=.. to=.. canStart=.. sent=..  Then wait three seconds and run gorgon_p1_read.lua.
-- Pass: the Gorgon reads at=to and the plane reads onGorgon=true at the new plot (it follows the carrier).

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
local gorgon = unitOf(PID, prop("TSODCE_P1_GORGON"))
if gorgon == nil then emit("step", "4_move", "err", "no_gorgon") return end
local gx, gy = gorgon:GetX(), gorgon:GetY()
local enemy = unitOf(prop("TSODCE_P1_ENEMY_PID") or 1, prop("TSODCE_P1_ENEMY"))
local target
for _, p in ipairs(ringPlots(gx, gy, 2)) do
    if walkable(p) and unitCountAt(p) == 0 then
        -- prefer the plot nearest to the enemy so the sortie target stays inside the plane range
        if target == nil or (enemy ~= nil and Map.GetPlotDistance(p:GetX(), p:GetY(), enemy:GetX(), enemy:GetY())
            < Map.GetPlotDistance(target:GetX(), target:GetY(), enemy:GetX(), enemy:GetY())) then target = p end
    end
end
if target == nil then emit("step", "4_move", "err", "no_free_plot_2_away") return end
local params = {}
params[UnitOperationTypes.PARAM_X] = target:GetX()
params[UnitOperationTypes.PARAM_Y] = target:GetY()
local okc, can = pcall(UnitManager.CanStartOperation, gorgon, UnitOperationTypes.MOVE_TO, nil, params)
local sent, err = false, "not_requested"
if okc and can then
    sent, err = pcall(UnitManager.RequestOperation, gorgon, UnitOperationTypes.MOVE_TO, params)
    err = sent and "none" or tostring(err):sub(1, 60)
end
emit("step", "4_move", "from", gx .. "," .. gy, "to", target:GetX() .. "," .. target:GetY(), "moves", call(gorgon, "GetMovesRemaining"),
    "canStart", okc and can or false, "canErr", okc and "none" or tostring(can):sub(1, 60), "sent", sent, "err", err)
