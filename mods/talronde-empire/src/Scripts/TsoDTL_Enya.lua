-- Talronde Enya (Gameplay): the ledgers behind the leader ability "Eternal Cradle" (docs/impl-plan.md WP7, docs/master-plan.md section 8.3).
-- Only plot and player properties are written. The modifiers in Core/TsoDTL_Enya.sql read them, and tourism is never read here:
-- the numbers exist only in the UI state (PlayerStats:GetTourism). A modifier cannot be detached, so every variable amount is a ledger of
-- fixed modifiers, one per binary digit, switched on and off by these properties. Every pass writes the whole target state (idempotent).
--   City Center plot  TSOD_TALRONDE_ENYA_SANCT_<0..6>   digits of (overflow points x ENYA_TOURISM_PER_OVERFLOW): the city's culture and tourism
--   City Center plot  TSOD_TALRONDE_ENYA_COLD           1 when the city stands on snow or tundra: the city's appeal bonus
--   Capital City Center plot  TSOD_TALRONDE_ENYA_BRANCH_<0..4>  digits of the branch tourism percent
--   Player  TSOD_TALRONDE_ENYA_BRANCH_PCT (percent applied, for the log and the UI), TSOD_TALRONDE_ENYA_ANCHOR (index + 1 of the plot that holds the branch digits, 0 for none)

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
local COLD_TERRAINS = { 'TERRAIN_SNOW', 'TERRAIN_SNOW_HILLS', 'TERRAIN_TUNDRA', 'TERRAIN_TUNDRA_HILLS' }

local KEY_SANCT = 'TSOD_TALRONDE_ENYA_SANCT_'
local KEY_BRANCH = 'TSOD_TALRONDE_ENYA_BRANCH_'
local KEY_COLD = 'TSOD_TALRONDE_ENYA_COLD'
local KEY_BRANCH_PCT = 'TSOD_TALRONDE_ENYA_BRANCH_PCT'
local KEY_ANCHOR = 'TSOD_TALRONDE_ENYA_ANCHOR'
local KEY_BRANCH_NATIONS = 'TSOD_TALRONDE_BRANCH_NATIONS'   -- written by Scripts/TsoDTL_Mithril.lua: foreign players that host a branch of this player

local Enya = {}
local m_ColdTerrains = {}          -- [terrain index] = true

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Enya: ' .. (tostring(text):gsub('%%', '%%%%')))
end

local function GetNum(object, key)
    local value = object:GetProperty(key)
    if value == nil then
        return 0
    end
    return value
end

local function IsEnya(playerID)
    local player = Players[playerID]
    local config = PlayerConfigurations[playerID]
    return player ~= nil and config ~= nil and player:IsAlive() and player:IsMajor()
        and config:GetLeaderTypeName() == ENYA_LEADER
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
    if foreignMajors <= 0 or branchNations <= 0 then
        return 0
    end
    local covered = math.min(branchNations, foreignMajors)
    return math.floor(ENYA_BRANCH_TOURISM_PCT * covered / foreignMajors + 0.5)
end

-- Binary digits of a value, lowest first, as 0 or 1 in a table of `count` entries; a value above the largest one the digits hold is clamped.
function Enya.Digits(value, count)
    local limit = 2 ^ count - 1
    local clamped = false
    if value > limit then
        value, clamped = limit, true
    end
    local digits = {}
    for index = 1, count do
        digits[index] = value % 2
        value = math.floor(value / 2)
    end
    return digits, clamped
end

-- ---------------------------------------------------------------- Writing the ledgers

local function WriteDigits(plot, prefix, count, value)
    local digits, clamped = Enya.Digits(value, count)
    for index = 1, count do
        plot:SetProperty(prefix .. (index - 1), digits[index])
    end
    return clamped
end

local function PlotOf(city)
    return Map.GetPlot(city:GetX(), city:GetY())
end

local function IsColdCity(plot)
    local ok, terrain = pcall(function() return plot:GetTerrainType() end)
    return ok and terrain ~= nil and m_ColdTerrains[terrain] == true
end

-- One city: the overflow digits and the cold-terrain flag. Returns the value written.
function Enya.SyncCity(city)
    local plot = PlotOf(city)
    if plot == nil then
        return 0
    end
    local points = Enya.OverflowPoints(city:GetGrowth():GetAmenities(), city:GetPopulation())
    local value = Enya.SanctuaryValue(points)
    if WriteDigits(plot, KEY_SANCT, SANCT_DIGITS, value) then
        Log('city ' .. city:GetID() .. ' overflow value ' .. value .. ' exceeds the ledger, clamped')
    end
    plot:SetProperty(KEY_COLD, IsColdCity(plot) and 1 or 0)
    return value
end

-- A city that left Enya's hands keeps no digits.
local function ClearPlot(plot)
    WriteDigits(plot, KEY_SANCT, SANCT_DIGITS, 0)
    plot:SetProperty(KEY_COLD, 0)
