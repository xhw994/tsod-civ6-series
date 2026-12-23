-- Talronde Eggs (Gameplay): the Suspension Workshop, the national Dragon Egg stock (docs/impl-plan.md section 3.1).
-- Sources: opening grant, national floor, per-city floor, overflow Amenities turned into hatching progress.
-- Claim and auto-assignment add 1 population per egg, ignoring Housing. All state is in player, city and plot properties.

local CIV_TRAIT = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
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
local m_TalrondeCivs = {}
local m_EcstaticIndex = nil

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Eggs: ' .. (tostring(text):gsub('%%', '%%%%')))
end

local function GetNum(object, key)
    local value = object:GetProperty(key)
    if value == nil then
        return 0
    end
    return value
end

-- The civilization alone, so that it stays true for an eliminated player.
local function IsTalrondeCiv(playerID)
    local config = PlayerConfigurations[playerID]
    return config ~= nil and m_TalrondeCivs[config:GetCivilizationTypeName()] == true
end

local function IsTalronde(playerID)
    local player = Players[playerID]
    return player ~= nil and player:IsAlive() and player:IsMajor() and IsTalrondeCiv(playerID)
end

-- Turn counts follow the game speed: CostMultiplier percent, rounded half down (K_EGG 15 gives 10 / 15 / 22 / 45).
local function SpeedPercent()
    local ok, percent = pcall(function()
        local row = GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()]
        return row ~= nil and row.CostMultiplier or nil
    end)
    if ok and percent ~= nil and percent > 0 then
        return percent
    end
    return 100
end

function Eggs.Scale(turns)
    return math.max(1, math.floor((turns * SpeedPercent() + 49) / 100))
end

-- Era ordinal for the city floor: the game era, 0 at the start (the player era already reads 1 at turn 1).
local function EraOrdinal()
    local ok, era = pcall(function() return Game.GetEras():GetCurrentEra() end)
    if ok and type(era) == 'number' and era >= 0 then
        return era
    end
    return 0
end

local function IsPaused(player)
    return GetNum(player, KEY_RITE_STATE) == 1
end

-- Same test as Rite.lua: the leader type that REQ_TSOD_TALRONDE_NOT_ENYA matches.
local function IsEnya(playerID)
    local config = PlayerConfigurations[playerID]
    return config ~= nil and config:GetLeaderTypeName() == ENYA_LEADER
end

-- Eggs that auto-assignment leaves in the stock: AI_RESERVE_EGGS for an AI that is not Enya while its Ceremony has not begun.
-- A human, Enya, a running Ceremony (state 1) and a finished one (state 2) keep nothing back.
local function ReservedEggs(player)
    if player:IsHuman() or IsEnya(player:GetID()) or GetNum(player, KEY_RITE_STATE) ~= 0 then
        return 0
    end
    return AI_RESERVE_EGGS
end

local function AddEggs(player, count)
    player:SetProperty(KEY_EGGS, GetNum(player, KEY_EGGS) + count)
end

local function FindCapital(player)
    local cities = player:GetCities()
    local capital = cities:GetCapitalCity()
    if capital == nil and cities:GetCount() >= 1 then
        for _, city in cities:Members() do
            return city
        end
    end
    return capital
end

local function StampCity(city, turn)
    city:SetProperty(KEY_CITY_FOUNDED, turn)
    city:SetProperty(KEY_CITY_FLOOR, turn)
    city:SetProperty(KEY_STAMP_OWNER, city:GetOwner())
end

-- Stamps every city without turns, or with turns written for another player: city properties may outlive a change of hands.
-- Returns the number of cities stamped.
local function StampCities(player, turn)
    local count = 0
    for _, city in player:GetCities():Members() do
        if city:GetProperty(KEY_CITY_FOUNDED) == nil or city:GetProperty(KEY_CITY_FLOOR) == nil
            or city:GetProperty(KEY_STAMP_OWNER) ~= player:GetID() then
            StampCity(city, turn)
            count = count + 1
        end
    end
    return count
end

-- ---------------------------------------------------------------- Ecstatic marker

local function AmenityScore(city)
    local growth = city:GetGrowth()
    local need = math.ceil(city:GetPopulation() / POP_PER_AMENITY)
    return growth:GetAmenities() - need
end

local function IsEcstatic(city)
    local ok, happiness = pcall(function() return city:GetGrowth():GetHappiness() end)
    if ok and happiness ~= nil and m_EcstaticIndex ~= nil then
        return happiness >= m_EcstaticIndex
    end
    return AmenityScore(city) >= ECSTATIC_MIN_SCORE
