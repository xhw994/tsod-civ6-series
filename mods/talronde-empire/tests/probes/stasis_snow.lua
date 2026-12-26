-- Life Suspension snow yields (#71): +1 production and +2 gold on snow and tundra tiles next to a district and on district tiles, once per tile.
-- One file for both states: GameCore_Tuner stages, InGame reads and judges. Status: run in game on 2026-12-26.
-- Precondition: the shipped mod, a Talronde civilization led by Andar or Heragor (Enya adds +1 production on snow) that has its capital.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run <state> mods/talronde-empire/tests/probes/stasis_snow.lua --timeout 60
--   1. state GameCore_Tuner: a new city on a painted snow tile, Neighborhoods beside it on snow, tundra hills and grass, three empty snow tiles.
--   2. save and load that save: yields of terrain changed in a running match refresh on load.
--   3. state InGame: the readings.
-- Output: TSODTL_PROBE stasis part=stage|tile|city|verdict ...; err=<reason> on a failed precondition.
--   tile     one row per staged tile: the plot yields, the district yields when it holds a district, ok against the want columns of ROLES
--   city     the city's production and gold against City Center plot + worked plots without a district + all district yields
--   verdict  ok=true when every tile and the city totals agree; fails= names the rest, unowned= the tiles the city could not be given (not judged)

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE stasis"
local KEY = "TSODTL_STASIS"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function emit(part, ...)
    local parts, a, n = { "part=" .. part }, { ... }, select("#", ...)
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end

-- path: directions walked from the City Center; want: plot production, plot gold, district production, district gold (false = not judged)
local ROLES = {
    { name = "center", path = {}, terrain = "TERRAIN_SNOW", want = { false, 0, 1, 2 } },
    { name = "district_snow", path = { 0 }, terrain = "TERRAIN_SNOW", district = true, want = { false, 0, 1, 2 } },
    { name = "district_tundra_hills", path = { 4 }, terrain = "TERRAIN_TUNDRA_HILLS", district = true, want = { false, 0, 1, 2 } },
    { name = "district_grass_control", path = { 3 }, terrain = "TERRAIN_GRASS", district = true, want = { false, 0, 0, 0 } },
    { name = "empty_beside_center_and_district", path = { 1 }, terrain = "TERRAIN_SNOW", want = { 1, 2 } },
    { name = "empty_beside_district_only", path = { 0, 0 }, terrain = "TERRAIN_SNOW", want = { 1, 2 } },
    { name = "empty_beside_no_district_control", path = { 2, 2, 2 }, terrain = "TERRAIN_SNOW", want = { 0, 0 } },
}
local function walk(center, path)
    local plot = center
    for _, direction in ipairs(path) do
        if plot ~= nil then plot = Map.GetAdjacentPlot(plot:GetX(), plot:GetY(), direction) end
    end
    return plot
end

local function talronde()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        if PlayerConfigurations[player:GetID()]:GetCivilizationTypeName() == "CIVILIZATION_TSOD_TALRONDE" then return player end
    end
end

local function stage()
    local player = talronde()
    if player == nil then return emit("stage", "err", "no_talronde_player") end
    local pid, leader = player:GetID(), PlayerConfigurations[player:GetID()]:GetLeaderTypeName()
    if leader == "LEADER_TSOD_TALRONDE_ENYA" then return emit("stage", "err", "leader_is_enya") end
    if prop(KEY) ~= nil then return emit("stage", "err", "already_staged") end
    local cities = player:GetCities()
    if cities:GetCapitalCity() == nil then return emit("stage", "err", "found_the_capital_first") end

    local others = {}
    for _, p in ipairs(PlayerManager.GetAlive()) do
        for _, c in p:GetCities():Members() do others[#others + 1] = c end
    end
    local function free(plot)
        return plot ~= nil and not plot:IsWater() and not plot:IsMountain() and not plot:IsImpassable() and not plot:IsNaturalWonder()
            and plot:GetOwner() == -1 and plot:GetImprovementType() == -1
    end
    local function fits(plot)
        for _, role in ipairs(ROLES) do
            if not free(walk(plot, role.path)) then return false end
        end
        for _, c in ipairs(others) do
            if Map.GetPlotDistance(plot:GetX(), plot:GetY(), c:GetX(), c:GetY()) < 8 then return false end
        end
        return cities:IsValidFoundLocation(plot:GetX(), plot:GetY())
    end
    local center
    for i = 0, Map.GetPlotCount() - 1 do
        local plot = Map.GetPlotByIndex(i)
        if fits(plot) then center = plot break end
    end
    if center == nil then return emit("stage", "err", "no_free_site") end

    local plots = {}
    for k, role in ipairs(ROLES) do
        plots[k] = walk(center, role.path)
        TerrainBuilder.SetTerrainType(plots[k], GameInfo.Terrains[role.terrain].Index)
        TerrainBuilder.SetFeatureType(plots[k], -1)
        ResourceBuilder.SetResourceType(plots[k], -1)
    end
    local city = cities:Create(center:GetX(), center:GetY())
    if city == nil then return emit("stage", "err", "city_not_created") end
    local neighborhood = GameInfo.Districts["DISTRICT_NEIGHBORHOOD"]
    player:GetCulture():SetCivic(GameInfo.Civics["CIVIC_URBANIZATION"].Index, true)
    local indices = { pid, city:GetID() }
    for k, role in ipairs(ROLES) do
        local plot = plots[k]
        if plot:GetOwner() ~= pid then
            pcall(function() WorldBuilder.CityManager():SetPlotOwner(plot:GetX(), plot:GetY(), pid, city:GetID()) end)
        end
        if role.district then city:GetBuildQueue():CreateIncompleteDistrict(neighborhood.Index, plot:GetIndex(), 100) end
        indices[#indices + 1] = plot:GetIndex()
        emit("stage", "role", role.name, "x", plot:GetX(), "y", plot:GetY(), "owned", plot:GetOwner() == pid, "district", plot:GetDistrictType())
    end
    Game:SetProperty(KEY, table.concat(indices, ","))
    emit("stage", "player", pid, "leader", leader, "city", city:GetID(), "next", "save_load_then_run_in_InGame")
end

local function read()
    local raw = prop(KEY)
    if raw == nil then return emit("verdict", "err", "not_staged_run_in_GameCore_Tuner_first") end
    local values = {}
    for v in tostring(raw):gmatch("%d+") do values[#values + 1] = tonumber(v) end
    local pid, cityID = values[1], values[2]
    local city = Players[pid]:GetCities():FindID(cityID)
    if city == nil then return emit("verdict", "err", "staged_city_is_gone") end
    local PRODUCTION, GOLD = YieldTypes.PRODUCTION, YieldTypes.GOLD

    local fails, unowned, districtProduction, districtGold = {}, {}, 0, 0
    local centerPlot
    for k, role in ipairs(ROLES) do
        local plot = Map.GetPlotByIndex(values[k + 2])
        if k == 1 then centerPlot = plot end
        local row = GameInfo.Terrains[plot:GetTerrainType()]
        local district = plot:GetDistrictID() ~= -1 and Players[pid]:GetDistricts():FindID(plot:GetDistrictID()) or nil
        local got = { plot:GetYield(PRODUCTION), plot:GetYield(GOLD), district and district:GetYield(PRODUCTION), district and district:GetYield(GOLD) }
        local ok = row.TerrainType == role.terrain and (district ~= nil) == (role.district == true or k == 1)
        for n = 1, 4 do
            if role.want[n] then ok = ok and got[n] == role.want[n] end
        end
        if plot:GetOwner() ~= pid then unowned[#unowned + 1] = role.name elseif not ok then fails[#fails + 1] = role.name end
        emit("tile", "role", role.name, "terrain", row.TerrainType, "owned", plot:GetOwner() == pid, "district", plot:GetDistrictType(),
            "plotProduction", got[1], "plotGold", got[2], "districtProduction", got[3], "districtGold", got[4], "ok", ok)
    end

    -- every district of the city, then the plots a citizen works without a district
    for _, d in city:GetDistricts():Members() do
        districtProduction, districtGold = districtProduction + d:GetYield(PRODUCTION), districtGold + d:GetYield(GOLD)
    end
    local workedProduction, workedGold = 0, 0
    for _, index in ipairs(Map.GetCityPlots():GetPurchasedPlots(city)) do
        local plot = Map.GetPlotByIndex(index)
        if plot:GetDistrictType() == -1 and plot:GetWorkerCount() > 0 then
            workedProduction, workedGold = workedProduction + plot:GetYield(PRODUCTION), workedGold + plot:GetYield(GOLD)
        end
    end
    local sumProduction = centerPlot:GetYield(PRODUCTION) + workedProduction + districtProduction
    local sumGold = centerPlot:GetYield(GOLD) + workedGold + districtGold
    -- the city totals carry the amenity percentage, read from the gold tooltip
    local factor = 1 + (tonumber(city:GetYieldToolTip(GOLD):match("(%-?%d+)%%")) or 0) / 100
    local cityOk = math.abs(city:GetYield(PRODUCTION) - sumProduction * factor) < 0.02 and math.abs(city:GetYield(GOLD) - sumGold * factor) < 0.02
    if not cityOk then fails[#fails + 1] = "city_totals" end
    emit("city", "production", city:GetYield(PRODUCTION), "gold", city:GetYield(GOLD), "districtProduction", districtProduction, "districtGold", districtGold,
        "workedProduction", workedProduction, "workedGold", workedGold, "sumProduction", sumProduction, "sumGold", sumGold, "ok", cityOk,
        "goldTooltip", city:GetYieldToolTip(GOLD), "productionTooltip", city:GetYieldToolTip(PRODUCTION))
    emit("verdict", "ok", #fails == 0, "fails", #fails == 0 and "none" or table.concat(fails, ","), "unowned", #unowned == 0 and "none" or table.concat(unowned, ","))
end

if UI == nil then stage() else read() end
