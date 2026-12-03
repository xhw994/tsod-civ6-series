-- Sacred Covenant (Gameplay): the diplomatic victory point for each just war, and the +1 diplomatic visibility that watched civilizations give
-- once Diplomatic Service is known. The war ban is data (Core/TsoDSE_Leader.sql); the observed civilizations come from TsoDSE_Accounting.
-- State: numeric properties on the player. A war pays once however often the event repeats; the record is cleared when peace is made.

local TRAIT_LEADER = 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR'
local CIVIC_DIPLOMATIC_SERVICE = 'CIVIC_DIPLOMATIC_SERVICE'
local MODIFIER_POOL = 32
local MODIFIER_PREFIX = 'TSOD_SILVER_JUST_WAR_DVP_'
local KEY_NEXT = 'TSOD_SILVER_JUST_WAR_DVP_NEXT'
local KEY_WAR = 'TSOD_SILVER_JUSTWAR_'            -- + the other player: 1 while that war has paid
local KEY_VIS = 'TSOD_SILVER_VISIBILITY_'         -- + the other player: the visibility level this script set last (0/nil = none)
local NOTIFY_SLOT = 'USER_DEFINED_7'

local Covenant = {}
local tSilverLeaders = {}
local hNotify = nil
local iCivic = -1

local function Log(sText)
    print('[TsoDSE] Covenant: ' .. sText)
end

