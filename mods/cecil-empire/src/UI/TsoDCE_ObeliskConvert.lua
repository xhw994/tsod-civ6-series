-- Secret Societies: only the UI can read and move great works, so it decides when an Old God Obelisk may go.
-- Requests apply later: each is sent once, and only during the local player's turn.
local tMana = GameInfo.Buildings['BUILDING_TSOD_MANA_OBELISK']
local tOld = GameInfo.Buildings['BUILDING_OLD_GOD_OBELISK']
local PROJECTS = { 'PROJECT_TSOD_CE_CONVERT_OBELISK', 'PROJECT_TSOD_CE_CONVERT_MONUMENT' }
-- Production panel list modes that buy.
local PANEL_YIELDS = { [2] = 'YIELD_GOLD', [3] = 'YIELD_FAITH' }

-- Requests on their way, by local city id; sStateTurn is the player and turn they belong to.
local sStateTurn
local tQueueSent, tMoves, tRemovalSent, tKeptShown = {}, {}, {}, {}
-- Balances as last seen, the last drop of each, and the production panel tab.
local tBalance, tSpent = {}, {}
local iListMode
local bBuildingAdded = false

local function Has(pCity, tBuilding)
    return pCity:GetBuildings():HasBuilding(tBuilding.Index)
end

-- The first great work in the city's Old God Obelisk.
local function HeldWork(pCity)
    if not Has(pCity, tOld) then
        return nil
    end
    local pBuildings = pCity:GetBuildings()
    for iSlot = 0, pBuildings:GetNumGreatWorkSlots(tOld.Index) - 1 do
        local iWork = pBuildings:GetGreatWorkInSlot(tOld.Index, iSlot)
        if iWork ~= -1 then
            return iWork
        end
    end
end

-- Removal needs a positive reading: a building with no slot to read does not count as empty.
local function IsEmpty(pCity)
    local pBuildings = pCity:GetBuildings()
    local iSlots = pBuildings:GetNumGreatWorkSlots(tOld.Index)
    for iSlot = 0, iSlots - 1 do
        if pBuildings:GetGreatWorkInSlot(tOld.Index, iSlot) ~= -1 then
            return false
        end
    end
    return iSlots > 0
end

-- The UI build queue has no CurrentlyBuilding(); compare the production hash.
local function ConvertingProject(pCity)
    local iHash = pCity:GetBuildQueue():GetCurrentProductionTypeHash()
    for _, sProject in ipairs(PROJECTS) do
        local tProject = GameInfo.Projects[sProject]
        if tProject and tProject.Hash == iHash then
            return tProject
        end
    end
end

-- The local player if requests can be sent now. Drops state of other turns and moves that have landed.
local function ActivePlayer()
    local iPlayer = Game.GetLocalPlayer()
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not pPlayer:IsTurnActive() then
        return nil
    end
    local sNow = iPlayer .. ':' .. Game.GetCurrentGameTurn()
    if sNow ~= sStateTurn then
        sStateTurn, tQueueSent, tMoves, tRemovalSent, tKeptShown = sNow, {}, {}, {}, {}
    end
    for iCity, tMove in pairs(tMoves) do
        local pCity = CityManager.GetCity(iPlayer, iCity)
        if pCity == nil or HeldWork(pCity) ~= tMove.Work then
            tMoves[iCity] = nil
        end
    end
    return pPlayer
end

local function RequestScript(sOnStart, tParameters)
    tParameters.OnStart = sOnStart
    UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, tParameters)
end

