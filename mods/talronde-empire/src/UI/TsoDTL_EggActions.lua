-- Talronde Egg actions (UI): the Claim Dragon Egg button and the automatic assignment switch in the City Panel's action row.
-- Display and requests only: the stock, the rules and the result are in Scripts/TsoDTL_Eggs.lua, reached by PlayerOperations.EXECUTE_SCRIPT.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local KEY_EGGS = 'TSOD_TALRONDE_EGGS'
local KEY_HATCH = 'TSOD_TALRONDE_HATCH'
local KEY_HATCH_NEED = 'TSOD_TALRONDE_HATCH_NEED'
local KEY_AUTO_CLAIM = 'TSOD_TALRONDE_AUTO_CLAIM'
local KEY_RITE_STATE = 'TSOD_TALRONDE_RITE_STATE'
local EVENT_CLAIM = 'TSOD_TALRONDE_CLAIM_EGG'
local EVENT_SET_AUTO = 'TSOD_TALRONDE_SET_AUTO_CLAIM'
local ACTION_STACK_PATH = '/InGame/CityPanel/ActionStack'

-- Own icons first, an official action icon until the art exists.
local CLAIM_ICONS = { 'ICON_TSOD_TALRONDE_EGG_CLAIM', 'ICON_UNITOPERATION_FOUND_CITY' }
local AUTO_ICONS = { 'ICON_TSOD_TALRONDE_EGG_AUTO', 'ICON_UNITCOMMAND_AUTOMATE' }

local m_TalrondeCivs = {}
local m_Dirty = true
local m_Moved = false
local m_Signature = ''

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] EggActions: ' .. (tostring(text):gsub('%%', '%%%%')))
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
    return value
end

local function LocalTalronde()
    local playerID = Game.GetLocalPlayer()
    if playerID == nil or playerID < 0 then
        return nil
    end
    local config = PlayerConfigurations[playerID]
    if config == nil or m_TalrondeCivs[config:GetCivilizationTypeName()] ~= true then
        return nil
    end
    return Players[playerID]
end

-- The selected city when it belongs to the local Talronde player.
local function SelectedOwnCity(player)
    local city = UI.GetHeadSelectedCity()
    if city == nil or city:GetOwner() ~= player:GetID() then
        return nil
    end
    return city
end

local function SendOperation(parameters)
    UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, parameters)
    m_Dirty = true
end

local function OnClaimClicked()
    local player = LocalTalronde()
    local city = player ~= nil and SelectedOwnCity(player) or nil
    if city ~= nil and GetNum(player, KEY_EGGS) >= 1 then
        SendOperation({ OnStart = EVENT_CLAIM, CityID = city:GetID() })
    end
end

local function OnAutoClicked()
    local player = LocalTalronde()
    if player ~= nil then
        SendOperation({ OnStart = EVENT_SET_AUTO, Value = GetNum(player, KEY_AUTO_CLAIM) == 1 and 0 or 1 })
    end
end

local function ShowClaim(player)
    local stock = GetNum(player, KEY_EGGS)
    local tip = Locale.Lookup('LOC_TSOD_TALRONDE_EGG_CLAIM_NAME') .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup('LOC_TSOD_TALRONDE_EGG_CLAIM_DESCRIPTION') .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup('LOC_TSOD_TALRONDE_EGG_STOCK', stock)
    local need = GetNum(player, KEY_HATCH_NEED)
    if need > 0 then
        tip = tip .. '[NEWLINE]' .. Locale.Lookup('LOC_TSOD_TALRONDE_EGG_HATCH', GetNum(player, KEY_HATCH), need)
    end
    if GetNum(player, KEY_RITE_STATE) == 1 then
        tip = tip .. '[NEWLINE]' .. Locale.Lookup('LOC_TSOD_TALRONDE_EGG_PAUSED')
    end
    if stock < 1 then
        tip = tip .. '[NEWLINE][NEWLINE][COLOR:Red]' .. Locale.Lookup('LOC_TSOD_TALRONDE_EGG_FAIL_EMPTY') .. '[ENDCOLOR]'
    end
    Controls.ClaimEggButton:SetToolTipString(tip)
    Controls.ClaimEggButton:SetDisabled(stock < 1)
    Controls.ClaimEggButton:SetAlpha(stock < 1 and 0.7 or 1)
end

local function ShowAuto(player)
    local on = GetNum(player, KEY_AUTO_CLAIM) == 1
    local tip = Locale.Lookup('LOC_TSOD_TALRONDE_EGG_AUTO_NAME') .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup(on and 'LOC_TSOD_TALRONDE_EGG_AUTO_ON_DESCRIPTION' or 'LOC_TSOD_TALRONDE_EGG_AUTO_OFF_DESCRIPTION')
    Controls.AutoClaimButton:SetToolTipString(tip)
    Controls.AutoClaimButton:SetAlpha(on and 1 or 0.55)
end

-- Row layout after the buttons appear or vanish: the stack first, then the grid that wraps it.
local function Relayout()
    local stack = ContextPtr:LookUpControl(ACTION_STACK_PATH)
    if stack == nil then
        Controls.FallbackStack:CalculateSize()
        return
    end
    stack:CalculateSize()
    local ok = pcall(function() stack:ReprocessAnchoring() end)
    if not ok then
        Log('action row relayout skipped')
    end
end

local function Refresh()
    m_Dirty = false
    local player = LocalTalronde()
    local city = player ~= nil and SelectedOwnCity(player) or nil
    local show = city ~= nil
    if show then
        ShowClaim(player)
        ShowAuto(player)
    end
    Controls.ClaimEggButton:SetHide(not show)
    Controls.AutoClaimButton:SetHide(not show)
    Relayout()
end

-- What the buttons show: the selected city, the stock, the hatching progress, the switch and the pause.
local function CurrentSignature()
    local player = LocalTalronde()
    if player == nil then
        return 'none'
    end
    local city = SelectedOwnCity(player)
    return table.concat({
        city ~= nil and city:GetID() or -1, GetNum(player, KEY_EGGS), GetNum(player, KEY_HATCH),
        GetNum(player, KEY_AUTO_CLAIM), GetNum(player, KEY_RITE_STATE),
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

-- Moves the buttons into the City Panel's action row once the game view exists; they stay in the fallback stack if the row is not found.
local function MoveIntoCityPanel()
    if m_Moved then
        return
    end
    local stack = ContextPtr:LookUpControl(ACTION_STACK_PATH)
    if stack == nil then
        Log('City Panel action row not found, buttons stay in the fallback stack')
        return
    end
    Controls.ClaimEggButton:ChangeParent(stack)
    Controls.AutoClaimButton:ChangeParent(stack)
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
    Controls.ClaimEggIcon:SetIcon(PickIcon(CLAIM_ICONS))
    Controls.AutoClaimIcon:SetIcon(PickIcon(AUTO_ICONS))
    Controls.ClaimEggButton:RegisterCallback(Mouse.eLClick, OnClaimClicked)
    Controls.AutoClaimButton:RegisterCallback(Mouse.eLClick, OnAutoClicked)
    ContextPtr:SetUpdate(OnUpdate)
    Events.CitySelectionChanged.Add(MarkDirty)
    Events.PlayerTurnActivated.Add(MarkDirty)
    Events.LocalPlayerChanged.Add(MarkDirty)
    MoveIntoCityPanel()
    Log('ready, buttons in City Panel ' .. tostring(m_Moved))
end

Events.LoadGameViewStateDone.Add(OnInit)
