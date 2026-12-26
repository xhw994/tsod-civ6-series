-- Tests for src/UI/TsoDTL_Ledger.lua (the Launch Bar entry, the window and the Great Work count) against stub UI controls and events.
-- They prove the script logic only; whether the Launch Bar paths exist, which events fire and whether foreign city slots can be read needs Lua.log from a game.

local Stub = require('stub_engine')

local real_print = print

local CIV, LEADER = 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR'
local SYNC = 'TSOD_TALRONDE_SYNC_LEDGER'
local K = {
    SHARES = 'TSOD_TALRONDE_BRANCH_SHARES', VAULTS = 'TSOD_TALRONDE_BRANCH_VAULTS', OPEN = 'TSOD_TALRONDE_BRANCH_OPEN',
    COST = 'TSOD_TALRONDE_BRANCH_COST', SUMMARY = 'TSOD_TALRONDE_BRANCH_SUMMARY', LEDGER_TURN = 'TSOD_TALRONDE_LEDGER_TURN',
    GW = 'TSOD_TALRONDE_LEDGER_GW', RELIC = 'TSOD_TALRONDE_LEDGER_RELIC', ARTIFACT = 'TSOD_TALRONDE_LEDGER_ARTIFACT',
    RITE = 'TSOD_TALRONDE_RITE_STATE', EGGS = 'TSOD_TALRONDE_EGGS', HATCH = 'TSOD_TALRONDE_HATCH', NEED = 'TSOD_TALRONDE_HATCH_NEED',
    AUTO = 'TSOD_TALRONDE_AUTO_CLAIM', STIM_UNTIL = 'TSOD_TALRONDE_STIM_UNTIL', STIM_READY = 'TSOD_TALRONDE_STIM_READY',
    DEBTS = 'TSOD_TALRONDE_DEBTS',
}

-- A stand-in control: unknown methods record that they were called, the ones the script reads back keep state.
local function control(id, sizeX)
    local c = { id = id, calls = {}, sizeX = sizeX or 0 }
    function c:SetText(text) self.text = text end
    function c:SetHide(hidden) self.hidden = hidden end
    function c:IsHidden() return self.hidden == true end
    function c:ChangeParent(parent) self.parent, self.moves = parent, (self.moves or 0) + 1 end
    function c:GetParent() return self.parent end
    function c:GetID() return self.id end
    function c:SetSizeX(value) self.sizeX = value end
    function c:GetSizeX() return self.sizeX end
    function c:SetToolTipString(text) self.tooltip = text end
    function c:SetOffsetVal(x, y) self.offset = { x, y } end
    function c:SetAnchor(anchor) self.anchor = anchor end
    function c:RegisterCallback(message, handler) self.callbacks = self.callbacks or {}; self.callbacks[message] = handler end
    return setmetatable(c, { __index = function(t, name)
        if name:match('^[A-Z]') then
            local f = function(self) self.calls[name] = (self.calls[name] or 0) + 1 end
            rawset(t, name, f)
            return f
        end
    end })
end

local function lua_event_table(W)
    return setmetatable({}, { __index = function(t, name)
        local handlers = {}
        local e = setmetatable({ Add = function(f) table.insert(handlers, f) end }, { __call = function(_, ...)
            W.luaCalls[name] = { n = (W.luaCalls[name] and W.luaCalls[name].n or 0) + 1, ... }
            for _, f in ipairs(handlers) do f(...) end
        end })
        rawset(t, name, e)
        return e
    end })
end

local GREAT_WORKS = {
    { GreatWorkType = 'GREATWORK_WRITING_1', GreatWorkObjectType = 'GREATWORKOBJECT_WRITING' },
    { GreatWorkType = 'GREATWORK_MUSIC_1', GreatWorkObjectType = 'GREATWORKOBJECT_MUSIC' },
    { GreatWorkType = 'GREATWORK_LANDSCAPE_1', GreatWorkObjectType = 'GREATWORKOBJECT_LANDSCAPE' },
    { GreatWorkType = 'GREATWORK_RELIC_1', GreatWorkObjectType = 'GREATWORKOBJECT_RELIC' },
    { GreatWorkType = 'GREATWORK_ARTIFACT_1', GreatWorkObjectType = 'GREATWORKOBJECT_ARTIFACT' },
}
local MUSEUM, CATHEDRAL = 'BUILDING_MUSEUM_ART', 'BUILDING_CATHEDRAL'