end

local function HoldsCityDigits(plot)
    for index = 0, SANCT_DIGITS - 1 do
        if GetNum(plot, KEY_SANCT .. index) ~= 0 then
            return true
        end
    end
    return GetNum(plot, KEY_COLD) ~= 0
end

-- Only this script writes SANCT and COLD, so a plot that no Enya owns keeps neither, razed plots included.
local function ClearLostPlots()
    local width, height = Map.GetGridSize()
    local count = 0
    for index = 0, width * height - 1 do
        local plot = Map.GetPlotByIndex(index)
        if HoldsCityDigits(plot) then
            local owner = plot:GetOwner()
            if owner < 0 or not IsEnya(owner) then
                ClearPlot(plot)
                count = count + 1
            end
        end
    end
    return count
end

local function ForeignMajors(playerID)
    local count = 0
    for _, other in ipairs(PlayerManager.GetAliveMajors()) do
        if other:GetID() ~= playerID then
            count = count + 1
        end
    end
    return count
end

local function FindAnchor(player)
    local cities = player:GetCities()
    local capital = cities:GetCapitalCity()
    if capital ~= nil then
        return capital
    end
    for _, city in cities:Members() do
        return city
    end
    return nil
end

-- The branch percent goes on one City Center plot. When the anchor changes, the old plot is zeroed first: a second City Center holding the digits would count twice.
local function SyncBranch(player)
    local playerID = player:GetID()
    local anchor = FindAnchor(player)
    local anchorPlot = anchor ~= nil and PlotOf(anchor) or nil
    local previous = GetNum(player, KEY_ANCHOR) - 1      -- stored as plot index + 1, so that 0 means none
    if previous >= 0 and (anchorPlot == nil or previous ~= anchorPlot:GetIndex()) then
        local old = Map.GetPlotByIndex(previous)
        if old ~= nil then
            WriteDigits(old, KEY_BRANCH, BRANCH_DIGITS, 0)
        end
        player:SetProperty(KEY_ANCHOR, 0)
    end
    local nations, foreign = GetNum(player, KEY_BRANCH_NATIONS), ForeignMajors(playerID)
    local percent = anchorPlot ~= nil and Enya.BranchPercent(nations, foreign) or 0
    if anchorPlot ~= nil then
        WriteDigits(anchorPlot, KEY_BRANCH, BRANCH_DIGITS, percent)
        player:SetProperty(KEY_ANCHOR, anchorPlot:GetIndex() + 1)
    end
    player:SetProperty(KEY_BRANCH_PCT, percent)
    return percent, nations, foreign
end

-- Whole state of one Enya player. Safe to call any number of times.
function Enya.Sync(playerID)
    if not IsEnya(playerID) then
        return nil
    end
    local player = Players[playerID]
    local total, cities = 0, 0
    for _, city in player:GetCities():Members() do
        local value = Enya.SyncCity(city)
        total = total + value
        if value > 0 then
            cities = cities + 1
        end
    end
    local percent, nations, foreign = SyncBranch(player)
    Log('turn ' .. Game.GetCurrentGameTurn() .. ' player ' .. playerID .. ': overflow in ' .. cities .. ' cities, culture and tourism +' .. total
        .. ' each, branch nations ' .. nations .. '/' .. foreign .. ', branch tourism +' .. percent .. '%')
    return total, percent
end

-- A full pass after a city changed hands. It reads no event argument (CityTransfered names no previous owner) and writes
-- target state only, so repeating it changes nothing.
function Enya.SyncOwnership(source)
    local cleared = ClearLostPlots()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        Enya.Sync(player:GetID())
    end
    Log('city change via ' .. source .. ': turn ' .. Game.GetCurrentGameTurn() .. ', plots cleared ' .. cleared)
end

-- ---------------------------------------------------------------- Events

local function OnPlayerTurnStarted(playerID)
    Enya.Sync(playerID)
end

local function OnCityBuilt(playerID, cityID)
    if not IsEnya(playerID) then
        return
    end
    local city = Players[playerID]:GetCities():FindID(cityID)
    if city ~= nil then
        Enya.SyncCity(city)
    end
end

local function OnCityConquered()
    Enya.SyncOwnership('CityConquered')
end

local function OnCityTransfered()
    Enya.SyncOwnership('CityTransfered')
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start.
local function OnLoadScreenClose()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        Enya.Sync(player:GetID())
    end
end

local function CollectData()
    for _, name in ipairs(COLD_TERRAINS) do
        local row = GameInfo.Terrains ~= nil and GameInfo.Terrains[name] or nil
        if row ~= nil then
            m_ColdTerrains[row.Index] = true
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
Register(GameEvents, 'CityBuilt', OnCityBuilt)
Register(GameEvents, 'CityConquered', OnCityConquered)
Register(Events, 'CityTransfered', OnCityTransfered)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Log('script loaded')

return Enya
