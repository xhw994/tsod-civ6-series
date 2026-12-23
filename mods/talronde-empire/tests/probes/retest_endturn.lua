-- Retest turn pass (the steps of rite_endturn.lua, kept apart so this harness does not depend on another package's probe). State: InGame.
-- Status: probe, not yet run in game; the requests are those of rite_endturn.lua.
-- Parameters: the driver puts "local RT = { close=true|false }" in front of the file; close=true ends open diplomacy sessions first (they block the turn).
-- One call asks for one turn: queues a unit in cities with an empty queue, picks a civic and a research when none is set, then ACTION_ENDTURN with UserForced.
-- Output: TSODTL_PROBE rtend part=endturn turn=.. request=.. closed=..
local P = RT or {}
local pid = Game.GetLocalPlayer()
local player = Players[pid]
local closed = 0
if P.close then
    for _, other in ipairs(PlayerManager.GetAliveMajors()) do
        if other:GetID() ~= pid then
            local ok, sid = pcall(function() return DiplomacyManager.FindOpenSessionID(pid, other:GetID()) end)
            if ok and sid ~= nil then
                pcall(function() DiplomacyManager.CloseSession(sid) end)
                closed = closed + 1
            end
        end
    end
end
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
                break
            end
        end
    end
end
local culture = player:GetCulture()
if culture:GetProgressingCivic() == -1 then
    for c in GameInfo.Civics() do
        if culture:CanProgress(c.Index) then
            local p = {}
            p[PlayerOperations.PARAM_CIVIC_TYPE] = c.Hash
            p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
            UI.RequestPlayerOperation(pid, PlayerOperations.PROGRESS_CIVIC, p)
            break
        end
    end
end
local techs = player:GetTechs()
if techs:GetResearchingTech() == -1 then
    for t in GameInfo.Technologies() do
        if techs:CanResearch(t.Index) then
            local p = {}
            p[PlayerOperations.PARAM_TECH_TYPE] = t.Hash
            p[PlayerOperations.PARAM_INSERT_MODE] = PlayerOperations.VALUE_EXCLUSIVE
            UI.RequestPlayerOperation(pid, PlayerOperations.RESEARCH, p)
            break
        end
    end
end
local ok, err = pcall(UI.RequestAction, ActionTypes.ACTION_ENDTURN, { REASON = "UserForced" })
print("TSODTL_PROBE rtend part=endturn turn=" .. Game.GetCurrentGameTurn() .. " request=" .. tostring(ok) .. " closed=" .. closed)
