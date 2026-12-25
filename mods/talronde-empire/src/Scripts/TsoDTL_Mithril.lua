-- Talronde Mithril (Gameplay): Mithril Vault Branch shares, branches in foreign cities, keep fees, luxury copies, ledger table, Extreme Arena marker fallback.
-- Rules are in docs/impl-plan.md section 3.2. State is in player, city and plot properties; every step is idempotent, so a load or a repeated hook changes nothing.
-- Branch units: a GameCore Lua state adds a unit type at run time with GameEvents.TSOD_TALRONDE_ADD_BRANCH_UNIT.Call('UNIT_TRADER'); the entry lasts until
-- the game ends. The list is mirrored to each Talronde player's TSOD_TALRONDE_BRANCH_UNITS (';' before, between and after the names) for the UI.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, _, Register = T.Kit('Mithril')
local GetNum, SetIfChanged, IsTalronde = T.GetNum, T.SetIfChanged, T.IsTalronde

local VAULT_DISTRICT = 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT'
local ARENA_BUILDING = 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA'
local SHARE_RESOURCE = 'RESOURCE_TSOD_TALRONDE_BRANCH_SHARE'
local COPY_PREFIX = 'RESOURCE_TSOD_TALRONDE_COPY_'            -- + the luxury's type from its 10th character, rows made by Core/TsoDTL_Dynamic.sql

-- Parameters, docs/balance-analysis.md section 6. Gold per item; fixed values, never multiplied.
local G_WW = 2                       -- World Wonder
local G_NW = 2                       -- Natural Wonder
local G_GW = 1                       -- Great Work
local G_RELIC = 2
local G_ARTIFACT = 1
local TIER_N = 4                     -- items per tier; the tiers weigh 1, 0.5, 0.25 and the last weight stays for every later tier
local TIER_WEIGHTS = { 1, 0.5, 0.25 }
local C_BRANCH_OPEN = 100            -- one-time Gold to open a branch
-- ARENA_COVER_MODE true makes this script write the plot marker that Core/TsoDTL_ExtremeArena.sql section 4 reads, for use when RegionalRange
-- does not carry Amenities to the neighbouring cities. With false nothing is written and the building's own range does the work.
local ARENA_COVER_MODE = false
local FEE_SCALE = 1000               -- fees are stored in thousandths of Gold
local NATURAL_WONDER_RADIUS = 3      -- plots around a city scanned for the Natural Wonders it holds
local MAX_ITEMS = 200                -- guard on the item list of one city
local STAND_RADIUS = 3               -- plots around a target city scanned for the plot an AI envoy walks to
local MAX_TARGET_TRIES = 3           -- target cities one AI envoy tries in one round
local MAX_STALLS = 3                 -- orders in a row that leave an AI envoy where it was before its target city is dropped
local AVOID_TURNS = 20               -- turns an AI envoy keeps away from a city it was dropped for
local GOLD_LOG_INTERVAL = 10         -- turns between two "short of Gold" lines for one AI player

local KEY_SHARES = 'TSOD_TALRONDE_BRANCH_SHARES'
local KEY_BRANCH_OPEN = 'TSOD_TALRONDE_BRANCH_OPEN'            -- player: branches open
local KEY_BRANCH_NATIONS = 'TSOD_TALRONDE_BRANCH_NATIONS'      -- player: foreign players that host at least one branch
local KEY_BRANCH_HOSTED = 'TSOD_TALRONDE_BRANCH_HOSTED'        -- foreign player: branches in its cities
local KEY_BRANCH_VAULTS = 'TSOD_TALRONDE_BRANCH_VAULTS'        -- player: completed Mithril Vaults
local KEY_BRANCH_REG = 'TSOD_TALRONDE_BRANCH_REG'              -- player: registry, entries "owner:city:x:y:copy" (copy = resource index of the luxury copy, -1 for none) joined by ';'
local KEY_BRANCH_SUMMARY = 'TSOD_TALRONDE_BRANCH_SUMMARY'      -- player: per-branch display line, entries "owner,city,state,fee,ww,nw,gw,relic,artifact" joined by ';'
local KEY_BRANCH_UNITS = 'TSOD_TALRONDE_BRANCH_UNITS'
local KEY_BRANCH_COST = 'TSOD_TALRONDE_BRANCH_COST'            -- player: C_BRANCH_OPEN mirrored for the UI
local KEY_KEEP_REMAINDER = 'TSOD_TALRONDE_KEEP_REMAINDER'      -- player: thousandths of Gold not yet paid
local KEY_KEEP_TURN = 'TSOD_TALRONDE_KEEP_TURN'                -- player: turn of the last settlement
local KEY_KEEP_ITEM_PLUS = 'TSOD_TALRONDE_KEEP_ITEM_PLUS'      -- written by the Andar script; nil is 0
local KEY_LEDGER_TURN = 'TSOD_TALRONDE_LEDGER_TURN'
local KEY_CITY_BRANCH = 'TSOD_TALRONDE_BRANCH'                 -- foreign city: id of the Talronde player whose branch it hosts
local KEY_RITE_STATE = 'TSOD_TALRONDE_RITE_STATE'              -- written by the Coming-of-Age Ceremony script; 1 pauses the fees
local KEY_ARENA_COVER = 'TSOD_TALRONDE_ARENA_COVER'            -- City Center plot

