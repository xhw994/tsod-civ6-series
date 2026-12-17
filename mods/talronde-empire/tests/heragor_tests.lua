-- Tests for src/Scripts/TsoDTL_Heragor.lua (population science steps, the rocket launch after the ceremony, the space production ladder) against the stub engine.
-- The stubs extend tests/stub_engine.lua locally: city population, districts and build queues, techs, modifier attachment, plot placement.
-- They prove the script logic and its agreement with Core/TsoDTL_Heragor.sql only; whether a project finishes, a district is placed or a modifier applies needs Lua.log from a game.

local Stub = require('stub_engine')

local real_print = print

local CIV = 'CIVILIZATION_TSOD_TALRONDE'
local HERAGOR_LEADER, ANDAR_LEADER = 'LEADER_TSOD_TALRONDE_HERAGOR', 'LEADER_TSOD_TALRONDE_ANDAR'
local SATELLITE, PROXY, CEREMONY = 'PROJECT_LAUNCH_EARTH_SATELLITE', 'PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH', 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE'
local K = {
    STATE = 'TSOD_TALRONDE_RITE_STATE', SACRIFICE = 'TSOD_TALRONDE_RITE_SACRIFICE', STACKS = 'TSOD_TALRONDE_HERAGOR_STACKS',
    SPACE = 'TSOD_TALRONDE_HERAGOR_SPACE', LAUNCH = 'TSOD_TALRONDE_HERAGOR_LAUNCH', SATELLITE = 'TSOD_TALRONDE_HERAGOR_SATELLITE',
    LAUNCH_CITY = 'TSOD_TALRONDE_HERAGOR_LAUNCH_CITY', SCI = 'TSOD_TALRONDE_HERAGOR_SCI_',
}
local HERAGOR, ANDAR, FOREIGN = 0, 1, 2
local SPACEPORT_INDEX, ROCKETRY_INDEX = 0, 0

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

local function replace_once(source, from, to)
    local start, stop = source:find(from, 1, true)
    assert(start, 'switch not found: ' .. from)
    return source:sub(1, start - 1) .. to .. source:sub(stop + 1)
end

local function add_player(W, id, leader, opts)
    opts = opts or {}
    local p = W.player(id, opts.civ or CIV, leader, { human = opts.human, major = opts.major })
    p.attached, p.techs = {}, {}
    function p:AttachModifierByID(name)
        if W.attachFails then error('attach failed') end
        table.insert(self.attached, name)
    end
    function p:GetTechs()
        return {
            HasTech = function(_, index) return p.techs[index] == true end,
            SetTech = function(_, index, value) p.techs[index] = value end,
        }
    end
    function p:GetCities()
        local list = self.cities
        return {
            Members = function() return ipairs(list) end,
            GetCount = function() return #list end,
            GetCapitalCity = function() return self.capital end,
            FindID = function(_, id) for _, c in ipairs(list) do if c.id == id then return c end end end,
        }
    end
    return p
end

-- A city with population, districts and a build queue that records what the script asks of it.
local function add_city(W, player, id, x, y, population)
    local city = W.city(player, id, x, y)
    city.population, city.districts = population or 0, {}
    function city:GetPopulation() return self.population end
    function city:GetDistricts() return { HasDistrict = function(_, index) return city.districts[index] == true end } end
    city.queue = { current = nil, finished = 0, created = {} }
    function city.queue:CurrentlyBuilding() return self.current end
    function city.queue:FinishProgress() self.finished = self.finished + 1 end
    function city.queue:CreateDistrict(index, plotIndex, percent)
        if W.districtFails or W.districtFailsAll then error('cannot create') end
        if W.districtSilent then return end
        table.insert(self.created, { index = index, plot = plotIndex, percent = percent, form = 'CreateDistrict' })
        city.districts[index] = true
    end
    function city.queue:CreateIncompleteDistrict(index, plotIndex, percent)
        if W.districtFailsAll then error('cannot create') end
        table.insert(self.created, { index = index, plot = plotIndex, percent = percent, form = 'CreateIncompleteDistrict' })
        city.districts[index] = true
    end
    function city:GetBuildQueue() return self.queue end
    return city
