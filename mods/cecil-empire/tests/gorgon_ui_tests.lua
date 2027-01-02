-- Pure-Lua tests for src/UI/TsoDCE_GorgonModal.lua (unit panel button, module window, open-borders report) against an
-- asynchronous engine model: requests only queue up (and are dropped outside the local turn), Flush plays Gameplay's part.
-- Run from the mod directory: luajit tests/gorgon_ui_tests.lua [script]
-- The stubs do not show where the button lands in the unit panel, how the window looks, whether the engine raises these
-- events in this order, or what the real TsoDCE_Gorgon.lua writes: only the in-game Lua.log and screenshots show that.

local ROOT = (arg and arg[0] and arg[0]:match('^(.*)[/\\]tests[/\\]')) or '.'
local SCRIPT = (arg and arg[1]) or (ROOT .. '/src/UI/TsoDCE_GorgonModal.lua')
local failures, passes = 0, 0
local say = print

local function check(bCond, sName)
    if bCond then
        passes = passes + 1
    else
        failures = failures + 1
        say('FAIL: ' .. sName)
    end
end

local P = 'TSOD_CE_GORGON_'
local GORGON, OTHER_UNIT = 'UNIT_TSOD_GORGON_PLATFORM', 'UNIT_WARRIOR'
local ABILITIES = { 'ABILITY_TSOD_CE_GORGON_MOD_COMBAT', 'ABILITY_TSOD_CE_GORGON_MOD_SUPPORT', 'ABILITY_TSOD_CE_GORGON_MOD_FARM' }
local STACK_PATH, OUTER_PATH, BASE_PATH = '/InGame/UnitPanel/StandardActionsStack', '/InGame/UnitPanel/ActionsStack', '/InGame/UnitPanel/UnitPanelBaseContainer'
local SCREENS_PATH = '/InGame/PartialScreens'

local World

local function InfoTable(aRows, sKey)
    local t = {}
    for i, row in ipairs(aRows) do
        row.Index = i - 1
        if sKey then t[row[sKey]] = row end
        t[row.Index] = row
    end
    return setmetatable(t, { __call = function()
        local i = 0
        return function()
            i = i + 1
            return aRows[i]
        end
    end })
end

local function NewControl(sName)
    local c = { name = sName, hidden = false, disabled = false, text = '', tip = nil, callbacks = {}, children = {}, moves = 0, sizeX = 0, calcs = 0, sized = 0 }
    function c:GetID() return self.name end
    function c:SetHide(b) self.hidden = b end
    function c:IsHidden() return self.hidden end
    function c:SetText(s) self.text = s end
    function c:SetDisabled(b) self.disabled = b end
    function c:SetToolTipString(s) self.tip = s end
    function c:RegisterCallback(sEvent, f) self.callbacks[sEvent] = f end
    function c:ChangeParent(pParent) self.parent = pParent; self.moves = self.moves + 1; table.insert(pParent.children, self) end
    function c:CalculateSize() self.calcs = self.calcs + 1 end
    function c:GetSizeX() return self.sizeX end
    function c:SetSizeX(x) self.sizeX = x end
    function c:GetSizeY() return self.sizeY or 0 end
    function c:SetSizeVal(x, y) self.sizeX, self.sizeY = x, y; self.sized = self.sized + 1 end
    function c:GetOffsetX() return 0 end
    function c:GetOffsetY() return 0 end
    function c:GetParent() return self.parent end
    return c
end

local function EventSet(tHandlers)
    return setmetatable({}, { __index = function(t, k)
        local e = setmetatable({ Add = function(f)
            tHandlers[k] = tHandlers[k] or {}
            table.insert(tHandlers[k], f)
        end }, { __call = function(_, ...)
            table.insert(World.raised, k)
            for _, f in ipairs(tHandlers[k] or {}) do f(...) end
        end })
        rawset(t, k, e)
        return e
    end })
end

local function Fire(sName, ...)
    for _, f in ipairs(World.handlers[sName] or {}) do f(...) end
end
local function FireLua(sName, ...)
    for _, f in ipairs(World.luaHandlers[sName] or {}) do f(...) end
end

local function NewUnit(iOwner, iID, sType, iX, iY)
    local u = { owner = iOwner, id = iID, type = sType, x = iX, y = iY, moves = 3, props = {} }
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner end
    function u:GetType() return GameInfo.Units[self.type].Index end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
    function u:GetMovesRemaining() return self.moves end
    function u:GetProperty(k) return self.props[k] end
    World.units[iID] = u
    return u
end

local function NewPlayer(iID, tOpts)
    local p = { id = iID, props = {}, met = {}, borders = {}, major = tOpts.major ~= false, minor = tOpts.minor == true }
    function p:IsTurnActive() return self.id == 0 and World.turnActive end
    function p:GetProperty(k) return self.props[k] end
    function p:IsMajor() return self.major end
    function p:IsMinor() return self.minor end
    function p:GetDiplomacy()
        local pl = self
        return {
            HasMet = function(_, i) return pl.met[i] == true end,
            HasOpenBordersFrom = function(_, i) return pl.borders[i] == true end,
        }
    end
    return p
end

