-- Talronde Dragon (Gameplay): form switching of the Mithril Dragon Envoy and the Pureblood Dragon, the era-anchored dragon strength, the national Enhancer.
-- Rules are in docs/impl-plan.md sections 2.7 and 3.3. State is in unit and player properties; every step is idempotent, so a load or a repeated hook changes nothing.
-- FORM_MODE and ERA_SOURCE are the two central switches. The abilities and their amounts are in Core/TsoDTL_Dragon.sql.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, Guarded, Register, Attempt = T.Kit('Dragon')
local GetNum, SetIfChanged, IsTalronde, UnitTypeName = T.GetNum, T.SetIfChanged, T.IsTalronde, T.UnitTypeName

local ENVOY_TYPE = 'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY'
local DRAGON_TYPE = 'UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON'
local ABILITY_FORM_ENVOY = 'ABILITY_TSOD_TALRONDE_DRAGON_FORM_ENVOY'
local ABILITY_FORM_DRAGON = 'ABILITY_TSOD_TALRONDE_DRAGON_FORM_DRAGON'
local ABILITY_STIMULANT = 'ABILITY_TSOD_TALRONDE_STIMULANT'
local ERA_ABILITY_PREFIX = 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_'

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
local m_Switching = false

Dragon.Scale = T.Scale

-- The one place that decides which era the dragon strength follows.
function Dragon.EraIndex(playerID)
    return T.EraIndex(ERA_SOURCE, playerID)
end

-- ---------------------------------------------------------------- Form of a unit

-- STATE_ENVOY or STATE_DRAGON for an Envoy or Dragon unit, nil for any other unit. In 'TYPE' mode the unit type is the form.
-- In 'ABILITY' mode an AI player's new Dragon unit is a dragon and a human player's starts in human form.
function Dragon.FormOf(unit)
    local name = UnitTypeName(unit)
    if name == ENVOY_TYPE then return STATE_ENVOY end
    if name ~= DRAGON_TYPE then return nil end
    if FORM_MODE == 'TYPE' then return STATE_DRAGON end
    local state, owner = unit:GetProperty(KEY_FORM_STATE), Players[unit:GetOwner()]
    if state == nil then return owner ~= nil and not owner:IsHuman() and STATE_DRAGON or STATE_ENVOY end
    return state == STATE_DRAGON and STATE_DRAGON or STATE_ENVOY
end

-- The Envoys and Dragons of the player, or only those in the given form.
local function Forms(player, wanted)
    local list = {}
    for _, unit in player:GetUnits():Members() do
        local form = Dragon.FormOf(unit)
        if form ~= nil and (wanted == nil or form == wanted) then table.insert(list, unit) end
    end
    return list
end

-- Makes the unit's abilities match its form, the era and the Enhancer. Only the Dragon unit carries them.
function Dragon.Sync(unit)
    if UnitTypeName(unit) ~= DRAGON_TYPE then return end
    local isDragon, playerID = Dragon.FormOf(unit) == STATE_DRAGON, unit:GetOwner()
    T.SetAbility(unit, ABILITY_FORM_ENVOY, not isDragon)
    T.SetAbility(unit, ABILITY_FORM_DRAGON, isDragon)
    T.SyncEraSteps(unit, ERA_ABILITY_PREFIX, isDragon and Dragon.EraIndex(playerID) or -1)
    T.SetAbility(unit, ABILITY_STIMULANT, isDragon and GetNum(Players[playerID], KEY_STIM_UNTIL) > Game.GetCurrentGameTurn())
end

local function SafeSync(unit)
    Attempt('ability sync failed for unit ' .. unit:GetID(), Dragon.Sync, unit)
end

-- Records the form of an Envoy or Dragon unit and syncs its abilities; any other unit is left alone.
local function SyncForm(unit)
    local form = Dragon.FormOf(unit)
    if form == nil then return end
    SetIfChanged(unit, KEY_FORM_STATE, form)
    SafeSync(unit)
end

-- Publishes the dragon-form count, the cost of the next injection and the numbers the button texts show.
local function Mirror(player)
    local count = #Forms(player, STATE_DRAGON)
    SetIfChanged(player, KEY_DRAGON_COUNT, count)
    SetIfChanged(player, KEY_STIM_COST, count * STIM_COST_PER_DRAGON)
    SetIfChanged(player, KEY_PARAMS, table.concat({ SWITCH_MOVE_COST, T.Scale(STIM_TURNS), T.Scale(STIM_COOLDOWN), STIM_COST_PER_DRAGON }, ';'))
end

-- ---------------------------------------------------------------- Switching form

