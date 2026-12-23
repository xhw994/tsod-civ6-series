-- X1 watcher: read the growth modifier and its parts of every scenario city each turn, end the turn, stop after one stage. State: InGame.
-- Precondition: x1_setup.lua ran (game properties TSODTL_X1_*), no popup holding the turn. Game property TSODTL_X1_WATCH_MAX sets the
-- readings per stage (default 6: k0 right after the attach, then k1..k5 after turn processing; k0 is not judged because attached
-- modifiers show only after the next turn).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x1_watch.lua --timeout 30
-- The handler on Events.LocalPlayerTurnBegin keeps going after the call returns and prints to Lua.log. If the game sits on a
-- blocker, run tuner_client.py run InGame -e "TSODTL_X1_STEP()" once. Wait for part=done, then run x1_stage.lua and this file again.
-- Judge: k1..k5 overall within 0.0005 of 0 (a negative value fails; minOverall shows it); k2..k5 |dFood| <= 0.05; population k1 to k5 unchanged (control C0: overall > 0 and growth visible).
-- dFood1 (the first turn after the attach) is printed, not judged.
-- Output: TSODTL_PROBE x1 part=read stage=A k=.. turn=.. scn=.. pop=.. overall=.. housing=.. happy=.. other=.. occ=.. loyalty=.. model=..
--   food=.. surplus=.. dFood=.. expD=.. turnsGrow=..; then part=verdict per city, part=summary, part=done.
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
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local stage = prop("TSODTL_X1_STAGE") or "A"
local n = prop("TSODTL_X1_N")
if n == nil then
    emit("x1", "part", "watch", "err", "run_x1_setup_first")
    return
end
local maxRec = prop("TSODTL_X1_WATCH_MAX") or 6
local pid = prop("TSODTL_PLAYER") or Game.GetLocalPlayer()
local EPS, EPS_FOOD = 0.0005, 0.05

if TSODTL_X1_HANDLER ~= nil then pcall(Events.LocalPlayerTurnBegin.Remove, TSODTL_X1_HANDLER) end
if TSODTL_X1_BLOCK_HANDLER ~= nil then pcall(Events.EndTurnBlockingChanged.Remove, TSODTL_X1_BLOCK_HANDLER) end

local scn = {}
for i = 1, n do
    scn[i] = { name = prop("TSODTL_X1_SCN_" .. i), id = prop("TSODTL_X1_CITY_" .. i), stop = prop("TSODTL_X1_STOP_" .. i), reads = {} }
end
local w = { lastTurn = nil, records = 0, done = false, armed = false, retry = 0, blocking = -1 }

-- growth modifier parts are fractions (0.2) or percents (20) depending on the getter; read both as fractions
local function norm(v)
    if type(v) ~= "number" then return 0 end
    if math.abs(v) > 5 then return v / 100 end
    return v
end
local function num(v) if type(v) == "number" then return v end end

local function readOne(s, k, turn, cities)
    local city = cities:FindID(s.id)
    if city == nil then
        emit("x1", "part", "read", "stage", stage, "k", k, "scn", s.name, "err", "city_missing")
        return
    end
    local g = city:GetGrowth()
    local pop = city:GetPopulation()
    local overall = call(g, "GetOverallGrowthModifier")
    local housing, happy = call(g, "GetHousingGrowthModifier"), call(g, "GetHappinessGrowthModifier")
    local other, occ = call(g, "GetOtherGrowthModifier"), call(g, "GetOccupationGrowthModifier")
    local loy = call(g, "GetLoyaltyGrowthModifier")
    local food, surplus = call(g, "GetFood"), call(g, "GetFoodSurplus")
    local model = math.max(0, norm(housing) * (1 + norm(happy) + norm(other) + norm(occ) + norm(loy)))
    local prev = s.reads[k - 1]
    local dFood
    if prev ~= nil and prev.pop == pop and num(food) and num(prev.food) then dFood = food - prev.food end
    local expD = (num(surplus) and num(overall)) and surplus * overall or nil
    s.reads[k] = { pop = pop, overall = num(overall), food = num(food), dFood = dFood }
    emit("x1", "part", "read", "stage", stage, "k", k, "turn", turn, "scn", s.name, "city", s.id, "pop", pop,
        "overall", overall, "housing", housing, "happy", happy, "other", other, "occ", occ, "loyalty", loy, "model", model,
        "food", food, "surplus", surplus, "threshold", call(g, "GetGrowthThreshold"), "dFood", dFood, "expD", expD,
        "turnsGrow", call(g, "GetTurnsUntilGrowth"), "turnsStarve", call(g, "GetTurnsUntilStarvation"),
        "happiness", call(g, "GetHappiness"))
end

