-- Heroes & Legends easter egg (#79), Gameplay: Melita Ponia's two forms, two skills, summon right and AI. Loaded only with TsoDTL_HeroesMode.
-- One real hero (human form) and a plain dragon body; the hero rests hidden under the body and follows it, and falls where the body falls.
-- The state is in numeric Player properties, so it survives saves. The UI sends the three commands with EXECUTE_SCRIPT, without coordinates.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, Guarded, Register, Attempt = T.Kit('Melita')
local GetNum, SetAbility, FindUnit = T.GetNum, T.SetAbility, T.FindUnit

local HERO_TYPE, DRAGON_TYPE = 'UNIT_TSOD_TALRONDE_HERO_MELITA', 'UNIT_TSOD_TALRONDE_MELITA_DRAGON'
local ENVOY_FORM, DRAGON_FORM = 1, 2
local FORM_TYPE = { HERO_TYPE, DRAGON_TYPE }                       -- the form is the index
local FORM_OF = { [HERO_TYPE] = ENVOY_FORM, [DRAGON_TYPE] = DRAGON_FORM }
local FORM_ABILITY = { 'ABILITY_TSOD_TALRONDE_MELITA_FORM_ENVOY', 'ABILITY_TSOD_TALRONDE_MELITA_FORM_DRAGON' }
local ABILITY_DAZED, ABILITY_PARKED = 'ABILITY_TSOD_TALRONDE_MELITA_DAZED', 'ABILITY_TSOD_TALRONDE_MELITA_PARKED'
local ERA_ABILITY = 'ABILITY_TSOD_TALRONDE_MELITA_ERA_'            -- 1..8, Classical to Future
local PK = 'TSOD_TALRONDE_MELITA_'                                 -- Player property prefix of the record
local RECORD_KEYS = { 'HERO', 'BODY', 'FORM', 'CHARGES', 'DAMAGE', 'MOVES', 'LIFESPAN', 'SELECT', 'BX', 'BY', 'CAST_TURN' }
local KEY_CLAIMED = 'TSOD_TALRONDE_MELITA_CLAIMED'                 -- Game property: the player who claimed the hero
local KEY_DAZED_UNTIL = 'TSOD_TALRONDE_MELITA_DAZED_UNTIL'         -- unit property: last turn of the daze
local KEY_VISITED = 'TSOD_TALRONDE_MELITA_VISITED_'                -- city property, followed by the visiting player id
local EVENT_TO_DRAGON, EVENT_TO_ENVOY = 'TSOD_TALRONDE_MELITA_SWITCH_DRAGON', 'TSOD_TALRONDE_MELITA_SWITCH_ENVOY'
local EVENT_CAST = 'TSOD_TALRONDE_MELITA_CAST_SKILL'
local EVENT_ADD_BRANCH_UNIT = 'TSOD_TALRONDE_ADD_BRANCH_UNIT'
local PATRON_RESOURCE, HERO_CLASS = 'RESOURCE_TSOD_TALRONDE_MELITA_PATRON', 'HEROCLASS_TSOD_TALRONDE_MELITA'
local CECIL_CIV = 'CIVILIZATION_TSOD_CECIL_EMPIRE'                 -- compared by name: the Cecil mod is never a dependency
-- Soldrin's numbers (docs/impl-plan.md WP9): Gossip and Winter Wind.
local LAST_LIFESPAN, VISIT_RANGE, VISIT_FAVOR, VISIT_GOLD, DAZE_DAMAGE = 1, 2, 15, 80, 30
local DEFAULT_CHARGES = 6
local AI_ENEMY_RANGE, AI_CALM_RANGE = 2, 3
local LANDING_FLOAT = { 'LOC_TSOD_TALRONDE_MELITA_LANDING_FLOAT_1', 'LOC_TSOD_TALRONDE_MELITA_LANDING_FLOAT_2',
    'LOC_TSOD_TALRONDE_MELITA_LANDING_FLOAT_3' }
local CAST_REFUSAL_LOC = {
    NO_MOVES = 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_MOVES', NO_CHARGES = 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_CHARGES',
    NO_TARGET = 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_TARGET', NO_CITY = 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_CITY',
    VISITED = 'LOC_TSOD_TALRONDE_MELITA_FAIL_VISITED',
}

local Melita = {}
local m_Busy = false          -- true while the script itself kills or places Melita's units

-- ---------------------------------------------------------------- the record (Player properties)

local function Get(player, key) return player:GetProperty(PK .. key) end
local function Set(player, key, value) player:SetProperty(PK .. key, value) end

local function UnitOf(player, unitID)
    if unitID == nil then return nil end
    return FindUnit(player:GetID(), unitID)
end

-- A property is never read from an unused player slot (it crashes the game), so IsAlive comes first.
local function LivePlayer(playerID)
    local player = Players[playerID]
    return player ~= nil and player:IsAlive() and player or nil
end

local function FormOfType(unit)
    return FORM_OF[T.UnitTypeName(unit)]
end

function Melita.GetHero(player) return UnitOf(player, Get(player, 'HERO')) end
function Melita.GetBody(player) return UnitOf(player, Get(player, 'BODY')) end

function Melita.GetForm(unit)
    local player = Players[unit:GetOwner()]
    if player ~= nil and Get(player, 'BODY') == unit:GetID() then return Get(player, 'FORM') or ENVOY_FORM end
    return FormOfType(unit) or ENVOY_FORM
end

function Melita.Charges(player) return Get(player, 'CHARGES') or 0 end

local function ClearRecord(player)
    for _, key in ipairs(RECORD_KEYS) do Set(player, key, nil) end
end

local function IsParked(player, unit)
    return unit:GetID() == Get(player, 'HERO') and Get(player, 'BODY') ~= Get(player, 'HERO')
end

-- Only the form ability of her current form is on; the resting hero has the parked ability instead, the dragon body the era steps.
function Melita.Sync(unit)
    if unit == nil or FormOfType(unit) == nil then return end
    local player, form = Players[unit:GetOwner()], Melita.GetForm(unit)
    local isHero = FormOfType(unit) == ENVOY_FORM
    local parked = isHero and player ~= nil and IsParked(player, unit)
    for index, ability in ipairs(FORM_ABILITY) do SetAbility(unit, ability, index == form and not parked) end
    if isHero then
        SetAbility(unit, ABILITY_PARKED, parked)
    else
        local era = T.EraIndex('GAME')                              -- the game era, like the hero's own progression
        for step = 1, 8 do SetAbility(unit, ERA_ABILITY .. step, era >= step) end
    end
end

local function FloatText(unit, tag)
    Guarded('float text', function() Game.AddWorldViewText(0, Locale.Lookup(tag), unit:GetX(), unit:GetY()) end)
end

local function RememberBodyTile(player, body)
    Set(player, 'BX', body:GetX())
    Set(player, 'BY', body:GetY())
end

-- ---------------------------------------------------------------- parking the hero

local function SpendMoves(unit)
    pcall(function() unit:ChangeMovesRemaining(-unit:GetMovesRemaining()) end)
end

-- PlaceUnit does not take every tile (mountain, ice), so the result is read back.
local function PlaceOn(unit, x, y)
    UnitManager.PlaceUnit(unit, x, y)
    return unit:GetX() == x and unit:GetY() == y
end

-- Calls try(plot x, y) on the land neighbours until one returns something.
local function AroundLand(x, y, try)
    for direction = 0, 5 do
        local plot = Map.GetAdjacentPlot(x, y, direction)
        if plot ~= nil and not plot:IsWater() and not plot:IsMountain() then
            local result = try(plot:GetX(), plot:GetY())
            if result then return result end
        end
    end
    return nil
end

-- The resting hero travels under the body and holds no tile or city of its own: a script may stack two land units.
-- The unit that reached a tile first is the one attacked there, so the hero always arrives after the body (tested with Soldrin, #53).
local function Follow(hero, x, y)
    if x == nil or (hero:GetX() == x and hero:GetY() == y) then return end
    if PlaceOn(hero, x, y) then SpendMoves(hero) end
end

-- Takes the hero off a tile for a moment, so that the new body is the first unit on it.
local function StepAside(hero, x, y)
    return AroundLand(x, y, function(nx, ny) return PlaceOn(hero, nx, ny) end) == true
end

-- On the tile, or on a land neighbour when the tile does not take it (an enemy stands there).
local function PlaceNear(unit, x, y)
    if x == nil then return false end
    return PlaceOn(unit, x, y) or AroundLand(x, y, function(nx, ny) return PlaceOn(unit, nx, ny) end) == true
end

-- A new body on the tile if it takes one, else on a free land tile around.
local function CreateBody(playerID, typeName, x, y)
    return T.CreateUnitAt(playerID, typeName, x, y)
        or AroundLand(x, y, function(nx, ny) return T.CreateUnitAt(playerID, typeName, nx, ny) end)
end

-- ---------------------------------------------------------------- form switch

local function AttacksLeft(unit)
    return T.Try(1, function() return unit:GetAttacksRemaining() end)
end

local function HasMoves(unit) return unit:GetMovesRemaining() > 0 end

-- Land of another player that is neither a barbarian nor at war with this one (the rule of the Mithril Dragon Envoy).
local function InPeacefulForeignLand(playerID, unit)
    local plot = T.PlotOf(unit)
    local ownerID = plot ~= nil and plot:GetOwner() or -1
    local owner = ownerID >= 0 and ownerID ~= playerID and Players[ownerID] or nil
    return owner ~= nil and not owner:IsBarbarian() and not T.AtWar(playerID, ownerID)
end

-- Why a switch to target is refused now, or nil. The UI greys the buttons in this order.
function Melita.SwitchBlock(player, body, target)
    if target == (Get(player, 'FORM') or ENVOY_FORM) then return 'SAME_FORM' end
    if not HasMoves(body) then return 'NO_MOVES' end
    if AttacksLeft(body) <= 0 then return 'ATTACKED' end
    if Get(player, 'CAST_TURN') == Game.GetCurrentGameTurn() then return 'CAST' end
    local lifespan = Get(player, 'LIFESPAN')
    if target ~= ENVOY_FORM and lifespan ~= nil and lifespan <= LAST_LIFESPAN then return 'LAST_TURN' end
    if target == DRAGON_FORM and InPeacefulForeignLand(player:GetID(), body) then return 'FOREIGN' end
    return nil
end

local function ApplyRecord(player, unit)
    unit:SetDamage(Get(player, 'DAMAGE') or 0)
    local moves = Get(player, 'MOVES')
    if moves ~= nil then unit:ChangeMovesRemaining(moves - unit:GetMovesRemaining()) end
    pcall(function() unit:SetActionCharges(Melita.Charges(player)) end)
end

-- A switch uses all movement (#52). force is the script's own return to the human form: only SAME_FORM stops it, and the movement is kept.
function Melita.Switch(playerID, unitID, target, force)
    local player = LivePlayer(playerID)
    local body = player ~= nil and Melita.GetBody(player) or nil
    if body == nil or body:GetID() ~= unitID then return false, 'NO_UNIT' end
    local hero = Melita.GetHero(player)
    if hero == nil then return false, 'NO_HERO' end
    if FORM_TYPE[target] == nil then return false, 'NO_FORM' end
    local block = Melita.SwitchBlock(player, body, target)
    if block ~= nil and (block == 'SAME_FORM' or not force) then return false, block end
    local x, y = body:GetX(), body:GetY()
    Set(player, 'DAMAGE', body:GetDamage())
    Set(player, 'MOVES', force and body:GetMovesRemaining() or 0)
    m_Busy = true
    local ok = Guarded('switch', function()
        local newBody
        if target == ENVOY_FORM then
            UnitManager.PlaceUnit(hero, x, y)
            if body:GetID() ~= hero:GetID() then UnitManager.Kill(body) end
            newBody = hero
        else
            if body:GetID() ~= hero:GetID() then UnitManager.Kill(body) end
            local aside = StepAside(hero, x, y)
            newBody = CreateBody(playerID, FORM_TYPE[target], x, y)
            if newBody == nil then
                PlaceOn(hero, x, y)
                error('no free tile for the new body')
            end
            if not aside then Log('no tile to step aside to, the hero stays first on ' .. x .. ',' .. y) end
            Follow(hero, newBody:GetX(), newBody:GetY())
            SpendMoves(hero)
        end
        Set(player, 'FORM', target)
        Set(player, 'BODY', newBody:GetID())
        Set(player, 'SELECT', newBody:GetID())
        RememberBodyTile(player, newBody)
        Melita.Sync(newBody)
        Melita.Sync(hero)
        ApplyRecord(player, newBody)               -- after the abilities, which change the movement maximum
        Log('player ' .. playerID .. ' is in form ' .. target .. ' (body ' .. newBody:GetID() .. ', hero ' .. hero:GetID() .. ')')
    end)
    m_Busy = false
    if not ok then return false, 'FAILED' end
    return true, target
end

-- ---------------------------------------------------------------- skills

local function IsResting(ownerID, unit)
    local player = LivePlayer(ownerID)
    return player ~= nil and Get(player, 'HERO') == unit:GetID() and Get(player, 'BODY') ~= unit:GetID()
end

local function IsEnemyMilitary(playerID, ownerID, unit)
    local row = GameInfo.Units[unit:GetType()]
    local military = row ~= nil and ((row.Combat or 0) > 0 or (row.RangedCombat or 0) > 0 or (row.Bombard or 0) > 0)
    return military and ownerID ~= playerID and T.AtWar(playerID, ownerID)
end

-- Enemy military units within range of the body; a resting hero is out of play.
local function EnemiesWithin(playerID, body, range)
    local found = {}
    for _, ownerID in ipairs(PlayerManager.GetAliveIDs()) do
        local owner = ownerID ~= playerID and Players[ownerID] or nil
        if owner ~= nil then
            for _, other in owner:GetUnits():Members() do
                if Map.GetPlot(other:GetX(), other:GetY()) ~= nil and not IsResting(ownerID, other) and T.Distance(body, other) <= range
                    and IsEnemyMilitary(playerID, ownerID, other) then
                    table.insert(found, other)
                end
            end
        end
    end
    return found
end

local function IsCityState(player)
    return T.Try(false, function() return player:GetInfluence():CanReceiveInfluence() end)
end

-- The nearest peaceful foreign city (major civilization or city-state) within range that she has not visited;
-- the second value is true when a visited one is in range.
local function VisitTarget(playerID, body)
    local best, bestDistance, visited = nil, nil, false
    for _, ownerID in ipairs(PlayerManager.GetAliveIDs()) do
        local owner = ownerID ~= playerID and Players[ownerID] or nil
        if owner ~= nil and (owner:IsMajor() or IsCityState(owner)) and not T.AtWar(playerID, ownerID) then
            for _, city in owner:GetCities():Members() do
                local distance = T.Distance(body, city)
                if distance <= VISIT_RANGE then
                    if city:GetProperty(KEY_VISITED .. playerID) == 1 then
                        visited = true
                    elseif best == nil or distance < bestDistance then
                        best, bestDistance = city, distance
                    end
                end
            end
        end
    end
    return best, visited
end

-- Why the skill of the current form is refused now, or nil and what it would act on. The UI greys the button in this order.
function Melita.CastBlock(player, body)
    if Melita.Charges(player) < 1 then return 'NO_CHARGES' end
    if not HasMoves(body) then return 'NO_MOVES' end
    if Melita.GetForm(body) == DRAGON_FORM then
        local enemies = EnemiesWithin(player:GetID(), body, 1)
        if #enemies == 0 then return 'NO_TARGET' end
        return nil, enemies
    end
    local city, visited = VisitTarget(player:GetID(), body)
    if city == nil then return visited and 'VISITED' or 'NO_CITY' end
    return nil, city
end

-- The record holds the charges, the body shows them; a skill uses all movement.
local function SpendCharge(player, body)
    local left = Melita.Charges(player) - 1
    Set(player, 'CHARGES', left)
    Set(player, 'CAST_TURN', Game.GetCurrentGameTurn())
    pcall(function() body:SetActionCharges(left) end)
    SpendMoves(body)
end

local function RandomBoost(player)
    local list = {}
    local techs, culture = player:GetTechs(), player:GetCulture()
    for row in GameInfo.Technologies() do
        if not techs:HasTech(row.Index) and not techs:HasBoostBeenTriggered(row.Index) then table.insert(list, { tech = true, index = row.Index }) end
    end
    for row in GameInfo.Civics() do
        if not culture:HasCivic(row.Index) and not culture:HasBoostBeenTriggered(row.Index) then table.insert(list, { tech = false, index = row.Index }) end
    end
    if #list == 0 then return 'none' end
    local pick = list[Game.GetRandNum(#list, 'TsoDTL melita commission') + 1]
    if pick.tech then
        techs:TriggerBoost(pick.index, 0)
    else
        culture:TriggerBoost(pick.index, 0)
    end
    return (pick.tech and 'tech ' or 'civic ') .. pick.index
end

-- Mithril VIP Commission: favor, gold and a boost in a major civilization's city, an envoy in a city-state.
local function Visit(playerID, player, body, city)
    local ownerID = city:GetOwner()
    city:SetProperty(KEY_VISITED .. playerID, 1)
    if Players[ownerID]:IsMajor() then
        local gold = VISIT_GOLD * (T.EraIndex('GAME') + 1)
        local boost = RandomBoost(player)
        player:GetTreasury():ChangeGoldBalance(gold)
        player:GetDiplomacy():ChangeFavor(VISIT_FAVOR)
        Log('visit to player ' .. ownerID .. ': boost ' .. boost .. ', gold ' .. gold .. ', favor ' .. VISIT_FAVOR)
    else
        player:GetInfluence():GiveFreeTokenToPlayer(ownerID)
        Log('visit to city-state ' .. ownerID .. ': +1 envoy')
    end
end

-- Melita-Style Hard Landing: adjacent enemy military units lose 30 health and all movement, and are dazed until the end of next turn.
local function Landing(playerID, player, body, enemies)
    local turn = Game.GetCurrentGameTurn()
    for _, enemy in ipairs(enemies) do
        if enemy:GetDamage() + DAZE_DAMAGE >= enemy:GetMaxDamage() then
            UnitManager.Kill(enemy)
        else
            enemy:ChangeDamage(DAZE_DAMAGE)
            SpendMoves(enemy)
            Attempt('daze ability', SetAbility, enemy, ABILITY_DAZED, true)
            enemy:SetProperty(KEY_DAZED_UNTIL, turn + 1)
        end
    end
    local line = GetNum(player, PK .. 'FLOAT_LINE') % #LANDING_FLOAT + 1
    Set(player, 'FLOAT_LINE', line)
    FloatText(body, LANDING_FLOAT[line])
    Log('hard landing by player ' .. playerID .. ': ' .. #enemies .. ' units')
end

function Melita.Cast(playerID, unitID)
    local player = LivePlayer(playerID)
    local body = player ~= nil and Melita.GetBody(player) or nil
    if body == nil or body:GetID() ~= unitID then return false, 'NO_UNIT' end
    local block, target = Melita.CastBlock(player, body)
    if block ~= nil then return false, block end
    local skill = Melita.GetForm(body) == DRAGON_FORM and Landing or Visit
    SpendCharge(player, body)
    if not Guarded('skill', skill, playerID, player, body, target) then return false, 'FAILED' end
    return true
end

-- ---------------------------------------------------------------- who may summon her

function Melita.IsPatronCiv(playerID)
    if T.IsTalrondeCiv(playerID) then return true end
    local config = PlayerConfigurations[playerID]
    return config ~= nil and config:GetCivilizationTypeName() == CECIL_CIV
end

local function SetPatron(player, want)
    local row = GameInfo.Resources[PATRON_RESOURCE]
    if row == nil then return end
    local resources = player:GetResources()
    local have = resources:GetResourceAmount(row.Index)
    if have ~= want then resources:ChangeResourceAmount(row.Index, want - have) end
end

-- Before the claim a Talronde or Cecil player has her discovered and one patron resource; nobody else ever gets either from this mod.
function Melita.GrantPatron(playerID)
    if not T.IsLiveMajor(playerID) or Game:GetProperty(KEY_CLAIMED) ~= nil or not Melita.IsPatronCiv(playerID) then return false end
    SetPatron(Players[playerID], 1)
    local class = GameInfo.HeroClasses[HERO_CLASS]
    local heroes = Game.GetHeroesManager ~= nil and Game.GetHeroesManager() or nil
    if heroes ~= nil and class ~= nil then
        Attempt('hero not discovered', function() heroes:SetHeroDiscovered(playerID, class.Index, true) end)
    end
    return true
end

-- The first turn starts before this script loads, so the game start and every new city grant too.
local function GrantAll()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do Melita.GrantPatron(player:GetID()) end
end

-- The hero is claimed: every patron resource goes, so the project closes for the others and the top bar loses the icon.
function Melita.RevokePatrons(claimerID)
    Game:SetProperty(KEY_CLAIMED, claimerID)
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        if Melita.IsPatronCiv(player:GetID()) then SetPatron(player, 0) end
    end
    Log('player ' .. tostring(claimerID) .. ' claimed the hero, patron resources revoked')
end

-- ---------------------------------------------------------------- the record follows the units

-- The hero is gone (lifespan end or killed) while the dragon body is in play: the body goes with it, and the record is cleared.
local function EndHero(player, why)
    local body = Melita.GetBody(player)
    m_Busy = true
    if body ~= nil and FormOfType(body) == DRAGON_FORM then Guarded('body removal', UnitManager.Kill, body) end
    m_Busy = false
    Log('player ' .. player:GetID() .. ' lost the hero: ' .. why)
    ClearRecord(player)
end

-- The dragon body fell: the hero falls on the same tile, so its relic and antiquity site come from the battlefield.
local function HeroFallsWithBody(player, why)
    local hero = Melita.GetHero(player)
    local x, y = Get(player, 'BX'), Get(player, 'BY')
    m_Busy = true
    if hero ~= nil then
        Guarded('hero fall', function()
            local placed = PlaceNear(hero, x, y)
            Log('player ' .. player:GetID() .. ': ' .. why .. ', the hero falls at ' .. hero:GetX() .. ',' .. hero:GetY()
                .. (placed and '' or ' (body tile ' .. tostring(x) .. ',' .. tostring(y) .. ' refused)'))
            UnitManager.Kill(hero)
        end)
    end
    m_Busy = false
    ClearRecord(player)
end

local function MirrorLifespan(player, hero)
    local lifespan = hero:GetProperty('LIFESPAN')
    if lifespan ~= nil then Set(player, 'LIFESPAN', lifespan) end
    return lifespan
end

-- On its last turn of lifespan the hero takes the human form on the body's tile, to end there.
local function ReturnForLastTurn(player)
    local hero, body = Melita.GetHero(player), Melita.GetBody(player)
    if hero == nil or body == nil or body:GetID() == hero:GetID() then return end
    local lifespan = MirrorLifespan(player, hero)
    if lifespan ~= nil and lifespan <= LAST_LIFESPAN then Melita.Switch(player:GetID(), body:GetID(), ENVOY_FORM, true) end
end

-- Aligns the recorded body tile and the resting hero with the body; safe to repeat. It reads the units, since a queued event can
-- name an old tile. A dying body is already at -9999: the last tile stays for the hero to fall on.
local function Reconcile(player)
    local body = Melita.GetBody(player)
    if m_Busy or body == nil then return end
    local x, y = body:GetX(), body:GetY()
    if x < 0 or y < 0 then return end
    if x ~= Get(player, 'BX') or y ~= Get(player, 'BY') then RememberBodyTile(player, body) end
    local hero = Melita.GetHero(player)
    if hero == nil or hero:GetID() == body:GetID() then return end
    m_Busy = true
    Guarded('reconcile', Follow, hero, x, y)
    m_Busy = false
end

-- Dazes on the units of one player: they are cleared at the start of its first turn past the mark.
local function ClearDazes(player)
    local turn = Game.GetCurrentGameTurn()
    for _, unit in player:GetUnits():Members() do
        local untilTurn = unit:GetProperty(KEY_DAZED_UNTIL)
        if untilTurn ~= nil and turn > untilTurn then
            Attempt('daze removal', SetAbility, unit, ABILITY_DAZED, false)
            unit:SetProperty(KEY_DAZED_UNTIL, nil)
        end
    end
end

function Melita.ProcessTurn(playerID)
    local player = LivePlayer(playerID)
    if player == nil then return end
    ClearDazes(player)
    Melita.GrantPatron(playerID)
    if Get(player, 'HERO') == nil then return end
    local hero = Melita.GetHero(player)
    if hero == nil then return EndHero(player, 'the hero unit is gone') end
    local body = Melita.GetBody(player)
    if body == nil then return HeroFallsWithBody(player, 'the body was lost') end
    MirrorLifespan(player, hero)
    Set(player, 'DAMAGE', body:GetDamage())
    Reconcile(player)
    if body:GetID() ~= hero:GetID() then SpendMoves(hero) end
    Melita.Sync(body)
    Melita.Sync(hero)
    ReturnForLastTurn(player)
end

-- AI owner: close in as the dragon with enemies near and land on the adjacent ones, visit cities otherwise. Unit moves are restored
-- by now (they are 0 during PlayerTurnStarted).
function Melita.ProcessAiTurn(playerID)
    local player = LivePlayer(playerID)
    if player == nil or player:IsHuman() or Get(player, 'HERO') == nil then return end
    local body = Melita.GetBody(player)
    if body == nil or not T.OncePerTurn(player, PK .. 'AI_TURN') then return end
    if Melita.GetForm(body) == ENVOY_FORM then
        if #EnemiesWithin(playerID, body, AI_ENEMY_RANGE) > 0 and Melita.Switch(playerID, body:GetID(), DRAGON_FORM) then return end
        Melita.Cast(playerID, body:GetID())
    elseif not Melita.Cast(playerID, body:GetID()) and #EnemiesWithin(playerID, body, AI_CALM_RANGE) == 0 then
        Melita.Switch(playerID, body:GetID(), ENVOY_FORM)
    end
end

-- A new hero unit from the summon project or a recall is registered; either body is synced.
function Melita.OnUnitAdded(playerID, unitID)
    local player = LivePlayer(playerID)
    local unit = player ~= nil and UnitOf(player, unitID) or nil
    if unit == nil or FormOfType(unit) == nil then return end
    if not m_Busy and FormOfType(unit) == ENVOY_FORM and Get(player, 'HERO') == nil then
        Set(player, 'HERO', unitID)
        Set(player, 'BODY', unitID)
        Set(player, 'FORM', ENVOY_FORM)
        Set(player, 'CHARGES', T.Try(DEFAULT_CHARGES, function() return unit:GetActionCharges() end))
        MirrorLifespan(player, unit)
        RememberBodyTile(player, unit)
        Log('player ' .. playerID .. ' has a new hero ' .. unitID)
        if Game:GetProperty(KEY_CLAIMED) == nil then Melita.RevokePatrons(playerID) end
    end
    Melita.Sync(unit)
end

-- The event's tile is recorded first: the body may have left the map by the time the event arrives.
function Melita.OnUnitMoved(playerID, unitID, x, y)
    local player = LivePlayer(playerID)
    if player == nil or m_Busy then return end
    if unitID == Get(player, 'BODY') and x ~= nil and x >= 0 then
        Set(player, 'BX', x)
        Set(player, 'BY', y)
    elseif unitID ~= Get(player, 'HERO') then
        return
    end
    Reconcile(player)
end

-- A melee advance, also into a captured city, sends this and no UnitMoved. Only the body counts: the script's own placements of the
-- resting hero come back through this event after m_Busy is off, and a refused one must not ask for another.
function Melita.OnUnitTeleported(playerID, unitID, x, y)
    local player = LivePlayer(playerID)
    if player ~= nil and unitID == Get(player, 'BODY') then Melita.OnUnitMoved(playerID, unitID, x, y) end
end

function Melita.OnUnitDamageChanged(playerID, unitID)
    local player = LivePlayer(playerID)
    if player == nil or unitID ~= Get(player, 'BODY') then return end
    local body = UnitOf(player, unitID)
    if body ~= nil then Set(player, 'DAMAGE', body:GetDamage()) end
end

-- A dragon body dying (combat, disbanding) takes the hero with it on that tile; the hero leaving (lifespan, killed) takes
-- the body with it. Script kills during a switch are ignored.
function Melita.OnUnitRemoved(playerID, unitID)
    local player = LivePlayer(playerID)
    if m_Busy or player == nil or Get(player, 'HERO') == nil then return end
    if unitID == Get(player, 'HERO') then
        EndHero(player, 'the hero died or its lifespan ended')
    elseif unitID == Get(player, 'BODY') then
        HeroFallsWithBody(player, 'the body died')
    end
end

function Melita.OnTurnEnded(playerID)
    local player = LivePlayer(playerID)
    if player == nil or Get(player, 'HERO') == nil then return end
    ReturnForLastTurn(player)
    Reconcile(player)
end

-- A loaded game: every resting hero is brought back under its body.
function Melita.FollowAll()
    for _, playerID in ipairs(PlayerManager.GetAliveIDs()) do
        local player = LivePlayer(playerID)
        if player ~= nil and Get(player, 'HERO') ~= nil then
            local hero, body = Melita.GetHero(player), Melita.GetBody(player)
            if hero ~= nil and body ~= nil and hero:GetID() ~= body:GetID() then
                Reconcile(player)
                SpendMoves(hero)
                Melita.Sync(hero)
            end
        end
    end
end

-- ---------------------------------------------------------------- events and commands

local function OnLoadScreenClose()
    GrantAll()
    Melita.FollowAll()
    -- The branch list of the Mithril Vault lives in memory only, so it is told again in every game.
    Attempt('branch unit list not reachable', function() GameEvents[EVENT_ADD_BRANCH_UNIT].Call(HERO_TYPE) end)
end

local function OnSwitchCommand(target)
    return function(playerID, unitID)
        local ok, why = Melita.Switch(playerID, unitID, target)
        if not ok then Log('switch refused for player ' .. tostring(playerID) .. ' unit ' .. tostring(unitID) .. ': ' .. tostring(why)) end
    end
end

local function OnCastCommand(playerID, unitID)
    local ok, why = Melita.Cast(playerID, unitID)
    if ok then return end
    Log('skill refused for player ' .. tostring(playerID) .. ' unit ' .. tostring(unitID) .. ': ' .. tostring(why))
    local tag, player = CAST_REFUSAL_LOC[why], LivePlayer(playerID)
    local body = tag ~= nil and player ~= nil and Melita.GetBody(player) or nil
    if body ~= nil then FloatText(body, tag) end
end

-- Without the Heroes rows there is nothing to run.
if GameInfo.Units[HERO_TYPE] == nil or GameInfo.HeroClasses == nil then
    Log(HERO_TYPE .. ' is not in the database, script idle')
    return Melita
end

Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(Events, 'CityAddedToMap', function(playerID) Melita.GrantPatron(playerID) end)
Register(GameEvents, 'PlayerTurnStarted', Melita.ProcessTurn)
Register(GameEvents, 'PlayerTurnStartComplete', Melita.ProcessAiTurn)
Register(Events, 'PlayerTurnDeactivated', Melita.OnTurnEnded)
Register(Events, 'UnitAddedToMap', Melita.OnUnitAdded)
Register(Events, 'UnitMoved', Melita.OnUnitMoved)
Register(Events, 'UnitTeleported', Melita.OnUnitTeleported)
Register(Events, 'UnitDamageChanged', Melita.OnUnitDamageChanged)
Register(Events, 'UnitRemovedFromMap', Melita.OnUnitRemoved)
Register(GameEvents, EVENT_TO_DRAGON, OnSwitchCommand(DRAGON_FORM))
Register(GameEvents, EVENT_TO_ENVOY, OnSwitchCommand(ENVOY_FORM))
Register(GameEvents, EVENT_CAST, OnCastCommand)
Log('script loaded')

return Melita
