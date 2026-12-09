-- Stub tests for UI/TsoDSE_Ledger.lua (the Reports list entry and the ledger window). Run from the mod root: luajit tests/ledger_ui_tests.lua
-- The stubs cover the calls the script makes; they do not show where the list puts the button, how the window looks,
-- or whether the engine delivers Escape and the partial screen events to this context.

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local W

local function MakeInfoTable(rows)
    return setmetatable({}, { __call = function()
        local i = 0
        return function() i = i + 1; return rows[i] end
    end })
end

local function NewControl(name)
    local c = { name = name, hidden = false, callbacks = {}, children = {}, moves = 0, sizeY = 0, text = nil }
    function c:GetID() return self.name end
    function c:SetHide(b) self.hidden = b; if W then table.insert(W.order, self.name .. (b and ':hide' or ':show')) end end
    function c:IsHidden() return self.hidden end
    function c:SetText(s) self.text = s end
    function c:RegisterCallback(ev, f) self.callbacks[ev] = f end
    function c:ChangeParent(p) self.parent = p; self.moves = self.moves + 1; table.insert(p.children, self) end
    function c:GetParent() return self.parent end
    function c:CalculateSize() self.calcs = (self.calcs or 0) + 1 end
    function c:GetSizeY() return self.sizeY end
    function c:SetSizeY(y) self.sizeY = y end
    return c
end

