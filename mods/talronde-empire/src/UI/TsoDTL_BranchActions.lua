-- Talronde Branch actions (UI): the Open Mithril Vault Branch button in the Unit Panel's action row.
-- Display and requests only: the whitelist, the checks and the result are in Scripts/TsoDTL_Mithril.lua, reached by the EXECUTE_SCRIPT unit command.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local KEY_SHARES = 'TSOD_TALRONDE_BRANCH_SHARES'
local KEY_BRANCH_UNITS = 'TSOD_TALRONDE_BRANCH_UNITS'
local KEY_BRANCH_COST = 'TSOD_TALRONDE_BRANCH_COST'
local KEY_CITY_BRANCH = 'TSOD_TALRONDE_BRANCH'
local EVENT_OPEN = 'TSOD_TALRONDE_OPEN_BRANCH'
local ACTIONS_STACK_PATH = '/InGame/UnitPanel/StandardActionsStack'
local OUTER_STACK_PATH = '/InGame/UnitPanel/ActionsStack'
local BASE_PANEL_PATH = '/InGame/UnitPanel/UnitPanelBaseContainer'
local PANEL_PADDING = 18          -- the Unit Panel's own padding around its action row

-- Own icon first, an official action icon until the art exists.
local OPEN_ICONS = { 'ICON_TSOD_TALRONDE_BRANCH_OPEN', 'ICON_UNITOPERATION_MERCHANT_ACTION', 'ICON_UNITOPERATION_MAKE_TRADE_ROUTE' }

-- Refusal reasons and their text; the Gameplay side uses the same keys.
local FAIL_TEXT = {
    NO_SHARE = 'LOC_TSOD_TALRONDE_BRANCH_FAIL_NO_SHARE',
    NO_GOLD = 'LOC_TSOD_TALRONDE_BRANCH_FAIL_NO_GOLD',
    NOT_FOREIGN = 'LOC_TSOD_TALRONDE_BRANCH_FAIL_NOT_FOREIGN',
    AT_WAR = 'LOC_TSOD_TALRONDE_BRANCH_FAIL_AT_WAR',
    HAS_BRANCH = 'LOC_TSOD_TALRONDE_BRANCH_FAIL_HAS_BRANCH',
}

local m_TalrondeCivs = {}
local m_Dirty = true
local m_Moved = false
local m_Signature = ''

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] BranchActions: ' .. (tostring(text):gsub('%%', '%%%%')))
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

-- The selected unit when it belongs to the local Talronde player and its type is on the branch list the script publishes.
local function SelectedBranchUnit(player)
    local unit = UI.GetHeadSelectedUnit()
    if unit == nil or unit:GetOwner() ~= player:GetID() then
        return nil
    end
    local list = player:GetProperty(KEY_BRANCH_UNITS)
    local row = GameInfo.Units[unit:GetType()]
    if type(list) ~= 'string' or row == nil or not list:find(';' .. row.UnitType .. ';', 1, true) then
        return nil
    end
    return unit
end

-- The reason key for the disabled tooltip, or nil. Same order as Mithril.OpenBranch.
local function BlockReason(player, unit)
    local plot = Map.GetPlot(unit:GetX(), unit:GetY())
    local ok, city = pcall(function() return plot ~= nil and Cities.GetPlotPurchaseCity(plot:GetIndex()) or nil end)
    local ownerID = ok and city ~= nil and city:GetOwner() or nil
    local owner = ownerID ~= nil and ownerID >= 0 and Players[ownerID] or nil
    if owner == nil or ownerID == player:GetID() or plot:GetOwner() ~= ownerID or owner:IsBarbarian() or IsTalrondeID(ownerID) then
        return 'NOT_FOREIGN'
    end
    if player:GetDiplomacy():IsAtWarWith(ownerID) then
        return 'AT_WAR'
    end
    if city:GetProperty(KEY_CITY_BRANCH) ~= nil then
        return 'HAS_BRANCH'
    end
    if GetNum(player, KEY_SHARES) < 1 then
        return 'NO_SHARE'
    end
    if player:GetTreasury():GetGoldBalance() < GetNum(player, KEY_BRANCH_COST) then
        return 'NO_GOLD'
    end
    return nil
