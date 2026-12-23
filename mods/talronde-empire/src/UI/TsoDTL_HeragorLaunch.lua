-- Talronde Heragor launch (UI): Gameplay cannot put a project into a build queue, so this queues the launch project for the local Heragor player and then asks Gameplay to finish it.
-- Scripts/TsoDTL_Heragor.lua says what to queue and where. Request parameters follow ProductionPanel.lua (GetBuildInsertMode) and ProductionHelper.lua (SwapQueueItem, MAX_QUEUE_SIZE).

local HERAGOR_LEADER = 'LEADER_TSOD_TALRONDE_HERAGOR'
local KEY_LAUNCH = 'TSOD_TALRONDE_HERAGOR_LAUNCH'                  -- player: 1 while launching
local KEY_CITY = 'TSOD_TALRONDE_HERAGOR_LAUNCH_CITY'
local KEY_PROJECT = 'TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'         -- '' while the city cannot take the project
local EVENT_FINISH = 'TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH'
local QUEUE_LIMIT = 7          -- entries behind the current production

-- The game turn each request was last sent on. Behind a popup the end-turn requests pile up LocalPlayerTurnBegin events that arrive in one go, before any
-- build request is applied and while the queue still reads as before. Only a later game turn shows that a request left no trace.
local m_SentOn = {}

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] HeragorLaunch: ' .. (tostring(text):gsub('%%', '%%%%')))
end

-- The local Heragor player's pending launch: player id, city and project row, or nil.
local function Pending()
    local playerID = Game.GetLocalPlayer()
    if playerID == nil or playerID < 0 then
        return nil
    end
    local config = PlayerConfigurations[playerID]
    if config == nil or config:GetLeaderTypeName() ~= HERAGOR_LEADER then
        return nil
    end
    local player = Players[playerID]
    local state, name, cityID = player:GetProperty(KEY_LAUNCH), player:GetProperty(KEY_PROJECT), player:GetProperty(KEY_CITY)
    if tonumber(state) ~= 1 or type(name) ~= 'string' or name == '' or cityID == nil then
        return nil
    end
    local project = GameInfo.Projects[name]
    local city = player:GetCities():FindID(tonumber(cityID))
    -- The completion can reach this context before Gameplay has set the launch state to done.
    if project == nil or city == nil or player:GetStats():GetNumProjectsAdvanced(project.Index) > 0 then
        return nil
    end
    return playerID, city, project
end

local function FirstThisTurn(key)
    local turn = Game.GetCurrentGameTurn()
    if m_SentOn[key] == turn then
        return false
    end
    m_SentOn[key] = turn
    return true
end

-- The queue slot of the project behind the current production, or nil. The engine accepts more entries than the panel does, so the whole queue is read.
local function QueueSlot(queue, project)
    for slot = 1, math.max(QUEUE_LIMIT, queue:GetSize() - 1) do
        local entry = queue:GetAt(slot)
        if entry ~= nil and entry.Directive == CityProductionDirectives.PROJECT then
            local row = GameInfo.Projects[entry.ProjectType]
            if row ~= nil and row.ProjectType == project.ProjectType then
                return slot
            end
        end
    end
    return nil
end

local function Request(city, mode, parameters)
    parameters[CityOperationTypes.PARAM_INSERT_MODE] = mode
    CityManager.RequestOperation(city, CityOperationTypes.BUILD, parameters)
end

-- An empty queue takes the single-slot request, else the project is appended; a full queue replaces its last entry, as ProductionPanel does.
local function AddProject(city, queue, project)
    local parameters = {}
    parameters[CityOperationTypes.PARAM_PROJECT_TYPE] = project.Hash
    local size, mode, how = queue:GetSize(), CityOperationTypes.VALUE_APPEND, 'appended'
    if size == 0 or size > QUEUE_LIMIT then
        mode = CityOperationTypes.VALUE_REPLACE_AT
        parameters[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = size == 0 and 0 or QUEUE_LIMIT
        how = size == 0 and 'alone' or 'in place of the last entry of the full queue'
    end
    Request(city, mode, parameters)
    Log('queued ' .. project.ProjectType .. ' in city ' .. city:GetID() .. ' (' .. how .. ')')
end

-- Brings the project to the head of the queue one swap at a time, so the other entries keep their order.
local function Advance()
    local playerID, city, project = Pending()
    if playerID == nil then
        return
    end
    local queue, id = city:GetBuildQueue(), city:GetID()
    if queue:GetCurrentProductionTypeHash() == project.Hash then
        FirstThisTurn('add ' .. id)       -- a read from before the finish was applied must not add it again
        if FirstThisTurn('finish ' .. id) then
            UI.RequestPlayerOperation(playerID, PlayerOperations.EXECUTE_SCRIPT, { OnStart = EVENT_FINISH })
            Log('asked Gameplay to finish ' .. project.ProjectType .. ' in city ' .. id)
        end
        return
    end
    -- A queued project is only moved; it is added when the queue holds none.
    local slot = QueueSlot(queue, project)
    if slot == nil then
        if FirstThisTurn('add ' .. id) then
            AddProject(city, queue, project)
        end
    elseif FirstThisTurn('swap ' .. id .. ' ' .. slot) then
        local parameters = {}
        parameters[CityOperationTypes.PARAM_QUEUE_SOURCE_LOCATION] = slot
        parameters[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = slot - 1
        Request(city, CityOperationTypes.VALUE_SWAP, parameters)
        Log('moving ' .. project.ProjectType .. ' from slot ' .. slot .. ' to ' .. (slot - 1))
    end
end

-- The check runs after every event batch, so a failure is logged once per turn.
local function Check()
    local ok, err = pcall(Advance)
    if not ok and FirstThisTurn('failed') then
        Log('failed: ' .. tostring(err))
    end
end

Events.LocalPlayerTurnBegin.Add(Check)
Events.CityProductionQueueChanged.Add(Check)
-- Raised after each series of gamecore events: the launch can start in the middle of a turn, and a property change raises no event of its own.
Events.GameCoreEventPublishComplete.Add(Check)
Events.LoadScreenClose.Add(Check)
Log('ready')