local function FindFreeSlot(pPlayer, sObjectType)
    local tValid, tReserved = {}, {}
    for tRow in GameInfo.GreatWork_ValidSubTypes() do
        if tRow.GreatWorkObjectType == sObjectType then
            tValid[tRow.GreatWorkSlotType] = true
        end
    end
    for _, tMove in pairs(tMoves) do
        tReserved[tMove.Slot] = true
    end
    for _, pCity in pPlayer:GetCities():Members() do
        local pBuildings = pCity:GetBuildings()
        -- An Old God Obelisk about to be consumed or removed is not a destination.
        local bLeaving = ConvertingProject(pCity) ~= nil or Has(pCity, tMana)
        for tBuilding in GameInfo.Buildings() do
            if not (bLeaving and tBuilding.Index == tOld.Index) and pBuildings:HasBuilding(tBuilding.Index) then
                for iSlot = 0, pBuildings:GetNumGreatWorkSlots(tBuilding.Index) - 1 do
                    local tSlot = GameInfo.GreatWorkSlotTypes[pBuildings:GetGreatWorkSlotType(tBuilding.Index, iSlot)]
                    local sSlot = pCity:GetID() .. ':' .. tBuilding.Index .. ':' .. iSlot
                    if pBuildings:GetGreatWorkInSlot(tBuilding.Index, iSlot) == -1 and not tReserved[sSlot]
                        and tSlot and tValid[tSlot.GreatWorkSlotType] then
                        return pCity:GetID(), tBuilding.Index, iSlot, sSlot
                    end
                end
            end
        end
    end
end

-- Moves the work out of the Old God Obelisk, once. Returns false when no slot can take it.
local function MoveWorkOut(pPlayer, pCity, iWork)
    local iPlayer, iCity = Game.GetLocalPlayer(), pCity:GetID()
    if tMoves[iCity] then
        return true
    end
    local tWork = GameInfo.GreatWorks[pCity:GetBuildings():GetGreatWorkTypeFromIndex(iWork)]
    local iDest, iBuilding, iSlot, sSlot = FindFreeSlot(pPlayer, tWork.GreatWorkObjectType)
    if iDest == nil then
        return false
    end
    tMoves[iCity] = { Work = iWork, Slot = sSlot }
    UI.RequestPlayerOperation(iPlayer, PlayerOperations.MOVE_GREAT_WORK, {
        [PlayerOperations.PARAM_PLAYER_ONE] = iPlayer,
        [PlayerOperations.PARAM_CITY_SRC] = iCity,
        [PlayerOperations.PARAM_CITY_DEST] = iDest,
        [PlayerOperations.PARAM_BUILDING_SRC] = tOld.Index,
        [PlayerOperations.PARAM_BUILDING_DEST] = iBuilding,
        [PlayerOperations.PARAM_GREAT_WORK_INDEX] = iWork,
        [PlayerOperations.PARAM_SLOT] = iSlot,
    })
    return true
end

local function QueueContents(pQueue)
    local aEntries = {}
    for i = 0, pQueue:GetSize() - 1 do
        local t = pQueue:GetAt(i) or {}
        aEntries[#aEntries + 1] = table.concat({ tostring(t.Directive), tostring(t.BuildingType),
            tostring(t.DistrictType), tostring(t.UnitType), tostring(t.ProjectType) }, '/')
    end
    return table.concat(aEntries, ' ')
end

