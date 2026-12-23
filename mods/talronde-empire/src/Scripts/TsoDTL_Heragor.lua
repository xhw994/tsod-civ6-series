-- Talronde Heragor (Gameplay): the leader ability "The Ultimate Defiance" (docs/impl-plan.md section 4.3, package 6).
-- Population science: each turn the script writes plot properties TSOD_TALRONDE_HERAGOR_SCI_<n> on the City Centers; the ten tier modifiers in Core/TsoDTL_Heragor.sql read them.
-- Rocket launch and space ladder: once TSOD_TALRONDE_RITE_STATE reads 2 (Scripts/TsoDTL_Rite.lua) the script reveals the map, completes the first space project and attaches the space production modifiers.
-- The project has to be the current production; for the local human player UI/TsoDTL_HeragorLaunch.lua queues it. LAUNCH_ROUTE is the central switch for the launch.
-- A Spaceport the ceremony finds under construction is completed by the script (CompleteSpaceport), without waiting for the city to build it.
-- While no city has one and no plot takes one, the placement is tried again at every check of the launch.

local HERAGOR_LEADER = 'LEADER_TSOD_TALRONDE_HERAGOR'
local DISTRICT_SPACEPORT = 'DISTRICT_SPACEPORT'
local PROJECT_SATELLITE = 'PROJECT_LAUNCH_EARTH_SATELLITE'
local MODIFIER_REVEAL = 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'
local SPACE_PREFIX = 'TSOD_TALRONDE_HERAGOR_SPACE_'

-- The launch route. SPACEPORT: a Spaceport is placed next to the capital and the official Earth Satellite project is finished there, so the science victory counts it.
-- PROXY: the one-per-player project PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH is unlocked and finished in the capital; no district.
-- GRANT_ROCKETRY (SPACEPORT only) gives TECH_ROCKETRY, the official prerequisite of the satellite project, when the player lacks it: the ceremony comes long before that tech.
local LAUNCH_ROUTE = 'SPACEPORT'
local GRANT_ROCKETRY = true
local ROUTES = {
    SPACEPORT = { project = PROJECT_SATELLITE, spaceport = true },
    PROXY = { project = 'PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH', allow = 'TSOD_TALRONDE_HERAGOR_LAUNCH_ALLOW' },
}

-- Parameters, docs/balance-analysis.md section 6. The science tiers and their Amount (HERAGOR_SCI_PER_POP_STEP) are in Core/TsoDTL_Heragor.sql;
-- SCI_MAX_STEPS is HERAGOR_SCI_CAP / HERAGOR_SCI_PER_POP_STEP and must equal the number of tier modifiers there.
local POP_PER_STEP = 10              -- population per science step
local SCI_MAX_STEPS = 10
local SPACE_PER_EGG = 5              -- HERAGOR_SPACE_PER_EGG, percent per sacrificed egg
local SPACE_CAP = 100                -- HERAGOR_SPACE_CAP, percent
local SPACE_BITS = { 1, 2, 4, 8, 16 }   -- eggs per ladder rung; the rung modifier adds rung * SPACE_PER_EGG percent

local KEY_RITE_STATE = 'TSOD_TALRONDE_RITE_STATE'
local KEY_RITE_SACRIFICE = 'TSOD_TALRONDE_RITE_SACRIFICE'
local KEY_STACKS = 'TSOD_TALRONDE_HERAGOR_STACKS'              -- player: science steps reached
local KEY_SCI_PREFIX = 'TSOD_TALRONDE_HERAGOR_SCI_'            -- City Center plot: <prefix><n> is 1 when the nation has at least n steps
local KEY_SPACE = 'TSOD_TALRONDE_HERAGOR_SPACE'                -- player: sum of the ladder rungs already attached
local KEY_LAUNCH = 'TSOD_TALRONDE_HERAGOR_LAUNCH'             -- player: 0 not started, 1 launching, 2 launched
local KEY_SATELLITE = 'TSOD_TALRONDE_HERAGOR_SATELLITE'        -- player: 1 once the official Earth Satellite project is complete
local KEY_LAUNCH_CITY = 'TSOD_TALRONDE_HERAGOR_LAUNCH_CITY'    -- player: id of the city that finishes the launch project, nil before
local KEY_LAUNCH_PROJECT = 'TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT' -- player: the project the UI may queue in that city, '' while the city cannot take it
local KEY_LAUNCH_TRIED = 'TSOD_TALRONDE_HERAGOR_LAUNCH_TRIED'  -- player: 1 once FinishProgress ran on the queued project
local KEY_SPACEPORT_CITY = 'TSOD_TALRONDE_HERAGOR_SPACEPORT_CITY'   -- player: id of the city whose unfinished Spaceport is being completed, -1 once settled
local KEY_SPACEPORT_STEP = 'TSOD_TALRONDE_HERAGOR_SPACEPORT_STEP'   -- player: completion steps already tried on it
local SPACEPORT_STEPS = 2
local KEY_NO_SITE = 'TSOD_TALRONDE_HERAGOR_NO_SITE'            -- player: 1 once a failed Spaceport placement was logged, 0 once one is placed
local EVENT_FINISH = 'TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH'     -- EXECUTE_SCRIPT request of the UI: the project is at the head of the queue

