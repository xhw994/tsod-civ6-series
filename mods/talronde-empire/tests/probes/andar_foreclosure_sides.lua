-- Full Recovery confined to the defaulting nation (#75): stages the fight and reads what Scripts/TsoDTL_Andar.lua and Core/TsoDTL_Andar.sql leave behind.
-- State: GameCore_Tuner; cmd=sim, cmd=step and cmd=move run in InGame (the combat preview, requests of the local player). Status: probe, not yet run in game.
-- Parameters: drive/foreclosure_drive.sh puts "local RT = { cmd=.., a=.., d=.., t=.., .. }" in front of the file: a = Andar, d = the debtor, t = a third major.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run <state> <file> --timeout 60
-- Output: TSODTL_PROBE fcs part=<name> k=v ...; every command ends with "part=done cmd=.. ok=.. why=..". Values have spaces replaced by "_".
-- Test units carry the unit property TSODTL_FCS = role: a1 (attacks), a2 (next to the debtor's City Center), a3 (archer), d1 (debtor), t1 (third).
local P = RT or {}
local TAG = "TSODTL_PROBE fcs"
local MARK = "TSODTL_FCS"
local BONUS, PENALTY = "ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE", "ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED"
local DEBTOR_HERE, CREDITOR_HERE = "TSOD_TALRONDE_ANDAR_DEBTOR_HERE", "TSOD_TALRONDE_ANDAR_CREDITOR_HERE"
local ROLES = { "a1", "a2", "a3", "d1", "t1" }

local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    local text = tostring(v):gsub("[ \t\r\n]", "_")
    return text == "" and "none" or text
end
local function emit(part, ...)
    local parts, a, n = { "part=" .. part }, { ... }, select("#", ...)
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end

local function getp(o, key) return (o:GetProperty(key)) end
local function majors()
    local ids = {}
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do ids[#ids + 1] = player:GetID() end
    return ids
end
local function capital(pid)
    local cities = Players[pid]:GetCities()
    local c = cities:GetCapitalCity()
    if c == nil then
        for _, city in cities:Members() do return city end
    end
    return c
end
local function unitsOf(pid)
    local list = {}
    for _, u in Players[pid]:GetUnits():Members() do
        if u:GetX() >= 0 then list[#list + 1] = u end
    end
    return list
end
local function find(role)
    for _, pid in ipairs(majors()) do
        for _, u in ipairs(unitsOf(pid)) do
            if getp(u, MARK) == role then return u, pid end
        end
    end
end
local function count(u, ability) return u:GetAbility():GetAbilityCount(ability) or 0 end
local function markAt(x, y, key)
    local plot = Map.GetPlot(x, y)
    return plot ~= nil and (getp(plot, key) or 0) or 0
end
-- every marked plot of the map, as "x,y" joined by ';'
local function scan(key)
    local w, h = Map.GetGridSize()
    local list = {}
    for i = 0, w * h - 1 do
        local plot = Map.GetPlotByIndex(i)
        if plot ~= nil and (getp(plot, key) or 0) >= 1 then list[#list + 1] = plot:GetX() .. "," .. plot:GetY() end
    end
    return table.concat(list, ";")
end
local function freeLand(plot)
    return plot ~= nil and not plot:IsWater() and not plot:IsMountain() and not plot:IsImpassable() and not plot:IsCity() and plot:GetUnitCount() == 0
end
local function landAround(cx, cy, radius)
    local list = {}
    for dx = -radius, radius do
        for dy = -radius, radius do
            local plot = Map.GetPlotXYWithRangeCheck(cx, cy, dx, dy, radius)
            if plot ~= nil and freeLand(plot) then list[#list + 1] = plot end
        end
    end
    table.sort(list, function(a, b)
        local da, db = Map.GetPlotDistance(cx, cy, a:GetX(), a:GetY()), Map.GetPlotDistance(cx, cy, b:GetX(), b:GetY())
        if da ~= db then return da < db end
        return a:GetIndex() < b:GetIndex()
    end)
    return list
end
local function neighbours(plot, used)
    local list = {}
    for dir = 0, 5 do
        local q = Map.GetAdjacentPlot(plot:GetX(), plot:GetY(), dir)
        if freeLand(q) and not used[q:GetIndex()] then list[#list + 1] = q end
    end
    return list
end
local function place(pid, unitType, plot, role)
    local ok, u = pcall(UnitManager.InitUnit, pid, unitType, plot:GetX(), plot:GetY())
    if not ok or u == nil then return nil end
    if u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY() then pcall(UnitManager.Kill, u) return nil end
    u:SetProperty(MARK, role)
    pcall(UnitManager.RestoreMovement, u)
    return u
end
local function centerDistrict(city)
    for _, d in Players[city:GetOwner()]:GetDistricts():Members() do
        if d:GetX() == city:GetX() and d:GetY() == city:GetY() then return d end
    end
end

-- The attack group: plots p (a1), p1 (d1), p2 (t1), p3 (a3, within 2 of p1) and q (d1's destination), unowned land first.
local function ground(cap)
    for _, unowned in ipairs({ true, false }) do
        for _, p in ipairs(landAround(cap:GetX(), cap:GetY(), 7)) do
            local near = neighbours(p, {})
            if (not unowned or p:GetOwner() == -1) and #near >= 2 then
                local p1, p2 = near[1], near[2]
                local used = { [p:GetIndex()] = true, [p1:GetIndex()] = true, [p2:GetIndex()] = true }
                local q
                -- a destination away from a1 first, so no zone of control stops the move
                for _, c in ipairs(neighbours(p1, used)) do
                    if q == nil or Map.GetPlotDistance(c:GetX(), c:GetY(), p:GetX(), p:GetY()) > 1 then q = c end
                end
                if q ~= nil then
                    used[q:GetIndex()] = true
                    for _, p3 in ipairs(landAround(p1:GetX(), p1:GetY(), 2)) do
                        if not used[p3:GetIndex()] then return p, p1, p2, p3, q end
                    end
                end
            end
        end
    end
end

local CMD = {}

function CMD.world()
    for _, id in ipairs(majors()) do
        local c = capital(id)
        emit("player", "id", id, "leader", PlayerConfigurations[id]:GetLeaderTypeName(), "cx", c and c:GetX(), "cy", c and c:GetY())
    end
    local known = GameInfo.UnitAbilities[BONUS] ~= nil and GameInfo.UnitAbilities[PENALTY] ~= nil
    emit("world", "turn", Game.GetCurrentGameTurn(), "local", Game.GetLocalPlayer(), "abilities", known)
    return known, "the abilities are not in the database: deploy the current build"
end

function CMD.setup()
    for _, other in ipairs({ P.d, P.t }) do
        Players[P.a]:GetDiplomacy():SetHasMet(other)
        Players[other]:GetDiplomacy():SetHasMet(P.a)
    end
    local capA, capD = capital(P.a), capital(P.d)
    if capA == nil or capD == nil then return false, "a capital is missing" end
    -- the test units of an earlier try go, and the debtor's City Center keeps no garrison
    for _, pid in ipairs(majors()) do
        for _, u in ipairs(unitsOf(pid)) do
            if getp(u, MARK) ~= nil or (pid == P.d and u:GetX() == capD:GetX() and u:GetY() == capD:GetY()) then pcall(UnitManager.Kill, u) end
        end
    end
    local p, p1, p2, p3, q = ground(capA)
    if p == nil then return false, "no free ground near the capital of Andar" end
    local placed = {
        a1 = place(P.a, "UNIT_WARRIOR", p, "a1"), d1 = place(P.d, "UNIT_WARRIOR", p1, "d1"),
        t1 = place(P.t, "UNIT_WARRIOR", p2, "t1"), a3 = place(P.a, "UNIT_ARCHER", p3, "a3"),
    }
    for _, c in ipairs(landAround(capD:GetX(), capD:GetY(), 3)) do
        placed.a2 = place(P.a, "UNIT_WARRIOR", c, "a2")
        if placed.a2 ~= nil then break end
    end
    for _, role in ipairs(ROLES) do
        if placed[role] == nil then return false, "unit " .. role .. " was not placed" end
    end
    emit("units", "a1", placed.a1:GetID(), "a2", placed.a2:GetID(), "a3", placed.a3:GetID(), "d1", placed.d1:GetID(), "t1", placed.t1:GetID(),
        "p1x", p1:GetX(), "p1y", p1:GetY(), "qx", q:GetX(), "qy", q:GetY(), "cx", capD:GetX(), "cy", capD:GetY(),
        "a2distance", Map.GetPlotDistance(placed.a2:GetX(), placed.a2:GetY(), capD:GetX(), capD:GetY()))
end

-- An open loan of 30 turns in Andar's ledger, in the script's own encoding (debtor, enacted, term, principal, eligible, per turn, state, pool, slice).
function CMD.loan()
    local a = Players[P.a]
    a:SetProperty("TSOD_TALRONDE_DEBTS_1", table.concat({ P.d, Game.GetCurrentGameTurn(), 30, 300, 300, 15, 0, 0, 0 }, ","))
    a:SetProperty("TSOD_TALRONDE_DEBTS", 1)
    emit("loan", "a", P.a, "d", P.d, "turn", Game.GetCurrentGameTurn())
end

function CMD.war()
    local diplomacy = Players[P.by]:GetDiplomacy()
    if not diplomacy:IsAtWarWith(P.o) then diplomacy:DeclareWarOn(P.o, WarTypes.SURPRISE_WAR, true) end
    emit("war", "by", P.by, "o", P.o, "atWar", diplomacy:IsAtWarWith(P.o))
    return diplomacy:IsAtWarWith(P.o), "the declaration did not take"
end

function CMD.peace()
    local diplomacy = Players[P.a]:GetDiplomacy()
    if diplomacy:IsAtWarWith(P.d) then pcall(function() diplomacy:MakePeaceWith(P.d) end) end
    emit("peace", "atWar", diplomacy:IsAtWarWith(P.d), "turn", Game.GetCurrentGameTurn())
end

function CMD.read()
    local a = Players[P.a]
    local entries = {}
    local n = tonumber(getp(a, "TSOD_TALRONDE_DEBTS")) or 0
    for i = 1, n do
        local fields = {}
        for field in tostring(getp(a, "TSOD_TALRONDE_DEBTS_" .. i)):gmatch("[^,]+") do fields[#fields + 1] = field end
        entries[#entries + 1] = tostring(fields[1]) .. ":" .. (fields[7] == "1" and "default" or "open")
    end
    emit("ledger", "count", n, "entries", table.concat(entries, ","), "war", a:GetDiplomacy():IsAtWarWith(P.d))
    for _, role in ipairs(ROLES) do
        local u = find(role)
        if u ~= nil then
            emit("unit", "role", role, "id", u:GetID(), "x", u:GetX(), "y", u:GetY(), "bonus", count(u, BONUS), "penalty", count(u, PENALTY),
                "debtor", markAt(u:GetX(), u:GetY(), DEBTOR_HERE), "creditor", markAt(u:GetX(), u:GetY(), CREDITOR_HERE))
        end
    end
    local c = capital(P.d)
    if c ~= nil then
        emit("city", "x", c:GetX(), "y", c:GetY(), "debtor", markAt(c:GetX(), c:GetY(), DEBTOR_HERE), "creditor", markAt(c:GetX(), c:GetY(), CREDITOR_HERE))
    end
    emit("marks", "debtor", scan(DEBTOR_HERE), "creditor", scan(CREDITOR_HERE))
    emit("lists", "debtorPlots", getp(a, "TSOD_TALRONDE_ANDAR_DEBTOR_PLOTS"), "creditorPlots", getp(a, "TSOD_TALRONDE_ANDAR_CREDITOR_PLOTS"),
        "foreclosed", getp(a, "TSOD_TALRONDE_ANDAR_FORECLOSED"))
    local bonus, penalty = 0, 0
    for _, pid in ipairs(majors()) do
        for _, u in ipairs(unitsOf(pid)) do
            if count(u, BONUS) > 0 then bonus = bonus + 1 end
            if count(u, PENALTY) > 0 then penalty = penalty + 1 end
        end
    end
    emit("abilities", "bonusUnits", bonus, "penaltyUnits", penalty)
end

function CMD.plot()
    emit("plot", "x", P.x, "y", P.y, "debtor", markAt(P.x, P.y, DEBTOR_HERE), "creditor", markAt(P.x, P.y, CREDITOR_HERE))
end

-- The engine's own strength of unit att against unit def, or against the debtor capital's City Center (def=city).
function CMD.sim()
    local att = find(P.att)
    local target
    if P.def == "city" then
        local c = capital(P.d)
        target = c ~= nil and centerDistrict(c) or nil
    else
        target = find(P.def)
    end
    if att == nil or target == nil then return false, att == nil and "attacker gone" or "target gone" end
    local args = { att:GetComponentID(), target:GetComponentID() }
    if P.ranged == 1 then args[3] = CombatTypes.RANGED end
    local ok, result = pcall(CombatManager.SimulateAttackVersus, unpack(args))
    if not ok or type(result) ~= "table" then return false, "no simulation: " .. tostring(result):sub(1, 80) end
    local function side(key)
        local s = result[key]
        local lines = {}
        local list = s[CombatResultParameters.PREVIEW_TEXT_MODIFIER]
        if type(list) == "table" then
            for _, line in ipairs(list) do
                local found, text = pcall(function() return Locale.Lookup(line) end)
                lines[#lines + 1] = tostring(found and text or line)
            end
        end
        return (s[CombatResultParameters.COMBAT_STRENGTH] or 0) + (s[CombatResultParameters.STRENGTH_MODIFIER] or 0), table.concat(lines, ";"):sub(1, 200)
    end
    local a, aLines = side(CombatResultParameters.ATTACKER)
    local d, dLines = side(CombatResultParameters.DEFENDER)
    emit("sim", "att", P.att, "def", P.def, "ranged", P.ranged or 0, "aEff", a, "dEff", d, "aLines", aLines, "dLines", dLines)
end

-- Sets the ability count of a test unit, to read the same attack with and without it.
function CMD.ab()
    local u = find(P.role)
    if u == nil then return false, "unit gone" end
    local name = P.name == "bonus" and BONUS or PENALTY
    local old = count(u, name)
    if old ~= P.n then u:GetAbility():ChangeAbilityCount(name, P.n - old) end
    emit("ab", "role", P.role, "name", P.name, "old", old, "now", count(u, name))
end

function CMD.setlocal()
    PlayerManager.SetLocalPlayerAndObserver(P.p)
    emit("local", "id", Game.GetLocalPlayer())
    return Game.GetLocalPlayer() == P.p, "the local player did not change"
end

function CMD.restore()
    local u = find(P.role)
    if u == nil then return false, "unit gone" end
    UnitManager.RestoreMovement(u)
    emit("restore", "role", P.role, "moves", u:GetMovesRemaining())
end

-- InGame: the official move request for unit id of the local player.
function CMD.move()
    local u = Players[Game.GetLocalPlayer()]:GetUnits():FindID(P.id)
    if u == nil then return false, "unit " .. tostring(P.id) .. " is not the local player's" end
    local params = {}
    params[UnitOperationTypes.PARAM_X], params[UnitOperationTypes.PARAM_Y] = P.x, P.y
    if UnitOperationMoveModifiers ~= nil then
        params[UnitOperationTypes.PARAM_MODIFIERS] = UnitOperationMoveModifiers.MOVE_IGNORE_UNEXPLORED_DESTINATION
    end
    local can = UnitManager.CanStartOperation(u, UnitOperationTypes.MOVE_TO, nil, params) == true
    if can then UnitManager.RequestOperation(u, UnitOperationTypes.MOVE_TO, params) end
    emit("move", "id", P.id, "x", P.x, "y", P.y, "canStart", can, "moves", u:GetMovesRemaining())
    return can, "the move cannot start"
end

-- InGame: the local player's test unit takes one real step onto a neighbouring plot it reaches this turn (the request of a longer
-- move is dropped without a word).
function CMD.step()
    local u = find(P.role)
    if u == nil then return false, "unit gone" end
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(u:GetX(), u:GetY(), d)
        if plot ~= nil and not plot:IsWater() and not plot:IsImpassable() and plot:GetUnitCount() == 0 then
            local params = {}
            params[UnitOperationTypes.PARAM_X], params[UnitOperationTypes.PARAM_Y] = plot:GetX(), plot:GetY()
            local _, turns = UnitManager.GetMoveToPath(u, plot:GetIndex())
            if turns ~= nil and turns[#turns] == 1 and UnitManager.CanStartOperation(u, UnitOperationTypes.MOVE_TO, nil, params) == true then
                UnitManager.RequestOperation(u, UnitOperationTypes.MOVE_TO, params)
                emit("step", "role", P.role, "fromx", u:GetX(), "fromy", u:GetY(), "x", plot:GetX(), "y", plot:GetY())
                return
            end
        end
    end
    return false, "no neighbouring plot is reachable this turn"
end

local run = CMD[P.cmd]
if run == nil then
    emit("done", "cmd", P.cmd, "ok", false, "why", "unknown command")
else
    local ok, result, why = pcall(run)
    if not ok then
        emit("done", "cmd", P.cmd, "ok", false, "why", tostring(result):sub(1, 120))
    else
        emit("done", "cmd", P.cmd, "ok", result ~= false, "why", result == false and why or "-")
    end
end