-- True when the unit stands in the territory of a player that Talronde is not at war with.
local function InPeacefulForeignLand(playerID, unit)
    local plot = T.PlotOf(unit)
    local ownerID = plot ~= nil and plot:GetOwner() or -1
    local owner = ownerID >= 0 and ownerID ~= playerID and Players[ownerID] or nil
    return owner ~= nil and not owner:IsBarbarian() and not T.AtWar(playerID, ownerID)
end

-- Why a switch is refused now, or nil. Same order as the UI's preview.
local function SwitchBlock(playerID, unit)
    if unit == nil then return 'NO_UNIT' end
    local form = Dragon.FormOf(unit)
    if form == nil then return 'NOT_DRAGON' end
    if FORM_MODE ~= 'TYPE' and UnitTypeName(unit) == ENVOY_TYPE then return 'FIXED_FORM' end
    if unit:GetMovesRemaining() <= 0 then return 'NO_MOVES' end
    if form == STATE_ENVOY and InPeacefulForeignLand(playerID, unit) then return 'FOREIGN' end
    return nil
end

local function ExperiencePoints(unit)
    return T.Try(0, function() return unit:GetExperience():GetExperiencePoints() end)
end

-- ';' before, between and after the promotion types the unit holds.
local function PromotionList(unit)
    local names, class = {}, GameInfo.Units[DRAGON_TYPE].PromotionClass
    Guarded('promotion read', function()
        local experience = unit:GetExperience()
        for row in GameInfo.UnitPromotions() do
            if row.PromotionClass == class and experience:HasPromotion(row.Index) then table.insert(names, row.UnitPromotionType) end
        end
    end)
    return ';' .. table.concat(names, ';') .. ';'
end

local function ApplyExperience(unit, points, promotions)
    local experience = unit:GetExperience()
    local missing = points - experience:GetExperiencePoints()
    if missing > 0 then experience:ChangeExperience(missing) end
    for name in promotions:gmatch(';([^;]+)') do
        local row = GameInfo.UnitPromotions[name]
        if row ~= nil and not experience:HasPromotion(row.Index) then experience:SetPromotion(row.Index) end
    end
end

-- A new unit on the tile if it takes one, else on a free land tile around.
local function CreateBody(playerID, typeName, x, y)
    local body = T.CreateUnitAt(playerID, typeName, x, y)
    for direction = 0, 5 do
        local plot = body == nil and Map.GetAdjacentPlot(x, y, direction) or nil
        if plot ~= nil and not plot:IsWater() and not plot:IsMountain() then body = T.CreateUnitAt(playerID, typeName, plot:GetX(), plot:GetY()) end
    end
    return body
end

-- Leaves the unit with the movement it had before the switch, less SWITCH_MOVE_COST.
local function ChargeMove(unit, before)
    unit:ChangeMovesRemaining(math.max(0, before - SWITCH_MOVE_COST) - unit:GetMovesRemaining())
end

local function SwitchAbility(player, unit, target)
    local moves = unit:GetMovesRemaining()
    unit:SetProperty(KEY_FORM_STATE, target)
    Dragon.Sync(unit)
    ChargeMove(unit, moves)
    return unit
end

-- The new body exists before the old unit is removed, so a failed switch loses nothing.
-- A Dragon being turned into an Envoy hands over its live experience, which the Envoy keeps as a record; a Dragon made from an Envoy applies that record.
local function SwitchType(player, unit, target)
    local toDragon, damage, moves = target == STATE_DRAGON, unit:GetDamage(), unit:GetMovesRemaining()
    local points = toDragon and GetNum(unit, KEY_FORM_XP) or ExperiencePoints(unit)
    local promotions = toDragon and (unit:GetProperty(KEY_FORM_PROMOS) or ';') or PromotionList(unit)
    local body = CreateBody(player:GetID(), toDragon and DRAGON_TYPE or ENVOY_TYPE, unit:GetX(), unit:GetY())
    if body == nil then error('no free tile for the new body') end
    UnitManager.Kill(unit)
    body:SetDamage(damage)
    body:SetProperty(KEY_FORM_STATE, target)
    if toDragon then Attempt('experience and promotions not inherited', ApplyExperience, body, points, promotions) end
    body:SetProperty(KEY_FORM_XP, toDragon and 0 or points)
    body:SetProperty(KEY_FORM_PROMOS, toDragon and ';' or promotions)
    SafeSync(body)
    ChargeMove(body, moves)
    player:SetProperty(KEY_FORM_SELECT, body:GetID())
    return body
end

