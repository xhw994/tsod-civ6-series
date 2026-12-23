-- P1 setup: found a city on the snow tile whose 3-ring neighbourhood has the fewest food tiles. State: GameCore_Tuner.
-- Precondition: a running match with player 0 alive and an unowned land snow plot (a polar or tundra-heavy map).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p1_setup_snow_city.lua --timeout 60
-- Output: TSODTL_PROBE P1 step=setup ... ; stores the city id in the game property TSODTL_CITY_ID for the other probes.
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emitList(id, a, n)
    local parts = {}
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. id .. " " .. table.concat(parts, " "))
end
local function emit(id, ...) emitList(id, { ... }, select("#", ...)) end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local cities = Players[pid]:GetCities()
local snow = GameInfo.Terrains["TERRAIN_SNOW"].Index

local function foodTiles(plot)
    local score, seen = 0, {}
    for r = 1, 3 do
        for _, p in ipairs(Map.GetNeighborPlots(plot:GetX(), plot:GetY(), r)) do
            local i = p:GetIndex()
            if not seen[i] then
                seen[i] = true
                if p:GetYield(YieldTypes.FOOD) > 0 then score = score + 1 end
            end
        end
    end
    return score
end

local best, bestScore
for i = 0, Map.GetPlotCount() - 1 do
    local p = Map.GetPlotByIndex(i)
    if p:GetTerrainType() == snow and p:GetOwner() == -1 and p:GetFeatureType() == -1 and p:GetResourceType() == -1
        and not p:IsWater() and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then
        local score = foodTiles(p)
        if bestScore == nil or score < bestScore then best, bestScore = p, score end
        if score == 0 then break end
    end
end
if best == nil then
    emit("P1", "step", "setup", "err", "no_valid_snow_plot")
    return
end
local city = cities:Create(best:GetX(), best:GetY())
if city == nil then
    emit("P1", "step", "setup", "err", "create_failed", "x", best:GetX(), "y", best:GetY())
    return
end
setProp("TSODTL_PLAYER", pid)
setProp("TSODTL_CITY_ID", city:GetID())
emit("P1", "step", "setup", "player", pid, "city", city:GetID(), "x", city:GetX(), "y", city:GetY(), "pop", city:GetPopulation(),
    "foodTilesIn3Rings", bestScore, "centerFood", best:GetYield(YieldTypes.FOOD), "foodYield", city:GetYield(YieldTypes.FOOD))
