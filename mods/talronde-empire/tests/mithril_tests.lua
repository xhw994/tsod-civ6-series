-- Tests for src/Scripts/TsoDTL_Mithril.lua (Mithril Vault Branches, keep fees, ledger table, Extreme Arena marker) against the stub engine.
-- The stubs below extend tests/stub_engine.lua locally: treasury, resources, diplomacy, units, districts, territory, wonders.
-- They prove the script logic only; whether the engine fires an event, carries a luxury into amenities or honors a command needs Lua.log from a game.

local Stub = require('stub_engine')

local real_print = print

local CIV, LEADER = 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR'
local VAULT, ARENA, SHARE = 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'RESOURCE_TSOD_TALRONDE_BRANCH_SHARE'
local ENVOY, TRADER = 'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY', 'UNIT_TRADER'
local K = {
    SHARES = 'TSOD_TALRONDE_BRANCH_SHARES', OPEN = 'TSOD_TALRONDE_BRANCH_OPEN', NATIONS = 'TSOD_TALRONDE_BRANCH_NATIONS',
    HOSTED = 'TSOD_TALRONDE_BRANCH_HOSTED', VAULTS = 'TSOD_TALRONDE_BRANCH_VAULTS', REG = 'TSOD_TALRONDE_BRANCH_REG',
    SUMMARY = 'TSOD_TALRONDE_BRANCH_SUMMARY', UNITS = 'TSOD_TALRONDE_BRANCH_UNITS', COST = 'TSOD_TALRONDE_BRANCH_COST',
    REMAINDER = 'TSOD_TALRONDE_KEEP_REMAINDER', KEEP_TURN = 'TSOD_TALRONDE_KEEP_TURN',
    ITEM_PLUS = 'TSOD_TALRONDE_KEEP_ITEM_PLUS', CAP_PLUS = 'TSOD_TALRONDE_KEEP_CAP_PLUS', RITE = 'TSOD_TALRONDE_RITE_STATE',
    LEDGER_TURN = 'TSOD_TALRONDE_LEDGER_TURN', CITY = 'TSOD_TALRONDE_BRANCH', GW = 'TSOD_TALRONDE_LEDGER_GW',
    RELIC = 'TSOD_TALRONDE_LEDGER_RELIC', ARTIFACT = 'TSOD_TALRONDE_LEDGER_ARTIFACT', COVER = 'TSOD_TALRONDE_ARENA_COVER',
}
-- Resource indexes: 0 and 1 are luxuries, 2 is strategic, 3 is the share resource, 4 and 5 are the copies of luxuries 0 and 1,
-- 6 is a luxury that has no copy resource.
local LUX_A, LUX_B, SHARE_INDEX = 0, 1, 3
local COPY_A, COPY_B, LUX_C = 4, 5, 6

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