end

local function count_attached(player, name)
    local n = 0
    for _, attached in ipairs(player.attached) do if attached == name then n = n + 1 end end
    return n
end

-- Percent the attached space rungs add, read from the Amount rows of the SQL.
local function ladder_percent(player)
    local sql = read('src/Core/TsoDTL_Heragor.sql')
    local total = 0
    for _, name in ipairs(player.attached) do
        local amount = sql:match("'" .. name .. "',%s*'Amount',%s*'(%d+)'")
        if name:find('HERAGOR_SPACE_', 1, true) then total = total + assert(tonumber(amount), name) end
    end
    return total
end

-- A fresh world: Heragor (capital 5,5 and a city 8,8), an Andar player and a foreign major; the script loaded.
-- opts: pop1, pop2 (city populations), switches (source replacements).
local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = 20 })
    print = function(...) if os.getenv('HERAGOR_TEST_LOG') then real_print(...) end end
    GameInfo.Districts = Stub.info_table({ { DistrictType = 'DISTRICT_SPACEPORT' } }, 'DistrictType')
    GameInfo.Technologies = Stub.info_table({ { TechnologyType = 'TECH_ROCKETRY' } }, 'TechnologyType')
    GameInfo.Projects = Stub.info_table({ { ProjectType = CEREMONY }, { ProjectType = SATELLITE }, { ProjectType = PROXY } }, 'ProjectType')

    -- The plots around the capital belong to Heragor; only the ones in W.placeable accept a district.
    W.placeable = {}
    local plotOf = Map.GetPlot
    Map.GetPlot = function(x, y)
        local plot = plotOf(x, y)
        if plot ~= nil and plot.CanHaveDistrict == nil then
            plot.owner = (math.max(math.abs(x - 5), math.abs(y - 5)) <= 3) and HERAGOR or -1
            function plot:CanHaveDistrict(index) return index == SPACEPORT_INDEX and W.placeable[self.x .. ',' .. self.y] == true end
        end
        return plot
    end

    local heragor = add_player(W, HERAGOR, HERAGOR_LEADER)
    add_city(W, heragor, 1, 5, 5, opts.pop1 or 0)
    add_city(W, heragor, 2, 8, 8, opts.pop2 or 0)
    local andar = add_player(W, ANDAR, ANDAR_LEADER)
    add_city(W, andar, 11, 2, 2, 40)
    add_player(W, FOREIGN, 'LEADER_TRAJAN', { civ = 'CIVILIZATION_ROME' })

    W.load = function(switches)
        W.handlers = {}
        local source = read('src/Scripts/TsoDTL_Heragor.lua')
        for from, to in pairs(switches or opts.switches or {}) do source = replace_once(source, from, to) end
        W.Heragor = assert(loadstring(source, '=TsoDTL_Heragor.lua'))()
    end
    W.load()
    return W
end

local function turn_start(W, id)
    W.turn = W.turn + 1
    W.fire('GameEvents.PlayerTurnStarted', id or HERAGOR)
end

-- The ceremony is done: what Rite.Finish leaves behind.
local function finish_ceremony(W, eggs)
    local player = W.players[HERAGOR]
    player.props[K.STATE] = 2
    player.props[K.SACRIFICE] = eggs or 0
    return player
end

-- ---------------------------------------------------------------- Population science

test('science: one step per 10 population over all cities, written on every City Center plot', function()
    local W = world({ pop1 = 12, pop2 = 9 })
    W.Heragor.SyncScience(HERAGOR)
    local plot1, plot2 = Map.GetPlot(5, 5), Map.GetPlot(8, 8)
    check_eq(W.players[HERAGOR].props[K.STACKS], 2, '21 population is two steps')
    for n = 1, 10 do
        check_eq(plot1:GetProperty(K.SCI .. n), n <= 2 and 1 or 0, 'capital plot, tier ' .. n)
        check_eq(plot2:GetProperty(K.SCI .. n), n <= 2 and 1 or 0, 'second city plot, tier ' .. n)
    end
end)

