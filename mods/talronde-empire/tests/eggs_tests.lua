-- Tests for src/Scripts/TsoDTL_Eggs.lua (the Suspension Workshop) against the stub engine.
-- The stubs below extend tests/stub_engine.lua locally: cities with population and Amenities, game speed, era, plot distance.
-- They prove the script logic only; whether the engine fires an event or reads Amenities as modelled needs Lua.log from a game.

local Stub = require('stub_engine')

-- The script logs one line per turn; set EGGS_TEST_LOG=1 to see them.
local real_print = print

local CIV, LEADER = 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR'
local ENYA = 'LEADER_TSOD_TALRONDE_ENYA'
local ARENA = 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA'
local K = {
    EGGS = 'TSOD_TALRONDE_EGGS', HATCH = 'TSOD_TALRONDE_HATCH', FRAC = 'TSOD_TALRONDE_HATCH_FRAC',
    FREE = 'TSOD_TALRONDE_FREE_EGG_TURN', AUTO = 'TSOD_TALRONDE_AUTO_CLAIM', RITE = 'TSOD_TALRONDE_RITE_STATE',
    OPENING = 'TSOD_TALRONDE_OPENING_DONE', DONE = 'TSOD_TALRONDE_TURN_DONE',
    FOUNDED = 'TSOD_TALRONDE_FOUNDED_TURN', FLOOR = 'TSOD_TALRONDE_FLOOR_TURN', ECSTATIC = 'TSOD_TALRONDE_ECSTATIC',
    OWNER = 'TSOD_TALRONDE_STAMP_OWNER', BY = 'TSOD_TALRONDE_ECSTATIC_BY',
}
local CONQUERED, TRANSFERED = 'GameEvents.CityConquered', 'Events.CityTransfered'
local ORDERS = { { CONQUERED, TRANSFERED }, { TRANSFERED, CONQUERED } }
local HAPPINESS_ROWS = {
    { HappinessType = 'HAPPINESS_REVOLT' }, { HappinessType = 'HAPPINESS_UNREST' }, { HappinessType = 'HAPPINESS_UNHAPPY' },
    { HappinessType = 'HAPPINESS_DISPLEASED' }, { HappinessType = 'HAPPINESS_CONTENT' }, { HappinessType = 'HAPPINESS_HAPPY' },
    { HappinessType = 'HAPPINESS_ECSTATIC' },
}

