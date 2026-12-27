-- X15 read (#78): where the probe gates stand, whether the consuming projects are listed and can start, and the build queue. State: InGame.
-- Status: probe, not yet run in game. The request shapes are those of x14_pulse.lua and UI/TsoDTL_HeragorLaunch.lua.
-- Precondition: a running game with tests/belief_harness enabled; the situations are made by x13_setup.lua and x15_setup.lua.
-- Game properties: TSODTL_X15_P (player, default 0), TSODTL_X15_CITY (city id, default the capital). Optional, local player only, applied before the read:
--   TSODTL_X15_QUEUE   puts the project at the head of the queue (replaces the current production): "ec_center", "holy_center" or "ec_none"
--   TSODTL_X15_APPEND  appends the project behind the queue
--   A request applies after the script returns: read again a few seconds later.
-- Run: tests/belief_harness/RUN.txt section "X15".
-- Judge: listed = CanProduce(hash, true), can = CanProduce(hash, false), canStart = CityManager.CanStartOperation. gate at= lists the owned plots where
--   CityBuildings:GetBuildingsAtLocation holds the gate, with the district of the plot ("none" = no plot holds it).
-- Output: TSODTL_PROBE x15r part=request|city|gate|project|queue ...
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emitList(id, a, n)
    local parts = {}
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. id .. " " .. table.concat(parts, " "))
end
local function emit(id, ...) emitList(id, { ... }, select("#", ...)) end
local function call(obj, name, ...)
    if obj == nil then return "noobj" end
    local f = obj[name]
    if type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR" end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local GATES = { { "center", "BUILDING_TSOD_TALRONDE_BELIEF_PROBE_GATE_CENTER" }, { "none", "BUILDING_TSOD_TALRONDE_BELIEF_PROBE_GATE_NONE" } }
local PROJECTS = {
    { "ec_center", "PROJECT_TSOD_TALRONDE_BELIEF_PROBE_EC_CENTER" }, { "holy_center", "PROJECT_TSOD_TALRONDE_BELIEF_PROBE_HOLY_CENTER" },
    { "ec_none", "PROJECT_TSOD_TALRONDE_BELIEF_PROBE_EC_NONE" },
}

local PID = prop("TSODTL_X15_P") or 0
local player = Players[PID]
local cid = prop("TSODTL_X15_CITY")
local city = player ~= nil and (cid ~= nil and player:GetCities():FindID(cid) or player:GetCities():GetCapitalCity()) or nil
if city == nil then emit("x15r", "part", "city", "err", "no_city") return end
local queue = city:GetBuildQueue()

local function projectRow(key)
    for _, entry in ipairs(PROJECTS) do
        if entry[1] == key then return GameInfo.Projects[entry[2]] end
    end
end

local function request(property, append)
    local key = prop(property)
    if key == nil then return end
    local row = projectRow(key)
    if row == nil or PID ~= Game.GetLocalPlayer() then
        emit("x15r", "part", "request", "project", key, "err", row == nil and "unknown_project" or "not_local_player")
        return
    end
    local params = { [CityOperationTypes.PARAM_PROJECT_TYPE] = row.Hash }
    if append and queue:GetSize() > 0 then
        params[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_APPEND
    else
        params[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_REPLACE_AT
        params[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = 0
    end
    local ok, err = pcall(CityManager.RequestOperation, city, CityOperationTypes.BUILD, params)
    emit("x15r", "part", "request", "project", key, "mode", append and "append" or "head", "requested", ok, "err", ok and "none" or err)
end
request("TSODTL_X15_QUEUE", false)
request("TSODTL_X15_APPEND", true)

emit("x15r", "part", "city", "player", PID, "city", city:GetID(), "x", city:GetX(), "y", city:GetY(), "turn", Game.GetCurrentGameTurn())

for _, gate in ipairs(GATES) do
    local row = GameInfo.Buildings[gate[2]]
    if row == nil then
        emit("x15r", "part", "gate", "gate", gate[1], "err", "no_row")
    else
        local buildings, plots, at = city:GetBuildings(), 0, {}
        for _, index in pairs(Map.GetCityPlots():GetPurchasedPlots(city) or {}) do
            plots = plots + 1
            for _, building in ipairs(buildings:GetBuildingsAtLocation(index)) do
                if building == row.Index then
                    local plot = Map.GetPlotByIndex(index)
                    local district = GameInfo.Districts[plot:GetDistrictType()]
                    at[#at + 1] = plot:GetX() .. "," .. plot:GetY() .. ":" .. (district ~= nil and district.DistrictType or "no_district")
                end
            end
        end
        emit("x15r", "part", "gate", "gate", gate[1], "has", call(buildings, "HasBuilding", row.Index), "pillaged", call(buildings, "IsPillaged", row.Index),
            "at", #at > 0 and table.concat(at, ";") or "none", "plots", plots)
    end
end

for _, entry in ipairs(PROJECTS) do
    local row = GameInfo.Projects[entry[2]]
    if row == nil then
        emit("x15r", "part", "project", "project", entry[1], "err", "no_row")
    else
        local ok, canStart = pcall(CityManager.CanStartOperation, city, CityOperationTypes.BUILD, { [CityOperationTypes.PARAM_PROJECT_TYPE] = row.Hash }, true)
        emit("x15r", "part", "project", "project", entry[1], "index", row.Index, "listed", call(queue, "CanProduce", row.Hash, true),
            "can", call(queue, "CanProduce", row.Hash, false), "canStart", ok and tostring(canStart) or "ERR", "cost", call(queue, "GetProjectCost", row.Index),
            "progress", call(queue, "GetProjectProgress", row.Index), "current", call(queue, "GetCurrentProductionTypeHash") == row.Hash)
    end
end

local items = {}
for slot = 0, queue:GetSize() - 1 do
    local entry = queue:GetAt(slot)
    if entry ~= nil then
        local row
        if entry.Directive == CityProductionDirectives.PROJECT then row = GameInfo.Projects[entry.ProjectType]
        elseif entry.Directive == CityProductionDirectives.TRAIN then row = GameInfo.Units[entry.UnitType]
        elseif entry.Directive == CityProductionDirectives.CONSTRUCT then row = GameInfo.Buildings[entry.BuildingType]
        elseif entry.Directive == CityProductionDirectives.ZONE then row = GameInfo.Districts[entry.DistrictType]
        end
        items[#items + 1] = slot .. ":" .. (row ~= nil and (row.ProjectType or row.UnitType or row.BuildingType or row.DistrictType) or tostring(entry.Directive))
    end
end
emit("x15r", "part", "queue", "size", queue:GetSize(), "items", #items > 0 and table.concat(items, ",") or "none")
