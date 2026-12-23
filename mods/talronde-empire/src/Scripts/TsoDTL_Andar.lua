-- Talronde Andar (Gameplay): the script half of the leader ability "Power of Credibility" (docs/master-plan.md section 8.1, docs/impl-plan.md section 4.3 WP5).
-- 1. Keep-fee bonus: writes KEEP_ITEM_PLUS and KEEP_CAP_PLUS on Andar's player; Scripts/TsoDTL_Mithril.lua reads them (the fee formula lives only there).
-- 2. Diplomatic visibility: +1 on every civilization that hosts one of Andar's branches (the registry is Mithril's, read here).
-- 3. Lending: records in a ledger the native "one-time Gold for Gold per turn" deals Andar gives, when they are enacted (section "reading deals" below), pays
--    the credit spread each turn, and when a debtor declares war inside the term starts the full recovery: a strength ability on Andar's combat units and a
--    penalty ability on the debtor's, the plot marks that confine both to fights between the two (section "full recovery" below), and plunder payouts from the
--    debtor's land.
-- Data side (purchase of districts, the ability's strength, agenda, AI lists) is in Core/TsoDTL_Andar.sql. State is in player properties, so a load only repeats idempotent steps.

local LEADER = 'LEADER_TSOD_TALRONDE_ANDAR'
local ABILITY = 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE'        -- Andar's units: +ANDAR_DEFAULT_CS attacking a DEBTOR_HERE plot
local ABILITY_DEBTOR = 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED'  -- a defaulting nation's units: the same off attacking a CREDITOR_HERE plot

-- Parameters, docs/balance-analysis.md section 6 (ANDAR_DEFAULT_CS is the Amount of TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH in Core/TsoDTL_Andar.sql).
local ANDAR_ITEM_PLUS = 0.5          -- keep fee bonus per item
local ANDAR_CAP_PLUS = 2             -- keep fee bonus on the ceiling of one branch
local ANDAR_INTEREST = 0.1           -- credit spread: share of the principal, paid out evenly over the term
-- Not in the balance table; the values are the model's (balance-analysis section 4.7) and need registering.
local RECOVERY = 0.5                 -- rho: share of the unpaid payments that the full recovery brings back
local REPAY_SHARE = 0.25             -- the per-turn payment counts only up to this share of the debtor's gross Gold income
local PAYOUT_SLICES = 5              -- the recovery pool is paid out in this many equal slices
local DISTRICT_SLICES = 2            -- slices for a pillaged district or building; an improvement is 1
local FEE_SCALE = 1000               -- the spread is accumulated in thousandths of Gold
local MAX_DEBTS = 40                 -- guard on the ledger length

local KEY_ITEM_PLUS = 'TSOD_TALRONDE_KEEP_ITEM_PLUS'
local KEY_CAP_PLUS = 'TSOD_TALRONDE_KEEP_CAP_PLUS'
local KEY_BRANCH_REG = 'TSOD_TALRONDE_BRANCH_REG'                -- Mithril's registry, entries "owner:city:x:y:copy" joined by ';'
local KEY_DEBTS = 'TSOD_TALRONDE_DEBTS'                           -- player: ledger length; entry i is KEY_DEBTS_i, encoding in Andar.Encode
local KEY_SPREAD_REMAINDER = 'TSOD_TALRONDE_ANDAR_SPREAD_REMAINDER' -- player: thousandths of Gold not yet paid
local KEY_SPREAD_TURN = 'TSOD_TALRONDE_ANDAR_SPREAD_TURN'         -- player: turn of the last spread payment
local KEY_WAR_BY = 'TSOD_TALRONDE_ANDAR_WARBY_'                   -- + the other player: id of the player that declared the war now on with Andar
local KEY_VIS = 'TSOD_TALRONDE_ANDAR_VIS_'                        -- + the other player: the visibility level this script set last
-- Plot marks the data requirements read on the defender's plot (1 marked, 0 cleared), written only while a default is open.
local KEY_DEBTOR_HERE = 'TSOD_TALRONDE_ANDAR_DEBTOR_HERE'
local KEY_CREDITOR_HERE = 'TSOD_TALRONDE_ANDAR_CREDITOR_HERE'
-- Bookkeeping on the first player of the Andar leader, numbers joined by ';': the marked plot indices and the players whose units carry ABILITY_DEBTOR.
local KEY_DEBTOR_PLOTS = 'TSOD_TALRONDE_ANDAR_DEBTOR_PLOTS'
local KEY_CREDITOR_PLOTS = 'TSOD_TALRONDE_ANDAR_CREDITOR_PLOTS'
local KEY_FORECLOSED = 'TSOD_TALRONDE_ANDAR_FORECLOSED'
-- holdings: City Centers and defended districts of the side count as well as its units.
local SIDE_DEBTOR = { mark = KEY_DEBTOR_HERE, list = KEY_DEBTOR_PLOTS, holdings = true }
local SIDE_CREDITOR = { mark = KEY_CREDITOR_HERE, list = KEY_CREDITOR_PLOTS, holdings = false }

-- Ledger entry states.
local STATE_OPEN, STATE_DEFAULT = 0, 1

local Andar = {}

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Andar: ' .. (tostring(text):gsub('%%', '%%%%')))
end

local function GetNum(object, key)
    local value = object:GetProperty(key)
    if value == nil then
        return 0
    end
    return tonumber(value) or 0
end

local function SetIfChanged(object, key, value)
    if object:GetProperty(key) ~= value then
        object:SetProperty(key, value)
    end
end

local function IsAndar(playerID)
    local player = Players[playerID]
    local config = PlayerConfigurations[playerID]
    return player ~= nil and config ~= nil and player:IsAlive() and player:IsMajor() and config:GetLeaderTypeName() == LEADER
end

local function AndarIDs()
    local ids = {}
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        if IsAndar(player:GetID()) then
            table.insert(ids, player:GetID())
        end
    end
    return ids
end

local function AtWar(playerID, otherID)
    local ok, war = pcall(function()
        return Players[playerID]:GetDiplomacy():IsAtWarWith(otherID) == true or Players[otherID]:GetDiplomacy():IsAtWarWith(playerID) == true
    end)
    return ok and war == true
end

-- ---------------------------------------------------------------- ledger

-- Entry fields in this order, joined by ',': debtor, enacted turn, term (turns), principal (the one-time Gold), eligible (the part of it that earns spread),
-- per-turn payment, state (0 open, 1 default), pool (Gold the full recovery can still pay out), slice (Gold of one payout slice).
function Andar.Encode(entry)
    return table.concat({ entry.debtor, entry.enacted, entry.term, entry.principal, entry.eligible, entry.perTurn, entry.state, entry.pool, entry.slice }, ',')
end

function Andar.Decode(text)
    if text == nil then
        return nil
    end
    local fields = {}
    for part in tostring(text):gmatch('[^,]+') do
        local number = tonumber(part)
        if number == nil then
            return nil
        end
        table.insert(fields, number)
    end
    if #fields ~= 9 then
        return nil
    end
    return { debtor = fields[1], enacted = fields[2], term = fields[3], principal = fields[4], eligible = fields[5],
             perTurn = fields[6], state = fields[7], pool = fields[8], slice = fields[9] }
end

function Andar.LoadLedger(player)
    local list = {}
    local count = math.min(GetNum(player, KEY_DEBTS), MAX_DEBTS)
    for i = 1, count do
        local entry = Andar.Decode(player:GetProperty(KEY_DEBTS .. '_' .. i))
        if entry ~= nil then
            table.insert(list, entry)
        end
    end
    return list
end

function Andar.SaveLedger(player, list)
    local before = math.min(GetNum(player, KEY_DEBTS), MAX_DEBTS)
    for i, entry in ipairs(list) do
        SetIfChanged(player, KEY_DEBTS .. '_' .. i, Andar.Encode(entry))
    end
    for i = #list + 1, before do
        player:SetProperty(KEY_DEBTS .. '_' .. i, nil)
    end
    SetIfChanged(player, KEY_DEBTS, #list)
end

-- ---------------------------------------------------------------- reading deals
-- The active deals keep only the debtor's per-turn Gold: the one-time Gold of an enacted deal is not in them. The principal is readable only in the working deal
-- while DiplomacyDealEnacted runs, so an entry opens from that event and lives as long as its per-turn payment is in the active deals.

-- Sum of the gold items one player gives in a deal, split into the one-time part (duration 0) and the per-turn part.
-- Returns once, per, duration, mixed: mixed is true when the per-turn items disagree about the duration.
local function GoldOf(deal, fromID)
    local once, per, duration, mixed = 0, 0, 0, false
    local items = deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, fromID)
    if items ~= nil then
        for _, item in ipairs(items) do
            local itemDuration = item:GetDuration() or 0
            local amount = item:GetAmount() or 0
            if itemDuration == 0 then
                once = once + amount
            else
                per = per + amount
                if duration ~= 0 and duration ~= itemDuration then
                    mixed = true
                end
                duration = itemDuration
            end
        end
    end
    return once, per, duration, mixed
end

-- The enacted turn of the per-turn gold item of a player in a deal.
local function EnactedTurnOf(deal, fromID)
    local items = deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, fromID)
    if items ~= nil then
        for _, item in ipairs(items) do
            if (item:GetDuration() or 0) ~= 0 then
                return item:GetEnactedTurn()
            end
        end
    end
    return nil
