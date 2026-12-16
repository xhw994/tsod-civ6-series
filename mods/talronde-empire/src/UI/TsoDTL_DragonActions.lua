-- Talronde Dragon actions (UI): the form switch and Enhancer buttons in the Unit Panel's action row.
-- Display and requests only: the checks and the result are in Scripts/TsoDTL_Dragon.lua, reached by the EXECUTE_SCRIPT unit command.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local ENVOY_TYPE = 'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY'
local DRAGON_TYPE = 'UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON'
local KEY_FORM_STATE = 'TSOD_TALRONDE_FORM_STATE'
local KEY_FORM_MODE = 'TSOD_TALRONDE_FORM_MODE'
local KEY_FORM_SELECT = 'TSOD_TALRONDE_FORM_SELECT'
local KEY_DRAGON_COUNT = 'TSOD_TALRONDE_DRAGON_COUNT'
local KEY_STIM_UNTIL = 'TSOD_TALRONDE_STIM_UNTIL'
local KEY_STIM_READY = 'TSOD_TALRONDE_STIM_READY'
local KEY_STIM_COST = 'TSOD_TALRONDE_STIM_COST'
local KEY_PARAMS = 'TSOD_TALRONDE_DRAGON_PARAMS'
local EVENT_SWITCH = 'TSOD_TALRONDE_SWITCH_FORM'
local EVENT_INJECT = 'TSOD_TALRONDE_INJECT_STIMULANT'
local STATE_ENVOY, STATE_DRAGON = 0, 1
-- 'UNIT' sends the Enhancer request as a unit command with the selected unit, 'PLAYER' as a player operation (the Egg buttons' channel).
local INJECT_CHANNEL = 'UNIT'
local ACTIONS_STACK_PATH = '/InGame/UnitPanel/StandardActionsStack'
local OUTER_STACK_PATH = '/InGame/UnitPanel/ActionsStack'
local BASE_PANEL_PATH = '/InGame/UnitPanel/UnitPanelBaseContainer'
local PANEL_PADDING = 18          -- the Unit Panel's own padding around its action row

-- Own icon first, an official action icon until the art exists.
local SWITCH_ICONS = { 'ICON_TSOD_TALRONDE_DRAGON_SWITCH', 'ICON_UNITCOMMAND_UPGRADE', 'ICON_UNITCOMMAND_PROMOTE' }
local INJECT_ICONS = { 'ICON_TSOD_TALRONDE_STIM_INJECT', 'ICON_UNITOPERATION_HEAL', 'ICON_UNITCOMMAND_PROMOTE' }

-- Refusal reasons and their text; the Gameplay side uses the same keys.
local SWITCH_FAIL_TEXT = {
    NO_MOVES = 'LOC_TSOD_TALRONDE_DRAGON_FAIL_NO_MOVES',
    FOREIGN = 'LOC_TSOD_TALRONDE_DRAGON_FAIL_FOREIGN',
}
local INJECT_FAIL_TEXT = {
    ACTIVE = 'LOC_TSOD_TALRONDE_STIM_FAIL_ACTIVE',
    COOLDOWN = 'LOC_TSOD_TALRONDE_STIM_FAIL_COOLDOWN',
    NO_DRAGON = 'LOC_TSOD_TALRONDE_STIM_FAIL_NO_DRAGON',
    NO_GOLD = 'LOC_TSOD_TALRONDE_STIM_FAIL_NO_GOLD',
}

local m_TalrondeCivs = {}
local m_Dirty = true
local m_Moved = false
local m_Signature = ''
local m_SelectedFx = 0

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] DragonActions: ' .. (tostring(text):gsub('%%', '%%%%')))
end

