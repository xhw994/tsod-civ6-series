-- Stub tests for UI/TsoDSE_Actions.lua (button visibility, tooltips, confirmation and the requests sent). Run from the mod root: luajit tests/wp7_ui_tests.lua
-- The stubs cover the calls the script makes; they do not show how the buttons look or whether the unit panel row accepts the moved buttons.

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local W

local function MakeInfoTable(rows, key)
    local t = {}
    for i, row in ipairs(rows) do row.Index = i - 1; if key then t[row[key]] = row end; t[row.Index] = row end
    return setmetatable(t, { __call = function()
        local i = 0
        return function() i = i + 1; return rows[i] end
    end })
end

local function NewControl(name)
    local c = { name = name, hidden = true, disabled = false, alpha = 1, tip = '', callbacks = {}, sizeX = 100 }
    function c:SetHide(b) self.hidden = b end
    function c:SetDisabled(b) self.disabled = b end
    function c:SetAlpha(a) self.alpha = a end
    function c:SetToolTipString(s) self.tip = s end
    function c:RegisterCallback(ev, f) self.callbacks[ev] = f end
    function c:ChangeParent(p) self.parent = p; table.insert(p.children, self) end
    function c:SetIcon(n) self.icon = n end
    function c:CalculateSize() end
    function c:GetSizeX() return self.sizeX end
    function c:SetSizeX(x) self.sizeX = x end
    c.children = {}
    return c
end