end

local function WriteMarker(city)
    local plot = Map.GetPlot(city:GetX(), city:GetY())
    if plot ~= nil then
        plot:SetProperty(KEY_ECSTATIC, IsEcstatic(city) and 1 or 0)
        plot:SetProperty(KEY_ECSTATIC_BY, city:GetOwner() + 1)
    end
end

function Eggs.RefreshMarkers(playerID)
    for _, city in Players[playerID]:GetCities():Members() do
        WriteMarker(city)
    end
end

-- ---------------------------------------------------------------- Claim

-- Adds 1 population and takes 1 egg in one step; nothing is taken when the population does not change.
local function ClaimInto(player, city)
    if GetNum(player, KEY_EGGS) < 1 then
        return 'NO_EGG'
    end
    local before = city:GetPopulation()
    pcall(function() city:ChangePopulation(1) end)
    if city:GetPopulation() <= before then
        return 'FAILED'
    end
    player:SetProperty(KEY_EGGS, GetNum(player, KEY_EGGS) - 1)
    WriteMarker(city)
    return 'OK'
end

-- The command behind the City Panel button. Returns a result code; the UI checks the stock before it sends.
function Eggs.Claim(playerID, cityID)
    if not IsTalronde(playerID) then
        return 'NOT_TALRONDE'
    end
    local player = Players[playerID]
    local city = cityID ~= nil and player:GetCities():FindID(cityID) or nil
    if city == nil then
        return 'NO_CITY'
    end
    return ClaimInto(player, city)
end

-- ---------------------------------------------------------------- Auto-assignment

local function AutoScore(city, capital, largest)
    local score = (largest - city:GetPopulation()) * AUTO_WEIGHT_LOW_POP
    if capital ~= nil and city:GetID() == capital:GetID() then
        score = score + AUTO_WEIGHT_CAPITAL
    end
    local amenity = math.min(AUTO_AMENITY_MAX, math.max(AUTO_AMENITY_MIN, AmenityScore(city)))
    return score + amenity * AUTO_WEIGHT_AMENITY
end

local function PickCity(player)
    local capital = player:GetCities():GetCapitalCity()
    local largest = 0
    for _, city in player:GetCities():Members() do
        largest = math.max(largest, city:GetPopulation())
    end
    local best, bestScore = nil, nil
    for _, city in player:GetCities():Members() do
        local score = AutoScore(city, capital, largest)
        if bestScore == nil or score > bestScore or (score == bestScore and city:GetID() < best:GetID()) then
            best, bestScore = city, score
        end
    end
    return best
end

-- Claims the stock above the reserve, one egg at a time, into the best city each time. Returns the number of eggs claimed.
function Eggs.AutoClaim(playerID)
    local player = Players[playerID]
    local reserve = ReservedEggs(player)
    local claimed = 0
    while GetNum(player, KEY_EGGS) > reserve and claimed < MAX_AUTO_CLAIMS do
        local city = PickCity(player)
        if city == nil or ClaimInto(player, city) ~= 'OK' then
            break
        end
        claimed = claimed + 1
    end
    return claimed
end

-- ---------------------------------------------------------------- Sources

local function RunOpening(player, capital)
    local turn = Game.GetCurrentGameTurn()
    player:SetProperty(KEY_OPENING_DONE, 1)      -- first, so that nothing below can be granted twice
    local missing = N_START - capital:GetPopulation()
    if missing > 0 then
        pcall(function() capital:ChangePopulation(missing) end)
    end
    AddEggs(player, N_START_EGGS)
    player:SetProperty(KEY_FREE_EGG_TURN, turn)
    StampCity(capital, turn)
    Log('opening: player ' .. player:GetID() .. ' capital ' .. capital:GetID() .. ' population ' .. capital:GetPopulation()
        .. ', stock ' .. GetNum(player, KEY_EGGS))
end

-- Opening grant once the capital exists, and a founding stamp on every city that needs one. Safe to call any number of times.
function Eggs.EnsureSetup(playerID)
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    if GetNum(player, KEY_OPENING_DONE) ~= 1 then
        local capital = FindCapital(player)
        if capital ~= nil then
            RunOpening(player, capital)
        end
    end
    player:SetProperty(KEY_HATCH_NEED, H_HATCH)
    StampCities(player, turn)
end

