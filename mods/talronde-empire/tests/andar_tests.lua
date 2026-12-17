-- Tests for src/Scripts/TsoDTL_Andar.lua (loan recognition, ledger, credit spread, default and full recovery, keep-fee bonus, visibility) against the stub engine,
-- and for the data of Core/TsoDTL_Andar.sql and the Compat files (T40, T41, T13 stub part).
-- The stubs extend tests/stub_engine.lua locally: treasury, diplomacy, units with abilities, the deal manager. They prove the script logic only:
-- whether the engine fires an event, keeps the one-time gold item in the active deal, or lets the ability change a combat result needs Lua.log from a game (X11, T42).

local Stub = require('stub_engine')

local real_print = print

local CIV, LEADER = 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR'
local K = {
    ITEM_PLUS = 'TSOD_TALRONDE_KEEP_ITEM_PLUS', CAP_PLUS = 'TSOD_TALRONDE_KEEP_CAP_PLUS', REG = 'TSOD_TALRONDE_BRANCH_REG',
    DEBTS = 'TSOD_TALRONDE_DEBTS', REMAINDER = 'TSOD_TALRONDE_ANDAR_SPREAD_REMAINDER', SPREAD_TURN = 'TSOD_TALRONDE_ANDAR_SPREAD_TURN',
    WAR_BY = 'TSOD_TALRONDE_ANDAR_WARBY_', VIS = 'TSOD_TALRONDE_ANDAR_VIS_',
}
local ABILITY = 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE'
local WARRIOR, ARCHER, SETTLER = 'UNIT_WARRIOR', 'UNIT_ARCHER', 'UNIT_SETTLER'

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
    print = function(...) if os.getenv('ANDAR_TEST_LOG') then real_print(...) end end
    GameInfo.Units = Stub.info_table({
        { UnitType = WARRIOR, Combat = 20, RangedCombat = 0, Bombard = 0 },
        { UnitType = ARCHER, Combat = 15, RangedCombat = 25, Bombard = 0 },
        { UnitType = SETTLER, Combat = 0, RangedCombat = 0, Bombard = 0 },
    }, 'UnitType')
    DealItemTypes = { GOLD = 'GOLD', RESOURCES = 'RESOURCES' }
    DealItemSubTypes = { NONE = 'NONE' }
    W.deals = {}
    DealManager = {
        GetPlayerDeals = function(a, b)
            if W.dealsFail then error('deal manager unavailable') end
            return W.deals[math.min(a, b) .. ':' .. math.max(a, b)]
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
    p.goldChanges = {}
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
    local unit = { id = id, x = x or 0, y = y or 0, type = GameInfo.Units[typeName].Index, abilities = {}, abilityCalls = 0 }
    function unit:GetID() return self.id end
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

local function put_deals(W, a, b, ...)
    local list = { ... }
    W.deals[math.min(a, b) .. ':' .. math.max(a, b)] = #list > 0 and list or nil
end

-- A loan deal: Andar (player 0) gives principal at once, the debtor pays perTurn for term turns.
local function loan_deal(debtor, principal, perTurn, term, enacted)
    return make_deal({
        { from = 0, amount = principal, duration = 0, enacted = enacted },
        { from = debtor, amount = perTurn, duration = term, enacted = enacted },
    })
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
local function standard_loan(W)
    put_deals(W, 0, 1, loan_deal(1, 300, 15, 30, 10))
    W.fire('Events.DiplomacyDealEnacted')
end

-- ---------------------------------------------------------------- recognition

test('loan: a one-time gift of Gold for Gold per turn is recognised from the deal event and the fields are read', function()
    local W, andar = standard()
    standard_loan(W)
    local list = ledger(W, andar)
    check_eq(#list, 1, 'one entry')
    local e = list[1]
    check_eq(e.debtor, 1, 'debtor')
    check_eq(e.principal, 300, 'principal')
    check_eq(e.perTurn, 15, 'per turn')
    check_eq(e.term, 30, 'term')
    check_eq(e.enacted, 10, 'enacted turn')
    check_eq(e.state, 0, 'open')
    check_eq(num(andar, K.DEBTS), 1, 'count property the ledger window reads')
end)

test('loan: the deal scan also runs at the turn start when the event never came', function()
    local W, andar = standard()
    put_deals(W, 0, 1, loan_deal(1, 300, 15, 30, 10))
    turn(W, 11)
    check_eq(#ledger(W, andar), 1, 'found at the turn start')
end)

test('loan: deals that are not loans are ignored', function()
    local W, andar = standard()
    -- the debtor gives the lump sum and Andar the per-turn payments: Andar is the borrower
    put_deals(W, 0, 1, make_deal({ { from = 1, amount = 300, duration = 0, enacted = 10 }, { from = 0, amount = 15, duration = 30, enacted = 10 } }))
    -- Gold per turn both ways
    put_deals(W, 0, 2, make_deal({ { from = 0, amount = 5, duration = 30, enacted = 10 }, { from = 2, amount = 5, duration = 30, enacted = 10 } }))
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(#ledger(W, andar), 0, 'borrowing and swaps are no loans')
    -- no lump sum at all
    put_deals(W, 0, 1, make_deal({ { from = 1, amount = 15, duration = 30, enacted = 10 } }))
    -- a gift without payments
    put_deals(W, 0, 2, make_deal({ { from = 0, amount = 100, duration = 0, enacted = 10 } }))
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(#ledger(W, andar), 0, 'payments without a lump sum, a lump sum without payments')
    -- a resource deal
    put_deals(W, 0, 1, make_deal({ { from = 0, amount = 2, duration = 30, enacted = 10, kind = 'RESOURCES' } }))
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(#ledger(W, andar), 0, 'resources')
end)

test('loan: a deal of a player who is not Andar is never recorded', function()
    local W, andar = standard()
    put_deals(W, 1, 2, make_deal({ { from = 1, amount = 300, duration = 0, enacted = 10 }, { from = 2, amount = 15, duration = 30, enacted = 10 } }))
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(#ledger(W, andar), 0, 'no entry')
    check_eq(num(andar, K.DEBTS), 0, 'count')
end)

test('loan: the one-time gold the debtor adds is netted off the principal; unequal per-turn durations are not a loan', function()
    local W, andar = standard()
    put_deals(W, 0, 1, make_deal({
        { from = 0, amount = 300, duration = 0, enacted = 10 }, { from = 1, amount = 50, duration = 0, enacted = 10 },
        { from = 1, amount = 15, duration = 30, enacted = 10 } }))
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(ledger(W, andar)[1].principal, 250, 'net lump sum')
    local W2, andar2 = standard()
    put_deals(W2, 0, 1, make_deal({
        { from = 0, amount = 300, duration = 0, enacted = 10 },
        { from = 1, amount = 15, duration = 30, enacted = 10 }, { from = 1, amount = 5, duration = 20, enacted = 10 } }))
    W2.fire('Events.DiplomacyDealEnacted')
    check_eq(#ledger(W2, andar2), 0, 'mixed durations')
end)

test('loan: repeated scans do not duplicate an entry; two identical loans count twice', function()
    local W, andar = standard()
    standard_loan(W)
    W.fire('Events.DiplomacyDealEnacted')
    turn(W, 11)
    check_eq(#ledger(W, andar), 1, 'still one')
    put_deals(W, 0, 1, loan_deal(1, 300, 15, 30, 10), loan_deal(1, 300, 15, 30, 10))
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(#ledger(W, andar), 2, 'two identical loans are two entries')
    check_eq(num(andar, K.DEBTS), 2, 'count')
end)

test('loan: an unreadable deal manager changes nothing and is logged, not raised', function()
    local W, andar = standard()
    standard_loan(W)
    W.dealsFail = true
    turn(W, 11)
    check_eq(#ledger(W, andar), 1, 'ledger kept')
    check_eq(andar.goldChanges[1], nil, 'no spread is paid on a scan that failed')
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
    put_deals(W, 0, 1)                       -- the deal is gone at its last turn
    turn(W, 40)
    check_eq(andar.gold - before, 30, 'the expiry turn pays the last tick: 30 = 0.1 x 300')
    check_eq(#ledger(W, andar), 0, 'written off')
    turn(W, 41)
    check_eq(andar.gold - before, 30, 'nothing after the write-off')
    check_eq(andar.units[1].abilities[ABILITY], nil, 'no recovery ability on a loan that ran out normally')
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
    put_deals(W, 0, 1)
    W.fire('Events.DiplomacyDeclareWar', 1, 0)
    andar.war[1] = true
    turn(W, 16)
    check_eq(andar.gold - before, 0, 'the default pays nothing')
end)

-- ---------------------------------------------------------------- default and full recovery

local function default_at(W, andar, debtor, atTurn)
    standard_loan(W)
    turn(W, atTurn - 1)
    put_deals(W, 0, 1)                      -- the war cancels the deal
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
    turn(W, 29)
    W.fire('Events.DiplomacyDealEnacted')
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
    put_deals(W, 0, 1)
    andar.war[1], debtor.war[0] = true, true
    turn(W, 28)                              -- no DiplomacyDeclareWar event: the deal is gone before its term and the war is on
    local e = ledger(W, andar)[1]
    check(e ~= nil and e.state == 1, 'treated as the debtor starting the war')
end)

test('default: a war Andar started himself is not a default', function()
    local W, andar, debtor = standard()
    standard_loan(W)
    turn(W, 20)
    put_deals(W, 0, 1)
    andar.war[1], debtor.war[0] = true, true
    W.fire('Events.DiplomacyDeclareWar', 0, 1)
    turn(W, 21)
    check_eq(#ledger(W, andar), 0, 'the cancelled loan is written off without a recovery')
    check_eq(andar.units[1].abilities[ABILITY], nil, 'no ability')
    check_eq(andar.props[K.WAR_BY .. 1], 0, 'the declarer is recorded as Andar (id 0)')
end)

test('default: a debtor that declares war after the term is not in default', function()
    local W, andar, debtor = standard()
    standard_loan(W)
    turn(W, 40)
    put_deals(W, 0, 1)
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
    put_deals(W, 0, 1, loan_deal(1, 300, 15, 30, 10))
    put_deals(W, 0, 2, loan_deal(2, 200, 10, 20, 10))
    W.fire('Events.DiplomacyDealEnacted')
    check_eq(#ledger(W, andar), 2, 'two loans')
    turn(W, 15)
    put_deals(W, 0, 1)
    put_deals(W, 0, 2)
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
    W.fire('GameEvents.OnPillage', 0, 10, true, -1)
    check_eq(andar.gold - before, 18, 'an improvement')
    check_eq(ledger(W, andar)[1].pool, 72, 'pool')
    W.fire('GameEvents.OnPillage', 0, 10, false, 5)
    check_eq(andar.gold - before, 18 + 36, 'a district building: two slices')
    W.fire('GameEvents.OnPillage', 0, 11, true, -1)      -- the archer stands on land of a third player
    check_eq(andar.gold - before, 54, 'land of someone else pays nothing')
    for _ = 1, 5 do W.fire('GameEvents.OnPillage', 0, 10, false, 5) end
    check_eq(andar.gold - before, 90, 'the whole pool and not a coin more')
    check_eq(ledger(W, andar)[1].pool, 0, 'pool empty')
    check_eq(ledger(W, andar)[1].state, 1, 'the recovery bonus still stands until the war ends')
end)

test('recovery: a pillage by someone else, with no default, or an event without the flags, pays correctly', function()
    local W, andar, debtor = standard()
    standard_loan(W)
    Map.GetPlot(3, 3).owner = 1
    local before = andar.gold
    W.fire('GameEvents.OnPillage', 0, 10, true, -1)
    check_eq(andar.gold - before, 0, 'no default, no payment')
    default_at(W, andar, debtor, 28)
    before = andar.gold
    W.fire('GameEvents.OnPillage', 1, 99, true, -1)
    W.fire('GameEvents.OnPillage', 0, 77, true, -1)      -- a unit that does not exist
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
    put_deals(W2, 0, 1)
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
    put_deals(W, 0, 2, loan_deal(2, 120, 6, 20, 25))
    W.fire('Events.DiplomacyDealEnacted')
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
    W2.fire('Events.LoadScreenClose')
    check_eq(#again.LoadLedger(andar), 2, 'the load hook does not duplicate or drop anything')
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
    put_deals(W, 0, 1, loan_deal(1, 300, 15, 30, 10))
    W.fire('Events.DiplomacyDealEnacted')
    turn(W, 11)
    check_eq(num(heragor, K.DEBTS), 0, 'no ledger')
    check_eq(heragor.props[K.ITEM_PLUS], nil, 'no bonus')
end)

-- ---------------------------------------------------------------- data (T41)

test('data: Core/TsoDTL_Andar.sql buys districts in Vault cities, adds the ability and the agenda; no Great Person purchase of any kind', function()
    local sql = read('src/Core/TsoDTL_Andar.sql')
    check(sql:find("'MODIFIER_CITY_ADJUST_CAN_PURCHASE_DISTRICTS'", 1, true) ~= nil, 'the official district purchase effect')
    check(sql:find("'DistrictType', 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT'", 1, true) ~= nil, 'gated on the Mithril Vault')
    check(sql:find("('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS')", 1, true) ~= nil, 'attached to the leader trait')
    check(sql:find("'CanPurchase', '1'", 1, true) ~= nil, 'CanPurchase 1')
    check(not sql:upper():find('GREAT_PERSON', 1, true), 'no Great Person modifier')
    check(not sql:upper():find('PURCHASE_GREAT', 1, true), 'no Great Person purchase')
    check(sql:find("'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE'", 1, true) ~= nil, 'the Full Recovery ability')
    check(sql:find("'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_DESCRIPTION', 1)", 1, true) ~= nil, 'inactive: only the script grants it')
    check(sql:find("('TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH', 'Amount', '5')", 1, true) ~= nil, 'ANDAR_DEFAULT_CS = 5')
    for _, tag in ipairs({ 'VICTORIES', 'DISTRICTS', 'BUILDINGS', 'UNITS', 'AGENDA_PSEUDOYIELDS' }) do
        check(sql:find("'TSOD_TALRONDE_ANDAR_" .. tag .. "'", 1, true) ~= nil, 'AI list ' .. tag)
    end
    check(sql:find("('LEADER_TSOD_TALRONDE_ANDAR', 'AGENDA_TSOD_TALRONDE_ANDAR')", 1, true) ~= nil, 'historical agenda')
end)

test('data: no Andar file, script or text grants anything about Great People', function()
    for _, path in ipairs({ 'src/Scripts/TsoDTL_Andar.lua', 'src/Texts/TsoDTL_Text_Andar.sql', 'src/Compat/TsoDTL_Compat_Andar_Cecil.sql',
                            'src/Compat/TsoDTL_Compat_Andar_Typhon.sql', 'src/Compat/TsoDTL_Compat_Andar_Silver.sql' }) do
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

test('data: the three Compat files carry a pair of attitude modifiers each, with the values of dialogue-draft 4.3', function()
    local want = { Cecil = { value = '6', other = 'TRAIT_LEADER_TSOD_GAWAIN_CECIL' }, Typhon = { value = '3', other = 'TRAIT_LEADER_TSOD_ROSETTA_AUGUSTUS' },
                   Silver = { value = '3', other = 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR' } }
    for mod, spec in pairs(want) do
        local sql = read('src/Compat/TsoDTL_Compat_Andar_' .. mod .. '.sql')
        local count = 0
        for _ in sql:gmatch("'InitialValue',%s+'" .. spec.value .. "'") do count = count + 1 end
        check_eq(count, 2, mod .. ' two modifiers with value ' .. spec.value)
        check(sql:find("'" .. spec.other .. "'", 1, true) ~= nil, mod .. ' attached to the other leader trait')
        check(sql:find("('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_" .. mod:upper() .. "_ANDAR_TO_", 1, true) ~= nil, mod .. ' attached to the Andar trait')
        check(sql:find('MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 1, true) ~= nil, mod .. ' simple modifier')
        check(not sql:find("'StatementKey'", 1, true), mod .. ' is not an agenda')
    end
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
