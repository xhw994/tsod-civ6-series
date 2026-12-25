-- Talronde Eggs (Gameplay): the Suspension Workshop, the national Dragon Egg stock (docs/impl-plan.md section 3.1).
-- Sources: opening grant, national floor, per-city floor, overflow Amenities turned into hatching progress.
-- Claim and auto-assignment add 1 population per egg, ignoring Housing. All state is in player, city and plot properties.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, _, Register = T.Kit('Eggs')
local GetNum, IsTalronde = T.GetNum, T.IsTalronde

local ARENA_BUILDING = 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA'
local ENYA_LEADER = 'LEADER_TSOD_TALRONDE_ENYA'

-- Parameters, docs/balance-analysis.md section 6. Turn counts are standard-speed values and are scaled by game speed.
-- GROWTH_STOP_PCT and FOOD_PER_POP are data modifiers in Core/TsoDTL_CivTrait.sql, not script values.
local N_START = 3                    -- capital population at the opening
local N_START_EGGS = 1               -- eggs in stock at the opening
local K_EGG = 15                     -- national floor: 1 egg per K_EGG turns
local K_CITY = 12                    -- city floor: 1 egg per K_CITY + era * K_ERA_STEP turns per city
local K_ERA_STEP = 8
local H_HATCH = 40                   -- hatching progress that makes 1 egg
local R_OVERFLOW_PCT = 100           -- R_OVERFLOW 1.0, in hundredths
local A_ARENA_PCT = 50               -- A_ARENA 0.5, in hundredths: extra conversion in cities an Extreme Arena covers
local R_ARENA = 6                    -- Extreme Arena coverage radius, in plots
local OVERFLOW_MIN_CITY_AGE = 20     -- a city overflows only after this many turns
local ECSTATIC_MIN_SCORE = 5         -- Amenities surplus that makes a city Ecstatic
local POP_PER_AMENITY = 2            -- Amenities needed = ceil(population / POP_PER_AMENITY)
-- Auto-assignment weights (score = sum, the highest city takes the egg): capital, each population below the largest city, each Amenity surplus point.
local AUTO_WEIGHT_CAPITAL = 6
local AUTO_WEIGHT_LOW_POP = 4
local AUTO_WEIGHT_AMENITY = 1
local AUTO_AMENITY_MIN, AUTO_AMENITY_MAX = -4, 8
local MAX_AUTO_CLAIMS = 200          -- guard against a runaway loop
-- Eggs an AI keeps unclaimed until its Ceremony starts. Equals AI_MIN_EGGS in Scripts/TsoDTL_Rite.lua (tests/rite_tests.lua checks it).
local AI_RESERVE_EGGS = 3

local KEY_EGGS = 'TSOD_TALRONDE_EGGS'
local KEY_HATCH = 'TSOD_TALRONDE_HATCH'                -- whole hatching progress; the hundredths are in KEY_HATCH_FRAC
local KEY_HATCH_FRAC = 'TSOD_TALRONDE_HATCH_FRAC'
local KEY_HATCH_NEED = 'TSOD_TALRONDE_HATCH_NEED'      -- H_HATCH mirrored for the UI
local KEY_FREE_EGG_TURN = 'TSOD_TALRONDE_FREE_EGG_TURN'
local KEY_AUTO_CLAIM = 'TSOD_TALRONDE_AUTO_CLAIM'
local KEY_RITE_STATE = 'TSOD_TALRONDE_RITE_STATE'      -- written by the Coming-of-Age Ceremony script; 1 pauses every source
local KEY_OPENING_DONE = 'TSOD_TALRONDE_OPENING_DONE'
local KEY_TURN_DONE = 'TSOD_TALRONDE_TURN_DONE'
local KEY_CITY_FOUNDED = 'TSOD_TALRONDE_FOUNDED_TURN'  -- city: turn the city came under Talronde
local KEY_CITY_FLOOR = 'TSOD_TALRONDE_FLOOR_TURN'      -- city: turn of its last floor egg (or of its founding)
local KEY_STAMP_OWNER = 'TSOD_TALRONDE_STAMP_OWNER'    -- city: the player the two turns above were written for
local KEY_ECSTATIC = 'TSOD_TALRONDE_ECSTATIC'          -- City Center plot: 1 when the city is Ecstatic
local KEY_ECSTATIC_BY = 'TSOD_TALRONDE_ECSTATIC_BY'    -- City Center plot: writer of the marker as player id + 1, 0 for none

