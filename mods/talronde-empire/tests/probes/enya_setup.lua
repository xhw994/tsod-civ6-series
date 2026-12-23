-- Enya setup and switches (#77, impl-plan 4.3 WP7 probe). State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: a game with the main mod and tests/enya_harness enabled, slot 0 = LEADER_TSOD_TALRONDE_ENYA, at least three other major players with a capital
--   (drive/start_game.sh founds them). The command is the Game property TSODTL_ENYA_CMD, its arguments TSODTL_ENYA_A1 and TSODTL_ENYA_A2 (drive/common.sh: step).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/enya_setup.lua --timeout 60
-- Commands (rows: TSODTL_PROBE enya part=<command> ...):
--   world                the players (leader, capital, cities), Enya's id (property TSODTL_ENYA_P), the foreign majors (TSODTL_ENYA_F), everybody has met everybody
--   base                 attach PROBE_BASE_TOURISM (+40 tourism per City Center) to every major, once: the same measurable base for all players
--   pct   A1=player      attach PROBE_PCT_25 (+25% of the owner's own tourism, no condition) to that player, once
--   gate  A1=player A2=0|1  attach PROBE_GATE_PCT (+25% while the City Center of the owner has the plot property ..._PROBE_GATE) once, then write the property 0 or 1 on the capital
--   bits  A1=value       write the binary digits of A1 into TSOD_TALRONDE_ENYA_BRANCH_0..4 of Enya's capital plot (what Enya.lua writes; overwritten at Enya's next turn start)
--   sanct A1=city A2=value  write the binary digits of A2 into TSOD_TALRONDE_ENYA_SANCT_0..6 of that Enya city's plot (same note)
--   nations A1=n         set the player property TSOD_TALRONDE_BRANCH_NATIONS of Enya to n (the count Mithril.lua keeps; Enya.lua turns it into the percent)
--   amenity A1=city      attach PROBE_AMENITY_10 to that Enya city (once per city)
--   cold_flag A1=city A2=0|1  write TSOD_TALRONDE_ENYA_COLD on that city's plot (Enya.lua rewrites it each turn start from the terrain)
--   tech  A1=player      give that player TECH_INDUSTRIALIZATION (the unlock tech of the ceremony), so enya_projects.lua can show the ceremony is still not offered to Enya
--   cold_city            found an Enya city on a natural snow or tundra plot (else on a free plot turned into tundra with TerrainBuilder), property TSODTL_ENYA_COLDCITY
--   samples              turn four free plots of the Enya capital and four of the first foreign capital into snow, snow hills, tundra, tundra hills, property TSODTL_ENYA_SAMPLES
-- Output: TSODTL_PROBE enya part=world|player|base|pct|gate|bits|sanct|nations|amenity|cold_flag|tech|cold_city|samples|sample ... ; err=<reason> on a failed precondition.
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
local function call(obj, name, ...)
    if obj == nil then return "noobj" end
    local f = obj[name]
    if type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR" end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local ID = "enya"
local ENYA_LEADER = "LEADER_TSOD_TALRONDE_ENYA"
local SANCT, BRANCH, COLD, GATE = "TSOD_TALRONDE_ENYA_SANCT_", "TSOD_TALRONDE_ENYA_BRANCH_", "TSOD_TALRONDE_ENYA_COLD", "TSOD_TALRONDE_ENYA_PROBE_GATE"
local SANCT_DIGITS, BRANCH_DIGITS = 7, 5
local cmd, a1, a2 = prop("TSODTL_ENYA_CMD") or "world", prop("TSODTL_ENYA_A1"), prop("TSODTL_ENYA_A2")

local function majors()
    local out = {}
    for i = 0, 61 do
        local p = Players[i]
        if p ~= nil and p:IsAlive() and p:IsMajor() then out[#out + 1] = i end
    end
    return out
end
local function leaderOf(i)
    local ok, v = pcall(function() return PlayerConfigurations[i]:GetLeaderTypeName() end)
    return ok and v or "unknown"
end
local function enyaId()
    local stored = prop("TSODTL_ENYA_P")
    if stored ~= nil then return stored end
    for _, i in ipairs(majors()) do if leaderOf(i) == ENYA_LEADER then return i end end
end
local function foreignIds(e)
    local out = {}
    for _, i in ipairs(majors()) do if i ~= e then out[#out + 1] = i end end
    return out
end
local function ownedPlots(city)
    local list = {}
    local ok, plots = pcall(function() return Map.GetCityPlots():GetPurchasedPlots(city) end)
    if not ok or type(plots) ~= "table" then ok, plots = pcall(function() return city:GetOwnedPlots() end) end
    for _, v in ipairs(ok and type(plots) == "table" and plots or {}) do
        local plot = type(v) == "number" and Map.GetPlotByIndex(v) or v
        if plot ~= nil then list[#list + 1] = plot end
    end
    return list
end
local function writeDigits(plot, prefix, count, value)
    local v = math.floor(value)
    for k = 0, count - 1 do
        plot:SetProperty(prefix .. k, v % 2)
        v = math.floor(v / 2)
    end
end
local function readDigits(plot, prefix, count)
    local v = 0
    for k = 0, count - 1 do
        if (call(plot, "GetProperty", prefix .. k) or 0) == 1 then v = v + 2 ^ k end
    end
    return v
end
local function cityPlot(player, cityId)
    local city = player:GetCities():FindID(cityId)
    if city == nil then return nil, nil end
    return Map.GetPlot(city:GetX(), city:GetY()), city
end
local function attachOnce(guard, fn)
    if prop(guard) ~= nil then return "already" end
    local ok, err = pcall(fn)
    if ok then setProp(guard, 1) end
    return ok and "ok" or ("ERR_" .. tostring(err):sub(1, 50))
end

local E = enyaId()
if E == nil then emit(ID, "part", cmd, "err", "no_enya_leader") return end
local ep = Players[E]

if cmd == "world" then
    setProp("TSODTL_ENYA_P", E)
    local f = foreignIds(E)
    setProp("TSODTL_ENYA_F", table.concat(f, ","))
    local all = majors()
    for _, a in ipairs(all) do
        for _, b in ipairs(all) do
            if a ~= b then pcall(function() Players[a]:GetDiplomacy():SetHasMet(b) end) end
        end
    end
    emit(ID, "part", "world", "enya", E, "foreign", #f, "turn", Game.GetCurrentGameTurn())
    for _, i in ipairs(all) do
        local p = Players[i]
        local cap = p:GetCities():GetCapitalCity()
        emit(ID, "part", "player", "id", i, "leader", leaderOf(i), "cities", p:GetCities():GetCount(), "capCity", cap and cap:GetID(),
            "capX", cap and cap:GetX(), "capY", cap and cap:GetY(), "capPlot", cap and Map.GetPlot(cap:GetX(), cap:GetY()):GetIndex(),
            "met", call(Players[E]:GetDiplomacy(), "HasMet", i), "war", call(Players[E]:GetDiplomacy(), "IsAtWarWith", i))
    end
    local cap = ep:GetCities():GetCapitalCity()
    if cap ~= nil then setProp("TSODTL_ENYA_CAP", cap:GetID()) end
elseif cmd == "base" then
    for _, i in ipairs(majors()) do
        emit(ID, "part", "base", "player", i, "attach", attachOnce("TSODTL_ENYA_BASE_" .. i, function() Players[i]:AttachModifierByID("TSOD_TALRONDE_ENYA_PROBE_BASE_TOURISM") end))
    end
elseif cmd == "pct" then
    local target = a1 or E
    emit(ID, "part", "pct", "player", target, "attach", attachOnce("TSODTL_ENYA_PCT_" .. target, function() Players[target]:AttachModifierByID("TSOD_TALRONDE_ENYA_PROBE_PCT_25") end))
elseif cmd == "gate" then
    local target = a1 or foreignIds(E)[1]
    local value = a2 or 1
    local result = attachOnce("TSODTL_ENYA_GATE_" .. target, function() Players[target]:AttachModifierByID("TSOD_TALRONDE_ENYA_PROBE_GATE_PCT") end)
    local cap = Players[target]:GetCities():GetCapitalCity()
    if cap == nil then emit(ID, "part", "gate", "err", "no_capital", "player", target) return end
    local plot = Map.GetPlot(cap:GetX(), cap:GetY())
    local ok = pcall(function() plot:SetProperty(GATE, value) end)
    emit(ID, "part", "gate", "player", target, "attach", result, "write", ok, "value", call(plot, "GetProperty", GATE), "plot", plot:GetIndex())
elseif cmd == "bits" then
    local cap = ep:GetCities():GetCapitalCity()
    if cap == nil then emit(ID, "part", "bits", "err", "no_capital") return end
    local plot = Map.GetPlot(cap:GetX(), cap:GetY())
    writeDigits(plot, BRANCH, BRANCH_DIGITS, a1 or 0)
    emit(ID, "part", "bits", "wanted", a1 or 0, "read", readDigits(plot, BRANCH, BRANCH_DIGITS), "plot", plot:GetIndex(), "turn", Game.GetCurrentGameTurn())
elseif cmd == "sanct" then
    local plot, city = cityPlot(ep, a1 or -1)
    if plot == nil then emit(ID, "part", "sanct", "err", "no_city", "city", a1) return end
    writeDigits(plot, SANCT, SANCT_DIGITS, a2 or 0)
    emit(ID, "part", "sanct", "city", a1, "wanted", a2 or 0, "read", readDigits(plot, SANCT, SANCT_DIGITS), "plot", plot:GetIndex(), "turn", Game.GetCurrentGameTurn())
elseif cmd == "nations" then
    local ok = pcall(function() ep:SetProperty("TSOD_TALRONDE_BRANCH_NATIONS", a1 or 0) end)
    emit(ID, "part", "nations", "write", ok, "value", call(ep, "GetProperty", "TSOD_TALRONDE_BRANCH_NATIONS"), "pctNow", call(ep, "GetProperty", "TSOD_TALRONDE_ENYA_BRANCH_PCT"))
elseif cmd == "amenity" then
    local plot, city = cityPlot(ep, a1 or -1)
    if city == nil then emit(ID, "part", "amenity", "err", "no_city", "city", a1) return end
    local before = call(city:GetGrowth(), "GetAmenities")
    local result = attachOnce("TSODTL_ENYA_AMEN_" .. a1, function() city:AttachModifierByID("TSOD_TALRONDE_ENYA_PROBE_AMENITY_10") end)
    emit(ID, "part", "amenity", "city", a1, "attach", result, "pop", call(city, "GetPopulation"), "amenitiesBefore", before, "amenitiesAfter", call(city:GetGrowth(), "GetAmenities"))
elseif cmd == "cold_flag" then
    local plot = cityPlot(ep, a1 or -1)
    if plot == nil then emit(ID, "part", "cold_flag", "err", "no_city", "city", a1) return end
    local ok = pcall(function() plot:SetProperty(COLD, a2 or 1) end)
    emit(ID, "part", "cold_flag", "city", a1, "write", ok, "value", call(plot, "GetProperty", COLD), "turn", Game.GetCurrentGameTurn())
elseif cmd == "tech" then
    local target = a1 or E
    local row = GameInfo.Technologies["TECH_INDUSTRIALIZATION"]
    local techs = Players[target]:GetTechs()
    local before = call(techs, "HasTech", row.Index)
    local ok, err = pcall(function() techs:SetTech(row.Index, true) end)
    emit(ID, "part", "tech", "player", target, "before", before, "call", ok and "ok" or tostring(err):sub(1, 50), "after", call(techs, "HasTech", row.Index))
elseif cmd == "cold_city" then
    local cities = ep:GetCities()
    local cold = {}
    for _, name in ipairs({ "TERRAIN_SNOW", "TERRAIN_TUNDRA", "TERRAIN_SNOW_HILLS", "TERRAIN_TUNDRA_HILLS" }) do
        local row = GameInfo.Terrains[name]
        if row ~= nil then cold[row.Index] = name end
    end
    local best
    for i = 0, Map.GetPlotCount() - 1 do
        local p = Map.GetPlotByIndex(i)
        if cold[p:GetTerrainType()] ~= nil and p:GetOwner() == -1 and p:GetFeatureType() == -1 and p:GetResourceType() == -1
            and not p:IsWater() and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then best = p break end
    end
    local natural = best ~= nil
    local note = "none"
    if best == nil then
        local cap = cities:GetCapitalCity()
        local tundra = GameInfo.Terrains["TERRAIN_TUNDRA"]
        for r = 4, 8 do
            for _, p in ipairs(Map.GetNeighborPlots(cap:GetX(), cap:GetY(), r)) do
                if best == nil and p:GetOwner() == -1 and not p:IsWater() and not p:IsMountain() and p:GetFeatureType() == -1 and p:GetResourceType() == -1
                    and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then best = p end
            end
        end
        if best ~= nil then
            local ok, err = pcall(function() TerrainBuilder.SetTerrainType(best, tundra.Index) end)
            note = ok and "terrain_set" or ("ERR_" .. tostring(err):sub(1, 50))
        end
    end
    if best == nil then emit(ID, "part", "cold_city", "err", "no_free_plot") return end
    local city = cities:Create(best:GetX(), best:GetY())
    if city == nil then emit(ID, "part", "cold_city", "err", "create_failed", "x", best:GetX(), "y", best:GetY()) return end
    setProp("TSODTL_ENYA_COLDCITY", city:GetID())
    local row = GameInfo.Terrains[Map.GetPlot(city:GetX(), city:GetY()):GetTerrainType()]
    emit(ID, "part", "cold_city", "city", city:GetID(), "x", city:GetX(), "y", city:GetY(), "terrain", row and row.TerrainType, "natural", natural, "note", note,
        "plot", Map.GetPlot(city:GetX(), city:GetY()):GetIndex())
elseif cmd == "samples" then
    local order = { "TERRAIN_SNOW", "TERRAIN_SNOW_HILLS", "TERRAIN_TUNDRA", "TERRAIN_TUNDRA_HILLS" }
    local owners = { E, foreignIds(E)[1] }
    local saved = {}
    for _, owner in ipairs(owners) do
        local cap = Players[owner]:GetCities():GetCapitalCity()
        local free = {}
        if cap ~= nil then
            for _, p in ipairs(ownedPlots(cap)) do
                if not p:IsCity() and not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and p:GetFeatureType() == -1 and p:GetResourceType() == -1
                    and p:GetImprovementType() == -1 and p:GetDistrictType() == -1 and p:GetOwner() == owner and #free < #order then free[#free + 1] = p end
            end
        end
        for k, p in ipairs(free) do
            local row = GameInfo.Terrains[order[k]]
            local ok, err = pcall(function() TerrainBuilder.SetTerrainType(p, row.Index) end)
            local now = GameInfo.Terrains[p:GetTerrainType()]
            emit(ID, "part", "sample", "owner", owner, "plot", p:GetIndex(), "wanted", order[k], "set", ok and "ok" or ("ERR_" .. tostring(err):sub(1, 40)), "terrain", now and now.TerrainType)
            saved[#saved + 1] = owner .. ":" .. p:GetIndex()
        end
        if #free < #order then emit(ID, "part", "samples", "owner", owner, "err", "only_" .. #free .. "_free_plots") end
    end
    setProp("TSODTL_ENYA_SAMPLES", table.concat(saved, ","))
    emit(ID, "part", "samples", "count", #saved)
else
    emit(ID, "part", cmd, "err", "unknown_command")
end
