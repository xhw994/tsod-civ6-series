-- Sorin Giant Tree (Gameplay): completing the wonder turns its own tile into Woods (FEATURE_FOREST),
-- so forest yields, appeal, defense, and civilization forest bonuses (e.g. Silver Empire) treat it as Woods.

local WONDER_TYPE = 'BUILDING_SORIN_GREAT_TREE'
local iSorin, iForest = -1, -1

local function EnsureForest(iX, iY)
    if iSorin < 0 or iForest < 0 then
        return
    end
    local pPlot = Map.GetPlot(iX, iY)
    if pPlot ~= nil and pPlot:GetFeatureType() ~= iForest then
        TerrainBuilder.SetFeatureType(pPlot, iForest)
        print('[TsoDST] Sorin Giant Tree plot turned into Woods at ' .. tostring(iX) .. ',' .. tostring(iY))
    end
end

local function OnWonderCompleted(iX, iY, iBuildingIndex)
    if iSorin >= 0 and iBuildingIndex == iSorin then
        EnsureForest(iX, iY)
    end
end

local function EnsureAllExisting()
    if iSorin < 0 or iForest < 0 or Map.GetPlotCount == nil or Map.GetPlotByIndex == nil then
        return
    end
    for i = 0, Map.GetPlotCount() - 1 do
        local pPlot = Map.GetPlotByIndex(i)
        if pPlot ~= nil and pPlot.GetWonderType ~= nil and pPlot:GetWonderType() == iSorin then
            EnsureForest(pPlot:GetX(), pPlot:GetY())
        end
    end
end

local function Initialize()
    local tWonder = GameInfo.Buildings ~= nil and GameInfo.Buildings[WONDER_TYPE] or nil
    local tForest = GameInfo.Features ~= nil and GameInfo.Features['FEATURE_FOREST'] or nil
    iSorin = tWonder ~= nil and tWonder.Index or -1
    iForest = tForest ~= nil and tForest.Index or -1
    if iSorin < 0 or iForest < 0 then
        return
    end
    Events.WonderCompleted.Add(OnWonderCompleted)
    Events.LoadScreenClose.Add(EnsureAllExisting)
    EnsureAllExisting()
end

Initialize()