-- Returns 'OK' or the reason the command was refused; a refusal changes nothing.
function Dragon.SwitchForm(playerID, unitID)
    if not IsTalronde(playerID) then return 'NOT_TALRONDE' end
    local player = Players[playerID]
    local unit = type(unitID) == 'number' and T.FindUnit(playerID, unitID) or nil
    local reason = SwitchBlock(playerID, unit)
    if reason ~= nil then return reason end
    local target = Dragon.FormOf(unit) == STATE_DRAGON and STATE_ENVOY or STATE_DRAGON
    m_Switching = true
    local ok, body = Guarded('switch', FORM_MODE == 'TYPE' and SwitchType or SwitchAbility, player, unit, target)
    m_Switching = false
    if not ok then return 'FAILED' end
    Log('player ' .. playerID .. ' unit ' .. unitID .. ' is now ' .. (target == STATE_DRAGON and 'a dragon' or 'human')
        .. ' (unit ' .. body:GetID() .. ', ' .. FORM_MODE .. ')')
    Mirror(player)
    return 'OK'
end

-- ---------------------------------------------------------------- Enhancer

-- Why an injection into count dragons is refused now, or nil. Same order as the UI's preview.
local function InjectBlock(player, count)
    local turn = Game.GetCurrentGameTurn()
    if GetNum(player, KEY_STIM_UNTIL) > turn then return 'ACTIVE' end
    if turn < GetNum(player, KEY_STIM_READY) then return 'COOLDOWN' end
    if count < 1 then return 'NO_DRAGON' end
    if player:GetTreasury():GetGoldBalance() < count * STIM_COST_PER_DRAGON then return 'NO_GOLD' end
    return nil
end

-- Returns 'OK' or the reason the command was refused; a refusal changes nothing.
function Dragon.Inject(playerID)
    if not IsTalronde(playerID) then return 'NOT_TALRONDE' end
    local player, turn = Players[playerID], Game.GetCurrentGameTurn()
    local count = #Forms(player, STATE_DRAGON)
    local reason = InjectBlock(player, count)
    if reason ~= nil then return reason end
    player:GetTreasury():ChangeGoldBalance(-count * STIM_COST_PER_DRAGON)
    player:SetProperty(KEY_STIM_UNTIL, turn + T.Scale(STIM_TURNS))
    player:SetProperty(KEY_STIM_READY, turn + T.Scale(STIM_COOLDOWN))
    for _, unit in ipairs(Forms(player)) do SafeSync(unit) end
    Mirror(player)
    Log('player ' .. playerID .. ' injected the Enhancer into ' .. count .. ' dragons, until turn ' .. GetNum(player, KEY_STIM_UNTIL))
    return 'OK'
end

-- ---------------------------------------------------------------- AI

local function AtWarWithAnyone(playerID)
    for _, list in ipairs({ PlayerManager.GetAliveMajors(), T.Try({}, PlayerManager.GetAliveMinors) }) do
        for _, other in ipairs(list) do
            if other:GetID() ~= playerID and T.AtWar(playerID, other:GetID()) then return true end
        end
    end
    return false
end

-- 'TYPE' mode, AI player: the AI trains Envoys and cannot train the Dragon, so each turn every Envoy becomes a Dragon, except the AI_KEEP_ENVOYS
-- lowest-numbered ones while a branch share is left (the branch round in Scripts/TsoDTL_Mithril.lua needs a human-form unit).
-- A refused switch (no movement, peaceful foreign land) is retried next turn. Returns the number of Dragons made.
function Dragon.AiMorph(playerID)
    local player, envoys, made = Players[playerID], {}, 0
    if FORM_MODE ~= 'TYPE' or player:IsHuman() then return 0 end
    for _, unit in ipairs(Forms(player, STATE_ENVOY)) do table.insert(envoys, unit:GetID()) end
    table.sort(envoys)
    for index = (GetNum(player, KEY_BRANCH_SHARES) >= 1 and AI_KEEP_ENVOYS or 0) + 1, #envoys do
        if Dragon.SwitchForm(playerID, envoys[index]) == 'OK' then made = made + 1 end
    end
    return made
end

-- The cap of the supply: units an AI keeps before it is given no more.
function Dragon.SupplyCap(playerID)
    return AI_SUPPLY_CAP_BASE + AI_SUPPLY_CAP_PER_ERA * Dragon.EraIndex(playerID)
end

