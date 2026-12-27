-- P3 (#79), UI side: the requests a player makes. State: InGame. Run through drive/common.sh: ui heroes_p3_ui.lua <CMD>
-- CMD: summon (queue the hero project in the capital; prep first, then finish with the Gameplay side) | switch_dragon | switch_envoy | cast
--      | move (one tile) | attack (against the enemy, at range) | select (select the unit and look at it, default)
--      | melee (MOVE_TO with the ATTACK modifier) | rightclick (the order Civ6Common.lua picks for a right click) | attackinfo (strengths,
--      CanStartOperation and failure reasons both ways, path, simulated results) | cancel | queue | walk (MOVE_TO onto the locked target)
--      | read (the unit, hero and target tiles; run it once UI.IsGameCoreBusy() is false, see "settle" in drive/common.sh)
-- All but summon, switch and cast act on the probe unit of the Gameplay side ("subject"), else on the body, and on its locked target.
local cmd = CMD or 'select'
CMD = nil
local function say(text) print('TSODTL_PROBE heroes p3ui ' .. text) end
local pid = Game.GetLocalPlayer()
local player = Players[pid]
local KEY = 'TSOD_TALRONDE_HEROES_PROBE_'
local bodyID = player:GetProperty('TSOD_TALRONDE_MELITA_BODY')
local body = bodyID ~= nil and player:GetUnits():FindID(bodyID) or nil
local subjectID = player:GetProperty(KEY .. 'SUBJECT')
local unit = body
if subjectID ~= nil then unit = player:GetUnits():FindID(subjectID) end

if cmd == 'summon' then
    local city = player:GetCities():GetCapitalCity()
    local project = GameInfo.Projects['PROJECT_CREATE_HERO_TSOD_TALRONDE_MELITA']
    local params = {}
    params[CityOperationTypes.PARAM_PROJECT_TYPE] = project.Hash
    params[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_EXCLUSIVE
    local can = city:GetBuildQueue():CanProduce(project.Hash, true)
    CityManager.RequestOperation(city, CityOperationTypes.BUILD, params)
    return say('summon canProduce=' .. tostring(can))
end
if (cmd == 'switch_dragon' or cmd == 'switch_envoy' or cmd == 'cast') and body == nil then return say('no body on record') end
if unit == nil and cmd ~= 'read' then return say(cmd .. ' no unit: no body on record, or the subject is gone') end
local function orderParams(plot, modifiers)
    return { [UnitOperationTypes.PARAM_X] = plot:GetX(), [UnitOperationTypes.PARAM_Y] = plot:GetY(),
        [UnitOperationTypes.PARAM_MODIFIERS] = modifiers }
end
local function lockedPlot()
    local index = player:GetProperty(KEY .. 'TARGET')
    return index ~= nil and Map.GetPlotByIndex(index) or nil
end
-- A unit or a city of a player at war with the local one: plot, unit or nil.
local function enemyOn(plot)
    for _, other in ipairs(Units.GetUnitsInPlot(plot) or {}) do
        if player:GetDiplomacy():IsAtWarWith(other:GetOwner()) then return plot, other end
    end
    local city = CityManager.GetCityAt(plot:GetX(), plot:GetY())
    if city ~= nil and player:GetDiplomacy():IsAtWarWith(city:GetOwner()) then return plot end
end
-- The locked target only, when there is one (never another enemy that stands nearby); else the first adjacent enemy.
local function enemyTile()
    local locked = lockedPlot()
    if locked ~= nil then return enemyOn(locked) end
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(unit:GetX(), unit:GetY(), d)
        if plot ~= nil and enemyOn(plot) ~= nil then return enemyOn(plot) end
    end
end
local function activityName()
    local value = UnitManager.GetActivityType(unit)
    for _, name in ipairs({ 'AWAKE', 'HOLD', 'SLEEP', 'HEAL', 'SENTRY', 'INTERCEPT', 'OPERATION' }) do
        if value == ActivityTypes['ACTIVITY_' .. name] then return name end
    end
    return tostring(value)
end
local function queueState()
    local destination = UnitManager.GetQueuedDestination(unit)
    local plot = destination ~= nil and Map.IsPlot(destination) and Map.GetPlotByIndex(destination) or nil
    return 'queued=' .. (plot and (plot:GetX() .. ',' .. plot:GetY()) or 'none') .. ' activity=' .. activityName()
        .. ' busy=' .. tostring(UI.IsGameCoreBusy())
end
local function pathText(plot)
    local path = UnitManager.GetMoveToPathEx(unit, plot:GetIndex())
    local steps, turns = {}, {}
    for _, index in ipairs(path and path.plots or {}) do
        local step = Map.GetPlotByIndex(index)
        steps[#steps + 1] = step:GetX() .. ',' .. step:GetY()
    end
    for _, turn in ipairs(path and path.turns or {}) do turns[#turns + 1] = turn end
    return 'path=' .. table.concat(steps, ' ') .. ' turns=' .. table.concat(turns, ' ')
end
local function command(event)
    UnitManager.RequestCommand(body, UnitCommandTypes.EXECUTE_SCRIPT, { [UnitCommandTypes.PARAM_NAME] = event })
    say('requested ' .. event .. ' body=' .. bodyID)
end
if cmd == 'switch_dragon' then command('TSOD_TALRONDE_MELITA_SWITCH_DRAGON')
elseif cmd == 'switch_envoy' then command('TSOD_TALRONDE_MELITA_SWITCH_ENVOY')
elseif cmd == 'cast' then command('TSOD_TALRONDE_MELITA_CAST_SKILL')
elseif cmd == 'move' then
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(unit:GetX(), unit:GetY(), d)
        if plot ~= nil and not plot:IsWater() and not plot:IsMountain() and #(Units.GetUnitsInPlot(plot) or {}) == 0 then
            UnitManager.RequestOperation(unit, UnitOperationTypes.MOVE_TO, { [UnitOperationTypes.PARAM_X] = plot:GetX(),
                [UnitOperationTypes.PARAM_Y] = plot:GetY() })
            return say('move to=' .. plot:GetX() .. ',' .. plot:GetY())
        end
    end
    say('move found no tile')
elseif cmd == 'attack' then
    local plot = enemyTile()
    if plot == nil then return say('attack no enemy on the target') end
    TSODTL_MELITA_TARGET = plot:GetIndex()
    local params = { [UnitOperationTypes.PARAM_X] = plot:GetX(), [UnitOperationTypes.PARAM_Y] = plot:GetY() }
    say('attack to=' .. plot:GetX() .. ',' .. plot:GetY() .. ' can=' .. tostring(UnitManager.CanStartOperation(unit, UnitOperationTypes.RANGE_ATTACK, nil, params))
        .. ' ' .. queueState())
    UnitManager.RequestOperation(unit, UnitOperationTypes.RANGE_ATTACK, params)
elseif cmd == 'cancel' then
    say('cancel before ' .. queueState())
    UnitManager.RequestCommand(unit, UnitCommandTypes.CANCEL)
elseif cmd == 'queue' then
    say('queue at=' .. unit:GetX() .. ',' .. unit:GetY() .. ' moves=' .. unit:GetMovesRemaining() .. ' ' .. queueState())
elseif cmd == 'walk' then
    local plot = lockedPlot()
    if plot == nil then return say('walk no locked target: run "neighbor" on the Gameplay side') end
    local params = orderParams(plot, UnitOperationMoveModifiers.NONE)
    TSODTL_MELITA_TARGET = plot:GetIndex()
    say('walk to=' .. plot:GetX() .. ',' .. plot:GetY() .. ' canMOVE_TO=' .. tostring(UnitManager.CanStartOperation(unit, UnitOperationTypes.MOVE_TO, nil, params))
        .. ' canSWAP=' .. tostring(UnitManager.CanStartOperation(unit, UnitOperationTypes.SWAP_UNITS, nil, params)))
    say('walk ' .. pathText(plot))
    UnitManager.RequestOperation(unit, UnitOperationTypes.MOVE_TO, params)
elseif cmd == 'melee' or cmd == 'rightclick' then
    local plot, enemy = enemyTile()
    if plot == nil then return say(cmd .. ' no enemy on the target') end
    local name, params = 'MOVE_TO', orderParams(plot, UnitOperationMoveModifiers.ATTACK)
    if cmd == 'rightclick' then                  -- RequestMoveOperation of Base/Assets/UI/Civ6Common.lua, land units
        params = orderParams(plot, UnitOperationMoveModifiers.NONE)
        if UnitManager.CanStartOperation(unit, UnitOperationTypes.RANGE_ATTACK, nil, params)
            and (unit:GetRangedCombat() > unit:GetCombat() or unit:GetBombardCombat() > unit:GetCombat()) then
            name = 'RANGE_ATTACK'
        else
            params = orderParams(plot, UnitOperationMoveModifiers.ATTACK + UnitOperationMoveModifiers.MOVE_IGNORE_UNEXPLORED_DESTINATION)
            if UnitManager.CanStartOperation(unit, UnitOperationTypes.COASTAL_RAID, nil, params) then name = 'COASTAL_RAID'
            elseif UnitManager.CanStartOperation(unit, UnitOperationTypes.SWAP_UNITS, nil, params) then name = 'SWAP_UNITS' end
        end
    end
    TSODTL_MELITA_TARGET = plot:GetIndex()
    say(cmd .. ' ' .. queueState())
    say(cmd .. ' op=' .. name .. ' targetDamage=' .. tostring(enemy and enemy:GetDamage()) .. ' combat=' .. unit:GetCombat()
        .. ' ranged=' .. unit:GetRangedCombat() .. ' can='
        .. tostring(UnitManager.CanStartOperation(unit, UnitOperationTypes[name], nil, params)) .. ' to=' .. plot:GetX() .. ',' .. plot:GetY())
    UnitManager.RequestOperation(unit, UnitOperationTypes[name], params)
elseif cmd == 'attackinfo' then
    say('attackinfo unit=' .. GameInfo.Units[unit:GetUnitType()].UnitType .. ' at=' .. unit:GetX() .. ',' .. unit:GetY() .. ' moves='
        .. unit:GetMovesRemaining() .. ' attacks=' .. unit:GetAttacksRemaining())
    say('attackinfo GetCombat=' .. unit:GetCombat() .. ' GetRangedCombat=' .. unit:GetRangedCombat())
    local plot, enemy = enemyTile()
    if plot == nil then return say('attackinfo no enemy on the target') end
    local function can(op, modifiers) return tostring(UnitManager.CanStartOperation(unit, op, nil, orderParams(plot, modifiers))) end
    say('attackinfo target=' .. plot:GetX() .. ',' .. plot:GetY() .. ' targetDamage=' .. tostring(enemy and enemy:GetDamage()) .. ' canRANGE_ATTACK=' .. can(UnitOperationTypes.RANGE_ATTACK, UnitOperationMoveModifiers.NONE)
        .. ' canMOVE_TO_ATTACK=' .. can(UnitOperationTypes.MOVE_TO, UnitOperationMoveModifiers.ATTACK))
    for _, order in ipairs({ { 'RANGE_ATTACK', UnitOperationMoveModifiers.NONE }, { 'MOVE_TO', UnitOperationMoveModifiers.ATTACK } }) do
        local _, results = UnitManager.CanStartOperation(unit, UnitOperationTypes[order[1]], nil, orderParams(plot, order[2]), true)
        local reasons = results ~= nil and results[UnitOperationResults.FAILURE_REASONS] or {}
        say('attackinfo ' .. order[1] .. ' failureReasons=' .. #reasons)
        for _, tag in ipairs(reasons) do say('attackinfo ' .. order[1] .. ' reason=' .. Locale.Lookup(tag)) end
    end
    say('attackinfo ' .. pathText(plot))
    for _, kind in ipairs({ 'nil', 'MELEE', 'RANGED' }) do
        local ok, result = pcall(function()
            if enemy ~= nil then return CombatManager.SimulateAttackVersus(unit:GetComponentID(), enemy:GetComponentID(), CombatTypes[kind]) end
            return CombatManager.SimulateAttackInto(unit:GetComponentID(), CombatTypes[kind], plot:GetX(), plot:GetY())   -- a city
        end)
        local att = ok and result ~= nil and result[CombatResultParameters.ATTACKER] or nil
        if att == nil then
            say('attackinfo sim=' .. kind .. ' none ' .. tostring(result))
        else
            local def, texts = result[CombatResultParameters.DEFENDER], {}
            for _, text in ipairs(att[CombatResultParameters.PREVIEW_TEXT_MODIFIER] or {}) do texts[#texts + 1] = Locale.Lookup(text) end
            local used = result[CombatResultParameters.COMBAT_TYPE]
            say('attackinfo sim=' .. kind .. ' type=' .. (used == CombatTypes.MELEE and 'MELEE' or used == CombatTypes.RANGED and 'RANGED' or tostring(used))
                .. ' strength=' .. tostring(att[CombatResultParameters.COMBAT_STRENGTH]) .. ' modifier=' .. tostring(att[CombatResultParameters.STRENGTH_MODIFIER])
                .. ' toTarget=' .. tostring(def[CombatResultParameters.DAMAGE_TO]) .. ' toBody=' .. tostring(att[CombatResultParameters.DAMAGE_TO])
                .. ' lines=' .. table.concat(texts, ' | '))
        end
    end
elseif cmd == 'read' then
    local function describe(label, other)
        say(label .. ' owner=' .. other:GetOwner() .. ' id=' .. other:GetID() .. ' type=' .. GameInfo.Units[other:GetUnitType()].UnitType
            .. ' damage=' .. other:GetDamage())
    end
    if unit == nil then
        say('read unit gone')
    else
        say('read ' .. (subjectID == nil and 'body' or 'subject') .. ' at=' .. unit:GetX() .. ',' .. unit:GetY() .. ' damage=' .. unit:GetDamage()
            .. ' moves=' .. unit:GetMovesRemaining() .. ' attacks=' .. unit:GetAttacksRemaining())
        say('read ' .. queueState())
        for _, other in ipairs(Units.GetUnitsInPlot(Map.GetPlot(unit:GetX(), unit:GetY())) or {}) do describe('read here unit', other) end
    end
    local heroID = player:GetProperty('TSOD_TALRONDE_MELITA_HERO')
    local hero = heroID ~= nil and player:GetUnits():FindID(heroID) or nil
    if hero ~= nil then say('read hero at=' .. hero:GetX() .. ',' .. hero:GetY()) end
    local plot = lockedPlot() or TSODTL_MELITA_TARGET ~= nil and Map.GetPlotByIndex(TSODTL_MELITA_TARGET) or nil
    if plot == nil then return say('read no attack yet') end
    say('read target plot=' .. plot:GetX() .. ',' .. plot:GetY())
    for _, other in ipairs(Units.GetUnitsInPlot(plot) or {}) do describe('read target unit', other) end
    local city = CityManager.GetCityAt(plot:GetX(), plot:GetY())
    if city ~= nil then
        local district = Players[city:GetOwner()]:GetDistricts():FindID(city:GetDistrictID())
        say('read target city owner=' .. city:GetOwner() .. ' garrisonDamage=' .. district:GetDamage(DefenseTypes.DISTRICT_GARRISON) .. '/'
            .. district:GetMaxDamage(DefenseTypes.DISTRICT_GARRISON) .. ' wallDamage=' .. district:GetDamage(DefenseTypes.DISTRICT_OUTER))
    end
else
    UI.SelectUnit(unit)
    UI.LookAtPlot(unit:GetX(), unit:GetY())
    say('selected=' .. unit:GetID())
end
