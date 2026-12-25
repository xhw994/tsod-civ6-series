-- Talronde Ledger (UI): the Mithril Ledger / Suspension Workshop window, its entry at the end of the Launch Bar, and the Great Work, Relic and Artifact count.
-- The window is read-only. The count is the one thing the UI works out for the rules: Gameplay cannot read Great Work slots, so this script sends each
-- foreign city's counts through PlayerOperations.EXECUTE_SCRIPT (TSOD_TALRONDE_SYNC_LEDGER) and Scripts/TsoDTL_Mithril.lua re-validates and stores them.
include('InstanceManager')
include('TsoDTL_UI')

local T, U, GetNum, LookUp = TsoDTL, TsoDTL.UI, TsoDTL.GetNum, TsoDTL.UI.LookUp
local Log, _, Register = T.Kit('Ledger UI')
local EVENT_SYNC = 'TSOD_TALRONDE_SYNC_LEDGER'
local SCREEN_NAME = 'TsoDTL_Ledger'     -- the name given to PartialScreenHooks_CloseAllExcept
-- What the official RealizeBacking adds to the stack width for each of the Launch Bar's backing controls.
local BACKING_EXTRA = { LaunchBacking = 116, LaunchBackingTile = -20, LaunchBarDropShadow = 0 }
-- Partial screens PartialScreenHooks.lua checks and the events that open them.
local OTHER_SCREENS = { 'WorldRankings', 'CityStates', 'TradeOverview', 'EspionageOverview', 'EraProgressPanel' }
local OPEN_EVENTS = { 'PartialScreenHooks_OpenWorldRankings', 'PartialScreenHooks_OpenWorldRankingsCulture', 'PartialScreenHooks_OpenCityStates',
    'PartialScreenHooks_OpenTradeOverview', 'PartialScreenHooks_OpenEspionage', 'PartialScreenHooks_OpenEraProgressPanel',
    'PartialScreenHooks_OpenReportsList' }
local MAX_SENDS_PER_UPDATE = 8          -- requests sent in one frame
local MAX_LOGS_PER_EVENT = 5            -- lines per event name in Lua.log, enough to show that it fires and with what

-- Labels of the window that show one number: control -> player property.
local NUMBER_LABELS = {
    VaultsValue = 'TSOD_TALRONDE_BRANCH_VAULTS', SharesValue = 'TSOD_TALRONDE_BRANCH_SHARES', OpenCountValue = 'TSOD_TALRONDE_BRANCH_OPEN',
    EggStockValue = 'TSOD_TALRONDE_EGGS', DebtCountValue = 'TSOD_TALRONDE_DEBTS',
}
-- Branch state codes of the summary entries, as in Scripts/TsoDTL_Mithril.lua.
local STATE_TEXT = { [0] = 'LOC_TSOD_TALRONDE_LEDGER_STATE_ACTIVE', 'LOC_TSOD_TALRONDE_LEDGER_STATE_WAR', 'LOC_TSOD_TALRONDE_LEDGER_STATE_RITE' }
-- The counts of a city: request parameter -> city property with the stored count, and the object types that do not count as Great Works.
local STORED = { GW = 'TSOD_TALRONDE_LEDGER_GW', Relic = 'TSOD_TALRONDE_LEDGER_RELIC', Artifact = 'TSOD_TALRONDE_LEDGER_ARTIFACT' }
local COUNT_OF = { GREATWORKOBJECT_RELIC = 'Relic', GREATWORKOBJECT_ARTIFACT = 'Artifact' }

local m_BranchRows = InstanceManager:new('BranchRow', 'Row', Controls.BranchStack)
local m_SlotBuildings = nil
local m_Open = false
local m_WindowMoved = false
local m_Placed = false
local m_BarWidth = 0
local m_Dirty = {}            -- "owner:city" -> { owner, city }: cities whose counts are recomputed on the next update
local m_FullPending = true
local m_Sent = {}             -- "owner:city" -> last request this turn, "turn:gw:relic:artifact"
local m_StampTurn = -1        -- the turn a request that stamps LEDGER_TURN last went out; a city report stamps it too
local m_LogCount = {}

