-- WP7 Commands (Gameplay): runs the Silver unit commands that the UI sends with EXECUTE_SCRIPT, owns the crash transaction and the Elder War Cry.
-- The crash (Commands.Crash) is a scripted one-tile blast: every unit within one tile goes, improvements and routes there are pillaged, districts are pillaged
-- and city defences and population are struck, with no fallout. The engine's own WMD strike cannot target its launcher's tile or the ring around it (game test 12-03).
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
local KEY_TXN_TURN = 'TSOD_SILVER_CRASH_TXN_TURN'
local KEY_UNTIL = 'TSOD_SILVER_WARCRY_UNTIL'
local KEY_TEMPLE_STATE = 'TSOD_SILVER_TEMPLE_STATE'
local KEY_TEMPLE_UNIT = 'TSOD_SILVER_TEMPLE_UNIT_ID'
local TEMPLE_ALIVE = 2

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

-- Clear captured units too, except when their current owner still has an active cry.
local function ClearInactiveWarcries()
    local iChanged = 0
    for iOwner = 0, PlayerSlots() - 1 do
        local pOwner = Players[iOwner]
        -- Unused player slots answer GetUnits() with nil but crash the engine on GetProperty, so ask for the units first.
        local pUnits = pOwner ~= nil and pOwner:GetUnits() or nil
        if pUnits ~= nil and not WarcryActive(iOwner) then
            for _, pUnit in pUnits:Members() do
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

-- Rules are re-read here; nothing the UI sent is trusted except which unit asked. Returns the temple and the player, or false and a reason.
local function ValidateCrash(iPlayer, iUnit)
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
    return pTemple, pPlayer
end

-- The blast on one tile: improvement and route pillaged, district pillaged (a city centre loses its defences and half its population instead).
-- Each step is tried alone, so one API that is missing does not stop the rest.
local function BlastPlot(pPlot, tCount)
    local function Try(sName, fn)
        local bOk, sErr = pcall(fn)
        if bOk then
            tCount[sName] = (tCount[sName] or 0) + 1
        else
            Log('blast step ' .. sName .. ' failed at (' .. pPlot:GetX() .. ',' .. pPlot:GetY() .. '): ' .. tostring(sErr))
        end
    end
    local iImprovement = pPlot:GetImprovementType()
    if iImprovement ~= nil and iImprovement >= 0 and not pPlot:IsImprovementPillaged() then
        Try('improvements', function() ImprovementBuilder.SetImprovementPillaged(pPlot, true) end)
    end
    if pPlot:GetRouteType() ~= nil and pPlot:GetRouteType() >= 0 and not pPlot:IsRoutePillaged() then
        Try('routes', function() RouteBuilder.SetRoutePillaged(pPlot, true) end)
    end
    local pDistrict = pPlot:GetDistrictType() >= 0 and CityManager.GetDistrictAt(pPlot:GetX(), pPlot:GetY()) or nil
    if pDistrict ~= nil then
        local pCity = pDistrict:GetCity()
        if pPlot:IsCity() and pCity ~= nil then
            Try('cityDefences', function()
                pDistrict:SetDamage(DefenseTypes.DISTRICT_GARRISON, pDistrict:GetMaxDamage(DefenseTypes.DISTRICT_GARRISON))
                if pDistrict:GetMaxDamage(DefenseTypes.DISTRICT_OUTER) > 0 then
                    pDistrict:SetDamage(DefenseTypes.DISTRICT_OUTER, pDistrict:GetMaxDamage(DefenseTypes.DISTRICT_OUTER))
                end
            end)
            local iPop = pCity:GetPopulation()
            if iPop > 1 then
                Try('population', function() pCity:ChangePopulation(-math.floor(iPop / 2)) end)
            end
        elseif not pDistrict:IsPillaged() then
            Try('districts', function() pDistrict:SetPillaged(true) end)
        end
    end
end

local function BlastArea(iX, iY)
    local tCount = {}
    for dx = -CRASH_RANGE, CRASH_RANGE do
        for dy = -CRASH_RANGE, CRASH_RANGE do
            local pPlot = Map.GetPlotXYWithRangeCheck(iX, iY, dx, dy, CRASH_RANGE)
            if pPlot ~= nil then
                BlastPlot(pPlot, tCount)
            end
        end
    end
    return tCount
end

-- Last steps of every crash: the temple goes, the temple module and the War Cry are told, the crash effect is queued for the UI.
local function CompleteCrash(iPlayer, iUnit, iX, iY, sHow)
    local pPlayer = Players[iPlayer]
    local pLast = FindUnit(iPlayer, iUnit)
    if pLast ~= nil then
        pcall(function() UnitManager.Kill(pLast) end)
    end
    pLast = FindUnit(iPlayer, iUnit)
    if pLast ~= nil then
        pLast:SetProperty(KEY_LOCK, nil)
        pPlayer:SetProperty(KEY_TXN, nil)
        pPlayer:SetProperty(KEY_TXN_TURN, nil)
        Log('the temple could not be removed, crash abandoned')
        return false, 'KILL_FAILED'
    end
    -- The blast effect is played by the UI contexts (Actions.lua) when this counter moves.
    ExposedMembers = ExposedMembers or {}
    local tOld = ExposedMembers.TsoDSE_CrashFx
    ExposedMembers.TsoDSE_CrashFx = { x = iX, y = iY, seq = (tOld ~= nil and tOld.seq or 0) + 1 }
    NotifyTempleTerminated(iPlayer)
    StartWarcry(iPlayer, iX, iY)
    Log('player ' .. iPlayer .. ' crashed the temple at (' .. iX .. ',' .. iY .. ') ' .. sHow)
    return true
