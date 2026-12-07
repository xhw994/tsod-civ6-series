-- The Old God Obelisk project consumes the building and the great work in it. While a city of the local player
-- is on that project, move the work to a free slot; with no free slot, take the project off the queue.
local PROJECT = 'PROJECT_TSOD_CE_CONVERT_OBELISK'

-- The UI build queue has no CurrentlyBuilding(); compare the production hash.
local function IsConverting(pCity)
    return pCity:GetBuildQueue():GetCurrentProductionTypeHash() == GameInfo.Projects[PROJECT].Hash
end

local function FindFreeSlot(pPlayer, sObjectType)
    local tValid = {}
    for tRow in GameInfo.GreatWork_ValidSubTypes() do
        if tRow.GreatWorkObjectType == sObjectType then
            tValid[tRow.GreatWorkSlotType] = true
        end
    end
    local iOld = GameInfo.Buildings['BUILDING_OLD_GOD_OBELISK'].Index
    for _, pCity in pPlayer:GetCities():Members() do
        local pBuildings = pCity:GetBuildings()
        for tBuilding in GameInfo.Buildings() do
            -- Another Old God Obelisk about to be consumed is not a destination.
            local bLeaving = tBuilding.Index == iOld and IsConverting(pCity)
            if not bLeaving and pBuildings:HasBuilding(tBuilding.Index) then
                for iSlot = 0, pBuildings:GetNumGreatWorkSlots(tBuilding.Index) - 1 do
                    local tSlot = GameInfo.GreatWorkSlotTypes[pBuildings:GetGreatWorkSlotType(tBuilding.Index, iSlot)]
                    if pBuildings:GetGreatWorkInSlot(tBuilding.Index, iSlot) == -1 and tSlot and tValid[tSlot.GreatWorkSlotType] then
                        return pCity:GetID(), tBuilding.Index, iSlot
                    end
                end
            end
        end
    end
end

local function ProtectWork(pCity)
    local iPlayer = Game.GetLocalPlayer()
    local tOld = GameInfo.Buildings['BUILDING_OLD_GOD_OBELISK']
    local pBuildings = pCity:GetBuildings()
    if not IsConverting(pCity) or not pBuildings:HasBuilding(tOld.Index) then
        return
    end
    local iWork = pBuildings:GetGreatWorkInSlot(tOld.Index, 0)
    if iWork == -1 then
        return
    end
    local tWork = GameInfo.GreatWorks[pBuildings:GetGreatWorkTypeFromIndex(iWork)]
    local iCity, iBuilding, iSlot = FindFreeSlot(Players[iPlayer], tWork.GreatWorkObjectType)
    if iCity ~= nil then
        UI.RequestPlayerOperation(iPlayer, PlayerOperations.MOVE_GREAT_WORK, {
            [PlayerOperations.PARAM_PLAYER_ONE] = iPlayer,
            [PlayerOperations.PARAM_CITY_SRC] = pCity:GetID(),
            [PlayerOperations.PARAM_CITY_DEST] = iCity,
            [PlayerOperations.PARAM_BUILDING_SRC] = tOld.Index,
            [PlayerOperations.PARAM_BUILDING_DEST] = iBuilding,
            [PlayerOperations.PARAM_GREAT_WORK_INDEX] = iWork,
            [PlayerOperations.PARAM_SLOT] = iSlot,
        })
        return
    end
    CityManager.RequestOperation(pCity, CityOperationTypes.BUILD, {
        [CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_REMOVE_AT,
        [CityOperationTypes.PARAM_QUEUE_LOCATION] = 0,
    })
    UI.RequestPlayerOperation(iPlayer, PlayerOperations.EXECUTE_SCRIPT, { OnStart = 'TsoDCE_ObeliskNoSlot', CityID = pCity:GetID() })
end

local function ProtectAll()
    local pPlayer = Players[Game.GetLocalPlayer()]
    if pPlayer == nil or GameInfo.Buildings['BUILDING_OLD_GOD_OBELISK'] == nil then
        return
    end
    for _, pCity in pPlayer:GetCities():Members() do
        ProtectWork(pCity)
    end
end

Events.CityProductionChanged.Add(ProtectAll)
Events.CityProductionQueueChanged.Add(ProtectAll)
Events.GreatWorkMoved.Add(ProtectAll)
Events.GreatWorkCreated.Add(ProtectAll)
Events.LocalPlayerTurnBegin.Add(ProtectAll)
Events.LoadScreenClose.Add(ProtectAll)