-- ---------------------------------------------------------------- the entry in the Launch Bar

-- Widens the backing controls to the stack and tells the contexts that follow the bar, as the official RealizeBacking does.
local function ResizeLaunchBar(stack)
    stack:CalculateSize()
    local width = stack:GetSizeX()
    for name, extra in pairs(BACKING_EXTRA) do
        local control = LookUp('/InGame/LaunchBar/' .. name)
        if control ~= nil then control:SetSizeX(width + extra) end
    end
    local ok, err = pcall(function() LuaEvents.LaunchBar_Resize(width) end)
    if not ok then Log('LaunchBar_Resize not raised: ' .. tostring(err)) end
end

local function InStack()
    return T.Try(false, function()
        local parent = Controls.LedgerButton:GetParent()
        return parent ~= nil and parent:GetID() == 'ButtonStack'
    end)
end

-- Puts the button and its pip at the end of the Launch Bar's stack; without the stack the button goes under the HUD, at the right end of the bar.
-- Shown only to a Talronde local player, and only once it is placed. Safe to call at any time and any number of times.
local function PlaceEntry()
    -- An added in-game context starts hidden, and a hidden context gets no input (Escape) and no update.
    ContextPtr:SetHide(false)
    local button, pip, stack, hud = Controls.LedgerButton, Controls.LedgerPip, LookUp('/InGame/LaunchBar/ButtonStack'), LookUp('/InGame/HUD')
    if stack ~= nil and not InStack() then
        button:ChangeParent(stack)
        pip:ChangeParent(stack)
        Log('entry moved into the Launch Bar')
    elseif stack == nil and hud ~= nil and not m_Placed then
        button:ChangeParent(hud)
        button:SetAnchor('L,T')
        Log('Launch Bar stack not found, entry moved under the HUD')
    end
    local found = stack ~= nil or hud ~= nil
    local show = found and U.LocalTalronde() ~= nil
    m_Placed = m_Placed or found
    button:SetHide(not show)
    pip:SetHide(not show or stack == nil)
    if stack ~= nil then
        ResizeLaunchBar(stack)
    elseif hud ~= nil then
        button:SetOffsetVal(m_BarWidth, 34)
    end
end

-- Fallback placement follows the bar's width.
local function OnLaunchBarResized(width)
    m_BarWidth = width
    if m_Placed and not InStack() then Controls.LedgerButton:SetOffsetVal(width, 34) end
end

-- ---------------------------------------------------------------- the window

local function GoldText(milli)
    local text = string.format('%.2f', milli / 1000):gsub('%.?0+$', '')
    return Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE', text)
end

local function CityLabel(ownerID, cityID)
    local owner, config = Players[ownerID], PlayerConfigurations[ownerID]
    local city = owner ~= nil and owner:GetCities():FindID(cityID) or nil
    return Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_ROW', city ~= nil and Locale.Lookup(city:GetName()) or '?',
        config ~= nil and Locale.Lookup(config:GetCivilizationShortDescription()) or '?')
end

