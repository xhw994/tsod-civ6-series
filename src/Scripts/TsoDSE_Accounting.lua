-- WP5 ledger (Gameplay): keeps the Silver totals (Ancestral Grove tourism, tower culture/tourism, Sacred Covenant support) as binary internal buildings.
-- Target-state sync: every pass computes what is owed now and creates/removes only the bits that differ, so nothing accumulates.
-- Inputs: ExposedMembers.TsoDSE_ForestRegistry.Scan, PlayerDiplomacy (friendship, alliance) and ExposedMembers.TsoDSE_Watchtower.GetTowers (tower registry of WP4).

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local TRAIT_LEADER = 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR'
local BUILDING_PREFIX = 'BUILDING_TSOD_SILVER_LEDGER_'
local PROP = 'TSOD_SILVER_LEDGER_'

-- Bits per family; a value above 2^bits - 1 is clamped and logged.
local FAMILY_BITS = { GROVE = 10, TOWER = 8, FAVOR = 7 }
local TOWER_UNIT = 6              -- culture and tourism per intact tower once Conservation is known

-- 'CARRIER' feeds the support through the FAVOR bits (per-turn breakdown); 'BALANCE' pays it with ChangeFavor once per turn. Exactly one is active.
local FAVOR_ROUTE = 'CARRIER'

local Accounting = {}
local tSilverCivs = {}            -- [CivilizationType] = true
local tSilverLeaders = {}         -- [LeaderType] = true
local tDirty = {}                 -- [playerID] = true
local bAnyDirty = false
local bBusy = false
local fTowerProvider = nil        -- optional override of the tower list source
local tOverrides = {}             -- [cityID] = { [family] = value }, test hook only (P0 carrier switching); empty in normal play

local function Log(sText)
    print('[TsoDSE] Ledger: ' .. sText)
end

local function CollectTraitOwners()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            tSilverCivs[tRow.CivilizationType] = true
        end
    end
    for tRow in GameInfo.LeaderTraits() do
        if tRow.TraitType == TRAIT_LEADER then
            tSilverLeaders[tRow.LeaderType] = true
        end
    end
end

local function IsSilverCiv(iPlayer)
    local pConfig = PlayerConfigurations[iPlayer]
    return pConfig ~= nil and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

local function IsSilverLeader(iPlayer)
    local pConfig = PlayerConfigurations[iPlayer]
    return pConfig ~= nil and tSilverLeaders[pConfig:GetLeaderTypeName()] == true
end

local function IsLedgerPlayer(iPlayer)
    local pPlayer = Players[iPlayer]
    return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:IsMajor() and (IsSilverCiv(iPlayer) or IsSilverLeader(iPlayer))
end

-- ---------------------------------------------------------------- carriers

local tCarrierIndex = {}          -- [family][bit] = Buildings index

local function CarrierIndex(sFamily, iBit)
    local tFamily = tCarrierIndex[sFamily]
    if tFamily == nil then
        tFamily = {}
        tCarrierIndex[sFamily] = tFamily
    end
    local iIndex = tFamily[iBit]
    if iIndex == nil then
        local tRow = GameInfo.Buildings[BUILDING_PREFIX .. sFamily .. '_' .. iBit]
        iIndex = tRow and tRow.Index or -1
        tFamily[iBit] = iIndex
    end
    return iIndex
end

local function ClampValue(sFamily, iValue, sWho)
    local iMax = 2 ^ FAMILY_BITS[sFamily] - 1
    iValue = math.max(0, math.floor(iValue or 0))
    if iValue > iMax then
        Log('value ' .. iValue .. ' of ' .. sFamily .. ' for ' .. sWho .. ' exceeds ' .. iMax .. ', clamped')
        iValue = iMax
    end
    return iValue
end

-- Brings the bits of one family on one city to the target value; returns the number of buildings created or removed.
local function SetCityBits(pCity, sFamily, iValue)
    local pBuildings = pCity:GetBuildings()
    local pQueue = pCity:GetBuildQueue()
    local iChanges = 0
    for iBit = 0, FAMILY_BITS[sFamily] - 1 do
        local iIndex = CarrierIndex(sFamily, iBit)
        if iIndex >= 0 then
            local bWant = math.floor(iValue / 2 ^ iBit) % 2 == 1
            local bHave = pBuildings:HasBuilding(iIndex)
            if bWant and not bHave then
                pQueue:CreateBuilding(iIndex)
                iChanges = iChanges + 1
            elseif bHave and not bWant then
                pBuildings:RemoveBuilding(iIndex)
                iChanges = iChanges + 1
            end
        end
    end
    pCity:SetProperty(PROP .. sFamily, iValue)
    return iChanges
end

