-- P2 setup. State: GameCore_Tuner. Both players get a capital, 3000 gold and every technology below Flight (Flight itself is not granted);
-- each player gets an Observation Balloon next to the capital for the upgrade reading. Stage counter TSODCE_P2_STAGE = 0.
-- Precondition: a running Gathering Storm match, local player 0 = Gawain with the starting settler or a capital, an AI as player 1,
-- the Cecil mod and TSODCecilGorgonProbe enabled.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p2_setup.lua --timeout 60
-- Output: [TsoDCE-P2] step=setup player=.. capital=.. prereqsOk=.. and step=balloon player=.. id=.. at=..
-- Pass: both players show a capital and prereqsOk=true; both balloon lines show ok=true.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P2]"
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

for _, pid in ipairs({ 0, 1 }) do
    local player = Players[pid]
    if player ~= nil then
        local cap = ensureCity(pid)
        local ok, err = pcall(grantPrereqs, player, "TECH_FLIGHT")
        pcall(function() player:GetTreasury():ChangeGoldBalance(3000) end)
        emit("step", "setup", "player", pid, "civ", PlayerConfigurations[pid]:GetCivilizationTypeName(),
            "capital", cap ~= nil and (cap:GetX() .. "," .. cap:GetY()) or "none", "prereqsOk", ok,
            "err", ok and "none" or tostring(err):sub(1, 60),
            "hasFlight", player:GetTechs():HasTech(GameInfo.Technologies["TECH_FLIGHT"].Index))
    end
end
setProp("TSODCE_P2_STAGE", 0)
for _, pid in ipairs({ 0, 1 }) do
    local cap = Players[pid] ~= nil and Players[pid]:GetCities():GetCapitalCity() or nil
    if cap == nil then
        emit("step", "balloon", "player", pid, "ok", false, "err", "no_capital")
    else
        for _, p in ipairs(ringPlots(cap:GetX(), cap:GetY(), 1)) do
            if walkable(p) and unitCountAt(p) == 0 then
                local u, err = make(pid, "UNIT_OBSERVATION_BALLOON", p:GetX(), p:GetY())
                emit("step", "balloon", "player", pid, "ok", u ~= nil, "err", u ~= nil and "none" or err, "id", u and u:GetID(),
                    "at", u and (u:GetX() .. "," .. u:GetY()))
                break
            end
        end
    end
end