end

-- A working deal is a loan when Andar gives a one-time amount of Gold and no Gold per turn, and the other side gives Gold per turn and a smaller one-time amount.
-- Returns { debtor, term, principal, perTurn } or nil.
function Andar.LoanOf(deal, andarID, otherID)
    local onceA, perA = GoldOf(deal, andarID)
    local onceB, perB, termB, mixedB = GoldOf(deal, otherID)
    if perA ~= 0 or perB <= 0 or termB <= 0 or mixedB then
        return nil
    end
    local principal = onceA - onceB
    if principal <= 0 then
        return nil
    end
    return { debtor = otherID, term = termB, principal = principal, perTurn = perB }
end

-- The per-turn payments one player owes Andar in the active deals, one per deal: { debtor, enacted, term, perTurn }.
function Andar.Repayments(andarID, otherID)
    local list = {}
    for _, deal in ipairs(DealManager.GetPlayerDeals(andarID, otherID) or {}) do
        local _, perA = GoldOf(deal, andarID)
        local _, perB, termB, mixedB = GoldOf(deal, otherID)
        local enacted = EnactedTurnOf(deal, otherID)
        if perA == 0 and perB > 0 and not mixedB and enacted ~= nil then
            table.insert(list, { debtor = otherID, enacted = enacted, term = termB, perTurn = perB })
        end
    end
    return list