local function Setup(tOpts)
    tOpts = tOpts or {}
    World = { handlers = {}, luaHandlers = {}, raised = {}, sent = {}, pending = {}, printed = {}, sounds = {}, lookup = {}, units = {},
        turn = 10, turnActive = true, selected = nil, owners = {}, ctxHidden = true, input = nil, localPlayer = 0, errors = {} }
    Controls = setmetatable({}, { __index = function(t, k) local c = NewControl(k); rawset(t, k, c); return c end })
    for _, sName in ipairs({ 'TsoDCE_GorgonGrid', 'Window', 'Dim' }) do Controls[sName].hidden = true end
    Controls.DawnBar.hidden = true
    ContextPtr = {
        LookUpControl = function(_, sPath) return World.lookup[sPath] end,
        SetHide = function(_, b) World.ctxHidden = b end,
        SetInputHandler = function(_, f) World.input = f end,
        SetUpdate = function(_, f) World.update = f end,
    }
    UIManager = { GetScreenSizeVal = function() return World.screenW or 1440, World.screenH or 900 end }
    Events = EventSet(World.handlers)
    LuaEvents = EventSet(World.luaHandlers)
    Mouse = { eLClick = 'click' }
    KeyEvents = { KeyUp = 'up', KeyDown = 'down' }
    Keys = { VK_ESCAPE = 27, A = 65 }
    PlayerOperations = { EXECUTE_SCRIPT = 'script' }
    print = function(s) table.insert(World.printed, s) end
    Locale = { Lookup = function(sTag, ...)
        local a = { ... }
        return sTag .. (#a > 0 and ('(' .. table.concat(a, ',') .. ')') or '')
    end }

    local aUnits = { { UnitType = OTHER_UNIT } }
    if not tOpts.noGorgonType then table.insert(aUnits, { UnitType = GORGON }) end
    local aAbilities = {}
    for i, sAbility in ipairs(ABILITIES) do
        table.insert(aAbilities, { UnitAbilityType = sAbility, Name = 'LOC_' .. sAbility .. '_NAME', Description = 'LOC_' .. sAbility .. '_DESC' })
    end
    GameInfo = {
        CivilizationTraits = InfoTable({
            { CivilizationType = 'CIVILIZATION_TSOD_CECIL_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_CECIL_EMPIRE' },
            { CivilizationType = 'CIVILIZATION_ROME', TraitType = 'TRAIT_CIVILIZATION_TRAJANS_COLUMN' },
        }),
        Units = InfoTable(aUnits, 'UnitType'),
        UnitAbilities = InfoTable(aAbilities, 'UnitAbilityType'),
        Routes = InfoTable({ { RouteType = 'ROUTE_RAILROAD', Name = 'LOC_ROUTE_RAILROAD_NAME' } }, 'RouteType'),
        Improvements = InfoTable({
            { ImprovementType = 'IMPROVEMENT_FORT', Name = 'LOC_IMPROVEMENT_FORT_NAME' },
            { ImprovementType = 'IMPROVEMENT_AIRSTRIP', Name = 'LOC_IMPROVEMENT_AIRSTRIP_NAME' },
        }, 'ImprovementType'),
        Resources = InfoTable({
            { ResourceType = 'RESOURCE_IRON', Name = 'LOC_RESOURCE_IRON_NAME' },
            { ResourceType = 'RESOURCE_NITER', Name = 'LOC_RESOURCE_NITER_NAME' },
            { ResourceType = 'RESOURCE_SILK', Name = 'LOC_RESOURCE_SILK_NAME' },
            { ResourceType = 'RESOURCE_WINE', Name = 'LOC_RESOURCE_WINE_NAME' },
        }, 'ResourceType'),
    }
    PlayerConfigurations = {
        [0] = { GetCivilizationTypeName = function() return tOpts.civ or 'CIVILIZATION_TSOD_CECIL_EMPIRE' end },
        [1] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end },
        [2] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end },
        [3] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end },
        [4] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end },
        [5] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end },
    }
    Players = {
        [0] = NewPlayer(0, {}), [1] = NewPlayer(1, {}), [2] = NewPlayer(2, {}),
        [3] = NewPlayer(3, { minor = true, major = false }), [4] = NewPlayer(4, { major = false }),
        [5] = NewPlayer(5, {}),
    }
    Players[0].met = { [1] = true, [2] = true, [3] = true, [4] = true }
    PlayerManager = { GetAliveIDs = function() return { 0, 1, 2, 3, 4, 5 } end }
    Game = { GetLocalPlayer = function() return World.localPlayer end, GetCurrentGameTurn = function() return World.turn end }
    UnitManager = { GetUnit = function(iOwner, iID)
        local u = World.units[iID]
        return u and u.owner == iOwner and not u.dead and u or nil
    end }
    Map = { GetPlot = function(iX, iY) return { GetOwner = function() return World.owners[iX .. ',' .. iY] or -1 end } end }
    UI = {
        GetHeadSelectedUnit = function() return World.selected end,
        PlaySound = function(sName) table.insert(World.sounds, sName) end,
        RequestPlayerOperation = function(_, sOp, tParameters)
            local r = { kind = sOp, p = tParameters }
            table.insert(World.sent, r)
            if World.turnActive then table.insert(World.pending, r) end
        end,
    }

    -- The unit panel row, its outer stack and the base container.
    World.stack, World.outer, World.base = NewControl('StandardActionsStack'), NewControl('ActionsStack'), NewControl('UnitPanelBaseContainer')
    World.outer.sizeX, World.base.sizeX = 300, 200
    World.screens = NewControl('PartialScreens')
    if not tOpts.noStack then
        World.lookup[STACK_PATH], World.lookup[OUTER_PATH], World.lookup[BASE_PATH] = World.stack, World.outer, World.base
    end
    if not tOpts.noScreens then World.lookup[SCREENS_PATH] = World.screens end
end

local function Load()
    assert(loadfile(SCRIPT))()
end

local function Ready()
    Fire('LoadGameViewStateDone')
end

local function Select(u)
    World.selected = u
    if u then Fire('UnitSelectionChanged', u.owner, u.id, u.x, u.y, 0, true) end
end

-- Gameplay's part, as far as this script can see it: apply what was requested in the local turn, then raise the publish event.
local function Flush()
    local aBatch = World.pending
    World.pending = {}
    for _, r in ipairs(aBatch) do
        local p = r.p
        if p.OnStart == 'TsoDCE_GorgonSwitch' then
            local u = World.units[p.UnitID]
            if u and u.moves > 0 and p.Module >= 1 and p.Module <= 3 then
                u.props[P .. 'MOD'], u.moves = p.Module, 0
                local sPlot = u.x .. ',' .. u.y
                if World.owners[sPlot] ~= u.owner then u.props[P .. 'COOLDOWN_UNTIL'] = World.turn + 3 end
            end
        elseif p.OnStart == 'TsoDCE_GorgonBorders' then
            Players[0].props[P .. 'OB_' .. p.OtherID] = p.Open == 1 and World.turn or 0
        elseif p.OnStart == 'TsoDCE_GorgonEngineer' then
            World.engineered = p
        end
    end
    Fire('GameCoreEventPublishComplete')