-- A fresh world with the script loaded. opts: speed (CostMultiplier), era, turn, noBuildings.
local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = opts.turn or 1 })
    print = function(...) if os.getenv('EGGS_TEST_LOG') then real_print(...) end end
    W.speed, W.era = opts.speed or 100, opts.era or 0
    GameConfiguration = { GetGameSpeedType = function() return 0 end }
    GameInfo.GameSpeeds = Stub.info_table({ { GameSpeedType = 'GAMESPEED_TEST', CostMultiplier = W.speed } }, 'GameSpeedType')
    GameInfo.Happinesses = Stub.info_table(HAPPINESS_ROWS, 'HappinessType')
    if not opts.noBuildings then
        GameInfo.Buildings = Stub.info_table({ { BuildingType = ARENA } }, 'BuildingType')
    end
    Game.GetEras = function() return { GetCurrentEra = function() return W.era end } end
    -- Chebyshev distance is enough for the radius checks here; the engine uses hex distance.
    Map.GetPlotDistance = function(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
    PlayerManager.GetAlive = function()
        local alive = {}
        for id = 0, 63 do if W.players[id] ~= nil and W.players[id].alive then table.insert(alive, W.players[id]) end end
        return alive
    end
    W.Eggs = Stub.load_script('src/Scripts/TsoDTL_Eggs.lua')
    return W
end

local function add_player(W, id, human, leader)
    local p = W.player(id, CIV, leader or LEADER, { human = human })
    local base = p.GetCities
    function p:GetCities()
        local c = base(self)
        function c:FindID(cityID) for _, city in ipairs(p.cities) do if city.id == cityID then return city end end end
        return c
    end
    return p
end

-- Adds a city with population and Amenities. opts: pop, amenities, noFire (skip the CityBuilt event), frozen (population cannot change).
local function add_city(W, player, id, x, y, opts)
    opts = opts or {}
    local c = W.city(player, id, x, y)
    c.pop, c.amenities, c.buildings, c.frozen = opts.pop or 1, opts.amenities or 0, {}, opts.frozen
    function c:GetPopulation() return self.pop end
    function c:ChangePopulation(delta) if not self.frozen then self.pop = self.pop + delta end end
    function c:GetBuildings() return { HasBuilding = function(_, index) return self.buildings[index] == true end } end
    function c:GetGrowth()
        local city = self
        return {
            GetAmenities = function() return city.amenities end,
            GetHousing = function() return 1 end,
            GetHappiness = function()
                if city.happinessFails then error('GetHappiness unavailable') end
                return city.amenities - math.ceil(city.pop / 2) >= 5 and 6 or 4
            end,
        }
    end
    Map.GetPlot(x, y).owner = player.id
    if not opts.noFire then W.fire('GameEvents.CityBuilt', player.id, id, x, y) end
    return c
end

local function run_turns(W, from, to, ...)
    for turn = from, to do
        W.turn = turn
        for _, id in ipairs({ ... }) do W.fire('GameEvents.PlayerTurnStarted', id) end
    end
end

local function num(object, key) return object:GetProperty(key) or 0 end

local function plot_of(city) return Map.GetPlot(city.x, city.y) end

local function add_foreign(W, id) return W.player(id, 'CIVILIZATION_ROME', 'LEADER_TRAJAN') end

local function leave(city)
    local old = city.owner
    for i, other in ipairs(old.cities) do if other == city then table.remove(old.cities, i) break end end
    if old.capital == city then old.capital = old.cities[1] end
end

-- Moves a city to another player as a conquest or a gift does. wiped: the city properties are gone, as after a BY_GIFT transfer.
local function transfer(city, newOwner, wiped)
    leave(city)
    city.owner = newOwner
    table.insert(newOwner.cities, city)
    newOwner.capital = newOwner.capital or city
    plot_of(city).owner = newOwner.id
    if wiped then city.props = {} end
end

local function raze(city)
    leave(city)
    plot_of(city).owner = -1
end

local function props_of(object)
    local copy = {}
    for key, value in pairs(object.props) do copy[key] = value end
    return copy
end

local function check_props(object, before, message)
    for key, value in pairs(before) do check_eq(object:GetProperty(key), value, message .. ': ' .. key) end
    for key in pairs(object.props) do check(before[key] ~= nil, message .. ': gained ' .. key) end
end

test('Scale: the national and city floors follow the game speed, ties round down', function()
    local expected = { [67] = { 10, 8 }, [100] = { 15, 12 }, [150] = { 22, 18 }, [300] = { 45, 36 } }
    for speed, want in pairs(expected) do
        local W = world({ speed = speed })
        check_eq(W.Eggs.Scale(15), want[1], 'K_EGG at speed ' .. speed)
        check_eq(W.Eggs.Scale(12), want[2], 'K_CITY at speed ' .. speed)
    end
end)

test('floors: the national egg and the capital egg arrive on the scaled turn at every speed', function()
    local expected = { [67] = { 10, 8 }, [100] = { 15, 12 }, [150] = { 22, 18 }, [300] = { 45, 36 } }
    for speed, want in pairs(expected) do
        local W = world({ speed = speed })
        local p = add_player(W, 0, true)
        add_city(W, p, 1, 3, 3)
        check_eq(num(p, K.FREE), 1, 'opening stamps the national timer at the founding turn')
        run_turns(W, 2, want[1], 0)
        check_eq(num(p, K.FREE), 1, 'no national egg one turn early at speed ' .. speed)
        run_turns(W, want[1] + 1, want[1] + 1, 0)
        check_eq(num(p, K.FREE), 1 + want[1], 'national egg on turn ' .. (1 + want[1]) .. ' at speed ' .. speed)
        check_eq(num(p.cities[1], K.FLOOR), 1 + want[2], 'first capital egg on turn ' .. (1 + want[2]) .. ' at speed ' .. speed)
    end
end)

test('floors: stock over 30 turns at standard speed = opening + national + two city eggs', function()
    local W = world()
    local p = add_player(W, 0, true)
    add_city(W, p, 1, 3, 3)
    check_eq(num(p, K.EGGS), 1, 'opening egg')
    run_turns(W, 2, 30, 0)
    -- national eggs on turns 16 and (31); capital eggs on turns 13 and 25
    check_eq(num(p, K.EGGS), 4, 'opening + national(16) + city(13, 25)')
end)

test('floors: the city period grows with the era', function()
    local W = world({ era = 2 })
    local p = add_player(W, 0, true)
    add_city(W, p, 1, 3, 3)
    run_turns(W, 2, 28, 0)
    check_eq(num(W.players[0].cities[1], K.FLOOR), 1, 'no capital egg before 12 + 2 * 8 = 28 turns')
    run_turns(W, 29, 29, 0)
    check_eq(num(W.players[0].cities[1], K.FLOOR), 29, 'capital egg on turn 29')
end)

test('opening: the capital gets the starting population and egg once; other cities get none', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3)
    check_eq(capital.pop, 3, 'N_START population')
    check_eq(num(p, K.EGGS), 1, 'N_START_EGGS')
    W.fire('GameEvents.CityBuilt', 0, 1, 3, 3)
    W.fire('Events.LoadScreenClose')
    check_eq(capital.pop, 3, 'a repeated event does not grant again (population)')
    check_eq(num(p, K.EGGS), 1, 'a repeated event does not grant again (egg)')
    local second = add_city(W, p, 2, 6, 6)
    check_eq(second.pop, 1, 'a second city keeps its population')
    check_eq(num(p, K.EGGS), 1, 'a second city grants no egg')
    check_eq(num(second, K.FOUNDED), 1, 'the second city is stamped')
end)

