-- Silver Ledger (UI): an entry in the official Reports list and the window it opens; display only, from the player properties TsoDSE_Accounting.lua writes.
-- The official list is not replaced: the button is re-parented into its empire stack, so mods that rebuild the list (ReportsList Loader) can stay active.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local PROP = 'TSOD_SILVER_LEDGER_'
local SCREEN_NAME = 'TsoDSE_Ledger'     -- the name given to PartialScreenHooks_CloseAllExcept
local LIST_PATHS = { '/InGame/ReportsList', '/InGame/PartialScreens/ReportsList' }
local EMPIRE_STACK = 'EmpireReportsStack'
local PARTIAL_SCREENS_PATH = '/InGame/PartialScreens'
local LIST_BACKGROUND_PADDING = 54      -- BACKGROUND_SIZE_PADDING in ReportsList.lua
-- Partial screens PartialScreenHooks.lua checks (ReportsList is closed by this script) and the events that open them.
local OTHER_SCREENS = { 'WorldRankings', 'CityStates', 'TradeOverview', 'EspionageOverview', 'EraProgressPanel' }
local OPEN_EVENTS = { 'PartialScreenHooks_OpenWorldRankings', 'PartialScreenHooks_OpenWorldRankingsCulture', 'PartialScreenHooks_OpenCityStates',
    'PartialScreenHooks_OpenTradeOverview', 'PartialScreenHooks_OpenEspionage', 'PartialScreenHooks_OpenEraProgressPanel' }

local m_SilverCivs = {}
local m_bOpen = false
local m_bWindowMoved = false

local function Log(sText)
    print('[TsoDSE] Ledger UI: ' .. sText)
end

local function IsSilver(iPlayer)
    local pConfig = iPlayer ~= nil and iPlayer >= 0 and PlayerConfigurations[iPlayer] or nil
    return pConfig ~= nil and m_SilverCivs[pConfig:GetCivilizationTypeName()] == true
end

-- A control of the official list, or the list itself without a name; nil while it does not exist yet.
local function FindInList(sName)
    for _, sPath in ipairs(LIST_PATHS) do
        local pControl = ContextPtr:LookUpControl(sName ~= nil and (sPath .. '/' .. sName) or sPath)
        if pControl ~= nil then
            return pControl
        end
    end
    return nil
end

-- ---------------------------------------------------------------- the button in the Reports list

local function InEmpireStack()
    local bOk, bIn = pcall(function()
        local pParent = Controls.LedgerButton:GetParent()
        return pParent ~= nil and pParent:GetID() == EMPIRE_STACK
    end)
    return bOk and bIn == true
end

-- Puts the button at the end of the list's empire stack; safe to call at any time and any number of times.
-- It is moved again if the stack lost it, so nothing relies on other scripts leaving the stack alone.
local function PlaceButton()
    local pStack = FindInList(EMPIRE_STACK)
    if pStack == nil then
        Log('Reports list empire stack not found, will try again at the next chance')
        return false
    end
    if not InEmpireStack() then
        Controls.LedgerButton:ChangeParent(pStack)
        Log('button moved into the Reports list')
    end
    return true
end

-- The list sizes itself each time it opens; this only matters when the button changes while the list is showing.
local function RelayoutList()
    local pList = FindInList(nil)
    if pList == nil or pList:IsHidden() then
        return
    end
    local pEmpire, pMain, pBack = FindInList(EMPIRE_STACK), FindInList('MainStack'), FindInList('Background')
    if pEmpire == nil or pMain == nil or pBack == nil then
        return
    end
    pEmpire:CalculateSize()
    pMain:CalculateSize()
    pBack:SetSizeY(pMain:GetSizeY() + LIST_BACKGROUND_PADDING)
end

-- Shown only once it sits in the list, and only to a Silver local player.
local function ApplyVisibility()
    -- An added in-game context starts hidden, and a hidden context gets no input (Escape).
    ContextPtr:SetHide(false)
    local bPlaced = PlaceButton()
    Controls.LedgerButton:SetHide(not (bPlaced and IsSilver(Game.GetLocalPlayer())))
    RelayoutList()
end

-- ---------------------------------------------------------------- the window

local function Prop(pPlayer, sKey)
    return math.floor(tonumber(pPlayer ~= nil and pPlayer:GetProperty(PROP .. sKey) or nil) or 0)
end

