-- Tests for the Sacred Festival belief (#78): src/Scripts/TsoDTL_Belief.lua against the stub engine, the rows of Core/TsoDTL_Belief.sql and its text.
-- The stubs below extend tests/stub_engine.lua locally: religions with beliefs, majority religions, city districts and buildings, plot distance, game speed.
-- They prove the script logic and the consistency of the data. Whether the belief modifiers reach the cities, whether Gameplay reads a religion's Beliefs
-- and whether the pressure moves needs Lua.log and the UI state of a real game (tests/belief_harness/RUN.txt, tests/probes/x13_*.lua, x14_*.lua, x15_*.lua).

local Stub = require('stub_engine')

local real_print = print

local CIV, ROME = 'CIVILIZATION_TSOD_TALRONDE', 'CIVILIZATION_ROME'
local BELIEF = 'BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL'
local EC, WATER, HOLY = 'PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL', 'PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER', 'PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE'
local GATE = 'BUILDING_TSOD_TALRONDE_FESTIVAL_READY'
local CENTER, ARENA_DISTRICT, WATER_PARK, HOLY_SITE = 'DISTRICT_CITY_CENTER', 'DISTRICT_ENTERTAINMENT_COMPLEX', 'DISTRICT_WATER_ENTERTAINMENT_COMPLEX', 'DISTRICT_HOLY_SITE'
local ECSTATIC, BY = 'TSOD_TALRONDE_ECSTATIC', 'TSOD_TALRONDE_ECSTATIC_BY'
local FESTIVAL_FAITH, OTHER_FAITH = 3, 4  -- religion indices: the first holds the belief, the second does not
local COMPLETED = 'Events.CityProjectCompleted'

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

local BUILDING_ROWS = {
    { BuildingType = 'BUILDING_ARENA', PrereqDistrict = ARENA_DISTRICT },
    { BuildingType = GATE, PrereqDistrict = CENTER, InternalOnly = true },
}

local DISTRICTS = { CENTER, ARENA_DISTRICT, WATER_PARK, HOLY_SITE, 'DISTRICT_LAVRA', 'DISTRICT_STREET_CARNIVAL', 'DISTRICT_WATER_STREET_CARNIVAL',
    'DISTRICT_HIPPODROME', 'DISTRICT_COMMERCIAL_HUB' }

local REPLACEMENTS = {
    DISTRICT_LAVRA = HOLY_SITE, DISTRICT_STREET_CARNIVAL = ARENA_DISTRICT, DISTRICT_WATER_STREET_CARNIVAL = WATER_PARK,
    DISTRICT_HIPPODROME = ARENA_DISTRICT,
}

local function district_rows()
    local rows, replaces = {}, {}
    for _, name in ipairs(DISTRICTS) do table.insert(rows, { DistrictType = name }) end
    for unique, base in pairs(REPLACEMENTS) do table.insert(replaces, { CivUniqueDistrictType = unique, ReplacesDistrictType = base }) end
    return rows, replaces
end

local function add_player(W, id, civ, opts)
    local p = W.player(id, civ, civ == CIV and 'LEADER_TSOD_TALRONDE_ANDAR' or 'LEADER_TRAJAN', opts)
    local base = p.GetCities
    function p:GetCities()
        local c = base(self)
        function c:FindID(cityID) for _, city in ipairs(p.cities) do if city.id == cityID then return city end end end
        return c
    end
    return p
end

-- A city with a majority religion, districts, buildings and happiness. opts: religion, amenities, pop, happiness, buildings (list of types),
-- districts (finished), placed (not finished yet).
local function add_city(W, player, id, x, y, opts)
    opts = opts or {}
    local c = W.city(player, id, x, y)
    c.religion, c.pop, c.amenities, c.happiness = opts.religion or -1, opts.pop or 4, opts.amenities or 0, opts.happiness
    c.buildings, c.pillaged, c.pressure, c.districts = {}, {}, {}, {}
    for _, name in ipairs(opts.buildings or {}) do c.buildings[GameInfo.Buildings[name].Index] = true end
    for _, name in ipairs(opts.districts or {}) do c.districts[GameInfo.Districts[name].Index] = 'built' end
    for _, name in ipairs(opts.placed or {}) do c.districts[GameInfo.Districts[name].Index] = 'placed' end
    function c:GetDistricts()
        local city = self
        return {
            HasDistrict = function(_, index, finished)
                if finished then return city.districts[index] == 'built' end
                return city.districts[index] ~= nil
            end,
        }
    end
    function c:GetPopulation() return self.pop end
    function c:GetGrowth()
        local city = self
        local growth = { GetAmenities = function() return city.amenities end }
        if city.happiness ~= nil then growth.GetHappiness = function() return city.happiness end end
        return growth
    end
    function c:GetReligion()
        local city = self
        return {
            GetMajorityReligion = function() return city.religion end,
            AddReligiousPressure = function(_, reason, religion, amount, source)
                table.insert(city.pressure, { reason = reason, religion = religion, amount = amount, source = source })
            end,
        }
    end
    function c:GetBuildings()
        local city = self
        return {
            HasBuilding = function(_, index) return city.buildings[index] == true end,
            IsPillaged = function(_, index) return city.pillaged[index] == true end,
            RemoveBuilding = function(_, index) city.buildings[index], city.pillaged[index] = nil, nil end,
        }
    end
    function c:GetBuildQueue()
        local city = self
        return { CreateBuilding = function(_, index) city.buildings[index] = true end }
    end
    Map.GetPlot(x, y).owner = player.id
    return c
end

local function has(city, name) return city.buildings[GameInfo.Buildings[name].Index] == true end
local function plot_of(city) return Map.GetPlot(city.x, city.y) end

-- Player 0 is Talronde, player 1 and 2 are foreign majors, player 3 is a city state. The religions: FESTIVAL_FAITH holds the belief.
-- opts: speed (CostMultiplier), beliefs (the Beliefs of the festival religion; the default holds the belief).
local function world(opts)
    opts = opts or {}
    local districts, replaces = district_rows()
    local W = Stub.reset({
        turn = 50,
        gameinfo = {
            Beliefs = Stub.info_table({ { BeliefType = 'BELIEF_CHORAL_MUSIC' }, { BeliefType = BELIEF } }, 'BeliefType'),
            Projects = Stub.info_table({ { ProjectType = EC }, { ProjectType = WATER }, { ProjectType = HOLY }, { ProjectType = 'PROJECT_OTHER' } }, 'ProjectType'),
            Buildings = Stub.info_table(BUILDING_ROWS, 'BuildingType'),
            Districts = Stub.info_table(districts, 'DistrictType'),
            DistrictReplaces = Stub.info_table(replaces),
            Happinesses = Stub.info_table({ { HappinessType = 'HAPPINESS_UNHAPPY' }, { HappinessType = 'HAPPINESS_CONTENT' },
                                            { HappinessType = 'HAPPINESS_HAPPY' }, { HappinessType = 'HAPPINESS_ECSTATIC' } }, 'HappinessType'),
            GameSpeeds = { [0] = { CostMultiplier = opts.speed or 100 } },
        },
    })
    print = function(...) if os.getenv('BELIEF_TEST_LOG') then real_print(...) end end
    GameConfiguration = { GetGameSpeedType = function() return 0 end }
    local religions = {
        { Religion = FESTIVAL_FAITH, Founder = 1, Beliefs = opts.beliefs or { GameInfo.Beliefs[BELIEF].Index } },
        { Religion = OTHER_FAITH, Founder = 2, Beliefs = { GameInfo.Beliefs['BELIEF_CHORAL_MUSIC'].Index } },
    }
    W.religions = religions
    Game.GetReligion = function() return { GetReligions = function() return W.religions end } end
    PlayerManager.GetAlive = function()
        local list = {}
        for i = 0, 63 do if W.players[i] and W.players[i].alive then table.insert(list, W.players[i]) end end
        return list
    end
    Map.GetPlotDistance = function(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
    add_player(W, 0, CIV)
    add_player(W, 1, ROME)
    add_player(W, 2, ROME)
    add_player(W, 3, ROME, { major = false })
    Stub.load_script('src/Scripts/TsoDTL_Belief.lua')
    return W
end

local function complete(W, city, project, cancelled)
    W.fire(COMPLETED, city:GetOwner(), city.id, GameInfo.Projects[project or EC].Index, -1, city.x, city.y, cancelled == true)
end

local function turn_start(W, playerID) W.fire('GameEvents.PlayerTurnStarted', playerID) end

-- A host following the festival religion at 0,0 and cities at distances 0, 6 and 7 from it.
local function pulse_world(opts)
    local W = world(opts)
    local P = W.players
    local host = add_city(W, P[1], 11, 0, 0, { religion = FESTIVAL_FAITH })
    local near = add_city(W, P[0], 1, 6, 6, { religion = OTHER_FAITH })
    local minor = add_city(W, P[3], 31, 3, 2)
    local far = add_city(W, P[2], 21, 7, 0)
    return W, host, near, minor, far
end

test('pulse: completion presses every other city within 6 plots with the host religion and owner, not the host', function()
    for _, project in ipairs({ EC, WATER, HOLY }) do
        local W, host, near, minor, far = pulse_world()
        complete(W, host, project)
        for name, city in pairs({ near = near, minor = minor }) do
            check_eq(#city.pressure, 1, project .. ': ' .. name .. ' took one pulse')
            local p = city.pressure[1] or {}
            check_eq(p.religion, FESTIVAL_FAITH, project .. ': religion of the host on ' .. name)
            check_eq(p.amount, 200, project .. ': amount on ' .. name)
            check_eq(p.source, 1, project .. ': owner of the host on ' .. name)
            check_eq(p.reason, 8, project .. ': reason on ' .. name)
        end
        check_eq(#host.pressure, 0, project .. ': the festival city takes none')
        check_eq(#far.pressure, 0, project .. ': 7 plots is out of range')
    end
end)

test('pulse: a Talronde festival city does the same', function()
    local W = world()
    local host = add_city(W, W.players[0], 1, 2, 2, { religion = FESTIVAL_FAITH })
    local other = add_city(W, W.players[2], 21, 4, 4)
    complete(W, host)
    check_eq(#host.pressure, 0, 'not the host')
    check_eq(#other.pressure, 1, 'pulsed')
    check_eq((other.pressure[1] or {}).source, 0, 'source is the Talronde owner')
end)

test('pulse: none from a city that does not follow the belief, a cancelled project or another project', function()
    local W, host, near, minor = pulse_world()
    for _, religion in ipairs({ OTHER_FAITH, -1 }) do
        host.religion = religion
        complete(W, host)
    end
    host.religion = FESTIVAL_FAITH
    complete(W, host, EC, true)
    W.fire(COMPLETED, 1, 11, GameInfo.Projects['PROJECT_OTHER'].Index, -1, 0, 0, false)
    complete(W, near)
    check_eq(#host.pressure + #near.pressure + #minor.pressure, 0, 'nothing pressed')
    W.religions[1].Beliefs = {}
    complete(W, host)
    check_eq(#near.pressure, 0, 'a religion without the belief')
end)

test('cooldown: the same city waits 20 turns, another city does not wait', function()
    local W, host, near = pulse_world()
    local second = add_city(W, W.players[1], 12, 1, 1, { religion = FESTIVAL_FAITH })
    complete(W, host)                      -- turn 50
    check_eq(#near.pressure, 1, 'first pulse')
    W.turn = 69
    complete(W, host)
    check_eq(#near.pressure, 1, 'turn 69: still cooling down')
    complete(W, second)
    check_eq(#near.pressure, 2, 'second city pulses on its own clock')
    check_eq(#host.pressure, 1, 'and presses the first one')
    W.turn = 70
    complete(W, host)
    check_eq(#near.pressure, 3, 'turn 70: 20 turns later the host pulses again')
end)

test('cooldown: scaled by game speed (13 / 30 / 60 turns)', function()
    for speed, turns in pairs({ [67] = 13, [150] = 30, [300] = 60 }) do
        local W, host, near = pulse_world({ speed = speed })
        complete(W, host)
        W.turn = 50 + turns - 1
        complete(W, host)
        check_eq(#near.pressure, 1, speed .. ': one turn early')
        W.turn = 50 + turns
        complete(W, host)
        check_eq(#near.pressure, 2, speed .. ': on time')
    end
end)

test('markers: ecstatic follower city of another player writes the marker and BY = owner + 1', function()
    local W = world()
    local ecstatic = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, happiness = 3 })
    local happy = add_city(W, W.players[1], 12, 3, 0, { religion = FESTIVAL_FAITH, happiness = 2 })
    local bySurplus = add_city(W, W.players[2], 21, 6, 0, { religion = FESTIVAL_FAITH, pop = 4, amenities = 7 })
    local short = add_city(W, W.players[2], 22, 8, 0, { religion = FESTIVAL_FAITH, pop = 4, amenities = 6 })
    turn_start(W, 1)
    turn_start(W, 2)
    check_eq(plot_of(ecstatic).props[ECSTATIC], 1, 'happiness index of Ecstatic')
    check_eq(plot_of(ecstatic).props[BY], 2, 'owner 1')
    check_eq(plot_of(happy).props[ECSTATIC], 0, 'one level below')
    check_eq(plot_of(happy).props[BY], 2, 'BY is written with a 0 marker too')
    check_eq(plot_of(bySurplus).props[ECSTATIC], 1, 'without GetHappiness: 7 Amenities for 4 population is a surplus of 5')
    check_eq(plot_of(bySurplus).props[BY], 3, 'owner 2')
    check_eq(plot_of(short).props[ECSTATIC], 0, 'a surplus of 4')
end)

test('markers: a city that stops following is cleared to 0 and 0, other cities and Talronde cities are left alone', function()
    local W = world()
    local foreign = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, happiness = 3 })
    local stranger = add_city(W, W.players[2], 21, 4, 0, { religion = OTHER_FAITH, happiness = 3 })
    local talronde = add_city(W, W.players[0], 1, 8, 0, { religion = FESTIVAL_FAITH, happiness = 3 })
    W.fire('Events.LoadScreenClose')
    check_eq(plot_of(foreign).props[ECSTATIC], 1, 'marked')
    check_eq(plot_of(stranger).props[BY], nil, 'a city of another religion is never written')
    check_eq(plot_of(talronde).props[ECSTATIC], nil, 'Talronde cities are written by Eggs')
    check_eq(plot_of(talronde).props[BY], nil, 'and their BY too')
    foreign.religion = OTHER_FAITH
    W.fire('Events.CityReligionFollowersChanged', 1, 11)
    check_eq(plot_of(foreign).props[ECSTATIC], 0, 'cleared')
    check_eq(plot_of(foreign).props[BY], 0, 'BY cleared with it')
end)

test('markers: a marker left by the former owner is replaced or cleared for the new owner', function()
    local W = world()
    local taken = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, happiness = 3 })
    local lost = add_city(W, W.players[2], 21, 4, 0, { religion = OTHER_FAITH })
    plot_of(taken).props = { [ECSTATIC] = 1, [BY] = 1 }  -- written by #71 for player 0 before the conquest
    plot_of(lost).props = { [ECSTATIC] = 1, [BY] = 2 }
    turn_start(W, 1)
    turn_start(W, 2)
    check_eq(plot_of(taken).props[BY], 2, 'the new owner')
    check_eq(plot_of(lost).props[ECSTATIC], 0, 'cleared')
    check_eq(plot_of(lost).props[BY], 0, 'cleared')
end)

test('gate: a follower city needs a finished festival district, a Holy Site without a building and every replacement count', function()
    local venues = { ARENA_DISTRICT, WATER_PARK, HOLY_SITE, 'DISTRICT_LAVRA', 'DISTRICT_STREET_CARNIVAL', 'DISTRICT_WATER_STREET_CARNIVAL',
        'DISTRICT_HIPPODROME' }
    for i, district in ipairs(venues) do
        local W = world()
        local city = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, districts = { CENTER, district } })
        local talronde = add_city(W, W.players[0], 1, 4, 0, { religion = FESTIVAL_FAITH, districts = { district } })
        local other = add_city(W, W.players[2], 21, 8, 0, { religion = OTHER_FAITH, districts = { district } })
        W.fire('Events.LoadScreenClose')
        check(has(city, GATE), district .. ': a foreign follower city')
        check(has(talronde, GATE), district .. ': a Talronde follower city')
        check(not has(other, GATE), district .. ': another religion')
    end
    local W = world()
    local bare = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, districts = { CENTER, 'DISTRICT_COMMERCIAL_HUB' } })
    local placed = add_city(W, W.players[1], 12, 3, 0, { religion = FESTIVAL_FAITH, placed = { HOLY_SITE, ARENA_DISTRICT } })
    local none = add_city(W, W.players[1], 13, 6, 0, { districts = { HOLY_SITE } })
    W.fire('Events.LoadScreenClose')
    check(not has(bare, GATE), 'no festival district')
    check(not has(placed, GATE), 'the district is not finished')
    check(not has(none, GATE), 'no religion')
end)

test('gate: removed when the city stops following, other buildings stay', function()
    local W = world()
    local city = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, districts = { ARENA_DISTRICT }, buildings = { 'BUILDING_ARENA' } })
    turn_start(W, 1)
    check(has(city, GATE), 'granted')
    city.religion = OTHER_FAITH
    W.fire('Events.CityReligionChanged', 1, 11)
    check(not has(city, GATE), 'removed')
    check(has(city, 'BUILDING_ARENA'), 'the Arena stays')
    city.religion = FESTIVAL_FAITH
    W.fire('Events.CityReligionFollowersChanged', 1, 11)
    check(has(city, GATE), 'granted again')
end)

test('gate: a finished district opens it at once, a pillaged gate is made anew', function()
    local W = world()
    local city = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH })
    turn_start(W, 1)
    check(not has(city, GATE), 'no district yet')
    local holy = GameInfo.Districts[HOLY_SITE].Index
    city.districts[holy] = 'built'
    W.fire('GameEvents.OnDistrictConstructed', 1, holy, 1, 0)
    check(has(city, GATE), 'opened on construction')
    city.pillaged[GameInfo.Buildings[GATE].Index] = true
    turn_start(W, 1)
    check(has(city, GATE) and not city.pillaged[GameInfo.Buildings[GATE].Index], 'repaired by replacing it')
end)

test('gate: gone on completion, back at turn 20 (13 / 30 / 60 at other speeds), also when the engine did not consume it', function()
    for speed, turns in pairs({ [100] = 20, [67] = 13, [150] = 30, [300] = 60 }) do
        for _, consumed in ipairs({ true, false }) do
            local W = world({ speed = speed })
            local city = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, districts = { ARENA_DISTRICT } })
            local what = speed .. (consumed and ', consumed' or ', kept')
            turn_start(W, 1)
            check(has(city, GATE), what .. ': ready before the festival')
            if consumed then city.buildings[GameInfo.Buildings[GATE].Index] = nil end  -- Project_BuildingCosts
            complete(W, city)
            check(not has(city, GATE), what .. ': gone at once')
            W.turn = 50 + turns - 1
            turn_start(W, 1)
            W.fire('Events.LoadScreenClose')
            check(not has(city, GATE), what .. ': one turn early')
            W.turn = 50 + turns
            turn_start(W, 1)
            check(has(city, GATE), what .. ': back when the cooldown ends')
        end
    end
end)