end

local function Sent(sOnStart)
    local a = {}
    for _, r in ipairs(World.sent) do
        if r.p.OnStart == sOnStart then table.insert(a, r.p) end
    end
    return a
end

local function Click(c) c.callbacks.click() end
local function Escape() return World.input({ GetMessageType = function() return 'up' end, GetKey = function() return 27 end }) end
local function Printed(sText)
    for _, s in ipairs(World.printed) do
        if string.find(s, sText, 1, true) then return true end
    end
    return false
end

local function CountPrinted(sText)
    local n = 0
    for _, s in ipairs(World.printed) do
        if string.find(s, sText, 1, true) then n = n + 1 end
    end
    return n
end

local function LoadWithGorgon(tOpts)
    Setup(tOpts)
    Load()
    Ready()
    local u = NewUnit(0, 100, GORGON, 31, 15)
    World.owners['31,15'] = 0
    Select(u)
    return u
end

-- Start-up ---------------------------------------------------------------------------
Setup()
Load()
check(Controls.TsoDCE_GorgonGrid.moves == 0 and Controls.TsoDCE_GorgonGrid.hidden, 'start: the button waits for the game view')
check(World.input ~= nil, 'start: the context takes input')
check(World.ctxHidden == true, 'start: the context is left alone until the game view is ready')
Ready()
check(World.ctxHidden == false, 'ready: the context is shown so that it gets Escape')
check(Controls.TsoDCE_GorgonGrid.parent == World.stack and Controls.TsoDCE_GorgonGrid.moves == 1, 'ready: the button moves into the unit panel row, once')
check(Controls.TsoDCE_GorgonGrid.hidden, 'ready: nothing selected, so no button')

Setup({ noStack = true })
Load()
Ready()
local uLost = NewUnit(0, 100, GORGON, 1, 1)
Select(uLost)
check(Controls.TsoDCE_GorgonGrid.moves == 0 and Controls.TsoDCE_GorgonGrid.hidden and Printed('action row not found'),
    'no unit panel row: the button is skipped and logged, nothing crashes')

Setup({ noGorgonType = true })
Load()
Ready()
check(next(World.handlers) == nil and Printed('unit type not found'), 'no Gorgon type: the script stays idle')

-- The button -------------------------------------------------------------------------
local uG = LoadWithGorgon()
check(Controls.TsoDCE_GorgonGrid.hidden == false, 'button: a selected Gorgon of the local player shows it')
check(Controls.TsoDCE_GorgonButton.tip == 'LOC_TSOD_CE_GORGON_REFIT_NAME[NEWLINE]LOC_TSOD_CE_GORGON_REFIT_DESCRIPTION', 'button: tooltip carries the name and the description')
check(World.stack.calcs >= 1 and World.outer.calcs >= 1, 'button: the row is laid out again')
check(World.base.sizeX == 318, 'button: the unit panel widens to the row plus its padding')
World.outer.sizeX = 100
local iBefore = World.stack.calcs
Select(uG)
check(World.base.sizeX == 318 and World.stack.calcs > iBefore, 'button: a narrower row never shrinks the panel, a selection lays out again')

local uWarrior = NewUnit(0, 101, OTHER_UNIT, 2, 2)
Select(uWarrior)
check(Controls.TsoDCE_GorgonGrid.hidden, 'button: another unit type hides it')
Select(uG)
check(Controls.TsoDCE_GorgonGrid.hidden == false, 'button: selecting the Gorgon again shows it')
local uEnemy = NewUnit(1, 102, GORGON, 5, 5)
World.selected = uEnemy
Fire('GameCoreEventPublishComplete')
check(Controls.TsoDCE_GorgonGrid.hidden, 'button: a Gorgon of another player hides it')
Select(uG)
World.selected = nil
Fire('UnitSelectionChanged', 0, 100, 31, 15, 0, false)
check(Controls.TsoDCE_GorgonGrid.hidden, 'button: a deselection with nothing selected hides it')
Select(uG)
Fire('UnitSelectionChanged', 1, 102, 5, 5, 0, true)
check(Controls.TsoDCE_GorgonGrid.hidden == false, 'button: another player\'s selection event is ignored')

