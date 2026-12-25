-- Tests for src/Scripts/TsoDTL_Heragor.lua (population science steps, the rocket launch after the ceremony, the space production ladder)
-- and src/UI/TsoDTL_HeragorLaunch.lua (queueing the launch project for a human player) against the stub engine.
-- The stubs extend tests/stub_engine.lua locally: city population, districts and build queues, techs, modifier attachment, plot placement, build requests.
-- They prove the script logic and its agreement with Core/TsoDTL_Heragor.sql only; whether a request is applied, a project finishes, a district is placed or a modifier applies needs Lua.log from a game.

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
    -- districts[index]: true for a finished district, 'building' for one under construction. districtAt[index]: {x, y} of the plot it stands on.
    city.districtAt = {}
    function city:GetDistricts()
        return {
            HasDistrict = function(_, index, built)
                local state = city.districts[index]
                return state == true or (state == 'building' and not built)
            end,
            GetDistrictLocation = function(_, index)
                local at = city.districtAt[index]
                if at ~= nil then return at[1], at[2] end
            end,
        }
    end
    -- items[1] is the current production: the type name of a project or of anything else.
    city.queue = { items = {}, finished = 0, added = {}, created = {} }
    function city.queue:CurrentlyBuilding()
        local head = self.items[1]
        if head == nil then return 'NONE' end
        local project = GameInfo.Projects[head]
        if W.currentForm ~= nil and project ~= nil then return project[W.currentForm] end
        return head
    end
    function city.queue:FinishProgress()
        self.finished = self.finished + 1
        if not W.finishStuck then
            if table.remove(self.items, 1) == 'DISTRICT_SPACEPORT' then city.districts[SPACEPORT_INDEX] = true end
        end
    end
    function city.queue:AddProgress(amount)
        table.insert(self.added, amount)
        if not W.addStuck then table.remove(self.items, 1) end
    end
    function city.queue:GetSize() return #self.items end
    function city.queue:GetCurrentProductionTypeHash()
        local project = self.items[1] ~= nil and GameInfo.Projects[self.items[1]] or nil
        return self.items[1] == nil and 0 or project ~= nil and project.Hash or 1
    end
    function city.queue:GetAt(slot)
        local name = self.items[slot + 1]
        if name == nil then return nil end
        local project = GameInfo.Projects[name]
        if project ~= nil then return { Directive = 'PROJECT', ProjectType = project.Index } end
        return { Directive = 'TRAIN' }
    end
    -- CreateDistrict crashes the real game, so the stub only counts the calls.
    function city.queue:CreateDistrict() W.crashingCalls = (W.crashingCalls or 0) + 1 end
    function city.queue:CreateIncompleteDistrict(index, plotIndex, percent)
        if W.districtFails then error('cannot create') end
        if W.onCreate then W.onCreate() end
        if W.districtSilent then return end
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
    local arguments = Stub.rows('src/Core/TsoDTL_Heragor.sql').ModifierArguments
    local total = 0
    for _, name in ipairs(player.attached) do
        if name:find('HERAGOR_SPACE_', 1, true) then total = total + tonumber(assert(Stub.find_row(arguments, { ModifierId = name, Name = 'Amount' }), name).Value) end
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
    GameInfo.Projects = Stub.info_table({
        { ProjectType = CEREMONY },
        { ProjectType = SATELLITE, Cost = 900, PrereqTech = 'TECH_ROCKETRY', PrereqDistrict = 'DISTRICT_SPACEPORT' },
        { ProjectType = PROXY, Cost = 1 },
    }, 'ProjectType')
    GameInfo.GameSpeeds = Stub.info_table({ { GameSpeedType = 'GAMESPEED_STANDARD', CostMultiplier = 100 }, { GameSpeedType = 'GAMESPEED_EPIC', CostMultiplier = 150 } }, 'GameSpeedType')
    GameConfiguration = { GetGameSpeedType = function() return W.speed or 0 end }

    -- The plots around the capital belong to Heragor; only the ones in W.placeable accept a district.
    W.placeable = {}
    local plotOf = Map.GetPlot
    Map.GetPlot = function(x, y)
        local plot = plotOf(x, y)
        if plot ~= nil and plot.CanHaveDistrict == nil then
            plot.owner = (math.max(math.abs(x - 5), math.abs(y - 5)) <= 3) and HERAGOR or -1
            function plot:CanHaveDistrict(index) return index == SPACEPORT_INDEX and W.placeable[self.x .. ',' .. self.y] == true end
            function plot:GetDistrictType() return self.district or -1 end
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
    local rows = Stub.rows('src/Core/TsoDTL_Heragor.sql')
    local tiers, amounts, traits = 0, 0, 0
    for _, row in ipairs(rows.Modifiers) do
        local n = row.ModifierId:match('^TSOD_TALRONDE_HERAGOR_SCI_(%d+)$')
        if n and row.ModifierType == 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER' then
            tiers = tiers + 1
            check(tonumber(n) >= 1 and tonumber(n) <= 10, 'tier ' .. n .. ' is in range')
            if Stub.find_row(rows.ModifierArguments, { ModifierId = row.ModifierId, Name = 'Amount', Value = '4' }) then amounts = amounts + 1 end
            if Stub.find_row(rows.TraitModifiers, { TraitType = 'TRAIT_LEADER_TSOD_TALRONDE_HERAGOR', ModifierId = row.ModifierId }) then traits = traits + 1 end
        end
    end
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

-- A Spaceport under construction on the plot (x, y) of the city.
local function start_spaceport(city, x, y)
    city.districts[SPACEPORT_INDEX] = 'building'
    city.districtAt[SPACEPORT_INDEX] = { x, y }
    local plot = Map.GetPlot(x, y)
    plot.owner, plot.district = HERAGOR, SPACEPORT_INDEX
end

