-- WP5 ledger (Gameplay): keeps the Silver totals (Grove tourism, tower tourism percent, Sacred Covenant support) in binary plot properties, synced to the target state each pass.
-- The record of what is applied is this log; players see only the resulting yields.
-- Inputs: TsoDSE_ForestRegistry.Scan, PlayerDiplomacy friendship/alliance, and ExposedMembers.TsoDSE_Watchtower.GetTowers (WP4).

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local TRAIT_LEADER = 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR'
local PROP = 'TSOD_SILVER_LEDGER_'

-- Bits per family; a value above 2^bits - 1 is clamped and logged.
local FAMILY_BITS = { GROVE = 10, TOWER = 4, FAVOR = 7 }   -- TOWER holds B, the civilizations observed (8% global tourism each after Protect the Earth)
local GROVE_PLOT = PROP .. 'GROVE_PLOT'   -- on the city: plot index holding its Grove bits
local MARKS = PROP .. 'MARKS'             -- on the player: indexes of every plot holding bits, because a plot keeps them after its city is razed or taken
local TOWER_PERCENT = 8           -- global tourism percent per observed civilization once Conservation is known

-- 'CARRIER' feeds the support through the FAVOR bits (per-turn income); 'BALANCE' pays it with ChangeFavor once per turn. Exactly one is active.
local FAVOR_ROUTE = 'CARRIER'

local Accounting = {}
local tSilverCivs = {}            -- [CivilizationType] = true
local tSilverLeaders = {}         -- [LeaderType] = true
local tDirty = {}                 -- [playerID] = true
local bAnyDirty = false
local bBusy = false
local fTowerProvider = nil        -- optional override of the tower list source
local tLastBreakdown = {}          -- [playerID] = breakdown of the last pass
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

local function ClampValue(sFamily, iValue, sWho)
    local iMax = 2 ^ FAMILY_BITS[sFamily] - 1
    iValue = math.max(0, math.floor(iValue or 0))
    if iValue > iMax then
        Log('value ' .. iValue .. ' of ' .. sFamily .. ' for ' .. sWho .. ' exceeds ' .. iMax .. ', clamped')
        iValue = iMax
    end
    return iValue
end

-- Sets the bits of one family on one plot; returns the number of properties changed.
local function SetPlotBits(pPlot, sFamily, iValue)
    local iChanges = 0
    if pPlot == nil then
        return iChanges
    end
    for iBit = 0, FAMILY_BITS[sFamily] - 1 do
        local sKey = PROP .. sFamily .. '_' .. iBit
        local bWant = math.floor(iValue / 2 ^ iBit) % 2 == 1
        local bHave = (pPlot:GetProperty(sKey) or 0) >= 1
        if bWant ~= bHave then
            pPlot:SetProperty(sKey, bWant and 1 or 0)
            iChanges = iChanges + 1
        end
    end
    return iChanges
end

local function CarrierPlot(pCity, sFamily)
    if sFamily == 'GROVE' then
        local iIndex = pCity:GetProperty(GROVE_PLOT)
        return iIndex ~= nil and iIndex >= 0 and Map.GetPlotByIndex(iIndex) or nil
    end
    return Map.GetPlot(pCity:GetX(), pCity:GetY())
end

-- Brings one family on one city to the target value. iGrovePlot is where the Grove stands (GROVE only).
local function SetCityBits(pCity, sFamily, iValue, iGrovePlot)
    local iChanges = 0
    if sFamily == 'GROVE' then
        local pOld = CarrierPlot(pCity, sFamily)
        local iNew = iGrovePlot or (pOld ~= nil and pOld:GetIndex()) or -1
        if pOld ~= nil and pOld:GetIndex() ~= iNew then
            iChanges = SetPlotBits(pOld, sFamily, 0)
        end
        pCity:SetProperty(GROVE_PLOT, iNew)
    end
    iChanges = iChanges + SetPlotBits(CarrierPlot(pCity, sFamily), sFamily, iValue)
    pCity:SetProperty(PROP .. sFamily, iValue)
    return iChanges
