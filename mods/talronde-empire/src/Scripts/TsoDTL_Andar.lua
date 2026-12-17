-- Talronde Andar (Gameplay): the script half of the leader ability "Power of Credibility" (docs/master-plan.md section 8.1, docs/impl-plan.md section 4.3 WP5).
-- 1. Keep-fee bonus: writes KEEP_ITEM_PLUS and KEEP_CAP_PLUS on Andar's player; Scripts/TsoDTL_Mithril.lua reads them (the fee formula lives only there).
-- 2. Diplomatic visibility: +1 on every civilization that hosts one of Andar's branches (the registry is Mithril's, read here).
-- 3. Lending: finds native "one-time Gold for Gold per turn" deals Andar gives, keeps them in a ledger, pays the credit spread each turn, and when a debtor
--    declares war inside the term starts the full recovery: the Full Recovery ability on Andar's combat units and plunder payouts from the debtor's land.
-- Data side (purchase of districts, the ability's strength, agenda, AI lists) is in Core/TsoDTL_Andar.sql. State is in player properties, so a load only repeats idempotent steps.

local LEADER = 'LEADER_TSOD_TALRONDE_ANDAR'
local ABILITY = 'ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE'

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

-- A deal is a loan when Andar gives a one-time amount of Gold and no Gold per turn, and the other side gives Gold per turn and no larger one-time amount.
-- Returns { debtor, enacted, term, principal, perTurn } or nil.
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
    local enacted = EnactedTurnOf(deal, otherID)
    if enacted == nil then
        return nil
    end
    return { debtor = otherID, enacted = enacted, term = termB, principal = principal, perTurn = perB }
end

-- Every loan Andar has outstanding with a living major player. A call that raises is treated as "no deals readable".
function Andar.ReadLoans(andarID)
    local loans = {}
    for _, other in ipairs(PlayerManager.GetAliveMajors()) do
        local otherID = other:GetID()
        if otherID ~= andarID then
            local ok, deals = pcall(DealManager.GetPlayerDeals, andarID, otherID)
            if not ok then
                return nil, tostring(deals)
            end
            if deals ~= nil then
                for _, deal in ipairs(deals) do
                    local okLoan, loan = pcall(Andar.LoanOf, deal, andarID, otherID)
                    if okLoan and loan ~= nil then
                        table.insert(loans, loan)
                    elseif not okLoan then
                        return nil, tostring(loan)
                    end
                end
            end
        end
    end
    return loans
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

local function SameLoan(entry, loan)
    return entry.debtor == loan.debtor and entry.enacted == loan.enacted and entry.term == loan.term
        and entry.principal == loan.principal and entry.perTurn == loan.perTurn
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

local function SetAbility(unit, want)
    local ability = unit:GetAbility()
    if ability == nil then
        return
    end
    local have = ability:GetAbilityCount(ABILITY)
    if have ~= want then
        ability:ChangeAbilityCount(ABILITY, want - have)
    end
end

-- Full Recovery on every combat unit of Andar while a default is open, off again when the last one closes.
function Andar.SyncAbility(playerID, list)
    local player = Players[playerID]
    local want = ForeclosureOpen(list or Andar.LoadLedger(player)) and 1 or 0
    for _, unit in player:GetUnits():Members() do
        if CanFight(unit) then
            SetAbility(unit, want)
        end
    end
    return want
end

-- ---------------------------------------------------------------- turn work

-- Matches the loans now in the active deals against the ledger. Returns the new ledger and the entries that ran out their term in this call.
function Andar.Reconcile(playerID, turn)
    local player = Players[playerID]
    local ledger = Andar.LoadLedger(player)
    local loans, err = Andar.ReadLoans(playerID)
    if loans == nil then
        Log('active deals not readable: ' .. tostring(err))
        return ledger, {}, false
    end
    local kept, expired = {}, {}
    for _, entry in ipairs(ledger) do
        if entry.state == STATE_DEFAULT then
            table.insert(kept, entry)
        else
            local found = nil
            for i, loan in ipairs(loans) do
                if SameLoan(entry, loan) then
                    found = i
                    break
                end
            end
            if found ~= nil then
                table.remove(loans, found)
                table.insert(kept, entry)
            elseif RemainingTurns(entry, turn) <= 0 then
                table.insert(expired, entry)
                Log('loan to player ' .. entry.debtor .. ' enacted turn ' .. entry.enacted .. ' ran out its term, written off')
            elseif AtWar(playerID, entry.debtor) and DeclaredBy(player, entry.debtor) ~= playerID then
                MarkDefault(entry, turn)
                table.insert(kept, entry)
                Log('loan to player ' .. entry.debtor .. ' ended by war inside the term: default, pool ' .. entry.pool)
            else
                Log('loan to player ' .. entry.debtor .. ' enacted turn ' .. entry.enacted .. ' ended before its term, written off')
            end
        end
    end
    for _, loan in ipairs(loans) do
        if #kept < MAX_DEBTS then
            local entry = { debtor = loan.debtor, enacted = loan.enacted, term = loan.term, principal = loan.principal,
                            eligible = Andar.EligiblePrincipal(loan), perTurn = loan.perTurn, state = STATE_OPEN, pool = 0, slice = 0 }
            table.insert(kept, entry)
            Log('new loan to player ' .. entry.debtor .. ': principal ' .. entry.principal .. ', ' .. entry.perTurn .. ' per turn for '
                .. entry.term .. ' turns from turn ' .. entry.enacted .. ', spread on ' .. entry.eligible)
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

-- One spread tick per turn for every loan that was open at the start of this turn and every loan whose term ended in it.
function Andar.PaySpread(player, ledger, expired, turn)
    if GetNum(player, KEY_SPREAD_TURN) == turn then
        return 0
    end
    player:SetProperty(KEY_SPREAD_TURN, turn)
    local milli = 0
    local function add(entry)
        if entry.enacted < turn and entry.term > 0 then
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

-- Runs the ledger: reads the deals, closes and opens entries, pays the spread once per turn, and brings the ability in line.
function Andar.ProcessLedger(playerID, withSpread)
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    local ledger, expired, readable = Andar.Reconcile(playerID, turn)
    if readable then
        Andar.SaveLedger(player, ledger)
        if withSpread then
            Andar.PaySpread(player, ledger, expired, turn)
        end
    end
    Andar.SyncAbility(playerID, ledger)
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
            end
        end
    end
end

-- Pillaging the debtor's land pays out one slice of the recovery pool (two for a district or a building). The event's arguments are
-- playerID, unitID, improvement flag, building type; a missing flag counts as an improvement.
function Andar.OnPillage(playerID, unitID, isImprovement, buildingType)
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
            local pay = math.min(entry.pool, entry.slice * (isImprovement == false and DISTRICT_SLICES or 1))
            entry.pool = entry.pool - pay
            Andar.SaveLedger(player, ledger)
            player:GetTreasury():ChangeGoldBalance(pay)
            Log('pillage on land of player ' .. owner .. ': recovery paid ' .. pay .. ', pool left ' .. entry.pool)
            return
        end
    end
end

local function OnUnitAddedToMap(playerID, unitID)
    if not IsAndar(playerID) then
        return
    end
    local player = Players[playerID]
    local unit = player:GetUnits():FindID(unitID)
    if unit ~= nil and CanFight(unit) and ForeclosureOpen(Andar.LoadLedger(player)) then
        SetAbility(unit, 1)
    end
end

local function Guarded(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        Log(name .. ' failed: ' .. tostring(err))
    end
end

local function OnPlayerTurnStarted(playerID)
    Guarded('turn start', Andar.ProcessTurn, playerID)
end

-- A deal enacted or expired can change the ledger; the events carry no parameters, so every Andar scans the active deals again (no spread payment).
local function OnDealChanged()
    for _, id in ipairs(AndarIDs()) do
        Guarded('deal scan', Andar.ProcessLedger, id, false)
    end
end

local function OnDeclareWar(firstID, secondID)
    Guarded('war', Andar.OnWar, firstID, secondID)
end

local function OnMakePeace(firstID, secondID)
    Guarded('peace', Andar.OnPeace, firstID, secondID)
end

local function OnPillage(playerID, unitID, isImprovement, buildingType)
    Guarded('pillage', Andar.OnPillage, playerID, unitID, isImprovement, buildingType)
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start.
local function OnLoadScreenClose()
    for _, id in ipairs(AndarIDs()) do
        Guarded('load', Andar.ProcessTurn, id)
    end
end

-- One unavailable event must not stop the others from registering.
local function Register(owner, name, handler)
    local ok, err = pcall(function() owner[name].Add(handler) end)
    if not ok then
        Log('event ' .. name .. ' not available: ' .. tostring(err))
    end
end

Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Register(GameEvents, 'OnPillage', OnPillage)
Register(Events, 'DiplomacyDealEnacted', OnDealChanged)
Register(Events, 'DiplomacyDealExpired', OnDealChanged)
Register(Events, 'DiplomacyDeclareWar', OnDeclareWar)
Register(Events, 'DiplomacyMakePeace', OnMakePeace)
Register(Events, 'UnitAddedToMap', OnUnitAddedToMap)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Log('script loaded')

return Andar
