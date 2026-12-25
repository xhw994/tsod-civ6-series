-- Talronde Andar (Gameplay): the script half of the leader ability "Power of Credibility" (docs/master-plan.md section 8.1, docs/impl-plan.md section 4.3 WP5):
-- the keep-fee bonus, the visibility on civilizations that host a branch, and the ledger of the loans Andar gives, with the full recovery after a default.
-- The data side is Core/TsoDTL_Andar.sql (district purchase, the abilities' strength) and Core/TsoDTL_LeaderAgendas.sql (agenda, AI lists).
-- State is in player and plot properties, so a load only repeats idempotent steps.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, Guarded, Register, Attempt = T.Kit('Andar')
local GetNum, SetIfChanged = T.GetNum, T.SetIfChanged

local LEADER = 'LEADER_TSOD_TALRONDE_ANDAR'
local ABILITY = 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE'        -- Andar's units: +ANDAR_DEFAULT_CS attacking a DEBTOR_HERE plot
local ABILITY_DEBTOR = 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED'  -- a defaulting nation's units: the same off attacking a CREDITOR_HERE plot

-- Parameters, docs/balance-analysis.md section 6 (ANDAR_DEFAULT_CS is the Amount of TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH in Core/TsoDTL_Andar.sql).
local ANDAR_ITEM_PLUS = 1            -- keep fee bonus per item
local ANDAR_INTEREST = 0.1           -- credit spread: share of the principal, paid out evenly over the term
-- Not in the balance table; the values are the model's (balance-analysis section 4.7) and need registering.
local RECOVERY = 0.5                 -- rho: share of the unpaid payments that the full recovery brings back
local REPAY_SHARE = 0.25             -- the per-turn payment counts only up to this share of the debtor's gross Gold income
local PAYOUT_SLICES = 5              -- the recovery pool is paid out in this many equal slices
local DISTRICT_SLICES = 2            -- slices for a pillaged district or building; an improvement is 1
local FEE_SCALE = 1000               -- the spread is accumulated in thousandths of Gold
local MAX_DEBTS = 40                 -- guard on the ledger length

local KEY_ITEM_PLUS = 'TSOD_TALRONDE_KEEP_ITEM_PLUS'             -- player: read by the fee formula in Scripts/TsoDTL_Mithril.lua
local KEY_BRANCH_REG = 'TSOD_TALRONDE_BRANCH_REG'                -- Mithril's registry, entries "owner:city:x:y:copy" joined by ';'
local KEY_DEBTS = 'TSOD_TALRONDE_DEBTS'                           -- player: ledger length; entry i is KEY_DEBTS_i, encoding in Andar.Encode
local KEY_SPREAD_REMAINDER = 'TSOD_TALRONDE_ANDAR_SPREAD_REMAINDER' -- player: thousandths of Gold not yet paid
local KEY_SPREAD_TURN = 'TSOD_TALRONDE_ANDAR_SPREAD_TURN'         -- player: turn of the last spread payment
local KEY_WAR_BY = 'TSOD_TALRONDE_ANDAR_WARBY_'                   -- + the other player: id of the player that declared the war now on with Andar
local KEY_VIS = 'TSOD_TALRONDE_ANDAR_VIS_'                        -- + the other player: the visibility level this script set last
-- Bookkeeping on the first player of the Andar leader, numbers joined by ';': the players whose units carry ABILITY_DEBTOR.
local KEY_FORECLOSED = 'TSOD_TALRONDE_ANDAR_FORECLOSED'
-- The two sides of a full recovery. mark: the plot property that confines both abilities to fights between the sides (1 marked, 0 cleared); the data
-- requirements read it on the defender's plot, and it is written only while a default is open. list: the marked plot indices, kept like KEY_FORECLOSED.
-- holdings: City Centers and defended districts count as well as units.
local SIDE_DEBTOR = { mark = 'TSOD_TALRONDE_ANDAR_DEBTOR_HERE', list = 'TSOD_TALRONDE_ANDAR_DEBTOR_PLOTS', holdings = true }
local SIDE_CREDITOR = { mark = 'TSOD_TALRONDE_ANDAR_CREDITOR_HERE', list = 'TSOD_TALRONDE_ANDAR_CREDITOR_PLOTS', holdings = false }

-- Fields of a ledger entry in the order of its encoding: debtor, enacted turn, term (turns), principal (the one-time Gold), eligible (the part of it that
-- earns spread), per-turn payment, state, pool (Gold the full recovery can still pay out), slice (Gold of one payout slice).
local FIELDS = { 'debtor', 'enacted', 'term', 'principal', 'eligible', 'perTurn', 'state', 'pool', 'slice' }
local STATE_OPEN, STATE_DEFAULT = 0, 1

local Andar = {}

local function IsAndar(playerID)
    return T.IsLiveMajor(playerID) and T.HasLeader(playerID, LEADER)
end

local function OtherMajors(playerID)
    return T.MajorIDs(function(id) return id ~= playerID end)
end

-- Calls fn(andarID, otherID) for each of the two players that is Andar.
local function ForEachAndar(firstID, secondID, fn)
    if IsAndar(firstID) then fn(firstID, secondID) end
    if IsAndar(secondID) then fn(secondID, firstID) end
end

-- ---------------------------------------------------------------- Ledger

function Andar.Encode(entry)
    local values = {}
    for index, field in ipairs(FIELDS) do values[index] = entry[field] end
    return table.concat(values, ',')
end

-- The entry a text holds, nil unless it is one number per field.
function Andar.Decode(text)
    local entry, count = {}, 0
    for part in tostring(text or ''):gmatch('[^,]+') do
        count = count + 1
        local number = tonumber(part)
        if number == nil or count > #FIELDS then return nil end
        entry[FIELDS[count]] = number
    end
    return count == #FIELDS and entry or nil
end

local function SavedLength(player)
    return math.min(GetNum(player, KEY_DEBTS), MAX_DEBTS)
end

function Andar.LoadLedger(player)
    local list = {}
    for i = 1, SavedLength(player) do table.insert(list, Andar.Decode(player:GetProperty(KEY_DEBTS .. '_' .. i))) end
    return list
end

function Andar.SaveLedger(player, list)
    for i, entry in ipairs(list) do SetIfChanged(player, KEY_DEBTS .. '_' .. i, Andar.Encode(entry)) end
    for i = #list + 1, SavedLength(player) do player:SetProperty(KEY_DEBTS .. '_' .. i, nil) end
    SetIfChanged(player, KEY_DEBTS, #list)
end

-- ---------------------------------------------------------------- Reading deals
-- The active deals keep only the debtor's per-turn Gold: the one-time Gold of an enacted deal is not in them. The principal is readable only in the working deal
-- while DiplomacyDealEnacted runs, so an entry opens from that event and lives as long as its per-turn payment is in the active deals.

-- The Gold items one player gives in a deal: the one-time Gold (duration 0), the Gold per turn and its term, mixed when the per-turn items disagree
-- about the term, and the first per-turn item.
local function GoldOf(deal, fromID)
    local gold = { once = 0, per = 0, term = 0, mixed = false, first = nil }
    for _, item in ipairs(deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, fromID) or {}) do
        local term, amount = item:GetDuration() or 0, item:GetAmount() or 0
        if term == 0 then
            gold.once = gold.once + amount
        else
            gold.mixed = gold.mixed or gold.term ~= 0 and gold.term ~= term
            gold.per, gold.term, gold.first = gold.per + amount, term, gold.first or item
        end
    end
    return gold
end

-- The per-turn payments other players owe Andar in the active deals, one per deal: { debtor, enacted, term, perTurn }.
local function Repayments(andarID, otherIDs)
    local list = {}
    for _, otherID in ipairs(otherIDs) do
        for _, deal in ipairs(DealManager.GetPlayerDeals(andarID, otherID) or {}) do
            local gives, gets = GoldOf(deal, andarID), GoldOf(deal, otherID)
            local enacted = gets.first ~= nil and gets.first:GetEnactedTurn() or nil
            if gives.per == 0 and gets.per > 0 and not gets.mixed and enacted ~= nil then
                table.insert(list, { debtor = otherID, enacted = enacted, term = gets.term, perTurn = gets.per })
            end
        end
    end
    return list
end

-- Removes from the payments the one that belongs to the entry; true when there was one.
local function Claim(payments, entry)
    for i, payment in ipairs(payments) do
        if payment.debtor == entry.debtor and payment.enacted == entry.enacted and payment.term == entry.term and payment.perTurn == entry.perTurn then
            table.remove(payments, i)
            return true
        end
    end
    return false
end

-- The distinct loans { principal, perTurn, term } in the four slots of the two players' working deal, and the Gold of every slot that has any, for the log:
-- which slot holds the deal depends on who sent it last.
-- A deal is a loan when Andar gives one-time Gold and none per turn, and the other side gives Gold per turn and less one-time Gold.
local function WorkingLoans(andarID, otherID)
    local loans, seen, notes = {}, {}, {}
    local function ReadSlot(slot, direction, fromID, toID)
        local deal = DealManager.GetWorkingDeal(direction, fromID, toID)
        if deal == nil then return end
        local gives, gets = GoldOf(deal, andarID), GoldOf(deal, otherID)
        if gives.once == 0 and gives.per == 0 and gets.once == 0 and gets.per == 0 then return end
        table.insert(notes, slot .. ' gives ' .. gives.once .. ' and ' .. gives.per .. '/turn, gets ' .. gets.once .. ' and ' .. gets.per
            .. '/turn for ' .. gets.term)
        local loan = { principal = gives.once - gets.once, perTurn = gets.per, term = gets.term }
        local isLoan = gives.per == 0 and loan.perTurn > 0 and loan.term > 0 and not gets.mixed and loan.principal > 0
        local key = loan.principal .. ',' .. loan.perTurn .. ',' .. loan.term
        if isLoan and not seen[key] then
            seen[key] = true
            table.insert(loans, loan)
        end
    end
    for _, direction in ipairs({ DealDirection and DealDirection.OUTGOING or 0, DealDirection and DealDirection.INCOMING or 1 }) do
        for _, pair in ipairs({ { andarID, otherID }, { otherID, andarID } }) do
            local slot = tostring(direction) .. ':' .. pair[1] .. '-' .. pair[2]
            local ok, err = pcall(ReadSlot, slot, direction, pair[1], pair[2])
            if not ok then table.insert(notes, slot .. ' not readable: ' .. tostring(err)) end
        end
    end
    return loans, #notes > 0 and table.concat(notes, '; ') or 'no gold'
end

-- The part of the principal that earns spread: the per-turn payment counts only up to REPAY_SHARE of the debtor's gross income.
local function EligiblePrincipal(debtorID, loan)
    local gross = T.Try(nil, function() return Players[debtorID]:GetTreasury():GetGoldYield() end)
    if type(gross) ~= 'number' then
        Log('income of player ' .. debtorID .. ' not readable, the whole principal earns spread')
        return loan.principal
    end
    return math.max(0, math.min(loan.principal, math.floor(REPAY_SHARE * math.max(gross, 0) * loan.term)))
end

-- ---------------------------------------------------------------- Full recovery: who takes part and where they stand

local function RemainingTurns(entry, turn)
    return math.max(0, entry.enacted + entry.term - turn)
end

-- The debtor declared war inside the term: the unpaid payments become the recovery pool, RECOVERY of them, paid out in slices.
local function MarkDefault(entry, turn)
    entry.state = STATE_DEFAULT
    entry.pool = math.floor(RECOVERY * entry.perTurn * RemainingTurns(entry, turn))
    entry.slice = math.ceil(entry.pool / PAYOUT_SLICES)
end

local function CanFight(unit)
    local row = GameInfo.Units[unit:GetType()]
    return row ~= nil and ((row.Combat or 0) > 0 or (row.RangedCombat or 0) > 0 or (row.Bombard or 0) > 0)
end

-- Switches an ability on or off on every combat unit of a player.
local function SetArmyAbility(playerID, ability, isOn)
    for _, unit in Players[playerID]:GetUnits():Members() do
        if CanFight(unit) then T.SetAbility(unit, ability, isOn) end
    end
end

-- The first player of the Andar leader, alive or not: it keeps the bookkeeping, so the marks of an eliminated Andar are still cleared.
local function Holder()
    local holderID = T.Lowest(PlayerManager.GetWasEverAliveIDs(), function(id) return T.HasLeader(id, LEADER) and { id } or nil end)
    return holderID ~= nil and Players[holderID] or nil
end

-- The sides of the open defaults as sets of player ids: the living Andars collecting, and the players that defaulted.
local function Parties()
    local creditors, debtors = {}, {}
    for _, andarID in ipairs(T.MajorIDs(IsAndar)) do
        for _, entry in ipairs(Andar.LoadLedger(Players[andarID])) do
            if entry.state == STATE_DEFAULT then creditors[andarID], debtors[entry.debtor] = true, true end
        end
    end
    return creditors, debtors
end

local function ReadSet(object, key)
    local set = {}
    for number in tostring(object:GetProperty(key) or ''):gmatch('%d+') do set[tonumber(number)] = true end
    return set
end

local function WriteSet(object, key, set)
    local list = {}
    for number in pairs(set) do table.insert(list, number) end
    table.sort(list)
    SetIfChanged(object, key, #list > 0 and table.concat(list, ';') or nil)
end

local function AddPlot(set, plot)
    if plot ~= nil then set[plot:GetIndex()] = true end
end

-- The plot a combat unit marks, nil when it is off the map, waits for its delayed death or is the one the current event removes: gone { owner, id }.
local function StandingPlot(unit, gone)
    local isGone = gone ~= nil and unit:GetOwner() == gone.owner and unit:GetID() == gone.id
    local isDying = T.Try(false, function() return unit:IsDead() or unit:IsDelayedDeath() end)
    return not isGone and not isDying and CanFight(unit) and T.PlotOf(unit) or nil
end

-- Plots of the City Centers and of the finished districts with hit points of their own (Encampment, its replacements, Oppidum); none for a side without holdings.
local function Holdings(side, owners)
    local set = {}
    for ownerID in pairs(side.holdings and owners or {}) do
        for _, city in Players[ownerID]:GetCities():Members() do AddPlot(set, T.PlotOf(city)) end
        Attempt('districts of player ' .. ownerID .. ' not readable', function()
            for _, district in Players[ownerID]:GetDistricts():Members() do
                local row = GameInfo.Districts[district:GetType()]
                if row ~= nil and (row.HitPoints or 0) > 0 and district:IsComplete() then AddPlot(set, T.PlotOf(district)) end
            end
        end)
    end
    return set
end

-- Marks the wanted plots for a side and clears its marks everywhere else.
local function ApplyMarks(holder, side, want)
    local function SetMark(index, value)
        local plot = Map.GetPlotByIndex(index)
        if GetNum(plot, side.mark) ~= value then plot:SetProperty(side.mark, value) end
    end
    for index in pairs(ReadSet(holder, side.list)) do
        if not want[index] then SetMark(index, 0) end
    end
    for index in pairs(want) do SetMark(index, 1) end
    WriteSet(holder, side.list, want)
end

-- Full recount of one side: every combat unit of its players and, for the debtors, their holdings.
local function SyncSide(holder, side, owners)
    local want = Holdings(side, owners)
    for ownerID in pairs(owners) do
        for _, unit in Players[ownerID]:GetUnits():Members() do AddPlot(want, StandingPlot(unit)) end
    end
    ApplyMarks(holder, side, want)
end

-- One unit of a side moved, appeared (unit) or left (gone): mark where it stands, and recount each old mark from the units on that plot.
local function RecountSide(holder, side, owners, unit, gone)
    local want = Holdings(side, owners)
    if unit ~= nil then AddPlot(want, StandingPlot(unit)) end
    for index in pairs(ReadSet(holder, side.list)) do
        for _, other in ipairs(not want[index] and Units.GetUnitsInPlot(Map.GetPlotByIndex(index)) or {}) do
            if owners[other:GetOwner()] and StandingPlot(other, gone) ~= nil then want[index] = true end
        end
    end
    ApplyMarks(holder, side, want)
end

-- Brings the debtor ability and both mark sets in line with the open defaults and clears what an ended one left behind. Safe to repeat.
function Andar.SyncForeclosure()
    local holder = Holder()
    if holder == nil then return end
    local creditors, debtors = Parties()
    local carriers = ReadSet(holder, KEY_FORECLOSED)
    for id in pairs(debtors) do carriers[id] = true end
    for id in pairs(carriers) do SetArmyAbility(id, ABILITY_DEBTOR, debtors[id] == true) end
    WriteSet(holder, KEY_FORECLOSED, debtors)
    SyncSide(holder, SIDE_DEBTOR, debtors)
    SyncSide(holder, SIDE_CREDITOR, creditors)
end

-- Full Recovery on every combat unit of one Andar while a default is open, off again when the last one closes; then the debtors and the marks.
local function SyncRecovery(andarID, ledger)
    local isCollecting = false
    for _, entry in ipairs(ledger) do isCollecting = isCollecting or entry.state == STATE_DEFAULT end
    SetArmyAbility(andarID, ABILITY, isCollecting)
    Andar.SyncForeclosure()
end

-- change is 'added', 'moved' or 'gone' (left the map). Only the side the unit belongs to is recounted, nothing while no default is open.
local function OnUnitChanged(playerID, unitID, change)
    local creditors, debtors = Parties()
    if not creditors[playerID] and not debtors[playerID] then return end
    local gone = change == 'gone' and { owner = playerID, id = unitID } or nil
    local unit = gone == nil and T.FindUnit(playerID, unitID) or nil
    if change == 'added' then
        if unit == nil then return end
        if creditors[playerID] and CanFight(unit) then T.SetAbility(unit, ABILITY, 1) end
        if debtors[playerID] and CanFight(unit) then T.SetAbility(unit, ABILITY_DEBTOR, 1) end
    end
    local holder = Holder()
    if debtors[playerID] then RecountSide(holder, SIDE_DEBTOR, debtors, unit, gone) end
    if creditors[playerID] then RecountSide(holder, SIDE_CREDITOR, creditors, unit, gone) end
end

-- ---------------------------------------------------------------- Loans

-- Opens the entry of the deal just enacted between Andar and the other player: the working deal reads as a loan and its payment is one no entry holds yet, so
-- a second call for the same deal adds nothing. The log line keeps what the engine showed, for deals this does not recognise.
local function Record(andarID, otherID)
    local player, turn = Players[andarID], Game.GetCurrentGameTurn()
    local ok, payments = Attempt('active deals with player ' .. otherID .. ' not readable', Repayments, andarID, { otherID })
    if not ok then return end
    local ledger, open = Andar.LoadLedger(player), {}
    for _, entry in ipairs(ledger) do Claim(payments, entry) end
    for _, payment in ipairs(payments) do
        table.insert(open, payment.perTurn .. ' per turn for ' .. payment.term .. ' from turn ' .. payment.enacted)
    end
    local loans, seen = WorkingLoans(andarID, otherID)
    Log('deal enacted with player ' .. otherID .. ' on turn ' .. turn .. ': payments without a loan [' .. table.concat(open, ', ') .. ']; working deal ' .. seen)
    for _, loan in ipairs(loans) do
        local latest = T.Lowest(payments, function(payment)
            local isMatch = payment.perTurn == loan.perTurn and payment.term == loan.term and turn - payment.enacted <= 1
            return isMatch and { -payment.enacted } or nil
        end)
        if latest ~= nil and #ledger < MAX_DEBTS then
            local eligible = EligiblePrincipal(otherID, loan)
            table.insert(ledger, { debtor = otherID, enacted = latest.enacted, term = loan.term, principal = loan.principal, eligible = eligible,
                                   perTurn = loan.perTurn, state = STATE_OPEN, pool = 0, slice = 0 })
            Andar.SaveLedger(player, ledger)
            Log('new loan to player ' .. otherID .. ': principal ' .. loan.principal .. ', ' .. loan.perTurn .. ' per turn for '
                .. loan.term .. ' turns from turn ' .. latest.enacted .. ', spread on ' .. eligible)
            return
        end
    end
    if #loans > 0 then
        Log('the working deal with player ' .. otherID .. ' reads as a loan but no payment without a loan matches it, nothing recorded')
    end
end

-- Checks the ledger against the payments in the active deals: an open loan lives as long as its payment does, and none is added here. settle is true at a turn
-- start or a load; a scan in between keeps a loan at the end of its term for the last spread payment.
-- Returns the new ledger and the entries that ran out, or the ledger as it is when the deals are not readable.
local function Reconcile(playerID, turn, settle)
    local player = Players[playerID]
    local ledger, kept, expired, still = Andar.LoadLedger(player), {}, {}, {}
    local ok, payments = Attempt('active deals not readable', Repayments, playerID, OtherMajors(playerID))
    if not ok then return ledger, nil end
    for _, entry in ipairs(ledger) do
        local isPaying, left = Claim(payments, entry), RemainingTurns(entry, turn)
        local loan = 'loan to player ' .. entry.debtor
        if isPaying or entry.state == STATE_DEFAULT or left <= 0 and not settle then
            table.insert(kept, entry)
        elseif left <= 0 then
            table.insert(expired, entry)
            Log(loan .. ' enacted turn ' .. entry.enacted .. ' ran out its term, written off')
        elseif T.AtWar(playerID, entry.debtor) and player:GetProperty(KEY_WAR_BY .. entry.debtor) ~= playerID then
            -- A war without a recorded declaration counts as declared by the debtor.
            MarkDefault(entry, turn)
            table.insert(kept, entry)
            Log(loan .. ' ended by war inside the term: default, pool ' .. entry.pool)
        else
            Log(loan .. ' enacted turn ' .. entry.enacted .. ' ended before its term (' .. left .. ' turns left), written off')
        end
    end
    for _, payment in ipairs(settle and payments or {}) do
        if turn - payment.enacted <= 1 then
            Log('player ' .. payment.debtor .. ' pays ' .. payment.perTurn .. ' per turn from turn ' .. payment.enacted .. ' with no loan in the ledger')
        end
    end
    -- A default is collected until the war with that debtor is over.
    for _, entry in ipairs(kept) do
        if entry.state == STATE_DEFAULT and not (T.AtWar(playerID, entry.debtor) and Players[entry.debtor]:IsAlive()) then
            Log('war with player ' .. entry.debtor .. ' is over, the recovery of the loan from turn ' .. entry.enacted .. ' ends')
        else
            table.insert(still, entry)
        end
    end
    return still, expired
end

-- One spread tick per turn of the term, from the turn after the deal: every open loan and every loan whose term ended in this turn.
local function PaySpread(player, ledger, expired, turn)
    if not T.OncePerTurn(player, KEY_SPREAD_TURN) then return end
    local milli = 0
    for _, list in ipairs({ ledger, expired }) do
        for _, entry in ipairs(list) do
            if entry.state == STATE_OPEN and entry.enacted < turn and turn <= entry.enacted + entry.term then
                milli = milli + math.floor(ANDAR_INTEREST * entry.eligible * FEE_SCALE / entry.term)
            end
        end
    end
    local carry = GetNum(player, KEY_SPREAD_REMAINDER) + milli
    local pay = math.floor(carry / FEE_SCALE)
    SetIfChanged(player, KEY_SPREAD_REMAINDER, carry - pay * FEE_SCALE)
    if pay > 0 then player:GetTreasury():ChangeGoldBalance(pay) end
    if milli > 0 then Log('turn ' .. turn .. ': spread ' .. milli .. '/' .. FEE_SCALE .. ', paid ' .. pay) end
end

-- Runs the ledger: checks it against the deals, closes entries, pays the spread once per turn (withSpread: a turn start or a load), brings the recovery in line.
local function ProcessLedger(playerID, withSpread)
    local player, turn = Players[playerID], Game.GetCurrentGameTurn()
    local ledger, expired = Reconcile(playerID, turn, withSpread)
    if expired ~= nil then
        Andar.SaveLedger(player, ledger)
        if withSpread then PaySpread(player, ledger, expired, turn) end
    end
    SyncRecovery(playerID, ledger)
end

-- ---------------------------------------------------------------- Visibility

-- Raises the visibility by 1 on every player that hosts a branch and takes it back when the branch is gone. The engine recomputes visibility
-- itself, so a level this script set is recognised by being unchanged since, and then left alone (same method as the Silver Covenant script).
local function SyncVisibility(playerID)
    local player, diplomacy = Players[playerID], Players[playerID]:GetDiplomacy()
    local isHost = {}
    for owner in (';' .. tostring(player:GetProperty(KEY_BRANCH_REG) or '')):gmatch(';(%d+):') do isHost[tonumber(owner)] = true end
    for _, otherID in ipairs(OtherMajors(playerID)) do
        local set, now = GetNum(player, KEY_VIS .. otherID), diplomacy:GetVisibilityOn(otherID)
        local isHeld = set > 0 and now == set
        if isHost[otherID] and not isHeld then
            diplomacy:SetVisibilityOn(otherID, now + 1)
            player:SetProperty(KEY_VIS .. otherID, diplomacy:GetVisibilityOn(otherID))
            Log('visibility on player ' .. otherID .. ' ' .. now .. ' -> ' .. diplomacy:GetVisibilityOn(otherID))
        elseif not isHost[otherID] and set > 0 then
            if isHeld then diplomacy:SetVisibilityOn(otherID, now - 1) end
            player:SetProperty(KEY_VIS .. otherID, nil)
            if isHeld then Log('visibility on player ' .. otherID .. ' back to ' .. diplomacy:GetVisibilityOn(otherID)) end
        end
    end
end

-- ---------------------------------------------------------------- Turn and events

local function ProcessTurn(playerID)
    if not IsAndar(playerID) then return end
    SetIfChanged(Players[playerID], KEY_ITEM_PLUS, ANDAR_ITEM_PLUS)
    SyncVisibility(playerID)
    ProcessLedger(playerID, true)
end

-- Every player's turn start recounts the marks: it catches what no unit event reports, such as a new city or a finished Encampment.
local function OnPlayerTurnStarted(playerID)
    Guarded('turn start', ProcessTurn, playerID)
    Guarded('recovery marks', Andar.SyncForeclosure)
end

-- The engine works out visibility again after PlayerTurnStarted and drops the level set there, so it is set once more when the turn is live.
local function OnPlayerTurnActivated(playerID)
    if IsAndar(playerID) then SyncVisibility(playerID) end
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start.
local function OnLoadScreenClose()
    for _, id in ipairs(T.MajorIDs(IsAndar)) do Guarded('load', ProcessTurn, id) end
    Guarded('load marks', Andar.SyncForeclosure)
end

-- Pillaging the debtor's land pays out one slice of the recovery pool (two for a district or a building). The event's arguments are
-- playerID, unitID, improvement flag, building type; a missing flag counts as an improvement.
-- The engine passes type indexes (-1 when not that kind): an improvement index below 0 is a district or a building.
local function OnPillage(playerID, unitID, improvementType)
    local unit = IsAndar(playerID) and T.FindUnit(playerID, unitID) or nil
    local plot = unit ~= nil and T.PlotOf(unit) or nil
    if plot == nil then return end
    local player, owner = Players[playerID], plot:GetOwner()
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

-- The debtor declared war on Andar inside the term: mark the default at once, whatever order the deal's cancellation arrives in.
local function OnDeclareWar(firstID, secondID)
    ForEachAndar(firstID, secondID, function(andarID, otherID)
        local player, turn, hasDefault = Players[andarID], Game.GetCurrentGameTurn(), false
        player:SetProperty(KEY_WAR_BY .. otherID, firstID)
        if firstID ~= otherID then return end
        local ledger = Andar.LoadLedger(player)
        for _, entry in ipairs(ledger) do
            if entry.state == STATE_OPEN and entry.debtor == otherID and RemainingTurns(entry, turn) > 0 then
                MarkDefault(entry, turn)
                hasDefault = true
                Log('player ' .. otherID .. ' declared war inside the term of the loan from turn ' .. entry.enacted .. ': default, pool ' .. entry.pool)
            end
        end
        if hasDefault then
            Andar.SaveLedger(player, ledger)
            SyncRecovery(andarID, ledger)
        end
    end)
end

-- Peace with the debtor ends the recovery; the loan itself was cancelled by the war.
local function OnMakePeace(firstID, secondID)
    ForEachAndar(firstID, secondID, function(andarID, otherID)
        local player = Players[andarID]
        SetIfChanged(player, KEY_WAR_BY .. otherID, nil)
        local ledger, kept = Andar.LoadLedger(player), {}
        for _, entry in ipairs(ledger) do
            if entry.state == STATE_DEFAULT and entry.debtor == otherID then
                Log('peace with player ' .. otherID .. ': the recovery of the loan from turn ' .. entry.enacted .. ' ends')
            else
                table.insert(kept, entry)
            end
        end
        if #kept < #ledger then
            Andar.SaveLedger(player, kept)
            SyncRecovery(andarID, kept)
        end
    end)
end

-- A deal enacted or expired can change the ledger: every Andar checks it against the active deals again (no spread payment).
local function ScanLedgers()
    for _, id in ipairs(T.MajorIDs(IsAndar)) do Guarded('deal scan', ProcessLedger, id, false) end
end

-- The event gives the two parties, in either order.
local function OnDealEnacted(firstID, secondID)
    if type(firstID) == 'number' and type(secondID) == 'number' then
        ForEachAndar(firstID, secondID, function(andarID, otherID) Guarded('loan record', Record, andarID, otherID) end)
    else
        Log('deal enacted without two player ids: ' .. tostring(firstID) .. ', ' .. tostring(secondID))
    end
    ScanLedgers()
end

-- An error in the handler is logged under name.
local function Listen(owner, event, name, handler)
    Register(owner, event, function(...) Guarded(name, handler, ...) end)
end

local function ListenUnit(event, change)
    Listen(Events, event, 'unit ' .. change, function(playerID, unitID) OnUnitChanged(playerID, unitID, change) end)
end

Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Listen(Events, 'PlayerTurnActivated', 'visibility', OnPlayerTurnActivated)
Listen(GameEvents, 'OnPillage', 'pillage', OnPillage)
Register(Events, 'DiplomacyDealEnacted', OnDealEnacted)
Register(Events, 'DiplomacyDealExpired', ScanLedgers)
Listen(Events, 'DiplomacyDeclareWar', 'war', OnDeclareWar)
Listen(Events, 'DiplomacyMakePeace', 'peace', OnMakePeace)
ListenUnit('UnitAddedToMap', 'added')
ListenUnit('UnitMoveComplete', 'moved')
ListenUnit('UnitTeleported', 'moved')
ListenUnit('UnitRemovedFromMap', 'gone')
ListenUnit('UnitKilledInCombat', 'gone')  -- it passes the killed player and unit first, as UnitRemovedFromMap does
Listen(Events, 'CityTransfered', 'city changed hands', Andar.SyncForeclosure)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Log('script loaded')

return Andar
