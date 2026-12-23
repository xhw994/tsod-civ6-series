-- Talronde Dragon (Gameplay): form switching of the Mithril Dragon Envoy and the Pureblood Dragon, the era-anchored dragon strength, the national Enhancer.
-- Rules are in docs/impl-plan.md sections 2.7 and 3.3. State is in unit and player properties; every step is idempotent, so a load or a repeated hook changes nothing.
-- FORM_MODE and ERA_SOURCE are the two central switches. The abilities and their amounts are in Core/TsoDTL_Dragon.sql.

local CIV_TRAIT = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local ENVOY_TYPE = 'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY'
local DRAGON_TYPE = 'UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON'
local ABILITY_FORM_ENVOY = 'ABILITY_TSOD_TALRONDE_DRAGON_FORM_ENVOY'
local ABILITY_FORM_DRAGON = 'ABILITY_TSOD_TALRONDE_DRAGON_FORM_DRAGON'
local ABILITY_STIMULANT = 'ABILITY_TSOD_TALRONDE_STIMULANT'
local ERA_ABILITY_PREFIX = 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_'
local ERA_STEPS = { 'CLASSICAL', 'MEDIEVAL', 'RENAISSANCE', 'INDUSTRIAL', 'MODERN', 'INFORMATION' }

-- 'TYPE' (default): the Envoy and the Dragon are two unit types, swapped by creating the other and removing the first. The Dragon is not trained (CanTrain 0 in Core/TsoDTL_Dragon.sql).
-- 'ABILITY': one unit type (the Dragon) switches between the two form abilities and keeps its identity; its CanTrain must be 1 then.
local FORM_MODE = 'TYPE'
-- 'GAME' reads the game era (0 at the start, like Scripts/TsoDTL_Eggs.lua); 'PLAYER' reads the owner's own era, which already reads 1 at turn 1.
local ERA_SOURCE = 'GAME'

-- Parameters, docs/balance-analysis.md section 6 (CS_DRAGON_DELTA, STIM_CS and STIM_MOVE are in Core/TsoDTL_Dragon.sql).
local STIM_TURNS = 3                 -- standard-speed turns the Enhancer lasts
local STIM_COOLDOWN = 10             -- standard-speed turns from the injection to the next one
local STIM_COST_PER_DRAGON = 40      -- Gold for each dragon-form unit
local AI_STIM_MIN_DRAGONS = 6        -- D_min, balance-analysis section 5.2: dragon-form units an AI needs before it injects at war
local AI_KEEP_ENVOYS = 1             -- 'TYPE' mode: Envoys an AI leaves in human form for opening branches while it holds a branch share
-- The AI never queues the Envoy (a civilian), so it is given one: every AI_SUPPLY_INTERVAL standard-speed turns, once it holds the unit's tech,
-- while its Envoys plus Dragons number fewer than AI_SUPPLY_CAP_BASE + AI_SUPPLY_CAP_PER_ERA x the game era index. Free of charge, never for a human player.
local AI_SUPPLY_INTERVAL = 12
local AI_SUPPLY_CAP_BASE = 3
local AI_SUPPLY_CAP_PER_ERA = 2
local SWITCH_MOVE_COST = 1           -- movement a form switch uses; the rest carries over

local STATE_ENVOY, STATE_DRAGON = 0, 1

