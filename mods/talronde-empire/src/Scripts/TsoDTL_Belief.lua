-- Sacred Festival (#78, Gameplay): the pressure pulse of the festival projects, the hidden project gate building and the Ecstatic markers of
-- non-Talronde cities. The belief modifiers are in Core/TsoDTL_Belief.sql; Scripts/TsoDTL_Eggs.lua writes the markers of Talronde cities.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, Guarded, Register = T.Kit('Belief')
local GetNum = T.GetNum

local BELIEF = 'BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL'
local PROJECTS = {
    'PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL',
    'PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER',
    'PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE',
}
local GATE = 'BUILDING_TSOD_TALRONDE_FESTIVAL_READY'
-- The districts a festival can be held in; their replacements count too.
local VENUES = { DISTRICT_ENTERTAINMENT_COMPLEX = true, DISTRICT_WATER_ENTERTAINMENT_COMPLEX = true, DISTRICT_HOLY_SITE = true }

-- Parameters, docs/balance-analysis.md section 6. The cooldown is a standard-speed turn count, scaled by game speed.
local FESTIVAL_PULSE = 200
local FESTIVAL_RANGE = 6
local FESTIVAL_COOLDOWN = 20
-- The Ecstatic rule, equal to Scripts/TsoDTL_Eggs.lua (tests/belief_tests.lua checks it).
local ECSTATIC_MIN_SCORE = 5
local POP_PER_AMENITY = 2
local PRESSURE_REASON = 8  -- first argument of the official Khmer scenario's AddReligiousPressure call (tests/probes/p5_pressure_pulse.lua)

local KEY_PULSE_TURN = 'TSOD_TALRONDE_FESTIVAL_PULSE_TURN'  -- city: turn of its last pulse
local KEY_ECSTATIC = 'TSOD_TALRONDE_ECSTATIC'               -- City Center plot: 1 when the city is Ecstatic
local KEY_ECSTATIC_BY = 'TSOD_TALRONDE_ECSTATIC_BY'         -- City Center plot: owner of the city + 1, 0 for none

local m_Ecstatic = GameInfo.Happinesses ~= nil and GameInfo.Happinesses['HAPPINESS_ECSTATIC'] or nil
local m_Projects, m_Venues = {}, {}

local function CityOf(playerID, cityID)
    local player = Players[playerID]
    return player ~= nil and player:GetCities():FindID(cityID) or nil
end

-- ---------------------------------------------------------------- Following

-- The religions that hold the belief. A religion's Beliefs list is read by the official UI; whether Gameplay gets it too is probe X13.
local function FestivalReligions()
    local belief, set = GameInfo.Beliefs[BELIEF], {}
    if belief == nil then return set end
    for _, religion in ipairs(T.Try({}, function() return Game.GetReligion():GetReligions() end)) do
        if religion.Beliefs == nil then Log('religion ' .. tostring(religion.Religion) .. ' has no Beliefs list') end
        for _, index in ipairs(religion.Beliefs or {}) do
            if index == belief.Index then set[religion.Religion] = true end
        end
    end
    return set
end

-- The city's majority religion when it holds the belief, else nil.
local function FestivalReligionOf(city, religions)
    local religion = city:GetReligion():GetMajorityReligion()
    return religions[religion] and religion or nil
end

-- ---------------------------------------------------------------- Gate building and markers

local function HasVenue(city)
    local districts = city:GetDistricts()
    for index in pairs(m_Venues) do
        if districts:HasDistrict(index, true) then return true end  -- true: finished districts only
    end
    return false
end

-- The first turn the city may hold a festival again, nil when it is not cooling down.
local function CoolingDown(city)
    local last = city:GetProperty(KEY_PULSE_TURN)
    local ready = last ~= nil and last + T.Scale(FESTIVAL_COOLDOWN) or nil
    return ready ~= nil and Game.GetCurrentGameTurn() < ready and ready or nil
end

-- A pillaged gate (a disaster can pillage City Center buildings) is made anew.
local function SetGate(city, want)
    local row = GameInfo.Buildings[GATE]
    if row == nil then return end
    local buildings = city:GetBuildings()
    local has = buildings:HasBuilding(row.Index)
    if has and (not want or T.Try(false, function() return buildings:IsPillaged(row.Index) end)) then
        buildings:RemoveBuilding(row.Index)
        has = false
    end
    if want and not has then city:GetBuildQueue():CreateBuilding(row.Index) end
end

local function IsEcstatic(city)
    local happiness = m_Ecstatic ~= nil and T.Try(nil, function() return city:GetGrowth():GetHappiness() end) or nil
    if happiness ~= nil then return happiness >= m_Ecstatic.Index end
    return city:GetGrowth():GetAmenities() - math.ceil(city:GetPopulation() / POP_PER_AMENITY) >= ECSTATIC_MIN_SCORE
end

-- Other players' cities only. BY is written in the same place as the marker: Eggs clears the markers that carry a Talronde player.
local function SyncMarker(city, follows)
    local owner, plot = city:GetOwner(), T.PlotOf(city)
    if plot == nil or T.IsTalrondeCiv(owner) then return end
    if not follows and GetNum(plot, KEY_ECSTATIC_BY) == 0 then return end
    plot:SetProperty(KEY_ECSTATIC, follows and IsEcstatic(city) and 1 or 0)
    plot:SetProperty(KEY_ECSTATIC_BY, follows and owner + 1 or 0)
end

local function SyncCity(city, religions)
    local follows = FestivalReligionOf(city, religions) ~= nil
    SetGate(city, follows and HasVenue(city) and not CoolingDown(city))
    SyncMarker(city, follows)
end

local function SyncPlayer(playerID, religions)
    local player = Players[playerID]
    if player == nil then return end
    for _, city in player:GetCities():Members() do SyncCity(city, religions) end
end

local function SyncAll()
    local religions = FestivalReligions()
    for _, player in ipairs(PlayerManager.GetAlive()) do SyncPlayer(player:GetID(), religions) end
end

local function SyncOne(playerID, cityID)
    local city = CityOf(playerID, cityID)
    if city ~= nil then SyncCity(city, FestivalReligions()) end
end

-- ---------------------------------------------------------------- Pulse

-- Every other city within range takes the pressure of the festival city's religion.
local function Pulse(host, religion)
    local owner, count = host:GetOwner(), 0
    for _, player in ipairs(PlayerManager.GetAlive()) do
        for _, city in player:GetCities():Members() do
            local distance = T.Distance(host, city)
            -- Religious pressure acts on other cities; `distance > 0` leaves the festival city out.
            if distance > 0 and distance <= FESTIVAL_RANGE then
                city:GetReligion():AddReligiousPressure(PRESSURE_REASON, religion, FESTIVAL_PULSE, owner)
                count = count + 1
            end
        end
    end
    return count
end

local function CompleteFestival(playerID, cityID)
    local city = CityOf(playerID, cityID)
    if city == nil then return end
    local who = 'festival in city ' .. cityID .. ' of player ' .. playerID
    local religions = FestivalReligions()
    local religion = FestivalReligionOf(city, religions)
    if religion == nil then
        Log(who .. ': the majority religion lacks the belief, no pulse')
        return
    end
    local ready = CoolingDown(city)
    if ready ~= nil then
        Log(who .. ': cooling down until turn ' .. ready .. ', no pulse')
        return
    end
    city:SetProperty(KEY_PULSE_TURN, Game.GetCurrentGameTurn())
    local count = Pulse(city, religion)
    Log(who .. ': pulse of ' .. FESTIVAL_PULSE .. ' for religion ' .. religion .. ' to ' .. count .. ' cities')
    SyncCity(city, religions)  -- the cooldown has started: no gate until it ends
end

-- ---------------------------------------------------------------- Events

local function OnPlayerTurnStarted(playerID)
    Guarded('turn', SyncPlayer, playerID, FestivalReligions())
end

local function OnCityChanged(playerID, cityID)
    Guarded('city', SyncOne, playerID, cityID)
end

local function OnCityConquered(newPlayerID, oldPlayerID, newCityID)
    Guarded('conquest', SyncOne, newPlayerID, newCityID)
end

-- A finished venue opens the festival at once; the event names no city.
local function OnDistrictConstructed(playerID)
    Guarded('district', SyncPlayer, playerID, FestivalReligions())
end

-- A religion or a belief appeared, or a game was loaded: every city is checked again.
local function OnSyncAll()
    Guarded('sync', SyncAll)
end

local function OnProjectCompleted(playerID, cityID, projectIndex, buildingIndex, x, y, cancelled)
    if not cancelled and m_Projects[projectIndex] then Guarded('project completion', CompleteFestival, playerID, cityID) end
end

for _, name in ipairs(PROJECTS) do
    local row = GameInfo.Projects[name]
    if row ~= nil then m_Projects[row.Index] = true end
end
for row in GameInfo.Districts() do
    if VENUES[row.DistrictType] then m_Venues[row.Index] = true end
end
for row in GameInfo.DistrictReplaces() do
    local district = VENUES[row.ReplacesDistrictType] and GameInfo.Districts[row.CivUniqueDistrictType] or nil
    if district ~= nil then m_Venues[district.Index] = true end
end

Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Register(GameEvents, 'CityBuilt', OnCityChanged)
Register(GameEvents, 'CityConquered', OnCityConquered)
Register(GameEvents, 'OnDistrictConstructed', OnDistrictConstructed)
Register(Events, 'CityTransfered', OnCityChanged)
Register(Events, 'CityReligionChanged', OnCityChanged)
Register(Events, 'CityReligionFollowersChanged', OnCityChanged)
Register(Events, 'ReligionFounded', OnSyncAll)
Register(Events, 'BeliefAdded', OnSyncAll)
Register(Events, 'CityProjectCompleted', OnProjectCompleted)
Register(Events, 'LoadScreenClose', OnSyncAll)
Log('script loaded')
