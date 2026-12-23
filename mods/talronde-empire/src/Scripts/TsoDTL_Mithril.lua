-- Talronde Mithril (Gameplay): Mithril Vault Branch shares, branches in foreign cities, keep fees, luxury copies, ledger table, Extreme Arena marker fallback.
-- Rules are in docs/impl-plan.md section 3.2. State is in player, city and plot properties; every step is idempotent, so a load or a repeated hook changes nothing.
-- Branch units: Mithril.UnitWhitelist holds unit type names. A GameCore Lua state appends one at run time with GameEvents.TSOD_TALRONDE_ADD_BRANCH_UNIT.Call('UNIT_TRADER');
-- the entry lasts until the game ends. The list is mirrored to each Talronde player's TSOD_TALRONDE_BRANCH_UNITS (';' before, between and after the names) for the UI.

local CIV_TRAIT = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local VAULT_DISTRICT = 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT'
local ARENA_BUILDING = 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA'
local SHARE_RESOURCE = 'RESOURCE_TSOD_TALRONDE_BRANCH_SHARE'
local COPY_PREFIX = 'RESOURCE_TSOD_TALRONDE_COPY_'            -- + the luxury's name without RESOURCE_, rows in Core/TsoDTL_MithrilVault.sql

-- Parameters, docs/balance-analysis.md section 6. Gold per item; fixed values, never multiplied.
local G_WW = 2                       -- World Wonder
local G_NW = 2                       -- Natural Wonder
local G_GW = 1                       -- Great Work
local G_RELIC = 2
local G_ARTIFACT = 1
local CAP_BRANCH = 4                 -- keep fee ceiling per branch and turn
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
local KEY_KEEP_CAP_PLUS = 'TSOD_TALRONDE_KEEP_CAP_PLUS'
local KEY_LEDGER_TURN = 'TSOD_TALRONDE_LEDGER_TURN'
local KEY_CITY_BRANCH = 'TSOD_TALRONDE_BRANCH'                 -- foreign city: id of the Talronde player whose branch it hosts
local KEY_LEDGER_GW = 'TSOD_TALRONDE_LEDGER_GW'
local KEY_LEDGER_RELIC = 'TSOD_TALRONDE_LEDGER_RELIC'
local KEY_LEDGER_ARTIFACT = 'TSOD_TALRONDE_LEDGER_ARTIFACT'
local KEY_RITE_STATE = 'TSOD_TALRONDE_RITE_STATE'              -- written by the Coming-of-Age Ceremony script; 1 pauses the fees
local KEY_ARENA_COVER = 'TSOD_TALRONDE_ARENA_COVER'            -- City Center plot

local EVENT_OPEN = 'TSOD_TALRONDE_OPEN_BRANCH'
local EVENT_SYNC = 'TSOD_TALRONDE_SYNC_LEDGER'
local EVENT_ADD_UNIT = 'TSOD_TALRONDE_ADD_BRANCH_UNIT'

-- Branch state codes of the summary entries.
local STATE_ACTIVE, STATE_WAR, STATE_RITE = 0, 1, 2

local Mithril = {}
Mithril.UnitWhitelist = { UNIT_TSOD_TALRONDE_MITHRIL_ENVOY = true }
local m_TalrondeCivs = {}
local m_WonderIndexes = nil
local m_CopyOf, m_IsCopy = nil, nil
local m_SkipLogged = {}
local m_Walk = {}                    -- "player:unit" -> the last walk order { city = "owner:id", x, y, stalls }; lost on load, which only restarts the count
local m_Avoid = {}                   -- "player:unit" -> { ["owner:id"] = turn until which the city is dropped }
local m_GoldLogged = {}              -- AI player -> turn of the last "short of Gold" line; lost on load
local m_Envoys = {}                  -- AI player -> set of branch unit ids at the last round, for the removal log; lost on load

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Mithril: ' .. (tostring(text):gsub('%%', '%%%%')))
end

local function GetNum(object, key)
    local value = object:GetProperty(key)
    if value == nil then
        return 0
    end
    return tonumber(value) or 0
end

local function IsTalronde(playerID)
    local player = Players[playerID]
    local config = PlayerConfigurations[playerID]
    return player ~= nil and config ~= nil and player:IsAlive() and player:IsMajor()
        and m_TalrondeCivs[config:GetCivilizationTypeName()] == true
end

local function TalrondeIDs()
    local ids = {}
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        if IsTalronde(player:GetID()) then
            table.insert(ids, player:GetID())
        end
    end
    return ids
end

-- Property writes that skip an unchanged value.
local function SetIfChanged(object, key, value)
    if object:GetProperty(key) ~= value then
        object:SetProperty(key, value)
    end
end

-- ---------------------------------------------------------------- Keep fee (the only copy of the formula)

