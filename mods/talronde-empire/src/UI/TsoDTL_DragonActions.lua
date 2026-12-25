-- Talronde Dragon actions (UI): the form switch and Enhancer buttons in the Unit Panel's action row.
-- Display and requests only: the checks and the result are in Scripts/TsoDTL_Dragon.lua, reached by the EXECUTE_SCRIPT unit command.
include('TsoDTL_UI')

local T, U, GetNum = TsoDTL, TsoDTL.UI, TsoDTL.GetNum
local ENVOY_TYPE, DRAGON_TYPE = 'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY', 'UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON'
local KEY_DRAGON_COUNT, KEY_STIM_COST = 'TSOD_TALRONDE_DRAGON_COUNT', 'TSOD_TALRONDE_STIM_COST'
local KEY_STIM_UNTIL, KEY_STIM_READY = 'TSOD_TALRONDE_STIM_UNTIL', 'TSOD_TALRONDE_STIM_READY'
local EVENT_INJECT = 'TSOD_TALRONDE_INJECT_STIMULANT'
-- 'UNIT' sends the Enhancer request as a unit command with the selected unit, 'PLAYER' as a player operation (the Egg buttons' channel).
local INJECT_CHANNEL = 'UNIT'

local m_SelectedFx = 0

-- One of the numbers Gameplay publishes for the texts: 1 move cost of the switch, 2 Enhancer turns, 3 cooldown turns, 4 Gold per dragon-form unit.
local function Param(player, index)
    return U.Numbers(player:GetProperty('TSOD_TALRONDE_DRAGON_PARAMS'))[index] or 0
end

local function ModeIsType(player)
    return player:GetProperty('TSOD_TALRONDE_FORM_MODE') == 'TYPE'
end

-- The same reading as Dragon.FormOf for a human player.
local function InDragonForm(player, unit)
    return T.UnitTypeName(unit) == DRAGON_TYPE and (ModeIsType(player) or unit:GetProperty('TSOD_TALRONDE_FORM_STATE') == 1)
end

-- Same order as SwitchBlock in Scripts/TsoDTL_Dragon.lua.
local function SwitchRefusal(player, unit)
    if unit:GetMovesRemaining() <= 0 then return 'LOC_TSOD_TALRONDE_DRAGON_FAIL_NO_MOVES' end
    if InDragonForm(player, unit) then return nil end
    local plot = Map.GetPlot(unit:GetX(), unit:GetY())
    local ownerID = plot ~= nil and plot:GetOwner() or -1
    local owner = ownerID >= 0 and ownerID ~= player:GetID() and Players[ownerID] or nil
    if owner ~= nil and not owner:IsBarbarian() and not player:GetDiplomacy():IsAtWarWith(ownerID) then
        return 'LOC_TSOD_TALRONDE_DRAGON_FAIL_FOREIGN'
    end
end

-- Same order as InjectBlock in Scripts/TsoDTL_Dragon.lua. The active and cooldown texts name the turn they end.
local function InjectRefusal(player)
    local turn, untilTurn, readyTurn = Game.GetCurrentGameTurn(), GetNum(player, KEY_STIM_UNTIL), GetNum(player, KEY_STIM_READY)
    if untilTurn > turn then return 'LOC_TSOD_TALRONDE_STIM_FAIL_ACTIVE', untilTurn end
    if readyTurn > turn then return 'LOC_TSOD_TALRONDE_STIM_FAIL_COOLDOWN', readyTurn end
    if GetNum(player, KEY_DRAGON_COUNT) < 1 then return 'LOC_TSOD_TALRONDE_STIM_FAIL_NO_DRAGON' end
    if U.Gold(player) < GetNum(player, KEY_STIM_COST) then return 'LOC_TSOD_TALRONDE_STIM_FAIL_NO_GOLD' end
end

U.ActionRow({
    name = 'DragonActions',
    panel = U.UNIT_PANEL,
    Accepts = function(_, unit)
        local typeName = T.UnitTypeName(unit)
        return typeName == ENVOY_TYPE or typeName == DRAGON_TYPE
    end,
    Watch = function(player, unit)
        return unit ~= nil and unit:GetMovesRemaining() or -1, tostring(unit ~= nil and InDragonForm(player, unit)),
            GetNum(player, KEY_DRAGON_COUNT), math.floor(U.Gold(player)), GetNum(player, KEY_STIM_COST),
            GetNum(player, KEY_STIM_UNTIL), GetNum(player, KEY_STIM_READY), Game.GetCurrentGameTurn()
    end,
    -- After a type swap the new unit is selected: Gameplay writes its id, and once the UI knows that unit it is selected one time.
    EachFrame = function(player)
        local wanted = player:GetProperty('TSOD_TALRONDE_FORM_SELECT')
        local unit = wanted ~= nil and wanted ~= m_SelectedFx and player:GetUnits():FindID(wanted) or nil
        if unit == nil then return false end
        m_SelectedFx = wanted
        UI.SelectUnit(unit)
        return true
    end,
    buttons = { {
        id = 'Switch',
        icons = { 'ICON_TSOD_TALRONDE_DRAGON_SWITCH', 'ICON_UNITCOMMAND_UPGRADE', 'ICON_UNITCOMMAND_PROMOTE' },
        Shown = function(player, unit) return T.UnitTypeName(unit) == DRAGON_TYPE or ModeIsType(player) end,
        Refusal = SwitchRefusal,
        Tip = function(player, unit)
            return U.Paragraphs(Locale.Lookup(InDragonForm(player, unit) and 'LOC_TSOD_TALRONDE_DRAGON_SWITCH_TO_ENVOY_NAME'
                or 'LOC_TSOD_TALRONDE_DRAGON_SWITCH_TO_DRAGON_NAME'), Locale.Lookup('LOC_TSOD_TALRONDE_DRAGON_SWITCH_DESCRIPTION', Param(player, 1)))
        end,
        Send = function(_, unit) U.RequestUnit(unit, 'TSOD_TALRONDE_SWITCH_FORM') end,
    }, {
        id = 'Inject',
        icons = { 'ICON_TSOD_TALRONDE_STIM_INJECT', 'ICON_UNITOPERATION_HEAL', 'ICON_UNITCOMMAND_PROMOTE' },
        Refusal = InjectRefusal,
        Tip = function(player)
            return U.Paragraphs(Locale.Lookup('LOC_TSOD_TALRONDE_STIM_NAME'),
                Locale.Lookup('LOC_TSOD_TALRONDE_STIM_DESCRIPTION', Param(player, 2), Param(player, 3), Param(player, 4)),
                Locale.Lookup('LOC_TSOD_TALRONDE_STIM_STATUS', GetNum(player, KEY_DRAGON_COUNT), GetNum(player, KEY_STIM_COST)))
        end,
        Send = function(_, unit)
            if INJECT_CHANNEL == 'PLAYER' then U.RequestPlayer(EVENT_INJECT) else U.RequestUnit(unit, EVENT_INJECT) end
        end,
    } },
})
