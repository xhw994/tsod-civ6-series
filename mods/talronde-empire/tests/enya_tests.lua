-- Tests for the Enya leader package (#77): src/Scripts/TsoDTL_Enya.lua against the stub engine, the rows of Core/TsoDTL_Enya.sql, Core/TsoDTL_LeaderAgendas.sql
-- and Compat/TsoDTL_Compat_Leaders.sql, and Texts/TsoDTL_Text_*Enya.sql read as text.
-- The stubs below extend tests/stub_engine.lua locally: cities with population and Amenities, a terrain on every plot, a capital that can move.
-- They prove the script logic and the consistency of the data. Whether an engine modifier reads the properties, whether tourism rises, whether an
-- ability changes combat strength and whether healing applies needs Lua.log and the UI state of a real game (tests/enya_harness/RUN.txt).

local Stub = require('stub_engine')

local real_print = print

local CIV = 'CIVILIZATION_TSOD_TALRONDE'
local ANDAR, ENYA = 'LEADER_TSOD_TALRONDE_ANDAR', 'LEADER_TSOD_TALRONDE_ENYA'
local K = {
    COLD = 'TSOD_TALRONDE_ENYA_COLD', PCT = 'TSOD_TALRONDE_ENYA_BRANCH_PCT', ANCHOR = 'TSOD_TALRONDE_ENYA_ANCHOR',
    NATIONS = 'TSOD_TALRONDE_BRANCH_NATIONS',
}
local ORDERS = { { 'GameEvents.CityConquered', 'Events.CityTransfered' }, { 'Events.CityTransfered', 'GameEvents.CityConquered' } }
local TERRAIN_ROWS = {
    { TerrainType = 'TERRAIN_GRASS' }, { TerrainType = 'TERRAIN_SNOW' }, { TerrainType = 'TERRAIN_SNOW_HILLS' },
    { TerrainType = 'TERRAIN_TUNDRA' }, { TerrainType = 'TERRAIN_TUNDRA_HILLS' }, { TerrainType = 'TERRAIN_SNOW_MOUNTAIN' },
}

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

-- A fresh world: Enya is player 0 (capital 5,5 and the cities passed in later), Andar player 1, three more foreign majors; the script loaded.
local function world()
    local W = Stub.reset({ turn = 10 })
    print = function(...) if os.getenv('ENYA_TEST_LOG') then real_print(...) end end
    GameInfo.Terrains = Stub.info_table(TERRAIN_ROWS, 'TerrainType')
    local plotOf = Map.GetPlot
    Map.GetPlot = function(x, y)
        local plot = plotOf(x, y)
        if plot ~= nil and plot.GetTerrainType == nil then
            plot.terrain = 0
            function plot:GetTerrainType() return self.terrain end
        end
        return plot
    end
    W.Enya = Stub.load_script('src/Scripts/TsoDTL_Enya.lua')
    return W
end

local function add_player(W, id, leader, opts)
    local p = W.player(id, CIV, leader, opts)
    local base = p.GetCities
    function p:GetCities()
        local c = base(self)
        function c:FindID(cityID) for _, city in ipairs(p.cities) do if city.id == cityID then return city end end end
        return c
    end
    return p
end

-- A city with population and Amenities on a plot with the given terrain index (default grassland).
local function add_city(W, player, id, x, y, opts)
    opts = opts or {}
    local c = W.city(player, id, x, y)
    c.pop, c.amenities = opts.pop or 1, opts.amenities or 0
    function c:GetPopulation() return self.pop end
    function c:GetGrowth()
        local city = self
        return { GetAmenities = function() return city.amenities end }
    end
    Map.GetPlot(x, y).terrain = opts.terrain or 0
    Map.GetPlot(x, y).owner = player.id
    return c
end

local function plot_of(city) return Map.GetPlot(city.x, city.y) end

local function leave(city)
    local old = city.owner
    for i, other in ipairs(old.cities) do if other == city then table.remove(old.cities, i) break end end
    if old.capital == city then old.capital = old.cities[1] end
end

-- Moves a city to another player as a conquest or a gift does; the plot keeps its properties.
local function transfer(city, newOwner)
    leave(city)
    city.owner = newOwner
    table.insert(newOwner.cities, city)
    newOwner.capital = newOwner.capital or city
    plot_of(city).owner = newOwner.id
end

local function raze(city)
    leave(city)
    plot_of(city).owner = -1
end

-- Every plot and player property of the world, as one string.
local function state_of(W)
    local lines = {}
    local function add(label, object)
        for key, value in pairs(object.props) do table.insert(lines, label .. ' ' .. key .. '=' .. tostring(value)) end
    end
    local width, height = Map.GetGridSize()
    for index = 0, width * height - 1 do add('plot ' .. index, Map.GetPlotByIndex(index)) end
    for id, player in pairs(W.players) do add('player ' .. id, player) end
    table.sort(lines)
    return table.concat(lines, '\n')
end

-- File text with the comments cut off (SQL and Lua line comments) and runs of blanks squeezed to one space.
local function code(relpath)
    local lines = {}
    for line in (read(relpath) .. '\n'):gmatch('(.-)\n') do
        if not line:match('^%s*%-%-') then table.insert(lines, (line:gsub('%s+%-%-.*$', ''))) end
    end
    return (table.concat(lines, ' '):gsub('%s+', ' '))
end

-- Value of the digits a plot holds, read back from the properties the SQL ledger reads.
local function ledger(plot, prefix, count)
    local value = 0
    for index = 0, count - 1 do
        local digit = plot:GetProperty(prefix .. index)
        assert(digit == nil or digit == 0 or digit == 1, prefix .. index .. ' holds ' .. tostring(digit))
        if digit == 1 then value = value + 2 ^ index end
    end
    return value
end

local function sanct(plot) return ledger(plot, 'TSOD_TALRONDE_ENYA_SANCT_', 7) end
local function branch(plot) return ledger(plot, 'TSOD_TALRONDE_ENYA_BRANCH_', 5) end

-- The world of most tests: Enya with a capital and two cities, four foreign majors (Andar and three others).
local function standard()
    local W = world()
    local enya = add_player(W, 0, ENYA, { human = true })
    local capital = add_city(W, enya, 1, 5, 5, { pop = 8, amenities = 11 })     -- surplus 11 - 4 = 7, overflow 2
    local second = add_city(W, enya, 2, 8, 8, { pop = 4, amenities = 3 })       -- surplus 1, no overflow
    local third = add_city(W, enya, 3, 2, 2, { pop = 10, amenities = 16, terrain = 1 })   -- surplus 11, overflow 6, on snow
    add_player(W, 1, ANDAR)
    for id = 2, 4 do add_player(W, id, 'LEADER_FOREIGN_' .. id) end
    return W, enya, capital, second, third
end

-- ---------------------------------------------------------------- Rules

test('rules: overflow points are the Amenity surplus beyond the Ecstatic threshold, never negative', function()
    local W = world()
    check_eq(W.Enya.OverflowPoints(11, 8), 2, 'surplus 7, threshold 5')
    check_eq(W.Enya.OverflowPoints(9, 8), 0, 'surplus 5 is exactly Ecstatic and overflows nothing')
    check_eq(W.Enya.OverflowPoints(0, 10), 0, 'a shortfall is no overflow')
    check_eq(W.Enya.OverflowPoints(6, 3), 0, 'odd population rounds the need up: need 2, surplus 4')
    check_eq(W.Enya.OverflowPoints(8, 3), 1, 'odd population: need 2, surplus 6')
end)

test('rules: the conversion is 3 culture and 3 tourism per overflow point', function()
    local W = world()
    check_eq(W.Enya.SanctuaryValue(0), 0, 'no overflow')
    check_eq(W.Enya.SanctuaryValue(1), 3, 'one point')
    check_eq(W.Enya.SanctuaryValue(7), 21, 'seven points')
end)

test('rules: the branch percent is the full percent times the branch coverage, rounded half up', function()
    local W = world()
    check_eq(W.Enya.BranchPercent(0, 5), 0, 'no branch')
    check_eq(W.Enya.BranchPercent(5, 5), 25, 'every foreign nation hosts a branch')
    check_eq(W.Enya.BranchPercent(3, 5), 15, 'three of five')
    check_eq(W.Enya.BranchPercent(1, 5), 5, 'one of five')
    check_eq(W.Enya.BranchPercent(2, 7), 7, 'two of seven: 7.14 rounds to 7')
    check_eq(W.Enya.BranchPercent(1, 8), 3, 'one of eight: 3.125 rounds to 3')
    check_eq(W.Enya.BranchPercent(6, 5), 25, 'more branch nations than foreign majors is capped at full coverage')
    check_eq(W.Enya.BranchPercent(2, 0), 0, 'no foreign major, nothing to cover')
end)

test('rules: digits are the binary value, lowest first, and a value beyond the digits is clamped', function()
    local W = world()
    local digits = W.Enya.Digits(21, 7)
    check_eq(table.concat(digits, ','), '1,0,1,0,1,0,0', '21 = 1 + 4 + 16')
    local zero = W.Enya.Digits(0, 5)
    check_eq(table.concat(zero, ','), '0,0,0,0,0', 'zero')
    local top, clamped = W.Enya.Digits(127, 7)
    check_eq(table.concat(top, ','), '1,1,1,1,1,1,1', '127 fills seven digits')
    check(not clamped, '127 is not clamped')
    local over, overClamped = W.Enya.Digits(500, 7)
    check_eq(table.concat(over, ','), '1,1,1,1,1,1,1', 'a larger value is clamped to 127')
    check(overClamped, 'the clamp is reported')
end)

-- ---------------------------------------------------------------- Ledgers

test('sync: every city writes its overflow digits, the capital writes the branch digits, nothing else is touched', function()
    local W, enya, capital, second, third = standard()
    enya.props[K.NATIONS] = 3                                  -- three of the four foreign majors host a branch
    local total, percent = W.Enya.Sync(0)
    check_eq(sanct(plot_of(capital)), 6, 'capital: 2 points = 6')
    check_eq(sanct(plot_of(second)), 0, 'second city: no overflow')
    check_eq(sanct(plot_of(third)), 18, 'third city: 6 points = 18')
    check_eq(total, 24, 'total value')
    check_eq(percent, 19, 'three of four foreign majors: 25 x 0.75 = 18.75 rounds to 19')
    check_eq(branch(plot_of(capital)), 19, 'the capital City Center holds the percent')
    check_eq(branch(plot_of(second)), 0, 'no other plot holds branch digits')
    check_eq(branch(plot_of(third)), 0, 'no other plot holds branch digits')
    check_eq(enya.props[K.PCT], 19, 'the percent is mirrored on the player')
    check_eq(enya.props[K.ANCHOR], plot_of(capital).index + 1, 'the anchor is the capital plot')
end)

test('sync: the cold flag is set for snow and tundra City Centers only', function()
    local W, enya, capital, second, third = standard()
    local hills = add_city(W, enya, 4, 9, 2, { terrain = 4 })            -- tundra hills
    local mountain = add_city(W, enya, 5, 10, 10, { terrain = 5 })       -- snow mountain is not a cold city terrain
    W.Enya.Sync(0)
    check_eq(plot_of(capital):GetProperty(K.COLD), 0, 'grassland')
    check_eq(plot_of(second):GetProperty(K.COLD), 0, 'grassland')
    check_eq(plot_of(third):GetProperty(K.COLD), 1, 'snow')
    check_eq(plot_of(hills):GetProperty(K.COLD), 1, 'tundra hills')
    check_eq(plot_of(mountain):GetProperty(K.COLD), 0, 'snow mountain')
end)

test('sync: a second pass changes nothing, and falling Amenities switch digits off again', function()
    local W, enya, capital, _, third = standard()
    enya.props[K.NATIONS] = 2
    W.Enya.Sync(0)
    local before = { sanct(plot_of(capital)), sanct(plot_of(third)), branch(plot_of(capital)) }
    W.Enya.Sync(0)
    check_eq(sanct(plot_of(capital)), before[1], 'capital unchanged')
    check_eq(sanct(plot_of(third)), before[2], 'third unchanged')
    check_eq(branch(plot_of(capital)), before[3], 'branch unchanged')
    capital.amenities, third.amenities = 4, 5                  -- both below the threshold now
    enya.props[K.NATIONS] = 0
    W.Enya.Sync(0)
    check_eq(sanct(plot_of(capital)), 0, 'capital digits off')
    check_eq(sanct(plot_of(third)), 0, 'third digits off')
    check_eq(branch(plot_of(capital)), 0, 'branch digits off')
    check_eq(enya.props[K.PCT], 0, 'percent back to 0')
end)

test('sync: the branch digits follow the capital, the old plot is zeroed first so that nothing counts twice', function()
    local W, enya, capital, second = standard()
    enya.props[K.NATIONS] = 4
    W.Enya.Sync(0)
    check_eq(branch(plot_of(capital)), 25, 'full coverage on the first capital')
    enya.capital = second                                       -- the capital moves
    W.Enya.Sync(0)
    check_eq(branch(plot_of(capital)), 0, 'the old capital plot is clear')
    check_eq(branch(plot_of(second)), 25, 'the new capital plot holds the percent')
    check_eq(enya.props[K.ANCHOR], plot_of(second).index + 1, 'the anchor moved')
    local total = 0
    for _, city in ipairs(enya.cities) do total = total + branch(plot_of(city)) end
    check_eq(total, 25, 'exactly one plot holds branch digits')
end)

test('sync: a player without cities writes no digits and keeps a zero percent', function()
    local W = world()
    local enya = add_player(W, 0, ENYA, { human = true })
    add_player(W, 1, ANDAR)
    enya.props[K.NATIONS] = 1
    W.Enya.Sync(0)
    check_eq(enya.props[K.PCT], 0, 'no anchor, no percent')
end)

test('sync: the foreign major count leaves out Enya, dead players and minor players', function()
    local W, enya, capital = standard()
    W.players[2].alive = false                                 -- one foreign major is dead
    add_player(W, 5, 'LEADER_CITY_STATE', { major = false })
    enya.props[K.NATIONS] = 1
    W.Enya.Sync(0)                                              -- three foreign majors are alive: Andar, player 3 and player 4
    check_eq(branch(plot_of(capital)), 8, 'one of three: 8.33 rounds to 8')
end)

test('sync: only an Enya player is touched, another leader of the same civilization writes nothing', function()
    local W = world()
    local andar = add_player(W, 0, ANDAR, { human = true })
    local city = add_city(W, andar, 1, 5, 5, { pop = 8, amenities = 20, terrain = 1 })
    andar.props[K.NATIONS] = 3
    check(W.Enya.Sync(0) == nil, 'Sync returns nothing for Andar')
    check_eq(plot_of(city):GetProperty('TSOD_TALRONDE_ENYA_SANCT_0'), nil, 'no overflow digit written')
    check_eq(plot_of(city):GetProperty(K.COLD), nil, 'no cold flag written')
    check_eq(andar.props[K.PCT], nil, 'no percent written')
end)

test('sync: a ledger value above the digits is clamped and the plot still holds a valid value', function()
    local W = world()
    local enya = add_player(W, 0, ENYA, { human = true })
    local city = add_city(W, enya, 1, 5, 5, { pop = 2, amenities = 60 })      -- 54 overflow points = 162, over 127
    W.Enya.Sync(0)
    check_eq(sanct(plot_of(city)), 127, 'clamped to the largest value')
end)

-- ---------------------------------------------------------------- Events

test('events: the turn start, a founded city, a conquest and the load screen keep the ledgers current', function()
    local W, enya, capital, _, third = standard()
    enya.props[K.NATIONS] = 4
    check(W.fire('GameEvents.PlayerTurnStarted', 0) >= 1, 'the turn handler is registered')
    check_eq(sanct(plot_of(capital)), 6, 'turn start writes the capital')
    check_eq(branch(plot_of(capital)), 25, 'turn start writes the branch percent')
    check(W.fire('GameEvents.PlayerTurnStarted', 1) >= 1, 'a turn start of another player runs the same handler')
    check_eq(enya.props[K.PCT], 25, 'and leaves Enya untouched')

    local fresh = add_city(W, enya, 6, 7, 3, { pop = 6, amenities = 10 })       -- surplus 7, overflow 2
    check(W.fire('GameEvents.CityBuilt', 0, 6, 7, 3) >= 1, 'the city handler is registered')
    check_eq(sanct(plot_of(fresh)), 6, 'a founded city is written at once')

    transfer(third, W.players[3])                                                -- Enya loses city 3 to player 3
    check(W.fire('GameEvents.CityConquered', 3, 0, 3, 2, 2) >= 1, 'the conquest handler is registered')
    check_eq(sanct(plot_of(third)), 0, 'a lost city keeps no digits')
    check_eq(plot_of(third):GetProperty(K.COLD), 0, 'and no cold flag')

    local taken = add_city(W, W.players[3], 7, 4, 4, { pop = 8, amenities = 11 })
    transfer(taken, enya)
    W.fire('GameEvents.CityConquered', 0, 3, 7, 4, 4)
    check_eq(sanct(plot_of(taken)), 6, 'a conquered city is written for its new owner')

    for _, city in ipairs(enya.cities) do plot_of(city).props = {} end         -- a loaded game: properties of the plots are gone
    check(W.fire('Events.LoadScreenClose') >= 1, 'the load screen handler is registered')
    check_eq(sanct(plot_of(capital)), 6, 'the load screen rewrites the ledger')
end)

test('capture: CityTransfered clears a lost city and writes a gained one, and a second event changes nothing', function()
    for _, order in ipairs(ORDERS) do
        local W, enya, _, _, third = standard()
        enya.props[K.NATIONS] = 4
        W.Enya.Sync(0)
        check_eq(sanct(plot_of(third)), 18, 'before: written')
        local taken = add_city(W, W.players[3], 7, 4, 4, { pop = 8, amenities = 11, terrain = 1 })
        transfer(third, W.players[3])
        transfer(taken, enya)
        check(W.fire(order[1], 0, 7) >= 1, order[1] .. ' is registered')
        check_eq(sanct(plot_of(third)), 0, order[1] .. ': the lost city keeps no digits')
        check_eq(plot_of(third):GetProperty(K.COLD), 0, order[1] .. ': and no cold flag')
        check_eq(sanct(plot_of(taken)), 6, order[1] .. ': the gained city is written')
        check_eq(plot_of(taken):GetProperty(K.COLD), 1, order[1] .. ': with its cold flag')
        local before = state_of(W)
        check(W.fire(order[2], 0, 7) >= 1, order[2] .. ' is registered')
        check_eq(state_of(W), before, order[2] .. ' after ' .. order[1] .. ' changes nothing')
    end
end)

test('capture: a lost capital hands on the branch digits, a razed city and an eliminated Enya keep no city digits', function()
    local W, enya, capital, second, third = standard()
    enya.props[K.NATIONS] = 4
    W.Enya.Sync(0)
    transfer(capital, W.players[3])
    W.fire('Events.CityTransfered', 3, 1)
    check_eq(sanct(plot_of(capital)), 0, 'lost capital: no city digits')
    check_eq(branch(plot_of(capital)), 0, 'lost capital: no branch digits')
    check_eq(branch(plot_of(second)), 25, 'the next capital holds them')
    raze(third)
    W.fire('Events.CityTransfered', 3, 3)
    check_eq(sanct(plot_of(third)), 0, 'razed: no digits')
    check_eq(plot_of(third):GetProperty(K.COLD), 0, 'razed: no cold flag')
    second.amenities = 11
    W.Enya.Sync(0)
    check_eq(sanct(plot_of(second)), 12, 'the last city is written')
    transfer(second, W.players[3])
    enya.alive = false
    W.fire('Events.CityTransfered', 3, 2)
    check_eq(sanct(plot_of(second)), 0, 'eliminated Enya: the last city is cleared')
end)

test('capture: each handler logs the event that brought it', function()
    local W = standard()
    local lines = {}
    print = function(line) table.insert(lines, line) end
    W.fire('GameEvents.CityConquered')
    W.fire('Events.CityTransfered')
    local text = table.concat(lines, '\n')
    check(text:find('[TsoDTL] Enya: city change via CityConquered:', 1, true) ~= nil, text)
    check(text:find('[TsoDTL] Enya: city change via CityTransfered:', 1, true) ~= nil, text)
end)

-- ---------------------------------------------------------------- Ceremony

-- A lean world for Scripts/TsoDTL_Rite.lua: only what the load and CanStart need.
local function rite_world(leader)
    local W = Stub.reset({ turn = 10 })
    print = function(...) if os.getenv('ENYA_TEST_LOG') then real_print(...) end end
    GameInfo.Eras = Stub.info_table({ { EraType = 'ERA_ANCIENT' } }, 'EraType')
    GameInfo.Units = Stub.info_table({ { UnitType = 'UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN' } }, 'UnitType')
    GameInfo.Policies = Stub.info_table({ { PolicyType = 'POLICY_DISCIPLINE' } }, 'PolicyType')
    GameInfo.Projects = Stub.info_table({ { ProjectType = 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE' } }, 'ProjectType')
    GameInfo.Buildings = Stub.info_table({ { BuildingType = 'BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START' } }, 'BuildingType')
    GameInfo.Technologies = Stub.info_table({ { TechnologyType = 'TECH_INDUSTRIALIZATION' } }, 'TechnologyType')
    GameInfo.RequirementArguments = Stub.info_table({})
    GameInfo.Leaders = Stub.info_table({ { LeaderType = ENYA, Name = 'LOC_LEADER_TSOD_TALRONDE_ENYA_NAME' } }, 'LeaderType')
    NotificationTypes = { USER_DEFINED_8 = 108, USER_DEFINED_9 = 109 }
    PlayerManager.GetAliveBarbarianIDs = function() return {} end
    PlayerManager.GetFreeCitiesPlayerID = function() return -1 end
    local p = W.player(0, CIV, leader, { human = true })
    function p:GetCities() local c = { Members = function() return ipairs(p.cities) end, GetCount = function() return #p.cities end }; c.GetCapitalCity = function() return p.capital end; return c end
    W.city(p, 1, 5, 5)
    W.Rite = Stub.load_script('src/Scripts/TsoDTL_Rite.lua')
    return W, p
end

test('ceremony: Enya cannot start it, whatever the stock, and nothing is spent', function()
    local W, enya = rite_world(ENYA)
    enya.props['TSOD_TALRONDE_EGGS'] = 9
    local ok, reason = W.Rite.CanStart(0)
    check(not ok, 'CanStart refuses Enya')
    check(reason ~= nil and reason:find('Enya', 1, true) ~= nil, 'the reason names Enya: ' .. tostring(reason))
    check(not W.Rite.Start(0), 'Start refuses Enya')
    check_eq(enya.props['TSOD_TALRONDE_RITE_STATE'] or 0, 0, 'the ceremony state stays 0')
    check_eq(enya.props['TSOD_TALRONDE_EGGS'], 9, 'the stock is kept')
end)

test('ceremony: the same lean world lets another leader of the civilization pass the Enya guard', function()
    local W = rite_world(ANDAR)
    local _, reason = W.Rite.CanStart(0)
    check(reason == nil or reason:find('Enya', 1, true) == nil, 'the refusal, if any, is not about Enya: ' .. tostring(reason))
end)

local function has_row(list, want, what) check(Stub.find_row(list, want) ~= nil, what) end

test('ceremony data: the unlock set keeps Enya out and nothing in the Enya files unlocks the project', function()
    local rite = Stub.rows('src/Core/TsoDTL_Rite.sql')
    has_row(rite.Requirements, { RequirementId = 'REQ_TSOD_TALRONDE_NOT_ENYA', RequirementType = 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES', Inverse = 1 }, 'the inverted leader requirement exists')
    has_row(rite.RequirementArguments, { RequirementId = 'REQ_TSOD_TALRONDE_NOT_ENYA', Name = 'LeaderType', Value = ENYA }, 'it names Enya')
    has_row(rite.RequirementSetRequirements, { RequirementSetId = 'REQSET_TSOD_TALRONDE_COMING_OF_AGE_UNLOCK', RequirementId = 'REQ_TSOD_TALRONDE_NOT_ENYA' }, 'the unlock set uses it')
    for _, file in ipairs({ 'src/Core/TsoDTL_Enya.sql', 'src/Core/TsoDTL_LeaderAgendas.sql', 'src/Core/TsoDTL_Leader_Enya.sql', 'src/Compat/TsoDTL_Compat_Leaders.sql' }) do
        local source, rows = code(file), Stub.rows(file)
        for _, list in ipairs({ rows.Modifiers, rows.ModifierArguments, rows.TraitModifiers }) do
            for _, row in ipairs(list) do
                for _, value in pairs(row) do source = source .. ' ' .. value end
            end
        end
        check(source:find('COMING_OF_AGE', 1, true) == nil, file .. ' mentions no Coming-of-Age name')
        check(source:find('ALLOW_PROJECT', 1, true) == nil, file .. ' grants no project')
    end
end)

-- ---------------------------------------------------------------- Data

local function argument(rows, modifier, name)
    local row = Stub.find_row(rows.ModifierArguments, { ModifierId = modifier, Name = name })
    return row and row.Value
end

local function modifier_type(rows, modifier)
    local row = Stub.find_row(rows.Modifiers, { ModifierId = modifier })
    if row then return row.ModifierType, row.SubjectRequirementSetId end
    return nil
end

test('data: the SQL ledger has exactly the digits the script writes, each worth a power of two', function()
    local sql, lua = Stub.rows('src/Core/TsoDTL_Enya.sql'), read('src/Scripts/TsoDTL_Enya.lua')
    local sanct_digits = tonumber(lua:match('local SANCT_DIGITS = (%d+)'))
    local branch_digits = tonumber(lua:match('local BRANCH_DIGITS = (%d+)'))
    check_eq(sanct_digits, 7, 'seven overflow digits')
    check_eq(branch_digits, 5, 'five branch digits')
    for k = 0, sanct_digits - 1 do
        check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_SANCT_CULTURE_' .. k, 'Amount'), tostring(2 ^ k), 'culture digit ' .. k)
        check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_SANCT_CULTURE_' .. k, 'YieldType'), 'YIELD_CULTURE', 'culture yield ' .. k)
        check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_SANCT_TOURISM_' .. k, 'Amount'), tostring(2 ^ k), 'tourism digit ' .. k)
        check_eq((modifier_type(sql, 'TSOD_TALRONDE_ENYA_SANCT_CULTURE_' .. k)), 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_CHANGE', 'culture type ' .. k)
        check_eq((modifier_type(sql, 'TSOD_TALRONDE_ENYA_SANCT_TOURISM_' .. k)), 'MODIFIER_PLAYER_DISTRICTS_ADJUST_TOURISM_CHANGE', 'tourism type ' .. k)
        has_row(sql.RequirementArguments, { RequirementId = 'REQ_TSOD_TALRONDE_ENYA_SANCT_BIT_' .. k, Name = 'PropertyName', Value = 'TSOD_TALRONDE_ENYA_SANCT_' .. k }, 'property of digit ' .. k)
    end
    check(modifier_type(sql, 'TSOD_TALRONDE_ENYA_SANCT_CULTURE_' .. sanct_digits) == nil, 'no digit beyond the script')
    for k = 0, branch_digits - 1 do
        check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_BRANCH_TOURISM_' .. k, 'Amount'), tostring(2 ^ k), 'branch digit ' .. k)
        check_eq((modifier_type(sql, 'TSOD_TALRONDE_ENYA_BRANCH_TOURISM_' .. k)), 'MODIFIER_PLAYER_ADJUST_TOURISM', 'branch type ' .. k)
        has_row(sql.RequirementArguments, { RequirementId = 'REQ_TSOD_TALRONDE_ENYA_BRANCH_BIT_' .. k, Name = 'PropertyName', Value = 'TSOD_TALRONDE_ENYA_BRANCH_' .. k }, 'property of branch digit ' .. k)
    end
    check(modifier_type(sql, 'TSOD_TALRONDE_ENYA_BRANCH_TOURISM_' .. branch_digits) == nil, 'no branch digit beyond the script')
    check(2 ^ branch_digits - 1 >= tonumber(lua:match('local ENYA_BRANCH_TOURISM_PCT = (%d+)')), 'the branch digits hold the full percent')
end)

test('data: the parameters match docs/balance-analysis.md section 6 and the overflow formula matches the Eggs script', function()
    local lua, eggs = read('src/Scripts/TsoDTL_Enya.lua'), read('src/Scripts/TsoDTL_Eggs.lua')
    check_eq(tonumber(lua:match('local ENYA_TOURISM_PER_OVERFLOW = (%d+)')), 3, 'ENYA_TOURISM_PER_OVERFLOW')
    check_eq(tonumber(lua:match('local ENYA_BRANCH_TOURISM_PCT = (%d+)')), 25, 'ENYA_BRANCH_TOURISM_PCT')
    check_eq(tonumber(lua:match('local ECSTATIC_MIN_SCORE = (%d+)')), tonumber(eggs:match('local ECSTATIC_MIN_SCORE = (%d+)')), 'threshold equals Eggs.lua')
    check_eq(tonumber(lua:match('local POP_PER_AMENITY = (%d+)')), tonumber(eggs:match('local POP_PER_AMENITY = (%d+)')), 'Amenity per population equals Eggs.lua')
    local balance = read('docs/balance-analysis.md')
    check(balance:find('| ENYA_TOURISM_PER_OVERFLOW | 3 |', 1, true) ~= nil, 'balance-analysis lists 3')
    check(balance:find('| ENYA_BRANCH_TOURISM_PCT | 25 |', 1, true) ~= nil, 'balance-analysis lists 25')
    local count = 0
    for _ in lua:gmatch('local ENYA_TOURISM_PER_OVERFLOW =') do count = count + 1 end
    for _ in lua:gmatch('local ENYA_BRANCH_TOURISM_PCT =') do count = count + 1 end
    check_eq(count, 2, 'each symbol is defined once')
end)

test('data: every property name in the script is read by a requirement in the SQL', function()
    local lua, sql = read('src/Scripts/TsoDTL_Enya.lua'), Stub.rows('src/Core/TsoDTL_Enya.sql')
    has_row(sql.RequirementArguments, { Name = 'PropertyName', Value = 'TSOD_TALRONDE_ENYA_COLD' }, 'cold flag')
    check(lua:find("'TSOD_TALRONDE_ENYA_COLD'", 1, true) ~= nil, 'cold flag in the script')
    check(lua:find("'TSOD_TALRONDE_ENYA_SANCT_'", 1, true) ~= nil and lua:find("'TSOD_TALRONDE_ENYA_BRANCH_'", 1, true) ~= nil, 'ledger prefixes in the script')
    check(lua:find("'TSOD_TALRONDE_BRANCH_NATIONS'", 1, true) ~= nil, 'the branch count key is the Mithril script key')
    check(read('src/Scripts/TsoDTL_Mithril.lua'):find("local KEY_BRANCH_NATIONS = 'TSOD_TALRONDE_BRANCH_NATIONS'", 1, true) ~= nil, 'the Mithril script writes it')
    for _, requirement in ipairs({ 'REQ_TSOD_TALRONDE_ENYA_COLD_CITY', 'REQ_TSOD_TALRONDE_ENYA_SANCT_BIT_0', 'REQ_TSOD_TALRONDE_ENYA_BRANCH_BIT_0' }) do
        has_row(sql.RequirementArguments, { RequirementId = requirement, Name = 'PropertyName' }, requirement .. ' reads a property')
    end
end)

test('data: the script never reads tourism and attaches no modifier', function()
    local lua = code('src/Scripts/TsoDTL_Enya.lua')
    check(lua:find('GetTourism', 1, true) == nil and lua:find('GetCultureYield', 1, true) == nil, 'no tourism or culture read in Gameplay')
    check(lua:find('AttachModifierByID', 1, true) == nil, 'every modifier is attached by the leader trait')
end)

test('data: great shield, cold-terrain yields and the sanctuary and branch modifiers all hang on the leader trait', function()
    local sql = Stub.rows('src/Core/TsoDTL_Enya.sql')
    local trait = {}
    for _, row in ipairs(sql.TraitModifiers) do
        if row.TraitType == 'TRAIT_LEADER_TSOD_TALRONDE_ENYA' then trait[row.ModifierId] = true end
    end
    local expected = { 'TSOD_TALRONDE_ENYA_COLD_CULTURE', 'TSOD_TALRONDE_ENYA_COLD_PRODUCTION', 'TSOD_TALRONDE_ENYA_COLD_APPEAL',
        'TSOD_TALRONDE_ENYA_GRANT_SHIELD', 'TSOD_TALRONDE_ENYA_SHIELD_HEAL' }
    for k = 0, 6 do
        table.insert(expected, 'TSOD_TALRONDE_ENYA_SANCT_CULTURE_' .. k)
        table.insert(expected, 'TSOD_TALRONDE_ENYA_SANCT_TOURISM_' .. k)
    end
    for k = 0, 4 do table.insert(expected, 'TSOD_TALRONDE_ENYA_BRANCH_TOURISM_' .. k) end
    for _, id in ipairs(expected) do
        check(trait[id] == true, id .. ' is attached to the leader trait')
        check(modifier_type(sql, id) ~= nil, id .. ' is defined')
    end
    check(trait['TSOD_TALRONDE_ENYA_SHIELD_STRENGTH'] == nil, 'the strength modifier rides on the ability, not on the trait')
end)

test('data: the territory rules: strength 5 and healing 10 only inside own borders, strength through an ability that the trait grants', function()
    local sql = Stub.rows('src/Core/TsoDTL_Enya.sql')
    local own = 'REQSET_TSOD_TALRONDE_ENYA_UNIT_IN_OWN_TERRITORY'
    local heal_type, heal_set = modifier_type(sql, 'TSOD_TALRONDE_ENYA_SHIELD_HEAL')
    check_eq(heal_type, 'MODIFIER_PLAYER_UNITS_ADJUST_HEAL_PER_TURN', 'heal modifier type')
    -- The official territory selector of a heal is the Type argument (COTHON_HEALFRIENDLY); the requirement set matched no unit in game.
    check_eq(heal_set, nil, 'heal carries no requirement set')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_SHIELD_HEAL', 'Amount'), '10', 'heal amount')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_SHIELD_HEAL', 'Type'), 'FRIENDLY', 'heal in friendly territory only')
    local cs_type, cs_set = modifier_type(sql, 'TSOD_TALRONDE_ENYA_SHIELD_STRENGTH')
    check_eq(cs_type, 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'strength modifier type')
    check_eq(cs_set, own, 'strength is gated by own territory')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_SHIELD_STRENGTH', 'Amount'), '5', 'strength amount')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_GRANT_SHIELD', 'AbilityType'), 'ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD', 'the trait grants the ability')
    check_eq((modifier_type(sql, 'TSOD_TALRONDE_ENYA_GRANT_SHIELD')), 'MODIFIER_PLAYER_UNITS_GRANT_ABILITY', 'grant type')
    has_row(sql.UnitAbilityModifiers, { UnitAbilityType = 'ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD', ModifierId = 'TSOD_TALRONDE_ENYA_SHIELD_STRENGTH' }, 'the ability carries the strength modifier')
    has_row(sql.TypeTags, { Type = 'ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD', Tag = 'CLASS_ALL_COMBAT_UNITS' }, 'the ability applies to combat units')
    local set_rows = {}
    for _, row in ipairs(sql.RequirementSetRequirements) do
        if row.RequirementSetId == own then table.insert(set_rows, row.RequirementId) end
    end
    check_eq(table.concat(set_rows, ','), 'UNIT_IN_OWNER_TERRITORY_REQUIREMENT', 'the set tests the official in-owner-territory requirement only')
end)

test('data: cold-terrain yields cover snow and tundra with their hills, one culture and one production', function()
    local sql = Stub.rows('src/Core/TsoDTL_Enya.sql')
    for _, terrain in ipairs({ 'TERRAIN_SNOW', 'TERRAIN_SNOW_HILLS', 'TERRAIN_TUNDRA', 'TERRAIN_TUNDRA_HILLS' }) do
        local argument_row = Stub.find_row(sql.RequirementArguments, { Name = 'TerrainType', Value = terrain })
        has_row(sql.RequirementSetRequirements, { RequirementSetId = 'REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', RequirementId = argument_row and argument_row.RequirementId or false }, terrain .. ' is in the set')
    end
    has_row(sql.RequirementSets, { RequirementSetId = 'REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', RequirementSetType = 'REQUIREMENTSET_TEST_ANY' }, 'any of the four terrains')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_COLD_CULTURE', 'YieldType'), 'YIELD_CULTURE', 'culture yield')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_COLD_CULTURE', 'Amount'), '1', 'culture amount')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_COLD_PRODUCTION', 'YieldType'), 'YIELD_PRODUCTION', 'production yield')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_COLD_PRODUCTION', 'Amount'), '1', 'production amount')
    check_eq((modifier_type(sql, 'TSOD_TALRONDE_ENYA_COLD_CULTURE')), 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'plot yield type')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_COLD_APPEAL', 'Amount'), '2', 'appeal amount')
    check_eq((modifier_type(sql, 'TSOD_TALRONDE_ENYA_COLD_APPEAL')), 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_APPEAL', 'appeal type')
    -- the terrain list of the script and of the SQL name the same four terrains
    local lua = read('src/Scripts/TsoDTL_Enya.lua')
    for _, terrain in ipairs({ 'TERRAIN_SNOW', 'TERRAIN_SNOW_HILLS', 'TERRAIN_TUNDRA', 'TERRAIN_TUNDRA_HILLS' }) do
        check(lua:find("'" .. terrain .. "'", 1, true) ~= nil, terrain .. ' is in the script list')
    end
end)

test('data: the agenda follows Gandhi: +5 for civilizations that keep the peace, -8 for warmongers, exclusive with Darwinist', function()
    local sql = Stub.rows('src/Core/TsoDTL_LeaderAgendas.sql')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER', 'InitialValue'), '5', 'liked value')
    check_eq(argument(sql, 'TSOD_TALRONDE_ENYA_AGENDA_WARMONGER', 'InitialValue'), '-8', 'disliked value')
    local _, liked_set = modifier_type(sql, 'TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER')
    local _, disliked_set = modifier_type(sql, 'TSOD_TALRONDE_ENYA_AGENDA_WARMONGER')
    check_eq(liked_set, 'PLAYER_NOT_WARMONGER_SUBJECT', 'liked set')
    check_eq(disliked_set, 'PLAYER_IS_WARMONGER_SUBJECT', 'disliked set')
    has_row(sql.ExclusiveAgendas, { AgendaOne = 'AGENDA_TSOD_TALRONDE_ENYA', AgendaTwo = 'AGENDA_DARWINIST' }, 'exclusive agenda')
    has_row(sql.HistoricalAgendas, { LeaderType = ENYA, AgendaType = 'AGENDA_TSOD_TALRONDE_ENYA' }, 'historical agenda')
    for _, list in ipairs({ 'VICTORIES', 'DISTRICTS', 'BUILDINGS', 'UNITS', 'AGENDA_PSEUDOYIELDS' }) do
        has_row(sql.AiListTypes, { ListType = 'TSOD_TALRONDE_ENYA_' .. list }, 'AI list type ' .. list)
        has_row(sql.AiLists, { ListType = 'TSOD_TALRONDE_ENYA_' .. list }, 'AI list ' .. list)
        has_row(sql.AiFavoredItems, { ListType = 'TSOD_TALRONDE_ENYA_' .. list }, 'items of AI list ' .. list)
    end
end)

test('data: crossover attitudes are +8 with Gawain and +3 with Rosetta in both directions, and every greeting has its text', function()
    local rows = Stub.rows('src/Compat/TsoDTL_Compat_Leaders.sql')
    check_eq(argument(rows, 'TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', 'InitialValue'), '8', 'Enya to Gawain')
    check_eq(argument(rows, 'TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', 'InitialValue'), '8', 'Gawain to Enya')
    check_eq(argument(rows, 'TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', 'InitialValue'), '3', 'Enya to Rosetta')
    check_eq(argument(rows, 'TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', 'InitialValue'), '3', 'Rosetta to Enya')
    has_row(rows.TraitModifiers, { TraitType = 'TRAIT_LEADER_TSOD_GAWAIN_CECIL', ModifierId = 'TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA' }, 'Gawain carries his side')
    has_row(rows.TraitModifiers, { TraitType = 'TRAIT_LEADER_TSOD_ROSETTA_AUGUSTUS', ModifierId = 'TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA' }, 'Rosetta carries her side')
    check(Stub.find_row(rows.ModifierArguments, { Name = 'StatementKey' }) == nil, 'no agenda statement from a crossover attitude')
    local text = read('src/Texts/TsoDTL_Text_Compat_Enya.sql')
    for _, tag in ipairs({ 'LOC_TSOD_TALRONDE_GREETING_ENYA_GAWAIN', 'LOC_TSOD_TALRONDE_GREETING_ENYA_ROSETTA',
        'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA',
        'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA' }) do
        check(text:find("'zh_Hans_CN', '" .. tag .. "'", 1, true) ~= nil, tag .. ' in zh_Hans_CN')
        check(text:find("'en_US',      '" .. tag .. "'", 1, true) ~= nil, tag .. ' in en_US')
        check(Stub.find_row(rows.TSOD_TALRONDE_GreetingPairs, { SpeakerLeader = ENYA, TextTag = tag }) ~= nil
            or Stub.find_row(rows.ModifierArguments, { Name = 'SimpleModifierDescription', Value = tag }) ~= nil, tag .. ' is referenced by a Compat row')
    end
end)

local function text_tags(source)
    local tags = {}
    for language, tag in source:gmatch("%('([%w_]+)',%s*'(LOC_[%w_]+)'") do
        tags[tag] = tags[tag] or {}
        tags[tag][language] = true
    end
    return tags
end

test('data: all 31 diplomatic slots are written in both languages, and no Enya tag is written by another text file', function()
    local source = read('src/Texts/TsoDTL_Text_Enya.sql')
    local tags = text_tags(source)
    local slots = 0
    for tag, languages in pairs(tags) do
        check(languages.zh_Hans_CN and languages.en_US, tag .. ' has both languages')
        if tag:find('^LOC_DIPLO_.*_LEADER_TSOD_TALRONDE_ENYA_ANY$') then slots = slots + 1 end
    end
    check_eq(slots, 31, 'diplomatic slots')
    for _, tag in ipairs({ 'LOC_AGENDA_TSOD_TALRONDE_ENYA_NAME', 'LOC_AGENDA_TSOD_TALRONDE_ENYA_DESCRIPTION',
        'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_WARMONGER',
        'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ENYA', 'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ENYA',
        'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ENYA', 'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_TALRONDE_ENYA_ANY', 'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_TALRONDE_ENYA_ANY',
        'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_TALRONDE_ENYA_ANY', 'LOC_DIPLO_GREETING_LEADER_TSOD_TALRONDE_ENYA_ANY' }) do
        check(tags[tag] ~= nil, tag .. ' is written')
    end
    local handle = assert(io.popen('ls "' .. MOD_ROOT .. '/src/Texts"'))
    for name in handle:lines() do
        if name ~= 'TsoDTL_Text_Enya.sql' then
            local other = text_tags(read('src/Texts/' .. name))
            for tag in pairs(tags) do
                check(other[tag] == nil, tag .. ' is also written by ' .. name)
            end
        end
    end
    handle:close()
end)

test('data: effect text has no second person; spoken lines keep it', function()
    local source = read('src/Texts/TsoDTL_Text_Enya.sql') .. read('src/Texts/TsoDTL_Text_Compat_Enya.sql')
    local function text_of(tag, language)
        local pattern = "'" .. language .. "',%s*'" .. tag .. "',%s*'(.-)'%)?[,;]"
        return source:match(pattern)
    end
    local effect_tags = { 'LOC_AGENDA_TSOD_TALRONDE_ENYA_DESCRIPTION', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER',
        'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_WARMONGER', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN',
        'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA',
        'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', 'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ENYA' }
    for _, tag in ipairs(effect_tags) do
        local zh, en = text_of(tag, 'zh_Hans_CN'), text_of(tag, 'en_US')
        check(zh ~= nil and en ~= nil, tag .. ' is found in both languages')
        if zh and en then
            check(zh:find('你') == nil and zh:find('您') == nil, tag .. ' zh has no second person')
            check(not (' ' .. en:lower() .. ' '):find('[^%a]you[^%a]') and not (' ' .. en:lower() .. ' '):find('[^%a]your[^%a]'), tag .. ' en has no second person')
        end
    end
end)
