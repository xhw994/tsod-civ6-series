-- WP3 Ancestral Grove registry (Gameplay): finds a player's completed Groves and counts the woods/rainforest plots next to each.
-- A plot next to several Groves counts for each of them. Stateless: each Scan reads the map, so nothing here needs saving.
-- The ledger (TsoDSE_Accounting.lua) turns the counts into tourism carriers.

local DISTRICT_GROVE = 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE'
local CIVIC_CONSERVATION = 'CIVIC_CONSERVATION'
local TOURISM_PER_PLOT = 4

local Registry = {}

local function RowIndex(sTable, sType)
    local tRow = GameInfo[sTable] and GameInfo[sTable][sType]
    return tRow and tRow.Index or nil
end

local function HasConservation(pPlayer)
    local iCivic = RowIndex('Civics', CIVIC_CONSERVATION)
    return iCivic ~= nil and pPlayer:GetCulture():HasCivic(iCivic) == true
end

-- A plot counts when the player owns it and it holds woods or rainforest, improved or not. A district or wonder on the tile does not matter as long as the woods stay.
local function PlotQualifies(pPlot, iPlayer, iForest, iJungle)
    if pPlot == nil or pPlot:GetOwner() ~= iPlayer then
        return false
    end
    local iFeature = pPlot:GetFeatureType()
    return iFeature ~= nil and iFeature >= 0 and (iFeature == iForest or iFeature == iJungle)
end

-- Returns { groves = { {cityID, plotIndex, sum, plots = {plotIndex}} sorted by plotIndex }, byCity = { [cityID] = grove }, total, conservation }.
-- sum is the number of qualifying plots around the Grove; the tourism is TOURISM_PER_PLOT times the sum. Needs Conservation, else sum stays 0.
function Registry.Scan(iPlayer)
    local tResult = { groves = {}, byCity = {}, total = 0, conservation = false }
    local pPlayer = Players[iPlayer]
    local iGrove = RowIndex('Districts', DISTRICT_GROVE)
    if pPlayer == nil or iGrove == nil then
        return tResult
    end
    tResult.conservation = HasConservation(pPlayer)

    for _, pDistrict in pPlayer:GetDistricts():Members() do
        if pDistrict:GetType() == iGrove and pDistrict:IsComplete() and not pDistrict:IsPillaged() then
            local pPlot = Map.GetPlot(pDistrict:GetX(), pDistrict:GetY())
            local pCity = pDistrict:GetCity()
            if pPlot ~= nil and pCity ~= nil then
                local tGrove = { cityID = pCity:GetID(), plotIndex = pPlot:GetIndex(), x = pDistrict:GetX(), y = pDistrict:GetY(), sum = 0, plots = {} }
                table.insert(tResult.groves, tGrove)
            end
        end
    end
    table.sort(tResult.groves, function(a, b) return a.plotIndex < b.plotIndex end)

    local iForest = RowIndex('Features', 'FEATURE_FOREST')
    local iJungle = RowIndex('Features', 'FEATURE_JUNGLE')
    for _, tGrove in ipairs(tResult.groves) do
        tResult.byCity[tGrove.cityID] = tGrove
        if tResult.conservation then
            for iDir = 0, 5 do
                local pNear = Map.GetAdjacentPlot(tGrove.x, tGrove.y, iDir)
                if pNear ~= nil and PlotQualifies(pNear, iPlayer, iForest, iJungle) then
                    table.insert(tGrove.plots, pNear:GetIndex())
                    tGrove.sum = tGrove.sum + 1
                end
            end
        end
        tResult.total = tResult.total + tGrove.sum
    end
    return tResult
end

ExposedMembers = ExposedMembers or {}
Registry.TOURISM_PER_PLOT = TOURISM_PER_PLOT
ExposedMembers.TsoDSE_ForestRegistry = Registry
print('[TsoDSE] Forest registry ready')
