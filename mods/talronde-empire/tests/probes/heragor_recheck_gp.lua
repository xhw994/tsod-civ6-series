-- Heragor recheck, Gameplay side (#76): stages the launch for the duplicate-queue and the no-plot checks and reads what the shipped script leaves behind. State: GameCore_Tuner.
-- Status: probe, not yet run in game.
-- Precondition: a running game with the shipped mod, seat 0 = LEADER_TSOD_TALRONDE_HERAGOR, capitals founded.
-- Run: drive/common.sh probe (tests/enya_harness/drive/recheck_drive.sh puts "local RT = { cmd=.. }" in front of the file).
-- Commands:
--   world   the alive majors with their leaders
--   flat    one owned land plot next to the capital becomes flat plains without feature and resource, so a Spaceport has a legal plot
--   hills   every land plot within 4 of the capital becomes plains hills, so no plot of the capital takes a Spaceport
--   rite    TSOD_TALRONDE_RITE_STATE 2 and 5 sacrificed eggs, as a finished ceremony leaves them; the shipped script launches at the next turn start
--   city    a second city on free land at least 5 from every city, and one flat plot beside it
--   read    the launch properties of player 0 and the cities that hold a Spaceport
-- Output: TSODTL_PROBE hrk part=.. k=v ...; every command ends with "part=done cmd=.. ok=.. why=..".
local P = RT or {}
local TAG = "TSODTL_PROBE hrk"
local function emit(part, ...)
    local parts, a = { "part=" .. part }, { ... }
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = a[i] .. "=" .. (tostring(a[i + 1]):gsub("[ \t\r\n]", "_")) end
    print(TAG .. " " .. table.concat(parts, " "))
end
local function done(ok, why) emit("done", "cmd", P.cmd, "ok", ok, "why", why or "none") end

local PID = 0
local player = Players[PID]
local capital = player:GetCities():GetCapitalCity()
if capital == nil then done(false, "no_capital") return end

local function land(plot)
    return plot ~= nil and not plot:IsWater() and not plot:IsMountain() and not plot:IsCity() and not plot:IsNaturalWonder()
end
local function setTerrain(plot, terrain)
    TerrainBuilder.SetTerrainType(plot, GameInfo.Terrains[terrain].Index)
end
local function makeFlat(plot)
    TerrainBuilder.SetFeatureType(plot, -1)
    ResourceBuilder.SetResourceType(plot, -1)
    setTerrain(plot, "TERRAIN_PLAINS")
end
local function flatBeside(city)
    for _, plot in ipairs(Map.GetNeighborPlots(city:GetX(), city:GetY(), 1)) do
        if land(plot) and plot:GetOwner() == PID and plot:GetDistrictType() == -1 then
            makeFlat(plot)
            return plot
        end
    end
end

if P.cmd == "world" then
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        emit("player", "id", p:GetID(), "leader", PlayerConfigurations[p:GetID()]:GetLeaderTypeName())
    end
    done(true)
elseif P.cmd == "flat" then
    local plot = flatBeside(capital)
    if plot == nil then done(false, "no_land_plot_beside_the_capital") return end
    emit("flat", "city", capital:GetID(), "x", plot:GetX(), "y", plot:GetY())
    done(true)
elseif P.cmd == "hills" then
    local n = 0
    for dx = -4, 4 do
        for dy = -4, 4 do
            local plot = Map.GetPlotXYWithRangeCheck(capital:GetX(), capital:GetY(), dx, dy, 4)
            if land(plot) and plot:GetDistrictType() == -1 then
                setTerrain(plot, "TERRAIN_PLAINS_HILLS")
                n = n + 1
            end
        end
    end
    emit("hills", "city", capital:GetID(), "plots", n)
    done(n > 0, n > 0 and "none" or "no_land_plot")
elseif P.cmd == "rite" then
    player:SetProperty("TSOD_TALRONDE_RITE_SACRIFICE", 5)
    player:SetProperty("TSOD_TALRONDE_RITE_STATE", 2)
    emit("rite", "turn", Game.GetCurrentGameTurn())
    done(true)
elseif P.cmd == "city" then
    local spot
    local width, height = Map.GetGridSize()
    for y = 0, height - 1 do
        for x = 0, width - 1 do
            local plot = Map.GetPlot(x, y)
            if spot == nil and land(plot) and not plot:IsImpassable() and plot:GetOwner() == -1 and plot:GetUnitCount() == 0 then
                local far = true
                for _, other in ipairs(PlayerManager.GetAliveMajors()) do
                    for _, city in other:GetCities():Members() do
                        if Map.GetPlotDistance(x, y, city:GetX(), city:GetY()) < 5 then far = false end
                    end
                end
                if far then spot = plot end
            end
        end
    end
    if spot == nil then done(false, "no_land_for_a_second_city") return end
    local city = player:GetCities():Create(spot:GetX(), spot:GetY())
    if city == nil then done(false, "city_not_created") return end
    local plot = flatBeside(city)
    if plot == nil then done(false, "no_land_plot_beside_the_new_city") return end
    emit("city", "id", city:GetID(), "x", city:GetX(), "y", city:GetY(), "plotX", plot:GetX(), "plotY", plot:GetY())
    done(true)
elseif P.cmd == "read" then
    local spaceport = GameInfo.Districts["DISTRICT_SPACEPORT"].Index
    local with = {}
    for _, city in player:GetCities():Members() do
        if city:GetDistricts():HasDistrict(spaceport) then with[#with + 1] = city:GetID() end
    end
    local function prop(key) return player:GetProperty("TSOD_TALRONDE_HERAGOR_" .. key) or 0 end
    emit("launch", "launch", prop("LAUNCH"), "satellite", prop("SATELLITE"), "launchCity", player:GetProperty("TSOD_TALRONDE_HERAGOR_LAUNCH_CITY"),
        "noSite", prop("NO_SITE"), "spaceports", #with > 0 and table.concat(with, ",") or "none", "turn", Game.GetCurrentGameTurn())
    done(true)
else
    done(false, "unknown_command")
end