end

local function ReadCityBits(pCity, sFamily)
    local iValue = 0
    local pPlot = CarrierPlot(pCity, sFamily)
    if pPlot == nil then
        return iValue
    end
    for iBit = 0, FAMILY_BITS[sFamily] - 1 do
        if (pPlot:GetProperty(PROP .. sFamily .. '_' .. iBit) or 0) >= 1 then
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
    local tObservedList = {}
    for _, tTower in ipairs(tTowers) do
        local pPlot = Map.GetPlotByIndex(tTower.plotIndex)
        if pPlot ~= nil then
            for iDir = 0, 5 do
                local pNear = Map.GetAdjacentPlot(pPlot:GetX(), pPlot:GetY(), iDir)
                local iOwner = pNear ~= nil and pNear:GetOwner() or -1
                if iOwner >= 0 and not tObserved[iOwner] and MajorOther(iPlayer, iOwner) then
                    tObserved[iOwner] = true
                    iObserved = iObserved + 1
                    table.insert(tObservedList, iOwner)
                end
            end
        end
    end
    table.sort(tObservedList)
    return #tTowers, iObserved, tObservedList
end

local function HasConservation(pPlayer)
    local tRow = GameInfo.Civics['CIVIC_CONSERVATION']
    return tRow ~= nil and pPlayer:GetCulture():HasCivic(tRow.Index) == true
end

-- ---------------------------------------------------------------- reconcile

local function CarriesBits(pCity)
    for sFamily in pairs(FAMILY_BITS) do
        if ReadCityBits(pCity, sFamily) > 0 then
            return true
        end
    end
    return false
end

-- Clears the bits on every plot the player marked before and no longer uses (all of them when tKeep is nil), then records the plots in use.
local function UpdateMarks(pPlayer, tKeep)
    local tNow = {}
    for sIndex in string.gmatch(pPlayer:GetProperty(MARKS) or '', '%d+') do
        local iIndex = tonumber(sIndex)
        if tKeep == nil or not tKeep[iIndex] then
            for sFamily in pairs(FAMILY_BITS) do
                SetPlotBits(Map.GetPlotByIndex(iIndex), sFamily, 0)
            end
        end
    end
    for iIndex in pairs(tKeep or {}) do
        table.insert(tNow, iIndex)
    end
    table.sort(tNow)
    pPlayer:SetProperty(MARKS, table.concat(tNow, ','))
end