-- A fresh world with the script loaded. opts: coverMode (the script text is loaded with ARENA_COVER_MODE true).
local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = 1 })
    print = function(...) if os.getenv('MITHRIL_TEST_LOG') then real_print(...) end end
    W.cityAt, W.territory = {}, {}
    GameInfo.Resources = Stub.info_table({
        { ResourceType = 'RESOURCE_JADE', ResourceClassType = 'RESOURCECLASS_LUXURY' },
        { ResourceType = 'RESOURCE_SILK', ResourceClassType = 'RESOURCECLASS_LUXURY' },
        { ResourceType = 'RESOURCE_IRON', ResourceClassType = 'RESOURCECLASS_STRATEGIC' },
        { ResourceType = SHARE, ResourceClassType = 'RESOURCECLASS_ARTIFACT' },
        { ResourceType = 'RESOURCE_TSOD_TALRONDE_COPY_JADE', ResourceClassType = 'RESOURCECLASS_ARTIFACT' },
        { ResourceType = 'RESOURCE_TSOD_TALRONDE_COPY_SILK', ResourceClassType = 'RESOURCECLASS_ARTIFACT' },
        { ResourceType = 'RESOURCE_TSOD_CE_POTION', ResourceClassType = 'RESOURCECLASS_LUXURY' },
    }, 'ResourceType')
    GameInfo.Districts = Stub.info_table({ { DistrictType = 'DISTRICT_CAMPUS' }, { DistrictType = VAULT } }, 'DistrictType')
    GameInfo.Buildings = Stub.info_table({
        { BuildingType = 'BUILDING_MONUMENT', IsWonder = false }, { BuildingType = 'BUILDING_PYRAMIDS', IsWonder = true },
        { BuildingType = 'BUILDING_COLOSSUS', IsWonder = true }, { BuildingType = 'BUILDING_ORACLE', IsWonder = 1 },
        { BuildingType = ARENA, IsWonder = false, RegionalRange = 6 },
    }, 'BuildingType')
    GameInfo.Units = Stub.info_table({ { UnitType = ENVOY }, { UnitType = TRADER }, { UnitType = 'UNIT_BUILDER' } }, 'UnitType')
    Map.GetPlotDistance = function(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
    Map.GetPlotXYWithRangeCheck = function(x, y, dx, dy, range)
        if math.max(math.abs(dx), math.abs(dy)) > range then return nil end
        return Map.GetPlot(x + dx, y + dy)
    end
    local plotOf = Map.GetPlot
    Map.GetPlot = function(x, y)
        local plot = plotOf(x, y)
        if plot ~= nil and plot.IsNaturalWonder == nil then
            function plot:IsNaturalWonder() return self.feature ~= nil end
            function plot:GetFeatureType() return self.feature or -1 end
            function plot:IsWater() return self.water == true end
            function plot:IsMountain() return self.mountain == true end
            function plot:IsImpassable() return self.impassable == true end
            function plot:IsCity() return W.cityAt[self.x .. ',' .. self.y] ~= nil end
            function plot:GetUnitCount()
                local count = 0
                for _, owner in pairs(W.players) do
                    for _, unit in ipairs(owner.units or {}) do
                        if unit.x == self.x and unit.y == self.y then count = count + 1 end
                    end
                end
                return count
            end
        end
        return plot
    end
    Cities = { GetPlotPurchaseCity = function(a, b)
        local plot = b ~= nil and Map.GetPlot(a, b) or Map.GetPlotByIndex(a)
        return plot ~= nil and W.territory[plot.index] or nil
    end }
    CityManager = { GetCityAt = function(x, y) return W.cityAt[x .. ',' .. y] end }
    -- RequestOperation is the route the AI envoy tries first; MoveUnit is the fallback.
    UnitOperationTypes = { MOVE_TO = 'MOVE_TO', PARAM_X = 'X', PARAM_Y = 'Y' }
    UnitManager = {
        FinishMoves = function(unit) unit.finished = true end,
        MoveUnit = function(unit, x, y) unit.moved = { x, y } end,
        RequestOperation = function(unit, operation, params) unit.ordered = { operation = operation, x = params.X, y = params.Y } end,
    }
    local source = read('src/Scripts/TsoDTL_Mithril.lua')
    if opts.coverMode then
        local replaced, count = source:gsub('local ARENA_COVER_MODE = false', 'local ARENA_COVER_MODE = true')
        assert(count == 1, 'ARENA_COVER_MODE switch not found')
        source = replaced
    end
    W.source = source
    W.load = function() return assert(load(source, '=TsoDTL_Mithril.lua'))() end
    W.Mithril = W.load()
    return W
end

-- Adds a player with a treasury, resource stockpile, diplomacy, units and districts. opts: human, gold, civ, war (set of player ids), barbarian.
local function add_player(W, id, opts)
    opts = opts or {}
    local p = W.player(id, opts.civ or CIV, LEADER, { human = opts.human })
    p.gold, p.stock, p.war, p.units, p.districts = opts.gold or 0, {}, opts.war or {}, {}, {}
    function p:IsBarbarian() return opts.barbarian == true end
    function p:GetTreasury()
        return { GetGoldBalance = function() return p.gold end, ChangeGoldBalance = function(_, delta) p.gold = p.gold + delta end }
    end
    function p:GetResources()
        return {
            GetResourceAmount = function(_, index) return p.stock[index] or 0 end,
            ChangeResourceAmount = function(_, index, delta) p.stock[index] = (p.stock[index] or 0) + delta end,
        }
    end
    function p:GetDiplomacy() return { IsAtWarWith = function(_, other) return p.war[other] == true end } end
    function p:GetUnits()
        return {
            Members = function() return ipairs(p.units) end,
            FindID = function(_, unitID) for _, unit in ipairs(p.units) do if unit.id == unitID then return unit end end end,
        }
    end
    function p:GetDistricts() return { Members = function() return ipairs(p.districts) end } end
    local base = p.GetCities
    function p:GetCities()
        local c = base(self)
        function c:FindID(cityID) for _, city in ipairs(p.cities) do if city.id == cityID then return city end end end
        return c
    end
    return p
end

local function foreign(W, id, opts)
    opts = opts or {}
    opts.civ = opts.civ or 'CIVILIZATION_ROME'
    return add_player(W, id, opts)
end

-- Adds a city; its centre plot belongs to it. opts: wonders (building indexes), stock for the foreign player is set on the player.
local function add_city(W, player, id, x, y, opts)
    opts = opts or {}
    local c = W.city(player, id, x, y)
    c.buildings = {}
    for _, index in ipairs(opts.buildings or {}) do c.buildings[index] = true end
    function c:GetBuildings() return { HasBuilding = function(_, index) return self.buildings[index] == true end } end
    W.cityAt[x .. ',' .. y] = c
    local plot = Map.GetPlot(x, y)
    plot.owner = player.id
    W.territory[plot.index] = c
    return c
end

-- Gives a city a plot of its territory; feature makes it a Natural Wonder plot.
local function give_plot(W, city, x, y, feature)
    local plot = Map.GetPlot(x, y)
    plot.owner = city.owner.id
    plot.feature = feature
    W.territory[plot.index] = city
    return plot
end

-- Moves a city to another player the way a conquest does; newID mimics the new id the engine may assign.
local function transfer(W, city, newOwner, newID)
    local list = city.owner.cities
    for i, other in ipairs(list) do if other == city then table.remove(list, i) break end end
    city.owner, city.id = newOwner, newID or city.id
    table.insert(newOwner.cities, city)
    Map.GetPlot(city.x, city.y).owner = newOwner.id
end

local function destroy(W, city)
    local list = city.owner.cities
    for i, other in ipairs(list) do if other == city then table.remove(list, i) break end end
    W.cityAt[city.x .. ',' .. city.y] = nil
    W.territory[Map.GetPlot(city.x, city.y).index] = nil
end

local function add_unit(player, id, typeName, x, y)
    local unit = { id = id, x = x, y = y, type = GameInfo.Units[typeName].Index }
    function unit:GetID() return self.id end
    function unit:GetType() return self.type end
    function unit:GetX() return self.x end
    function unit:GetY() return self.y end
    table.insert(player.units, unit)
    return unit
end

-- Adds completed (or unfinished) Mithril Vaults.
local function add_vaults(player, count, complete)
    for _ = 1, count do
        local district = { type = GameInfo.Districts[VAULT].Index, done = complete ~= false }
        function district:GetType() return self.type end
        function district:IsComplete() return self.done end
        table.insert(player.districts, district)
    end
end

local function num(object, key) return object:GetProperty(key) or 0 end

local function turn(W, playerID, n)
    W.turn = n
    W.fire('GameEvents.PlayerTurnStarted', playerID)
end

-- Talronde player 0 with two Vaults and 500 Gold, a foreign player 5 with a city at (3,3) and an envoy standing in it.
local function standard(opts)
    opts = opts or {}
    local W = world(opts)
    local me = add_player(W, 0, { human = true, gold = 500 })
    add_vaults(me, opts.vaults or 2)
    local host = foreign(W, 5)
    local city = add_city(W, host, 1, 3, 3, { buildings = opts.buildings })
    local envoy = add_unit(me, 10, ENVOY, 3, 3)
    return W, me, host, city, envoy
end

-- ---------------------------------------------------------------- keep fee

test('KeepFee: items worth 1 add up to the ceiling, then stay there', function()
    local W = world()
    local fee = W.Mithril.KeepFee
    for count, want in pairs({ [0] = 0, [1] = 1, [2] = 2, [3] = 3, [4] = 4, [5] = 4, [9] = 4 }) do
        check_eq(fee({ gw = count }), want, count .. ' Great Works')
    end
end)

test('KeepFee: values are the fixed gold per item and mixed items add by value', function()
    local fee = world().Mithril.KeepFee
    check_eq(fee({ ww = 1 }), 2, 'one World Wonder')
    check_eq(fee({ nw = 1 }), 2, 'one Natural Wonder')
    check_eq(fee({ relic = 1 }), 2, 'one Relic')
    check_eq(fee({ artifact = 1 }), 1, 'one Artifact')
    check_eq(fee({ ww = 1, gw = 1 }), 3, 'a wonder and a Great Work')
    check_eq(fee({ ww = 1, nw = 1, relic = 1, artifact = 1, gw = 1 }), 4, 'seven gold of items hit the ceiling of 4')
end)

test('KeepFee: items sort high to low and fall into tiers of four that weigh 1, 0.5 and 0.25 (ceiling lifted)', function()
    local fee = world().Mithril.KeepFee
    check_eq(fee({ gw = 6 }, 0, 10), 5, '4 + 2 x 0.5')
    check_eq(fee({ gw = 9 }, 0, 10), 6.25, '4 + 4 x 0.5 + 1 x 0.25')
    check_eq(fee({ gw = 13 }, 0, 10), 7.25, 'the last weight repeats for later tiers')
    check_eq(fee({ ww = 1, gw = 4 }, 0, 10), 5.5, 'the high item sits in the first tier: 2 + 1 + 1 + 1 + 0.5')
end)

test('KeepFee: the Andar bonuses add to each item and to the ceiling; nil is 0', function()
    local fee = world().Mithril.KeepFee
    check_eq(fee({ gw = 1 }, 0.5, 2), 1.5, 'one item gains 0.5')
    check_eq(fee({ gw = 4 }, 0.5, 2), 6, 'four items of 1.5 reach the raised ceiling of 6')
    check_eq(fee({ gw = 5 }, 0.5, 2), 6, 'the fifth item would give 6.75, held at 6')
    check_eq(fee({ gw = 4 }, nil, nil), 4, 'nil bonuses')
    check_eq(fee({ gw = 4 }, 0, 0), 4, 'zero bonuses')
    check_eq(fee({}, 0.5, 2), 0, 'no items, no fee: the bonus is per item')
    check_eq(fee({ gw = 2 }, 0.5, 0), 3, 'the item bonus alone, ceiling unchanged')
end)

test('KeepFee: a count that is not a plain number is read as none', function()
    local fee = world().Mithril.KeepFee
    check_eq(fee({ gw = 'x', ww = -3, relic = nil }), 0, 'text, negative, missing')
    check_eq(fee({ gw = 2.9 }), 2, 'a fraction is cut')
end)

-- ---------------------------------------------------------------- items of a city

test('items: wonders, Natural Wonders and the ledger table feed the counts', function()
    local W = world()
    local host = foreign(W, 5)
    local idx = GameInfo.Buildings
    local city = add_city(W, host, 1, 5, 5, { buildings = { idx.BUILDING_PYRAMIDS.Index, idx.BUILDING_ORACLE.Index, idx.BUILDING_MONUMENT.Index } })
    give_plot(W, city, 6, 5, 40)
    give_plot(W, city, 7, 5, 40)                  -- the same Natural Wonder on a second plot counts once
    give_plot(W, city, 5, 7, 41)
    local other = add_city(W, host, 2, 12 - 1, 11)
    give_plot(W, other, 6, 6, 42)                 -- inside the radius of the first city but held by the other one
    city:SetProperty(K.GW, 3)
    city:SetProperty(K.RELIC, 2)
    city:SetProperty(K.ARTIFACT, 1)
    local counts = W.Mithril.CityCounts(city)
    check_eq(counts.ww, 2, 'two wonders, the Monument is not one')
    check_eq(counts.nw, 2, 'two Natural Wonders')
    check_eq(counts.gw, 3, 'Great Works from the table')
    check_eq(counts.relic, 2, 'Relics from the table')
    check_eq(counts.artifact, 1, 'Artifacts from the table')
end)

test('items: a city with nothing has zero counts', function()
    local W = world()
    local city = add_city(W, foreign(W, 5), 1, 5, 5)
    local counts = W.Mithril.CityCounts(city)
    check(counts.ww == 0 and counts.nw == 0 and counts.gw == 0 and counts.relic == 0 and counts.artifact == 0, 'all zero')
end)

-- ---------------------------------------------------------------- shares

test('shares: completed Vaults make shares, an unfinished one does not, and the hidden resource follows', function()
    local W = world()
    local me = add_player(W, 0, { human = true })
    add_vaults(me, 3)
    add_vaults(me, 1, false)
    turn(W, 0, 2)
    check_eq(num(me, K.VAULTS), 3, 'completed Vaults')
    check_eq(num(me, K.SHARES), 3, 'shares')
    check_eq(me.stock[SHARE_INDEX], 3, 'stockpile of the share resource')
    add_vaults(me, 1)
    W.fire('GameEvents.OnDistrictConstructed', 0)
    check_eq(num(me, K.SHARES), 4, 'a new Vault adds a share at once')
    check_eq(me.stock[SHARE_INDEX], 4, 'stockpile follows')
end)

test('shares: repeating the turn hook does not move the stockpile', function()
    local W = world()
    local me = add_player(W, 0, { human = true })
    add_vaults(me, 2)
    for _ = 1, 3 do turn(W, 0, 2) end
    check_eq(me.stock[SHARE_INDEX], 2, 'still 2 after three runs')
    check_eq(num(me, K.SHARES), 2, 'property')
end)

test('shares: opening a branch spends one, closing returns it', function()
    local W, me, host, city, envoy = standard()
    turn(W, 0, 2)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    check_eq(num(me, K.SHARES), 1, 'one share left')
    check_eq(me.stock[SHARE_INDEX], 1, 'stockpile left')
    check_eq(num(me, K.OPEN), 1, 'open count')
    destroy(W, city)
    W.fire('Events.CityRemovedFromMap', 5, 1)
    check_eq(num(me, K.SHARES), 2, 'share back')
    check_eq(num(me, K.OPEN), 0, 'no open branch')
end)

test('shares: a Vault lost while branches are open never makes shares negative', function()
    local W, me = standard({ vaults = 2 })
    turn(W, 0, 2)
    local hostA = foreign(W, 6)
    add_city(W, hostA, 1, 8, 8)
    local second = add_unit(me, 11, ENVOY, 8, 8)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'first')
    check_eq(W.Mithril.OpenBranch(0, 11), 'OK', 'second')
    table.remove(me.districts, 1)
    W.fire('GameEvents.OnDistrictConstructed', 0)
    check_eq(num(me, K.SHARES), 0, 'clamped at 0')
    check_eq(num(me, K.OPEN), 2, 'the branches stay')
end)

-- ---------------------------------------------------------------- opening a branch

test('open: the branch costs gold, registers the city and sets the aggregates', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    check_eq(me.gold, 400, 'C_BRANCH_OPEN is 100')
    check_eq(city:GetProperty(K.CITY), 0, 'the city carries the Talronde player id')
    check_eq(num(me, K.OPEN), 1, 'branches open')
    check_eq(num(me, K.NATIONS), 1, 'nations')
    check_eq(num(host, K.HOSTED), 1, 'branches the foreign player hosts')
    check_eq(me:GetProperty(K.REG), '5:1:3:3:-1', 'registry entry: owner:city:x:y:luxury')
    check(Map.GetPlot(3, 3) ~= nil and me.units[1].finished == true, 'the envoy spends its moves')
    check_eq(num(me, K.COST), 100, 'the cost is published for the UI')
end)