-- One row for each whole entry of the branch summary: owner, city, state, fee in thousandths, then the five item counts.
-- The total is of the active branches.
local function FillBranches(player)
    m_BranchRows:ResetInstances()
    local rows, total = 0, 0
    local summary = player ~= nil and player:GetProperty('TSOD_TALRONDE_BRANCH_SUMMARY') or ''
    for entry in summary:gmatch('[^;]+') do
        local field = U.Numbers(entry)
        if #field >= 9 then
            local instance, state, fee = m_BranchRows:GetInstance(), field[3], field[4]
            instance.RowName:SetText(CityLabel(field[1], field[2]))
            instance.RowName:SetToolTipString(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_ITEMS', field[5], field[6], field[7], field[8], field[9]))
            instance.RowState:SetText(Locale.Lookup(STATE_TEXT[state] or STATE_TEXT[0]))
            instance.RowFee:SetText(GoldText(fee))
            rows = rows + 1
            if state == 0 then total = total + fee end
        end
    end
    Controls.NoBranchLabel:SetHide(rows > 0)
    Controls.BranchScroll:SetHide(rows == 0)
    Controls.BranchStack:CalculateSize()
    Controls.BranchScroll:CalculateInternalSize()
    Controls.FeeTotalValue:SetText(GoldText(total))
end

local function Refresh()
    local player, turn = U.LocalTalronde(), Game.GetCurrentGameTurn()
    for label, key in pairs(NUMBER_LABELS) do Controls[label]:SetText(tostring(GetNum(player, key))) end
    Controls.OpenCostValue:SetText(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE', tostring(GetNum(player, 'TSOD_TALRONDE_BRANCH_COST'))))
    FillBranches(player)
    local syncTurn = GetNum(player, 'TSOD_TALRONDE_LEDGER_TURN')
    Controls.SyncLabel:SetText(syncTurn > 0 and Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_SYNC_TURN', syncTurn)
        or Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_SYNC_NONE'))
    Controls.EggHatchValue:SetText(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_PROGRESS',
        GetNum(player, 'TSOD_TALRONDE_HATCH'), GetNum(player, 'TSOD_TALRONDE_HATCH_NEED')))
    local auto = GetNum(player, 'TSOD_TALRONDE_AUTO_CLAIM') == 1
    Controls.EggAutoValue:SetText(Locale.Lookup(auto and 'LOC_TSOD_TALRONDE_LEDGER_ON' or 'LOC_TSOD_TALRONDE_LEDGER_OFF'))
    Controls.PausedLabel:SetHide(GetNum(player, 'TSOD_TALRONDE_RITE_STATE') ~= 1)
    local untilTurn, readyTurn = GetNum(player, 'TSOD_TALRONDE_STIM_UNTIL'), GetNum(player, 'TSOD_TALRONDE_STIM_READY')
    local stim = Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_STIM_READY')
    if untilTurn > turn then
        stim = Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_STIM_ACTIVE', untilTurn)
    elseif readyTurn > turn then
        stim = Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_STIM_COOLDOWN', readyTurn)
    end
    Controls.StimValue:SetText(player ~= nil and stim or '')
end

local function CloseWindow()
    if not m_Open then return end
    m_Open = false
    Controls.Window:SetHide(true)
    UI.PlaySound('CityStates_Panel_Close')
end

-- Same test PartialScreenHooks.lua uses before it asks the other partial screens to close.
local function IsOtherScreenOpen()
    for _, name in ipairs(OTHER_SCREENS) do
        local screen = LookUp('/InGame/' .. name) or LookUp('/InGame/AdditionalUserInterfaces/' .. name)
        if screen ~= nil and not screen:IsHidden() then return true end
    end
    return false
end

local function OnLedgerClicked()
    if m_Open then return CloseWindow() end
    for _, path in ipairs({ '/InGame/ReportsList', '/InGame/PartialScreens/ReportsList' }) do
        local list = LookUp(path)
        if list ~= nil then list:SetHide(true) end
    end
    if IsOtherScreenOpen() then LuaEvents.PartialScreenHooks_CloseAllExcept(SCREEN_NAME) end
    -- Under PartialScreens the window is hidden with the HUD during diplomacy and popups, as the official partial screens are.
    local screens = LookUp('/InGame/PartialScreens')
    if screens == nil and not m_WindowMoved then
        Log('PartialScreens container not found, the window stays in its own context')
    elseif not m_WindowMoved then
        Controls.Window:ChangeParent(screens)
        m_WindowMoved = true
    end
    Refresh()
    m_Open = true
    Controls.Window:SetHide(false)
    UI.PlaySound('CityStates_Panel_Open')
end

local function OnInput(input)
    local escape = m_Open and input:GetMessageType() == KeyEvents.KeyUp and input:GetKey() == Keys.VK_ESCAPE
    if escape then CloseWindow() end
    return escape
end

-- ---------------------------------------------------------------- Great Work, Relic and Artifact count

-- Indexes of the buildings that have Great Work slots, from the rows that give slots.
local function SlotBuildings()
    if m_SlotBuildings == nil then
        m_SlotBuildings = {}
        for row in GameInfo.Building_GreatWorks() do
            local building = GameInfo.Buildings[row.BuildingType]
            if building ~= nil then m_SlotBuildings[building.Index] = true end
        end
    end
    return m_SlotBuildings
end

-- What the slots of a city's buildings hold, by the names of STORED; nil when the city cannot be read.
local function CountCity(city)
    return T.Try(nil, function()
        local buildings, counts = city:GetBuildings(), { GW = 0, Relic = 0, Artifact = 0 }
        for index in pairs(SlotBuildings()) do
            local slots = buildings:HasBuilding(index) and buildings:GetNumGreatWorkSlots(index) or 0
            for slot = 0, slots - 1 do
                local work = buildings:GetGreatWorkInSlot(index, slot)
                if work ~= nil and work >= 0 then
                    local row = GameInfo.GreatWorks[buildings:GetGreatWorkTypeFromIndex(work)]
                    local name = row ~= nil and COUNT_OF[row.GreatWorkObjectType] or 'GW'
                    counts[name] = counts[name] + 1
                end
            end
        end
        return counts
    end)
end

local function DiffersFromStored(city, counts)
    for name, key in pairs(STORED) do
        if counts[name] ~= GetNum(city, key) then return true end
    end
    return false
end

-- A city is read only when the local player has seen its plot: an unseen city would read as empty and wipe a stored count.
local function IsReadable(city)
    return T.Try(true, function()
        local visibility = PlayersVisibility[Game.GetLocalPlayer()]
        return visibility == nil or visibility:IsRevealed(city:GetX(), city:GetY()) == true
    end)
end

local function MarkCity(ownerID, cityID)
    if ownerID ~= nil and cityID ~= nil and ownerID >= 0 and not T.IsTalrondeCiv(ownerID) then
        m_Dirty[ownerID .. ':' .. cityID] = { owner = ownerID, city = cityID }
    end
end

local function MarkCityAt(x, y)
    local city = T.Try(nil, function() return CityManager.GetCityAt(x, y) end)
    if city ~= nil then MarkCity(city:GetOwner(), city:GetID()) end
end

local function MarkAll()
    m_FullPending = true
end

local function MarkEveryCity()
    m_FullPending = false
    for _, id in ipairs(PlayerManager.GetAliveIDs()) do
        if Players[id] ~= nil and not Players[id]:IsBarbarian() then
            for _, city in Players[id]:GetCities():Members() do MarkCity(id, city:GetID()) end
        end
    end
end

-- Sends the cities whose count differs from the stored table. At most once per turn and value; the request is honored on the sender's active turn only.
-- A finished pass that sent no city this turn still asks Gameplay to stamp the turn, so a table that never changes (all zero) shows as synced.
local function Flush()
    if m_FullPending then MarkEveryCity() end
    local sent, turn = 0, Game.GetCurrentGameTurn()
    for key, mark in pairs(m_Dirty) do
        if sent >= MAX_SENDS_PER_UPDATE then return end
        m_Dirty[key] = nil
        local owner = Players[mark.owner]
        local city = owner ~= nil and owner:GetCities():FindID(mark.city) or nil
        local counts = city ~= nil and IsReadable(city) and CountCity(city) or nil
        local stamp = counts ~= nil and table.concat({ turn, counts.GW, counts.Relic, counts.Artifact }, ':') or nil
        if counts ~= nil and DiffersFromStored(city, counts) and m_Sent[key] ~= stamp then
            m_Sent[key] = stamp
            counts.CityOwner, counts.CityID = city:GetOwner(), city:GetID()
            U.RequestPlayer(EVENT_SYNC, counts)
            m_StampTurn = turn
            sent = sent + 1
        end
    end
    if m_StampTurn ~= turn then
        m_StampTurn = turn
        U.RequestPlayer(EVENT_SYNC, { Stamp = 1 })
    end
end

local function SenderReady()
    local playerID = Game.GetLocalPlayer()
    local player = playerID ~= nil and playerID >= 0 and Players[playerID] or nil
    return player ~= nil and player:IsHuman() and player:IsTurnActive() and #T.MajorIDs(T.IsTalrondeCiv) > 0
end

local function OnUpdate()
    if (m_FullPending or next(m_Dirty) ~= nil) and SenderReady() then Flush() end
end

-- ---------------------------------------------------------------- events

-- One line per event for the first few firings, with its first arguments: Lua.log then shows which events exist and when they fire.
local function LogEvent(name, argumentCount, ...)
    m_LogCount[name] = (m_LogCount[name] or 0) + 1
    if m_LogCount[name] > MAX_LOGS_PER_EVENT then return end
    local parts = {}
    for index, value in ipairs({ ... }) do
        if index <= argumentCount then parts[index] = tostring(value) end
    end
    Log('event ' .. name .. '(' .. table.concat(parts, ', ') .. ')')
end

-- Events that change a count: name, how many arguments the log line shows, what is counted again, and the name in the log when it is another event's.
local COUNT_EVENTS = {
    { 'GreatWorkCreated', 6, function(_, _, x, y) MarkCityAt(x, y) end },               -- player, unit, x, y, building, Great Work
    { 'GreatWorkMoved', 6, function(fromOwner, fromCity, toOwner, toCity)               -- and building, Great Work type
        MarkCity(fromOwner, fromCity)
        MarkCity(toOwner, toCity)
    end },
    { 'UnitArtifactChanged', 2, MarkAll },
    { 'CityOccupationChanged', 2, MarkCity },
    { 'CityTransfered', 2, MarkCity },
    { 'CityInitialized', 4, MarkCity, 'CityAddedToMap' },
    { 'CityAddedToMap', 4, MarkCity },
    { 'BuildingAddedToMap', 2, MarkCityAt },
    { 'BuildingRemovedFromMap', 2, MarkCityAt },
}

local function PlaceAndMarkAll()
    PlaceEntry()
    MarkAll()
end

ContextPtr:SetInputHandler(OnInput, true)
ContextPtr:SetUpdate(OnUpdate)
Controls.LedgerButton:RegisterCallback(Mouse.eLClick, OnLedgerClicked)
Controls.LedgerButton:SetToolTipString(U.Paragraphs(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_BUTTON_NAME'),
    Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_BUTTON_DESCRIPTION')))
Controls.CloseButton:RegisterCallback(Mouse.eLClick, CloseWindow)

-- All contexts exist at LoadScreenClose; moving the entry earlier could put it before the bar's own buttons.
Register(Events, 'LoadScreenClose', PlaceEntry)
Register(Events, 'LoadGameViewStateDone', PlaceAndMarkAll)
Register(Events, 'LocalPlayerChanged', function()
    CloseWindow()
    PlaceAndMarkAll()
end)
Register(Events, 'LocalPlayerTurnBegin', function()
    PlaceAndMarkAll()
    if m_Open then Refresh() end
end)
Register(Events, 'PlayerTurnActivated', function(playerID)
    if playerID == Game.GetLocalPlayer() then MarkAll() end
end)
for _, row in ipairs(COUNT_EVENTS) do
    local name, argumentCount, Mark, logName = row[1], row[2], row[3], row[4] or row[1]
    Register(Events, name, function(...)
        LogEvent(logName, argumentCount, ...)
        Mark(...)
    end)
end
Register(LuaEvents, 'LaunchBar_Resize', OnLaunchBarResized)
Register(LuaEvents, 'PartialScreenHooks_CloseAllExcept', function(screenToKeep)
    if screenToKeep ~= SCREEN_NAME then CloseWindow() end
end)
for _, name in ipairs(OPEN_EVENTS) do Register(LuaEvents, name, CloseWindow) end
Log('ready')