local function PickIcon(names)
    for _, name in ipairs(names) do
        local ok, sheet = pcall(function() return (IconManager:FindIconAtlas(name, 38)) end)
        if ok and sheet ~= nil then
            return name
        end
    end
    return names[#names]
end

local function GetNum(object, key)
    local value = object:GetProperty(key)
    if value == nil then
        return 0
    end
    return tonumber(value) or 0
end

local function IsTalrondeID(playerID)
    local config = playerID ~= nil and playerID >= 0 and PlayerConfigurations[playerID] or nil
    return config ~= nil and m_TalrondeCivs[config:GetCivilizationTypeName()] == true
end

local function LocalTalronde()
    local playerID = Game.GetLocalPlayer()
    if playerID == nil or playerID < 0 or not IsTalrondeID(playerID) then
        return nil
    end
    return Players[playerID]
end

-- The four numbers Gameplay publishes for the texts: switch move cost, Enhancer turns, cooldown turns, Gold per dragon-form unit.
local function Params(player)
    local list = {}
    local text = player:GetProperty(KEY_PARAMS)
    if type(text) == 'string' then
        for number in text:gmatch('%d+') do
            table.insert(list, tonumber(number))
        end
    end
    return list[1] or 0, list[2] or 0, list[3] or 0, list[4] or 0
end

-- The selected unit when it is an Envoy or Dragon unit of the local Talronde player.
local function SelectedFormUnit(player)
    local unit = UI.GetHeadSelectedUnit()
    if unit == nil or unit:GetOwner() ~= player:GetID() then
        return nil
    end
    local row = GameInfo.Units[unit:GetType()]
    if row == nil or (row.UnitType ~= ENVOY_TYPE and row.UnitType ~= DRAGON_TYPE) then
        return nil
    end
    return unit, row.UnitType
end

local function ModeIsType(player)
    return player:GetProperty(KEY_FORM_MODE) == 'TYPE'
end

-- STATE_ENVOY or STATE_DRAGON, the same reading as Dragon.FormOf for a human player.
local function FormOf(player, unit, typeName)
    if typeName == ENVOY_TYPE then
        return STATE_ENVOY
    end
    if ModeIsType(player) then
        return STATE_DRAGON
    end
    return unit:GetProperty(KEY_FORM_STATE) == STATE_DRAGON and STATE_DRAGON or STATE_ENVOY
end

local function SwitchAvailable(player, typeName)
    return typeName == DRAGON_TYPE or ModeIsType(player)
end

-- The reason key for the disabled tooltip, or nil. Same order as Dragon.SwitchBlock.
local function SwitchBlockReason(player, unit, form)
    if unit:GetMovesRemaining() <= 0 then
        return 'NO_MOVES'
    end
    if form == STATE_ENVOY then
        local plot = Map.GetPlot(unit:GetX(), unit:GetY())
        local ownerID = plot ~= nil and plot:GetOwner() or -1
        local owner = ownerID ~= nil and ownerID >= 0 and ownerID ~= player:GetID() and Players[ownerID] or nil
        if owner ~= nil and not owner:IsBarbarian() and not player:GetDiplomacy():IsAtWarWith(ownerID) then
            return 'FOREIGN'
        end
    end
    return nil
end

-- Returns the reason key and the turn it refers to (the end of the Enhancer or of the cooldown), or nil. Same order as Dragon.InjectBlock.
local function InjectBlockReason(player)
    local turn = Game.GetCurrentGameTurn()
    local untilTurn, readyTurn = GetNum(player, KEY_STIM_UNTIL), GetNum(player, KEY_STIM_READY)
    if untilTurn > turn then
        return 'ACTIVE', untilTurn
    end
    if turn < readyTurn then
        return 'COOLDOWN', readyTurn
    end
    local count = GetNum(player, KEY_DRAGON_COUNT)
    if count < 1 then
        return 'NO_DRAGON'
    end
    if player:GetTreasury():GetGoldBalance() < GetNum(player, KEY_STIM_COST) then
        return 'NO_GOLD'
    end
    return nil
end

local function SendUnitCommand(unit, event)
    local params = {}
    params[UnitCommandTypes.PARAM_NAME] = event
    UnitManager.RequestCommand(unit, UnitCommandTypes.EXECUTE_SCRIPT, params)
    m_Dirty = true
end

local function OnSwitchClicked()
    local player = LocalTalronde()
    local unit, typeName = nil, nil
    if player ~= nil then
        unit, typeName = SelectedFormUnit(player)
    end
    if unit ~= nil and SwitchAvailable(player, typeName) and SwitchBlockReason(player, unit, FormOf(player, unit, typeName)) == nil then
        SendUnitCommand(unit, EVENT_SWITCH)
    end
end

local function OnInjectClicked()
    local player = LocalTalronde()
    local unit = player ~= nil and SelectedFormUnit(player) or nil
    if unit == nil or InjectBlockReason(player) ~= nil then
        return
    end
    if INJECT_CHANNEL == 'PLAYER' then
        UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, { OnStart = EVENT_INJECT })
        m_Dirty = true
    else
        SendUnitCommand(unit, EVENT_INJECT)
    end