-- A pause shifts every timer forward by one turn, so the time left on each does not change while the Ceremony runs.
local function ShiftTimers(player)
    local last = player:GetProperty(KEY_FREE_EGG_TURN)
    if last ~= nil then
        player:SetProperty(KEY_FREE_EGG_TURN, last + 1)
    end
    for _, city in player:GetCities():Members() do
        local floor = city:GetProperty(KEY_CITY_FLOOR)
        if floor ~= nil then
            city:SetProperty(KEY_CITY_FLOOR, floor + 1)
        end
    end
end

local function NationalFloor(player, turn)
    local last = player:GetProperty(KEY_FREE_EGG_TURN)
    if last == nil then
        player:SetProperty(KEY_FREE_EGG_TURN, turn)
    elseif turn - last >= Eggs.Scale(K_EGG) then
        AddEggs(player, 1)
        player:SetProperty(KEY_FREE_EGG_TURN, turn)
        return 1
    end
    return 0
end

local function CityFloors(player, turn)
    local period = Eggs.Scale(K_CITY + EraOrdinal() * K_ERA_STEP)
    local count = 0
    for _, city in player:GetCities():Members() do
        local last = city:GetProperty(KEY_CITY_FLOOR)
        if last == nil then
            StampCity(city, turn)
        elseif turn - last >= period then
            AddEggs(player, 1)
            city:SetProperty(KEY_CITY_FLOOR, turn)
            count = count + 1
        end
    end
    return count
end

-- Cities of the player that an Extreme Arena covers: the arena's own city and every city within R_ARENA plots of one.
local function ArenaSites(player)
    local row = GameInfo.Buildings ~= nil and GameInfo.Buildings[ARENA_BUILDING] or nil
    local sites = {}
    if row == nil then
        return sites
    end
    for _, city in player:GetCities():Members() do
        local ok, has = pcall(function() return city:GetBuildings():HasBuilding(row.Index) end)
        if ok and has then
            table.insert(sites, { x = city:GetX(), y = city:GetY() })
        end
    end
    return sites
end

function Eggs.IsCovered(sites, city)
    for _, site in ipairs(sites) do
        if Map.GetPlotDistance(site.x, site.y, city:GetX(), city:GetY()) <= R_ARENA then
            return true
        end
    end
    return false
end

-- Overflow points of a city: Amenity surplus beyond the Ecstatic threshold.
function Eggs.OverflowPoints(city)
    return math.max(0, AmenityScore(city) - ECSTATIC_MIN_SCORE)
end

-- Adds every city's overflow to the hatching progress (kept in hundredths) and turns full progress into eggs.
local function Overflow(player, turn)
    local sites = ArenaSites(player)
    local minAge = Eggs.Scale(OVERFLOW_MIN_CITY_AGE)
    local gain = 0
    for _, city in player:GetCities():Members() do
        local founded = city:GetProperty(KEY_CITY_FOUNDED) or turn
        if turn - founded >= minAge then
            local points = Eggs.OverflowPoints(city) * R_OVERFLOW_PCT
            if points > 0 and Eggs.IsCovered(sites, city) then
                points = math.floor(points * (100 + A_ARENA_PCT) / 100)
            end
            gain = gain + points
        end
    end
    local total = GetNum(player, KEY_HATCH) * 100 + GetNum(player, KEY_HATCH_FRAC) + gain
    local need = H_HATCH * 100
    local hatched = 0
    if total >= need then
        hatched = math.floor(total / need)
        total = total - hatched * need
    end
    player:SetProperty(KEY_HATCH, math.floor(total / 100))
    player:SetProperty(KEY_HATCH_FRAC, total % 100)
    if hatched > 0 then
        AddEggs(player, hatched)
    end
    return hatched
end

-- One turn start of one Talronde player; the TURN_DONE stamp makes a second call in the same turn do nothing.
function Eggs.ProcessTurn(playerID)
    if not IsTalronde(playerID) then
        return
    end
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    if player:GetProperty(KEY_TURN_DONE) == turn then
        return
    end
    player:SetProperty(KEY_TURN_DONE, turn)
    Eggs.EnsureSetup(playerID)
    if GetNum(player, KEY_OPENING_DONE) ~= 1 then
        return
    end
    local floorEgg, cityEggs, hatched = 0, 0, 0
    if IsPaused(player) then
        ShiftTimers(player)
    else
        floorEgg = NationalFloor(player, turn)
        cityEggs = CityFloors(player, turn)
        hatched = Overflow(player, turn)
    end
    local claimed = 0
    if not player:IsHuman() or GetNum(player, KEY_AUTO_CLAIM) == 1 then
        claimed = Eggs.AutoClaim(playerID)
    end
    Eggs.RefreshMarkers(playerID)
    Log('turn ' .. turn .. ' player ' .. playerID .. ': national +' .. floorEgg .. ', cities +' .. cityEggs .. ', hatched +' .. hatched
        .. ', auto-claimed ' .. claimed .. ', reserve ' .. ReservedEggs(player) .. ', stock ' .. GetNum(player, KEY_EGGS) .. ', hatch ' .. GetNum(player, KEY_HATCH)
        .. '.' .. GetNum(player, KEY_HATCH_FRAC) .. (IsPaused(player) and ', paused' or ''))