local function Setup(opts)
    opts = opts or {}
    W = { handlers = {}, lookup = {}, order = {}, log = {}, raised = {}, sounds = {}, props = {}, localPlayer = 0, input = nil, ctxHidden = true }
    Controls = setmetatable({}, { __index = function(t, k) local c = NewControl(k); rawset(t, k, c); return c end })
    Controls.LedgerButton.hidden = true
    Controls.Window.hidden = true
    ContextPtr = {
        LookUpControl = function(_, path) return W.lookup[path] end,
        SetHide = function(_, b) W.ctxHidden = b end,
        SetInputHandler = function(_, f) W.input = f end,
    }
    local function EventTable(store)
        return setmetatable({}, { __index = function(t, k)
            local e = setmetatable({ Add = function(f) store[k] = store[k] or {}; table.insert(store[k], f) end },
                { __call = function(_, ...)
                    table.insert(W.raised, { k, ... })
                    for _, f in ipairs(store[k] or {}) do f(...) end
                end })
            rawset(t, k, e); return e
        end })
    end
    W.luaHandlers = {}
    Events = EventTable(W.handlers)
    LuaEvents = EventTable(W.luaHandlers)
    Mouse = { eLClick = 'click' }
    KeyEvents = { KeyUp = 'up', KeyDown = 'down' }
    Keys = { VK_ESCAPE = 27, A = 65 }
    UI = { PlaySound = function(name) table.insert(W.sounds, name) end }
    Locale = { Lookup = function(tag, ...) local a = { ... }; return tag .. (#a > 0 and ('(' .. table.concat(a, ',') .. ')') or '') end }
    print = function(s) table.insert(W.log, s) end
    PlayerConfigurations = {
        [0] = { GetCivilizationTypeName = function() return 'CIVILIZATION_TSOD_SILVER_EMPIRE' end },
        [1] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end },
    }
    GameInfo = { CivilizationTraits = MakeInfoTable({
        { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' },
        { CivilizationType = 'CIVILIZATION_ROME', TraitType = 'TRAIT_CIVILIZATION_TRAJANS_COLUMN' },
    }) }
    Game = { GetLocalPlayer = function() return W.localPlayer end }
    local function Player()
        return { GetProperty = function(_, key) return W.props[key] end }
    end
    Players = { [0] = Player(), [1] = Player() }

    -- the official list: context, empire stack, main stack, background; plus the container for partial screens
    W.list = NewControl('ReportsList'); W.list.hidden = true
    W.empire = NewControl('EmpireReportsStack'); W.empire.sizeY = 100
    W.main = NewControl('MainStack'); W.main.sizeY = 300
    W.back = NewControl('Background')
    W.screens = NewControl('PartialScreens')
    if opts.withList ~= false then
        W.lookup['/InGame/ReportsList'] = W.list
        W.lookup['/InGame/ReportsList/EmpireReportsStack'] = W.empire
        W.lookup['/InGame/ReportsList/MainStack'] = W.main
        W.lookup['/InGame/ReportsList/Background'] = W.back
    end
    W.lookup['/InGame/PartialScreens'] = W.screens
end

local function LoadScript()
    local f = assert(loadfile('src/UI/TsoDSE_Ledger.lua'))
    f()
end

local function Fire(name, ...) for _, h in ipairs(W.handlers[name] or {}) do h(...) end end
local function FireLua(name, ...) for _, h in ipairs(W.luaHandlers[name] or {}) do h(...) end end
local function Click(control) control.callbacks.click() end
local function Index(tag) for i, v in ipairs(W.order) do if v == tag then return i end end end
local function LogHas(text) for _, l in ipairs(W.log) do if string.find(l, text, 1, true) then return true end end return false end
local function Raised(name, arg)
    for _, r in ipairs(W.raised) do if r[1] == name and (arg == nil or r[2] == arg) then return true end end
    return false
end
local function Escape(kind) return W.input({ GetMessageType = function() return kind or 'up' end, GetKey = function() return 27 end }) end

local VALUE = { TOURISM = 'LOC_TSOD_SILVER_LEDGER_VALUE_TOURISM', PERCENT = 'LOC_TSOD_SILVER_LEDGER_VALUE_PERCENT', FAVOR = 'LOC_TSOD_SILVER_LEDGER_VALUE_FAVOR' }

local function TestButtonVisibility()
    Setup()
    LoadScript()
    check(Controls.LedgerButton.text == 'LOC_TSOD_SILVER_LEDGER_BUTTON', 'the button carries the ledger label')
    check(Controls.LedgerButton.hidden == true and Controls.LedgerButton.moves == 0, 'before the load screen closes the button is hidden and not moved')
    check(W.input ~= nil, 'the context takes input')

    Fire('LoadScreenClose')
    check(W.ctxHidden == false, 'the context is shown once the load screen closes')
    check(Controls.LedgerButton.parent == W.empire and Controls.LedgerButton.hidden == false, 'a Silver local player sees the button in the empire stack')

    W.localPlayer = 1
    Fire('LocalPlayerChanged')
    check(Controls.LedgerButton.hidden == true and Controls.LedgerButton.parent == W.empire, 'a non-Silver local player: hidden, still in the stack')

    W.localPlayer = 0
    Fire('LocalPlayerChanged')
    check(Controls.LedgerButton.hidden == false, 'back to the Silver player: shown again')

    W.localPlayer = -1
    Fire('LocalPlayerChanged')
    check(Controls.LedgerButton.hidden == true, 'no local player: hidden')

    Setup()
    W.localPlayer = 1
    LoadScript()
    Fire('LoadScreenClose')
    check(Controls.LedgerButton.hidden == true and Controls.LedgerButton.parent == W.empire, 'a game started as another civilization never shows it')
end

local function TestListMissing()
    Setup({ withList = false })
    LoadScript()
    local ok, err = pcall(Fire, 'LoadScreenClose')
    check(ok, 'a missing list does not raise an error: ' .. tostring(err))
    check(Controls.LedgerButton.hidden == true and Controls.LedgerButton.moves == 0, 'nothing moves and the button stays hidden')
    check(LogHas('not found'), 'one log line says the stack was not found')
    local logged = #W.log

    -- the list appears later (a second look-up path is tried too)
    W.lookup['/InGame/PartialScreens/ReportsList/EmpireReportsStack'] = W.empire
    Fire('LocalPlayerTurnBegin')
    check(Controls.LedgerButton.parent == W.empire and Controls.LedgerButton.hidden == false, 'the next turn start retries and moves it')
    check(#W.log > logged and LogHas('moved'), 'the move is logged')

    Setup({ withList = false })
    LoadScript()
    Fire('LoadScreenClose')
    W.lookup['/InGame/ReportsList/EmpireReportsStack'] = W.empire
    FireLua('PartialScreenHooks_OpenReportsList')
    check(Controls.LedgerButton.parent == W.empire and Controls.LedgerButton.hidden == false, 'opening the list retries too')
end

local function TestMoveIsIdempotent()
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    Fire('LoadScreenClose')
    Fire('LocalPlayerTurnBegin')
    FireLua('PartialScreenHooks_OpenReportsList')
    W.localPlayer = 1; Fire('LocalPlayerChanged'); W.localPlayer = 0; Fire('LocalPlayerChanged')
    check(Controls.LedgerButton.moves == 1 and #W.empire.children == 1, 'repeated calls move the button once')

    -- another script rebuilt the stack and the button is no longer in it: it goes back
    Controls.LedgerButton.parent = nil
    Fire('LocalPlayerTurnBegin')
    check(Controls.LedgerButton.moves == 2 and Controls.LedgerButton.parent == W.empire, 'a button the list lost is moved in again')
end

local function TestListLayout()
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    check(W.back.sizeY == 0, 'a closed list is left to lay itself out')
    W.list.hidden = false
    W.localPlayer = 1; Fire('LocalPlayerChanged')
    check(W.back.sizeY == 300 + 54 and (W.empire.calcs or 0) >= 1, 'an open list is resized when the button appears or goes')
end

local function TestWindowZeros()
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    Click(Controls.LedgerButton)
    check(Controls.GroveTotalValue.text == VALUE.TOURISM .. '(0)', 'grove tourism reads 0 when the property was never set')
    check(Controls.TowerCountValue.text == '0' and Controls.TowerObservedValue.text == '0', 'tower count and observed read 0')
    check(Controls.TowerYieldValue.text == VALUE.PERCENT .. '(0)', 'tower yield reads 0')
    check(Controls.FavorFriendsValue.text == '0' and Controls.FavorAlliesValue.text == '0' and Controls.FavorObservedValue.text == '0', 'support parts read 0')
    check(Controls.FavorTotalValue.text == VALUE.FAVOR .. '(0)', 'support total reads 0')
end

local function TestWindowValues()
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    W.props = {
        TSOD_SILVER_LEDGER_GROVE_TOTAL = 28, TSOD_SILVER_LEDGER_TOWER_COUNT = 3, TSOD_SILVER_LEDGER_TOWER_YIELD = 16,
        TSOD_SILVER_LEDGER_FAVOR_F = 4, TSOD_SILVER_LEDGER_FAVOR_A = 1, TSOD_SILVER_LEDGER_FAVOR_B = 2, TSOD_SILVER_LEDGER_FAVOR_TOTAL = 8,
    }
    Click(Controls.LedgerButton)
    check(Controls.GroveTotalValue.text == VALUE.TOURISM .. '(28)', 'grove tourism shows the property')
    check(Controls.TowerCountValue.text == '3', 'intact towers show the property')
    check(Controls.TowerObservedValue.text == '2' and Controls.FavorObservedValue.text == '2', 'the observed count shows in both sections')
    check(Controls.TowerYieldValue.text == VALUE.PERCENT .. '(16)', 'tower yield shows the property')
    check(Controls.FavorFriendsValue.text == '4' and Controls.FavorAlliesValue.text == '1', 'friends and allies show their properties')
    check(Controls.FavorTotalValue.text == VALUE.FAVOR .. '(8)', 'support total shows the property')

    -- a new turn while the window is open refreshes it
    W.props.TSOD_SILVER_LEDGER_FAVOR_TOTAL = 11
    W.props.TSOD_SILVER_LEDGER_GROVE_TOTAL = 32
    Fire('LocalPlayerTurnBegin')
    check(Controls.FavorTotalValue.text == VALUE.FAVOR .. '(11)' and Controls.GroveTotalValue.text == VALUE.TOURISM .. '(32)', 'a turn start refreshes the open window')

    -- reopening reads the current values; a closed window is not touched by a turn start
    Escape()
    W.props.TSOD_SILVER_LEDGER_FAVOR_TOTAL = 12
    Fire('LocalPlayerTurnBegin')
    check(Controls.FavorTotalValue.text == VALUE.FAVOR .. '(11)', 'a closed window is not refreshed')
    Click(Controls.LedgerButton)
    check(Controls.FavorTotalValue.text == VALUE.FAVOR .. '(12)', 'opening again reads the current value')
end

local function TestClickClosesListFirst()
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    W.list.hidden = false
    W.order = {}
    Click(Controls.LedgerButton)
    local iList, iWindow = Index('ReportsList:hide'), Index('Window:show')
    check(iList ~= nil and iWindow ~= nil and iList < iWindow, 'the list is closed before the window opens')
    check(W.list.hidden == true and Controls.Window.hidden == false, 'list closed, window open')
    check(not Raised('PartialScreenHooks_CloseAllExcept'), 'no other partial screen open: the close-all event is not raised')
    check(Controls.Window.parent == W.screens and Controls.Window.moves == 1, 'the window is moved under PartialScreens')
    Escape()
    Click(Controls.LedgerButton)
    check(Controls.Window.moves == 1, 'the window moves only once')

    -- another partial screen is open: it is asked to close, by the official event
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    local cityStates = NewControl('CityStates'); cityStates.hidden = false
    W.lookup['/InGame/CityStates'] = cityStates
    Click(Controls.LedgerButton)
    check(Raised('PartialScreenHooks_CloseAllExcept', 'TsoDSE_Ledger'), 'an open partial screen is closed through PartialScreenHooks_CloseAllExcept')
    check(Controls.Window.hidden == false, 'the close-all event does not close the ledger itself')

    -- EraProgressPanel lives under AdditionalUserInterfaces
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    local era = NewControl('EraProgressPanel'); era.hidden = false
    W.lookup['/InGame/AdditionalUserInterfaces/EraProgressPanel'] = era
    Click(Controls.LedgerButton)
    check(Raised('PartialScreenHooks_CloseAllExcept', 'TsoDSE_Ledger'), 'the era panel counts as an open partial screen')
end

local function TestClosing()
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    check(Escape() == false, 'Escape with the window closed is left to the game')
    Click(Controls.LedgerButton)
    check(W.input({ GetMessageType = function() return 'up' end, GetKey = function() return 65 end }) == false and Controls.Window.hidden == false, 'other keys do nothing')
    check(Escape('down') == false and Controls.Window.hidden == false, 'key down is left alone')
    check(Escape() == true and Controls.Window.hidden == true, 'Escape key up closes the window and takes the key')
    check(W.sounds[#W.sounds] == 'CityStates_Panel_Close', 'closing plays the panel close sound')

    Click(Controls.LedgerButton)
    Click(Controls.CloseButton)
    check(Controls.Window.hidden == true, 'the close button closes the window')

    Click(Controls.LedgerButton)
    FireLua('PartialScreenHooks_CloseAllExcept', 'TsoDSE_Ledger')
    check(Controls.Window.hidden == false, 'close-all naming the ledger keeps it open')
    FireLua('PartialScreenHooks_CloseAllExcept', 'CityStates')
    check(Controls.Window.hidden == true, 'close-all for another screen closes it')

    for _, name in ipairs({ 'PartialScreenHooks_OpenWorldRankings', 'PartialScreenHooks_OpenWorldRankingsCulture', 'PartialScreenHooks_OpenCityStates',
        'PartialScreenHooks_OpenTradeOverview', 'PartialScreenHooks_OpenEspionage', 'PartialScreenHooks_OpenEraProgressPanel', 'PartialScreenHooks_OpenReportsList' }) do
        Click(Controls.LedgerButton)
        FireLua(name)
        check(Controls.Window.hidden == true, name .. ' closes the window')
    end

    Click(Controls.LedgerButton)
    W.localPlayer = 1
    Fire('LocalPlayerChanged')
    check(Controls.Window.hidden == true, 'a change of local player closes the window')
end

local function TestNoPartialScreensContainer()
    Setup()
    LoadScript()
    Fire('LoadScreenClose')
    W.lookup['/InGame/PartialScreens'] = nil
    local ok, err = pcall(Click, Controls.LedgerButton)
    check(ok and Controls.Window.hidden == false and Controls.Window.parent == nil, 'without the container the window still opens in its own context: ' .. tostring(err))
    check(LogHas('PartialScreens container not found'), 'and the log says so')
end

for i, fTest in ipairs({ TestButtonVisibility, TestListMissing, TestMoveIsIdempotent, TestListLayout, TestWindowZeros, TestWindowValues,
    TestClickClosesListFirst, TestClosing, TestNoPartialScreensContainer }) do
    local ok, err = pcall(fTest)
    if not ok then failures = failures + 1; io.write('ERROR in test ' .. i .. ': ' .. tostring(err) .. '\n') end
end
io.write(string.format('ledger ui: %d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