end

-- The payments of every living major player to Andar, by debtor. A call that raises is treated as "no deals readable".
function Andar.ReadRepayments(andarID)
    local byDebtor = {}
    for _, other in ipairs(PlayerManager.GetAliveMajors()) do
        local otherID = other:GetID()
        if otherID ~= andarID then
            local ok, list = pcall(Andar.Repayments, andarID, otherID)
            if not ok then
                return nil, tostring(list)
            end
            byDebtor[otherID] = list
        end
    end
    return byDebtor
end

-- Removes from the payments the one that belongs to the entry; true when there was one.
local function Claim(payments, entry)
    for i, payment in ipairs(payments or {}) do
        if payment.debtor == entry.debtor and payment.enacted == entry.enacted and payment.term == entry.term and payment.perTurn == entry.perTurn then
            table.remove(payments, i)
            return true
        end
    end
    return false
end

-- The distinct loans the four slots of the two players' working deal read as, and the gold of every slot that has any (for the log): which slot holds the deal
-- depends on who sent it last.
local function WorkingLoans(andarID, otherID)
    local directions = { DealDirection and DealDirection.OUTGOING or 0, DealDirection and DealDirection.INCOMING or 1 }
    local loans, seen, notes = {}, {}, {}
    for _, direction in ipairs(directions) do
        for _, pair in ipairs({ { andarID, otherID }, { otherID, andarID } }) do
            local slot = tostring(direction) .. ':' .. pair[1] .. '-' .. pair[2]
            local ok, err = pcall(function()
                local deal = DealManager.GetWorkingDeal(direction, pair[1], pair[2])
                if deal == nil then
                    return
                end
                local onceA, perA = GoldOf(deal, andarID)
                local onceB, perB, termB = GoldOf(deal, otherID)
                if onceA == 0 and perA == 0 and onceB == 0 and perB == 0 then
                    return
                end
                table.insert(notes, slot .. ' gives ' .. onceA .. ' and ' .. perA .. '/turn, gets ' .. onceB .. ' and ' .. perB .. '/turn for ' .. termB)
                local loan = Andar.LoanOf(deal, andarID, otherID)
                if loan ~= nil then
                    local key = loan.principal .. ',' .. loan.perTurn .. ',' .. loan.term
                    if not seen[key] then
                        seen[key] = true
                        table.insert(loans, loan)
                    end
                end
            end)
            if not ok then
                table.insert(notes, slot .. ' not readable: ' .. tostring(err))
            end
        end
    end
    return loans, #notes > 0 and table.concat(notes, '; ') or 'no gold'
end

-- The part of the principal that earns spread: the per-turn payment counts only up to REPAY_SHARE of the debtor's gross income.
function Andar.EligiblePrincipal(loan)
    local debtor = Players[loan.debtor]
    local ok, gross = pcall(function() return debtor:GetTreasury():GetGoldYield() end)
    if not ok or type(gross) ~= 'number' then
        Log('income of player ' .. loan.debtor .. ' not readable, the whole principal earns spread')
        return loan.principal
    end
    local ceiling = math.floor(REPAY_SHARE * math.max(gross, 0) * loan.term)
    return math.max(0, math.min(loan.principal, ceiling))
end

-- The id of the player that declared the war now on between Andar and the other player, nil when no declaration was seen
-- (then the debtor is assumed to have declared it).
local function DeclaredBy(player, otherID)
    local value = player:GetProperty(KEY_WAR_BY .. otherID)
    return tonumber(value)
end

-- ---------------------------------------------------------------- default and recovery

local function RemainingTurns(entry, turn)
    return math.max(0, entry.enacted + entry.term - turn)
end

-- The debtor declared war inside the term: the unpaid payments become the recovery pool, RECOVERY of them, paid out in slices.
local function MarkDefault(entry, turn)
    local pool = math.floor(RECOVERY * entry.perTurn * RemainingTurns(entry, turn))
    entry.state = STATE_DEFAULT
    entry.pool = pool
    entry.slice = pool > 0 and math.ceil(pool / PAYOUT_SLICES) or 0
end

local function ForeclosureOpen(list)
    for _, entry in ipairs(list) do
        if entry.state == STATE_DEFAULT then
            return true
        end
    end
    return false