test('open: each refusal returns its code and changes nothing', function()
    local W, me, host, city, envoy = standard()
    turn(W, 0, 2)
    local function untouched(label)
        check_eq(me.gold, 500, label .. ': gold')
        check_eq(num(me, K.OPEN), 0, label .. ': open count')
        check_eq(city:GetProperty(K.CITY), nil, label .. ': city')
    end
    check_eq(W.Mithril.OpenBranch(5, 10), 'NOT_TALRONDE', 'foreign sender')
    check_eq(W.Mithril.OpenBranch(0, 99), 'NO_UNIT', 'unknown unit')
    check_eq(W.Mithril.OpenBranch(0, nil), 'NO_UNIT', 'no unit')
    local trader = add_unit(me, 12, TRADER, 3, 3)
    check_eq(W.Mithril.OpenBranch(0, 12), 'NOT_ENVOY', 'unit not on the whitelist')
    local lost = add_unit(me, 13, ENVOY, 9, 9)
    check_eq(W.Mithril.OpenBranch(0, 13), 'NOT_FOREIGN', 'no city here')
    me.war[5] = true
    check_eq(W.Mithril.OpenBranch(0, 10), 'AT_WAR', 'at war with the host')
    me.war[5] = nil
    host.war[0] = true
    check_eq(W.Mithril.OpenBranch(0, 10), 'AT_WAR', 'the host is at war with Talronde')
    host.war[0] = nil
    untouched('before any success')
    me.gold = 99
    check_eq(W.Mithril.OpenBranch(0, 10), 'NO_GOLD', 'one gold short')
    me.gold = 500
    me.districts = {}
    check_eq(W.Mithril.OpenBranch(0, 10), 'NO_SHARE', 'no Vault, no share')
    untouched('after refusals')
end)

test('open: an own city, another Talronde city and a barbarian camp are not foreign', function()
    local W, me, host = standard()
    turn(W, 0, 2)
    local ownCity = add_city(W, me, 1, 7, 7)
    add_unit(me, 14, ENVOY, 7, 7)
    check_eq(W.Mithril.OpenBranch(0, 14), 'NOT_FOREIGN', 'own city')
    local ally = add_player(W, 1, { gold = 0 })
    add_city(W, ally, 1, 8, 2)
    add_unit(me, 15, ENVOY, 8, 2)
    check_eq(W.Mithril.OpenBranch(0, 15), 'NOT_FOREIGN', 'another Talronde player')
    local camp = foreign(W, 63, { barbarian = true })
    add_city(W, camp, 1, 2, 8)
    add_unit(me, 16, ENVOY, 2, 8)
    check_eq(W.Mithril.OpenBranch(0, 16), 'NOT_FOREIGN', 'barbarians')
end)

test('open: one branch per city; a second city of the same nation and a second Talronde player each work', function()
    local W, me, host, city = standard({ vaults = 3 })
    local other = add_player(W, 1, { human = false, gold = 300 })
    add_vaults(other, 1)
    turn(W, 0, 2)
    turn(W, 1, 2)
    local second = add_city(W, host, 2, 9, 9)
    add_unit(me, 11, ENVOY, 9, 9)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'first city')
    check_eq(W.Mithril.OpenBranch(0, 10), 'HAS_BRANCH', 'same city again')
    check_eq(W.Mithril.OpenBranch(0, 11), 'OK', 'second city of the same nation')
    add_unit(other, 20, ENVOY, 3, 3)
    check_eq(W.Mithril.OpenBranch(1, 20), 'HAS_BRANCH', 'another Talronde player in a city that already has one')
    check_eq(num(host, K.HOSTED), 2, 'hosted count')
    check_eq(num(me, K.NATIONS), 1, 'still one nation')
    check_eq(num(me, K.OPEN), 2, 'two branches')
end)

test('open: the whitelist takes a unit type at run time and lists it for the UI', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    check_eq(me:GetProperty(K.UNITS), ';' .. ENVOY .. ';', 'default list, ";" around every name')
    local trader = add_unit(me, 12, TRADER, 3, 3)
    check_eq(W.Mithril.OpenBranch(0, 12), 'NOT_ENVOY', 'before')
    check_eq(W.fire('GameEvents.TSOD_TALRONDE_ADD_BRANCH_UNIT', TRADER), 1, 'one handler listens')
    local listed = ';' .. TRADER .. ';' .. ENVOY .. ';'      -- names in alphabetical order
    check_eq(me:GetProperty(K.UNITS), listed, 'list after the append')
    check_eq(W.Mithril.OpenBranch(0, 12), 'OK', 'after')
    W.fire('GameEvents.TSOD_TALRONDE_ADD_BRANCH_UNIT', 42)
    W.fire('GameEvents.TSOD_TALRONDE_ADD_BRANCH_UNIT', '')
    check_eq(me:GetProperty(K.UNITS), listed, 'bad arguments change nothing')
end)

test('open: the command event runs the same path', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    W.fire('GameEvents.TSOD_TALRONDE_OPEN_BRANCH', 0, 10, {})
    check_eq(city:GetProperty(K.CITY), 0, 'opened through the event')
end)

-- ---------------------------------------------------------------- luxury copy

local function held(player, index) return player.stock[index] or 0 end

-- Captures what the script prints for the rest of the test; the next world() silences print again.
local function capture_log()
    local lines = {}
    print = function(...) table.insert(lines, table.concat({ ... }, ' ')) end
    return lines
end

local function count_lines(lines, pattern)
    local n = 0
    for _, line in ipairs(lines) do if line:find(pattern, 1, true) then n = n + 1 end end
    return n
end

test('luxury: the copy of a type the host has and Talronde lacks is granted, never the luxury itself', function()
    local W, me, host, city = standard({ vaults = 3 })
    turn(W, 0, 2)
    host.stock[LUX_A], host.stock[LUX_B] = 1, 1
    me.stock[LUX_A] = 2
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    check_eq(held(me, COPY_B), 1, 'the copy of B, which Talronde lacked')
    check_eq(held(me, COPY_A), 0, 'no copy of A')
    check_eq(me.stock[LUX_B], nil, 'the real B is never granted')
    check_eq(me.stock[LUX_A], 2, 'the real A untouched')
    check_eq(me:GetProperty(K.REG), '5:1:3:3:' .. COPY_B, 'the registry holds the copy resource index')
end)

test('luxury: with every type held, the one Talronde holds least is copied; a held copy counts as held', function()
    local W, me, host, city = standard({ vaults = 3 })
    turn(W, 0, 2)
    host.stock[LUX_A], host.stock[LUX_B] = 1, 1
    me.stock[LUX_A] = 2
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    local second = add_city(W, host, 2, 9, 9)
    add_unit(me, 11, ENVOY, 9, 9)
    check_eq(W.Mithril.OpenBranch(0, 11), 'OK', 'second')
    check_eq(held(me, COPY_B), 2, 'B (copy 1) is held less than A (real 2): taken again')
    check_eq(held(me, COPY_A), 0, 'no copy of A')
    local third = add_city(W, host, 3, 3, 9)
    add_unit(me, 12, ENVOY, 3, 9)
    check_eq(W.Mithril.OpenBranch(0, 12), 'OK', 'third')
    check_eq(held(me, COPY_A), 1, 'with A at 2 and B at 2 the lower index wins')
    check_eq(held(me, COPY_B), 2, 'B stays')
end)

test('luxury: a host with no luxury gives none, and strategic resources are never copied', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    host.stock[2] = 4
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    check(me.stock[0] == nil and me.stock[1] == nil and me.stock[2] == nil, 'nothing copied')
    check_eq(held(me, COPY_A) + held(me, COPY_B), 0, 'no copy either')
    check_eq(me:GetProperty(K.REG), '5:1:3:3:-1', 'registry marks no luxury')
end)

test('luxury: a luxury with no copy resource is skipped and logged once', function()
    local W, me, host, city = standard({ vaults = 3 })
    turn(W, 0, 2)
    local lines = capture_log()
    host.stock[LUX_C] = 1
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    check_eq(me:GetProperty(K.REG), '5:1:3:3:-1', 'nothing to copy')
    check_eq(me.stock[LUX_C], nil, 'the luxury itself is never granted')
    check_eq(count_lines(lines, 'no copy resource for RESOURCE_TSOD_CE_POTION'), 1, 'logged')
    add_city(W, host, 2, 9, 9)
    add_unit(me, 11, ENVOY, 9, 9)
    host.stock[LUX_B] = 1
    check_eq(W.Mithril.OpenBranch(0, 11), 'OK', 'second')
    check_eq(held(me, COPY_B), 1, 'the type that has a copy is taken')
    check_eq(count_lines(lines, 'no copy resource for RESOURCE_TSOD_CE_POTION'), 1, 'not logged again')
end)

test('luxury: closing a branch takes the copy back, and only once; real luxuries stay', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    host.stock[LUX_A] = 1
    me.stock[LUX_B] = 1
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    check_eq(held(me, COPY_A), 1, 'copy in')
    destroy(W, city)
    W.fire('Events.CityRemovedFromMap', 5, 1)
    check_eq(held(me, COPY_A), 0, 'copy out')
    W.fire('Events.CityRemovedFromMap', 5, 1)
    turn(W, 0, 3)
    check_eq(held(me, COPY_A), 0, 'not taken twice')
    check_eq(me.stock[LUX_B], 1, 'the real luxury is untouched')
    check_eq(me.stock[LUX_A], nil, 'no real luxury of the host appears')
end)