local function Refresh()
    local iLocal = Game.GetLocalPlayer()
    local pPlayer = iLocal ~= nil and iLocal >= 0 and Players[iLocal] or nil
    Controls.GroveTotalValue:SetText(Locale.Lookup('LOC_TSOD_SILVER_LEDGER_VALUE_TOURISM', Prop(pPlayer, 'GROVE_TOTAL')))
    Controls.TowerCountValue:SetText(tostring(Prop(pPlayer, 'TOWER_COUNT')))
    Controls.TowerObservedValue:SetText(tostring(Prop(pPlayer, 'FAVOR_B')))
    Controls.TowerYieldValue:SetText(Locale.Lookup('LOC_TSOD_SILVER_LEDGER_VALUE_PERCENT', Prop(pPlayer, 'TOWER_YIELD')))
    Controls.FavorFriendsValue:SetText(tostring(Prop(pPlayer, 'FAVOR_F')))
    Controls.FavorAlliesValue:SetText(tostring(Prop(pPlayer, 'FAVOR_A')))
    Controls.FavorObservedValue:SetText(tostring(Prop(pPlayer, 'FAVOR_B')))
    Controls.FavorTotalValue:SetText(Locale.Lookup('LOC_TSOD_SILVER_LEDGER_VALUE_FAVOR', Prop(pPlayer, 'FAVOR_TOTAL')))
end

local function CloseWindow()
    if not m_bOpen then
        return
    end
    m_bOpen = false
    Controls.Window:SetHide(true)
    UI.PlaySound('CityStates_Panel_Close')
end

-- Same test PartialScreenHooks.lua uses before it asks the other partial screens to close.
local function IsOtherScreenOpen()
    for _, sName in ipairs(OTHER_SCREENS) do
        local pScreen = ContextPtr:LookUpControl('/InGame/' .. sName) or ContextPtr:LookUpControl('/InGame/AdditionalUserInterfaces/' .. sName)
        if pScreen ~= nil and not pScreen:IsHidden() then
            return true
        end
    end
    return false
end

local function OpenWindow()
    -- Under PartialScreens the window is hidden with the HUD during diplomacy and popups, as the official partial screens are.
    if not m_bWindowMoved then
        local pScreens = ContextPtr:LookUpControl(PARTIAL_SCREENS_PATH)
        if pScreens ~= nil then
            Controls.Window:ChangeParent(pScreens)
            m_bWindowMoved = true
        else
            Log('PartialScreens container not found, the window stays in its own context')
        end
    end
    Refresh()
    m_bOpen = true
    Controls.Window:SetHide(false)
    UI.PlaySound('CityStates_Panel_Open')
end

local function OnLedgerClicked()
    local pList = FindInList(nil)
    if pList ~= nil then
        pList:SetHide(true)
    end
    if IsOtherScreenOpen() then
        LuaEvents.PartialScreenHooks_CloseAllExcept(SCREEN_NAME)
    end
    OpenWindow()
end

-- ---------------------------------------------------------------- events

local function OnCloseAllExcept(sScreenToKeep)
    if sScreenToKeep ~= SCREEN_NAME then
        CloseWindow()
    end
end

-- The official hooks do not know this window, so they close it only through the events they raise when another screen opens.
local function OnReportsListOpened()
    CloseWindow()
    ApplyVisibility()
end

local function OnLoadScreenClose()
    ApplyVisibility()
end

local function OnLocalPlayerChanged()
    CloseWindow()
    ApplyVisibility()
end

local function OnLocalPlayerTurnBegin()
    ApplyVisibility()
    if m_bOpen then
        Refresh()
    end
end

local function OnInput(pInput)
    if m_bOpen and pInput:GetMessageType() == KeyEvents.KeyUp and pInput:GetKey() == Keys.VK_ESCAPE then
        CloseWindow()
        return true
    end
    return false
end

local function Initialize()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            m_SilverCivs[tRow.CivilizationType] = true
        end
    end
    ContextPtr:SetInputHandler(OnInput, true)
    Controls.LedgerButton:SetText(Locale.Lookup('LOC_TSOD_SILVER_LEDGER_BUTTON'))
    Controls.LedgerButton:RegisterCallback(Mouse.eLClick, OnLedgerClicked)
    Controls.CloseButton:RegisterCallback(Mouse.eLClick, CloseWindow)

    -- All contexts exist at LoadScreenClose; moving the button earlier could put it before the list's own buttons.
    Events.LoadScreenClose.Add(OnLoadScreenClose)
    Events.LocalPlayerChanged.Add(OnLocalPlayerChanged)
    Events.LocalPlayerTurnBegin.Add(OnLocalPlayerTurnBegin)
    LuaEvents.PartialScreenHooks_OpenReportsList.Add(OnReportsListOpened)
    LuaEvents.PartialScreenHooks_CloseAllExcept.Add(OnCloseAllExcept)
    for _, sEvent in ipairs(OPEN_EVENTS) do
        LuaEvents[sEvent].Add(CloseWindow)
    end
    Log('ready')
end

Initialize()
