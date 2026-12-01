-- WP4 Watchtower (Gameplay): private Scout charges, build rules, tower registry and empty-tower vision.
-- TsoDSE_Commands calls Watchtower.TryBuild; TsoDSE_Accounting reads Watchtower.GetTowers.

local IMPROVEMENT = 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER'
local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local RECON_CLASS = 'PROMOTION_CLASS_RECON'

-- Saved state: charges on the unit, registry on the founder (count + one numeric entry per tower), origin on the plot.
local KEY_CHARGES = 'TSOD_SILVER_TOWER_CHARGES'
local KEY_REGISTRY = 'TSOD_SILVER_WATCHTOWER_REGISTRY'
local KEY_FOUNDER = 'TSOD_SILVER_TOWER_FOUNDER'
local KEY_GENERATION = 'TSOD_SILVER_TOWER_GENERATION'
local KEY_VISION = 'TSOD_SILVER_TOWER_VISION'

local NO_TEAM = -1
local INITIAL_CHARGES = 1
local VISION_RADIUS = 2           -- the base sight of a unit
local ENTRY_STRIDE = 1000         -- registry entry = plotIndex * ENTRY_STRIDE + generation

-- Refusal reasons and their text; the UI tooltip uses the same keys.
local FAIL_TEXT = {
    NOT_SILVER = 'LOC_TSOD_SILVER_TOWER_FAIL_NOT_SILVER',
    NO_UNIT = 'LOC_TSOD_SILVER_TOWER_FAIL_NO_UNIT',
    NOT_RECON = 'LOC_TSOD_SILVER_TOWER_FAIL_NOT_RECON',
    NO_CHARGES = 'LOC_TSOD_SILVER_TOWER_FAIL_NO_CHARGES',
    NO_MOVES = 'LOC_TSOD_SILVER_TOWER_FAIL_NO_MOVES',
    STALE_PLOT = 'LOC_TSOD_SILVER_TOWER_FAIL_STALE_PLOT',
    BLOCKED = 'LOC_TSOD_SILVER_TOWER_FAIL_BLOCKED',
    DUPLICATE = 'LOC_TSOD_SILVER_TOWER_FAIL_DUPLICATE',
    OCCUPIED = 'LOC_TSOD_SILVER_TOWER_FAIL_OCCUPIED',
    INVALID_PLOT = 'LOC_TSOD_SILVER_TOWER_FAIL_INVALID_PLOT',
    OWN_LAND = 'LOC_TSOD_SILVER_TOWER_FAIL_OWN_LAND',
    AT_WAR = 'LOC_TSOD_SILVER_TOWER_FAIL_AT_WAR',
    PLACE_FAILED = 'LOC_TSOD_SILVER_TOWER_FAIL_PLACE_FAILED',
}

local Watchtower = {}
local tSilverCivs = {}
local tReconTypes = {}            -- [unit type index] = true
local tUpgradeReach = {}          -- [unit type name][unit type name] = true, upgrades of any depth
local iTowerIndex = -1
local tChargeCache = {}           -- [player][unit] = { charges, plot, type }; not saved
local tRecentRemoved = {}         -- [player] = list of { turn, type, plot, charges }; not saved
local tVisionApplied = {}         -- [plot index] = founder whose references this session holds
local tVisionAppliedTurn = {}     -- [plot index] = turn the references were added
local tVisionChecked = {}         -- [plot index] = true once the references were seen to work

local function Log(sText)
    print('[TsoDSE] Watchtower: ' .. sText)
end

local function CollectSilverCivs()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            tSilverCivs[tRow.CivilizationType] = true
        end
    end
end