local SPACEPORT_CITY = 'TSOD_TALRONDE_HERAGOR_SPACEPORT_CITY'
local SPACEPORT = 'DISTRICT_SPACEPORT'

local function captured()
    local lines = {}
    print = function(text) table.insert(lines, text) end
    return lines
end

local function count_of(lines, text)
    local n = 0
    for _, line in ipairs(lines) do if line:find(text, 1, true) then n = n + 1 end end
    return n
end

test('spaceport: an unfinished one that is the current production is completed by FinishProgress and the satellite is published at once', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    local queue = player.cities[1].queue
    start_spaceport(player.cities[1], 6, 5)
    queue.items = { SPACEPORT, 'UNIT_BUILDER' }
    turn_start(W)
    check_eq(queue.finished, 1, 'FinishProgress once')
    check_eq(#queue.created, 0, 'no district created')
    check_eq(player.cities[1].districts[SPACEPORT_INDEX], true, 'finished')
    check_eq(queue.items[1], 'UNIT_BUILDER', 'the next entry takes over')
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'], SATELLITE, 'published in the same check')
    check_eq(player.props[K.LAUNCH_CITY], 1, 'in that city')
    turn_start(W)
    check_eq(player.props[SPACEPORT_CITY], -1, 'settled')
    check_eq(queue.finished, 1, 'nothing further')
end)

test('spaceport: an unfinished one that is not the current production is completed on its own plot, and no second one is placed', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    local city = player.cities[2]
    start_spaceport(city, 9, 8)
    city.queue.items = { 'UNIT_BUILDER', SPACEPORT }
    turn_start(W)
    check_eq(city.queue.finished, 0, 'FinishProgress would complete the builder, so it is not called')
    check_eq(#city.queue.created, 1, 'one call')
    check_eq(city.queue.created[1].index, SPACEPORT_INDEX, 'the Spaceport')
    check_eq(city.queue.created[1].plot, Map.GetPlot(9, 8):GetIndex(), 'on the plot it stands on')
    check_eq(city.queue.created[1].percent, 100, 'complete')
    check_eq(#player.cities[1].queue.created, 0, 'nothing placed next to the capital')
    check_eq(W.crashingCalls, nil, 'CreateDistrict is not called')
    check_eq(player.props[K.LAUNCH_CITY], 2, 'the launch is in that city')
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'], SATELLITE, 'published in the same check')
    check_eq(table.concat(city.queue.items, ' '), 'UNIT_BUILDER ' .. SPACEPORT, 'the script leaves the queue alone')
end)

test('spaceport: the Boss-kill event completes it at once', function()
    local W = world()
    W.fire('Events.LoadScreenClose')
    local player = finish_ceremony(W)
    start_spaceport(player.cities[2], 9, 8)
    W.fire('Events.UnitKilledInCombat', 62, 500, HERAGOR, 9)
    check_eq(player.cities[2].districts[SPACEPORT_INDEX], true, 'finished inside the event')
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'], SATELLITE, 'published')
end)

test('spaceport: the capital is preferred among unfinished ones', function()
    local W = world()
    local player = finish_ceremony(W)
    start_spaceport(player.cities[1], 6, 5)
    start_spaceport(player.cities[2], 9, 8)
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 1, 'the capital')
    check_eq(#player.cities[2].queue.created, 0, 'only one')
    check_eq(player.props[K.LAUNCH_CITY], 1, 'launch city')
end)

test('spaceport: a finished one elsewhere means the unfinished one is left alone', function()
    local W = world()
    local player = finish_ceremony(W)
    start_spaceport(player.cities[1], 6, 5)
    player.cities[1].queue.items = { SPACEPORT }
    player.cities[2].districts[SPACEPORT_INDEX] = true
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 0, 'not finished')
    check_eq(#player.cities[1].queue.created, 0, 'not created')
    check_eq(player.props[K.LAUNCH_CITY], 2, 'the finished one')
end)

test('spaceport: one step per check, each once, then the launch waits for the city to build it; a reload resumes at the next step', function()
    local W = world()
    W.finishStuck, W.districtSilent = true, true
    local lines = captured()
    local calls = 0
    W.onCreate = function() calls = calls + 1 end
    local player = finish_ceremony(W)
    local city = player.cities[1]
    start_spaceport(city, 6, 5)
    city.queue.items = { SPACEPORT }
    turn_start(W)
    check_eq(city.queue.finished, 1, 'step 1: FinishProgress')
    check_eq(calls, 0, 'step 2 waits for the next check')
    W.load()
    turn_start(W)
    check_eq(calls, 1, 'step 2: CreateIncompleteDistrict')
    check_eq(city.queue.finished, 1, 'step 1 is not repeated')
    for _ = 1, 4 do turn_start(W) end
    check_eq(calls, 1, 'step 2 once')
    check_eq(city.queue.finished, 1, 'step 1 once')
    check_eq(count_of(lines, 'stays unfinished'), 1, 'reported once')
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'], '', 'nothing to queue')
    check_eq(player.props[K.LAUNCH], 1, 'still launching')
    city.districts[SPACEPORT_INDEX] = true
    turn_start(W)
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'], SATELLITE, 'built by the city: published')
    check_eq(player.props[SPACEPORT_CITY], -1, 'settled')
    check_eq(W.crashingCalls, nil, 'CreateDistrict is not called')
end)

test('spaceport: without the plot of the district nothing is created and the values read are logged', function()
    local W = world()
    local lines = captured()
    local player = finish_ceremony(W)
    start_spaceport(player.cities[1], 6, 5)
    player.cities[1].districtAt[SPACEPORT_INDEX] = nil
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 0, 'nothing created')
    check_eq(count_of(lines, 'no plot for the district of city 1, location nil,nil'), 1, 'logged')
    check_eq(count_of(lines, 'stays unfinished'), 1, 'and the launch waits')

    local W2 = world()
    local player2 = finish_ceremony(W2)
    start_spaceport(player2.cities[1], 6, 5)
    Map.GetPlot(6, 5).district = nil
    turn_start(W2)
    check_eq(#player2.cities[1].queue.created, 0, 'a plot without the district is not used')
end)

test('spaceport: each step is logged before the call and its result after it, errors included', function()
    local W = world()
    local lines = captured()
    local player = finish_ceremony(W)
    start_spaceport(player.cities[1], 6, 5)
    local before
    W.onCreate = function() before = lines[#lines] end
    turn_start(W)
    check(before ~= nil and before:find('Spaceport step 2 in city 1: CreateIncompleteDistrict at 100 on plot 6,5', 1, true) ~= nil, 'the line before the call')
    check_eq(count_of(lines, 'Spaceport step 2 returned without error, complete true'), 1, 'the result')

    local W2 = world()
    local lines2 = captured()
    W2.districtFails = true
    local player2 = finish_ceremony(W2)
    start_spaceport(player2.cities[1], 6, 5)
    turn_start(W2)
    check_eq(count_of(lines2, 'cannot create, complete false'), 1, 'the error')
end)

test('spaceport: one that is lost before it is finished is dropped', function()
    local W = world()
    W.districtSilent = true
    local player = finish_ceremony(W)
    start_spaceport(player.cities[1], 6, 5)
    turn_start(W)
    player.cities[1].districts[SPACEPORT_INDEX] = nil
    turn_start(W)
    check_eq(player.props[SPACEPORT_CITY], -1, 'dropped')
end)

test('launch: the project is finished when it is the current production, and not before', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    local queue = player.cities[1].queue
    turn_start(W)
    check_eq(queue.finished, 0, 'not current: nothing finished')
    queue.items = { 'UNIT_BUILDER', SATELLITE }
    turn_start(W)
    check_eq(queue.finished, 0, 'behind another build: nothing finished')
    queue.items = { SATELLITE, 'UNIT_BUILDER' }
    turn_start(W)
    check_eq(queue.finished, 1, 'current by type name: finished')
    check_eq(queue.items[1], 'UNIT_BUILDER', 'the next entry takes over')
    check_eq(#queue.added, 0, 'no AddProgress when FinishProgress worked')
    turn_start(W)
    check_eq(queue.finished, 1, 'another current build is left alone')
end)

test('launch: CurrentlyBuilding as index or hash is recognised', function()
    for _, form in ipairs({ 'Index', 'Hash' }) do
        local W = world()
        W.placeable['6,5'], W.currentForm = true, form
        local player = finish_ceremony(W)
        player.cities[1].queue.items = { SATELLITE }
        turn_start(W)
        check_eq(player.cities[1].queue.finished, 1, 'current by ' .. form)
    end
end)

test('launch: a project still queued after FinishProgress gets its cost by AddProgress at the next check, not in the same one', function()
    for _, case in ipairs({ { speed = nil, amount = 900 }, { speed = 1, amount = 1350 } }) do
        local W = world()
        W.placeable['6,5'], W.finishStuck, W.speed = true, true, case.speed
        local player = finish_ceremony(W)
        local queue = player.cities[1].queue
        queue.items = { SATELLITE, 'UNIT_BUILDER' }
        turn_start(W)
        check_eq(queue.finished, 1, 'FinishProgress first')
        check_eq(#queue.added, 0, 'nothing added in the same check')
        turn_start(W)
        check_eq(queue.finished, 1, 'no second FinishProgress')
        check_eq(#queue.added, 1, 'one AddProgress')
        check_eq(queue.added[1], case.amount, 'the cost at the game speed')
        check_eq(queue.items[1], 'UNIT_BUILDER', 'the project left the queue')
        turn_start(W)
        check_eq(#queue.added, 1, 'nothing further')
    end
end)

test('launch: AddProgress is repeated while the project stays, and the retry starts over once it left the queue', function()
    local W = world()
    W.placeable['6,5'], W.finishStuck, W.addStuck = true, true, true
    local player = finish_ceremony(W)
    local queue = player.cities[1].queue
    queue.items = { SATELLITE }
    turn_start(W)
    turn_start(W)
    turn_start(W)
    check_eq(queue.finished, 1, 'one FinishProgress')
    check_eq(#queue.added, 2, 'AddProgress at every later check')
    queue.items = {}
    turn_start(W)
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_TRIED'], 0, 'the flag is cleared when the project is gone')
    queue.items = { SATELLITE }
    turn_start(W)
    check_eq(queue.finished, 2, 'FinishProgress again after it was queued again')
end)

test('launch: a Spaceport under construction publishes nothing until it is built, and a finished one elsewhere wins', function()
    local KEY = 'TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'
    local W = world()
    W.districtSilent = true
    W.players[HERAGOR].cities[1].districts[SPACEPORT_INDEX] = 'building'
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 0, 'no second Spaceport placed')
    check_eq(player.props[KEY], '', 'nothing to queue ahead of the district')
    player.cities[1].districts[SPACEPORT_INDEX] = true
    turn_start(W)
    check_eq(player.props[KEY], SATELLITE, 'built: published')
    check_eq(player.props[K.LAUNCH_CITY], 1, 'in that city')

    local W2 = world()
    W2.districtSilent = true
    W2.players[HERAGOR].cities[1].districts[SPACEPORT_INDEX] = 'building'
    local player2 = finish_ceremony(W2)
    turn_start(W2)
    player2.cities[2].districts[SPACEPORT_INDEX] = true
    turn_start(W2)
    check_eq(player2.props[K.LAUNCH_CITY], 2, 'the city with the finished one')
    check_eq(player2.props[KEY], SATELLITE, 'published for it')
end)

test('launch: the queued project is published only when the city can take it', function()
    local KEY = 'TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'
    local W = world()
    check_eq(W.players[HERAGOR].props[KEY], nil, 'nothing before the ceremony')
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(player.props[KEY], SATELLITE, 'Spaceport placed and Rocketry granted: publishable at once')
    check_eq(player.props[K.LAUNCH_CITY], 1, 'in the capital')

    local W2 = world()
    local player2 = finish_ceremony(W2)
    turn_start(W2)
    check_eq(player2.props[KEY], '', 'no plot for a Spaceport: nothing to queue')
    player2.cities[2].districts[SPACEPORT_INDEX] = true
    turn_start(W2)
    check_eq(player2.props[KEY], SATELLITE, 'a Spaceport built later counts')
    check_eq(player2.props[K.LAUNCH_CITY], 2, 'the city that has it')
    player2.cities[2].queue.items = { SATELLITE }
    turn_start(W2)
    check_eq(player2.cities[2].queue.finished, 1, 'finished there')

    local W3 = world({ switches = { ['local GRANT_ROCKETRY = true'] = 'local GRANT_ROCKETRY = false' } })
    W3.placeable['6,5'] = true
    local player3 = finish_ceremony(W3)
    turn_start(W3)
    check_eq(player3.props[KEY], '', 'no Rocketry: nothing to queue')
    player3.techs[ROCKETRY_INDEX] = true
    turn_start(W3)
    check_eq(player3.props[KEY], SATELLITE, 'once researched')

    local W4 = world({ switches = { ["local LAUNCH_ROUTE = 'SPACEPORT'"] = "local LAUNCH_ROUTE = 'PROXY'" } })
    local player4 = finish_ceremony(W4)
    turn_start(W4)
    check_eq(player4.props[KEY], PROXY, 'the proxy project needs neither district nor tech')
    check_eq(player4.props[K.LAUNCH_CITY], 1, 'in the capital')
end)

test('launch: the request of the UI finishes the queued project for Heragor only and only while launching', function()
    local EVENT = 'GameEvents.TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH'
    local W = world()
    W.placeable['6,5'] = true
    local player = W.players[HERAGOR]
    local queue = player.cities[1].queue
    queue.items = { SATELLITE }
    check_eq(W.fire(EVENT, HERAGOR, {}), 1, 'one handler')
    check_eq(queue.finished, 0, 'before the ceremony is done')
    finish_ceremony(W)
    W.players[ANDAR].props[K.STATE] = 2
    W.players[ANDAR].cities[1].queue.items = { SATELLITE }
    W.fire(EVENT, ANDAR, {})
    check_eq(W.players[ANDAR].cities[1].queue.finished, 0, 'another leader')
    W.fire(EVENT, HERAGOR, {})
    check_eq(queue.finished, 1, 'finished inside the turn')
    queue.items = { SATELLITE }
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[SATELLITE].Index, -1, 6, 5, false)
    W.fire(EVENT, HERAGOR, {})
    check_eq(queue.finished, 1, 'nothing once launched')
end)

test('launch: the completion event ends the launch and later turns do nothing', function()
    local W = world()
    W.placeable['6,5'] = true
    local player = finish_ceremony(W)
    turn_start(W)
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[SATELLITE].Index, -1, 6, 5, false)
    check_eq(player.props[K.LAUNCH], 2, 'launched')
    check_eq(player.props[K.SATELLITE], 1, 'the satellite is remembered')
    player.cities[1].queue.items = { SATELLITE }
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

test('launch: the Spaceport is placed by CreateIncompleteDistrict at 100 percent, never by CreateDistrict', function()
    for _, flag in ipairs({ 'none', 'districtFails', 'districtSilent' }) do
        local W = world()
        W.placeable['6,5'] = true
        W[flag] = true
        local player = finish_ceremony(W)
        turn_start(W)
        check_eq(W.crashingCalls, nil, flag .. ': CreateDistrict is not called')
        if flag == 'none' then
            check_eq(player.cities[1].queue.created[1].form, 'CreateIncompleteDistrict', 'the form')
            check_eq(player.cities[1].queue.created[1].percent, 100, 'complete')
        end
    end
end)

test('launch: a failing Spaceport placement is logged and does not stop the rest', function()
    for _, flag in ipairs({ 'districtFails', 'districtSilent' }) do
        local W = world()
        W.placeable['6,5'] = true
        W[flag] = true
        local player = finish_ceremony(W, 3)
        turn_start(W)
        check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, flag .. ': the reveal is attached')
        check_eq(player.props[K.LAUNCH_CITY], nil, flag .. ': no city recorded')
        check_eq(ladder_percent(player), 15, flag .. ': the ladder is attached')
        check_eq(player.props[K.LAUNCH], 1, flag .. ': still launching')
    end
end)

test('launch: no placeable plot is logged and the capital still finishes the project later', function()
    local W = world()
    local player = finish_ceremony(W)
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 0, 'nothing placed')
    player.cities[1].queue.items = { SATELLITE }
    turn_start(W)
    check_eq(player.cities[1].queue.finished, 1, 'the capital finishes it when it is current')
end)

test('launch: with no legal plot anywhere the placement is tried again each turn, logged once, and lands when a plot opens', function()
    local W = world()
    local lines = captured()
    local player = finish_ceremony(W)
    for _ = 1, 5 do turn_start(W) end
    check_eq(#player.cities[1].queue.created + #player.cities[2].queue.created, 0, 'nothing placed')
    check_eq(count_of(lines, 'no plot for a Spaceport'), 1, 'logged once in five turns')
    check_eq(count_of(lines, 'no city can take the launch project yet'), 1, 'so is the wait')
    check_eq(W.crashingCalls, nil, 'CreateDistrict is not called')
    W.placeable['6,5'] = true
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 1, 'placed at the next turn start')
    check_eq(player.props[K.LAUNCH_CITY], 1, 'in that city')
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'], SATELLITE, 'published in the same check')
    for _ = 1, 3 do turn_start(W) end
    check_eq(#player.cities[1].queue.created, 1, 'once')
    check_eq(count_attached(player, 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP'), 1, 'the retries attach nothing again')
end)

test('launch: a city other than the capital takes the Spaceport when only it has a legal plot', function()
    local W = world()
    local player = finish_ceremony(W)
    local plot = Map.GetPlot(10, 10)      -- ring 2 of the second city, out of reach of the capital
    plot.owner = HERAGOR
    W.placeable['10,10'] = true
    turn_start(W)
    check_eq(#player.cities[1].queue.created, 0, 'nothing next to the capital')
    check_eq(#player.cities[2].queue.created, 1, 'the second city takes it')
    check_eq(player.cities[2].queue.created[1].plot, plot:GetIndex(), 'on the legal plot')
    check_eq(player.props[K.LAUNCH_CITY], 2, 'and finishes the launch')
    check_eq(player.props['TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'], SATELLITE, 'published for it')
end)

test('launch: a city founded after the ceremony takes the Spaceport at the next turn start', function()
    local W = world()
    local player = finish_ceremony(W)
    turn_start(W)
    local city = add_city(W, player, 3, 1, 1, 1)
    Map.GetPlot(2, 1).owner = HERAGOR
    W.placeable['2,1'] = true
    turn_start(W)
    check_eq(#city.queue.created, 1, 'placed by the retry')
    check_eq(player.props[K.LAUNCH_CITY], 3, 'the new city')
end)

test('launch: a placement that keeps failing is tried again each turn and logged once', function()
    for _, flag in ipairs({ 'districtFails', 'districtSilent' }) do
        local W = world()
        local lines = captured()
        local calls = 0
        W.onCreate = function() calls = calls + 1 end
        W.placeable['6,5'], W[flag] = true, true
        finish_ceremony(W)
        for _ = 1, 4 do turn_start(W) end
        check_eq(count_of(lines, 'did not place the district'), 1, flag .. ': the failure is logged once')
        check_eq(count_of(lines, ': not placed'), 1, flag .. ': so is the outcome')
        if flag == 'districtSilent' then check_eq(calls, 4, 'one try per turn') end
        W[flag] = false
        turn_start(W)
        check_eq(count_of(lines, ': placed'), 1, flag .. ': the success is logged')
        check_eq(W.players[HERAGOR].props[K.LAUNCH_CITY], 1, flag .. ': the launch city is recorded')
    end
end)

test('launch: a Spaceport the player is building is not doubled by the retry', function()
    local W = world()
    local player = finish_ceremony(W)
    turn_start(W)
    W.placeable['6,5'] = true
    start_spaceport(player.cities[2], 9, 8)
    for _ = 1, 3 do turn_start(W) end
    check_eq(#player.cities[1].queue.created + #player.cities[2].queue.created, 0, 'nothing placed beside it')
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
    player.cities[1].queue.items = { PROXY }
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
    local seen = {}
    for _, row in ipairs(Stub.rows('src/Core/TsoDTL_Heragor.sql').ModifierArguments) do
        local weight = row.ModifierId:match('^TSOD_TALRONDE_HERAGOR_SPACE_(%d+)$')
        if weight and row.Name == 'Amount' then
            seen[tonumber(weight)] = tonumber(row.Value)
            check_eq(tonumber(row.Value), tonumber(weight) * 5, 'rung ' .. weight)
        end
    end
    for _, weight in ipairs({ 1, 2, 4, 8, 16 }) do check(seen[weight] ~= nil, 'rung ' .. weight .. ' exists') end
    local source = read('src/Scripts/TsoDTL_Heragor.lua')
    check(source:find('local SPACE_PER_EGG = 5 ', 1, true) ~= nil, 'the script uses 5 percent per egg')
    check(source:find('local SPACE_CAP = 100 ', 1, true) ~= nil, 'the script caps at 100 percent')
end)

-- ---------------------------------------------------------------- Data and logging

local function has_row(list, want, what) check(Stub.find_row(list, want) ~= nil, what) end

test('data: every SQL identifier names TALRONDE and the unlock and launch rows point at the right types', function()
    for literal in read('src/Core/TsoDTL_Heragor.sql'):gmatch("'([%u%d_]+)'") do
        check(not literal:find('TSOD', 1, true) or literal:find('TALRONDE', 1, true), 'Core/TsoDTL_Heragor.sql: ' .. literal)
    end
    local compat = Stub.rows('src/Compat/TsoDTL_Compat_Leaders.sql')
    for _, name in ipairs({ 'Requirements', 'RequirementArguments', 'RequirementSets', 'RequirementSetRequirements', 'Modifiers', 'ModifierArguments', 'ModifierStrings', 'TraitModifiers',
                            'TSOD_TALRONDE_GreetingPairs' }) do
        for _, row in ipairs(compat[name]) do
            local cells, heragor = {}, false
            for _, value in pairs(row) do
                table.insert(cells, tostring(value))
                heragor = heragor or tostring(value):find('HERAGOR', 1, true) ~= nil
            end
            for _, value in ipairs(heragor and cells or {}) do
                if value:find('TSOD', 1, true) and not value:find('TALRONDE', 1, true) then
                    check(value == 'LEADER_TSOD_GAWAIN_CECIL' or value == 'TRAIT_LEADER_TSOD_GAWAIN_CECIL', 'Compat ' .. name .. ': ' .. value)
                end
            end
        end
    end
    local rows = Stub.rows('src/Core/TsoDTL_Heragor.sql')
    has_row(rows.Modifiers, { ModifierId = 'TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW', ModifierType = 'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT' }, 'the earlier unlock uses the Rite.sql type')
    has_row(rows.ModifierArguments, { ModifierId = 'TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW', Name = 'ProjectType', Value = CEREMONY }, 'and the ceremony project')
    has_row(rows.Modifiers, { ModifierId = 'TSOD_TALRONDE_HERAGOR_REVEAL_MAP', ModifierType = 'MODIFIER_PLAYER_EXPLORE_ENTIRE_MAP' }, 'the reveal is the official explore-map type')
    local rite = Stub.rows('src/Core/TsoDTL_Rite.sql')
    has_row(rite.DynamicModifiers, { ModifierType = 'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT', CollectionType = 'COLLECTION_OWNER' }, 'the Rite.sql type exists')
    has_row(rite.Projects, { ProjectType = CEREMONY }, 'and so does the project')
end)

test('data: the agenda, its lists and the text tags it names all exist', function()
    local agendas, text = Stub.rows('src/Core/TsoDTL_LeaderAgendas.sql'), read('src/Texts/TsoDTL_Text_Heragor.sql')
    for _, tag in ipairs({ 'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_NAME', 'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_DESCRIPTION',
                           'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_LOW_SCIENCE',
                           'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR', 'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR',
                           'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_SHORT_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_DESCRIPTION',
                           'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_HERAGOR' }) do
        check(text:find("'" .. tag .. "'", 1, true) ~= nil, 'text for ' .. tag)
    end
    for _, tag in ipairs({ 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE', 'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR' }) do
        has_row(agendas.ModifierArguments, { Value = tag }, 'the SQL names ' .. tag)
    end
    local lines = 0
    for _ in text:gmatch("'LOC_DIPLO_[%u_]+_LEADER_TSOD_TALRONDE_HERAGOR_ANY'") do lines = lines + 1 end
    check_eq(lines, 62, '31 diplomacy lines in two languages')
    has_row(agendas.HistoricalAgendas, { LeaderType = HERAGOR_LEADER, AgendaType = 'AGENDA_TSOD_TALRONDE_HERAGOR' }, 'HistoricalAgendas row')
    has_row(agendas.AgendaTraits, { AgendaType = 'AGENDA_TSOD_TALRONDE_HERAGOR', TraitType = 'TRAIT_AGENDA_TSOD_TALRONDE_HERAGOR' }, 'AgendaTraits row')
end)

test('data: the greeting and the two attitudes towards Gawain are 8 each way and have text', function()
    local rows, text = Stub.rows('src/Compat/TsoDTL_Compat_Leaders.sql'), read('src/Texts/TsoDTL_Text_Compat_Heragor.sql')
    has_row(rows.ModifierArguments, { ModifierId = 'TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN', Name = 'InitialValue', Value = '8' }, 'Heragor to Gawain +8')
    has_row(rows.ModifierArguments, { ModifierId = 'TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR', Name = 'InitialValue', Value = '8' }, 'Gawain to Heragor +8')
    has_row(rows.TraitModifiers, { TraitType = 'TRAIT_LEADER_TSOD_TALRONDE_HERAGOR', ModifierId = 'TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN' }, 'attached to the Heragor trait')
    has_row(rows.TraitModifiers, { TraitType = 'TRAIT_LEADER_TSOD_GAWAIN_CECIL', ModifierId = 'TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR' }, 'and to the Gawain trait')
    for _, tag in ipairs({ 'LOC_TSOD_TALRONDE_GREETING_HERAGOR_GAWAIN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR' }) do
        check(text:find("'" .. tag .. "'", 1, true) ~= nil, 'text for ' .. tag)
    end
    check(Stub.find_row(rows.ModifierArguments, { Name = 'StatementKey' }) == nil, 'not an agenda: no statement key row')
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

-- ---------------------------------------------------------------- UI: queueing the launch project

local APPEND, REPLACE_AT, SWAP = 'APPEND', 'REPLACE_AT', 'SWAP'
local KEY_PROJECT = 'TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT'

-- Build requests are recorded and only take effect in W.apply(), the way the engine applies them after the call; W.deliver() hands the script operations to Gameplay.
local function load_ui(W)
    W.requests, W.operations, W.logs = {}, {}, {}
    W.localPlayer = HERAGOR
    print = function(text) table.insert(W.logs, text) end
    CityOperationTypes = {
        BUILD = 'BUILD', PARAM_PROJECT_TYPE = 'PROJECT', PARAM_INSERT_MODE = 'MODE', PARAM_QUEUE_SOURCE_LOCATION = 'SOURCE',
        PARAM_QUEUE_DESTINATION_LOCATION = 'DEST', VALUE_APPEND = APPEND, VALUE_REPLACE_AT = REPLACE_AT, VALUE_SWAP = SWAP,
    }
    CityProductionDirectives = { PROJECT = 'PROJECT', TRAIN = 'TRAIN' }
    PlayerOperations = { EXECUTE_SCRIPT = 'EXECUTE_SCRIPT' }
    CityManager = { RequestOperation = function(city, operation, parameters)
        assert(operation == 'BUILD')
        table.insert(W.requests, { city = city, mode = parameters.MODE, project = parameters.PROJECT, source = parameters.SOURCE, dest = parameters.DEST })
    end }
    UI = { RequestPlayerOperation = function(playerID, operation, parameters)
        table.insert(W.operations, { player = playerID, operation = operation, name = parameters.OnStart })
    end }
    for _, id in ipairs({ HERAGOR, ANDAR }) do
        local player = W.players[id]
        player.advanced = {}
        function player:GetStats() return { GetNumProjectsAdvanced = function(_, index) return player.advanced[index] or 0 end } end
    end
    W.sent = 0
    function W.apply()
        local pending = W.requests
        W.requests = {}
        for _, r in ipairs(pending) do
            W.sent = W.sent + 1
            if not W.ignoreRequests then
                local items, name = r.city.queue.items, nil
                for row in GameInfo.Projects() do if row.Hash == r.project then name = row.ProjectType end end
                if r.mode == APPEND then
                    table.insert(items, name)
                elseif r.mode == REPLACE_AT then
                    items[r.dest + 1] = name
                elseif r.mode == SWAP then
                    items[r.source + 1], items[r.dest + 1] = items[r.dest + 1], items[r.source + 1]
                end
                W.fire('Events.CityProductionQueueChanged', r.city:GetOwner(), r.city:GetID())
            end
            W.fire('Events.GameCoreEventPublishComplete')
        end
    end
    function W.settle() for _ = 1, 20 do if #W.requests == 0 then break end W.apply() end end
    function W.deliver()
        local pending = W.operations
        W.operations = {}
        for _, o in ipairs(pending) do W.fire('GameEvents.' .. o.name, o.player, {}) end
    end
    assert(loadstring(read('src/UI/TsoDTL_HeragorLaunch.lua'), '=TsoDTL_HeragorLaunch.lua'))()
end

-- The UI alone: a launching Heragor with the properties Gameplay publishes; items is the capital's queue.
local function launching(items)
    local W = world()
    W.handlers = {}
    load_ui(W)
    local player = W.players[HERAGOR]
    player.props[K.STATE], player.props[K.LAUNCH], player.props[K.LAUNCH_CITY], player.props[KEY_PROJECT] = 2, 1, 1, SATELLITE
    player.cities[1].queue.items = items
    return W, player.cities[1].queue
end

local function turn_begin(W) W.fire('Events.LocalPlayerTurnBegin') end

local function next_turn(W)
    W.turn = W.turn + 1
    turn_begin(W)
end

test('ui: the project is appended, moved to the head one swap at a time and finished; the other entries keep their order', function()
    local W, queue = launching({ 'UNIT_BUILDER', 'BUILDING_MONUMENT', 'UNIT_SETTLER' })
    turn_begin(W)
    local modes = {}
    for _ = 1, 10 do
        for _, r in ipairs(W.requests) do table.insert(modes, r.mode .. (r.source and (':' .. r.source .. '>' .. r.dest) or '')) end
        if #W.requests == 0 then break end
        W.apply()
    end
    check_eq(table.concat(modes, ' '), 'APPEND SWAP:3>2 SWAP:2>1 SWAP:1>0', 'the requests')
    check_eq(table.concat(queue.items, ' '), SATELLITE .. ' UNIT_BUILDER BUILDING_MONUMENT UNIT_SETTLER', 'the queue afterwards')
    check_eq(#W.operations, 1, 'one finish request')
    check_eq(W.operations[1].name, 'TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH', 'the command')
    check_eq(W.operations[1].operation, 'EXECUTE_SCRIPT', 'as a player operation')
    check_eq(W.operations[1].player, HERAGOR, 'for the local player')
    for _ = 1, 3 do W.fire('Events.GameCoreEventPublishComplete') end
    check_eq(#W.requests + #W.operations, 1, 'later events send nothing new')
end)

test('ui: an empty queue takes the single-slot request and a full queue gives up its last entry', function()
    local W, queue = launching({})
    turn_begin(W)
    check_eq(W.requests[1].mode, REPLACE_AT, 'empty: REPLACE_AT')
    check_eq(W.requests[1].dest, 0, 'slot 0')
    W.settle()
    check_eq(queue.items[1], SATELLITE, 'the project is current')
    check_eq(#W.operations, 1, 'and finished')

    local items = {}
    for i = 1, 8 do items[i] = 'UNIT_' .. i end
    local W2, queue2 = launching(items)
    turn_begin(W2)
    check_eq(W2.requests[1].mode, REPLACE_AT, 'full: REPLACE_AT')
    check_eq(W2.requests[1].dest, 7, 'the last slot')
    W2.settle()
    check_eq(table.concat(queue2.items, ' '), SATELLITE .. ' UNIT_1 UNIT_2 UNIT_3 UNIT_4 UNIT_5 UNIT_6 UNIT_7', 'seven entries stay in order')

    local items7 = {}
    for i = 1, 7 do items7[i] = 'UNIT_' .. i end
    local W3 = launching(items7)
    turn_begin(W3)
    check_eq(W3.requests[1].mode, APPEND, 'one free slot: appended')
end)

test('ui: events before a request takes effect send nothing twice, and a request without effect is sent again next turn', function()
    local W, queue = launching({ 'UNIT_BUILDER' })
    turn_begin(W)
    for _ = 1, 4 do W.fire('Events.GameCoreEventPublishComplete') end
    check_eq(#W.requests, 1, 'one append while it is pending')
    W.ignoreRequests = true
    W.apply()
    check_eq(#W.requests, 0, 'no retry inside the turn')
    W.ignoreRequests = false
    turn_begin(W)
    check_eq(#W.requests, 0, 'nor when the turn begins again on the same turn number')
    next_turn(W)
    check_eq(#W.requests, 1, 'the next turn sends it again')
    W.apply()
    for _ = 1, 3 do W.fire('Events.GameCoreEventPublishComplete') end
    check_eq(#W.requests, 1, 'one swap while it is pending')
    W.ignoreRequests = true
    W.apply()
    check_eq(#W.requests, 0, 'a swap without effect is not repeated inside the turn')
    W.ignoreRequests = false
    next_turn(W)
    check_eq(W.requests[1].mode, SWAP, 'and is repeated next turn, with no second append')
    W.settle()
    check_eq(table.concat(queue.items, ' '), SATELLITE .. ' UNIT_BUILDER', 'the queue')
end)

test('ui: a project that is already queued is only moved, or only finished', function()
    local W, queue = launching({ 'UNIT_BUILDER', SATELLITE, 'UNIT_SETTLER' })
    W.fire('Events.LoadScreenClose')
    check_eq(#W.requests, 1, 'one request after a load')
    check_eq(W.requests[1].mode, SWAP, 'a swap, no append')
    W.settle()
    check_eq(table.concat(queue.items, ' '), SATELLITE .. ' UNIT_BUILDER UNIT_SETTLER', 'the order behind it')

    local W2 = launching({ SATELLITE })
    W2.fire('Events.LoadScreenClose')
    check_eq(#W2.requests, 0, 'at the head: no build request')
    check_eq(#W2.operations, 1, 'only the finish request')
    W2.deliver()
    W2.fire('Events.GameCoreEventPublishComplete')
    check_eq(#W2.operations, 0, 'once per turn')
    check_eq(#W2.requests, 0, 'the finished project is not queued again in the same turn')
    W2.players[HERAGOR].cities[1].queue.items = { SATELLITE }
    turn_begin(W2)
    check_eq(#W2.operations, 0, 'the turn begins again on the same turn number: nothing')
    next_turn(W2)
    check_eq(#W2.operations, 1, 'still at the head next turn: asked again')
end)

-- Test-log round 10: a popup held the event queue, 24 end-turn requests gave 24 LocalPlayerTurnBegin events that arrived together and the queue grew to 24.
test('ui: turn-begin events that arrive together before a request is applied add the project once', function()
    local W, queue = launching({ 'UNIT_BUILDER' })
    for _ = 1, 24 do
        turn_begin(W)
        W.fire('Events.GameCoreEventPublishComplete')
    end
    check_eq(#W.requests, 1, 'one request from 24 turn-begin events')
    check_eq(W.requests[1].mode, APPEND, 'the append')
    W.apply()
    for _ = 1, 24 do turn_begin(W) end
    check_eq(#W.requests, 1, 'one swap from 24 more')
    check_eq(W.requests[1].mode, SWAP, 'a swap, no second append')
    W.settle()
    for _ = 1, 24 do turn_begin(W) end
    check_eq(table.concat(queue.items, ' '), SATELLITE .. ' UNIT_BUILDER', 'one copy in the queue')
    check_eq(#W.operations, 1, 'one finish request')
    table.remove(queue.items, 1)          -- Gameplay finishes it; the completion count is not readable here yet
    W.operations = {}
    for _ = 1, 24 do turn_begin(W) end
    check_eq(#W.requests + #W.operations, 0, 'nothing after the finish on the same turn')
end)

test('ui: a queued project is found behind more entries than the panel shows, and is moved instead of added', function()
    local items = {}
    for i = 1, 9 do items[i] = 'UNIT_' .. i end
    items[10] = SATELLITE
    local W, queue = launching(items)
    turn_begin(W)
    check_eq(#W.requests, 1, 'one request')
    check_eq(W.requests[1].mode, SWAP, 'a swap')
    check_eq(W.requests[1].source, 9, 'from its slot')
    W.settle()
    check_eq(queue.items[1], SATELLITE, 'at the head')
    check_eq(#queue.items, 10, 'no entry added')
end)

test('ui: nothing for another leader, an AI Heragor, before or after the launch, or while the city cannot take the project', function()
    local cases = {
        andar_is_local = function(W) W.localPlayer = ANDAR end,
        no_local_player = function(W) W.localPlayer = -1 end,
        not_started = function(W) W.players[HERAGOR].props[K.LAUNCH] = nil end,
        launched = function(W) W.players[HERAGOR].props[K.LAUNCH] = 2 end,
        not_ready = function(W) W.players[HERAGOR].props[KEY_PROJECT] = '' end,
        no_city = function(W) W.players[HERAGOR].props[K.LAUNCH_CITY] = 99 end,
        completed_already = function(W) W.players[HERAGOR].advanced[GameInfo.Projects[SATELLITE].Index] = 1 end,
    }
    for name, setup in pairs(cases) do
        local W = launching({ 'UNIT_BUILDER' })
        setup(W)
        turn_begin(W)
        W.fire('Events.LoadScreenClose')
        W.fire('Events.GameCoreEventPublishComplete')
        check_eq(#W.requests + #W.operations, 0, name)
    end
end)

test('ui: a failing check is logged once per turn and does not raise', function()
    local W, queue = launching({ 'UNIT_BUILDER' })
    queue.GetCurrentProductionTypeHash = function() error('boom') end
    local function failures()
        local n = 0
        for _, line in ipairs(W.logs) do if line:find('HeragorLaunch: failed', 1, true) then n = n + 1 end end
        return n
    end
    turn_begin(W)
    for _ = 1, 3 do W.fire('Events.GameCoreEventPublishComplete') end
    check_eq(failures(), 1, 'once in the turn')
    next_turn(W)
    check_eq(failures(), 2, 'again in the next')
end)

test('ui: a ceremony that ends in the middle of a turn is launched in the same turn, and the queue is as before', function()
    local W = world()
    load_ui(W)
    W.placeable['6,5'] = true
    local queue = W.players[HERAGOR].cities[1].queue
    queue.items = { 'UNIT_BUILDER', 'BUILDING_MONUMENT' }
    -- A stand-in for the Rite handler, registered first.
    Events.UnitKilledInCombat.Add(function() W.players[HERAGOR].props[K.STATE] = 2 end)
    W.fire('Events.LoadScreenClose')
    turn_begin(W)
    check_eq(#W.requests, 0, 'nothing before the ceremony is done')
    W.fire('Events.UnitKilledInCombat', 62, 500, HERAGOR, 9)
    W.fire('Events.GameCoreEventPublishComplete')
    W.settle()
    check_eq(queue.items[1], SATELLITE, 'queued at the head')
    W.deliver()
    check_eq(queue.finished, 1, 'finished by the request')
    check_eq(table.concat(queue.items, ' '), 'UNIT_BUILDER BUILDING_MONUMENT', 'the queue is as before')
    W.players[HERAGOR].advanced[GameInfo.Projects[SATELLITE].Index] = 1
    W.fire('Events.CityProjectCompleted', HERAGOR, 1, GameInfo.Projects[SATELLITE].Index, -1, 6, 5, false)
    W.fire('Events.GameCoreEventPublishComplete')
    turn_start(W)
    turn_begin(W)
    check_eq(W.players[HERAGOR].props[K.LAUNCH], 2, 'launched')
    check_eq(#W.requests + #W.operations, 0, 'nothing further')
    check_eq(W.sent, 3, 'one append and two swaps in all')
end)

