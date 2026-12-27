-- P3 (#79), Gameplay side: sets up and reads the form cycle of the local player's Melita. State: GameCore_Tuner. Run through drive/common.sh:
--   gp heroes_p3_gp.lua <CMD> [ARG]
-- CMD: state (default) | prep (monument in the capital) | finish (complete the capital's production) | foreign (body next to another major's city)
--      | enemy [ARG] (a warrior of another major next to the unit, with ARG damage) | war (declare on that major) | restore (movement and
--      attacks of the unit) | wound (body damage 99) | killbody (remove the body as if it died) | lethal (max damage on the body)
--      | lifespan ARG (hero's turns left) | era ARG (the first ARG era steps on the body, until the next sync)
--      | city (war, body next to that major's capital with its defences nearly gone; taking it removes a one-city player)
-- Q3 (RUN.txt 13): subject [TYPE] | stack TYPE|'HERO' | neighbor TYPE | unstack | restack | bare | dress | foe | back | units | clean
--      ("unit" is the probe unit of "subject", else the body; "enemy" and "city" lock the UI probes' target; quote a TYPE: "'UNIT_ARCHER'")
local cmd, arg = CMD or 'state', ARG
CMD, ARG = nil, nil
local function say(text) print('TSODTL_PROBE heroes p3 ' .. text) end

local KEY = 'TSOD_TALRONDE_HEROES_PROBE_'
-- After "foe" the local player is the enemy; the records stay with the Melita player until "back".
local pid = Game:GetProperty(KEY .. 'OWNER') or Game.GetLocalPlayer()
local player = Players[pid]
-- An unset property returns no value, not nil: extra parentheses before tostring.
local function prop(key) return player:GetProperty('TSOD_TALRONDE_MELITA_' .. key) end
local function unitOf(key)
    local id = prop(key)
    return id ~= nil and player:GetUnits():FindID(id) or nil
end
local hero, body = unitOf('HERO'), unitOf('BODY')
local function probed(key) return player:GetProperty(KEY .. key) end
local function record(key, value) player:SetProperty(KEY .. key, value) end
local subjectID = probed('SUBJECT')
local subject = body
if subjectID ~= nil then subject = player:GetUnits():FindID(subjectID) end

local ABILITIES = { 'ABILITY_TSOD_TALRONDE_MELITA_FORM_ENVOY', 'ABILITY_TSOD_TALRONDE_MELITA_FORM_DRAGON', 'ABILITY_TSOD_TALRONDE_MELITA_PARKED',
    'ABILITY_TSOD_TALRONDE_MELITA_DAZED' }
for i = 1, 8 do ABILITIES[#ABILITIES + 1] = 'ABILITY_TSOD_TALRONDE_MELITA_ERA_' .. i end

local function describe(label, unit)
    if unit == nil then return say(label .. '=nil') end
    local on = {}
    for _, name in ipairs(ABILITIES) do
        local n = unit:GetAbility():GetAbilityCount(name)
        if n ~= 0 then on[#on + 1] = name:gsub('ABILITY_TSOD_TALRONDE_MELITA_', '') .. ':' .. n end
    end
    say(label .. '=' .. unit:GetID() .. ' type=' .. GameInfo.Units[unit:GetType()].UnitType .. ' at=' .. unit:GetX() .. ',' .. unit:GetY()
        .. ' damage=' .. unit:GetDamage() .. ' moves=' .. unit:GetMovesRemaining() .. ' lifespan=' .. tostring((unit:GetProperty('LIFESPAN')))
        .. ' abilities=' .. table.concat(on, ','))
end

local function capital() return player:GetCities():GetCapitalCity() end

local function otherMajor()
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        if p:GetID() ~= pid then return p end
    end
end

local function freeLandAround(x, y)
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(x, y, d)
        if plot ~= nil and not plot:IsWater() and not plot:IsMountain() and #(Units.GetUnitsInPlot(plot) or {}) == 0 then return plot end
    end
end

local function at(unit) return unit:GetX() .. ',' .. unit:GetY() end
local function typeOf(unit) return GameInfo.Units[unit:GetType()].UnitType end
local function parked() return hero ~= nil and body ~= nil and hero:GetID() ~= body:GetID() end

-- Every unit the probes create carries a tag, so "clean" removes exactly those.
local function create(ownerID, typeName, x, y)
    local unit = UnitManager.InitUnit(ownerID, typeName, x, y)
    if unit ~= nil then unit:SetProperty(KEY .. 'UNIT', 1) end
    return unit
end

local function isOpen(plot)
    return plot ~= nil and not plot:IsWater() and not plot:IsImpassable() and not plot:IsHills() and plot:GetFeatureType() == -1
        and plot:GetDistrictType() == -1 and #(Units.GetUnitsInPlot(plot) or {}) == 0
end

-- The open flat tile nearest the capital with two open neighbours and no unit within two tiles.
local function freeSite()
    local units = {}
    for _, ownerID in ipairs(PlayerManager.GetAliveIDs()) do
        for _, unit in Players[ownerID]:GetUnits():Members() do units[#units + 1] = unit end
    end
    local city, best, bestDistance = capital(), nil, nil
    for i = 0, Map.GetPlotCount() - 1 do
        local plot = Map.GetPlotByIndex(i)
        local distance = Map.GetPlotDistance(plot:GetX(), plot:GetY(), city:GetX(), city:GetY())
        if distance >= 2 and (best == nil or distance < bestDistance) and isOpen(plot) then
            local open, alone = 0, true
            for d = 0, 5 do
                if isOpen(Map.GetAdjacentPlot(plot:GetX(), plot:GetY(), d)) then open = open + 1 end
            end
            for _, unit in ipairs(units) do
                if Map.GetPlotDistance(plot:GetX(), plot:GetY(), unit:GetX(), unit:GetY()) <= 2 then alone = false break end
            end
            if open >= 2 and alone then best, bestDistance = plot, distance end
        end
    end
    return best
end

local function listTile(label, x, y)
    for _, unit in ipairs(Units.GetUnitsInPlot(Map.GetPlot(x, y)) or {}) do
        say(label .. ' ' .. x .. ',' .. y .. ' owner=' .. unit:GetOwner() .. ' id=' .. unit:GetID() .. ' type=' .. typeOf(unit)
            .. ' damage=' .. unit:GetDamage() .. ' moves=' .. unit:GetMovesRemaining())
    end
end

local CMDS = {}
function CMDS.state()
    for _, key in ipairs({ 'HERO', 'BODY', 'FORM', 'CHARGES', 'DAMAGE', 'MOVES', 'LIFESPAN', 'SELECT', 'BX', 'BY', 'CAST_TURN' }) do
        say('record ' .. key .. '=' .. tostring((prop(key))))
    end
    say('claimed=' .. tostring((Game:GetProperty('TSOD_TALRONDE_MELITA_CLAIMED'))) .. ' turn=' .. Game.GetCurrentGameTurn())
    local patron = GameInfo.Resources['RESOURCE_TSOD_TALRONDE_MELITA_PATRON']
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do say('patron player=' .. p:GetID() .. ' n=' .. p:GetResources():GetResourceAmount(patron.Index)) end
    describe('hero', hero)
    describe('body', body)
    local index = probed('TARGET')
    local plot = index ~= nil and Map.GetPlotByIndex(index) or nil
    say('probe subject=' .. tostring((probed('SUBJECT'))) .. ' target=' .. (plot and (plot:GetX() .. ',' .. plot:GetY()) or 'none')
        .. ' localPlayer=' .. Game.GetLocalPlayer())
end
function CMDS.prep()
    local city = capital()
    local monument = GameInfo.Buildings['BUILDING_MONUMENT']
    if not city:GetBuildings():HasBuilding(monument.Index) then
        city:GetBuildQueue():CreateIncompleteBuilding(monument.Index, Map.GetPlot(city:GetX(), city:GetY()):GetIndex(), 100)
    end
    say('prep monument=' .. tostring(city:GetBuildings():HasBuilding(monument.Index)))
end
function CMDS.finish()
    local queue = capital():GetBuildQueue()
    local before = queue:CurrentlyBuilding()
    queue:FinishProgress()
    say('finish before=' .. tostring(before) .. ' after=' .. tostring(queue:CurrentlyBuilding()))
end
function CMDS.foreign()
    local other = otherMajor()
    local target = other:GetCities():GetCapitalCity()
    for i = 0, Map.GetPlotCount() - 1 do
        local plot = Map.GetPlotByIndex(i)
        if plot:GetOwner() == other:GetID() and Map.GetPlotDistance(plot:GetX(), plot:GetY(), target:GetX(), target:GetY()) <= 2
            and not plot:IsWater() and not plot:IsMountain() and #(Units.GetUnitsInPlot(plot) or {}) == 0 then
            UnitManager.PlaceUnit(body, plot:GetX(), plot:GetY())
            UnitManager.RestoreMovement(body)
            return say('foreign body at=' .. body:GetX() .. ',' .. body:GetY() .. ' land of=' .. other:GetID())
        end
    end
    say('foreign no free tile')
end
function CMDS.enemy()
    local plot = freeLandAround(subject:GetX(), subject:GetY())
    if plot == nil then return say('enemy no free tile') end
    local ownerID = otherMajor():GetID()
    local enemy = create(ownerID, 'UNIT_WARRIOR', plot:GetX(), plot:GetY())
    if enemy == nil then return say('enemy not created') end
    if arg ~= nil then enemy:SetDamage(arg) end
    record('TARGET', plot:GetIndex())
    record('ENEMY', enemy:GetID())
    record('ENEMY_OWNER', ownerID)
    say('enemy id=' .. enemy:GetID() .. ' at=' .. at(enemy) .. ' damage=' .. enemy:GetDamage() .. ' (target locked)')
end
function CMDS.war()
    local other = otherMajor():GetID()
    if not player:GetDiplomacy():IsAtWarWith(other) then
        player:GetDiplomacy():SetHasMet(other)                      -- a war on an unmet player can fail silently
        Players[other]:GetDiplomacy():SetHasMet(pid)
        player:GetDiplomacy():DeclareWarOn(other, WarTypes.SURPRISE_WAR, true)
    end
    say('war with=' .. other .. ' atWar=' .. tostring(player:GetDiplomacy():IsAtWarWith(other)))
end
function CMDS.restore()
    UnitManager.RestoreMovement(subject)
    UnitManager.RestoreUnitAttacks(subject)
    say('restore moves=' .. subject:GetMovesRemaining())
end
function CMDS.wound()
    body:SetDamage(99)
    say('wound damage=' .. body:GetDamage())
end
function CMDS.killbody()
    UnitManager.Kill(body)
    say('killbody done')
end
function CMDS.lethal()
    body:ChangeDamage(body:GetMaxDamage())
    say('lethal done')
end
function CMDS.lifespan()
    hero:SetProperty('LIFESPAN', arg)
    say('lifespan set=' .. tostring((hero:GetProperty('LIFESPAN'))))
end

function CMDS.era()
    for step = 1, 8 do
        local name, want = 'ABILITY_TSOD_TALRONDE_MELITA_ERA_' .. step, step <= (arg or 0) and 1 or 0
        local have = body:GetAbility():GetAbilityCount(name)
        if want ~= have then body:GetAbility():ChangeAbilityCount(name, want - have) end
    end
    describe('era body', body)
end
function CMDS.city()
    local other = otherMajor()
    CMDS.war()
    local city = other:GetCities():GetCapitalCity()
    local plot = freeLandAround(city:GetX(), city:GetY())
    if plot == nil then return say('city no free tile') end
    UnitManager.PlaceUnit(body, plot:GetX(), plot:GetY())
    record('SUBJECT', nil)
    record('TARGET', Map.GetPlot(city:GetX(), city:GetY()):GetIndex())
    subject = body
    CMDS.restore()
    for _, district in other:GetDistricts():Members() do
        if district:GetX() == city:GetX() and district:GetY() == city:GetY() then
            local function left(kind) return district:GetMaxDamage(kind) - district:GetDamage(kind) end
            district:ChangeDamage(DefenseTypes.DISTRICT_OUTER, left(DefenseTypes.DISTRICT_OUTER))
            district:ChangeDamage(DefenseTypes.DISTRICT_GARRISON, left(DefenseTypes.DISTRICT_GARRISON) - 1)
            say('city garrison left=' .. left(DefenseTypes.DISTRICT_GARRISON) .. ' wall left=' .. left(DefenseTypes.DISTRICT_OUTER))
        end
    end
    say('city owner=' .. other:GetID() .. ' at=' .. city:GetX() .. ',' .. city:GetY() .. ' body at=' .. body:GetX() .. ',' .. body:GetY())
end

function CMDS.subject()
    if arg == nil then
        record('SUBJECT', nil)
        return say('subject=body')
    end
    local plot = freeSite()
    if plot == nil then return say('subject no free site') end
    local unit = create(pid, arg, plot:GetX(), plot:GetY())
    if unit == nil or unit:GetX() ~= plot:GetX() or unit:GetY() ~= plot:GetY() then return say('subject no unit of ' .. tostring(arg)) end
    UnitManager.RestoreMovement(unit)
    UnitManager.RestoreUnitAttacks(unit)
    record('SUBJECT', unit:GetID())
    say('subject id=' .. unit:GetID() .. ' type=' .. typeOf(unit) .. ' at=' .. at(unit))
end
-- The unit arrives after the subject, as the parked hero does; "HERO" moves the parked hero itself.
function CMDS.stack()
    local x, y = subject:GetX(), subject:GetY()
    local other
    if arg == 'HERO' then
        if not parked() then return say('stack needs a parked hero: switch to the dragon first') end
        UnitManager.PlaceUnit(hero, x, y)
        other = hero
    else
        other = create(pid, arg, x, y)
    end
    if other == nil then return say('stack no unit of ' .. tostring(arg)) end
    say('stack ' .. typeOf(other) .. ' id=' .. other:GetID() .. ' at=' .. at(other) .. ' onSubject=' .. tostring(other:GetX() == x and other:GetY() == y))
    listTile('here', x, y)
end
function CMDS.neighbor()
    local plot = freeLandAround(subject:GetX(), subject:GetY())
    if plot == nil then return say('neighbor no free tile') end
    local other = create(pid, arg, plot:GetX(), plot:GetY())
    if other == nil then return say('neighbor no unit of ' .. tostring(arg)) end
    record('TARGET', plot:GetIndex())
    say('neighbor ' .. typeOf(other) .. ' id=' .. other:GetID() .. ' at=' .. at(other) .. ' (target locked)')
end
function CMDS.unstack()
    if subject ~= nil then
        local doomed = {}
        for _, unit in ipairs(Units.GetUnitsInPlot(Map.GetPlot(subject:GetX(), subject:GetY())) or {}) do
            local isSubject = unit:GetOwner() == pid and unit:GetID() == subject:GetID()
            if not isSubject and unit:GetProperty(KEY .. 'UNIT') == 1 then doomed[#doomed + 1] = unit end
        end
        for _, unit in ipairs(doomed) do UnitManager.Kill(unit) end
    end
    if parked() then
        local city = capital()
        UnitManager.PlaceUnit(hero, city:GetX(), city:GetY())
    end
    say('unstack hero=' .. (hero and at(hero) or 'nil') .. ' body=' .. (body and at(body) or 'nil'))
end
-- Puts the hero back under the body the way the script leaves it, BX/BY included.
function CMDS.restack()
    if not parked() then return say('restack needs the dragon form') end
    UnitManager.PlaceUnit(hero, body:GetX(), body:GetY())
    hero:ChangeMovesRemaining(-hero:GetMovesRemaining())
    player:SetProperty('TSOD_TALRONDE_MELITA_BX', body:GetX())
    player:SetProperty('TSOD_TALRONDE_MELITA_BY', body:GetY())
    say('restack hero=' .. at(hero) .. ' body=' .. at(body) .. ' bx=' .. tostring((prop('BX'))) .. ',' .. tostring((prop('BY'))))
end
function CMDS.bare()
    for _, name in ipairs(ABILITIES) do
        if name ~= 'ABILITY_TSOD_TALRONDE_MELITA_PARKED' and name ~= 'ABILITY_TSOD_TALRONDE_MELITA_DAZED' then
            local have = body:GetAbility():GetAbilityCount(name)
            if have ~= 0 then body:GetAbility():ChangeAbilityCount(name, -have) end
        end
    end
    describe('bare body', body)
end
-- Gives the form ability back; the era steps return with the next turn's sync.
function CMDS.dress()
    local name = 'ABILITY_TSOD_TALRONDE_MELITA_FORM_' .. (prop('FORM') == 2 and 'DRAGON' or 'ENVOY')
    if body:GetAbility():GetAbilityCount(name) == 0 then body:GetAbility():ChangeAbilityCount(name, 1) end
    describe('dress body', body)
end
function CMDS.foe()
    local ownerID, enemyID = probed('ENEMY_OWNER'), probed('ENEMY')
    local enemy = enemyID ~= nil and Players[ownerID]:GetUnits():FindID(enemyID) or nil
    if enemy == nil then return say('foe no probe enemy: run enemy first') end
    UnitManager.RestoreMovement(enemy)
    UnitManager.RestoreUnitAttacks(enemy)
    if subject ~= nil then UnitManager.FinishMoves(subject) end      -- the AI plays this player once it is not local: hold the target in place
    Game:SetProperty(KEY .. 'OWNER', pid)
    PlayerManager.SetLocalPlayerAndObserver(ownerID)
    say('foe localPlayer=' .. ownerID .. ' (order with the q3 rightclick probe, then run "back")')
end
function CMDS.back()
    PlayerManager.SetLocalPlayerAndObserver(pid)
    Game:SetProperty(KEY .. 'OWNER', nil)
    say('back localPlayer=' .. pid)
end
function CMDS.units()
    if subject ~= nil then listTile('here', subject:GetX(), subject:GetY()) end
    local index = probed('TARGET')
    if index ~= nil then
        local plot = Map.GetPlotByIndex(index)
        listTile('target', plot:GetX(), plot:GetY())
    end
end
function CMDS.clean()
    local killed = 0
    for _, ownerID in ipairs(PlayerManager.GetAliveIDs()) do
        local doomed = {}
        for _, unit in Players[ownerID]:GetUnits():Members() do
            if unit:GetProperty(KEY .. 'UNIT') == 1 then doomed[#doomed + 1] = unit end
        end
        for _, unit in ipairs(doomed) do
            UnitManager.Kill(unit)
            killed = killed + 1
        end
    end
    for _, key in ipairs({ 'SUBJECT', 'TARGET', 'ENEMY', 'ENEMY_OWNER' }) do record(key, nil) end
    say('clean killed=' .. killed)
end

local handler = CMDS[cmd]
if handler == nil then return say('unknown cmd=' .. cmd) end
local NEEDS_NO_UNIT = { state = true, prep = true, finish = true, war = true, subject = true, units = true, back = true, clean = true }
local NEEDS_BODY = { foreign = true, city = true, wound = true, killbody = true, lethal = true, lifespan = true, era = true, bare = true, dress = true }
if NEEDS_BODY[cmd] and body == nil then return say('cmd=' .. cmd .. ' needs a Melita: no body on record') end
if not NEEDS_NO_UNIT[cmd] and subject == nil then return say('cmd=' .. cmd .. ' needs a unit: no body on record, or the subject is gone') end
local ok, err = pcall(handler)
if not ok then say('cmd=' .. cmd .. ' error=' .. tostring(err)) end
