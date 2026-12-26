-- Talronde Enya (Gameplay): the ledgers behind the leader ability "Eternal Cradle" (docs/impl-plan.md WP7, docs/master-plan.md section 8.3).
-- Only plot and player properties are written. The modifiers in Core/TsoDTL_Enya.sql read them, and tourism is never read here:
-- the numbers exist only in the UI state (PlayerStats:GetTourism). A modifier cannot be detached, so every variable amount is a ledger of
-- fixed modifiers, one per binary digit, switched on and off by these properties. Every pass writes the whole target state (idempotent).
--   City Center plot  TSOD_TALRONDE_ENYA_SANCT_<0..6>   digits of (overflow points x ENYA_TOURISM_PER_OVERFLOW): the city's culture and tourism
--   City Center plot  TSOD_TALRONDE_ENYA_COLD           1 when the city stands on snow or tundra: the city's appeal bonus
--   Capital City Center plot  TSOD_TALRONDE_ENYA_BRANCH_<0..4>  digits of the branch tourism percent
--   Player  TSOD_TALRONDE_ENYA_BRANCH_PCT (percent applied, for the log and the UI), TSOD_TALRONDE_ENYA_ANCHOR (index + 1 of the plot that holds the branch digits, 0 for none)

include('TsoDTL_Lib')
local T = TsoDTL
local Log, _, Register = T.Kit('Enya')
local GetNum = T.GetNum

local ENYA_LEADER = 'LEADER_TSOD_TALRONDE_ENYA'