test('science: the step boundaries, 9, 10 and 99 population', function()
    for _, case in ipairs({ { 9, 0 }, { 10, 1 }, { 19, 1 }, { 20, 2 }, { 99, 9 } }) do
        local W = world({ pop1 = case[1] })
        check_eq(W.Heragor.SyncScience(HERAGOR), case[2], case[1] .. ' population')
    end
end)

test('science: the steps stop at the cap, 40 percent in ten tiers', function()
    local W = world({ pop1 = 70, pop2 = 90 })
    check_eq(W.Heragor.SyncScience(HERAGOR), 10, '160 population is capped at 10 steps')
    check_eq(Map.GetPlot(5, 5):GetProperty(K.SCI .. 10), 1, 'tier 10 is on')
    check_eq(Map.GetPlot(5, 5):GetProperty(K.SCI .. 11), nil, 'there is no tier 11')
end)

test('science: a falling population switches the upper tiers off again', function()
    local W = world({ pop1 = 45 })
    W.Heragor.SyncScience(HERAGOR)
    check_eq(Map.GetPlot(5, 5):GetProperty(K.SCI .. 4), 1, 'four steps at 45')
    W.players[HERAGOR].cities[1].population = 21
    W.Heragor.SyncScience(HERAGOR)
    check_eq(W.players[HERAGOR].props[K.STACKS], 2, 'two steps at 21')
    check_eq(Map.GetPlot(5, 5):GetProperty(K.SCI .. 3), 0, 'tier 3 is off')
    check_eq(Map.GetPlot(5, 5):GetProperty(K.SCI .. 2), 1, 'tier 2 stays on')
end)

test('science: the turn start writes it for Heragor only', function()
    local W = world({ pop1 = 30 })
    turn_start(W, HERAGOR)
    turn_start(W, ANDAR)
    check_eq(W.players[HERAGOR].props[K.STACKS], 3, 'Heragor has three steps')
    check_eq(W.players[ANDAR].props[K.STACKS], nil, 'Andar gets nothing')
    check_eq(Map.GetPlot(2, 2):GetProperty(K.SCI .. 1), nil, 'the Andar capital plot is untouched')
end)

test('science: the tier rows in the SQL match the script cap and the step Amount', function()
    local sql = read('src/Core/TsoDTL_Heragor.sql')
    local tiers, amounts, traits = 0, 0, 0
    for n in sql:gmatch("%('TSOD_TALRONDE_HERAGOR_SCI_(%d+)',%s*'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER'") do
        tiers = tiers + 1
        check(tonumber(n) >= 1 and tonumber(n) <= 10, 'tier ' .. n .. ' is in range')
    end
    for _ in sql:gmatch("'TSOD_TALRONDE_HERAGOR_SCI_%d+',%s*'Amount',%s*'4'") do amounts = amounts + 1 end
    for _ in sql:gmatch("'TRAIT_LEADER_TSOD_TALRONDE_HERAGOR',%s*'TSOD_TALRONDE_HERAGOR_SCI_%d+'") do traits = traits + 1 end
    check_eq(tiers, 10, 'ten tier modifiers (HERAGOR_SCI_CAP 40 / HERAGOR_SCI_PER_POP_STEP 4)')
    check_eq(amounts, 10, 'every tier adds 4 percent')
    check_eq(traits, 10, 'every tier hangs on the leader trait')
    local source = read('src/Scripts/TsoDTL_Heragor.lua')
    check(source:find('local SCI_MAX_STEPS = 10', 1, true) ~= nil, 'the script cap is 10 steps')
    local W = world({ pop1 = 200 })
    check_eq(W.Heragor.SyncScience(HERAGOR), 10, 'the script and the SQL agree on ten steps')
end)

-- ---------------------------------------------------------------- Rocket launch