local EVENT_CLAIM = 'TSOD_TALRONDE_CLAIM_EGG'
local EVENT_SET_AUTO = 'TSOD_TALRONDE_SET_AUTO_CLAIM'

local Eggs = {}
local m_Ecstatic = GameInfo.Happinesses ~= nil and GameInfo.Happinesses['HAPPINESS_ECSTATIC'] or nil

Eggs.Scale = T.Scale

local function IsPaused(player)
    return GetNum(player, KEY_RITE_STATE) == 1
end

-- Eggs that auto-assignment leaves in the stock: AI_RESERVE_EGGS for an AI that is not Enya while its Ceremony has not begun.
-- A human, Enya (the leader type that REQ_TSOD_TALRONDE_NOT_ENYA matches), a running Ceremony (state 1) and a finished one (state 2) keep nothing back.
local function ReservedEggs(player)
    local free = player:IsHuman() or T.HasLeader(player:GetID(), ENYA_LEADER) or GetNum(player, KEY_RITE_STATE) ~= 0
    return free and 0 or AI_RESERVE_EGGS
end

local function AddEggs(player, count)
    player:SetProperty(KEY_EGGS, GetNum(player, KEY_EGGS) + count)
end

local function StampCity(city)
    local turn = Game.GetCurrentGameTurn()
    city:SetProperty(KEY_CITY_FOUNDED, turn)
    city:SetProperty(KEY_CITY_FLOOR, turn)
    city:SetProperty(KEY_STAMP_OWNER, city:GetOwner())
end

-- Stamps every city without turns, or with turns written for another player: city properties may outlive a change of hands.
-- Returns the number of cities stamped.
local function StampCities(player)
    local count = 0
    for _, city in player:GetCities():Members() do
        if city:GetProperty(KEY_CITY_FOUNDED) == nil or city:GetProperty(KEY_CITY_FLOOR) == nil or city:GetProperty(KEY_STAMP_OWNER) ~= player:GetID() then
            StampCity(city)
            count = count + 1
        end
    end
    return count
end

-- ---------------------------------------------------------------- Ecstatic marker

local function AmenityScore(city)
    return city:GetGrowth():GetAmenities() - math.ceil(city:GetPopulation() / POP_PER_AMENITY)
end

local function IsEcstatic(city)
    local happiness = m_Ecstatic ~= nil and T.Try(nil, function() return city:GetGrowth():GetHappiness() end) or nil
    if happiness ~= nil then return happiness >= m_Ecstatic.Index end
    return AmenityScore(city) >= ECSTATIC_MIN_SCORE
end

local function WriteMarker(city)
    local plot = T.PlotOf(city)
    if plot == nil then return end
    plot:SetProperty(KEY_ECSTATIC, IsEcstatic(city) and 1 or 0)
    plot:SetProperty(KEY_ECSTATIC_BY, city:GetOwner() + 1)
end

local function RefreshMarkers(player)
    for _, city in player:GetCities():Members() do WriteMarker(city) end
end

-- ---------------------------------------------------------------- Claim

-- Adds 1 population and takes 1 egg in one step; nothing is taken when the population does not change.
local function ClaimInto(player, city)
    if GetNum(player, KEY_EGGS) < 1 then return 'NO_EGG' end
    local before = city:GetPopulation()
    pcall(function() city:ChangePopulation(1) end)
    if city:GetPopulation() <= before then return 'FAILED' end
    AddEggs(player, -1)
    WriteMarker(city)
    return 'OK'
end

-- The command behind the City Panel button. Returns a result code; the UI checks the stock before it sends.
function Eggs.Claim(playerID, cityID)
    if not IsTalronde(playerID) then return 'NOT_TALRONDE' end
    local player = Players[playerID]
    local city = cityID ~= nil and player:GetCities():FindID(cityID) or nil
    return city ~= nil and ClaimInto(player, city) or 'NO_CITY'
end

-- The city with the highest score; the lowest id wins a tie.
local function PickCity(player)
    local capital, largest = player:GetCities():GetCapitalCity(), 0
    for _, city in player:GetCities():Members() do largest = math.max(largest, city:GetPopulation()) end
    local best, bestScore = nil, nil
    for _, city in player:GetCities():Members() do
        local score = (largest - city:GetPopulation()) * AUTO_WEIGHT_LOW_POP
            + math.min(AUTO_AMENITY_MAX, math.max(AUTO_AMENITY_MIN, AmenityScore(city))) * AUTO_WEIGHT_AMENITY
        if capital ~= nil and city:GetID() == capital:GetID() then score = score + AUTO_WEIGHT_CAPITAL end
        if best == nil or score > bestScore or (score == bestScore and city:GetID() < best:GetID()) then best, bestScore = city, score end
    end
    return best
