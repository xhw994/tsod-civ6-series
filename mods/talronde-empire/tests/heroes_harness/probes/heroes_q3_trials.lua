-- Q3 probe B (#79): like-for-like melee trials, orders given by drive/q3_trials.sh. State: GameCore_Tuner. CMD: init | setup ARG={who=, n=}
-- | result | clear. who: body | warrior | crossbow | sword (--probe-units builds). n 7-9 are lethal (enemy damage 90), the others not.
local cmd, arg = CMD or 'init', ARG
CMD, ARG = nil, nil
local function say(text) print('TSODTL_PROBE heroes q3tr ' .. text) end
local KEY = 'TSOD_TALRONDE_HEROES_PROBE_'
local pid = Game.GetLocalPlayer()
local player = Players[pid]
local TYPES = { warrior = 'UNIT_WARRIOR', crossbow = 'UNIT_CROSSBOWMAN', sword = 'UNIT_SWORDSMAN' }
local ORDER = { 'body', 'warrior', 'crossbow', 'sword' }
local PAIRS = 3

local function get(key) return player:GetProperty(KEY .. key) end
local function set(key, value) player:SetProperty(KEY .. key, value) end
local function record(key) return player:GetProperty('TSOD_TALRONDE_MELITA_' .. key) end
local function unitByID(id) return id ~= nil and player:GetUnits():FindID(id) or nil end
local function at(unit) return unit:GetX() .. ',' .. unit:GetY() end
local function plotAt(index) return index ~= nil and Map.GetPlotByIndex(index) or nil end

local function subjectUnit(who)
    if who == 'body' then return unitByID(record('BODY')) end
    return unitByID(get('TRIAL_' .. who))
end

local function otherMajor()
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        if p:GetID() ~= pid then return p end
    end
end

local function create(ownerID, typeName, x, y)
    local unit = UnitManager.InitUnit(ownerID, typeName, x, y)
    if unit ~= nil then unit:SetProperty(KEY .. 'UNIT', 1) end
    return unit
end

local function clearEnemy()
    local ownerID, enemyID = get('ENEMY_OWNER'), get('ENEMY')
    local enemy = enemyID ~= nil and Players[ownerID]:GetUnits():FindID(enemyID) or nil
    if enemy ~= nil then UnitManager.Kill(enemy) end
end

local function park(who)
    local unit, plot = subjectUnit(who), plotAt(get('PARK_' .. who))
    if unit ~= nil and plot ~= nil then UnitManager.PlaceUnit(unit, plot:GetX(), plot:GetY()) end
end

local function isOpen(plot)
    return plot ~= nil and not plot:IsWater() and not plot:IsImpassable() and not plot:IsHills() and plot:GetFeatureType() == -1
        and plot:GetDistrictType() == -1 and #(Units.GetUnitsInPlot(plot) or {}) == 0
end

-- Three attacker/target pairs and four parking tiles, flat and open, three tiles apart and away from every unit.
local function pickTiles()
    local units = {}
    for _, ownerID in ipairs(PlayerManager.GetAliveIDs()) do
        for _, unit in Players[ownerID]:GetUnits():Members() do units[#units + 1] = unit end
    end
    local city, chosen, list = player:GetCities():GetCapitalCity(), {}, {}
    local function far(plot, others, gap)
        for _, other in ipairs(others) do
            if Map.GetPlotDistance(plot:GetX(), plot:GetY(), other:GetX(), other:GetY()) < gap then return false end
        end
        return true
    end
    local function free(plot) return isOpen(plot) and far(plot, units, 3) and far(plot, chosen, 3) end
    for i = 0, Map.GetPlotCount() - 1 do
        local plot = Map.GetPlotByIndex(i)
        local distance = Map.GetPlotDistance(plot:GetX(), plot:GetY(), city:GetX(), city:GetY())
        if distance >= 2 and distance <= 16 and isOpen(plot) then list[#list + 1] = { plot = plot, distance = distance, index = i } end
    end
    table.sort(list, function(a, b) return a.distance < b.distance or a.distance == b.distance and a.index < b.index end)
    local found, parks = {}, {}
    for _, entry in ipairs(list) do
        local from = entry.plot
        if #found < PAIRS and free(from) then
            for d = 0, 5 do
                local to = Map.GetAdjacentPlot(from:GetX(), from:GetY(), d)
                if free(to) then
                    found[#found + 1] = { from = from, to = to }
                    chosen[#chosen + 1], chosen[#chosen + 2] = from, to
                    break
                end
            end
        end
    end
    for _, entry in ipairs(list) do
        if #parks < #ORDER and free(entry.plot) then
            parks[#parks + 1], chosen[#chosen + 1] = entry.plot, entry.plot
        end
    end
    return found, parks
end

local CMDS = {}
function CMDS.init()
    local body = unitByID(record('BODY'))
    if body == nil or record('FORM') ~= 2 then return say('abort: switch Melita to the dragon first') end
    local other = otherMajor():GetID()
    if not player:GetDiplomacy():IsAtWarWith(other) then
        player:GetDiplomacy():SetHasMet(other)                      -- a war on an unmet player can fail silently
        Players[other]:GetDiplomacy():SetHasMet(pid)
        player:GetDiplomacy():DeclareWarOn(other, WarTypes.SURPRISE_WAR, true)
    end
    clearEnemy()
    local found, parks = pickTiles()
    if #found < PAIRS or #parks < #ORDER then return say('abort: pairs=' .. #found .. ' parks=' .. #parks .. ', not enough open tiles near the capital') end
    for i, pair in ipairs(found) do
        set('PAIR_' .. i .. '_FROM', pair.from:GetIndex())
        set('PAIR_' .. i .. '_TO', pair.to:GetIndex())
        say('pair ' .. i .. ' from=' .. pair.from:GetX() .. ',' .. pair.from:GetY() .. ' to=' .. pair.to:GetX() .. ',' .. pair.to:GetY())
    end
    for i, who in ipairs(ORDER) do
        set('PARK_' .. who, parks[i]:GetIndex())
        say('park ' .. who .. '=' .. parks[i]:GetX() .. ',' .. parks[i]:GetY())
    end
    say('init war with=' .. other)
end

function CMDS.setup()
    local who, n = arg.who, arg.n
    local pair = (n - 1) % PAIRS + 1
    local from, to = plotAt(get('PAIR_' .. pair .. '_FROM')), plotAt(get('PAIR_' .. pair .. '_TO'))
    if from == nil or to == nil then return say('abort: no tiles, run init') end
    clearEnemy()
    -- The hero leaves the tile: B compares the units without a stack.
    local hero, body = unitByID(record('HERO')), unitByID(record('BODY'))
    if hero ~= nil and body ~= nil and hero:GetID() ~= body:GetID() then
        local city = player:GetCities():GetCapitalCity()
        UnitManager.PlaceUnit(hero, city:GetX(), city:GetY())
    end
    for _, other in ipairs(ORDER) do
        if other ~= who then park(other) end
    end
    local unit = subjectUnit(who)
    if unit == nil and who ~= 'body' then
        local plot = plotAt(get('PARK_' .. who))
        unit = create(pid, TYPES[who], plot:GetX(), plot:GetY())
        if unit ~= nil then set('TRIAL_' .. who, unit:GetID()) end
    end
    if unit == nil then return say('abort: no unit for ' .. who) end
    for _, plot in ipairs({ from, to }) do
        for _, there in ipairs(Units.GetUnitsInPlot(plot) or {}) do
            if there:GetOwner() ~= pid or there:GetID() ~= unit:GetID() then
                return say('abort: tile ' .. plot:GetX() .. ',' .. plot:GetY() .. ' taken by owner=' .. there:GetOwner() .. ' id=' .. there:GetID())
            end
        end
    end
    UnitManager.PlaceUnit(unit, from:GetX(), from:GetY())
    if unit:GetX() ~= from:GetX() or unit:GetY() ~= from:GetY() then return say('abort: unit not placed, at=' .. at(unit)) end
    unit:SetDamage(0)
    UnitManager.RestoreMovement(unit)
    UnitManager.RestoreUnitAttacks(unit)
    local lethal = n >= 7 and n <= 9
    local ownerID = otherMajor():GetID()
    local enemy = create(ownerID, 'UNIT_WARRIOR', to:GetX(), to:GetY())
    if enemy == nil or enemy:GetX() ~= to:GetX() or enemy:GetY() ~= to:GetY() then return say('abort: enemy not placed') end
    enemy:SetDamage(lethal and 90 or 0)
    set('SUBJECT', who ~= 'body' and unit:GetID() or nil)
    set('TARGET', to:GetIndex())
    set('ENEMY', enemy:GetID())
    set('ENEMY_OWNER', ownerID)
    set('ENEMY_START', enemy:GetDamage())
    set('TRIAL_WHO', who)
    set('TRIAL_N', n)
    say('trial ready who=' .. who .. ' n=' .. n .. ' pair=' .. pair .. ' from=' .. at(unit) .. ' to=' .. at(enemy) .. ' lethal=' .. tostring(lethal)
        .. ' hero=' .. (hero and at(hero) or 'none'))
end

function CMDS.result()
    local who, n = get('TRIAL_WHO'), get('TRIAL_N')
    local unit = subjectUnit(who)
    local ownerID, enemyID = get('ENEMY_OWNER'), get('ENEMY')
    local enemy = enemyID ~= nil and Players[ownerID]:GetUnits():FindID(enemyID) or nil
    local start = get('ENEMY_START')
    local hit = enemy == nil or enemy:GetDamage() > start
    local hero = unitByID(record('HERO'))
    say('result who=' .. who .. ' n=' .. n .. ' at=' .. (unit and at(unit) or 'gone') .. ' moves=' .. (unit and unit:GetMovesRemaining() or '-')
        .. ' attacks=' .. (unit and unit:GetAttacksRemaining() or '-') .. ' damage=' .. (unit and unit:GetDamage() or '-')
        .. ' enemyDamage=' .. (enemy and enemy:GetDamage() or 'gone') .. ' start=' .. start .. ' hero=' .. (hero and at(hero) or 'none')
        .. ' ' .. (hit and 'HIT' or 'MISS'))
end

function CMDS.clear()
    clearEnemy()
    park(get('TRIAL_WHO'))
    say('cleared')
end

local handler = CMDS[cmd]
if handler == nil then return say('unknown cmd=' .. cmd) end
local ok, err = pcall(handler)
if not ok then say('cmd=' .. cmd .. ' error=' .. tostring(err)) end
