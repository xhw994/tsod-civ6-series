-- WP7 Commands (Gameplay): runs the Silver unit commands that the UI sends with EXECUTE_SCRIPT, owns the crash transaction and the Elder War Cry.
-- The tower is built by TsoDSE_Watchtower; the temple state goes through ExposedMembers.TsoDSE_StarTemple (WP6).

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local TEMPLE_UNIT = 'UNIT_TSOD_SILVER_STAR_TEMPLE'
local WARCRY_ABILITY = 'ABILITY_TSOD_SILVER_ELDER_WARCRY'
local EVENT_BUILD = 'TSOD_SILVER_BUILD_WATCHTOWER'
local EVENT_CRASH = 'TSOD_SILVER_CRASH_TEMPLE'
local EVENT_TERMINATED = 'TSOD_SILVER_TEMPLE_TERMINATED'   -- fallback hook when the StarTemple module is not reachable

-- Saved state: the unit lock, the player-wide marker that outlives the handler, and the War Cry end turn.
local KEY_LOCK = 'TSOD_SILVER_CRASH_IN_PROGRESS'
local KEY_TXN = 'TSOD_SILVER_CRASH_TXN'
local KEY_UNTIL = 'TSOD_SILVER_WARCRY_UNTIL'

local CRASH_RANGE = 1
local WARCRY_TURNS = 10           -- at standard speed
local DEFAULT_SLOTS = 64
local MILITARY_FORMATIONS = { FORMATION_CLASS_LAND_COMBAT = true, FORMATION_CLASS_NAVAL = true, FORMATION_CLASS_AIR = true }

local Commands = {}
local tSilverCivs = {}
local tMilitaryTypes = {}         -- [unit type index] = true
local iTempleType = -1
local hNotify = nil

local function Log(sText)
    print('[TsoDSE] Commands: ' .. sText)
end

local function CollectSilverCivs()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            tSilverCivs[tRow.CivilizationType] = true
        end
    end
end