-- opts: civ (local player's civilization), noStack, notActive, missingEvent (name that raises on access), hidden (Launch Bar controls absent).
local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = 3 })
    W.localPlayer = 0
    W.luaCalls, W.requests, W.sounds, W.hiddenPlots, W.cityAt = {}, {}, {}, {}, {}
    print = function(...) if os.getenv('LEDGER_TEST_LOG') then real_print(...) end end

    GameInfo.Buildings = Stub.info_table({ { BuildingType = MUSEUM }, { BuildingType = CATHEDRAL }, { BuildingType = 'BUILDING_MONUMENT' } }, 'BuildingType')
    GameInfo.Building_GreatWorks = Stub.info_table({ { BuildingType = MUSEUM }, { BuildingType = MUSEUM }, { BuildingType = CATHEDRAL } })
    GameInfo.GreatWorks = Stub.info_table(GREAT_WORKS, 'GreatWorkType')

    W.paths = {}
    if not opts.hidden then
        W.paths['/InGame/LaunchBar/ButtonStack'] = not opts.noStack and control('ButtonStack', 400) or nil
        W.paths['/InGame/LaunchBar/LaunchBacking'] = control('LaunchBacking')
        W.paths['/InGame/LaunchBar/LaunchBackingTile'] = control('LaunchBackingTile')
        W.paths['/InGame/LaunchBar/LaunchBarDropShadow'] = control('LaunchBarDropShadow')
    end
    W.paths['/InGame/HUD'] = control('HUD')
    W.paths['/InGame/PartialScreens'] = control('PartialScreens')

    Controls = setmetatable({}, { __index = function(t, name)
        local c = control(name)
        if name == 'Window' or name == 'LedgerButton' or name == 'LedgerPip' then c.hidden = true end
        rawset(t, name, c)
        return c
    end })
    W.context = { hidden = true }
    ContextPtr = {
        LookUpControl = function(_, path) return W.paths[path] end,
        SetInputHandler = function(_, handler) W.input = handler end,
        SetUpdate = function(_, handler) W.update = handler end,
        SetHide = function(_, hidden) W.context.hidden = hidden end,
    }
    LuaEvents = lua_event_table(W)
    if opts.missingEvent then
        local real = Events
        Events = setmetatable({}, { __index = function(_, name)
            if name == opts.missingEvent then error('no such event: ' .. name) end
            return real[name]
        end })
    end
    InstanceManager = { new = function(_, name, root, parent)
        local manager = { instances = {} }
        function manager:ResetInstances() self.instances = {} end
        function manager:GetInstance()
            local instance = { RowName = control('RowName'), RowState = control('RowState'), RowFee = control('RowFee') }
            table.insert(self.instances, instance)
            return instance
        end
        W.rows = manager
        return manager
    end }
    Locale = { Lookup = function(key, ...)
        local args = { ... }
        for i, value in ipairs(args) do args[i] = tostring(value) end
        return #args == 0 and key or key .. '|' .. table.concat(args, '|')
    end }
    UI = {
        PlaySound = function(name) table.insert(W.sounds, name) end,
        RequestPlayerOperation = function(id, operation, params) table.insert(W.requests, { id = id, op = operation, params = params }) end,
    }
    PlayerOperations = { EXECUTE_SCRIPT = 'EXECUTE_SCRIPT' }
    Mouse, KeyEvents, Keys = { eLClick = 'click' }, { KeyUp = 2 }, { VK_ESCAPE = 27 }
    PlayersVisibility = setmetatable({}, { __index = function() return { IsRevealed = function(_, x, y) return not W.hiddenPlots[x .. ',' .. y] end } end })
    CityManager = { GetCityAt = function(x, y) return W.cityAt[x .. ',' .. y] end }
    PlayerManager.GetAliveMajorIDs = function() local ids = {}; for _, p in ipairs(PlayerManager.GetAliveMajors()) do table.insert(ids, p.id) end return ids end
    PlayerManager.GetAliveIDs = function() local ids = {}; for id = 0, 63 do if W.players[id] and W.players[id].alive then table.insert(ids, id) end end return ids end

    local me = W.player(0, opts.civ or CIV, LEADER, { human = true })
    W.world_players = { me }
    for _, p in ipairs({ me }) do
        W.config[p.id].GetCivilizationShortDescription = function() return 'LOC_CIV_' .. p.id end
    end
    return W