local KEY_FORM_STATE = 'TSOD_TALRONDE_FORM_STATE'          -- unit: 0 human form, 1 dragon form
local KEY_FORM_XP = 'TSOD_TALRONDE_FORM_XP'                -- unit (TYPE mode, human form): experience of the Dragon it was
local KEY_FORM_PROMOS = 'TSOD_TALRONDE_FORM_PROMOS'        -- unit (TYPE mode, human form): promotion types of the Dragon, ';' before, between and after
local KEY_FORM_SELECT = 'TSOD_TALRONDE_FORM_SELECT'        -- player: id of the unit the last switch made, for the UI to select
local KEY_FORM_MODE = 'TSOD_TALRONDE_FORM_MODE'            -- player: FORM_MODE mirrored for the UI
local KEY_FORM_TURN = 'TSOD_TALRONDE_FORM_TURN'            -- player: turn of the last upkeep refund ('ABILITY' mode) and AI supply
local KEY_AI_TURN = 'TSOD_TALRONDE_AI_FORM_TURN'   -- turn the AI's switches and injection last ran
local KEY_BRANCH_SHARES = 'TSOD_TALRONDE_BRANCH_SHARES'    -- player: branch shares left, written by Scripts/TsoDTL_Mithril.lua
local KEY_DRAGON_COUNT = 'TSOD_TALRONDE_DRAGON_COUNT'      -- player: dragon-form units
local KEY_STIM_UNTIL = 'TSOD_TALRONDE_STIM_UNTIL'          -- player: the Enhancer lasts while the turn is below this
local KEY_STIM_READY = 'TSOD_TALRONDE_STIM_READY'          -- player: the next injection is allowed from this turn
local KEY_STIM_COST = 'TSOD_TALRONDE_STIM_COST'            -- player: Gold of the next injection, mirrored for the UI
local KEY_SUPPLY_TURN = 'TSOD_TALRONDE_AI_SUPPLY_TURN'      -- player: turn of the last Envoy the AI was given
local KEY_PARAMS = 'TSOD_TALRONDE_DRAGON_PARAMS'           -- player: "switch move cost;Enhancer turns;cooldown turns;Gold per dragon" at the current game speed, for the UI

local EVENT_SWITCH = 'TSOD_TALRONDE_SWITCH_FORM'
local EVENT_INJECT = 'TSOD_TALRONDE_INJECT_STIMULANT'
local EVENT_ADD_UNIT = 'TSOD_TALRONDE_ADD_BRANCH_UNIT'

local Dragon = {}
local m_TalrondeCivs = {}
local m_EraSteps = {}
local m_Switching = false

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Dragon: ' .. (tostring(text):gsub('%%', '%%%%')))
end

local function GetNum(object, key)
    local value = object:GetProperty(key)
    if value == nil then
        return 0
    end
    return tonumber(value) or 0
end

local function IsTalronde(playerID)
    local player = Players[playerID]
    local config = PlayerConfigurations[playerID]
    return player ~= nil and config ~= nil and player:IsAlive() and player:IsMajor()
        and m_TalrondeCivs[config:GetCivilizationTypeName()] == true
end

local function TalrondeIDs()
    local ids = {}
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        if IsTalronde(player:GetID()) then
            table.insert(ids, player:GetID())
        end
    end
    return ids
end

-- Property writes that skip an unchanged value.
local function SetIfChanged(object, key, value)
    if object:GetProperty(key) ~= value then
        object:SetProperty(key, value)
    end
end

local function AtWar(playerID, otherID)
    local ok, war = pcall(function()
        return Players[playerID]:GetDiplomacy():IsAtWarWith(otherID) == true or Players[otherID]:GetDiplomacy():IsAtWarWith(playerID) == true
    end)
    return ok and war == true
end

local function UnitTypeName(unit)
    local row = GameInfo.Units[unit:GetType()]
    return row ~= nil and row.UnitType or nil
end

local function FindCapital(player)
    local cities = player:GetCities()
    local capital = cities:GetCapitalCity()
    if capital == nil and cities:GetCount() >= 1 then
        for _, city in cities:Members() do
            return city
        end
    end
    return capital
end

-- ---------------------------------------------------------------- Game speed and era

local function SpeedPercent()
    local ok, percent = pcall(function()
        local row = GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()]
        return row ~= nil and row.CostMultiplier or nil
    end)
    if ok and percent ~= nil and percent > 0 then
        return percent
    end
    return 100
end

-- Standard-speed turns to the current game speed, at least 1.
function Dragon.Scale(turns)
    return math.max(1, math.floor((turns * SpeedPercent() + 49) / 100))
end

-- The one place that decides which era the dragon strength follows.
function Dragon.EraIndex(playerID)
    local ok, era
    if ERA_SOURCE == 'PLAYER' then
        ok, era = pcall(function() return Players[playerID]:GetEras():GetEra() end)
    else
        ok, era = pcall(function() return Game.GetEras():GetCurrentEra() end)
    end
    if ok and type(era) == 'number' and era >= 0 then
        return era
    end
    return 0
end

-- ---------------------------------------------------------------- Form of a unit

-- 'ABILITY' mode only: the form a Dragon unit starts in.
local function DefaultState(playerID)
    local player = Players[playerID]
    return (player ~= nil and not player:IsHuman()) and STATE_DRAGON or STATE_ENVOY