end

local function UnitTypeRow(unit)
    return GameInfo.Units[unit:GetType()]
end

local function CanFight(unit)
    local row = UnitTypeRow(unit)
    return row ~= nil and ((row.Combat or 0) > 0 or (row.RangedCombat or 0) > 0 or (row.Bombard or 0) > 0)
end

local function SetAbility(unit, name, want)
    local ability = unit:GetAbility()
    if ability == nil then
        return
    end
    local have = ability:GetAbilityCount(name)
    if have ~= want then
        ability:ChangeAbilityCount(name, want - have)
    end
end

-- Full Recovery on every combat unit of Andar while a default is open, off again when the last one closes.
function Andar.SyncAbility(playerID, list)
    local player = Players[playerID]
    local want = ForeclosureOpen(list or Andar.LoadLedger(player)) and 1 or 0
    for _, unit in player:GetUnits():Members() do
        if CanFight(unit) then
            SetAbility(unit, ABILITY, want)
        end
    end
    return want
end

-- ---------------------------------------------------------------- full recovery: who takes part and where they stand

-- The first player of the Andar leader, alive or not: it keeps the bookkeeping, so the marks of an eliminated Andar are still cleared.
local function Holder()
    local first = nil
    for _, id in ipairs(PlayerManager.GetWasEverAliveIDs()) do
        local config = PlayerConfigurations[id]
        if config ~= nil and config:GetLeaderTypeName() == LEADER and (first == nil or id < first) then
            first = id
        end
    end
    return first ~= nil and Players[first] or nil
end

-- The sides of the open defaults as sets of player ids: the living Andars collecting, and the players that defaulted.
local function Parties()
    local creditors, debtors = {}, {}
    for _, andarID in ipairs(AndarIDs()) do
        for _, entry in ipairs(Andar.LoadLedger(Players[andarID])) do
            if entry.state == STATE_DEFAULT then
                creditors[andarID], debtors[entry.debtor] = true, true
            end
        end
    end
    return creditors, debtors
end

local function ReadSet(object, key)
    local set = {}
    for number in tostring(object:GetProperty(key) or ''):gmatch('%d+') do
        set[tonumber(number)] = true
    end
    return set
end