end

local function player(W, id, civ, human)
    local p = W.players[id] or W.player(id, civ or 'CIVILIZATION_ROME', 'LEADER_X', { human = human })
    p.active = true
    function p:IsTurnActive() return W.notActive ~= true end
    function p:IsBarbarian() return false end
    local base = p.GetCities
    function p:GetCities()
        local c = base(self)
        function c:FindID(cityID) for _, city in ipairs(p.cities) do if city.id == cityID then return city end end end
        return c
    end
    W.config[id].GetCivilizationShortDescription = function() return 'LOC_CIV_' .. id end
    return p
end

-- A city whose buildings carry Great Work slots. slots: { [buildingType] = { 'GREATWORK_TYPE' or false, ... } }.
local function city_with(W, owner, id, x, y, slots)
    local c = W.city(owner, id, x, y)
    W.cityAt[x .. ',' .. y] = c
    c.slots, c.works = {}, {}
    function c:GetName() return 'LOC_CITY_' .. self.id end
    for buildingType, list in pairs(slots or {}) do
        local row = {}
        for slot, typeName in ipairs(list) do
            if typeName then
                local workIndex = #c.works + 1
                c.works[workIndex] = GameInfo.GreatWorks[typeName].Index
                row[slot] = workIndex
            else
                row[slot] = -1
            end
        end
        c.slots[GameInfo.Buildings[buildingType].Index] = row
    end
    function c:GetBuildings()
        local city = self
        return {
            HasBuilding = function(_, index) return city.slots[index] ~= nil end,
            GetNumGreatWorkSlots = function(_, index)
                if city.unreadable then error('slots unavailable') end
                return #(city.slots[index] or {})
            end,
            GetGreatWorkInSlot = function(_, index, slot) return city.slots[index][slot + 1] end,
            GetGreatWorkTypeFromIndex = function(_, work) return city.works[work] end,
        }
    end
    return c
end

local function load_ui(W)
    Stub.load_script('src/UI/TsoDTL_Ledger.lua')
    W.fire('Events.LoadScreenClose')
end

local function click(W) Controls.LedgerButton.callbacks.click() end
local function escape(W)
    local input = { GetMessageType = function() return KeyEvents.KeyUp end, GetKey = function() return Keys.VK_ESCAPE end }
    return W.input(input)
end

-- Standard scene: local Talronde player 0, foreign player 5 with a museum city (2 Great Works, 1 Relic, 1 Artifact, one empty slot).
local function scene(opts)
    local W = world(opts)
    local me = player(W, 0)
    local rome = player(W, 5)
    local city = city_with(W, rome, 1, 4, 4, {
        [MUSEUM] = { 'GREATWORK_WRITING_1', 'GREATWORK_MUSIC_1', 'GREATWORK_RELIC_1', 'GREATWORK_ARTIFACT_1', false },
        [CATHEDRAL] = {},
    })
    return W, me, rome, city
end

local function requests_for(W, cityID)
    local found = {}
    for _, request in ipairs(W.requests) do
        if request.params.CityID == cityID then table.insert(found, request) end
    end
    return found
end

-- ---------------------------------------------------------------- the entry in the Launch Bar

test('entry: for a Talronde player the button and pip move to the end of the Launch Bar stack and the backing widens', function()
    local W = scene()
    load_ui(W)
    local stack = W.paths['/InGame/LaunchBar/ButtonStack']
    check(Controls.LedgerButton.parent == stack and Controls.LedgerPip.parent == stack, 'both under the stack')
    check_eq(Controls.LedgerButton.hidden, false, 'button shown')
    check_eq(Controls.LedgerPip.hidden, false, 'pip shown')
    check_eq(W.paths['/InGame/LaunchBar/LaunchBacking'].sizeX, 516, 'backing: stack + 116')
    check_eq(W.paths['/InGame/LaunchBar/LaunchBackingTile'].sizeX, 380, 'tile: stack - 20')
    check_eq(W.paths['/InGame/LaunchBar/LaunchBarDropShadow'].sizeX, 400, 'shadow: stack')
    check_eq(W.luaCalls.LaunchBar_Resize[1], 400, 'LaunchBar_Resize raised with the stack width')
    check_eq(W.context.hidden, false, 'the context itself is shown so that it gets input and updates')
end)