local function IsSilverPlayer(iPlayer)
    local pPlayer = Players[iPlayer]
    local pConfig = PlayerConfigurations[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

local function FindUnit(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return nil
    end
    return pPlayer:GetUnits():FindID(iUnit)
end

local function PlayerSlots()
    if GameDefines ~= nil and GameDefines.MAX_PLAYERS ~= nil then
        return GameDefines.MAX_PLAYERS
    end
    return DEFAULT_SLOTS
end

-- ---------------------------------------------------------------- Elder War Cry

-- Standard speed is 10 turns; the other speeds scale with the cost multiplier of the game speed.
local function WarcryTurns()
    local iMultiplier = 100
    local bOk, tSpeed = pcall(function() return GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()] end)
    if bOk and tSpeed ~= nil and tSpeed.CostMultiplier ~= nil then
        iMultiplier = tSpeed.CostMultiplier
    end
    return math.max(1, math.floor(WARCRY_TURNS * iMultiplier / 100 + 0.5))
end

-- Abilities are granted by count: ensure 1 when wanted and 0 when not, so repeated calls and reloads change nothing.
local function SetWarcry(pUnit, bWanted)
    local pAbility = pUnit:GetAbility()
    local iCount = pAbility:GetAbilityCount(WARCRY_ABILITY)
    if bWanted and iCount < 1 then
        pAbility:ChangeAbilityCount(WARCRY_ABILITY, 1)
        return true
    elseif (not bWanted) and iCount > 0 then
        pAbility:ChangeAbilityCount(WARCRY_ABILITY, -iCount)
        return true
    end
    return false
end

local function WarcryActive(iPlayer)
    local pPlayer = Players[iPlayer]
    local iUntil = pPlayer ~= nil and pPlayer:GetProperty(KEY_UNTIL) or nil
    return iUntil ~= nil and Game.GetCurrentGameTurn() < iUntil
end

local function ApplyWarcry(iPlayer)
    local iChanged = 0
    for _, pUnit in Players[iPlayer]:GetUnits():Members() do
        if tMilitaryTypes[pUnit:GetType()] and SetWarcry(pUnit, true) then
            iChanged = iChanged + 1
        end
    end
    return iChanged
end

-- Units that changed hands while the cry lasted are cleared too, whichever player holds them now.
local function ClearWarcryEverywhere()
    local iChanged = 0
    for iOwner = 0, PlayerSlots() - 1 do
        local pOwner = Players[iOwner]
        if pOwner ~= nil and pOwner:GetUnits() ~= nil then
            for _, pUnit in pOwner:GetUnits():Members() do
                if SetWarcry(pUnit, false) then
                    iChanged = iChanged + 1
                end
            end
        end
    end
    return iChanged
end

local function NotifyWarcry(iPlayer, iTurns, iX, iY)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not pPlayer:IsHuman() or hNotify == nil then
        return
    end
    local bOk, sErr = pcall(function()
        NotificationManager.SendNotification(iPlayer, hNotify, Locale.Lookup('LOC_TSOD_SILVER_WARCRY_MESSAGE', iTurns), Locale.Lookup('LOC_TSOD_SILVER_WARCRY_SUMMARY'), iX, iY)
    end)
    if not bOk then
        Log('notification failed: ' .. tostring(sErr))
    end
end

-- The end turn is saved before any unit is touched, so a load in the middle rebuilds the same state.
local function StartWarcry(iPlayer, iX, iY)
    local iTurns = WarcryTurns()
    Players[iPlayer]:SetProperty(KEY_UNTIL, Game.GetCurrentGameTurn() + iTurns)
    local iChanged = ApplyWarcry(iPlayer)
    NotifyWarcry(iPlayer, iTurns, iX, iY)
    Log('Elder War Cry for player ' .. iPlayer .. ': ' .. iTurns .. ' turns, ' .. iChanged .. ' units')
end

local function OnUnitAdded(iPlayer, iUnit)
    if not WarcryActive(iPlayer) then
        return
    end
    local pUnit = FindUnit(iPlayer, iUnit)
    if pUnit ~= nil and tMilitaryTypes[pUnit:GetType()] then
        SetWarcry(pUnit, true)
    end
end

-- Per turn start: expire a finished cry, or re-attach it to units that lack it (after a load or a new unit).
local function OnPlayerTurn(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not IsSilverPlayer(iPlayer) then
        return
    end
    local iTxn = pPlayer:GetProperty(KEY_TXN)
    if iTxn ~= nil and FindUnit(iPlayer, iTxn) == nil then
        pPlayer:SetProperty(KEY_TXN, nil)
    end
    local iUntil = pPlayer:GetProperty(KEY_UNTIL)
    if iUntil == nil then
        return
    end
    if Game.GetCurrentGameTurn() >= iUntil then
        pPlayer:SetProperty(KEY_UNTIL, nil)
        Log('Elder War Cry of player ' .. iPlayer .. ' ended, cleared from ' .. ClearWarcryEverywhere() .. ' units')
    else
        ApplyWarcry(iPlayer)
    end
end

-- ---------------------------------------------------------------- crash

-- Every unit of every player within range, by id; the temple itself is kept apart so it goes last.
local function CollectVictims(iX, iY, iTempleOwner, iTempleId)
    local tVictims = {}
    for iOwner = 0, PlayerSlots() - 1 do
        local pOwner = Players[iOwner]
        local pUnits = pOwner ~= nil and pOwner:GetUnits() or nil
        if pUnits ~= nil then
            for _, pUnit in pUnits:Members() do
                local iUnitX, iUnitY = pUnit:GetX(), pUnit:GetY()
                local bOnMap = Map.GetPlot(iUnitX, iUnitY) ~= nil
                local bIsTemple = iOwner == iTempleOwner and pUnit:GetID() == iTempleId
                if bOnMap and not bIsTemple and Map.GetPlotDistance(iX, iY, iUnitX, iUnitY) <= CRASH_RANGE then
                    table.insert(tVictims, { owner = iOwner, id = pUnit:GetID() })
                end
            end
        end
    end
    return tVictims
end

local function NotifyTempleTerminated(iPlayer)
    local tTemple = ExposedMembers ~= nil and ExposedMembers.TsoDSE_StarTemple or nil
    if tTemple ~= nil and tTemple.OnTempleTerminated ~= nil then
        local bOk, sErr = pcall(tTemple.OnTempleTerminated, iPlayer, 'CRASH')
        if not bOk then
            Log('OnTempleTerminated failed: ' .. tostring(sErr))
        end
        return bOk
    end
    Log('TsoDSE_StarTemple is not reachable, raising GameEvents.' .. EVENT_TERMINATED)
    local bOk, sErr = pcall(function() GameEvents[EVENT_TERMINATED].Call(iPlayer, 'CRASH') end)
    if not bOk then
        Log('fallback event failed: ' .. tostring(sErr))
    end
    return bOk
end

local function TempleIsAlive(iPlayer, iUnit)
    local tTemple = ExposedMembers ~= nil and ExposedMembers.TsoDSE_StarTemple or nil
    if tTemple == nil or tTemple.IsAliveTemple == nil then
        return true
    end
    local bOk, bAlive = pcall(tTemple.IsAliveTemple, iPlayer, iUnit)
    return not (bOk and bAlive == false)
end

-- Rules are re-read here; nothing the UI sent is trusted except which unit asked.
-- Order: lock, collect, remove everyone else, remove the temple, tell the temple module, start the War Cry.
function Commands.Crash(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not IsSilverPlayer(iPlayer) then
        return false, 'NOT_SILVER'
    end
    local pTemple = iTempleType >= 0 and FindUnit(iPlayer, iUnit) or nil
    if pTemple == nil or pTemple:GetType() ~= iTempleType then
        return false, 'NO_TEMPLE'
    end
    if pPlayer:GetProperty(KEY_TXN) ~= nil or pTemple:GetProperty(KEY_LOCK) ~= nil then
        return false, 'BUSY'
    end
    if not TempleIsAlive(iPlayer, iUnit) then
        return false, 'NOT_ALIVE'
    end

    pPlayer:SetProperty(KEY_TXN, iUnit)
    pTemple:SetProperty(KEY_LOCK, 1)
    local iX, iY = pTemple:GetX(), pTemple:GetY()
    local tVictims = CollectVictims(iX, iY, iPlayer, iUnit)

    local iRemoved = 0
    for _, tVictim in ipairs(tVictims) do
        local pVictim = FindUnit(tVictim.owner, tVictim.id)
        if pVictim ~= nil then
            local bOk, sErr = pcall(function() UnitManager.Kill(pVictim) end)
            if bOk then
                iRemoved = iRemoved + 1
            else
                Log('could not remove unit ' .. tVictim.id .. ' of player ' .. tVictim.owner .. ': ' .. tostring(sErr))
            end
        end
    end

    local pLast = FindUnit(iPlayer, iUnit)
    if pLast ~= nil then
        pcall(function() UnitManager.Kill(pLast) end)
    end
    pLast = FindUnit(iPlayer, iUnit)
    if pLast ~= nil then
        pLast:SetProperty(KEY_LOCK, nil)
        pPlayer:SetProperty(KEY_TXN, nil)
        Log('the temple could not be removed, crash abandoned after removing ' .. iRemoved .. ' units')
        return false, 'KILL_FAILED'
    end

    NotifyTempleTerminated(iPlayer)
    StartWarcry(iPlayer, iX, iY)
    Log('player ' .. iPlayer .. ' crashed the temple at (' .. iX .. ',' .. iY .. '), removed ' .. iRemoved .. ' other units')
    return true
end

-- True from the start of a crash until the player's next turn; the temple module must not treat a removal in this window as an ordinary death.
function Commands.IsCrashing(iPlayer)
    local pPlayer = Players[iPlayer]
    return pPlayer ~= nil and pPlayer:GetProperty(KEY_TXN) ~= nil
end

function Commands.GetWarcryUntil(iPlayer)
    local pPlayer = Players[iPlayer]
    return pPlayer ~= nil and pPlayer:GetProperty(KEY_UNTIL) or nil
end

-- ---------------------------------------------------------------- command entry points

local function OnBuildWatchtower(iPlayer, iUnit, tParams)
    local tWatchtower = ExposedMembers ~= nil and ExposedMembers.TsoDSE_Watchtower or nil
    if tWatchtower == nil or tWatchtower.TryBuild == nil then
        Log('Watchtower module is not reachable')
        return false
    end
    local tClean = {}
    if tParams ~= nil and UnitCommandTypes ~= nil then
        tClean.X = tParams[UnitCommandTypes.PARAM_X]
        tClean.Y = tParams[UnitCommandTypes.PARAM_Y]
    end
    return tWatchtower.TryBuild(iPlayer, iUnit, tClean)
end

local function OnCrashTemple(iPlayer, iUnit, tParams)
    local bOk, sReason = Commands.Crash(iPlayer, iUnit)
    if not bOk then
        Log('crash refused for player ' .. tostring(iPlayer) .. ' unit ' .. tostring(iUnit) .. ': ' .. tostring(sReason))
    end
    return bOk
end

local function Subscribe(sName, fnAdd)
    local bOk, sErr = pcall(fnAdd)
    if not bOk then
        Log(sName .. ' not available: ' .. tostring(sErr))
    end
end

local function Initialize()
    CollectSilverCivs()
    local tTemple = GameInfo.Units[TEMPLE_UNIT]
    if tTemple ~= nil then
        iTempleType = tTemple.Index
    else
        Log(TEMPLE_UNIT .. ' is not in the database; the crash command stays refused')
    end
    for tRow in GameInfo.Units() do
        local bStrength = (tRow.Combat or 0) > 0 or (tRow.RangedCombat or 0) > 0 or (tRow.Bombard or 0) > 0
        if MILITARY_FORMATIONS[tRow.FormationClass] and bStrength then
            tMilitaryTypes[tRow.Index] = true
        end
    end
    if NotificationTypes ~= nil then
        hNotify = NotificationTypes.USER_DEFINED_6
    end

    Subscribe(EVENT_BUILD, function() GameEvents[EVENT_BUILD].Add(OnBuildWatchtower) end)
    Subscribe(EVENT_CRASH, function() GameEvents[EVENT_CRASH].Add(OnCrashTemple) end)
    Subscribe('UnitAddedToMap', function() Events.UnitAddedToMap.Add(OnUnitAdded) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurn) end)
    -- Second entry point after a load; the handler is safe to repeat.
    Subscribe('PlayerTurnActivated', function() Events.PlayerTurnActivated.Add(OnPlayerTurn) end)

    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Commands = Commands
    Log('module initialized')
end

Initialize()
