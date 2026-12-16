-- Talronde Ledger (UI): the Mithril Ledger / Suspension Workshop window, its entry at the end of the Launch Bar, and the Great Work, Relic and Artifact count.
-- The window is read-only. The count is the one thing the UI works out for the rules: Gameplay cannot read Great Work slots, so this script sends each
-- foreign city's counts through PlayerOperations.EXECUTE_SCRIPT (TSOD_TALRONDE_SYNC_LEDGER) and Scripts/TsoDTL_Mithril.lua re-validates and stores them.
include('InstanceManager')

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local EVENT_SYNC = 'TSOD_TALRONDE_SYNC_LEDGER'
local SCREEN_NAME = 'TsoDTL_Ledger'     -- the name given to PartialScreenHooks_CloseAllExcept
local LAUNCHBAR_STACK = '/InGame/LaunchBar/ButtonStack'
local LAUNCHBAR_BACKING = { '/InGame/LaunchBar/LaunchBacking', '/InGame/LaunchBar/LaunchBackingTile', '/InGame/LaunchBar/LaunchBarDropShadow' }
local BACKING_EXTRA = { 116, -20, 0 }   -- what the official RealizeBacking adds to the stack width for each of the three
local HUD_PATH = '/InGame/HUD'
local PARTIAL_SCREENS_PATH = '/InGame/PartialScreens'
local LIST_PATHS = { '/InGame/ReportsList', '/InGame/PartialScreens/ReportsList' }
-- Partial screens PartialScreenHooks.lua checks and the events that open them.
local OTHER_SCREENS = { 'WorldRankings', 'CityStates', 'TradeOverview', 'EspionageOverview', 'EraProgressPanel' }
local OPEN_EVENTS = { 'PartialScreenHooks_OpenWorldRankings', 'PartialScreenHooks_OpenWorldRankingsCulture', 'PartialScreenHooks_OpenCityStates',
    'PartialScreenHooks_OpenTradeOverview', 'PartialScreenHooks_OpenEspionage', 'PartialScreenHooks_OpenEraProgressPanel',
    'PartialScreenHooks_OpenReportsList' }
local MAX_SENDS_PER_UPDATE = 8          -- requests sent in one frame
local MAX_LOGS_PER_EVENT = 5            -- lines per event name in Lua.log, enough to show that it fires and with what

local KEY_SHARES = 'TSOD_TALRONDE_BRANCH_SHARES'
local KEY_VAULTS = 'TSOD_TALRONDE_BRANCH_VAULTS'
local KEY_OPEN = 'TSOD_TALRONDE_BRANCH_OPEN'
local KEY_COST = 'TSOD_TALRONDE_BRANCH_COST'
local KEY_SUMMARY = 'TSOD_TALRONDE_BRANCH_SUMMARY'
local KEY_LEDGER_TURN = 'TSOD_TALRONDE_LEDGER_TURN'
local KEY_LEDGER_GW = 'TSOD_TALRONDE_LEDGER_GW'
local KEY_LEDGER_RELIC = 'TSOD_TALRONDE_LEDGER_RELIC'
local KEY_LEDGER_ARTIFACT = 'TSOD_TALRONDE_LEDGER_ARTIFACT'
local KEY_RITE_STATE = 'TSOD_TALRONDE_RITE_STATE'
local KEY_EGGS = 'TSOD_TALRONDE_EGGS'
local KEY_HATCH = 'TSOD_TALRONDE_HATCH'
local KEY_HATCH_NEED = 'TSOD_TALRONDE_HATCH_NEED'
local KEY_AUTO_CLAIM = 'TSOD_TALRONDE_AUTO_CLAIM'
local KEY_STIM_UNTIL = 'TSOD_TALRONDE_STIM_UNTIL'
local KEY_STIM_READY = 'TSOD_TALRONDE_STIM_READY'
local KEY_DEBTS = 'TSOD_TALRONDE_DEBTS'

-- Branch state codes of the summary entries, as in Scripts/TsoDTL_Mithril.lua.
local STATE_TEXT = { [0] = 'LOC_TSOD_TALRONDE_LEDGER_STATE_ACTIVE', [1] = 'LOC_TSOD_TALRONDE_LEDGER_STATE_WAR', [2] = 'LOC_TSOD_TALRONDE_LEDGER_STATE_RITE' }