end

-- Claims the stock above the reserve, one egg at a time, into the best city each time. Returns the number of eggs claimed.
function Eggs.AutoClaim(playerID)
    local player, claimed = Players[playerID], 0
    while GetNum(player, KEY_EGGS) > ReservedEggs(player) and claimed < MAX_AUTO_CLAIMS do
        local city = PickCity(player)
        if city == nil or ClaimInto(player, city) ~= 'OK' then break end
        claimed = claimed + 1
    end
    return claimed
end

-- ---------------------------------------------------------------- Sources

-- Opening grant once the capital exists, and a founding stamp on every city that needs one. Safe to call any number of times.
local function EnsureSetup(player)
    local capital = GetNum(player, KEY_OPENING_DONE) ~= 1 and T.FindCapital(player) or nil
    if capital ~= nil then
        player:SetProperty(KEY_OPENING_DONE, 1)      -- first, so that nothing below can be granted twice
        local missing = N_START - capital:GetPopulation()
        if missing > 0 then pcall(function() capital:ChangePopulation(missing) end) end
        AddEggs(player, N_START_EGGS)
        player:SetProperty(KEY_FREE_EGG_TURN, Game.GetCurrentGameTurn())
        StampCity(capital)
        Log('opening: player ' .. player:GetID() .. ' capital ' .. capital:GetID() .. ' population ' .. capital:GetPopulation()
            .. ', stock ' .. GetNum(player, KEY_EGGS))
    end
    player:SetProperty(KEY_HATCH_NEED, H_HATCH)
    StampCities(player)
end

-- A floor timer is the turn it last gave an egg, in a key of the player or of a city. Gives 1 egg when the period is over and restarts the timer.
-- Returns the eggs given.
local function FloorEgg(player, holder, key, period)
    local turn, last = Game.GetCurrentGameTurn(), holder:GetProperty(key)
    if last ~= nil and turn - last < period then return 0 end
    if last ~= nil then AddEggs(player, 1) end
    holder:SetProperty(key, turn)
    return last ~= nil and 1 or 0
end

-- A pause shifts every timer forward by one turn, so the time left on each does not change while the Ceremony runs.
local function ShiftTimer(holder, key)
    local last = holder:GetProperty(key)
    if last ~= nil then holder:SetProperty(key, last + 1) end
end

-- The player's cities with an Extreme Arena.
local function ArenaCities(player)
    local list = {}
    for _, city in player:GetCities():Members() do
        if T.Try(false, function() return city:GetBuildings():HasBuilding(GameInfo.Buildings[ARENA_BUILDING].Index) end) then table.insert(list, city) end
    end
    return list
end

local function IsCovered(arenas, city)
    for _, arena in ipairs(arenas) do
        if Map.GetPlotDistance(arena:GetX(), arena:GetY(), city:GetX(), city:GetY()) <= R_ARENA then return true end
    end
    return false
end

-- Adds every city's overflow, its Amenity surplus beyond the Ecstatic threshold, to the hatching progress (kept in hundredths)
-- and turns full progress into eggs.
local function Overflow(player)
    local arenas, minAge, turn = ArenaCities(player), T.Scale(OVERFLOW_MIN_CITY_AGE), Game.GetCurrentGameTurn()
    local total = GetNum(player, KEY_HATCH) * 100 + GetNum(player, KEY_HATCH_FRAC)
    for _, city in player:GetCities():Members() do
        if turn - (city:GetProperty(KEY_CITY_FOUNDED) or turn) >= minAge then
            local points = math.max(0, AmenityScore(city) - ECSTATIC_MIN_SCORE) * R_OVERFLOW_PCT
            if points > 0 and IsCovered(arenas, city) then points = math.floor(points * (100 + A_ARENA_PCT) / 100) end
            total = total + points
        end
    end
    local hatched = math.floor(total / (H_HATCH * 100))
    total = total - hatched * H_HATCH * 100
    player:SetProperty(KEY_HATCH, math.floor(total / 100))
    player:SetProperty(KEY_HATCH_FRAC, total % 100)
    if hatched > 0 then AddEggs(player, hatched) end
    return hatched
end