test('launch: nothing happens before the ceremony is done', function()
    local W = world()
    W.players[HERAGOR].props[K.STATE] = 1
    turn_start(W)
    check_eq(#W.players[HERAGOR].attached, 0, 'no modifier attached')
    check_eq(W.players[HERAGOR].props[K.LAUNCH], nil, 'no launch state')
end)

test('launch: when the ceremony is done the map is revealed and a Spaceport is placed next to the capital', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, 'map reveal attached once')
    local queue = player.cities[1].queue
    check_eq(#queue.created, 1, 'one district created')
    check_eq(queue.created[1].index, SPACEPORT_INDEX, 'it is the Spaceport')
    check_eq(queue.created[1].plot, Map.GetPlot(6, 5):GetIndex(), 'on the placeable plot next to the capital')
    check_eq(player.props[K.LAUNCH_CITY], 1, 'the capital finishes the launch')
    check_eq(player.props[K.LAUNCH], 1, 'launching until the project completes')
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_LAUNCH_ALLOW'), 0, 'the PROXY unlock is not attached')
end)

test('launch: the nearest ring is tried first', function()
    local W = world()
    W.placeable['8,5'], W.placeable['6,6'] = true, true
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(player.cities[1].queue.created[1].plot, Map.GetPlot(6, 6):GetIndex(), 'ring 1 before ring 3')
end)

test('launch: an existing Spaceport is used and no second one is placed', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    player.cities[2].districts[SPACEPORT_INDEX] = true
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 0, 'no district created')
    check_eq(player.props[K.LAUNCH_CITY], 2, 'the city with the Spaceport finishes the launch')
end)

test('launch: the project is finished when it is the current production, and not before', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 0, 'not current: nothing finished')
    player.cities[1].queue.current = SATELLITE
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 1, 'current by type name: finished')
    player.cities[1].queue.current = GameInfo.Projects[SATELLITE].Index
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 2, 'current by index: finished again until the completion event arrives')
    player.cities[1].queue.current = 'PROJECT_OTHER'
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 2, 'another current project is left alone')
end)

test('launch: the completion event ends the launch and later turns do nothing', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    turn_start(W)
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[SATELLITE].Index, -1, 6, 5, false)
    check_eq(player.props[K.LAUNCH], 2, 'launched')
    check_eq(player.props[K.SATELLITE], 1, 'the satellite is remembered')
    player.cities[1].queue.current = SATELLITE
    turn_start(W)
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 0, 'no further finishing')
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, 'the reveal was attached once only')
end)

test('launch: a cancelled project, another project or another leader does not end it', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    turn_start(W)
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[SATELLITE].Index, -1, 6, 5, true)
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[CEREMONY].Index, -1, 6, 5, false)
    W.fire('Events.CityProjectCompleted', ANDAR, 11, GameInfo.Projects[SATELLITE].Index, -1, 2, 2, false)
    check_eq(player.props[K.LAUNCH], 1, 'still launching')
    check_eq(W.players[ANDAR].props[K.SATELLITE], nil, 'Andar is not tracked')
end)

