-- Helpers shared by every Talronde script, Gameplay and UI. A script starts with include('TsoDTL_Lib') and reads the global TsoDTL.
-- The file is in ImportFiles, not in AddGameplayScripts: each script context that includes it runs its own copy, so nothing here is shared state.

TsoDTL = {}
local T = TsoDTL
local CIV_TRAIT = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local ERA_STEPS = { 'CLASSICAL', 'MEDIEVAL', 'RENAISSANCE', 'INDUSTRIAL', 'MODERN', 'INFORMATION' }
local m_Civs = nil

-- Log, Guarded, Register and Attempt of one script, with its name in every line.
function T.Kit(name)
    -- The engine reads the printed line as a format string, so every '%' is doubled.
    local function Log(text)
        print('[TsoDTL] ' .. name .. ': ' .. (tostring(text):gsub('%%', '%%%%')))
    end
    -- Calls fn; an error is logged behind the message instead of raised. Returns true and the value of fn, or false and the error.
    local function Attempt(message, fn, ...)
        local ok, value = pcall(fn, ...)
        if not ok then Log(message .. ': ' .. tostring(value)) end
        return ok, value
    end
    local function Guarded(what, ...)
        return Attempt(what .. ' failed', ...)
    end
    -- One unavailable event must not stop the others from registering.
    local function Register(owner, event, handler)
        return Attempt('event ' .. event .. ' not available', function() owner[event].Add(handler) end)
    end
    return Log, Guarded, Register, Attempt
end

-- The value fn returns, or default when it raises an error or returns nil.
function T.Try(default, fn, ...)
    local ok, value = pcall(fn, ...)
    if ok and value ~= nil then return value end
    return default
end

-- Whether a value holds the power of two, for the ledgers with one fixed modifier per binary digit.
function T.HasBit(value, bit)
    return math.floor(value / bit) % 2 == 1
end

-- The members of an engine collection, such as player:GetCities(), as a list.
function T.List(collection)
    local list = {}
    for _, member in collection:Members() do table.insert(list, member) end
    return list
end

-- The item with the lowest rank, the first one among equals, nil when there is none.
-- rank(item) returns a list of numbers, compared from the first on, or nil to pass the item over.
function T.Lowest(items, rank)
    local best, bestRank = nil, nil
    for _, item in ipairs(items) do
        local itemRank, place = rank(item), 1
        while itemRank ~= nil and bestRank ~= nil and place < #itemRank and itemRank[place] == bestRank[place] do place = place + 1 end
        if itemRank ~= nil and (bestRank == nil or itemRank[place] < bestRank[place]) then best, bestRank = item, itemRank end
    end
    return best
end

-- ---------------------------------------------------------------- Properties

-- 0 for a missing object, an unset property or a value that is no number.
function T.GetNum(object, key)
    local value = object ~= nil and object:GetProperty(key) or nil
    return value ~= nil and tonumber(value) or 0
end

-- The stored text, '' when unset. The engine reads '' back as the number 0 and a text of digits as a number, so a text property is never used raw.
function T.GetText(object, key)
    local value = object ~= nil and object:GetProperty(key) or 0
    return value ~= 0 and tostring(value) or ''
end

function T.SetIfChanged(object, key, value)
    if object:GetProperty(key) ~= value then object:SetProperty(key, value) end
end

-- True for the first call in a turn, which stamps the key with the turn; false for the later ones.
function T.OncePerTurn(object, key)
    local turn = Game.GetCurrentGameTurn()
    if object:GetProperty(key) == turn then return false end
    object:SetProperty(key, turn)
    return true
end

-- ---------------------------------------------------------------- Players

-- The civilization type owns the Talronde trait; the player may be dead or not in the game yet.
function T.IsTalrondeCiv(playerID)
    if m_Civs == nil then
        m_Civs = {}
        for row in GameInfo.CivilizationTraits() do
            if row.TraitType == CIV_TRAIT then m_Civs[row.CivilizationType] = true end
        end
    end
    local config = playerID ~= nil and playerID >= 0 and PlayerConfigurations[playerID] or nil
    return config ~= nil and m_Civs[config:GetCivilizationTypeName()] == true
end

function T.IsLiveMajor(playerID)
    local player = Players[playerID]
    return player ~= nil and player:IsAlive() and player:IsMajor()
end

function T.IsTalronde(playerID)
    return T.IsLiveMajor(playerID) and T.IsTalrondeCiv(playerID)
end

function T.HasLeader(playerID, leader)
    local config = PlayerConfigurations[playerID]
    return config ~= nil and config:GetLeaderTypeName() == leader
end

-- Ids of the living major players that pass test(playerID).
function T.MajorIDs(test)
    local ids = {}
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        if test(player:GetID()) then table.insert(ids, player:GetID()) end
    end
    return ids
end

function T.AtWar(playerID, otherID)
    return T.Try(false, function()
        return Players[playerID]:GetDiplomacy():IsAtWarWith(otherID) == true or Players[otherID]:GetDiplomacy():IsAtWarWith(playerID) == true
    end)