test('opening: a game that starts before the capital exists grants it when the city is founded', function()
    local W = world()
    local p = add_player(W, 0, true)
    W.fire('Events.LoadScreenClose')
    check_eq(num(p, K.OPENING), 0, 'no capital yet, nothing granted')
    local capital = add_city(W, p, 1, 3, 3)
    check_eq(capital.pop, 3, 'granted at founding')
    check_eq(num(p, K.EGGS), 1, 'egg granted at founding')
end)

test('overflow: a city overflows only after the minimum age, then hatching progress accumulates', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3, { amenities = 11 })     -- population 3 needs 2: 11 - 2 - 5 = 4 points
    run_turns(W, 2, 20, 0)
    check_eq(num(p, K.HATCH), 0, 'age 19 on turn 20: no overflow yet')
    run_turns(W, 21, 21, 0)
    check_eq(num(p, K.HATCH), 4, 'turn 21: 4 points')
    run_turns(W, 22, 29, 0)
    check_eq(num(p, K.HATCH), 36, 'turn 29: 36 of 40')
    local before = num(p, K.EGGS)
    run_turns(W, 30, 30, 0)             -- no floor egg is due on turn 30 (national 16 and 31, capital 13, 25 and 37)
    check_eq(num(p, K.HATCH), 0, 'turn 30: the egg is hatched and the bar restarts')
    check_eq(num(p, K.EGGS) - before, 1, 'one overflow egg')
    check(capital.pop == 3, 'overflow does not change population')
end)

test('overflow: several eggs can hatch in one turn and the remainder stays', function()
    local W = world()
    local p = add_player(W, 0, true)
    add_city(W, p, 1, 3, 3, { amenities = 100 })                    -- 100 - 2 - 5 = 93 points per turn
    p.cities[1]:SetProperty(K.FOUNDED, -100)
    local before = num(p, K.EGGS)
    run_turns(W, 2, 2, 0)
    check_eq(num(p, K.EGGS) - before, 2, 'two eggs from 93 / 40')
    check_eq(num(p, K.HATCH), 13, 'remainder 13')
end)

test('overflow: hundredths are kept and an Extreme Arena within R_ARENA raises the conversion by A_ARENA', function()
    local W = world()
    local p = add_player(W, 0, true)
    local arenaCity = add_city(W, p, 1, 2, 2, { amenities = 9 })     -- 9 - 2 - 5 = 2 points, covered by its own arena
    local near = add_city(W, p, 2, 2, 8, { amenities = 7 })          -- distance 6: covered, 1 point
    local far = add_city(W, p, 3, 2, 9, { amenities = 7 })           -- distance 7: not covered, 1 point
    arenaCity.buildings[GameInfo.Buildings[ARENA].Index] = true
    for _, city in ipairs({ arenaCity, near, far }) do city:SetProperty(K.FOUNDED, -100) end
    run_turns(W, 2, 2, 0)
    -- 2 * 1.5 + 1 * 1.5 + 1 = 5.5
    check_eq(num(p, K.HATCH), 5, 'whole progress')
    check_eq(num(p, K.FRAC), 50, 'hundredths')
end)

test('overflow: without the arena building type the same cities convert at the plain rate', function()
    local W = world({ noBuildings = true })
    local p = add_player(W, 0, true)
    local a = add_city(W, p, 1, 2, 2, { amenities = 9 })
    local b = add_city(W, p, 2, 2, 8, { amenities = 7 })
    a:SetProperty(K.FOUNDED, -100); b:SetProperty(K.FOUNDED, -100)
    run_turns(W, 2, 2, 0)
    check_eq(num(p, K.HATCH), 3, '2 + 1 points')
    check_eq(num(p, K.FRAC), 0, 'no hundredths')
end)

test('claim: takes one egg and adds one population, housing ignored', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3)
    check_eq(capital.pop, 3, 'population above the stub housing of 1')
    check_eq(W.Eggs.Claim(0, 1), 'OK', 'claim result')
    check_eq(capital.pop, 4, 'population +1 over housing')
    check_eq(num(p, K.EGGS), 0, 'stock -1')
end)

test('claim: a failure takes nothing', function()
    local W = world()
    local p = add_player(W, 0, true)
    local frozen = add_city(W, p, 1, 3, 3)
    frozen.frozen = true
    local other = add_player(W, 1, true)
    other.civ = 'CIVILIZATION_ROME'
    W.config[1] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end }
    check_eq(num(p, K.EGGS), 1, 'one egg in stock')
    check_eq(W.Eggs.Claim(0, 1), 'FAILED', 'population cannot change')
    check_eq(num(p, K.EGGS), 1, 'stock kept after a failed population change')
    check_eq(W.Eggs.Claim(0, 99), 'NO_CITY', 'unknown city')
    check_eq(W.Eggs.Claim(0, nil), 'NO_CITY', 'no city given')
    check_eq(W.Eggs.Claim(1, 1), 'NOT_TALRONDE', 'another civilization')
    frozen.frozen = false
    p:SetProperty(K.EGGS, 0)
    check_eq(W.Eggs.Claim(0, 1), 'NO_EGG', 'empty stock')
    check_eq(frozen.pop, 3, 'population unchanged by the refusals')
    check_eq(num(p, K.EGGS), 0, 'stock unchanged by the refusals')