local m_TalrondeCivs = {}
local m_SlotBuildings = nil
local m_BranchRows = nil
local m_Open = false
local m_WindowMoved = false
local m_Placed = false
local m_BarWidth = 0
local m_Dirty = {}            -- "owner:city" -> { owner, city }: cities whose counts are recomputed on the next update
local m_FullPending = true
local m_Sent = {}             -- "owner:city" -> last request this turn, "turn:gw:relic:artifact"
local m_StampTurn = -1        -- the turn a request that stamps LEDGER_TURN last went out; a city report stamps it too
local m_LogCount = {}

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Ledger UI: ' .. (tostring(text):gsub('%%', '%%%%')))
end

-- One line per event for the first few firings: Lua.log then shows which events exist and when they fire.
local function LogEvent(name, ...)
    m_LogCount[name] = (m_LogCount[name] or 0) + 1
    if m_LogCount[name] <= MAX_LOGS_PER_EVENT then
        local parts = {}
        for _, value in ipairs({ ... }) do
            table.insert(parts, tostring(value))
        end
        Log('event ' .. name .. '(' .. table.concat(parts, ', ') .. ')')
    end
end

local function GetNum(object, key)
    local value = object ~= nil and object:GetProperty(key) or nil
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

local function AnyTalronde()
    for _, id in ipairs(PlayerManager.GetAliveMajorIDs()) do
        if IsTalrondeID(id) then
            return true
        end
    end
    return false
end

-- ---------------------------------------------------------------- the entry in the Launch Bar

local function LookUp(path)
    return ContextPtr:LookUpControl(path)
end

-- Widens the three backing controls to the stack and tells the contexts that follow the bar, as the official RealizeBacking does.
local function ResizeLaunchBar()
    local stack = LookUp(LAUNCHBAR_STACK)
    if stack == nil then
        return nil
    end
    stack:CalculateSize()
    local width = stack:GetSizeX()
    for index, path in ipairs(LAUNCHBAR_BACKING) do
        local control = LookUp(path)
        if control ~= nil then
            control:SetSizeX(width + BACKING_EXTRA[index])
        end
    end
    local ok, err = pcall(function() LuaEvents.LaunchBar_Resize(width) end)
    if not ok then
        Log('LaunchBar_Resize not raised: ' .. tostring(err))
    end
    return width
end

local function InStack()
    local ok, inStack = pcall(function()
        local parent = Controls.LedgerButton:GetParent()
        return parent ~= nil and parent:GetID() == 'ButtonStack'
    end)
    return ok and inStack == true
end

-- Puts the button and its pip at the end of the Launch Bar's stack. Without the stack the button goes under the HUD, at the right end of the bar.
-- Safe to call at any time and any number of times.
local function PlaceEntry()
    local stack = LookUp(LAUNCHBAR_STACK)
    if stack ~= nil then
        if not InStack() then
            Controls.LedgerButton:ChangeParent(stack)
            Controls.LedgerPip:ChangeParent(stack)
            Log('entry moved into the Launch Bar')
        end
        m_Placed = true
        return 'stack'
    end
    local hud = LookUp(HUD_PATH)
    if hud ~= nil and not m_Placed then
        Controls.LedgerButton:ChangeParent(hud)
        Controls.LedgerButton:SetAnchor('L,T')
        m_Placed = true
        Log('Launch Bar stack not found, entry moved under the HUD')
    end
    return hud ~= nil and 'hud' or nil
end

-- Shown only to a Talronde local player, and only once it sits in the bar.
local function ApplyVisibility()
    -- An added in-game context starts hidden, and a hidden context gets no input (Escape) and no update.
    ContextPtr:SetHide(false)
    local where = PlaceEntry()
    local show = where ~= nil and LocalTalronde() ~= nil
    Controls.LedgerButton:SetHide(not show)
    Controls.LedgerPip:SetHide(not (show and where == 'stack'))
    if where == 'stack' then
        ResizeLaunchBar()
    elseif where == 'hud' then
        Controls.LedgerButton:SetOffsetVal(m_BarWidth, 34)
    end