local Heragor = {}
local m_ProjectIndex = {}
local m_KillHooked = false

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Heragor: ' .. (tostring(text):gsub('%%', '%%%%')))
end

local function GetNum(object, key)
    local value = object:GetProperty(key)
    if value == nil then
        return 0
    end
    return tonumber(value) or 0
end

local function IsHeragor(playerID)
    local player = Players[playerID]
    local config = PlayerConfigurations[playerID]
    return player ~= nil and config ~= nil and player:IsAlive() and player:IsMajor() and config:GetLeaderTypeName() == HERAGOR_LEADER
end

local function HeragorIDs()
    local ids = {}
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        if IsHeragor(player:GetID()) then
            table.insert(ids, player:GetID())
        end
    end
    return ids
end

local function FindCapital(player)
    local cities = player:GetCities()
    local capital = cities:GetCapitalCity()
    if capital == nil and cities:GetCount() >= 1 then
        for _, city in cities:Members() do
            return city
        end
    end
    return capital
end

local function Guarded(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        Log(name .. ' failed: ' .. tostring(err))
    end
end

-- A modifier cannot be detached, so every attach is recorded by the caller.
local function Attach(player, modifierID)
    local ok, err = pcall(function() player:AttachModifierByID(modifierID) end)
    if not ok then
        Log('attach ' .. modifierID .. ' failed: ' .. tostring(err))
    end
    return ok
end

-- ---------------------------------------------------------------- Science steps

-- One step per POP_PER_STEP population over all cities, at most SCI_MAX_STEPS. Rewritten every turn, so a lower population lowers the bonus.
function Heragor.SyncScience(playerID)
    local player = Players[playerID]
    local population = 0
    for _, city in player:GetCities():Members() do
        population = population + city:GetPopulation()
    end
    local steps = math.min(SCI_MAX_STEPS, math.floor(population / POP_PER_STEP))
    for _, city in player:GetCities():Members() do
        local plot = Map.GetPlot(city:GetX(), city:GetY())
        if plot ~= nil then
            for n = 1, SCI_MAX_STEPS do
                plot:SetProperty(KEY_SCI_PREFIX .. n, steps >= n and 1 or 0)
            end
        end
    end
    if steps ~= GetNum(player, KEY_STACKS) then
        Log('player ' .. playerID .. ' science steps ' .. GetNum(player, KEY_STACKS) .. ' -> ' .. steps .. ' (population ' .. population .. ')')
        player:SetProperty(KEY_STACKS, steps)
    end
    return steps
end

-- ---------------------------------------------------------------- Space production ladder

-- Attaches the rungs that the sacrificed eggs call for; the sacrifice never falls, so no rung is ever detached. KEY_SPACE records what is attached, a load adds only what is missing.
function Heragor.SyncSpace(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 2 then
        return 0
    end
    local eggs = math.min(math.floor(SPACE_CAP / SPACE_PER_EGG), GetNum(player, KEY_RITE_SACRIFICE))
    local have = GetNum(player, KEY_SPACE)
    for _, rung in ipairs(SPACE_BITS) do
        local wanted = math.floor(eggs / rung) % 2 == 1
        local attached = math.floor(have / rung) % 2 == 1
        if wanted and not attached and Attach(player, SPACE_PREFIX .. rung) then
            have = have + rung
            player:SetProperty(KEY_SPACE, have)
        end
    end
    return have
end

-- ---------------------------------------------------------------- Rocket launch

-- A free plot of the city, nearest ring first, where the Spaceport may stand.
local function SpaceportPlot(playerID, city, districtIndex)
    for ring = 1, 3 do
        for dy = -ring, ring do
            for dx = -ring, ring do
                if math.max(math.abs(dx), math.abs(dy)) == ring then
                    local plot = Map.GetPlot(city:GetX() + dx, city:GetY() + dy)
                    if plot ~= nil and plot:GetOwner() == playerID then
                        local ok, allowed = pcall(function() return plot:CanHaveDistrict(districtIndex, playerID, city:GetID()) end)
                        if ok and allowed then
                            return plot
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- Never call CityBuildQueue:CreateDistrict here: it crashes the game (access violation, which pcall cannot catch).
-- CreateIncompleteDistrict at 100 percent places a complete district.
local function PlaceDistrict(city, districtIndex, plot, quiet)
    local queue = city:GetBuildQueue()
    local ok, err = pcall(function() queue:CreateIncompleteDistrict(districtIndex, plot:GetIndex(), 100) end)
    local placed = ok and select(2, pcall(function() return city:GetDistricts():HasDistrict(districtIndex) or plot:GetDistrictType() == districtIndex end)) == true
    if not placed and not quiet then
        Log('CreateIncompleteDistrict did not place the district: ' .. (ok and 'no error, no district' or tostring(err)))
    end
    return placed
end

-- The second argument asks for a finished district (official CitySupport.lua).
local function HasBuiltDistrict(city, districtType)
    local district = GameInfo.Districts[districtType]
    return district ~= nil and city:GetDistricts():HasDistrict(district.Index, true)
end

-- The capital when it holds the district, finished or not, else the first city that does.
local function CityWithDistrict(player, districtIndex)
    local capital = FindCapital(player)
    if capital ~= nil and capital:GetDistricts():HasDistrict(districtIndex) then
        return capital
    end
    for _, city in player:GetCities():Members() do
        if city:GetDistricts():HasDistrict(districtIndex) then
            return city
        end
    end
    return nil
end

-- The city and plot for a new Spaceport: the first legal plot of the capital, else of any other city of the player.
local function SpaceportSite(playerID, districtIndex)
    local player = Players[playerID]
    local capital = FindCapital(player)
    if capital == nil then
        return nil
    end
    local plot = SpaceportPlot(playerID, capital, districtIndex)
    if plot ~= nil then
        return capital, plot
    end
    for _, city in player:GetCities():Members() do
        plot = city:GetID() ~= capital:GetID() and SpaceportPlot(playerID, city, districtIndex) or nil
        if plot ~= nil then
            return city, plot
        end
    end
    return nil
end

-- A check that places nothing is logged once, not once a turn.
local function PlaceSpaceport(playerID, district)
    local player = Players[playerID]
    local quiet = GetNum(player, KEY_NO_SITE) == 1
    local city, plot = SpaceportSite(playerID, district.Index)
    if plot == nil then
        if not quiet then
            Log('player ' .. playerID .. ': no plot for a Spaceport in any city; trying again every turn')
            player:SetProperty(KEY_NO_SITE, 1)
        end
        return
    end
    local placed = PlaceDistrict(city, district.Index, plot, quiet)
    if placed or not quiet then
        Log('player ' .. playerID .. ' Spaceport at ' .. plot:GetX() .. ',' .. plot:GetY() .. ' next to city ' .. city:GetID() .. ': ' .. (placed and 'placed' or 'not placed'))
    end
    player:SetProperty(KEY_NO_SITE, placed and 0 or 1)
    if placed then
        player:SetProperty(KEY_LAUNCH_CITY, city:GetID())
    end
end

-- A later check of a launch that still has no Spaceport anywhere, finished or under construction.
local function RetrySpaceport(playerID)
    local district = GameInfo.Districts[DISTRICT_SPACEPORT]
    if district ~= nil and CityWithDistrict(Players[playerID], district.Index) == nil then
        PlaceSpaceport(playerID, district)
    end
end

-- Records the city that finishes the launch: one with a finished Spaceport, else one with a Spaceport under construction, which CompleteSpaceport finishes,
-- else a city with a new Spaceport placed next to it.
local function EnsureSpaceport(playerID)
    local player = Players[playerID]
    local district = GameInfo.Districts[DISTRICT_SPACEPORT]
    if district == nil then
        Log('no district ' .. DISTRICT_SPACEPORT)
        return
    end
    for _, city in player:GetCities():Members() do
        if HasBuiltDistrict(city, DISTRICT_SPACEPORT) then
            player:SetProperty(KEY_LAUNCH_CITY, city:GetID())
            Log('player ' .. playerID .. ' finishes the launch in city ' .. city:GetID() .. ', which has a Spaceport')
            return
        end
    end
    local unfinished = CityWithDistrict(player, district.Index)
    if unfinished ~= nil then
        player:SetProperty(KEY_LAUNCH_CITY, unfinished:GetID())
        player:SetProperty(KEY_SPACEPORT_CITY, unfinished:GetID())
        player:SetProperty(KEY_SPACEPORT_STEP, 0)
        Log('player ' .. playerID .. ' finishes the launch in city ' .. unfinished:GetID() .. ', whose Spaceport is under construction')
        return
    end
    PlaceSpaceport(playerID, district)
end

-- The recorded city while it can still finish the launch, else (SPACEPORT route) any city with a finished Spaceport, else the recorded city or the capital.
local function LaunchCity(player)
    local id = player:GetProperty(KEY_LAUNCH_CITY)
    local recorded = nil
    if id ~= nil then
        recorded = player:GetCities():FindID(tonumber(id))
    end
    if ROUTES[LAUNCH_ROUTE].spaceport then
        if recorded ~= nil and HasBuiltDistrict(recorded, DISTRICT_SPACEPORT) then
            return recorded
        end
        for _, city in player:GetCities():Members() do
            if HasBuiltDistrict(city, DISTRICT_SPACEPORT) then
                return city
            end
        end
    end
    return recorded or FindCapital(player)
end

-- Tells the UI which city and project to queue. Gameplay sees the Rocketry and the Spaceport it has just granted at once; the UI's tech read lags a turn.
local function Publish(playerID)
    local player = Players[playerID]
    local project = GameInfo.Projects[ROUTES[LAUNCH_ROUTE].project]
    local city = LaunchCity(player)
    local ready = project ~= nil and city ~= nil
        and (project.PrereqDistrict == nil or HasBuiltDistrict(city, project.PrereqDistrict))
    if ready and project.PrereqTech ~= nil then
        local tech = GameInfo.Technologies[project.PrereqTech]
        ready = tech ~= nil and player:GetTechs():HasTech(tech.Index)
    end
    if ready then
        player:SetProperty(KEY_LAUNCH_CITY, city:GetID())
    end
    local published = ready and project.ProjectType or ''
    if player:GetProperty(KEY_LAUNCH_PROJECT) ~= published then
        Log('player ' .. playerID .. (ready and ': ' .. published .. ' can be queued in city ' .. city:GetID() or ': no city can take the launch project yet'))
        player:SetProperty(KEY_LAUNCH_PROJECT, published)
    end
end

local function GrantRocketry(playerID)
    local techs = Players[playerID]:GetTechs()
    local tech = GameInfo.Technologies['TECH_ROCKETRY']
    if tech ~= nil and not techs:HasTech(tech.Index) then
        techs:SetTech(tech.Index, true)
        Log('player ' .. playerID .. ' receives TECH_ROCKETRY')
    end
end

-- CurrentlyBuilding is undocumented: the type name, the index and the hash of the GameInfo row are all accepted.
local function IsCurrent(queue, row, typeName)
    local ok, current = pcall(function() return queue:CurrentlyBuilding() end)
    return ok and current ~= nil and (current == typeName or current == row.Index or current == row.Hash)
end

-- ---------------------------------------------------------------- Completing a Spaceport under construction

-- The plot the city's district stands on, nil unless the player owns it and it carries that district (GetDistrictLocation as in the official BlackDeathScenario.lua).
local function DistrictPlot(playerID, city, district)
    local ok, x, y = pcall(function() return city:GetDistricts():GetDistrictLocation(district.Index) end)
    local plot = ok and x ~= nil and y ~= nil and Map.GetPlot(x, y) or nil
    if plot ~= nil and plot:GetOwner() == playerID and plot:GetDistrictType() == district.Index then
        return plot
    end
    Log('player ' .. playerID .. ': no plot for the district of city ' .. city:GetID() .. ', location ' .. tostring(x) .. ',' .. tostring(y)
        .. ', plot district ' .. tostring(plot ~= nil and plot:GetDistrictType() or nil))
    return nil
end

-- Step 1 is FinishProgress on the current production (official Tutorial.lua). Step 2 is CreateIncompleteDistrict at 100 on the district's own plot
-- (official TunerCityPanel.lua; not seen in game on a placed district). Never CreateDistrict. False when the step does not apply.
local function SpaceportStep(playerID, city, district, step)
    local queue = city:GetBuildQueue()
    local what, run
    if step == 1 then
        if not IsCurrent(queue, district, district.DistrictType) then
            return false
        end
        what, run = 'FinishProgress on the current production', function() queue:FinishProgress() end
    else
        local plot = DistrictPlot(playerID, city, district)
        if plot == nil then
            return false
        end
        what = 'CreateIncompleteDistrict at 100 on plot ' .. plot:GetX() .. ',' .. plot:GetY()
        run = function() queue:CreateIncompleteDistrict(district.Index, plot:GetIndex(), 100) end
    end
    -- Logged before the call: a crash inside it leaves this as the last line of Lua.log.
    Log('player ' .. playerID .. ' Spaceport step ' .. step .. ' in city ' .. city:GetID() .. ': ' .. what)
    local ok, err = pcall(run)
    Log('player ' .. playerID .. ' Spaceport step ' .. step .. ' returned ' .. (ok and 'without error' or tostring(err))
        .. ', complete ' .. tostring(HasBuiltDistrict(city, DISTRICT_SPACEPORT)))
    return true
end

-- One step per check, so a completion the engine applies late is read before the next step runs. After the last step the launch waits for the city to build it.
local function CompleteSpaceport(playerID)
    local player = Players[playerID]
    local id = tonumber(player:GetProperty(KEY_SPACEPORT_CITY) or -1)
    if id < 0 then
        return
    end
    local district = GameInfo.Districts[DISTRICT_SPACEPORT]
    local city = player:GetCities():FindID(id)
    local launch = LaunchCity(player)
    if launch ~= nil and HasBuiltDistrict(launch, DISTRICT_SPACEPORT) then
        Log('player ' .. playerID .. ': city ' .. launch:GetID() .. ' has a finished Spaceport')
        player:SetProperty(KEY_SPACEPORT_CITY, -1)
        return
    end
    if district == nil or city == nil or not city:GetDistricts():HasDistrict(district.Index) then
        Log('player ' .. playerID .. ': the unfinished Spaceport of city ' .. id .. ' is gone')
        player:SetProperty(KEY_SPACEPORT_CITY, -1)
        return
    end
    local step = GetNum(player, KEY_SPACEPORT_STEP)
    while step < SPACEPORT_STEPS do
        step = step + 1
        player:SetProperty(KEY_SPACEPORT_STEP, step)
        if SpaceportStep(playerID, city, district, step) then
            return
        end
    end
    if step == SPACEPORT_STEPS then
        player:SetProperty(KEY_SPACEPORT_STEP, step + 1)
        Log('player ' .. playerID .. ': the Spaceport of city ' .. id .. ' stays unfinished, the launch waits for the city to build it')
    end
end

-- The project's cost at the game speed (the Earth Satellite has no cost progression).
local function SpeedCost(project)
    local ok, percent = pcall(function() return GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()].CostMultiplier end)
    if not ok or percent == nil or percent <= 0 then
        percent = 100
    end
    return math.ceil(project.Cost * percent / 100)
end

-- Gameplay cannot queue a project, so it must already be the current production (the AI queues it, the UI script does it for a human).
-- FinishProgress can report no error and leave it queued, AddProgress with its cost completes it (test-log round 9): still current at the next check gets AddProgress.
local function FinishProject(playerID)
    local player = Players[playerID]
    local route = ROUTES[LAUNCH_ROUTE]
    local project = GameInfo.Projects[route.project]
    local city = LaunchCity(player)
    if project == nil or city == nil then
        return false
    end
    local queue = city:GetBuildQueue()
    if not IsCurrent(queue, project, project.ProjectType) then
        if GetNum(player, KEY_LAUNCH_TRIED) ~= 0 then
            player:SetProperty(KEY_LAUNCH_TRIED, 0)
        end
        return false
    end
    local form, step = 'done', function() queue:FinishProgress() end
    if GetNum(player, KEY_LAUNCH_TRIED) == 1 then
        local amount = SpeedCost(project)
        form, step = 'AddProgress ' .. amount, function() queue:AddProgress(amount) end
    end
    player:SetProperty(KEY_LAUNCH_TRIED, 1)
    local ok, err = pcall(step)
    Log('player ' .. playerID .. ' finishes ' .. route.project .. ' in city ' .. city:GetID() .. ': ' .. (ok and form or tostring(err)))
    if IsCurrent(queue, project, project.ProjectType) then
        Log('player ' .. playerID .. ': ' .. route.project .. ' is still the current production; AddProgress at the next check')
    end
    return ok
end

-- Idempotent: every step is guarded by KEY_LAUNCH, so the kill event and the turn start can both call it.
function Heragor.Launch(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 2 then
        return false
    end
    local state = GetNum(player, KEY_LAUNCH)
    if state >= 2 then
        return false
    end
    local route = ROUTES[LAUNCH_ROUTE]
    if state == 0 then
        player:SetProperty(KEY_LAUNCH, 1)
        if GetNum(player, KEY_SATELLITE) == 1 then
            player:SetProperty(KEY_LAUNCH, 2)
            Log('player ' .. playerID .. ' has launched the satellite already; the space ladder carries on')
            return true
        end
        Log('player ' .. playerID .. ' ends the ceremony and launches, route ' .. LAUNCH_ROUTE)
        Attach(player, MODIFIER_REVEAL)
        if GRANT_ROCKETRY and route.spaceport then
            Guarded('rocketry', GrantRocketry, playerID)
        end
        if route.allow ~= nil then
            Attach(player, route.allow)
        end
        if route.spaceport then
            Guarded('spaceport', EnsureSpaceport, playerID)
        end
    elseif route.spaceport then
        Guarded('spaceport retry', RetrySpaceport, playerID)
    end
    if route.spaceport then
        Guarded('complete spaceport', CompleteSpaceport, playerID)
    end
    Guarded('publish', Publish, playerID)
    FinishProject(playerID)
    return true
end

-- ---------------------------------------------------------------- Events

function Heragor.ProcessTurn(playerID)
    if not IsHeragor(playerID) then
        return
    end
    Guarded('science steps', Heragor.SyncScience, playerID)
    Guarded('space ladder', Heragor.SyncSpace, playerID)
    Guarded('launch', Heragor.Launch, playerID)
end

local function OnPlayerTurnStarted(playerID)
    Heragor.ProcessTurn(playerID)
end

-- The launch project's completion ends the launch; the official satellite is also remembered whoever finished it, so a later ceremony does not launch twice.
local function OnProjectCompleted(playerID, cityID, projectIndex, buildingIndex, x, y, cancelled)
    if cancelled or not IsHeragor(playerID) then
        return
    end
    local player = Players[playerID]
    if projectIndex == m_ProjectIndex[PROJECT_SATELLITE] then
        player:SetProperty(KEY_SATELLITE, 1)
    end
    if GetNum(player, KEY_LAUNCH) == 1 and projectIndex == m_ProjectIndex[ROUTES[LAUNCH_ROUTE].project] then
        player:SetProperty(KEY_LAUNCH, 2)
        Log('player ' .. playerID .. ' completed ' .. ROUTES[LAUNCH_ROUTE].project .. ' in city ' .. cityID)
    end
end

-- Sent by UI/TsoDTL_HeragorLaunch.lua once the project is at the head of the queue; Launch() checks the rest.
local function OnFinishRequest(playerID)
    if IsHeragor(playerID) then
        Guarded('finish request', Heragor.Launch, playerID)
    end
end

-- A Boss kill ends the ceremony inside this event (Rite.Finish); this handler is added after the Rite one, so it reads the new state. The next turn start repeats the check.
local function OnUnitKilledInCombat()
    for _, id in ipairs(HeragorIDs()) do
        Guarded('kill', Heragor.Launch, id)
        Guarded('kill ladder', Heragor.SyncSpace, id)
    end
end

-- Registered by name so that one unavailable event does not stop the others.
local function Register(owner, name, handler)
    local ok, err = pcall(function() owner[name].Add(handler) end)
    if not ok then
        Log('event ' .. name .. ' not available: ' .. tostring(err))
    end
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start: every step is idempotent.
-- The kill handler is added here, after every script has loaded, which puts it behind the Rite handler of the same event.
local function OnLoadScreenClose()
    if not m_KillHooked then
        m_KillHooked = true
        Register(Events, 'UnitKilledInCombat', OnUnitKilledInCombat)
    end
    for _, id in ipairs(HeragorIDs()) do
        Heragor.ProcessTurn(id)
    end
end

local function CollectData()
    for _, route in pairs(ROUTES) do
        local project = GameInfo.Projects[route.project]
        if project ~= nil then
            m_ProjectIndex[route.project] = project.Index
        end
    end
end

CollectData()
Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Register(Events, 'CityProjectCompleted', OnProjectCompleted)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(GameEvents, EVENT_FINISH, OnFinishRequest)
Log('script loaded')

return Heragor