local function IsSilverLeader(iPlayer)
    local pConfig = PlayerConfigurations[iPlayer]
    local pPlayer = Players[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverLeaders[pConfig:GetLeaderTypeName()] == true
end

local function IsMajor(iPlayer)
    local pPlayer = Players[iPlayer]
    return pPlayer ~= nil and pPlayer:IsMajor()
end

local function Notify(iPlayer, sMessage, sSummary)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not pPlayer:IsHuman() or hNotify == nil then
        return
    end
    local bOk, sErr = pcall(function()
        NotificationManager.SendNotification(iPlayer, hNotify, Locale.Lookup(sMessage), Locale.Lookup(sSummary))
    end)
    if not bOk then
        Log('notification failed: ' .. tostring(sErr))
    end
end

-- ---------------------------------------------------------------- just wars

-- One diplomatic victory point, from the next free modifier of the pool.
local function GrantPoint(iPlayer, iOther)
    local pPlayer = Players[iPlayer]
    local iNext = (pPlayer:GetProperty(KEY_NEXT) or 0) + 1
    if iNext > MODIFIER_POOL then
        Log('player ' .. iPlayer .. ' used the whole pool of ' .. MODIFIER_POOL .. ' points, no more are paid')
        return false
    end
    local sModifier = string.format('%s%02d', MODIFIER_PREFIX, iNext)
    pPlayer:SetProperty(KEY_NEXT, iNext)
    pPlayer:AttachModifierByID(sModifier)
    Log('player ' .. iPlayer .. ' +1 diplomatic victory point for the war with player ' .. iOther .. ' (' .. sModifier .. ')')
    Notify(iPlayer, 'LOC_TSOD_SILVER_JUSTWAR_MESSAGE', 'LOC_TSOD_SILVER_JUSTWAR_SUMMARY')
    return true
end

-- Silver is in a war with a major civilization, whoever declared it: a declaration on her, a just war she declared (the unjust ones are banned),
-- or an alliance that brought her in. Pays once per war.
local function OnWar(iPlayer, iOther)
    if not IsSilverLeader(iPlayer) or not IsMajor(iOther) then
        return
    end
    local pPlayer = Players[iPlayer]
    local sKey = KEY_WAR .. iOther
    if pPlayer:GetProperty(sKey) == 1 then
        return
    end
    pPlayer:SetProperty(sKey, 1)
    GrantPoint(iPlayer, iOther)
end

local function OnDeclareWar(iFirst, iSecond)
    OnWar(iFirst, iSecond)
    OnWar(iSecond, iFirst)
end

local function OnMakePeace(iFirst, iSecond)
    for _, tPair in ipairs({ { iFirst, iSecond }, { iSecond, iFirst } }) do
        local pPlayer = Players[tPair[1]]
        if pPlayer ~= nil and pPlayer:GetProperty(KEY_WAR .. tPair[2]) ~= nil then
            pPlayer:SetProperty(KEY_WAR .. tPair[2], nil)
        end
    end
end

-- ---------------------------------------------------------------- visibility

local function HasDiplomaticService(pPlayer)
    return iCivic >= 0 and pPlayer:GetCulture():HasCivic(iCivic) == true
end

-- Raises the diplomatic visibility on every watched civilization by 1 above the value the engine computes, and takes it back when the watch ends.
-- The engine recomputes visibility itself; a level this script set is recognised by its being unchanged since, and then left alone.
local function SyncVisibility(iPlayer)
    local pPlayer = Players[iPlayer]
    local pDiplo = pPlayer:GetDiplomacy()
    local tWanted = {}
    if HasDiplomaticService(pPlayer) and ExposedMembers.TsoDSE_Accounting ~= nil then
        for _, iOther in ipairs(ExposedMembers.TsoDSE_Accounting.GetObserved(iPlayer)) do
            tWanted[iOther] = true
        end
    end
    for _, pOther in ipairs(PlayerManager.GetAliveMajors()) do
        local iOther = pOther:GetID()
        if iOther ~= iPlayer then
            local iSet = pPlayer:GetProperty(KEY_VIS .. iOther) or 0
            local iNow = pDiplo:GetVisibilityOn(iOther)
            local bHeld = iSet > 0 and iNow == iSet
            if tWanted[iOther] and not bHeld then
                local iBase = iNow
                pDiplo:SetVisibilityOn(iOther, iBase + 1)
                pPlayer:SetProperty(KEY_VIS .. iOther, pDiplo:GetVisibilityOn(iOther))
                Log('player ' .. iPlayer .. ' visibility on ' .. iOther .. ' ' .. iBase .. ' -> ' .. pDiplo:GetVisibilityOn(iOther))
            elseif (not tWanted[iOther]) and bHeld then
                pDiplo:SetVisibilityOn(iOther, iNow - 1)
                pPlayer:SetProperty(KEY_VIS .. iOther, nil)
                Log('player ' .. iPlayer .. ' visibility on ' .. iOther .. ' back to ' .. pDiplo:GetVisibilityOn(iOther))
            elseif (not tWanted[iOther]) and iSet > 0 then
                pPlayer:SetProperty(KEY_VIS .. iOther, nil)
            end
        end
    end
end

local function OnPlayerTurn(iPlayer)
    if not IsSilverLeader(iPlayer) then
        return
    end
    local pAccounting = ExposedMembers.TsoDSE_Accounting
    if pAccounting ~= nil then
        pAccounting.Refresh(iPlayer)
    end
    local bOk, sErr = pcall(SyncVisibility, iPlayer)
    if not bOk then
        Log('visibility sync failed: ' .. tostring(sErr))
    end
end

-- Test and console hooks.
function Covenant.OnWar(iPlayer, iOther) OnWar(iPlayer, iOther) end
function Covenant.SyncVisibility(iPlayer) return pcall(SyncVisibility, iPlayer) end

local function Subscribe(sName, fnAdd)
    local bOk, sErr = pcall(fnAdd)
    if not bOk then
        Log(sName .. ' not available: ' .. tostring(sErr))
    end
end

local function Initialize()
    for tRow in GameInfo.LeaderTraits() do
        if tRow.TraitType == TRAIT_LEADER then
            tSilverLeaders[tRow.LeaderType] = true
        end
    end
    local tCivic = GameInfo.Civics[CIVIC_DIPLOMATIC_SERVICE]
    iCivic = tCivic ~= nil and tCivic.Index or -1
    if NotificationTypes ~= nil then
        hNotify = NotificationTypes[NOTIFY_SLOT]
    end
    Subscribe('DiplomacyDeclareWar', function() Events.DiplomacyDeclareWar.Add(OnDeclareWar) end)
    Subscribe('DiplomacyMakePeace', function() Events.DiplomacyMakePeace.Add(OnMakePeace) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurn) end)
    Subscribe('PlayerTurnActivated', function() Events.PlayerTurnActivated.Add(OnPlayerTurn) end)
    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Covenant = Covenant
    Log('module initialized')
end

Initialize()