end

function T.HasTech(player, techType)
    local tech = GameInfo.Technologies[techType]
    return tech ~= nil and player:GetTechs():HasTech(tech.Index)
end

-- The capital, else any city, else nil.
function T.FindCapital(player)
    local cities = player:GetCities()
    local capital = cities:GetCapitalCity()
    if capital ~= nil then return capital end
    for _, city in cities:Members() do return city end
    return nil
end

-- Every city of the player, the one FindCapital gives first.
function T.CapitalFirst(player)
    local capital = T.FindCapital(player)
    local list = { capital }
    for _, city in player:GetCities():Members() do
        if city:GetID() ~= capital:GetID() then table.insert(list, city) end
    end
    return list
end

-- The player's cities with a building; none when the building is not in the game.
function T.CitiesWithBuilding(player, buildingType)
    local list = {}
    for _, city in player:GetCities():Members() do
        if T.Try(false, function() return city:GetBuildings():HasBuilding(GameInfo.Buildings[buildingType].Index) end) then table.insert(list, city) end
    end
    return list
end

-- ---------------------------------------------------------------- Game speed and era

-- CostMultiplier of the game speed, 100 at standard speed.
function T.SpeedPercent()
    local percent = T.Try(100, function() return GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()].CostMultiplier end)
    return percent > 0 and percent or 100
end

-- Standard-speed turns to the current game speed, rounded half down (15 gives 10 / 15 / 22 / 45), at least 1.
function T.Scale(turns)
    return math.max(1, math.floor((turns * T.SpeedPercent() + 49) / 100))
end

-- Era index from 0. source 'PLAYER' reads the player's own era, which already reads 1 at turn 1; anything else reads the game era.
function T.EraIndex(source, playerID)
    local era = T.Try(0, function()
        if source == 'PLAYER' then return Players[playerID]:GetEras():GetEra() end
        return Game.GetEras():GetCurrentEra()
    end)
    return type(era) == 'number' and era >= 0 and era or 0
end

-- ---------------------------------------------------------------- Units

function T.UnitTypeName(unit)
    local row = GameInfo.Units[unit:GetType()]
    return row ~= nil and row.UnitType or nil
end

function T.FindUnit(playerID, unitID)
    local player = Players[playerID]
    return player ~= nil and player:GetUnits():FindID(unitID) or nil
end

-- Brings the count of an ability on the unit to want (a number or a boolean).
function T.SetAbility(unit, name, want)
    local ability = unit:GetAbility()
    if ability == nil then return end
    if type(want) == 'boolean' then want = want and 1 or 0 end
    local have = ability:GetAbilityCount(name)
    if have ~= want then ability:ChangeAbilityCount(name, want - have) end
end

-- The era-step abilities <prefix><era> of a unit: on up to the era index, off above it. Index -1 switches all off.
function T.SyncEraSteps(unit, prefix, index)
    for _, suffix in ipairs(ERA_STEPS) do
        local era = GameInfo.Eras['ERA_' .. suffix]
        if era ~= nil then T.SetAbility(unit, prefix .. suffix, index >= era.Index) end
    end
end

-- A new unit on exactly this tile, or nil. The engine moves a unit the tile does not take to another one; that unit is removed again.
function T.CreateUnitAt(ownerID, typeName, x, y)
    local unit = UnitManager.InitUnit(ownerID, typeName, x, y)
    if unit == nil or (unit:GetX() == x and unit:GetY() == y) then return unit end
    UnitManager.Kill(unit)
    return nil
end

-- ---------------------------------------------------------------- Map

-- The plot a unit or a city stands on.
function T.PlotOf(object)
    return Map.GetPlot(object:GetX(), object:GetY())
end

-- Plots between two objects with a position: units, cities, districts or plots.
function T.Distance(object, other)
    return Map.GetPlotDistance(object:GetX(), object:GetY(), other:GetX(), other:GetY())
end

-- The plots within radius of x, y, column by column: the same order on every machine.
function T.PlotsInRange(x, y, radius)
    local list = {}
    for dx = -radius, radius do
        for dy = -radius, radius do
            local plot = Map.GetPlotXYWithRangeCheck(x, y, dx, dy, radius)
            if plot ~= nil then table.insert(list, plot) end
        end
    end
    return list
end

-- Land without a unit or a City Center that a land unit can stand on.
function T.IsFreeLand(plot)
    return not (plot:IsWater() or plot:IsMountain() or plot:IsImpassable() or plot:IsCity()) and plot:GetUnitCount() == 0
end

-- Calls clear(plot) for each plot of the map that carries something and whose owner may not keep it, razed plots included. Returns their number.
function T.ClearLostPlots(carries, mayKeep, clear)
    local width, height = Map.GetGridSize()
    local count = 0
    for index = 0, width * height - 1 do
        local plot = Map.GetPlotByIndex(index)
        if carries(plot) and (plot:GetOwner() < 0 or not mayKeep(plot:GetOwner())) then
            clear(plot)
            count = count + 1
        end
    end
    return count
end
