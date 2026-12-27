-- P7 (#79): the end of her lifespan, the two relics and the recall. State: GameCore_Tuner. Run through drive/common.sh: gp heroes_p7_relic.lua <CMD>
-- CMD: sites (turn, era and antiquity sites, default) | museum (Natural History, a theater with an archaeological museum in the capital and an
--      archaeologist there). The great works and the excavation are on the UI side, heroes_p7_ui.lua.
-- Flow: heroes_p3_gp.lua lifespan 2, pass turns, then sites and ui works; museum, ui dig, ui works; next era, recall with faith in the origin city.
local cmd = CMD or 'sites'
CMD = nil
local function say(text) print('TSODTL_PROBE heroes p7 ' .. text) end
local pid = Game.GetLocalPlayer()
local player = Players[pid]
local CMDS = {}
function CMDS.sites()
    local site = GameInfo.Resources['RESOURCE_ANTIQUITY_SITE'].Index
    local list = {}
    for i = 0, Map.GetPlotCount() - 1 do
        local plot = Map.GetPlotByIndex(i)
        if plot:GetResourceType() == site then list[#list + 1] = plot:GetX() .. ',' .. plot:GetY() end
    end
    say('turn=' .. Game.GetCurrentGameTurn() .. ' era=' .. Game.GetEras():GetCurrentEra() .. ' sites=' .. #list .. ' [' .. table.concat(list, ' ') .. ']')
end
function CMDS.museum()
    player:GetCulture():SetCivic(GameInfo.Civics['CIVIC_NATURAL_HISTORY'].Index, true)
    local city = player:GetCities():GetCapitalCity()
    local district = GameInfo.Districts['DISTRICT_THEATER']
    local plots = {}
    for i = 0, Map.GetPlotCount() - 1 do
        local plot = Map.GetPlotByIndex(i)
        if plot:GetOwner() == pid and Map.GetPlotDistance(plot:GetX(), plot:GetY(), city:GetX(), city:GetY()) == 1
            and not plot:IsWater() and not plot:IsMountain() and plot:GetDistrictType() == -1 then
            plots[#plots + 1] = plot
        end
    end
    city:GetBuildQueue():CreateIncompleteDistrict(district.Index, plots[1]:GetIndex(), 100)
    for _, name in ipairs({ 'BUILDING_AMPHITHEATER', 'BUILDING_MUSEUM_ARTIFACT' }) do
        city:GetBuildQueue():CreateIncompleteBuilding(GameInfo.Buildings[name].Index, plots[1]:GetIndex(), 100)
    end
    local unit = UnitManager.InitUnit(pid, 'UNIT_ARCHAEOLOGIST', city:GetX(), city:GetY())
    say('museum=' .. tostring(city:GetBuildings():HasBuilding(GameInfo.Buildings['BUILDING_MUSEUM_ARTIFACT'].Index))
        .. ' archaeologist=' .. tostring(unit and unit:GetID()))
end
local handler = CMDS[cmd]
if handler == nil then return say('unknown cmd=' .. cmd) end
local ok, err = pcall(handler)
if not ok then say('cmd=' .. cmd .. ' error=' .. tostring(err)) end
