-- X13 / X14 setup (#78, impl-plan 4.3 WP8, 4.4 X13 X14): founds religions, converts cities and places districts. State: GameCore_Tuner.
-- Status: run in game, readings in docs/test-log.md.
-- Precondition: a running game with the main mod and tests/belief_harness enabled, every major player with a capital (x0_found_capitals.lua).
-- One command per call, in Game properties: TSODTL_X13_CMD (default "list"), TSODTL_X13_P (player), TSODTL_X13_CITY (city id, default the capital), TSODTL_X13_A.
--   list      every major's cities (id, position, majority religion) and every religion with its Beliefs as the Gameplay state reads them
--   found     P founds a pantheon if it has none, then the first free religion with the belief A (default the Sacred Festival; A = probe for the control belief)
--   convert   the city follows religion A (a religion index; -1 removes all religion)
--   district  CreateIncompleteDistrict of the district type A (e.g. DISTRICT_ENTERTAINMENT_COMPLEX, DISTRICT_HOLY_SITE) on a free owned plot of the city
--   building  CreateBuilding of the building type A in the city (e.g. BUILDING_SHRINE; a CreateBuilding may not fire BuildingConstructed)
--   newcity   founds a city for P on an unowned land plot; A = the least distance to the capital (default 4)
--   amenity   attaches PROBE_AMENITY_10 to the city (the city turns Ecstatic; the marker is written at its owner's next turn start)
--   finish    CityBuildQueue:FinishProgress in the city (queue the project first with x14_pulse.lua enqueue)
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X13_CMD","found")'  (and P, CITY, A), then
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x13_setup.lua --timeout 60
-- Judge: list/found: part=religion beliefs= names the belief (beliefs=nil means Gameplay has no Beliefs list: the script cannot see the belief at all).
--   convert: the city line of part=city shows majority = A. district / building: part=district|building ok=true and has=true.
-- Output: TSODTL_PROBE x13 part=city|religion|found|convert|district|building|newcity|amenity|finish ... ; err=<reason> on a failed precondition.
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
local BELIEF = "BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL"
local PROBE_BELIEF = "BELIEF_TSOD_TALRONDE_BELIEF_PROBE"

local CMD = prop("TSODTL_X13_CMD") or "list"
local PID = prop("TSODTL_X13_P") or 0
local ARG = prop("TSODTL_X13_A")

local function religions()
    for _, r in ipairs(Game.GetReligion():GetReligions()) do
        local names = "nil"
        if r.Beliefs ~= nil then
            local list = {}
            for _, index in ipairs(r.Beliefs) do list[#list + 1] = (GameInfo.Beliefs[index] or {}).BeliefType or tostring(index) end
            names = table.concat(list, ",")
        end
        emit("x13", "part", "religion", "religion", r.Religion, "founder", r.Founder, "beliefs", names)
    end
end

local function cities()
    for i = 0, 63 do
        local p = Players[i]
        if p ~= nil and p:IsAlive() then
            for _, c in p:GetCities():Members() do
                emit("x13", "part", "city", "player", i, "city", c:GetID(), "x", c:GetX(), "y", c:GetY(), "majority", call(c:GetReligion(), "GetMajorityReligion"))
            end
        end
    end
end

local function city()
    local p = Players[PID]
    local id = prop("TSODTL_X13_CITY")
    if p == nil then return nil end
    if id ~= nil then return p:GetCities():FindID(id) end
    return p:GetCities():GetCapitalCity()
end

local function freeReligion()
    local game = Game.GetReligion()
    for row in GameInfo.Religions() do
        if not row.Pantheon and not game:HasBeenFounded(row.Index) then return row.Index end
    end
end

if CMD == "list" then
    cities()
    religions()
elseif CMD == "found" then
    local belief = GameInfo.Beliefs[ARG == "probe" and PROBE_BELIEF or ARG or BELIEF]
    local religion = freeReligion()
    if belief == nil or religion == nil then emit("x13", "part", "found", "err", belief == nil and "no_belief" or "no_free_religion") return end
    local game, own = Game.GetReligion(), Players[PID]:GetReligion()
    local held = call(own, "GetPantheon")
    if type(held) ~= "number" or held < 0 then
        local pantheon = GameInfo.Beliefs["BELIEF_GOD_OF_THE_OPEN_SKY"] or GameInfo.Beliefs["BELIEF_GODDESS_OF_THE_HARVEST"]
        emit("x13", "part", "found", "step", "pantheon", "ok", pcall(function() game:FoundPantheon(PID, pantheon.Index) end))
    end
    emit("x13", "part", "found", "step", "religion", "ok", pcall(function() game:FoundReligion(PID, religion) end), "religion", religion)
    emit("x13", "part", "found", "step", "belief", "ok", pcall(function() game:AddBelief(PID, belief.Index) end), "belief", belief.BeliefType,
        "created", call(own, "GetReligionTypeCreated"))
    religions()
elseif CMD == "convert" then
    local c = city()
    if c == nil then emit("x13", "part", "convert", "err", "no_city") return end
    local ok = pcall(function() c:GetReligion():SetAllCityToReligion(ARG) end)
    emit("x13", "part", "convert", "player", PID, "city", c:GetID(), "ok", ok, "majority", call(c:GetReligion(), "GetMajorityReligion"))
elseif CMD == "district" then
    local c, row = city(), ARG ~= nil and GameInfo.Districts[ARG] or nil
    if c == nil or row == nil then emit("x13", "part", "district", "err", "no_city_or_type") return end
    for dx = -3, 3 do
        for dy = -3, 3 do
            local plot = Map.GetPlotXYWithRangeCheck(c:GetX(), c:GetY(), dx, dy, 3)
            if plot ~= nil and plot:GetOwner() == PID and plot:GetDistrictType() < 0 and plot:GetResourceType() == -1
                and plot:IsWater() == (ARG == "DISTRICT_WATER_ENTERTAINMENT_COMPLEX") and not plot:IsMountain() and not plot:IsNaturalWonder() then
                local ok = pcall(function() c:GetBuildQueue():CreateIncompleteDistrict(row.Index, plot:GetIndex(), 100) end)
                if ok and c:GetDistricts():HasDistrict(row.Index) then
                    emit("x13", "part", "district", "city", c:GetID(), "type", ARG, "ok", true, "has", true, "x", plot:GetX(), "y", plot:GetY())
                    return
                end
            end
        end
    end
    emit("x13", "part", "district", "city", c:GetID(), "type", ARG, "ok", false, "has", false)
elseif CMD == "building" then
    local c, row = city(), ARG ~= nil and GameInfo.Buildings[ARG] or nil
    if c == nil or row == nil then emit("x13", "part", "building", "err", "no_city_or_type") return end
    local ok = pcall(function() c:GetBuildQueue():CreateBuilding(row.Index) end)
    emit("x13", "part", "building", "city", c:GetID(), "type", ARG, "ok", ok, "has", c:GetBuildings():HasBuilding(row.Index))
elseif CMD == "newcity" then
    local p = Players[PID]
    local capital = p ~= nil and p:GetCities():GetCapitalCity() or nil
    if capital == nil then emit("x13", "part", "newcity", "err", "no_capital") return end
    local atLeast, width, height = ARG or 4, Map.GetGridSize()
    for distance = atLeast, atLeast + 6 do
        for index = 0, width * height - 1 do
            local plot = Map.GetPlotByIndex(index)
            if plot:GetOwner() < 0 and not plot:IsWater() and not plot:IsMountain() and not plot:IsNaturalWonder() and plot:GetUnitCount() == 0
                and Map.GetPlotDistance(capital:GetX(), capital:GetY(), plot:GetX(), plot:GetY()) == distance then
                local ok, c = pcall(function() return p:GetCities():Create(plot:GetX(), plot:GetY()) end)
                if ok and c ~= nil then
                    emit("x13", "part", "newcity", "player", PID, "city", c:GetID(), "x", plot:GetX(), "y", plot:GetY(), "dist", distance)
                    return
                end
            end
        end
    end
    emit("x13", "part", "newcity", "player", PID, "err", "no_plot")
elseif CMD == "amenity" then
    local c = city()
    if c == nil then emit("x13", "part", "amenity", "err", "no_city") return end
    local ok = pcall(function() c:AttachModifierByID("TSOD_TALRONDE_BELIEF_PROBE_AMENITY_10") end)
    emit("x13", "part", "amenity", "city", c:GetID(), "ok", ok)
elseif CMD == "finish" then
    local c = city()
    if c == nil then emit("x13", "part", "finish", "err", "no_city") return end
    local ok = pcall(function() c:GetBuildQueue():FinishProgress() end)
    emit("x13", "part", "finish", "city", c:GetID(), "ok", ok)
else
    emit("x13", "part", CMD, "err", "unknown_command")
end