end

-- STATE_ENVOY or STATE_DRAGON for an Envoy or Dragon unit, nil for any other unit. In 'TYPE' mode the unit type is the form.
-- In 'ABILITY' mode an AI player's new Dragon unit is a dragon and a human player's starts in human form.
function Dragon.FormOf(unit)
    local name = UnitTypeName(unit)
    if name == ENVOY_TYPE then
        return STATE_ENVOY
    end
    if name ~= DRAGON_TYPE then
        return nil
    end
    if FORM_MODE == 'TYPE' then
        return STATE_DRAGON
    end
    local state = unit:GetProperty(KEY_FORM_STATE)
    if state == nil then
        return DefaultState(unit:GetOwner())
    end
    return state == STATE_DRAGON and STATE_DRAGON or STATE_ENVOY
end

local function EnsureState(unit)
    local state = Dragon.FormOf(unit)
    if state ~= nil then
        SetIfChanged(unit, KEY_FORM_STATE, state)
    end
    return state
end

local function SetAbility(unit, name, want)
    local ability = unit:GetAbility()
    if ability == nil then
        return
    end
    local have = ability:GetAbilityCount(name)
    if have ~= want then
        ability:ChangeAbilityCount(name, want - have)
    end
end

-- Makes the unit's abilities match its form, the era and the Enhancer. Only the Dragon unit carries them.
function Dragon.Sync(unit)
    if UnitTypeName(unit) ~= DRAGON_TYPE then
        return
    end
    local isDragon = Dragon.FormOf(unit) == STATE_DRAGON
    local playerID = unit:GetOwner()
    local player = Players[playerID]
    SetAbility(unit, ABILITY_FORM_ENVOY, isDragon and 0 or 1)
    SetAbility(unit, ABILITY_FORM_DRAGON, isDragon and 1 or 0)
    local era = Dragon.EraIndex(playerID)
    for _, step in ipairs(m_EraSteps) do
        SetAbility(unit, step.ability, (isDragon and era >= step.index) and 1 or 0)
    end
    local stimulated = isDragon and player ~= nil and GetNum(player, KEY_STIM_UNTIL) > Game.GetCurrentGameTurn()
    SetAbility(unit, ABILITY_STIMULANT, stimulated and 1 or 0)
end

local function SafeSync(unit)
    local ok, err = pcall(Dragon.Sync, unit)
    if not ok then
        Log('ability sync failed for unit ' .. tostring(unit:GetID()) .. ': ' .. tostring(err))
    end
end

local function OwnForms(player)
    local list = {}
    for _, unit in player:GetUnits():Members() do
        if Dragon.FormOf(unit) ~= nil then
            table.insert(list, unit)
        end
    end
    return list
end

function Dragon.CountDragons(player)
    local count = 0
    for _, unit in ipairs(OwnForms(player)) do
        if Dragon.FormOf(unit) == STATE_DRAGON then
            count = count + 1
        end
    end
    return count
end

-- Gold a human-form Dragon unit would pay over an Envoy: refunded once per turn while it is in human form ('ABILITY' mode only;
-- in 'TYPE' mode each unit type pays its own upkeep).
local function UpkeepGap()
    local dragon, envoy = GameInfo.Units[DRAGON_TYPE], GameInfo.Units[ENVOY_TYPE]
    if dragon == nil or envoy == nil then
        return 0
    end
    return math.max(0, (dragon.Maintenance or 0) - (envoy.Maintenance or 0))
end

-- ---------------------------------------------------------------- Switching form

-- True when the unit stands in the territory of a player that Talronde is not at war with.
function Dragon.InPeacefulForeignLand(playerID, unit)
    local plot = Map.GetPlot(unit:GetX(), unit:GetY())
    local ownerID = plot ~= nil and plot:GetOwner() or -1
    if ownerID == nil or ownerID < 0 or ownerID == playerID then
        return false
    end
    local owner = Players[ownerID]
    if owner == nil or owner:IsBarbarian() then
        return false
    end
    return not AtWar(playerID, ownerID)
end

