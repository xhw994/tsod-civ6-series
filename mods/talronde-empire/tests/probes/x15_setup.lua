-- X15 setup (#78): creates, removes, fills and consumes the gates of the two probe shapes. State: GameCore_Tuner.
-- Status: probe, not yet run in game.
-- Precondition: a running game with tests/belief_harness enabled; for the projects the city follows the control belief's religion and has the district
--   (x13_setup.lua found / convert / district).
-- One command per call, in Game properties: TSODTL_X15_CMD (default "state"), TSODTL_X15_P (player, default 0), TSODTL_X15_CITY (city id, default the
--   capital), TSODTL_X15_A.
--   state     what the city holds
--   create    CityBuildQueue:CreateBuilding of the gate A: "center" (PrereqDistrict City Center) or "none" (no PrereqDistrict)
--   remove    CityBuildings:RemoveBuilding of the gate A
--   progress  CityBuildQueue:AddProgress(A) on the current production (x15_read.lua reads it back)
--   finish    CityBuildQueue:FinishProgress
--   give      CityManager.TransferCity BY_GIFT of the city to player A (BY_CONQUEST crashes the game). The city gets a new id, printed as new=.
-- Run: tests/belief_harness/RUN.txt section "X15".
-- Judge: create: ok=true and the gate reads true; remove: false; after finish of a consuming project the consumed gate reads false.
-- Output: TSODTL_PROBE x15 part=<cmd> player=.. city=.. x=.. y=.. ok=.. err=.. hasCenter=.. hasNone=.. current=.. new=..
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
local GATES = { center = "BUILDING_TSOD_TALRONDE_BELIEF_PROBE_GATE_CENTER", none = "BUILDING_TSOD_TALRONDE_BELIEF_PROBE_GATE_NONE" }

local CMD = prop("TSODTL_X15_CMD") or "state"
local PID = prop("TSODTL_X15_P") or 0
local ARG = prop("TSODTL_X15_A")

local player = Players[PID]
local cid = prop("TSODTL_X15_CITY")
local city = player ~= nil and (cid ~= nil and player:GetCities():FindID(cid) or player:GetCities():GetCapitalCity()) or nil
if city == nil then emit("x15", "part", CMD, "err", "no_city") return end

local function has(c, key)
    local row = GameInfo.Buildings[GATES[key]]
    if row == nil then return "no_row" end
    return fmt(call(c:GetBuildings(), "HasBuilding", row.Index))
end

local x, y = city:GetX(), city:GetY()
local ok, err, new = true, "none", nil

if CMD == "create" or CMD == "remove" then
    local row = ARG ~= nil and GameInfo.Buildings[GATES[ARG] or ""] or nil
    if row == nil then emit("x15", "part", CMD, "err", "no_gate") return end
    if CMD == "create" then
        ok, err = pcall(function() city:GetBuildQueue():CreateBuilding(row.Index) end)
    else
        ok, err = pcall(function() city:GetBuildings():RemoveBuilding(row.Index) end)
    end
elseif CMD == "progress" then
    ok, err = pcall(function() city:GetBuildQueue():AddProgress(ARG) end)
elseif CMD == "finish" then
    ok, err = pcall(function() city:GetBuildQueue():FinishProgress() end)
elseif CMD == "give" then
    ok, err = pcall(CityManager.TransferCity, city, ARG, CityTransferTypes.BY_GIFT)
    for _, c in Players[ARG]:GetCities():Members() do
        if c:GetX() == x and c:GetY() == y then city, new = c, c:GetID() end
    end
elseif CMD ~= "state" then
    emit("x15", "part", CMD, "err", "unknown_command")
    return
end
emit("x15", "part", CMD, "player", city:GetOwner(), "city", city:GetID(), "x", x, "y", y, "ok", ok, "err", ok and "none" or err,
    "hasCenter", has(city, "center"), "hasNone", has(city, "none"), "current", call(city:GetBuildQueue(), "CurrentlyBuilding"), "new", new)