local function IsSilverPlayer(iPlayer)
    local pPlayer = Players[iPlayer]
    local pConfig = PlayerConfigurations[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

local function FindUnit(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return nil
    end
    return pPlayer:GetUnits():FindID(iUnit)
end

local function IsRecon(pUnit)
    return pUnit ~= nil and tReconTypes[pUnit:GetType()] == true
end

local function PlotOf(pUnit)
    return Map.GetPlot(pUnit:GetX(), pUnit:GetY())
end

local function MarkAccountingDirty(iFounder)
    local tAccounting = ExposedMembers ~= nil and ExposedMembers.TsoDSE_Accounting or nil
    if tAccounting ~= nil and tAccounting.MarkDirty ~= nil then
        pcall(tAccounting.MarkDirty, iFounder)
    end
end

-- ---------------------------------------------------------------- charges

-- A Silver Scout line unit that has never been seen carries the full private allowance.
function Watchtower.GetCharges(pUnit)
    local iCharges = pUnit:GetProperty(KEY_CHARGES)
    if iCharges == nil then
        return INITIAL_CHARGES
    end
    return iCharges
end

local function CacheUnit(iPlayer, pUnit, iCharges)
    local pPlot = PlotOf(pUnit)
    tChargeCache[iPlayer] = tChargeCache[iPlayer] or {}
    tChargeCache[iPlayer][pUnit:GetID()] = {
        charges = iCharges,
        plot = pPlot ~= nil and pPlot:GetIndex() or nil,
        type = pUnit:GetType(),
    }
end

local function BuildUpgradeReach()
    local tDirect = {}
    for tRow in GameInfo.UnitUpgrades() do
        tDirect[tRow.Unit] = tDirect[tRow.Unit] or {}
        table.insert(tDirect[tRow.Unit], tRow.UpgradeUnit)
    end
    for sFrom in pairs(tDirect) do
        local tReach = {}
        local tQueue = { sFrom }
        local iGuard = 0
        while #tQueue > 0 and iGuard < 64 do
            iGuard = iGuard + 1
            local sNext = table.remove(tQueue)
            for _, sTo in ipairs(tDirect[sNext] or {}) do
                if not tReach[sTo] then
                    tReach[sTo] = true
                    table.insert(tQueue, sTo)
                end
            end
        end
        tUpgradeReach[sFrom] = tReach
    end
end

local function UpgradesTo(iOldType, iNewType)
    local tOld, tNew = GameInfo.Units[iOldType], GameInfo.Units[iNewType]
    if tOld == nil or tNew == nil then
        return false
    end
    local tReach = tUpgradeReach[tOld.UnitType]
    return tReach ~= nil and tReach[tNew.UnitType] == true
end

-- If the engine replaces a unit when it upgrades, the new unit takes the allowance of the removed one from the same turn.
local function TakeRemovedCharges(iPlayer, pUnit)
    local tList = tRecentRemoved[iPlayer]
    if tList == nil then
        return nil
    end
    local iTurn = Game.GetCurrentGameTurn()
    local pPlot = PlotOf(pUnit)
    local iPlot = pPlot ~= nil and pPlot:GetIndex() or nil
    for i = #tList, 1, -1 do
        local tEntry = tList[i]
        if tEntry.turn ~= iTurn then
            table.remove(tList, i)
        elseif UpgradesTo(tEntry.type, pUnit:GetType()) and (tEntry.plot == nil or tEntry.plot == iPlot) then
            table.remove(tList, i)
            return tEntry.charges
        end
    end
    return nil
end

local function OnUnitAdded(iPlayer, iUnit)
    if not IsSilverPlayer(iPlayer) then
        return
    end
    local pUnit = FindUnit(iPlayer, iUnit)
    if not IsRecon(pUnit) then
        return
    end
    local iCharges = pUnit:GetProperty(KEY_CHARGES)
    if iCharges == nil then
        iCharges = TakeRemovedCharges(iPlayer, pUnit) or INITIAL_CHARGES
        pUnit:SetProperty(KEY_CHARGES, iCharges)
    end
    CacheUnit(iPlayer, pUnit, iCharges)
end

-- The cached plot follows the unit: an upgrade removes the old unit before the new one appears, and the two are matched by plot.
-- At removal time the unit already reads as off the map, so the position has to be kept while it is still on it.
local function RefreshCachedPlot(iPlayer, iUnit)
    local tUnits = tChargeCache[iPlayer]
    local tEntry = tUnits ~= nil and tUnits[iUnit] or nil
    if tEntry == nil then
        return
    end
    local pUnit = FindUnit(iPlayer, iUnit)
    local pPlot = pUnit ~= nil and PlotOf(pUnit) or nil
    if pPlot ~= nil then
        tEntry.plot = pPlot:GetIndex()
    end
end

-- Turn-start pass: every recon unit is cached where it stands, also after a load or a move no event reported.
local function CacheReconUnits(iPlayer)
    local pPlayer = Players[iPlayer]
    local pUnits = pPlayer ~= nil and pPlayer:GetUnits() or nil
    if pUnits == nil then
        return
    end
    for _, pUnit in pUnits:Members() do
        if IsRecon(pUnit) then
            CacheUnit(iPlayer, pUnit, Watchtower.GetCharges(pUnit))
        end
    end
end

local function OnUnitRemoved(iPlayer, iUnit)
    local tUnits = tChargeCache[iPlayer]
    local tEntry = tUnits ~= nil and tUnits[iUnit] or nil
    if tEntry == nil then
        return
    end
    tUnits[iUnit] = nil
    local pUnit = FindUnit(iPlayer, iUnit)
    local iCharges = pUnit ~= nil and pUnit:GetProperty(KEY_CHARGES) or tEntry.charges
    tRecentRemoved[iPlayer] = tRecentRemoved[iPlayer] or {}
    table.insert(tRecentRemoved[iPlayer], { turn = Game.GetCurrentGameTurn(), type = tEntry.type, plot = tEntry.plot, charges = iCharges })
end

-- The expected case is that the unit keeps its id and its properties through an upgrade; this logs and repairs the case where they are gone.
local function OnUnitUpgraded(iPlayer, iUnit, eUpgradeType)
    local tUnits = tChargeCache[iPlayer]
    local tEntry = tUnits ~= nil and tUnits[iUnit] or nil
    local pUnit = FindUnit(iPlayer, iUnit)
    if tEntry == nil or pUnit == nil then
        return
    end
    if pUnit:GetProperty(KEY_CHARGES) == nil then
        pUnit:SetProperty(KEY_CHARGES, tEntry.charges)
        Log('upgrade dropped the charges of unit ' .. iUnit .. ', restored ' .. tEntry.charges)
    else
        tEntry.charges = pUnit:GetProperty(KEY_CHARGES)
    end
    tEntry.type = pUnit:GetType()
end

-- ---------------------------------------------------------------- registry

local function RegistryCount(pPlayer)
    return pPlayer:GetProperty(KEY_REGISTRY) or 0
end

local function RegistryList(pPlayer)
    local tList = {}
    for i = 1, RegistryCount(pPlayer) do
        local iValue = pPlayer:GetProperty(KEY_REGISTRY .. '_' .. i)
        if iValue ~= nil then
            table.insert(tList, { plot = math.floor(iValue / ENTRY_STRIDE), generation = iValue % ENTRY_STRIDE })
        end
    end
    return tList
end

local function RegistryWrite(pPlayer, tList)
    local iOld = RegistryCount(pPlayer)
    for i, tEntry in ipairs(tList) do
        pPlayer:SetProperty(KEY_REGISTRY .. '_' .. i, tEntry.plot * ENTRY_STRIDE + tEntry.generation)
    end
    for i = #tList + 1, iOld do
        pPlayer:SetProperty(KEY_REGISTRY .. '_' .. i, nil)
    end
    pPlayer:SetProperty(KEY_REGISTRY, #tList)
end

local function RegistryAdd(pPlayer, iPlot, iGeneration)
    local tList = RegistryList(pPlayer)
    for i = #tList, 1, -1 do
        if tList[i].plot == iPlot then
            table.remove(tList, i)
        end
    end
    table.insert(tList, { plot = iPlot, generation = iGeneration })
    RegistryWrite(pPlayer, tList)
end

local function RegistryRemove(pPlayer, iPlot)
    local tList = RegistryList(pPlayer)
    for i = #tList, 1, -1 do
        if tList[i].plot == iPlot then
            table.remove(tList, i)
        end
    end
    RegistryWrite(pPlayer, tList)
end

local function HasTower(pPlot)
    return pPlot ~= nil and pPlot:GetImprovementType() == iTowerIndex
end

-- A registered tower is intact while the improvement stands, is not pillaged, and is still the generation that was registered.
local function IsIntact(iFounder, iPlotIndex, iGeneration)
    local pPlot = Map.GetPlotByIndex(iPlotIndex)
    return HasTower(pPlot)
        and pPlot:GetProperty(KEY_FOUNDER) == iFounder
        and pPlot:GetProperty(KEY_GENERATION) == iGeneration
        and not pPlot:IsImprovementPillaged()
end

-- Towers founded by the player: { plotIndex, founderID, generation, intact } for each registered tower.
function Watchtower.GetTowers(iPlayer)
    local tResult = {}
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return tResult
    end
    for _, tEntry in ipairs(RegistryList(pPlayer)) do
        table.insert(tResult, {
            plotIndex = tEntry.plot,
            founderID = iPlayer,
            generation = tEntry.generation,
            intact = IsIntact(iPlayer, tEntry.plot, tEntry.generation),
        })
    end
    return tResult
end

-- ---------------------------------------------------------------- vision

local function ChangeVision(iFounder, iPlotIndex, iDelta)
    local pVisibility = PlayersVisibility ~= nil and PlayersVisibility[iFounder] or nil
    local pCenter = Map.GetPlotByIndex(iPlotIndex)
    if pVisibility == nil or pCenter == nil then
        Log('no visibility object for player ' .. tostring(iFounder))
        return false
    end
    local iX, iY = pCenter:GetX(), pCenter:GetY()
    for dx = -VISION_RADIUS, VISION_RADIUS do
        for dy = -VISION_RADIUS, VISION_RADIUS do
            local pPlot = Map.GetPlotXYWithRangeCheck(iX, iY, dx, dy, VISION_RADIUS)
            if pPlot ~= nil then
                local bOk, sErr = pcall(function() pVisibility:ChangeVisibilityCount(pPlot:GetIndex(), iDelta) end)
                if not bOk then
                    Log('ChangeVisibilityCount failed: ' .. tostring(sErr))
                    return false
                end
            end
        end
    end
    return true
end

-- Returns true, false, or nil when the engine gives no answer.
local function IsPlotVisible(iFounder, iPlotIndex)
    local pPlot = Map.GetPlotByIndex(iPlotIndex)
    local pVisibility = PlayersVisibility ~= nil and PlayersVisibility[iFounder] or nil
    if pPlot == nil or pVisibility == nil then
        return nil
    end
    local bOk, bVisible = pcall(function() return pVisibility:IsVisible(pPlot:GetX(), pPlot:GetY()) end)
    if not bOk then
        return nil
    end
    return bVisible == true
end

-- The founder that should hold the tower's vision: an intact tower whose founder is alive.
local function WantedVision(iPlotIndex)
    local pPlot = Map.GetPlotByIndex(iPlotIndex)
    if not HasTower(pPlot) or pPlot:IsImprovementPillaged() then
        return nil
    end
    local iFounder = pPlot:GetProperty(KEY_FOUNDER)
    local pFounder = iFounder ~= nil and Players[iFounder] or nil
    if pFounder == nil or not pFounder:IsAlive() then
        return nil
    end
    return iFounder
end

-- References from an earlier session are taken as still standing when the tower plot is visible at load; if the engine dropped them they are added again.
local function SyncVision(iPlotIndex)
    local pPlot = Map.GetPlotByIndex(iPlotIndex)
    if pPlot == nil then
        return
    end
    local iWant = WantedVision(iPlotIndex)
    local iHave = tVisionApplied[iPlotIndex]
    if iHave ~= nil and iHave ~= iWant then
        ChangeVision(iHave, iPlotIndex, -1)
        tVisionApplied[iPlotIndex] = nil
        tVisionChecked[iPlotIndex] = nil
        pPlot:SetProperty(KEY_VISION, nil)
        iHave = nil
    elseif iHave == nil and iWant == nil and pPlot:GetProperty(KEY_VISION) ~= nil then
        pPlot:SetProperty(KEY_VISION, nil)
    end
    if iWant == nil then
        return
    end
    local iTurn = Game.GetCurrentGameTurn()
    if iHave == nil then
        if pPlot:GetProperty(KEY_VISION) == iWant and IsPlotVisible(iWant, iPlotIndex) == true then
            tVisionApplied[iPlotIndex] = iWant
            tVisionAppliedTurn[iPlotIndex] = iTurn
            tVisionChecked[iPlotIndex] = true
        elseif ChangeVision(iWant, iPlotIndex, 1) then
            tVisionApplied[iPlotIndex] = iWant
            tVisionAppliedTurn[iPlotIndex] = iTurn
            pPlot:SetProperty(KEY_VISION, iWant)
        end
    elseif not tVisionChecked[iPlotIndex] and tVisionAppliedTurn[iPlotIndex] ~= iTurn then
        -- A tower the founder cannot see on a later turn means the references were not kept; add them once more.
        local bVisible = IsPlotVisible(iWant, iPlotIndex)
        if bVisible == false and ChangeVision(iWant, iPlotIndex, 1) then
            Log('vision references of plot ' .. iPlotIndex .. ' were not kept, added again')
        end
        if bVisible ~= nil then
            tVisionChecked[iPlotIndex] = true
        end
    end
end

-- ---------------------------------------------------------------- upkeep

local function DropEntry(pPlayer, iPlotIndex)
    RegistryRemove(pPlayer, iPlotIndex)
    local pPlot = Map.GetPlotByIndex(iPlotIndex)
    if pPlot ~= nil and not HasTower(pPlot) then
        pPlot:SetProperty(KEY_FOUNDER, nil)
    end
end

-- Registered towers that no longer stand (removed, replaced, rebuilt as a newer generation) leave the registry; the rest get their vision synced.
function Watchtower.Refresh(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return
    end
    for _, tEntry in ipairs(RegistryList(pPlayer)) do
        local pPlot = Map.GetPlotByIndex(tEntry.plot)
        local bStands = HasTower(pPlot) and pPlot:GetProperty(KEY_FOUNDER) == iPlayer and pPlot:GetProperty(KEY_GENERATION) == tEntry.generation
        SyncVision(tEntry.plot)
        if not bStands then
            DropEntry(pPlayer, tEntry.plot)
        end
    end
    MarkAccountingDirty(iPlayer)
end

local function OnPlotChanged(iX, iY)
    local pPlot = Map.GetPlot(iX, iY)
    if pPlot == nil then
        return
    end
    local iFounder = pPlot:GetProperty(KEY_FOUNDER)
    if iFounder ~= nil then
        Watchtower.Refresh(iFounder)
    end
end

local function OnImprovementChanged(iX, iY)
    OnPlotChanged(iX, iY)
end

local function OnImprovementRemoved(iX, iY)
    OnPlotChanged(iX, iY)
end

local function OnPlayerDefeat(iPlayer)
    if Players[iPlayer] ~= nil then
        Watchtower.Refresh(iPlayer)
    end
end

-- ---------------------------------------------------------------- build rules

-- Foreign land is legal unless the owner is an enemy. No permission is read: Gameplay cannot read open borders, and none is needed.
-- The engine keeps a unit out of foreign territory without open borders, an alliance grants open borders, and until its owner has
-- the Early Empire civic a civilization's borders are open to everyone. So a scout standing on the plot already has the permission.
local function ForeignLandAllowed(iPlayer, iOwner)
    local pOwner = Players[iOwner]
    if pOwner == nil or not pOwner:IsAlive() then
        return false, 'INVALID_PLOT'
    end
    if Players[iPlayer]:GetDiplomacy():IsAtWarWith(iOwner) then
        return false, 'AT_WAR'
    end
    return true
end

-- One log line saying what the engine answered for the tower and for an official improvement on the same plot, so a refusal can be told apart from a call that failed.
local function TraceEngineRefusal(iPlayer, pPlot, iTeam)
    local function Name(sTable, iIndex)
        if iIndex == nil or iIndex < 0 then
            return 'none'
        end
        local bOk, tRow = pcall(function() return GameInfo[sTable][iIndex] end)
        return bOk and tRow ~= nil and tRow[sTable == 'Terrains' and 'TerrainType' or (sTable == 'Features' and 'FeatureType' or 'ResourceType')] or ('#' .. tostring(iIndex))
    end
    local function Ask(iImprovement, iAsk)
        if iImprovement == nil or iImprovement < 0 then
            return 'no index'
        end
        local bOk, vAnswer = pcall(function() return ImprovementBuilder.CanHaveImprovement(pPlot, iImprovement, iAsk) end)
        return bOk and tostring(vAnswer) or ('error: ' .. tostring(vAnswer))
    end
    local tFort = GameInfo.Improvements['IMPROVEMENT_FORT']
    local iFort = tFort ~= nil and tFort.Index or -1
    Log('engine refused plot ' .. pPlot:GetIndex() .. ': terrain ' .. Name('Terrains', pPlot:GetTerrainType()) .. ', feature ' .. Name('Features', pPlot:GetFeatureType())
        .. ', resource ' .. Name('Resources', pPlot:GetResourceType()) .. ', owner ' .. tostring(pPlot:GetOwner()) .. ', tower index ' .. tostring(iTowerIndex)
        .. ', tower/no team ' .. Ask(iTowerIndex, NO_TEAM) .. ', tower/team ' .. tostring(iTeam) .. ' ' .. Ask(iTowerIndex, iTeam or NO_TEAM)
        .. ', fort/no team ' .. Ask(iFort, NO_TEAM))
end

-- Terrain, feature and conflict rules of the engine. Whether it counts foreign land as valid without the builder's team is unknown, so the team is tried second.
local function EngineAllows(iPlayer, pPlot)
    local function Can(iTeam)
        local bOk, bCan = pcall(function() return ImprovementBuilder.CanHaveImprovement(pPlot, iTowerIndex, iTeam) end)
        return bOk and bCan == true
    end
    if Can(NO_TEAM) then
        return true
    end
    local bTeamOk, iTeam = pcall(function() return Players[iPlayer]:GetTeam() end)
    if bTeamOk and iTeam ~= nil and Can(iTeam) then
        return true
    end
    pcall(TraceEngineRefusal, iPlayer, pPlot, bTeamOk and iTeam or nil)
    return false
end

-- Returns nil when the scout may build on its plot, otherwise the reason key.
local function CheckPlot(iPlayer, pPlot)
    if pPlot:IsCity() or pPlot:GetDistrictType() >= 0 then
        return 'BLOCKED'
    end
    local iImprovement = pPlot:GetImprovementType()
    if iImprovement == iTowerIndex then
        return 'DUPLICATE'
    elseif iImprovement >= 0 then
        return 'OCCUPIED'
    end
    if not EngineAllows(iPlayer, pPlot) then
        return 'INVALID_PLOT'
    end
    local iOwner = pPlot:GetOwner()
    if iOwner == iPlayer then
        return 'OWN_LAND'
    elseif iOwner >= 0 then
        local bAllowed, sReason = ForeignLandAllowed(iPlayer, iOwner)
        if not bAllowed then
            return sReason
        end
    end
    return nil
end

local function CheckBuild(iPlayer, iUnit, tParams)
    if not IsSilverPlayer(iPlayer) then
        return nil, 'NOT_SILVER'
    end
    local pUnit = FindUnit(iPlayer, iUnit)
    if pUnit == nil then
        return nil, 'NO_UNIT'
    end
    if not IsRecon(pUnit) then
        return nil, 'NOT_RECON'
    end
    if Watchtower.GetCharges(pUnit) < 1 then
        return nil, 'NO_CHARGES'
    end
    if pUnit:GetMovesRemaining() <= 0 then
        return nil, 'NO_MOVES'
    end
    local pPlot = PlotOf(pUnit)
    if pPlot == nil then
        return nil, 'STALE_PLOT'
    end
    if tParams ~= nil and tParams.X ~= nil and tParams.Y ~= nil and (tParams.X ~= pUnit:GetX() or tParams.Y ~= pUnit:GetY()) then
        return nil, 'STALE_PLOT'
    end
    local sReason = CheckPlot(iPlayer, pPlot)
    if sReason ~= nil then
        return nil, sReason
    end
    return pUnit, nil
end

local function Report(iPlayer, pPlot, sKey, bSuccess)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not pPlayer:IsHuman() then
        return
    end
    local sText = Locale.Lookup(bSuccess and 'LOC_TSOD_SILVER_TOWER_BUILT' or FAIL_TEXT[sKey] or FAIL_TEXT.PLACE_FAILED)
    pcall(Game.AddWorldViewText, iPlayer, sText, pPlot:GetX(), pPlot:GetY())
end

-- The tower is placed and checked first; generation, founder and the spent charge are written only after the improvement is really on the plot.
function Watchtower.TryBuild(iPlayer, iUnit, tParams)
    local pUnit, sReason = CheckBuild(iPlayer, iUnit, tParams)
    if pUnit == nil then
        Log('player ' .. tostring(iPlayer) .. ' unit ' .. tostring(iUnit) .. ' refused: ' .. tostring(sReason))
        local pFailUnit = FindUnit(iPlayer, iUnit)
        if pFailUnit ~= nil and PlotOf(pFailUnit) ~= nil then
            Report(iPlayer, PlotOf(pFailUnit), sReason, false)
        end
        return false, sReason
    end
    local pPlayer = Players[iPlayer]
    local pPlot = PlotOf(pUnit)
    local iPlotIndex = pPlot:GetIndex()

    local bOk, sErr = pcall(function() ImprovementBuilder.SetImprovementType(pPlot, iTowerIndex, iPlayer) end)
    if not bOk or not HasTower(pPlot) then
        Log('placement failed at plot ' .. iPlotIndex .. ': ' .. tostring(sErr))
        Report(iPlayer, pPlot, 'PLACE_FAILED', false)
        return false, 'PLACE_FAILED'
    end

    local iGeneration = (pPlot:GetProperty(KEY_GENERATION) or 0) + 1
    if iGeneration >= ENTRY_STRIDE then
        Log('plot ' .. iPlotIndex .. ' reached generation ' .. iGeneration .. ', wrapped')
        iGeneration = 1
    end
    pPlot:SetProperty(KEY_FOUNDER, iPlayer)
    pPlot:SetProperty(KEY_GENERATION, iGeneration)
    RegistryAdd(pPlayer, iPlotIndex, iGeneration)

    local iLeft = Watchtower.GetCharges(pUnit) - 1
    pUnit:SetProperty(KEY_CHARGES, iLeft)
    CacheUnit(iPlayer, pUnit, iLeft)
    UnitManager.FinishMoves(pUnit)

    SyncVision(iPlotIndex)
    MarkAccountingDirty(iPlayer)
    Report(iPlayer, pPlot, nil, true)
    Log('player ' .. iPlayer .. ' built a tower at plot ' .. iPlotIndex .. ', generation ' .. iGeneration .. ', charges left ' .. iLeft)
    return true
end

-- Computer-controlled Silver scouts build on the plot they already stand on, only where the tower would watch a foreign major.
local function WatchesForeignMajor(iPlayer, pPlot)
    for iDir = 0, 5 do
        local pAdjacent = Map.GetAdjacentPlot(pPlot:GetX(), pPlot:GetY(), iDir)
        if pAdjacent ~= nil then
            local iOwner = pAdjacent:GetOwner()
            local pOwner = iOwner >= 0 and iOwner ~= iPlayer and Players[iOwner] or nil
            if pOwner ~= nil and pOwner:IsMajor() and pOwner:IsAlive() then
                return true
            end
        end
    end
    return false
end

function Watchtower.AutoBuild(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or pPlayer:IsHuman() or not IsSilverPlayer(iPlayer) then
        return
    end
    local tIds = {}
    for _, pUnit in pPlayer:GetUnits():Members() do
        if IsRecon(pUnit) then
            table.insert(tIds, pUnit:GetID())
        end
    end
    for _, iUnit in ipairs(tIds) do
        local pUnit, _ = CheckBuild(iPlayer, iUnit, nil)
        if pUnit ~= nil and WatchesForeignMajor(iPlayer, PlotOf(pUnit)) then
            Watchtower.TryBuild(iPlayer, iUnit, nil)
        end
    end
end

-- ---------------------------------------------------------------- turn hook and start-up

local function OnPlayerTurn(iPlayer)
    if not IsSilverPlayer(iPlayer) then
        return
    end
    CacheReconUnits(iPlayer)
    Watchtower.Refresh(iPlayer)
    Watchtower.AutoBuild(iPlayer)
end

local function Subscribe(sName, fnAdd)
    local bOk, sErr = pcall(fnAdd)
    if not bOk then
        Log(sName .. ' not available: ' .. tostring(sErr))
    end
end

local function Initialize()
    CollectSilverCivs()
    local tImprovement = GameInfo.Improvements[IMPROVEMENT]
    if tImprovement == nil then
        Log('improvement ' .. IMPROVEMENT .. ' is not in the database; the module stays idle')
        return
    end
    iTowerIndex = tImprovement.Index
    for tRow in GameInfo.Units() do
        if tRow.PromotionClass == RECON_CLASS and tRow.Domain == 'DOMAIN_LAND' then
            tReconTypes[tRow.Index] = true
        end
    end
    BuildUpgradeReach()

    Subscribe('UnitAddedToMap', function() Events.UnitAddedToMap.Add(OnUnitAdded) end)
    Subscribe('UnitRemovedFromMap', function() Events.UnitRemovedFromMap.Add(OnUnitRemoved) end)
    Subscribe('UnitUpgraded', function() Events.UnitUpgraded.Add(OnUnitUpgraded) end)
    Subscribe('UnitMoveComplete', function() Events.UnitMoveComplete.Add(RefreshCachedPlot) end)
    Subscribe('UnitTeleported', function() Events.UnitTeleported.Add(RefreshCachedPlot) end)
    Subscribe('ImprovementChanged', function() Events.ImprovementChanged.Add(OnImprovementChanged) end)
    Subscribe('ImprovementRemovedFromMap', function() Events.ImprovementRemovedFromMap.Add(OnImprovementRemoved) end)
    Subscribe('PlayerDefeat', function() Events.PlayerDefeat.Add(OnPlayerDefeat) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurn) end)
    -- Second entry point after a load; Refresh is safe to repeat.
    Subscribe('PlayerTurnActivated', function() Events.PlayerTurnActivated.Add(OnPlayerTurn) end)

    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Watchtower = Watchtower
    Log('module initialized')
end

Initialize()