-- Why a switch is refused now, or nil. Same order as the UI's preview.
function Dragon.SwitchBlock(playerID, unit)
    if unit == nil then
        return 'NO_UNIT'
    end
    local form = Dragon.FormOf(unit)
    if form == nil then
        return 'NOT_DRAGON'
    end
    if FORM_MODE ~= 'TYPE' and UnitTypeName(unit) == ENVOY_TYPE then
        return 'FIXED_FORM'
    end
    if unit:GetMovesRemaining() <= 0 then
        return 'NO_MOVES'
    end
    if form == STATE_ENVOY and Dragon.InPeacefulForeignLand(playerID, unit) then
        return 'FOREIGN'
    end
    return nil
end

local function ExperiencePoints(unit)
    local ok, points = pcall(function() return unit:GetExperience():GetExperiencePoints() end)
    return ok and points or 0
end

local function PromotionClass()
    local row = GameInfo.Units[DRAGON_TYPE]
    return row ~= nil and row.PromotionClass or nil
end

-- ';' before, between and after the promotion types the unit holds.
local function PromotionList(unit)
    local names = {}
    local class = PromotionClass()
    local ok, err = pcall(function()
        local experience = unit:GetExperience()
        for row in GameInfo.UnitPromotions() do
            if row.PromotionClass == class and experience:HasPromotion(row.Index) then
                table.insert(names, row.UnitPromotionType)
            end
        end
    end)
    if not ok then
        Log('promotion read failed: ' .. tostring(err))
    end
    return ';' .. table.concat(names, ';') .. ';'
end

-- What the new body inherits. A Dragon being turned into an Envoy hands over its live experience; an Envoy carries the record it was given.
local function Capture(unit, wasDragon)
    local snapshot = { damage = unit:GetDamage(), moves = unit:GetMovesRemaining() }
    if wasDragon then
        snapshot.xp, snapshot.promos = ExperiencePoints(unit), PromotionList(unit)
    else
        snapshot.xp, snapshot.promos = GetNum(unit, KEY_FORM_XP), unit:GetProperty(KEY_FORM_PROMOS) or ';'
    end
    return snapshot
end

local function ApplyExperience(unit, snapshot)
    local ok, err = pcall(function()
        local experience = unit:GetExperience()
        local missing = snapshot.xp - experience:GetExperiencePoints()
        if missing > 0 then
            experience:ChangeExperience(missing)
        end
        for name in snapshot.promos:gmatch(';([^;]+)') do
            local row = GameInfo.UnitPromotions[name]
            if row ~= nil and not experience:HasPromotion(row.Index) then
                experience:SetPromotion(row.Index)
            end
        end
    end)
    if not ok then
        Log('experience and promotions not inherited: ' .. tostring(err))
    end
end

local function Restore(body, snapshot, target)
    body:SetDamage(snapshot.damage)
    body:SetProperty(KEY_FORM_STATE, target)
    if target == STATE_DRAGON then
        ApplyExperience(body, snapshot)
        body:SetProperty(KEY_FORM_XP, 0)
        body:SetProperty(KEY_FORM_PROMOS, ';')
    else
        body:SetProperty(KEY_FORM_XP, snapshot.xp)
        body:SetProperty(KEY_FORM_PROMOS, snapshot.promos)
    end
    SafeSync(body)
    local left = math.max(0, snapshot.moves - SWITCH_MOVE_COST)
    body:ChangeMovesRemaining(left - body:GetMovesRemaining())
end

-- A new unit on the tile if it takes one, else on a free land tile around.
local function CreateBody(playerID, typeName, x, y)
    local body = UnitManager.InitUnit(playerID, typeName, x, y)
    if body ~= nil and body:GetX() == x and body:GetY() == y then
        return body
    end
    if body ~= nil then
        UnitManager.Kill(body)
    end
    for direction = 0, 5 do
        local plot = Map.GetAdjacentPlot(x, y, direction)
        if plot ~= nil and not plot:IsWater() and not plot:IsMountain() then
            body = UnitManager.InitUnit(playerID, typeName, plot:GetX(), plot:GetY())
            if body ~= nil and body:GetX() == plot:GetX() and body:GetY() == plot:GetY() then
                return body
            end
            if body ~= nil then
                UnitManager.Kill(body)
            end
        end
    end
    return nil
end

local function SwitchAbility(unit, target)
    local moves = unit:GetMovesRemaining()
    unit:SetProperty(KEY_FORM_STATE, target)
    Dragon.Sync(unit)
    unit:ChangeMovesRemaining(math.max(0, moves - SWITCH_MOVE_COST) - unit:GetMovesRemaining())
    return unit