test('launch: a satellite finished earlier means no second launch and no reveal', function()
    local W = world()
    local player = finish_ceremony(W)
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[SATELLITE].Index, -1, 5, 5, false)
    turn_start(W)
    check_eq(player.props[K.LAUNCH], 2, 'launch settled at once')
    check_eq(#player.attached, 0, 'no reveal, no unlock')
    check_eq(#player.cities[1].queue.created, 0, 'no Spaceport')
end)

test('launch: a player that is not Heragor never launches', function()
    local W = world()
    W.players[ANDAR].props[K.STATE] = 2
    W.players[ANDAR].props[K.SACRIFICE] = 20
    turn_start(W, ANDAR)
    W.fire('Events.LoadScreenClose')
    check_eq(#W.players[ANDAR].attached, 0, 'nothing attached to Andar')
    check_eq(W.players[ANDAR].props[K.LAUNCH], nil, 'no launch state')
end)

test('launch: the Boss-kill event launches at once, because its handler runs after the Rite handler', function()
    local W = world()
    W.placeable['6,5'] = true
    -- A stand-in for the Rite handler, registered first (the Rite script loads after this one, so it is added at load time).
    local rite_ran = 0
    Events.UnitKilledInCombat.Add(function()
        rite_ran = rite_ran + 1
        W.players[HERAGOR].props[K.STATE] = 2
        W.players[HERAGOR].props[K.SACRIFICE] = 4
    end)
    check_eq(#(W.handlers['Events.UnitKilledInCombat'] or {}), 1, 'before the load screen closes only the Rite stand-in listens')
    W.fire('Events.LoadScreenClose')
    check_eq(#W.handlers['Events.UnitKilledInCombat'], 2, 'the Heragor handler is added behind it')
    check_eq(W.players[HERAGOR].props[K.LAUNCH], nil, 'the ceremony is not done yet')
    W.fire('Events.UnitKilledInCombat', 62, 500, HERAGOR, 9)
    check_eq(rite_ran, 1, 'the Rite stand-in ran')
    check_eq(W.players[HERAGOR].props[K.LAUNCH], 1, 'the launch started inside the same event')
    check_eq(count_attached(W.players[HERAGOR], 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, 'the map was revealed')
    check_eq(ladder_percent(W.players[HERAGOR]), 20, 'four eggs reached the ladder in the same event')
end)

test('launch: the kill handler is added once however often the load screen closes', function()
    local W = world()
    W.fire('Events.LoadScreenClose')
    W.fire('Events.LoadScreenClose')
    check_eq(#W.handlers['Events.UnitKilledInCombat'], 1, 'one handler')
end)

test('launch: the kill event and the turn start together launch once', function()
    local W = world()
    W.placeable['6,5'] = true
    W.fire('Events.LoadScreenClose')
    local player = finish_ceremony(W, 6)
    W.fire('Events.UnitKilledInCombat', 62, 500, HERAGOR, 9)
    turn_start(W)
    turn_start(W)
    W.fire('Events.LoadScreenClose')
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, 'one reveal')
    check_eq(#player.cities[1].queue.created, 1, 'one Spaceport')
    check_eq(ladder_percent(player), 30, 'six eggs, 30 percent, attached once')
end)

test('launch: a missed event is made up at the next turn start', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W, 2)
    check_eq(player.props[K.LAUNCH], nil, 'nothing ran yet')
    turn_start(W)
    check_eq(player.props[K.LAUNCH], 1, 'the turn start launches')
end)

test('launch: when CreateDistrict throws or leaves nothing, CreateIncompleteDistrict places the Spaceport', function()
    for _, flag in ipairs({ 'districtFails', 'districtSilent' }) do
        local W = world()
        W.placeable['6,5'] = true
        W[flag] = true
        local player = finish_ceremony(W)
        turn_start(W)
        check_eq(#player.cities[1].queue.created, 1, flag .. ': one district')
        check_eq(player.cities[1].queue.created[1].form, 'CreateIncompleteDistrict', flag .. ': the second form')
        check_eq(player.props[K.LAUNCH_CITY], 1, flag .. ': the capital finishes the launch')
    end
end)

test('launch: CreateDistrict is the first form tried and is kept when it works', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(player.cities[1].queue.created[1].form, 'CreateDistrict', 'first form')
    check_eq(player.cities[1].queue.created[1].percent, 100, 'complete')
end)

test('launch: a failing Spaceport placement is logged and does not stop the rest', function()
    local W = world()
    W.placeable['6,5'] = true
    W.districtFailsAll = true
    local player = finish_ceremony(W, 3)
    turn_start(W)
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, 'the reveal is attached')
    check_eq(player.props[K.LAUNCH_CITY], nil, 'no city recorded')
    check_eq(ladder_percent(player), 15, 'the ladder is attached')
    check_eq(player.props[K.LAUNCH], 1, 'still launching')
end)

test('launch: no placeable plot is logged and the capital still finishes the project later', function()
    local W = world()
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 0, 'nothing placed')
    player.cities[1].queue.current = SATELLITE
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 1, 'the capital finishes it when it is current')
end)

test('launch: GRANT_ROCKETRY gives the tech once on the SPACEPORT route and can be switched off', function()
    local W = world()
    W.placeable['6,5'] = true
    finish_ceremony(W)
    turn_start(W)
    turn_start(W)
    check_eq(W.players[HERAGOR].techs[ROCKETRY_INDEX], true, 'granted by default')
    local W2 = world({ switches = { ['local GRANT_ROCKETRY = true'] = 'local GRANT_ROCKETRY = false' } })
    finish_ceremony(W2)
    turn_start(W2)
    check_eq(W2.players[HERAGOR].techs[ROCKETRY_INDEX], nil, 'not granted when switched off')
    local W3 = world({ switches = { ["local LAUNCH_ROUTE = 'SPACEPORT'"] = "local LAUNCH_ROUTE = 'PROXY'" } })
    finish_ceremony(W3)
    turn_start(W3)
    check_eq(W3.players[HERAGOR].techs[ROCKETRY_INDEX], nil, 'the PROXY route needs no tech')
end)

test('launch: a player that already has the tech keeps it and the grant is not logged twice', function()
    local W = world()
    W.players[HERAGOR].techs[ROCKETRY_INDEX] = true
    finish_ceremony(W)
    local sets = 0
    local techs = W.players[HERAGOR]:GetTechs()
    W.players[HERAGOR].GetTechs = function() return { HasTech = techs.HasTech, SetTech = function() sets = sets + 1 end } end
    turn_start(W)
    check_eq(sets, 0, 'no SetTech call')
end)

test('launch: the PROXY route unlocks the proxy project and places no district', function()
    local W = world({ switches = { ["local LAUNCH_ROUTE = 'SPACEPORT'"] = "local LAUNCH_ROUTE = 'PROXY'" } })
    W.placeable['6,5'] = true
    local player = finish_ceremony(W, 2)
    turn_start(W)
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, 'map reveal attached')
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_LAUNCH_ALLOW'), 1, 'the proxy project is unlocked')
    check_eq(#player.cities[1].queue.created, 0, 'no Spaceport')
    player.cities[1].queue.current = PROXY
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 1, 'the proxy project is finished in the capital')
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[PROXY].Index, -1, 5, 5, false)
    check_eq(player.props[K.LAUNCH], 2, 'its completion ends the launch')
    check_eq(player.props[K.SATELLITE], nil, 'the official satellite is not recorded')
end)

test('launch: the PROXY route ignores the satellite project and the SPACEPORT route ignores the proxy', function()
    local W = world({ switches = { ["local LAUNCH_ROUTE = 'SPACEPORT'"] = "local LAUNCH_ROUTE = 'PROXY'" } })
    local player = finish_ceremony(W)
    turn_start(W)
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[SATELLITE].Index, -1, 5, 5, false)
    check_eq(player.props[K.LAUNCH], 1, 'the satellite does not end a proxy launch')
    local W2 = world()
    local player2 = finish_ceremony(W2)
    turn_start(W2)
    W2.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[PROXY].Index, -1, 5, 5, false)
    check_eq(player2.props[K.LAUNCH], 1, 'the proxy does not end a spaceport launch')