test('gate: changing the religion back and forth does not end the cooldown early', function()
    local W = world()
    local city = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, districts = { HOLY_SITE } })
    turn_start(W, 1)
    complete(W, city, HOLY)
    W.turn = 55
    city.religion = OTHER_FAITH
    W.fire('Events.CityReligionChanged', 1, 11)
    city.religion = FESTIVAL_FAITH
    W.fire('Events.CityReligionChanged', 1, 11)
    W.fire('GameEvents.OnDistrictConstructed', 1, GameInfo.Districts[HOLY_SITE].Index, 0, 0)
    check(not has(city, GATE), 'still cooling down')
    W.turn = 70
    turn_start(W, 1)
    check(has(city, GATE), 'ready')
end)

test('nobody holds the belief: no building, no property is written', function()
    local W = world({ beliefs = {} })
    local city = add_city(W, W.players[1], 11, 0, 0, { religion = FESTIVAL_FAITH, happiness = 3, districts = { HOLY_SITE } })
    W.fire('Events.LoadScreenClose')
    turn_start(W, 1)
    check(next(city.buildings) == nil, 'no building')
    check(next(plot_of(city).props) == nil, 'no property')
end)

-- ---------------------------------------------------------------- Data

local function sql() return Stub.rows('src/Core/TsoDTL_Belief.sql') end