end

-- Fallback placement follows the bar's width.
local function OnLaunchBarResized(width)
    m_BarWidth = width
    if m_Placed and not InStack() then
        Controls.LedgerButton:SetOffsetVal(width, 34)
    end
end

-- ---------------------------------------------------------------- the window

local function FormatGold(milli)
    local text = string.format('%.2f', (tonumber(milli) or 0) / 1000)
    return (text:gsub('%.?0+$', ''))
end

-- Entries of the branch summary: owner, city, state, fee in thousandths, then the five item counts.
local function ParseSummary(player)
    local rows = {}
    local text = player ~= nil and player:GetProperty(KEY_SUMMARY) or nil
    if type(text) == 'string' then
        for entry in text:gmatch('[^;]+') do
            local fields = {}
            for number in entry:gmatch('%-?%d+') do
                table.insert(fields, tonumber(number))
            end
            if #fields >= 9 then
                table.insert(rows, { owner = fields[1], city = fields[2], state = fields[3], fee = fields[4],
                    ww = fields[5], nw = fields[6], gw = fields[7], relic = fields[8], artifact = fields[9] })
            end
        end
    end
    return rows
end

local function CityLabel(row)
    local owner = Players[row.owner]
    local city = owner ~= nil and owner:GetCities():FindID(row.city) or nil
    local cityName = city ~= nil and Locale.Lookup(city:GetName()) or '?'
    local config = PlayerConfigurations[row.owner]
    local civName = config ~= nil and Locale.Lookup(config:GetCivilizationShortDescription()) or '?'
    return Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_ROW', cityName, civName)
end

local function Gold(milli)
    return Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE', FormatGold(milli))
end