-- counts: ww, nw, gw, relic, artifact. The items sort by value, high to low, and fall into tiers of TIER_N; the sum is capped.
-- itemPlus and capPlus come from the Andar ability; nil is 0. The result is Gold, never a product of two rates.
function Mithril.KeepFee(counts, itemPlus, capPlus)
    itemPlus, capPlus = tonumber(itemPlus) or 0, tonumber(capPlus) or 0
    local values = {}
    local function add(count, value)
        for _ = 1, math.min(math.floor(tonumber(count) or 0), MAX_ITEMS) do
            table.insert(values, value + itemPlus)
        end
    end
    add(counts.ww, G_WW)
    add(counts.nw, G_NW)
    add(counts.gw, G_GW)
    add(counts.relic, G_RELIC)
    add(counts.artifact, G_ARTIFACT)
    table.sort(values, function(a, b) return a > b end)
    local total = 0
    for index, value in ipairs(values) do
        local tier = math.floor((index - 1) / TIER_N) + 1
        total = total + value * (TIER_WEIGHTS[tier] or TIER_WEIGHTS[#TIER_WEIGHTS])
    end
    return math.min(CAP_BRANCH + capPlus, total)
end

local function FeeMilli(fee)
    return math.floor(fee * FEE_SCALE + 0.5)
end

-- ---------------------------------------------------------------- Finding cities

-- The city that owns the territory of a plot: the plot-index form first, the coordinate form second, then the owner's nearest city.
local function CityAtPlot(plot)
    if plot == nil then
        return nil
    end
    local ok, city = pcall(function() return Cities.GetPlotPurchaseCity(plot:GetIndex()) end)
    if not ok or city == nil then
        ok, city = pcall(function() return Cities.GetPlotPurchaseCity(plot:GetX(), plot:GetY()) end)
    end
    if ok and city ~= nil then
        return city
    end
    local owner = plot:GetOwner()
    local ownerPlayer = owner ~= nil and owner >= 0 and Players[owner] or nil
    if ownerPlayer == nil then
        return nil
    end
    local best, bestDistance = nil, nil
    for _, candidate in ownerPlayer:GetCities():Members() do
        local distance = Map.GetPlotDistance(plot:GetX(), plot:GetY(), candidate:GetX(), candidate:GetY())
        if bestDistance == nil or distance < bestDistance then
            best, bestDistance = candidate, distance
        end
    end
    return best
end

-- A registered branch city: by position first (a conquest may give the city a new id), then by owner and id.
local function FindBranchCity(entry)
    local ok, city = pcall(function() return CityManager.GetCityAt(entry.x, entry.y) end)
    if ok and city ~= nil then
        return city
    end
    local owner = Players[entry.owner]
    if owner ~= nil then
        return owner:GetCities():FindID(entry.city)
    end
    return nil
end

-- ---------------------------------------------------------------- Items of a city

local function WonderIndexes()
    if m_WonderIndexes == nil then
        m_WonderIndexes = {}
        for row in GameInfo.Buildings() do
            if row.IsWonder == true or row.IsWonder == 1 then
                table.insert(m_WonderIndexes, row.Index)
            end
        end
    end
    return m_WonderIndexes
end

local function CountWorldWonders(city)
    local buildings = city:GetBuildings()
    local count = 0
    for _, index in ipairs(WonderIndexes()) do
        if buildings:HasBuilding(index) then
            count = count + 1
        end
    end
    return count
end

-- Natural Wonders on the plots the city owns; a wonder of several plots counts once, by its feature.
local function CountNaturalWonders(city)
    local seen, count = {}, 0
    local x, y, owner = city:GetX(), city:GetY(), city:GetOwner()
    for dx = -NATURAL_WONDER_RADIUS, NATURAL_WONDER_RADIUS do
        for dy = -NATURAL_WONDER_RADIUS, NATURAL_WONDER_RADIUS do
            local plot = Map.GetPlotXYWithRangeCheck(x, y, dx, dy, NATURAL_WONDER_RADIUS)
            if plot ~= nil and plot:GetOwner() == owner and plot:IsNaturalWonder() then
                local home = CityAtPlot(plot)
                local feature = plot:GetFeatureType()
                if (home == nil or home:GetID() == city:GetID()) and not seen[feature] then
                    seen[feature] = true
                    count = count + 1
                end
            end
        end
    end
    return count
end

-- World and Natural Wonders are counted here; Great Works, Relics and Artifacts are read from the table the UI fills (SYNC_LEDGER).
function Mithril.CityCounts(city)
    return {
        ww = CountWorldWonders(city), nw = CountNaturalWonders(city),
        gw = GetNum(city, KEY_LEDGER_GW), relic = GetNum(city, KEY_LEDGER_RELIC), artifact = GetNum(city, KEY_LEDGER_ARTIFACT),
    }
end

-- ---------------------------------------------------------------- Registry, summary and aggregates

local function LoadRegistry(player)
    local list = {}
    local text = player:GetProperty(KEY_BRANCH_REG)
    if type(text) == 'string' then
        for owner, city, x, y, lux in text:gmatch('(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+)') do
            table.insert(list, { owner = tonumber(owner), city = tonumber(city), x = tonumber(x), y = tonumber(y), lux = tonumber(lux) })
        end
    end
    return list
end

local function SaveRegistry(player, list)
    local parts = {}
    for _, e in ipairs(list) do
        table.insert(parts, table.concat({ e.owner, e.city, e.x, e.y, e.lux }, ':'))
    end
    SetIfChanged(player, KEY_BRANCH_REG, table.concat(parts, ';'))
end

-- Branches hosted per foreign player, counted over every Talronde player's registry; owners in `extra` are rewritten too, so a closed or transferred branch updates its former host.
local function RefreshHosted(extra)
    local hosted, owners = {}, {}
    for _, id in ipairs(TalrondeIDs()) do
        for _, e in ipairs(LoadRegistry(Players[id])) do
            hosted[e.owner] = (hosted[e.owner] or 0) + 1
            owners[e.owner] = true
        end
    end
    for _, owner in ipairs(extra or {}) do
        owners[owner] = true
    end
    for owner in pairs(owners) do
        local player = Players[owner]
        if player ~= nil then
            local count = hosted[owner]
            if (player:GetProperty(KEY_BRANCH_HOSTED) or 0) ~= (count or 0) then
                player:SetProperty(KEY_BRANCH_HOSTED, count)
            end
        end
    end
end

-- Luxury resource index -> index of its copy resource, found by name; a luxury without a copy row is left out. m_IsCopy holds the copy indexes.
local function CopyMap()
    if m_CopyOf == nil then
        m_CopyOf, m_IsCopy = {}, {}
        for row in GameInfo.Resources() do
            if row.ResourceClassType == 'RESOURCECLASS_LUXURY' then
                local copy = GameInfo.Resources[COPY_PREFIX .. row.ResourceType:sub(#'RESOURCE_' + 1)]
                if copy ~= nil then
                    m_CopyOf[row.Index], m_IsCopy[copy.Index] = copy.Index, true
                end
            end
        end
    end
    return m_CopyOf, m_IsCopy
end

-- The registered copy resource of an entry; an index that is not a copy resource (never a real luxury) reads as none.
local function LuxuryIndex(entry)
    local _, isCopy = CopyMap()
    return entry.lux ~= nil and entry.lux >= 0 and isCopy[entry.lux] and entry.lux or nil
end

-- A closed branch takes back the luxury copy it brought.
local function ReleaseLuxury(player, entry)
    local index = LuxuryIndex(entry)
    if index ~= nil then
        local resources = player:GetResources()
        if resources:GetResourceAmount(index) >= 1 then
            resources:ChangeResourceAmount(index, -1)
        end
    end
end

-- Each copy stockpile equals the number of registered branches that hold that copy.
local function RefreshCopies(player, entries)
    local want = {}
    for _, entry in ipairs(entries) do
        local index = LuxuryIndex(entry)
        if index ~= nil then
            want[index] = (want[index] or 0) + 1
        end
    end
    local resources = player:GetResources()
    local _, isCopy = CopyMap()
    for index in pairs(isCopy) do
        local have, need = resources:GetResourceAmount(index), want[index] or 0
        if have ~= need then
            resources:ChangeResourceAmount(index, need - have)
        end
    end
end

local function ShareResourceIndex()
    local row = GameInfo.Resources ~= nil and GameInfo.Resources[SHARE_RESOURCE] or nil
    return row ~= nil and row.Index or nil
end

local function CountVaults(player)
    local row = GameInfo.Districts ~= nil and GameInfo.Districts[VAULT_DISTRICT] or nil
    if row == nil then
        return 0
    end
    local count = 0
    for _, district in player:GetDistricts():Members() do
        if district:GetType() == row.Index and district:IsComplete() then
            count = count + 1
        end
    end
    return count
end

-- Shares = completed Vaults - open branches (never below 0); the hidden resource stockpile follows the property.
local function RefreshShares(player, openCount)
    local vaults = CountVaults(player)
    local shares = math.max(0, vaults - openCount)
    SetIfChanged(player, KEY_BRANCH_VAULTS, vaults)
    SetIfChanged(player, KEY_SHARES, shares)
    local index = ShareResourceIndex()
    if index ~= nil then
        local resources = player:GetResources()
        local have = resources:GetResourceAmount(index)
        if have ~= shares then
            resources:ChangeResourceAmount(index, shares - have)
        end
    end
    return shares
end

local function AtWar(playerID, otherID)
    local ok, war = pcall(function()
        return Players[playerID]:GetDiplomacy():IsAtWarWith(otherID) == true or Players[otherID]:GetDiplomacy():IsAtWarWith(playerID) == true
    end)
    return ok and war == true
end

local function BranchState(player, ownerID)
    if GetNum(player, KEY_RITE_STATE) == 1 then
        return STATE_RITE
    end
    if AtWar(player:GetID(), ownerID) then
        return STATE_WAR
    end
    return STATE_ACTIVE
end

-- Revalidates the registry (a city destroyed, captured by Talronde or by a third player), recounts the items, rebuilds the summary and the aggregates.
-- Returns the branch list with state, fee in thousandths and counts.
function Mithril.Maintain(playerID)
    local player = Players[playerID]
    local before = LoadRegistry(player)
    local itemPlus, capPlus = GetNum(player, KEY_KEEP_ITEM_PLUS), GetNum(player, KEY_KEEP_CAP_PLUS)
    local kept, branches, summary, nations, touched = {}, {}, {}, {}, {}
    for _, entry in ipairs(before) do
        local city = FindBranchCity(entry)
        local reason = nil
        if city == nil then
            reason = 'city gone'
        elseif IsTalronde(city:GetOwner()) then
            reason = 'city taken by Talronde'
        end
        if reason ~= nil then
            ReleaseLuxury(player, entry)
            if city ~= nil and city:GetProperty(KEY_CITY_BRANCH) == playerID then
                city:SetProperty(KEY_CITY_BRANCH, nil)
            end
            table.insert(touched, entry.owner)
            Log('branch in city ' .. entry.city .. ' of player ' .. entry.owner .. ' closed: ' .. reason)
        else
            if entry.owner ~= city:GetOwner() then
                table.insert(touched, entry.owner)
            end
            entry.owner, entry.city, entry.x, entry.y = city:GetOwner(), city:GetID(), city:GetX(), city:GetY()
            SetIfChanged(city, KEY_CITY_BRANCH, playerID)
            local counts = Mithril.CityCounts(city)
            local branch = {
                entry = entry, counts = counts, state = BranchState(player, entry.owner),
                fee = FeeMilli(Mithril.KeepFee(counts, itemPlus, capPlus)),
            }
            table.insert(kept, entry)
            table.insert(branches, branch)
            nations[entry.owner] = true
            table.insert(summary, table.concat({ entry.owner, entry.city, branch.state, branch.fee,
                counts.ww, counts.nw, counts.gw, counts.relic, counts.artifact }, ','))
        end
    end
    SaveRegistry(player, kept)
    RefreshCopies(player, kept)
    local nationCount = 0
    for _ in pairs(nations) do
        nationCount = nationCount + 1
    end
    SetIfChanged(player, KEY_BRANCH_OPEN, #kept)
    SetIfChanged(player, KEY_BRANCH_NATIONS, nationCount)
    SetIfChanged(player, KEY_BRANCH_SUMMARY, table.concat(summary, ';'))
    RefreshHosted(touched)
    RefreshShares(player, #kept)
    return branches
end

-- ---------------------------------------------------------------- Whitelist

local function WhitelistText()
    local names = {}
    for name in pairs(Mithril.UnitWhitelist) do
        table.insert(names, name)
    end
    table.sort(names)
    return ';' .. table.concat(names, ';') .. ';'
end

local function PublishWhitelist()
    local text = WhitelistText()
    for _, id in ipairs(TalrondeIDs()) do
        SetIfChanged(Players[id], KEY_BRANCH_UNITS, text)
        SetIfChanged(Players[id], KEY_BRANCH_COST, C_BRANCH_OPEN)
    end
end

function Mithril.AddBranchUnit(typeName)
    if type(typeName) == 'string' and typeName ~= '' then
        Mithril.UnitWhitelist[typeName] = true
        PublishWhitelist()
        Log('branch unit added: ' .. typeName)
    end
end

local function UnitTypeName(unit)
    local row = GameInfo.Units[unit:GetType()]
    return row ~= nil and row.UnitType or nil
end

-- ---------------------------------------------------------------- Opening a branch

-- The copy resource of a luxury type the foreign player owns, the ones Talronde lacks first (the luxury itself or its copy counts as held);
-- among equals the type held least, then the lowest index. A luxury without a copy resource is skipped. -1 when there is none.
local function PickLuxury(player, owner)
    local mine, theirs = player:GetResources(), owner:GetResources()
    local copyOf = CopyMap()
    local best, bestHeld = -1, nil
    for row in GameInfo.Resources() do
        if row.ResourceClassType == 'RESOURCECLASS_LUXURY' and theirs:GetResourceAmount(row.Index) > 0 then
            local copy = copyOf[row.Index]
            if copy == nil then
                if not m_SkipLogged[row.ResourceType] then
                    m_SkipLogged[row.ResourceType] = true
                    Log('no copy resource for ' .. row.ResourceType .. ', skipped')
                end
            else
                local held = mine:GetResourceAmount(row.Index) + mine:GetResourceAmount(copy)
                if bestHeld == nil or held < bestHeld then
                    best, bestHeld = copy, held
                end
            end
        end
    end
    return best
end

-- Returns 'OK' or the reason the command was refused; a refusal changes nothing.
function Mithril.OpenBranch(playerID, unitID)
    if not IsTalronde(playerID) then
        return 'NOT_TALRONDE'
    end
    local player = Players[playerID]
    local unit = unitID ~= nil and player:GetUnits():FindID(unitID) or nil
    if unit == nil then
        return 'NO_UNIT'
    end
    local typeName = UnitTypeName(unit)
    if typeName == nil or Mithril.UnitWhitelist[typeName] ~= true then
        return 'NOT_ENVOY'
    end
    local plot = Map.GetPlot(unit:GetX(), unit:GetY())
    local city = CityAtPlot(plot)
    local ownerID = city ~= nil and city:GetOwner() or nil
    local owner = ownerID ~= nil and ownerID >= 0 and Players[ownerID] or nil
    if owner == nil or ownerID == playerID or plot:GetOwner() ~= ownerID or owner:IsBarbarian() or IsTalronde(ownerID) then
        return 'NOT_FOREIGN'
    end
    if AtWar(playerID, ownerID) then
        return 'AT_WAR'
    end
    if city:GetProperty(KEY_CITY_BRANCH) ~= nil then
        return 'HAS_BRANCH'
    end
    local registry = LoadRegistry(player)
    if RefreshShares(player, #registry) < 1 then
        return 'NO_SHARE'
    end
    if player:GetTreasury():GetGoldBalance() < C_BRANCH_OPEN then
        return 'NO_GOLD'
    end
    local luxury = PickLuxury(player, owner)
    player:GetTreasury():ChangeGoldBalance(-C_BRANCH_OPEN)
    if luxury >= 0 then
        player:GetResources():ChangeResourceAmount(luxury, 1)
    end
    table.insert(registry, { owner = ownerID, city = city:GetID(), x = city:GetX(), y = city:GetY(), lux = luxury })
    SaveRegistry(player, registry)
    city:SetProperty(KEY_CITY_BRANCH, playerID)
    pcall(function() UnitManager.FinishMoves(unit) end)
    Mithril.Maintain(playerID)
    Log('player ' .. playerID .. ' opened a branch in city ' .. city:GetID() .. ' of player ' .. ownerID .. ', luxury copy ' .. luxury
        .. ', shares left ' .. GetNum(player, KEY_SHARES) .. ', unit ' .. unitID .. (player:GetUnits():FindID(unitID) ~= nil and ' stands' or ' is gone'))
    return 'OK'
end

-- ---------------------------------------------------------------- Settlement

-- Pays the active branches once per turn, in whole Gold; the thousandths left over wait in KEEP_REMAINDER.
local function Settle(player, branches, turn)
    local milli = 0
    for _, branch in ipairs(branches) do
        if branch.state == STATE_ACTIVE then
            milli = milli + branch.fee
        end
    end
    local carry = GetNum(player, KEY_KEEP_REMAINDER) + milli
    local pay = math.floor(carry / FEE_SCALE)
    player:SetProperty(KEY_KEEP_REMAINDER, carry - pay * FEE_SCALE)
    if pay > 0 then
        player:GetTreasury():ChangeGoldBalance(pay)
    end
    Log('turn ' .. turn .. ' player ' .. player:GetID() .. ': ' .. #branches .. ' branches, fees ' .. milli .. '/' .. FEE_SCALE .. ', paid ' .. pay)
    return pay
end

-- ---------------------------------------------------------------- AI

-- The foreign city the AI sends its envoy to: no branch yet, no war, the highest keep fee, then the nearest, then the lowest ids.
-- avoid (optional) is a set of "owner:city" keys to leave out.
function Mithril.AiTarget(playerID, unit, avoid)
    local player = Players[playerID]
    local itemPlus, capPlus = GetNum(player, KEY_KEEP_ITEM_PLUS), GetNum(player, KEY_KEEP_CAP_PLUS)
    local best, bestFee, bestDistance = nil, 0, nil
    for _, other in ipairs(PlayerManager.GetAliveMajors()) do
        local otherID = other:GetID()
        if otherID ~= playerID and not IsTalronde(otherID) and not AtWar(playerID, otherID) then
            for _, city in other:GetCities():Members() do
                if city:GetProperty(KEY_CITY_BRANCH) == nil and not (avoid ~= nil and avoid[otherID .. ':' .. city:GetID()]) then
                    local fee = Mithril.KeepFee(Mithril.CityCounts(city), itemPlus, capPlus)
                    local distance = Map.GetPlotDistance(unit:GetX(), unit:GetY(), city:GetX(), city:GetY())
                    if fee > bestFee or (fee == bestFee and fee > 0 and (distance < bestDistance
                        or (distance == bestDistance and (otherID < best:GetOwner() or (otherID == best:GetOwner() and city:GetID() < best:GetID()))))) then
                        best, bestFee, bestDistance = city, fee, distance
                    end
                end
            end
        end
    end
    return best
end

-- A foreign City Center cannot be entered, so an envoy opens a branch from a plot of the city's territory: land, free of units, not a City Center.
local function IsStandable(plot)
    return not (plot:IsWater() or plot:IsMountain() or plot:IsImpassable() or plot:IsCity()) and plot:GetUnitCount() == 0
end

-- The plot an AI envoy walks to for a city: plots next to the city first, then the one nearest the unit, then the lowest index; nil when none is free.
function Mithril.AiStandPlot(city, unit)
    local cx, cy, ownerID = city:GetX(), city:GetY(), city:GetOwner()
    local best, bestA, bestB, bestC = nil, nil, nil, nil
    for dx = -STAND_RADIUS, STAND_RADIUS do
        for dy = -STAND_RADIUS, STAND_RADIUS do
            local plot = Map.GetPlotXYWithRangeCheck(cx, cy, dx, dy, STAND_RADIUS)
            if plot ~= nil and plot:GetOwner() == ownerID and IsStandable(plot) then
                local home = CityAtPlot(plot)
                if home ~= nil and home:GetOwner() == ownerID and home:GetID() == city:GetID() then
                    local a = Map.GetPlotDistance(cx, cy, plot:GetX(), plot:GetY()) > 1 and 1 or 0
                    local b = Map.GetPlotDistance(unit:GetX(), unit:GetY(), plot:GetX(), plot:GetY())
                    local c = plot:GetIndex()
                    if best == nil or a < bestA or (a == bestA and (b < bestB or (b == bestB and c < bestC))) then
                        best, bestA, bestB, bestC = plot, a, b, c
                    end
                end
            end
        end
    end
    return best
end

-- Walks the unit to a plot. RequestOperation MOVE_TO is the route the game's own units use; MoveUnit stays as the fallback when it is missing or raises.
local function OrderMove(unit, plot)
    local x, y = plot:GetX(), plot:GetY()
    local ok, err = pcall(function()
        UnitManager.RequestOperation(unit, UnitOperationTypes.MOVE_TO, { [UnitOperationTypes.PARAM_X or 'X'] = x, [UnitOperationTypes.PARAM_Y or 'Y'] = y })
    end)
    if ok then
        return true
    end
    local okMove, errMove = pcall(function() UnitManager.MoveUnit(unit, x, y) end)
    if not okMove then
        Log('envoy move failed: ' .. tostring(err) .. ' / ' .. tostring(errMove))
    end
    return okMove
end

local function AvoidSet(unitKey, turn)
    local set, kept = {}, m_Avoid[unitKey]
    for cityKey, untilTurn in pairs(kept or {}) do
        if untilTurn > turn then
            set[cityKey] = true
        else
            kept[cityKey] = nil
        end
    end
    return set
end

local function DropCity(unitKey, cityKey, turn, avoid)
    m_Avoid[unitKey] = m_Avoid[unitKey] or {}
    m_Avoid[unitKey][cityKey] = turn + AVOID_TURNS
    m_Walk[unitKey] = nil
    avoid[cityKey] = true
end

-- One AI envoy: opens a branch when it stands in the territory of its target city, else walks to a free plot of that territory.
-- A city is dropped for AVOID_TURNS when it has no free plot, or when MAX_STALLS orders in a row left the envoy where it was (closed borders).
-- Returns 1 when a branch was opened.
local function RunEnvoy(playerID, unit, turn)
    local unitKey = playerID .. ':' .. unit:GetID()
    local avoid = AvoidSet(unitKey, turn)
    local standing = Map.GetPlot(unit:GetX(), unit:GetY())
    local here = standing ~= nil and standing:GetOwner() >= 0 and CityAtPlot(standing) or nil
    for _ = 1, MAX_TARGET_TRIES do
        local target = Mithril.AiTarget(playerID, unit, avoid)
        if target == nil then
            return 0
        end
        local ownerID, cityKey = target:GetOwner(), target:GetOwner() .. ':' .. target:GetID()
        if here ~= nil and standing:GetOwner() == ownerID and here:GetOwner() == ownerID and here:GetID() == target:GetID() then
            m_Walk[unitKey] = nil
            return Mithril.OpenBranch(playerID, unit:GetID()) == 'OK' and 1 or 0
        end
        local walk = m_Walk[unitKey]
        if walk ~= nil and walk.city == cityKey and walk.x == unit:GetX() and walk.y == unit:GetY() then
            walk.stalls = walk.stalls + 1
        else
            walk = { city = cityKey, x = unit:GetX(), y = unit:GetY(), stalls = 0 }
        end
        if walk.stalls >= MAX_STALLS then
            Log('envoy ' .. unit:GetID() .. ' of player ' .. playerID .. ' did not move for ' .. MAX_STALLS .. ' orders toward city ' .. cityKey
                .. ' (closed borders?), skipping it for ' .. AVOID_TURNS .. ' turns')
            DropCity(unitKey, cityKey, turn, avoid)
        else
            local stand = Mithril.AiStandPlot(target, unit)
            if stand == nil then
                Log('envoy ' .. unit:GetID() .. ' of player ' .. playerID .. ': no free plot in the territory of city ' .. cityKey .. ', skipping it for ' .. AVOID_TURNS .. ' turns')
                DropCity(unitKey, cityKey, turn, avoid)
            else
                m_Walk[unitKey] = walk
                Log('envoy ' .. unit:GetID() .. ' of player ' .. playerID .. ' ordered from (' .. unit:GetX() .. ',' .. unit:GetY() .. ') to ('
                    .. stand:GetX() .. ',' .. stand:GetY() .. '), territory of city ' .. cityKey)
                OrderMove(unit, stand)
                return 0
            end
        end
    end
    return 0
end

-- Remembers the AI's branch units so that the engine's removal of one is logged with its turn.
local function RememberEnvoys(player)
    local seen = {}
    for _, unit in player:GetUnits():Members() do
        local typeName = UnitTypeName(unit)
        if typeName ~= nil and Mithril.UnitWhitelist[typeName] == true then
            seen[unit:GetID()] = true
        end
    end
    m_Envoys[player:GetID()] = seen
end

-- One round for an AI Talronde player: each branch unit opens a branch once it stands in the territory of its target city (AiTarget), else walks there;
-- in the territory of any other city it opens none. Short of Gold with a share in hand, the round logs one line per GOLD_LOG_INTERVAL turns.
function Mithril.AiRound(playerID)
    local player = Players[playerID]
    if player:IsHuman() then
        return 0
    end
    RememberEnvoys(player)
    if GetNum(player, KEY_SHARES) < 1 then
        return 0
    end
    local opened, turn = 0, Game.GetCurrentGameTurn()
    local gold = player:GetTreasury():GetGoldBalance()
    if gold < C_BRANCH_OPEN then
        if m_GoldLogged[playerID] == nil or turn - m_GoldLogged[playerID] >= GOLD_LOG_INTERVAL then
            m_GoldLogged[playerID] = turn
            Log('AI player ' .. playerID .. ' opens no branch: Gold ' .. math.floor(gold) .. ' is below the fee ' .. C_BRANCH_OPEN .. ', shares ' .. GetNum(player, KEY_SHARES))
        end
        return 0
    end
    for _, unit in player:GetUnits():Members() do
        local typeName = UnitTypeName(unit)
        if typeName ~= nil and Mithril.UnitWhitelist[typeName] == true and GetNum(player, KEY_SHARES) >= 1 then
            opened = opened + RunEnvoy(playerID, unit, turn)
        end
    end
    return opened
end

local function OnUnitRemovedFromMap(playerID, unitID)
    local seen = m_Envoys[playerID]
    if seen ~= nil and seen[unitID] then
        seen[unitID] = nil
        Log('branch unit ' .. unitID .. ' of player ' .. playerID .. ' left the map in turn ' .. Game.GetCurrentGameTurn())
    end
end

-- ---------------------------------------------------------------- Extreme Arena marker (fallback)

local function ArenaRange()
    local row = GameInfo.Buildings ~= nil and GameInfo.Buildings[ARENA_BUILDING] or nil
    return row ~= nil and row.Index or nil, row ~= nil and row.RegionalRange or 0
end

-- With ARENA_COVER_MODE: marks the City Center of every city that lies within the building's RegionalRange of another city's Extreme Arena.
function Mithril.SyncArenaCover(playerID)
    if not ARENA_COVER_MODE then
        return 0
    end
    local index, range = ArenaRange()
    if index == nil then
        return 0
    end
    local cities, sites = {}, {}
    for _, city in Players[playerID]:GetCities():Members() do
        table.insert(cities, city)
        if city:GetBuildings():HasBuilding(index) then
            table.insert(sites, city)
        end
    end
    local marked = 0
    for _, city in ipairs(cities) do
        local covered = false
        for _, site in ipairs(sites) do
            if site:GetID() ~= city:GetID() and Map.GetPlotDistance(site:GetX(), site:GetY(), city:GetX(), city:GetY()) <= range then
                covered = true
            end
        end
        local plot = Map.GetPlot(city:GetX(), city:GetY())
        if plot ~= nil then
            plot:SetProperty(KEY_ARENA_COVER, covered and 1 or 0)
            marked = marked + (covered and 1 or 0)
        end
    end
    return marked
end

-- ---------------------------------------------------------------- Ledger table

local function CleanCount(value)
    if type(value) ~= 'number' or value ~= math.floor(value) or value < 0 or value > MAX_ITEMS then
        return nil
    end
    return value
end

-- Every sync, with or without a change in the counts, stamps the turn on all Talronde players.
local function StampLedger()
    local turn = Game.GetCurrentGameTurn()
    for _, id in ipairs(TalrondeIDs()) do
        SetIfChanged(Players[id], KEY_LEDGER_TURN, turn)
    end
end

-- The UI sends one foreign city with its Great Work, Relic and Artifact counts; the same values written twice change nothing.
-- A request with Stamp = 1 and no city only stamps the turn: the UI sends it when a pass found nothing to change.
-- Returns 'OK' or the refusal. The sender may be any player, the table is global.
function Mithril.SyncLedger(senderID, params)
    if params == nil or Players[senderID] == nil then
        return 'NO_PARAMS'
    end
    if params.Stamp == 1 and params.CityOwner == nil and params.CityID == nil then
        StampLedger()
        return 'OK'
    end
    local ownerID, cityID = params.CityOwner, params.CityID
    local owner = type(ownerID) == 'number' and Players[ownerID] or nil
    if owner == nil or IsTalronde(ownerID) then
        return 'BAD_OWNER'
    end
    local city = type(cityID) == 'number' and owner:GetCities():FindID(cityID) or nil
    if city == nil then
        return 'NO_CITY'
    end
    local gw, relic, artifact = CleanCount(params.GW), CleanCount(params.Relic), CleanCount(params.Artifact)
    if gw == nil or relic == nil or artifact == nil then
        return 'BAD_COUNT'
    end
    SetIfChanged(city, KEY_LEDGER_GW, gw)
    SetIfChanged(city, KEY_LEDGER_RELIC, relic)
    SetIfChanged(city, KEY_LEDGER_ARTIFACT, artifact)
    StampLedger()
    return 'OK'
end

-- ---------------------------------------------------------------- Turn and events

-- One turn start of one Talronde player; the settlement runs once per turn, everything else is safe to repeat.
function Mithril.ProcessTurn(playerID)
    if not IsTalronde(playerID) then
        return
    end
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    PublishWhitelist()
    local branches = Mithril.Maintain(playerID)
    Mithril.SyncArenaCover(playerID)
    if player:GetProperty(KEY_KEEP_TURN) ~= turn then
        player:SetProperty(KEY_KEEP_TURN, turn)
        Settle(player, branches, turn)
    end
end

local function OnPlayerTurnStarted(playerID)
    Mithril.ProcessTurn(playerID)
end

-- The AI branch round orders unit moves, so it waits until the moves are restored (they are 0 during PlayerTurnStarted).
local function OnPlayerTurnStartComplete(playerID)
    if IsTalronde(playerID) then
        Mithril.AiRound(playerID)
    end
end

local function OnDistrictConstructed(playerID)
    if IsTalronde(playerID) then
        Mithril.Maintain(playerID)
    end
end

-- A city that changes hands or disappears can close a branch or remove a Vault. Maintain is safe to repeat and needs no event argument.
local function OnCityChanged(source)
    local ids = TalrondeIDs()
    for _, id in ipairs(ids) do
        Mithril.Maintain(id)
    end
    Log('city change via ' .. source .. ': turn ' .. Game.GetCurrentGameTurn() .. ', Talronde players checked ' .. #ids)
end

local function OnCityConquered()
    OnCityChanged('CityConquered')
end

local function OnCityRemovedFromMap()
    OnCityChanged('CityRemovedFromMap')
end

local function OnCityTransfered()
    OnCityChanged('CityTransfered')
end

local function OnLoadScreenClose()
    for _, id in ipairs(TalrondeIDs()) do
        Mithril.ProcessTurn(id)
    end
end

local function OnOpenBranch(playerID, unitID, params)
    local result = Mithril.OpenBranch(playerID, unitID)
    Log('open branch by player ' .. tostring(playerID) .. ' unit ' .. tostring(unitID) .. ': ' .. result)
end

local function OnSyncLedger(playerID, params)
    local result = Mithril.SyncLedger(playerID, params)
    if result ~= 'OK' then
        Log('ledger sync from player ' .. tostring(playerID) .. ' refused: ' .. result)
    end
end

local function CollectData()
    for row in GameInfo.CivilizationTraits() do
        if row.TraitType == CIV_TRAIT then
            m_TalrondeCivs[row.CivilizationType] = true
        end
    end
end

-- One unavailable event must not stop the others from registering.
local function Register(owner, name, handler)
    local ok, err = pcall(function() owner[name].Add(handler) end)
    if not ok then
        Log('event ' .. name .. ' not available: ' .. tostring(err))
    end
end

CollectData()
Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Register(GameEvents, 'PlayerTurnStartComplete', OnPlayerTurnStartComplete)
Register(GameEvents, 'OnDistrictConstructed', OnDistrictConstructed)
Register(GameEvents, 'CityConquered', OnCityConquered)
Register(Events, 'CityRemovedFromMap', OnCityRemovedFromMap)
Register(Events, 'CityTransfered', OnCityTransfered)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(Events, 'UnitRemovedFromMap', OnUnitRemovedFromMap)
Register(GameEvents, EVENT_OPEN, OnOpenBranch)
Register(GameEvents, EVENT_SYNC, OnSyncLedger)
Register(GameEvents, EVENT_ADD_UNIT, Mithril.AddBranchUnit)
Log('script loaded')

return Mithril
