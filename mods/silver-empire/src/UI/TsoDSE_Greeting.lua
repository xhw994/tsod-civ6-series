-- Series crossover (Cecil): the leader screen shows Belsetia's own lines to a Gawain player, for greetings, for a surprise war and for other wars.
-- Dialogue keys have no "other leader" slot, so the line is written into the base view's label after it applies the statement.

local BELSETIA = 'LEADER_TSOD_BELSETIA_MORNINGSTAR'
local GAWAIN = 'LEADER_TSOD_GAWAIN_CECIL'
local LABEL = '/InGame/DiplomacyActionView/LeaderResponseText'

local function LeaderOf(iPlayer)
    local pConfig = iPlayer ~= nil and iPlayer >= 0 and PlayerConfigurations[iPlayer] or nil
    return pConfig and pConfig:GetLeaderTypeName() or nil
end

-- The line for this statement, or nil to keep the leader's usual one. A greeting counts only when Belsetia is the one speaking first;
-- a war counts whichever side declares it. Every other war type is a DECLARE_..._WAR statement (golden age and retribution included).
local function LineFor(sType, sSubType, sSpeaker)
    if sType == nil then
        return nil
    end
    if sType == 'DECLARE_SURPRISE_WAR' then
        return 'LOC_TSOD_SILVER_SURPRISE_WAR_GAWAIN'
    end
    if string.sub(sType, 1, 8) == 'DECLARE_' and string.find(sType, 'WAR', 9, true) ~= nil then
        return 'LOC_TSOD_SILVER_WAR_GAWAIN'
    end
    if (sSubType == nil or sSubType == 'NONE') and sSpeaker == BELSETIA
        and (sType == 'GREETING' or string.sub(sType, 1, 10) == 'FIRST_MEET') then
        return 'LOC_TSOD_SILVER_GREETING_GAWAIN'
    end
    return nil
end

local function OnDiplomacyStatement(iFrom, iTo, kVariants)
    local iLocal = Game.GetLocalPlayer()
    if iFrom ~= iLocal and iTo ~= iLocal then
        return
    end
    local iOther = iFrom == iLocal and iTo or iFrom
    if LeaderOf(iLocal) ~= GAWAIN or LeaderOf(iOther) ~= BELSETIA then
        return
    end
    local sLine = LineFor(DiplomacyManager.GetKeyName(kVariants.StatementType),
        DiplomacyManager.GetKeyName(kVariants.StatementSubType), LeaderOf(kVariants.FromPlayer))
    local pLabel = sLine and ContextPtr:LookUpControl(LABEL)
    if pLabel ~= nil then
        pLabel:SetText(Locale.Lookup(sLine))
    end
end

Events.DiplomacyStatement.Add(OnDiplomacyStatement)
print('[TsoDSE] Greeting ready')
