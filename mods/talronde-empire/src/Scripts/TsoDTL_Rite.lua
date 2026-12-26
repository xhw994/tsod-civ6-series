-- Talronde Rite (Gameplay): the Coming-of-Age Ceremony state machine (docs/impl-plan.md section 3.4).
-- RITE_STATE is 0 idle, 1 blackout (waves, then Boss phases), 2 done. Every counter and the Boss id are player properties, so a load only completes unfinished steps.
-- FACTION and ERA_SOURCE are the two central switches. The units, abilities and reward modifiers are in Core/TsoDTL_Rite.sql.

include('TsoDTL_Lib')
local T = TsoDTL
local Log, Guarded, Register, Attempt = T.Kit('Rite')
local GetNum, IsTalronde, UnitTypeName = T.GetNum, T.IsTalronde, T.UnitTypeName

local ENYA_LEADER = 'LEADER_TSOD_TALRONDE_ENYA'
local PROJECT_TYPE = 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE'
local UNLOCK_REQUIREMENT = 'REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH'
local PROMOTION_CONVERSION = 'PROMOTION_HEATHEN_CONVERSION'
local MONSTER_TYPES = { 'UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN', 'UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION' }
local BOSS_TYPES = { 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_1', 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_2', 'UNIT_TSOD_TALRONDE_DERANGED_DRAGON_3' }
local ABILITY_ORDEAL = 'ABILITY_TSOD_TALRONDE_ORDEAL'
local ABILITY_WARD = 'ABILITY_TSOD_TALRONDE_ORDEAL_WARD'
local ERA_ABILITY_PREFIX = 'ABILITY_TSOD_TALRONDE_ORDEAL_ERA_'
local SCENE_START, SCENE_END = 'TSOD_TALRONDE_RITE_START', 'TSOD_TALRONDE_RITE_END'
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
local ERA_SCORE = 4                  -- era score at the start and again at the end, the amount of an official first-unique-building moment (the popup texts name it)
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
local KEY_SCORE_START = 'TSOD_TALRONDE_RITE_MOMENT_START'      -- player: 1 once the era score of the start was given
local KEY_SCORE_END = 'TSOD_TALRONDE_RITE_MOMENT_END'          -- player: 1 once the era score of the end was given
local KEY_NOTICE_END = 'TSOD_TALRONDE_RITE_NOTICE_END'         -- player: 1 until the end notification is sent at a turn start
local KEY_UNIT_RITE = 'TSOD_TALRONDE_RITE_UNIT'                -- unit: the Talronde player whose ceremony it belongs to
local KEY_UNIT_WARD = 'TSOD_TALRONDE_RITE_WARD'                -- unit: 1 on an apostle whose conversion the script stopped, until it is seen back on
local KEY_UNIT_REFUND = 'TSOD_TALRONDE_RITE_REFUND_TURN'       -- unit: turn an apostle was last given a spread charge back
local KEY_FACTION_PLAYER = 'TSOD_TALRONDE_RITE_FACTION'        -- game: player id of the dedicated faction

local Rite = {}
local m_Kind = {}                     -- monster unit type -> 'WAVE' or 'BOSS'
local m_Killed = {}                   -- unit id -> true once the engine reported its death
local m_NotifyFailed = {}             -- player and message tag whose failed send has been logged
local m_UnlockTech = nil
local m_NotifyStart = NotificationTypes ~= nil and NotificationTypes.USER_DEFINED_8 or nil
local m_NotifyEnd = NotificationTypes ~= nil and NotificationTypes.USER_DEFINED_9 or nil

local function IsEnya(playerID)
    return T.HasLeader(playerID, ENYA_LEADER)
end

-- The first Talronde player whose ceremony runs, nil when none does.
local function ActiveRite()
    for _, id in ipairs(T.MajorIDs(IsTalronde)) do
        if GetNum(Players[id], KEY_RITE_STATE) == 1 then return id end
    end
    return nil