-- One turn start of one Talronde player.
local function ProcessTurn(playerID)
    local player, turn = Players[playerID], Game.GetCurrentGameTurn()
    if not IsTalronde(playerID) or not T.OncePerTurn(player, KEY_TURN_DONE) then return end
    EnsureSetup(player)
    if GetNum(player, KEY_OPENING_DONE) ~= 1 then return end
    local floorEgg, cityEggs, hatched, claimed = 0, 0, 0, 0
    if IsPaused(player) then
        ShiftTimer(player, KEY_FREE_EGG_TURN)
        for _, city in player:GetCities():Members() do ShiftTimer(city, KEY_CITY_FLOOR) end
    else
        floorEgg = FloorEgg(player, player, KEY_FREE_EGG_TURN, T.Scale(K_EGG))
        local period = T.Scale(K_CITY + T.EraIndex('GAME') * K_ERA_STEP)
        for _, city in player:GetCities():Members() do cityEggs = cityEggs + FloorEgg(player, city, KEY_CITY_FLOOR, period) end
        hatched = Overflow(player)
    end
    if not player:IsHuman() or GetNum(player, KEY_AUTO_CLAIM) == 1 then claimed = Eggs.AutoClaim(playerID) end
    RefreshMarkers(player)
    Log('turn ' .. turn .. ' player ' .. playerID .. ': national +' .. floorEgg .. ', cities +' .. cityEggs .. ', hatched +' .. hatched
        .. ', auto-claimed ' .. claimed .. ', reserve ' .. ReservedEggs(player) .. ', stock ' .. GetNum(player, KEY_EGGS) .. ', hatch ' .. GetNum(player, KEY_HATCH)
        .. '.' .. GetNum(player, KEY_HATCH_FRAC) .. (IsPaused(player) and ', paused' or ''))
end

-- ---------------------------------------------------------------- Cities changing hands

-- A full pass that reads no event argument (CityTransfered names no previous owner) and grants nothing, so repeating it changes nothing.
-- Each marker a Talronde player wrote on a plot Talronde no longer owns is cleared; other writers' markers stay.
-- A city of another player forgets its stamp owner, so that a city lost and taken back is stamped anew.
local function SyncOwnership(source)
    local cleared = T.ClearLostPlots(function(plot) return T.IsTalrondeCiv(GetNum(plot, KEY_ECSTATIC_BY) - 1) end, IsTalronde, function(plot)
        plot:SetProperty(KEY_ECSTATIC, 0)
        plot:SetProperty(KEY_ECSTATIC_BY, 0)
    end)
    local stamped = 0
    for _, player in ipairs(PlayerManager.GetAlive()) do
        if IsTalronde(player:GetID()) then
            stamped = stamped + StampCities(player)
            RefreshMarkers(player)
        else
            for _, city in player:GetCities():Members() do T.SetIfChanged(city, KEY_STAMP_OWNER, nil) end
        end
    end
    Log('city change via ' .. source .. ': turn ' .. Game.GetCurrentGameTurn() .. ', cities stamped ' .. stamped .. ', markers cleared ' .. cleared)
end

-- ---------------------------------------------------------------- Events and commands

local function OnCityBuilt(playerID, cityID, x, y)
    local city = IsTalronde(playerID) and Players[playerID]:GetCities():FindID(cityID) or nil
    if city == nil then return end
    StampCity(city)
    EnsureSetup(Players[playerID])
    WriteMarker(city)
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start: every step is idempotent.
local function OnLoadScreenClose()
    for _, playerID in ipairs(T.MajorIDs(IsTalronde)) do
        EnsureSetup(Players[playerID])
        ProcessTurn(playerID)
        RefreshMarkers(Players[playerID])
    end
end

local function OnClaimEgg(playerID, params)
    local cityID = params ~= nil and params.CityID or nil
    Log('claim by player ' .. tostring(playerID) .. ' city ' .. tostring(cityID) .. ': ' .. Eggs.Claim(playerID, cityID))
end

local function OnSetAutoClaim(playerID, params)
    local value = params ~= nil and params.Value or nil
    if IsTalronde(playerID) and (value == 0 or value == 1) then
        Players[playerID]:SetProperty(KEY_AUTO_CLAIM, value)
        Log('auto-assignment of player ' .. playerID .. ' set to ' .. value)
    end
end

Register(GameEvents, 'PlayerTurnStarted', ProcessTurn)
Register(GameEvents, 'CityBuilt', OnCityBuilt)
Register(GameEvents, 'CityConquered', function() SyncOwnership('CityConquered') end)
Register(Events, 'CityTransfered', function() SyncOwnership('CityTransfered') end)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Register(GameEvents, EVENT_CLAIM, OnClaimEgg)
Register(GameEvents, EVENT_SET_AUTO, OnSetAutoClaim)
Log('script loaded')

return Eggs
