-- WP3 Ancestral Grove registry (Gameplay): finds a player's completed Groves and gives every qualifying woods/rainforest plot to exactly one Grove.
-- Stateless: each Scan reads the map, so nothing here needs saving. The ledger (TsoDSE_Accounting.lua) turns the sums into tourism carriers.

local DISTRICT_GROVE = 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE'
local CIVIC_CONSERVATION = 'CIVIC_CONSERVATION'

local Registry = {}

local function RowIndex(sTable, sType)
    local tRow = GameInfo[sTable] and GameInfo[sTable][sType]
    return tRow and tRow.Index or nil
end

local function HasConservation(pPlayer)
    local iCivic = RowIndex('Civics', CIVIC_CONSERVATION)
    return iCivic ~= nil and pPlayer:GetCulture():HasCivic(iCivic) == true
end

-- A plot counts when the player owns it, it holds woods or rainforest and it has neither an improvement (a pillaged one is still an improvement) nor a district:
-- a district tile has no plot yields in the base game, so no unimproved-woods bonus reaches it.
local function PlotQualifies(pPlot, iPlayer, iForest, iJungle)
    if pPlot == nil or pPlot:GetOwner() ~= iPlayer or pPlot:GetDistrictType() >= 0 then
        return false
    end
    local iFeature = pPlot:GetFeatureType()
    if iFeature == nil or iFeature < 0 or (iFeature ~= iForest and iFeature ~= iJungle) then
        return false
    end
    local iImprovement = pPlot:GetImprovementType()
    return iImprovement == nil or iImprovement < 0
end

-- Returns { groves = { {cityID, plotIndex, sum, plots = {{plotIndex, appeal}}} sorted by plotIndex }, byCity = { [cityID] = grove }, total, conservation }.
-- A plot next to several Groves goes to the Grove with the lowest plot index; its value is max(appeal, 0), the tourism is 3 times the sum.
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
    local tClaimed = {}
    for _, tGrove in ipairs(tResult.groves) do
        tResult.byCity[tGrove.cityID] = tGrove
        if tResult.conservation then
            for iDir = 0, 5 do
                local pNear = Map.GetAdjacentPlot(tGrove.x, tGrove.y, iDir)
                if pNear ~= nil and not tClaimed[pNear:GetIndex()] and PlotQualifies(pNear, iPlayer, iForest, iJungle) then
                    tClaimed[pNear:GetIndex()] = true
                    local iAppeal = math.max(pNear:GetAppeal() or 0, 0)
                    table.insert(tGrove.plots, { plotIndex = pNear:GetIndex(), appeal = iAppeal })
                    tGrove.sum = tGrove.sum + iAppeal
                end
            end
        end
        tResult.total = tResult.total + tGrove.sum
    end
    return tResult
end

ExposedMembers = ExposedMembers or {}
ExposedMembers.TsoDSE_ForestRegistry = Registry
print('[TsoDSE] Forest registry ready')