end

local function ShowSwitch(player, unit, typeName)
    local form = FormOf(player, unit, typeName)
    local nameTag = form == STATE_DRAGON and 'LOC_TSOD_TALRONDE_DRAGON_SWITCH_TO_ENVOY_NAME' or 'LOC_TSOD_TALRONDE_DRAGON_SWITCH_TO_DRAGON_NAME'
    local moveCost = Params(player)
    local tip = Locale.Lookup(nameTag) .. '[NEWLINE][NEWLINE]' .. Locale.Lookup('LOC_TSOD_TALRONDE_DRAGON_SWITCH_DESCRIPTION', moveCost)
    local reason = SwitchBlockReason(player, unit, form)
    if reason ~= nil then
        tip = tip .. '[NEWLINE][NEWLINE][COLOR:Red]' .. Locale.Lookup(SWITCH_FAIL_TEXT[reason]) .. '[ENDCOLOR]'
    end
    Controls.SwitchButton:SetToolTipString(tip)
    Controls.SwitchButton:SetDisabled(reason ~= nil)
    Controls.SwitchButton:SetAlpha(reason ~= nil and 0.7 or 1)
end

local function ShowInject(player)
    local _, turns, cooldown, unitCost = Params(player)
    local tip = Locale.Lookup('LOC_TSOD_TALRONDE_STIM_NAME') .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup('LOC_TSOD_TALRONDE_STIM_DESCRIPTION', turns, cooldown, unitCost) .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup('LOC_TSOD_TALRONDE_STIM_STATUS', GetNum(player, KEY_DRAGON_COUNT), GetNum(player, KEY_STIM_COST))
    local reason, turn = InjectBlockReason(player)
    if reason ~= nil then
        tip = tip .. '[NEWLINE][NEWLINE][COLOR:Red]' .. Locale.Lookup(INJECT_FAIL_TEXT[reason], turn or 0) .. '[ENDCOLOR]'
    end
    Controls.InjectButton:SetToolTipString(tip)
    Controls.InjectButton:SetDisabled(reason ~= nil)
    Controls.InjectButton:SetAlpha(reason ~= nil and 0.7 or 1)
end

-- The row grew or shrank after the Unit Panel laid itself out, so the panel is widened to fit when needed.
local function Relayout()
    local stack = ContextPtr:LookUpControl(ACTIONS_STACK_PATH)
    local outer = ContextPtr:LookUpControl(OUTER_STACK_PATH)
    local base = ContextPtr:LookUpControl(BASE_PANEL_PATH)
    if stack == nil then
        Controls.FallbackStack:CalculateSize()
        return
    end
    stack:CalculateSize()
    if outer ~= nil and base ~= nil then
        outer:CalculateSize()
        local wanted = outer:GetSizeX() + PANEL_PADDING
        if wanted > base:GetSizeX() then
            base:SetSizeX(wanted)
        end
    end
end

