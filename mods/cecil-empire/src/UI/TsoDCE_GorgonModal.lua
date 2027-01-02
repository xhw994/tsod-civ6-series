-- Gorgon Platform module refit (UI): the unit panel button, the three-card window and the open-borders report.
-- Display and requests only: TsoDCE_Gorgon.lua owns every rule and writes the unit properties read here.
-- The preview (a ';'-joined KEY=VALUE string, every key optional) is read in PreviewLines and RefreshEngineering.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_CECIL_EMPIRE'
local GORGON_UNIT = 'UNIT_TSOD_GORGON_PLATFORM'
local PROP = 'TSOD_CE_GORGON_'
local ACTIONS_STACK_PATH = '/InGame/UnitPanel/StandardActionsStack'
local OUTER_STACK_PATH = '/InGame/UnitPanel/ActionsStack'
local BASE_PANEL_PATH = '/InGame/UnitPanel/UnitPanelBaseContainer'
local PANEL_PADDING = 18                -- the unit panel's own padding around its action row
local PARTIAL_SCREENS_PATH = '/InGame/PartialScreens'
local SCREEN_NAME = 'TsoDCE_GorgonModal'    -- the name given to PartialScreenHooks_CloseAllExcept
local DEBUG_LAYOUT = true                -- dump the window layout into Lua.log at every open (set false to silence it)
local LAYOUT_SETTLE_FRAMES = 3          -- the second dump comes this many frames after the open
local LAYOUT_CHAIN_DEPTH = 8            -- parents listed above the dim layer and the window
local FLEET_CAP = 12
local FLEET_SPACE_PER_SHIP = 5
local DEFAULT_MODULE = 1

-- Module number = index. The names and texts come from the ability rows.
local MODULES = {
    { Ability = 'ABILITY_TSOD_CE_GORGON_MOD_COMBAT' },
    { Ability = 'ABILITY_TSOD_CE_GORGON_MOD_SUPPORT' },
    { Ability = 'ABILITY_TSOD_CE_GORGON_MOD_FARM', DawnDesc = 'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DAWN_DESCRIPTION' },
}
local ENGINEERING_MODULE = 2
-- Kind is what TsoDCE_GorgonEngineer takes; the button text is the official name of the route or improvement.
local ENGINEERING = {
    { Kind = 'RAILROAD', Control = 'EngRailroad', Table = 'Routes', Type = 'ROUTE_RAILROAD' },
    { Kind = 'FORT', Control = 'EngFort', Table = 'Improvements', Type = 'IMPROVEMENT_FORT' },
    { Kind = 'AIRSTRIP', Control = 'EngAirstrip', Table = 'Improvements', Type = 'IMPROVEMENT_AIRSTRIP' },
}
local YIELD_ICONS = {
    FOOD = '[ICON_Food]', PRODUCTION = '[ICON_Production]', GOLD = '[ICON_Gold]',
    SCIENCE = '[ICON_Science]', CULTURE = '[ICON_Culture]', FAITH = '[ICON_Faith]',
}
local YIELD_ORDER = { 'FOOD', 'PRODUCTION', 'GOLD', 'SCIENCE', 'CULTURE', 'FAITH' }

-- Full-screen views and partial screens that take the screen over; the window closes when they open.
local CLOSE_EVENTS = {
    'DiplomacyActionView_HideIngameUI', 'EndGameMenu_Shown', 'FullscreenMap_Shown', 'NaturalWonderPopup_Shown',
    'ProjectBuiltPopup_Shown', 'WonderBuiltPopup_Shown', 'Tutorial_TutorialEndHideBulkUI',
    'PartialScreenHooks_OpenReportsList', 'PartialScreenHooks_OpenWorldRankings', 'PartialScreenHooks_OpenWorldRankingsCulture',
    'PartialScreenHooks_OpenCityStates', 'PartialScreenHooks_OpenTradeOverview', 'PartialScreenHooks_OpenEspionage',
    'PartialScreenHooks_OpenEraProgressPanel',
}
local OTHER_SCREENS = { 'ReportsList', 'WorldRankings', 'CityStates', 'TradeOverview', 'EspionageOverview', 'EraProgressPanel' }
local DIPLOMACY_EVENTS = { 'DiplomacyRelationshipChanged', 'DiplomacyMeet', 'DiplomacyDeclareWar', 'DiplomacyMakePeace', 'DiplomacyDealEnacted' }

