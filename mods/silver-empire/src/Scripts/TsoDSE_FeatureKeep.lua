-- Silver Empire (Gameplay): woods and rainforest stay under districts, wonders and new cities.
-- The engine removes the feature when a district, wonder or city centre is placed (the "valid feature" modifiers of Egypt and Sumeru do not stop it: a live test removed the rainforest under a Neighborhood anyway),
-- and it does so before the placement events fire. So a per-turn snapshot of the plots a district or settler can reach tells what stood there, and the placement event puts it back with TerrainBuilder.SetFeatureType.
-- Plots whose feature changes during the turn (a Builder chops or plants, a wildfire burns) are corrected in the snapshot by the feature events, so the snapshot never lags behind the map.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local IMP_LUMBER_MILL = 'IMPROVEMENT_LUMBER_MILL'
local IMP_FABRICATOR = 'IMPROVEMENT_TSOD_SILVER_LUMBER_MILL'
local TECH_MASS_PRODUCTION = 'TECH_MASS_PRODUCTION'
local WONDER_SORIN = 'BUILDING_SORIN_GREAT_TREE'
local SETTLER_RANGE = 4           -- a settler moves, then founds the city on the same turn

local tSilverCivs = {}            -- [CivilizationType] = true
local tSnapshot = {}              -- [playerID][plotIndex] = featureType (woods or rainforest only), rebuilt at each of that player's turn starts
local iForest, iJungle = -1, -1
local iLumberMill, iFabricator, iMassProd, iSorin = -1, -1, -1, -1

local function Log(sText)
    print('[TsoDSE] FeatureKeep: ' .. sText)
end

