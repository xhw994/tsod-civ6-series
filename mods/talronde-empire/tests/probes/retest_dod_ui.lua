-- DoD probe, UI side (#71 #72 #73 #74 #75 #76 #77): the player requests and the screens read by retest_harness/drive/g5_dod.sh.
-- State: InGame. Status: probe, not yet run in game. Parameters: the driver puts "local RT = { cmd=.., a=.., id=.., s=.., kind=.., n=.. }" in front of the file.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame <file> --timeout 60 (drive/g5_dod.sh builds the file)
-- Output: TSODTL_PROBE rtdu part=<name> k=v ...; every command ends with "part=done cmd=.. ok=.. why=..". Values have spaces replaced by "_".
-- cmd=listen adds an Events.TeamVictory handler once per InGame state; it prints part=victory on its own.
local P = RT or {}
local TAG = "TSODTL_PROBE rtdu"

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
local function lp() return Game.GetLocalPlayer() end
local function me() return Players[lp()] end
local function city()
    if P.id ~= nil then return me():GetCities():FindID(P.id) end
    return me():GetCities():GetCapitalCity()
end
local TABLES = { unit = "Units", district = "Districts", building = "Buildings", project = "Projects" }
local PARAMS = { unit = "PARAM_UNIT_TYPE", district = "PARAM_DISTRICT_TYPE", building = "PARAM_BUILDING_TYPE", project = "PARAM_PROJECT_TYPE" }
local function row() return GameInfo[TABLES[P.kind]][P.s] end
local function currentName()
    local hash = city():GetBuildQueue():GetCurrentProductionTypeHash()
    for _, name in ipairs({ "Units", "Districts", "Buildings", "Projects" }) do
        local r = GameInfo[name][hash]
        if r ~= nil then return r.UnitType or r.DistrictType or r.BuildingType or r.ProjectType end
    end
    return "none"
end

local CMD = {}

-- n egg claims for city id, as the City Panel button sends them.
function CMD.claim()
    for _ = 1, P.n do
        UI.RequestPlayerOperation(lp(), PlayerOperations.EXECUTE_SCRIPT, { OnStart = "TSOD_TALRONDE_CLAIM_EGG", CityID = P.id })
    end
    emit("claim", "city", P.id, "sent", P.n)
end

-- The official build request for s (kind unit, district, building or project) in city id, in the first queue slot; a district takes the first legal plot.
function CMD.queue()
    local c, item = city(), row()
    local params = {}
    params[CityOperationTypes[PARAMS[P.kind]]] = item.Hash
    if P.kind == "district" then
        local result = CityManager.GetOperationTargets(c, CityOperationTypes.BUILD, params)
        local plots = result ~= nil and result[CityOperationResults.PLOTS] or nil
        if plots == nil or plots[1] == nil then return false, "no legal plot for " .. P.s end
        local plot = Map.GetPlotByIndex(plots[1])
        params[CityOperationTypes.PARAM_X], params[CityOperationTypes.PARAM_Y] = plot:GetX(), plot:GetY()
    end
    params[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_REPLACE_AT
    params[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = 0
    local can = c:GetBuildQueue():CanProduce(item.Hash, true) == true
    if can then CityManager.RequestOperation(c, CityOperationTypes.BUILD, params) end
    emit("queue", "item", P.s, "city", c:GetID(), "canProduce", can)
    return can, "the city cannot produce " .. P.s
end

-- What the city panel knows about s: CanProduce, the cost of a district, whether it stands, and the current production.
function CMD.show()
    local c, item = city(), row()
    local queue = c:GetBuildQueue()
    local cost, stands
    if P.kind == "district" then
        cost = queue:GetDistrictCost(item.Index)
        stands = c:GetDistricts():HasDistrict(item.Index, true)
    elseif P.kind == "building" then
        stands = c:GetBuildings():HasBuilding(item.Index)
    end
    emit("show", "item", P.s, "canProduce", queue:CanProduce(item.Hash, true) == true, "cost", cost, "stands", stands, "building", currentName(),
        "prereqTech", item.PrereqTech, "prereqCivic", item.PrereqCivic)
end

-- The gold patronage cost of every person of the timeline, for the local player and for player a (no leader discount: the two are equal).
function CMD.gp()
    local people = Game.GetGreatPeople()
    local n, same, differ = 0, 0, {}
    for _, entry in ipairs(people:GetTimeline()) do
        if entry.Individual ~= nil then
            local mine = people:GetPatronizeCost(lp(), entry.Individual, YieldTypes.GOLD)
            local other = people:GetPatronizeCost(P.a, entry.Individual, YieldTypes.GOLD)
            -- INT_MAX = the engine quotes no price to that player (nothing to compare)
            if mine < 2147483647 and other < 2147483647 then n = n + 1 end
            if mine == 2147483647 or other == 2147483647 then
            elseif mine == other then
                same = same + 1
            else
                differ[#differ + 1] = entry.Individual .. ":" .. mine .. "/" .. other
            end
        end
    end
    emit("gp", "n", n, "same", same, "differ", #differ > 0 and table.concat(differ, ",") or "none")
end

-- Whether the pause menu is open.
function CMD.menu()
    local c = ContextPtr:LookUpControl("/InGame/TopOptionsMenu")
    emit("menu", "open", c ~= nil and not c:IsHidden())
end

local SCREENS = { greatpeople = "LaunchBar_OpenGreatPeoplePopup", techtree = "LaunchBar_RaiseTechTree", civics = "LaunchBar_RaiseCivicsTree",
    culture = "PartialScreenHooks_OpenWorldRankingsCulture", rankings = "PartialScreenHooks_OpenWorldRankings", timeline = "PrideMoments_ToggleTimeline", intel = "DiplomacyRibbon_OpenDiplomacyActionView" }
function CMD.screen()
    LuaEvents[SCREENS[P.s]](P.a)
    emit("screen", "s", P.s)
end

-- Relics in the slots of the buildings of player b's capital, as the ledger reads them.
function CMD.relicslot()
    local c = Players[P.b]:GetCities():GetCapitalCity()
    local buildings, relics, slots = c:GetBuildings(), 0, 0
    for r in GameInfo.Building_GreatWorks() do
        local index = GameInfo.Buildings[r.BuildingType] and GameInfo.Buildings[r.BuildingType].Index
        if index ~= nil and buildings:HasBuilding(index) then
            for slot = 0, (buildings:GetNumGreatWorkSlots(index) or 0) - 1 do
                slots = slots + 1
                local work = buildings:GetGreatWorkInSlot(index, slot)
                if work ~= nil and work >= 0 then
                    local row2 = GameInfo.GreatWorks[buildings:GetGreatWorkTypeFromIndex(work)]
                    if row2 ~= nil and row2.GreatWorkObjectType == "GREATWORKOBJECT_RELIC" then relics = relics + 1 end
                end
            end
        end
    end
    emit("relicslot", "b", P.b, "slots", slots, "relics", relics)
end

-- The two ceremony moments in the timeline data.
function CMD.moments()
    local names = { start = Locale.Lookup("LOC_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START_NAME"),
        ["end"] = Locale.Lookup("LOC_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END_NAME") }
    local found = { start = 0, ["end"] = 0 }
    for _, m in ipairs(Game.GetHistoryManager():GetAllMomentsData(lp(), 1)) do
        local info = GameInfo.Moments[m.Type]
        if info ~= nil and info.MomentType == "MOMENT_BUILDING_CONSTRUCTED_FIRST_UNIQUE" then
            for key, name in pairs(names) do
                if tostring(m.InstanceDescription):find(name, 1, true) then
                    found[key] = found[key] + 1
                    emit("moment", "which", key, "turn", m.Turn, "eraScore", m.EraScore, "text", tostring(m.InstanceDescription):sub(1, 90))
                end
            end
        end
    end
    emit("moments", "start", found.start, "ended", found["end"])
end

function CMD.loyalty()
    local min, n, parts = nil, 0, {}
    for _, c in me():GetCities():Members() do
        local ci = c:GetCulturalIdentity()
        local perTurn = ci:GetLoyaltyPerTurn()
        n = n + 1
        if min == nil or perTurn < min then min = perTurn end
        parts[#parts + 1] = c:GetID() .. ":" .. fmt(ci:GetLoyalty()) .. "/" .. fmt(perTurn)
    end
    emit("loyalty", "cities", n, "minPerTurn", min, "all", table.concat(parts, ","))
end

-- The first military slot takes Discipline.
function CMD.policy()
    local culture, policy = me():GetCulture(), GameInfo.Policies["POLICY_DISCIPLINE"]
    for i = 0, culture:GetNumPolicySlots() - 1 do
        local slotType = GameInfo.GovernmentSlots[culture:GetSlotType(i)]
        if slotType ~= nil and slotType.GovernmentSlotType == "SLOT_MILITARY" then
            culture:RequestPolicyChanges({ i }, { [i] = policy.Hash })
            if not culture:IsPolicyActive(policy.Index) then pcall(function() culture:RequestEnactPolicy(policy.Hash, i) end) end
            emit("policy", "slot", i, "active", culture:IsPolicyActive(policy.Index))
            return true
        end
    end
    return false, "no military slot"
end

function CMD.inject()
    local u = me():GetUnits():FindID(P.id)
    if u == nil then return false, "the UI does not list unit " .. tostring(P.id) end
    UI.SelectUnit(u)
    local params = {}
    params[UnitCommandTypes.PARAM_NAME] = "TSOD_TALRONDE_INJECT_STIMULANT"
    UnitManager.RequestCommand(u, UnitCommandTypes.EXECUTE_SCRIPT, params)
    emit("inject", "id", P.id)
end

local function barbarianBoss()
    for _, v in ipairs(PlayerManager.GetAliveBarbarianIDs()) do
        local pid = type(v) == "number" and v or v:GetID()
        for _, u in Players[pid]:GetUnits():Members() do
            local r = GameInfo.Units[u:GetType()]
            if u:GetX() >= 0 and r ~= nil and r.UnitType:find("DERANGED_DRAGON", 1, true) then return u end
        end
    end
end

local function barbarianUnit(id)
    for _, v in ipairs(PlayerManager.GetAliveBarbarianIDs()) do
        local pid = type(v) == "number" and v or v:GetID()
        local u = Players[pid]:GetUnits():FindID(id)
        if u ~= nil then return u end
    end
end

-- The combat preview of unit id of player p (else the local one) against barbarian unit t (else the Boss): both strengths and the modifier lines the preview lists.
function CMD.sim()
    local attacker = Players[P.p or lp()]:GetUnits():FindID(P.id)
    local target = P.t == nil and barbarianBoss() or barbarianUnit(P.t)
    if attacker == nil or target == nil then return false, attacker == nil and "the UI does not list the unit" or "no target in the UI" end
    local result = CombatManager.SimulateAttackVersus(attacker:GetComponentID(), target:GetComponentID())
    local function side(key)
        local s = result[key]
        local lines = {}
        for _, kind in ipairs({ "PREVIEW_TEXT_MODIFIER", "PREVIEW_TEXT_PROMOTION", "PREVIEW_TEXT_OPPONENT", "PREVIEW_TEXT_HEALTH", "PREVIEW_TEXT_DEFENSES" }) do
            local list = s[CombatResultParameters[kind]]
            if type(list) == "table" then
                for _, line in ipairs(list) do lines[#lines + 1] = Locale.Lookup(line) end
            end
        end
        local strength = (s[CombatResultParameters.COMBAT_STRENGTH] or 0) + (s[CombatResultParameters.STRENGTH_MODIFIER] or 0)
        return strength, table.concat(lines, ";")
    end
    local a, aText = side(CombatResultParameters.ATTACKER)
    local d, dText = side(CombatResultParameters.DEFENDER)
    local function has(text, tag) return text:find(Locale.Lookup(tag), 1, true) ~= nil end
    emit("sim", "attacker", P.id, "target", target:GetID(), "a", a, "d", d, "net", a - d,
        "stimulant", has(aText, "LOC_ABILITY_TSOD_TALRONDE_STIMULANT_NAME"), "discipline", has(aText, "LOC_POLICY_DISCIPLINE_NAME"),
        "offsetLine", has(aText, "LOC_ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET_NAME"), "aLines", aText:sub(1, 160), "dLines", dText:sub(1, 160))
end

-- Whether apostle id can convert the barbarians beside it, as the unit panel button asks.
local function convertOperation()
    local u = me():GetUnits():FindID(P.id)
    if u == nil then return nil end
    UI.SelectUnit(u)
    local hash = GameInfo.UnitOperations["UNITOPERATION_CONVERT_BARBARIANS"].Hash
    return u, hash, UnitManager.CanStartOperation(u, hash, nil, {}) == true
end

function CMD.canconvert()
    local u, _, can = convertOperation()
    if u == nil then return false, "the UI does not list the apostle" end
    emit("canconvert", "apostle", P.id, "can", can)
end

-- Apostle id converts, as the unit panel button does.
function CMD.convert()
    local u, hash, can = convertOperation()
    if u == nil then return false, "the UI does not list the apostle" end
    if can then UnitManager.RequestOperation(u, hash, {}) end
    emit("convert", "apostle", P.id, "canStart", can)
end

-- A move order for unit id to (x, y), as a right click sends it.
function CMD.move()
    local u = me():GetUnits():FindID(P.id)
    if u == nil then return false, "the UI does not list unit " .. tostring(P.id) end
    UI.SelectUnit(u)
    local params = {}
    params[UnitOperationTypes.PARAM_X], params[UnitOperationTypes.PARAM_Y] = P.x, P.y
    local ok, can = pcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, params)
    if ok and can then UnitManager.RequestOperation(u, UnitOperationTypes.MOVE_TO, params) end
    emit("move", "id", P.id, "x", P.x, "y", P.y, "can", ok and can)
    return ok and can, "the move cannot start"
end

-- Takes Discipline out of the slots of the local player through the government screen's request.
function CMD.unpolicy()
    local culture, policy = me():GetCulture(), GameInfo.Policies["POLICY_DISCIPLINE"]
    for i = 0, culture:GetNumPolicySlots() - 1 do
        if culture:GetSlotPolicy(i) == policy.Index then culture:RequestPolicyChanges({ i }, {}) end
    end
    emit("unpolicy", "active", culture:IsPolicyActive(policy.Index))
end

function CMD.space()
    local project = GameInfo.Projects[P.s]
    local c = city()
    local queue = c:GetBuildQueue()
    emit("space", "item", P.s, "turn", Game.GetCurrentGameTurn(), "progress", queue:GetProjectProgress(project.Index), "cost", queue:GetProjectCost(project.Index),
        "production", c:GetYield(YieldTypes.PRODUCTION), "building", currentName(), "advanced", me():GetStats():GetNumProjectsAdvanced(project.Index))
end

function CMD.reveal()
    local vis, n = PlayersVisibility[lp()], 0
    local total = Map.GetPlotCount()
    for i = 0, total - 1 do
        local plot = Map.GetPlotByIndex(i)
        if vis:IsRevealed(plot:GetX(), plot:GetY()) then n = n + 1 end
    end
    emit("reveal", "revealed", n, "total", total)
end

function CMD.points()
    local s = me():GetStats()
    emit("points", "turn", Game.GetCurrentGameTurn(), "points", s:GetScienceVictoryPoints(), "needed", s:GetScienceVictoryPointsTotalNeeded(),
        "perTurn", s:GetScienceVictoryPointsPerTurn())
end

function CMD.listen()
    if TSODTL_RT_DOD_LISTENING then
        emit("listen", "added", false)
        return
    end
    TSODTL_RT_DOD_LISTENING = true
    Events.TeamVictory.Add(function(team, victory)
        local r = GameInfo.Victories[victory]
        emit("victory", "team", team, "myTeam", me():GetTeam(), "type", r and r.VictoryType or victory, "turn", Game.GetCurrentGameTurn())
    end)
    emit("listen", "added", true)
end

-- Tourism of the local player and what the culture screen shows toward player a (branch nation) and b (no branch).
function CMD.tourism()
    local mine, culture, diplomacy = me(), me():GetCulture(), me():GetDiplomacy()
    emit("tourism", "turn", Game.GetCurrentGameTurn(), "perTurn", mine:GetStats():GetTourism(), "fromA", culture:GetTouristsFrom(P.a), "fromB", culture:GetTouristsFrom(P.b),
        "openA", diplomacy:HasOpenBordersFrom(P.a), "openB", diplomacy:HasOpenBordersFrom(P.b), "routes", mine:GetTrade():GetNumOutgoingRoutes(),
        "tipA", tostring(culture:GetTouristsFromTooltip(P.a)):sub(1, 200), "tipB", tostring(culture:GetTouristsFromTooltip(P.b)):sub(1, 200))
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
