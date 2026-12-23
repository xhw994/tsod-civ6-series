-- Enya harness turn pass (the same steps as rite_endturn.lua and x6_endturn.lua, kept apart so the Enya harness does not depend on another package's probe). State: InGame.
-- Status: probe, not yet run in game (copy of a probe that ran in game 2026-12-16).
-- Precondition: a running game, advisor popups off (RUN.txt). One call asks for one turn; the turn changes a few seconds later, and a blocker that clears
--   late needs the call again (the drive scripts repeat it until the turn number moved). Queues a unit in cities with an empty production queue and picks a
--   civic and a research when none is set, then UI.RequestAction(ACTION_ENDTURN, UserForced).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/enya_endturn.lua --timeout 30
-- Judge: part=endturn request=true and the turn number rises within about 10 seconds.
-- Output: TSODTL_PROBE eend part=endturn turn=.. request=.. queued=.. civic=.. research=..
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
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
local player = Players[pid]
local queued = 0
for _, c in player:GetCities():Members() do
    local q = c:GetBuildQueue()
    if q:GetSize() == 0 then
        for _, name in ipairs({ "UNIT_BUILDER", "UNIT_SCOUT", "UNIT_SLINGER", "UNIT_WARRIOR" }) do
            local u = GameInfo.Units[name]
            if u and q:CanProduce(u.Hash, true) then
                local p = {}
                p[CityOperationTypes.PARAM_UNIT_TYPE] = u.Hash
                p[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_EXCLUSIVE_INSERT
                CityManager.RequestOperation(c, CityOperationTypes.BUILD, p)
                queued = queued + 1
                break
            end
        end
    end
end
local civic, research = "keep", "keep"
if call(player:GetCulture(), "GetProgressingCivic") == -1 then
    for c in GameInfo.Civics() do
        if player:GetCulture():CanProgress(c.Index) then
            local p = {}
            p[PlayerOperations.PARAM_CIVIC_TYPE] = c.Hash
            p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
            UI.RequestPlayerOperation(pid, PlayerOperations.PROGRESS_CIVIC, p)
            civic = c.CivicType
            break
        end
    end
end
if call(player:GetTechs(), "GetResearchingTech") == -1 then
    for t in GameInfo.Technologies() do
        if player:GetTechs():CanResearch(t.Index) then
            local p = {}
            p[PlayerOperations.PARAM_TECH_TYPE] = t.Hash
            p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
            UI.RequestPlayerOperation(pid, PlayerOperations.RESEARCH, p)
            research = t.TechnologyType
            break
        end
    end
end
local ok, err = pcall(UI.RequestAction, ActionTypes.ACTION_ENDTURN, { REASON = "UserForced" })
emit("eend", "part", "endturn", "turn", Game.GetCurrentGameTurn(), "request", ok, "queued", queued, "civic", civic, "research", research,
    "err", ok and "none" or tostring(err):sub(1, 60))
