-- DoD probe, Gameplay side (#71 #72 #74 #75 #76 #77): the scenarios of retest_harness/drive/g5_dod.sh that retest_gp.lua does not stage.
-- State: GameCore_Tuner. Status: probe, not yet run in game. Parameters: the driver puts "local RT = { cmd=.., a=.., b=.., n=.., s=.., id=.. }" in front of the file.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner <file> --timeout 60 (drive/g5_dod.sh builds the file)
-- Output: TSODTL_PROBE rtd part=<name> k=v ...; every command ends with "part=done cmd=.. ok=.. why=..". Values have spaces replaced by "_".
local P = RT or {}
local TAG = "TSODTL_PROBE rtd"
local DRAGON = "UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON"
local BOSS_PART = "DERANGED_DRAGON"
local WARD = "ABILITY_TSOD_TALRONDE_ORDEAL_WARD"
local CONVERSION = "PROMOTION_HEATHEN_CONVERSION"
local DIGITS = { sanct = 7, branch = 5 }

local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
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
local function findUnit(pid, id) return Players[pid]:GetUnits():FindID(id) end
local function barbarianUnit(id)
    for _, pid in ipairs(barbarians()) do
        local u = Players[pid]:GetUnits():FindID(id)
        if u ~= nil then return u, pid end
    end
end
-- distance from (x, y) to the nearest monster or Boss of the ceremony, 99 without one
local function ordealDistance(x, y)
    local best = 99
    for _, pid in ipairs(barbarians()) do
        for _, u in Players[pid]:GetUnits():Members() do
            local name = unitName(u)
            if u:GetX() >= 0 and (name:find("TSOD_TALRONDE", 1, true)) then
                best = math.min(best, Map.GetPlotDistance(x, y, u:GetX(), u:GetY()))
            end
        end
    end
    return best
end
-- the first plot within r of (x, y) that the predicate takes, nearest first
local function findPlot(x, y, r, take)
    for d = 1, r do
        for _, plot in ipairs(ring(x, y, d)) do
            if Map.GetPlotDistance(x, y, plot:GetX(), plot:GetY()) == d and freeLand(plot) and take(plot) then return plot end
        end
    end
end
local function cityAt(x, y) return CityManager.GetCityAt(x, y) end
local function digits(plot, prefix, count)
    local value = 0
    for i = 0, count - 1 do
        if (getp(plot, prefix .. i) or 0) ~= 0 then value = value + 2 ^ i end
    end
    return value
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
-- Several city getters exist only in the UI state (GetTurnsUntilStarvation among them), so each one is read on its own.
local function try(f)
    local ok, value = pcall(f)
    if ok then return value end
    return nil
end

function CMD.city()
    local c = cityOf(P.a, P.id)
    if c == nil then return false, "no such city" end
    local g = c:GetGrowth()
    local has = try(function() return (districtState(c, "DISTRICT_SPACEPORT")) end)
    local done = try(function() local _, d = districtState(c, "DISTRICT_SPACEPORT"); return d end)
    local now, row = try(function() return building(c) end), GameInfo.Districts["DISTRICT_SPACEPORT"]
    emit("city", "a", P.a, "turn", turnNow(), "id", c:GetID(), "x", c:GetX(), "y", c:GetY(), "pop", c:GetPopulation(),
        "surplus", try(function() return g:GetFoodSurplus() end), "starveIn", try(function() return g:GetTurnsUntilStarvation() end),
        "food", try(function() return c:GetYield(YieldTypes.FOOD) end), "production", try(function() return c:GetYield(YieldTypes.PRODUCTION) end),
        "building", now, "spaceport", has, "spaceportDone", done,
        "spaceportCurrent", now ~= nil and (now == "DISTRICT_SPACEPORT" or now == row.Index or now == row.Hash))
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

-- An apostle of player a next to its capital with Heathen Conversion and at least 2 charges; it is moved about later.
function CMD.apostle()
    local c = capital(P.a)
    for _, plot in ipairs(ring(c:GetX(), c:GetY(), 3)) do
        if freeLand(plot) then
            local u = UnitManager.InitUnit(P.a, "UNIT_APOSTLE", plot:GetX(), plot:GetY())
            if u ~= nil and u:GetX() == plot:GetX() and u:GetY() == plot:GetY() then
                u:GetExperience():SetPromotion(GameInfo.UnitPromotions[CONVERSION].Index)
                local religion = u:GetReligion()
                if (religion:GetSpreadCharges() or 0) < 2 then pcall(function() religion:ChangeSpreadCharges(2 - religion:GetSpreadCharges()) end) end
                emit("apostle", "id", u:GetID(), "x", u:GetX(), "y", u:GetY(), "promoted", u:GetExperience():HasPromotion(GameInfo.UnitPromotions[CONVERSION].Index),
                    "converts", religion:IsConvertsBarbarians(), "charges", religion:GetSpreadCharges())
                return true
            end
        end
    end
    return false, "no free plot for the apostle"
end

-- The ward and the conversion state of apostle id of player a, and how far the nearest monster stands.
function CMD.ward()
    local u = findUnit(P.a, P.id)
    if u == nil then return false, "the apostle is gone" end
    local religion = u:GetReligion()
    emit("ward", "id", u:GetID(), "x", u:GetX(), "y", u:GetY(), "ward", u:GetAbility():GetAbilityCount(WARD), "converts", religion:IsConvertsBarbarians(),
        "charges", religion:GetSpreadCharges(), "ordeal", ordealDistance(u:GetX(), u:GetY()))
end

-- Takes the ward off and sets conversion on again, so that the take-back and the refund can be run while the ward holds.
function CMD.unward()
    local u = findUnit(P.a, P.id)
    if u == nil then return false, "the apostle is gone" end
    local ability = u:GetAbility()
    ability:ChangeAbilityCount(WARD, -ability:GetAbilityCount(WARD))
    u:GetReligion():SetConvertsBarbarians(true)
    emit("unward", "ward", ability:GetAbilityCount(WARD), "converts", u:GetReligion():IsConvertsBarbarians())
end

-- An ordinary barbarian Warrior on free land near the capital of player a, away from the monsters.
function CMD.barbarian()
    local c, pid = capital(P.a), barbarians()[1]
    local plot = findPlot(c:GetX(), c:GetY(), 8, function(pl) return pl:GetOwner() == -1 and ordealDistance(pl:GetX(), pl:GetY()) >= 4 end)
    if pid == nil or plot == nil then return false, "no free plot for a barbarian" end
    local u = UnitManager.InitUnit(pid, "UNIT_WARRIOR", plot:GetX(), plot:GetY())
    if u == nil or u:GetX() ~= plot:GetX() then return false, "the barbarian was not created" end
    emit("barbarian", "id", u:GetID(), "owner", pid, "x", u:GetX(), "y", u:GetY())
end

-- Unclaimed free land within 3 of the Boss (else the capital of the human), where a foreign Warrior is read by the human's UI.
local function watchPlot()
    local boss = findBoss()
    local c = boss or capital(0)
    return findPlot(c:GetX(), c:GetY(), 3, function(pl) return pl:GetOwner() == -1 end)
end

-- A Warrior of player a that can be previewed against the Boss.
function CMD.foreign()
    local plot = watchPlot()
    if plot == nil then return false, "no free plot near the Boss" end
    local u = UnitManager.InitUnit(P.a, "UNIT_WARRIOR", plot:GetX(), plot:GetY())
    if u == nil or u:GetX() ~= plot:GetX() then return false, "the unit was not created" end
    emit("foreign", "a", P.a, "id", u:GetID(), "x", u:GetX(), "y", u:GetY())
end

-- Brings unit id of player a back near the Boss, where the human sees it.
function CMD.bring()
    local u, plot = findUnit(P.a, P.id), watchPlot()
    if u == nil or plot == nil then return false, u == nil and "the unit is gone" or "no free plot near the Boss" end
    UnitManager.PlaceUnit(u, plot:GetX(), plot:GetY())
    emit("bring", "a", P.a, "id", u:GetID(), "x", u:GetX(), "y", u:GetY())
end

-- Puts apostle id of player a two tiles from the target (the Boss, or barbarian unit t) and names a tile next to the target for the move; n damages the Boss.
-- A move order fires Events.UnitMoved, which a placed unit does not. Against an ordinary barbarian the named tile is beside no monster.
function CMD.approach()
    local apostle = findUnit(P.a, P.id)
    local target = P.t == 0 and findBoss() or barbarianUnit(P.t)
    if apostle == nil or target == nil then return false, apostle == nil and "the apostle is gone" or "no target stands" end
    local tx, ty = target:GetX(), target:GetY()
    for d = 0, 5 do
        local step = Map.GetAdjacentPlot(tx, ty, d)
        if freeLand(step) and (P.t == 0 or ordealDistance(step:GetX(), step:GetY()) >= 2) then
            local from = findPlot(step:GetX(), step:GetY(), 1, function(pl)
                return Map.GetPlotDistance(tx, ty, pl:GetX(), pl:GetY()) == 2 and (P.t == 0 or ordealDistance(pl:GetX(), pl:GetY()) >= 2) end)
            if from ~= nil then
                UnitManager.PlaceUnit(apostle, from:GetX(), from:GetY())
                if apostle:GetX() == from:GetX() and apostle:GetY() == from:GetY() then
                    UnitManager.RestoreMovement(apostle)    -- a placed unit has no moves left: the move order would wait a turn
                    if P.t == 0 and P.n ~= nil then target:SetDamage(P.n) end
                    emit("approach", "apostle", apostle:GetID(), "target", target:GetID(), "sx", step:GetX(), "sy", step:GetY(), "fx", from:GetX(), "fy", from:GetY(),
                        "damage", target:GetDamage())
                    return true
                end
            end
        end
    end
    return false, "no free way to the target"
end

-- The standing Boss: owner, damage and how many Boss-type units any non-barbarian holds.
function CMD.boss()
    local boss, owner = findBoss()
    local stolen = 0
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        for _, u in p:GetUnits():Members() do
            if unitName(u):find(BOSS_PART, 1, true) then stolen = stolen + 1 end
        end
    end
    emit("boss", "turn", turnNow(), "id", boss and boss:GetID() or 0, "owner", owner, "type", boss and unitName(boss):gsub("UNIT_TSOD_TALRONDE_", ""),
        "x", boss and boss:GetX(), "y", boss and boss:GetY(), "damage", boss and boss:GetDamage(), "stolen", stolen)
end

-- Removes unit id of player a; a=barbarian takes any barbarian.
function CMD.remove()
    local u = P.a == "barbarian" and barbarianUnit(P.id) or findUnit(P.a, P.id)
    if u ~= nil then UnitManager.Kill(u) end
    emit("remove", "id", P.id, "removed", u ~= nil)
end

-- The ability count of unit id of player a.
function CMD.abil()
    local u = findUnit(P.a, P.id)
    if u == nil then return false, "no unit " .. tostring(P.id) end
    emit("abil", "id", P.id, "name", P.s, "count", u:GetAbility():GetAbilityCount(P.s), "active",
        Players[P.a]:GetCulture():IsPolicyActive(GameInfo.Policies["POLICY_DISCIPLINE"].Index))
end

-- The two modifiers the Discipline card carries, attached to player a; for a player whose card the government request does not slot.
function CMD.card()
    for _, id in ipairs({ "DISCIPLINE_BARBARIANCOMBAT", "TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET" }) do Players[P.a]:AttachModifierByID(id) end
    emit("card", "a", P.a)
end

-- Takes Discipline out of whatever slot of player a holds it.
function CMD.unpolicy()
    local culture, policy = Players[P.a]:GetCulture(), GameInfo.Policies["POLICY_DISCIPLINE"]
    for i = 0, culture:GetNumPolicySlots() - 1 do
        if culture:GetSlotPolicy(i) == policy.Index then pcall(function() culture:ClearPolicySlot(i) end) end
    end
    emit("unpolicy", "a", P.a, "active", culture:IsPolicyActive(policy.Index))
end

function CMD.observe()
    PlayerManager.SetLocalPlayerAndObserver(P.a)
    emit("observe", "a", P.a)
end

-- Sends the city on (x, y) of player a to player b as a gift.
function CMD.give()
    local city = cityAt(P.x, P.y)
    if city == nil or city:GetOwner() ~= P.a then return false, "no city of player " .. P.a .. " on the plot" end
    if Players[P.a]:GetCities():GetCount() < 2 then return false, "the last city: sending it would eliminate the player" end
    CityManager.TransferCity(city, P.b, CityTransferTypes.BY_GIFT)
    emit("give", "a", P.a, "b", P.b, "turn", turnNow(), "x", P.x, "y", P.y)
end

-- The ledger plot (x, y): owner and the digits Enya's script wrote there.
function CMD.plot()
    local plot = Map.GetPlot(P.x, P.y)
    emit("plot", "turn", turnNow(), "x", P.x, "y", P.y, "owner", plot:GetOwner(), "sanct", digits(plot, "TSOD_TALRONDE_ENYA_SANCT_", DIGITS.sanct),
        "cold", getp(plot, "TSOD_TALRONDE_ENYA_COLD") or 0, "branch", digits(plot, "TSOD_TALRONDE_ENYA_BRANCH_", DIGITS.branch))
end

-- The branch tourism digits of player a's anchor plot; with n they are written as that value (0 clears them) and read back.
function CMD.bits()
    local anchor = getp(Players[P.a], "TSOD_TALRONDE_ENYA_ANCHOR") or 0
    local plot = anchor > 0 and Map.GetPlotByIndex(anchor - 1) or nil
    if plot == nil then return false, "no anchor plot" end
    if P.n ~= nil then
        for i = 0, DIGITS.branch - 1 do plot:SetProperty("TSOD_TALRONDE_ENYA_BRANCH_" .. i, math.floor(P.n / 2 ^ i) % 2) end
    end
    emit("bits", "a", P.a, "anchor", anchor - 1, "value", digits(plot, "TSOD_TALRONDE_ENYA_BRANCH_", DIGITS.branch),
        "pct", getp(Players[P.a], "TSOD_TALRONDE_ENYA_BRANCH_PCT") or 0)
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
