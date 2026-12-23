-- Enya UI readings (#77, T15, T45/T46 live half): tourism of every player, tourists between players, culture and tourism of Enya's cities, ledger digits. State: InGame.
-- Status: probe, not yet run in game.
-- Precondition: enya_setup.lua world ran in this game (Game property TSODTL_ENYA_P). Set the game property TSODTL_ENYA_LABEL (drive/common.sh: label) before the run,
--   it names the reading (a0 base only, a1 after ..., so the driver can compare labels).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/enya_read.lua --timeout 30
-- Rows (all carry label=):
--   part=player  every major: tourism (PlayerStats:GetTourism, per turn), cultureYield (PlayerCulture:GetCultureYield), touristsTo, staycationers, cities, routes (outgoing trade routes)
--   part=pair    every ordered pair a>b: touristsFrom = PlayerCulture:GetTouristsFrom, the tourists of b that visit a (accumulate over turns), met, war, openBorders (from the diplomacy
--                object, nomethod when only the team object has it), embassy: the "no open borders or trade routes needed" evidence (T46)
--   part=city    every city of Enya: pop, amenities, needed (amenities needed), cultureYield (City:GetYield CULTURE), tourism (CityCulture:GetTourism), cold (plot property),
--                the sanctuary value read back from the plot digits (sanct) and, on the capital, the branch percent read from the digits (branch)
--   part=enya    player properties of Enya: BRANCH_NATIONS (Mithril count), BRANCH_PCT and ANCHOR (Enya.lua)
-- Judge (driver and RUN.txt): with the sanctuary digits at 0, a PCT/branch percent p raises tourism of Enya by about p percent of its base and leaves every foreign
--   tourism and every touristsFrom of foreign players toward Enya as they were; a sanctuary value v raises that city's tourism by v and its cultureYield by v.
-- Output: TSODTL_PROBE enya label=.. part=player|pair|city|enya ...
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

local ID = "enya"
local label = prop("TSODTL_ENYA_LABEL") or "unlabeled"
local E = prop("TSODTL_ENYA_P")
if E == nil then emit(ID, "label", label, "part", "player", "err", "no_enya_run_enya_setup_world") return end

local majors = {}
for _, p in ipairs(PlayerManager.GetAliveMajors()) do majors[#majors + 1] = p:GetID() end
table.sort(majors)

local function leaderOf(i)
    local ok, v = pcall(function() return PlayerConfigurations[i]:GetLeaderTypeName() end)
    return ok and v or "unknown"
end
for _, i in ipairs(majors) do
    local p = Players[i]
    emit(ID, "label", label, "part", "player", "id", i, "enya", i == E, "leader", leaderOf(i), "turn", Game.GetCurrentGameTurn(),
        "tourism", call(p:GetStats(), "GetTourism"), "cultureYield", call(p:GetCulture(), "GetCultureYield"), "touristsTo", call(p:GetCulture(), "GetTouristsTo"),
        "staycationers", call(p:GetCulture(), "GetStaycationers"), "cities", p:GetCities():GetCount(), "routes", call(call(p, "GetTrade"), "GetNumOutgoingRoutes"))
end
for _, a in ipairs(majors) do
    for _, b in ipairs(majors) do
        if a ~= b then
            local diplo = Players[a]:GetDiplomacy()
            emit(ID, "label", label, "part", "pair", "a", a, "b", b, "touristsFrom", call(Players[a]:GetCulture(), "GetTouristsFrom", b),
                "met", call(diplo, "HasMet", b), "war", call(diplo, "IsAtWarWith", b), "openBorders", call(diplo, "HasOpenBordersFrom", b), "embassy", call(diplo, "HasEmbassyAt", b))
        end
    end
end

local ep = Players[E]
local function digits(plot, prefix, count)
    local v = 0
    for k = 0, count - 1 do
        local d = call(plot, "GetProperty", prefix .. k)
        if type(d) ~= "number" then return d end
        if d == 1 then v = v + 2 ^ k end
    end
    return v
end
local cap = ep:GetCities():GetCapitalCity()
for _, city in ep:GetCities():Members() do
    local plot = Map.GetPlot(city:GetX(), city:GetY())
    local growth = city:GetGrowth()
    local terrain = GameInfo.Terrains[plot:GetTerrainType()]
    emit(ID, "label", label, "part", "city", "id", city:GetID(), "capital", cap ~= nil and city:GetID() == cap:GetID(), "x", city:GetX(), "y", city:GetY(),
        "terrain", terrain and terrain.TerrainType, "pop", city:GetPopulation(), "amenities", call(growth, "GetAmenities"), "needed", call(growth, "GetAmenitiesNeeded"),
        "cultureYield", city:GetYield(YieldTypes.CULTURE), "tourism", call(city:GetCulture(), "GetTourism"), "cold", call(plot, "GetProperty", "TSOD_TALRONDE_ENYA_COLD"),
        "sanct", digits(plot, "TSOD_TALRONDE_ENYA_SANCT_", 7), "branch", digits(plot, "TSOD_TALRONDE_ENYA_BRANCH_", 5))
end
emit(ID, "label", label, "part", "enya", "branchNations", call(ep, "GetProperty", "TSOD_TALRONDE_BRANCH_NATIONS"), "branchPct", call(ep, "GetProperty", "TSOD_TALRONDE_ENYA_BRANCH_PCT"),
    "anchor", call(ep, "GetProperty", "TSOD_TALRONDE_ENYA_ANCHOR"))