end

local function OnOpenClicked()
    local player = LocalTalronde()
    local unit = player ~= nil and SelectedBranchUnit(player) or nil
    if unit ~= nil and BlockReason(player, unit) == nil then
        local params = {}
        params[UnitCommandTypes.PARAM_NAME] = EVENT_OPEN
        UnitManager.RequestCommand(unit, UnitCommandTypes.EXECUTE_SCRIPT, params)
        m_Dirty = true
    end
end

local function ShowOpen(player, unit)
    local reason = BlockReason(player, unit)
    local tip = Locale.Lookup('LOC_TSOD_TALRONDE_BRANCH_OPEN_NAME') .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup('LOC_TSOD_TALRONDE_BRANCH_OPEN_DESCRIPTION', GetNum(player, KEY_BRANCH_COST)) .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup('LOC_TSOD_TALRONDE_BRANCH_SHARES', GetNum(player, KEY_SHARES))
    if reason ~= nil then
        tip = tip .. '[NEWLINE][NEWLINE][COLOR:Red]' .. Locale.Lookup(FAIL_TEXT[reason]) .. '[ENDCOLOR]'
    end
    Controls.OpenBranchButton:SetToolTipString(tip)
    Controls.OpenBranchButton:SetDisabled(reason ~= nil)
    Controls.OpenBranchButton:SetAlpha(reason ~= nil and 0.7 or 1)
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
    local unit = player ~= nil and SelectedBranchUnit(player) or nil
    if unit ~= nil then
        ShowOpen(player, unit)
    end
    Controls.OpenBranchButton:SetHide(unit == nil)
    Relayout()
end

-- What the button shows: the selected unit and its position, the shares, the Gold and the cost.
local function CurrentSignature()
    local player = LocalTalronde()
    if player == nil then
        return 'none'
    end
    local unit = SelectedBranchUnit(player)
    return table.concat({
        unit ~= nil and unit:GetID() or -1, unit ~= nil and unit:GetX() or -1, unit ~= nil and unit:GetY() or -1,
        GetNum(player, KEY_SHARES), math.floor(player:GetTreasury():GetGoldBalance()), GetNum(player, KEY_BRANCH_COST),
    }, ':')
end

local function OnUpdate()
    local signature = CurrentSignature()
    if m_Dirty or signature ~= m_Signature then
        m_Signature = signature
        Refresh()
    end
end

local function MarkDirty()
    m_Dirty = true
end

-- Moves the button into the Unit Panel's action row once the game view exists; it stays in the fallback stack if the row is not found.
local function MoveIntoUnitPanel()
    if m_Moved then
        return
    end
    local stack = ContextPtr:LookUpControl(ACTIONS_STACK_PATH)
    if stack == nil then
        Log('Unit Panel action row not found, button stays in the fallback stack')
        return
    end
    Controls.OpenBranchButton:ChangeParent(stack)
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
    Controls.OpenBranchIcon:SetIcon(PickIcon(OPEN_ICONS))
    Controls.OpenBranchButton:RegisterCallback(Mouse.eLClick, OnOpenClicked)
    ContextPtr:SetUpdate(OnUpdate)
    Events.UnitSelectionChanged.Add(MarkDirty)
    Events.UnitMoveComplete.Add(MarkDirty)
    Events.UnitRemovedFromMap.Add(MarkDirty)
    Events.PlayerTurnActivated.Add(MarkDirty)
    Events.LocalPlayerChanged.Add(MarkDirty)
    MoveIntoUnitPanel()
    Log('ready, button in Unit Panel ' .. tostring(m_Moved))
end

Events.LoadGameViewStateDone.Add(OnInit)
