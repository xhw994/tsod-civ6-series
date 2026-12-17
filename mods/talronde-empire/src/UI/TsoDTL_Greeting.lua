-- Series crossover greetings: when a Talronde leader opens the first meeting with a leader of another series mod, the leader screen shows that pair's own line.
-- Dialogue keys have no "other leader" slot, so the line is written into the base view's label after it applies the statement.
-- The pairs are the rows of TSOD_TALRONDE_GreetingPairs; each Compat file adds its rows only when the other mod is in use, so no row means no greeting.

local PAIRS_TABLE = 'TSOD_TALRONDE_GreetingPairs'
local LABEL = '/InGame/DiplomacyActionView/LeaderResponseText'
-- The engine sends one of these per pair, once. The follow-ups (..._POSITIVE, ..._NO_MANS_INFO_EXCHANGE) keep the leader's usual line.
local OPENERS = { FIRST_MEET_NEAR_RECIPIENT = true, FIRST_MEET_VISIT_RECIPIENT = true, FIRST_MEET_NEAR_INITIATOR = true, FIRST_MEET_NO_MANS = true }

local m_Lines = {}      -- "speaker leader|other leader" -> text tag
local m_LineCount = 0
local m_Greeted = {}    -- "speaker player:local player" -> true once the line was written

local function LeaderOf(iPlayer)
    local pConfig = iPlayer ~= nil and iPlayer >= 0 and PlayerConfigurations[iPlayer] or nil
    return pConfig and pConfig:GetLeaderTypeName() or nil
end

-- A missing table or an empty one both leave no pairs.
local function ReadPairs()
    local kRows = GameInfo[PAIRS_TABLE]
    if kRows == nil then
        return
    end
    for kRow in kRows() do
        m_Lines[kRow.SpeakerLeader .. '|' .. kRow.OtherLeader] = kRow.TextTag
        m_LineCount = m_LineCount + 1
    end
end

local function OnDiplomacyStatement(iFrom, iTo, kVariants)
    local iLocal = Game.GetLocalPlayer()
    if iFrom ~= iLocal and iTo ~= iLocal then
        return
    end
    local iSpeaker = kVariants.FromPlayer
    local sKey = tostring(iSpeaker) .. ':' .. tostring(iLocal)
    if m_Greeted[sKey] then
        return
    end
    local sSubType = DiplomacyManager.GetKeyName(kVariants.StatementSubType)
    if not OPENERS[DiplomacyManager.GetKeyName(kVariants.StatementType)] or (sSubType ~= nil and sSubType ~= 'NONE') then
        return
    end
    local sSpeaker, sOther = LeaderOf(iSpeaker), LeaderOf(iLocal)
    local sTag = sSpeaker ~= nil and sOther ~= nil and m_Lines[sSpeaker .. '|' .. sOther] or nil
    if sTag == nil then
        return
    end
    local sLine = Locale.Lookup(sTag)
    local pLabel = ContextPtr:LookUpControl(LABEL)
    if pLabel == nil or sLine == nil or sLine == '' or sLine == sTag then
        return
    end
    pLabel:SetText(sLine)
    m_Greeted[sKey] = true
    print('[TsoDTL] Greeting shown: ' .. sTag .. ' to player ' .. tostring(iLocal))
end

ReadPairs()
Events.DiplomacyStatement.Add(OnDiplomacyStatement)
print('[TsoDTL] Greeting ready, ' .. m_LineCount .. ' pair(s) registered')