local function WriteSet(object, key, set)
    local list = {}
    for number in pairs(set) do
        table.insert(list, number)
    end
    table.sort(list)
    SetIfChanged(object, key, #list > 0 and table.concat(list, ';') or nil)
end

local function SetMark(plot, key, value)
    if (plot:GetProperty(key) or 0) ~= value then
        plot:SetProperty(key, value)
    end
end

-- A combat unit still on the map: not the one the current event removes, not waiting for its delayed death.
local function Present(unit, gone)
    if gone ~= nil and unit:GetOwner() == gone.owner and unit:GetID() == gone.id then
        return false
    end
    local ok, dying = pcall(function() return unit:IsDead() or unit:IsDelayedDeath() end)
    return CanFight(unit) and not (ok and dying) and Map.GetPlot(unit:GetX(), unit:GetY()) ~= nil
end

-- Plots of the City Centers and of the finished districts with hit points of their own (Encampment, its replacements, Oppidum).
local function Holdings(owners)
    local set = {}
    local function add(x, y)
        local plot = Map.GetPlot(x, y)
        if plot ~= nil then
            set[plot:GetIndex()] = true
        end
    end
    for ownerID in pairs(owners) do
        local player = Players[ownerID]
        for _, city in player:GetCities():Members() do
            add(city:GetX(), city:GetY())
        end
        local ok, err = pcall(function()
            for _, district in player:GetDistricts():Members() do
                local row = GameInfo.Districts[district:GetType()]
                if row ~= nil and (row.HitPoints or 0) > 0 and district:IsComplete() then
                    add(district:GetX(), district:GetY())
                end
            end
        end)
        if not ok then
            Log('districts of player ' .. ownerID .. ' not readable: ' .. tostring(err))
        end
    end
    return set
end

-- Full recount of one side: every combat unit of its players and, for the debtors, their holdings.
local function SyncSide(holder, side, owners)
    local want = side.holdings and Holdings(owners) or {}
    for ownerID in pairs(owners) do
        for _, unit in Players[ownerID]:GetUnits():Members() do
            if Present(unit) then
                want[Map.GetPlot(unit:GetX(), unit:GetY()):GetIndex()] = true
            end
        end
    end
    for index in pairs(ReadSet(holder, side.list)) do
        if not want[index] then
            SetMark(Map.GetPlotByIndex(index), side.mark, 0)
        end
    end
    for index in pairs(want) do
        SetMark(Map.GetPlotByIndex(index), side.mark, 1)
    end
    WriteSet(holder, side.list, want)
end

-- One unit of a side moved, appeared or left: mark where it stands, and recount each old mark from the units on that plot.
local function RecountSide(holder, side, owners, unit, gone)
    local kept = side.holdings and Holdings(owners) or {}
    if unit ~= nil and Present(unit, gone) then
        kept[Map.GetPlot(unit:GetX(), unit:GetY()):GetIndex()] = true
    end
    for index in pairs(ReadSet(holder, side.list)) do
        if not kept[index] then
            for _, other in ipairs(Units.GetUnitsInPlot(Map.GetPlotByIndex(index)) or {}) do
                if owners[other:GetOwner()] and Present(other, gone) then
                    kept[index] = true
                end
            end
        end
        if not kept[index] then
            SetMark(Map.GetPlotByIndex(index), side.mark, 0)
        end
    end
    for index in pairs(kept) do
        SetMark(Map.GetPlotByIndex(index), side.mark, 1)
    end
    WriteSet(holder, side.list, kept)
end

-- ABILITY_DEBTOR on every combat unit of the defaulting players, off the units of the players whose default is over.
local function SyncDebtors(holder, debtors)
    local ids = ReadSet(holder, KEY_FORECLOSED)
    for id in pairs(debtors) do
        ids[id] = true
    end
    for id in pairs(ids) do
        for _, unit in Players[id]:GetUnits():Members() do
            if CanFight(unit) then
                SetAbility(unit, ABILITY_DEBTOR, debtors[id] and 1 or 0)
            end
        end
    end
    WriteSet(holder, KEY_FORECLOSED, debtors)
end

-- Brings the debtor ability and both mark sets in line with the open defaults and clears what an ended one left behind. Safe to repeat.
function Andar.SyncForeclosure()
    local holder = Holder()
    if holder == nil then
        return
    end
    local creditors, debtors = Parties()
    if next(debtors) == nil and holder:GetProperty(KEY_FORECLOSED) == nil and holder:GetProperty(KEY_DEBTOR_PLOTS) == nil
        and holder:GetProperty(KEY_CREDITOR_PLOTS) == nil then
        return
    end
    SyncDebtors(holder, debtors)
    SyncSide(holder, SIDE_DEBTOR, debtors)
    SyncSide(holder, SIDE_CREDITOR, creditors)
end

-- A unit moved or appeared (left false) or left the map (left true): only the side it belongs to is recounted, nothing while no default is open.
function Andar.OnUnitChanged(playerID, unitID, left)
    local creditors, debtors = Parties()
    if not creditors[playerID] and not debtors[playerID] then
        return
    end
    local holder = Holder()
    local unit, gone = nil, nil
    if left then
        gone = { owner = playerID, id = unitID }
    else
        unit = Players[playerID]:GetUnits():FindID(unitID)
    end
    if debtors[playerID] then
        RecountSide(holder, SIDE_DEBTOR, debtors, unit, gone)
    end
    if creditors[playerID] then
        RecountSide(holder, SIDE_CREDITOR, creditors, unit, gone)
    end
end

-- ---------------------------------------------------------------- turn work

-- Opens the entry of the deal just enacted between Andar and the other player: the working deal reads as a loan and its payment is one no entry holds yet, so
-- a second call for the same deal adds nothing. The log line keeps what the engine showed, for deals this does not recognise.
function Andar.Record(andarID, otherID)
    local player = Players[andarID]
    local turn = Game.GetCurrentGameTurn()
    local ok, payments = pcall(Andar.Repayments, andarID, otherID)
    if not ok then
        Log('active deals with player ' .. otherID .. ' not readable: ' .. tostring(payments))
        return false
    end
    local ledger = Andar.LoadLedger(player)
    for _, entry in ipairs(ledger) do
        Claim(payments, entry)
    end
    local open = {}
    for _, payment in ipairs(payments) do
        table.insert(open, payment.perTurn .. ' per turn for ' .. payment.term .. ' from turn ' .. payment.enacted)
    end
    local loans, seen = WorkingLoans(andarID, otherID)
    Log('deal enacted with player ' .. otherID .. ' on turn ' .. turn .. ': payments without a loan [' .. table.concat(open, ', ') .. ']; working deal ' .. seen)
    for _, loan in ipairs(loans) do
        local found = nil
        for _, payment in ipairs(payments) do
            if payment.perTurn == loan.perTurn and payment.term == loan.term and turn - payment.enacted <= 1
                and (found == nil or payment.enacted > found.enacted) then
                found = payment
            end
        end
        if found ~= nil and #ledger < MAX_DEBTS then
            local entry = { debtor = otherID, enacted = found.enacted, term = loan.term, principal = loan.principal,
                            eligible = Andar.EligiblePrincipal(loan), perTurn = loan.perTurn, state = STATE_OPEN, pool = 0, slice = 0 }
            table.insert(ledger, entry)
            Andar.SaveLedger(player, ledger)
            Log('new loan to player ' .. entry.debtor .. ': principal ' .. entry.principal .. ', ' .. entry.perTurn .. ' per turn for '
                .. entry.term .. ' turns from turn ' .. entry.enacted .. ', spread on ' .. entry.eligible)
            return true
        end
    end
    if #loans > 0 then
        Log('the working deal with player ' .. otherID .. ' reads as a loan but no payment without a loan matches it, nothing recorded')
    end
    return false
end

-- Checks the ledger against the payments in the active deals: an open loan lives as long as its payment does, and none is added here. settle is true at a turn
-- start or a load; a scan in between keeps a loan at the end of its term for the last spread payment. Returns the new ledger, the entries that ran out, readable.
function Andar.Reconcile(playerID, turn, settle)
    local player = Players[playerID]
    local ledger = Andar.LoadLedger(player)
    local payments, err = Andar.ReadRepayments(playerID)
    if payments == nil then
        Log('active deals not readable: ' .. tostring(err))
        return ledger, {}, false
    end
    local kept, expired = {}, {}
    for _, entry in ipairs(ledger) do
        local paying = Claim(payments[entry.debtor], entry)
        if entry.state == STATE_DEFAULT or paying then
            table.insert(kept, entry)
        elseif RemainingTurns(entry, turn) <= 0 then
            if settle then
                table.insert(expired, entry)
                Log('loan to player ' .. entry.debtor .. ' enacted turn ' .. entry.enacted .. ' ran out its term, written off')
            else
                table.insert(kept, entry)
            end
        elseif AtWar(playerID, entry.debtor) and DeclaredBy(player, entry.debtor) ~= playerID then
            MarkDefault(entry, turn)
            table.insert(kept, entry)
            Log('loan to player ' .. entry.debtor .. ' ended by war inside the term: default, pool ' .. entry.pool)
        else
            Log('loan to player ' .. entry.debtor .. ' enacted turn ' .. entry.enacted .. ' ended before its term (' .. RemainingTurns(entry, turn)
                .. ' turns left), written off')
        end
    end
    if settle then
        for debtor, list in pairs(payments) do
            for _, payment in ipairs(list) do
                if turn - payment.enacted <= 1 then
                    Log('player ' .. debtor .. ' pays ' .. payment.perTurn .. ' per turn from turn ' .. payment.enacted .. ' with no loan in the ledger')
                end
            end
        end
    end
    -- A default is collected until the war with that debtor is over.
    local still = {}
    for _, entry in ipairs(kept) do
        local debtor = Players[entry.debtor]
        if entry.state == STATE_DEFAULT and (debtor == nil or not debtor:IsAlive() or not AtWar(playerID, entry.debtor)) then
            Log('war with player ' .. entry.debtor .. ' is over, the recovery of the loan from turn ' .. entry.enacted .. ' ends')
        else
            table.insert(still, entry)
        end
    end
    return still, expired, true
end

-- One spread tick per turn of the term, from the turn after the deal: every open loan and every loan whose term ended in this turn.
function Andar.PaySpread(player, ledger, expired, turn)
    if GetNum(player, KEY_SPREAD_TURN) == turn then
        return 0
    end
    player:SetProperty(KEY_SPREAD_TURN, turn)
    local milli = 0
    local function add(entry)
        if entry.enacted < turn and turn <= entry.enacted + entry.term then
            milli = milli + math.floor(ANDAR_INTEREST * entry.eligible * FEE_SCALE / entry.term)
        end
    end
    for _, entry in ipairs(ledger) do
        if entry.state == STATE_OPEN then
            add(entry)
        end
    end
    for _, entry in ipairs(expired) do
        add(entry)
    end
    local carry = GetNum(player, KEY_SPREAD_REMAINDER) + milli
    local pay = math.floor(carry / FEE_SCALE)
    SetIfChanged(player, KEY_SPREAD_REMAINDER, carry - pay * FEE_SCALE)
    if pay > 0 then
        player:GetTreasury():ChangeGoldBalance(pay)
    end
    if milli > 0 then
        Log('turn ' .. turn .. ': spread ' .. milli .. '/' .. FEE_SCALE .. ', paid ' .. pay)
    end
    return pay
end

-- ---------------------------------------------------------------- visibility

local function BranchHosts(player)
    local hosts = {}
    local registry = player:GetProperty(KEY_BRANCH_REG)
    if registry ~= nil then
        for entry in tostring(registry):gmatch('[^;]+') do
            local owner = tonumber(entry:match('^(%-?%d+):'))
            if owner ~= nil and owner >= 0 then
                hosts[owner] = true
            end
        end
    end
    return hosts
end

-- Raises the visibility on every host above the value the engine computes and takes it back when the branch is gone. The engine recomputes visibility
-- itself, so a level this script set is recognised by being unchanged since, and then left alone (same method as the Silver Covenant script).
function Andar.SyncVisibility(playerID)
    local player = Players[playerID]
    local diplomacy = player:GetDiplomacy()
    local wanted = BranchHosts(player)
    for _, other in ipairs(PlayerManager.GetAliveMajors()) do
        local otherID = other:GetID()
        if otherID ~= playerID then
            local set = GetNum(player, KEY_VIS .. otherID)
            local now = diplomacy:GetVisibilityOn(otherID)
            local held = set > 0 and now == set
            if wanted[otherID] and not held then
                diplomacy:SetVisibilityOn(otherID, now + 1)
                player:SetProperty(KEY_VIS .. otherID, diplomacy:GetVisibilityOn(otherID))
                Log('visibility on player ' .. otherID .. ' ' .. now .. ' -> ' .. diplomacy:GetVisibilityOn(otherID))
            elseif (not wanted[otherID]) and held then
                diplomacy:SetVisibilityOn(otherID, now - 1)
                player:SetProperty(KEY_VIS .. otherID, nil)
                Log('visibility on player ' .. otherID .. ' back to ' .. diplomacy:GetVisibilityOn(otherID))
            elseif (not wanted[otherID]) and set > 0 then
                player:SetProperty(KEY_VIS .. otherID, nil)
            end
        end
    end
end

-- ---------------------------------------------------------------- turn and events

-- Writes the keep-fee bonus. Mithril's settlement reads it at the same turn start; both are safe to repeat.
function Andar.WriteKeepBonus(playerID)
    local player = Players[playerID]
    SetIfChanged(player, KEY_ITEM_PLUS, ANDAR_ITEM_PLUS)
    SetIfChanged(player, KEY_CAP_PLUS, ANDAR_CAP_PLUS)
end

-- Runs the ledger: checks it against the deals, closes entries, pays the spread once per turn (withSpread: a turn start or a load), brings the ability in line.
function Andar.ProcessLedger(playerID, withSpread)
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    local ledger, expired, readable = Andar.Reconcile(playerID, turn, withSpread)
    if readable then
        Andar.SaveLedger(player, ledger)
        if withSpread then
            Andar.PaySpread(player, ledger, expired, turn)
        end
    end
    Andar.SyncAbility(playerID, ledger)
    Andar.SyncForeclosure()
    return ledger
end

function Andar.ProcessTurn(playerID)
    if not IsAndar(playerID) then
        return
    end
    Andar.WriteKeepBonus(playerID)
    Andar.SyncVisibility(playerID)
    Andar.ProcessLedger(playerID, true)
end

-- The debtor declared war on Andar inside the term: mark the default at once, whatever order the deal's cancellation arrives in.
function Andar.OnWar(firstID, secondID)
    for _, pair in ipairs({ { firstID, secondID }, { secondID, firstID } }) do
        local andarID, otherID = pair[1], pair[2]
        if IsAndar(andarID) then
            local player = Players[andarID]
            player:SetProperty(KEY_WAR_BY .. otherID, firstID)
            if firstID == otherID then
                local turn = Game.GetCurrentGameTurn()
                local ledger = Andar.LoadLedger(player)
                local changed = false
                for _, entry in ipairs(ledger) do
                    if entry.state == STATE_OPEN and entry.debtor == otherID and RemainingTurns(entry, turn) > 0 then
                        MarkDefault(entry, turn)
                        changed = true
                        Log('player ' .. otherID .. ' declared war inside the term of the loan from turn ' .. entry.enacted .. ': default, pool ' .. entry.pool)
                    end
                end
                if changed then
                    Andar.SaveLedger(player, ledger)
                    Andar.SyncAbility(andarID, ledger)
                    Andar.SyncForeclosure()
                end
            end
        end
    end
end

-- Peace with the debtor ends the recovery; the loan itself was cancelled by the war.
function Andar.OnPeace(firstID, secondID)
    for _, pair in ipairs({ { firstID, secondID }, { secondID, firstID } }) do
        local andarID, otherID = pair[1], pair[2]
        if IsAndar(andarID) then
            local player = Players[andarID]
            SetIfChanged(player, KEY_WAR_BY .. otherID, nil)
            local ledger = Andar.LoadLedger(player)
            local kept = {}
            for _, entry in ipairs(ledger) do
                if entry.state == STATE_DEFAULT and entry.debtor == otherID then
                    Log('peace with player ' .. otherID .. ': the recovery of the loan from turn ' .. entry.enacted .. ' ends')
                else
                    table.insert(kept, entry)
                end
            end
            if #kept ~= #ledger then
                Andar.SaveLedger(player, kept)
                Andar.SyncAbility(andarID, kept)
                Andar.SyncForeclosure()
            end
        end
    end
end

-- Pillaging the debtor's land pays out one slice of the recovery pool (two for a district or a building). The event's arguments are
-- playerID, unitID, improvement flag, building type; a missing flag counts as an improvement.
-- The engine passes type indexes (-1 when not that kind): an improvement index below 0 is a district or a building.
function Andar.OnPillage(playerID, unitID, improvementType, buildingType)
    if not IsAndar(playerID) then
        return
    end
    local player = Players[playerID]
    local unit = player:GetUnits():FindID(unitID)
    if unit == nil then
        return
    end
    local plot = Map.GetPlot(unit:GetX(), unit:GetY())
    if plot == nil then
        return
    end
    local owner = plot:GetOwner()
    local ledger = Andar.LoadLedger(player)
    for _, entry in ipairs(ledger) do
        if entry.state == STATE_DEFAULT and entry.pool > 0 and entry.debtor == owner then
            local isDistrict = type(improvementType) == 'number' and improvementType < 0
            local pay = math.min(entry.pool, entry.slice * (isDistrict and DISTRICT_SLICES or 1))
            entry.pool = entry.pool - pay
            Andar.SaveLedger(player, ledger)
            player:GetTreasury():ChangeGoldBalance(pay)
            Log('pillage on land of player ' .. owner .. ': recovery paid ' .. pay .. ', pool left ' .. entry.pool)
            return
        end
    end
end

local function OnUnitAddedToMap(playerID, unitID)
    local creditors, debtors = Parties()
    local unit = (creditors[playerID] or debtors[playerID]) and Players[playerID]:GetUnits():FindID(unitID) or nil
    if unit == nil then
        return
    end
    if CanFight(unit) then
        if creditors[playerID] then
            SetAbility(unit, ABILITY, 1)
        end
        if debtors[playerID] then
            SetAbility(unit, ABILITY_DEBTOR, 1)
        end
    end
    Andar.OnUnitChanged(playerID, unitID, false)
end

local function Guarded(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        Log(name .. ' failed: ' .. tostring(err))
    end
end

-- Every player's turn start recounts the marks: it catches what no unit event reports, such as a new city or a finished Encampment.
local function OnPlayerTurnStarted(playerID)
    Guarded('turn start', Andar.ProcessTurn, playerID)
    Guarded('recovery marks', Andar.SyncForeclosure)
end

-- The engine works out visibility again after PlayerTurnStarted and drops the level set there, so it is set once more when the turn is live.
local function OnPlayerTurnActivated(playerID)
    if IsAndar(playerID) then
        Guarded('visibility', Andar.SyncVisibility, playerID)
    end
end

local function OnUnitAdded(playerID, unitID)
    Guarded('unit added', OnUnitAddedToMap, playerID, unitID)
end

local function OnUnitMoved(playerID, unitID)
    Guarded('unit moved', Andar.OnUnitChanged, playerID, unitID, false)
end

-- UnitKilledInCombat passes the killed player and unit first, as UnitRemovedFromMap does.
local function OnUnitGone(playerID, unitID)
    Guarded('unit gone', Andar.OnUnitChanged, playerID, unitID, true)
end

local function OnCityTransfered()
    Guarded('city changed hands', Andar.SyncForeclosure)
end

-- A deal enacted or expired can change the ledger: every Andar checks it against the active deals again (no spread payment).
local function ScanLedgers()
    for _, id in ipairs(AndarIDs()) do
        Guarded('deal scan', Andar.ProcessLedger, id, false)
    end
end

-- The event gives the two parties, in either order.
local function OnDealEnacted(firstID, secondID)
    if type(firstID) ~= 'number' or type(secondID) ~= 'number' then
        Log('deal enacted without two player ids: ' .. tostring(firstID) .. ', ' .. tostring(secondID))
    else
        for _, pair in ipairs({ { firstID, secondID }, { secondID, firstID } }) do
            if IsAndar(pair[1]) then
                Guarded('loan record', Andar.Record, pair[1], pair[2])
            end
        end
    end
    ScanLedgers()
end

local function OnDeclareWar(firstID, secondID)
    Guarded('war', Andar.OnWar, firstID, secondID)
end

local function OnMakePeace(firstID, secondID)
    Guarded('peace', Andar.OnPeace, firstID, secondID)
end

local function OnPillage(playerID, unitID, improvementType, buildingType)
    Guarded('pillage', Andar.OnPillage, playerID, unitID, improvementType, buildingType)
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start.
local function OnLoadScreenClose()
    for _, id in ipairs(AndarIDs()) do
        Guarded('load', Andar.ProcessTurn, id)
    end
    Guarded('load marks', Andar.SyncForeclosure)
end

-- One unavailable event must not stop the others from registering.
local function Register(owner, name, handler)
    local ok, err = pcall(function() owner[name].Add(handler) end)
    if not ok then
        Log('event ' .. name .. ' not available: ' .. tostring(err))
    end
end

Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Register(Events, 'PlayerTurnActivated', OnPlayerTurnActivated)
Register(GameEvents, 'OnPillage', OnPillage)
Register(Events, 'DiplomacyDealEnacted', OnDealEnacted)
Register(Events, 'DiplomacyDealExpired', ScanLedgers)
Register(Events, 'DiplomacyDeclareWar', OnDeclareWar)
Register(Events, 'DiplomacyMakePeace', OnMakePeace)
Register(Events, 'UnitAddedToMap', OnUnitAdded)
Register(Events, 'UnitMoveComplete', OnUnitMoved)
Register(Events, 'UnitTeleported', OnUnitMoved)
Register(Events, 'UnitRemovedFromMap', OnUnitGone)
Register(Events, 'UnitKilledInCombat', OnUnitGone)
Register(Events, 'CityTransfered', OnCityTransfered)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Log('script loaded')

return Andar
