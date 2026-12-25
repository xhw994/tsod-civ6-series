-- Tests for src/Scripts/TsoDTL_Andar.lua (loan recognition, ledger, credit spread, default and full recovery, keep-fee bonus, visibility) against the stub engine,
-- and for the data of Core/TsoDTL_Andar.sql, Core/TsoDTL_LeaderAgendas.sql and Compat/TsoDTL_Compat_Leaders.sql (T40, T41, T13 stub part).
-- The stubs extend tests/stub_engine.lua locally: treasury, diplomacy, units with abilities, districts, the deal manager. The deal manager follows the engine as
-- seen in a game: the active deals keep the per-turn items only, the working deal holds both sides, the deal event carries the two players. They prove the script
-- logic only: what the engine does (events, the working deal of an AI deal, the turn a payment leaves, the ability in a combat) needs Lua.log from a game.

local Stub = require('stub_engine')

local real_print = print

local CIV, LEADER = 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR'
local K = {
    ITEM_PLUS = 'TSOD_TALRONDE_KEEP_ITEM_PLUS', CAP_PLUS = 'TSOD_TALRONDE_KEEP_CAP_PLUS', REG = 'TSOD_TALRONDE_BRANCH_REG',
    DEBTS = 'TSOD_TALRONDE_DEBTS', REMAINDER = 'TSOD_TALRONDE_ANDAR_SPREAD_REMAINDER', SPREAD_TURN = 'TSOD_TALRONDE_ANDAR_SPREAD_TURN',
    WAR_BY = 'TSOD_TALRONDE_ANDAR_WARBY_', VIS = 'TSOD_TALRONDE_ANDAR_VIS_',
}
local ABILITY, ABILITY_DEBTOR = 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE', 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED'
local HERE_DEBTOR, HERE_CREDITOR = 'TSOD_TALRONDE_ANDAR_DEBTOR_HERE', 'TSOD_TALRONDE_ANDAR_CREDITOR_HERE'
local PLOTS_DEBTOR, PLOTS_CREDITOR = 'TSOD_TALRONDE_ANDAR_DEBTOR_PLOTS', 'TSOD_TALRONDE_ANDAR_CREDITOR_PLOTS'
local FORECLOSED = 'TSOD_TALRONDE_ANDAR_FORECLOSED'
local WARRIOR, ARCHER, SETTLER = 'UNIT_WARRIOR', 'UNIT_ARCHER', 'UNIT_SETTLER'
local CENTER, ENCAMPMENT, CAMPUS = 'DISTRICT_CITY_CENTER', 'DISTRICT_ENCAMPMENT', 'DISTRICT_CAMPUS'

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

-- ---------------------------------------------------------------- world

-- opts: debtors = list of extra player ids (default 1 and 2). Andar is player 0.
local function world(opts)
    opts = opts or {}
    local W = Stub.reset({ turn = 10 })
    W.logs = {}
    print = function(...)
        table.insert(W.logs, table.concat({ ... }, ' '))
        if os.getenv('ANDAR_TEST_LOG') then real_print(...) end
    end
    GameInfo.Units = Stub.info_table({
        { UnitType = WARRIOR, Combat = 20, RangedCombat = 0, Bombard = 0 },
        { UnitType = ARCHER, Combat = 15, RangedCombat = 25, Bombard = 0 },
        { UnitType = SETTLER, Combat = 0, RangedCombat = 0, Bombard = 0 },
    }, 'UnitType')
    GameInfo.Districts = Stub.info_table({
        { DistrictType = CENTER, HitPoints = 200 }, { DistrictType = ENCAMPMENT, HitPoints = 100 }, { DistrictType = CAMPUS, HitPoints = 0 },
    }, 'DistrictType')
    PlayerManager.GetWasEverAliveIDs = function()
        local ids = {}
        for i = 0, 63 do if W.players[i] then table.insert(ids, i) end end
        return ids
    end
    Units = {
        GetUnitsInPlot = function(plot)
            local list = {}
            for i = 0, 63 do
                for _, unit in ipairs(W.players[i] and W.players[i].units or {}) do
                    if unit.x == plot:GetX() and unit.y == plot:GetY() then table.insert(list, unit) end
                end
            end
            return list
        end,
    }
    -- every plot property write, so a test can see that nothing is written twice or at all
    W.plotWrites = 0
    for index = 0, 143 do
        local plot = Map.GetPlotByIndex(index)
        local set = plot.SetProperty
        function plot:SetProperty(key, value) W.plotWrites = W.plotWrites + 1; set(self, key, value) end
    end
    DealItemTypes = { GOLD = 'GOLD', RESOURCES = 'RESOURCES' }
    DealItemSubTypes = { NONE = 'NONE' }
    DealDirection = { OUTGOING = 0, INCOMING = 1 }
    W.deals, W.working = {}, {}                                  -- active deals by pair, working deals by 'direction:a-b'
    DealManager = {
        GetPlayerDeals = function(a, b)
            if W.dealsFail then error('deal manager unavailable') end
            return W.deals[math.min(a, b) .. ':' .. math.max(a, b)]
        end,
        GetWorkingDeal = function(direction, a, b)
            if W.workingFail then error('no working deal') end
            return W.working[direction .. ':' .. a .. '-' .. b]
        end,
    }
    local source = read('src/Scripts/TsoDTL_Andar.lua')
    W.load = function() return assert(load(source, '=TsoDTL_Andar.lua'))() end
    W.Andar = W.load()
    return W
end

-- Adds a player with treasury, diplomacy and units. opts: leader, gold, income (gross yield), war (set of ids), vis (table id -> level), civ.
local function add_player(W, id, opts)
    opts = opts or {}
    local p = W.player(id, opts.civ or CIV, opts.leader or 'LEADER_ROOSEVELT', { human = opts.human })
    p.gold, p.income, p.war, p.vis, p.units = opts.gold or 0, opts.income or 40, opts.war or {}, opts.vis or {}, {}
    p.goldChanges, p.districts = {}, {}
    function p:GetDistricts()
        return { Members = function() return ipairs(p.districts) end }
    end
    function p:GetTreasury()
        return {
            GetGoldBalance = function() return p.gold end,
            GetGoldYield = function() return p.income end,
            ChangeGoldBalance = function(_, delta) p.gold = p.gold + delta; table.insert(p.goldChanges, delta) end,
        }
    end
    function p:GetDiplomacy()
        return {
            IsAtWarWith = function(_, other) return p.war[other] == true end,
            GetVisibilityOn = function(_, other) return p.vis[other] or 0 end,
            SetVisibilityOn = function(_, other, level) p.vis[other] = level end,
        }
    end
    function p:GetUnits()
        return {
            Members = function() return ipairs(p.units) end,
            FindID = function(_, unitID) for _, unit in ipairs(p.units) do if unit.id == unitID then return unit end end end,
        }
    end
    return p
end

local function add_unit(player, id, typeName, x, y)
    local unit = { id = id, owner = player.id, x = x or 0, y = y or 0, type = GameInfo.Units[typeName].Index, abilities = {}, abilityCalls = 0 }
    function unit:GetID() return self.id end
    function unit:GetOwner() return self.owner end
    function unit:IsDead() return self.dead == true end
    function unit:IsDelayedDeath() return self.dead == true end
    function unit:GetType() return self.type end
    function unit:GetX() return self.x end
    function unit:GetY() return self.y end
    function unit:GetAbility()
        local owner = self
        return {
            GetAbilityCount = function(_, name) return owner.abilities[name] or 0 end,
            ChangeAbilityCount = function(_, name, delta) owner.abilities[name] = (owner.abilities[name] or 0) + delta; owner.abilityCalls = owner.abilityCalls + 1 end,
        }
    end
    table.insert(player.units, unit)
    return unit
end

-- A deal object. items: list of { from = playerID, amount, duration (0 = one-time), enacted, kind = 'GOLD' (default) }.
local function make_deal(items)
    local deal = {}
    function deal:FindItemsByType(itemType, _, fromID)
        local list = {}
        for _, spec in ipairs(items) do
            if spec.from == fromID and (spec.kind or 'GOLD') == itemType then
                local item = { spec = spec }
                function item:GetAmount() return spec.amount end
                function item:GetDuration() return spec.duration end
                function item:GetEnactedTurn() return spec.enacted or 0 end
                table.insert(list, item)
            end
        end
        return list
    end
    return deal
end

local function pair_key(a, b) return math.min(a, b) .. ':' .. math.max(a, b) end

-- Every payment between the two is gone from the active deals.
local function cancel(W, a, b) W.deals[pair_key(a, b)] = nil end

-- The items of a loan: Andar (player 0) gives principal at once, the debtor pays perTurn for term turns.
local function loan(debtor, principal, perTurn, term)
    return { { from = 0, amount = principal, duration = 0 }, { from = debtor, amount = perTurn, duration = term } }
