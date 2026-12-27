-- P7 (#79), UI side: the great works of the local cities, and the excavation order. State: InGame. Run through drive/common.sh: ui heroes_p7_ui.lua <CMD>
-- CMD: works (default) | dig (the archaeologist walks to the nearest antiquity site, and excavates once on it: repeat after the turn passes)
-- Judge: after the death the Monument holds GREATWORK_HERO_EPIC_...; GREATWORK_HERO_SYMBOL_... follows the dig and OK on the artifact popup (RUN.txt).
local cmd = CMD or 'works'
CMD = nil
local pid = Game.GetLocalPlayer()
local player = Players[pid]
local function say(text) print('TSODTL_PROBE heroes p7ui ' .. text) end

if cmd == 'works' then
    for _, city in player:GetCities():Members() do
        local buildings = city:GetBuildings()
        for row in GameInfo.Buildings() do
            if buildings:HasBuilding(row.Index) then
                for slot = 0, buildings:GetNumGreatWorkSlots(row.Index) - 1 do
                    local work = buildings:GetGreatWorkInSlot(row.Index, slot)
                    if work >= 0 then
                        say('city=' .. city:GetID() .. ' building=' .. row.BuildingType .. ' slot=' .. slot .. ' work='
                            .. GameInfo.GreatWorks[buildings:GetGreatWorkTypeFromIndex(work)].GreatWorkType)
                    end
                end
            end
        end
    end
    return say('works listed faith=' .. tostring(player:GetReligion():GetFaithBalance()))
end

local site = GameInfo.Resources['RESOURCE_ANTIQUITY_SITE'].Index
local unit
for _, u in player:GetUnits():Members() do
    if GameInfo.Units[u:GetType()].UnitType == 'UNIT_ARCHAEOLOGIST' then unit = u end
end
if unit == nil then return say('no archaeologist (heroes_p7_relic.lua museum)') end
local best, distance
for i = 0, Map.GetPlotCount() - 1 do
    local plot = Map.GetPlotByIndex(i)
    if plot:GetResourceType() == site then
        local d = Map.GetPlotDistance(plot:GetX(), plot:GetY(), unit:GetX(), unit:GetY())
        if best == nil or d < distance then best, distance = plot, d end
    end
end
if best == nil then return say('no antiquity site') end
if distance > 0 then
    UnitManager.RequestOperation(unit, UnitOperationTypes.MOVE_TO, { [UnitOperationTypes.PARAM_X] = best:GetX(), [UnitOperationTypes.PARAM_Y] = best:GetY() })
    return say('walking to=' .. best:GetX() .. ',' .. best:GetY() .. ' distance=' .. distance)
end
local excavate = GameInfo.UnitOperations['UNITOPERATION_EXCAVATE'].Hash
local can = UnitManager.CanStartOperation(unit, excavate, nil, true)
if can then UnitManager.RequestOperation(unit, excavate) end
say('excavate canStart=' .. tostring(can))