-- Foreign owners (a captured Silver city) must not keep Silver's carriers.
local function StripPlayer(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return
    end
    for _, pCity in pPlayer:GetCities():Members() do
        if CarriesBits(pCity) then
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
    local iTowers, iObserved, tObservedList = TowerInputs(iPlayer)
    if IsSilverLeader(iPlayer) then
        iFriends, iAllies = DiplomacyInputs(iPlayer)
    else
        iObserved, tObservedList = 0, {}
    end
    local bConservation = HasConservation(pPlayer)
    local tRegistry = ExposedMembers.TsoDSE_ForestRegistry and ExposedMembers.TsoDSE_ForestRegistry.Scan(iPlayer) or { byCity = {}, total = 0 }

    local tBreakdown = {
        friends = iFriends, allies = iAllies, observed = iObserved,
        favor = iFriends + 2 * iAllies + iObserved,
        towers = iTowers, towerYield = bConservation and iObserved * TOWER_PERCENT or 0, observedList = tObservedList,
        groveSum = tRegistry.total, groveTourism = tRegistry.total * (ExposedMembers.TsoDSE_ForestRegistry.TOURISM_PER_PLOT or 4),
    }
    local iTowerBits = bConservation and iObserved or 0
    local iFavorBits = FAVOR_ROUTE == 'CARRIER' and tBreakdown.favor or 0

    local pCapital = pPlayer:GetCities():GetCapitalCity()
    local iCapitalID = pCapital ~= nil and pCapital:GetID() or -1
    local iChanges = 0
    local tUsed = {}
    for _, pCity in pPlayer:GetCities():Members() do
        local bCapital = pCity:GetID() == iCapitalID
        local tGrove = tRegistry.byCity[pCity:GetID()]
        local tOver = tOverrides[pCity:GetID()] or {}
        local iGrove = tOver.GROVE or (tGrove and tGrove.sum or 0)
        iChanges = iChanges + SetCityBits(pCity, 'GROVE', ClampValue('GROVE', iGrove, 'city ' .. pCity:GetID()), tGrove and tGrove.plotIndex)
        iChanges = iChanges + SetCityBits(pCity, 'TOWER', bCapital and ClampValue('TOWER', tOver.TOWER or iTowerBits, 'player ' .. iPlayer) or 0)
        iChanges = iChanges + SetCityBits(pCity, 'FAVOR', bCapital and ClampValue('FAVOR', tOver.FAVOR or iFavorBits, 'player ' .. iPlayer) or 0)
        local pGrovePlot = CarrierPlot(pCity, 'GROVE')
        if pGrovePlot ~= nil then
            tUsed[pGrovePlot:GetIndex()] = true
        end
        if bCapital then
            tUsed[CarrierPlot(pCity, 'TOWER'):GetIndex()] = true
        end
    end
    UpdateMarks(pPlayer, tUsed)
    SetPlayerProps(pPlayer, tBreakdown)
    tLastBreakdown[iPlayer] = tBreakdown
    if FAVOR_ROUTE == 'BALANCE' and bPayBalance then
        PayFavorBalance(pPlayer, tBreakdown.favor)
    end
    if iChanges > 0 then
        Log('player ' .. iPlayer .. ' grove sum ' .. tBreakdown.groveSum .. ', towers ' .. iTowers .. ', support F ' .. iFriends
            .. ' A ' .. iAllies .. ' B ' .. iObserved .. ' = ' .. tBreakdown.favor .. ', grove tourism ' .. tBreakdown.groveTourism
            .. ', tower tourism percent ' .. tBreakdown.towerYield .. ', ' .. iChanges .. ' carrier changes')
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
        local pPlayer = Players[iPlayer]
        if pPlayer ~= nil and pPlayer:GetProperty(MARKS) ~= nil then
            UpdateMarks(pPlayer, nil)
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
    Register('events', 'CivicCompleted', MarkOwner)
    Register('events', 'DiplomacyRelationshipChanged', MarkAll)
    Register('events', 'DiplomacyDeclareWar', MarkAll)
    Register('events', 'DiplomacyMakePeace', MarkAll)
    Register('events', 'AllianceAvailable', MarkAll)
    Register('events', 'AllianceEnded', MarkAll)
    Register('events', 'PlayerDefeat', function(iPlayer)
        tDirty[iPlayer] = true   -- a defeated player is no longer listed as alive, yet its plots must be cleared
        MarkDirty(nil)
    end)
    Register('events', 'GameCoreEventPublishComplete', Flush)

    -- Public interface (also used by the tower module)
    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Accounting = Accounting
    Log('module initialized, support route ' .. FAVOR_ROUTE)
end

-- Immediate pass for one player; returns the breakdown table (nil for a player without the ledger).
function Accounting.Refresh(iPlayer)
    local tBreakdown = Reconcile(iPlayer, false)
    if tBreakdown ~= nil then
        tLastBreakdown[iPlayer] = tBreakdown
    end
    return tBreakdown
end

-- The civilizations watched by intact towers at the last pass (sorted ids), for the Covenant module.
function Accounting.GetObserved(iPlayer)
    local tBreakdown = tLastBreakdown[iPlayer]
    return tBreakdown ~= nil and tBreakdown.observedList or {}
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

-- The value held by the carrier bits right now, read back from the plot (for tests and the console).
function Accounting.ReadCity(pCity, sFamily)
    return ReadCityBits(pCity, sFamily)
end

Initialize()
