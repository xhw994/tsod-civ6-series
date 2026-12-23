-- DoD probe, Gameplay side (#71 #72 #74 #75 #76 #77): the scenarios of retest_harness/drive/g5_dod.sh that retest_gp.lua does not stage.
-- State: GameCore_Tuner. Status: probe, not yet run in game. Parameters: the driver puts "local RT = { cmd=.., a=.., b=.., n=.., s=.., id=.. }" in front of the file.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner <file> --timeout 60 (drive/g5_dod.sh builds the file)
-- Output: TSODTL_PROBE rtd part=<name> k=v ...; every command ends with "part=done cmd=.. ok=.. why=..". Values have spaces replaced by "_".
local P = RT or {}
local TAG = "TSODTL_PROBE rtd"
local DRAGON = "UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON"
local BOSS_PART = "DERANGED_DRAGON"
local DISCIPLINE_ABILITY = "ABILITY_TSOD_TALRONDE_ORDEAL_DISCIPLINE"

local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
end
local function emit(part, ...)
    local parts, a, n = { "part=" .. part }, { ... }, select("#", ...)
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end
local function getp(o, key) return (o:GetProperty(key)) end
local function turnNow() return Game.GetCurrentGameTurn() end
local function capital(pid)
    local cities = Players[pid]:GetCities()
    local c = cities:GetCapitalCity()
    if c == nil then
        for _, city in cities:Members() do return city end
    end
    return c
end
local function cityOf(pid, id)
    if id == nil then return capital(pid) end
    return Players[pid]:GetCities():FindID(id)
end
local function ring(x, y, r)
    local out = {}
    for dx = -r, r do
        for dy = -r, r do
            local plot = Map.GetPlotXYWithRangeCheck(x, y, dx, dy, r)
            if plot ~= nil then out[#out + 1] = plot end
        end
    end
    return out
end
local function unitName(u)
    local row = GameInfo.Units[u:GetType()]
    return row ~= nil and row.UnitType or "?"
end
local function barbarians()
    local ids = {}
    for _, v in ipairs(PlayerManager.GetAliveBarbarianIDs()) do
        ids[#ids + 1] = type(v) == "number" and v or v:GetID()
    end
    return ids
end
local function findBoss()
    for _, id in ipairs(barbarians()) do
        for _, u in Players[id]:GetUnits():Members() do
            if u:GetX() >= 0 and unitName(u):find(BOSS_PART, 1, true) then return u, id end
        end
    end
end
local function freeLand(plot)
    return plot ~= nil and not plot:IsWater() and not plot:IsMountain() and not plot:IsImpassable() and not plot:IsCity() and plot:GetUnitCount() == 0
end
local function districtState(city, name)
    local row = GameInfo.Districts[name]
    local districts = city:GetDistricts()
    return districts:HasDistrict(row.Index), districts:HasDistrict(row.Index, true)
end
local function building(city) return city:GetBuildQueue():CurrentlyBuilding() end

local CMD = {}

-- A new city of player a on the plot with the most terrain of the asked kind around it, the unowned land within 3 painted to that terrain and stripped of features.
function CMD.settle()
    local cities = Players[P.a]:GetCities()
    local terrain = GameInfo.Terrains[P.s == "snow" and "TERRAIN_SNOW" or "TERRAIN_GRASS"].Index
    local others = {}
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        for _, c in p:GetCities():Members() do others[#others + 1] = c end
    end
    local function far(plot)
        for _, c in ipairs(others) do
            if Map.GetPlotDistance(plot:GetX(), plot:GetY(), c:GetX(), c:GetY()) < 7 then return false end
        end
        return true
    end
    local best, bestScore
    for i = 0, Map.GetPlotCount() - 1 do
        local p = Map.GetPlotByIndex(i)
        if not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and p:GetOwner() == -1 and far(p)
            and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then
            local score = 0
            for _, q in ipairs(ring(p:GetX(), p:GetY(), 3)) do
                if q:GetTerrainType() == terrain then score = score + 2 elseif not q:IsWater() then score = score + 1 end
            end
            if bestScore == nil or score > bestScore then best, bestScore = p, score end
        end
    end
    if best == nil then return false, "no plot for a new city" end
    for _, q in ipairs(ring(best:GetX(), best:GetY(), 3)) do
        if not q:IsWater() and not q:IsMountain() and q:GetOwner() == -1 then
            pcall(function() TerrainBuilder.SetTerrainType(q, terrain) end)
            pcall(function() TerrainBuilder.SetFeatureType(q, -1) end)
            pcall(function() ResourceBuilder.SetResourceType(q, -1) end)
        end
    end
    local city = cities:Create(best:GetX(), best:GetY())
    if city == nil then return false, "the city was not created" end
    local food = 0
    for _, q in ipairs(ring(best:GetX(), best:GetY(), 3)) do
        if not (q:GetX() == best:GetX() and q:GetY() == best:GetY()) and q:GetYield(YieldTypes.FOOD) > 0 then food = food + 1 end
    end
    emit("settled", "kind", P.s, "id", city:GetID(), "x", best:GetX(), "y", best:GetY(), "terrain", best:GetTerrainType(), "pop", city:GetPopulation(),
        "centerFood", best:GetYield(YieldTypes.FOOD), "foodPlots", food)
end

-- Population and food of one city (id, else the capital) with its current production and Spaceport state.
function CMD.city()
    local c = cityOf(P.a, P.id)
    if c == nil then return false, "no such city" end
    local g = c:GetGrowth()
    local has, done = districtState(c, "DISTRICT_SPACEPORT")
    local now, row = building(c), GameInfo.Districts["DISTRICT_SPACEPORT"]
    emit("city", "a", P.a, "turn", turnNow(), "id", c:GetID(), "pop", c:GetPopulation(), "surplus", g:GetFoodSurplus(), "starveIn", g:GetTurnsUntilStarvation(),
        "food", c:GetYield(YieldTypes.FOOD), "production", c:GetYield(YieldTypes.PRODUCTION), "building", now,
        "spaceport", has, "spaceportDone", done, "spaceportCurrent", now == "DISTRICT_SPACEPORT" or now == row.Index or now == row.Hash)
end

function CMD.pprop()
    emit("pprop", "a", P.a, "key", P.s, "value", getp(Players[P.a], P.s))
end

function CMD.pops()
    local total, n, min = 0, 0, nil
    for _, c in Players[P.a]:GetCities():Members() do
        local pop = c:GetPopulation()
        total, n = total + pop, n + 1
        if min == nil or pop < min then min = pop end
    end
    emit("pops", "a", P.a, "turn", turnNow(), "cities", n, "total", total, "min", min, "eggs", getp(Players[P.a], "TSOD_TALRONDE_EGGS"),
        "branches", getp(Players[P.a], "TSOD_TALRONDE_BRANCH_OPEN"), "riteState", getp(Players[P.a], "TSOD_TALRONDE_RITE_STATE"))
end

function CMD.civic()
    local culture = Players[P.a]:GetCulture()
    local row = GameInfo.Civics[P.s]
    if not culture:HasCivic(row.Index) then culture:SetCivic(row.Index, true) end
    emit("civic", "a", P.a, "civic", P.s, "has", culture:HasCivic(row.Index))
end

function CMD.techs()
    local techs = Players[P.a]:GetTechs()
    local n = 0
    for name in string.gmatch(P.s, "[^,]+") do
        local row = GameInfo.Technologies[name]
        if not techs:HasTech(row.Index) then techs:SetTech(row.Index, true) end
        if techs:HasTech(row.Index) then n = n + 1 end
    end
    emit("techs", "a", P.a, "has", n)
end

function CMD.resource()
    local row = GameInfo.Resources[P.s]
    local res = Players[P.a]:GetResources()
    res:ChangeResourceAmount(row.Index, P.n)
    emit("resource", "a", P.a, "resource", P.s, "amount", res:GetResourceAmount(row.Index))
end

function CMD.relic()
    Players[P.b]:AttachModifierByID("GOODY_CULTURE_GRANT_ONE_RELIC")
    emit("relic", "b", P.b)
end

function CMD.ledger()
    local c = capital(P.b)
    emit("ledger", "b", P.b, "turn", turnNow(), "gw", getp(c, "TSOD_TALRONDE_LEDGER_GW"), "relic", getp(c, "TSOD_TALRONDE_LEDGER_RELIC"),
        "artifact", getp(c, "TSOD_TALRONDE_LEDGER_ARTIFACT"))
end

function CMD.vis()
    emit("vis", "a", P.a, "b", P.b, "turn", turnNow(), "level", Players[P.a]:GetDiplomacy():GetVisibilityOn(P.b))
end

-- An apostle of player a next to its capital that converts barbarians; it is moved to the Boss later.
function CMD.apostle()
    local c = capital(P.a)
    for _, plot in ipairs(ring(c:GetX(), c:GetY(), 3)) do
        if freeLand(plot) then
            local u = UnitManager.InitUnit(P.a, "UNIT_APOSTLE", plot:GetX(), plot:GetY())
            if u ~= nil and u:GetX() == plot:GetX() and u:GetY() == plot:GetY() then
                local religion = u:GetReligion()
                pcall(function() religion:SetConvertsBarbarians(true) end)
                if (religion:GetSpreadCharges() or 0) < 1 then pcall(function() religion:ChangeSpreadCharges(1) end) end
                emit("apostle", "id", u:GetID(), "x", u:GetX(), "y", u:GetY(), "converts", religion:IsConvertsBarbarians())
                return true
            end
        end
    end
    return false, "no free plot for the apostle"
end

-- Moves the apostle id of player a next to the Boss and damages the Boss by n.
function CMD.nextboss()
    local boss = findBoss()
    local apostle = Players[P.a]:GetUnits():FindID(P.id)
    if boss == nil or apostle == nil then return false, boss == nil and "no Boss stands" or "the apostle is gone" end
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(boss:GetX(), boss:GetY(), d)
        if freeLand(plot) then
            UnitManager.PlaceUnit(apostle, plot:GetX(), plot:GetY())
            if apostle:GetX() == plot:GetX() and apostle:GetY() == plot:GetY() then
                boss:SetDamage(P.n)
                emit("nextboss", "apostle", apostle:GetID(), "boss", boss:GetID(), "damage", boss:GetDamage(), "bx", boss:GetX(), "by", boss:GetY())
                return true
            end
        end
    end
    return false, "no free plot next to the Boss"
end

-- The standing Boss: owner, damage, the Discipline offset, and how many Boss-type units any non-barbarian holds.
function CMD.boss()
    local boss, owner = findBoss()
    local stolen = 0
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        for _, u in p:GetUnits():Members() do
            if unitName(u):find(BOSS_PART, 1, true) then stolen = stolen + 1 end
        end
    end
    emit("boss", "turn", turnNow(), "id", boss and boss:GetID() or 0, "owner", owner, "type", boss and unitName(boss):gsub("UNIT_TSOD_TALRONDE_", ""),
        "x", boss and boss:GetX(), "y", boss and boss:GetY(), "damage", boss and boss:GetDamage(), "offset", boss and boss:GetAbility():GetAbilityCount(DISCIPLINE_ABILITY), "stolen", stolen)
end

-- Sets the Discipline offset of the standing Boss to n (0 or 1), for a preview with and without it on the same plots.
function CMD.offset()
    local boss = findBoss()
    if boss == nil then return false, "no Boss stands" end
    local ability = boss:GetAbility()
    ability:ChangeAbilityCount(DISCIPLINE_ABILITY, P.n - ability:GetAbilityCount(DISCIPLINE_ABILITY))
    emit("offset", "count", ability:GetAbilityCount(DISCIPLINE_ABILITY))
end

-- Puts the Boss on (bx, by) and unit id of player a on (x, y), so that two previews a turn apart see the same plots.
function CMD.restore()
    local boss, unit = findBoss(), Players[P.a]:GetUnits():FindID(P.id)
    if boss == nil or unit == nil then return false, boss == nil and "no Boss stands" or "the unit is gone" end
    if boss:GetX() ~= P.bx or boss:GetY() ~= P.by then UnitManager.PlaceUnit(boss, P.bx, P.by) end
    if unit:GetX() ~= P.x or unit:GetY() ~= P.y then UnitManager.PlaceUnit(unit, P.x, P.y) end
    local same = boss:GetX() == P.bx and boss:GetY() == P.by and unit:GetX() == P.x and unit:GetY() == P.y
    emit("restore", "same", same, "x", unit:GetX(), "y", unit:GetY(), "bx", boss:GetX(), "by", boss:GetY())
end

-- The Enhancer ability on every Dragon of player a.
function CMD.stim()
    local total, with = 0, 0
    for _, u in Players[P.a]:GetUnits():Members() do
        if unitName(u) == DRAGON then
            total = total + 1
            if u:GetAbility():GetAbilityCount("ABILITY_TSOD_TALRONDE_STIMULANT") > 0 then with = with + 1 end
        end
    end
    emit("stim", "dragons", total, "with", with)
end

function CMD.heal()
    local boss = findBoss()
    if boss ~= nil then boss:SetDamage(0) end
    for _, u in Players[P.a]:GetUnits():Members() do
        if unitName(u) == DRAGON then u:SetDamage(0) end
    end
    emit("heal", "boss", boss and boss:GetID() or 0)
end

function CMD.discipline()
    local culture = Players[P.a]:GetCulture()
    local civic, policy = GameInfo.Civics["CIVIC_CODE_OF_LAWS"], GameInfo.Policies["POLICY_DISCIPLINE"]
    culture:SetCivic(civic.Index, true)
    pcall(function() culture:UnlockPolicy(policy.Index) end)
    pcall(function() culture:SetCivicCompletedThisTurn(true) end)
    emit("discipline", "unlocked", culture:IsPolicyUnlocked(policy.Index))
end

-- Completes the capital's current production: FinishProgress, then AddProgress with its cost when the engine kept it (test-log round 9).
function CMD.complete()
    local c = capital(P.a)
    local queue = c:GetBuildQueue()
    local before = queue:CurrentlyBuilding()
    queue:FinishProgress()
    local how = "finish"
    if queue:CurrentlyBuilding() == before then
        local row = GameInfo.Projects[before] or GameInfo.Districts[before] or GameInfo.Buildings[before]
        if row ~= nil then
            queue:AddProgress(row.Cost)
            how = "add"
        end
    end
    emit("complete", "a", P.a, "before", before, "after", queue:CurrentlyBuilding(), "how", how)
    return queue:CurrentlyBuilding() ~= before, "the production did not finish"
end

function CMD.autoplay()
    AutoplayManager.SetTurns(P.n)
    AutoplayManager.SetReturnAsPlayer(0)
    AutoplayManager.SetObserveAsPlayer(0)
    AutoplayManager.SetActive(true)
    emit("autoplay", "turns", P.n, "from", turnNow())
end

function CMD.auto()
    emit("auto", "turn", turnNow(), "active", AutoplayManager.IsActive())
end

local name = P.cmd or "none"
local handler = CMD[name]
if handler == nil then
    emit("done", "cmd", name, "ok", false, "why", "unknown_command")
    return
end
local ok, done, why = pcall(handler)
if not ok then
    emit("done", "cmd", name, "ok", false, "why", tostring(done):sub(-120))
else
    emit("done", "cmd", name, "ok", done ~= false, "why", done == false and why or "-")
end
