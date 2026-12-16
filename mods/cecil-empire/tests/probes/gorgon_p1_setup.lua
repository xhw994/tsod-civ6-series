-- P1 setup. State: GameCore_Tuner. Builds the board for the land air-slot carrier probe: capital, Flight and Advanced Flight,
-- the Gorgon three plots from the capital, a Biplane in the capital, an airstrip two plots away with a Fighter on it, and a Warrior of
-- player 1 (at war with player 0) as the sortie target.
-- Precondition: a running Gathering Storm match, local player 0 = Gawain with the starting settler or a capital, an AI as player 1,
-- the Cecil mod and TSODCecilGorgonProbe enabled (the Gorgon must read AirSlots=1 in the probe database).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p1_setup.lua --timeout 60
-- Output: [TsoDCE-P1] step=setup|tech|unit ...; ids go to the game properties TSODCE_P1_*.
-- Pass: every step=unit line has ok=true and at= equal to want= ; the summary line shows planeAtCapital=true.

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

local PID, EN = 0, 1
local player = Players[PID]
if player == nil then emit("step", "setup", "err", "no_player_0") return end
local cap = ensureCity(PID)
if cap == nil then emit("step", "setup", "err", "no_capital") return end
for _, t in ipairs({ "TECH_FLIGHT", "TECH_ADVANCED_FLIGHT" }) do
    local ok, err = pcall(grantTech, player, t)
    emit("step", "tech", "tech", t, "ok", ok, "err", ok and "none" or err)
end
local cx, cy = cap:GetX(), cap:GetY()
local strip = GameInfo.Improvements["IMPROVEMENT_AIRSTRIP"]

local function firstFree(r, accept)
    for _, p in ipairs(ringPlots(cx, cy, r)) do
        if walkable(p) and unitCountAt(p) == 0 and (accept == nil or accept(p)) then return p end
    end
end
local function stripOk(p)
    if strip == nil then return false end
    local ok, r = pcall(ImprovementBuilder.CanHaveImprovement, p, strip.Index, NO_TEAM or -1)
    return ok and r == true
end
local function report(label, u, err, x, y)
    if u == nil then emit("step", "unit", "unit", label, "ok", false, "err", err) return end
    emit("step", "unit", "unit", label, "ok", true, "id", u:GetID(), "type", GameInfo.Units[u:GetType()].UnitType,
        "want", x .. "," .. y, "at", u:GetX() .. "," .. u:GetY())
end

local gPlot, sPlot = firstFree(3), firstFree(2, stripOk)
if gPlot == nil then emit("step", "setup", "err", "no_free_plot_3_from_capital") return end
local gx, gy = gPlot:GetX(), gPlot:GetY()

local gorgon, e1 = make(PID, "UNIT_TSOD_GORGON_PLATFORM", gx, gy)
report("gorgon", gorgon, e1, gx, gy)
local plane, e2 = make(PID, "UNIT_BIPLANE", cx, cy)
report("plane", plane, e2, cx, cy)

local stripped = false
if sPlot ~= nil then
    local ok = pcall(ImprovementBuilder.SetImprovementType, sPlot, strip.Index, PID)
    stripped = ok and sPlot:GetImprovementType() == strip.Index
end
emit("step", "strip", "plot", sPlot and (sPlot:GetX() .. "," .. sPlot:GetY()) or "none", "built", stripped)
local plane2, e3
if stripped then
    plane2, e3 = make(PID, "UNIT_FIGHTER", sPlot:GetX(), sPlot:GetY())
    report("fighter", plane2, e3, sPlot:GetX(), sPlot:GetY())
end
if plane2 == nil then
    plane2, e3 = make(PID, "UNIT_BOMBER", cx, cy)
    report("bomber", plane2, e3, cx, cy)
end

local enemy
if Players[EN] ~= nil then
    pcall(function()
        player:GetDiplomacy():SetHasMet(EN)
        Players[EN]:GetDiplomacy():SetHasMet(PID)
        player:GetDiplomacy():DeclareWarOn(EN, WarTypes.SURPRISE_WAR, true)
    end)
    for _, p in ipairs(ringPlots(gx, gy, 3)) do
        if walkable(p) and unitCountAt(p) == 0 and p:GetOwner() == -1 then
            local e4
            enemy, e4 = make(EN, "UNIT_WARRIOR", p:GetX(), p:GetY())
            report("enemy", enemy, e4, p:GetX(), p:GetY())
            break
        end
    end
end

setProp("TSODCE_P1_PID", PID)
if gorgon then setProp("TSODCE_P1_GORGON", gorgon:GetID()) end
if plane then setProp("TSODCE_P1_PLANE", plane:GetID()) end
if plane2 then setProp("TSODCE_P1_PLANE2", plane2:GetID()) end
if enemy then setProp("TSODCE_P1_ENEMY", enemy:GetID()) setProp("TSODCE_P1_ENEMY_PID", EN) end
if sPlot and stripped then setProp("TSODCE_P1_STRIP_IDX", sPlot:GetIndex()) end
emit("step", "setup", "turn", Game.GetCurrentGameTurn(), "capital", cx .. "," .. cy, "gorgonPlot", gx .. "," .. gy,
    "gorgonId", gorgon and gorgon:GetID(), "planeId", plane and plane:GetID(), "plane2Id", plane2 and plane2:GetID(),
    "enemyId", enemy and enemy:GetID(), "planeAtCapital", plane ~= nil and plane:GetX() == cx and plane:GetY() == cy,
    "baseAirSlotsInDb", GameInfo.Units["UNIT_TSOD_GORGON_PLATFORM"].AirSlots)