end

-- ---------------------------------------------------------------- Cities changing hands

-- Clears each marker a Talronde player wrote on a plot Talronde no longer owns, razed plots included. Other writers' markers stay.
local function ClearLostMarkers()
    local width, height = Map.GetGridSize()
    local count = 0
    for index = 0, width * height - 1 do
        local plot = Map.GetPlotByIndex(index)
        local writer = plot:GetProperty(KEY_ECSTATIC_BY)
        if writer ~= nil and writer > 0 and IsTalrondeCiv(writer - 1) then
            local owner = plot:GetOwner()
            if owner < 0 or not IsTalronde(owner) then
                plot:SetProperty(KEY_ECSTATIC, 0)
                plot:SetProperty(KEY_ECSTATIC_BY, 0)
                count = count + 1
            end
        end
    end
    return count
end

-- A full pass that reads no event argument (CityTransfered names no previous owner) and grants nothing, so repeating it changes nothing.
-- A city of another player forgets its stamp owner, so that a city lost and taken back is stamped anew.
function Eggs.SyncOwnership(source)
    local turn = Game.GetCurrentGameTurn()
    local cleared, stamped = ClearLostMarkers(), 0
    for _, player in ipairs(PlayerManager.GetAlive()) do
        if IsTalronde(player:GetID()) then
            stamped = stamped + StampCities(player, turn)
            Eggs.RefreshMarkers(player:GetID())
        else
            for _, city in player:GetCities():Members() do
                if city:GetProperty(KEY_STAMP_OWNER) ~= nil then
                    city:SetProperty(KEY_STAMP_OWNER, nil)
                end
            end
        end
    end
    Log('city change via ' .. source .. ': turn ' .. turn .. ', cities stamped ' .. stamped .. ', markers cleared ' .. cleared)
end

-- ---------------------------------------------------------------- Events and commands

local function OnPlayerTurnStarted(playerID)
    Eggs.ProcessTurn(playerID)
end

local function OnCityBuilt(playerID, cityID, x, y)
    if not IsTalronde(playerID) then
        return
    end
    local city = Players[playerID]:GetCities():FindID(cityID)
    if city == nil then
        return
    end
    StampCity(city, Game.GetCurrentGameTurn())
    Eggs.EnsureSetup(playerID)
    WriteMarker(city)
end

local function OnCityConquered()
    Eggs.SyncOwnership('CityConquered')
end

local function OnCityTransfered()
    Eggs.SyncOwnership('CityTransfered')
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start: every step is idempotent.
local function OnLoadScreenClose()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        local playerID = player:GetID()
        if IsTalronde(playerID) then
            Eggs.EnsureSetup(playerID)
            Eggs.ProcessTurn(playerID)
            Eggs.RefreshMarkers(playerID)
        end
    end
end

local function OnClaimEgg(playerID, params)
    local result = Eggs.Claim(playerID, params ~= nil and params.CityID or nil)
    Log('claim by player ' .. tostring(playerID) .. ' city ' .. tostring(params ~= nil and params.CityID or nil) .. ': ' .. result)
end

local function OnSetAutoClaim(playerID, params)
    local value = params ~= nil and params.Value or nil
    if IsTalronde(playerID) and (value == 0 or value == 1) then
        Players[playerID]:SetProperty(KEY_AUTO_CLAIM, value)
        Log('auto-assignment of player ' .. playerID .. ' set to ' .. value)
    end
end

local function CollectData()
    for row in GameInfo.CivilizationTraits() do
        if row.TraitType == CIV_TRAIT then
            m_TalrondeCivs[row.CivilizationType] = true
        end
    end
    local happiness = GameInfo.Happinesses ~= nil and GameInfo.Happinesses['HAPPINESS_ECSTATIC'] or nil
    if happiness ~= nil then
        m_EcstaticIndex = happiness.Index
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
Register(GameEvents, EVENT_CLAIM, OnClaimEgg)
Register(GameEvents, EVENT_SET_AUTO, OnSetAutoClaim)
Log('script loaded')

return Eggs