test('luxury: the copy stockpile is rechecked from the registry every turn', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    host.stock[LUX_A] = 1
    me.stock[LUX_A] = 2
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    me.stock[COPY_A] = 0
    turn(W, 0, 3)
    check_eq(me.stock[COPY_A], 1, 'a lost copy comes back')
    me.stock[COPY_A] = 3
    turn(W, 0, 4)
    check_eq(me.stock[COPY_A], 1, 'extra copies are taken away')
    check_eq(me.stock[LUX_A], 2, 'the real luxury is never changed')
end)

test('luxury: a registry index that is not a copy resource is never granted or taken', function()
    local W, me, host, city = standard()
    city:SetProperty(K.CITY, 0)
    me:SetProperty(K.REG, '5:1:3:3:' .. LUX_A)
    me.stock[LUX_A] = 1
    turn(W, 0, 2)
    check_eq(num(me, K.OPEN), 1, 'the branch is kept')
    check_eq(me.stock[LUX_A], 1, 'the real luxury stays through a turn')
    destroy(W, city)
    W.fire('Events.CityRemovedFromMap', 5, 1)
    check_eq(num(me, K.OPEN), 0, 'closed')
    check_eq(me.stock[LUX_A], 1, 'the real luxury stays through the closing')
end)

test('luxury: the copy of a luxury is found by name, so the order of the rows does not matter', function()
    local W = world()
    local rows = {
        { ResourceType = 'RESOURCE_TSOD_TALRONDE_COPY_SILK', ResourceClassType = 'RESOURCECLASS_ARTIFACT' },
        { ResourceType = 'RESOURCE_SILK', ResourceClassType = 'RESOURCECLASS_LUXURY' },
        { ResourceType = SHARE, ResourceClassType = 'RESOURCECLASS_ARTIFACT' },
    }
    GameInfo.Resources = Stub.info_table(rows, 'ResourceType')
    W.Mithril = W.load()
    local me = add_player(W, 0, { human = true, gold = 500 })
    add_vaults(me, 1)
    local host = foreign(W, 5)
    add_city(W, host, 1, 3, 3)
    add_unit(me, 10, ENVOY, 3, 3)
    turn(W, 0, 2)
    host.stock[1] = 1
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    check_eq(me.stock[0], 1, 'the copy at index 0')
    check_eq(me.stock[1], nil, 'the luxury at index 1 untouched')
    check_eq(me:GetProperty(K.REG), '5:1:3:3:0', 'registry')
end)

-- ---------------------------------------------------------------- settlement

test('settle: the branch pays its keep fee once per turn', function()
    local W, me, host, city = standard({ buildings = { 1, 2 } })
    turn(W, 0, 2)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    local before = me.gold
    turn(W, 0, 3)
    check_eq(me.gold - before, 4, 'two wonders = 4, the ceiling')
    W.fire('GameEvents.PlayerTurnStarted', 0)
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(me.gold - before, 4, 'the same turn again pays nothing more')
    turn(W, 0, 4)
    check_eq(me.gold - before, 8, 'next turn pays again')
end)

test('settle: fractions wait as thousandths and are paid in whole gold', function()
    local W, me, host, city = standard()
    me:SetProperty(K.ITEM_PLUS, 0.5)
    me:SetProperty(K.CAP_PLUS, 2)
    city:SetProperty(K.GW, 1)
    turn(W, 0, 2)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'open')
    local before = me.gold
    turn(W, 0, 3)
    check_eq(me.gold - before, 1, '1.5 pays 1')
    check_eq(me:GetProperty(K.REMAINDER), 500, 'half a gold waits')
    turn(W, 0, 4)
    check_eq(me.gold - before, 3, '1.5 + 1.5 = 3 after two turns')
    check_eq(me:GetProperty(K.REMAINDER), 0, 'nothing left over')
    check(me:GetProperty(K.SUMMARY):find('^5,1,0,1500,0,0,1,0,0$') ~= nil, 'summary entry carries the fee in thousandths: ' .. tostring(me:GetProperty(K.SUMMARY)))
end)

test('settle: a reload of the script on the same turn pays nothing more', function()
    local W, me, host, city = standard({ buildings = { 1 } })
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    turn(W, 0, 3)
    local gold, shares, registry = me.gold, num(me, K.SHARES), me:GetProperty(K.REG)
    local again = W.load()
    again.ProcessTurn(0)
    check_eq(me.gold, gold, 'gold')
    check_eq(num(me, K.SHARES), shares, 'shares')
    check_eq(me:GetProperty(K.REG), registry, 'registry')
    check_eq(me.stock[SHARE_INDEX], shares, 'stockpile')
    check_eq(num(me, K.OPEN), 1, 'open count')
end)

test('settle: war with the host and the Coming-of-Age Ceremony pause the fee; the branch and its share stay', function()
    local W, me, host, city = standard({ buildings = { 1 } })
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    local before = me.gold
    me.war[5] = true
    turn(W, 0, 3)
    check_eq(me.gold, before, 'war: no fee')
    check(me:GetProperty(K.SUMMARY):find('^5,1,1,') ~= nil, 'summary state 1 (war): ' .. tostring(me:GetProperty(K.SUMMARY)))
    check_eq(num(me, K.OPEN), 1, 'the branch stays open')
    me.war[5] = nil
    me:SetProperty(K.RITE, 1)
    turn(W, 0, 4)
    check_eq(me.gold, before, 'rite: no fee')
    check(me:GetProperty(K.SUMMARY):find('^5,1,2,') ~= nil, 'summary state 2 (rite)')
    me:SetProperty(K.RITE, 0)
    turn(W, 0, 5)
    check_eq(me.gold - before, 2, 'fee resumes when both end')
    check(me:GetProperty(K.SUMMARY):find('^5,1,0,') ~= nil, 'summary state 0 (active)')
    check_eq(num(me, K.SHARES), 1, 'the share was never returned')
end)

test('settle: ledger values sent by the UI change the next fee, and overwrite rather than add', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    local before = me.gold
    W.fire('GameEvents.TSOD_TALRONDE_SYNC_LEDGER', 0, { CityOwner = 5, CityID = 1, GW = 3, Relic = 0, Artifact = 0 })
    turn(W, 0, 3)
    check_eq(me.gold - before, 3, 'three Great Works')
    W.fire('GameEvents.TSOD_TALRONDE_SYNC_LEDGER', 0, { CityOwner = 5, CityID = 1, GW = 2, Relic = 0, Artifact = 0 })
    turn(W, 0, 4)
    check_eq(me.gold - before, 5, 'the same city sent again with 2: 3 + 2')
end)

-- ---------------------------------------------------------------- closing and moving branches

test('close: a city destroyed closes its branch and clears the host mark', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    destroy(W, city)
    W.fire('Events.CityRemovedFromMap', 5, 1)
    check_eq(num(me, K.OPEN), 0, 'no branch')
    check_eq(me:GetProperty(K.REG), '', 'registry empty')
    check_eq(me:GetProperty(K.SUMMARY), '', 'summary empty')
    check_eq(num(host, K.HOSTED), 0, 'host mark cleared')
    check_eq(num(me, K.NATIONS), 0, 'no nation')
end)

test('close: a city taken by Talronde closes the branch and clears the city mark', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    transfer(W, city, me, 7)
    W.fire('GameEvents.CityConquered', 0, 5, 3, 3)
    check_eq(num(me, K.OPEN), 0, 'closed')
    check_eq(city:GetProperty(K.CITY), nil, 'city mark cleared')
    check_eq(num(host, K.HOSTED), 0, 'old host cleared')
    check_eq(num(me, K.SHARES), 2, 'share returned')
end)

test('close: a third player taking the city keeps the branch under the new owner, whatever the new id', function()
    local W, me, host, city = standard()
    local third = foreign(W, 6)
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    transfer(W, city, third, 33)
    W.fire('GameEvents.CityConquered', 6, 5, 3, 3)
    check_eq(num(me, K.OPEN), 1, 'still open')
    check_eq(me:GetProperty(K.REG), '6:33:3:3:-1', 'registry follows the city')
    check_eq(num(host, K.HOSTED), 0, 'former host cleared')
    check_eq(num(third, K.HOSTED), 1, 'new host marked')
    check(me:GetProperty(K.SUMMARY):find('^6,33,') ~= nil, 'summary names the new owner')
    check_eq(city:GetProperty(K.CITY), 0, 'city mark stays')
end)

test('close: a third player at war with Talronde pauses the fee of the taken city', function()
    local W, me, host, city = standard({ buildings = { 1 } })
    local third = foreign(W, 6)
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    transfer(W, city, third, 33)
    me.war[6] = true
    local before = me.gold
    turn(W, 0, 3)
    check_eq(me.gold, before, 'no fee while at war with the new owner')
    me.war[6] = nil
    turn(W, 0, 4)
    check_eq(me.gold - before, 2, 'fee resumes in peace')
end)

test('close: CityTransfered alone closes the branch of a city Talronde took and moves the one a third player took', function()
    local W, me, host, city = standard()
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    transfer(W, city, me, 7)
    W.fire('Events.CityTransfered', 0, 7)
    check_eq(num(me, K.OPEN), 0, 'closed')
    check_eq(num(me, K.SHARES), 2, 'share returned')
    local W2, me2, host2, city2 = standard()
    local third = foreign(W2, 6)
    turn(W2, 0, 2)
    W2.Mithril.OpenBranch(0, 10)
    transfer(W2, city2, third, 33)
    W2.fire('Events.CityTransfered', 6, 33)
    check_eq(me2:GetProperty(K.REG), '6:33:3:3:-1', 'registry follows the city')
    check_eq(num(third, K.HOSTED), 1, 'new host marked')
    check_eq(num(host2, K.HOSTED), 0, 'former host cleared')
end)