end

-- The new body exists before the old unit is removed, so a failed switch loses nothing.
local function SwitchType(player, unit, target)
    local snapshot = Capture(unit, target == STATE_ENVOY)
    m_Switching = true
    local ok, body = pcall(function()
        local created = CreateBody(player:GetID(), target == STATE_DRAGON and DRAGON_TYPE or ENVOY_TYPE, unit:GetX(), unit:GetY())
        if created == nil then
            error('no free tile for the new body')
        end
        UnitManager.Kill(unit)
        Restore(created, snapshot, target)
        return created
    end)
    m_Switching = false
    if not ok then
        error(body, 0)
    end
    player:SetProperty(KEY_FORM_SELECT, body:GetID())
    return body
end

-- Returns 'OK' or the reason the command was refused; a refusal changes nothing.
function Dragon.SwitchForm(playerID, unitID)
    if not IsTalronde(playerID) then
        return 'NOT_TALRONDE'
    end
    local player = Players[playerID]
    local unit = type(unitID) == 'number' and player:GetUnits():FindID(unitID) or nil
    local reason = Dragon.SwitchBlock(playerID, unit)
    if reason ~= nil then
        return reason
    end
    local target = Dragon.FormOf(unit) == STATE_DRAGON and STATE_ENVOY or STATE_DRAGON
    local ok, result = pcall(function()
        if FORM_MODE == 'TYPE' then
            return SwitchType(player, unit, target)
        end
        return SwitchAbility(unit, target)
    end)
    if not ok then
        Log('switch failed: ' .. tostring(result))
        return 'FAILED'
    end
    Log('player ' .. playerID .. ' unit ' .. unitID .. ' is now ' .. (target == STATE_DRAGON and 'a dragon' or 'human') .. ' (unit ' .. result:GetID() .. ', ' .. FORM_MODE .. ')')
    Dragon.Mirror(player)
    return 'OK'
end

-- ---------------------------------------------------------------- Enhancer

-- Publishes the dragon-form count, the cost of the next injection and the numbers the button texts show.
function Dragon.Mirror(player)
    local count = Dragon.CountDragons(player)
    SetIfChanged(player, KEY_DRAGON_COUNT, count)
    SetIfChanged(player, KEY_STIM_COST, count * STIM_COST_PER_DRAGON)
    SetIfChanged(player, KEY_PARAMS, table.concat({ SWITCH_MOVE_COST, Dragon.Scale(STIM_TURNS), Dragon.Scale(STIM_COOLDOWN), STIM_COST_PER_DRAGON }, ';'))
    return count
end

-- Why an injection is refused now, or nil. Same order as the UI's preview.
function Dragon.InjectBlock(player)
    local turn = Game.GetCurrentGameTurn()
    if GetNum(player, KEY_STIM_UNTIL) > turn then
        return 'ACTIVE'
    end
    if turn < GetNum(player, KEY_STIM_READY) then
        return 'COOLDOWN'
    end
    local count = Dragon.CountDragons(player)
    if count < 1 then
        return 'NO_DRAGON'
    end
    if player:GetTreasury():GetGoldBalance() < count * STIM_COST_PER_DRAGON then
        return 'NO_GOLD'
    end
    return nil
end

-- Returns 'OK' or the reason the command was refused; a refusal changes nothing.
function Dragon.Inject(playerID)
    if not IsTalronde(playerID) then
        return 'NOT_TALRONDE'
    end
    local player = Players[playerID]
    local reason = Dragon.InjectBlock(player)
    if reason ~= nil then
        return reason
    end
    local turn = Game.GetCurrentGameTurn()
    local count = Dragon.CountDragons(player)
    player:GetTreasury():ChangeGoldBalance(-count * STIM_COST_PER_DRAGON)
    player:SetProperty(KEY_STIM_UNTIL, turn + Dragon.Scale(STIM_TURNS))
    player:SetProperty(KEY_STIM_READY, turn + Dragon.Scale(STIM_COOLDOWN))
    for _, unit in ipairs(OwnForms(player)) do
        SafeSync(unit)
    end
    Dragon.Mirror(player)
    Log('player ' .. playerID .. ' injected the Enhancer into ' .. count .. ' dragons, until turn ' .. GetNum(player, KEY_STIM_UNTIL))
    return 'OK'