end)

test('claim: the command event carries the city id', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3)
    p:SetProperty(K.EGGS, 2)
    W.fire('GameEvents.TSOD_TALRONDE_CLAIM_EGG', 0, { CityID = 1 })
    check_eq(capital.pop, 4, 'claimed through the event')
    check_eq(num(p, K.EGGS), 1, 'one egg taken')
    W.fire('GameEvents.TSOD_TALRONDE_CLAIM_EGG', 0, nil)
    W.fire('GameEvents.TSOD_TALRONDE_CLAIM_EGG', 0, {})
    check_eq(capital.pop, 4, 'a missing city id is refused')
    check_eq(num(p, K.EGGS), 1, 'and takes nothing')
end)

test('load: loading a saved game changes no stock, progress or timer, and a repeated turn start does nothing', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3, { amenities = 11 })
    run_turns(W, 2, 30, 0)
    local saved = { player = {}, city = {}, plot = {}, pop = capital.pop }
    for k, v in pairs(p.props) do saved.player[k] = v end
    for k, v in pairs(capital.props) do saved.city[k] = v end
    for k, v in pairs(plot_of(capital).props) do saved.plot[k] = v end

    local W2 = world({ turn = 30 })
    local p2 = add_player(W2, 0, true)
    local capital2 = add_city(W2, p2, 1, 3, 3, { amenities = 11, pop = saved.pop, noFire = true })
    for k, v in pairs(saved.player) do p2.props[k] = v end
    for k, v in pairs(saved.city) do capital2.props[k] = v end
    for k, v in pairs(saved.plot) do plot_of(capital2).props[k] = v end
    W2.fire('Events.LoadScreenClose')
    for key, value in pairs(saved.player) do
        check_eq(p2:GetProperty(key), value, 'player property ' .. key .. ' after load')
    end
    check_eq(capital2.pop, saved.pop, 'population after load')
    W2.fire('GameEvents.PlayerTurnStarted', 0)
    W2.fire('GameEvents.PlayerTurnStarted', 0)
    for key, value in pairs(saved.player) do
        check_eq(p2:GetProperty(key), value, 'player property ' .. key .. ' after repeated turn starts')
    end
    run_turns(W2, 31, 31, 0)
    check_eq(num(p2, K.EGGS), saved.player[K.EGGS] + 1, 'the next turn goes on normally (national egg on turn 31)')
end)

-- The AI reserve, read from the script so that a retune keeps the tests meaningful; Rite.lua must hold the same value (tests/rite_tests.lua).
local function reserve_of_script()
    local file = assert(io.open(MOD_ROOT .. '/src/Scripts/TsoDTL_Eggs.lua', 'r'))
    local text = file:read('*a')
    file:close()
    return assert(tonumber(text:match('local AI_RESERVE_EGGS = (%d+)')), 'AI_RESERVE_EGGS not found')
end

test('auto-claim: an AI keeps AI_RESERVE_EGGS eggs and claims the rest at turn start', function()
    local reserve = reserve_of_script()
    check_eq(reserve, 3, 'the D14 default reserve')
    local W = world()
    local ai = add_player(W, 0, false)
    local capital = add_city(W, ai, 1, 3, 3)
    local second = add_city(W, ai, 2, 6, 6)
    ai:SetProperty(K.EGGS, reserve + 5)
    run_turns(W, 2, 2, 0)
    check_eq(num(ai, K.EGGS), reserve, 'the reserve stays in the stock')
    check_eq(capital.pop + second.pop, 3 + 1 + 5, 'the eggs above the reserve became population')
end)

test('auto-claim: an AI with a stock at or below the reserve claims nothing, and the reserve grows back each turn', function()
    local reserve = reserve_of_script()
    local W = world()
    local ai = add_player(W, 0, false)
    local capital = add_city(W, ai, 1, 3, 3)
    run_turns(W, 2, 2, 0)
    check_eq(num(ai, K.EGGS), 1, 'the opening egg is below the reserve and stays')
    check_eq(capital.pop, 3, 'nothing was claimed')
    ai:SetProperty(K.EGGS, reserve)
    run_turns(W, 3, 3, 0)
    check_eq(num(ai, K.EGGS), reserve, 'a stock equal to the reserve stays whole')
    ai:SetProperty(K.EGGS, reserve + 1)
    run_turns(W, 4, 4, 0)
    check_eq(num(ai, K.EGGS), reserve, 'one egg above the reserve is claimed')
    check_eq(capital.pop, 4, 'that egg became population')
end)

