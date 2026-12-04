-- Heroes & Legends crossover (#45), Gameplay: the three forms and three skills of the hero Soldrin Frostleaf. Loaded only with the Heroes criteria.
-- One real hero (the claimed hero unit, with its lifespan and relics) and two plain unit types for forms 2 and 3. Switching form kills the old body by script,
-- puts a new body of the target type on the same tile and carries the numbers over; the hero is parked in a city while a plain body is in play.
-- The state lives in Player properties, so it survives saves. Relics drop only when the hero itself dies: lifespan end, a kill in combat, or the death of the plain body
-- (the script then kills the hero, which drops them). A switch never kills the hero.
-- The UI sends TSOD_SILVER_SOLDRIN_SWITCH_FORM and TSOD_SILVER_SOLDRIN_CAST_SKILL with EXECUTE_SCRIPT.

local HERO_TYPE = 'UNIT_TSOD_SILVER_HERO_SOLDRIN'
local FORM_TYPE = { 'UNIT_TSOD_SILVER_HERO_SOLDRIN', 'UNIT_TSOD_SILVER_SOLDRINA', 'UNIT_TSOD_SILVER_DELIN' }
local EVENT_SWITCH = 'TSOD_SILVER_SOLDRIN_SWITCH_FORM'
local EVENT_CAST = 'TSOD_SILVER_SOLDRIN_CAST_SKILL'
local FORM_ABILITY = { 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN', 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRINA', 'ABILITY_TSOD_SOLDRIN_FORM_DELIN' }
local ABILITY_AURA = 'ABILITY_TSOD_SOLDRIN_WIND_AURA'
local ABILITY_OVERLOAD = 'ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD'
local ABILITY_DAZED = 'ABILITY_TSOD_SOLDRIN_DAZED'
local ERA_ABILITY = 'ABILITY_TSOD_SOLDRIN_ERA_'      -- 1..8, Classical to Future
local PK = 'TSOD_SOLDRIN_'                           -- Player property prefix of the hero record
local KEY_DAZED_UNTIL, KEY_GOSSIP = 'TSOD_SOLDRIN_DAZED_UNTIL', 'TSOD_SOLDRINA_GOSSIP_'
local OVERLOAD_DAMAGE = 60      -- below 40% health, as the Forest Ranger's Silver Hair Overload
local WIND_HEAL, DAZE_DAMAGE, GOSSIP_RANGE, GOSSIP_FAVOR, GOSSIP_GOLD = 20, 30, 2, 15, 80
local DEFAULT_SLOTS = 64

local Soldrin = {}
local tTypeIndex = {}     -- form -> unit type index
local tFormOfType = {}    -- unit type index -> form
local bBusy = false       -- true while the script itself kills or places the hero's units

local function Log(sText)
    print('[TsoDSE] Soldrin: ' .. sText)
end

local function PlayerSlots()
    if GameDefines ~= nil and GameDefines.MAX_PLAYERS ~= nil then
        return GameDefines.MAX_PLAYERS
    end
    return DEFAULT_SLOTS
end

-- ---------------------------------------------------------------- the record (Player properties)

local function Get(pPlayer, sKey) return pPlayer:GetProperty(PK .. sKey) end
local function Set(pPlayer, sKey, vValue) pPlayer:SetProperty(PK .. sKey, vValue) end

local function UnitOf(pPlayer, iUnit)
    if iUnit == nil then
        return nil
    end
    return pPlayer:GetUnits():FindID(iUnit)
end

function Soldrin.GetHero(pPlayer) return UnitOf(pPlayer, Get(pPlayer, 'HERO')) end
function Soldrin.GetBody(pPlayer) return UnitOf(pPlayer, Get(pPlayer, 'BODY')) end

function Soldrin.GetForm(pUnit)
    local pPlayer = Players[pUnit:GetOwner()]
    if pPlayer ~= nil and Get(pPlayer, 'BODY') == pUnit:GetID() then
        return Get(pPlayer, 'FORM') or 1
    end
    return tFormOfType[pUnit:GetType()] or 1
end

function Soldrin.Charges(pPlayer)
    local iCharges = Get(pPlayer, 'CHARGES')
    return iCharges or 0
end

local function ClearRecord(pPlayer)
    for _, sKey in ipairs({ 'HERO', 'BODY', 'FORM', 'CHARGES', 'DAMAGE', 'MOVES', 'SWITCH_TURN', 'LIFESPAN', 'SELECT' }) do
        Set(pPlayer, sKey, nil)
    end
end

local function SetAbility(pUnit, sAbility, iWant)
    local pAbility = pUnit:GetAbility()
    local iHave = pAbility:GetAbilityCount(sAbility)
    if iHave ~= iWant then
        pAbility:ChangeAbilityCount(sAbility, iWant - iHave)
    end
end

-- Exactly one form ability on, the aura with form 1, Bald Overload with form 3 below 40% health; the plain bodies also get their era steps.
function Soldrin.Sync(pUnit)
    if pUnit == nil or tFormOfType[pUnit:GetType()] == nil then
        return
    end
    local iForm = Soldrin.GetForm(pUnit)
    for iIndex, sAbility in ipairs(FORM_ABILITY) do
        SetAbility(pUnit, sAbility, iIndex == iForm and 1 or 0)
    end
    SetAbility(pUnit, ABILITY_AURA, iForm == 1 and 1 or 0)
    SetAbility(pUnit, ABILITY_OVERLOAD, (iForm == 3 and pUnit:GetDamage() >= OVERLOAD_DAMAGE) and 1 or 0)
    if pUnit:GetType() ~= tTypeIndex[1] then
        local bOk, iEra = pcall(function() return Game.GetEras():GetCurrentEra() end)   -- the game era, like the hero's own progression
        iEra = bOk and iEra or 0
        for iStep = 1, 8 do
            SetAbility(pUnit, ERA_ABILITY .. iStep, iEra >= iStep and 1 or 0)
        end
    end
end

local function FloatText(pUnit, sTag)
    local bOk, sErr = pcall(function() Game.AddWorldViewText(0, Locale.Lookup(sTag), pUnit:GetX(), pUnit:GetY()) end)
    if not bOk then
        Log('float text failed: ' .. tostring(sErr))
    end
end

-- ---------------------------------------------------------------- form switch

local FORM_FLOAT = { 'LOC_TSOD_SOLDRIN_FLOAT_1', 'LOC_TSOD_SOLDRIN_FLOAT_2', 'LOC_TSOD_SOLDRIN_FLOAT_3' }

-- The own city nearest to the tile, where the hero rests while a plain body is in play (the script may stack units there).
local function ParkingTile(pPlayer, iX, iY)
    local pBest, iBest
    for _, pCity in pPlayer:GetCities():Members() do
        local iDistance = Map.GetPlotDistance(iX, iY, pCity:GetX(), pCity:GetY())
        if pBest == nil or iDistance < iBest then
            pBest, iBest = pCity, iDistance
        end
    end
    if pBest == nil then
        return nil
    end
    return pBest:GetX(), pBest:GetY()
end

-- A new body on the tile if it takes one, else on the nearest free land tile around.
local function CreateBody(iPlayer, sType, iX, iY)
    local pNew = UnitManager.InitUnit(iPlayer, sType, iX, iY)
    if pNew ~= nil and pNew:GetX() == iX and pNew:GetY() == iY then
        return pNew
    end
    if pNew ~= nil then
        UnitManager.Kill(pNew)
    end
    for iDir = 0, 5 do
        local pPlot = Map.GetAdjacentPlot(iX, iY, iDir)
        if pPlot ~= nil and not pPlot:IsWater() and not pPlot:IsMountain() then
            pNew = UnitManager.InitUnit(iPlayer, sType, pPlot:GetX(), pPlot:GetY())
            if pNew ~= nil and pNew:GetX() == pPlot:GetX() then
                return pNew
            end
            if pNew ~= nil then
                UnitManager.Kill(pNew)
            end
        end
    end
    return nil
end

-- The resting hero gets no movement, so it cannot be used as a second unit while a plain body is in play.
local function MakeInert(pHero)
    pcall(function() pHero:ChangeMovesRemaining(-pHero:GetMovesRemaining()) end)
end

local function ApplyRecord(pPlayer, pUnit)
    local iDamage = Get(pPlayer, 'DAMAGE') or 0
    pUnit:SetDamage(iDamage)
    local iMoves = Get(pPlayer, 'MOVES')
    if iMoves ~= nil then
        pUnit:ChangeMovesRemaining(iMoves - pUnit:GetMovesRemaining())
    end
    if pUnit:GetType() == tTypeIndex[1] then
        pcall(function() pUnit:SetActionCharges(Soldrin.Charges(pPlayer)) end)
    end
end

function Soldrin.Switch(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pBody = pPlayer ~= nil and Soldrin.GetBody(pPlayer) or nil
    if pBody == nil or pBody:GetID() ~= iUnit then
        return false, 'NO_UNIT'
    end
    local iTurn = Game.GetCurrentGameTurn()
    if Get(pPlayer, 'SWITCH_TURN') == iTurn then
        return false, 'COOLDOWN'
    end
    local pHero = Soldrin.GetHero(pPlayer)
    if pHero == nil then
        return false, 'NO_HERO'
    end
    local iForm = (Get(pPlayer, 'FORM') or 1) % 3 + 1
    local iX, iY = pBody:GetX(), pBody:GetY()
    Set(pPlayer, 'DAMAGE', pBody:GetDamage())
    Set(pPlayer, 'MOVES', pBody:GetMovesRemaining())
    bBusy = true
    local bOk, sErr = pcall(function()
        local pNewBody
        if iForm == 1 then
            UnitManager.PlaceUnit(pHero, iX, iY)
            if pBody:GetID() ~= pHero:GetID() then
                UnitManager.Kill(pBody)
            end
            pNewBody = pHero
        else
            if pBody:GetID() == pHero:GetID() then
                local iParkX, iParkY = ParkingTile(pPlayer, iX, iY)
                if iParkX == nil then
                    error('no city to park the hero in')
                end
                UnitManager.PlaceUnit(pHero, iParkX, iParkY)
                MakeInert(pHero)
            else
                UnitManager.Kill(pBody)
            end
            pNewBody = CreateBody(iPlayer, FORM_TYPE[iForm], iX, iY)
            if pNewBody == nil then
                error('no free tile for the new body')
            end
        end
        Set(pPlayer, 'FORM', iForm)
        Set(pPlayer, 'BODY', pNewBody:GetID())
        Set(pPlayer, 'SWITCH_TURN', iTurn)
        Set(pPlayer, 'SELECT', pNewBody:GetID())
        ApplyRecord(pPlayer, pNewBody)
        Soldrin.Sync(pNewBody)
        Soldrin.Sync(pHero)
        FloatText(pNewBody, FORM_FLOAT[iForm])
        Log('player ' .. iPlayer .. ' is in form ' .. iForm .. ' (body ' .. pNewBody:GetID() .. ', hero ' .. pHero:GetID() .. ')')
    end)
    bBusy = false
    if not bOk then
        Log('switch failed: ' .. tostring(sErr))
        return false, 'FAILED'
    end
    return true, iForm
end

-- ---------------------------------------------------------------- skills

-- Charges are counted in the Player record; the hero unit's own counter (shown in its panel) is kept equal while it is the body.
local function SpendCharge(pUnit)
    local pPlayer = Players[pUnit:GetOwner()]
    local iLeft = Soldrin.Charges(pPlayer)
    if iLeft < 1 then
        return false
    end
    Set(pPlayer, 'CHARGES', iLeft - 1)
    if pUnit:GetType() == tTypeIndex[1] then
        pcall(function() pUnit:SetActionCharges(iLeft - 1) end)
    end
    return true
end

local function UnitsWithin(pUnit, iRange, fnFilter)
    local tFound = {}
    for iOwner = 0, PlayerSlots() - 1 do
        local pOwner = Players[iOwner]
        if pOwner ~= nil and pOwner:IsAlive() then
            for _, pOther in pOwner:GetUnits():Members() do
                if pOther ~= pUnit and Map.GetPlot(pOther:GetX(), pOther:GetY()) ~= nil
                    and Map.GetPlotDistance(pUnit:GetX(), pUnit:GetY(), pOther:GetX(), pOther:GetY()) <= iRange
                    and fnFilter(iOwner, pOther) then
                    table.insert(tFound, pOther)
                end
            end
        end
    end
    return tFound
end

local function IsRangedOrSiege(pOther)
    local tInfo = GameInfo.Units[pOther:GetType()]
    return tInfo ~= nil and ((tInfo.RangedCombat or 0) > 0 or (tInfo.Bombard or 0) > 0)
end

local function IsEnemyMilitary(iPlayer, iOwner, pOther)
    local tInfo = GameInfo.Units[pOther:GetType()]
    local bMilitary = tInfo ~= nil and ((tInfo.Combat or 0) > 0 or (tInfo.RangedCombat or 0) > 0 or (tInfo.Bombard or 0) > 0)
    return bMilitary and iOwner ~= iPlayer and Players[iPlayer]:GetDiplomacy():IsAtWarWith(iOwner)
end

-- Form 1: allied ranged and siege units next to the hero regain their movement and 20 health.
local function CastWind(iPlayer, pUnit)
    local tTargets = UnitsWithin(pUnit, 1, function(iOwner, pOther) return iOwner == iPlayer and IsRangedOrSiege(pOther) end)
    if #tTargets == 0 then
        return false, 'NO_TARGET'
    end
    if not SpendCharge(pUnit) then
        return false, 'NO_CHARGES'
    end
    for _, pOther in ipairs(tTargets) do
        pcall(function() UnitManager.RestoreMovementToFormation(pOther) end)
        local iMax = GameInfo.Units[pOther:GetType()].BaseMoves
        if pOther:GetMovesRemaining() < iMax then
            pcall(function() pOther:ChangeMovesRemaining(iMax - pOther:GetMovesRemaining()) end)
        end
        pOther:ChangeDamage(-math.min(WIND_HEAL, pOther:GetDamage()))
    end
    Log('wind: ' .. #tTargets .. ' units restored')
    return true, #tTargets
end

-- Form 2: the nearest foreign city within two tiles that this hero has not talked in yet.
local function GossipTarget(iPlayer, pUnit)
    local pBest, iBest
    local bOnlyGossiped = false
    for iOwner = 0, PlayerSlots() - 1 do
        local pOwner = Players[iOwner]
        if iOwner ~= iPlayer and pOwner ~= nil and pOwner:IsAlive() and (pOwner:IsMajor() or pOwner:GetInfluence() ~= nil) then
            for _, pCity in pOwner:GetCities():Members() do
                local iDistance = Map.GetPlotDistance(pUnit:GetX(), pUnit:GetY(), pCity:GetX(), pCity:GetY())
                if iDistance <= GOSSIP_RANGE then
                    if pCity:GetProperty(KEY_GOSSIP .. iPlayer) == 1 then
                        bOnlyGossiped = true
                    elseif pBest == nil or iDistance < iBest then
                        pBest, iBest = pCity, iDistance
                    end
                end
            end
        end
    end
    return pBest, bOnlyGossiped
end

local function RandomBoost(pPlayer)
    local tList = {}
    local pTechs, pCulture = pPlayer:GetTechs(), pPlayer:GetCulture()
    for tRow in GameInfo.Technologies() do
        if not pTechs:HasTech(tRow.Index) and not pTechs:HasBoostBeenTriggered(tRow.Index) then
            table.insert(tList, { tech = true, index = tRow.Index })
        end
    end
    for tRow in GameInfo.Civics() do
        if not pCulture:HasCivic(tRow.Index) and not pCulture:HasBoostBeenTriggered(tRow.Index) then
            table.insert(tList, { tech = false, index = tRow.Index })
        end
    end
    if #tList == 0 then
        return nil
    end
    local tPick = tList[Game.GetRandNum(#tList, 'TsoDSE soldrina boost') + 1]
    if tPick.tech then
        pTechs:TriggerBoost(tPick.index, 0)
    else
        pCulture:TriggerBoost(tPick.index, 0)
    end
    return tPick
end

local function CastGossip(iPlayer, pUnit)
    local pCity, bOnlyGossiped = GossipTarget(iPlayer, pUnit)
    if pCity == nil then
        return false, bOnlyGossiped and 'GOSSIPED' or 'NO_CITY'
    end
    if not SpendCharge(pUnit) then
        return false, 'NO_CHARGES'
    end
    local pPlayer = Players[iPlayer]
    local iTarget = pCity:GetOwner()
    pCity:SetProperty(KEY_GOSSIP .. iPlayer, 1)
    if Players[iTarget]:IsMajor() then
        local iEra = Game.GetEras():GetCurrentEra()
        local tPick = RandomBoost(pPlayer)
        pPlayer:GetTreasury():ChangeGoldBalance(GOSSIP_GOLD * (iEra + 1))
        pPlayer:GetDiplomacy():ChangeFavor(GOSSIP_FAVOR)
        Log('gossip in a major city of player ' .. iTarget .. ': boost ' .. tostring(tPick ~= nil and (tPick.tech and 'tech ' or 'civic ') .. tPick.index or 'none')
            .. ', gold ' .. GOSSIP_GOLD * (iEra + 1) .. ', favor ' .. GOSSIP_FAVOR)
    else
        pPlayer:GetInfluence():GiveFreeTokenToPlayer(iTarget)
        Log('gossip in a city-state city of player ' .. iTarget .. ': +1 envoy')
    end
    return true, iTarget
end

-- Form 3: adjacent enemy military units lose 30 health and all movement, and are dazed for this turn and the next.
local function CastDaze(iPlayer, pUnit)
    local tTargets = UnitsWithin(pUnit, 1, function(iOwner, pOther) return IsEnemyMilitary(iPlayer, iOwner, pOther) end)
    if #tTargets == 0 then
        return false, 'NO_TARGET'
    end
    if not SpendCharge(pUnit) then
        return false, 'NO_CHARGES'
    end
    local iTurn = Game.GetCurrentGameTurn()
    for _, pEnemy in ipairs(tTargets) do
        if pEnemy:GetDamage() + DAZE_DAMAGE >= pEnemy:GetMaxDamage() then
            UnitManager.Kill(pEnemy)
        else
            pEnemy:ChangeDamage(DAZE_DAMAGE)
            pcall(function() pEnemy:ChangeMovesRemaining(-pEnemy:GetMovesRemaining()) end)
            pcall(function() SetAbility(pEnemy, ABILITY_DAZED, 1) end)
            pEnemy:SetProperty(KEY_DAZED_UNTIL, iTurn + 1)
        end
    end
    Log('daze: ' .. #tTargets .. ' units')
    return true, #tTargets
end

local CASTS = { CastWind, CastGossip, CastDaze }

function Soldrin.Cast(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pUnit = pPlayer ~= nil and Soldrin.GetBody(pPlayer) or nil
    if pUnit == nil or pUnit:GetID() ~= iUnit then
        return false, 'NO_UNIT'
    end
    if Soldrin.Charges(pPlayer) < 1 then
        return false, 'NO_CHARGES'
    end
    return CASTS[Soldrin.GetForm(pUnit)](iPlayer, pUnit)
end

-- ---------------------------------------------------------------- upkeep

-- A daze lasts until the end of the turn after it was cast: it is cleared at the start of the first turn past its mark.
local function ClearDazes()
    local iTurn = Game.GetCurrentGameTurn()
    for iOwner = 0, PlayerSlots() - 1 do
        local pOwner = Players[iOwner]
        if pOwner ~= nil and pOwner:IsAlive() then
            for _, pUnit in pOwner:GetUnits():Members() do
                local iUntil = pUnit:GetProperty(KEY_DAZED_UNTIL)
                if iUntil ~= nil and iTurn > iUntil then
                    pcall(function() SetAbility(pUnit, ABILITY_DAZED, 0) end)
                    pUnit:SetProperty(KEY_DAZED_UNTIL, nil)
                end
            end
        end
    end
end

-- AI player: close in as the monk with enemies near, dazing when two stand next to it; support as Soldrin; gossip in peace.
local function RunAI(iPlayer, pUnit)
    local pDiplomacy = Players[iPlayer]:GetDiplomacy()
    local tNear = UnitsWithin(pUnit, 2, function(iOwner, pOther) return IsEnemyMilitary(iPlayer, iOwner, pOther) end)
    local iForm = Soldrin.GetForm(pUnit)
    local iWant = #tNear > 0 and ((pUnit:GetDamage() < OVERLOAD_DAMAGE and 3) or 1) or 2
    local pPlayer = Players[iPlayer]
    if iWant ~= iForm and Get(pPlayer, 'SWITCH_TURN') ~= Game.GetCurrentGameTurn() then
        while (Get(pPlayer, 'FORM') or 1) ~= iWant do
            Set(pPlayer, 'SWITCH_TURN', nil)
            local pBody = Soldrin.GetBody(pPlayer)
            if pBody == nil or not Soldrin.Switch(iPlayer, pBody:GetID()) then
                break
            end
        end
        pUnit = Soldrin.GetBody(pPlayer) or pUnit
    end
    local iNow = Soldrin.GetForm(pUnit)
    if (iNow == 3 and #UnitsWithin(pUnit, 1, function(iOwner, pOther) return IsEnemyMilitary(iPlayer, iOwner, pOther) end) >= 2) or iNow == 2 then
        Soldrin.Cast(iPlayer, pUnit:GetID())
    end
end

-- The hero is gone (lifespan end or killed) while a plain body is in play: the body goes with it, and the record is cleared. The body's removal is handled the other way round below.
local function EndHero(pPlayer, sWhy)
    local pBody = Soldrin.GetBody(pPlayer)
    bBusy = true
    if pBody ~= nil and tFormOfType[pBody:GetType()] ~= nil and pBody:GetType() ~= tTypeIndex[1] then
        pcall(function() UnitManager.Kill(pBody) end)
    end
    bBusy = false
    ClearRecord(pPlayer)
    Log('player ' .. pPlayer:GetID() .. ' lost the hero: ' .. sWhy)
end

local function OnPlayerTurnStarted(iPlayer)
    ClearDazes()
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or Get(pPlayer, 'HERO') == nil then
        return
    end
    local pHero = Soldrin.GetHero(pPlayer)
    if pHero == nil then
        EndHero(pPlayer, 'the hero unit is gone')
        return
    end
    local pBody = Soldrin.GetBody(pPlayer)
    if pBody == nil then
        -- The body was lost without an event we saw: the hero goes too (dropping the relics), as when a body dies in combat.
        bBusy = true
        pcall(function() UnitManager.Kill(pHero) end)
        bBusy = false
        ClearRecord(pPlayer)
        return
    end
    local iLife = pHero:GetProperty('LIFESPAN')
    if iLife ~= nil then
        Set(pPlayer, 'LIFESPAN', iLife)
    end
    Set(pPlayer, 'DAMAGE', pBody:GetDamage())
    if pBody:GetID() ~= pHero:GetID() then
        MakeInert(pHero)
    end
    Soldrin.Sync(pBody)
    Soldrin.Sync(pHero)
    if not pPlayer:IsHuman() then
        local bOk, sErr = pcall(RunAI, iPlayer, pBody)
        if not bOk then
            Log('AI step failed: ' .. tostring(sErr))
        end
    end
end

-- A new hero unit (the project's, or any of the three bodies) is registered or synced.
local function OnUnitAdded(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pUnit = pPlayer ~= nil and UnitOf(pPlayer, iUnit) or nil
    if pUnit == nil or tFormOfType[pUnit:GetType()] == nil then
        return
    end
    if not bBusy and pUnit:GetType() == tTypeIndex[1] and Get(pPlayer, 'HERO') == nil then
        Set(pPlayer, 'HERO', iUnit)
        Set(pPlayer, 'BODY', iUnit)
        Set(pPlayer, 'FORM', 1)
        local bOk, iCharges = pcall(function() return pUnit:GetActionCharges() end)
        Set(pPlayer, 'CHARGES', bOk and iCharges or 6)
        Log('player ' .. iPlayer .. ' has a new hero ' .. iUnit)
    end
    Soldrin.Sync(pUnit)
end

local function OnUnitDamageChanged(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pUnit = pPlayer ~= nil and UnitOf(pPlayer, iUnit) or nil
    if pUnit ~= nil and tFormOfType[pUnit:GetType()] ~= nil then
        Soldrin.Sync(pUnit)
    end
end

-- Any unit leaving the map: the plain body dying (combat, disbanding) takes the hero with it, which drops the relics; the hero leaving
-- (lifespan, killed) takes the plain body with it. Script kills during a switch are ignored.
local function OnUnitRemoved(iPlayer, iUnit)
    if bBusy then
        return
    end
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or Get(pPlayer, 'HERO') == nil then
        return
    end
    if iUnit == Get(pPlayer, 'HERO') then
        EndHero(pPlayer, 'the hero died or its lifespan ended')
    elseif iUnit == Get(pPlayer, 'BODY') then
        local pHero = Soldrin.GetHero(pPlayer)
        bBusy = true
        if pHero ~= nil then
            pcall(function() UnitManager.Kill(pHero) end)
        end
        bBusy = false
        ClearRecord(pPlayer)
        Log('player ' .. iPlayer .. ': the body died, the hero follows')
    end
end

-- ---------------------------------------------------------------- command entry points

local function OnSwitchCommand(iPlayer, iUnit)
    local bOk, sWhy = Soldrin.Switch(iPlayer, iUnit)
    if not bOk then
        Log('switch refused for player ' .. tostring(iPlayer) .. ' unit ' .. tostring(iUnit) .. ': ' .. tostring(sWhy))
    end
    return bOk
end

local function OnCastCommand(iPlayer, iUnit)
    local bOk, sWhy = Soldrin.Cast(iPlayer, iUnit)
    if not bOk then
        Log('skill refused for player ' .. tostring(iPlayer) .. ' unit ' .. tostring(iUnit) .. ': ' .. tostring(sWhy))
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
    for iForm, sType in ipairs(FORM_TYPE) do
        local tUnit = GameInfo.Units[sType]
        if tUnit == nil then
            Log(sType .. ' is not in the database, module disabled')
            return
        end
        tTypeIndex[iForm] = tUnit.Index
        tFormOfType[tUnit.Index] = iForm
    end
    Subscribe(EVENT_SWITCH, function() GameEvents[EVENT_SWITCH].Add(OnSwitchCommand) end)
    Subscribe(EVENT_CAST, function() GameEvents[EVENT_CAST].Add(OnCastCommand) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurnStarted) end)
    Subscribe('UnitAddedToMap', function() Events.UnitAddedToMap.Add(OnUnitAdded) end)
    Subscribe('UnitDamageChanged', function() Events.UnitDamageChanged.Add(OnUnitDamageChanged) end)
    Subscribe('UnitRemovedFromMap', function() Events.UnitRemovedFromMap.Add(OnUnitRemoved) end)
    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Soldrin = Soldrin
    Log('module initialized')
end

Initialize()
