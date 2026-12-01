local tree = GameInfo.Buildings["BUILDING_SORIN_GREAT_TREE"]
local grove = GameInfo.Buildings["BUILDING_GROVE"]
local woods = GameInfo.Features["FEATURE_FOREST"].Index
local food = GameInfo.Yields["YIELD_FOOD"].Index

local function Log(message, ...)
    print("[SORIN QA] " .. string.format(message, ...))
end

local function InspectCity(playerID, city)
    local buildings = city:GetBuildings()
    local growth = city:GetGrowth()
    local x, y = city:GetX(), city:GetY()
    local forestCount = 0
    local visited = {}
    local name = city:GetName()
    local hasTree = buildings:HasBuilding(tree.Index)
    local hasGrove = grove ~= nil and buildings:HasBuilding(grove.Index)
    for dy = -5, 5 do
        for dx = -5, 5 do
            local plot = Map.GetPlotXYWithRangeCheck(x, y, dx, dy, 5)
            if plot and not visited[plot:GetIndex()] and plot:GetOwner() == playerID then
                visited[plot:GetIndex()] = true
                local ownerCity = Cities.GetPlotPurchaseCity(plot)
                if ownerCity and ownerCity:GetID() == city:GetID() and not plot:IsWater() then
                    local isWoods = plot:GetFeatureType() == woods
                    local distance = Map.GetPlotDistance(x, y, plot:GetX(), plot:GetY())
                    if isWoods and distance >= 1 and distance <= 3 then
                        forestCount = forestCount + 1
                    end
                    Log("%s plot=%d,%d distance=%d woods=%s appeal=%d food=%d improvement=%d",
                        name, plot:GetX(), plot:GetY(), distance, tostring(isWoods),
                        plot:GetAppeal(), plot:GetYield(food), plot:GetImprovementType())
                end
            end
        end
    end
    Log("turn=%d city=%s woodsWithinThree=%d housing=%s improvementHousing=%s tree=%s grove=%s",
        Game.GetCurrentGameTurn(), name, forestCount, tostring(growth:GetHousing()),
        tostring(growth:GetHousingFromImprovements()), tostring(hasTree), tostring(hasGrove))
end

local function InspectUnits(player)
    for _, city in player:GetCities():Members() do
        local buildings = city:GetBuildings()
        if buildings:HasBuilding(tree.Index) then
            local plot = Map.GetPlotByIndex(buildings:GetBuildingLocation(tree.Index))
            if not plot then return end
            for _, unit in player:GetUnits():Members() do
                local distance = Map.GetPlotDistance(plot:GetX(), plot:GetY(), unit:GetX(), unit:GetY())
                if distance <= 4 then
                    Log("turn=%d unit=%d distance=%d damage=%d", Game.GetCurrentGameTurn(),
                        unit:GetID(), distance, unit:GetDamage())
                end
            end
            return
        end
    end
end

-- Logging is opt-in. Rename a test city to "Sorin QA" or "Sorin QA 2".
local function Snapshot(playerID)
    local player = Players[playerID]
    if not player or not player:IsHuman() then return end
    local requested = false
    for _, city in player:GetCities():Members() do
        if string.sub(city:GetName(), 1, #"Sorin QA") == "Sorin QA" then
            InspectCity(playerID, city)
            requested = true
        end
    end
    if requested then InspectUnits(player) end
end

GameEvents.PlayerTurnStartComplete.Add(Snapshot)
Events.CityNameChanged.Add(Snapshot)