-- Window: opening --------------------------------------------------------------------
Click(Controls.TsoDCE_GorgonButton)
check(Controls.Window.hidden == false, 'open: the button opens the window')
check(Controls.Window.parent == World.screens, 'open: the window moves under PartialScreens')
check(Controls.Dim.hidden == false and Controls.Dim.parent == World.screens, 'open: the dim layer shows and moves under PartialScreens too')
check(World.screens.children[#World.screens.children - 1] == Controls.Dim and World.screens.children[#World.screens.children] == Controls.Window,
    'open: the dim layer moves first, so it is drawn behind the window')
check(Controls.Dim.sizeX == 1440 and Controls.Dim.sizeY == 900, 'open: the dim layer gets the screen size as an explicit size')
check(#World.sent == 0, 'open: opening sends nothing')
check(Controls.Card1Name.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_NAME' and Controls.Card3Desc.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESC',
    'open: the cards carry the ability names and descriptions')
check(Controls.Card1Highlight.hidden == false and Controls.Card1Switch.text == 'LOC_TSOD_CE_GORGON_MODULE_CURRENT' and Controls.Card1Switch.disabled,
    'open: no module property means module 1 is current, and its button only says so')
check(Controls.Card1Switch.tip == 'LOC_TSOD_CE_GORGON_REASON_CURRENT' and Controls.Card1Reason.text == '', 'open: the current card explains itself in the tooltip, not as a reason')
check(Controls.Card2Highlight.hidden and Controls.Card2Switch.text == 'LOC_TSOD_CE_GORGON_MODULE_SELECT' and Controls.Card3Switch.text == 'LOC_TSOD_CE_GORGON_MODULE_SELECT',
    'open: the other cards offer a refit')
check(Controls.Card2Switch.disabled == false and Controls.Card2Reason.text == '', 'open: refitting is allowed with moves left in an own tile')
check(Controls.DawnBar.hidden, 'open: the Project 115 bar is hidden without the project')
check(Controls.RuleLabel.text == '', 'open: the rule line waits for the cooldown Gameplay reports')
check(Controls.Card1Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_NONE', 'open: no preview property shows the none word')
check(Controls.EngRailroad.text == 'LOC_ROUTE_RAILROAD_NAME' and Controls.EngFort.text == 'LOC_IMPROVEMENT_FORT_NAME' and Controls.EngAirstrip.text == 'LOC_IMPROVEMENT_AIRSTRIP_NAME',
    'open: the engineering buttons carry the official names')
check(Controls.EngRailroad.disabled and Controls.EngReason.text == 'LOC_TSOD_CE_GORGON_REASON_NOT_SUPPORT',
    'open: engineering is closed with the reason while module 1 is fitted')
check(World.sounds[#World.sounds] == 'CityStates_Panel_Open', 'open: the open sound plays')
Click(Controls.TsoDCE_GorgonButton)
check(Controls.Window.moves == 1 and Controls.Dim.moves == 1, 'open: the window and the dim layer are moved only the first time')

-- Layout dump (Lua.log) ----------------------------------------------------------------
check(Printed('layout first open, before the move Dim +0 id=Dim hidden=true'), 'layout: the first open dumps the dim layer before the move')
check(Printed('layout open screen 1440x900 open=true'), 'layout: the open dump names the screen size')
check(Printed('layout open Dim +0 id=Dim hidden=false size=1440x900 offset=0,0') and Printed('layout open Dim +1 id=PartialScreens'),
    'layout: the dump lists the dim layer and its parent')
check(Printed('layout open Window +0 id=Window hidden=false') and Printed('layout open Window +1 id=PartialScreens'), 'layout: the dump lists the window and its parent')
for _, sName in ipairs({ 'Frame', 'CardStack', 'Card1', 'Card2', 'Card3', 'RuleLabel' }) do
    check(Printed('layout open ' .. sName .. ' id=' .. sName .. ' hidden='), 'layout: the dump lists ' .. sName)
end
do
    local nSettled = CountPrinted('layout settled screen')
    World.update()
    World.update()
    check(CountPrinted('layout settled screen') == nSettled, 'layout: the settled dump waits for the third frame')
    World.update()
    check(CountPrinted('layout settled screen') == nSettled + 1, 'layout: the settled dump comes on the third frame')
    World.update()
    World.update()
    check(CountPrinted('layout settled screen') == nSettled + 1, 'layout: the settled dump comes once per open')
end

-- Window: closing --------------------------------------------------------------------
local function OpenAgain()
    Click(Controls.TsoDCE_GorgonButton)
    return Controls.Window.hidden == false
end
Click(Controls.CloseButton)
check(Controls.Window.hidden, 'close: the close button closes')
check(World.sounds[#World.sounds] == 'CityStates_Panel_Close', 'close: the close sound plays')
check(Controls.Dim.hidden, 'close: the dim layer closes with the window')
do
    local nSettled = CountPrinted('layout settled screen')
    OpenAgain()
    World.update()
    Click(Controls.CloseButton)
    World.update()
    World.update()
    World.update()
    check(CountPrinted('layout settled screen') == nSettled, 'layout: a window closed before the third frame logs no settled dump')
end
World.screenW, World.screenH = 1920, 1080
OpenAgain()
check(Controls.Dim.sizeX == 1920 and Controls.Dim.sizeY == 1080, 'open: the dim layer follows a changed screen size')
Click(Controls.CloseButton)
World.screenW, World.screenH = nil, nil
do
    local iSized = Controls.Dim.sized
    local fSize = UIManager.GetScreenSizeVal
    UIManager.GetScreenSizeVal = function() end
    OpenAgain()
    check(Controls.Dim.hidden == false and Controls.Dim.sized == iSized, 'open: without a screen size the dim layer keeps the size from the layout file')
    Click(Controls.CloseButton)
    UIManager.GetScreenSizeVal = fSize
end
do
    local fOffset, fSizeY, fParent = Controls.Dim.GetOffsetX, Controls.Dim.GetSizeY, Controls.Window.GetParent
    Controls.Dim.GetOffsetX = nil
    Controls.Dim.GetSizeY = function() error('no height') end
    Controls.Window.GetParent = function() error('no parent') end
    local nWindow, nFrame = CountPrinted('layout open Window +'), CountPrinted('layout open Frame')
    local bOk, bOpen = pcall(OpenAgain)
    check(bOk and bOpen, 'layout: an unreadable control does not stop the window opening')
    check(Printed('layout open Dim +0 id=Dim hidden=false size=1440x? offset=?,0'), 'layout: an unreadable value is dumped as a question mark')
    check(CountPrinted('layout open Window +') == nWindow + 1, 'layout: an unreadable parent ends the chain')
    check(CountPrinted('layout open Frame') == nFrame + 1, 'layout: the dump goes on after an unreadable control')
    Click(Controls.CloseButton)
    Controls.Dim.GetOffsetX, Controls.Dim.GetSizeY, Controls.Window.GetParent = fOffset, fSizeY, fParent
end
check(Escape() == false, 'close: Escape with the window shut is left to the game')
OpenAgain()
check(Escape() == true and Controls.Window.hidden, 'close: Escape closes and is consumed')
OpenAgain()
check(World.input({ GetMessageType = function() return 'down' end, GetKey = function() return 27 end }) == false and Controls.Window.hidden == false,
    'close: only the key-up of Escape counts')
check(World.input({ GetMessageType = function() return 'up' end, GetKey = function() return 65 end }) == false and Controls.Window.hidden == false,
    'close: other keys pass through')
Click(Controls.CloseButton)
for _, sEvent in ipairs({ 'DiplomacyActionView_HideIngameUI', 'EndGameMenu_Shown', 'FullscreenMap_Shown', 'NaturalWonderPopup_Shown',
    'ProjectBuiltPopup_Shown', 'WonderBuiltPopup_Shown', 'PartialScreenHooks_OpenReportsList', 'PartialScreenHooks_OpenCityStates' }) do
    OpenAgain()
    FireLua(sEvent)
    check(Controls.Window.hidden, 'close: ' .. sEvent .. ' closes the window')
end
OpenAgain()
FireLua('PartialScreenHooks_CloseAllExcept', 'TsoDCE_GorgonModal')
check(Controls.Window.hidden == false, 'close: CloseAllExcept naming this window keeps it')
FireLua('PartialScreenHooks_CloseAllExcept', 'Other')
check(Controls.Window.hidden, 'close: CloseAllExcept naming another screen closes it')
OpenAgain()
Fire('LocalPlayerTurnEnd')
check(Controls.Window.hidden, 'close: the end of the local turn closes it')
OpenAgain()
Fire('LocalPlayerChanged')
check(Controls.Window.hidden, 'close: a change of local player closes it')
OpenAgain()
uG.dead = true
Fire('UnitRemovedFromMap', 0, 100)
check(Controls.Window.hidden, 'close: the unit being gone closes it')
uG.dead = nil

-- Opening with another screen up asks the others to close ------------------------------
World.lookup['/InGame/ReportsList'] = NewControl('ReportsList')
World.lookup['/InGame/ReportsList'].hidden = false
local iRaised = #World.raised
OpenAgain()
local bAsked = false
for i = iRaised + 1, #World.raised do if World.raised[i] == 'PartialScreenHooks_CloseAllExcept' then bAsked = true end end
check(bAsked and Controls.Window.hidden == false, 'open: an open partial screen is asked to close, the window stays')
Click(Controls.CloseButton)
World.lookup['/InGame/ReportsList'] = nil

-- Opening needs a Gorgon selected -------------------------------------------------------
Select(uWarrior)
Click(Controls.TsoDCE_GorgonButton)
check(Controls.Window.hidden, 'open: with no Gorgon selected a click opens nothing')
Select(uG)

-- No PartialScreens container ------------------------------------------------------------
do
    local u = LoadWithGorgon({ noScreens = true })
    Click(Controls.TsoDCE_GorgonButton)
    check(Controls.Window.hidden == false and Controls.Window.moves == 0 and Printed('PartialScreens container not found'),
        'no PartialScreens: the window opens in its own context and logs it')
    check(Controls.Dim.hidden == false and Controls.Dim.moves == 0, 'no PartialScreens: the dim layer stays with the window')
    check(u ~= nil, 'no PartialScreens: setup')
end

-- Layout dump switched off ------------------------------------------------------------
do
    local f = assert(io.open(SCRIPT, 'rb'))
    local sSource = f:read('*a')
    f:close()
    local iAt, iTo = sSource:find('local DEBUG_LAYOUT = true', 1, true)
    check(iAt ~= nil, 'layout off: the switch is in the script')
    Setup()
    assert((loadstring or load)(sSource:sub(1, iAt - 1) .. 'local DEBUG_LAYOUT = false' .. sSource:sub(iTo + 1), '@' .. SCRIPT))()
    Ready()
    Select(NewUnit(0, 100, GORGON, 31, 15))
    World.owners['31,15'] = 0
    Click(Controls.TsoDCE_GorgonButton)
    check(Controls.Window.hidden == false and Controls.Dim.hidden == false, 'layout off: the window still opens')
    check(CountPrinted('layout') == 0 and World.update == nil, 'layout off: nothing is dumped and no update handler is registered')
end

-- Switching ---------------------------------------------------------------------------
uG = LoadWithGorgon()
Click(Controls.TsoDCE_GorgonButton)
Click(Controls.Card3Switch)
local aSwitch = Sent('TsoDCE_GorgonSwitch')
check(#aSwitch == 1 and aSwitch[1].UnitID == 100 and aSwitch[1].Module == 3, 'switch: a click sends the unit and the module')
check(Controls.Card2Switch.disabled and Controls.Card3Switch.disabled, 'switch: the buttons wait while the request is on its way')
Click(Controls.Card2Switch)
check(#Sent('TsoDCE_GorgonSwitch') == 1, 'switch: a second click before the answer sends nothing')
Flush()
check(uG.props[P .. 'MOD'] == 3 and Controls.Card3Highlight.hidden == false and Controls.Card3Switch.text == 'LOC_TSOD_CE_GORGON_MODULE_CURRENT' and Controls.Card1Highlight.hidden
    and Controls.Card1Switch.text == 'LOC_TSOD_CE_GORGON_MODULE_SELECT', 'switch: the window follows the new current module')
check(Controls.Card1Reason.text == 'LOC_TSOD_CE_GORGON_REASON_NO_MOVES' and Controls.Card1Switch.disabled,
    'switch: the moves are used up, so the reason shows')
check(Controls.Card3Reason.text == '', 'switch: the current card shows no reason')

-- Reasons ------------------------------------------------------------------------------
uG = LoadWithGorgon()
Click(Controls.TsoDCE_GorgonButton)
World.turnActive = false
Fire('GameCoreEventPublishComplete')
check(Controls.Card2Reason.text == 'LOC_TSOD_CE_GORGON_REASON_NOT_TURN' and Controls.Card2Switch.disabled, 'reason: outside the local turn')
World.turnActive = true
Fire('GameCoreEventPublishComplete')
check(Controls.Card2Switch.disabled == false, 'reason: back in the turn the switch opens again')
uG.moves = 0
Fire('UnitMovementPointsChanged', 0, 100, 0)
check(Controls.Card2Reason.text == 'LOC_TSOD_CE_GORGON_REASON_NO_MOVES' and Controls.Card2Switch.disabled, 'reason: no moves left')
uG.moves = 2
uG.props[P .. 'COOLDOWN_UNTIL'] = World.turn + 2
Fire('UnitMovementPointsChanged', 0, 100, 2)
check(Controls.Card2Switch.disabled == false, 'reason: a cooldown does not apply inside own territory')
World.owners['31,15'] = 1
Fire('UnitMoveComplete', 0, 100, 31, 15)
check(Controls.Card2Reason.text == 'LOC_TSOD_CE_GORGON_REASON_COOLDOWN(2)' and Controls.Card2Switch.disabled, 'reason: a cooldown outside own territory names the turns left')
World.owners['31,15'] = -1
Fire('UnitMoveComplete', 0, 100, 31, 15)
check(Controls.Card2Switch.disabled, 'reason: unowned land counts as outside')
World.turn = World.turn + 2
Fire('LocalPlayerTurnBegin')
check(Controls.Card2Switch.disabled == false, 'reason: the cooldown is over when the turn reaches the stored turn')
uG.props[P .. 'COOLDOWN_UNTIL'] = World.turn - 1
Fire('GameCoreEventPublishComplete')
check(Controls.Card2Switch.disabled == false, 'reason: a past cooldown is no reason')
uG.props[P .. 'MOD'] = 7
Fire('GameCoreEventPublishComplete')
check(Controls.Card1Highlight.hidden == false, 'reason: an unknown module value reads as module 1')
uG.props[P .. 'MOD'] = '2'
Fire('GameCoreEventPublishComplete')
check(Controls.Card2Highlight.hidden == false, 'reason: a module stored as text still reads')

-- A blocked click sends nothing --------------------------------------------------------
uG.moves = 0
Fire('GameCoreEventPublishComplete')
Controls.Card3Switch.callbacks.click()
check(#Sent('TsoDCE_GorgonSwitch') == 0, 'switch: a click on a blocked card sends nothing')
uG.moves = 3
Fire('GameCoreEventPublishComplete')
Controls.Card2Switch.callbacks.click()
check(#Sent('TsoDCE_GorgonSwitch') == 0, 'switch: a click on the current module sends nothing')

-- Preview ------------------------------------------------------------------------------
uG = LoadWithGorgon()
uG.props[P .. 'PREVIEW'] = 'X=31;Y=15;COOLDOWN=3;M1_UNITS=3;M2_UNITS=2;M2_CITIES=2;M2_FAVOR=4;M2_GOLD=16;ENG=1;ENG_MAX=2;'
    .. 'M3_BOOST=5;M3_PROXY=4;M3_RATE=75;M3_FOOD=6;M3_PRODUCTION=3;M3_GOLD=0;M3_FAITH=1;M3_STRAT=RESOURCE_IRON,RESOURCE_NITER;M3_LUX=RESOURCE_SILK;M3_LUXGOLD=6;ENG_KINDS=RAILROAD,FORT'
Click(Controls.TsoDCE_GorgonButton)
check(Controls.Card1Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_AURA_UNITS(3)', 'preview: module 1 shows the units in its aura')
check(Controls.Card2Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_HEAL_UNITS(2)[NEWLINE]LOC_TSOD_CE_GORGON_PREVIEW_FOREIGN_CITIES(2,4,16)[NEWLINE]LOC_TSOD_CE_GORGON_PREVIEW_CHARGES(1,2)',
    'preview: module 2 shows healing, station and charges')
local sFarm = Controls.Card3Preview.text
check(string.find(sFarm, 'PREVIEW_PLOTS_WORKED(5)', 1, true) and string.find(sFarm, 'PREVIEW_PLOTS_IDLE(4,75)', 1, true),
    'preview: module 3 shows the boosted and the proxy plots with the rate')
check(string.find(sFarm, 'PREVIEW_YIELD(+6 [ICON_Food] +3 [ICON_Production] +1 [ICON_Faith])', 1, true), 'preview: yields keep order, skip zeros, carry the icons')
check(string.find(sFarm, 'PREVIEW_STRATEGIC(LOC_RESOURCE_IRON_NAME, LOC_RESOURCE_NITER_NAME)', 1, true) and string.find(sFarm, 'PREVIEW_LUXURY(LOC_RESOURCE_SILK_NAME)', 1, true),
    'preview: resources show their names')
check(string.find(sFarm, 'PREVIEW_LUXURY_GOLD(6)', 1, true), 'preview: the gold for owned luxuries shows')
check(Controls.Card1Preview.text:find('FOREIGN_CITIES') == nil and sFarm:find('AURA_UNITS') == nil, 'preview: each card shows only its own lines')
check(Controls.RuleLabel.text == 'LOC_TSOD_CE_GORGON_MODAL_RULE(3)', 'preview: the rule line carries the cooldown Gameplay reports')

uG.props[P .. 'PREVIEW'] = 'X=30;Y=15;M1_UNITS=3'
Fire('GameCoreEventPublishComplete')
check(Controls.Card1Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_NONE' and Controls.RuleLabel.text == '', 'preview: one written for another tile is not shown')
uG.props[P .. 'PREVIEW'] = 'M1_UNITS=1'
Fire('GameCoreEventPublishComplete')
check(Controls.Card1Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_AURA_UNITS(1)', 'preview: without a tile stamp it is taken as current')
for _, sBad in ipairs({ '', 'garbage', ';;;', '=;=', 42 }) do
    uG.props[P .. 'PREVIEW'] = sBad
    Fire('GameCoreEventPublishComplete')
    check(Controls.Card1Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_NONE', 'preview: unreadable value ' .. tostring(sBad) .. ' shows the none word')
end
uG.props[P .. 'PREVIEW'] = 'M3_STRAT=RESOURCE_UNKNOWN;M3_LUX=;M3_LUXGOLD=0;M3_BOOST=0;M3_PROXY=0'
Fire('GameCoreEventPublishComplete')
check(Controls.Card3Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_PLOTS_WORKED(0)[NEWLINE]LOC_TSOD_CE_GORGON_PREVIEW_STRATEGIC(LOC_TSOD_CE_GORGON_PREVIEW_NONE)'
    .. '[NEWLINE]LOC_TSOD_CE_GORGON_PREVIEW_LUXURY(LOC_TSOD_CE_GORGON_PREVIEW_NONE)',
    'preview: an empty or unknown list reads as the none word, no rate means no idle line, zero luxury gold is left out')
uG.props[P .. 'PREVIEW'] = 'M3_FOOD=0;M3_GOLD=0'
Fire('GameCoreEventPublishComplete')
check(Controls.Card3Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_YIELD(LOC_TSOD_CE_GORGON_PREVIEW_NONE)', 'preview: reported yields that are all zero read as the none word')
uG.props[P .. 'PREVIEW'] = 'M2_CITIES=0'
Fire('GameCoreEventPublishComplete')
check(Controls.Card2Preview.text == 'LOC_TSOD_CE_GORGON_PREVIEW_NO_FOREIGN_CITY', 'preview: a station with no city says so')

-- Engineering --------------------------------------------------------------------------
uG = LoadWithGorgon()
uG.props[P .. 'MOD'] = 2
uG.props[P .. 'PREVIEW'] = 'X=31;Y=15;ENG=2;ENG_MAX=2;ENG_KINDS=RAILROAD,AIRSTRIP'
Click(Controls.TsoDCE_GorgonButton)
check(Controls.EngReason.text == '' and Controls.EngRailroad.disabled == false and Controls.EngAirstrip.disabled == false and Controls.EngFort.disabled,
    'engineering: with module 2, charges and a turn only the kinds Gameplay lists are open')
check(Controls.EngFort.tip == 'LOC_TSOD_CE_GORGON_REASON_BAD_PLOT' and Controls.EngRailroad.tip == 'LOC_TSOD_CE_GORGON_BUILD_NAME(LOC_ROUTE_RAILROAD_NAME,2)',
    'engineering: a closed kind says the tile cannot take it, an open one names what it builds and the charges left')
Click(Controls.EngAirstrip)
local aEng = Sent('TsoDCE_GorgonEngineer')
check(#aEng == 1 and aEng[1].UnitID == 100 and aEng[1].X == 31 and aEng[1].Y == 15 and aEng[1].Kind == 'AIRSTRIP', 'engineering: a click sends the unit, its tile and the kind')
check(Controls.EngRailroad.disabled, 'engineering: the buttons wait for the answer')
Controls.EngRailroad.callbacks.click()
check(#Sent('TsoDCE_GorgonEngineer') == 1, 'engineering: a second click before the answer sends nothing')
Flush()
check(Controls.EngRailroad.disabled == false, 'engineering: the buttons open again after the answer')
uG.props[P .. 'PREVIEW'] = 'X=31;Y=15;ENG=0;ENG_MAX=2;ENG_KINDS=RAILROAD'
Fire('GameCoreEventPublishComplete')
check(Controls.EngRailroad.disabled and Controls.EngReason.text == 'LOC_TSOD_CE_GORGON_REASON_NO_CHARGES', 'engineering: with no charges left every kind is closed and the reason shows')
uG.props[P .. 'PREVIEW'] = 'X=31;Y=15;ENG=1;ENG_MAX=2'
Fire('GameCoreEventPublishComplete')
check(Controls.EngRailroad.disabled and Controls.EngFort.disabled and Controls.EngAirstrip.disabled, 'engineering: no kind list means all closed')
uG.props[P .. 'PREVIEW'] = nil
Fire('GameCoreEventPublishComplete')
check(Controls.EngRailroad.disabled and Controls.EngFort.disabled and Controls.EngAirstrip.disabled, 'engineering: no preview means all closed')
uG.props[P .. 'PREVIEW'] = 'X=31;Y=15;ENG=1;ENG_MAX=2;ENG_KINDS=FORT'
World.turnActive = false
Fire('GameCoreEventPublishComplete')
check(Controls.EngFort.disabled and Controls.EngReason.text == 'LOC_TSOD_CE_GORGON_REASON_NOT_TURN', 'engineering: closed outside the local turn')
World.turnActive = true
Fire('GameCoreEventPublishComplete')
check(Controls.EngFort.disabled == false, 'engineering: open again in the turn')
uG.props[P .. 'MOD'] = 1
Fire('GameCoreEventPublishComplete')
check(Controls.EngFort.disabled and Controls.EngReason.text == 'LOC_TSOD_CE_GORGON_REASON_NOT_SUPPORT', 'engineering: closed with the reason once another module is fitted')
uG.props[P .. 'MOD'] = 3
Fire('GameCoreEventPublishComplete')
check(Controls.EngReason.text == 'LOC_TSOD_CE_GORGON_REASON_NOT_SUPPORT', 'engineering: module 3 gives the same reason')

-- Project 115 bar ----------------------------------------------------------------------
uG = LoadWithGorgon()
Click(Controls.TsoDCE_GorgonButton)
check(Controls.DawnBar.hidden, 'bar: hidden by default')
check(Controls.Card3Desc.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESC', 'dawn: module 3 card shows base description before Project 115')
Players[0].props[P .. 'ACTIVE_COUNT'] = 5
Fire('GameCoreEventPublishComplete')
check(Controls.DawnBar.hidden, 'bar: a fleet count alone does not show it')
check(Controls.Card3Desc.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESC', 'dawn: a fleet count alone does not switch module 3 description')
Players[0].props[P .. 'DAWN'] = 1
Fire('GameCoreEventPublishComplete')
check(Controls.DawnBar.hidden == false and Controls.DawnBarText.text == 'LOC_TSOD_CE_GORGON_DAWN_STATUS(5,12,25,2)', 'bar: shown with linked count, space race % and combat strength once DAWN is 1')
check(Controls.Card3Desc.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DAWN_DESCRIPTION', 'dawn: module 3 card switches to DAWN description once DAWN is 1')
check(Controls.Card1Desc.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_DESC' and Controls.Card2Desc.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_DESC',
    'dawn: module 1 and module 2 descriptions stay unchanged once DAWN is 1')
check(Controls.DawnFleetList.hidden, 'bar: fleet list hidden when empty')
Players[0].props[P .. 'ACTIVE_COUNT'] = 12
Players[0].props[P .. 'FLEET_LIST'] = 'M1(10,12) M3(14,18)'
Fire('GameCoreEventPublishComplete')
check(Controls.DawnBarText.text == 'LOC_TSOD_CE_GORGON_DAWN_STATUS(12,12,60,6)', 'bar: follows the count up to 12')
check(Controls.DawnFleetList.hidden == false and Controls.DawnFleetList.text == 'LOC_TSOD_CE_GORGON_DAWN_FLEET_LIST(M1(10,12) · M3(14,18))', 'bar: renders active fleet list')
Players[0].props[P .. 'ACTIVE_COUNT'] = 15
Fire('GameCoreEventPublishComplete')
check(Controls.DawnBarText.text == 'LOC_TSOD_CE_GORGON_DAWN_STATUS(12,12,60,6)', 'bar: clamps linked count to 12')
Players[0].props[P .. 'DAWN'] = 0
Fire('GameCoreEventPublishComplete')
check(Controls.DawnBar.hidden, 'bar: hidden again when DAWN is not 1')
check(Controls.Card3Desc.text == 'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESC', 'dawn: module 3 card reverts to base description when DAWN is not 1')

-- Open borders -------------------------------------------------------------------------
Setup()
Load()
Fire('LoadScreenClose')
check(#Sent('TsoDCE_GorgonBorders') == 0, 'borders: nobody open, nothing held, nothing sent')
Players[0].borders[1] = true
Fire('DiplomacyDealEnacted')
local aB = Sent('TsoDCE_GorgonBorders')
check(#aB == 1 and aB[1].OtherID == 1 and aB[1].Open == 1, 'borders: a deal that opens borders sends the player with Open 1')
Fire('DiplomacyDealEnacted')
check(#Sent('TsoDCE_GorgonBorders') == 1, 'borders: the same state in the same turn is sent once')
Flush()
Fire('DiplomacyRelationshipChanged', 0, 1)
check(#Sent('TsoDCE_GorgonBorders') == 1, 'borders: once Gameplay holds this turn, nothing more is sent')
World.turn = World.turn + 1
Fire('LocalPlayerTurnBegin')
aB = Sent('TsoDCE_GorgonBorders')
check(#aB == 2 and aB[2].OtherID == 1 and aB[2].Open == 1, 'borders: an open border is reported again each turn')
Flush()
Players[0].borders[1] = false
Fire('DiplomacyDeclareWar', 0, 1)
aB = Sent('TsoDCE_GorgonBorders')
check(#aB == 3 and aB[3].OtherID == 1 and aB[3].Open == 0, 'borders: a closed border Gameplay still holds is cleared with Open 0')
Flush()
Fire('DiplomacyMakePeace', 0, 1)
check(#Sent('TsoDCE_GorgonBorders') == 3, 'borders: a closed border Gameplay no longer holds sends nothing')
Players[0].borders[2], Players[0].borders[3], Players[0].borders[4], Players[0].borders[5] = true, true, true, true
World.turn = World.turn + 1
Fire('LocalPlayerTurnBegin')
local tTo = {}
for _, p in ipairs(Sent('TsoDCE_GorgonBorders')) do tTo[p.OtherID] = (tTo[p.OtherID] or 0) + 1 end
check(tTo[2] == 1 and tTo[3] == 1, 'borders: majors and city-states that were met are reported')
check(tTo[4] == nil, 'borders: a player that is neither major nor minor is skipped')
check(tTo[5] == nil, 'borders: a player not met yet is skipped')
Flush()
Players[0].borders[2] = false
World.turnActive = false
local iSentBefore = #World.sent
Fire('DiplomacyDeclareWar', 0, 2)
check(#World.sent == iSentBefore, 'borders: outside the local turn nothing is sent')
World.turnActive = true
World.turn = World.turn + 1
Fire('LocalPlayerTurnBegin')
local bCleared = false
for _, p in ipairs(Sent('TsoDCE_GorgonBorders')) do if p.OtherID == 2 and p.Open == 0 then bCleared = true end end
check(bCleared, 'borders: a change made outside the turn is caught at the next turn start')

Setup({ civ = 'CIVILIZATION_ROME' })
Load()
Players[0].borders[1] = true
Fire('LoadScreenClose')
Fire('LocalPlayerTurnBegin')
Fire('DiplomacyDealEnacted')
check(#World.sent == 0, 'borders: a player that is not Cecil sends nothing')

Setup()
Load()
Players[0].borders[1] = true
World.localPlayer = -1
Fire('LocalPlayerTurnBegin')
Fire('DiplomacyDealEnacted')
Fire('GameCoreEventPublishComplete')
Fire('LocalPlayerChanged')
check(#World.sent == 0 and #World.errors == 0, 'borders: no local player (observer) sends nothing and does not fail')

Setup()
Load()
Players[0].borders[1] = true
Fire('LocalPlayerTurnBegin')
Fire('LocalPlayerChanged')
check(#Sent('TsoDCE_GorgonBorders') == 2, 'borders: a change of local player forgets what was sent')

-- Hotseat: another local player ---------------------------------------------------------
uG = LoadWithGorgon()
Click(Controls.TsoDCE_GorgonButton)
World.localPlayer = 1
Fire('LocalPlayerChanged')
check(Controls.Window.hidden and Controls.TsoDCE_GorgonGrid.hidden, 'hotseat: the other player sees neither the window nor the button')

io.write(string.format('%d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