end

-- ---------------------------------------------------------------- Monster owner

-- The id of a player given as id or as object, nil unless the player exists and lives. The Free Cities player may count as dead while it holds no city.
local function LiveID(value, mayBeDead)
    if type(value) == 'table' then value = value.GetID ~= nil and value:GetID() or nil end
    local player = type(value) == 'number' and Players[value] or nil
    return player ~= nil and (mayBeDead or player:IsAlive()) and value or nil
end

local function OwnerOfKind(kind)
    if kind == 'FREE_CITY' then return LiveID(T.Try(nil, PlayerManager.GetFreeCitiesPlayerID), true) end
    if kind == 'DEDICATED' then return LiveID(Game:GetProperty(KEY_FACTION_PLAYER)) end
    local ids = T.Try(nil, PlayerManager.GetAliveBarbarianIDs)
    for _, value in ipairs(type(ids) == 'table' and ids or {}) do
        local id = LiveID(value)
        if id ~= nil then return id end
    end
    return nil
end

-- The player that owns the monsters and the kind that was found; nil when no candidate lives.
local function MonsterOwner()
    for _, kind in ipairs(FACTION_ORDER[FACTION] or FACTION_ORDER.BARBARIAN) do
        local id = OwnerOfKind(kind)
        if id ~= nil then return id, kind end
    end
    return nil
end

-- The engine reuses unit ids: a dead monster's id can belong to a camp's Slinger a few turns later, so the type is checked too.
local function FindMonster(id)
    local ownerID = MonsterOwner()
    local unit = ownerID ~= nil and id ~= 0 and T.Try(nil, T.FindUnit, ownerID, id) or nil
    return unit ~= nil and m_Kind[UnitTypeName(unit)] and unit or nil
end

-- A unit counts as gone when the engine reported its death or it no longer exists. Without a monster owner nothing can be judged, so it counts as standing.
local function Standing(id)
    return id ~= 0 and not m_Killed[id] and (MonsterOwner() == nil or FindMonster(id) ~= nil)
end

-- Ordeal flag and the era steps up to the current era.
local function SyncUnit(unit, riteID)
    T.SetAbility(unit, ABILITY_ORDEAL, 1)
    T.SyncEraSteps(unit, ERA_ABILITY_PREFIX, T.EraIndex(ERA_SOURCE, riteID))
end

local function SafeSync(unit, riteID)
    Attempt('ability sync failed for unit ' .. unit:GetID(), SyncUnit, unit, riteID)
end

-- ---------------------------------------------------------------- Monster lists

local function ReadIds(player)
    local ids = {}
    for id in T.GetText(player, KEY_UNITS):gmatch('%d+') do table.insert(ids, tonumber(id)) end
    return ids
end

local function WriteIds(player, ids)
    T.SetIfChanged(player, KEY_UNITS, table.concat(ids, ','))
end

-- The wave monsters and the Boss, whose id is 0 while none stands.
local function AllIds(player)
    local ids = ReadIds(player)
    table.insert(ids, GetNum(player, KEY_RITE_BOSS))
    return ids
end

-- The number of wave monsters still standing; the stored list drops the others.
local function CountStandingWave(player)
    local live = {}
    for _, id in ipairs(ReadIds(player)) do
        if Standing(id) then table.insert(live, id) end
    end
    WriteIds(player, live)
    return #live
end

-- ---------------------------------------------------------------- Spawning

-- Free land at this distance from the city that belongs to nobody or to the ceremony's player.
local function SpawnPlots(city, minRing, maxRing, riteID)
    local list = {}
    local x, y = city:GetX(), city:GetY()
    for _, plot in ipairs(T.PlotsInRange(x, y, maxRing)) do
        local distance, owner = Map.GetPlotDistance(x, y, plot:GetX(), plot:GetY()), plot:GetOwner()
        if distance >= minRing and distance <= maxRing and (owner == -1 or owner == riteID) and T.IsFreeLand(plot) then table.insert(list, plot) end
    end
    return list