end

local function AtWarWithAnyone(playerID)
    local lists = { PlayerManager.GetAliveMajors() }
    if PlayerManager.GetAliveMinors ~= nil then
        table.insert(lists, PlayerManager.GetAliveMinors())
    end
    for _, list in ipairs(lists) do
        for _, other in ipairs(list) do
            if other:GetID() ~= playerID and AtWar(playerID, other:GetID()) then
                return true
            end
        end
    end
    return false
end

-- 'TYPE' mode, AI player: the AI trains Envoys and cannot train the Dragon, so each turn every Envoy becomes a Dragon, except the AI_KEEP_ENVOYS
-- lowest-numbered ones while a branch share is left (the branch round in Scripts/TsoDTL_Mithril.lua needs a human-form unit).
-- A refused switch (no movement, peaceful foreign land) is retried next turn. Returns the number of Dragons made.
function Dragon.AiMorph(playerID)
    local player = Players[playerID]
    if FORM_MODE ~= 'TYPE' or player:IsHuman() then
        return 0
    end
    local keep = GetNum(player, KEY_BRANCH_SHARES) >= 1 and AI_KEEP_ENVOYS or 0
    local envoys = {}
    for _, unit in ipairs(OwnForms(player)) do
        if UnitTypeName(unit) == ENVOY_TYPE then
            table.insert(envoys, unit:GetID())
        end
    end
    table.sort(envoys)
    local made = 0
    for index = keep + 1, #envoys do
        if Dragon.SwitchForm(playerID, envoys[index]) == 'OK' then
            made = made + 1
        end
    end
    return made
end

-- The cap of the supply: units an AI keeps before it is given no more.
function Dragon.SupplyCap(playerID)
    return AI_SUPPLY_CAP_BASE + AI_SUPPLY_CAP_PER_ERA * Dragon.EraIndex(playerID)
end

local function KnowsTech(player, typeName)
    local row = GameInfo.Units[typeName]
    local tech = row ~= nil and row.PrereqTech or nil
    if tech == nil then
        return false
    end
    local ok, has = pcall(function() return player:GetTechs():HasTech(GameInfo.Technologies[tech].Index) end)
    return ok and has == true
end

-- An AI Talronde player is given one Envoy at its capital when the interval has passed since the last gift, it holds the tech and it is under the cap.
-- A failed placement is retried next turn. Returns true when a unit was given.
function Dragon.AiSupply(playerID)
    local player = Players[playerID]
    if player:IsHuman() then
        return false
    end
    local typeName = FORM_MODE == 'TYPE' and ENVOY_TYPE or DRAGON_TYPE
    if not KnowsTech(player, typeName) then
        return false
    end
    local turn, last = Game.GetCurrentGameTurn(), player:GetProperty(KEY_SUPPLY_TURN)
    if last ~= nil and turn - last < Dragon.Scale(AI_SUPPLY_INTERVAL) then
        return false
    end
    local have, cap = #OwnForms(player), Dragon.SupplyCap(playerID)
    local capital = have < cap and FindCapital(player) or nil
    if capital == nil then
        return false
    end
    local body = CreateBody(playerID, typeName, capital:GetX(), capital:GetY())
    if body == nil then
        Log('AI player ' .. playerID .. ' could not be given a unit near its capital')
        return false
    end
    player:SetProperty(KEY_SUPPLY_TURN, turn)
    Log('AI player ' .. playerID .. ' was given unit ' .. body:GetID() .. ' (' .. typeName .. '), units ' .. (have + 1) .. ' of ' .. cap)
    return true
end

-- An AI Talronde player injects when it has enough dragon-form units and is at war.
function Dragon.AiRound(playerID)
    local player = Players[playerID]
    if player:IsHuman() or GetNum(player, KEY_DRAGON_COUNT) < AI_STIM_MIN_DRAGONS or not AtWarWithAnyone(playerID) then
        return false
    end
    return Dragon.Inject(playerID) == 'OK'
end

-- ---------------------------------------------------------------- Per turn