-- overall is judged on k1..k5; food and population on k2..k5 because the turn processed right after an attach may still use the old
-- modifiers (that first step is printed as dFood1, not judged)
local function verdict(s)
    local first, last = s.reads[1], s.reads[maxRec - 1]
    local zeroAll, maxOverall, minOverall, maxAbsD, anyD = true, 0, 0, 0, false
    for k = 1, maxRec - 1 do
        local r = s.reads[k]
        if r ~= nil then
            local o = r.overall or 0
            if math.abs(o) > EPS then zeroAll = false end
            if o > maxOverall then maxOverall = o end
            if o < minOverall then minOverall = o end
            if k >= 2 and r.dFood ~= nil then
                anyD = true
                if math.abs(r.dFood) > maxAbsD then maxAbsD = math.abs(r.dFood) end
            end
        end
    end
    local popStart, popEnd = first and first.pop, last and last.pop
    local grew = popStart ~= nil and popEnd ~= nil and popEnd > popStart
    local lost = popStart ~= nil and popEnd ~= nil and popEnd < popStart
    local pass
    if s.stop == 0 then
        pass = maxOverall > EPS and (grew or maxAbsD > EPS_FOOD)
    else
        pass = zeroAll and not grew and not lost and maxAbsD <= EPS_FOOD
    end
    emit("x1", "part", "verdict", "stage", stage, "scn", s.name, "kind", s.stop == 0 and "control" or "stop", "stop", s.stop,
        "pass", pass, "zeroAll", zeroAll, "maxOverall", maxOverall, "minOverall", minOverall, "maxAbsDFood", anyD and maxAbsD or nil, "dFood1", first and first.dFood,
        "popStart", popStart, "popEnd", popEnd, "grew", grew, "lost", lost)
    return pass
end

local function finish(reason)
    w.done = true
    local fails = {}
    for _, s in ipairs(scn) do
        if not verdict(s) then fails[#fails + 1] = s.name end
    end
    emit("x1", "part", "summary", "stage", stage, "cities", n, "fail", #fails > 0 and table.concat(fails, ",") or "none")
    emit("x1", "part", "done", "stage", stage, "reason", reason, "records", w.records, "turn", Game.GetCurrentGameTurn())
end

-- queue a production for cities that have none: an empty queue blocks the turn even for UserForced
local function production()
    for _, c in Players[pid]:GetCities():Members() do
        local q = c:GetBuildQueue()
        if q:GetSize() == 0 then
            local pick
            for _, name in ipairs({ "UNIT_BUILDER", "UNIT_SCOUT", "UNIT_SLINGER", "UNIT_WARRIOR" }) do
                local u = GameInfo.Units[name]
                if u and q:CanProduce(u.Hash, true) then pick = u break end
            end
            if pick then
                local p = {}
                p[CityOperationTypes.PARAM_UNIT_TYPE] = pick.Hash
                p[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_EXCLUSIVE_INSERT
                CityManager.RequestOperation(c, CityOperationTypes.BUILD, p)
            end
        end
    end
end

local function choose()
    local B = EndTurnBlockingTypes
    if w.blocking == B.ENDTURN_BLOCKING_CIVIC then
        local culture = Players[pid]:GetCulture()
        for c in GameInfo.Civics() do
            if culture:CanProgress(c.Index) then
                local p = {}
                p[PlayerOperations.PARAM_CIVIC_TYPE] = c.Hash
                p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
                UI.RequestPlayerOperation(pid, PlayerOperations.PROGRESS_CIVIC, p)
                return
            end
        end
    elseif w.blocking == B.ENDTURN_BLOCKING_RESEARCH then
        local techs = Players[pid]:GetTechs()
        for t in GameInfo.Technologies() do
            if techs:CanResearch(t.Index) then
                local p = {}
                p[PlayerOperations.PARAM_TECH_TYPE] = t.Hash
                p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
                UI.RequestPlayerOperation(pid, PlayerOperations.RESEARCH, p)
                return
            end
        end
    end
end

local function endTurn()
    if w.done then return end
    local okP, errP = pcall(production)
    local okC, errC = pcall(choose)
    if not okP or not okC then emit("x1", "part", "unblock_error", "err", okP and errC or errP) end
    w.armed = true
    local ok, err = pcall(UI.RequestAction, ActionTypes.ACTION_ENDTURN, { REASON = "UserForced" })
    if not ok then emit("x1", "part", "endturn_error", "err", err) end
end

local function record()
    local turn = Game.GetCurrentGameTurn()
    if w.done or w.lastTurn == turn then return end
    w.lastTurn, w.armed, w.retry = turn, false, 0
    local k = w.records
    w.records = k + 1
    local cities = Players[pid]:GetCities()
    for _, s in ipairs(scn) do readOne(s, k, turn, cities) end
    if type(TSODTL_X2_READ) == "function" then pcall(TSODTL_X2_READ, "turn") end
    if w.records >= maxRec then finish("max_records") end
end

TSODTL_X1_STEP = function() record() endTurn() end
TSODTL_X1_HANDLER = function() record() endTurn() end
-- a blocker that clears later (production, research, civic) needs the request again; bounded retries on the same turn
TSODTL_X1_BLOCK_HANDLER = function(prev, new)
    w.blocking = new
    if w.done or not w.armed or w.lastTurn ~= Game.GetCurrentGameTurn() or w.retry >= 4 then return end
    w.retry = w.retry + 1
    endTurn()
end
Events.LocalPlayerTurnBegin.Add(TSODTL_X1_HANDLER)
Events.EndTurnBlockingChanged.Add(TSODTL_X1_BLOCK_HANDLER)
emit("x1", "part", "watch", "stage", stage, "cities", n, "maxRecords", maxRec, "turn", Game.GetCurrentGameTurn())
TSODTL_X1_STEP()