local function IsSilver(iPlayer)
    local pPlayer = Players[iPlayer]
    local pConfig = PlayerConfigurations[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

local function IsKept(iFeature)
    return iFeature ~= nil and iFeature >= 0 and (iFeature == iForest or iFeature == iJungle)
end

local function Remember(tPlots, pPlot)
    if pPlot ~= nil then
        local iFeature = pPlot:GetFeatureType()
        if IsKept(iFeature) then
            tPlots[pPlot:GetIndex()] = iFeature
        end
    end
end

-- Every plot of the player's cities (districts and wonders go there) and the plots around each settler (cities go there).
local function Snapshot(iPlayer)
    local tPlots = {}
    local tOld = tSnapshot[iPlayer]
    tSnapshot[iPlayer] = tPlots
    -- Plots the feature events already put in (a Builder planted woods there this turn) stay as long as the woods are still on them.
    if tOld ~= nil then
        for iIndex in pairs(tOld) do
            Remember(tPlots, Map.GetPlotByIndex(iIndex))
        end
    end
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return
    end
    for _, pCity in pPlayer:GetCities():Members() do
        for _, pPlot in ipairs(pCity:GetOwnedPlots()) do
            Remember(tPlots, pPlot)
        end
    end
    local pUnits = pPlayer:GetUnits()
    if pUnits ~= nil then
        for _, pUnit in pUnits:Members() do
            local tRow = GameInfo.Units[pUnit:GetType()]
            if tRow ~= nil and tRow.FoundCity then
                for dx = -SETTLER_RANGE, SETTLER_RANGE do
                    for dy = -SETTLER_RANGE, SETTLER_RANGE do
                        Remember(tPlots, Map.GetPlotXYWithRangeCheck(pUnit:GetX(), pUnit:GetY(), dx, dy, SETTLER_RANGE))
                    end
                end
            end
        end
    end
    local iCount = 0
    for _ in pairs(tPlots) do iCount = iCount + 1 end
    Log('snapshot for player ' .. iPlayer .. ': ' .. iCount .. ' woods plots')
end

local function Restore(sWhat, iPlayer, iX, iY)
    local pPlot = Map.GetPlot(iX, iY)
    if pPlot == nil then
        return
    end
    local iNow = pPlot:GetFeatureType()
    local iBefore = tSnapshot[iPlayer] ~= nil and tSnapshot[iPlayer][pPlot:GetIndex()] or nil
    Log(sWhat .. ' at ' .. iX .. ',' .. iY .. ': feature before ' .. tostring(iBefore) .. ', now ' .. tostring(iNow))
    if iBefore ~= nil and (iNow == nil or iNow < 0) then
        TerrainBuilder.SetFeatureType(pPlot, iBefore)
        Log('restored feature ' .. iBefore .. ' at ' .. iX .. ',' .. iY .. ' (now ' .. tostring(pPlot:GetFeatureType()) .. ')')
    end
end

local function OnTurnStarted(iPlayer)
    if IsSilver(iPlayer) then
        Snapshot(iPlayer)
    end
end

local function OnCityBuilt(iPlayer, iCityID, iX, iY)
    if IsSilver(iPlayer) then
        Restore('city', iPlayer, iX, iY)
    end
end

local function OnDistrictAdded(iPlayer, iDistrictID, iCityID, iX, iY, iDistrictType, iPercent)
    if IsSilver(iPlayer) then
        local tRow = GameInfo.Districts[iDistrictType]
        Restore('district ' .. tostring(tRow and tRow.DistrictType or iDistrictType), iPlayer, iX, iY)
    end
end

-- A feature event is a chop, a planting or a burn, unless the plot already holds a district or a city: then it is the placement itself and the snapshot must keep what stood there.
local function OnFeatureChanged(iX, iY)
    local pPlot = Map.GetPlot(iX, iY)
    if pPlot == nil then
        return
    end
    local iIndex = pPlot:GetIndex()
    local iFeature = pPlot:GetFeatureType()
    local bPlaced = pPlot:IsCity() or pPlot:GetDistrictType() >= 0
    for iPlayer, tPlots in pairs(tSnapshot) do
        if IsKept(iFeature) then
            local iOwner = pPlot:GetOwner()
            if iOwner == -1 or iOwner == iPlayer then
                tPlots[iIndex] = iFeature
            end
        elseif not bPlaced and tPlots[iIndex] ~= nil then
            tPlots[iIndex] = nil
        end
    end
end

-- Ancient Fabricator replaces the Lumber Mill for Silver Empire: convert any vanilla Lumber Mill built by Silver
-- (e.g. AI Builders) into an Ancient Fabricator, and also trigger the Mass Production eureka.
local function OnImprovementAdded(iX, iY, iImprovementType, iPlayer)
    if iLumberMill >= 0 and iFabricator >= 0 and iImprovementType == iLumberMill and IsSilver(iPlayer) then
        local pPlot = Map.GetPlot(iX, iY)
        if pPlot ~= nil and ImprovementBuilder ~= nil and ImprovementBuilder.SetImprovementType ~= nil then
            ImprovementBuilder.SetImprovementType(pPlot, iFabricator, iPlayer)
            Log('converted Silver Lumber Mill to Ancient Fabricator at ' .. iX .. ',' .. iY)
            iImprovementType = iFabricator
        end
    end
    if iFabricator < 0 or iMassProd < 0 or iImprovementType ~= iFabricator then
        return
    end
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or pPlayer.GetTechs == nil then
        return
    end
    local pTechs = pPlayer:GetTechs()
    if pTechs ~= nil and not pTechs:HasTech(iMassProd) and not pTechs:HasBoostBeenTriggered(iMassProd) then
        pTechs:TriggerBoost(iMassProd)
        Log('player ' .. iPlayer .. ' triggered Mass Production boost from Ancient Fabricator at ' .. iX .. ',' .. iY)
    end
end

-- Sorin Giant Tree wonder: the wonder's own plot becomes Woods so forest bonuses, amenities, and Ancestral Forest adjacency apply to it.
local function EnsureSorinPlotForest(iX, iY)
    if iSorin < 0 or iForest < 0 then
        return
    end
    local pPlot = Map.GetPlot(iX, iY)
    if pPlot ~= nil and pPlot:GetFeatureType() ~= iForest then
        TerrainBuilder.SetFeatureType(pPlot, iForest)
        Log('set Sorin Giant Tree plot to Woods at ' .. iX .. ',' .. iY)
    end
end

local function OnWonderCompleted(iX, iY, iBuildingIndex)
    if iSorin >= 0 and iBuildingIndex == iSorin then
        EnsureSorinPlotForest(iX, iY)
    end
end

local function EnsureExistingSorinPlots()
    if iSorin < 0 or iForest < 0 or Map.GetPlotCount == nil or Map.GetPlotByIndex == nil then
        return
    end
    for i = 0, Map.GetPlotCount() - 1 do
        local pPlot = Map.GetPlotByIndex(i)
        if pPlot ~= nil and pPlot.GetWonderType ~= nil and pPlot:GetWonderType() == iSorin then
            EnsureSorinPlotForest(pPlot:GetX(), pPlot:GetY())
        end
    end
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

local function Initialize()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            tSilverCivs[tRow.CivilizationType] = true
        end
    end
    iForest = GameInfo.Features['FEATURE_FOREST'] and GameInfo.Features['FEATURE_FOREST'].Index or -1
    iJungle = GameInfo.Features['FEATURE_JUNGLE'] and GameInfo.Features['FEATURE_JUNGLE'].Index or -1
    iLumberMill = GameInfo.Improvements ~= nil and GameInfo.Improvements[IMP_LUMBER_MILL] and GameInfo.Improvements[IMP_LUMBER_MILL].Index or -1
    iFabricator = GameInfo.Improvements ~= nil and GameInfo.Improvements[IMP_FABRICATOR] and GameInfo.Improvements[IMP_FABRICATOR].Index or -1
    iMassProd = GameInfo.Technologies ~= nil and GameInfo.Technologies[TECH_MASS_PRODUCTION] and GameInfo.Technologies[TECH_MASS_PRODUCTION].Index or -1
    iSorin = GameInfo.Buildings ~= nil and GameInfo.Buildings[WONDER_SORIN] and GameInfo.Buildings[WONDER_SORIN].Index or -1
    Register('game', 'PlayerTurnStarted', OnTurnStarted)
    Register('events', 'PlayerTurnActivated', OnTurnStarted)
    Register('game', 'CityBuilt', OnCityBuilt)
    Register('events', 'DistrictAddedToMap', OnDistrictAdded)
    Register('events', 'ImprovementAddedToMap', OnImprovementAdded)
    Register('events', 'WonderCompleted', OnWonderCompleted)
    Register('events', 'LoadScreenClose', EnsureExistingSorinPlots)
    Register('events', 'FeatureRemovedFromMap', OnFeatureChanged)
    Register('events', 'FeatureAddedToMap', OnFeatureChanged)
    Register('events', 'FeatureChanged', OnFeatureChanged)
    -- A loaded save runs this script again with an empty snapshot and no turn start until next turn, so take one now.
    for _, iPlayer in ipairs(PlayerManager.GetAliveMajorIDs()) do
        OnTurnStarted(iPlayer)
    end
    EnsureExistingSorinPlots()
end

Initialize()
