-- Talronde Heragor launch (UI): Gameplay cannot put a project into a build queue, so this queues the launch project for the local Heragor player and then
-- asks Gameplay to finish it. Scripts/TsoDTL_Heragor.lua says what to queue and where.
-- Request parameters follow ProductionPanel.lua (GetBuildInsertMode) and ProductionHelper.lua (SwapQueueItem, MAX_QUEUE_SIZE).
include('TsoDTL_UI')

local T, U = TsoDTL, TsoDTL.UI
local Log = T.Kit('HeragorLaunch')
local QUEUE_LIMIT = 7          -- entries behind the current production

-- The game turn each request was last sent on. Behind a popup the end-turn requests pile up LocalPlayerTurnBegin events that arrive in one go, before any
-- build request is applied and while the queue still reads as before. Only a later game turn shows that a request left no trace.
local m_SentOn = {}

local function FirstThisTurn(key)
    local turn = Game.GetCurrentGameTurn()
    local first = m_SentOn[key] ~= turn
    m_SentOn[key] = turn
    return first
end

-- City and project row of the local Heragor player's pending launch, or nil. Gameplay publishes the project as '' while the city cannot take it.
local function Pending()
    local playerID = Game.GetLocalPlayer()
    if playerID == nil or playerID < 0 or not T.HasLeader(playerID, 'LEADER_TSOD_TALRONDE_HERAGOR') then return nil end
    local player = Players[playerID]
    local name, cityID = player:GetProperty('TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT') or '', player:GetProperty('TSOD_TALRONDE_HERAGOR_LAUNCH_CITY')
    if T.GetNum(player, 'TSOD_TALRONDE_HERAGOR_LAUNCH') ~= 1 or name == '' or cityID == nil then return nil end
    local project, city = GameInfo.Projects[name], player:GetCities():FindID(cityID)
    -- The completion can reach this context before Gameplay has set the launch state to done.
    if project == nil or city == nil or player:GetStats():GetNumProjectsAdvanced(project.Index) > 0 then return nil end
    return city, project
end

-- The queue slot of the project behind the current production, or nil. The engine accepts more entries than the panel does, so the whole queue is read.
local function QueueSlot(queue, project)
    for slot = 1, math.max(QUEUE_LIMIT, queue:GetSize() - 1) do
        local entry = queue:GetAt(slot)
        local row = entry ~= nil and entry.Directive == CityProductionDirectives.PROJECT and GameInfo.Projects[entry.ProjectType] or nil
        if row ~= nil and row.ProjectType == project.ProjectType then return slot end
    end
    return nil
end

local function Request(city, mode, parameters)
    parameters[CityOperationTypes.PARAM_INSERT_MODE] = mode
    CityManager.RequestOperation(city, CityOperationTypes.BUILD, parameters)
end

-- An empty queue takes the single-slot request, else the project is appended; a full queue replaces its last entry, as ProductionPanel does.
local function AddProject(city, queue, project)
    local parameters = { [CityOperationTypes.PARAM_PROJECT_TYPE] = project.Hash }
    local size, mode, how = queue:GetSize(), CityOperationTypes.VALUE_APPEND, 'appended'
    if size == 0 or size > QUEUE_LIMIT then
        mode = CityOperationTypes.VALUE_REPLACE_AT
        parameters[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = size == 0 and 0 or QUEUE_LIMIT
        how = size == 0 and 'alone' or 'in place of the last entry of the full queue'
    end
    Request(city, mode, parameters)
    Log('queued ' .. project.ProjectType .. ' in city ' .. city:GetID() .. ' (' .. how .. ')')
end

-- Brings the project to the head of the queue one swap at a time, so the other entries keep their order. It is added only when the queue holds none.
local function Advance()
    local city, project = Pending()
    if city == nil then return end
    local queue, id = city:GetBuildQueue(), city:GetID()
    local current = queue:GetCurrentProductionTypeHash() == project.Hash
    local slot = not current and QueueSlot(queue, project) or nil
    if current then
        FirstThisTurn('add ' .. id)       -- a read from before the finish was applied must not add it again
        if FirstThisTurn('finish ' .. id) then
            U.RequestPlayer('TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH')
            Log('asked Gameplay to finish ' .. project.ProjectType .. ' in city ' .. id)
        end
    elseif slot == nil then
        if FirstThisTurn('add ' .. id) then AddProject(city, queue, project) end
    elseif FirstThisTurn('swap ' .. id .. ' ' .. slot) then
        Request(city, CityOperationTypes.VALUE_SWAP,
            { [CityOperationTypes.PARAM_QUEUE_SOURCE_LOCATION] = slot, [CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = slot - 1 })
        Log('moving ' .. project.ProjectType .. ' from slot ' .. slot .. ' to ' .. (slot - 1))
    end
end

-- The check runs after every event batch, so a failure is logged once per turn.
local function Check()
    local ok, err = pcall(Advance)
    if not ok and FirstThisTurn('failed') then Log('failed: ' .. tostring(err)) end
end

Events.LocalPlayerTurnBegin.Add(Check)
Events.CityProductionQueueChanged.Add(Check)
-- Raised after each series of gamecore events: the launch can start in the middle of a turn, and a property change raises no event of its own.
Events.GameCoreEventPublishComplete.Add(Check)
Events.LoadScreenClose.Add(Check)
Log('ready')