local EVENT_OPEN = 'TSOD_TALRONDE_OPEN_BRANCH'
local EVENT_SYNC = 'TSOD_TALRONDE_SYNC_LEDGER'
local EVENT_ADD_UNIT = 'TSOD_TALRONDE_ADD_BRANCH_UNIT'

-- Branch state codes of the summary entries.
local STATE_ACTIVE, STATE_WAR, STATE_RITE = 0, 1, 2

-- What a city pays fees for, in the order of the summary entries: the field in a table of counts and the Gold per item. The script counts the wonders.
-- Only the UI can count the others: SYNC_LEDGER sends them as param, and they are stored on the city under key.
local ITEMS = {
    { field = 'ww', gold = G_WW },
    { field = 'nw', gold = G_NW },
    { field = 'gw', gold = G_GW, param = 'GW', key = 'TSOD_TALRONDE_LEDGER_GW' },
    { field = 'relic', gold = G_RELIC, param = 'Relic', key = 'TSOD_TALRONDE_LEDGER_RELIC' },
    { field = 'artifact', gold = G_ARTIFACT, param = 'Artifact', key = 'TSOD_TALRONDE_LEDGER_ARTIFACT' },
}

local Mithril = {}
local m_BranchUnits = { UNIT_TSOD_TALRONDE_MITHRIL_ENVOY = true }
local m_WonderIndexes = nil
local m_CopyOf, m_IsCopy = nil, nil  -- luxury resource index -> index of its copy resource; the set of copy indexes
local m_SkipLogged = {}
local m_Walk = {}                    -- "player:unit" -> the last walk order { city = "owner:id", x, y, stalls }; lost on load, which only restarts the count
local m_Avoid = {}                   -- "player:unit" -> { ["owner:id"] = turn until which the city is dropped }
local m_GoldLogged = {}              -- AI player -> turn of the last "short of Gold" line; lost on load
local m_Envoys = {}                  -- AI player -> set of branch unit ids at the last round, for the removal log; lost on load

local function TalrondeIDs()
    return T.MajorIDs(IsTalronde)
end

local function IsBranchUnit(unit)
    return m_BranchUnits[T.UnitTypeName(unit)] == true
end

local function IsSameCity(city, other)
    return city ~= nil and city:GetOwner() == other:GetOwner() and city:GetID() == other:GetID()
end

-- ---------------------------------------------------------------- Keep fee (the only copy of the formula)

