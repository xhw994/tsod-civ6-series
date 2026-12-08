-- Heroes & Legends crossover (#45), Gameplay: the three forms and three skills of the hero Soldrin Frostleaf. Loaded only with the Heroes criteria.
-- One real hero (the claimed hero unit, with its lifespan and relics) and two plain unit types for forms 2 and 3. Switching form kills the old body by script,
-- puts a new body of the target type on the same tile and carries the numbers over; the hero rests hidden under that body and travels with it (#53).
-- The tile of the last switch is kept as SPOT: the UI answers a click there with a joke about the changing spot.
-- The state lives in Player properties, so it survives saves. The hero dies only on the battlefield: when a plain body dies the hero is moved to that tile
-- and killed there, and on its last turn of lifespan it takes form 1 on the body's tile, so the Epic relic and the hero's antiquity site come from where it fell.
-- The UI sends TSOD_SILVER_SOLDRIN_SWITCH_TO_<form> and TSOD_SILVER_SOLDRIN_CAST_SKILL with EXECUTE_SCRIPT.
-- Only Silver and Cecil may summon him (#47): they discover him at once and hold one hidden patron resource, the summon project's prerequisite,
-- until anyone claims him. The civilization is compared by name, so the Cecil mod is never a dependency.

local FORM_TYPE = { 'UNIT_TSOD_SILVER_HERO_SOLDRIN', 'UNIT_TSOD_SILVER_SOLDRINA', 'UNIT_TSOD_SILVER_DELIN' }
local EVENT_SWITCH_TO = 'TSOD_SILVER_SOLDRIN_SWITCH_TO_'     -- .. target form
local EVENT_CAST = 'TSOD_SILVER_SOLDRIN_CAST_SKILL'
local FORM_ABILITY = { 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN', 'ABILITY_TSOD_SOLDRIN_FORM_SOLDRINA', 'ABILITY_TSOD_SOLDRIN_FORM_DELIN' }
local ABILITY_AURA = 'ABILITY_TSOD_SOLDRIN_WIND_AURA'
local ABILITY_OVERLOAD = 'ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD'
local ABILITY_DAZED = 'ABILITY_TSOD_SOLDRIN_DAZED'
local ABILITY_PARKED = 'ABILITY_TSOD_SOLDRIN_PARKED'
local ERA_ABILITY = 'ABILITY_TSOD_SOLDRIN_ERA_'      -- 1..8, Classical to Future
local PK = 'TSOD_SOLDRIN_'                           -- Player property prefix of the hero record
local RECORD_KEYS = { 'HERO', 'BODY', 'FORM', 'CHARGES', 'DAMAGE', 'MOVES', 'LIFESPAN', 'SELECT', 'BX', 'BY', 'CAST_TURN', 'SPOT_X', 'SPOT_Y' }
local KEY_DAZED_UNTIL, KEY_GOSSIP = 'TSOD_SOLDRIN_DAZED_UNTIL', 'TSOD_SOLDRINA_GOSSIP_'
local OVERLOAD_DAMAGE = 60      -- below 40% health, as the Forest Ranger's Silver Hair Overload
local LAST_LIFESPAN = 1         -- on this lifespan the hero returns to form 1 for its last turn
local WIND_HEAL, DAZE_DAMAGE, GOSSIP_RANGE, GOSSIP_FAVOR, GOSSIP_GOLD = 20, 30, 2, 15, 80
local DEFAULT_SLOTS = 64
local PATRON_CIVS = { CIVILIZATION_TSOD_SILVER_EMPIRE = true, CIVILIZATION_TSOD_CECIL_EMPIRE = true }
local PATRON_RESOURCE, HERO_CLASS = 'RESOURCE_TSOD_SILVER_SOLDRIN_PATRON', 'HEROCLASS_TSOD_SILVER_SOLDRIN'
local KEY_CLAIMED = 'TSOD_SOLDRIN_CLAIMED'           -- Game property: the player who claimed the hero

local Soldrin = {}
local tTypeIndex = {}     -- form -> unit type index
local tFormOfType = {}    -- unit type index -> form
local bBusy = false       -- true while the script itself kills or places the hero's units
local iPatron, iHeroClass = -1, -1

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
    for _, sKey in ipairs(RECORD_KEYS) do
        Set(pPlayer, sKey, nil)
    end
end

local function IsParked(pPlayer, pUnit)
    return pUnit:GetID() == Get(pPlayer, 'HERO') and Get(pPlayer, 'BODY') ~= Get(pPlayer, 'HERO')
end

local function SetAbility(pUnit, sAbility, iWant)
    local pAbility = pUnit:GetAbility()
    local iHave = pAbility:GetAbilityCount(sAbility)
    if iHave ~= iWant then
        pAbility:ChangeAbilityCount(sAbility, iWant - iHave)
    end
end

function Soldrin.Sync(pUnit)
    if pUnit == nil or tFormOfType[pUnit:GetType()] == nil then
        return
    end
    local iForm = Soldrin.GetForm(pUnit)
    local pPlayer = Players[pUnit:GetOwner()]
    local bParked = pUnit:GetType() == tTypeIndex[1] and pPlayer ~= nil and IsParked(pPlayer, pUnit)
    for iIndex, sAbility in ipairs(FORM_ABILITY) do
        SetAbility(pUnit, sAbility, (iIndex == iForm and not bParked) and 1 or 0)
    end
    SetAbility(pUnit, ABILITY_AURA, (iForm == 1 and not bParked) and 1 or 0)
    SetAbility(pUnit, ABILITY_OVERLOAD, (iForm == 3 and pUnit:GetDamage() >= OVERLOAD_DAMAGE) and 1 or 0)
    if pUnit:GetType() == tTypeIndex[1] then
        SetAbility(pUnit, ABILITY_PARKED, bParked and 1 or 0)
    else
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

local function RememberBodyTile(pPlayer, pBody)
    Set(pPlayer, 'BX', pBody:GetX())
    Set(pPlayer, 'BY', pBody:GetY())
end

-- ---------------------------------------------------------------- parking the hero

local function IsEnemyMilitary(iPlayer, iOwner, pOther)
    local tInfo = GameInfo.Units[pOther:GetType()]
    local bMilitary = tInfo ~= nil and ((tInfo.Combat or 0) > 0 or (tInfo.RangedCombat or 0) > 0 or (tInfo.Bombard or 0) > 0)
    return bMilitary and iOwner ~= iPlayer and Players[iPlayer]:GetDiplomacy():IsAtWarWith(iOwner)
end

-- The resting hero gets no movement now; the parked ability keeps it at none, hidden and blind on later turns.
local function MakeInert(pHero)
    pcall(function() pHero:ChangeMovesRemaining(-pHero:GetMovesRemaining()) end)
end

local function PlaceOn(pUnit, iX, iY)
    UnitManager.PlaceUnit(pUnit, iX, iY)
    return pUnit:GetX() == iX and pUnit:GetY() == iY
end

-- The resting hero travels under the plain body (#53): a script may stack two land units, so it holds no tile or city of its own.
-- The unit that reached a tile first is the one attacked there, so the hero always arrives after the body (tested).
local function Follow(pHero, iX, iY)
    if iX == nil or (pHero:GetX() == iX and pHero:GetY() == iY) then
        return
    end
    if PlaceOn(pHero, iX, iY) then
        MakeInert(pHero)
    end
end

-- Takes the hero off a tile for a moment, so that a new body is the first unit on it.
local function StepAside(pHero, iX, iY)
    for iDir = 0, 5 do
        local pPlot = Map.GetAdjacentPlot(iX, iY, iDir)
        if pPlot ~= nil and not pPlot:IsWater() and not pPlot:IsMountain() and PlaceOn(pHero, pPlot:GetX(), pPlot:GetY()) then
            return true
        end
    end
    return false
end

-- Puts a unit on the tile, or on a land neighbour when the tile does not take it (an enemy stands there).
local function PlaceNear(pUnit, iX, iY)
    if iX == nil then
        return false
    end
    UnitManager.PlaceUnit(pUnit, iX, iY)
    if pUnit:GetX() == iX and pUnit:GetY() == iY then
        return true
    end
    for iDir = 0, 5 do
        local pPlot = Map.GetAdjacentPlot(iX, iY, iDir)
        if pPlot ~= nil and not pPlot:IsWater() and not pPlot:IsMountain() then
            UnitManager.PlaceUnit(pUnit, pPlot:GetX(), pPlot:GetY())
            if pUnit:GetX() == pPlot:GetX() and pUnit:GetY() == pPlot:GetY() then
                return true
            end
        end
    end
    return false
end

-- ---------------------------------------------------------------- form switch

local FORM_FLOAT = { 'LOC_TSOD_SOLDRIN_FLOAT_1', 'LOC_TSOD_SOLDRIN_FLOAT_2', 'LOC_TSOD_SOLDRIN_FLOAT_3' }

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

local function ApplyRecord(pPlayer, pUnit)
    local iDamage = Get(pPlayer, 'DAMAGE') or 0
    pUnit:SetDamage(iDamage)
    local iMoves = Get(pPlayer, 'MOVES')
    if iMoves ~= nil then
        pUnit:ChangeMovesRemaining(iMoves - pUnit:GetMovesRemaining())
    end
    pcall(function() pUnit:SetActionCharges(Soldrin.Charges(pPlayer)) end)
end

local function AttacksLeft(pUnit)
    local bOk, iLeft = pcall(function() return pUnit:GetAttacksRemaining() end)
    return bOk and iLeft or 1
end

local function HasMoves(pUnit) return pUnit:GetMovesRemaining() > 0 end

local function SpendMoves(pUnit)
    pcall(function() pUnit:ChangeMovesRemaining(-pUnit:GetMovesRemaining()) end)
end

-- Why a switch to iTarget is refused now, or nil. A switch needs movement left and uses it all up (#52). The last turn of lifespan allows only form 1.
function Soldrin.SwitchBlock(pPlayer, pBody, iTarget)
    if iTarget == (Get(pPlayer, 'FORM') or 1) then
        return 'SAME_FORM'
    end
    if not HasMoves(pBody) then
        return 'NO_MOVES'
    end
    if AttacksLeft(pBody) <= 0 then
        return 'ATTACKED'
    end
    if Get(pPlayer, 'CAST_TURN') == Game.GetCurrentGameTurn() then
        return 'CAST'
    end
    local iLife = Get(pPlayer, 'LIFESPAN')
    if iTarget ~= 1 and iLife ~= nil and iLife <= LAST_LIFESPAN then
        return 'LAST_TURN'
    end
    return nil
end

-- iTarget nil cycles 1 -> 2 -> 3 -> 1. bForce is the script's own return to form 1: it skips the movement, attack, skill and
-- last-turn rules and keeps the movement the body has left.
function Soldrin.Switch(iPlayer, iUnit, iTarget, bForce, sFloat)
    local pPlayer = Players[iPlayer]
    local pBody = pPlayer ~= nil and Soldrin.GetBody(pPlayer) or nil
    if pBody == nil or pBody:GetID() ~= iUnit then
        return false, 'NO_UNIT'
    end
    local pHero = Soldrin.GetHero(pPlayer)
    if pHero == nil then
        return false, 'NO_HERO'
    end
    local iForm = iTarget or ((Get(pPlayer, 'FORM') or 1) % 3 + 1)
    if iForm < 1 or iForm > 3 then
        return false, 'NO_FORM'
    end
    local sBlock = Soldrin.SwitchBlock(pPlayer, pBody, iForm)
    if sBlock ~= nil and (sBlock == 'SAME_FORM' or not bForce) then
        return false, sBlock
    end
    local iX, iY = pBody:GetX(), pBody:GetY()
    Set(pPlayer, 'DAMAGE', pBody:GetDamage())
    Set(pPlayer, 'MOVES', bForce and pBody:GetMovesRemaining() or 0)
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
            if pBody:GetID() ~= pHero:GetID() then
                UnitManager.Kill(pBody)
            end
            local bAside = StepAside(pHero, iX, iY)
            pNewBody = CreateBody(iPlayer, FORM_TYPE[iForm], iX, iY)
            if pNewBody == nil then
                PlaceOn(pHero, iX, iY)
                error('no free tile for the new body')
            end
            if not bAside then
                Log('no tile to step aside to, the hero stays first on ' .. iX .. ',' .. iY)
            end
            Follow(pHero, pNewBody:GetX(), pNewBody:GetY())
            MakeInert(pHero)
        end
        Set(pPlayer, 'FORM', iForm)
        Set(pPlayer, 'BODY', pNewBody:GetID())
        Set(pPlayer, 'SELECT', pNewBody:GetID())
        RememberBodyTile(pPlayer, pNewBody)
        Set(pPlayer, 'SPOT_X', iX)
        Set(pPlayer, 'SPOT_Y', iY)
        ApplyRecord(pPlayer, pNewBody)
        Soldrin.Sync(pNewBody)
        Soldrin.Sync(pHero)
        FloatText(pNewBody, sFloat or FORM_FLOAT[iForm])
        Log('player ' .. iPlayer .. ' is in form ' .. iForm .. ' (body ' .. pNewBody:GetID() .. ', hero ' .. pHero:GetID() .. ' at ' .. pHero:GetX() .. ',' .. pHero:GetY() .. ')')
    end)
    bBusy = false
    if not bOk then
        Log('switch failed: ' .. tostring(sErr))
        return false, 'FAILED'
    end
    return true, iForm
end

-- ---------------------------------------------------------------- skills

-- Charges are counted in the Player record; the body's own counter (the badge on its flag and panel) is kept equal.
local function SpendCharge(pUnit)
    local pPlayer = Players[pUnit:GetOwner()]
    local iLeft = Soldrin.Charges(pPlayer)
    if iLeft < 1 then
        return false
    end
    Set(pPlayer, 'CHARGES', iLeft - 1)
    Set(pPlayer, 'CAST_TURN', Game.GetCurrentGameTurn())
    pcall(function() pUnit:SetActionCharges(iLeft - 1) end)
    return true
end

local function IsResting(iOwner, pUnit)
    local pOwner = Players[iOwner]
    return Get(pOwner, 'HERO') == pUnit:GetID() and Get(pOwner, 'BODY') ~= pUnit:GetID()
end

-- A resting hero is out of play: no skill reaches it.
local function UnitsWithin(pUnit, iRange, fnFilter)
    local tFound = {}
    for iOwner = 0, PlayerSlots() - 1 do
        local pOwner = Players[iOwner]
        if pOwner ~= nil and pOwner:IsAlive() then
            for _, pOther in pOwner:GetUnits():Members() do
                if pOther ~= pUnit and not IsResting(iOwner, pOther) and Map.GetPlot(pOther:GetX(), pOther:GetY()) ~= nil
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
    if not HasMoves(pUnit) then
        return false, 'NO_MOVES'
    end
    local bCast, vResult = CASTS[Soldrin.GetForm(pUnit)](iPlayer, pUnit)
    if bCast then
        SpendMoves(pUnit)
    end
    return bCast, vResult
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
    local tNear = UnitsWithin(pUnit, 2, function(iOwner, pOther) return IsEnemyMilitary(iPlayer, iOwner, pOther) end)
    local iForm = Soldrin.GetForm(pUnit)
    local iWant = #tNear > 0 and ((pUnit:GetDamage() < OVERLOAD_DAMAGE and 3) or 1) or 2
    local pPlayer = Players[iPlayer]
    if iWant ~= iForm then
        Soldrin.Switch(iPlayer, pUnit:GetID(), iWant)
        pUnit = Soldrin.GetBody(pPlayer) or pUnit
    end
    local iNow = Soldrin.GetForm(pUnit)
    if (iNow == 3 and #UnitsWithin(pUnit, 1, function(iOwner, pOther) return IsEnemyMilitary(iPlayer, iOwner, pOther) end) >= 2) or iNow == 2 then
        Soldrin.Cast(iPlayer, pUnit:GetID())
    end
end

-- ---------------------------------------------------------------- who may summon him (#47)

function Soldrin.IsPatronCiv(iPlayer)
    local pConfig = PlayerConfigurations ~= nil and PlayerConfigurations[iPlayer] or nil
    return pConfig ~= nil and PATRON_CIVS[pConfig:GetCivilizationTypeName()] == true
end

local function SetPatron(pPlayer, iWant)
    if iPatron < 0 then
        return
    end
    local pResources = pPlayer:GetResources()
    local iHave = pResources:GetResourceAmount(iPatron)
    if iHave ~= iWant then
        pResources:ChangeResourceAmount(iPatron, iWant - iHave)
    end
end

-- Before the claim a Silver or Cecil player has the hero discovered and one patron resource; nobody else ever has either from this mod.
function Soldrin.GrantPatron(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or Game:GetProperty(KEY_CLAIMED) ~= nil or not Soldrin.IsPatronCiv(iPlayer) then
        return false
    end
    SetPatron(pPlayer, 1)
    local pHeroes = Game.GetHeroesManager ~= nil and Game.GetHeroesManager() or nil
    if pHeroes ~= nil and iHeroClass >= 0 then
        pcall(function() pHeroes:SetHeroDiscovered(iPlayer, iHeroClass, true) end)
    end
    return true
end

-- The first turn starts before this script loads, so the game start and every new city grant too.
local function GrantAll()
    for iPlayer = 0, PlayerSlots() - 1 do
        Soldrin.GrantPatron(iPlayer)
    end
end

-- A loaded game: every resting hero is brought under its body (saves from before #53 have it in a city).
-- Reading a property of an unused player slot crashes the game (access violation), so IsAlive comes first.
local function FollowAll()
    for iPlayer = 0, PlayerSlots() - 1 do
        local pPlayer = Players[iPlayer]
        if pPlayer ~= nil and pPlayer:IsAlive() and Get(pPlayer, 'HERO') ~= nil then
            local pHero, pBody = Soldrin.GetHero(pPlayer), Soldrin.GetBody(pPlayer)
            if pHero ~= nil and pBody ~= nil and pHero:GetID() ~= pBody:GetID() then
                Follow(pHero, pBody:GetX(), pBody:GetY())
                MakeInert(pHero)
                Soldrin.Sync(pHero)
            end
        end
    end
end

-- The hero is claimed: every patron resource goes, so the project closes for the other civilization and the top bar loses the icon.
function Soldrin.RevokePatrons(iClaimer)
    Game:SetProperty(KEY_CLAIMED, iClaimer)
    for iPlayer = 0, PlayerSlots() - 1 do
        local pPlayer = Players[iPlayer]
        if pPlayer ~= nil and Soldrin.IsPatronCiv(iPlayer) then
            SetPatron(pPlayer, 0)
        end
    end
    Log('player ' .. tostring(iClaimer) .. ' claimed the hero, patron resources revoked')
end

-- The hero is gone (lifespan end or killed) while a plain body is in play: the body goes with it, and the record is cleared.
local function EndHero(pPlayer, sWhy)
    local pBody = Soldrin.GetBody(pPlayer)
    bBusy = true
    if pBody ~= nil and tFormOfType[pBody:GetType()] ~= nil and pBody:GetType() ~= tTypeIndex[1] then
        pcall(function() UnitManager.Kill(pBody) end)
    end
    bBusy = false
    Log('player ' .. pPlayer:GetID() .. ' lost the hero: ' .. sWhy .. ' (body last at ' .. tostring(Get(pPlayer, 'BX')) .. ',' .. tostring(Get(pPlayer, 'BY')) .. ')')
    ClearRecord(pPlayer)
end

-- The plain body fell: the hero falls on the same tile, so its relic and antiquity site come from the battlefield.
local function HeroFallsWithBody(pPlayer, sWhy)
    local pHero = Soldrin.GetHero(pPlayer)
    local iX, iY = Get(pPlayer, 'BX'), Get(pPlayer, 'BY')
    bBusy = true
    if pHero ~= nil then
        local bPlaced = PlaceNear(pHero, iX, iY)
        Log('player ' .. pPlayer:GetID() .. ': ' .. sWhy .. ', the hero falls at ' .. pHero:GetX() .. ',' .. pHero:GetY()
            .. (bPlaced and '' or ' (body tile ' .. tostring(iX) .. ',' .. tostring(iY) .. ' refused)'))
        pcall(function() UnitManager.Kill(pHero) end)
    end
    bBusy = false
    ClearRecord(pPlayer)
end

-- On its last turn of lifespan the hero takes form 1 on the body's tile, to end there.
local function ReturnForLastTurn(iPlayer)
    local pPlayer = Players[iPlayer]
    local pHero = Soldrin.GetHero(pPlayer)
    local pBody = Soldrin.GetBody(pPlayer)
    if pHero == nil or pBody == nil or pBody:GetID() == pHero:GetID() then
        return
    end
    local iLife = pHero:GetProperty('LIFESPAN')
    if iLife ~= nil then
        Set(pPlayer, 'LIFESPAN', iLife)
    end
    if iLife ~= nil and iLife <= LAST_LIFESPAN then
        Soldrin.Switch(iPlayer, pBody:GetID(), 1, true, 'LOC_TSOD_SOLDRIN_FLOAT_LAST')
    end
end

local function OnPlayerTurnStarted(iPlayer)
    ClearDazes()
    Soldrin.GrantPatron(iPlayer)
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
        HeroFallsWithBody(pPlayer, 'the body was lost')
        return
    end
    local iLife = pHero:GetProperty('LIFESPAN')
    if iLife ~= nil then
        Set(pPlayer, 'LIFESPAN', iLife)
    end
    Set(pPlayer, 'DAMAGE', pBody:GetDamage())
    RememberBodyTile(pPlayer, pBody)
    if pBody:GetID() ~= pHero:GetID() then
        Follow(pHero, pBody:GetX(), pBody:GetY())
        MakeInert(pHero)
    end
    Soldrin.Sync(pBody)
    Soldrin.Sync(pHero)
    ReturnForLastTurn(iPlayer)
    if not pPlayer:IsHuman() then
        local pNow = Soldrin.GetBody(pPlayer)
        local bOk, sErr = pcall(RunAI, iPlayer, pNow or pBody)
        if not bOk then
            Log('AI step failed: ' .. tostring(sErr))
        end
    end
end

-- Puts a resting hero back under its body. The engine may push one of two stacked units to a neighbour (seen when a turn ends
-- under AI control), so this runs at the turn's end and whenever the hero is moved by anything but this script.
local function Reunite(pPlayer)
    local pHero, pBody = Soldrin.GetHero(pPlayer), Soldrin.GetBody(pPlayer)
    if bBusy or pHero == nil or pBody == nil or pHero:GetID() == pBody:GetID() then
        return
    end
    bBusy = true
    pcall(function() Follow(pHero, pBody:GetX(), pBody:GetY()) end)
    bBusy = false
end

local function OnPlayerTurnEnded(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer ~= nil and pPlayer:IsAlive() and Get(pPlayer, 'HERO') ~= nil then
        ReturnForLastTurn(iPlayer)
        Reunite(pPlayer)
    end
end

-- A new hero unit from the summon project is registered; any of the three bodies is synced.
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
        Set(pPlayer, 'LIFESPAN', pUnit:GetProperty('LIFESPAN'))
        RememberBodyTile(pPlayer, pUnit)
        Log('player ' .. iPlayer .. ' has a new hero ' .. iUnit)
        if Game:GetProperty(KEY_CLAIMED) == nil then
            Soldrin.RevokePatrons(iPlayer)
        end
    end
    Soldrin.Sync(pUnit)
end

local function OnUnitMoved(iPlayer, iUnit, iX, iY)
    local pPlayer = Players[iPlayer]
    if pPlayer ~= nil and not bBusy and iUnit == Get(pPlayer, 'HERO') and iUnit ~= Get(pPlayer, 'BODY') then
        Reunite(pPlayer)
    elseif pPlayer ~= nil and not bBusy and iUnit == Get(pPlayer, 'BODY') and iX ~= nil and iX >= 0 then
        Set(pPlayer, 'BX', iX)
        Set(pPlayer, 'BY', iY)
        local pHero = Soldrin.GetHero(pPlayer)
        if pHero ~= nil and pHero:GetID() ~= iUnit then
            Follow(pHero, iX, iY)
        end
    end
end

local function OnUnitDamageChanged(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pUnit = pPlayer ~= nil and UnitOf(pPlayer, iUnit) or nil
    if pUnit ~= nil and tFormOfType[pUnit:GetType()] ~= nil then
        Soldrin.Sync(pUnit)
    end
end

-- Any unit leaving the map: the plain body dying (combat, disbanding) takes the hero with it on that tile; the hero leaving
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
        HeroFallsWithBody(pPlayer, 'the body died')
    end
end

-- ---------------------------------------------------------------- command entry points

local function OnSwitchCommand(iPlayer, iUnit, iTarget)
    local bOk, sWhy = Soldrin.Switch(iPlayer, iUnit, iTarget)
    if not bOk then
        Log('switch refused for player ' .. tostring(iPlayer) .. ' unit ' .. tostring(iUnit) .. ': ' .. tostring(sWhy))
    end
    return bOk
end

local CAST_REFUSAL_LOC = {
    NO_MOVES   = 'LOC_TSOD_SOLDRIN_FAIL_NO_MOVES',
    NO_CHARGES = 'LOC_TSOD_SOLDRIN_FAIL_NO_CHARGES',
    NO_TARGET  = 'LOC_TSOD_SOLDRIN_FAIL_NO_TARGET',
    NO_CITY    = 'LOC_TSOD_SOLDRIN_FAIL_NO_CITY',
    GOSSIPED   = 'LOC_TSOD_SOLDRIN_FAIL_GOSSIPED',
}

local function OnCastCommand(iPlayer, iUnit)
    local bOk, sWhy = Soldrin.Cast(iPlayer, iUnit)
    if not bOk then
        Log('skill refused for player ' .. tostring(iPlayer) .. ' unit ' .. tostring(iUnit) .. ': ' .. tostring(sWhy))
        local sLoc = CAST_REFUSAL_LOC[sWhy]
        if sLoc ~= nil then
            local pPlayer = Players[iPlayer]
            local pUnit = pPlayer ~= nil and Soldrin.GetBody(pPlayer) or nil
            if pUnit ~= nil then
                FloatText(pUnit, sLoc)
            end
        end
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
    local tResource, tClass = GameInfo.Resources[PATRON_RESOURCE], GameInfo.HeroClasses ~= nil and GameInfo.HeroClasses[HERO_CLASS] or nil
    iPatron = tResource ~= nil and tResource.Index or -1
    iHeroClass = tClass ~= nil and tClass.Index or -1
    for iForm = 1, 3 do
        Subscribe(EVENT_SWITCH_TO .. iForm, function()
            GameEvents[EVENT_SWITCH_TO .. iForm].Add(function(iPlayer, iUnit) return OnSwitchCommand(iPlayer, iUnit, iForm) end)
        end)
    end
    Subscribe(EVENT_CAST, function() GameEvents[EVENT_CAST].Add(OnCastCommand) end)
    Subscribe('LoadScreenClose', function() Events.LoadScreenClose.Add(function() GrantAll() FollowAll() end) end)
    Subscribe('CityAddedToMap', function() Events.CityAddedToMap.Add(function(iPlayer) Soldrin.GrantPatron(iPlayer) end) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurnStarted) end)
    Subscribe('PlayerTurnDeactivated', function() Events.PlayerTurnDeactivated.Add(OnPlayerTurnEnded) end)
    Subscribe('UnitAddedToMap', function() Events.UnitAddedToMap.Add(OnUnitAdded) end)
    Subscribe('UnitMoved', function() Events.UnitMoved.Add(OnUnitMoved) end)
    Subscribe('UnitDamageChanged', function() Events.UnitDamageChanged.Add(OnUnitDamageChanged) end)
    Subscribe('UnitRemovedFromMap', function() Events.UnitRemovedFromMap.Add(OnUnitRemoved) end)
    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Soldrin = Soldrin
    Log('module initialized')
end

Initialize()
