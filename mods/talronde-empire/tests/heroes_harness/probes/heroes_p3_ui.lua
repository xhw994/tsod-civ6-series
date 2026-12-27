-- P3 (#79), UI side: the requests a player makes. State: InGame. Run through drive/common.sh: ui heroes_p3_ui.lua <CMD>
-- CMD: summon (queue the hero project in the capital; prep first, then finish with the Gameplay side) | switch_dragon | switch_envoy | cast
--      | move (body one tile) | attack (body against an adjacent enemy) | select (select the body and look at it, default)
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
            UnitManager.RequestOperation(body, op, params)
            return say(cmd .. ' to=' .. plot:GetX() .. ',' .. plot:GetY())
        end
    end
    say(cmd .. ' found no tile')
else
    UI.SelectUnit(body)
    UI.LookAtPlot(body:GetX(), body:GetY())
    say('selected=' .. bodyID)
end