end)

test('launch: a failing modifier attach is contained and the turn step still ends', function()
    local W = world()
    W.attachFails = true
    local player = finish_ceremony(W, 5)
    turn_start(W)
    check_eq(player.props[K.LAUNCH], 1, 'the launch state still advanced')
    check_eq(player.props[K.SPACE], nil, 'no rung is recorded when its attach failed')
    W.attachFails = false
    turn_start(W)
    check_eq(ladder_percent(player), 25, 'the next turn start attaches the rungs')
end)

-- ---------------------------------------------------------------- Space production ladder

test('ladder: percent follows the sacrificed eggs, 5 per egg', function()
    for _, case in ipairs({ { 0, 0 }, { 1, 5 }, { 3, 15 }, { 7, 35 }, { 10, 50 }, { 19, 95 }, { 20, 100 } }) do
        local W = world()
        local player = finish_ceremony(W, case[1])
        W.Heragor.SyncSpace(HERAGOR)
        check_eq(ladder_percent(player), case[2], case[1] .. ' eggs')
    end
end)

test('ladder: the cap is 100 percent however many eggs were sacrificed', function()
    local W = world()
    local player = finish_ceremony(W, 50)
    W.Heragor.SyncSpace(HERAGOR)
    check_eq(ladder_percent(player), 100, '50 eggs')
end)