local function FillBranches(player)
    m_BranchRows:ResetInstances()
    local rows = ParseSummary(player)
    local total = 0
    for _, row in ipairs(rows) do
        local instance = m_BranchRows:GetInstance()
        instance.RowName:SetText(CityLabel(row))
        instance.RowName:SetToolTipString(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_ITEMS', row.ww, row.nw, row.gw, row.relic, row.artifact))
        instance.RowState:SetText(Locale.Lookup(STATE_TEXT[row.state] or STATE_TEXT[0]))
        instance.RowFee:SetText(Gold(row.fee))
        if row.state == 0 then
            total = total + row.fee
        end
    end
    Controls.NoBranchLabel:SetHide(#rows > 0)
    Controls.BranchScroll:SetHide(#rows == 0)
    Controls.BranchStack:CalculateSize()
    Controls.BranchScroll:CalculateInternalSize()
    Controls.FeeTotalValue:SetText(Gold(total))
end

local function StimText(player)
    local turn = Game.GetCurrentGameTurn()
    local untilTurn, readyTurn = GetNum(player, KEY_STIM_UNTIL), GetNum(player, KEY_STIM_READY)
    if untilTurn > turn then
        return Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_STIM_ACTIVE', untilTurn)
    elseif readyTurn > turn then
        return Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_STIM_COOLDOWN', readyTurn)
    end
    return Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_STIM_READY')
end

local function Refresh()
    local player = LocalTalronde()
    Controls.VaultsValue:SetText(tostring(GetNum(player, KEY_VAULTS)))
    Controls.SharesValue:SetText(tostring(GetNum(player, KEY_SHARES)))
    Controls.OpenCountValue:SetText(tostring(GetNum(player, KEY_OPEN)))
    Controls.OpenCostValue:SetText(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_GOLD_VALUE', tostring(GetNum(player, KEY_COST))))
    FillBranches(player)
    local syncTurn = GetNum(player, KEY_LEDGER_TURN)
    Controls.SyncLabel:SetText(syncTurn > 0 and Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_SYNC_TURN', syncTurn)
        or Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_SYNC_NONE'))
    Controls.EggStockValue:SetText(tostring(GetNum(player, KEY_EGGS)))
    Controls.EggHatchValue:SetText(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_PROGRESS', GetNum(player, KEY_HATCH), GetNum(player, KEY_HATCH_NEED)))
    Controls.EggAutoValue:SetText(Locale.Lookup(GetNum(player, KEY_AUTO_CLAIM) == 1 and 'LOC_TSOD_TALRONDE_LEDGER_ON' or 'LOC_TSOD_TALRONDE_LEDGER_OFF'))
    Controls.PausedLabel:SetHide(GetNum(player, KEY_RITE_STATE) ~= 1)
    Controls.StimValue:SetText(player ~= nil and StimText(player) or '')
    Controls.DebtCountValue:SetText(tostring(GetNum(player, KEY_DEBTS)))
end

local function CloseWindow()
    if not m_Open then
        return
    end
    m_Open = false
    Controls.Window:SetHide(true)
    UI.PlaySound('CityStates_Panel_Close')
end

-- Same test PartialScreenHooks.lua uses before it asks the other partial screens to close.
local function IsOtherScreenOpen()
    for _, name in ipairs(OTHER_SCREENS) do
        local screen = LookUp('/InGame/' .. name) or LookUp('/InGame/AdditionalUserInterfaces/' .. name)
        if screen ~= nil and not screen:IsHidden() then
            return true
        end
    end
    return false
end

local function OpenWindow()
    -- Under PartialScreens the window is hidden with the HUD during diplomacy and popups, as the official partial screens are.
    if not m_WindowMoved then
        local screens = LookUp(PARTIAL_SCREENS_PATH)
        if screens ~= nil then
            Controls.Window:ChangeParent(screens)
            m_WindowMoved = true
        else
            Log('PartialScreens container not found, the window stays in its own context')
        end
    end
    Refresh()
    m_Open = true
    Controls.Window:SetHide(false)
    UI.PlaySound('CityStates_Panel_Open')
end

local function OnLedgerClicked()
    if m_Open then
        CloseWindow()
        return
    end
    for _, path in ipairs(LIST_PATHS) do
        local list = LookUp(path)
        if list ~= nil then
            list:SetHide(true)
        end
    end
    if IsOtherScreenOpen() then
        LuaEvents.PartialScreenHooks_CloseAllExcept(SCREEN_NAME)
    end
    OpenWindow()
end

local function OnCloseAllExcept(screenToKeep)
    if screenToKeep ~= SCREEN_NAME then
        CloseWindow()
    end
end

local function OnInput(input)
    if m_Open and input:GetMessageType() == KeyEvents.KeyUp and input:GetKey() == Keys.VK_ESCAPE then
        CloseWindow()
        return true
    end
    return false
end

-- ---------------------------------------------------------------- Great Work, Relic and Artifact count

-- Buildings that have Great Work slots, from the rows that give slots.
local function SlotBuildings()
    if m_SlotBuildings == nil then
        m_SlotBuildings = {}
        local seen = {}
        for row in GameInfo.Building_GreatWorks() do
            local building = GameInfo.Buildings[row.BuildingType]
            if building ~= nil and not seen[building.Index] then
                seen[building.Index] = true
                table.insert(m_SlotBuildings, building.Index)
            end
        end
    end
    return m_SlotBuildings
end

-- Great Works (every object type except Relic and Artifact), Relics and Artifacts held in the slots of a city's buildings; nil when the city cannot be read.
local function CountCity(city)
    local ok, gw, relic, artifact = pcall(function()
        local buildings = city:GetBuildings()
        local works, relics, artifacts = 0, 0, 0
        for _, index in ipairs(SlotBuildings()) do
            if buildings:HasBuilding(index) then
                for slot = 0, (buildings:GetNumGreatWorkSlots(index) or 0) - 1 do
                    local work = buildings:GetGreatWorkInSlot(index, slot)
                    if work ~= nil and work >= 0 then
                        local row = GameInfo.GreatWorks[buildings:GetGreatWorkTypeFromIndex(work)]
                        local object = row ~= nil and row.GreatWorkObjectType or nil
                        if object == 'GREATWORKOBJECT_RELIC' then
                            relics = relics + 1
                        elseif object == 'GREATWORKOBJECT_ARTIFACT' then
                            artifacts = artifacts + 1
                        else
                            works = works + 1
                        end
                    end
                end
            end
        end
        return works, relics, artifacts
    end)
    if not ok then
        return nil
    end
    return gw, relic, artifact
end

-- A city is read only when the local player has seen its plot: an unseen city would read as empty and wipe a stored count.
local function IsReadable(city)
    local ok, revealed = pcall(function()
        local visibility = PlayersVisibility[Game.GetLocalPlayer()]
        return visibility == nil or visibility:IsRevealed(city:GetX(), city:GetY())
    end)
    return not ok or revealed == true
end

local function MarkCity(ownerID, cityID)
    if ownerID ~= nil and cityID ~= nil and ownerID >= 0 and not IsTalrondeID(ownerID) then
        m_Dirty[ownerID .. ':' .. cityID] = { owner = ownerID, city = cityID }
    end
end

local function MarkCityAt(x, y)
    local ok, city = pcall(function() return CityManager.GetCityAt(x, y) end)
    if ok and city ~= nil then
        MarkCity(city:GetOwner(), city:GetID())
    end
end

local function MarkAll()
    m_FullPending = true
end

local function EnqueueAll()
    m_FullPending = false
    for _, id in ipairs(PlayerManager.GetAliveIDs()) do
        if not IsTalrondeID(id) and Players[id] ~= nil and not Players[id]:IsBarbarian() then
            for _, city in Players[id]:GetCities():Members() do
                MarkCity(id, city:GetID())
            end
        end
    end
end

local function SendCity(city, gw, relic, artifact)
    UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, {
        OnStart = EVENT_SYNC, CityOwner = city:GetOwner(), CityID = city:GetID(), GW = gw, Relic = relic, Artifact = artifact,
    })
end

-- A finished pass that sent no city still asks Gameplay to stamp the turn, so a table that never changes (all zero) shows as synced.
local function SendStamp()
    UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, { OnStart = EVENT_SYNC, Stamp = 1 })
end

-- Sends the cities whose count differs from the stored table. At most once per turn and value; the request is honored on the sender's active turn only.
-- When the queue is empty and nothing went out this turn, one stamp request follows.
local function Flush()
    if m_FullPending then
        EnqueueAll()
    end
    local sent, turn = 0, Game.GetCurrentGameTurn()
    for key, mark in pairs(m_Dirty) do
        if sent >= MAX_SENDS_PER_UPDATE then
            return
        end
        m_Dirty[key] = nil
        local owner = Players[mark.owner]
        local city = owner ~= nil and owner:GetCities():FindID(mark.city) or nil
        if city ~= nil and IsReadable(city) then
            local gw, relic, artifact = CountCity(city)
            if gw ~= nil and (gw ~= GetNum(city, KEY_LEDGER_GW) or relic ~= GetNum(city, KEY_LEDGER_RELIC) or artifact ~= GetNum(city, KEY_LEDGER_ARTIFACT)) then
                local stamp = table.concat({ turn, gw, relic, artifact }, ':')
                if m_Sent[key] ~= stamp then
                    m_Sent[key] = stamp
                    SendCity(city, gw, relic, artifact)
                    m_StampTurn = turn
                    sent = sent + 1
                end
            end
        end
    end
    if m_StampTurn ~= turn then
        m_StampTurn = turn
        SendStamp()
    end
end

local function SenderReady()
    local playerID = Game.GetLocalPlayer()
    local player = playerID ~= nil and playerID >= 0 and Players[playerID] or nil
    return player ~= nil and player:IsHuman() and player:IsTurnActive() and AnyTalronde()
end

local function OnUpdate()
    if SenderReady() and (m_FullPending or next(m_Dirty) ~= nil) then
        Flush()
    end
end

-- ---------------------------------------------------------------- events

local function OnLoadScreenClose()
    ApplyVisibility()
end

local function OnLocalPlayerChanged()
    CloseWindow()
    ApplyVisibility()
    MarkAll()
end

local function OnLocalPlayerTurnBegin()
    ApplyVisibility()
    MarkAll()
    if m_Open then
        Refresh()
    end
end

local function OnGameViewReady()
    ApplyVisibility()
    MarkAll()
end

local function OnGreatWorkCreated(playerID, unitID, x, y, buildingID, greatWorkID)
    LogEvent('GreatWorkCreated', playerID, unitID, x, y, buildingID, greatWorkID)
    MarkCityAt(x, y)
end

local function OnGreatWorkMoved(fromOwner, fromCity, toOwner, toCity, buildingID, greatWorkType)
    LogEvent('GreatWorkMoved', fromOwner, fromCity, toOwner, toCity, buildingID, greatWorkType)
    MarkCity(fromOwner, fromCity)
    MarkCity(toOwner, toCity)
end

local function OnArtifactChanged(playerID, unitID)
    LogEvent('UnitArtifactChanged', playerID, unitID)
    MarkAll()
end

local function OnCityChanged(name)
    return function(playerID, cityID)
        LogEvent(name, playerID, cityID)
        MarkCity(playerID, cityID)
    end
end

local function OnCityAdded(playerID, cityID, x, y)
    LogEvent('CityAddedToMap', playerID, cityID, x, y)
    MarkCity(playerID, cityID)
end

local function OnBuildingChanged(name)
    return function(x, y)
        LogEvent(name, x, y)
        MarkCityAt(x, y)
    end
end

local function OnPlayerTurnActivated(playerID)
    if playerID == Game.GetLocalPlayer() then
        MarkAll()
    end
end

-- One missing event must not stop the others from registering.
local function Subscribe(owner, name, handler)
    local ok, err = pcall(function() owner[name].Add(handler) end)
    if not ok then
        Log('event ' .. name .. ' not available: ' .. tostring(err))
    end
end

local function CollectData()
    for row in GameInfo.CivilizationTraits() do
        if row.TraitType == TRAIT_CIV then
            m_TalrondeCivs[row.CivilizationType] = true
        end
    end
end

local function Initialize()
    CollectData()
    m_BranchRows = InstanceManager:new('BranchRow', 'Row', Controls.BranchStack)
    ContextPtr:SetInputHandler(OnInput, true)
    ContextPtr:SetUpdate(OnUpdate)
    Controls.LedgerButton:RegisterCallback(Mouse.eLClick, OnLedgerClicked)
    Controls.LedgerButton:SetToolTipString(Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_BUTTON_NAME') .. '[NEWLINE][NEWLINE]'
        .. Locale.Lookup('LOC_TSOD_TALRONDE_LEDGER_BUTTON_DESCRIPTION'))
    Controls.CloseButton:RegisterCallback(Mouse.eLClick, CloseWindow)

    -- All contexts exist at LoadScreenClose; moving the entry earlier could put it before the bar's own buttons.
    Subscribe(Events, 'LoadScreenClose', OnLoadScreenClose)
    Subscribe(Events, 'LoadGameViewStateDone', OnGameViewReady)
    Subscribe(Events, 'LocalPlayerChanged', OnLocalPlayerChanged)
    Subscribe(Events, 'LocalPlayerTurnBegin', OnLocalPlayerTurnBegin)
    Subscribe(Events, 'PlayerTurnActivated', OnPlayerTurnActivated)
    Subscribe(Events, 'GreatWorkCreated', OnGreatWorkCreated)
    Subscribe(Events, 'GreatWorkMoved', OnGreatWorkMoved)
    Subscribe(Events, 'UnitArtifactChanged', OnArtifactChanged)
    Subscribe(Events, 'CityOccupationChanged', OnCityChanged('CityOccupationChanged'))
    Subscribe(Events, 'CityTransfered', OnCityChanged('CityTransfered'))
    Subscribe(Events, 'CityInitialized', OnCityAdded)
    Subscribe(Events, 'CityAddedToMap', OnCityAdded)
    Subscribe(Events, 'BuildingAddedToMap', OnBuildingChanged('BuildingAddedToMap'))
    Subscribe(Events, 'BuildingRemovedFromMap', OnBuildingChanged('BuildingRemovedFromMap'))
    Subscribe(LuaEvents, 'LaunchBar_Resize', OnLaunchBarResized)
    Subscribe(LuaEvents, 'PartialScreenHooks_CloseAllExcept', OnCloseAllExcept)
    for _, name in ipairs(OPEN_EVENTS) do
        Subscribe(LuaEvents, name, CloseWindow)
    end
    Log('ready')
end

Initialize()
