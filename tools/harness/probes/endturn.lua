-- Generic InGame end-turn helper. State: InGame.
-- Prepended with optional `local RT = { close=true|false }`.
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
-- Fill open policy slots (e.g. civs granting Turn 1 civics/slots) so FILL_CIVIC_SLOT does not block turn end.
local slotted = 0
local okOpen, nOpen = pcall(function() return culture:GetNumPolicySlotsOpen() end)
if okOpen and type(nOpen) == "number" and nOpen > 0 then
    local nSlots = culture:GetNumPolicySlots() or 0
    local used, addList = {}, {}
    for i = 0, nSlots - 1 do
        local cur = culture:GetSlotPolicy(i)
        if cur ~= nil and cur >= 0 then used[cur] = true end
    end
    for i = 0, nSlots - 1 do
        if (culture:GetSlotPolicy(i) or -1) == -1 then
            local stRow = GameInfo.GovernmentSlots[culture:GetSlotType(i)]
            local stType = stRow and stRow.GovernmentSlotType or ""
            for pol in GameInfo.Policies() do
                local okU, unlocked = pcall(function() return culture:IsPolicyUnlocked(pol.Hash) end)
                local okO, obsolete = pcall(function() return culture:IsPolicyObsolete(pol.Hash) end)
                local fits = (stType == "SLOT_WILDCARD" or pol.GovernmentSlotType == stType)
                if okU and unlocked and not (okO and obsolete) and fits and not used[pol.Index] then
                    addList[i] = pol.Hash
                    used[pol.Index] = true
                    slotted = slotted + 1
                    break
                end
            end
        end
    end
    if slotted > 0 then
        pcall(function() culture:RequestPolicyChanges({}, addList) end)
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
local ok = pcall(UI.RequestAction, ActionTypes.ACTION_ENDTURN, { REASON = "UserForced" })
print("TSOD_HARNESS part=endturn turn=" .. Game.GetCurrentGameTurn() .. " request=" .. tostring(ok) .. " closed=" .. closed .. " slotted=" .. slotted)