test('ladder: nothing before the ceremony is done', function()
    local W = world()
    W.players[HERAGOR].props[K.STATE] = 1
    W.players[HERAGOR].props[K.SACRIFICE] = 12
    W.Heragor.SyncSpace(HERAGOR)
    check_eq(#W.players[HERAGOR].attached, 0, 'no rung while the blackout lasts')
end)

test('ladder: repeating the sync attaches nothing twice', function()
    local W = world()
    local player = finish_ceremony(W, 11)
    for _ = 1, 4 do W.Heragor.SyncSpace(HERAGOR) end
    turn_start(W)
    check_eq(ladder_percent(player), 55, 'eleven eggs, 55 percent')
    check_eq(#player.attached - count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 3, 'rungs 1, 2 and 8, once each')
end)

test('ladder: a load restores only the missing rungs from the recorded sum', function()
    local W = world()
    local player = finish_ceremony(W, 11)
    W.Heragor.SyncSpace(HERAGOR)
    check_eq(player.props[K.SPACE], 11, 'the recorded sum is 1 + 2 + 8')
    -- The same properties in a new session: modifiers attached before the save are in the save, the script is loaded again.
    local W2 = world()
    local again = W2.players[HERAGOR]
    again.props = { [K.STATE] = 2, [K.SACRIFICE] = 11, [K.SPACE] = 11, [K.LAUNCH] = 2 }
    W2.fire('Events.LoadScreenClose')
    check_eq(#again.attached, 0, 'nothing is attached again after the load')
    -- A rung lost from the record is attached again, the others are not.
    again.props[K.SPACE] = 3
    W2.Heragor.SyncSpace(HERAGOR)
    check_eq(count_attached(again, 'TSOD_TALRONDE_HERAGOR_SPACE_8'), 1, 'the missing rung 8')
    check_eq(count_attached(again, 'TSOD_TALRONDE_HERAGOR_SPACE_1'), 0, 'rung 1 stays')
end)

test('ladder: the rungs and their Amount in the SQL are weight times 5, and nothing exceeds the ladder size', function()
    local sql = read('src/Core/TsoDTL_Heragor.sql')
    local seen = {}
    for weight, amount in sql:gmatch("'TSOD_TALRONDE_HERAGOR_SPACE_(%d+)',%s*'Amount',%s*'(%d+)'") do
        seen[tonumber(weight)] = tonumber(amount)
        check_eq(tonumber(amount), tonumber(weight) * 5, 'rung ' .. weight)
    end
    for _, weight in ipairs({ 1, 2, 4, 8, 16 }) do check(seen[weight] ~= nil, 'rung ' .. weight .. ' exists') end
    local source = read('src/Scripts/TsoDTL_Heragor.lua')
    check(source:find('local SPACE_PER_EGG = 5 ', 1, true) ~= nil, 'the script uses 5 percent per egg')
    check(source:find('local SPACE_CAP = 100 ', 1, true) ~= nil, 'the script caps at 100 percent')
end)

-- ---------------------------------------------------------------- Data and logging

test('data: every SQL identifier names TALRONDE and the unlock and launch rows point at the right types', function()
    for _, path in ipairs({ 'src/Core/TsoDTL_Heragor.sql', 'src/Compat/TsoDTL_Compat_Heragor_Cecil.sql' }) do
        local sql = read(path)
        for literal in sql:gmatch("'([%u%d_]+)'") do
            if literal:find('TSOD', 1, true) and not literal:find('TALRONDE', 1, true) then
                check(literal == 'LEADER_TSOD_GAWAIN_CECIL' or literal == 'TRAIT_LEADER_TSOD_GAWAIN_CECIL', path .. ': ' .. literal)
            end
        end
    end
    local sql = read('src/Core/TsoDTL_Heragor.sql')
    check(sql:find("'TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW', 'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT'", 1, true) ~= nil, 'the earlier unlock uses the Rite.sql type')
    check(sql:find("'TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW', 'ProjectType', 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE'", 1, true) ~= nil, 'and the ceremony project')
    check(sql:find("'TSOD_TALRONDE_HERAGOR_REVEAL_MAP', 'MODIFIER_PLAYER_EXPLORE_ENTIRE_MAP'", 1, true) ~= nil, 'the reveal is the official explore-map type')
    local rite = read('src/Core/TsoDTL_Rite.sql')
    check(rite:find("'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT', 'COLLECTION_OWNER'", 1, true) ~= nil, 'the Rite.sql type exists')
    check(rite:find("'PROJECT_TSOD_TALRONDE_COMING_OF_AGE'", 1, true) ~= nil, 'and so does the project')
end)

test('data: the agenda, its lists and the text tags it names all exist', function()
    local sql, text = read('src/Core/TsoDTL_Heragor.sql'), read('src/Texts/TsoDTL_Text_Heragor.sql')
    for _, tag in ipairs({ 'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_NAME', 'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_DESCRIPTION',
                           'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_LOW_SCIENCE',
                           'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR', 'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR',
                           'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_SHORT_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_DESCRIPTION',
                           'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_HERAGOR' }) do
        check(text:find("'" .. tag .. "'", 1, true) ~= nil, 'text for ' .. tag)
    end
    for _, tag in ipairs({ 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE', 'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR' }) do
        check(sql:find("'" .. tag .. "'", 1, true) ~= nil, 'the SQL names ' .. tag)
    end
    local lines = 0
    for _ in text:gmatch("'LOC_DIPLO_[%u_]+_LEADER_TSOD_TALRONDE_HERAGOR_ANY'") do lines = lines + 1 end
    check_eq(lines, 62, '31 diplomacy lines in two languages')
    for _, row in ipairs({ { 'AGENDA_TSOD_TALRONDE_HERAGOR', 'HistoricalAgendas' }, { 'TRAIT_AGENDA_TSOD_TALRONDE_HERAGOR', 'AgendaTraits' } }) do
        check(sql:find("'" .. row[1] .. "'", 1, true) ~= nil, row[2] .. ' row ' .. row[1])
    end
end)

test('data: the greeting and the two attitudes towards Gawain are 8 each way and have text', function()
    local sql, text = read('src/Compat/TsoDTL_Compat_Heragor_Cecil.sql'), read('src/Texts/TsoDTL_Text_Compat_Heragor.sql')
    check(sql:find("'TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN', 'InitialValue',%s*'8'") ~= nil, 'Heragor to Gawain +8')
    check(sql:find("'TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR', 'InitialValue',%s*'8'") ~= nil, 'Gawain to Heragor +8')
    check(sql:find("'TRAIT_LEADER_TSOD_TALRONDE_HERAGOR', 'TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN'", 1, true) ~= nil, 'attached to the Heragor trait')
    check(sql:find("'TRAIT_LEADER_TSOD_GAWAIN_CECIL',     'TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR'", 1, true) ~= nil, 'and to the Gawain trait')
    for _, tag in ipairs({ 'LOC_TSOD_TALRONDE_GREETING_HERAGOR_GAWAIN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR' }) do
        check(text:find("'" .. tag .. "'", 1, true) ~= nil, 'text for ' .. tag)
    end
    check(not sql:find("'StatementKey'", 1, true), 'not an agenda: no statement key row')
end)

test('log: the helper doubles a percent sign and is the only print in the script', function()
    local source = read('src/Scripts/TsoDTL_Heragor.lua')
    local helper = source:match('local function Log%(text%)\n.-\nend')
    assert(helper, 'Log helper')
    local printed = {}
    local env = { print = function(...) table.insert(printed, table.concat({ ... }, ' ')) end, tostring = tostring }
    local chunk = assert(loadstring(helper .. '\nreturn Log', '=Heragor'))
    setfenv(chunk, env)
    local Log = chunk()
    Log('reward +30% production, 100%d done, %s %p %')
    Log(42)
    Log(nil)
    check_eq(#printed, 3, 'three prints')
    check(printed[1]:find('^%[TsoDTL%] Heragor: ') ~= nil, 'prefix')
    check((printed[1]:gsub('%%%%', '')):find('%%') == nil, 'no lone percent sign reaches print')
    local _, calls = source:gsub('[^%w_]print%(', '')
    check_eq(calls, 1, 'print is called in one place only')
end)