-- Parameters, docs/balance-analysis.md section 6 (#77).
local ENYA_TOURISM_PER_OVERFLOW = 3   -- culture and tourism per overflow Amenity point of a city, per turn
local ENYA_BRANCH_TOURISM_PCT = 25    -- percent of Enya's tourism at full coverage: every foreign nation hosts a branch
-- The overflow formula of Scripts/TsoDTL_Eggs.lua: Amenity surplus beyond the Ecstatic threshold. tests/enya_tests.lua checks both constants against Eggs.lua.
local ECSTATIC_MIN_SCORE = 5
local POP_PER_AMENITY = 2
-- Digits the SQL ledger has: SANCT_0..6 (value up to 127) and BRANCH_0..4 (percent up to 31). A larger value is clamped and logged.
local SANCT_DIGITS = 7
local BRANCH_DIGITS = 5
local COLD_TERRAINS = { ['TERRAIN_SNOW'] = true, ['TERRAIN_SNOW_HILLS'] = true, ['TERRAIN_TUNDRA'] = true, ['TERRAIN_TUNDRA_HILLS'] = true }

local KEY_SANCT = 'TSOD_TALRONDE_ENYA_SANCT_'
local KEY_BRANCH = 'TSOD_TALRONDE_ENYA_BRANCH_'
local KEY_COLD = 'TSOD_TALRONDE_ENYA_COLD'
local KEY_BRANCH_PCT = 'TSOD_TALRONDE_ENYA_BRANCH_PCT'
local KEY_ANCHOR = 'TSOD_TALRONDE_ENYA_ANCHOR'
local KEY_BRANCH_NATIONS = 'TSOD_TALRONDE_BRANCH_NATIONS'   -- written by Scripts/TsoDTL_Mithril.lua: foreign players that host a branch of this player

local Enya = {}

local function IsEnya(playerID)
    return T.IsLiveMajor(playerID) and T.HasLeader(playerID, ENYA_LEADER)
end

-- ---------------------------------------------------------------- Pure rules

-- Overflow points of a city: Amenity surplus beyond the Ecstatic threshold (the same number the Eggs script turns into hatching progress).
function Enya.OverflowPoints(amenities, population)
    return math.max(0, amenities - math.ceil(population / POP_PER_AMENITY) - ECSTATIC_MIN_SCORE)
end

-- Culture and tourism a city yields for its overflow points.
function Enya.SanctuaryValue(points)
    return points * ENYA_TOURISM_PER_OVERFLOW
end

-- Percent of Enya's tourism that the branch nations add: full percent at full coverage, linear below, rounded half up, none without foreign majors.
function Enya.BranchPercent(branchNations, foreignMajors)
    if foreignMajors <= 0 or branchNations <= 0 then return 0 end
    return math.floor(ENYA_BRANCH_TOURISM_PCT * math.min(branchNations, foreignMajors) / foreignMajors + 0.5)
end

-- Binary digits of a value, lowest first, as 0 or 1 in a table of `count` entries; a value above the largest one the digits hold is clamped.
function Enya.Digits(value, count)
    local limit, digits = 2 ^ count - 1, {}
    for index = 1, count do digits[index] = T.HasBit(math.min(value, limit), 2 ^ (index - 1)) and 1 or 0 end
    return digits, value > limit
end

-- ---------------------------------------------------------------- Writing the ledgers

-- Returns true when the value was clamped.
local function WriteDigits(plot, prefix, count, value)
    local digits, clamped = Enya.Digits(value, count)
    for index = 1, count do plot:SetProperty(prefix .. (index - 1), digits[index]) end
    return clamped
end

local function IsCold(plot)
    return T.Try(false, function() return COLD_TERRAINS[GameInfo.Terrains[plot:GetTerrainType()].TerrainType] end)
end

-- One city: the overflow digits and the cold-terrain flag. Returns the value written.
local function SyncCity(city)
    local plot = T.PlotOf(city)
    if plot == nil then return 0 end
    local value = Enya.SanctuaryValue(Enya.OverflowPoints(city:GetGrowth():GetAmenities(), city:GetPopulation()))
    if WriteDigits(plot, KEY_SANCT, SANCT_DIGITS, value) then
        Log('city ' .. city:GetID() .. ' overflow value ' .. value .. ' exceeds the ledger, clamped')
    end
    plot:SetProperty(KEY_COLD, IsCold(plot) and 1 or 0)
    return value
end

local function HoldsCityDigits(plot)
    for index = 0, SANCT_DIGITS - 1 do
        if GetNum(plot, KEY_SANCT .. index) ~= 0 then return true end
    end
    return GetNum(plot, KEY_COLD) ~= 0
end

local function ClearCityDigits(plot)
    WriteDigits(plot, KEY_SANCT, SANCT_DIGITS, 0)
    plot:SetProperty(KEY_COLD, 0)
end

-- The branch percent goes on one City Center plot. When the anchor changes, the old plot is zeroed first: a second City Center holding the digits would count twice.
local function SyncBranch(player)
    local capital = T.FindCapital(player)
    local plot = capital ~= nil and T.PlotOf(capital) or nil
    local previous = GetNum(player, KEY_ANCHOR) - 1      -- stored as plot index + 1, so that 0 means none
    if previous >= 0 and (plot == nil or previous ~= plot:GetIndex()) then
        local old = Map.GetPlotByIndex(previous)
        if old ~= nil then WriteDigits(old, KEY_BRANCH, BRANCH_DIGITS, 0) end
        player:SetProperty(KEY_ANCHOR, 0)
    end
    local nations, foreign = GetNum(player, KEY_BRANCH_NATIONS), #T.MajorIDs(function(id) return id ~= player:GetID() end)
    local percent = plot ~= nil and Enya.BranchPercent(nations, foreign) or 0
    if plot ~= nil then
        WriteDigits(plot, KEY_BRANCH, BRANCH_DIGITS, percent)
        player:SetProperty(KEY_ANCHOR, plot:GetIndex() + 1)
    end
    player:SetProperty(KEY_BRANCH_PCT, percent)
    return percent, nations, foreign
end

-- Whole state of one Enya player. Safe to call any number of times.
function Enya.Sync(playerID)
    if not IsEnya(playerID) then return nil end
    local player, total, cities = Players[playerID], 0, 0
    for _, city in player:GetCities():Members() do
        local value = SyncCity(city)
        total = total + value
        if value > 0 then cities = cities + 1 end
    end
    local percent, nations, foreign = SyncBranch(player)
    Log('turn ' .. Game.GetCurrentGameTurn() .. ' player ' .. playerID .. ': overflow in ' .. cities .. ' cities, culture and tourism +' .. total
        .. ' each, branch nations ' .. nations .. '/' .. foreign .. ', branch tourism +' .. percent .. '%')
    return total, percent
end

-- ---------------------------------------------------------------- Events

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start.
local function SyncAll()
    for _, playerID in ipairs(T.MajorIDs(IsEnya)) do Enya.Sync(playerID) end
end

-- A full pass after a city changed hands. It reads no event argument (CityTransfered names no previous owner) and writes target state only, so repeating
-- it changes nothing. Only this script writes SANCT and COLD, so a plot that no Enya owns keeps neither.
local function SyncOwnership(source)
    local cleared = T.ClearLostPlots(HoldsCityDigits, IsEnya, ClearCityDigits)
    SyncAll()
    Log('city change via ' .. source .. ': turn ' .. Game.GetCurrentGameTurn() .. ', plots cleared ' .. cleared)
end

local function OnCityBuilt(playerID, cityID)
    local city = IsEnya(playerID) and Players[playerID]:GetCities():FindID(cityID) or nil
    if city ~= nil then SyncCity(city) end
end

Register(GameEvents, 'PlayerTurnStarted', function(playerID) Enya.Sync(playerID) end)
Register(GameEvents, 'CityBuilt', OnCityBuilt)
Register(GameEvents, 'CityConquered', function() SyncOwnership('CityConquered') end)
Register(Events, 'CityTransfered', function() SyncOwnership('CityTransfered') end)
Register(Events, 'LoadScreenClose', SyncAll)
Log('script loaded')

return Enya