local function ReadCityBits(pCity, sFamily)
    local iValue = 0
    local pBuildings = pCity:GetBuildings()
    for iBit = 0, FAMILY_BITS[sFamily] - 1 do
        local iIndex = CarrierIndex(sFamily, iBit)
        if iIndex >= 0 and pBuildings:HasBuilding(iIndex) then
            iValue = iValue + 2 ^ iBit
        end
    end
    return iValue
end

local function ClearCity(pCity)
    local iChanges = 0
    for sFamily in pairs(FAMILY_BITS) do
        iChanges = iChanges + SetCityBits(pCity, sFamily, 0)
    end
    return iChanges
end

-- ---------------------------------------------------------------- inputs

local function MajorOther(iPlayer, iOther)
    local pOther = Players[iOther]
    return iOther ~= iPlayer and pOther ~= nil and pOther:IsAlive() and pOther:IsMajor()
end

-- F = civilizations with a declared friendship or an alliance, A = the allied ones. Both directions are read; the relation is mutual.
local function DiplomacyInputs(iPlayer)
    local iFriends, iAllies = 0, 0
    local pDiplo = Players[iPlayer]:GetDiplomacy()
    for _, pOther in ipairs(PlayerManager.GetAlive()) do
        local iOther = pOther:GetID()
        if MajorOther(iPlayer, iOther) then
            local pOtherDiplo = pOther:GetDiplomacy()
            local bAllied = pDiplo:HasAllied(iOther) == true or pOtherDiplo:HasAllied(iPlayer) == true
            local bFriend = pDiplo:HasDeclaredFriendship(iOther) == true or pOtherDiplo:HasDeclaredFriendship(iPlayer) == true
            if bAllied then
                iAllies = iAllies + 1
            end
            if bAllied or bFriend then
                iFriends = iFriends + 1
            end
        end
    end
    return iFriends, iAllies
end

-- Intact towers founded by the player: the list comes from WP4 (plotIndex, founderID, generation, intact).
local function TowerList(iPlayer)
    local fSource = fTowerProvider
    if fSource == nil and ExposedMembers ~= nil and ExposedMembers.TsoDSE_Watchtower ~= nil then
        fSource = ExposedMembers.TsoDSE_Watchtower.GetTowers
    end
    if fSource == nil then
        return {}
    end
    local bOk, tList = pcall(fSource, iPlayer)
    if not bOk or type(tList) ~= 'table' then
        Log('tower list unavailable for player ' .. tostring(iPlayer) .. ': ' .. tostring(tList))
        return {}
    end
    local tIntact = {}
    for _, tTower in ipairs(tList) do
        if (tTower.intact == true or tTower.intact == 1) and (tTower.founderID == nil or tTower.founderID == iPlayer) then
            table.insert(tIntact, tTower)
        end
    end
    return tIntact
end

-- B = living foreign major civilizations that own at least one of the six plots around an intact tower (each civilization once however many towers touch it).
local function TowerInputs(iPlayer)
    local tTowers = TowerList(iPlayer)
    local tObserved = {}
    local iObserved = 0
    for _, tTower in ipairs(tTowers) do
        local pPlot = Map.GetPlotByIndex(tTower.plotIndex)
        if pPlot ~= nil then
            for iDir = 0, 5 do
                local pNear = Map.GetAdjacentPlot(pPlot:GetX(), pPlot:GetY(), iDir)
                local iOwner = pNear ~= nil and pNear:GetOwner() or -1
                if iOwner >= 0 and not tObserved[iOwner] and MajorOther(iPlayer, iOwner) then
                    tObserved[iOwner] = true
                    iObserved = iObserved + 1
                end
            end
        end
    end
    return #tTowers, iObserved
end

local function HasConservation(pPlayer)
    local tRow = GameInfo.Civics['CIVIC_CONSERVATION']
    return tRow ~= nil and pPlayer:GetCulture():HasCivic(tRow.Index) == true
end

-- ---------------------------------------------------------------- reconcile

local function CarrierBuildingsOf(pCity)
    for sFamily, iBits in pairs(FAMILY_BITS) do
        for iBit = 0, iBits - 1 do
            local iIndex = CarrierIndex(sFamily, iBit)
            if iIndex >= 0 and pCity:GetBuildings():HasBuilding(iIndex) then
                return true
            end
        end
    end
    return false
end