test('close: the second event of a turn changes nothing: shares, copies, gold, registry and fee timers', function()
    local orders = { { 'GameEvents.CityConquered', 'Events.CityTransfered' }, { 'Events.CityTransfered', 'GameEvents.CityConquered' } }
    local function copy(tbl)
        local out = {}
        for key, value in pairs(tbl) do out[key] = value end
        return out
    end
    local function same(tbl, before, message)
        for key, value in pairs(before) do check_eq(tbl[key], value, message .. ' ' .. tostring(key)) end
        for key in pairs(tbl) do check(before[key] ~= nil, message .. ' gained ' .. tostring(key)) end
    end
    -- by: the branch owner itself, a second Talronde player (rival) or a third nation (third)
    for _, case in ipairs({ { by = 'talronde' }, { by = 'rival' }, { by = 'third' }, { by = 'third', wiped = true }, { by = 'talronde', wiped = true },
        { by = 'rival', wiped = true } }) do
        for _, order in ipairs(orders) do
            local label = case.by .. (case.wiped and ', properties wiped, ' or ', ') .. order[1] .. ' first'
            local W, me, host, city = standard()
            local third, rival = foreign(W, 6), add_player(W, 1)
            host.stock[LUX_A] = 1
            turn(W, 0, 2)
            W.Mithril.OpenBranch(0, 10)
            check_eq(me.stock[COPY_A], 1, label .. ': the branch brought a copy')
            transfer(W, city, ({ talronde = me, rival = rival, third = third })[case.by], 33)
            if case.wiped then city.props = {} end
            W.fire(order[1], 0, 33)
            local kept = case.by == 'third' and 1 or 0
            check_eq(num(me, K.OPEN), kept, label .. ': branches')
            check_eq(me.stock[COPY_A], kept, label .. ': copies')
            check_eq(num(me, K.SHARES), 2 - kept, label .. ': shares')
            local props, stock, gold, cityProps, hostProps, thirdProps = copy(me.props), copy(me.stock), me.gold, copy(city.props), copy(host.props), copy(third.props)
            local rivalProps = copy(rival.props)
            W.fire(order[2], 0, 33)
            same(me.props, props, label .. ': player')
            same(me.stock, stock, label .. ': resources')
            check_eq(me.gold, gold, label .. ': gold')
            same(city.props, cityProps, label .. ': city')
            same(host.props, hostProps, label .. ': former host')
            same(third.props, thirdProps, label .. ': new host')
            same(rival.props, rivalProps, label .. ': second Talronde player')
        end
    end
end)

test('close: a second Talronde player taking a branch city closes that branch and keeps its own', function()
    local W, me, host, city = standard()
    local rival = add_player(W, 1, { gold = 500 })
    add_vaults(rival, 1)
    add_city(W, host, 2, 8, 8)
    add_unit(rival, 20, ENVOY, 8, 8)
    host.stock[LUX_A] = 1
    turn(W, 0, 2)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'branch of player 0')
    check_eq(W.Mithril.OpenBranch(1, 20), 'OK', 'branch of player 1')
    check_eq(num(host, K.HOSTED), 2, 'the host has both')
    transfer(W, city, rival, 33)
    local gold = me.gold
    turn(W, 0, 3)                                               -- no city event: the turn start closes it too
    check_eq(num(me, K.OPEN), 0, 'closed')
    check_eq(me:GetProperty(K.REG), '', 'registry empty')
    check_eq(num(me, K.SHARES), 2, 'share returned')
    check_eq(me.stock[COPY_A], 0, 'copy taken back')
    check_eq(me.gold, gold, 'no fee from the closed branch')
    check_eq(city:GetProperty(K.CITY), nil, 'city mark cleared')
    check_eq(num(rival, K.OPEN), 1, 'the other branch stays')
    check_eq(rival.stock[COPY_A], 1, 'with its copy')
    check_eq(num(host, K.HOSTED), 1, 'the host has one branch left')
end)