end

local ALL_SLOTS = { { 0, false }, { 0, true }, { 1, false }, { 1, true } }     -- direction, players swapped

-- The engine enacts a deal between a and b: the working deal holds every item, the active deals only the per-turn ones, enacted on this turn, and the event
-- fires with the two players. opts: slots (of ALL_SLOTS, default all), noEvent, args (the event arguments instead of a, b).
local function enact(W, a, b, items, opts)
    opts = opts or {}
    local working, payments = {}, {}
    for _, spec in ipairs(items) do
        table.insert(working, { from = spec.from, amount = spec.amount, duration = spec.duration, kind = spec.kind, enacted = -1 })
        if spec.duration > 0 then
            table.insert(payments, { from = spec.from, amount = spec.amount, duration = spec.duration, kind = spec.kind, enacted = W.turn })
        end
    end
    for _, direction in ipairs({ 0, 1 }) do
        W.working[direction .. ':' .. a .. '-' .. b], W.working[direction .. ':' .. b .. '-' .. a] = nil, nil
    end
    for _, slot in ipairs(opts.slots or ALL_SLOTS) do
        local x, y = a, b
        if slot[2] then x, y = b, a end
        W.working[slot[1] .. ':' .. x .. '-' .. y] = make_deal(working)
    end
    if #payments > 0 then
        local list = W.deals[pair_key(a, b)] or {}
        table.insert(list, make_deal(payments))
        W.deals[pair_key(a, b)] = list
    end
    if not opts.noEvent then
        local args = opts.args or { a, b }
        W.fire('Events.DiplomacyDealEnacted', args[1], args[2])
    end
end

local function logged(W, text)
    local n = 0
    for _, line in ipairs(W.logs) do
        if line:find(text, 1, true) then n = n + 1 end
    end
    return n
end

-- Andar (0), debtor (1), third player (2), all major. Andar has a warrior, an archer and a settler.
local function standard()
    local W = world()
    local andar = add_player(W, 0, { leader = LEADER, human = true, gold = 100 })
    local debtor = add_player(W, 1, { civ = 'CIVILIZATION_ROME', income = 40 })
    local third = add_player(W, 2, { civ = 'CIVILIZATION_GREECE', income = 40 })
    add_unit(andar, 10, WARRIOR, 3, 3)
    add_unit(andar, 11, ARCHER, 4, 3)
    add_unit(andar, 12, SETTLER, 5, 3)
    return W, andar, debtor, third
end

local function turn(W, n, playerID)
    W.turn = n
    W.fire('GameEvents.PlayerTurnStarted', playerID or 0)
end

local function ledger(W, player) return W.Andar.LoadLedger(player) end

local function num(object, key)
    local value = object:GetProperty(key)
    return tonumber(value) or 0
end

-- Loan 300 at 15 per turn for 30 turns, enacted at turn 10; the standard case of the balance model (balance-analysis section 4.7).
local function standard_loan(W) enact(W, 0, 1, loan(1, 300, 15, 30)) end

-- ---------------------------------------------------------------- recognition