-- Foreign owners (a captured Silver city) must not keep Silver's carriers.
local function StripPlayer(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return
    end
    for _, pCity in pPlayer:GetCities():Members() do
        if CarrierBuildingsOf(pCity) then
            ClearCity(pCity)
        end
    end
end

local function SetPlayerProps(pPlayer, tBreakdown)
    pPlayer:SetProperty(PROP .. 'GROVE_TOTAL', tBreakdown.groveTourism)
    pPlayer:SetProperty(PROP .. 'TOWER_COUNT', tBreakdown.towers)
    pPlayer:SetProperty(PROP .. 'TOWER_YIELD', tBreakdown.towerYield)
    pPlayer:SetProperty(PROP .. 'FAVOR_F', tBreakdown.friends)
    pPlayer:SetProperty(PROP .. 'FAVOR_A', tBreakdown.allies)
    pPlayer:SetProperty(PROP .. 'FAVOR_B', tBreakdown.observed)
    pPlayer:SetProperty(PROP .. 'FAVOR_TOTAL', tBreakdown.favor)
end

-- BALANCE route only: pay the support once per turn; the last paid turn is saved so a reload cannot pay twice.
local function PayFavorBalance(pPlayer, iFavor)
    local iTurn = Game.GetCurrentGameTurn()
    if iFavor > 0 and pPlayer:GetProperty('TSOD_SILVER_FAVOR_LAST_TURN') ~= iTurn then
        pPlayer:SetProperty('TSOD_SILVER_FAVOR_LAST_TURN', iTurn)
        pPlayer:GetDiplomacy():ChangeFavor(iFavor)
    end
end

local function ReconcilePlayer(iPlayer, bPayBalance)
    local pPlayer = Players[iPlayer]
    local iFriends, iAllies = 0, 0
    local iTowers, iObserved = TowerInputs(iPlayer)
    if IsSilverLeader(iPlayer) then
        iFriends, iAllies = DiplomacyInputs(iPlayer)
    else
        iObserved = 0
    end
    local bConservation = HasConservation(pPlayer)
    local tRegistry = ExposedMembers.TsoDSE_ForestRegistry and ExposedMembers.TsoDSE_ForestRegistry.Scan(iPlayer) or { byCity = {}, total = 0 }

    local tBreakdown = {
        friends = iFriends, allies = iAllies, observed = iObserved,
        favor = iFriends + 2 * iAllies + iObserved,
        towers = iTowers, towerYield = bConservation and iTowers * TOWER_UNIT or 0,
        groveSum = tRegistry.total, groveTourism = tRegistry.total * 3,
    }
    local iTowerBits = bConservation and iTowers or 0
    local iFavorBits = FAVOR_ROUTE == 'CARRIER' and tBreakdown.favor or 0

    local pCapital = pPlayer:GetCities():GetCapitalCity()
    local iCapitalID = pCapital ~= nil and pCapital:GetID() or -1
    local iChanges = 0
    for _, pCity in pPlayer:GetCities():Members() do
        local bCapital = pCity:GetID() == iCapitalID
        local tGrove = tRegistry.byCity[pCity:GetID()]
        local tOver = tOverrides[pCity:GetID()] or {}
        local iGrove = tOver.GROVE or (tGrove and tGrove.sum or 0)
        iChanges = iChanges + SetCityBits(pCity, 'GROVE', ClampValue('GROVE', iGrove, 'city ' .. pCity:GetID()))
        iChanges = iChanges + SetCityBits(pCity, 'TOWER', bCapital and ClampValue('TOWER', tOver.TOWER or iTowerBits, 'player ' .. iPlayer) or 0)
        iChanges = iChanges + SetCityBits(pCity, 'FAVOR', bCapital and ClampValue('FAVOR', tOver.FAVOR or iFavorBits, 'player ' .. iPlayer) or 0)
    end
    SetPlayerProps(pPlayer, tBreakdown)
    if FAVOR_ROUTE == 'BALANCE' and bPayBalance then
        PayFavorBalance(pPlayer, tBreakdown.favor)
    end
    if iChanges > 0 then
        Log('player ' .. iPlayer .. ' grove sum ' .. tBreakdown.groveSum .. ', towers ' .. iTowers .. ', support F ' .. iFriends
            .. ' A ' .. iAllies .. ' B ' .. iObserved .. ' = ' .. tBreakdown.favor .. ', ' .. iChanges .. ' carrier changes')
    end
    return tBreakdown
end

local function Reconcile(iPlayer, bPayBalance)
    if bBusy then
        tDirty[iPlayer] = true
        bAnyDirty = true
        return nil
    end
    bBusy = true
    local bOk, vResult = pcall(function()
        if IsLedgerPlayer(iPlayer) then
            return ReconcilePlayer(iPlayer, bPayBalance)
        end
        StripPlayer(iPlayer)
        return nil
    end)
    bBusy = false
    if not bOk then
        Log('reconcile failed for player ' .. tostring(iPlayer) .. ': ' .. tostring(vResult))
        return nil
    end
    return vResult
end

-- iPlayer nil marks every ledger player; bEveryone also marks the others so a captured Silver city loses its carriers.
local function MarkDirty(iPlayer, bEveryone)
    if iPlayer == nil or iPlayer < 0 then
        for _, pPlayer in ipairs(PlayerManager.GetAlive()) do
            if bEveryone or IsLedgerPlayer(pPlayer:GetID()) then
                tDirty[pPlayer:GetID()] = true
            end
        end
    elseif IsLedgerPlayer(iPlayer) then
        tDirty[iPlayer] = true
    end
    bAnyDirty = true
end

local function Flush()
    if not bAnyDirty or bBusy then
        return
    end
    local tPending = tDirty
    tDirty = {}
    bAnyDirty = false
    for iPlayer in pairs(tPending) do
        Reconcile(iPlayer, false)
    end
end

-- ---------------------------------------------------------------- events

local function OnPlayerTurnStarted(iPlayer)
    if IsLedgerPlayer(iPlayer) then
        Reconcile(iPlayer, true)
    end
    Flush()
end

local function Register(sKind, sName, fCallback)
    local bOk, sErr = pcall(function()
        local tOwner = sKind == 'game' and GameEvents or Events
        tOwner[sName].Add(fCallback)
    end)
    if not bOk then
        Log('event ' .. sName .. ' not available: ' .. tostring(sErr))
    end
end

local function MarkOwner(iPlayer)
    MarkDirty(iPlayer)
end

local function MarkAll()
    MarkDirty(nil)
end

local function Initialize()
    CollectTraitOwners()
    Register('game', 'PlayerTurnStarted', OnPlayerTurnStarted)
    Register('events', 'PlayerTurnActivated', OnPlayerTurnStarted)
    -- Events that carry the owner mark that player; map events without an owner mark every ledger player. Work is done once at the publish-complete point or at the next turn start.
    Register('events', 'CityAddedToMap', MarkOwner)
    Register('events', 'CityInitialized', MarkOwner)
    Register('events', 'CityRemovedFromMap', MarkOwner)
    Register('events', 'CityTransfered', function() MarkDirty(nil, true) end)
    Register('events', 'CapitalCityChanged', MarkOwner)
    Register('events', 'CityTileOwnershipChanged', MarkOwner)
    Register('events', 'DistrictAddedToMap', MarkOwner)
    Register('events', 'DistrictRemovedFromMap', MarkOwner)
    Register('events', 'DistrictPillaged', MarkOwner)
    Register('events', 'FeatureAddedToMap', MarkAll)
    Register('events', 'FeatureRemovedFromMap', MarkAll)
    Register('events', 'FeatureChanged', MarkAll)
    Register('events', 'ImprovementAddedToMap', MarkAll)
    Register('events', 'ImprovementRemovedFromMap', MarkAll)
    Register('events', 'ImprovementChanged', MarkAll)
    Register('events', 'PlotAppealChanged', MarkAll)
    Register('events', 'CivicCompleted', MarkOwner)
    Register('events', 'DiplomacyRelationshipChanged', MarkAll)
    Register('events', 'DiplomacyDeclareWar', MarkAll)
    Register('events', 'DiplomacyMakePeace', MarkAll)
    Register('events', 'AllianceAvailable', MarkAll)
    Register('events', 'AllianceEnded', MarkAll)
    Register('events', 'PlayerDefeat', MarkAll)
    Register('events', 'GameCoreEventPublishComplete', Flush)

    -- Public interface (also used by the tower module and the ledger panel)
    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Accounting = Accounting
    Log('module initialized, support route ' .. FAVOR_ROUTE)
end

-- Immediate pass for one player; returns the breakdown table (nil for a player without the ledger).
function Accounting.Refresh(iPlayer)
    return Reconcile(iPlayer, false)
end

-- Ask for a pass at the next safe point (call this when the tower registry changes).
function Accounting.MarkDirty(iPlayer)
    MarkDirty(iPlayer)
end

-- Replaces the tower list source: fProvider(playerID) returns { {plotIndex=, founderID=, generation=, intact=} ... }.
function Accounting.SetTowerProvider(fProvider)
    fTowerProvider = fProvider
end

-- Test hook for the carrier-switching prototype: pins one family on one city to a value (nil releases it) and rebuilds at once.
-- In FireTuner: ExposedMembers.TsoDSE_Accounting.DebugOverride(playerID, cityID, 'GROVE', 72)
function Accounting.DebugOverride(iPlayer, iCity, sFamily, iValue)
    tOverrides[iCity] = tOverrides[iCity] or {}
    tOverrides[iCity][sFamily] = iValue
    Log('override city ' .. iCity .. ' ' .. sFamily .. ' = ' .. tostring(iValue))
    return Reconcile(iPlayer, false)
end

-- The value held by the carrier bits right now, read back from the buildings (for the ledger panel and tests).
function Accounting.ReadCity(pCity, sFamily)
    return ReadCityBits(pCity, sFamily)
end

Initialize()