test('close: each city change handler logs the event that brought it', function()
    local W = standard()
    local lines = {}
    print = function(line) table.insert(lines, line) end
    for _, name in ipairs({ 'GameEvents.CityConquered', 'Events.CityRemovedFromMap', 'Events.CityTransfered' }) do W.fire(name) end
    check_eq(#lines, 3, 'one line per event')
    for index, source in ipairs({ 'CityConquered', 'CityRemovedFromMap', 'CityTransfered' }) do
        check(tostring(lines[index]):find('[TsoDTL] Mithril: city change via ' .. source .. ':', 1, true) ~= nil, tostring(lines[index]))
    end
end)

test('close: two Talronde players hosted by one nation keep the host count right when one closes', function()
    local W, me, host = standard({ vaults = 2 })
    local other = add_player(W, 1, { gold = 300 })
    add_vaults(other, 1)
    local cityB = add_city(W, host, 2, 9, 9)
    add_unit(other, 20, ENVOY, 9, 9)
    turn(W, 0, 2)
    turn(W, 1, 2)
    W.Mithril.OpenBranch(0, 10)
    W.Mithril.OpenBranch(1, 20)
    check_eq(num(host, K.HOSTED), 2, 'two')
    destroy(W, cityB)
    W.fire('Events.CityRemovedFromMap', 5, 2)
    check_eq(num(host, K.HOSTED), 1, 'one left')
    check_eq(num(other, K.OPEN), 0, 'second player closed')
    check_eq(num(me, K.OPEN), 1, 'first player kept')
end)

-- ---------------------------------------------------------------- summary and persistence

test('summary: one entry per branch, "owner,city,state,fee,ww,nw,gw,relic,artifact" joined by ";"', function()
    local W, me, host, city = standard({ buildings = { 1, 2 }, vaults = 3 })
    local cityB = add_city(W, host, 2, 9, 9)
    cityB:SetProperty(K.GW, 2)
    cityB:SetProperty(K.RELIC, 1)
    add_unit(me, 11, ENVOY, 9, 9)
    turn(W, 0, 2)
    W.Mithril.OpenBranch(0, 10)
    W.Mithril.OpenBranch(0, 11)
    check_eq(me:GetProperty(K.SUMMARY), '5,1,0,4000,2,0,0,0,0;5,2,0,4000,0,0,2,1,0', 'two entries')
end)

test('persistence: a loaded game rebuilds every aggregate from the registry', function()
    local W, me, host, city = standard({ buildings = { 1 } })
    turn(W, 0, 2)
    host.stock[LUX_A] = 1
    W.Mithril.OpenBranch(0, 10)
    local snapshot = {}
    for k, v in pairs(me.props) do snapshot[k] = v end
    me.props[K.OPEN], me.props[K.NATIONS], me.props[K.SHARES], me.props[K.SUMMARY] = nil, nil, nil, nil
    me.stock[SHARE_INDEX] = 0
    host.props[K.HOSTED] = nil
    W.fire('Events.LoadScreenClose')
    check_eq(num(me, K.OPEN), 1, 'open')
    check_eq(num(me, K.NATIONS), 1, 'nations')
    check_eq(num(me, K.SHARES), 1, 'shares')
    check_eq(me.stock[SHARE_INDEX], 1, 'stockpile')
    check_eq(num(host, K.HOSTED), 1, 'host mark')
    check_eq(me:GetProperty(K.SUMMARY), snapshot[K.SUMMARY], 'summary')
    check_eq(me.stock[COPY_A], 1, 'the luxury copy was not granted again')
    check_eq(me.stock[LUX_A], nil, 'and the luxury itself never')
end)

test('persistence: LoadScreenClose and a turn start on the same turn settle once', function()
    local W, me, host, city = standard({ buildings = { 1 } })
    W.turn = 2
    W.fire('Events.LoadScreenClose')
    W.Mithril.OpenBranch(0, 10)
    local before = me.gold
    W.fire('GameEvents.PlayerTurnStarted', 0)
    W.fire('Events.LoadScreenClose')
    W.fire('GameEvents.PlayerTurnStarted', 0)
    check_eq(me.gold - before, 0, 'turn 2 was already settled by the first LoadScreenClose')
end)

-- ---------------------------------------------------------------- ledger table

test('sync: a valid report writes the counts and the turn; repeating it changes nothing', function()
    local W, me, host, city = standard()
    local second = add_player(W, 1)
    W.turn = 4
    check_eq(W.Mithril.SyncLedger(0, { CityOwner = 5, CityID = 1, GW = 2, Relic = 1, Artifact = 3 }), 'OK', 'valid')
    check_eq(num(city, K.GW), 2, 'Great Works')
    check_eq(num(city, K.RELIC), 1, 'Relics')
    check_eq(num(city, K.ARTIFACT), 3, 'Artifacts')
    check_eq(num(me, K.LEDGER_TURN), 4, 'turn stamp, first Talronde player')
    check_eq(num(second, K.LEDGER_TURN), 4, 'turn stamp, second Talronde player')
    W.turn = 5
    check_eq(W.Mithril.SyncLedger(0, { CityOwner = 5, CityID = 1, GW = 2, Relic = 1, Artifact = 3 }), 'OK', 'same values again')
    check_eq(num(city, K.GW) + num(city, K.RELIC) + num(city, K.ARTIFACT), 6, 'not cumulative')
end)

test('sync: a report that changes no count still stamps the turn, so all-zero counts show as synced', function()
    local W, me, host, city = standard()
    local second = add_player(W, 1, {})
    W.turn = 6
    check_eq(W.Mithril.SyncLedger(5, { CityOwner = 5, CityID = 1, GW = 0, Relic = 0, Artifact = 0 }), 'OK', 'zero counts')
    check_eq(num(city, K.GW) + num(city, K.RELIC) + num(city, K.ARTIFACT), 0, 'counts unchanged')
    check_eq(me:GetProperty(K.LEDGER_TURN), 6, 'turn stamp written with nothing to change')
    check_eq(second:GetProperty(K.LEDGER_TURN), 6, 'second Talronde player')
    W.turn = 9
    W.fire('GameEvents.TSOD_TALRONDE_SYNC_LEDGER', 0, { CityOwner = 5, CityID = 1, GW = 0, Relic = 0, Artifact = 0 })
    check_eq(me:GetProperty(K.LEDGER_TURN), 9, 'the next sync moves the stamp on')
end)

test('sync: a request with Stamp = 1 and no city only stamps the turn; a stamp with a city or a missing sender is not one', function()
    local W, me, host, city = standard()
    W.turn = 7
    check_eq(W.Mithril.SyncLedger(0, { Stamp = 1 }), 'OK', 'stamp only')
    check_eq(me:GetProperty(K.LEDGER_TURN), 7, 'turn written')
    check(city:GetProperty(K.GW) == nil, 'no city touched')
    W.turn = 8
    W.fire('GameEvents.TSOD_TALRONDE_SYNC_LEDGER', 5, { Stamp = 1 })
    check_eq(me:GetProperty(K.LEDGER_TURN), 8, 'any sender, through the event')
    W.turn = 9
    check_eq(W.Mithril.SyncLedger(44, { Stamp = 1 }), 'NO_PARAMS', 'unknown sender refused')
    check_eq(W.Mithril.SyncLedger(0, { Stamp = 2 }), 'BAD_OWNER', 'other values are not a stamp')
    check_eq(W.Mithril.SyncLedger(0, { Stamp = 1, CityOwner = 5, CityID = 77, GW = 0, Relic = 0, Artifact = 0 }), 'NO_CITY', 'with a city the city rules apply')
    check_eq(me:GetProperty(K.LEDGER_TURN), 8, 'refusals leave the stamp alone')
end)

test('sync: a sender that is not Talronde is accepted, a bad report is refused with its reason and changes nothing', function()
    local W, me, host, city = standard()
    check_eq(W.Mithril.SyncLedger(5, { CityOwner = 5, CityID = 1, GW = 1, Relic = 0, Artifact = 0 }), 'OK', 'sender is the host')
    local function refused(want, params, label)
        check_eq(W.Mithril.SyncLedger(0, params), want, label)
        check_eq(num(city, K.GW), 1, label .. ': table unchanged')
    end
    refused('NO_PARAMS', nil, 'no params')
    check_eq(W.Mithril.SyncLedger(44, { CityOwner = 5, CityID = 1, GW = 9, Relic = 0, Artifact = 0 }), 'NO_PARAMS', 'unknown sender')
    refused('BAD_OWNER', { CityOwner = 0, CityID = 1, GW = 9, Relic = 0, Artifact = 0 }, 'Talronde owner')
    refused('BAD_OWNER', { CityOwner = 'x', CityID = 1, GW = 9, Relic = 0, Artifact = 0 }, 'owner not a number')
    refused('BAD_OWNER', { CityID = 1, GW = 9, Relic = 0, Artifact = 0 }, 'no owner')
    refused('NO_CITY', { CityOwner = 5, CityID = 77, GW = 9, Relic = 0, Artifact = 0 }, 'unknown city')
    refused('BAD_COUNT', { CityOwner = 5, CityID = 1, GW = -1, Relic = 0, Artifact = 0 }, 'negative')
    refused('BAD_COUNT', { CityOwner = 5, CityID = 1, GW = 1.5, Relic = 0, Artifact = 0 }, 'fraction')
    refused('BAD_COUNT', { CityOwner = 5, CityID = 1, GW = 9, Relic = 'a', Artifact = 0 }, 'text')
    refused('BAD_COUNT', { CityOwner = 5, CityID = 1, GW = 9, Relic = 0 }, 'missing count')
    refused('BAD_COUNT', { CityOwner = 5, CityID = 1, GW = 100000, Relic = 0, Artifact = 0 }, 'absurd count')
end)

-- ---------------------------------------------------------------- AI

test('AI target: the highest fee wins, then the nearest; branches, war and Talronde cities are skipped', function()
    local W, me, host = standard({ buildings = {} })
    local ai = add_player(W, 1, { gold = 300 })
    add_vaults(ai, 1)
    local rich = foreign(W, 6)
    local small = add_city(W, host, 2, 9, 9)
    small:SetProperty(K.GW, 1)
    local mid = add_city(W, rich, 1, 6, 6)
    mid:SetProperty(K.GW, 2)
    local best = add_city(W, rich, 2, 11, 1)
    best:SetProperty(K.GW, 3)
    local unit = add_unit(ai, 30, ENVOY, 5, 5)
    check_eq(W.Mithril.AiTarget(1, unit), best, 'three Great Works beat two')
    best:SetProperty(K.CITY, 0)
    check_eq(W.Mithril.AiTarget(1, unit), mid, 'a city that has a branch is skipped')
    ai.war[6] = true
    check_eq(W.Mithril.AiTarget(1, unit), small, 'a nation at war is skipped')
    ai.war[6] = nil
    ai.war[5] = true
    ai.war[6] = true
    check_eq(W.Mithril.AiTarget(1, unit), nil, 'nothing left')
end)

test('AI target: equal fees go to the nearer city, then the lower ids', function()
    local W = world()
    local ai = add_player(W, 1, { gold = 300 })
    local a, b = foreign(W, 5), foreign(W, 6)
    local far = add_city(W, a, 1, 10, 10)
    local near = add_city(W, b, 1, 4, 4)
    local tie = add_city(W, b, 2, 4, 5)
    for _, city in ipairs({ far, near, tie }) do city:SetProperty(K.GW, 1) end
    local unit = add_unit(ai, 30, ENVOY, 3, 3)
    check_eq(W.Mithril.AiTarget(1, unit), near, 'nearer first, then the lower city id')
end)

-- Gives the city every plot within the radius (ring 0 is the City Center, already its own); the plots are land, empty and open by default.
local function territory(W, city, radius)
    for dx = -radius, radius do
        for dy = -radius, radius do
            local plot = Map.GetPlot(city.x + dx, city.y + dy)
            if plot ~= nil and not (dx == 0 and dy == 0) then give_plot(W, city, plot.x, plot.y) end
        end
    end
end

-- An AI Talronde player 1 with a Vault and 300 Gold; the foreign player 5 owns a city at (8,8) with two Great Works and a territory of radius 2.
local function ai_scene(opts)
    opts = opts or {}
    local W = world()
    local ai = add_player(W, 1, { gold = 300 })
    add_vaults(ai, 1)
    local host = foreign(W, 5)
    local city = add_city(W, host, 1, 8, 8)
    city:SetProperty(K.GW, 2)
    territory(W, city, 2)
    local unit = add_unit(ai, 30, ENVOY, opts.x or 2, opts.y or 2)
    return W, ai, host, city, unit
end

test('AI stand plot: land the city owns next to the city, never the City Center, water, mountains, impassable plots or an occupied plot', function()
    local W, ai, host, city, unit = ai_scene()
    Map.GetPlot(7, 7).water = true
    Map.GetPlot(8, 7).mountain = true
    Map.GetPlot(9, 7).impassable = true
    add_unit(host, 50, 'UNIT_BUILDER', 7, 8)
    local plot = W.Mithril.AiStandPlot(city, unit)
    check(plot ~= nil and not (plot.x == 8 and plot.y == 8), 'not the City Center')
    check(plot ~= nil and math.max(math.abs(plot.x - 8), math.abs(plot.y - 8)) == 1, 'next to the city')
    check(plot ~= nil and plot.x == 9 and plot.y == 8, 'four free adjacent plots tie at distance 7 from the unit; the lowest index is (9,8)')
    check_eq(Map.GetPlot(7, 8):GetUnitCount(), 1, 'the stub counts the unit')
end)

test('AI stand plot: adjacent plots come before nearer ones; without a free adjacent plot the nearest owned plot to the unit; none gives nil', function()
    local W, ai, host, city, unit = ai_scene()
    for dx = -1, 1 do
        for dy = -1, 1 do
            if not (dx == 0 and dy == 0) then Map.GetPlot(8 + dx, 8 + dy).water = true end
        end
    end
    local plot = W.Mithril.AiStandPlot(city, unit)
    check(plot ~= nil and plot.x == 6 and plot.y == 6, 'ring two, the nearest to the unit: (6,6)')
    Map.GetPlot(9, 9).water = false
    plot = W.Mithril.AiStandPlot(city, unit)
    check(plot ~= nil and plot.x == 9 and plot.y == 9, 'a free adjacent plot beats the nearer ring-two plot')
    for dx = -2, 2 do
        for dy = -2, 2 do Map.GetPlot(8 + dx, 8 + dy).water = true end
    end
    check_eq(W.Mithril.AiStandPlot(city, unit), nil, 'nothing free')
end)

test('AI stand plot: a plot owned by the city but whose territory belongs to another city of the same owner is not used', function()
    local W, ai, host, city, unit = ai_scene()
    local other = add_city(W, host, 2, 8, 11)
    give_plot(W, other, 8, 9)
    give_plot(W, other, 7, 9)
    local plot = W.Mithril.AiStandPlot(city, unit)
    check(plot ~= nil and not (plot.x == 8 and plot.y == 9) and not (plot.x == 7 and plot.y == 9), 'plots of the other city skipped')
end)

test('AI round: the envoy is ordered to a plot of the target\'s territory by RequestOperation MOVE_TO, not onto the City Center', function()
    local W, ai, host, city, unit = ai_scene()
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.ordered ~= nil, 'RequestOperation used')
    check_eq(unit.ordered and unit.ordered.operation, 'MOVE_TO', 'MOVE_TO')
    check(unit.ordered ~= nil and Map.GetPlot(unit.ordered.x, unit.ordered.y):GetOwner() == 5, 'a plot owned by the target\'s owner')
    check(unit.ordered ~= nil and not (unit.ordered.x == 8 and unit.ordered.y == 8), 'not the City Center')
    check(unit.moved == nil, 'MoveUnit not used when RequestOperation works')
    check_eq(num(ai, K.OPEN), 0, 'no branch yet')
end)