test('loan: a one-time gift of Gold for Gold per turn is read from the working deal when the deal is enacted', function()
    local W, andar = standard()
    standard_loan(W)
    local list = ledger(W, andar)
    check_eq(#list, 1, 'one entry')
    local e = list[1]
    check_eq(e.debtor, 1, 'debtor')
    check_eq(e.principal, 300, 'principal')
    check_eq(e.perTurn, 15, 'per turn')
    check_eq(e.term, 30, 'term')
    check_eq(e.enacted, 10, 'enacted turn, from the active payment')
    check_eq(e.state, 0, 'open')
    check_eq(num(andar, K.DEBTS), 1, 'count property the ledger window reads')
    check_eq(logged(W, 'new loan to player 1: principal 300'), 1, 'logged once')
end)

test('loan: rescans keep the entry and its principal although the active deals hold the payment only', function()
    local W, andar = standard()
    standard_loan(W)
    local text = W.Andar.Encode(ledger(W, andar)[1])
    turn(W, 11)
    W.fire('Events.DiplomacyDealExpired', 0, 2)
    W.fire('Events.LoadScreenClose')
    turn(W, 12)
    check_eq(#ledger(W, andar), 1, 'one entry')
    check_eq(W.Andar.Encode(ledger(W, andar)[1]), text, 'unchanged')
    check_eq(logged(W, 'new loan'), 1, 'recorded once')
    check_eq(logged(W, 'written off'), 0, 'nothing written off')
end)

test('loan: without the deal event the principal is unknown: the turn scan records nothing and says so', function()
    local W, andar = standard()
    enact(W, 0, 1, loan(1, 300, 15, 30), { noEvent = true })
    turn(W, 11)
    check_eq(#ledger(W, andar), 0, 'no entry')
    check_eq(logged(W, 'player 1 pays 15 per turn from turn 10 with no loan in the ledger'), 1, 'observable')
    turn(W, 13)
    check_eq(logged(W, 'with no loan in the ledger'), 1, 'an old payment is not reported again')
end)

test('loan: deals that are not loans are ignored', function()
    local W, andar = standard()
    -- the debtor gives the lump sum and Andar the per-turn payments: Andar is the borrower
    enact(W, 0, 1, { { from = 1, amount = 300, duration = 0 }, { from = 0, amount = 15, duration = 30 } })
    -- Gold per turn both ways
    enact(W, 0, 2, { { from = 0, amount = 5, duration = 30 }, { from = 2, amount = 5, duration = 30 } })
    check_eq(#ledger(W, andar), 0, 'borrowing and swaps are no loans')
    -- payments without a lump sum, a lump sum without payments
    enact(W, 0, 1, { { from = 1, amount = 15, duration = 30 } })
    enact(W, 0, 2, { { from = 0, amount = 100, duration = 0 } })
    check_eq(#ledger(W, andar), 0, 'payments without a lump sum, a lump sum without payments')
    -- a resource deal
    enact(W, 0, 1, { { from = 0, amount = 2, duration = 30, kind = 'RESOURCES' } })
    check_eq(#ledger(W, andar), 0, 'resources')
end)

test('loan: a deal between two other players is never recorded', function()
    local W, andar = standard()
    enact(W, 1, 2, { { from = 1, amount = 300, duration = 0 }, { from = 2, amount = 15, duration = 30 } })
    check_eq(#ledger(W, andar), 0, 'no entry')
    check_eq(num(andar, K.DEBTS), 0, 'count')
end)

test('loan: the one-time gold the debtor adds is netted off the principal; unequal per-turn durations are not a loan', function()
    local W, andar = standard()
    enact(W, 0, 1, { { from = 0, amount = 300, duration = 0 }, { from = 1, amount = 50, duration = 0 }, { from = 1, amount = 15, duration = 30 } })
    check_eq(ledger(W, andar)[1].principal, 250, 'net lump sum')
    local W2, andar2 = standard()
    enact(W2, 0, 1, { { from = 0, amount = 300, duration = 0 }, { from = 1, amount = 15, duration = 30 }, { from = 1, amount = 5, duration = 20 } })
    check_eq(#ledger(W2, andar2), 0, 'mixed durations')
end)

test('loan: a second event for the same deal adds nothing', function()
    local W, andar = standard()
    standard_loan(W)
    W.fire('Events.DiplomacyDealEnacted', 0, 1)
    W.fire('Events.DiplomacyDealEnacted', 1, 0)
    check_eq(#ledger(W, andar), 1, 'still one')
    check_eq(logged(W, 'reads as a loan but no payment without a loan matches it'), 2, 'each repeat is logged')
end)

test('loan: several loans to the same player, in one turn and later, identical ones included', function()
    local W, andar = standard()
    enact(W, 0, 1, loan(1, 300, 5, 30))
    enact(W, 0, 1, loan(1, 100, 5, 30))                 -- the same payment terms, another principal
    enact(W, 0, 1, loan(1, 100, 5, 30))                 -- an identical one
    turn(W, 14)
    enact(W, 0, 1, loan(1, 200, 2, 5))
    local list = ledger(W, andar)
    check_eq(#list, 4, 'four entries')
    check_eq(list[1].principal, 300, 'first')
    check_eq(list[2].principal, 100, 'second')
    check_eq(list[3].principal, 100, 'third')
    check_eq(list[4].principal, 200, 'fourth')
    check_eq(list[4].enacted, 14, 'enacted turn of its own')
    turn(W, 15)
    check_eq(#ledger(W, andar), 4, 'every payment is claimed by one entry')
end)

test('loan: the deal the debtor proposed and Andar accepted, whichever party and working-deal slot the engine gives', function()
    for _, args in ipairs({ { 1, 0 }, { 0, 1 } }) do
        for _, slot in ipairs(ALL_SLOTS) do
            local W, andar = standard()
            enact(W, 1, 0, loan(1, 300, 15, 30), { args = args, slots = { slot } })
            check_eq(#ledger(W, andar), 1, 'args ' .. args[1] .. ',' .. args[2] .. ' direction ' .. slot[1] .. ' swapped ' .. tostring(slot[2]))
        end
    end
end)

test('loan: an AI Andar is read the same way', function()
    local W = world()
    local andar = add_player(W, 0, { leader = LEADER })
    add_player(W, 1, { civ = 'CIVILIZATION_ROME' })
    enact(W, 1, 0, loan(1, 300, 15, 30))
    check_eq(#ledger(W, andar), 1, 'recorded')
end)

test('loan: a loan still in the working deal is not recorded again by a later deal with the same payment', function()
    local W, andar = standard()
    standard_loan(W)
    -- the debtor then pays the same amount for resources: its working deal is the resource deal, without a lump sum
    enact(W, 0, 1, { { from = 0, amount = 1, duration = 30, kind = 'RESOURCES' }, { from = 1, amount = 15, duration = 30 } })
    check_eq(#ledger(W, andar), 1, 'no loan')
    -- an event while the old working deal is still there: its payment is already held by the entry
    local W2, andar2 = standard()
    standard_loan(W2)
    W2.fire('Events.DiplomacyDealEnacted', 0, 1)
    check_eq(#ledger(W2, andar2), 1, 'no second entry')
end)

test('loan: a working deal whose payment is not in the active deals is not recorded, and the event without players is logged', function()
    local W, andar = standard()
    standard_loan(W)
    cancel(W, 0, 1)
    W.players[0]:SetProperty(K.DEBTS, 0)
    W.fire('Events.DiplomacyDealEnacted', 0, 1)
    check_eq(#ledger(W, andar), 0, 'nothing')
    check_eq(logged(W, 'reads as a loan but no payment'), 1, 'logged')
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(logged(W, 'deal enacted without two player ids'), 1, 'logged')
end)

test('loan: an unreadable deal manager changes nothing and is logged, not raised', function()
    local W, andar = standard()
    standard_loan(W)
    W.dealsFail = true
    turn(W, 11)
    enact(W, 0, 1, loan(1, 100, 5, 30))
    check_eq(#ledger(W, andar), 1, 'ledger kept')
    check_eq(andar.goldChanges[1], nil, 'no spread is paid on a scan that failed')
    check(logged(W, 'not readable') >= 2, 'logged')
    local W2, andar2 = standard()
    W2.workingFail = true
    standard_loan(W2)
    check_eq(#ledger(W2, andar2), 0, 'no principal without the working deal')
    check(logged(W2, 'no working deal') >= 1, 'the failure of the read is in the log')
end)

test('loan: without DealDirection in the script state the two directions 0 and 1 are read', function()
    local W, andar = standard()
    DealDirection = nil
    standard_loan(W)
    check_eq(#ledger(W, andar), 1, 'recorded')
end)

-- ---------------------------------------------------------------- spread

test('spread: ANDAR_INTEREST of the eligible principal is paid evenly over the term, once per turn', function()
    local W, andar = standard()
    standard_loan(W)                        -- 300, ceiling 0.25 x 40 x 30 = 300: all of it is eligible
    check_eq(ledger(W, andar)[1].eligible, 300, 'eligible')
    local before = andar.gold
    turn(W, 11)
    check_eq(andar.gold - before, 1, '0.1 x 300 / 30 = 1 Gold at the first turn after the deal')
    turn(W, 11)                              -- the same turn once more: no second payment
    check_eq(andar.gold - before, 1, 'repeating a turn start pays nothing again')
end)

test('spread: a whole term pays the interest once: 30 ticks, the last one in the turn the deal runs out', function()
    local W, andar = standard()
    standard_loan(W)
    local before = andar.gold
    for t = 11, 39 do
        turn(W, t)
    end
    check_eq(andar.gold - before, 29, 'turns 11 to 39 while the deal is active')
    cancel(W, 0, 1)                          -- the payment is gone at its last turn
    turn(W, 40)
    check_eq(andar.gold - before, 30, 'the expiry turn pays the last tick: 30 = 0.1 x 300')
    check_eq(#ledger(W, andar), 0, 'written off')
    turn(W, 41)
    check_eq(andar.gold - before, 30, 'nothing after the write-off')
    check_eq(andar.units[1].abilities[ABILITY], nil, 'no recovery ability on a loan that ran out normally')
end)

test('spread: a scan between turn starts keeps a loan at its end, so the last tick is still paid', function()
    local W, andar = standard()
    standard_loan(W)
    local before = andar.gold
    for t = 11, 39 do turn(W, t) end
    W.turn = 40
    cancel(W, 0, 1)
    W.fire('Events.DiplomacyDealExpired', 0, 1)          -- before the turn start of Andar
    check_eq(#ledger(W, andar), 1, 'kept for the turn start')
    turn(W, 40)
    check_eq(andar.gold - before, 30, 'all 30 ticks')
    check_eq(#ledger(W, andar), 0, 'written off')
end)

test('spread: a payment that stays one turn past the term pays no extra tick', function()
    local W, andar = standard()
    standard_loan(W)
    local before = andar.gold
    for t = 11, 40 do turn(W, t) end
    check_eq(#ledger(W, andar), 1, 'still paying at turn 40')
    cancel(W, 0, 1)
    turn(W, 41)
    check_eq(andar.gold - before, 30, '0.1 x 300 and not more')
    check_eq(#ledger(W, andar), 0, 'written off')
end)

test('spread: the per-turn payment counts only up to a quarter of the debtor income (T13 model, balance-analysis 4.7)', function()
    local W, andar, debtor = standard()
    debtor.income = 29                      -- the weakest debtor at turn 81 in the model
    standard_loan(W)
    check_eq(ledger(W, andar)[1].eligible, 217, 'floor(0.25 x 29 x 30)')
    debtor.income = 400
    local W2, andar2 = standard()
    W2.players[1].income = 400
    standard_loan(W2)
    check_eq(ledger(W2, andar2)[1].eligible, 300, 'a rich debtor: capped by the principal itself')
    local W3, andar3 = standard()
    W3.players[1].income = 0
    standard_loan(W3)
    check_eq(ledger(W3, andar3)[1].eligible, 0, 'no income, no spread')
end)

test('spread: fractions accumulate in thousandths and pay out whole Gold', function()
    local W, andar, debtor = standard()
    debtor.income = 29
    standard_loan(W)                        -- eligible 217: floor(0.1 x 217 x 1000 / 30) = 723 thousandths per turn
    local before, paid = andar.gold, {}
    for t = 11, 14 do
        turn(W, t)
        table.insert(paid, andar.gold - before)
    end
    check_eq(paid[1], 0, 'turn 1: 0.723')
    check_eq(paid[2], 1, 'turn 2: 1.446 pays 1')
    check_eq(paid[3], 2, 'turn 3: 2.169 total')
    check_eq(paid[4], 2, 'turn 4: 2.892 total')
    check_eq(num(andar, K.REMAINDER), 2892 - 2000, 'the remainder waits')
end)

test('spread: no spread is paid for an entry in default', function()
    local W, andar = standard()
    standard_loan(W)
    turn(W, 15)
    local before = andar.gold
    andar.war[1] = true
    W.fire('Events.DiplomacyDeclareWar', 1, 0)
    cancel(W, 0, 1)
    turn(W, 16)
    check_eq(andar.gold - before, 0, 'the default pays nothing')
end)

-- ---------------------------------------------------------------- default and full recovery

-- The debtor declares on turn atTurn; as in the engine the payment leaves the active deals only when the next turn is processed.
local function default_at(W, andar, debtor, atTurn)
    standard_loan(W)
    turn(W, atTurn - 1)
    andar.war[1], debtor.war[0] = true, true
    W.turn = atTurn
    W.fire('Events.DiplomacyDeclareWar', 1, 0)
end

test('default: the debtor declaring war inside the term opens the recovery; the pool is half the unpaid payments, paid in five slices', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 28)        -- 12 turns left: 15 x 12 = 180 unpaid, half is 90
    local e = ledger(W, andar)[1]
    check_eq(e.state, 1, 'default')
    check_eq(e.pool, 90, 'pool')
    check_eq(e.slice, 18, 'one slice of five')
    check_eq(andar.units[1].abilities[ABILITY], 1, 'warrior has the recovery ability')
    check_eq(andar.units[2].abilities[ABILITY], 1, 'archer too')
    check_eq(andar.units[3].abilities[ABILITY], nil, 'the settler does not fight')
end)

test('default: the next scan keeps the default and does not mark it again', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 28)
    cancel(W, 0, 1)
    turn(W, 29)
    W.fire('Events.DiplomacyDealExpired', 0, 1)
    local list = ledger(W, andar)
    check_eq(#list, 1, 'one entry')
    check_eq(list[1].state, 1, 'still in default')
    check_eq(list[1].pool, 90, 'pool unchanged')
    check_eq(andar.units[1].abilityCalls, 1, 'the ability was switched on once')
end)

test('default: the same entry is found even when only the war is reported by the turn scan (no event)', function()
    local W, andar, debtor = standard()
    standard_loan(W)
    turn(W, 27)
    cancel(W, 0, 1)
    andar.war[1], debtor.war[0] = true, true
    turn(W, 28)                              -- no DiplomacyDeclareWar event: the deal is gone before its term and the war is on
    local e = ledger(W, andar)[1]
    check(e ~= nil and e.state == 1, 'treated as the debtor starting the war')
end)

test('default: a war Andar started himself is not a default', function()
    local W, andar, debtor = standard()
    standard_loan(W)
    turn(W, 20)
    andar.war[1], debtor.war[0] = true, true
    W.fire('Events.DiplomacyDeclareWar', 0, 1)
    check_eq(ledger(W, andar)[1].state, 0, 'the payment is still there in the turn of the declaration')
    cancel(W, 0, 1)
    turn(W, 21)
    check_eq(#ledger(W, andar), 0, 'the cancelled loan is written off without a recovery')
    check_eq(andar.units[1].abilities[ABILITY], nil, 'no ability')
    check_eq(andar.props[K.WAR_BY .. 1], 0, 'the declarer is recorded as Andar (id 0)')
end)

test('default: a debtor that declares war after the term is not in default', function()
    local W, andar, debtor = standard()
    standard_loan(W)
    turn(W, 40)
    cancel(W, 0, 1)
    turn(W, 41)
    check_eq(#ledger(W, andar), 0, 'written off at the end of the term')
    andar.war[1], debtor.war[0] = true, true
    W.fire('Events.DiplomacyDeclareWar', 1, 0)
    check_eq(#ledger(W, andar), 0, 'nothing to default')
    check_eq(andar.units[1].abilities[ABILITY], nil, 'no ability')
end)

test('default: a war between two other players changes nothing', function()
    local W, andar = standard()
    standard_loan(W)
    W.fire('Events.DiplomacyDeclareWar', 1, 2)
    check_eq(ledger(W, andar)[1].state, 0, 'still open')
end)

test('default: a war declared in the last turn of the term stays a default when the payment leaves at the next turn', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 39)
    cancel(W, 0, 1)
    turn(W, 40)
    local list = ledger(W, andar)
    check_eq(#list, 1, 'not written off as run out')
    check_eq(list[1].state, 1, 'default')
    check_eq(logged(W, 'ran out its term'), 0, 'no expiry line')
end)

test('default: a unit built during the recovery gets the ability, and the ability follows the ledger off again at peace', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 28)
    local fresh = add_unit(andar, 20, WARRIOR, 6, 3)
    W.fire('Events.UnitAddedToMap', 0, 20)
    check_eq(fresh.abilities[ABILITY], 1, 'new warrior')
    local settler = add_unit(andar, 21, SETTLER, 6, 4)
    W.fire('Events.UnitAddedToMap', 0, 21)
    check_eq(settler.abilities[ABILITY], nil, 'new settler')
    andar.war[1], debtor.war[0] = nil, nil
    W.fire('Events.DiplomacyMakePeace', 1, 0)
    check_eq(#ledger(W, andar), 0, 'the entry is closed at peace')
    check_eq(num(andar, K.DEBTS), 0, 'count')
    check_eq(andar.units[1].abilities[ABILITY], 0, 'warrior back to 0')
    check_eq(fresh.abilities[ABILITY], 0, 'the new warrior back to 0')
    check_eq(andar.units[3].abilities[ABILITY], nil, 'settler untouched')
end)

test('default: peace seen only by the turn scan (no event) also ends it; a dead debtor ends it', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 28)
    andar.war[1], debtor.war[0] = nil, nil
    turn(W, 29)
    check_eq(#ledger(W, andar), 0, 'closed without the peace event')
    check_eq(andar.units[1].abilities[ABILITY], 0, 'ability off')
    local W2, andar2, debtor2 = standard()
    default_at(W2, andar2, debtor2, 28)
    debtor2.alive = false
    turn(W2, 29)
    check_eq(#ledger(W2, andar2), 0, 'a debtor that died ends it')
end)

test('default: two debtors, the ability stays until the last war ends', function()
    local W, andar, debtor, third = standard()
    enact(W, 0, 1, loan(1, 300, 15, 30))
    enact(W, 0, 2, loan(2, 200, 10, 20))
    check_eq(#ledger(W, andar), 2, 'two loans')
    turn(W, 15)
    andar.war[1], debtor.war[0], andar.war[2], third.war[0] = true, true, true, true
    W.fire('Events.DiplomacyDeclareWar', 1, 0)
    W.fire('Events.DiplomacyDeclareWar', 2, 0)
    check_eq(andar.units[1].abilities[ABILITY], 1, 'on')
    andar.war[1], debtor.war[0] = nil, nil
    W.fire('Events.DiplomacyMakePeace', 0, 1)
    check_eq(#ledger(W, andar), 1, 'one entry left')
    check_eq(andar.units[1].abilities[ABILITY], 1, 'still on while the second war runs')
    andar.war[2], third.war[0] = nil, nil
    W.fire('Events.DiplomacyMakePeace', 2, 0)
    check_eq(andar.units[1].abilities[ABILITY], 0, 'off at the last peace')
end)

test('recovery: pillaging the debtor land pays one slice, a district two, never more than the pool', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 28)        -- pool 90, slice 18
    Map.GetPlot(3, 3).owner = 1
    Map.GetPlot(4, 3).owner = 2
    local before = andar.gold
    W.fire('GameEvents.OnPillage', 0, 10, 1, -1)
    check_eq(andar.gold - before, 18, 'an improvement')
    check_eq(ledger(W, andar)[1].pool, 72, 'pool')
    W.fire('GameEvents.OnPillage', 0, 10, -1, 5)
    check_eq(andar.gold - before, 18 + 36, 'a district building: two slices')
    W.fire('GameEvents.OnPillage', 0, 11, 1, -1)      -- the archer stands on land of a third player
    check_eq(andar.gold - before, 54, 'land of someone else pays nothing')
    for _ = 1, 5 do W.fire('GameEvents.OnPillage', 0, 10, -1, 5) end
    check_eq(andar.gold - before, 90, 'the whole pool and not a coin more')
    check_eq(ledger(W, andar)[1].pool, 0, 'pool empty')
    check_eq(ledger(W, andar)[1].state, 1, 'the recovery bonus still stands until the war ends')
end)

test('recovery: a pillage by someone else, with no default, or an event without the flags, pays correctly', function()
    local W, andar, debtor = standard()
    standard_loan(W)
    Map.GetPlot(3, 3).owner = 1
    local before = andar.gold
    W.fire('GameEvents.OnPillage', 0, 10, 1, -1)
    check_eq(andar.gold - before, 0, 'no default, no payment')
    default_at(W, andar, debtor, 28)
    before = andar.gold
    W.fire('GameEvents.OnPillage', 1, 99, 1, -1)
    W.fire('GameEvents.OnPillage', 0, 77, 1, -1)      -- a unit that does not exist
    check_eq(andar.gold - before, 0, 'other players and unknown units')
    W.fire('GameEvents.OnPillage', 0, 10)                -- arity varies: only the first two arguments
    check_eq(andar.gold - before, 18, 'a missing flag counts as an improvement')
end)

test('recovery: a default with the last turn of the term left has an empty pool but still switches the ability on', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 39)         -- one turn left: 15 unpaid, half is 7
    local e = ledger(W, andar)[1]
    check_eq(e.pool, 7, 'floor(7.5)')
    check_eq(e.slice, 2, 'ceil(7 / 5)')
    local W2, andar2, debtor2 = standard()
    standard_loan(W2)
    turn(W2, 39)
    cancel(W2, 0, 1)
    andar2.war[1], debtor2.war[0] = true, true
    W2.turn = 40
    W2.fire('Events.DiplomacyDeclareWar', 1, 0)
    check_eq(ledger(W2, andar2)[1].state, 0, 'at the expiry turn itself no default is marked')
    turn(W2, 40)
    check_eq(#ledger(W2, andar2), 0, 'the scan finds an expired loan and writes it off')
end)

-- ---------------------------------------------------------------- ledger persistence

test('ledger: entries round-trip through the property encoding and survive a load', function()
    local W, andar, debtor = standard()
    default_at(W, andar, debtor, 28)
    cancel(W, 0, 1)
    W.turn = 25
    enact(W, 0, 2, loan(2, 120, 6, 20))
    local list = ledger(W, andar)
    check_eq(#list, 2, 'a default and an open loan')
    local text = W.Andar.Encode(list[1])
    check_eq(text, '1,10,30,300,300,15,1,90,18', 'field order')
    local back = W.Andar.Decode(text)
    check(back ~= nil and back.pool == 90 and back.slice == 18 and back.eligible == 300, 'decoded')
    -- a load: a new script instance on the same properties
    local W2 = W
    W2.handlers = {}
    local again = W2.load()
    local loaded = again.LoadLedger(andar)
    check_eq(#loaded, 2, 'two entries after the load')
    check_eq(loaded[1].state, 1, 'default kept')
    check_eq(loaded[2].enacted, 25, 'open loan kept')
    W2.turn = 29
    W2.fire('Events.LoadScreenClose')
    local after = again.LoadLedger(andar)
    check_eq(#after, 2, 'the load hook does not duplicate or drop anything')
    check_eq(again.Encode(after[2]), '2,25,20,120,120,6,0,0,0', 'the principal survives although the active deals do not hold it')
end)

test('ledger: garbage in a property is skipped, a shortened ledger clears the stale properties', function()
    local W, andar = standard()
    andar:SetProperty(K.DEBTS, 3)
    andar:SetProperty(K.DEBTS .. '_1', 'x,y')
    andar:SetProperty(K.DEBTS .. '_2', '1,10,30,300,300,15,0,0,0')
    andar:SetProperty(K.DEBTS .. '_3', nil)
    check_eq(#ledger(W, andar), 1, 'only the good entry')
    W.Andar.SaveLedger(andar, {})
    check_eq(andar.props[K.DEBTS .. '_2'], nil, 'stale entry cleared')
    check_eq(num(andar, K.DEBTS), 0, 'count')
end)

-- ---------------------------------------------------------------- keep fee bonus and visibility

test('keep fee: Andar gets the item and ceiling bonus at the turn start, nobody else does', function()
    local W, andar = standard()
    local other = W.players[1]
    turn(W, 11)
    check_eq(andar.props[K.ITEM_PLUS], 0.5, 'ANDAR_ITEM_PLUS')
    check_eq(andar.props[K.CAP_PLUS], 2, 'ANDAR_CAP_PLUS')
    check_eq(other.props[K.ITEM_PLUS], nil, 'a foreign player')
    W.fire('GameEvents.PlayerTurnStarted', 1)
    check_eq(other.props[K.ITEM_PLUS], nil, 'a foreign turn start')
end)

test('keep fee: the formula in Mithril reads the written bonus (one copy of the formula)', function()
    local W, andar = standard()
    turn(W, 11)
    local mithril = assert(loadfile(MOD_ROOT .. '/src/Scripts/TsoDTL_Mithril.lua'))()
    local fee = mithril.KeepFee({ gw = 4 }, andar.props[K.ITEM_PLUS], andar.props[K.CAP_PLUS])
    check_eq(fee, 6, 'four Great Works of 1.5 reach the raised ceiling of 6 (balance-analysis 4.6)')
end)

test('keep fee: the bonus reaches the script the first time even if only the load hook ran', function()
    local W, andar = standard()
    W.fire('Events.LoadScreenClose')
    check_eq(andar.props[K.ITEM_PLUS], 0.5, 'written by the load hook')
end)

test('visibility: +1 on every nation that hosts a branch, taken back when the branch is gone, held across repeats', function()
    local W, andar = standard()
    andar:SetProperty(K.REG, '1:4:3:3:-1;2:7:5:5:3')
    andar.vis[1], andar.vis[2] = 1, 0
    turn(W, 11)
    check_eq(andar.vis[1], 2, 'host 1: 1 -> 2')
    check_eq(andar.vis[2], 1, 'host 2: 0 -> 1')
    turn(W, 12)
    check_eq(andar.vis[1], 2, 'a repeat does not stack')
    check_eq(andar.vis[2], 1, 'a repeat does not stack')
    andar:SetProperty(K.REG, '2:7:5:5:3')
    turn(W, 13)
    check_eq(andar.vis[1], 1, 'host 1 gone: back to the engine value')
    check_eq(andar.vis[2], 1, 'host 2 kept')
    andar.vis[2] = 0                         -- the engine recomputed the level and dropped the extra point
    turn(W, 14)
    check_eq(andar.vis[2], 1, 'raised again')
    andar:SetProperty(K.REG, nil)
    turn(W, 15)
    check_eq(andar.vis[2], 0, 'no branch left')
end)

test('visibility: a level the engine drops after the turn start is set again when the turn goes live', function()
    local W, andar = standard()
    andar:SetProperty(K.REG, '1:4:3:3:-1')
    turn(W, 11)
    andar.vis[1] = 0                         -- the engine worked the level out again after the turn start
    W.fire('Events.PlayerTurnActivated', 0, true)
    check_eq(andar.vis[1], 1, 'raised when the turn is live')
    W.fire('Events.PlayerTurnActivated', 0, false)
    check_eq(andar.vis[1], 1, 'a repeat does not stack')
    andar.vis[1] = 0
    W.fire('Events.PlayerTurnActivated', 1, true)
    check_eq(andar.vis[1], 0, 'another player\'s turn changes nothing')
end)

test('visibility: no registry, no change; a registry entry naming Andar himself is ignored', function()
    local W, andar = standard()
    turn(W, 11)
    check_eq(andar.vis[1], nil, 'nothing set')
    andar:SetProperty(K.REG, '0:4:3:3:-1')
    turn(W, 12)
    check_eq(andar.vis[0], nil, 'no visibility on himself')
end)

test('other leaders: a Talronde player of another leader runs none of it', function()
    local W = world()
    local heragor = add_player(W, 0, { leader = 'LEADER_TSOD_TALRONDE_HERAGOR', human = true })
    add_player(W, 1, { civ = 'CIVILIZATION_ROME' })
    enact(W, 0, 1, loan(1, 300, 15, 30))
    turn(W, 11)
    check_eq(num(heragor, K.DEBTS), 0, 'no ledger')
    check_eq(heragor.props[K.ITEM_PLUS], nil, 'no bonus')
end)

-- ---------------------------------------------------------------- full recovery: plot marks and the two abilities

local function add_district(player, typeName, x, y, unfinished)
    local index = GameInfo.Districts[typeName].Index
    table.insert(player.districts, {
        GetType = function() return index end, GetX = function() return x end, GetY = function() return y end,
        IsComplete = function() return not unfinished end,
    })
end

local function plot(x, y) return Map.GetPlot(x, y) end
local function mark(key, x, y) return plot(x, y):GetProperty(key) or 0 end

local function marked(key)
    local list = {}
    for index = 0, 143 do
        local p = Map.GetPlotByIndex(index)
        if (p:GetProperty(key) or 0) >= 1 then table.insert(list, p:GetX() .. ',' .. p:GetY()) end
    end
    return table.concat(list, ' ')
end

local function move(W, unit, x, y, event)
    unit.x, unit.y = x, y
    W.fire('Events.' .. (event or 'UnitMoveComplete'), unit.owner, unit.id, x, y)
end

local function remove_unit(player, unit)
    for i, u in ipairs(player.units) do
        if u == unit then table.remove(player.units, i); return end
    end
end

-- What the two requirement sets of Core/TsoDTL_Andar.sql give an attack: the attacker's ability together with the mark on the defender's plot.
local function bonus(attacker, defender)
    local p, total = plot(defender.x, defender.y), 0
    if (attacker.abilities[ABILITY] or 0) > 0 and (p:GetProperty(HERE_DEBTOR) or 0) >= 1 then total = total + 5 end
    if (attacker.abilities[ABILITY_DEBTOR] or 0) > 0 and (p:GetProperty(HERE_CREDITOR) or 0) >= 1 then total = total - 5 end
    return total
end

-- Standard world with a debtor army and holdings and a third army, the loan made at turn 10. Returns a table of the pieces.
local function armies()
    local W, andar, debtor, third = standard()
    local t = { W = W, andar = andar, debtor = debtor, third = third }
    t.a1, t.a2 = andar.units[1], andar.units[2]                        -- warrior 3,3 and archer 4,3; settler at 5,3
    t.d1 = add_unit(debtor, 30, WARRIOR, 3, 4)
    t.d2 = add_unit(debtor, 31, ARCHER, 6, 6)
    add_unit(debtor, 32, SETTLER, 7, 7)
    t.t1 = add_unit(third, 40, WARRIOR, 2, 3)
    W.city(debtor, 1, 9, 9)
    add_district(debtor, CENTER, 9, 9)
    add_district(debtor, ENCAMPMENT, 8, 9)
    add_district(debtor, ENCAMPMENT, 10, 9, true)
    add_district(debtor, CAMPUS, 9, 8)
    W.city(third, 2, 1, 1)
    add_district(third, ENCAMPMENT, 1, 2)
    return t
end

local function armies_at_war()
    local t = armies()
    default_at(t.W, t.andar, t.debtor, 28)
    return t
end

local function peace(t, player, id)
    t.andar.war[id], player.war[0] = nil, nil
    t.W.fire('Events.DiplomacyMakePeace', id, 0)
end

test('marks: a loan without a default writes no mark, no list and no debtor ability, whatever moves', function()
    local t = armies()
    standard_loan(t.W)
    turn(t.W, 11)
    move(t.W, t.d1, 4, 4)
    move(t.W, t.a1, 3, 2)
    local fresh = add_unit(t.debtor, 33, WARRIOR, 5, 5)
    t.W.fire('Events.UnitAddedToMap', 1, 33)
    t.W.fire('Events.UnitRemovedFromMap', 1, 33)
    t.W.fire('Events.CityTransfered', 1, 1)
    t.W.fire('Events.LoadScreenClose')
    check_eq(t.W.plotWrites, 0, 'no plot property written')
    check_eq(t.andar.props[PLOTS_DEBTOR], nil, 'no debtor list')
    check_eq(t.andar.props[PLOTS_CREDITOR], nil, 'no creditor list')
    check_eq(t.andar.props[FORECLOSED], nil, 'no foreclosed players')
    check_eq(t.d1.abilityCalls + fresh.abilityCalls, 0, 'no ability touched')
end)

test('marks: the default marks the debtor units, City Center and Encampment and the units of Andar, and switches both abilities', function()
    local t = armies_at_war()
    check_eq(marked(HERE_DEBTOR), '3,4 6,6 8,9 9,9', 'two warriors and archers, Encampment and City Center; not the settler, the campus or an unfinished one')
    check_eq(marked(HERE_CREDITOR), '3,3 4,3', 'the warrior and the archer of Andar, not the settler')
    check_eq(t.andar.props[FORECLOSED], '1', 'the debtor')
    check_eq(t.d1.abilities[ABILITY_DEBTOR], 1, 'debtor warrior')
    check_eq(t.d2.abilities[ABILITY_DEBTOR], 1, 'debtor archer')
    check_eq(t.debtor.units[3].abilities[ABILITY_DEBTOR], nil, 'the debtor settler does not fight')
    check_eq(t.t1.abilities[ABILITY_DEBTOR], nil, 'the third player')
    check_eq(t.a1.abilities[ABILITY_DEBTOR], nil, 'Andar has no penalty')
    check_eq(t.d1.abilities[ABILITY], nil, 'the debtor has no bonus')
end)

test('marks: only fights between Andar and the debtor get a number, on both sides', function()
    local t = armies_at_war()
    check_eq(bonus(t.a1, t.d1), 5, 'Andar attacks the debtor')
    check_eq(bonus(t.a2, t.d2), 5, 'Andar at range attacks the debtor')
    check_eq(bonus(t.a1, { x = 9, y = 9 }), 5, 'Andar attacks the City Center')
    check_eq(bonus(t.a1, { x = 8, y = 9 }), 5, 'Andar attacks the Encampment')
    check_eq(bonus(t.a1, t.t1), 0, 'Andar attacks a third player')
    check_eq(bonus(t.a1, { x = 1, y = 2 }), 0, 'Andar attacks a third Encampment')
    check_eq(bonus(t.d1, t.a1), -5, 'the debtor attacks Andar')
    check_eq(bonus(t.d1, t.t1), 0, 'the debtor attacks a third player')
    check_eq(bonus(t.t1, t.a1), 0, 'a third player attacks Andar')
    check_eq(bonus(t.t1, t.d1), 0, 'a third player attacks the debtor')
end)

test('marks: a unit takes its mark along; a plot another unit of its side still holds keeps the mark', function()
    local t = armies_at_war()
    local W = t.W
    move(W, t.d1, 4, 4)
    check_eq(mark(HERE_DEBTOR, 4, 4), 1, 'new plot')
    check_eq(mark(HERE_DEBTOR, 3, 4), 0, 'old plot cleared')
    check_eq(bonus(t.a1, t.d1), 5, 'still +5 after the move')
    local air = add_unit(t.debtor, 34, WARRIOR, 4, 4)                  -- a second unit of the side on the same plot
    W.fire('Events.UnitAddedToMap', 1, 34)
    move(W, t.d1, 4, 5)
    check_eq(mark(HERE_DEBTOR, 4, 4), 1, 'held by the other unit')
    move(W, air, 5, 5, 'UnitTeleported')
    check_eq(mark(HERE_DEBTOR, 4, 4), 0, 'cleared once both left')
    check_eq(mark(HERE_DEBTOR, 5, 5), 1, 'the teleport is followed')
    move(W, t.d1, 9, 9)
    move(W, t.d1, 10, 10)
    check_eq(mark(HERE_DEBTOR, 9, 9), 1, 'the City Center stays marked after the garrison leaves')
    move(W, t.a1, 3, 2)
    check_eq(mark(HERE_CREDITOR, 3, 2), 1, 'Andar unit moved')
    check_eq(mark(HERE_CREDITOR, 3, 3), 0, 'old plot of Andar cleared')
    check_eq(bonus(t.d1, t.a1), -5, 'still -5 after the move')
end)

test('marks: only the side of the moving unit is recounted; the unit of a third player changes nothing', function()
    local t = armies_at_war()
    local before = t.W.plotWrites
    move(t.W, t.t1, 2, 2)
    check_eq(t.W.plotWrites, before, 'third player')
    t.a1.x = 2                                                          -- Andar moved without an event
    t.a1.y = 5
    move(t.W, t.d1, 4, 4)
    check_eq(mark(HERE_CREDITOR, 3, 3), 1, 'the creditor marks were not touched by the debtor move')
    check_eq(mark(HERE_CREDITOR, 2, 5), 0, 'and not recounted')
    turn(t.W, 29, 1)
    check_eq(mark(HERE_CREDITOR, 2, 5), 1, 'the next turn start of any player recounts both sides')
    check_eq(mark(HERE_CREDITOR, 3, 3), 0, 'stale mark gone')
end)

test('marks: a unit killed or removed loses its mark, even while it is still listed; a new unit is marked and gets the ability', function()
    local t = armies_at_war()
    local W = t.W
    t.d1.dead = true                                                    -- delayed death: still in the list
    W.fire('Events.UnitKilledInCombat', 1, 30, 0, 10)
    check_eq(mark(HERE_DEBTOR, 3, 4), 0, 'killed')
    W.fire('Events.UnitRemovedFromMap', 1, 31)                          -- the event comes before the entry leaves the list
    check_eq(mark(HERE_DEBTOR, 6, 6), 0, 'removed')
    remove_unit(t.debtor, t.d2)
    remove_unit(t.andar, t.a2)
    W.fire('Events.UnitRemovedFromMap', 0, 11)
    check_eq(mark(HERE_CREDITOR, 4, 3), 0, 'an Andar unit too')
    check_eq(mark(HERE_CREDITOR, 3, 3), 1, 'the other stays')
    local fresh = add_unit(t.debtor, 35, WARRIOR, 7, 6)
    W.fire('Events.UnitAddedToMap', 1, 35)
    check_eq(fresh.abilities[ABILITY_DEBTOR], 1, 'new debtor unit gets the penalty')
    check_eq(mark(HERE_DEBTOR, 7, 6), 1, 'and its plot is marked')
    local own = add_unit(t.andar, 36, WARRIOR, 1, 6)
    W.fire('Events.UnitAddedToMap', 0, 36)
    check_eq(own.abilities[ABILITY], 1, 'new Andar unit gets the bonus')
    check_eq(mark(HERE_CREDITOR, 1, 6), 1, 'and its plot is marked')
end)

test('marks: repeating the reconciliation writes nothing and toggles nothing', function()
    local t = armies_at_war()
    local writes, calls = t.W.plotWrites, t.d1.abilityCalls + t.a1.abilityCalls
    local list = t.andar.props[PLOTS_DEBTOR]
    for _ = 1, 3 do t.W.Andar.SyncForeclosure() end
    turn(t.W, 29)
    turn(t.W, 29, 1)
    t.W.fire('Events.LoadScreenClose')
    check_eq(t.W.plotWrites, writes, 'no plot write')
    check_eq(t.d1.abilityCalls + t.a1.abilityCalls, calls, 'no ability toggle')
    check_eq(t.andar.props[PLOTS_DEBTOR], list, 'same list')
end)

test('marks: peace with the debtor clears every mark and list and switches both abilities off', function()
    local t = armies_at_war()
    move(t.W, t.d1, 4, 4)
    peace(t, t.debtor, 1)
    check_eq(marked(HERE_DEBTOR), '', 'debtor marks')
    check_eq(marked(HERE_CREDITOR), '', 'creditor marks')
    check_eq(t.andar.props[PLOTS_DEBTOR], nil, 'debtor list')
    check_eq(t.andar.props[PLOTS_CREDITOR], nil, 'creditor list')
    check_eq(t.andar.props[FORECLOSED], nil, 'foreclosed players')
    check_eq(t.d1.abilities[ABILITY_DEBTOR], 0, 'debtor warrior')
    check_eq(t.a1.abilities[ABILITY], 0, 'Andar warrior')
    check_eq(bonus(t.a1, t.d1), 0, 'no +5')
    check_eq(bonus(t.d1, t.a1), 0, 'no -5')
    local writes = t.W.plotWrites
    move(t.W, t.d1, 5, 5)
    check_eq(t.W.plotWrites, writes, 'quiet again')
end)

test('marks: two nations in default; peace with one clears only its marks and ability', function()
    local t = armies()
    local W = t.W
    enact(W, 0, 1, loan(1, 300, 15, 30))
    enact(W, 0, 2, loan(2, 200, 10, 20))
    turn(W, 15)
    t.andar.war[1], t.debtor.war[0], t.andar.war[2], t.third.war[0] = true, true, true, true
    W.fire('Events.DiplomacyDeclareWar', 1, 0)
    W.fire('Events.DiplomacyDeclareWar', 2, 0)
    check_eq(t.andar.props[FORECLOSED], '1;2', 'both')
    check_eq(bonus(t.a1, t.d1), 5, 'against the first')
    check_eq(bonus(t.a1, t.t1), 5, 'against the second')
    check_eq(bonus(t.a1, { x = 1, y = 2 }), 5, 'its Encampment')
    check_eq(bonus(t.t1, t.a1), -5, 'the second attacks')
    check_eq(bonus(t.a1, { x = 9, y = 9 }), 5, 'the first City Center')
    peace(t, t.debtor, 1)
    check_eq(t.andar.props[FORECLOSED], '2', 'one left')
    check_eq(bonus(t.a1, t.d1), 0, 'the first is free')
    check_eq(bonus(t.d1, t.a1), 0, 'and no longer penalised')
    check_eq(t.d1.abilities[ABILITY_DEBTOR], 0, 'ability off')
    check_eq(t.t1.abilities[ABILITY_DEBTOR], 1, 'ability of the second stays')
    check_eq(bonus(t.a1, t.t1), 5, 'the second still')
    check_eq(bonus(t.a1, { x = 9, y = 9 }), 0, 'the first City Center cleared')
    check_eq(mark(HERE_CREDITOR, 3, 3), 1, 'Andar still marked')
end)

test('marks: a City Center that changes hands, a dead debtor and an eliminated Andar are cleaned up', function()
    local t = armies_at_war()
    table.remove(t.debtor.cities, 1)
    table.remove(t.debtor.districts, 1)
    t.W.city(t.andar, 9, 9, 9)
    t.W.fire('Events.CityTransfered', 0, 9)
    check_eq(mark(HERE_DEBTOR, 9, 9), 0, 'the taken City Center')
    check_eq(mark(HERE_DEBTOR, 8, 9), 1, 'the Encampment the debtor keeps')
    t.debtor.alive = false
    turn(t.W, 29)
    check_eq(marked(HERE_DEBTOR), '', 'dead debtor')
    check_eq(marked(HERE_CREDITOR), '', 'nobody left to collect from')

    local t2 = armies_at_war()
    t2.andar.alive, t2.andar.units = false, {}
    turn(t2.W, 29, 2)                                                   -- another player's turn start
    check_eq(marked(HERE_DEBTOR), '', 'eliminated Andar: debtor marks')
    check_eq(marked(HERE_CREDITOR), '', 'eliminated Andar: creditor marks')
    check_eq(t2.d1.abilities[ABILITY_DEBTOR], 0, 'penalty off')
end)

test('marks: a load clears marks and abilities a save left behind and keeps the ones of an open default', function()
    local t = armies()
    standard_loan(t.W)
    plot(5, 5):SetProperty(HERE_DEBTOR, 1)
    plot(6, 5):SetProperty(HERE_CREDITOR, 1)
    t.andar:SetProperty(PLOTS_DEBTOR, tostring(plot(5, 5):GetIndex()))
    t.andar:SetProperty(PLOTS_CREDITOR, tostring(plot(6, 5):GetIndex()))
    t.andar:SetProperty(FORECLOSED, '2')
    t.t1.abilities[ABILITY_DEBTOR] = 1
    t.W.fire('Events.LoadScreenClose')
    check_eq(marked(HERE_DEBTOR), '', 'stale debtor mark')
    check_eq(marked(HERE_CREDITOR), '', 'stale creditor mark')
    check_eq(t.andar.props[PLOTS_DEBTOR], nil, 'list')
    check_eq(t.andar.props[FORECLOSED], nil, 'foreclosed list')
    check_eq(t.t1.abilities[ABILITY_DEBTOR], 0, 'stale ability')

    local t2 = armies_at_war()
    local debtorMarks, creditorMarks = marked(HERE_DEBTOR), marked(HERE_CREDITOR)
    plot(5, 5):SetProperty(HERE_DEBTOR, 1)
    t2.andar:SetProperty(PLOTS_DEBTOR, t2.andar.props[PLOTS_DEBTOR] .. ';' .. plot(5, 5):GetIndex())
    t2.W.handlers = {}
    t2.W.load()                                                          -- a new script instance on the same properties
    t2.W.fire('Events.LoadScreenClose')
    check_eq(marked(HERE_DEBTOR), debtorMarks, 'debtor marks as saved, the stale one gone')
    check_eq(marked(HERE_CREDITOR), creditorMarks, 'creditor marks as saved')
    check_eq(t2.d1.abilities[ABILITY_DEBTOR], 1, 'ability kept')
    check_eq(t2.a1.abilities[ABILITY], 1, 'bonus kept')
end)

-- ---------------------------------------------------------------- data (T41)

local function has_row(list, want, what) check(Stub.find_row(list, want) ~= nil, what) end

test('data: Core/TsoDTL_Andar.sql buys districts in Vault cities, adds the ability and the agenda; no Great Person purchase of any kind', function()
    local rows, agendas = Stub.rows('src/Core/TsoDTL_Andar.sql'), Stub.rows('src/Core/TsoDTL_LeaderAgendas.sql')
    local wrapper, inCity = 'TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS', 'TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY'
    has_row(rows.Modifiers, { ModifierId = inCity, ModifierType = 'MODIFIER_CITY_ADJUST_CAN_PURCHASE_DISTRICTS' }, 'the official district purchase effect')
    has_row(rows.ModifierArguments, { ModifierId = wrapper, Name = 'ModifierId', Value = inCity }, 'attached to the city by the wrapper')
    has_row(rows.Modifiers, { ModifierId = wrapper, SubjectRequirementSetId = 'REQSET_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT' }, 'the wrapper is gated')
    has_row(rows.RequirementArguments, { RequirementId = 'REQ_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT', Name = 'DistrictType',
                                         Value = 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT' }, 'gated on the Mithril Vault')
    has_row(rows.TraitModifiers, { TraitType = 'TRAIT_LEADER_TSOD_TALRONDE_ANDAR', ModifierId = wrapper }, 'attached to the leader trait')
    has_row(rows.ModifierArguments, { ModifierId = inCity, Name = 'CanPurchase', Value = '1' }, 'CanPurchase 1')
    for _, path in ipairs({ 'src/Core/TsoDTL_Andar.sql', 'src/Core/TsoDTL_LeaderAgendas.sql' }) do
        local sql = read(path):upper()
        check(not sql:find('GREAT_PERSON', 1, true), path .. ': no Great Person modifier')
        check(not sql:find('PURCHASE_GREAT', 1, true), path .. ': no Great Person purchase')
    end
    has_row(rows.Types, { Type = ABILITY, Kind = 'KIND_ABILITY' }, 'the Full Recovery ability')
    has_row(rows.UnitAbilities, { UnitAbilityType = ABILITY, Description = 'LOC_' .. ABILITY .. '_DESCRIPTION', Inactive = 1 }, 'inactive: only the script grants it')
    has_row(rows.ModifierArguments, { ModifierId = 'TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH', Name = 'Amount', Value = '5' }, 'ANDAR_DEFAULT_CS = 5')
    for _, tag in ipairs({ 'VICTORIES', 'DISTRICTS', 'BUILDINGS', 'UNITS', 'AGENDA_PSEUDOYIELDS' }) do
        has_row(agendas.AiLists, { ListType = 'TSOD_TALRONDE_ANDAR_' .. tag }, 'AI list ' .. tag)
    end
    has_row(agendas.HistoricalAgendas, { LeaderType = 'LEADER_TSOD_TALRONDE_ANDAR', AgendaType = 'AGENDA_TSOD_TALRONDE_ANDAR' }, 'historical agenda')
end)

test('data: each recovery modifier needs its owner attacking and the mark of the other side on the defender plot; the number is written once', function()
    local rows, sql = Stub.rows('src/Core/TsoDTL_Andar.sql'), read('src/Core/TsoDTL_Andar.sql')
    local function reqset(set, req)
        return Stub.find_row(rows.RequirementSetRequirements, { RequirementSetId = 'REQSET_TSOD_TALRONDE_ANDAR_' .. set, RequirementId = 'REQ_TSOD_TALRONDE_ANDAR_' .. req }) ~= nil
    end
    has_row(rows.Requirements, { RequirementId = 'REQ_TSOD_TALRONDE_ANDAR_ATTACKING', RequirementType = 'REQUIREMENT_PLAYER_IS_ATTACKING' }, 'attacker requirement')
    check(reqset('ATTACKS_DEBTOR', 'ATTACKING') and reqset('ATTACKS_DEBTOR', 'DEBTOR_HERE'), 'Andar side: attacking, defender on a debtor plot')
    check(reqset('ATTACKS_CREDITOR', 'ATTACKING') and reqset('ATTACKS_CREDITOR', 'CREDITOR_HERE'), 'debtor side: attacking, defender on a creditor plot')
    for name, key in pairs({ DEBTOR_HERE = HERE_DEBTOR, CREDITOR_HERE = HERE_CREDITOR }) do
        has_row(rows.RequirementArguments, { RequirementId = 'REQ_TSOD_TALRONDE_ANDAR_' .. name, Name = 'PropertyName', Value = key }, name .. ' reads the property the script writes')
    end
    has_row(rows.Modifiers, { ModifierId = 'TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH', ModifierType = 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',
                              SubjectRequirementSetId = 'REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR' }, 'Andar modifier gated')
    has_row(rows.Modifiers, { ModifierId = 'TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH', ModifierType = 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',
                              SubjectRequirementSetId = 'REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR' }, 'debtor modifier gated')
    has_row(rows.ModifierArguments, { ModifierId = 'TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH', Name = 'Amount', Value = '-5' }, 'the debtor loses the same number')
    check(sql:find("SELECT 'TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH', Name, %-Value") ~= nil, 'the debtor amount is taken from the Andar row')
    check(sql:find("%('TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH',%s+'Amount'") == nil, 'and not written a second time')
    has_row(rows.TypeTags, { Type = ABILITY_DEBTOR, Tag = 'CLASS_ALL_COMBAT_UNITS' }, 'the debtor ability reaches combat units')
    has_row(rows.UnitAbilities, { UnitAbilityType = ABILITY_DEBTOR, Description = 'LOC_' .. ABILITY_DEBTOR .. '_DESCRIPTION', Inactive = 1 }, 'inactive: only the script grants it')
    local text = read('src/Texts/TsoDTL_Text_Andar.sql')
    for _, tag in ipairs({ 'FORECLOSURE_NAME', 'FORECLOSURE_DESCRIPTION', 'FORECLOSURE_PREVIEW', 'FORECLOSED_NAME', 'FORECLOSED_DESCRIPTION', 'FORECLOSED_PREVIEW' }) do
        local key = "'LOC_ABILITY_TSOD_TALRONDE_ANDAR_" .. tag .. "'"
        check(text:find("('zh_Hans_CN', " .. key, 1, true) ~= nil and text:find("('en_US',      " .. key, 1, true) ~= nil, tag .. ' in both languages')
    end
end)

test('data: no Andar file, script or text grants anything about Great People', function()
    for _, path in ipairs({ 'src/Scripts/TsoDTL_Andar.lua', 'src/Texts/TsoDTL_Text_Andar.sql', 'src/Compat/TsoDTL_Compat_Leaders.sql' }) do
        local text = read(path):upper()
        check(not text:find('GREAT_PERSON', 1, true) and not text:find('GREATPERSON', 1, true), path .. ' has no Great Person rows')
    end
end)

test('data: the script constants equal the balance symbols', function()
    local lua = read('src/Scripts/TsoDTL_Andar.lua')
    check(lua:find('local ANDAR_ITEM_PLUS = 0.5 ', 1, true) ~= nil, 'ANDAR_ITEM_PLUS 0.5')
    check(lua:find('local ANDAR_CAP_PLUS = 2 ', 1, true) ~= nil, 'ANDAR_CAP_PLUS 2')
    check(lua:find('local ANDAR_INTEREST = 0.1 ', 1, true) ~= nil, 'ANDAR_INTEREST 0.1')
end)

test('data: Andar and each leader of the three other series mods have a pair of attitude modifiers, with the values of dialogue-draft 4.3', function()
    local rows = Stub.rows('src/Compat/TsoDTL_Compat_Leaders.sql')
    local want = { CECIL = { value = '6', name = 'GAWAIN', other = 'TRAIT_LEADER_TSOD_GAWAIN_CECIL' }, TYPHON = { value = '3', name = 'ROSETTA', other = 'TRAIT_LEADER_TSOD_ROSETTA_AUGUSTUS' },
                   SILVER = { value = '3', name = 'BELSETIA', other = 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR' } }
    for mod, spec in pairs(want) do
        local sides = { ['TSOD_TALRONDE_' .. mod .. '_ANDAR_TO_' .. spec.name] = 'TRAIT_LEADER_TSOD_TALRONDE_ANDAR', ['TSOD_TALRONDE_' .. mod .. '_' .. spec.name .. '_TO_ANDAR'] = spec.other }
        for modifier, trait in pairs(sides) do
            has_row(rows.ModifierArguments, { ModifierId = modifier, Name = 'InitialValue', Value = spec.value }, modifier .. ' has the value ' .. spec.value)
            has_row(rows.TraitModifiers, { TraitType = trait, ModifierId = modifier }, modifier .. ' is attached to ' .. trait)
            has_row(rows.Modifiers, { ModifierId = modifier, ModifierType = 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER' }, modifier .. ' is a simple modifier')
        end
    end
    check(Stub.find_row(rows.ModifierArguments, { Name = 'StatementKey' }) == nil, 'not an agenda')
end)

test('data: every diplomacy slot of the draft has a Chinese and an English line in the Andar text file', function()
    local text = read('src/Texts/TsoDTL_Text_Andar.sql')
    local slots = { 'FIRST_MEET', 'FIRST_MEET_VISIT_RECIPIENT', 'FIRST_MEET_NO_MANS_INFO_EXCHANGE', 'FIRST_MEET_NEAR_INITIATOR_POSITIVE', 'GREETING',
        'DECLARE_FRIEND_FROM_AI', 'ACCEPT_DECLARE_FRIEND_FROM_AI', 'REJECT_DECLARE_FRIEND_FROM_AI', 'ACCEPT_DECLARE_FRIEND_FROM_HUMAN',
        'REJECT_DECLARE_FRIEND_FROM_HUMAN', 'MAKE_ALLIANCE_FROM_AI', 'DECLARE_WAR_FROM_HUMAN', 'DECLARE_WAR_FROM_AI', 'DEFEAT_FROM_HUMAN', 'DEFEAT_FROM_AI',
        'ACCEPT_DELEGATION_FROM_HUMAN', 'REJECT_DELEGATION_FROM_HUMAN', 'DELEGATION_FROM_AI', 'DENOUNCE_FROM_HUMAN', 'DENOUNCE_FROM_AI', 'KUDO_EXIT',
        'WARNING_EXIT', 'ACCEPT_MAKE_DEAL_FROM_AI', 'REJECT_MAKE_DEAL_FROM_AI', 'MAKE_PEACE_FROM_AI', 'MAKE_PEACE_AI_ACCEPT_DEAL',
        'MAKE_PEACE_AI_REFUSE_DEAL', 'OPEN_BORDERS_FROM_AI', 'ACCEPT_OPEN_BORDERS_FROM_HUMAN', 'REJECT_OPEN_BORDERS_FROM_HUMAN',
        'WARNING_TOO_MANY_TROOPS_NEAR_ME' }
    check_eq(#slots, 31, 'the draft has 31 slots')
    for _, slot in ipairs(slots) do
        local tag = "'LOC_DIPLO_" .. slot .. "_LEADER_TSOD_TALRONDE_ANDAR_ANY'"
        local zh, en = text:find("('zh_Hans_CN', " .. tag, 1, true), text:find("('en_US',      " .. tag, 1, true)
        check(zh ~= nil and en ~= nil, slot .. ' has both languages')
    end
    check(not text:find('第二人称', 1, true), 'no stray note')
end)

test('data: agenda and ability text carries no second person', function()
    local text = read('src/Texts/TsoDTL_Text_Andar.sql')
    for tag in text:gmatch("'(LOC_[A-Z_]+)',") do
        local line = text:match("'" .. tag .. "',%s*'([^\n]*)'")
        if line ~= nil and (tag:find('^LOC_AGENDA_') or tag:find('^LOC_ABILITY_') or tag:find('^LOC_DIPLO_MODIFIER_')) then
            check(not line:find('你', 1, true) and not line:find('您', 1, true), tag .. ' has no second person (zh)')
        end
    end
end)
