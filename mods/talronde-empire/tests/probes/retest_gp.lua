-- Retest probe, Gameplay side (#72 #73 #74 #75): stages the scenarios of tests/retest_harness and reads what the shipped scripts leave behind.
-- State: GameCore_Tuner. Status: probe, not yet run in game. Parameters: the driver puts "local RT = { cmd=.., a=.., b=.., n=.., s=.., id=.. }" in front of the file.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner <file> --timeout 60 (drive/common.sh builds the file)
-- Output: TSODTL_PROBE rt part=<name> k=v ...; every command ends with "part=done cmd=.. ok=.. why=..". Values have spaces replaced by "_".
-- Commands change only what a scenario needs and skip what is already in place, so a repeat is safe.
local P = RT or {}
local TAG = "TSODTL_PROBE rt"
local ENVOY, DRAGON = "UNIT_TSOD_TALRONDE_MITHRIL_ENVOY", "UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON"
local VAULT = "DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT"
local BOSS_PART, MONSTER_PART = "DERANGED_DRAGON", "TALRONDE_"
local KEYS = { "BRANCH_SHARES", "BRANCH_OPEN", "BRANCH_VAULTS", "BRANCH_REG", "LEDGER_TURN", "EGGS", "HATCH", "HATCH_FRAC",
    "RITE_STATE", "RITE_WAVE", "RITE_PHASE", "RITE_BOSS", "RITE_UNITS", "RITE_SACRIFICE", "RITE_AWAKENED", "RITE_NOTICE_END",
    "RITE_MOMENT_START", "RITE_MOMENT_END", "DRAGON_COUNT", "AI_SUPPLY_TURN", "KEEP_TURN" }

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
local function leaderOf(pid)
    local c = PlayerConfigurations[pid]
    return c ~= nil and c:GetLeaderTypeName() or nil
end
local function capital(pid)
    local cities = Players[pid]:GetCities()
    local c = cities:GetCapitalCity()
    if c == nil then
        for _, city in cities:Members() do return city end
    end
    return c
end
local function unitName(u)
    local row = GameInfo.Units[u:GetType()]
    return row ~= nil and row.UnitType or "?"
end
local function unitsOf(pid, pred)
    local list = {}
    for _, u in Players[pid]:GetUnits():Members() do
        if u:GetX() >= 0 and (pred == nil or pred(unitName(u))) then list[#list + 1] = u end
    end
    table.sort(list, function(a, b) return a:GetID() < b:GetID() end)
    return list
end
local function isForm(name) return name == ENVOY or name == DRAGON end
local function freeLand(plot)
    return plot ~= nil and not plot:IsWater() and not plot:IsMountain() and not plot:IsImpassable() and not plot:IsCity() and plot:GetUnitCount() == 0
end
-- Free land plots within `radius` of (cx, cy) that pass `pred`, nearest first.
local function landAround(cx, cy, radius, pred)
    local list = {}
    for dx = -radius, radius do
        for dy = -radius, radius do
            local plot = Map.GetPlotXYWithRangeCheck(cx, cy, dx, dy, radius)
            if plot ~= nil and freeLand(plot) and (pred == nil or pred(plot)) then list[#list + 1] = plot end
        end
    end
    table.sort(list, function(a, b)
        local da, db = Map.GetPlotDistance(cx, cy, a:GetX(), a:GetY()), Map.GetPlotDistance(cx, cy, b:GetX(), b:GetY())
        if da ~= db then return da < db end
        return a:GetIndex() < b:GetIndex()
    end)
    return list
end
local function ownerAt(u)
    local plot = Map.GetPlot(u:GetX(), u:GetY())
    return plot ~= nil and plot:GetOwner() or -1
end
local function barbarians()
    local ids = {}
    for _, v in ipairs(PlayerManager.GetAliveBarbarianIDs()) do
        ids[#ids + 1] = type(v) == "number" and v or v:GetID()
    end
    return ids
end
-- Ceremony monsters and Boss phases (barbarian owned), lowest id first.
local function monsters()
    local list = {}
    for _, id in ipairs(barbarians()) do
        for _, u in ipairs(unitsOf(id, function(n) return n:find(MONSTER_PART, 1, true) ~= nil and not isForm(n) end)) do list[#list + 1] = u end
    end
    table.sort(list, function(a, b) return a:GetID() < b:GetID() end)
    return list
end
local function boss()
    for _, u in ipairs(monsters()) do
        if unitName(u):find(BOSS_PART, 1, true) then return u end
    end
end
local function adjacent(x, y)
    local out = {}
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(x, y, d)
        if plot ~= nil then out[#out + 1] = plot end
    end
    return out
end
local function describeMonster(u, pid)
    local x, y = u:GetX(), u:GetY()
    local plot = Map.GetPlot(x, y)
    local near = {}
    for _, p in ipairs(adjacent(x, y)) do
        for _, id in ipairs({ pid }) do
            for _, v in ipairs(unitsOf(id)) do
                if v:GetX() == p:GetX() and v:GetY() == p:GetY() then near[#near + 1] = id .. ":" .. unitName(v):gsub("UNIT_", "") end
            end
        end
    end
    local cap = capital(pid)
    emit("monster", "turn", turnNow(), "id", u:GetID(), "type", unitName(u):gsub("UNIT_TSOD_TALRONDE_", ""), "x", x, "y", y, "damage", u:GetDamage(),
        "terrain", plot:GetTerrainType(), "feature", plot:GetFeatureType(), "capdist", cap and Map.GetPlotDistance(x, y, cap:GetX(), cap:GetY()),
        "adjacent", #near > 0 and table.concat(near, ",") or "none")
end

local CMD = {}

function CMD.world()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        local id = player:GetID()
        local c = capital(id)
        emit("player", "id", id, "leader", leaderOf(id), "human", player:IsHuman(), "cx", c and c:GetX(), "cy", c and c:GetY(), "units", #unitsOf(id))
    end
    local ok, era = pcall(function() return Game.GetEras():GetCurrentEra() end)
    emit("world", "turn", turnNow(), "era", ok and era or "?", "speed", GameConfiguration.GetGameSpeedType())
end

function CMD.props()
    local p = Players[P.a]
    local parts = { "a", P.a, "turn", turnNow(), "gold", math.floor(p:GetTreasury():GetGoldBalance()) }
    for _, k in ipairs(KEYS) do
        parts[#parts + 1] = k
        parts[#parts + 1] = fmt(getp(p, "TSOD_TALRONDE_" .. k))   -- an unset property must not leave a hole in the list
    end
    local ledger = 0
    for _, other in ipairs(PlayerManager.GetAliveMajors()) do
        if other:GetID() ~= P.a then
            for _, c in other:GetCities():Members() do
                for _, k in ipairs({ "GW", "RELIC", "ARTIFACT" }) do ledger = ledger + (tonumber(getp(c, "TSOD_TALRONDE_LEDGER_" .. k)) or 0) end
            end
        end
    end
    parts[#parts + 1] = "ledger_items"
    parts[#parts + 1] = ledger
    emit("props", unpack(parts))
end

function CMD.tech()
    local row = GameInfo.Technologies[P.s]
    local techs = Players[P.a]:GetTechs()
    if not techs:HasTech(row.Index) then techs:SetTech(row.Index, true) end
    emit("tech", "a", P.a, "tech", P.s, "has", techs:HasTech(row.Index))
end

function CMD.gold()
    local t = Players[P.a]:GetTreasury()
    t:ChangeGoldBalance(P.n - t:GetGoldBalance())
    emit("gold", "a", P.a, "gold", math.floor(t:GetGoldBalance()))
end

-- A completed Mithril Vault next to the capital (skipped when the player holds one).
function CMD.vault()
    local p, row = Players[P.a], GameInfo.Districts[VAULT]
    local function count()
        local n = 0
        for _, d in p:GetDistricts():Members() do
            if d:GetType() == row.Index and d:IsComplete() then n = n + 1 end
        end
        return n
    end
    if count() == 0 then
        local c = capital(P.a)
        for _, plot in ipairs(landAround(c:GetX(), c:GetY(), 3, function(pl) return pl:GetOwner() == P.a and pl:GetDistrictType() < 0 and pl:GetResourceType() == -1 end)) do
            pcall(function() c:GetBuildQueue():CreateIncompleteDistrict(row.Index, plot:GetIndex(), 100) end)
            if count() > 0 then break end
        end
    end
    -- some maps leave no bare plot around the capital: clear a resource and try there
    if count() == 0 then
        local c = capital(P.a)
        for _, plot in ipairs(landAround(c:GetX(), c:GetY(), 3, function(pl) return pl:GetOwner() == P.a and pl:GetDistrictType() < 0 and pl:GetResourceType() ~= -1 end)) do
            ResourceBuilder.SetResourceType(plot, -1)
            pcall(function() c:GetBuildQueue():CreateIncompleteDistrict(row.Index, plot:GetIndex(), 100) end)
            if count() > 0 then break end
        end
    end
    emit("vault", "a", P.a, "vaults", count(), "shares", getp(p, "TSOD_TALRONDE_BRANCH_SHARES"))
    return count() > 0, "no plot took the district"
end

-- At least n World Wonders in the capital of player a.
function CMD.wonders()
    local c = capital(P.a)
    local buildings = c:GetBuildings()
    local function count()
        local n = 0
        for row in GameInfo.Buildings() do
            if (row.IsWonder == true or row.IsWonder == 1) and buildings:HasBuilding(row.Index) then n = n + 1 end
        end
        return n
    end
    local plots = landAround(c:GetX(), c:GetY(), 3, function(pl) return pl:GetOwner() == P.a and pl:GetDistrictType() < 0 and pl:GetResourceType() == -1 end)
    local k = 1
    for row in GameInfo.Buildings() do
        if count() >= P.n or k > #plots then break end
        if (row.IsWonder == true or row.IsWonder == 1) and not buildings:HasBuilding(row.Index) then
            pcall(function() c:GetBuildQueue():CreateIncompleteBuilding(row.Index, plots[k]:GetIndex(), 100) end)
            if buildings:HasBuilding(row.Index) then k = k + 1 end
        end
    end
    emit("wonders", "a", P.a, "city", c:GetID(), "count", count())
    return count() >= P.n, "wonders could not be placed"
end

-- n distinct luxuries held by player a.
function CMD.lux()
    local res = Players[P.a]:GetResources()
    local held = 0
    for row in GameInfo.Resources() do
        if row.ResourceClassType == "RESOURCECLASS_LUXURY" and not row.ResourceType:find("TALRONDE") then
            if held >= P.n then break end
            if res:GetResourceAmount(row.Index) < 1 then res:ChangeResourceAmount(row.Index, 1) end
            if res:GetResourceAmount(row.Index) > 0 then held = held + 1 end
        end
    end
    emit("lux", "a", P.a, "held", held)
    return held >= P.n, "fewer luxuries than asked"
end

-- At least n Envoys of player a, created next to its capital. The UI sees a script-created unit from the next turn on.
function CMD.envoy()
    local c = capital(P.a)
    local plots = landAround(c:GetX(), c:GetY(), 3, function(pl) return pl:GetOwner() == P.a end)
    local k = 1
    while #unitsOf(P.a, function(n) return n == ENVOY end) < P.n and k <= #plots do
        UnitManager.InitUnit(P.a, ENVOY, plots[k]:GetX(), plots[k]:GetY())
        k = k + 1
    end
    for _, u in ipairs(unitsOf(P.a, function(n) return n == ENVOY end)) do emit("envoy", "a", P.a, "id", u:GetID(), "x", u:GetX(), "y", u:GetY()) end
    return #unitsOf(P.a, function(n) return n == ENVOY end) >= P.n, "Envoys could not be created"
end

-- Puts an Envoy of player a (the given id, else the lowest one) into the territory of player b, off the City Center.
-- With out=1 it goes to unowned land 2 or 3 plots from b's capital instead, so that it has to walk in.
function CMD.place()
    local unit
    for _, u in ipairs(unitsOf(P.a, function(n) return n == ENVOY end)) do
        if (P.id ~= nil and u:GetID() == P.id) or (P.id == nil and unit == nil) then unit = u end
    end
    if unit == nil then return false, "no Envoy of player " .. P.a end
    if P.out == 1 then
        local c, done = capital(P.b), false
        for _, plot in ipairs(landAround(c:GetX(), c:GetY(), 3, function(pl)
            return pl:GetOwner() == -1 and Map.GetPlotDistance(c:GetX(), c:GetY(), pl:GetX(), pl:GetY()) >= 2 end)) do
            pcall(function() UnitManager.PlaceUnit(unit, plot:GetX(), plot:GetY()) end)
            done = unit:GetX() == plot:GetX() and unit:GetY() == plot:GetY()
            if done then break end
        end
        emit("placed", "id", unit:GetID(), "x", unit:GetX(), "y", unit:GetY(), "owner", ownerAt(unit), "moves", unit:GetMovesRemaining())
        return done, "no free unowned plot took the unit"
    end
    if ownerAt(unit) ~= P.b then
        local c = capital(P.b)
        for _, plot in ipairs(landAround(c:GetX(), c:GetY(), 3, function(pl) return pl:GetOwner() == P.b end)) do
            pcall(function() UnitManager.PlaceUnit(unit, plot:GetX(), plot:GetY()) end)
            if ownerAt(unit) == P.b then break end
        end
    end
    UnitManager.RestoreMovement(unit)   -- a unit built or moved this turn has no movement, which would refuse the switch for that reason
    emit("placed", "id", unit:GetID(), "x", unit:GetX(), "y", unit:GetY(), "owner", ownerAt(unit), "moves", unit:GetMovesRemaining())
    return ownerAt(unit) == P.b, "no free plot took the unit"
end

function CMD.units()
    local n = 0
    for _, u in ipairs(unitsOf(P.a, isForm)) do
        n = n + 1
        emit("unit", "a", P.a, "turn", turnNow(), "id", u:GetID(), "type", unitName(u):gsub("UNIT_TSOD_TALRONDE_", ""), "x", u:GetX(), "y", u:GetY(),
            "owner", ownerAt(u), "moves", u:GetMovesRemaining(), "damage", u:GetDamage())
    end
    emit("unitcount", "a", P.a, "turn", turnNow(), "n", n)
end

function CMD.war()
    local d = Players[P.a]:GetDiplomacy()
    if not d:IsAtWarWith(P.b) then
        d:SetHasMet(P.b)
        Players[P.b]:GetDiplomacy():SetHasMet(P.a)
        d:DeclareWarOn(P.b, WarTypes.SURPRISE_WAR, true)
    end
    emit("war", "a", P.a, "b", P.b, "atWar", d:IsAtWarWith(P.b))
    return d:IsAtWarWith(P.b), "war not declared"
end

-- The first meeting. The leader screen comes up for a contact a unit makes by walking; a scout a script builds next to a capital sets HasMet
-- without that screen. So a unit is put out of sight (meetstart), walks in (retest_ui.lua walk) and is rested after every step (meetrest).

-- Start of a walk towards player b: the Scout or Warrior of player a goes to flat, empty, unowned land 5 (else 6, 4) plots from the capital of b
-- with such a plot one nearer beside it. s lists the starts of earlier walks ("x,y;"): a plot 4 or more away from them is taken first.
function CMD.meetstart()
    local diplo = Players[P.a]:GetDiplomacy()
    if diplo:HasMet(P.b) then
        emit("met", "a", P.a, "b", P.b, "before", true)
        return
    end
    local u = unitsOf(P.a, function(n) return n == "UNIT_SCOUT" or n == "UNIT_WARRIOR" end)[1]
    if u == nil then return false, "no Scout or Warrior of player " .. P.a end
    local c = capital(P.b)
    local cx, cy = c:GetX(), c:GetY()
    local function dist(plot) return Map.GetPlotDistance(cx, cy, plot:GetX(), plot:GetY()) end
    local function flat(plot) return freeLand(plot) and not plot:IsHills() and plot:GetFeatureType() == -1 and plot:GetOwner() == -1 end
    local function apart(plot, gap)
        for x, y in tostring(P.s or ""):gmatch("(%d+),(%d+)") do
            if Map.GetPlotDistance(tonumber(x), tonumber(y), plot:GetX(), plot:GetY()) < gap then return false end
        end
        return true
    end
    local function leadsIn(plot)
        for _, n in ipairs(adjacent(plot:GetX(), plot:GetY())) do
            if flat(n) and dist(n) == dist(plot) - 1 then return true end
        end
        return false
    end
    for _, gap in ipairs({ 4, 1 }) do
        for _, want in ipairs({ 5, 6, 4 }) do
            for _, plot in ipairs(landAround(cx, cy, want, function(pl) return dist(pl) == want and flat(pl) end)) do
                if apart(plot, gap) and leadsIn(plot) then
                    UnitManager.PlaceUnit(u, plot:GetX(), plot:GetY())
                    if u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY() then return false, "the unit was not moved to the start" end
                    UnitManager.RestoreMovement(u)
                    emit("start", "id", u:GetID(), "x", u:GetX(), "y", u:GetY(), "dist", want, "cx", cx, "cy", cy, "met", diplo:HasMet(P.b))
                    return
                end
            end
        end
    end
    return false, "no flat free plot 4 to 6 plots from the capital"
end

-- After a step: unit id of player a gets its movement back (with too little left the next plot is two turns away) and the contact with b is read.
function CMD.meetrest()
    local u = Players[P.a]:GetUnits():FindID(P.id)
    if u == nil then return false, "the walking unit is gone" end
    UnitManager.RestoreMovement(u)
    emit("step", "id", P.id, "x", u:GetX(), "y", u:GetY(), "met", Players[P.a]:GetDiplomacy():HasMet(P.b))
end

-- Counts every city of player a as founded long ago, so overflow Amenities turn into hatching progress at once.
function CMD.age()
    for _, c in Players[P.a]:GetCities():Members() do c:SetProperty("TSOD_TALRONDE_FOUNDED_TURN", turnNow() - 100) end
    emit("age", "a", P.a, "turn", turnNow())
end

function CMD.eggs()
    local p = Players[P.a]
    if (getp(p, "TSOD_TALRONDE_RITE_STATE") or 0) == 0 then p:SetProperty("TSOD_TALRONDE_EGGS", P.n) end
    emit("eggs", "a", P.a, "eggs", getp(p, "TSOD_TALRONDE_EGGS"))
end

function CMD.finish()
    local q = capital(P.a):GetBuildQueue()
    local before = q:CurrentlyBuilding()
    local ok, err = pcall(function() q:FinishProgress() end)
    emit("finish", "a", P.a, "before", before, "ok", ok, "state", getp(Players[P.a], "TSOD_TALRONDE_RITE_STATE"))
    return ok, tostring(err):sub(1, 60)
end

function CMD.monsters()
    local n = 0
    for _, u in ipairs(monsters()) do
        describeMonster(u, P.a)
        n = n + 1
    end
    emit("monstercount", "turn", turnNow(), "n", n, "boss", boss() and boss():GetID() or 0)
end

function CMD.killwave()
    local n = 0
    for _, u in ipairs(monsters()) do
        if not unitName(u):find(BOSS_PART, 1, true) then
            UnitManager.Kill(u)
            n = n + 1
        end
    end
    emit("killwave", "turn", turnNow(), "killed", n)
end

function CMD.killboss()
    local u = boss()
    if u ~= nil then
        emit("killboss", "turn", turnNow(), "id", u:GetID(), "damage", u:GetDamage())
        UnitManager.Kill(u)
    end
    return u ~= nil, "no Boss stands"
end

function CMD.weaken()
    local u = boss()
    if u ~= nil then
        u:SetDamage(99)
        emit("weaken", "id", u:GetID(), "x", u:GetX(), "y", u:GetY(), "damage", u:GetDamage())
    end
    return u ~= nil, "no Boss stands"
end

-- At least n Dragons of player a next to the Boss. A new Dragon shows in the UI from the next turn on.
function CMD.dragons()
    local b = boss()
    if b == nil then return false, "no Boss stands" end
    local function near()
        local n = 0
        for _, u in ipairs(unitsOf(P.a, function(name) return name == DRAGON end)) do
            if Map.GetPlotDistance(u:GetX(), u:GetY(), b:GetX(), b:GetY()) == 1 then n = n + 1 end
        end
        return n
    end
    for _, plot in ipairs(adjacent(b:GetX(), b:GetY())) do
        if near() >= P.n then break end
        if freeLand(plot) then UnitManager.InitUnit(P.a, DRAGON, plot:GetX(), plot:GetY()) end
    end
    emit("dragons", "a", P.a, "adjacent", near(), "boss", b:GetID(), "bx", b:GetX(), "by", b:GetY())
    return near() > 0, "no free plot next to the Boss"
end

-- One line that must read the same before a save and after the load.
function CMD.snapshot()
    local p = Players[P.a]
    local parts = { "turn=" .. turnNow() }
    for _, k in ipairs(KEYS) do
        if k ~= "LEDGER_TURN" and k ~= "KEEP_TURN" then parts[#parts + 1] = k .. "=" .. fmt(getp(p, "TSOD_TALRONDE_" .. k)) end
    end
    local mon = {}
    for _, u in ipairs(monsters()) do mon[#mon + 1] = u:GetID() .. "@" .. u:GetX() .. "," .. u:GetY() .. ":" .. u:GetDamage() end
    parts[#parts + 1] = "monsters=" .. (#mon > 0 and table.concat(mon, ";") or "none")
    emit("snapshot", "text", table.concat(parts, "|"))
end

local name = P.cmd or "world"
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