test('AI round: an envoy standing in the target\'s territory opens the branch there', function()
    local W, ai, host, city, unit = ai_scene({ x = 9, y = 9 })
    W.turn = 3
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(num(ai, K.OPEN), 1, 'branch opened')
    check_eq(ai.gold, 200, 'cost paid, the first fee comes the turn after')
    check_eq(city:GetProperty(K.CITY), 1, 'the city is marked')
    check(unit.ordered == nil and unit.moved == nil, 'no move order')
end)

test('AI round: an envoy in the territory of a city that is not the target keeps walking', function()
    local W, ai, host, city, unit = ai_scene({ x = 10, y = 4 })
    local near = add_city(W, host, 2, 10, 3)
    near:SetProperty(K.GW, 1)
    give_plot(W, near, 10, 4)
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(num(ai, K.OPEN), 0, 'no branch in the lesser city')
    check(unit.ordered ~= nil, 'ordered on')
end)

test('AI round: RequestOperation missing or raising falls back to MoveUnit onto the same plot', function()
    local W, ai, host, city, unit = ai_scene()
    UnitManager.RequestOperation = function() error('not in this context') end
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.moved ~= nil and Map.GetPlot(unit.moved[1], unit.moved[2]):GetOwner() == 5, 'MoveUnit to a plot of the territory')
    local W2, ai2, host2, city2, unit2 = ai_scene()
    UnitManager.RequestOperation = nil
    W2.turn = 2
    W2.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit2.moved ~= nil, 'MoveUnit when RequestOperation does not exist')
end)

test('AI round: a failed move is logged and does not stop the turn', function()
    local W, ai, host, city, unit = ai_scene()
    local lines = {}
    print = function(text) table.insert(lines, text) end
    UnitManager.RequestOperation = function() error('no path') end
    UnitManager.MoveUnit = function() error('no path either') end
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(num(ai, K.KEEP_TURN), 2, 'the turn still finished')
    local logged = false
    for _, line in ipairs(lines) do if line:find('envoy move failed', 1, true) then logged = true end end
    check(logged, 'the failure is logged')
end)

test('AI round: an envoy that stays put for three orders drops the city for twenty turns, is logged once, and the next city is tried', function()
    local W, ai, host, city, unit = ai_scene()
    local lines = {}
    print = function(text) table.insert(lines, text) end
    local rich = foreign(W, 6)
    local second = add_city(W, rich, 1, 3, 9)
    second:SetProperty(K.GW, 1)
    territory(W, second, 1)
    for t = 2, 4 do
        W.turn = t
        W.fire('GameEvents.PlayerTurnStarted', 1)
        check(unit.ordered ~= nil and Map.GetPlot(unit.ordered.x, unit.ordered.y):GetOwner() == 5, 'order ' .. (t - 1) .. ' toward the city of player 5')
        unit.ordered = nil
    end
    W.turn = 5
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.ordered ~= nil and Map.GetPlot(unit.ordered.x, unit.ordered.y):GetOwner() == 6, 'the fourth round goes to the other city')
    local gave_up = 0
    for _, line in ipairs(lines) do if line:find('closed borders', 1, true) then gave_up = gave_up + 1 end end
    check_eq(gave_up, 1, 'one log line for the dropped city')
    unit.ordered = nil
    W.turn = 6
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.ordered ~= nil and Map.GetPlot(unit.ordered.x, unit.ordered.y):GetOwner() == 6, 'still avoiding the first city')
end)

test('AI round: once the twenty turns pass the dropped city is a target again', function()
    local W, ai, host, city, unit = ai_scene()
    for t = 2, 5 do
        W.turn = t
        W.fire('GameEvents.PlayerTurnStarted', 1)
    end
    unit.ordered = nil
    W.turn = 6
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.ordered == nil, 'the only city is dropped, so nothing is ordered')
    W.turn = 24
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.ordered == nil, 'still dropped on the last turn of the window')
    W.turn = 25
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.ordered ~= nil, 'target again after twenty turns')
end)

test('AI round: an envoy that keeps moving is never dropped', function()
    local W, ai, host, city, unit = ai_scene()
    for t = 2, 12 do
        W.turn = t
        W.fire('GameEvents.PlayerTurnStarted', 1)
        check(unit.ordered ~= nil, 'order on round ' .. t)
        unit.ordered = nil
        unit.x = unit.x + 1                          -- it made progress every round
        if unit.x > 6 then unit.x = 2 end
    end
end)

test('AI round: a city with no free plot is dropped and the next target is tried in the same round', function()
    local W, ai, host, city, unit = ai_scene()
    for dx = -2, 2 do
        for dy = -2, 2 do Map.GetPlot(8 + dx, 8 + dy).water = true end
    end
    local rich = foreign(W, 6)
    local second = add_city(W, rich, 1, 3, 9)
    second:SetProperty(K.GW, 1)
    territory(W, second, 1)
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check(unit.ordered ~= nil and Map.GetPlot(unit.ordered.x, unit.ordered.y):GetOwner() == 6, 'ordered into the second city')
end)

test('AI round: at most three cities are tried in one round', function()
    local W, ai, host, city, unit = ai_scene()
    for dx = -2, 2 do
        for dy = -2, 2 do Map.GetPlot(8 + dx, 8 + dy).water = true end
    end
    local calls = 0
    local base = W.Mithril.AiStandPlot
    W.Mithril.AiStandPlot = function(...) calls = calls + 1 return base(...) end
    local list = {}
    for id = 6, 9 do
        local other = foreign(W, id)
        local c = add_city(W, other, 1, id, 1)
        c:SetProperty(K.GW, 1)
        for dx = -1, 1 do
            for dy = -1, 1 do if Map.GetPlot(id + dx, 1 + dy) then Map.GetPlot(id + dx, 1 + dy).water = true end end
        end
        give_plot(W, c, id, 2)
        Map.GetPlot(id, 2).water = true
    end
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(calls, 3, 'three tries, then the round ends')
    check(unit.ordered == nil, 'no order')
end)

test('AI round: a human player is never driven, and an AI without share or gold does nothing', function()
    local W = world()
    local human = add_player(W, 0, { human = true, gold = 500 })
    add_vaults(human, 1)
    local ai = add_player(W, 1, { gold = 50 })
    add_vaults(ai, 1)
    local broke = add_player(W, 2, { gold = 500 })
    local host = foreign(W, 5)
    add_city(W, host, 1, 8, 8):SetProperty(K.GW, 2)
    local u0, u1, u2 = add_unit(human, 30, ENVOY, 2, 2), add_unit(ai, 31, ENVOY, 2, 2), add_unit(broke, 32, ENVOY, 2, 2)
    W.turn = 2
    for id = 0, 2 do W.fire('GameEvents.PlayerTurnStarted', id) end
    check(u0.moved == nil and u0.ordered == nil, 'human envoy not moved')
    check(u1.moved == nil and u1.ordered == nil, 'AI with 50 gold not moved')
    check(u2.moved == nil and u2.ordered == nil, 'AI with no Vault not moved')
end)

-- ---------------------------------------------------------------- AI log lines