end

local function CreateAt(ownerID, typeName, x, y)
    local unit = T.Try(nil, T.CreateUnitAt, ownerID, typeName, x, y)
    if unit ~= nil then m_Killed[unit:GetID()] = nil end      -- a reused id must not inherit the death of the unit that had it before
    return unit
end

-- A new unit of the monster owner on a free tile near the city; nil when no tile takes it.
local function PlaceNear(ownerID, riteID, typeName, city)
    local plots = SpawnPlots(city, SPAWN_RING_MIN, SPAWN_RING_MAX, riteID)
    if #plots == 0 then plots = SpawnPlots(city, 1, SPAWN_RING_WIDE, riteID) end
    while #plots > 0 do
        local plot = table.remove(plots, Game.GetRandNum(#plots, 'TsoDTL rite spawn') + 1)
        local unit = CreateAt(ownerID, typeName, plot:GetX(), plot:GetY())
        if unit ~= nil then
            unit:SetProperty(KEY_UNIT_RITE, riteID)
            SafeSync(unit, riteID)
            return unit
        end
    end
    return nil
end

-- One wave: WAVE_SIZE monsters spread over the cities, alternating the two types. The wave counts once at least one monster stands.
local function SpawnWave(playerID)
    local player, ownerID = Players[playerID], MonsterOwner()
    local anchors = T.CapitalFirst(player)
    if ownerID == nil or #anchors == 0 then
        Log('player ' .. playerID .. ': no monster owner or no city, the wave waits')
        return
    end
    local wave, ids, made = GetNum(player, KEY_RITE_WAVE), ReadIds(player), 0
    for k = 1, WAVE_SIZE do
        local unit = PlaceNear(ownerID, playerID, MONSTER_TYPES[(wave + k) % #MONSTER_TYPES + 1], anchors[(k - 1) % #anchors + 1])
        if unit ~= nil then
            table.insert(ids, unit:GetID())
            made = made + 1
        end
    end
    if made == 0 then
        Log('player ' .. playerID .. ': no free tile for wave ' .. (wave + 1) .. ', it waits')
        return
    end
    WriteIds(player, ids)
    player:SetProperty(KEY_RITE_WAVE, wave + 1)
    player:SetProperty(KEY_WAVE_TURN, Game.GetCurrentGameTurn())
    Log('player ' .. playerID .. ' wave ' .. (wave + 1) .. ': ' .. made .. ' monsters')
end

local function SpawnBoss(playerID, phase)
    local player, ownerID = Players[playerID], MonsterOwner()
    local capital = T.FindCapital(player)
    if ownerID == nil or capital == nil then
        Log('player ' .. playerID .. ': no monster owner or no city, Boss phase ' .. phase .. ' waits')
        return
    end
    local unit = PlaceNear(ownerID, playerID, BOSS_TYPES[phase], capital)
    if unit == nil then
        Log('player ' .. playerID .. ': no free tile for Boss phase ' .. phase .. ', it waits')
        return
    end
    player:SetProperty(KEY_RITE_BOSS, unit:GetID())
    player:SetProperty(KEY_PHASE, phase)
    Log('player ' .. playerID .. ' Boss phase ' .. phase .. ' arrives as unit ' .. unit:GetID())
end

-- ---------------------------------------------------------------- Apostles

local function CanConvert(unit)
    local promotion, row = GameInfo.UnitPromotions[PROMOTION_CONVERSION], GameInfo.Units[unit:GetType()]
    return promotion ~= nil and row ~= nil and row.PromotionClass == promotion.PromotionClass
        and T.Try(false, function() return unit:GetExperience():HasPromotion(promotion.Index) end) == true
end

local function SpreadCharges(unit)
    return tonumber(T.Try(0, function() return unit:GetReligion():GetSpreadCharges() end)) or 0
end

-- One conversion can take several monsters, so nothing more is returned while a candidate already carries this turn's stamp.
-- Among the apostles beside the converted plot, the one with the fewest charges is taken as the one that paid.
local function RefundCharge(converterID, x, y)
    local player, turn = Players[converterID], Game.GetCurrentGameTurn()
    if player == nil then return end
    local pick, charges = nil, nil
    for _, unit in player:GetUnits():Members() do
        if CanConvert(unit) and Map.GetPlotDistance(x, y, unit:GetX(), unit:GetY()) <= 1 then
            if unit:GetProperty(KEY_UNIT_REFUND) == turn then return end
            local have = SpreadCharges(unit)
            if pick == nil or have < charges then pick, charges = unit, have end
        end
    end
    if pick == nil then
        Log('player ' .. converterID .. ': no apostle beside ' .. x .. ',' .. y .. ', no spread charge returned')
    elseif Guarded('player ' .. converterID .. ': returning a spread charge to unit ' .. pick:GetID(),
            function() pick:GetReligion():ChangeSpreadCharges(1) end) then
        pick:SetProperty(KEY_UNIT_REFUND, turn)
        Log('player ' .. converterID .. ': spread charge returned to unit ' .. pick:GetID() .. ', charges ' .. charges .. ' -> ' .. SpreadCharges(pick))
    end
end

-- Detaching the ability may leave the conversion flag off, so it is set back and the unit is checked again at later syncs until it reads on.
local function RestoreConversion(unit)
    local religion = unit:GetReligion()
    if religion:IsConvertsBarbarians() then
        unit:SetProperty(KEY_UNIT_WARD, 0)
    else
        religion:SetConvertsBarbarians(true)
        Log('apostle ' .. unit:GetID() .. ' of player ' .. unit:GetOwner() .. ' can convert barbarians again')
    end
end

local function SetWard(unit, on)
    T.SetAbility(unit, ABILITY_WARD, on)
    if on then
        T.SetIfChanged(unit, KEY_UNIT_WARD, 1)
    elseif unit:GetProperty(KEY_UNIT_WARD) == 1 then
        Guarded('restoring conversion of unit ' .. unit:GetID(), RestoreConversion, unit)
    end
end

-- The monsters and Boss phases still standing; none once no ceremony runs.
local function StandingMonsters()
    local list, ownerID = {}, MonsterOwner()
    if ownerID == nil or ActiveRite() == nil then return list end
    for _, unit in Players[ownerID]:GetUnits():Members() do
        if m_Kind[UnitTypeName(unit)] and not m_Killed[unit:GetID()] then table.insert(list, unit) end
    end
    return list
end

local function Beside(unit, others)
    for _, other in ipairs(others) do
        if T.Distance(unit, other) <= 1 then return true end
    end
    return false
end

-- Target state only, so it can run after any event: every apostle carries the ward exactly while it stands beside a monster.
local function SyncWards()
    local monsters = StandingMonsters()
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do
        for _, unit in player:GetUnits():Members() do
            if CanConvert(unit) then SetWard(unit, Beside(unit, monsters)) end
        end
    end
end

-- ---------------------------------------------------------------- Taking back converted units

-- A monster or Boss owned by anyone but the monster owner was converted: it is replaced on the monster side with the same health.
local function TakeBack(unit, ownerID)
    local typeName, x, y, damage, converterID = UnitTypeName(unit), unit:GetX(), unit:GetY(), unit:GetDamage(), unit:GetOwner()
    local riteID = unit:GetProperty(KEY_UNIT_RITE) or ActiveRite()
    if riteID == nil then return end
    local player, isBoss = Players[riteID], m_Kind[typeName] == 'BOSS'
    UnitManager.Kill(unit)
    RefundCharge(converterID, x, y)
    local fresh = CreateAt(ownerID, typeName, x, y) or PlaceNear(ownerID, riteID, typeName, T.FindCapital(player))
    if fresh == nil then
        Log('player ' .. riteID .. ': a converted ' .. typeName .. ' could not be replaced')
        if isBoss then player:SetProperty(KEY_RITE_BOSS, 0) end
        return
    end
    fresh:SetProperty(KEY_UNIT_RITE, riteID)
    fresh:SetDamage(damage)
    SafeSync(fresh, riteID)
    if isBoss then
        player:SetProperty(KEY_RITE_BOSS, fresh:GetID())
    else
        local ids = ReadIds(player)
        table.insert(ids, fresh:GetID())
        WriteIds(player, ids)
    end
    Log('player ' .. riteID .. ': a converted ' .. typeName .. ' was taken back as unit ' .. fresh:GetID())
end

-- Takes back every monster held by a major player that is not the monster owner.
local function ReclaimAll()
    local ownerID = MonsterOwner()
    for _, player in ipairs(ownerID ~= nil and PlayerManager.GetAliveMajors() or {}) do
        local found = {}
        for _, unit in player:GetUnits():Members() do
            if player:GetID() ~= ownerID and m_Kind[UnitTypeName(unit)] then table.insert(found, unit) end
        end
        for _, unit in ipairs(found) do TakeBack(unit, ownerID) end
    end
end

-- ---------------------------------------------------------------- Scenes, notifications, era score, reward

local function NoticeCount(playerID)
    return T.Try(nil, function() return #NotificationManager.GetList(playerID) end)
end

-- The list size before and after is logged: a notification the engine swallowed shows as no growth.
-- False when a human player did not get it (no slot, or the send raised); true otherwise. A send that keeps raising is logged once.
local function Notify(playerID, notifyType, messageTag, summaryTag, x, y)
    if not Players[playerID]:IsHuman() then return true end
    if notifyType == nil then return false end
    local before, key = NoticeCount(playerID), playerID .. ':' .. messageTag
    local ok, err = pcall(function()
        NotificationManager.SendNotification(playerID, notifyType, Locale.Lookup(messageTag), Locale.Lookup(summaryTag), x, y)
    end)
    if ok then
        Log('notification ' .. messageTag .. ' sent to player ' .. playerID .. ', list ' .. tostring(before) .. ' -> ' .. tostring(NoticeCount(playerID)))
    elseif not m_NotifyFailed[key] then
        m_NotifyFailed[key] = true
        Log('notification failed: ' .. messageTag .. ' to player ' .. playerID .. ': ' .. tostring(err))
    end
    return ok
end

-- The official event popup with the scene's picture; a row of EventPopupData in Core/TsoDTL_Rite.sql names its texts.
local function ShowScene(playerID, scene)
    if not Players[playerID]:IsHuman() then return end
    if Guarded('scene ' .. scene, function() ReportingEvents.Send('EVENT_POPUP_REQUEST', { ForPlayer = playerID, EventKey = scene }) end) then
        Log('scene ' .. scene .. ' requested for player ' .. playerID)
    end
end

-- key marks the score as given, so a retry after a failed call or a load gives it once.
local function GrantEraScore(player, key)
    if GetNum(player, key) == 1 then return end
    if Guarded('era score', function() Game.GetEras():ChangePlayerEraScore(player:GetID(), ERA_SCORE) end) then
        player:SetProperty(key, 1)
        Log('player ' .. player:GetID() .. ' receives ' .. ERA_SCORE .. ' era score')
    end
end

-- Reward percent for a sacrifice: SACRIFICE_YIELD_PER_EGG per egg, capped at SACRIFICE_CAP and at what the bit modifiers can add up to.
local function RewardPercent(sacrificed)
    local limit = 0
    for _, bit in ipairs(AWAKENING_BITS) do limit = limit + bit end
    return math.max(0, math.min(math.floor(sacrificed * SACRIFICE_YIELD_PER_EGG_PCT / 100), SACRIFICE_CAP, limit))
end

-- The permanent end-game burst: one modifier per set bit of the percent, for each yield. A modifier cannot be detached, so the guard property is written first and the attach runs once.
function Rite.ApplyAwakening(playerID)
    local player = Players[playerID]
    if player:GetProperty(KEY_AWAKENED) ~= nil then return end
    local percent, attached = RewardPercent(GetNum(player, KEY_RITE_SACRIFICE)), 0
    player:SetProperty(KEY_AWAKENED, percent)
    for _, yield in ipairs(AWAKENING_YIELDS) do
        for _, bit in ipairs(AWAKENING_BITS) do
            if T.HasBit(percent, bit) and Guarded('player ' .. playerID .. ': attaching ' .. yield .. ' ' .. bit,
                    function() player:AttachModifierByID(AWAKENING_PREFIX .. yield .. '_' .. bit) end) then
                attached = attached + 1
            end
        end
    end
    Log('player ' .. playerID .. ' reward +' .. percent .. ' percent production and science, ' .. attached .. ' modifiers')
end

-- Completes whatever a state has promised and a failed step or a load left open; every step has its own guard.
local function Resume(playerID)
    local player = Players[playerID]
    local state = GetNum(player, KEY_RITE_STATE)
    if state >= 1 then GrantEraScore(player, KEY_SCORE_START) end
    if state == 2 then
        Rite.ApplyAwakening(playerID)
        GrantEraScore(player, KEY_SCORE_END)
    end
end

-- ---------------------------------------------------------------- Start and end

function Rite.CanStart(playerID)
    local player = Players[playerID]
    if not IsTalronde(playerID) then return false, 'not a Talronde player' end
    if IsEnya(playerID) then return false, 'Enya does not hold the ceremony' end
    if GetNum(player, KEY_RITE_STATE) ~= 0 then return false, 'the ceremony already ran' end
    if MonsterOwner() == nil then return false, 'no player can own the monsters' end
    if T.FindCapital(player) == nil then return false, 'no city' end
    return true, nil
end

-- The fixed order of docs/impl-plan.md section 3.4: sacrifice, state first, then the era score, the notification, the scene and the first wave.
-- D6 default: only the stock is sacrificed, no population is removed.
function Rite.Start(playerID)
    local ok, reason = Rite.CanStart(playerID)
    if not ok then
        Log('player ' .. tostring(playerID) .. ' cannot start: ' .. reason)
        return false
    end
    local player = Players[playerID]
    local eggs = GetNum(player, KEY_EGGS)
    player:SetProperty(KEY_RITE_SACRIFICE, eggs)
    player:SetProperty(KEY_EGGS, 0)
    player:SetProperty(KEY_RITE_STATE, 1)
    player:SetProperty(KEY_RITE_WAVE, 0)
    player:SetProperty(KEY_PHASE, 0)
    player:SetProperty(KEY_RITE_BOSS, 0)
    player:SetProperty(KEY_UNITS, '')
    player:SetProperty(KEY_WAVE_TURN, nil)
    local ownerID, kind = MonsterOwner()
    Log('player ' .. playerID .. ' starts the ceremony, sacrificed ' .. eggs .. ' eggs, monsters belong to player ' .. ownerID .. ' (' .. kind .. ')')
    Resume(playerID)
    local capital = T.FindCapital(player)
    Notify(playerID, m_NotifyStart, 'LOC_TSOD_TALRONDE_RITE_START_MESSAGE', 'LOC_TSOD_TALRONDE_RITE_START_SUMMARY', capital:GetX(), capital:GetY())
    ShowScene(playerID, SCENE_START)
    Guarded('first wave', SpawnWave, playerID)
    return true
end

-- The last Boss phase fell: the blackout lifts, the era score and the reward follow, the notification and the scene are queued for the next turn start, and the stored state keeps them from repeating.
function Rite.Finish(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 1 then return false end
    player:SetProperty(KEY_RITE_STATE, 2)
    player:SetProperty(KEY_RITE_BOSS, 0)
    WriteIds(player, {})
    player:SetProperty(KEY_NOTICE_END, 1)
    Log('player ' .. playerID .. ' ends the ceremony')
    Resume(playerID)
    SyncWards()
    return true
end

-- Runs at a turn start: a slot 9 notification sent from inside the Boss-kill event was not seen in the list (docs/test-log.md round 8).
-- The flag stays until the send goes through, so without a capital or after a failed send the next turn start tries again.
local function DeliverEndNotice(playerID)
    local player = Players[playerID]
    local capital = T.FindCapital(player)
    if GetNum(player, KEY_NOTICE_END) == 1 and capital ~= nil and Notify(playerID, m_NotifyEnd, 'LOC_TSOD_TALRONDE_RITE_END_MESSAGE',
            'LOC_TSOD_TALRONDE_RITE_END_SUMMARY', capital:GetX(), capital:GetY()) then
        player:SetProperty(KEY_NOTICE_END, 0)
        ShowScene(playerID, SCENE_END)
    end
end

-- ---------------------------------------------------------------- Progress

-- Moves the ceremony on when units fell: the next Boss phase, the Boss after the last wave, or the end. Safe to repeat.
local function Advance(playerID)
    local player = Players[playerID]
    if GetNum(player, KEY_RITE_STATE) ~= 1 then return end
    local phase, bossID = GetNum(player, KEY_PHASE), GetNum(player, KEY_RITE_BOSS)
    if phase == 0 then
        if GetNum(player, KEY_RITE_WAVE) >= WAVE_COUNT and CountStandingWave(player) == 0 then SpawnBoss(playerID, 1) end
    elseif bossID == 0 then
        SpawnBoss(playerID, phase)
    elseif not Standing(bossID) then
        if phase >= math.max(1, math.min(BOSS_PHASES, #BOSS_TYPES)) then Rite.Finish(playerID) else SpawnBoss(playerID, phase + 1) end
    end
end

local function WaveDue(player, turn)
    local wave, last = GetNum(player, KEY_RITE_WAVE), player:GetProperty(KEY_WAVE_TURN)
    return wave < WAVE_COUNT and (wave == 0 or last == nil or turn - last >= T.Scale(WAVE_INTERVAL))
end

local function HealBoss(player)
    local boss = FindMonster(GetNum(player, KEY_RITE_BOSS))
    if boss ~= nil and not m_Killed[boss:GetID()] then boss:SetDamage(math.max(0, boss:GetDamage() - BOSS_HEAL)) end
end

-- D14 default: an AI Talronde starts when the unlock tech is known, its stock holds AI_MIN_EGGS and its dragon army holds AI_MIN_DRAGONS. Enya never starts.
function Rite.AiReady(playerID)
    local player = Players[playerID]
    return not player:IsHuman() and (m_UnlockTech == nil or T.HasTech(player, m_UnlockTech))
        and GetNum(player, KEY_EGGS) >= AI_MIN_EGGS and GetNum(player, KEY_DRAGON_COUNT) >= AI_MIN_DRAGONS
end

-- One turn start of one Talronde player.
local function ProcessTurn(playerID)
    local player, turn = Players[playerID], Game.GetCurrentGameTurn()
    if not IsTalronde(playerID) or not T.OncePerTurn(player, KEY_TURN_DONE) then return end
    if GetNum(player, KEY_RITE_STATE) == 0 then
        if not IsEnya(playerID) and Rite.AiReady(playerID) then Rite.Start(playerID) end
        return
    end
    Resume(playerID)
    if GetNum(player, KEY_RITE_STATE) == 1 then
        ReclaimAll()
        Advance(playerID)
    end
    if GetNum(player, KEY_RITE_STATE) ~= 1 then
        DeliverEndNotice(playerID)
        return
    end
    if WaveDue(player, turn) then SpawnWave(playerID) end
    HealBoss(player)
    for _, id in ipairs(AllIds(player)) do
        local unit = Standing(id) and FindMonster(id) or nil
        if unit ~= nil then SafeSync(unit, playerID) end
    end
    Log('turn ' .. turn .. ' player ' .. playerID .. ': wave ' .. GetNum(player, KEY_RITE_WAVE) .. ', phase ' .. GetNum(player, KEY_PHASE)
        .. ', standing wave ' .. CountStandingWave(player) .. ', Boss ' .. GetNum(player, KEY_RITE_BOSS))
end

-- ---------------------------------------------------------------- Events

local function OnPlayerTurnStarted(playerID)
    Guarded('turn start', ProcessTurn, playerID)
    Guarded('ward', SyncWards)
end

local function OnProjectCompleted(playerID, cityID, projectIndex, buildingIndex, x, y, cancelled)
    local project = GameInfo.Projects[PROJECT_TYPE]
    if not cancelled and project ~= nil and project.Index == projectIndex then Guarded('project completion', Rite.Start, playerID) end
end

-- A killed monster or Boss moves the ceremony on at once; the next turn start repeats the check if the event was missed.
local function OnUnitKilledInCombat(killedPlayerID, killedUnitID)
    local ownerID = MonsterOwner()
    if ownerID == nil or killedPlayerID ~= ownerID then return end
    for _, playerID in ipairs(T.MajorIDs(IsTalronde)) do
        local running = GetNum(Players[playerID], KEY_RITE_STATE) == 1
        for _, id in ipairs(running and AllIds(Players[playerID]) or {}) do
            if id == killedUnitID then
                m_Killed[id] = true
                Guarded('kill', Advance, playerID)
                Guarded('ward', SyncWards)
                break
            end
        end
    end
end

-- Only a monster or an apostle can change which apostles stand beside a monster.
local function OnUnitAddedToMap(playerID, unitID)
    local ownerID = MonsterOwner()
    local unit = ownerID ~= nil and ActiveRite() ~= nil and T.FindUnit(playerID, unitID) or nil
    if unit == nil then return end
    local monster = m_Kind[UnitTypeName(unit)]        -- read before a take-back removes the unit
    if monster and playerID ~= ownerID then Guarded('take back', TakeBack, unit, ownerID) end
    if monster or CanConvert(unit) then Guarded('ward', SyncWards) end
end

local function OnUnitMoved(playerID, unitID)
    local unit = ActiveRite() ~= nil and T.FindUnit(playerID, unitID) or nil
    if unit ~= nil and (m_Kind[UnitTypeName(unit)] or CanConvert(unit)) then Guarded('ward', SyncWards) end
end

-- Turn 1 starts before gameplay scripts listen, and a loaded game may have missed a turn start: every step is idempotent.
local function OnLoadScreenClose()
    for _, id in ipairs(T.MajorIDs(IsTalronde)) do Guarded('load', ProcessTurn, id) end
    Guarded('ward', SyncWards)
end

for _, name in ipairs(MONSTER_TYPES) do m_Kind[name] = 'WAVE' end
for _, name in ipairs(BOSS_TYPES) do m_Kind[name] = 'BOSS' end
-- The unlock tech lives in the SQL requirement row, so the AI gate follows it.
for row in GameInfo.RequirementArguments() do
    if row.RequirementId == UNLOCK_REQUIREMENT and row.Name == 'TechnologyType' then m_UnlockTech = row.Value end
end

Register(GameEvents, 'PlayerTurnStarted', OnPlayerTurnStarted)
Register(Events, 'CityProjectCompleted', OnProjectCompleted)
Register(Events, 'UnitKilledInCombat', OnUnitKilledInCombat)
Register(Events, 'UnitAddedToMap', OnUnitAddedToMap)
Register(Events, 'UnitMoved', OnUnitMoved)
Register(Events, 'LoadScreenClose', OnLoadScreenClose)
Log('script loaded')

return Rite
