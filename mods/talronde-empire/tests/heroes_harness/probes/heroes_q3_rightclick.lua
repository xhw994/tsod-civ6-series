-- Q3 (#79): the player's own right click, MoveUnitToPlot of Civ6Common.lua. State: WorldInput (it includes that file). wi <this> [foe]
-- The probe unit (p3 subject, else Melita's body) onto the locked target; foe: after "p3 foe", the probe enemy warrior onto that unit.
local mode = CMD or 'order'
CMD = nil
local function say(text) print('TSODTL_PROBE heroes q3rc ' .. text) end
local KEY = 'TSOD_TALRONDE_HEROES_PROBE_'
local pid = Game.GetLocalPlayer()

local function subjectOf(player)
    local id = player:GetProperty(KEY .. 'SUBJECT')
    if id == nil then id = player:GetProperty('TSOD_TALRONDE_MELITA_BODY') end
    return id ~= nil and player:GetUnits():FindID(id) or nil
end

if MoveUnitToPlot == nil then return say('MoveUnitToPlot is not defined in this state') end
local unit, plot
if mode == 'foe' then
    local ownerID = Game:GetProperty(KEY .. 'OWNER')
    if ownerID == nil then return say('foe: run "p3 foe" first') end
    local enemyID = Players[ownerID]:GetProperty(KEY .. 'ENEMY')
    unit = enemyID ~= nil and Players[pid]:GetUnits():FindID(enemyID) or nil
    local target = subjectOf(Players[ownerID])
    plot = target ~= nil and Map.GetPlot(target:GetX(), target:GetY()) or nil
else
    local player = Players[pid]
    unit = subjectOf(player)
    local index = player:GetProperty(KEY .. 'TARGET')
    plot = index ~= nil and Map.GetPlotByIndex(index) or nil
end
if unit == nil then return say(mode .. ' no unit') end
if plot == nil then return say(mode .. ' no destination: lock one with "p3 enemy", "p3 neighbor" or "p3 city"') end

local params = { [UnitOperationTypes.PARAM_X] = plot:GetX(), [UnitOperationTypes.PARAM_Y] = plot:GetY(),
    [UnitOperationTypes.PARAM_MODIFIERS] = UnitOperationMoveModifiers.NONE }
local destination = UnitManager.GetQueuedDestination(unit)
say(mode .. ' unit=' .. unit:GetID() .. ' type=' .. GameInfo.Units[unit:GetUnitType()].UnitType .. ' at=' .. unit:GetX() .. ',' .. unit:GetY()
    .. ' to=' .. plot:GetX() .. ',' .. plot:GetY() .. ' moves=' .. unit:GetMovesRemaining() .. ' attacks=' .. unit:GetAttacksRemaining())
say(mode .. ' combat=' .. unit:GetCombat() .. ' ranged=' .. unit:GetRangedCombat() .. ' canRANGE_ATTACK='
    .. tostring(UnitManager.CanStartOperation(unit, UnitOperationTypes.RANGE_ATTACK, nil, params)) .. ' queued='
    .. tostring(destination ~= nil and Map.IsPlot(destination) and destination or 'none') .. ' busy=' .. tostring(UI.IsGameCoreBusy()))
for _, other in ipairs(Units.GetUnitsInPlot(plot) or {}) do
    if other:GetOwner() ~= pid and not Players[pid]:GetDiplomacy():IsAtWarWith(other:GetOwner()) then
        say(mode .. ' warning: not at war with owner=' .. other:GetOwner() .. ', the war dialog opens instead')
    end
end
UI.SelectUnit(unit)
MoveUnitToPlot(unit, plot:GetX(), plot:GetY())
say(mode .. ' ordered')