-- REMOVE_AT takes an index, so a repeated request removes whatever slid into it.
-- The city's queue is left alone until it differs from this reading.
local function RemoveQueueEntry(pCity, i)
    tQueueSent[pCity:GetID()] = QueueContents(pCity:GetBuildQueue())
    CityManager.RequestOperation(pCity, CityOperationTypes.BUILD, {
        [CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_REMOVE_AT,
        [CityOperationTypes.PARAM_QUEUE_LOCATION] = i,
    })
end

-- A conversion must not take a great work along, and a Magic Obelisk city cannot build the Old God Obelisk.
local function EvaluateQueue(pPlayer, pCity)
    local iCity = pCity:GetID()
    local pQueue = pCity:GetBuildQueue()
    if tQueueSent[iCity] == QueueContents(pQueue) then
        return
    end
    tQueueSent[iCity] = nil

    local tProject = ConvertingProject(pCity)
    local iWork = tProject and HeldWork(pCity)
    if iWork and not MoveWorkOut(pPlayer, pCity, iWork) then
        local tEntry = pQueue:GetAt(0)
        if tEntry and tEntry.Directive == CityProductionDirectives.PROJECT
            and GameInfo.Projects[tEntry.ProjectType].Index == tProject.Index then
            RemoveQueueEntry(pCity, 0)
            RequestScript('TsoDCE_ObeliskNoSlot', { CityID = iCity })
        end
        return
    end

    if not Has(pCity, tMana) then
        return
    end
    for i = pQueue:GetSize() - 1, 0, -1 do
        local tEntry = pQueue:GetAt(i)
        if tEntry and tEntry.Directive == CityProductionDirectives.CONSTRUCT
            and GameInfo.Buildings[tEntry.BuildingType].Index == tOld.Index then
            RemoveQueueEntry(pCity, i)
            RequestScript('TsoDCE_ObeliskBlocked', { CityID = iCity })
            return
        end
    end
end

-- Both obelisks in one city: empty the Old God Obelisk, then ask for its removal.
local function EvaluateCoexistence(pPlayer, pCity)
    local iCity = pCity:GetID()
    if not (Has(pCity, tMana) and Has(pCity, tOld)) then
        tRemovalSent[iCity] = nil
        return
    end
    local iWork = HeldWork(pCity)
    if iWork == nil then
        if not tRemovalSent[iCity] and IsEmpty(pCity) then
            tRemovalSent[iCity] = true
            RequestScript('TsoDCE_ObeliskBlocked', { CityID = iCity, Remove = 1 })
        end
    elseif not MoveWorkOut(pPlayer, pCity, iWork) and not tKeptShown[iCity] then
        tKeptShown[iCity] = true
        RequestScript('TsoDCE_ObeliskNoSlot', { CityID = iCity, Text = 'LOC_TSOD_CE_OBELISK_WORK_KEPT' })
    end
end

-- Conversions first: they get the free slots before coexisting obelisks do.
local function EvaluateAll()
    local pPlayer = ActivePlayer()
    if pPlayer == nil then
        return
    end
    for _, pCity in pPlayer:GetCities():Members() do
        EvaluateQueue(pPlayer, pCity)
    end
    for _, pCity in pPlayer:GetCities():Members() do
        EvaluateCoexistence(pPlayer, pCity)
    end
end

-- Other civilizations' cities: an empty Old God Obelisk goes, one holding a great work stays.
local function EvaluateOthers()
    if ActivePlayer() == nil then
        return
    end
    for _, iPlayer in ipairs(PlayerManager.GetAliveIDs()) do
        if iPlayer ~= Game.GetLocalPlayer() and not Players[iPlayer]:IsHuman() then
            for _, pCity in Players[iPlayer]:GetCities():Members() do
                if Has(pCity, tMana) and Has(pCity, tOld) and IsEmpty(pCity) then
                    RequestScript('TsoDCE_ObeliskBlocked', { CityID = pCity:GetID(), OwnerID = iPlayer, Remove = 1 })
                end
            end
        end
    end
end

local function Balances()
    local pPlayer = Players[Game.GetLocalPlayer()]
    return { YIELD_GOLD = pPlayer:GetTreasury():GetGoldBalance(), YIELD_FAITH = pPlayer:GetReligion():GetFaithBalance() }
end

local function ResetBalances()
    if Players[Game.GetLocalPlayer()] then
        tBalance, tSpent = Balances(), {}
    end
end

local function OnBalanceChanged(iPlayer)
    if iPlayer ~= Game.GetLocalPlayer() then
        return
    end
    for sYield, nNow in pairs(Balances()) do
        if tBalance[sYield] and tBalance[sYield] ~= nNow then
            tSpent[sYield] = tBalance[sYield] - nNow
        end
        tBalance[sYield] = nNow
    end
end

-- The purchase event names no currency, and balance events may come before or after it: match the prices with
-- a drop not reported yet, then with the last reported one, then take the production panel tab.
local function PaidYield(tPrice)
    local tPending = {}
    for sYield, nNow in pairs(Balances()) do
        tPending[sYield] = (tBalance[sYield] or nNow) - nNow
    end
    for _, tDrop in ipairs({ tPending, tSpent }) do
        local aMatch = {}
        for sYield, nPrice in pairs(tPrice) do
            local nDrop = tDrop[sYield] or 0
            if nDrop > 0 and math.abs(nDrop - nPrice) < 1 then
                aMatch[#aMatch + 1] = sYield
            end
        end
        if #aMatch == 1 then
            return aMatch[1]
        elseif #aMatch > 1 then
            break
        end
    end
    return PANEL_YIELDS[iListMode]
end

local function OnCityMadePurchase(iPlayer, iCity, _, _, eType, iObject)
    if iPlayer ~= Game.GetLocalPlayer() then
        return
    end
    local pCity = CityManager.GetCity(iPlayer, iCity)
    -- Units and districts share the index range, so the purchase type matters.
    if pCity and eType == DB.MakeHash('BUILDING') and iObject == tOld.Index and Has(pCity, tMana) then
        ActivePlayer()
        local tPrice = {}
        for _, sYield in ipairs({ 'YIELD_GOLD', 'YIELD_FAITH' }) do
            tPrice[sYield] = pCity:GetGold():GetPurchaseCost(GameInfo.Yields[sYield].Index, tOld.Hash)
        end
        local sYield = PaidYield(tPrice)
        if sYield == nil then
            print('Old God Obelisk bought in city ' .. iCity .. ' with an unknown currency: no refund')
        end
        local tParameters = { CityID = iCity, Yield = sYield, Amount = sYield and tPrice[sYield] }
        -- With no slot to read this only books the refund; the removal follows from the coexistence.
        if IsEmpty(pCity) then
            tParameters.Remove = 1
            tRemovalSent[iCity] = true
        end
        RequestScript('TsoDCE_ObeliskBlocked', tParameters)
    end
    ResetBalances()
end

local function OnListModeChanged(iMode)
    iListMode = iMode
end

-- Only the named city: another city's REMOVE_AT may still be on its way.
local function OnProductionChanged(iPlayer, iCity)
    local pPlayer = iPlayer == Game.GetLocalPlayer() and ActivePlayer()
    local pCity = pPlayer and CityManager.GetCity(iPlayer, iCity)
    if pCity then
        EvaluateQueue(pPlayer, pCity)
    end
end

-- A finished production raises no BuildingAddedToMap of its own: that one came when it was queued.
local function OnBuildingChanged()
    bBuildingAdded = true
end

-- Judged after the event batch, so that a purchase is reported before its building is looked at.
local function OnPublishComplete()
    if bBuildingAdded then
        bBuildingAdded = false
        EvaluateAll()
    end
end

local function OnTurnBegin()
    ResetBalances()
    EvaluateAll()
    EvaluateOthers()
end

local function OnLoadScreenClose()
    sStateTurn = nil
    OnTurnBegin()
end

if tOld then
    Events.CityMadePurchase.Add(OnCityMadePurchase)
    Events.TreasuryChanged.Add(OnBalanceChanged)
    Events.FaithChanged.Add(OnBalanceChanged)
    LuaEvents.ProductionPanel_ListModeChanged.Add(OnListModeChanged)
    Events.CityProductionChanged.Add(OnProductionChanged)
    Events.CityProductionQueueChanged.Add(OnProductionChanged)
    Events.BuildingAddedToMap.Add(OnBuildingChanged)
    Events.CityProductionCompleted.Add(OnBuildingChanged)
    Events.GameCoreEventPublishComplete.Add(OnPublishComplete)
    Events.GreatWorkMoved.Add(EvaluateAll)
    Events.GreatWorkCreated.Add(EvaluateAll)
    Events.LocalPlayerTurnBegin.Add(OnTurnBegin)
    Events.LoadScreenClose.Add(OnLoadScreenClose)
end