end

-- The crash: lock, collect, remove every other unit in range, blast the tiles, then CompleteCrash.
function Commands.Crash(iPlayer, iUnit)
    local pTemple, pPlayer = ValidateCrash(iPlayer, iUnit)
    if not pTemple then
        return false, pPlayer
    end
    pPlayer:SetProperty(KEY_TXN, iUnit)
    pPlayer:SetProperty(KEY_TXN_TURN, Game.GetCurrentGameTurn())
    pTemple:SetProperty(KEY_LOCK, 1)
    local iX, iY = pTemple:GetX(), pTemple:GetY()
    local iRemoved = 0
    for _, tVictim in ipairs(CollectVictims(iX, iY, iPlayer, iUnit)) do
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
    local tCount = BlastArea(iX, iY)
    local tParts = {}
    for sName, iN in pairs(tCount) do table.insert(tParts, sName .. ' ' .. iN) end
    table.sort(tParts)
    return CompleteCrash(iPlayer, iUnit, iX, iY, 'removed ' .. iRemoved .. ' other units, blast: ' .. table.concat(tParts, ', '))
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

-- ---------------------------------------------------------------- AI crash and turn handling

local function CanTargetOwner(iPlayer, iOwner)
    local pPlayer, pOwner = Players[iPlayer], Players[iOwner]
    if pOwner == nil then
        return false
    end
    local bOk, bEnemy = pcall(function()
        if pOwner:IsMajor() ~= true or pOwner:IsAlive() ~= true then
            return false
        end
        local iTeam, iOtherTeam = pPlayer:GetTeam(), pOwner:GetTeam()
        if type(iTeam) ~= 'number' or type(iOtherTeam) ~= 'number'
            or iTeam < 0 or iOtherTeam < 0 or iTeam == iOtherTeam then
            return false
        end
        return pPlayer:GetDiplomacy():IsAtWarWith(iOwner) == true
            and pOwner:GetDiplomacy():IsAtWarWith(iPlayer) == true
    end)
    return bOk and bEnemy == true
end

-- Conservative opportunity: three substantial enemy units, with no other Silver or protected units in range.
local function TryAutoCrash(iPlayer, pPlayer)
    if pPlayer:GetProperty(KEY_TXN) ~= nil or pPlayer:GetProperty(KEY_TEMPLE_STATE) ~= TEMPLE_ALIVE then
        return
    end
    local bOk, bAi = pcall(function() return pPlayer:IsHuman() == false and pPlayer:IsAlive() == true end)
    if not bOk or not bAi then
        return
    end
    local iTemple = pPlayer:GetProperty(KEY_TEMPLE_UNIT)
    local pTemple = iTemple ~= nil and FindUnit(iPlayer, iTemple) or nil
    if pTemple == nil or pTemple:GetType() ~= iTempleType or pTemple:GetProperty(KEY_LOCK) ~= nil then
        return
    end
    local iX, iY = pTemple:GetX(), pTemple:GetY()
    if Map.GetPlot(iX, iY) == nil then
        return
    end

    local iEnemies, iStrength = 0, 0
    for _, tVictim in ipairs(CollectVictims(iX, iY, iPlayer, iTemple)) do
        if tVictim.owner == iPlayer or not CanTargetOwner(iPlayer, tVictim.owner) then
            return
        end
        local pUnit = FindUnit(tVictim.owner, tVictim.id)
        local tUnit = pUnit ~= nil and GameInfo.Units[pUnit:GetType()] or nil
        if tUnit == nil then
            return
        end
        if tMilitaryTypes[tUnit.Index] then
            iEnemies = iEnemies + 1
            iStrength = iStrength + math.max(tUnit.Combat or 0, tUnit.RangedCombat or 0, tUnit.Bombard or 0)
        end
    end
    if iEnemies >= 3 and iStrength >= 120 then
        local bCrashed = Commands.Crash(iPlayer, iTemple)
        if bCrashed then
            Log('AI crash approved for player ' .. iPlayer .. ': ' .. iEnemies .. ' military units, strength ' .. iStrength)
        end
    end
end

local function OnPlayerTurn(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not IsSilverPlayer(iPlayer) then
        return
    end
    local iTurn = Game.GetCurrentGameTurn()
    local iUntil = pPlayer:GetProperty(KEY_UNTIL)
    local iTxn = pPlayer:GetProperty(KEY_TXN)
    if iTxn ~= nil and FindUnit(iPlayer, iTxn) == nil then
        local iTxnTurn = pPlayer:GetProperty(KEY_TXN_TURN)
        -- Old saves have only the unit marker; the War Cry records when a completed crash occurred.
        if iTxnTurn == nil and iUntil ~= nil then
            iTxnTurn = iUntil - WarcryTurns()
        end
        if iTxnTurn ~= iTurn then
            pPlayer:SetProperty(KEY_TXN, nil)
            pPlayer:SetProperty(KEY_TXN_TURN, nil)
        end
    end
    if iUntil ~= nil then
        if iTurn >= iUntil then
            pPlayer:SetProperty(KEY_UNTIL, nil)
            Log('Elder War Cry of player ' .. iPlayer .. ' ended, cleared from ' .. ClearInactiveWarcries() .. ' units')
        else
            ApplyWarcry(iPlayer)
        end
    end
    TryAutoCrash(iPlayer, pPlayer)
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
