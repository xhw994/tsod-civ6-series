-- P3 (#79), Gameplay side: sets up and reads the form cycle of the local player's Melita. State: GameCore_Tuner. Run through drive/common.sh:
--   gp heroes_p3_gp.lua <CMD> [ARG]
-- CMD: state (default) | prep (monument in the capital) | finish (complete the capital's production) | foreign (body next to another major's city)
--      | enemy [ARG] (a warrior of another major next to the body, with ARG damage) | war (declare on that major) | restore (movement and
--      attacks of the body) | wound (body damage 99) | killbody (remove the body as if it died) | lethal (max damage on the body)
--      | lifespan ARG (hero's turns left) | era ARG (the first ARG era steps on the body, until the next sync)
--      | city (war, body next to that major's capital with its defences nearly gone; taking it removes a one-city player)
local cmd, arg = CMD or 'state', ARG
CMD, ARG = nil, nil
local function say(text) print('TSODTL_PROBE heroes p3 ' .. text) end

local pid = Game.GetLocalPlayer()
local player = Players[pid]
-- An unset property returns no value, not nil: extra parentheses before tostring.
local function prop(key) return player:GetProperty('TSOD_TALRONDE_MELITA_' .. key) end
local function unitOf(key)
    local id = prop(key)
    return id ~= nil and player:GetUnits():FindID(id) or nil
end
local hero, body = unitOf('HERO'), unitOf('BODY')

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
    local plot = freeLandAround(body:GetX(), body:GetY())
    if plot == nil then return say('enemy no free tile') end
    local enemy = UnitManager.InitUnit(otherMajor():GetID(), 'UNIT_WARRIOR', plot:GetX(), plot:GetY())
    if enemy ~= nil and arg ~= nil then enemy:SetDamage(arg) end
    say('enemy id=' .. tostring(enemy and enemy:GetID()) .. ' at=' .. plot:GetX() .. ',' .. plot:GetY() .. ' damage=' .. tostring(enemy and enemy:GetDamage()))
end
function CMDS.war()
    local other = otherMajor():GetID()
    if not player:GetDiplomacy():IsAtWarWith(other) then player:GetDiplomacy():DeclareWarOn(other, WarTypes.SURPRISE_WAR, true) end
    say('war with=' .. other .. ' atWar=' .. tostring(player:GetDiplomacy():IsAtWarWith(other)))
end
function CMDS.restore()
    UnitManager.RestoreMovement(body)
    UnitManager.RestoreUnitAttacks(body)
    say('restore moves=' .. body:GetMovesRemaining())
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

local handler = CMDS[cmd]
if handler == nil then return say('unknown cmd=' .. cmd) end
if body == nil and cmd ~= 'state' and cmd ~= 'prep' and cmd ~= 'finish' then return say('cmd=' .. cmd .. ' needs a Melita: no body on record') end
local ok, err = pcall(handler)
if not ok then say('cmd=' .. cmd .. ' error=' .. tostring(err)) end
