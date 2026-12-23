-- Per-turn watcher: records the probe city every turn and ends the turn until the stop rule fires. State: InGame.
-- Stop rule: game property TSODTL_WATCH_MAX turns (default 12) or TSODTL_WATCH_DROPS population losses (default 2).
-- Precondition: the probe city (TSODTL_CITY_ID) and no popup holding the turn. Used by P1 (starvation) and P3 (no loss in 3 turns).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/p_turn_watch.lua --timeout 30
-- The handler on Events.LocalPlayerTurnBegin keeps going after the call returns; if no new line appears for 10 s, run
-- tuner_client.py run InGame -e "TSODTL_WATCH_STEP()" once per turn instead. Lines go to Lua.log (parse_probe_log.py).
-- Output: TSODTL_PROBE <id> step=t<k> turn=.. pop=.. food=.. surplus=.. turnsStarve=.. loyalty=.. drops=..  then step=done reason=..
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
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function pickCity()
    local player = Players[prop("TSODTL_PLAYER") or 0]
    if player == nil then return nil, nil end
    local cities, city = player:GetCities(), nil
    local want = prop("TSODTL_CITY_ID")
    if want ~= nil then city = cities:FindID(want) end
    if city == nil then city = cities:GetCapitalCity() end
    if city == nil then for _, c in cities:Members() do city = c break end end
    return city, player
end

local label = prop("TSODTL_LABEL") or "PW:watch"
local id = label:match("^([^:]+)")
local maxTurns = prop("TSODTL_WATCH_MAX") or 12
local stopDrops = prop("TSODTL_WATCH_DROPS") or 2

if TSODTL_WATCH_HANDLER ~= nil then pcall(Events.LocalPlayerTurnBegin.Remove, TSODTL_WATCH_HANDLER) end
local w = { lastTurn = nil, lastPop = nil, drops = 0, records = 0, done = false }

local function record()
    local turn = Game.GetCurrentGameTurn()
    if w.done or w.lastTurn == turn then return end
    local city = pickCity()
    if city == nil then
        w.done = true
        emit(id, "step", "done", "reason", "no_city", "turn", turn)
        return
    end
    local g, ident = city:GetGrowth(), city:GetCulturalIdentity()
    local pop = city:GetPopulation()
    if w.lastPop ~= nil and pop < w.lastPop then w.drops = w.drops + 1 end
    w.lastPop, w.lastTurn, w.records = pop, turn, w.records + 1
    emit(id, "step", "t" .. w.records, "turn", turn, "pop", pop, "food", call(g, "GetFood"),
        "surplus", call(g, "GetFoodSurplus"), "turnsStarve", call(g, "GetTurnsUntilStarvation"),
        "loyalty", call(ident, "GetLoyalty"), "loyaltyPerTurn", call(ident, "GetLoyaltyPerTurn"), "drops", w.drops)
    local reason = (w.drops >= stopDrops and "drops") or (w.records >= maxTurns and "max_turns") or nil
    if reason ~= nil then
        w.done = true
        emit(id, "step", "done", "reason", reason, "turn", turn, "drops", w.drops, "records", w.records)
    end
end

local function endTurn()
    if w.done then return end
    local ok, err = pcall(UI.RequestAction, ActionTypes.ACTION_ENDTURN, { REASON = "UserForced" })
    if not ok then emit(id, "step", "endturn_error", "err", err) end
end

TSODTL_WATCH_STEP = function() record() endTurn() end
TSODTL_WATCH_HANDLER = function() record() endTurn() end
Events.LocalPlayerTurnBegin.Add(TSODTL_WATCH_HANDLER)
TSODTL_WATCH_STEP()