test('auto-claim: Enya keeps no reserve, since she never holds the Ceremony', function()
    local W = world()
    local enya = add_player(W, 0, false, ENYA)
    local capital = add_city(W, enya, 1, 3, 3)
    enya:SetProperty(K.EGGS, 5)
    run_turns(W, 2, 2, 0)
    check_eq(num(enya, K.EGGS), 0, 'the whole stock is claimed')
    check_eq(capital.pop, 3 + 5, 'every egg became population')
    local other = world()
    local ai = add_player(other, 0, false, LEADER)
    add_city(other, ai, 1, 3, 3)
    ai:SetProperty(K.EGGS, 5)
    run_turns(other, 2, 2, 0)
    check(num(ai, K.EGGS) > 0, 'a non-Enya AI under the same setup keeps a reserve')
end)

test('auto-claim: a running Ceremony (state 1) and a finished one (state 2) release the reserve', function()
    local reserve = reserve_of_script()
    for _, state in ipairs({ 1, 2 }) do
        local W = world()
        local ai = add_player(W, 0, false)
        local capital = add_city(W, ai, 1, 3, 3)
        ai:SetProperty(K.EGGS, reserve + 2)
        run_turns(W, 2, 2, 0)
        check_eq(num(ai, K.EGGS), reserve, 'state 0: the reserve stays')
        ai:SetProperty(K.RITE, state)
        run_turns(W, 3, 3, 0)
        check_eq(num(ai, K.EGGS), 0, 'state ' .. state .. ': the reserve is claimed too')
        check_eq(capital.pop, 3 + reserve + 2, 'state ' .. state .. ': every egg became population')
    end
end)

test('auto-claim: a human with the switch on keeps no reserve', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3)
    W.fire('GameEvents.TSOD_TALRONDE_SET_AUTO_CLAIM', 0, { Value = 1 })
    p:SetProperty(K.EGGS, 4)
    run_turns(W, 2, 2, 0)
    check_eq(num(p, K.EGGS), 0, 'the whole stock is claimed')
    check_eq(capital.pop, 3 + 4, 'every egg became population')
end)

test('auto-claim: weights favour the capital, low population and higher Amenities', function()
    local function winner(setup)
        local W = world()
        local p = add_player(W, 0, true)
        local a, b = setup(W, p)
        p:SetProperty(K.EGGS, 1)
        local popA, popB = a.pop, b.pop
        W.Eggs.AutoClaim(0)
        return (a.pop - popA) == 1 and 'a' or ((b.pop - popB) == 1 and 'b' or 'none')
    end
    check_eq(winner(function(W, p)
        local a = add_city(W, p, 1, 3, 3); a.pop = 2
        local b = add_city(W, p, 2, 6, 6); b.pop = 2
        return a, b
    end), 'a', 'the capital wins a tie')
    check_eq(winner(function(W, p)
        local a = add_city(W, p, 1, 3, 3); a.pop = 5
        local b = add_city(W, p, 2, 6, 6); b.pop = 3
        return a, b
    end), 'b', 'a city two population lower beats the capital bonus')
    check_eq(winner(function(W, p)
        local a = add_city(W, p, 1, 3, 3); a.pop = 4
        local b = add_city(W, p, 2, 6, 6); b.pop = 3
        return a, b
    end), 'a', 'a city one population lower does not beat the capital bonus')
    check_eq(winner(function(W, p)
        local cap = add_city(W, p, 1, 3, 3); cap.pop = 9
        local a = add_city(W, p, 2, 6, 6); a.pop = 3
        local b = add_city(W, p, 3, 8, 8); b.pop = 3; b.amenities = 6
        return a, b
    end), 'b', 'more Amenities wins between equal cities')
end)

test('auto-claim: a player claims automatically only while the switch is on', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3)
    p:SetProperty(K.EGGS, 3)
    run_turns(W, 2, 2, 0)
    check_eq(num(p, K.EGGS), 3, 'off: the stock stays for the button')
    W.fire('GameEvents.TSOD_TALRONDE_SET_AUTO_CLAIM', 0, { Value = 1 })
    check_eq(num(p, K.AUTO), 1, 'switch on')
    check_eq(num(p, K.EGGS), 3, 'switching does not claim by itself')
    run_turns(W, 3, 3, 0)
    check_eq(num(p, K.EGGS), 0, 'on: claimed at turn start')
    check_eq(capital.pop, 6, 'three eggs landed')
    W.fire('GameEvents.TSOD_TALRONDE_SET_AUTO_CLAIM', 0, { Value = 2 })
    W.fire('GameEvents.TSOD_TALRONDE_SET_AUTO_CLAIM', 0, nil)
    W.fire('GameEvents.TSOD_TALRONDE_SET_AUTO_CLAIM', 5, { Value = 0 })
    check_eq(num(p, K.AUTO), 1, 'an invalid value and a command from another player are refused')
    W.fire('GameEvents.TSOD_TALRONDE_SET_AUTO_CLAIM', 0, { Value = 0 })
    p:SetProperty(K.EGGS, 2)
    run_turns(W, 4, 4, 0)
    check_eq(num(p, K.EGGS), 2, 'off again: the stock stays')
    check_eq(W.Eggs.Claim(0, 1), 'OK', 'the button still works with the switch off')