function Dragon.ProcessTurn(playerID)
    if not IsTalronde(playerID) then
        return
    end
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    SetIfChanged(player, KEY_FORM_MODE, FORM_MODE)
    local humanCarriers = 0
    for _, unit in ipairs(OwnForms(player)) do
        local state = EnsureState(unit)
        SafeSync(unit)
        if state == STATE_ENVOY and FORM_MODE ~= 'TYPE' and UnitTypeName(unit) == DRAGON_TYPE then
            humanCarriers = humanCarriers + 1
        end
    end
    Dragon.Mirror(player)
    if player:GetProperty(KEY_FORM_TURN) ~= turn then
        player:SetProperty(KEY_FORM_TURN, turn)
        local refund = humanCarriers * UpkeepGap()
        if refund > 0 then
            player:GetTreasury():ChangeGoldBalance(refund)
        end
        Dragon.AiSupply(playerID)
    end
end

-- The AI's switches and injection. Unit moves are still 0 during PlayerTurnStarted, which refuses every switch;
-- PlayerTurnStartComplete fires once they are restored and before the AI moves. Safe to repeat.
function Dragon.ProcessAiTurn(playerID)
    if not IsTalronde(playerID) or Players[playerID]:IsHuman() then
        return
    end
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    if player:GetProperty(KEY_AI_TURN) == turn then
        return
    end
    player:SetProperty(KEY_AI_TURN, turn)
    Dragon.AiMorph(playerID)
    Dragon.Mirror(player)
    Dragon.AiRound(playerID)
end

local function OnPlayerTurnStarted(playerID)
    Dragon.ProcessTurn(playerID)
end

local function OnPlayerTurnStartComplete(playerID)
    Dragon.ProcessAiTurn(playerID)
end

-- The Envoy is on the branch list by default; in 'ABILITY' mode the Dragon unit carries the human form, so it joins too.
-- The call goes out after every script has loaded, because Mithril.lua loads after this file.
local function AddBranchUnits()
    local ok, err = pcall(function()
        GameEvents[EVENT_ADD_UNIT].Call(ENVOY_TYPE)
        if FORM_MODE ~= 'TYPE' then
            GameEvents[EVENT_ADD_UNIT].Call(DRAGON_TYPE)
        end
    end)
    if not ok then
        Log('branch unit list not reachable: ' .. tostring(err))
    end
end

local function OnLoadScreenClose()
    AddBranchUnits()
    for _, id in ipairs(TalrondeIDs()) do
        Dragon.ProcessTurn(id)
    end
end

-- A unit built, created by a swap or loaded gets its form and abilities; the swap itself sets them, so it is skipped.
local function OnUnitAdded(playerID, unitID)
    if m_Switching or not IsTalronde(playerID) then
        return
    end
    local unit = Players[playerID]:GetUnits():FindID(unitID)
    if unit ~= nil and EnsureState(unit) ~= nil then
        SafeSync(unit)
    end
end

-- The unit command passes (playerID, unitID, params); a player operation passes (playerID, params).
local function OnSwitchForm(playerID, unitID)
    local result = Dragon.SwitchForm(playerID, unitID)
    Log('switch form by player ' .. tostring(playerID) .. ' unit ' .. tostring(unitID) .. ': ' .. result)
end

local function OnInject(playerID)
    local result = Dragon.Inject(playerID)
    Log('inject by player ' .. tostring(playerID) .. ': ' .. result)
end

local function CollectData()
    for row in GameInfo.CivilizationTraits() do
        if row.TraitType == CIV_TRAIT then
            m_TalrondeCivs[row.CivilizationType] = true
        end
    end
    for _, suffix in ipairs(ERA_STEPS) do
        local era = GameInfo.Eras['ERA_' .. suffix]
        if era ~= nil then
            table.insert(m_EraSteps, { ability = ERA_ABILITY_PREFIX .. suffix, index = era.Index })
        end
    end
end

-- One unavailable event must not stop the others from registering.
local function Register(owner, name, handler)
    local ok, err = pcall(function() owner[name].Add(handler) end)
    if not ok then
        Log('event ' .. name .. ' not available: ' .. tostring(err))
    end
end

CollectData()
Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Register(GameEvents, 'PlayerTurnStartComplete', OnPlayerTurnStartComplete)
Register(Events, 'UnitAddedToMap', OnUnitAdded)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(GameEvents, EVENT_SWITCH, OnSwitchForm)
Register(GameEvents, EVENT_INJECT, OnInject)
Log('script loaded')

return Dragon
