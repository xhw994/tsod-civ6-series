-- P3 (#79), UI side: the requests a player makes. State: InGame. Run through drive/common.sh: ui heroes_p3_ui.lua <CMD>
-- CMD: summon (queue the hero project in the capital; prep first, then finish with the Gameplay side) | switch_dragon | switch_envoy | cast
--      | move (body one tile) | attack (body against an adjacent enemy, at range) | select (select the body and look at it, default)
--      | melee (MOVE_TO with the ATTACK modifier) | rightclick (the order Civ6Common.lua picks for a right click) | attackinfo (strengths,
--      CanStartOperation both ways, simulated results) | read (body, hero and the tile of the last attack; run it after the animation)
local cmd = CMD or 'select'
CMD = nil
local function say(text) print('TSODTL_PROBE heroes p3ui ' .. text) end
local pid = Game.GetLocalPlayer()
local player = Players[pid]
local bodyID = player:GetProperty('TSOD_TALRONDE_MELITA_BODY')
local body = bodyID ~= nil and player:GetUnits():FindID(bodyID) or nil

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
if body == nil then return say('no body on record') end
local function orderParams(plot, modifiers)
    return { [UnitOperationTypes.PARAM_X] = plot:GetX(), [UnitOperationTypes.PARAM_Y] = plot:GetY(),
        [UnitOperationTypes.PARAM_MODIFIERS] = modifiers }
end
-- The first adjacent plot with a unit or a city of a player at war with the local one: plot, unit or nil.
local function enemyTile()
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(body:GetX(), body:GetY(), d)
        if plot ~= nil then
            for _, unit in ipairs(Units.GetUnitsInPlot(plot) or {}) do
                if player:GetDiplomacy():IsAtWarWith(unit:GetOwner()) then return plot, unit end
            end
            local city = CityManager.GetCityAt(plot:GetX(), plot:GetY())
            if city ~= nil and player:GetDiplomacy():IsAtWarWith(city:GetOwner()) then return plot end
        end
    end
end
local function command(event)
    UnitManager.RequestCommand(body, UnitCommandTypes.EXECUTE_SCRIPT, { [UnitCommandTypes.PARAM_NAME] = event })
    say('requested ' .. event .. ' body=' .. bodyID)
end
if cmd == 'switch_dragon' then command('TSOD_TALRONDE_MELITA_SWITCH_DRAGON')
elseif cmd == 'switch_envoy' then command('TSOD_TALRONDE_MELITA_SWITCH_ENVOY')
elseif cmd == 'cast' then command('TSOD_TALRONDE_MELITA_CAST_SKILL')
elseif cmd == 'move' or cmd == 'attack' then
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(body:GetX(), body:GetY(), d)
        local units = plot ~= nil and Units.GetUnitsInPlot(plot) or {}
        local enemy = units[1] ~= nil and units[1]:GetOwner() ~= pid
        if plot ~= nil and not plot:IsWater() and not plot:IsMountain() and ((cmd == 'attack') == enemy) and (cmd == 'attack' or #units == 0) then
            local params = { [UnitOperationTypes.PARAM_X] = plot:GetX(), [UnitOperationTypes.PARAM_Y] = plot:GetY() }
            local op = cmd == 'attack' and UnitOperationTypes.RANGE_ATTACK or UnitOperationTypes.MOVE_TO
            if cmd == 'attack' then TSODTL_MELITA_TARGET = plot:GetIndex() end
            UnitManager.RequestOperation(body, op, params)
            return say(cmd .. ' to=' .. plot:GetX() .. ',' .. plot:GetY())
        end
    end
    say(cmd .. ' found no tile')
elseif cmd == 'melee' or cmd == 'rightclick' then
    local plot = enemyTile()
    if plot == nil then return say(cmd .. ' no enemy adjacent') end
    local name, params = 'MOVE_TO', orderParams(plot, UnitOperationMoveModifiers.ATTACK)
    if cmd == 'rightclick' then                  -- RequestMoveOperation of Base/Assets/UI/Civ6Common.lua, land units
        params = orderParams(plot, UnitOperationMoveModifiers.NONE)
        if UnitManager.CanStartOperation(body, UnitOperationTypes.RANGE_ATTACK, nil, params)
            and (body:GetRangedCombat() > body:GetCombat() or body:GetBombardCombat() > body:GetCombat()) then
            name = 'RANGE_ATTACK'
        else
            params = orderParams(plot, UnitOperationMoveModifiers.ATTACK + UnitOperationMoveModifiers.MOVE_IGNORE_UNEXPLORED_DESTINATION)
            if UnitManager.CanStartOperation(body, UnitOperationTypes.COASTAL_RAID, nil, params) then name = 'COASTAL_RAID'
            elseif UnitManager.CanStartOperation(body, UnitOperationTypes.SWAP_UNITS, nil, params) then name = 'SWAP_UNITS' end
        end
    end
    TSODTL_MELITA_TARGET = plot:GetIndex()
    local _, enemy = enemyTile()
    say(cmd .. ' op=' .. name .. ' targetDamage=' .. tostring(enemy and enemy:GetDamage()) .. ' combat=' .. body:GetCombat()
        .. ' ranged=' .. body:GetRangedCombat() .. ' can='
        .. tostring(UnitManager.CanStartOperation(body, UnitOperationTypes[name], nil, params)) .. ' to=' .. plot:GetX() .. ',' .. plot:GetY())
    UnitManager.RequestOperation(body, UnitOperationTypes[name], params)
elseif cmd == 'attackinfo' then
    say('attackinfo GetCombat=' .. body:GetCombat() .. ' GetRangedCombat=' .. body:GetRangedCombat())
    local plot, enemy = enemyTile()
    if plot == nil then return say('attackinfo no enemy adjacent') end
    local function can(op, modifiers) return tostring(UnitManager.CanStartOperation(body, op, nil, orderParams(plot, modifiers))) end
    say('attackinfo target=' .. plot:GetX() .. ',' .. plot:GetY() .. ' targetDamage=' .. tostring(enemy and enemy:GetDamage()) .. ' canRANGE_ATTACK=' .. can(UnitOperationTypes.RANGE_ATTACK, UnitOperationMoveModifiers.NONE)
        .. ' canMOVE_TO_ATTACK=' .. can(UnitOperationTypes.MOVE_TO, UnitOperationMoveModifiers.ATTACK))
    for _, kind in ipairs({ 'nil', 'MELEE', 'RANGED' }) do
        local ok, result = pcall(function()
            if enemy ~= nil then return CombatManager.SimulateAttackVersus(body:GetComponentID(), enemy:GetComponentID(), CombatTypes[kind]) end
            return CombatManager.SimulateAttackInto(body:GetComponentID(), CombatTypes[kind], plot:GetX(), plot:GetY())   -- a city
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
    say('read body at=' .. body:GetX() .. ',' .. body:GetY() .. ' damage=' .. body:GetDamage() .. ' moves=' .. body:GetMovesRemaining()
        .. ' attacks=' .. body:GetAttacksRemaining())
    local heroID = player:GetProperty('TSOD_TALRONDE_MELITA_HERO')
    local hero = heroID ~= nil and player:GetUnits():FindID(heroID) or nil
    if hero ~= nil then say('read hero at=' .. hero:GetX() .. ',' .. hero:GetY()) end
    local plot = TSODTL_MELITA_TARGET ~= nil and Map.GetPlotByIndex(TSODTL_MELITA_TARGET) or nil
    if plot == nil then return say('read no attack yet') end
    say('read target plot=' .. plot:GetX() .. ',' .. plot:GetY())
    for _, unit in ipairs(Units.GetUnitsInPlot(plot) or {}) do
        say('read target unit owner=' .. unit:GetOwner() .. ' id=' .. unit:GetID() .. ' damage=' .. unit:GetDamage())
    end
    local city = CityManager.GetCityAt(plot:GetX(), plot:GetY())
    if city ~= nil then
        local district = Players[city:GetOwner()]:GetDistricts():FindID(city:GetDistrictID())
        say('read target city owner=' .. city:GetOwner() .. ' garrisonDamage=' .. district:GetDamage(DefenseTypes.DISTRICT_GARRISON) .. '/'
            .. district:GetMaxDamage(DefenseTypes.DISTRICT_GARRISON) .. ' wallDamage=' .. district:GetDamage(DefenseTypes.DISTRICT_OUTER))
    end
else
    UI.SelectUnit(body)
    UI.LookAtPlot(body:GetX(), body:GetY())
    say('selected=' .. bodyID)
end