local function Refresh()
    m_Dirty = false
    local player = LocalTalronde()
    local unit, typeName = nil, nil
    if player ~= nil then
        unit, typeName = SelectedFormUnit(player)
    end
    local showSwitch = unit ~= nil and SwitchAvailable(player, typeName)
    if showSwitch then
        ShowSwitch(player, unit, typeName)
    end
    if unit ~= nil then
        ShowInject(player)
    end
    Controls.SwitchButton:SetHide(not showSwitch)
    Controls.InjectButton:SetHide(unit == nil)
    Relayout()
end

-- What the buttons show: the selected unit with its place, movement and form, the dragon-form count, the Gold and the Enhancer turns.
local function CurrentSignature()
    local player = LocalTalronde()
    if player == nil then
        return 'none'
    end
    local unit, typeName = SelectedFormUnit(player)
    return table.concat({
        unit ~= nil and unit:GetID() or -1, unit ~= nil and unit:GetX() or -1, unit ~= nil and unit:GetY() or -1,
        unit ~= nil and unit:GetMovesRemaining() or -1, unit ~= nil and FormOf(player, unit, typeName) or -1,
        GetNum(player, KEY_DRAGON_COUNT), math.floor(player:GetTreasury():GetGoldBalance()), GetNum(player, KEY_STIM_COST),
        GetNum(player, KEY_STIM_UNTIL), GetNum(player, KEY_STIM_READY), Game.GetCurrentGameTurn(),
    }, ':')
end

-- After a type swap the new unit is selected: Gameplay writes its id, and this runs every frame until the UI knows that unit, then selects it once.
local function SelectNewBody(player)
    local wanted = player:GetProperty(KEY_FORM_SELECT)
    if wanted == nil or wanted == m_SelectedFx then
        return
    end
    local unit = player:GetUnits():FindID(wanted)
    if unit ~= nil then
        m_SelectedFx = wanted
        UI.SelectUnit(unit)
        m_Dirty = true
    end
end

local function OnUpdate()
    local player = LocalTalronde()
    if player ~= nil then
        SelectNewBody(player)
    end
    local signature = CurrentSignature()
    if m_Dirty or signature ~= m_Signature then
        m_Signature = signature
        Refresh()
    end
end

local function MarkDirty()
    m_Dirty = true
end

-- Moves the buttons into the Unit Panel's action row once the game view exists; they stay in the fallback stack if the row is not found.
local function MoveIntoUnitPanel()
    if m_Moved then
        return
    end
    local stack = ContextPtr:LookUpControl(ACTIONS_STACK_PATH)
    if stack == nil then
        Log('Unit Panel action row not found, buttons stay in the fallback stack')
        return
    end
    Controls.SwitchButton:ChangeParent(stack)
    Controls.InjectButton:ChangeParent(stack)
    m_Moved = true
    MarkDirty()
end

local function CollectData()
    for row in GameInfo.CivilizationTraits() do
        if row.TraitType == TRAIT_CIV then
            m_TalrondeCivs[row.CivilizationType] = true
        end
    end
end

local function OnInit()
    -- An added in-game context starts hidden, and a hidden context gets no per-frame update.
    ContextPtr:SetHide(false)
    CollectData()
    Controls.SwitchIcon:SetIcon(PickIcon(SWITCH_ICONS))
    Controls.InjectIcon:SetIcon(PickIcon(INJECT_ICONS))
    Controls.SwitchButton:RegisterCallback(Mouse.eLClick, OnSwitchClicked)
    Controls.InjectButton:RegisterCallback(Mouse.eLClick, OnInjectClicked)
    ContextPtr:SetUpdate(OnUpdate)
    Events.UnitSelectionChanged.Add(MarkDirty)
    Events.UnitMoveComplete.Add(MarkDirty)
    Events.UnitRemovedFromMap.Add(MarkDirty)
    Events.PlayerTurnActivated.Add(MarkDirty)
    Events.LocalPlayerChanged.Add(MarkDirty)
    MoveIntoUnitPanel()
    Log('ready, buttons in Unit Panel ' .. tostring(m_Moved))
end

Events.LoadGameViewStateDone.Add(OnInit)
