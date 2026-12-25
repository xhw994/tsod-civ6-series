-- Helpers shared by every Talronde script, Gameplay and UI. A script starts with include('TsoDTL_Lib') and reads the global TsoDTL.
-- The file is in ImportFiles, not in AddGameplayScripts: each script context that includes it runs its own copy, so nothing here is shared state.

TsoDTL = {}
local T = TsoDTL
local CIV_TRAIT = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local m_Civs = nil

-- Log, Guarded and Register of one script, with its name in every line.
function T.Kit(name)
    -- The engine reads the printed line as a format string, so every '%' is doubled.
    local function Log(text)
        print('[TsoDTL] ' .. name .. ': ' .. (tostring(text):gsub('%%', '%%%%')))
    end
    -- Calls fn and logs an error instead of raising it; returns true when it ran through.
    local function Guarded(what, fn, ...)
        local ok, err = pcall(fn, ...)
        if not ok then Log(what .. ' failed: ' .. tostring(err)) end
        return ok
    end
    -- One unavailable event must not stop the others from registering.
    local function Register(owner, event, handler)
        local ok, err = pcall(function() owner[event].Add(handler) end)
        if not ok then Log('event ' .. event .. ' not available: ' .. tostring(err)) end
        return ok
    end
    return Log, Guarded, Register
end

-- The value fn returns, or default when it raises an error or returns nil.
function T.Try(default, fn, ...)
    local ok, value = pcall(fn, ...)
    if ok and value ~= nil then return value end
    return default
end

-- ---------------------------------------------------------------- Properties

-- 0 for a missing object, an unset property or a value that is no number.
function T.GetNum(object, key)
    local value = object ~= nil and object:GetProperty(key) or nil
    return value ~= nil and tonumber(value) or 0
end

function T.SetIfChanged(object, key, value)
    if object:GetProperty(key) ~= value then object:SetProperty(key, value) end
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

-- The capital, else any city, else nil.
function T.FindCapital(player)
    local cities = player:GetCities()
    local capital = cities:GetCapitalCity()
    if capital == nil and cities:GetCount() >= 1 then
        for _, city in cities:Members() do return city end
    end
    return capital
end

-- ---------------------------------------------------------------- Game speed and era

-- CostMultiplier of the game speed, 100 at standard speed.
function T.SpeedPercent()
    local percent = T.Try(100, function() return GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()].CostMultiplier end)
    return percent > 0 and percent or 100
end

-- Standard-speed turns to the current game speed, at least 1.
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

-- The era-step abilities <prefix><era> with the era index each starts at.
function T.EraSteps(prefix)
    local steps = {}
    for _, suffix in ipairs({ 'CLASSICAL', 'MEDIEVAL', 'RENAISSANCE', 'INDUSTRIAL', 'MODERN', 'INFORMATION' }) do
        local era = GameInfo.Eras['ERA_' .. suffix]
        if era ~= nil then table.insert(steps, { ability = prefix .. suffix, index = era.Index }) end
    end
    return steps
end

-- ---------------------------------------------------------------- Units

function T.UnitTypeName(unit)
    local row = GameInfo.Units[unit:GetType()]
    return row ~= nil and row.UnitType or nil
end

-- Brings the count of an ability on the unit to want (a number or a boolean).
function T.SetAbility(unit, name, want)
    local ability = unit:GetAbility()
    if ability == nil then return end
    if type(want) == 'boolean' then want = want and 1 or 0 end
    local have = ability:GetAbilityCount(name)
    if have ~= want then ability:ChangeAbilityCount(name, want - have) end
end
