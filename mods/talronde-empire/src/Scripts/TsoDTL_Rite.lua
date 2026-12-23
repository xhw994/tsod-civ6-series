-- Talronde Rite (Gameplay): the Coming-of-Age Ceremony state machine (docs/impl-plan.md section 3.4).
-- RITE_STATE is 0 idle, 1 blackout (waves, then Boss phases), 2 done. Every counter and the Boss id are player properties, so a load only completes unfinished steps.
-- FACTION and ERA_SOURCE are the two central switches. The units, abilities and reward modifiers are in Core/TsoDTL_Rite.sql.

local CIV_TRAIT = 'TRAIT_CIVILIZATION_TSOD_TALRONDE'
local ENYA_LEADER = 'LEADER_TSOD_TALRONDE_ENYA'
local PROJECT_TYPE = 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE'
local UNLOCK_REQUIREMENT = 'REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH'
local PROMOTION_CONVERSION = 'PROMOTION_HEATHEN_CONVERSION'
local MONSTER_TYPES = { 'UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN', 'UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION' }
local BOSS_TYPES = { 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_1', 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_2', 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_3' }
local ABILITY_ORDEAL = 'ABILITY_TSOD_TALRONDE_ORDEAL'
local ABILITY_WARD = 'ABILITY_TSOD_TALRONDE_ORDEAL_WARD'
local ERA_ABILITY_PREFIX = 'ABILITY_TSOD_TALRONDE_ORDEAL_ERA_'
local ERA_STEPS = { 'CLASSICAL', 'MEDIEVAL', 'RENAISSANCE', 'INDUSTRIAL', 'MODERN', 'INFORMATION' }
local MOMENT_START = 'BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START'
local MOMENT_END = 'BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END'
local AWAKENING_PREFIX = 'TSOD_TALRONDE_AWAKENING_'
local AWAKENING_YIELDS = { 'PRODUCTION', 'SCIENCE' }
local AWAKENING_BITS = { 1, 2, 4, 8, 16, 32, 64 }

-- Who owns the monsters. 'BARBARIAN': the barbarian player, with the Ordeal abilities and the take-back of converted units.
-- 'FREE_CITY': the Free Cities player, which the Discipline bonus and Heathen Conversion do not reach. 'DEDICATED': the player id in the game property KEY_FACTION_PLAYER.
-- A faction with no live player falls back to the next one in FACTION_ORDER.
local FACTION = 'BARBARIAN'
local FACTION_ORDER = {
    BARBARIAN = { 'BARBARIAN', 'FREE_CITY' },
    FREE_CITY = { 'FREE_CITY', 'BARBARIAN' },
    DEDICATED = { 'DEDICATED', 'BARBARIAN' },
}
-- 'GAME' reads the game era (0 at the start, like Scripts/TsoDTL_Dragon.lua); 'PLAYER' reads the ceremony owner's own era, which already reads 1 at turn 1.
local ERA_SOURCE = 'GAME'

-- Parameters, docs/balance-analysis.md section 6 (MONSTER_CS_DELTA and BOSS_CS_DELTA are in Core/TsoDTL_Rite.sql). Turn counts are standard-speed values and are scaled by game speed.
local WAVE_INTERVAL = 2              -- turns between two waves
local WAVE_COUNT = 4                 -- waves before the Boss
local WAVE_SIZE = 2                  -- monsters in a wave
local BOSS_PHASES = 2                -- Boss phases, one unit type each (at most the three in BOSS_TYPES)
local BOSS_HEAL = 10                 -- health the Boss recovers each turn
local SACRIFICE_YIELD_PER_EGG_PCT = 100   -- SACRIFICE_YIELD_PER_EGG 1.0, in hundredths: reward percent for each sacrificed egg
local SACRIFICE_CAP = 50             -- reward percent ceiling
-- An AI Talronde starts the ceremony when both thresholds hold (D14 default). AI_MIN_EGGS equals AI_RESERVE_EGGS in Scripts/TsoDTL_Eggs.lua,
-- the stock an AI's auto-claim leaves unclaimed until the ceremony starts; a larger value could never hold.
local AI_MIN_EGGS = 3
local AI_MIN_DRAGONS = 6             -- D_min, balance-analysis section 5.2: dragon-form units
-- Where monsters appear: free land this many tiles from a city, widened once if that ring is full.
local SPAWN_RING_MIN, SPAWN_RING_MAX, SPAWN_RING_WIDE = 2, 4, 7

local KEY_RITE_STATE = 'TSOD_TALRONDE_RITE_STATE'
local KEY_RITE_WAVE = 'TSOD_TALRONDE_RITE_WAVE'
local KEY_RITE_BOSS = 'TSOD_TALRONDE_RITE_BOSS'                -- id of the current Boss phase unit, 0 while none stands
local KEY_RITE_SACRIFICE = 'TSOD_TALRONDE_RITE_SACRIFICE'
local KEY_EGGS = 'TSOD_TALRONDE_EGGS'
local KEY_DRAGON_COUNT = 'TSOD_TALRONDE_DRAGON_COUNT'
local KEY_PHASE = 'TSOD_TALRONDE_RITE_PHASE'                   -- player: number of the Boss phase last spawned
local KEY_WAVE_TURN = 'TSOD_TALRONDE_RITE_WAVE_TURN'           -- player: turn of the last wave
local KEY_UNITS = 'TSOD_TALRONDE_RITE_UNITS'                   -- player: ids of the wave monsters, comma separated
local KEY_TURN_DONE = 'TSOD_TALRONDE_RITE_TURN'                -- player: turn of the last turn step
local KEY_AWAKENED = 'TSOD_TALRONDE_RITE_AWAKENED'             -- player: reward percent once attached, nil before
local KEY_MOMENT_START = 'TSOD_TALRONDE_RITE_MOMENT_START'     -- player: 1 once the start moment was recorded
local KEY_MOMENT_END = 'TSOD_TALRONDE_RITE_MOMENT_END'         -- player: 1 once the end moment was recorded
local KEY_NOTICE_END = 'TSOD_TALRONDE_RITE_NOTICE_END'         -- player: 1 until the end notification is sent at a turn start
local KEY_UNIT_RITE = 'TSOD_TALRONDE_RITE_UNIT'                -- unit: the Talronde player whose ceremony it belongs to
local KEY_UNIT_WARD = 'TSOD_TALRONDE_RITE_WARD'                -- unit: 1 on an apostle whose conversion the script stopped, until it is seen back on
local KEY_UNIT_REFUND = 'TSOD_TALRONDE_RITE_REFUND_TURN'       -- unit: turn an apostle was last given a spread charge back
local KEY_FACTION_PLAYER = 'TSOD_TALRONDE_RITE_FACTION'        -- game: player id of the dedicated faction

local Rite = {}
local m_TalrondeCivs = {}
local m_EraSteps = {}
local m_MonsterNames = {}
local m_BossNames = {}
local m_ProjectIndex = nil
local m_UnlockTech = nil
local m_NotifyStart, m_NotifyEnd = nil, nil
local m_Killed = {}
local m_NotifyFailed = {}             -- player and message tag whose failed send has been logged

-- The engine reads the printed line as a format string, so every '%' is doubled.
local function Log(text)
    print('[TsoDTL] Rite: ' .. (tostring(text):gsub('%%', '%%%%')))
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

local function IsEnya(playerID)
    local config = PlayerConfigurations[playerID]
    return config ~= nil and config:GetLeaderTypeName() == ENYA_LEADER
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

local function UnitTypeName(unit)
    local row = GameInfo.Units[unit:GetType()]
    return row ~= nil and row.UnitType or nil
end

local function SetAbility(unit, name, want)
    local ability = unit:GetAbility()
    if ability == nil then
        return
    end
    local have = ability:GetAbilityCount(name)
    if have ~= want then
        ability:ChangeAbilityCount(name, want - have)
    end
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

-- ---------------------------------------------------------------- Game speed and era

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

-- Standard-speed turns to the current game speed, at least 1.
function Rite.Scale(turns)
    return math.max(1, math.floor((turns * SpeedPercent() + 49) / 100))
end

-- The one place that decides which era the monster strength follows.
function Rite.EraIndex(ownerID)
    local ok, era
    if ERA_SOURCE == 'PLAYER' then
        ok, era = pcall(function() return Players[ownerID]:GetEras():GetEra() end)
    else
        ok, era = pcall(function() return Game.GetEras():GetCurrentEra() end)
    end
    if ok and type(era) == 'number' and era >= 0 then
        return era
    end
    return 0
end

-- ---------------------------------------------------------------- Monster owner

local function IdOf(value)
    if type(value) == 'number' then
        return value
    end
    if type(value) == 'table' and value.GetID ~= nil then
        return value:GetID()
    end
    return nil
end

-- The id when its player exists and, unless alive is false, lives. The Free Cities player may count as dead while it holds no city.
local function LiveID(id, alive)
    local player = id ~= nil and Players[id] or nil
    if player ~= nil and (alive == false or player:IsAlive()) then
        return id
    end
    return nil
end

local function OwnerOfKind(kind)
    if kind == 'BARBARIAN' then
        local ok, ids = pcall(function() return PlayerManager.GetAliveBarbarianIDs() end)
        if ok and type(ids) == 'table' then
            for _, value in ipairs(ids) do
                local id = LiveID(IdOf(value))
                if id ~= nil then
                    return id
                end
            end
        end
    elseif kind == 'FREE_CITY' then
        local ok, id = pcall(function() return PlayerManager.GetFreeCitiesPlayerID() end)
        if ok then
            return LiveID(IdOf(id), false)
        end
    elseif kind == 'DEDICATED' then
        return LiveID(IdOf(Game:GetProperty(KEY_FACTION_PLAYER)))
    end
    return nil
end

-- The player that owns the monsters and the kind that was found; nil when no candidate lives.
function Rite.MonsterOwner()
    for _, kind in ipairs(FACTION_ORDER[FACTION] or FACTION_ORDER.BARBARIAN) do
        local id = OwnerOfKind(kind)
        if id ~= nil then
            return id, kind
        end
    end
    return nil, nil
end

local function FindMonster(id)
    local owner = Rite.MonsterOwner()
    if owner == nil or id == nil or id == 0 then
        return nil
    end
    local ok, unit = pcall(function() return Players[owner]:GetUnits():FindID(id) end)
    -- The engine reuses unit ids: a dead monster's id can belong to a camp's Slinger a few turns later, so the type is checked too.
    if ok and unit ~= nil and m_MonsterNames[UnitTypeName(unit)] then
        return unit
    end
    return nil
end

-- A unit counts as gone when the engine reported its death or it no longer exists. Without a monster owner nothing can be judged, so it counts as standing.
local function Standing(id)
    if id == nil or id == 0 or m_Killed[id] then
        return false
    end
    if Rite.MonsterOwner() == nil then
        return true
    end
    return FindMonster(id) ~= nil
end

-- ---------------------------------------------------------------- Unit abilities

-- Ordeal flag and the era steps up to the current era.
function Rite.SyncUnit(unit, riteID)
    SetAbility(unit, ABILITY_ORDEAL, 1)
    local era = Rite.EraIndex(riteID)
    for _, step in ipairs(m_EraSteps) do
        SetAbility(unit, step.ability, era >= step.index and 1 or 0)
    end
end

local function SafeSync(unit, riteID)
    local ok, err = pcall(Rite.SyncUnit, unit, riteID)
    if not ok then
        Log('ability sync failed for unit ' .. tostring(unit:GetID()) .. ': ' .. tostring(err))
    end
end

-- ---------------------------------------------------------------- Monster lists

local function ReadIds(player)
    local ids = {}
    local text = player:GetProperty(KEY_UNITS)
    if text ~= nil then
        for id in string.gmatch(text, '%d+') do
            table.insert(ids, tonumber(id))
        end
    end
    return ids
end

local function WriteIds(player, ids)
    local text = table.concat(ids, ',')
    if player:GetProperty(KEY_UNITS) ~= text then
        player:SetProperty(KEY_UNITS, text)
    end
end

-- The wave monsters still standing; the stored list drops the others.
local function StandingWave(player)
    local live = {}
    for _, id in ipairs(ReadIds(player)) do
        if Standing(id) then
            table.insert(live, id)
        end
    end
    WriteIds(player, live)
    return live
end

-- ---------------------------------------------------------------- Spawning

local function IsSpawnable(plot, riteID)
    if plot == nil or plot:IsWater() or plot:IsMountain() or plot:IsImpassable() or plot:IsCity() then
        return false
    end
    local owner = plot:GetOwner()
    return plot:GetUnitCount() == 0 and (owner == -1 or owner == riteID)
end

local function RingPlots(city, minRing, maxRing, riteID)
    local list = {}
    local cx, cy = city:GetX(), city:GetY()
    for dx = -maxRing, maxRing do
        for dy = -maxRing, maxRing do
            local plot = Map.GetPlotXYWithRangeCheck(cx, cy, dx, dy, maxRing)
            if plot ~= nil then
                local distance = Map.GetPlotDistance(cx, cy, plot:GetX(), plot:GetY())
                if distance >= minRing and distance <= maxRing and IsSpawnable(plot, riteID) then
                    table.insert(list, plot)
                end
            end
        end
    end
    return list
end

local function CreateAt(ownerID, typeName, x, y)
    local ok, unit = pcall(function() return UnitManager.InitUnit(ownerID, typeName, x, y) end)
    if ok and unit ~= nil and unit:GetX() == x and unit:GetY() == y then
        m_Killed[unit:GetID()] = nil      -- a reused id must not inherit the death of the unit that had it before
        return unit
    end
    if ok and unit ~= nil then
        UnitManager.Kill(unit)
    end
    return nil
end

-- A new unit of the monster owner on a free tile near the city; nil when no tile takes it.
local function PlaceNear(ownerID, riteID, typeName, city)
    local plots = RingPlots(city, SPAWN_RING_MIN, SPAWN_RING_MAX, riteID)
    if #plots == 0 then
        plots = RingPlots(city, 1, SPAWN_RING_WIDE, riteID)
    end
    while #plots > 0 do
        local pick = Game.GetRandNum(#plots, 'TsoDTL rite spawn') + 1
        local plot = table.remove(plots, pick)
        local unit = CreateAt(ownerID, typeName, plot:GetX(), plot:GetY())
        if unit ~= nil then
            unit:SetProperty(KEY_UNIT_RITE, riteID)
            SafeSync(unit, riteID)
            return unit
        end
    end
    return nil
end

-- The capital first, then every other city.
local function Anchors(player)
    local list = {}
    local capital = player:GetCities():GetCapitalCity()
    if capital ~= nil then
        table.insert(list, capital)
    end
    for _, city in player:GetCities():Members() do
        if capital == nil or city:GetID() ~= capital:GetID() then
            table.insert(list, city)
        end
    end
    return list
end

-- One wave: WAVE_SIZE monsters spread over the cities, alternating the two types. The wave counts once at least one monster stands.
function Rite.SpawnWave(playerID)
    local player = Players[playerID]
    local ownerID = Rite.MonsterOwner()
    local anchors = Anchors(player)
    if ownerID == nil or #anchors == 0 then
        Log('player ' .. playerID .. ': no monster owner or no city, the wave waits')
        return false
    end
    local wave = GetNum(player, KEY_RITE_WAVE)
    local ids = ReadIds(player)
    local made = 0
    for k = 1, WAVE_SIZE do
        local typeName = MONSTER_TYPES[(wave + k) % #MONSTER_TYPES + 1]
        local unit = PlaceNear(ownerID, playerID, typeName, anchors[(k - 1) % #anchors + 1])
        if unit ~= nil then
            table.insert(ids, unit:GetID())
            made = made + 1
        end
    end
    if made == 0 then
        Log('player ' .. playerID .. ': no free tile for wave ' .. (wave + 1) .. ', it waits')
        return false
    end
    WriteIds(player, ids)
    player:SetProperty(KEY_RITE_WAVE, wave + 1)
    player:SetProperty(KEY_WAVE_TURN, Game.GetCurrentGameTurn())
    Log('player ' .. playerID .. ' wave ' .. (wave + 1) .. ': ' .. made .. ' monsters')
    return true
end

local function BossPhaseCount()
    return math.max(1, math.min(BOSS_PHASES, #BOSS_TYPES))
end

function Rite.SpawnBoss(playerID, phase)
    local player = Players[playerID]
    local ownerID = Rite.MonsterOwner()
    local capital = FindCapital(player)
    if ownerID == nil or capital == nil then
        Log('player ' .. playerID .. ': no monster owner or no city, Boss phase ' .. phase .. ' waits')
        return false
    end
    local unit = PlaceNear(ownerID, playerID, BOSS_TYPES[phase], capital)
    if unit == nil then
        Log('player ' .. playerID .. ': no free tile for Boss phase ' .. phase .. ', it waits')
        return false
    end
    player:SetProperty(KEY_RITE_BOSS, unit:GetID())
    player:SetProperty(KEY_PHASE, phase)
    Log('player ' .. playerID .. ' Boss phase ' .. phase .. ' arrives as unit ' .. unit:GetID())
    return true
end

-- ---------------------------------------------------------------- Apostles

local function AnyRiteActive()
    for _, id in ipairs(TalrondeIDs()) do
        if GetNum(Players[id], KEY_RITE_STATE) == 1 then
            return true
        end
    end
    return false
end

local function CanConvert(unit)
    local promotion = GameInfo.UnitPromotions[PROMOTION_CONVERSION]
    local row = GameInfo.Units[unit:GetType()]
    if promotion == nil or row == nil or row.PromotionClass ~= promotion.PromotionClass then
        return false
    end
    local ok, has = pcall(function() return unit:GetExperience():HasPromotion(promotion.Index) end)
    return ok and has == true
end

local function SpreadCharges(unit)
    local ok, charges = pcall(function() return unit:GetReligion():GetSpreadCharges() end)
    return ok and tonumber(charges) or 0
end

-- One conversion can take several monsters, so nothing more is returned while a candidate already carries this turn's stamp.
-- Among the apostles beside the converted plot, the one with the fewest charges is taken as the one that paid.
function Rite.RefundCharge(converterID, x, y)
    local player = Players[converterID]
    if player == nil then
        return false
    end
    local turn = Game.GetCurrentGameTurn()
    local pick, charges = nil, nil
    for _, unit in player:GetUnits():Members() do
        if CanConvert(unit) and Map.GetPlotDistance(x, y, unit:GetX(), unit:GetY()) <= 1 then
            if unit:GetProperty(KEY_UNIT_REFUND) == turn then
                return false
            end
            local have = SpreadCharges(unit)
            if pick == nil or have < charges then
                pick, charges = unit, have
            end
        end
    end
    if pick == nil then
        Log('player ' .. converterID .. ': no apostle beside ' .. x .. ',' .. y .. ', no spread charge returned')
        return false
    end
    local ok, err = pcall(function() pick:GetReligion():ChangeSpreadCharges(1) end)
    if not ok then
        Log('player ' .. converterID .. ': returning a spread charge to unit ' .. pick:GetID() .. ' failed: ' .. tostring(err))
        return false
    end
    pick:SetProperty(KEY_UNIT_REFUND, turn)
    Log('player ' .. converterID .. ': spread charge returned to unit ' .. pick:GetID() .. ', charges ' .. charges .. ' -> ' .. SpreadCharges(pick))
    return true
end

-- Detaching the ability may leave the conversion flag off, so it is set back and the unit is checked again at later syncs until it reads on.
local function RestoreConversion(unit)
    local ok, err = pcall(function()
        local religion = unit:GetReligion()
        if religion:IsConvertsBarbarians() then
            unit:SetProperty(KEY_UNIT_WARD, 0)
        else
            religion:SetConvertsBarbarians(true)
            Log('apostle ' .. unit:GetID() .. ' of player ' .. unit:GetOwner() .. ' can convert barbarians again')
        end
    end)
    if not ok then
        Log('restoring conversion of unit ' .. unit:GetID() .. ' failed: ' .. tostring(err))
    end
end

local function SetWard(unit, on)
    SetAbility(unit, ABILITY_WARD, on and 1 or 0)
    if on then
        if unit:GetProperty(KEY_UNIT_WARD) ~= 1 then
            unit:SetProperty(KEY_UNIT_WARD, 1)
        end
    elseif unit:GetProperty(KEY_UNIT_WARD) == 1 then
        RestoreConversion(unit)
    end
end

-- The plots of the monsters and Boss phases still standing; none once no ceremony runs.
local function MonsterPlots()
    local plots = {}
    local ownerID = Rite.MonsterOwner()
    if ownerID == nil or not AnyRiteActive() then
        return plots
    end
    for _, unit in Players[ownerID]:GetUnits():Members() do
        if m_MonsterNames[UnitTypeName(unit)] and not m_Killed[unit:GetID()] then
            table.insert(plots, { x = unit:GetX(), y = unit:GetY() })
        end
    end
    return plots
end

local function Beside(unit, plots)
    for _, plot in ipairs(plots) do
        if Map.GetPlotDistance(unit:GetX(), unit:GetY(), plot.x, plot.y) <= 1 then
            return true
        end
    end
    return false
end

-- Target state only, so it can run after any event: every apostle carries the ward exactly while it stands beside a monster.
function Rite.SyncWards()
    local plots = MonsterPlots()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        for _, unit in player:GetUnits():Members() do
            if CanConvert(unit) then
                SetWard(unit, Beside(unit, plots))
            end
        end
    end
end

-- ---------------------------------------------------------------- Taking back converted units

-- A monster or Boss owned by anyone but the monster owner was converted: it is replaced on the monster side with the same health.
function Rite.TakeBack(unit, ownerID)
    local typeName, x, y, damage = UnitTypeName(unit), unit:GetX(), unit:GetY(), unit:GetDamage()
    local converterID = unit:GetOwner()
    local riteID = unit:GetProperty(KEY_UNIT_RITE)
    if riteID == nil then
        for _, id in ipairs(TalrondeIDs()) do
            if GetNum(Players[id], KEY_RITE_STATE) == 1 then
                riteID = id
                break
            end
        end
    end
    if riteID == nil then
        return false
    end
    local player = Players[riteID]
    UnitManager.Kill(unit)
    Rite.RefundCharge(converterID, x, y)
    local fresh = CreateAt(ownerID, typeName, x, y)
    if fresh == nil then
        fresh = PlaceNear(ownerID, riteID, typeName, FindCapital(player))
    end
    if fresh == nil then
        Log('player ' .. riteID .. ': a converted ' .. tostring(typeName) .. ' could not be replaced')
        if m_BossNames[typeName] then
            player:SetProperty(KEY_RITE_BOSS, 0)
        end
        return false
    end
    fresh:SetProperty(KEY_UNIT_RITE, riteID)
    fresh:SetDamage(damage)
    SafeSync(fresh, riteID)
    if m_BossNames[typeName] then
        player:SetProperty(KEY_RITE_BOSS, fresh:GetID())
    else
        local ids = ReadIds(player)
        table.insert(ids, fresh:GetID())
        WriteIds(player, ids)
    end
    Log('player ' .. riteID .. ': a converted ' .. tostring(typeName) .. ' was taken back as unit ' .. fresh:GetID())
    return true
end

-- Scans one player's units for a monster type held by someone who is not the monster owner.
function Rite.Reclaim(scanID)
    local ownerID = Rite.MonsterOwner()
    local player = Players[scanID]
    if ownerID == nil or player == nil or scanID == ownerID then
        return 0
    end
    local found = {}
    for _, unit in player:GetUnits():Members() do
        if m_MonsterNames[UnitTypeName(unit)] then
            table.insert(found, unit)
        end
    end
    for _, unit in ipairs(found) do
        Rite.TakeBack(unit, ownerID)
    end
    return #found
end

-- ---------------------------------------------------------------- Moments, notifications, reward

local function NoticeCount(playerID)
    local ok, list = pcall(function() return NotificationManager.GetList(playerID) end)
    return ok and type(list) == 'table' and #list or nil
end

-- messageArg (optional) fills {1_...} of the message. The list size before and after is logged: a notification the engine swallowed shows as no growth.
-- False when a human player did not get it (no slot, or the send raised); true otherwise. A send that keeps raising is logged once.
local function Notify(playerID, notifyType, messageTag, summaryTag, x, y, messageArg)
    local player = Players[playerID]
    if player == nil or not player:IsHuman() then
        return true
    end
    if notifyType == nil then
        return false
    end
    local before = NoticeCount(playerID)
    local ok, err = pcall(function()
        local message = messageArg ~= nil and Locale.Lookup(messageTag, messageArg) or Locale.Lookup(messageTag)
        NotificationManager.SendNotification(playerID, notifyType, message, Locale.Lookup(summaryTag), x, y)
    end)
    if not ok then
        local key = playerID .. ':' .. messageTag
        if not m_NotifyFailed[key] then
            m_NotifyFailed[key] = true
            Log('notification failed: ' .. messageTag .. ' to player ' .. playerID .. ': ' .. tostring(err))
        end
        return false
    end
    Log('notification ' .. messageTag .. ' sent to player ' .. playerID .. ', list ' .. tostring(before) .. ' -> ' .. tostring(NoticeCount(playerID)))
    return true
end

-- The localized name of the player's leader, for the text that names who holds the ceremony.
local function LeaderName(playerID)
    local config = PlayerConfigurations[playerID]
    local typeName = config ~= nil and config:GetLeaderTypeName() or nil
    local row = typeName ~= nil and GameInfo.Leaders[typeName] or nil
    if row ~= nil and row.Name ~= nil then
        return Locale.Lookup(row.Name)
    end
    return tostring(typeName)
end

-- Creating and removing a carrier building in the capital records the official first-unique-building moment.
local function GrantMoment(player, buildingType, key)
    if GetNum(player, key) == 1 then
        return true
    end
    local row = GameInfo.Buildings[buildingType]
    local city = FindCapital(player)
    if row == nil or city == nil then
        return false
    end
    local ok, err = pcall(function()
        local buildings = city:GetBuildings()
        if not buildings:HasBuilding(row.Index) then
            city:GetBuildQueue():CreateBuilding(row.Index)
        end
        buildings:RemoveBuilding(row.Index)
    end)
    if not ok then
        Log('moment ' .. buildingType .. ' failed: ' .. tostring(err))
        return false
    end
    player:SetProperty(key, 1)
    return true
end

-- Reward percent for a sacrifice: SACRIFICE_YIELD_PER_EGG per egg, capped at SACRIFICE_CAP and at what the bit modifiers can add up to.
function Rite.RewardPercent(sacrificed)
    local limit = 0
    for _, bit in ipairs(AWAKENING_BITS) do
        limit = limit + bit
    end
    return math.max(0, math.min(math.floor(sacrificed * SACRIFICE_YIELD_PER_EGG_PCT / 100), SACRIFICE_CAP, limit))
end

-- The permanent end-game burst: one modifier per set bit of the percent, for each yield. A modifier cannot be detached, so the guard property is written first and the attach runs once.
function Rite.ApplyAwakening(playerID)
    local player = Players[playerID]
    if player:GetProperty(KEY_AWAKENED) ~= nil then
        return false
    end
    local percent = Rite.RewardPercent(GetNum(player, KEY_RITE_SACRIFICE))
    player:SetProperty(KEY_AWAKENED, percent)
    local attached = 0
    for _, yield in ipairs(AWAKENING_YIELDS) do
        for _, bit in ipairs(AWAKENING_BITS) do
            if math.floor(percent / bit) % 2 == 1 then
                local ok, err = pcall(function() player:AttachModifierByID(AWAKENING_PREFIX .. yield .. '_' .. bit) end)
                if ok then
                    attached = attached + 1
                else
                    Log('player ' .. playerID .. ': attaching ' .. yield .. ' ' .. bit .. ' failed: ' .. tostring(err))
                end
            end
        end
    end
    Log('player ' .. playerID .. ' reward +' .. percent .. ' percent production and science, ' .. attached .. ' modifiers')
    return true
end

-- Completes whatever a state has promised and a failed step or a load left open; every step has its own guard.
function Rite.Resume(playerID)
    local player = Players[playerID]
    local state = GetNum(player, KEY_RITE_STATE)
    if state >= 1 then
        GrantMoment(player, MOMENT_START, KEY_MOMENT_START)
    end
    if state == 2 then
        Rite.ApplyAwakening(playerID)
        GrantMoment(player, MOMENT_END, KEY_MOMENT_END)
    end
end

-- ---------------------------------------------------------------- Start and end

-- D6 default: only the stock is sacrificed, no population is removed.
local function Sacrifice(player)
    local eggs = GetNum(player, KEY_EGGS)
    player:SetProperty(KEY_RITE_SACRIFICE, eggs)
    player:SetProperty(KEY_EGGS, 0)
    return eggs
end

function Rite.CanStart(playerID)
    if not IsTalronde(playerID) then
        return false, 'not a Talronde player'
    end
    if IsEnya(playerID) then
        return false, 'Enya does not hold the ceremony'
    end
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 0 then
        return false, 'the ceremony already ran'
    end
    if Rite.MonsterOwner() == nil then
        return false, 'no player can own the monsters'
    end
    if FindCapital(player) == nil then
        return false, 'no city'
    end
    return true, nil
end

-- The fixed order of docs/impl-plan.md section 3.4: sacrifice, state first, then the moment, the notification and the first wave.
function Rite.Start(playerID)
    local ok, reason = Rite.CanStart(playerID)
    if not ok then
        Log('player ' .. tostring(playerID) .. ' cannot start: ' .. reason)
        return false
    end
    local player = Players[playerID]
    local sacrificed = Sacrifice(player)
    player:SetProperty(KEY_RITE_STATE, 1)
    player:SetProperty(KEY_RITE_WAVE, 0)
    player:SetProperty(KEY_PHASE, 0)
    player:SetProperty(KEY_RITE_BOSS, 0)
    player:SetProperty(KEY_UNITS, '')
    player:SetProperty(KEY_WAVE_TURN, nil)
    local ownerID, kind = Rite.MonsterOwner()
    Log('player ' .. playerID .. ' starts the ceremony, sacrificed ' .. sacrificed .. ' eggs, monsters belong to player ' .. ownerID .. ' (' .. kind .. ')')
    Rite.Resume(playerID)
    local capital = FindCapital(player)
    Notify(playerID, m_NotifyStart, 'LOC_TSOD_TALRONDE_RITE_START_MESSAGE', 'LOC_TSOD_TALRONDE_RITE_START_SUMMARY', capital:GetX(), capital:GetY())
    local waved, err = pcall(Rite.SpawnWave, playerID)
    if not waved then
        Log('first wave failed: ' .. tostring(err))
    end
    return true
end

-- The last Boss phase fell: the blackout lifts, the moment and the reward follow, the notification is queued for the next turn start, and the stored state keeps them from repeating.
function Rite.Finish(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 1 then
        return false
    end
    player:SetProperty(KEY_RITE_STATE, 2)
    player:SetProperty(KEY_RITE_BOSS, 0)
    WriteIds(player, {})
    player:SetProperty(KEY_NOTICE_END, 1)
    Log('player ' .. playerID .. ' ends the ceremony')
    Rite.Resume(playerID)
    Rite.SyncWards()
    return true
end

-- Runs at a turn start: a slot 9 notification sent from inside the Boss-kill event was not seen in the list (docs/test-log.md round 8).
-- The flag stays until the send goes through, so without a capital or after a failed send the next turn start tries again.
function Rite.DeliverEndNotice(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_NOTICE_END) ~= 1 then
        return false
    end
    local capital = FindCapital(player)
    if capital == nil or not Notify(playerID, m_NotifyEnd, 'LOC_TSOD_TALRONDE_RITE_END_MESSAGE', 'LOC_TSOD_TALRONDE_RITE_END_SUMMARY',
            capital:GetX(), capital:GetY(), LeaderName(playerID)) then
        return false
    end
    player:SetProperty(KEY_NOTICE_END, 0)
    return true
end

-- ---------------------------------------------------------------- Progress

-- Moves the ceremony on when units fell: the next Boss phase, the Boss after the last wave, or the end. Safe to repeat.
function Rite.Advance(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 1 then
        return
    end
    local phase = GetNum(player, KEY_PHASE)
    if phase > 0 then
        local bossID = GetNum(player, KEY_RITE_BOSS)
        if bossID == 0 then
            Rite.SpawnBoss(playerID, phase)
        elseif not Standing(bossID) then
            if phase >= BossPhaseCount() then
                Rite.Finish(playerID)
            else
                Rite.SpawnBoss(playerID, phase + 1)
            end
        end
        return
    end
    if GetNum(player, KEY_RITE_WAVE) >= WAVE_COUNT and #StandingWave(player) == 0 then
        Rite.SpawnBoss(playerID, 1)
    end
end

local function WaveDue(player, turn)
    local wave = GetNum(player, KEY_RITE_WAVE)
    if wave >= WAVE_COUNT then
        return false
    end
    local last = player:GetProperty(KEY_WAVE_TURN)
    return wave == 0 or last == nil or turn - last >= Rite.Scale(WAVE_INTERVAL)
end

local function HealBoss(player)
    local boss = FindMonster(GetNum(player, KEY_RITE_BOSS))
    if boss ~= nil and not m_Killed[boss:GetID()] then
        boss:SetDamage(math.max(0, boss:GetDamage() - BOSS_HEAL))
    end
end

local function SyncAll(playerID)
    local player = Players[playerID]
    local ids = ReadIds(player)
    table.insert(ids, GetNum(player, KEY_RITE_BOSS))
    for _, id in ipairs(ids) do
        local unit = Standing(id) and FindMonster(id) or nil
        if unit ~= nil then
            SafeSync(unit, playerID)
        end
    end
end

-- D14 default: an AI Talronde starts when the unlock tech is known, its stock holds AI_MIN_EGGS and its dragon army holds AI_MIN_DRAGONS. Enya never starts.
function Rite.AiReady(playerID)
    local player = Players[playerID]
    if player:IsHuman() then
        return false
    end
    if m_UnlockTech ~= nil then
        local row = GameInfo.Technologies[m_UnlockTech]
        if row == nil or not player:GetTechs():HasTech(row.Index) then
            return false
        end
    end
    return GetNum(player, KEY_EGGS) >= AI_MIN_EGGS and GetNum(player, KEY_DRAGON_COUNT) >= AI_MIN_DRAGONS
end

-- One turn start of one Talronde player; the stamp makes a second call in the same turn do nothing.
function Rite.ProcessTurn(playerID)
    if not IsTalronde(playerID) then
        return
    end
    local player = Players[playerID]
    local turn = Game.GetCurrentGameTurn()
    if player:GetProperty(KEY_TURN_DONE) == turn then
        return
    end
    player:SetProperty(KEY_TURN_DONE, turn)
    local state = GetNum(player, KEY_RITE_STATE)
    if state == 0 then
        if not IsEnya(playerID) and Rite.AiReady(playerID) then
            Rite.Start(playerID)
        end
        return
    end
    Rite.Resume(playerID)
    if state == 2 then
        Rite.DeliverEndNotice(playerID)
        return
    end
    for _, major in ipairs(PlayerManager.GetAliveMajors()) do
        Rite.Reclaim(major:GetID())
    end
    Rite.Advance(playerID)
    if GetNum(player, KEY_RITE_STATE) ~= 1 then
        Rite.DeliverEndNotice(playerID)
        return
    end
    if WaveDue(player, turn) then
        Rite.SpawnWave(playerID)
    end
    HealBoss(player)
    SyncAll(playerID)
    Log('turn ' .. turn .. ' player ' .. playerID .. ': wave ' .. GetNum(player, KEY_RITE_WAVE) .. ', phase ' .. GetNum(player, KEY_PHASE)
        .. ', standing wave ' .. #StandingWave(player) .. ', Boss ' .. GetNum(player, KEY_RITE_BOSS))
end

-- ---------------------------------------------------------------- Events

local function Guarded(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        Log(name .. ' failed: ' .. tostring(err))
    end
end

local function OnPlayerTurnStarted(playerID)
    Guarded('turn start', Rite.ProcessTurn, playerID)
    Guarded('ward', Rite.SyncWards)
end

local function OnProjectCompleted(playerID, cityID, projectIndex, buildingIndex, x, y, cancelled)
    if cancelled or m_ProjectIndex == nil or projectIndex ~= m_ProjectIndex then
        return
    end
    Guarded('project completion', Rite.Start, playerID)
end

-- A killed monster or Boss moves the ceremony on at once; the next turn start repeats the check if the event was missed.
local function OnUnitKilledInCombat(killedPlayerID, killedUnitID)
    local ownerID = Rite.MonsterOwner()
    if ownerID == nil or killedPlayerID ~= ownerID then
        return
    end
    for _, id in ipairs(TalrondeIDs()) do
        local player = Players[id]
        if GetNum(player, KEY_RITE_STATE) == 1 then
            local known = GetNum(player, KEY_RITE_BOSS) == killedUnitID
            for _, listed in ipairs(ReadIds(player)) do
                known = known or listed == killedUnitID
            end
            if known then
                m_Killed[killedUnitID] = true
                Guarded('kill', Rite.Advance, id)
                Guarded('ward', Rite.SyncWards)
            end
        end
    end
end

local function OnUnitAddedToMap(playerID, unitID)
    local ownerID = Rite.MonsterOwner()
    if ownerID == nil or not AnyRiteActive() then
        return
    end
    local player = Players[playerID]
    local unit = player ~= nil and player:GetUnits():FindID(unitID) or nil
    if unit == nil then
        return
    end
    local monster = m_MonsterNames[UnitTypeName(unit)]        -- read before a take-back removes the unit
    if monster and playerID ~= ownerID then
        Guarded('take back', Rite.TakeBack, unit, ownerID)
    end
    if monster or CanConvert(unit) then
        Guarded('ward', Rite.SyncWards)
    end
end

-- Only a monster or an apostle can change which apostles stand beside a monster.
local function OnUnitMoved(playerID, unitID)
    if not AnyRiteActive() then
        return
    end
    local player = Players[playerID]
    local unit = player ~= nil and player:GetUnits():FindID(unitID) or nil
    if unit ~= nil and (m_MonsterNames[UnitTypeName(unit)] or CanConvert(unit)) then
        Guarded('ward', Rite.SyncWards)
    end
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start: every step is idempotent.
local function OnLoadScreenClose()
    for _, id in ipairs(TalrondeIDs()) do
        Guarded('load', Rite.ProcessTurn, id)
    end
    Guarded('ward', Rite.SyncWards)
end

local function CollectData()
    for row in GameInfo.CivilizationTraits() do
        if row.TraitType == CIV_TRAIT then
            m_TalrondeCivs[row.CivilizationType] = true
        end
    end
    for _, suffix in ipairs(ERA_STEPS) do
        local era = GameInfo.Eras['ERA_' .. suffix]
        if era ~= nil then
            table.insert(m_EraSteps, { ability = ERA_ABILITY_PREFIX .. suffix, index = era.Index })
        end
    end
    for _, name in ipairs(MONSTER_TYPES) do
        m_MonsterNames[name] = true
    end
    for _, name in ipairs(BOSS_TYPES) do
        m_MonsterNames[name] = true
        m_BossNames[name] = true
    end
    local project = GameInfo.Projects[PROJECT_TYPE]
    if project ~= nil then
        m_ProjectIndex = project.Index
    end
    -- The unlock tech lives in the SQL requirement row, so the AI gate follows it.
    for row in GameInfo.RequirementArguments() do
        if row.RequirementId == UNLOCK_REQUIREMENT and row.Name == 'TechnologyType' then
            m_UnlockTech = row.Value
        end
    end
    if NotificationTypes ~= nil then
        m_NotifyStart, m_NotifyEnd = NotificationTypes.USER_DEFINED_8, NotificationTypes.USER_DEFINED_9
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
Register(Events, 'CityProjectCompleted', OnProjectCompleted)
Register(Events, 'UnitKilledInCombat', OnUnitKilledInCombat)
Register(Events, 'UnitAddedToMap', OnUnitAddedToMap)
Register(Events, 'UnitMoved', OnUnitMoved)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Log('script loaded')

return Rite