-- The items sort by value, high to low, and fall into tiers of TIER_N. itemPlus comes from the Andar ability; nil is 0.
-- The result is Gold, never a product of two rates.
function Mithril.KeepFee(counts, itemPlus)
    local values, total = {}, 0
    for _, item in ipairs(ITEMS) do
        for _ = 1, math.min(math.floor(tonumber(counts[item.field]) or 0), MAX_ITEMS) do
            table.insert(values, item.gold + (tonumber(itemPlus) or 0))
        end
    end
    table.sort(values, function(a, b) return a > b end)
    for index, value in ipairs(values) do
        total = total + value * (TIER_WEIGHTS[math.floor((index - 1) / TIER_N) + 1] or TIER_WEIGHTS[#TIER_WEIGHTS])
    end
    return total
end

-- ---------------------------------------------------------------- Cities and their items

-- The city that owns the territory of a plot: the plot-index form first, the coordinate form second, then the owner's nearest city.
local function CityAtPlot(plot)
    local city = T.Try(nil, function() return Cities.GetPlotPurchaseCity(plot:GetIndex()) end)
        or T.Try(nil, function() return Cities.GetPlotPurchaseCity(plot:GetX(), plot:GetY()) end)
    local owner = city == nil and plot:GetOwner() >= 0 and Players[plot:GetOwner()] or nil
    if owner == nil then return city end
    return T.Lowest(T.List(owner:GetCities()), function(candidate) return { T.Distance(plot, candidate) } end)
end

-- A registered branch city: by position first (a conquest may give the city a new id), then by owner and id.
local function FindBranchCity(entry)
    local owner = Players[entry.owner]
    return T.Try(nil, function() return CityManager.GetCityAt(entry.x, entry.y) end) or owner ~= nil and owner:GetCities():FindID(entry.city) or nil
end

local function CountWorldWonders(city)
    if m_WonderIndexes == nil then
        m_WonderIndexes = {}
        for row in GameInfo.Buildings() do
            if row.IsWonder == true or row.IsWonder == 1 then table.insert(m_WonderIndexes, row.Index) end
        end
    end
    local buildings, count = city:GetBuildings(), 0
    for _, index in ipairs(m_WonderIndexes) do
        if buildings:HasBuilding(index) then count = count + 1 end
    end
    return count
end

-- Natural Wonders on the plots the city owns; a wonder of several plots counts once, by its feature.
local function CountNaturalWonders(city)
    local seen, count, ownerID = {}, 0, city:GetOwner()
    for _, plot in ipairs(T.PlotsInRange(city:GetX(), city:GetY(), NATURAL_WONDER_RADIUS)) do
        if plot:GetOwner() == ownerID and plot:IsNaturalWonder() then
            local home, feature = CityAtPlot(plot), plot:GetFeatureType()
            if (home == nil or home:GetID() == city:GetID()) and not seen[feature] then
                seen[feature] = true
                count = count + 1
            end
        end
    end
    return count
end

function Mithril.CityCounts(city)
    local counts = { ww = CountWorldWonders(city), nw = CountNaturalWonders(city) }
    for _, item in ipairs(ITEMS) do
        if item.key ~= nil then counts[item.field] = GetNum(city, item.key) end
    end
    return counts
end

-- ---------------------------------------------------------------- Registry, stockpiles and aggregates

local function LoadRegistry(player)
    local list = {}
    for owner, city, x, y, copy in tostring(player:GetProperty(KEY_BRANCH_REG) or ''):gmatch('(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+)') do
        table.insert(list, { owner = tonumber(owner), city = tonumber(city), x = tonumber(x), y = tonumber(y), copy = tonumber(copy) })
    end
    return list
end

local function SaveRegistry(player, list)
    local parts = {}
    for _, entry in ipairs(list) do table.insert(parts, table.concat({ entry.owner, entry.city, entry.x, entry.y, entry.copy }, ':')) end
    SetIfChanged(player, KEY_BRANCH_REG, table.concat(parts, ';'))
end

-- Branches hosted per foreign player, counted over every Talronde player's registry. The players in formerHosts are rewritten too, so a closed or
-- transferred branch updates its former host.
local function RefreshHosted(formerHosts)
    local hosted = {}
    for _, id in ipairs(TalrondeIDs()) do
        for _, entry in ipairs(LoadRegistry(Players[id])) do hosted[entry.owner] = (hosted[entry.owner] or 0) + 1 end
    end
    for _, owner in ipairs(formerHosts) do hosted[owner] = hosted[owner] or 0 end
    for owner, count in pairs(hosted) do
        local player = Players[owner]
        if player ~= nil and GetNum(player, KEY_BRANCH_HOSTED) ~= count then player:SetProperty(KEY_BRANCH_HOSTED, count > 0 and count or nil) end
    end
end

-- Finds the copy resources by name; a luxury without a copy row is left out.
local function CopyMap()
    if m_CopyOf ~= nil then return m_CopyOf, m_IsCopy end
    m_CopyOf, m_IsCopy = {}, {}
    for row in GameInfo.Resources() do
        local copy = row.ResourceClassType == 'RESOURCECLASS_LUXURY' and GameInfo.Resources[COPY_PREFIX .. row.ResourceType:sub(#'RESOURCE_' + 1)] or nil
        if copy ~= nil then m_CopyOf[row.Index], m_IsCopy[copy.Index] = copy.Index, true end
    end
    return m_CopyOf, m_IsCopy
end

local function SetStock(player, index, want)
    local resources = player:GetResources()
    local have = resources:GetResourceAmount(index)
    if have ~= want then resources:ChangeResourceAmount(index, want - have) end
end

-- A closed branch takes back the luxury copy it brought. An entry whose index is not a copy resource brought none, so a real luxury is never touched.
local function ReleaseCopy(player, entry)
    local _, isCopy = CopyMap()
    local have = isCopy[entry.copy] and player:GetResources():GetResourceAmount(entry.copy) or 0
    if have >= 1 then SetStock(player, entry.copy, have - 1) end
end

-- Each copy stockpile equals the number of registered branches that hold that copy.
local function RefreshCopies(player, entries)
    local _, isCopy = CopyMap()
    local want = {}
    for _, entry in ipairs(entries) do want[entry.copy] = (want[entry.copy] or 0) + 1 end
    for index in pairs(isCopy) do SetStock(player, index, want[index] or 0) end
end

local function CountVaults(player)
    local row, count = GameInfo.Districts[VAULT_DISTRICT], 0
    if row == nil then return 0 end
    for _, district in player:GetDistricts():Members() do
        if district:GetType() == row.Index and district:IsComplete() then count = count + 1 end
    end
    return count
end

-- Shares = completed Vaults - open branches (never below 0); the hidden resource stockpile follows the property.
local function RefreshShares(player, openCount)
    local vaults, row = CountVaults(player), GameInfo.Resources[SHARE_RESOURCE]
    local shares = math.max(0, vaults - openCount)
    SetIfChanged(player, KEY_BRANCH_VAULTS, vaults)
    SetIfChanged(player, KEY_SHARES, shares)
    if row ~= nil then SetStock(player, row.Index, shares) end
    return shares
end

local function BranchState(player, ownerID)
    if GetNum(player, KEY_RITE_STATE) == 1 then return STATE_RITE end
    return T.AtWar(player:GetID(), ownerID) and STATE_WAR or STATE_ACTIVE
end

-- Revalidates the registry (a city destroyed, captured by Talronde or by a third player), recounts the items, rebuilds the summary and the aggregates.
-- Returns the number of branches and the fees of the active ones in thousandths of Gold.
local function Maintain(playerID)
    local player = Players[playerID]
    local itemPlus = GetNum(player, KEY_KEEP_ITEM_PLUS)
    local kept, summary, formerHosts, isHost, nations, due = {}, {}, {}, {}, 0, 0
    for _, entry in ipairs(LoadRegistry(player)) do
        local city = FindBranchCity(entry)
        local reason = city == nil and 'city gone' or IsTalronde(city:GetOwner()) and 'city taken by Talronde' or nil
        if reason ~= nil or entry.owner ~= city:GetOwner() then table.insert(formerHosts, entry.owner) end
        if reason ~= nil then
            ReleaseCopy(player, entry)
            if city ~= nil and city:GetProperty(KEY_CITY_BRANCH) == playerID then city:SetProperty(KEY_CITY_BRANCH, nil) end
            Log('branch in city ' .. entry.city .. ' of player ' .. entry.owner .. ' closed: ' .. reason)
        else
            entry.owner, entry.city, entry.x, entry.y = city:GetOwner(), city:GetID(), city:GetX(), city:GetY()
            table.insert(kept, entry)
            SetIfChanged(city, KEY_CITY_BRANCH, playerID)
            local counts, state = Mithril.CityCounts(city), BranchState(player, entry.owner)
            local fee = math.floor(Mithril.KeepFee(counts, itemPlus) * FEE_SCALE + 0.5)
            local line = { entry.owner, entry.city, state, fee }
            for _, item in ipairs(ITEMS) do table.insert(line, counts[item.field]) end
            table.insert(summary, table.concat(line, ','))
            if state == STATE_ACTIVE then due = due + fee end
            if not isHost[entry.owner] then isHost[entry.owner], nations = true, nations + 1 end
        end
    end
    SaveRegistry(player, kept)
    RefreshCopies(player, kept)
    SetIfChanged(player, KEY_BRANCH_OPEN, #kept)
    SetIfChanged(player, KEY_BRANCH_NATIONS, nations)
    SetIfChanged(player, KEY_BRANCH_SUMMARY, table.concat(summary, ';'))
    RefreshHosted(formerHosts)
    RefreshShares(player, #kept)
    return #kept, due
end

-- ---------------------------------------------------------------- Branch unit list

local function PublishBranchUnits()
    local names = {}
    for name in pairs(m_BranchUnits) do table.insert(names, name) end
    table.sort(names)
    for _, id in ipairs(TalrondeIDs()) do
        SetIfChanged(Players[id], KEY_BRANCH_UNITS, ';' .. table.concat(names, ';') .. ';')
        SetIfChanged(Players[id], KEY_BRANCH_COST, C_BRANCH_OPEN)
    end
end

local function AddBranchUnit(typeName)
    if type(typeName) ~= 'string' or typeName == '' then return end
    m_BranchUnits[typeName] = true
    PublishBranchUnits()
    Log('branch unit added: ' .. typeName)
end

-- ---------------------------------------------------------------- Opening a branch

-- The copy resource of a luxury type the foreign player owns, the ones Talronde lacks first (the luxury itself or its copy counts as held);
-- among equals the type held least, then the lowest index. A luxury without a copy resource is skipped. -1 when there is none.
local function PickLuxury(player, owner)
    local mine, theirs, copyOf = player:GetResources(), owner:GetResources(), CopyMap()
    local best, bestHeld = -1, nil
    for row in GameInfo.Resources() do
        if row.ResourceClassType == 'RESOURCECLASS_LUXURY' and theirs:GetResourceAmount(row.Index) > 0 then
            local copy = copyOf[row.Index]
            local held = copy ~= nil and mine:GetResourceAmount(row.Index) + mine:GetResourceAmount(copy) or nil
            if held ~= nil and (bestHeld == nil or held < bestHeld) then best, bestHeld = copy, held end
            if copy == nil and not m_SkipLogged[row.ResourceType] then
                m_SkipLogged[row.ResourceType] = true
                Log('no copy resource for ' .. row.ResourceType .. ', skipped')
            end
        end
    end
    return best
end

-- Returns 'OK' or the reason the command was refused; a refusal changes nothing.
function Mithril.OpenBranch(playerID, unitID)
    if not IsTalronde(playerID) then return 'NOT_TALRONDE' end
    local player = Players[playerID]
    local unit = unitID ~= nil and T.FindUnit(playerID, unitID) or nil
    if unit == nil then return 'NO_UNIT' end
    if not IsBranchUnit(unit) then return 'NOT_ENVOY' end
    local plot = T.PlotOf(unit)
    local city = plot ~= nil and CityAtPlot(plot) or nil
    local ownerID = city ~= nil and city:GetOwner() or -1
    local owner = ownerID >= 0 and Players[ownerID] or nil
    if owner == nil or ownerID == playerID or plot:GetOwner() ~= ownerID or owner:IsBarbarian() or IsTalronde(ownerID) then return 'NOT_FOREIGN' end
    if T.AtWar(playerID, ownerID) then return 'AT_WAR' end
    if city:GetProperty(KEY_CITY_BRANCH) ~= nil then return 'HAS_BRANCH' end
    local registry = LoadRegistry(player)
    if RefreshShares(player, #registry) < 1 then return 'NO_SHARE' end
    if player:GetTreasury():GetGoldBalance() < C_BRANCH_OPEN then return 'NO_GOLD' end
    local copy = PickLuxury(player, owner)
    player:GetTreasury():ChangeGoldBalance(-C_BRANCH_OPEN)
    if copy >= 0 then player:GetResources():ChangeResourceAmount(copy, 1) end
    table.insert(registry, { owner = ownerID, city = city:GetID(), x = city:GetX(), y = city:GetY(), copy = copy })
    SaveRegistry(player, registry)
    city:SetProperty(KEY_CITY_BRANCH, playerID)
    pcall(function() UnitManager.FinishMoves(unit) end)
    Maintain(playerID)
    Log('player ' .. playerID .. ' opened a branch in city ' .. city:GetID() .. ' of player ' .. ownerID .. ', luxury copy ' .. copy
        .. ', shares left ' .. GetNum(player, KEY_SHARES) .. ', unit ' .. unitID .. (T.FindUnit(playerID, unitID) ~= nil and ' stands' or ' is gone'))
    return 'OK'
end

-- ---------------------------------------------------------------- AI

local function CityKey(city)
    return city:GetOwner() .. ':' .. city:GetID()
end

-- The foreign city the AI sends its envoy to: no branch yet, no war, the highest keep fee, then the nearest, then the lowest ids.
-- avoided (optional) has the CityKey of each city to leave out as a key.
function Mithril.AiTarget(playerID, unit, avoided)
    local cities, itemPlus = {}, GetNum(Players[playerID], KEY_KEEP_ITEM_PLUS)
    for _, otherID in ipairs(T.MajorIDs(function(id) return id ~= playerID and not IsTalronde(id) and not T.AtWar(playerID, id) end)) do
        for _, city in Players[otherID]:GetCities():Members() do
            if city:GetProperty(KEY_CITY_BRANCH) == nil and not (avoided or {})[CityKey(city)] then table.insert(cities, city) end
        end
    end
    return T.Lowest(cities, function(city)
        local fee = Mithril.KeepFee(Mithril.CityCounts(city), itemPlus)
        return fee > 0 and { -fee, T.Distance(unit, city), city:GetOwner(), city:GetID() } or nil
    end)
end

-- The plot an AI envoy walks to for a city: plots next to the city first, then the one nearest the unit, then the lowest index; nil when none is free.
-- A foreign City Center cannot be entered, so an envoy opens a branch from a plot of the city's territory: land, free of units, not a City Center.
function Mithril.AiStandPlot(city, unit)
    return T.Lowest(T.PlotsInRange(city:GetX(), city:GetY(), STAND_RADIUS), function(plot)
        if plot:GetOwner() ~= city:GetOwner() or not T.IsFreeLand(plot) or not IsSameCity(CityAtPlot(plot), city) then return nil end
        return { T.Distance(city, plot) > 1 and 1 or 0, T.Distance(unit, plot), plot:GetIndex() }
    end)
end

-- Walks the unit to a plot. RequestOperation MOVE_TO is the route the game's own units use; MoveUnit stays as the fallback when it is missing or raises.
local function OrderMove(unit, plot)
    local x, y = plot:GetX(), plot:GetY()
    local ok, err = pcall(function()
        UnitManager.RequestOperation(unit, UnitOperationTypes.MOVE_TO, { [UnitOperationTypes.PARAM_X or 'X'] = x, [UnitOperationTypes.PARAM_Y or 'Y'] = y })
    end)
    if ok then return end
    local moved, moveErr = pcall(function() UnitManager.MoveUnit(unit, x, y) end)
    if not moved then Log('envoy move failed: ' .. tostring(err) .. ' / ' .. tostring(moveErr)) end
end

-- The cities a unit keeps away from, without those whose time is over.
local function AvoidedCities(unitKey, turn)
    local avoided = m_Avoid[unitKey] or {}
    for cityKey, untilTurn in pairs(avoided) do
        if untilTurn <= turn then avoided[cityKey] = nil end
    end
    m_Avoid[unitKey] = avoided
    return avoided
end

-- One AI envoy: opens a branch when it stands in the territory of its target city, else walks to a free plot of that territory.
-- A city is dropped for AVOID_TURNS when it has no free plot, or when MAX_STALLS orders in a row left the envoy where it was (closed borders).
local function RunEnvoy(playerID, unit, turn)
    local unitKey = playerID .. ':' .. unit:GetID()
    local avoided, standing = AvoidedCities(unitKey, turn), T.PlotOf(unit)
    local here = standing ~= nil and standing:GetOwner() >= 0 and CityAtPlot(standing) or nil
    for _ = 1, MAX_TARGET_TRIES do
        local target = Mithril.AiTarget(playerID, unit, avoided)
        if target == nil then return end
        if IsSameCity(here, target) and standing:GetOwner() == target:GetOwner() then
            m_Walk[unitKey] = nil
            Mithril.OpenBranch(playerID, unit:GetID())
            return
        end
        local cityKey, walk = CityKey(target), m_Walk[unitKey]
        if walk ~= nil and walk.city == cityKey and walk.x == unit:GetX() and walk.y == unit:GetY() then
            walk.stalls = walk.stalls + 1
        else
            walk = { city = cityKey, x = unit:GetX(), y = unit:GetY(), stalls = 0 }
        end
        local stand = walk.stalls < MAX_STALLS and Mithril.AiStandPlot(target, unit) or nil
        if stand ~= nil then
            m_Walk[unitKey] = walk
            Log('envoy ' .. unit:GetID() .. ' of player ' .. playerID .. ' ordered from (' .. unit:GetX() .. ',' .. unit:GetY() .. ') to ('
                .. stand:GetX() .. ',' .. stand:GetY() .. '), territory of city ' .. cityKey)
            OrderMove(unit, stand)
            return
        end
        local why = walk.stalls >= MAX_STALLS and ' did not move for ' .. MAX_STALLS .. ' orders toward city ' .. cityKey .. ' (closed borders?)'
            or ': no free plot in the territory of city ' .. cityKey
        Log('envoy ' .. unit:GetID() .. ' of player ' .. playerID .. why .. ', skipping it for ' .. AVOID_TURNS .. ' turns')
        avoided[cityKey], m_Walk[unitKey] = turn + AVOID_TURNS, nil
    end
end

-- One round for an AI Talronde player: each branch unit opens a branch once it stands in the territory of its target city (AiTarget), else walks there;
-- in the territory of any other city it opens none. Short of Gold with a share in hand, the round logs one line per GOLD_LOG_INTERVAL turns.
-- It orders unit moves, so it waits until the moves are restored (they are 0 during PlayerTurnStarted).
local function OnPlayerTurnStartComplete(playerID)
    local player, turn = Players[playerID], Game.GetCurrentGameTurn()
    if not IsTalronde(playerID) or player:IsHuman() then return end
    local envoys, seen = {}, {}
    for _, unit in player:GetUnits():Members() do
        if IsBranchUnit(unit) then
            table.insert(envoys, unit)
            seen[unit:GetID()] = true
        end
    end
    m_Envoys[playerID] = seen
    local shares = GetNum(player, KEY_SHARES)
    if shares < 1 then return end
    local gold = player:GetTreasury():GetGoldBalance()
    if gold < C_BRANCH_OPEN then
        if m_GoldLogged[playerID] == nil or turn - m_GoldLogged[playerID] >= GOLD_LOG_INTERVAL then
            m_GoldLogged[playerID] = turn
            Log('AI player ' .. playerID .. ' opens no branch: Gold ' .. math.floor(gold) .. ' is below the fee ' .. C_BRANCH_OPEN .. ', shares ' .. shares)
        end
        return
    end
    for _, unit in ipairs(envoys) do
        if GetNum(player, KEY_SHARES) >= 1 then RunEnvoy(playerID, unit, turn) end
    end
end

-- The engine's removal of an AI's branch unit is logged with its turn.
local function OnUnitRemovedFromMap(playerID, unitID)
    local seen = m_Envoys[playerID]
    if seen ~= nil and seen[unitID] then
        seen[unitID] = nil
        Log('branch unit ' .. unitID .. ' of player ' .. playerID .. ' left the map in turn ' .. Game.GetCurrentGameTurn())
    end
end

-- ---------------------------------------------------------------- Extreme Arena marker (fallback)

-- With ARENA_COVER_MODE: marks the City Center of every city that lies within the building's RegionalRange of another city's Extreme Arena.
function Mithril.SyncArenaCover(playerID)
    local row = GameInfo.Buildings[ARENA_BUILDING]
    if not ARENA_COVER_MODE or row == nil then return 0 end
    local sites, marked = T.CitiesWithBuilding(Players[playerID], ARENA_BUILDING), 0
    for _, city in Players[playerID]:GetCities():Members() do
        local plot, covered = T.PlotOf(city), 0
        for _, site in ipairs(sites) do
            if site:GetID() ~= city:GetID() and T.Distance(site, city) <= (row.RegionalRange or 0) then covered = 1 end
        end
        if plot ~= nil then
            plot:SetProperty(KEY_ARENA_COVER, covered)
            marked = marked + covered
        end
    end
    return marked
end

-- ---------------------------------------------------------------- Ledger table

local function IsCount(value)
    return type(value) == 'number' and value == math.floor(value) and value >= 0 and value <= MAX_ITEMS
end

-- The UI sends one foreign city with its Great Work, Relic and Artifact counts; the same values written twice change nothing.
-- A request with Stamp = 1 and no city only stamps the turn: the UI sends it when a pass found nothing to change.
-- Every sync, with or without a change in the counts, stamps the turn on all Talronde players.
-- Returns 'OK' or the refusal. The sender may be any player, the table is global.
function Mithril.SyncLedger(senderID, params)
    if params == nil or Players[senderID] == nil then return 'NO_PARAMS' end
    local ownerID, cityID = params.CityOwner, params.CityID
    if params.Stamp ~= 1 or ownerID ~= nil or cityID ~= nil then
        local owner = type(ownerID) == 'number' and Players[ownerID] or nil
        if owner == nil or IsTalronde(ownerID) then return 'BAD_OWNER' end
        local city = type(cityID) == 'number' and owner:GetCities():FindID(cityID) or nil
        if city == nil then return 'NO_CITY' end
        for _, item in ipairs(ITEMS) do
            if item.key ~= nil and not IsCount(params[item.param]) then return 'BAD_COUNT' end
        end
        for _, item in ipairs(ITEMS) do
            if item.key ~= nil then SetIfChanged(city, item.key, params[item.param]) end
        end
    end
    for _, id in ipairs(TalrondeIDs()) do SetIfChanged(Players[id], KEY_LEDGER_TURN, Game.GetCurrentGameTurn()) end
    return 'OK'
end

-- ---------------------------------------------------------------- Turn and events

-- One turn start of one Talronde player. The active branches pay once per turn, in whole Gold; the thousandths left over wait in KEEP_REMAINDER.
-- Everything else is safe to repeat.
function Mithril.ProcessTurn(playerID)
    if not IsTalronde(playerID) then return end
    PublishBranchUnits()
    local player, turn = Players[playerID], Game.GetCurrentGameTurn()
    local count, milli = Maintain(playerID)
    Mithril.SyncArenaCover(playerID)
    if T.OncePerTurn(player, KEY_KEEP_TURN) then
        local carry = GetNum(player, KEY_KEEP_REMAINDER) + milli
        local paid = math.floor(carry / FEE_SCALE)
        player:SetProperty(KEY_KEEP_REMAINDER, carry - paid * FEE_SCALE)
        if paid > 0 then player:GetTreasury():ChangeGoldBalance(paid) end
        Log('turn ' .. turn .. ' player ' .. player:GetID() .. ': ' .. count .. ' branches, fees ' .. milli .. '/' .. FEE_SCALE .. ', paid ' .. paid)
    end
end

local function OnDistrictConstructed(playerID)
    if IsTalronde(playerID) then Maintain(playerID) end
end

-- A city that changes hands or disappears can close a branch or remove a Vault. Maintain is safe to repeat and needs no event argument.
local function OnCityChanged(source)
    local ids = TalrondeIDs()
    for _, id in ipairs(ids) do Maintain(id) end
    Log('city change via ' .. source .. ': turn ' .. Game.GetCurrentGameTurn() .. ', Talronde players checked ' .. #ids)
end

local function OnLoadScreenClose()
    for _, id in ipairs(TalrondeIDs()) do Mithril.ProcessTurn(id) end
end

local function OnOpenBranch(playerID, unitID)
    Log('open branch by player ' .. tostring(playerID) .. ' unit ' .. tostring(unitID) .. ': ' .. Mithril.OpenBranch(playerID, unitID))
end

local function OnSyncLedger(playerID, params)
    local result = Mithril.SyncLedger(playerID, params)
    if result ~= 'OK' then Log('ledger sync from player ' .. tostring(playerID) .. ' refused: ' .. result) end
end

Register(GameEvents, 'PlayerTurnStarted', Mithril.ProcessTurn)
Register(GameEvents, 'PlayerTurnStartComplete', OnPlayerTurnStartComplete)
Register(GameEvents, 'OnDistrictConstructed', OnDistrictConstructed)
Register(GameEvents, 'CityConquered', function() OnCityChanged('CityConquered') end)
Register(Events, 'CityRemovedFromMap', function() OnCityChanged('CityRemovedFromMap') end)
Register(Events, 'CityTransfered', function() OnCityChanged('CityTransfered') end)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(Events, 'UnitRemovedFromMap', OnUnitRemovedFromMap)
Register(GameEvents, EVENT_OPEN, OnOpenBranch)
Register(GameEvents, EVENT_SYNC, OnSyncLedger)
Register(GameEvents, EVENT_ADD_UNIT, AddBranchUnit)
Log('script loaded')

return Mithril
