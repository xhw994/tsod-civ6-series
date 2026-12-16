-- P4 setup. State: GameCore_Tuner. Both players get a capital (player 0 with 3 population), Bronze Working (iron becomes visible), the two players meet,
-- and the three P4 modifiers are attached to player 0 (idle until the capital's City Center plot carries the matching property >= 1).
-- Best effort: if a Silk or Wine plot lies inside player 0's border, it gets the matching improvement (the "own copy" case of P4).
-- Precondition: a running Gathering Storm match, local player 0 = Gawain, an AI as player 1, TSODCecilGorgonProbe enabled.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p4_setup.lua --timeout 60
-- Output: [TsoDCE-P4] step=setup ... ; step=attach modifier=.. ok=.. ; step=own luxury=.. plot=.. improved=.. ; step=baseline player=.. city=.. amounts=SILK=..
-- Pass: both capitals exist, attach lines ok=true, baseline amounts all 0 (own=none) or SILK/WINE 1 for the own copy.
-- own luxury=none means the map gave no Silk or Wine plot in the border: record the plantation reading as not tested.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P4]"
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

local RES = { SILK = "RESOURCE_SILK", WINE = "RESOURCE_WINE", IRON = "RESOURCE_IRON", COFFEE = "RESOURCE_COFFEE" }
local ORDER = { "SILK", "WINE", "IRON", "COFFEE" }
local function amounts(player)
    local r, out = player:GetResources(), {}
    for _, k in ipairs(ORDER) do
        out[#out + 1] = k .. "=" .. fmt(call(r, "GetResourceAmount", GameInfo.Resources[RES[k]].Index))
    end
    return table.concat(out, ",")
end
-- one line per city of the player: amenity total, amenities from luxuries, happiness, and the four amounts
local function readAll(label, pids)
    for _, pid in ipairs(pids or { 0, 1 }) do
        local player = Players[pid]
        if player ~= nil then
            for _, c in player:GetCities():Members() do
                local g = c:GetGrowth()
                emit("step", label, "player", pid, "city", c:GetID(), "turn", Game.GetCurrentGameTurn(), "pop", c:GetPopulation(),
                    "amenities", call(g, "GetAmenities"), "fromLuxuries", call(g, "GetAmenitiesFromLuxuries"),
                    "happiness", call(g, "GetHappiness"), "amounts", amounts(player))
            end
        end
    end
end

local PID, AI = 0, 1
local p0, p1 = Players[PID], Players[AI]
if p0 == nil or p1 == nil then emit("step", "setup", "err", "need_players_0_and_1") return end
for _, pid in ipairs({ PID, AI }) do
    local cap = ensureCity(pid)
    pcall(grantTech, Players[pid], "TECH_BRONZE_WORKING")
    pcall(function() Players[pid]:GetTreasury():ChangeGoldBalance(1000) end)
    if cap ~= nil and pid == PID and cap:GetPopulation() < 3 then pcall(function() cap:ChangePopulation(3 - cap:GetPopulation()) end) end
    emit("step", "setup", "player", pid, "capital", cap ~= nil and (cap:GetX() .. "," .. cap:GetY()) or "none",
        "pop", cap ~= nil and cap:GetPopulation() or "none")
end
pcall(function()
    p0:GetDiplomacy():SetHasMet(AI)
    p1:GetDiplomacy():SetHasMet(PID)
end)
setProp("TSODCE_P4_PID", PID)
setProp("TSODCE_P4_AI", AI)

local cap = p0:GetCities():GetCapitalCity()
if cap == nil then emit("step", "setup", "err", "no_capital") return end
local center = Map.GetPlot(cap:GetX(), cap:GetY())
for _, k in ipairs({ "SILK", "WINE", "IRON" }) do center:SetProperty("TSOD_CE_GORGON_PROBE_IMP_" .. k, 0) end
if prop("TSODCE_P4_ATTACHED") == nil then
    for _, id in ipairs({ "TSOD_CE_GORGON_PROBE_IMPORT_SILK", "TSOD_CE_GORGON_PROBE_IMPORT_WINE", "TSOD_CE_GORGON_PROBE_EXTRACT_IRON" }) do
        local ok, err = pcall(function() p0:AttachModifierByID(id) end)
        emit("step", "attach", "modifier", id, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
    end
    setProp("TSODCE_P4_ATTACHED", 1)
end

-- own copy: improve a Silk or Wine plot inside the border (the improvement that lists the resource)
local own = "none"
for _, p in ipairs(cap:GetOwnedPlots()) do
    local rt = p:GetResourceType()
    if rt ~= nil and rt >= 0 and p:GetImprovementType() == -1 then
        local rName = GameInfo.Resources[rt] and GameInfo.Resources[rt].ResourceType
        if rName == RES.SILK or rName == RES.WINE then
            for row in GameInfo.Improvement_ValidResources() do
                if row.ResourceType == rName and GameInfo.Improvements[row.ImprovementType] ~= nil then
                    local imp = GameInfo.Improvements[row.ImprovementType]
                    local ok = pcall(ImprovementBuilder.SetImprovementType, p, imp.Index, PID)
                    emit("step", "own", "luxury", rName, "plot", p:GetX() .. "," .. p:GetY(), "improvement", imp.ImprovementType,
                        "improved", ok and p:GetImprovementType() == imp.Index)
                    own = rName
                    break
                end
            end
        end
    end
    if own ~= "none" then break end
end
if own == "none" then emit("step", "own", "luxury", "none") end
readAll("baseline")