local m_CecilCivs = {}
local m_iGorgonType = -1
local m_iBoundUnit = nil                -- the unit the open window shows
local m_bOpen = false
local m_bWindowMoved = false
local m_iLayoutFrames = 0               -- frames left until the settled layout dump
local m_bButtonMoved = false
local m_bShown = false                  -- the unit panel button as last laid out
local m_bPending = false                -- a request is on its way; the buttons wait for the next change
local m_tBordersSent = {}               -- [other player] = 'open:turn' of the last request, so one event batch sends once

local function Log(sText)
    print('[TsoDCE] Gorgon UI: ' .. sText)
end

local function Num(vValue)
    return tonumber(vValue) or 0
end

local function IsCecil(iPlayer)
    local pConfig = iPlayer ~= nil and iPlayer >= 0 and PlayerConfigurations[iPlayer] or nil
    return pConfig ~= nil and m_CecilCivs[pConfig:GetCivilizationTypeName()] == true
end

local function LocalPlayer()
    local iLocal = Game.GetLocalPlayer()
    if iLocal == nil or iLocal < 0 or Players[iLocal] == nil then
        return nil, nil
    end
    return iLocal, Players[iLocal]
end

local function RequestScript(sOnStart, tParameters)
    tParameters.OnStart = sOnStart
    UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, tParameters)
end

-- ---------------------------------------------------------------- the unit

local function IsLocalGorgon(pUnit)
    return pUnit ~= nil and m_iGorgonType >= 0 and pUnit:GetOwner() == Game.GetLocalPlayer() and pUnit:GetType() == m_iGorgonType
end

local function BoundUnit()
    local iLocal = LocalPlayer()
    if iLocal == nil or m_iBoundUnit == nil then
        return nil
    end
    local pUnit = UnitManager.GetUnit(iLocal, m_iBoundUnit)
    return IsLocalGorgon(pUnit) and pUnit or nil
end

local function CurrentModule(pUnit)
    local iModule = Num(pUnit:GetProperty(PROP .. 'MOD'))
    return MODULES[iModule] ~= nil and iModule or DEFAULT_MODULE
end

local function InOwnTerritory(pUnit)
    local pPlot = Map.GetPlot(pUnit:GetX(), pUnit:GetY())
    return pPlot ~= nil and pPlot:GetOwner() == pUnit:GetOwner()
end

local function IsTurnActive()
    local _, pPlayer = LocalPlayer()
    return pPlayer ~= nil and pPlayer:IsTurnActive()
end

-- The text of why a refit is not possible right now, or nil. Gameplay checks the same again on the request.
local function RefitBlock(pUnit)
    if not IsTurnActive() then
        return Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_NOT_TURN')
    end
    if pUnit:GetMovesRemaining() <= 0 then
        return Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_NO_MOVES')
    end
    local iWait = Num(pUnit:GetProperty(PROP .. 'COOLDOWN_UNTIL')) - Game.GetCurrentGameTurn()
    if iWait > 0 and not InOwnTerritory(pUnit) then
        return Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_COOLDOWN', iWait)
    end
    return nil
end

-- ---------------------------------------------------------------- the preview

local function ParsePreview(sText)
    if type(sText) ~= 'string' then
        return nil
    end
    local tPreview = {}
    for sKey, sValue in string.gmatch(sText, '([%w_]+)=([^;]*)') do
        tPreview[sKey] = sValue
    end
    return next(tPreview) ~= nil and tPreview or nil
end

-- Nil when Gameplay has not written one yet, or wrote it for another tile than the one the unit stands on now.
local function ReadPreview(pUnit)
    local tPreview = ParsePreview(pUnit:GetProperty(PROP .. 'PREVIEW'))
    if tPreview == nil then
        return nil
    end
    if tPreview.X ~= nil and tPreview.Y ~= nil and (tonumber(tPreview.X) ~= pUnit:GetX() or tonumber(tPreview.Y) ~= pUnit:GetY()) then
        return nil
    end
    return tPreview
end

local function Field(tPreview, sKey)
    if tPreview == nil then
        return nil
    end
    return tonumber(tPreview[sKey])
end

