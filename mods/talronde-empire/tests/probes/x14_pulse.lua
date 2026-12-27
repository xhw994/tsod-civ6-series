-- X14 festival (#78, T16, T48): queues a festival project the way the production panel does. State: InGame.
-- Status: run in game for the local player, readings in docs/test-log.md. The request shape is the one of heragor_ui.lua enqueue (ProductionPanel.lua GetBuildInsertMode).
-- Precondition: the source city follows the Sacred Festival and has the district (and, for the Holy Site, a building): x13_setup.lua. Game properties
--   TSODTL_X14_P / TSODTL_X14_CITY name it, TSODTL_X14_PROJECT the project type (default PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL).
--   Player TSODTL_X14_P is the local player (InGame cannot switch: PlayerManager.SetLocalPlayerAndObserver is in GameCore_Tuner).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x14_pulse.lua --timeout 60
--   then, after a few seconds, x13_setup.lua with TSODTL_X13_CMD=finish on the same city (the CityProjectCompleted of a FinishProgress drives the pulse).
-- Judge: requested=true, a following run shows current=<projectHash>; after finish Lua.log has "[TsoDTL] Belief: festival in city ..: pulse of 200 for religion .. to .. cities";
--   queue and finish again inside 20 turns (standard speed): "cooling down until turn .., no pulse" and no pressure change.
-- Output: TSODTL_PROBE x14p part=enqueue city=.. project=.. canProduce=.. requested=.. current=.. projectHash=..  |  err=not_local_player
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
local BELIEF = "BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL"
local PROBE_BELIEF = "BELIEF_TSOD_TALRONDE_BELIEF_PROBE"

local pid = prop("TSODTL_X14_P") or 0
local name = prop("TSODTL_X14_PROJECT") or "PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL"
local project = GameInfo.Projects[name]
if pid ~= Game.GetLocalPlayer() then
    emit("x14p", "part", "enqueue", "err", "not_local_player", "want", pid, "local", Game.GetLocalPlayer())
    return
end
local player = Players[pid]
local cid = prop("TSODTL_X14_CITY")
local c = player ~= nil and (cid ~= nil and player:GetCities():FindID(cid) or player:GetCities():GetCapitalCity()) or nil
if c == nil or project == nil then
    emit("x14p", "part", "enqueue", "err", c == nil and "no_city" or "unknown_project")
    return
end
local q = c:GetBuildQueue()
local params = {}
params[CityOperationTypes.PARAM_PROJECT_TYPE] = project.Hash
params[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_REPLACE_AT
params[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = 0
local can = call(q, "CanProduce", project.Hash, false)
local ok, err = pcall(CityManager.RequestOperation, c, CityOperationTypes.BUILD, params)
emit("x14p", "part", "enqueue", "city", c:GetID(), "project", name, "canProduce", can, "requested", ok, "err", ok and "none" or err,
    "current", call(q, "GetCurrentProductionTypeHash"), "projectHash", project.Hash)
