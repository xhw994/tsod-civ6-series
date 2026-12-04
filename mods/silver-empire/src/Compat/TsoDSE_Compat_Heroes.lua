-- Heroes & Legends crossover (#45), Gameplay: the three forms and three skills of the hero Soldrin Frostleaf. Loaded only with the Heroes criteria.
-- The form is a Unit property; the form ability counts, Bald Overload and the daze are re-derived from it on every sync, so a repeated call or a loaded game changes nothing.
-- The UI sends TSOD_SILVER_SOLDRIN_SWITCH_FORM and TSOD_SILVER_SOLDRIN_CAST_SKILL with EXECUTE_SCRIPT.

local UNIT_TYPE = 'UNIT_TSOD_SILVER_HERO_SOLDRIN'
local EVENT_SWITCH = 'TSOD_SILVER_SOLDRIN_SWITCH_FORM'
local EVENT_CAST = 'TSOD_SILVER_SOLDRIN_CAST_SKILL'
local FORM_ABILITY = { 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN', 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRINA', 'ABILITY_TSOD_SOLDRIN_FORM_DELIN' }
local ABILITY_AURA = 'ABILITY_TSOD_SOLDRIN_WIND_AURA'
local ABILITY_OVERLOAD = 'ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD'
local ABILITY_DAZED = 'ABILITY_TSOD_SOLDRIN_DAZED'
local KEY_FORM, KEY_SWITCH_TURN, KEY_DAZED_UNTIL, KEY_GOSSIP = 'TSOD_SOLDRIN_FORM', 'TSOD_SOLDRIN_SWITCH_TURN', 'TSOD_SOLDRIN_DAZED_UNTIL', 'TSOD_SOLDRINA_GOSSIP_'
local OVERLOAD_DAMAGE = 60      -- below 40% health, as the Forest Ranger's Silver Hair Overload
local WIND_HEAL, DAZE_DAMAGE, GOSSIP_RANGE, GOSSIP_FAVOR, GOSSIP_GOLD = 20, 30, 2, 15, 80

local Soldrin = {}
local iUnitType = -1
local DEFAULT_SLOTS = 64
local FORM_FLOAT = { 'LOC_TSOD_SOLDRIN_FLOAT_1', 'LOC_TSOD_SOLDRIN_FLOAT_2', 'LOC_TSOD_SOLDRIN_FLOAT_3' }

local function Log(sText)
    print('[TsoDSE] Soldrin: ' .. sText)
end

local function PlayerSlots()
    if GameDefines ~= nil and GameDefines.MAX_PLAYERS ~= nil then
        return GameDefines.MAX_PLAYERS
    end
    return DEFAULT_SLOTS
end

local function FindUnit(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pUnit = pPlayer ~= nil and pPlayer:GetUnits():FindID(iUnit) or nil
    if pUnit ~= nil and pUnit:GetType() == iUnitType then
        return pUnit
    end
    return nil
end

local function SetAbility(pUnit, sAbility, iWant)
    local pAbility = pUnit:GetAbility()
    local iHave = pAbility:GetAbilityCount(sAbility)
    if iHave ~= iWant then
        pAbility:ChangeAbilityCount(sAbility, iWant - iHave)
    end
end

function Soldrin.GetForm(pUnit)
    local iForm = pUnit:GetProperty(KEY_FORM)
    if iForm == nil or iForm < 1 or iForm > 3 then
        return 1
    end
    return iForm
end

-- Exactly one form ability on, the aura with form 1, Bald Overload with form 3 below 40% health.
function Soldrin.Sync(pUnit)
    if pUnit == nil or pUnit:GetType() ~= iUnitType then
        return
    end
    local iForm = Soldrin.GetForm(pUnit)
    for iIndex, sAbility in ipairs(FORM_ABILITY) do
        SetAbility(pUnit, sAbility, iIndex == iForm and 1 or 0)
    end
    SetAbility(pUnit, ABILITY_AURA, iForm == 1 and 1 or 0)
    SetAbility(pUnit, ABILITY_OVERLOAD, (iForm == 3 and pUnit:GetDamage() >= OVERLOAD_DAMAGE) and 1 or 0)
    pUnit:SetProperty(KEY_FORM, iForm)
end

local function FloatText(pUnit, sTag)
    local bOk, sErr = pcall(function() Game.AddWorldViewText(0, Locale.Lookup(sTag), pUnit:GetX(), pUnit:GetY()) end)
    if not bOk then
        Log('float text failed: ' .. tostring(sErr))
    end
end

-- ---------------------------------------------------------------- form switch

function Soldrin.Switch(iPlayer, iUnit)
    local pUnit = FindUnit(iPlayer, iUnit)
    if pUnit == nil then
        return false, 'NO_UNIT'
    end
    local iTurn = Game.GetCurrentGameTurn()
    if pUnit:GetProperty(KEY_SWITCH_TURN) == iTurn then
        return false, 'COOLDOWN'
    end
    local iForm = Soldrin.GetForm(pUnit) % 3 + 1
    pUnit:SetProperty(KEY_FORM, iForm)
    pUnit:SetProperty(KEY_SWITCH_TURN, iTurn)
    Soldrin.Sync(pUnit)
    FloatText(pUnit, FORM_FLOAT[iForm])
    Log('unit ' .. iUnit .. ' of player ' .. iPlayer .. ' is in form ' .. iForm)
    return true, iForm
end

-- ---------------------------------------------------------------- skills

local function ChargesLeft(pUnit)
    local bOk, iCharges = pcall(function() return pUnit:GetActionCharges() end)
    if bOk and iCharges ~= nil then
        return iCharges
    end
    return 0
end

local function SpendCharge(pUnit)
    local bOk, sErr = pcall(function() pUnit:ChangeActionCharges(-1) end)
    if not bOk then
        Log('could not spend a charge: ' .. tostring(sErr))
    end
    return bOk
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
    local pUnit = FindUnit(iPlayer, iUnit)
    if pUnit == nil then
        return false, 'NO_UNIT'
    end
    if ChargesLeft(pUnit) < 1 then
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
    if iWant ~= iForm and pUnit:GetProperty(KEY_SWITCH_TURN) ~= Game.GetCurrentGameTurn() then
        while Soldrin.GetForm(pUnit) ~= iWant do
            pUnit:SetProperty(KEY_SWITCH_TURN, nil)
            if not Soldrin.Switch(iPlayer, pUnit:GetID()) then
                break
            end
        end
    end
    local iNow = Soldrin.GetForm(pUnit)
    if (iNow == 3 and #UnitsWithin(pUnit, 1, function(iOwner, pOther) return IsEnemyMilitary(iPlayer, iOwner, pOther) end) >= 2) or iNow == 2 then
        Soldrin.Cast(iPlayer, pUnit:GetID())
    end
end

local function OnPlayerTurnStarted(iPlayer)
    ClearDazes()
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return
    end
    for _, pUnit in pPlayer:GetUnits():Members() do
        if pUnit:GetType() == iUnitType then
            Soldrin.Sync(pUnit)
            if not pPlayer:IsHuman() then
                local bOk, sErr = pcall(RunAI, iPlayer, pUnit)
                if not bOk then
                    Log('AI step failed: ' .. tostring(sErr))
                end
            end
        end
    end
end

local function OnUnitAdded(iPlayer, iUnit)
    local pUnit = FindUnit(iPlayer, iUnit)
    if pUnit ~= nil then
        Soldrin.Sync(pUnit)
    end
end

local function OnUnitDamageChanged(iPlayer, iUnit)
    local pUnit = FindUnit(iPlayer, iUnit)
    if pUnit ~= nil then
        Soldrin.Sync(pUnit)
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
    local tUnit = GameInfo.Units[UNIT_TYPE]
    if tUnit == nil then
        Log(UNIT_TYPE .. ' is not in the database, module disabled')
        return
    end
    iUnitType = tUnit.Index
    Subscribe(EVENT_SWITCH, function() GameEvents[EVENT_SWITCH].Add(OnSwitchCommand) end)
    Subscribe(EVENT_CAST, function() GameEvents[EVENT_CAST].Add(OnCastCommand) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurnStarted) end)
    Subscribe('UnitAddedToMap', function() Events.UnitAddedToMap.Add(OnUnitAdded) end)
    Subscribe('UnitDamageChanged', function() Events.UnitDamageChanged.Add(OnUnitDamageChanged) end)
    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Soldrin = Soldrin
    Log('module initialized')
end

Initialize()