-- A list key that is present reads as names, or as the "none" word when it names nothing known.
local function ResourceText(sList)
    local aNames = {}
    for sType in string.gmatch(sList, '[^,]+') do
        local tRow = GameInfo.Resources[sType]
        if tRow ~= nil then
            aNames[#aNames + 1] = Locale.Lookup(tRow.Name)
        end
    end
    return #aNames > 0 and table.concat(aNames, ', ') or Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_NONE')
end

local function YieldText(tPreview)
    local aParts, bAny = {}, false
    for _, sYield in ipairs(YIELD_ORDER) do
        local iValue = Field(tPreview, 'M3_' .. sYield)
        if iValue ~= nil then
            bAny = true
            if iValue ~= 0 then
                aParts[#aParts + 1] = string.format('%+d %s', iValue, YIELD_ICONS[sYield])
            end
        end
    end
    if not bAny then
        return nil
    end
    return #aParts > 0 and table.concat(aParts, ' ') or Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_NONE')
end

-- One line per fact Gameplay reported for the module at the unit's tile.
local function PreviewLines(iModule, tPreview)
    local aLines = {}
    local function Add(sLine)
        if sLine ~= nil then
            aLines[#aLines + 1] = sLine
        end
    end
    if iModule == 1 then
        local iUnits = Field(tPreview, 'M1_UNITS')
        if iUnits ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_AURA_UNITS', iUnits))
        end
    elseif iModule == 2 then
        local iUnits, iCities = Field(tPreview, 'M2_UNITS'), Field(tPreview, 'M2_CITIES')
        if iUnits ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_HEAL_UNITS', iUnits))
        end
        if iCities ~= nil and iCities > 0 then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_FOREIGN_CITIES', iCities, Field(tPreview, 'M2_FAVOR') or 0, Field(tPreview, 'M2_GOLD') or 0))
        elseif iCities ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_NO_FOREIGN_CITY'))
        end
        local iLeft, iMax = Field(tPreview, 'ENG'), Field(tPreview, 'ENG_MAX')
        if iLeft ~= nil and iMax ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_CHARGES', iLeft, iMax))
        end
    elseif iModule == 3 then
        local iBoost, iProxy, iRate = Field(tPreview, 'M3_BOOST'), Field(tPreview, 'M3_PROXY'), Field(tPreview, 'M3_RATE')
        if iBoost ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_PLOTS_WORKED', iBoost))
        end
        if iProxy ~= nil and iRate ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_PLOTS_IDLE', iProxy, iRate))
        end
        local sYields = YieldText(tPreview)
        if sYields ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_YIELD', sYields))
        end
        if tPreview ~= nil and tPreview.M3_STRAT ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_STRATEGIC', ResourceText(tPreview.M3_STRAT)))
        end
        if tPreview ~= nil and tPreview.M3_LUX ~= nil then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_LUXURY', ResourceText(tPreview.M3_LUX)))
        end
        local iLuxGold = Field(tPreview, 'M3_LUXGOLD')
        if iLuxGold ~= nil and iLuxGold > 0 then
            Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_LUXURY_GOLD', iLuxGold))
        end
    end
    if #aLines == 0 then
        Add(Locale.Lookup('LOC_TSOD_CE_GORGON_PREVIEW_NONE'))
    end
    return table.concat(aLines, '[NEWLINE]')
end

-- ---------------------------------------------------------------- the unit panel button

-- The row grew or shrank after the unit panel laid itself out, so the panel is widened to fit when needed.
local function RelayoutUnitPanel()
    local pStack = ContextPtr:LookUpControl(ACTIONS_STACK_PATH)
    local pOuter = ContextPtr:LookUpControl(OUTER_STACK_PATH)
    local pBase = ContextPtr:LookUpControl(BASE_PANEL_PATH)
    if pStack == nil then
        return
    end
    pStack:CalculateSize()
    if pOuter ~= nil and pBase ~= nil then
        pOuter:CalculateSize()
        local iWanted = pOuter:GetSizeX() + PANEL_PADDING
        if iWanted > pBase:GetSizeX() then
            pBase:SetSizeX(iWanted)
        end
    end
end

-- The unit panel lays itself out on every selection, so a selection change always lays the row out again.
local function RefreshButton(bSelectionChanged)
    local bShow = m_bButtonMoved and IsLocalGorgon(UI.GetHeadSelectedUnit())
    if bShow then
        Controls.TsoDCE_GorgonButton:SetToolTipString(Locale.Lookup('LOC_TSOD_CE_GORGON_REFIT_NAME') .. '[NEWLINE]' .. Locale.Lookup('LOC_TSOD_CE_GORGON_REFIT_DESCRIPTION'))
    end
    Controls.TsoDCE_GorgonGrid:SetHide(not bShow)
    if bShow ~= m_bShown or bSelectionChanged then
        m_bShown = bShow
        RelayoutUnitPanel()
    end
end

-- ---------------------------------------------------------------- the window

local function AbilityText(sAbility, sColumn)
    local tRow = GameInfo.UnitAbilities[sAbility]
    local sTag = tRow ~= nil and tRow[sColumn] or nil
    if sTag == nil then
        return sColumn == 'Name' and sAbility or ''
    end
    return Locale.Lookup(sTag)
end

local function IsDawn()
    local _, pPlayer = LocalPlayer()
    return pPlayer ~= nil and Num(pPlayer:GetProperty(PROP .. 'DAWN')) == 1, pPlayer
end

local function RefreshCards(pUnit, iCurrent, tPreview)
    local bDawn = IsDawn()
    local sBlock = RefitBlock(pUnit)
    for iModule, tModule in ipairs(MODULES) do
        local sCard = 'Card' .. iModule
        local bCurrent = iModule == iCurrent
        local pSwitch = Controls[sCard .. 'Switch']
        local sDesc = (bDawn and tModule.DawnDesc ~= nil) and Locale.Lookup(tModule.DawnDesc) or AbilityText(tModule.Ability, 'Description')
        Controls[sCard .. 'Name']:SetText(AbilityText(tModule.Ability, 'Name'))
        Controls[sCard .. 'Desc']:SetText(sDesc)
        Controls[sCard .. 'Preview']:SetText(PreviewLines(iModule, tPreview))
        Controls[sCard .. 'Highlight']:SetHide(not bCurrent)
        pSwitch:SetText(Locale.Lookup(bCurrent and 'LOC_TSOD_CE_GORGON_MODULE_CURRENT' or 'LOC_TSOD_CE_GORGON_MODULE_SELECT'))
        pSwitch:SetDisabled(bCurrent or sBlock ~= nil or m_bPending)
        pSwitch:SetToolTipString(bCurrent and Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_CURRENT') or '')
        Controls[sCard .. 'Reason']:SetText((not bCurrent and sBlock) or '')
    end
    local iCooldown = Field(tPreview, 'COOLDOWN')
    Controls.RuleLabel:SetText(iCooldown ~= nil and Locale.Lookup('LOC_TSOD_CE_GORGON_MODAL_RULE', iCooldown) or '')
end

local function KindName(tKind)
    local tRow = GameInfo[tKind.Table][tKind.Type]
    return tRow ~= nil and Locale.Lookup(tRow.Name) or tKind.Kind
end

-- A reason that closes every kind at once, or nil.
local function EngineeringBlock(iCurrent, iLeft)
    if not IsTurnActive() then
        return Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_NOT_TURN')
    end
    if iCurrent ~= ENGINEERING_MODULE then
        return Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_NOT_SUPPORT')
    end
    if iLeft ~= nil and iLeft <= 0 then
        return Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_NO_CHARGES')
    end
    return nil
end

local function RefreshEngineering(iCurrent, tPreview)
    local iLeft = Field(tPreview, 'ENG')
    local sBlock = EngineeringBlock(iCurrent, iLeft)
    local tKinds = {}
    for sKind in string.gmatch((tPreview ~= nil and tPreview.ENG_KINDS) or '', '[^,]+') do
        tKinds[sKind] = true
    end
    Controls.EngReason:SetText(sBlock or '')
    for _, tKind in ipairs(ENGINEERING) do
        local pButton = Controls[tKind.Control]
        local bPlot = tKinds[tKind.Kind] == true
        pButton:SetText(KindName(tKind))
        pButton:SetDisabled(sBlock ~= nil or iLeft == nil or not bPlot or m_bPending)
        if sBlock == nil and iLeft ~= nil and not bPlot then
            pButton:SetToolTipString(Locale.Lookup('LOC_TSOD_CE_GORGON_REASON_BAD_PLOT'))
        else
            pButton:SetToolTipString(Locale.Lookup('LOC_TSOD_CE_GORGON_BUILD_NAME', KindName(tKind), iLeft or 0))
        end
    end
end

local function RefreshDawnBar()
    local bDawn, pPlayer = IsDawn()
    Controls.DawnBar:SetHide(not bDawn)
    if bDawn then
        local iActive = Num(pPlayer:GetProperty(PROP .. 'ACTIVE_COUNT'))
        local iLinked = math.min(iActive, FLEET_CAP)
        local iSpacePct = iLinked * FLEET_SPACE_PER_SHIP
        local iCombat = math.floor(iLinked / 2)
        if Controls.DawnBarText ~= nil then
            Controls.DawnBarText:SetText(Locale.Lookup('LOC_TSOD_CE_GORGON_DAWN_STATUS', iLinked, FLEET_CAP, iSpacePct, iCombat))
        else
            Controls.DawnBar:SetText(Locale.Lookup('LOC_TSOD_CE_GORGON_FLEET_LABEL') .. string.format(' %d / %d', iLinked, FLEET_CAP))
        end
        if Controls.DawnFleetList ~= nil then
            local sList = pPlayer:GetProperty(PROP .. 'FLEET_LIST')
            local bShowList = type(sList) == 'string' and sList ~= ''
            Controls.DawnFleetList:SetHide(not bShowList)
            if bShowList then
                Controls.DawnFleetList:SetText(Locale.Lookup('LOC_TSOD_CE_GORGON_DAWN_FLEET_LIST', (sList:gsub(' +', ' · '))))
            end
        end
    end
end

-- The dim layer and the window show and hide together.
local function SetWindowHidden(bHide)
    Controls.Dim:SetHide(bHide)
    Controls.Window:SetHide(bHide)
end

-- The dim layer covers the screen by an explicit size, not by the size of whichever container it sits in.
local function FitDim()
    local iWidth, iHeight = UIManager:GetScreenSizeVal()
    if iWidth ~= nil and iHeight ~= nil and iWidth > 0 and iHeight > 0 then
        Controls.Dim:SetSizeVal(iWidth, iHeight)
    end
end

-- Layout dump: size, offset and hidden flag of the dim layer, the window and its main parts, and of the parents above the
-- first two. Every read is guarded, so the dump can never break the window.
local function Probe(pControl, sMethod)
    local bFound, fMethod = pcall(function() return pControl[sMethod] end)
    if not bFound or fMethod == nil then
        return '?'
    end
    local bOk, vValue = pcall(fMethod, pControl)
    return bOk and tostring(vValue) or '?'
end

local function Describe(pControl)
    return 'id=' .. Probe(pControl, 'GetID') .. ' hidden=' .. Probe(pControl, 'IsHidden')
        .. ' size=' .. Probe(pControl, 'GetSizeX') .. 'x' .. Probe(pControl, 'GetSizeY')
        .. ' offset=' .. Probe(pControl, 'GetOffsetX') .. ',' .. Probe(pControl, 'GetOffsetY')
end

local function LogChain(sStage, sName, pControl)
    local pCurrent = pControl
    for iLevel = 0, LAYOUT_CHAIN_DEPTH do
        if pCurrent == nil then
            return
        end
        Log('layout ' .. sStage .. ' ' .. sName .. ' +' .. iLevel .. ' ' .. Describe(pCurrent))
        local pChild = pCurrent
        local bOk, pParent = pcall(function() return pChild:GetParent() end)
        pCurrent = bOk and pParent or nil
    end
end

local function LogLayout(sStage)
    if not DEBUG_LAYOUT then
        return
    end
    pcall(function()
        local iWidth, iHeight = UIManager:GetScreenSizeVal()
        Log('layout ' .. sStage .. ' screen ' .. tostring(iWidth) .. 'x' .. tostring(iHeight) .. ' open=' .. tostring(m_bOpen))
        LogChain(sStage, 'Dim', Controls.Dim)
        LogChain(sStage, 'Window', Controls.Window)
        for _, sName in ipairs({ 'Frame', 'CardStack', 'Card1', 'Card2', 'Card3', 'RuleLabel' }) do
            Log('layout ' .. sStage .. ' ' .. sName .. ' ' .. Describe(Controls[sName]))
        end
    end)
end

local function CloseWindow()
    if not m_bOpen then
        return
    end
    m_bOpen = false
    m_iBoundUnit = nil
    m_bPending = false
    SetWindowHidden(true)
    UI.PlaySound('CityStates_Panel_Close')
end

local function RefreshWindow()
    if not m_bOpen then
        return
    end
    local pUnit = BoundUnit()
    if pUnit == nil then
        CloseWindow()
        return
    end
    local iCurrent = CurrentModule(pUnit)
    local tPreview = ReadPreview(pUnit)
    RefreshDawnBar()
    RefreshCards(pUnit, iCurrent, tPreview)
    RefreshEngineering(iCurrent, tPreview)
    for iModule = 1, #MODULES do
        Controls['Card' .. iModule .. 'Stack']:CalculateSize()
    end
    Controls.CardStack:CalculateSize()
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
    local pUnit = UI.GetHeadSelectedUnit()
    if not IsLocalGorgon(pUnit) then
        return
    end
    -- Under PartialScreens the window is hidden with the HUD during diplomacy and popups, as the official partial screens are.
    -- The dim layer moves first, so that it is drawn behind the window.
    if not m_bWindowMoved then
        local pScreens = ContextPtr:LookUpControl(PARTIAL_SCREENS_PATH)
        if pScreens ~= nil then
            LogLayout('first open, before the move')
            Controls.Dim:ChangeParent(pScreens)
            Controls.Window:ChangeParent(pScreens)
            m_bWindowMoved = true
        else
            Log('PartialScreens container not found, the window stays in its own context')
        end
    end
    if IsOtherScreenOpen() then
        LuaEvents.PartialScreenHooks_CloseAllExcept(SCREEN_NAME)
    end
    m_iBoundUnit = pUnit:GetID()
    m_bPending = false
    m_bOpen = true
    FitDim()
    RefreshWindow()
    SetWindowHidden(false)
    UI.PlaySound('CityStates_Panel_Open')
    LogLayout('open')
    m_iLayoutFrames = DEBUG_LAYOUT and LAYOUT_SETTLE_FRAMES or 0
end

local function OnUpdate()
    if m_iLayoutFrames > 0 then
        m_iLayoutFrames = m_iLayoutFrames - 1
        if m_iLayoutFrames == 0 and m_bOpen then
            LogLayout('settled')
        end
    end
end

local function OnRefitClicked(iModule)
    local pUnit = BoundUnit()
    if pUnit == nil or m_bPending or iModule == CurrentModule(pUnit) or RefitBlock(pUnit) ~= nil then
        return
    end
    m_bPending = true
    RequestScript('TsoDCE_GorgonSwitch', { UnitID = pUnit:GetID(), Module = iModule })
    RefreshWindow()
end

local function OnEngineerClicked(sKind)
    local pUnit = BoundUnit()
    if pUnit == nil or m_bPending then
        return
    end
    m_bPending = true
    RequestScript('TsoDCE_GorgonEngineer', { UnitID = pUnit:GetID(), X = pUnit:GetX(), Y = pUnit:GetY(), Kind = sKind })
    RefreshWindow()
end

-- ---------------------------------------------------------------- open borders

local function SendBorders(iOther, bOpen, iTurn)
    m_tBordersSent[iOther] = tostring(bOpen) .. ':' .. iTurn
    RequestScript('TsoDCE_GorgonBorders', { OtherID = iOther, Open = bOpen and 1 or 0 })
end

-- Only the UI can read open borders. A request counts only in the local player's turn; a change outside it is caught at the next turn start.
local function ReportBorders()
    local iLocal, pPlayer = LocalPlayer()
    if pPlayer == nil or not IsCecil(iLocal) or not pPlayer:IsTurnActive() then
        return
    end
    local iTurn = Game.GetCurrentGameTurn()
    local pDiplomacy = pPlayer:GetDiplomacy()
    for _, iOther in ipairs(PlayerManager.GetAliveIDs()) do
        local pOther = Players[iOther]
        if iOther ~= iLocal and pOther ~= nil and (pOther:IsMajor() or pOther:IsMinor()) and pDiplomacy:HasMet(iOther) then
            local bOpen = pDiplomacy:HasOpenBordersFrom(iOther) == true
            -- Gameplay keeps the turn of the last open report; it is stale when closed, or when older than this turn.
            local iHeld = Num(pPlayer:GetProperty(PROP .. 'OB_' .. iOther))
            local bNeeded = (bOpen and iHeld ~= iTurn) or (not bOpen and iHeld ~= 0)
            if bNeeded and m_tBordersSent[iOther] ~= tostring(bOpen) .. ':' .. iTurn then
                SendBorders(iOther, bOpen, iTurn)
            end
        end
    end
end

-- ---------------------------------------------------------------- events

local function OnRefreshTrigger()
    m_bPending = false
    RefreshButton()
    RefreshWindow()
end

-- The event comes for deselected units too; the head selected unit is read afresh each time.
local function OnSelectionChanged(iPlayer)
    if iPlayer == Game.GetLocalPlayer() then
        RefreshButton(true)
    end
end

local function OnUnitChanged(iPlayer)
    if iPlayer == Game.GetLocalPlayer() then
        OnRefreshTrigger()
    end
end

local function OnTurnBegin()
    ReportBorders()
    OnRefreshTrigger()
end

local function OnLocalPlayerChanged()
    CloseWindow()
    m_tBordersSent = {}
    OnRefreshTrigger()
    ReportBorders()
end

local function OnCloseAllExcept(sScreenToKeep)
    if sScreenToKeep ~= SCREEN_NAME then
        CloseWindow()
    end
end

local function OnInput(pInput)
    if m_bOpen and pInput:GetMessageType() == KeyEvents.KeyUp and pInput:GetKey() == Keys.VK_ESCAPE then
        CloseWindow()
        return true
    end
    return false
end

-- An added in-game context starts hidden, and a hidden context gets no input (Escape).
local function OnViewReady()
    ContextPtr:SetHide(false)
    local pStack = ContextPtr:LookUpControl(ACTIONS_STACK_PATH)
    if pStack == nil then
        Log('unit panel action row not found, the refit button is skipped')
        return
    end
    Controls.TsoDCE_GorgonGrid:ChangeParent(pStack)
    m_bButtonMoved = true
    RefreshButton()
end

local function Initialize()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            m_CecilCivs[tRow.CivilizationType] = true
        end
    end
    local tUnit = GameInfo.Units[GORGON_UNIT]
    if tUnit == nil then
        Log('unit type not found, nothing to show')
        return
    end
    m_iGorgonType = tUnit.Index

    ContextPtr:SetInputHandler(OnInput, true)
    if DEBUG_LAYOUT then
        ContextPtr:SetUpdate(OnUpdate)
    end
    Controls.TsoDCE_GorgonButton:RegisterCallback(Mouse.eLClick, OpenWindow)
    Controls.CloseButton:RegisterCallback(Mouse.eLClick, CloseWindow)
    for iModule = 1, #MODULES do
        Controls['Card' .. iModule .. 'Switch']:RegisterCallback(Mouse.eLClick, function() OnRefitClicked(iModule) end)
    end
    for _, tKind in ipairs(ENGINEERING) do
        Controls[tKind.Control]:RegisterCallback(Mouse.eLClick, function() OnEngineerClicked(tKind.Kind) end)
    end

    Events.LoadGameViewStateDone.Add(OnViewReady)
    Events.LoadScreenClose.Add(ReportBorders)
    Events.UnitSelectionChanged.Add(OnSelectionChanged)
    Events.UnitMoveComplete.Add(OnUnitChanged)
    Events.UnitMovementPointsChanged.Add(OnUnitChanged)
    Events.UnitRemovedFromMap.Add(OnUnitChanged)
    Events.GameCoreEventPublishComplete.Add(OnRefreshTrigger)
    Events.LocalPlayerTurnBegin.Add(OnTurnBegin)
    Events.LocalPlayerTurnEnd.Add(CloseWindow)
    Events.LocalPlayerChanged.Add(OnLocalPlayerChanged)
    for _, sEvent in ipairs(DIPLOMACY_EVENTS) do
        Events[sEvent].Add(ReportBorders)
    end
    for _, sEvent in ipairs(CLOSE_EVENTS) do
        LuaEvents[sEvent].Add(CloseWindow)
    end
    LuaEvents.PartialScreenHooks_CloseAllExcept.Add(OnCloseAllExcept)
    Log('ready')
end

Initialize()