end)

test('pause: RITE_STATE 1 stops every source and shifts the timers, so resuming continues the same cycles', function()
    local W = world()
    local p = add_player(W, 0, true)
    local capital = add_city(W, p, 1, 3, 3, { amenities = 11 })
    run_turns(W, 2, 9, 0)
    check_eq(num(p, K.EGGS), 1, 'turns 2-9: only the opening egg')
    p:SetProperty(K.RITE, 1)
    capital:SetProperty(K.FOUNDED, -100)             -- old enough to overflow if it were not paused
    run_turns(W, 10, 14, 0)
    check_eq(num(p, K.EGGS), 1, 'five paused turns: no egg')
    check_eq(num(p, K.HATCH) + num(p, K.FRAC), 0, 'five paused turns: no hatching progress')
    check_eq(num(p, K.FREE), 6, 'national timer shifted by 5')
    check_eq(num(capital, K.FLOOR), 6, 'city timer shifted by 5')
    p:SetProperty(K.RITE, 2)
    capital.amenities = 0
    run_turns(W, 15, 17, 0)
    check_eq(num(p, K.EGGS), 1, 'resumed, still before the shifted due turn')
    run_turns(W, 18, 18, 0)
    check_eq(num(p, K.EGGS), 2, 'capital egg on the shifted turn 18')
    run_turns(W, 19, 21, 0)
    check_eq(num(p, K.EGGS), 3, 'national egg on the shifted turn 21')
end)

test('pause: overflow hatches again after the Ceremony and an AI still claims what it has', function()
    local W = world()
    local ai = add_player(W, 0, false)
    local capital = add_city(W, ai, 1, 3, 3, { amenities = 100 })
    capital:SetProperty(K.FOUNDED, -100)
    ai:SetProperty(K.RITE, 1)
    run_turns(W, 2, 3, 0)
    check_eq(num(ai, K.HATCH), 0, 'paused: no progress')
    check_eq(capital.pop, 4, 'the opening egg was claimed by the AI')
    ai:SetProperty(K.RITE, 2)
    run_turns(W, 4, 4, 0)
    check(capital.pop >= 6, 'resumed: the overflow eggs are claimed (population ' .. capital.pop .. ')')
end)

test('marker: the City Center plot shows whether the city is Ecstatic', function()
    local W = world()
    local p = add_player(W, 0, true)
    local ecstatic = add_city(W, p, 1, 3, 3, { amenities = 9 })      -- population 3 needs 2: surplus 7
    local content = add_city(W, p, 2, 6, 6, { amenities = 2 })
    run_turns(W, 2, 2, 0)
    check_eq(plot_of(ecstatic):GetProperty(K.ECSTATIC), 1, 'Ecstatic city marked 1')
    check_eq(plot_of(content):GetProperty(K.ECSTATIC), 0, 'other city marked 0')
    ecstatic.amenities = 0
    run_turns(W, 3, 3, 0)
    check_eq(plot_of(ecstatic):GetProperty(K.ECSTATIC), 0, 'the marker is rewritten every turn')
end)

test('marker: falls back to the computed surplus when GetHappiness is unavailable', function()
    local W = world()
    local p = add_player(W, 0, true)
    local city = add_city(W, p, 1, 3, 3, { amenities = 9 })
    city.happinessFails = true
    run_turns(W, 2, 2, 0)
    check_eq(plot_of(city):GetProperty(K.ECSTATIC), 1, 'surplus 7 is Ecstatic')
    city.amenities = 3
    run_turns(W, 3, 3, 0)
    check_eq(plot_of(city):GetProperty(K.ECSTATIC), 0, 'surplus 1 is not')
end)

test('capture: a gained city is stamped once and marked, in either event order, whether or not its properties survived', function()
    for _, wiped in ipairs({ true, false }) do
        for _, order in ipairs(ORDERS) do
            local label = (wiped and 'properties wiped, ' or 'properties kept, ') .. order[1] .. ' first'
            local W = world()
            local p = add_player(W, 0, true)
            add_city(W, p, 1, 3, 3)
            local other = add_player(W, 1, true)
            local taken = add_city(W, other, 2, 6, 6, { amenities = 9 })
            run_turns(W, 2, 9, 0, 1)
            check_eq(num(taken, K.OWNER), 1, label .. ': stamped for its first owner')
            W.turn = 10
            transfer(taken, p, wiped)
            local eggs, pop = num(p, K.EGGS), taken.pop
            W.fire(order[1], 0, 2)
            check_eq(num(taken, K.FOUNDED), 10, label .. ': founding turn = capture turn')
            check_eq(num(taken, K.FLOOR), 10, label .. ': the floor timer starts then')
            check_eq(taken:GetProperty(K.OWNER), 0, label .. ': the new owner is recorded')
            check_eq(plot_of(taken):GetProperty(K.ECSTATIC), 1, label .. ': marked')
            check_eq(plot_of(taken):GetProperty(K.BY), 1, label .. ': written by player 0')
            local city_before, player_before = props_of(taken), props_of(p)
            W.fire(order[2], 0, 2)
            check_props(taken, city_before, label .. ': second event, city')
            check_props(p, player_before, label .. ': second event, player')
            W.turn = 12
            W.fire(order[1], 0, 2)
            W.fire(order[2], 0, 2)
            check_eq(num(taken, K.FOUNDED), 10, label .. ': later events do not stamp again')
            check_eq(num(taken, K.FLOOR), 10, label .. ': nor move the floor timer')
            check_eq(num(p, K.EGGS), eggs, label .. ': no egg')
            check_eq(taken.pop, pop, label .. ': no population')
        end
    end
end)

