-- Series crossover (Cecil): when Belsetia greets a Gawain player, the leader screen shows her line to him.
-- Dialogue keys have no "other leader" slot, so the line is written into the base view's label after it applies the statement.

local BELSETIA = 'LEADER_TSOD_BELSETIA_MORNINGSTAR'
local GAWAIN = 'LEADER_TSOD_GAWAIN_CECIL'
local LABEL = '/InGame/DiplomacyActionView/LeaderResponseText'

local function LeaderOf(iPlayer)
    local pConfig = iPlayer ~= nil and iPlayer >= 0 and PlayerConfigurations[iPlayer] or nil
    return pConfig and pConfig:GetLeaderTypeName() or nil
end

local function IsGreeting(sType, sSubType)
    if sType == nil or (sSubType ~= nil and sSubType ~= 'NONE') then
        return false
    end
    return sType == 'GREETING' or string.sub(sType, 1, 10) == 'FIRST_MEET'
end

local function OnDiplomacyStatement(iFrom, iTo, kVariants)
    local iLocal = Game.GetLocalPlayer()
    if iFrom ~= iLocal and iTo ~= iLocal then
        return
    end
    if LeaderOf(iLocal) ~= GAWAIN or LeaderOf(kVariants.FromPlayer) ~= BELSETIA then
        return
    end
    local sSubType = DiplomacyManager.GetKeyName(kVariants.StatementSubType)
    if not IsGreeting(DiplomacyManager.GetKeyName(kVariants.StatementType), sSubType) then
        return
    end
    local pLabel = ContextPtr:LookUpControl(LABEL)
    if pLabel ~= nil then
        pLabel:SetText(Locale.Lookup('LOC_TSOD_SILVER_GREETING_GAWAIN'))
    end
end

Events.DiplomacyStatement.Add(OnDiplomacyStatement)
print('[TsoDSE] Greeting ready')