-- An AI Talronde player is given one Envoy at its capital when the interval has passed since the last gift, it holds the tech and it is under the cap.
-- A failed placement is retried next turn. Returns true when a unit was given.
function Dragon.AiSupply(playerID)
    local player, typeName = Players[playerID], FORM_MODE == 'TYPE' and ENVOY_TYPE or DRAGON_TYPE
    if player:IsHuman() or T.Try(false, T.HasTech, player, GameInfo.Units[typeName].PrereqTech) ~= true then return false end
    local turn, last = Game.GetCurrentGameTurn(), player:GetProperty(KEY_SUPPLY_TURN)
    if last ~= nil and turn - last < T.Scale(AI_SUPPLY_INTERVAL) then return false end
    local have, cap = #Forms(player), Dragon.SupplyCap(playerID)
    local capital = have < cap and T.FindCapital(player) or nil
    if capital == nil then return false end
    local body = CreateBody(playerID, typeName, capital:GetX(), capital:GetY())
    if body == nil then
        Log('AI player ' .. playerID .. ' could not be given a unit near its capital')
        return false
    end
    player:SetProperty(KEY_SUPPLY_TURN, turn)
    Log('AI player ' .. playerID .. ' was given unit ' .. body:GetID() .. ' (' .. typeName .. '), units ' .. (have + 1) .. ' of ' .. cap)
    return true
end

-- ---------------------------------------------------------------- Per turn

-- 'ABILITY' mode only: the Gold a human-form Dragon unit pays over an Envoy, once per such unit. In 'TYPE' mode each unit type pays its own upkeep.
local function UpkeepRefund(player)
    if FORM_MODE == 'TYPE' then return 0 end
    local carriers = 0
    for _, unit in ipairs(Forms(player, STATE_ENVOY)) do
        if UnitTypeName(unit) == DRAGON_TYPE then carriers = carriers + 1 end
    end
    return carriers * math.max(0, (GameInfo.Units[DRAGON_TYPE].Maintenance or 0) - (GameInfo.Units[ENVOY_TYPE].Maintenance or 0))
end

function Dragon.ProcessTurn(playerID)
    if not IsTalronde(playerID) then return end
    local player = Players[playerID]
    SetIfChanged(player, KEY_FORM_MODE, FORM_MODE)
    for _, unit in player:GetUnits():Members() do SyncForm(unit) end
    Mirror(player)
    if T.OncePerTurn(player, KEY_FORM_TURN) then
        local refund = UpkeepRefund(player)
        if refund > 0 then player:GetTreasury():ChangeGoldBalance(refund) end
        Dragon.AiSupply(playerID)
    end
end

-- The AI's switches, then the injection when it has enough dragon-form units and is at war. Unit moves are still 0 during PlayerTurnStarted,
-- which refuses every switch; PlayerTurnStartComplete fires once they are restored and before the AI moves. Safe to repeat.
function Dragon.ProcessAiTurn(playerID)
    local player = Players[playerID]
    if not IsTalronde(playerID) or player:IsHuman() or not T.OncePerTurn(player, KEY_AI_TURN) then return end
    Dragon.AiMorph(playerID)
    Mirror(player)
    if GetNum(player, KEY_DRAGON_COUNT) >= AI_STIM_MIN_DRAGONS and AtWarWithAnyone(playerID) then Dragon.Inject(playerID) end
end

-- ---------------------------------------------------------------- Events

-- The Envoy is on the branch list by default; in 'ABILITY' mode the Dragon unit carries the human form, so it joins too.
-- The call goes out after every script has loaded, because Mithril.lua loads after this file.
local function OnLoadScreenClose()
    Attempt('branch unit list not reachable', function()
        GameEvents[EVENT_ADD_UNIT].Call(ENVOY_TYPE)
        if FORM_MODE ~= 'TYPE' then GameEvents[EVENT_ADD_UNIT].Call(DRAGON_TYPE) end
    end)
    for _, id in ipairs(T.MajorIDs(IsTalronde)) do Dragon.ProcessTurn(id) end
end

-- A unit built, created by a swap or loaded gets its form and abilities; the swap itself sets them, so it is skipped.
local function OnUnitAdded(playerID, unitID)
    local unit = not m_Switching and IsTalronde(playerID) and T.FindUnit(playerID, unitID) or nil
    if unit ~= nil then SyncForm(unit) end
end

-- The unit command passes (playerID, unitID, params); a player operation passes (playerID, params).
local function OnSwitchForm(playerID, unitID)
    Log('switch form by player ' .. tostring(playerID) .. ' unit ' .. tostring(unitID) .. ': ' .. Dragon.SwitchForm(playerID, unitID))
end

local function OnInject(playerID)
    Log('inject by player ' .. tostring(playerID) .. ': ' .. Dragon.Inject(playerID))
end

Register(GameEvents, 'PlayerTurnStarted', Dragon.ProcessTurn)
Register(GameEvents, 'PlayerTurnStartComplete', Dragon.ProcessAiTurn)
Register(Events, 'UnitAddedToMap', OnUnitAdded)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(GameEvents, EVENT_SWITCH, OnSwitchForm)
Register(GameEvents, EVENT_INJECT, OnInject)
Log('script loaded')

return Dragon