test('capture: a lost city loses the marker Talronde wrote; other writers keep theirs; stock and timers stay', function()
    for _, order in ipairs(ORDERS) do
        local W = world()
        local p = add_player(W, 0, true)
        local capital = add_city(W, p, 1, 3, 3, { amenities = 9 })
        local lost = add_city(W, p, 2, 6, 6, { amenities = 9 })
        local rome = add_foreign(W, 3)
        local theirs = add_city(W, rome, 9, 9, 9)
        run_turns(W, 2, 5, 0)
        plot_of(theirs):SetProperty(K.ECSTATIC, 1)               -- a marker another script wrote for another player's city
        plot_of(theirs):SetProperty(K.BY, 4)
        Map.GetPlot(1, 1):SetProperty(K.ECSTATIC, 1)             -- a marker with no writer on record
        check_eq(plot_of(lost):GetProperty(K.BY), 1, 'written by player 0')
        transfer(lost, rome)
        local player_before, capital_before = props_of(p), props_of(capital)
        for index, name in ipairs(order) do
            local label = name .. ' as event ' .. index
            W.fire(name, 3, 2)
            check_eq(plot_of(lost):GetProperty(K.ECSTATIC), 0, label .. ': the lost city is unmarked')
            check_eq(plot_of(lost):GetProperty(K.BY), 0, label .. ': and has no writer')
            check_eq(lost:GetProperty(K.OWNER), nil, label .. ': its stamp owner is forgotten')
            check_eq(plot_of(capital):GetProperty(K.ECSTATIC), 1, label .. ': the capital keeps its marker')
            check_eq(plot_of(theirs):GetProperty(K.ECSTATIC), 1, label .. ': another writer is left alone')
            check_eq(plot_of(theirs):GetProperty(K.BY), 4, label .. ': and keeps its name')
            check_eq(Map.GetPlot(1, 1):GetProperty(K.ECSTATIC), 1, label .. ': a marker with no writer is left alone')
            check_props(p, player_before, label .. ': stock, progress and national timer')
            check_props(capital, capital_before, label .. ': capital timers')
        end
    end
end)

test('capture: a razed city and the last city of an eliminated player are unmarked too', function()
    local W = world()
    local p = add_player(W, 0, true)
    local razed = add_city(W, p, 1, 3, 3, { amenities = 9 })
    local last = add_city(W, p, 2, 6, 6, { amenities = 9 })
    run_turns(W, 2, 2, 0)
    raze(razed)
    transfer(last, add_foreign(W, 3))
    p.alive = false
    W.fire(TRANSFERED, 3, 2)
    check_eq(plot_of(razed):GetProperty(K.ECSTATIC), 0, 'razed')
    check_eq(plot_of(last):GetProperty(K.ECSTATIC), 0, 'the writer no longer lives')
end)

test('capture: a city lost and taken back is stamped again even though its properties survived', function()
    local W = world()
    local p = add_player(W, 0, true)
    add_city(W, p, 1, 3, 3)
    local city = add_city(W, p, 2, 6, 6)
    local rome = add_foreign(W, 3)
    run_turns(W, 2, 5, 0)
    W.turn = 6
    transfer(city, rome)
    W.fire(TRANSFERED, 3, 2)
    W.turn = 30
    transfer(city, p)
    W.fire(TRANSFERED, 0, 2)
    check_eq(num(city, K.FOUNDED), 30, 'founding turn = recapture turn')
    check_eq(num(city, K.FLOOR), 30, 'the floor timer starts again')
end)

test('capture: the handlers grant neither eggs nor population, not even the opening', function()
    local W = world()
    local p = add_player(W, 0, true)
    local city = add_city(W, add_foreign(W, 3), 1, 6, 6)
    W.turn = 5
    transfer(city, p)
    W.fire(CONQUERED, 0, 3, 1, 6, 6)
    W.fire(TRANSFERED, 0, 1)
    check_eq(p:GetProperty(K.OPENING), nil, 'no opening from an event')
    check_eq(p:GetProperty(K.EGGS), nil, 'no egg')
    check_eq(city.pop, 1, 'no population')
    check_eq(num(city, K.FOUNDED), 5, 'the city is stamped')
    run_turns(W, 6, 6, 0)
    check_eq(num(p, K.OPENING), 1, 'the turn start grants the opening')
    check_eq(num(p, K.EGGS), 1, 'once')
end)

