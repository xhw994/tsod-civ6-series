-- WP6 Star Temple (Gameplay): owns the temple state machine, lands the unit when the Refit project completes, ends it on death and keeps the faith carrier in step.
-- State is a numeric Player property. Other modules go through ExposedMembers.TsoDSE_StarTemple (GameEvents fallback names below).

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local UNIT_TYPE = 'UNIT_TSOD_SILVER_STAR_TEMPLE'
local PROJECT_TYPE = 'PROJECT_TSOD_SILVER_REFIT_TEMPLE'
local TECH_TYPE = 'TECH_MACHINERY'
local CARRIER_TYPES = { 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5', 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10', 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15' }   -- faith +5/10/15% by repair stage
local TECH_BALLISTICS, TECH_ADV_BALLISTICS = 'TECH_BALLISTICS', 'TECH_ADVANCED_BALLISTICS'
local EUREKA_TURNS = { 20, 15, 10 }                         -- standard speed, by repair stage; scaled by the game speed cost multiplier
local KEY_EUREKA_LAST = 'TSOD_SILVER_TEMPLE_EUREKA_LAST'    -- turn of the last grant, or of the landing
local KEY_EUREKA_TURN = 'TSOD_SILVER_TEMPLE_EUREKA_DONE'    -- last turn this player's check ran, so a reload in the same turn cannot grant twice
local EVENT_TERMINATED = 'TSOD_SILVER_TEMPLE_TERMINATED'    -- also raised by TsoDSE_Commands when this module is not reachable
local EVENT_GARDEN = 'TSOD_SILVER_GARDEN_SETTLED'           -- fallback for TsoDSE_SereneGarden

-- Saved state. Numbers only: no official script stores a string property.
local KEY_STATE = 'TSOD_SILVER_TEMPLE_STATE'
local KEY_UNIT = 'TSOD_SILVER_TEMPLE_UNIT_ID'
local KEY_GENERATION = 'TSOD_SILVER_TEMPLE_GENERATION'
local KEY_PENDING = 'TSOD_SILVER_TEMPLE_PENDING'            -- id of the city whose Refit finished and whose temple has not landed yet
local KEY_REMOVED = 'TSOD_SILVER_TEMPLE_REMOVED_TURN'       -- turn of a removal that no receipt explained yet
local KEY_REASON = 'TSOD_SILVER_TEMPLE_END_REASON'          -- 1 crash, 2 death, 3 unexplained removal, 4 disbanded
local KEY_CRASH_TXN = 'TSOD_SILVER_CRASH_TXN'               -- written by TsoDSE_Commands from the start of a crash until the owner's next turn
local KEY_COMBAT_TURN = 'TSOD_SILVER_TEMPLE_COMBAT_TURN'    -- last game turn in which the temple attacked or was attacked

local S = { LOCKED = 0, AVAILABLE = 1, ALIVE = 2, TERMINATED = 3, GARDEN_SETTLED = 4 }
local STATE_NAMES = { [0] = 'LOCKED', 'AVAILABLE', 'ALIVE', 'TERMINATED', 'GARDEN_SETTLED' }
local NEXT_STATE = { [S.LOCKED] = S.AVAILABLE, [S.AVAILABLE] = S.ALIVE, [S.ALIVE] = S.TERMINATED, [S.TERMINATED] = S.GARDEN_SETTLED }
local REASON_CODES = { CRASH = 1, DEATH = 2, UNKNOWN = 3, DISBAND = 4 }

-- Nothing identifies a delete to Gameplay: a Gameplay UnitCommandStarted subscription gets no call for it, and neither does the UI's UnitCommandStarted.
-- A removal is therefore a battle death only when the temple fought in the last COMBAT_WINDOW turns (GameEvents.OnCombatOccurred, or UnitKilledInCombat);
-- a removal with no crash and no such combat is a disband. Set true to treat an unexplained removal as a death instead.
local UNEXPLAINED_AS_DEATH = false
local COMBAT_WINDOW = 1
local LANDING_RANGE = 2
local NOTIFY_SLOT = 'USER_DEFINED_7'

local Temple = {}
local tSilverCivs = {}
local tCombatReceipts = {}      -- ["player:unit"] = true, this session only
local bCombatEventSeen, bKilledEventSeen = false, false
local iUnitType, iProject, iTech = -1, -1, -1
local tCarriers, iBallistics, iAdvBallistics = {}, -1, -1
local hNotify = nil

local function Log(sText)
    print('[TsoDSE] StarTemple: ' .. sText)
end

local function IsSilver(iPlayer)
    local pPlayer = Players[iPlayer]
    local pConfig = PlayerConfigurations[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

local function FindUnit(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or iUnit == nil then
        return nil
    end
    return pPlayer:GetUnits():FindID(iUnit)
end

local function ReadState(iPlayer)
    local pPlayer = Players[iPlayer]
    local iState = pPlayer ~= nil and pPlayer:GetProperty(KEY_STATE) or nil
    return iState or S.LOCKED
end

-- The only writer of KEY_STATE: one step forward at a time.
local function Advance(iPlayer, iTo)
    if NEXT_STATE[ReadState(iPlayer)] ~= iTo then
        return false
    end
    Players[iPlayer]:SetProperty(KEY_STATE, iTo)
    Log('player ' .. iPlayer .. ' temple state -> ' .. STATE_NAMES[iTo])
    return true
end

local function Notify(iPlayer, sMessage, sSummary, iX, iY)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not pPlayer:IsHuman() or hNotify == nil then
        return
    end
    local bOk, sErr = pcall(function()
        NotificationManager.SendNotification(iPlayer, hNotify, Locale.Lookup(sMessage), Locale.Lookup(sSummary), iX, iY)
    end)
    if not bOk then
        Log('notification failed: ' .. tostring(sErr))
    end
end

-- ---------------------------------------------------------------- the temple unit

-- The unit whose id is saved; nil when it is gone or the id is stale.
local function StoredTemple(iPlayer)
    local iUnit = Players[iPlayer]:GetProperty(KEY_UNIT)
    local pUnit = FindUnit(iPlayer, iUnit)
    if pUnit ~= nil and pUnit:GetType() == iUnitType then
        return pUnit
    end
    return nil
end

local function FindAnyTemple(iPlayer)
    local pFound = nil
    for _, pUnit in Players[iPlayer]:GetUnits():Members() do
        if pUnit:GetType() == iUnitType and (pFound == nil or pUnit:GetID() > pFound:GetID()) then
            pFound = pUnit
        end
    end
    return pFound
end

local function CapitalOrFirstCity(iPlayer)
    local pCities = Players[iPlayer]:GetCities()
    local pCapital = pCities:GetCapitalCity()
    if pCapital ~= nil then
        return pCapital
    end
    for _, pCity in pCities:Members() do
        return pCity
    end
    return nil
end

-- ---------------------------------------------------------------- carrier (faith +5/10/15% while the temple lives)

-- Repair stage 1 from the Refit, 2 with Ballistics, 3 with Advanced Ballistics.
local function RepairStage(iPlayer)
    local pTechs = Players[iPlayer]:GetTechs()
    if iAdvBallistics >= 0 and pTechs:HasTech(iAdvBallistics) then
        return 3
    elseif iBallistics >= 0 and pTechs:HasTech(iBallistics) then
        return 2
    end
    return 1
end

-- Exactly one carrier, the one of the current stage, in the owner's capital while the temple lives; none otherwise.
local function SyncCarrier(iPlayer)
    if #tCarriers == 0 then
        return
    end
    local bAlive = ReadState(iPlayer) == S.ALIVE and StoredTemple(iPlayer) ~= nil
    local iWant = bAlive and tCarriers[RepairStage(iPlayer)] or -1
    local bHaveWanted = false
    for _, pCity in Players[iPlayer]:GetCities():Members() do
        for _, iCarrier in ipairs(tCarriers) do
            if pCity:GetBuildings():HasBuilding(iCarrier) then
                if iCarrier == iWant and not bHaveWanted then
                    bHaveWanted = true
                else
                    pCity:GetBuildings():RemoveBuilding(iCarrier)
                end
            end
        end
    end
    if iWant >= 0 and not bHaveWanted then
        local pCity = CapitalOrFirstCity(iPlayer)
        if pCity ~= nil then
            pCity:GetBuildQueue():CreateBuilding(iWant)
        end
    end
end

-- ---------------------------------------------------------------- eureka (one random technology eureka every 20/15/10 turns while the temple lives)

local function EurekaInterval(iPlayer)
    local iMultiplier = 100
    local bOk, tSpeed = pcall(function() return GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()] end)
    if bOk and tSpeed ~= nil and tSpeed.CostMultiplier ~= nil then
        iMultiplier = tSpeed.CostMultiplier
    end
    return math.max(1, math.floor(EUREKA_TURNS[RepairStage(iPlayer)] * iMultiplier / 100 + 0.5))
end

-- Unresearched technologies whose eureka is not triggered yet.
local function EurekaCandidates(pPlayer)
    local pTechs = pPlayer:GetTechs()
    local tList = {}
    for tRow in GameInfo.Technologies() do
        if not pTechs:HasTech(tRow.Index) and not pTechs:HasBoostBeenTriggered(tRow.Index) then
            table.insert(tList, tRow.Index)
        end
    end
    return tList
end

local function GrantEureka(iPlayer)
    local pPlayer = Players[iPlayer]
    local iTurn = Game.GetCurrentGameTurn()
    if ReadState(iPlayer) ~= S.ALIVE or StoredTemple(iPlayer) == nil or pPlayer:GetProperty(KEY_EUREKA_TURN) == iTurn then
        return false
    end
    pPlayer:SetProperty(KEY_EUREKA_TURN, iTurn)
    local iLast = pPlayer:GetProperty(KEY_EUREKA_LAST)
    if iLast == nil then
        pPlayer:SetProperty(KEY_EUREKA_LAST, iTurn)
        return false
    end
    if iTurn - iLast < EurekaInterval(iPlayer) then
        return false
    end
    local tList = EurekaCandidates(pPlayer)
    if #tList == 0 then
        return false
    end
    local iTech = tList[Game.GetRandNum(#tList, 'TsoDSE temple eureka') + 1]
    pPlayer:GetTechs():TriggerBoost(iTech, 0)
    pPlayer:SetProperty(KEY_EUREKA_LAST, iTurn)
    local tTech = GameInfo.Technologies[iTech]
    Log('player ' .. iPlayer .. ' temple eureka for ' .. tTech.TechnologyType .. ' (stage ' .. RepairStage(iPlayer) .. ')')
    Notify(iPlayer, 'LOC_TSOD_SILVER_TEMPLE_EUREKA_MESSAGE', 'LOC_TSOD_SILVER_TEMPLE_EUREKA_SUMMARY')
    return true
end

local function SyncGarden(iPlayer)
    local tGarden = ExposedMembers ~= nil and ExposedMembers.TsoDSE_SereneGarden or nil
    if tGarden ~= nil and tGarden.Sync ~= nil then
        local bOk, sErr = pcall(tGarden.Sync, iPlayer)
        if not bOk then
            Log('garden sync failed: ' .. tostring(sErr))
        end
    end
end

-- ---------------------------------------------------------------- landing

local function IsLandable(pPlot, iPlayer)
    if pPlot == nil or pPlot:IsWater() or pPlot:IsMountain() or pPlot:IsImpassable() then
        return false
    end
    local iOwner = pPlot:GetOwner()
    return pPlot:GetUnitCount() == 0 and (iOwner == -1 or iOwner == iPlayer)
end

-- Nearest free tile first: the city, then each ring up to LANDING_RANGE.
local function FindLandingTile(pCity, iPlayer)
    local iX, iY = pCity:GetX(), pCity:GetY()
    for iRing = 0, LANDING_RANGE do
        for dx = -LANDING_RANGE, LANDING_RANGE do
            for dy = -LANDING_RANGE, LANDING_RANGE do
                local pPlot = Map.GetPlotXYWithRangeCheck(iX, iY, dx, dy, LANDING_RANGE)
                if pPlot ~= nil and Map.GetPlotDistance(iX, iY, pPlot:GetX(), pPlot:GetY()) == iRing and IsLandable(pPlot, iPlayer) then
                    return pPlot:GetX(), pPlot:GetY()
                end
            end
        end
    end
    return nil, nil
end

local function FinishLanding(iPlayer, pUnit)
    local pPlayer = Players[iPlayer]
    pPlayer:SetProperty(KEY_UNIT, pUnit:GetID())
    pPlayer:SetProperty(KEY_GENERATION, (pPlayer:GetProperty(KEY_GENERATION) or 0) + 1)
    Advance(iPlayer, S.ALIVE)
    pPlayer:SetProperty(KEY_PENDING, nil)
    pPlayer:SetProperty(KEY_EUREKA_LAST, Game.GetCurrentGameTurn())
    SyncCarrier(iPlayer)
    Notify(iPlayer, 'LOC_TSOD_SILVER_TEMPLE_READY_MESSAGE', 'LOC_TSOD_SILVER_TEMPLE_READY_SUMMARY', pUnit:GetX(), pUnit:GetY())
end

-- Lands the one temple the saved right entitles to; safe to repeat. Returns true once the unit exists and the state is ALIVE.
local function TryLand(iPlayer, bAnnounceWaiting)
    local pPlayer = Players[iPlayer]
    local iCity = pPlayer:GetProperty(KEY_PENDING)
    if iCity == nil or ReadState(iPlayer) ~= S.AVAILABLE then
        return false
    end
    local pExisting = FindAnyTemple(iPlayer)
    if pExisting ~= nil then
        FinishLanding(iPlayer, pExisting)
        Log('player ' .. iPlayer .. ' adopted the temple unit ' .. pExisting:GetID() .. ' left by an interrupted landing')
        return true
    end
    local pCity = pPlayer:GetCities():FindID(iCity) or CapitalOrFirstCity(iPlayer)
    if pCity == nil then
        return false
    end
    local iX, iY = FindLandingTile(pCity, iPlayer)
    if iX == nil then
        if bAnnounceWaiting then
            Notify(iPlayer, 'LOC_TSOD_SILVER_TEMPLE_WAITING_MESSAGE', 'LOC_TSOD_SILVER_TEMPLE_WAITING_SUMMARY', pCity:GetX(), pCity:GetY())
        end
        Log('player ' .. iPlayer .. ' has no free tile around city ' .. pCity:GetID() .. ', the landing waits')
        return false
    end
    local bOk, sErr = pcall(function() UnitManager.InitUnit(iPlayer, UNIT_TYPE, iX, iY) end)
    local pUnit = FindAnyTemple(iPlayer)
    if pUnit == nil then
        Log('InitUnit did not produce a temple at (' .. iX .. ',' .. iY .. '): ' .. tostring(sErr or bOk))
        return false
    end
    FinishLanding(iPlayer, pUnit)
    Log('player ' .. iPlayer .. ' temple landed at (' .. iX .. ',' .. iY .. ')')
    return true
end

-- ---------------------------------------------------------------- ending

-- ALIVE -> TERMINATED, once (the eureka clock stops with it). The garden project opens only through this path.
local function Terminate(iPlayer, sReason)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or ReadState(iPlayer) ~= S.ALIVE then
        return false
    end
    Advance(iPlayer, S.TERMINATED)
    pPlayer:SetProperty(KEY_REASON, REASON_CODES[sReason] or REASON_CODES.UNKNOWN)
    pPlayer:SetProperty(KEY_REMOVED, nil)
    pPlayer:SetProperty(KEY_UNIT, nil)
    SyncCarrier(iPlayer)
    SyncGarden(iPlayer)
    if sReason == 'CRASH' then
        Notify(iPlayer, 'LOC_TSOD_SILVER_TEMPLE_CRASHED_MESSAGE', 'LOC_TSOD_SILVER_TEMPLE_CRASHED_SUMMARY')
    else
        Notify(iPlayer, 'LOC_TSOD_SILVER_TEMPLE_FALLEN_MESSAGE', 'LOC_TSOD_SILVER_TEMPLE_FALLEN_SUMMARY')
    end
    Log('player ' .. iPlayer .. ' temple ended: ' .. tostring(sReason))
    return true
end

-- A temple that was disbanded (or removed with no battle behind it) stays ALIVE in the saved state with no unit: no garden, no new temple, no faith bonus.
local function Forfeit(iPlayer)
    local pPlayer = Players[iPlayer]
    pPlayer:SetProperty(KEY_REASON, REASON_CODES.DISBAND)
    pPlayer:SetProperty(KEY_REMOVED, nil)
    pPlayer:SetProperty(KEY_UNIT, nil)
    SyncCarrier(iPlayer)
    Log('player ' .. iPlayer .. ' temple disbanded, the garden stays closed')
    return false
end

local function ReceiptKey(iPlayer, iUnit)
    return tostring(iPlayer) .. ':' .. tostring(iUnit)
end

-- True when the temple was killed by a combat event this session, or fought in the current or previous turn (the owner's turn start finds a removal made during the enemy's turn).
local function HasCombatReceipt(iPlayer, iUnit)
    if tCombatReceipts[ReceiptKey(iPlayer, iUnit)] then
        return true
    end
    local iFought = Players[iPlayer]:GetProperty(KEY_COMBAT_TURN)
    return iFought ~= nil and Game.GetCurrentGameTurn() - iFought <= COMBAT_WINDOW
end

-- The crash command's player-wide marker (WP7 key); the same fact ExposedMembers.TsoDSE_Commands.IsCrashing reports.
local function CrashInProgress(iPlayer)
    return Players[iPlayer]:GetProperty(KEY_CRASH_TXN) ~= nil
end

-- Decides a removal the events could not explain on the spot. Receipts first, then the configured default.
local function ResolveRemoval(iPlayer)
    local pPlayer = Players[iPlayer]
    local iUnit = pPlayer:GetProperty(KEY_UNIT)
    if ReadState(iPlayer) ~= S.ALIVE or iUnit == nil or StoredTemple(iPlayer) ~= nil then
        pPlayer:SetProperty(KEY_REMOVED, nil)
        return
    end
    if HasCombatReceipt(iPlayer, iUnit) then
        Terminate(iPlayer, 'DEATH')
    elseif UNEXPLAINED_AS_DEATH then
        Terminate(iPlayer, 'UNKNOWN')
    else
        Forfeit(iPlayer)
    end
end

-- ---------------------------------------------------------------- events

local function OnUnitKilledInCombat(iKilledPlayer, iKilledUnit)
    if not bKilledEventSeen then
        bKilledEventSeen = true
        Log('UnitKilledInCombat reaches this script')
    end
    local pPlayer = Players[iKilledPlayer]
    if pPlayer == nil or pPlayer:GetProperty(KEY_UNIT) ~= iKilledUnit or ReadState(iKilledPlayer) ~= S.ALIVE then
        return
    end
    tCombatReceipts[ReceiptKey(iKilledPlayer, iKilledUnit)] = true
    -- The removal event may have come first and be waiting for this receipt.
    if pPlayer:GetProperty(KEY_REMOVED) ~= nil and StoredTemple(iKilledPlayer) == nil then
        Terminate(iKilledPlayer, 'DEATH')
    end
end

local function MarkFought(iPlayer, iUnit)
    local pPlayer = iPlayer ~= nil and Players[iPlayer] or nil
    if pPlayer == nil or iUnit == nil or pPlayer:GetProperty(KEY_UNIT) ~= iUnit or ReadState(iPlayer) ~= S.ALIVE then
        return
    end
    pPlayer:SetProperty(KEY_COMBAT_TURN, Game.GetCurrentGameTurn())
    Log('player ' .. iPlayer .. ' temple took part in a combat')
end

-- Every combat the engine reports: the temple's own battles are what separates a battle death from a disband.
local function OnCombatOccurred(iAttackerPlayer, iAttackerUnit, iDefenderPlayer, iDefenderUnit)
    if not bCombatEventSeen then
        bCombatEventSeen = true
        Log('OnCombatOccurred reaches this script')
    end
    MarkFought(iAttackerPlayer, iAttackerUnit)
    MarkFought(iDefenderPlayer, iDefenderUnit)
end

-- UnitRemovedFromMap carries no reason: the crash path and a combat receipt are the only ways to tell the causes apart.
local function OnUnitRemovedFromMap(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or pPlayer:GetProperty(KEY_UNIT) ~= iUnit or ReadState(iPlayer) ~= S.ALIVE then
        return
    end
    if StoredTemple(iPlayer) ~= nil or CrashInProgress(iPlayer) then
        return
    end
    if HasCombatReceipt(iPlayer, iUnit) then
        Terminate(iPlayer, 'DEATH')
    else
        pPlayer:SetProperty(KEY_REMOVED, Game.GetCurrentGameTurn())
    end
end

local function OnProjectCompleted(iPlayer, iCity, iProjectIndex, iBuilding, iX, iY, bCancelled)
    if iProjectIndex ~= iProject then
        return
    end
    if bCancelled then
        Log('refit completion event with bCancelled=true ignored')
        return
    end
    if not IsSilver(iPlayer) then
        return
    end
    local pPlayer = Players[iPlayer]
    if ReadState(iPlayer) >= S.ALIVE or pPlayer:GetProperty(KEY_PENDING) ~= nil then
        Log('player ' .. iPlayer .. ' completed the refit again, ignored (state ' .. STATE_NAMES[ReadState(iPlayer)] .. ')')
        return
    end
    if ReadState(iPlayer) == S.LOCKED then
        Advance(iPlayer, S.AVAILABLE)
    end
    -- Lock the right first; the landing can then repeat after any interruption.
    pPlayer:SetProperty(KEY_PENDING, iCity)
    TryLand(iPlayer, true)
end

local function OnPlayerTurn(iPlayer)
    if not IsSilver(iPlayer) then
        -- A captured Silver city arrives with the faith carrier still in it.
        if Players[iPlayer] ~= nil then
            SyncCarrier(iPlayer)
        end
        return
    end
    local pPlayer = Players[iPlayer]
    if ReadState(iPlayer) == S.LOCKED and iTech >= 0 and pPlayer:GetTechs():HasTech(iTech) then
        Advance(iPlayer, S.AVAILABLE)
    end
    if ReadState(iPlayer) == S.ALIVE and pPlayer:GetProperty(KEY_UNIT) ~= nil and StoredTemple(iPlayer) == nil then
        if pPlayer:GetProperty(KEY_REMOVED) == nil then
            pPlayer:SetProperty(KEY_REMOVED, Game.GetCurrentGameTurn())
        end
        if not CrashInProgress(iPlayer) then
            ResolveRemoval(iPlayer)
        end
    end
    TryLand(iPlayer, false)
    SyncCarrier(iPlayer)
    GrantEureka(iPlayer)
    SyncGarden(iPlayer)
end

local function OnCityTransfered()
    for _, pPlayer in ipairs(PlayerManager.GetAlive()) do
        if not IsSilver(pPlayer:GetID()) then
            SyncCarrier(pPlayer:GetID())
        end
    end
end

-- ---------------------------------------------------------------- exposed contract

-- Stage 1..3 and the interval in turns, for tests and the console.
function Temple.GetStage(iPlayer)
    return RepairStage(iPlayer), EurekaInterval(iPlayer)
end

-- Test hook: grants the due eureka now when the interval has passed (same rules as the turn start).
function Temple.GrantEureka(iPlayer)
    return GrantEureka(iPlayer)
end

function Temple.GetState(iPlayer)
    return STATE_NAMES[ReadState(iPlayer)]
end

function Temple.IsAliveTemple(iPlayer, iUnit)
    return IsSilver(iPlayer) and ReadState(iPlayer) == S.ALIVE and Players[iPlayer]:GetProperty(KEY_UNIT) == iUnit and StoredTemple(iPlayer) ~= nil
end

-- Called by the crash command after the unit is deleted, and by the death path above.
function Temple.OnTempleTerminated(iPlayer, sReason)
    return Terminate(iPlayer, sReason)
end

function Temple.MarkGardenSettled(iPlayer)
    return Advance(iPlayer, S.GARDEN_SETTLED)
end

function Temple.HasPendingLanding(iPlayer)
    return Players[iPlayer] ~= nil and Players[iPlayer]:GetProperty(KEY_PENDING) ~= nil
end

local function Subscribe(sName, fnAdd)
    local bOk, sErr = pcall(fnAdd)
    if not bOk then
        Log(sName .. ' not available: ' .. tostring(sErr))
    end
end

local function Initialize()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            tSilverCivs[tRow.CivilizationType] = true
        end
    end
    local function IndexOf(tInfo, sType)
        local tRow = tInfo ~= nil and tInfo[sType] or nil
        return tRow ~= nil and tRow.Index or -1
    end
    iUnitType = IndexOf(GameInfo.Units, UNIT_TYPE)
    iProject = IndexOf(GameInfo.Projects, PROJECT_TYPE)
    iTech = IndexOf(GameInfo.Technologies, TECH_TYPE)
    for _, sCarrier in ipairs(CARRIER_TYPES) do
        table.insert(tCarriers, IndexOf(GameInfo.Buildings, sCarrier))
    end
    iBallistics = IndexOf(GameInfo.Technologies, TECH_BALLISTICS)
    iAdvBallistics = IndexOf(GameInfo.Technologies, TECH_ADV_BALLISTICS)
    if iUnitType < 0 or iProject < 0 then
        Log('unit or project row missing, module disabled')
        return
    end
    if NotificationTypes ~= nil then
        hNotify = NotificationTypes[NOTIFY_SLOT]
    end

    Subscribe('CityProjectCompleted', function() Events.CityProjectCompleted.Add(OnProjectCompleted) end)
    Subscribe('UnitRemovedFromMap', function() Events.UnitRemovedFromMap.Add(OnUnitRemovedFromMap) end)
    Subscribe('UnitKilledInCombat', function() Events.UnitKilledInCombat.Add(OnUnitKilledInCombat) end)
    Subscribe('OnCombatOccurred', function() GameEvents.OnCombatOccurred.Add(OnCombatOccurred) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurn) end)
    -- Second entry point after a load; every step above is safe to repeat.
    Subscribe('PlayerTurnActivated', function() Events.PlayerTurnActivated.Add(OnPlayerTurn) end)
    Subscribe('CityTransfered', function() Events.CityTransfered.Add(OnCityTransfered) end)
    Subscribe(EVENT_TERMINATED, function() GameEvents[EVENT_TERMINATED].Add(Temple.OnTempleTerminated) end)
    Subscribe(EVENT_GARDEN, function() GameEvents[EVENT_GARDEN].Add(Temple.MarkGardenSettled) end)

    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_StarTemple = Temple
    Log('module initialized')
end

Initialize()
