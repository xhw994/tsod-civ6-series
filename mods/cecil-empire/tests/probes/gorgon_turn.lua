-- Turn helper for the Gorgon probes: queue a production where a city has none, pick a research or civic when one blocks, end the turn. State: InGame.
-- Precondition: a running match, player 0 is the local player and it is player 0's turn.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_turn.lua --timeout 30
-- More than one turn: first send  python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame -e "TSODCE_TURNS_LEFT=2"  (that many extra turns after the first).
-- Output: [TsoDCE-TURN] step=request turn=N when the end-turn request goes out, step=begin turn=N when the next turn of player 0 starts.
-- Wait for step=begin in Lua.log before reading; a blocker that clears later is retried up to four times per turn.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-TURN]"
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

local PID = Game.GetLocalPlayer()
TSODCE_TURNS_LEFT = TSODCE_TURNS_LEFT or 0
local state = TSODCE_TURN_STATE or {}
TSODCE_TURN_STATE = state
state.retry, state.blocking = 0, state.blocking

-- an empty queue blocks the turn even for UserForced
local function production()
    for _, c in Players[PID]:GetCities():Members() do
        local q = c:GetBuildQueue()
        if q:GetSize() == 0 then
            local pick
            for _, name in ipairs({ "UNIT_BUILDER", "UNIT_SCOUT", "UNIT_WARRIOR" }) do
                local u = GameInfo.Units[name]
                if u ~= nil and q:CanProduce(u.Hash, true) then pick = u break end
            end
            if pick ~= nil then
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
    if state.blocking == B.ENDTURN_BLOCKING_CIVIC then
        local culture = Players[PID]:GetCulture()
        for c in GameInfo.Civics() do
            if culture:CanProgress(c.Index) then
                local p = {}
                p[PlayerOperations.PARAM_CIVIC_TYPE] = c.Hash
                p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
                UI.RequestPlayerOperation(PID, PlayerOperations.PROGRESS_CIVIC, p)
                return
            end
        end
    elseif state.blocking == B.ENDTURN_BLOCKING_RESEARCH then
        local techs = Players[PID]:GetTechs()
        for t in GameInfo.Technologies() do
            if techs:CanResearch(t.Index) then
                local p = {}
                p[PlayerOperations.PARAM_TECH_TYPE] = t.Hash
                p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
                UI.RequestPlayerOperation(PID, PlayerOperations.RESEARCH, p)
                return
            end
        end
    end
end
local function endTurn()
    local okP, errP = pcall(production)
    local okC, errC = pcall(choose)
    if not okP or not okC then emit("step", "unblock_error", "err", tostring(okP and errC or errP):sub(1, 80)) end
    state.armed = true
    local ok, err = pcall(UI.RequestAction, ActionTypes.ACTION_ENDTURN, { REASON = "UserForced" })
    emit("step", "request", "turn", Game.GetCurrentGameTurn(), "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
end

if TSODCE_TURN_HANDLERS ~= nil then
    pcall(Events.LocalPlayerTurnBegin.Remove, TSODCE_TURN_HANDLERS.begin)
    pcall(Events.EndTurnBlockingChanged.Remove, TSODCE_TURN_HANDLERS.block)
end
TSODCE_TURN_HANDLERS = {
    begin = function()
        state.retry, state.armed = 0, false
        emit("step", "begin", "turn", Game.GetCurrentGameTurn(), "left", TSODCE_TURNS_LEFT)
        if TSODCE_TURNS_LEFT > 0 then
            TSODCE_TURNS_LEFT = TSODCE_TURNS_LEFT - 1
            endTurn()
        end
    end,
    block = function(prev, new)
        state.blocking = new
        if state.armed and state.retry < 4 then
            state.retry = state.retry + 1
            endTurn()
        end
    end,
}
Events.LocalPlayerTurnBegin.Add(TSODCE_TURN_HANDLERS.begin)
Events.EndTurnBlockingChanged.Add(TSODCE_TURN_HANDLERS.block)
endTurn()