test('capture: without any event the next turn start stamps a city that changed hands', function()
    local W = world()
    local p = add_player(W, 0, true)
    add_city(W, p, 1, 3, 3)
    local other = add_player(W, 1, true)
    local taken = add_city(W, other, 2, 6, 6)
    run_turns(W, 2, 9, 0, 1)
    transfer(taken, p)
    run_turns(W, 10, 10, 0)
    check_eq(num(taken, K.FOUNDED), 10, 'stamped at the turn start')
    check_eq(taken:GetProperty(K.OWNER), 0, 'for the new owner')
end)

test('capture: each handler logs the event that brought it', function()
    local W = world()
    local p = add_player(W, 0, true)
    add_city(W, p, 1, 3, 3)
    local lines = {}
    print = function(line) table.insert(lines, line) end
    W.fire(CONQUERED)
    W.fire(TRANSFERED)
    check_eq(#lines, 2, 'one line per event')
    check(tostring(lines[1]):find('[TsoDTL] Eggs: city change via CityConquered:', 1, true) ~= nil, tostring(lines[1]))
    check(tostring(lines[2]):find('[TsoDTL] Eggs: city change via CityTransfered:', 1, true) ~= nil, tostring(lines[2]))
end)

test('other civilizations: nothing is written for a player without the Talronde trait', function()
    local W = world()
    local p = add_player(W, 0, true)
    W.config[0] = { GetCivilizationTypeName = function() return 'CIVILIZATION_ROME' end }
    local city = add_city(W, p, 1, 3, 3)
    run_turns(W, 2, 20, 0)
    check_eq(city.pop, 1, 'population untouched')
    check(next(p.props) == nil, 'no player property written')
end)

test('data: snow and tundra give +1 production and +2 gold next to a district and under one, once per tile', function()
    local sql = Stub.rows('src/Core/TsoDTL_CivTrait.sql')
    local function argument(id, name)
        local row = Stub.find_row(sql.ModifierArguments, { ModifierId = id, Name = name })
        return row and row.Value
    end
    for _, case in ipairs({
        { kind = 'SNOW', type = 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', set = 'TILE' },
        { kind = 'DISTRICT', type = 'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', set = 'DISTRICT' },
    }) do
        for yield, amount in pairs({ PRODUCTION = '1', GOLD = '2' }) do
            local id = 'TSOD_TALRONDE_STASIS_' .. case.kind .. '_' .. yield
            local row = Stub.find_row(sql.Modifiers, { ModifierId = id }) or {}
            check_eq(row.ModifierType, case.type, id .. ' type')
            check_eq(row.SubjectRequirementSetId, 'REQSET_TSOD_TALRONDE_STASIS_' .. case.set, id .. ' subject set')
            check_eq(argument(id, 'YieldType'), 'YIELD_' .. yield, id .. ' yield')
            check_eq(argument(id, 'Amount'), amount, id .. ' amount')
            check(Stub.find_row(sql.TraitModifiers, { TraitType = 'TRAIT_CIVILIZATION_TSOD_TALRONDE', ModifierId = id }) ~= nil, id .. ' is on the trait')
        end
    end
    local function members(set)
        local out = {}
        for _, row in ipairs(sql.RequirementSetRequirements) do
            if row.RequirementSetId == 'REQSET_TSOD_TALRONDE_STASIS_' .. set then table.insert(out, (row.RequirementId:gsub('^REQ_TSOD_TALRONDE_STASIS_', ''))) end
        end
        table.sort(out)
        check(Stub.find_row(sql.RequirementSets, { RequirementSetId = 'REQSET_TSOD_TALRONDE_STASIS_' .. set, RequirementSetType = 'REQUIREMENTSET_TEST_ALL' }) ~= nil, set .. ' tests all')
        return table.concat(out, ',')
    end
    check_eq(members('TILE'), 'IS_NEAR_DISTRICT,IS_SNOWFIELD,NO_DISTRICT', 'plot set: next to a district, holding none')
    check_eq(members('DISTRICT'), 'IS_SNOWFIELD,NOT_WONDER', 'district set: any district on a snowfield but a World Wonder')
    for _, want in ipairs({
        { RequirementId = 'REQ_TSOD_TALRONDE_STASIS_NO_DISTRICT', RequirementType = 'REQUIREMENT_PLOT_HAS_ANY_DISTRICT', Inverse = 1 },
        { RequirementId = 'REQ_TSOD_TALRONDE_STASIS_NOT_WONDER', RequirementType = 'REQUIREMENT_DISTRICT_TYPE_MATCHES', Inverse = 1 },
    }) do
        check(Stub.find_row(sql.Requirements, want) ~= nil, want.RequirementId .. ' is the inverse ' .. want.RequirementType)
    end
    check(Stub.find_row(sql.RequirementArguments, { RequirementId = 'REQ_TSOD_TALRONDE_STASIS_NOT_WONDER', Value = 'DISTRICT_WONDER' }) ~= nil, 'the wonder district')
end)
