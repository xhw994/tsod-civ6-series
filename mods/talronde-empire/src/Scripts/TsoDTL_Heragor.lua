-- Talronde Heragor (Gameplay): the leader ability "The Ultimate Defiance" (docs/impl-plan.md section 4.3, package 6).
-- Population science: each turn the script writes plot properties TSOD_TALRONDE_HERAGOR_SCI_<n> on the City Centers; the ten tier modifiers in Core/TsoDTL_Heragor.sql read them.
-- Rocket launch and space ladder: once TSOD_TALRONDE_RITE_STATE reads 2 (Scripts/TsoDTL_Rite.lua) the script reveals the map, completes the first space project and attaches the space production modifiers.
-- The project has to be the current production; for the local human player UI/TsoDTL_HeragorLaunch.lua queues it. LAUNCH_ROUTE is the central switch for the launch.
-- A Spaceport the ceremony finds under construction is completed by the script (CompleteSpaceport), without waiting for the city to build it.
-- While no city has one and no plot takes one, the placement is tried again at every check of the launch.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, Guarded, Register = T.Kit('Heragor')
local GetNum = T.GetNum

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
local ROUTE = ROUTES[LAUNCH_ROUTE]
local m_KillHooked = false

local function IsHeragor(playerID)
    return T.IsLiveMajor(playerID) and T.HasLeader(playerID, HERAGOR_LEADER)
end

-- A modifier cannot be detached, so every attach is recorded by the caller.
local function Attach(player, modifierID)
    return Guarded('attach ' .. modifierID, function() player:AttachModifierByID(modifierID) end)
end

-- ---------------------------------------------------------------- Science steps

-- One step per POP_PER_STEP population over all cities, at most SCI_MAX_STEPS. Rewritten every turn, so a lower population lowers the bonus.
function Heragor.SyncScience(playerID)
    local player, population = Players[playerID], 0
    for _, city in player:GetCities():Members() do population = population + city:GetPopulation() end
    local steps, before = math.min(SCI_MAX_STEPS, math.floor(population / POP_PER_STEP)), GetNum(player, KEY_STACKS)
    for _, city in player:GetCities():Members() do
        local plot = T.PlotOf(city)
        if plot ~= nil then
            for n = 1, SCI_MAX_STEPS do plot:SetProperty(KEY_SCI_PREFIX .. n, steps >= n and 1 or 0) end
        end
    end
    if steps ~= before then
        Log('player ' .. playerID .. ' science steps ' .. before .. ' -> ' .. steps .. ' (population ' .. population .. ')')
        player:SetProperty(KEY_STACKS, steps)
    end
    return steps
end

-- ---------------------------------------------------------------- Space production ladder