local function Setup(opts)
    opts = opts or {}
    W = { handlers = {}, requests = {}, dialogs = {}, update = nil, lookup = {}, selected = nil, plots = {}, units = {}, diplo = { war = {}, ally = {}, open = {} }, log = {} }
    Controls = setmetatable({}, { __index = function(t, k) local c = NewControl(k); rawset(t, k, c); return c end })
    include = function() end
    PopupDialog = { new = function(_, id)
        local d = { id = id }
        function d:Close() end
        function d:ShowOkCancelDialog(text, ok, cancel) table.insert(W.dialogs, { text = text, ok = ok, cancel = cancel }) end
        return d
    end }
    W.contextHidden = true
    ContextPtr = {
        SetUpdate = function(_, f) W.update = f end,
        LookUpControl = function(_, path) return W.lookup[path] end,
        SetHide = function(_, bHide) W.contextHidden = bHide end,
        IsHidden = function() return W.contextHidden end,
        GetSizeX = function() return 1920 end,
        GetSizeY = function() return 1353 end,
    }
    Mouse = { eLClick = 'click' }
    Events = setmetatable({}, { __index = function(t, k)
        local e = { Add = function(f) W.handlers[k] = W.handlers[k] or {}; table.insert(W.handlers[k], f) end }
        rawset(t, k, e); return e
    end })
    UnitCommandTypes = { EXECUTE_SCRIPT = 'exec', PARAM_NAME = 'pn', PARAM_X = 'px', PARAM_Y = 'py' }
    UnitManager = { RequestCommand = function(u, cmd, params) table.insert(W.requests, { unit = u, cmd = cmd, params = params }) end }
    IconManager = { FindIconAtlas = function(_, name) if name == 'ICON_IMPROVEMENT_FORT' or name == 'ICON_UNITOPERATION_WMD_STRIKE' then return 'sheet' end end }
    Locale = { Lookup = function(tag, ...) local a = { ... }; return tag .. (#a > 0 and ('(' .. table.concat(a, ',') .. ')') or '') end }
    MapLayers = { ANY = 'any' }
    PlayerConfigurations = {
        [0] = { GetCivilizationTypeName = function() return 'CIVILIZATION_TSOD_SILVER_EMPIRE' end },
        [1] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end },
    }
    GameInfo = {
        CivilizationTraits = MakeInfoTable({ { CivilizationType = 'CIVILIZATION_TSOD_SILVER_EMPIRE', TraitType = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE' } }),
        Units = MakeInfoTable({
            { UnitType = 'UNIT_TSOD_SILVER_RANGER', PromotionClass = 'PROMOTION_CLASS_TSOD_SILVER_RANGER', Domain = 'DOMAIN_LAND' },
            { UnitType = 'UNIT_WARRIOR', PromotionClass = 'PROMOTION_CLASS_MELEE', Domain = 'DOMAIN_LAND' },
            { UnitType = 'UNIT_TSOD_SILVER_STAR_TEMPLE', Domain = 'DOMAIN_LAND' },
        }, 'UnitType'),
        Improvements = MakeInfoTable({ { ImprovementType = 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER' } }, 'ImprovementType'),
        Terrains = MakeInfoTable({ { TerrainType = 'TERRAIN_GRASS' }, { TerrainType = 'TERRAIN_COAST' } }, 'TerrainType'),
        Features = MakeInfoTable({ { FeatureType = 'FEATURE_FOREST' }, { FeatureType = 'FEATURE_VOLCANO' } }, 'FeatureType'),
        Improvement_ValidTerrains = MakeInfoTable({ { ImprovementType = 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER', TerrainType = 'TERRAIN_GRASS' } }),
        Improvement_ValidFeatures = MakeInfoTable({ { ImprovementType = 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER', FeatureType = 'FEATURE_FOREST' } }),
    }
    local function Plot(x, y)
        local key = x .. ',' .. y
        if W.plots[key] == nil then
            W.plots[key] = { x = x, y = y, owner = -1, improvement = -1, terrain = 0, feature = -1, city = false, district = -1 }
        end
        return W.plots[key]
    end
    local function Wrap(p)
        if p.wrapped then return p end
        function p:GetX() return self.x end
        function p:GetY() return self.y end
        function p:GetOwner() return self.owner end
        function p:IsCity() return self.city end
        function p:GetDistrictType() return self.district end
        function p:GetImprovementType() return self.improvement end
        function p:GetTerrainType() return self.terrain end
        function p:GetFeatureType() return self.feature end
        p.wrapped = true
        return p
    end
    W.Plot = function(x, y) return Wrap(Plot(x, y)) end
    Map = {
        GetPlot = function(x, y) return W.Plot(x, y) end,
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, r)
            if math.max(math.abs(dx), math.abs(dy)) <= r and not (dx == 1 and dy == 1) and not (dx == -1 and dy == -1) then return W.Plot(x + dx, y + dy) end
        end,
    }
    Units = { GetUnitsInPlotLayerID = function(x, y) return W.units[x .. ',' .. y] or {} end }
    PlayersVisibility = { [0] = { IsUnitVisible = function(_, u) return u.visible ~= false end } }
    Players = { [0] = { GetProperty = function() return nil end, GetUnits = function() return { FindID = function(_, id) for _, list in pairs(W.units) do for _, u in ipairs(list) do if u.id == id then return u end end end end } end, GetDiplomacy = function()
        return {
            IsAtWarWith = function(_, o) return W.diplo.war[o] == true end,
            HasAllied = function(_, o) return W.diplo.ally[o] == true end,
            HasOpenBordersFrom = function(_, o) return W.diplo.open[o] == true end,
        }
    end }, [1] = { IsMajor = function() return true end }, [2] = { IsMajor = function() return false end } }
    Game = { GetLocalPlayer = function() return 0 end }
    UI = { GetHeadSelectedUnit = function() return W.selected end }
    if opts.withStack ~= false then
        W.stack = NewControl('StandardActionsStack')
        W.outer = NewControl('ActionsStack')
        W.base = NewControl('UnitPanelBaseContainer')
        W.outer.sizeX = 400
        W.base.sizeX = 340
        W.lookup['/InGame/UnitPanel/StandardActionsStack'] = W.stack
        W.lookup['/InGame/UnitPanel/ActionsStack'] = W.outer
        W.lookup['/InGame/UnitPanel/UnitPanelBaseContainer'] = W.base
    end
end

local function NewUnit(owner, typeName, x, y)
    local u = { owner = owner, type = GameInfo.Units[typeName].Index, x = x, y = y, props = {}, moves = 2, visible = true }
    W.nextId = (W.nextId or 0) + 1; u.id = W.nextId
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner end
    function u:GetType() return self.type end
    function u:GetX() return self.x end
    function u:GetY() return self.y end
    function u:GetMovesRemaining() return self.moves end
    function u:GetProperty(k) local v = self.props[k]; if v == nil then return end; return v end
    local key = x .. ',' .. y
    W.units[key] = W.units[key] or {}
    table.insert(W.units[key], u)
    return u
end

local function LoadScript()
    local f = assert(loadfile('src/UI/TsoDSE_Actions.lua'))
    f()
    for _, h in ipairs(W.handlers.LoadGameViewStateDone or {}) do h() end
end

local function Select(u)
    W.selected = u
    for _, h in ipairs(W.handlers.UnitSelectionChanged or {}) do h() end
    W.update()
end

local function Click(control) control.callbacks.click() end

local function TestScout()
    Setup()
    LoadScript()
    check(Controls.BuildTowerButton.parent == W.stack and Controls.CrashButton.parent == W.stack, 'both buttons move into the unit panel row')
    check(Controls.BuildTowerIcon.icon == 'ICON_IMPROVEMENT_FORT' and Controls.CrashIcon.icon == 'ICON_UNITOPERATION_WMD_STRIKE', 'an official icon stands in until the art exists')

    local s = NewUnit(0, 'UNIT_TSOD_SILVER_RANGER', 5, 5)
    Select(s)
    check(Controls.BuildTowerButton.hidden == false and Controls.BuildTowerButton.disabled == false and Controls.CrashButton.hidden == true, 'a fresh Silver Scout on neutral land can build')
    check(string.find(Controls.BuildTowerButton.tip, 'BUTTON_DESCRIPTION', 1, true) ~= nil and string.find(Controls.BuildTowerButton.tip, 'BUTTON_DESCRIPTION(', 1, true) == nil, 'the tooltip shows the description without a builds-left number')
    check(W.base.sizeX == 400 + 18, 'the unit panel is widened for the extra button')
    Click(Controls.BuildTowerButton)
    check(#W.requests == 1 and W.requests[1].cmd == 'exec' and W.requests[1].params.pn == 'TSOD_SILVER_BUILD_WATCHTOWER' and W.requests[1].params.px == 5 and W.requests[1].params.py == 5,
        'a click sends the EXECUTE_SCRIPT command with the unit\'s own tile')

    -- own land: shown, disabled, reason in the tooltip
    W.Plot(5, 5).owner = 0
    Select(s)
    check(Controls.BuildTowerButton.hidden == false and Controls.BuildTowerButton.disabled == true and string.find(Controls.BuildTowerButton.tip, 'FAIL_OWN_LAND', 1, true) ~= nil, 'own land disables the button and says why')
    W.Plot(5, 5).owner = -1

    -- foreign land: only war disables it
    W.Plot(5, 5).owner = 1
    Select(s)
    check(Controls.BuildTowerButton.disabled == false, 'a major civilization\'s land enables it')
    W.diplo.war[1] = true
    Select(s)
    check(Controls.BuildTowerButton.disabled == true and string.find(Controls.BuildTowerButton.tip, 'FAIL_AT_WAR', 1, true) ~= nil, 'war disables it')
    W.diplo.war[1] = nil
    W.Plot(5, 5).owner = -1

    -- plot rules
    W.Plot(5, 5).improvement = 3
    Select(s)
    check(Controls.BuildTowerButton.disabled == true and string.find(Controls.BuildTowerButton.tip, 'FAIL_OCCUPIED', 1, true) ~= nil, 'another improvement disables it')
    W.Plot(5, 5).improvement = -1
    W.Plot(5, 5).terrain = 1
    Select(s)
    check(Controls.BuildTowerButton.disabled == true and string.find(Controls.BuildTowerButton.tip, 'FAIL_INVALID_PLOT', 1, true) ~= nil, 'a terrain outside the valid list disables it')
    W.Plot(5, 5).terrain = 0
    W.Plot(5, 5).feature = 1
    Select(s)
    check(Controls.BuildTowerButton.disabled == true, 'a feature outside the valid list disables it')
    W.Plot(5, 5).feature = 0
    Select(s)
    check(Controls.BuildTowerButton.disabled == false, 'a valid feature is fine')
    W.Plot(5, 5).feature = -1
    s.moves = 0
    Select(s)
    check(Controls.BuildTowerButton.disabled == true and string.find(Controls.BuildTowerButton.tip, 'FAIL_NO_MOVES', 1, true) ~= nil, 'no movement disables it')
    s.moves = 2

    -- spent, other player's, and non-recon units
    s.props['TSOD_SILVER_TOWER_CHARGES'] = 0
    Select(s)
    check(Controls.BuildTowerButton.hidden == true, 'a spent Scout shows no button')
    s.props['TSOD_SILVER_TOWER_CHARGES'] = 1
    Select(s)
    check(Controls.BuildTowerButton.hidden == false, 'a Scout with a charge shows it again')
    Select(NewUnit(1, 'UNIT_TSOD_SILVER_RANGER', 6, 6))
    check(Controls.BuildTowerButton.hidden == true, 'a unit of another player shows no button')
    Select(NewUnit(0, 'UNIT_WARRIOR', 7, 7))
    check(Controls.BuildTowerButton.hidden == true and Controls.CrashButton.hidden == true, 'a Warrior shows neither button')
    Select(nil)
    check(Controls.BuildTowerButton.hidden == true and Controls.CrashButton.hidden == true, 'no selection shows neither')
end

local function TestTemple()
    Setup()
    LoadScript()
    local t = NewUnit(0, 'UNIT_TSOD_SILVER_STAR_TEMPLE', 6, 6)
    NewUnit(0, 'UNIT_WARRIOR', 6, 6)
    NewUnit(1, 'UNIT_WARRIOR', 7, 6)
    NewUnit(1, 'UNIT_WARRIOR', 5, 6).visible = false
    NewUnit(2, 'UNIT_WARRIOR', 6, 7)
    W.diplo.ally[2] = true
    Select(t)
    check(Controls.CrashButton.hidden == false and Controls.BuildTowerButton.hidden == true, 'the temple shows the crash button only')
    Click(Controls.CrashButton)
    check(#W.dialogs == 1 and #W.requests == 0, 'a click opens the confirmation and sends nothing yet')
    check(string.find(W.dialogs[1].text, 'CRASH_CONFIRM', 1, true) ~= nil and string.find(W.dialogs[1].text, 'CRASH_COUNTS(2,1,1)', 1, true) ~= nil, 'the confirmation lists own 2 (temple and Warrior), allied 1, other 1 visible')
    W.dialogs[1].cancel()
    check(#W.requests == 0, 'cancel sends nothing')
    W.dialogs[1].ok()
    check(#W.requests == 1 and W.requests[1].params.pn == 'TSOD_SILVER_CRASH_TEMPLE' and W.requests[1].params.px == nil, 'confirm sends the crash command with no target list')
    -- someone else's temple
    Select(NewUnit(1, 'UNIT_TSOD_SILVER_STAR_TEMPLE', 9, 9))
    check(Controls.CrashButton.hidden == true, 'a temple the local player does not own shows no button')
end

local function TestNoUnitPanel()
    Setup({ withStack = false })
    LoadScript()
    check(Controls.BuildTowerButton.parent == nil, 'without the unit panel row the buttons stay in the fallback stack')
    Select(NewUnit(0, 'UNIT_TSOD_SILVER_RANGER', 5, 5))
    check(Controls.BuildTowerButton.hidden == false, 'and still work there')
end

local function TestCrashEffect()
    Setup()
    local played = {}
    WorldView = { PlayEffectAtXY = function(name, x, y, force) table.insert(played, { name = name, x = x, y = y, force = force }) end }
    ExposedMembers = {}
    LoadScript()
    W.update()
    check(#played == 0, 'no effect without a crash')
    ExposedMembers.TsoDSE_CrashFx = { x = 7, y = 9, seq = 1 }
    W.update()
    check(#played == 1 and played[1].name == 'TSOD_SILVER_TEMPLE_CRASH' and played[1].x == 7 and played[1].y == 9 and played[1].force == true, 'a crash plays the blast effect once at its tile')
    W.update()
    check(#played == 1, 'the same crash does not play again')
    ExposedMembers.TsoDSE_CrashFx = { x = 3, y = 4, seq = 2 }
    Players[0].GetVisibility = function() return { IsVisible = function() return false end } end
    W.update()
    check(#played == 1, 'a crash out of sight plays nothing')
    ExposedMembers.TsoDSE_CrashFx = { x = 5, y = 6, seq = 3 }
    Players[0].GetVisibility = function() return { IsVisible = function() return true end } end
    W.update()
    check(#played == 2 and played[2].x == 5, 'a later crash in sight plays')
    -- a loaded game starts from the current counter and does not replay an old crash
    Setup()
    played = {}
    ExposedMembers = { TsoDSE_CrashFx = { x = 1, y = 1, seq = 4 } }
    LoadScript()
    W.update()
    check(#played == 0, 'a crash from before the load is not replayed')
end

for i, fTest in ipairs({ TestScout, TestTemple, TestNoUnitPanel, TestCrashEffect }) do
    local ok, err = pcall(fTest)
    if not ok then failures = failures + 1; io.write('ERROR in test ' .. i .. ': ' .. tostring(err) .. '\n') end
end
io.write(string.format('%d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