test('data: a follower belief with four city-following attach modifiers, three projects that consume one gate', function()
    local rows = sql()
    check(Stub.find_row(rows.Beliefs, { BeliefType = BELIEF, BeliefClassType = 'BELIEF_CLASS_FOLLOWER' }), 'follower class (D9)')
    check_eq(#rows.BeliefModifiers, 4, 'one pressure and three unlock attaches')
    for _, row in ipairs(rows.BeliefModifiers) do
        local modifier = Stub.find_row(rows.Modifiers, { ModifierId = row.ModifierID })
        check(modifier ~= nil and modifier.ModifierType == 'MODIFIER_ALL_CITIES_ATTACH_MODIFIER'
              and modifier.SubjectRequirementSetId == 'CITY_FOLLOWS_RELIGION_REQUIREMENTS', 'attach to following cities: ' .. row.ModifierID)
    end
    check(Stub.find_row(rows.Modifiers, { ModifierId = 'TSOD_TALRONDE_FESTIVAL_PRESSURE', ModifierType = 'MODIFIER_SINGLE_CITY_RELIGION_PRESSURE',
        SubjectRequirementSetId = 'REQSET_TSOD_TALRONDE_CITY_ECSTATIC' }), 'pressure only while Ecstatic, with the marker of #71')
    local districts = { [EC] = ARENA_DISTRICT, [WATER] = WATER_PARK, [HOLY] = HOLY_SITE }
    check_eq(#rows.Projects, 3, 'three projects')
    check_eq(#rows.Project_BuildingCosts, 3, 'three building costs')
    for project, district in pairs(districts) do
        local row = Stub.find_row(rows.Projects, { ProjectType = project, PrereqDistrict = district, UnlocksFromEffect = 1,
            Name = 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_NAME', ShortName = 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',
            Description = 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION' })
        check(row ~= nil and row.RequiredBuilding == nil, project .. ': one name and description, no RequiredBuilding')
        check(Stub.find_row(rows.Projects_XP2, { ProjectType = project, UnlocksFromEffect = 1 }), project .. ': the row Project_BuildingCosts references')
        check(Stub.find_row(rows.Project_BuildingCosts, { ProjectType = project, ConsumedBuildingType = GATE }), project .. ' consumes the gate')
        check(Stub.find_row(rows.ModifierArguments, { Name = 'ProjectType', Value = project }), project .. ' is unlocked by the belief')
    end
    check_eq(#rows.Buildings, 1, 'one gate')
    check(Stub.find_row(rows.Buildings, { BuildingType = GATE, InternalOnly = 1, MustPurchase = 1, Maintenance = 0, PrereqDistrict = CENTER }), GATE)
end)

test('data: parameters equal docs/balance-analysis.md, the Ecstatic rule equals Eggs, the text states the same numbers', function()
    local balance = read('docs/balance-analysis.md')
    local script, eggs = read('src/Scripts/TsoDTL_Belief.lua'), read('src/Scripts/TsoDTL_Eggs.lua')
    local function number(text, name) return tonumber(text:match('local ' .. name .. ' = (%d+)')) end
    local function documented(name) return tonumber(balance:match('\n| ' .. name .. ' | (%d+) |')) end
    for _, name in ipairs({ 'FESTIVAL_PULSE', 'FESTIVAL_RANGE', 'FESTIVAL_COOLDOWN' }) do
        check_eq(number(script, name), documented(name), name)
    end
    local amount = Stub.find_row(sql().ModifierArguments, { ModifierId = 'TSOD_TALRONDE_FESTIVAL_PRESSURE', Name = 'Amount' })
    check_eq(tonumber(amount and amount.Value), documented('ECSTATIC_PRESSURE_PCT'), 'ECSTATIC_PRESSURE_PCT')
    for _, name in ipairs({ 'ECSTATIC_MIN_SCORE', 'POP_PER_AMENITY' }) do
        check_eq(number(script, name), number(eggs, name), name .. ' equals Eggs')
    end
    local text = read('src/Texts/TsoDTL_Text_Belief.sql')
    check(text:find('200点宗教压力', 1, true) and text:find('200 religious pressure', 1, true), 'pulse in both languages')
    check(text:find('每20回合', 1, true) and text:find('every 20 turns', 1, true), 'cooldown in both languages')
    check(text:find('6单元格', 1, true) and text:find('within 6 tiles', 1, true), 'range in both languages')
    check(text:find('+100%', 1, true), 'pressure percentage')
    local function value(language, tag)
        return text:match("%('" .. language .. "',%s*'" .. tag .. "',%s*'([^\n]*)'%)[,;]")
    end
    local function description(language, tag)
        return text:match("%('" .. language .. "',%s*'" .. tag .. "',%s*\n%s*'([^\n]*)'%)[,;]")
    end
    local project = 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION'
    local belief = 'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION'
    local gate = 'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_READY_NAME'
    check_eq(value('zh_Hans_CN', gate), '神圣祭典：可开展', 'gate name')
    check_eq(value('en_US', gate), 'Sacred Festival: Ready', 'gate name')
    local zh, en = description('zh_Hans_CN', project) or '', description('en_US', project) or ''
    check(zh:find('冷却期内不能开展', 1, true) and en:find('cannot be run during the cooldown', 1, true), 'no run during the cooldown')
    check(zh:find('娱乐中心', 1, true) and zh:find('水上乐园', 1, true) and zh:find('圣地', 1, true), 'the three districts')
    check(en:find('Entertainment Complex, Water Park or Holy Site', 1, true), 'the three districts')
    check((description('zh_Hans_CN', belief) or ''):find('其他城市', 1, true), 'other cities only')
    check((description('en_US', belief) or ''):find('every other city', 1, true), 'other cities only')
    check(zh:find('其他城市', 1, true) and en:find('every other city', 1, true), 'other cities only')
    check(not text:find('建有建筑', 1, true) and not text:find('with a building', 1, true), 'no building requirement')
end)