test('AI round: short of Gold with a share in hand logs one line per ten turns, never otherwise', function()
    local W, ai, host, city, unit = ai_scene()
    ai.gold = 50
    local lines = capture_log()
    local function round(t) W.turn = t; W.fire('GameEvents.PlayerTurnStarted', 1) end
    round(2)
    check_eq(count_lines(lines, 'AI player 1 opens no branch: Gold 50 is below the fee 100, shares 1'), 1, 'the first round logs')
    for t = 3, 11 do round(t) end
    check_eq(count_lines(lines, 'opens no branch'), 1, 'nine more turns: still one line')
    round(12)
    check_eq(count_lines(lines, 'opens no branch'), 2, 'ten turns after the first line: the second')
    round(13)
    check_eq(count_lines(lines, 'opens no branch'), 2, 'and quiet again')
    ai.gold = 99.5
    round(22)
    check(lines[#lines]:find('Gold 99 is below', 1, true) ~= nil, 'a fractional balance is shown rounded down')
    ai.gold = 300
    local before = count_lines(lines, 'opens no branch')
    round(40)
    check_eq(count_lines(lines, 'opens no branch'), before, 'enough Gold: no line')
    check(unit.ordered ~= nil, 'and the round runs')
end)

test('AI round: no line without a share, for a human player, or for an AI that is not short', function()
    local W = world()
    local lines = capture_log()
    local human = add_player(W, 0, { human = true, gold = 10 })
    add_vaults(human, 1)
    local noshare = add_player(W, 1, { gold = 10 })
    local rich = add_player(W, 2, { gold = 500 })
    add_vaults(rich, 1)
    W.turn = 2
    for id = 0, 2 do W.fire('GameEvents.PlayerTurnStarted', id) end
    check_eq(count_lines(lines, 'opens no branch'), 0, 'none of the three logs it')
    check_eq(noshare.gold, 10, 'scene check')
end)

test('open: the log line says whether the unit still stands after the branch opened', function()
    local W, me, host, city, envoy = standard()
    local lines = capture_log()
    turn(W, 0, 2)
    check_eq(W.Mithril.OpenBranch(0, 10), 'OK', 'opened')
    check_eq(count_lines(lines, 'opened a branch in city 1 of player 5'), 1, 'one line')
    check_eq(count_lines(lines, ', unit 10 stands'), 1, 'the envoy stands')
    local W2, me2, host2, city2, envoy2 = standard()
    local lines2 = capture_log()
    UnitManager.FinishMoves = function(unit)
        for i, other in ipairs(me2.units) do if other == unit then table.remove(me2.units, i) break end end
    end
    turn(W2, 0, 2)
    check_eq(W2.Mithril.OpenBranch(0, 10), 'OK', 'opened')
    check_eq(count_lines(lines2, ', unit 10 is gone'), 1, 'a unit the engine took away is reported as gone')
end)

test('AI round: an AI branch unit that leaves the map is logged once with its turn; other units and players are not', function()
    local W, ai, host, city, unit = ai_scene({ x = 9, y = 9 })
    local human = add_player(W, 0, { human = true })
    add_unit(human, 40, ENVOY, 1, 1)
    local lines = capture_log()
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(count_lines(lines, 'opened a branch in city 1 of player 5'), 1, 'the AI opened a branch')
    W.fire('Events.UnitRemovedFromMap', 1, 99)
    W.fire('Events.UnitRemovedFromMap', 0, 40)
    check_eq(count_lines(lines, 'left the map'), 0, 'an unknown unit and a human unit are not logged')
    W.turn = 3
    W.fire('Events.UnitRemovedFromMap', 1, 30)
    check_eq(count_lines(lines, 'branch unit 30 of player 1 left the map in turn 3'), 1, 'the envoy leaving is logged')
    W.fire('Events.UnitRemovedFromMap', 1, 30)
    check_eq(count_lines(lines, 'left the map'), 1, 'only once')
end)

-- ---------------------------------------------------------------- other civilizations

test('other civilizations: nothing is written for a player without the Talronde trait', function()
    local W = world()
    local rome = foreign(W, 3, { gold = 100 })
    add_vaults(rome, 2)
    add_city(W, rome, 1, 4, 4)
    W.turn = 2
    W.fire('GameEvents.PlayerTurnStarted', 3)
    W.fire('GameEvents.OnDistrictConstructed', 3)
    W.fire('Events.LoadScreenClose')
    check(next(rome.props) == nil, 'no player property')
    check_eq(rome.gold, 100, 'gold untouched')
    check_eq(rome.stock[SHARE_INDEX], nil, 'no share resource')
end)

-- ---------------------------------------------------------------- Extreme Arena marker

local function arena_cities(W, player)
    local arenaIndex = GameInfo.Buildings[ARENA].Index
    local site = add_city(W, player, 1, 2, 2, { buildings = { arenaIndex } })
    local near = add_city(W, player, 2, 2, 8)             -- distance 6
    local far = add_city(W, player, 3, 2, 9)              -- distance 7
    return site, near, far
end

test('arena marker: off by default, the script writes no plot property', function()
    local W = world()
    local me = add_player(W, 0, { human = true })
    local site, near = arena_cities(W, me)
    turn(W, 0, 2)
    check_eq(Map.GetPlot(near.x, near.y):GetProperty(K.COVER), nil, 'nothing written')
    check_eq(W.Mithril.SyncArenaCover(0), 0, 'the function does nothing')
end)

test('arena marker: with the mode on, cities within R_ARENA of another city\'s arena are marked each turn', function()
    local W = world({ coverMode = true })
    local me = add_player(W, 0, { human = true })
    local site, near, far = arena_cities(W, me)
    turn(W, 0, 2)
    check_eq(Map.GetPlot(near.x, near.y):GetProperty(K.COVER), 1, 'distance 6 is covered')
    check_eq(Map.GetPlot(far.x, far.y):GetProperty(K.COVER), 0, 'distance 7 is not')
    check_eq(Map.GetPlot(site.x, site.y):GetProperty(K.COVER), 0, 'the arena city has its own building and needs no marker')
    site.buildings = {}
    turn(W, 0, 3)
    check_eq(Map.GetPlot(near.x, near.y):GetProperty(K.COVER), 0, 'the marker is rewritten every turn')
end)

test('arena marker: a second arena covers the first one\'s city', function()
    local W = world({ coverMode = true })
    local me = add_player(W, 0, { human = true })
    local site, near = arena_cities(W, me)
    near.buildings[GameInfo.Buildings[ARENA].Index] = true
    turn(W, 0, 2)
    check_eq(Map.GetPlot(site.x, site.y):GetProperty(K.COVER), 1, 'each covers the other')
end)

-- ---------------------------------------------------------------- registration and single sources

test('registration: every event the script listens to has a handler', function()
    local W = world()
    for _, name in ipairs({ 'GameEvents.PlayerTurnStarted', 'GameEvents.OnDistrictConstructed', 'GameEvents.CityConquered',
        'Events.CityRemovedFromMap', 'Events.CityTransfered', 'Events.LoadScreenClose', 'GameEvents.TSOD_TALRONDE_OPEN_BRANCH',
        'GameEvents.TSOD_TALRONDE_SYNC_LEDGER', 'GameEvents.TSOD_TALRONDE_ADD_BRANCH_UNIT' }) do
        check_eq(#(W.handlers[name] or {}), 1, name)
    end
end)

test('registration: one missing event does not stop the others', function()
    local W = Stub.reset({ turn = 1 })
    local real = GameEvents
    GameEvents = setmetatable({}, { __index = function(_, name)
        if name == 'CityConquered' then error('no such event') end
        return real[name]
    end })
    local source = read('src/Scripts/TsoDTL_Mithril.lua')
    GameInfo.Resources, GameInfo.Districts, GameInfo.Buildings, GameInfo.Units = {}, {}, {}, {}
    print = function() end
    assert(load(source, '=TsoDTL_Mithril.lua'))()
    check_eq(#(W.handlers['GameEvents.TSOD_TALRONDE_OPEN_BRANCH'] or {}), 1, 'a later event is still registered')
    check_eq(#(W.handlers['Events.LoadScreenClose'] or {}), 1, 'LoadScreenClose too')
end)

local SYMBOLS = { 'G_WW', 'G_NW', 'G_GW', 'G_RELIC', 'G_ARTIFACT', 'CAP_BRANCH', 'TIER_N', 'C_BRANCH_OPEN', 'ARENA_COVER_MODE' }

local function lua_files()
    local files = {}
    local handle = assert(io.popen('ls "' .. MOD_ROOT .. '/src/Scripts" "' .. MOD_ROOT .. '/src/UI" 2>/dev/null'))
    local dir = nil
    for line in handle:lines() do
        if line:match(':$') then dir = line:sub(1, -2) elseif line:match('%.lua$') and dir then table.insert(files, dir:gsub('^' .. MOD_ROOT:gsub('%p', '%%%0') .. '/', '') .. '/' .. line) end
    end
    handle:close()
    return files
end

test('single source: each parameter symbol is assigned in exactly one file, once', function()
    local files = lua_files()
    check(#files >= 2, 'found the script files')
    for _, symbol in ipairs(SYMBOLS) do
        local places = {}
        for _, file in ipairs(files) do
            local _, count = read(file):gsub('\nlocal ' .. symbol .. ' = ', '')
            if count > 0 then table.insert(places, file .. 'x' .. count) end
        end
        check_eq(table.concat(places, ','), 'src/Scripts/TsoDTL_Mithril.luax1', symbol)
    end
end)

test('single source: R_ARENA is 6 in the Eggs script and in the Extreme Arena row, and A_ARENA is 50 percent in both', function()
    local eggs, sql = read('src/Scripts/TsoDTL_Eggs.lua'), read('src/Core/TsoDTL_ExtremeArena.sql')
    local rEggs = eggs:match('\nlocal R_ARENA = (%d+)')
    local rSql = sql:match('RegionalRange[^\n]*%f[%w]6%f[%W]') and 6
    check_eq(tonumber(rEggs), 6, 'R_ARENA in TsoDTL_Eggs.lua')
    check_eq(rSql, 6, 'RegionalRange in TsoDTL_ExtremeArena.sql')
    check_eq(tonumber(eggs:match('\nlocal A_ARENA_PCT = (%d+)')), 50, 'A_ARENA_PCT in TsoDTL_Eggs.lua')
    check(sql:find('(100 + 50)', 1, true) ~= nil, 'the 50 percent in TsoDTL_ExtremeArena.sql')
end)

test('single source: the fallback marker modifier reads the building row and the marker key matches the script', function()
    local sql = read('src/Core/TsoDTL_ExtremeArena.sql')
    check(sql:find(K.COVER, 1, true) ~= nil, 'the SQL reads ' .. K.COVER)
    local W = world()
    check(W.source:find("'" .. K.COVER .. "'", 1, true) ~= nil, 'the script writes ' .. K.COVER)
end)

test('single source: each luxury copy has a Types row, an artifact-class row without placement, and both names; the script uses the same name rule', function()
    local core, text = read('src/Core/TsoDTL_MithrilVault.sql'), read('src/Texts/TsoDTL_Text_MithrilVault.sql')
    local names, count = {}, 0
    for name in core:gmatch("%('RESOURCE_TSOD_TALRONDE_COPY_([%u_]+)', 'KIND_RESOURCE'%)") do
        count = count + 1
        names[name] = true
    end
    check_eq(count, 28, 'copy resources, one per officially placed luxury')
    for name in pairs(names) do
        local row = "('RESOURCE_TSOD_TALRONDE_COPY_" .. name .. "', 'LOC_TSOD_TALRONDE_COPY_" .. name .. "_NAME', 'RESOURCECLASS_ARTIFACT', "
        local happiness = core:match(row:gsub('%p', '%%%0') .. '(%d+), 0, 0%)')
        check(happiness ~= nil and tonumber(happiness) > 0, name .. ': artifact class, Happiness above 0, Frequency 0, Clumped 0')
        local tag = "'LOC_TSOD_TALRONDE_COPY_" .. name .. "_NAME'"
        check(text:find("('zh_Hans_CN', " .. tag, 1, true) ~= nil, name .. ': zh_Hans_CN name')
        check(text:find("('en_US',      " .. tag, 1, true) ~= nil, name .. ': en_US name')
    end
    local _, rows = core:gsub("'RESOURCE_TSOD_TALRONDE_COPY_[%u_]+', 'LOC_TSOD_TALRONDE_COPY_", '')
    check_eq(rows, 28, 'Resources rows')
    local W = world()
    check(W.source:find("local COPY_PREFIX = 'RESOURCE_TSOD_TALRONDE_COPY_'", 1, true) ~= nil, 'the script prefix is the SQL prefix')
end)