test('entry: moving twice is avoided', function()
    local W = scene()
    load_ui(W)
    W.fire('Events.LoadScreenClose')
    W.fire('Events.LoadGameViewStateDone')
    check_eq(Controls.LedgerButton.moves, 1, 'one move')
    check_eq(Controls.LedgerPip.moves, 1, 'one move')
end)

test('entry: another civilization sees no button', function()
    local W = scene({ civ = 'CIVILIZATION_ROME' })
    load_ui(W)
    check_eq(Controls.LedgerButton.hidden, true, 'button hidden')
    check_eq(Controls.LedgerPip.hidden, true, 'pip hidden')
end)

test('entry: changing the local player shows or hides the button and closes an open window', function()
    local W, me, rome = scene()
    load_ui(W)
    click(W)
    check_eq(Controls.Window.hidden, false, 'window open')
    W.localPlayer = 5
    W.fire('Events.LocalPlayerChanged')
    check_eq(Controls.LedgerButton.hidden, true, 'hidden for the other civilization')
    check_eq(Controls.Window.hidden, true, 'window closed')
    W.localPlayer = 0
    W.fire('Events.LocalPlayerChanged')
    check_eq(Controls.LedgerButton.hidden, false, 'shown again')
end)

test('entry: without the Launch Bar stack the button sits under the HUD and follows the bar width', function()
    local W = scene({ noStack = true })
    load_ui(W)
    check(Controls.LedgerButton.parent == W.paths['/InGame/HUD'], 'under the HUD')
    check_eq(Controls.LedgerButton.hidden, false, 'button shown')
    check_eq(Controls.LedgerPip.hidden, true, 'no pip outside the bar')
    LuaEvents.LaunchBar_Resize(520)
    check(Controls.LedgerButton.offset ~= nil and Controls.LedgerButton.offset[1] == 520, 'offset follows the width: ' .. tostring(Controls.LedgerButton.offset and Controls.LedgerButton.offset[1]))
end)