-- Attaches the rungs that the sacrificed eggs call for; the sacrifice never falls, so no rung is ever detached. KEY_SPACE records what is attached, a load adds only what is missing.
function Heragor.SyncSpace(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 2 then return end
    local eggs, have = math.min(math.floor(SPACE_CAP / SPACE_PER_EGG), GetNum(player, KEY_RITE_SACRIFICE)), GetNum(player, KEY_SPACE)
    for _, rung in ipairs(SPACE_BITS) do
        if T.HasBit(eggs, rung) and not T.HasBit(have, rung) and Attach(player, SPACE_PREFIX .. rung) then
            have = have + rung
            player:SetProperty(KEY_SPACE, have)
        end
    end
end

-- ---------------------------------------------------------------- Placing a Spaceport

-- A free plot of the city, nearest ring first, where the Spaceport may stand.
local function SpaceportPlot(playerID, city, district)
    for ring = 1, 3 do
        for dy = -ring, ring do
            for dx = -ring, ring do
                local plot = math.max(math.abs(dx), math.abs(dy)) == ring and Map.GetPlot(city:GetX() + dx, city:GetY() + dy) or nil
                if plot ~= nil and plot:GetOwner() == playerID
                    and T.Try(false, function() return plot:CanHaveDistrict(district.Index, playerID, city:GetID()) end) then
                    return plot
                end
            end
        end
    end
    return nil
end

-- The second argument asks for a finished district (official CitySupport.lua).
local function HasBuiltDistrict(city, districtType)
    local district = GameInfo.Districts[districtType]
    return district ~= nil and city:GetDistricts():HasDistrict(district.Index, true)
end

local function CityWithBuiltSpaceport(player)
    for _, city in player:GetCities():Members() do
        if HasBuiltDistrict(city, DISTRICT_SPACEPORT) then return city end
    end
    return nil
end

-- The capital when it holds a Spaceport, finished or not, else the first city that does.
local function CityWithSpaceport(player, district)
    for _, city in ipairs(T.CapitalFirst(player)) do
        if city:GetDistricts():HasDistrict(district.Index) then return city end
    end
    return nil
end

-- Places a new Spaceport on the first legal plot of the capital, else of any other city, and records the city.
-- A check that places nothing is logged once, not once a turn.
-- Never call CityBuildQueue:CreateDistrict here: it crashes the game (access violation, which pcall cannot catch).
-- CreateIncompleteDistrict at 100 percent places a complete district.
local function PlaceSpaceport(playerID, district)
    local player = Players[playerID]
    local quiet = GetNum(player, KEY_NO_SITE) == 1
    local city, plot = nil, nil
    for _, candidate in ipairs(T.CapitalFirst(player)) do
        city, plot = candidate, SpaceportPlot(playerID, candidate, district)
        if plot ~= nil then break end
    end
    if plot == nil then
        if not quiet then Log('player ' .. playerID .. ': no plot for a Spaceport in any city; trying again every turn') end
        T.SetIfChanged(player, KEY_NO_SITE, 1)
        return
    end
    local queue = city:GetBuildQueue()
    local ok, err = pcall(function() queue:CreateIncompleteDistrict(district.Index, plot:GetIndex(), 100) end)
    local placed = ok and T.Try(false, function()
        return city:GetDistricts():HasDistrict(district.Index) or plot:GetDistrictType() == district.Index
    end) == true
    if not placed and not quiet then
        Log('CreateIncompleteDistrict did not place the district: ' .. (ok and 'no error, no district' or tostring(err)))
    end
    if placed or not quiet then
        Log('player ' .. playerID .. ' Spaceport at ' .. plot:GetX() .. ',' .. plot:GetY() .. ' next to city ' .. city:GetID() .. ': ' .. (placed and 'placed' or 'not placed'))
    end
    player:SetProperty(KEY_NO_SITE, placed and 0 or 1)
    if placed then player:SetProperty(KEY_LAUNCH_CITY, city:GetID()) end
end

-- A later check of a launch that still has no Spaceport anywhere, finished or under construction.
local function RetrySpaceport(playerID)
    local district = GameInfo.Districts[DISTRICT_SPACEPORT]
    if district ~= nil and CityWithSpaceport(Players[playerID], district) == nil then PlaceSpaceport(playerID, district) end
end

-- Records the city that finishes the launch: one with a finished Spaceport, else one with a Spaceport under construction, which CompleteSpaceport finishes,
-- else a city with a new Spaceport placed next to it.
local function EnsureSpaceport(playerID)
    local player, district = Players[playerID], GameInfo.Districts[DISTRICT_SPACEPORT]
    if district == nil then
        Log('no district ' .. DISTRICT_SPACEPORT)
        return
    end
    local built, unfinished = CityWithBuiltSpaceport(player), CityWithSpaceport(player, district)
    if built ~= nil then
        player:SetProperty(KEY_LAUNCH_CITY, built:GetID())
        Log('player ' .. playerID .. ' finishes the launch in city ' .. built:GetID() .. ', which has a Spaceport')
    elseif unfinished ~= nil then
        player:SetProperty(KEY_LAUNCH_CITY, unfinished:GetID())
        player:SetProperty(KEY_SPACEPORT_CITY, unfinished:GetID())
        player:SetProperty(KEY_SPACEPORT_STEP, 0)
        Log('player ' .. playerID .. ' finishes the launch in city ' .. unfinished:GetID() .. ', whose Spaceport is under construction')
    else
        PlaceSpaceport(playerID, district)
    end
end

-- ---------------------------------------------------------------- Rocket launch

-- The recorded city while it can still finish the launch, else (SPACEPORT route) any city with a finished Spaceport, else the recorded city or the capital.
local function LaunchCity(player)
    local id = player:GetProperty(KEY_LAUNCH_CITY)
    local recorded = id ~= nil and player:GetCities():FindID(tonumber(id)) or nil
    if ROUTE.spaceport and (recorded == nil or not HasBuiltDistrict(recorded, DISTRICT_SPACEPORT)) then
        recorded = CityWithBuiltSpaceport(player) or recorded
    end
    return recorded or T.FindCapital(player)
end

-- Tells the UI which city and project to queue. Gameplay sees the Rocketry and the Spaceport it has just granted at once; the UI's tech read lags a turn.
local function Publish(playerID)
    local player, project = Players[playerID], GameInfo.Projects[ROUTE.project]
    local city = LaunchCity(player)
    local ready = project ~= nil and city ~= nil and (project.PrereqDistrict == nil or HasBuiltDistrict(city, project.PrereqDistrict))
        and (project.PrereqTech == nil or T.HasTech(player, project.PrereqTech))
    if ready then player:SetProperty(KEY_LAUNCH_CITY, city:GetID()) end
    local published = ready and project.ProjectType or ''
    if player:GetProperty(KEY_LAUNCH_PROJECT) == nil or T.GetText(player, KEY_LAUNCH_PROJECT) ~= published then
        Log('player ' .. playerID .. (ready and ': ' .. published .. ' can be queued in city ' .. city:GetID() or ': no city can take the launch project yet'))
        player:SetProperty(KEY_LAUNCH_PROJECT, published)
    end
end

local function GrantRocketry(playerID)
    local player, tech = Players[playerID], GameInfo.Technologies['TECH_ROCKETRY']
    if tech ~= nil and not T.HasTech(player, 'TECH_ROCKETRY') then
        player:GetTechs():SetTech(tech.Index, true)
        Log('player ' .. playerID .. ' receives TECH_ROCKETRY')
    end
end

-- CurrentlyBuilding is undocumented: the type name, the index and the hash of the GameInfo row are all accepted.
local function IsCurrent(queue, row, typeName)
    local current = T.Try(nil, function() return queue:CurrentlyBuilding() end)
    return current ~= nil and (current == typeName or current == row.Index or current == row.Hash)
end

-- The plot the city's district stands on, nil unless the player owns it and it carries that district (GetDistrictLocation as in the official BlackDeathScenario.lua).
local function DistrictPlot(playerID, city, district)
    local ok, x, y = pcall(function() return city:GetDistricts():GetDistrictLocation(district.Index) end)
    local plot = ok and x ~= nil and y ~= nil and Map.GetPlot(x, y) or nil
    if plot ~= nil and plot:GetOwner() == playerID and plot:GetDistrictType() == district.Index then return plot end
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
        if not IsCurrent(queue, district, district.DistrictType) then return false end
        what, run = 'FinishProgress on the current production', function() queue:FinishProgress() end
    else
        local plot = DistrictPlot(playerID, city, district)
        if plot == nil then return false end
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
    if id < 0 then return end
    local district, city, launch = GameInfo.Districts[DISTRICT_SPACEPORT], player:GetCities():FindID(id), LaunchCity(player)
    local built = launch ~= nil and HasBuiltDistrict(launch, DISTRICT_SPACEPORT)
    if built or district == nil or city == nil or not city:GetDistricts():HasDistrict(district.Index) then
        Log('player ' .. playerID .. (built and ': city ' .. launch:GetID() .. ' has a finished Spaceport'
            or ': the unfinished Spaceport of city ' .. id .. ' is gone'))
        player:SetProperty(KEY_SPACEPORT_CITY, -1)
        return
    end
    for step = GetNum(player, KEY_SPACEPORT_STEP) + 1, SPACEPORT_STEPS do
        player:SetProperty(KEY_SPACEPORT_STEP, step)
        if SpaceportStep(playerID, city, district, step) then return end
    end
    if GetNum(player, KEY_SPACEPORT_STEP) == SPACEPORT_STEPS then
        player:SetProperty(KEY_SPACEPORT_STEP, SPACEPORT_STEPS + 1)
        Log('player ' .. playerID .. ': the Spaceport of city ' .. id .. ' stays unfinished, the launch waits for the city to build it')
    end
end

-- Gameplay cannot queue a project, so it must already be the current production (the AI queues it, the UI script does it for a human).
-- FinishProgress can report no error and leave it queued, AddProgress with its cost completes it (test-log round 9): still current at the next check gets AddProgress.
-- The cost is the one at the game speed (the Earth Satellite has no cost progression).
local function FinishProject(playerID)
    local player, project = Players[playerID], GameInfo.Projects[ROUTE.project]
    local city = LaunchCity(player)
    if project == nil or city == nil then return end
    local queue, tried = city:GetBuildQueue(), GetNum(player, KEY_LAUNCH_TRIED)
    if not IsCurrent(queue, project, project.ProjectType) then
        if tried ~= 0 then player:SetProperty(KEY_LAUNCH_TRIED, 0) end
        return
    end
    local form, step = 'done', function() queue:FinishProgress() end
    if tried == 1 then
        local amount = math.ceil(project.Cost * T.SpeedPercent() / 100)
        form, step = 'AddProgress ' .. amount, function() queue:AddProgress(amount) end
    end
    player:SetProperty(KEY_LAUNCH_TRIED, 1)
    local ok, err = pcall(step)
    Log('player ' .. playerID .. ' finishes ' .. ROUTE.project .. ' in city ' .. city:GetID() .. ': ' .. (ok and form or tostring(err)))
    if IsCurrent(queue, project, project.ProjectType) then
        Log('player ' .. playerID .. ': ' .. ROUTE.project .. ' is still the current production; AddProgress at the next check')
    end
end

-- Idempotent: every step is guarded by KEY_LAUNCH, so the kill event and the turn start can both call it.
local function Launch(playerID)
    local player = Players[playerID]
    local state = GetNum(player, KEY_LAUNCH)
    if GetNum(player, KEY_RITE_STATE) ~= 2 or state >= 2 then return end
    if state == 0 then
        player:SetProperty(KEY_LAUNCH, 1)
        if GetNum(player, KEY_SATELLITE) == 1 then
            player:SetProperty(KEY_LAUNCH, 2)
            Log('player ' .. playerID .. ' has launched the satellite already; the space ladder carries on')
            return
        end
        Log('player ' .. playerID .. ' ends the ceremony and launches, route ' .. LAUNCH_ROUTE)
        Attach(player, MODIFIER_REVEAL)
        if GRANT_ROCKETRY and ROUTE.spaceport then Guarded('rocketry', GrantRocketry, playerID) end
        if ROUTE.allow ~= nil then Attach(player, ROUTE.allow) end
        if ROUTE.spaceport then Guarded('spaceport', EnsureSpaceport, playerID) end
    elseif ROUTE.spaceport then
        Guarded('spaceport retry', RetrySpaceport, playerID)
    end
    if ROUTE.spaceport then Guarded('complete spaceport', CompleteSpaceport, playerID) end
    Guarded('publish', Publish, playerID)
    FinishProject(playerID)
end

-- ---------------------------------------------------------------- Events

local function ProcessTurn(playerID)
    if not IsHeragor(playerID) then return end
    Guarded('science steps', Heragor.SyncScience, playerID)
    Guarded('space ladder', Heragor.SyncSpace, playerID)
    Guarded('launch', Launch, playerID)
end

-- The launch project's completion ends the launch; the official satellite is also remembered whoever finished it, so a later ceremony does not launch twice.
local function OnProjectCompleted(playerID, cityID, projectIndex, buildingIndex, x, y, cancelled)
    if cancelled or not IsHeragor(playerID) then return end
    local player, project = Players[playerID], GameInfo.Projects[projectIndex]
    local completed = project ~= nil and project.ProjectType or nil
    if completed == PROJECT_SATELLITE then player:SetProperty(KEY_SATELLITE, 1) end
    if completed == ROUTE.project and GetNum(player, KEY_LAUNCH) == 1 then
        player:SetProperty(KEY_LAUNCH, 2)
        Log('player ' .. playerID .. ' completed ' .. ROUTE.project .. ' in city ' .. cityID)
    end
end

-- Sent by UI/TsoDTL_HeragorLaunch.lua once the project is at the head of the queue; Launch() checks the rest.
local function OnFinishRequest(playerID)
    if IsHeragor(playerID) then Guarded('finish request', Launch, playerID) end
end

-- A Boss kill ends the ceremony inside this event (Rite.Finish); this handler is added after the Rite one, so it reads the new state. The next turn start repeats the check.
local function OnUnitKilledInCombat()
    for _, id in ipairs(T.MajorIDs(IsHeragor)) do
        Guarded('kill', Launch, id)
        Guarded('kill ladder', Heragor.SyncSpace, id)
    end
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start: every step is idempotent.
-- The kill handler is added here, after every script has loaded, which puts it behind the Rite handler of the same event.
local function OnLoadScreenClose()
    if not m_KillHooked then
        m_KillHooked = true
        Register(Events, 'UnitKilledInCombat', OnUnitKilledInCombat)
    end
    for _, id in ipairs(T.MajorIDs(IsHeragor)) do ProcessTurn(id) end
end

Register(GameEvents, 'PlayerTurnStarted', ProcessTurn)
Register(Events, 'CityProjectCompleted', OnProjectCompleted)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(GameEvents, EVENT_FINISH, OnFinishRequest)
Log('script loaded')

return Heragor