test('entry: a missing event does not stop the others from registering', function()
    local W = scene({ missingEvent = 'CityTransfered' })
    load_ui(W)
    check(#(W.handlers['Events.GreatWorkCreated'] or {}) == 1, 'GreatWorkCreated registered')
    check(#(W.handlers['Events.LocalPlayerChanged'] or {}) == 1, 'LocalPlayerChanged registered')
    check_eq(Controls.LedgerButton.hidden, false, 'the entry still works')
end)

-- ---------------------------------------------------------------- the count

test('count: a foreign city\'s Great Works, Relics and Artifacts are sent once, by type', function()
    local W, me, rome, city = scene()
    load_ui(W)
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 1, 'one request')
    local request = W.requests[1]
    check_eq(request.id, 0, 'sent by the local player')
    check_eq(request.op, 'EXECUTE_SCRIPT', 'player operation')
    local p = request.params
    check_eq(p.OnStart, SYNC, 'script name')
    check(p.CityOwner == 5 and p.CityID == 1, 'city')
    check(p.GW == 2 and p.Relic == 1 and p.Artifact == 1, 'counts: ' .. tostring(p.GW) .. ',' .. tostring(p.Relic) .. ',' .. tostring(p.Artifact))
    W.update()
    check_eq(#W.requests, 1, 'nothing more without a change')
end)

test('count: a city whose stored table already matches is not sent, and one stamp request reports the finished pass', function()
    local W, me, rome, city = scene()
    city:SetProperty(K.GW, 2)
    city:SetProperty(K.RELIC, 1)
    city:SetProperty(K.ARTIFACT, 1)
    load_ui(W)
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#requests_for(W, 1), 0, 'no city request')
    check_eq(#W.requests, 1, 'one request')
    local p = W.requests[1].params
    check(p.OnStart == SYNC and p.Stamp == 1 and p.CityID == nil and p.CityOwner == nil, 'a stamp request: script name, Stamp = 1, no city')
    check_eq(W.requests[1].id, 0, 'sent by the local player')
    W.update()
    W.fire('Events.UnitArtifactChanged', 5, 12)
    W.update()
    check_eq(#W.requests, 1, 'no second stamp in the same turn')
    W.turn = 4
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 2, 'a stamp on the next turn')
    check_eq(W.requests[2].params.Stamp, 1, 'again a stamp')
end)

test('count: all-zero counts never differ from the empty table, and the stamp still goes out each turn', function()
    local W, me, rome, city = scene()
    local empty = city_with(W, rome, 2, 8, 2, { [MUSEUM] = {} })
    city.slots[GameInfo.Buildings[MUSEUM].Index] = {}
    city.slots[GameInfo.Buildings[CATHEDRAL].Index] = {}
    load_ui(W)
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 1, 'only the stamp')
    check_eq(W.requests[1].params.Stamp, 1, 'a stamp')
    W.turn = 4
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 2, 'the stamp of the next turn')
end)

test('count: a pass that sent a city sends no stamp; the city report stamps the turn', function()
    local W, me, rome, city = scene()
    load_ui(W)
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 1, 'the city only')
    check_eq(W.requests[1].params.CityID, 1, 'the city report')
    check(W.requests[1].params.Stamp == nil, 'not a stamp')
    W.update()
    check_eq(#W.requests, 1, 'still one')
end)

test('count: no foreign city at all still ends in a stamp; off the active turn nothing goes out', function()
    local W = world()
    player(W, 0)
    load_ui(W)
    W.notActive = true
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 0, 'not the active turn')
    W.notActive = nil
    W.update()
    check_eq(#W.requests, 1, 'the stamp')
    check_eq(W.requests[1].params.Stamp, 1, 'a stamp')
end)

test('count: the same value is sent once per turn, a changed value at once, and again on the next turn', function()
    local W, me, rome, city = scene()
    load_ui(W)
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 1, 'first')
    W.fire('Events.GreatWorkMoved', 5, 1, 6, 9, 0, 1)
    W.update()
    check_eq(#W.requests, 1, 'the same value again in this turn')
    city.slots[GameInfo.Buildings[MUSEUM].Index][5] = #city.works + 1
    city.works[#city.works + 1] = GameInfo.GreatWorks.GREATWORK_LANDSCAPE_1.Index
    W.fire('Events.GreatWorkMoved', 6, 9, 5, 1, 0, 1)
    W.update()
    check_eq(#W.requests, 2, 'a changed value goes out')
    check_eq(W.requests[2].params.GW, 3, 'three Great Works')
    W.turn = 4
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 3, 'a new turn may send again while the table still differs')
end)

test('count: nothing is sent off the active turn, to a non-human local player, or when no Talronde player exists', function()
    local W, me, rome, city = scene()
    load_ui(W)
    W.notActive = true
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 0, 'not the active turn')
    W.notActive = nil
    W.update()
    check_eq(#W.requests, 1, 'sent when the turn is active')
    local W2 = scene({ civ = 'CIVILIZATION_ROME' })
    load_ui(W2)
    W2.fire('Events.LocalPlayerTurnBegin')
    W2.update()
    check_eq(#W2.requests, 0, 'no Talronde player in the game')
end)

test('count: unseen cities, unreadable cities and Talronde cities are not sent', function()
    local W, me, rome, city = scene()
    local unseen = city_with(W, rome, 2, 8, 8, { [MUSEUM] = { 'GREATWORK_WRITING_1' } })
    local broken = city_with(W, rome, 3, 9, 9, { [MUSEUM] = { 'GREATWORK_WRITING_1' } })
    local own = city_with(W, me, 1, 1, 1, { [MUSEUM] = { 'GREATWORK_WRITING_1' } })
    W.hiddenPlots['8,8'] = true
    broken.unreadable = true
    load_ui(W)
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 1, 'only the visible, readable foreign city')
    check_eq(W.requests[1].params.CityID, 1, 'the first city')
    check_eq(#requests_for(W, 2), 0, 'unseen city')
end)

test('count: at most eight requests go out per update; the rest wait for the next one', function()
    local W, me, rome = scene()
    for id = 2, 10 do city_with(W, rome, id, id, 1, { [MUSEUM] = { 'GREATWORK_WRITING_1' } }) end
    load_ui(W)
    W.fire('Events.LocalPlayerTurnBegin')
    W.update()
    check_eq(#W.requests, 8, 'first update')
    W.update()
    check_eq(#W.requests, 10, 'second update sends the remaining two (ten cities in all)')
end)

local function add_work(city, buildingType, typeName)
    local index = GameInfo.Buildings[buildingType].Index
    table.insert(city.works, GameInfo.GreatWorks[typeName].Index)
    table.insert(city.slots[index], #city.works)
end

test('count: events mark only the city they touch', function()
    local W, me, rome, city = scene()
    local other = city_with(W, rome, 2, 8, 2, { [MUSEUM] = { 'GREATWORK_MUSIC_1' } })
    load_ui(W)
    W.update()                                       -- the opening pass covers both cities
    check_eq(#W.requests, 2, 'opening pass')
    W.requests = {}
    add_work(other, MUSEUM, 'GREATWORK_WRITING_1')
    add_work(city, MUSEUM, 'GREATWORK_LANDSCAPE_1')
    W.fire('Events.GreatWorkCreated', 5, 77, 8, 2, 0, 1)
    W.update()
    check_eq(#W.requests, 1, 'one request')
    check_eq(W.requests[1].params.CityID, 2, 'the city at the plot')
    check_eq(W.requests[1].params.GW, 2, 'with its new count')
    W.requests = {}
    W.fire('Events.BuildingAddedToMap', 4, 4, 1)
    W.update()
    check_eq(#W.requests, 1, 'a building at (4,4)')
    check_eq(W.requests[1].params.CityID, 1, 'that city')
    W.requests = {}
    W.fire('Events.UnitArtifactChanged', 5, 12)
    W.update()
    check_eq(#W.requests, 0, 'the stamps of this turn stop a repeat')
    W.turn = 4
    W.fire('Events.UnitArtifactChanged', 5, 12)
    W.update()
    check_eq(#W.requests, 2, 'an artifact change re-checks every foreign city on a new turn')
end)

test('count: a transfer marks both cities named by GreatWorkMoved and the city named by a city event', function()
    local W, me, rome, city = scene()
    local other = city_with(W, rome, 2, 8, 2, { [MUSEUM] = { 'GREATWORK_MUSIC_1' } })
    load_ui(W)
    W.update()
    W.requests = {}
    W.turn = 4
    W.fire('Events.GreatWorkMoved', 5, 1, 5, 2, 0, 1)
    W.update()
    check_eq(#W.requests, 2, 'both ends')
    W.requests = {}
    W.turn = 5
    W.fire('Events.CityOccupationChanged', 5, 2)
    W.update()
    check_eq(#W.requests, 1, 'the occupied city')
    check_eq(W.requests[1].params.CityID, 2, 'its id')
end)

-- ---------------------------------------------------------------- the window

local function summary(...) return table.concat({ ... }, ';') end

test('window: opens under PartialScreens with the values the Gameplay script keeps in properties', function()
    local W, me, rome, city = scene()
    me:SetProperty(K.VAULTS, 3)
    me:SetProperty(K.SHARES, 1)
    me:SetProperty(K.OPEN, 2)
    me:SetProperty(K.COST, 100)
    me:SetProperty(K.SUMMARY, summary('5,1,0,4000,2,0,0,0,0', '5,2,1,1500,0,0,1,0,0'))
    me:SetProperty(K.LEDGER_TURN, 3)
    me:SetProperty(K.EGGS, 4)
    me:SetProperty(K.HATCH, 17)
    me:SetProperty(K.NEED, 40)
    me:SetProperty(K.AUTO, 1)
    me:SetProperty(K.DEBTS, 2)
    load_ui(W)
    click(W)
    check_eq(Controls.Window.hidden, false, 'window shown')
    check(Controls.Window.parent == W.paths['/InGame/PartialScreens'], 'moved under PartialScreens')
    check_eq(Controls.VaultsValue.text, '3', 'Vaults')
    check_eq(Controls.SharesValue.text, '1', 'shares')
    check_eq(Controls.OpenCountValue.text, '2', 'open branches')
    check_eq(Controls.OpenCostValue.text, 'LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE|100', 'cost')
    check_eq(Controls.FeeTotalValue.text, 'LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE|4', 'fee total counts the active branch only')
    check_eq(#W.rows.instances, 2, 'two rows')
    check_eq(W.rows.instances[1].RowFee.text, 'LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE|4', 'row fee')
    check_eq(W.rows.instances[2].RowFee.text, 'LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE|1.5', 'a fraction keeps its decimals')
    check_eq(W.rows.instances[1].RowState.text, 'LOC_TSOD_TALRONDE_LEDGER_STATE_ACTIVE', 'state 0')
    check_eq(W.rows.instances[2].RowState.text, 'LOC_TSOD_TALRONDE_LEDGER_STATE_WAR', 'state 1')
    check_eq(Controls.NoBranchLabel.hidden, true, 'the empty note is hidden')
    check_eq(Controls.SyncLabel.text, 'LOC_TSOD_TALRONDE_LEDGER_SYNC_TURN|3', 'last sync turn')
    check_eq(Controls.EggStockValue.text, '4', 'eggs')
    check_eq(Controls.EggHatchValue.text, 'LOC_TSOD_TALRONDE_LEDGER_PROGRESS|17|40', 'hatching progress')
    check_eq(Controls.EggAutoValue.text, 'LOC_TSOD_TALRONDE_LEDGER_ON', 'auto claim')
    check_eq(Controls.PausedLabel.hidden, true, 'not paused')
    check_eq(Controls.DebtCountValue.text, '2', 'debts')
end)

test('window: no branches shows the note; a rite pause shows its label; the Enhancer line follows the turn', function()
    local W, me = scene()
    load_ui(W)
    click(W)
    check_eq(Controls.NoBranchLabel.hidden, false, 'note shown')
    check_eq(Controls.SyncLabel.text, 'LOC_TSOD_TALRONDE_LEDGER_SYNC_NONE', 'no sync yet')
    check_eq(Controls.StimValue.text, 'LOC_TSOD_TALRONDE_LEDGER_STIM_READY', 'ready')
    click(W)
    me:SetProperty(K.RITE, 1)
    me:SetProperty(K.STIM_UNTIL, 5)
    click(W)
    check_eq(Controls.PausedLabel.hidden, false, 'paused label')
    check_eq(Controls.StimValue.text, 'LOC_TSOD_TALRONDE_LEDGER_STIM_ACTIVE|5', 'active until turn 5')
    click(W)
    me:SetProperty(K.STIM_UNTIL, 3)
    me:SetProperty(K.STIM_READY, 9)
    click(W)
    check_eq(Controls.StimValue.text, 'LOC_TSOD_TALRONDE_LEDGER_STIM_COOLDOWN|9', 'cooling down until turn 9')
end)

test('window: opens with an emptied summary, which the engine reads back as 0', function()
    local W, me = scene()
    me:SetProperty(K.SUMMARY, '')
    load_ui(W)
    click(W)
    check_eq(Controls.NoBranchLabel.hidden, false, 'note shown')
    check_eq(#W.rows.instances, 0, 'no row')
end)

test('window: a damaged summary is read as far as it goes', function()
    local W, me = scene()
    me:SetProperty(K.SUMMARY, summary('5,1,0,4000,2,0,0,0,0', 'garbage', '5,2'))
    load_ui(W)
    click(W)
    check_eq(#W.rows.instances, 1, 'only the whole entry')
end)

test('window: the button closes it, Escape closes it, and Escape does nothing when it is closed', function()
    local W = scene()
    load_ui(W)
    check_eq(escape(W), false, 'Escape with the window closed is not consumed')
    click(W)
    check_eq(Controls.Window.hidden, false, 'open')
    check_eq(escape(W), true, 'Escape consumed')
    check_eq(Controls.Window.hidden, true, 'closed by Escape')
    click(W)
    click(W)
    check_eq(Controls.Window.hidden, true, 'closed by the button')
    click(W)
    Controls.CloseButton.callbacks.click()
    check_eq(Controls.Window.hidden, true, 'closed by the close button')
end)

test('window: another partial screen closes it, and opening it closes the others', function()
    local W = scene()
    W.paths['/InGame/CityStates'] = control('CityStates')
    W.paths['/InGame/CityStates'].hidden = false
    load_ui(W)
    click(W)
    check_eq(W.luaCalls.PartialScreenHooks_CloseAllExcept[1], 'TsoDTL_Ledger', 'asks the others to close, naming itself')
    check_eq(Controls.Window.hidden, false, 'it stays open')
    LuaEvents.PartialScreenHooks_CloseAllExcept('WorldRankings')
    check_eq(Controls.Window.hidden, true, 'closed when another screen is kept')
    click(W)
    LuaEvents.PartialScreenHooks_OpenCityStates()
    check_eq(Controls.Window.hidden, true, 'closed when another screen opens')
end)

test('window: it reads only; no request leaves except the count', function()
    local W, me = scene()
    load_ui(W)
    W.update()
    W.requests = {}
    click(W)
    click(W)
    check_eq(#W.requests, 0, 'opening and closing sends nothing')
end)
