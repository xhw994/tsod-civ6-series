-- WP16 Forest Ranger (Gameplay): the cap below, and the Silver Hair Overload bonus.
-- WP16 Forest Ranger cap (Gameplay): the Silver player may hold no more Forest Rangers than it has finished Ancestral Forests.
-- The unit costs one hidden strategic resource; this script keeps that stockpile equal to (finished Groves - living Rangers), so the engine refuses
-- production and purchase beyond the cap and a Ranger lost in battle frees its place again. Stateless: every pass is computed from the map and the unit list.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local UNIT_TYPE = 'UNIT_TSOD_SILVER_RANGER'
local DISTRICT_TYPE = 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE'
local RESOURCE_TYPE = 'RESOURCE_TSOD_SILVER_RANGER_SLOT'
local ABILITY_BONUS = 'ABILITY_TSOD_SILVER_SILVER_HAIR_BONUS'   -- +5 strength, granted while the unit has 60 damage or more
local OVERLOAD_DAMAGE = 60

local Ranger = {}
local tSilverCivs = {}
local iUnit, iDistrict, iResource = -1, -1, -1
local bBusy = false

local function Log(sText)
    print('[TsoDSE] Ranger: ' .. sText)
end

local function IsSilver(iPlayer)
    local pPlayer = Players[iPlayer]
    local pConfig = PlayerConfigurations[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

-- Finished, unpillaged Ancestral Forests of the player.
-- Test and console hook.
function Ranger.SyncOverload(pUnit) SyncOverload(pUnit) end

function Ranger.CountGroves(iPlayer)
    local iCount = 0
    for _, pDistrict in Players[iPlayer]:GetDistricts():Members() do
        if pDistrict:GetType() == iDistrict and pDistrict:IsComplete() and not pDistrict:IsPillaged() then
            iCount = iCount + 1
        end
    end
    return iCount
end

function Ranger.CountRangers(iPlayer)
    local iCount = 0
    for _, pUnit in Players[iPlayer]:GetUnits():Members() do
        if pUnit:GetType() == iUnit then
            iCount = iCount + 1
        end
    end
    return iCount
end

-- Sets the free places to the target; returns groves, rangers, free.
function Ranger.Reconcile(iPlayer)
    if iUnit < 0 or iDistrict < 0 or iResource < 0 or not IsSilver(iPlayer) or bBusy then
        return nil
    end
    bBusy = true
    local bOk, iGroves, iRangers, iWant = pcall(function()
        local iG, iR = Ranger.CountGroves(iPlayer), Ranger.CountRangers(iPlayer)
        return iG, iR, math.max(0, iG - iR)
    end)
    local iHave = nil
    if bOk then
        local pResources = Players[iPlayer]:GetResources()
        iHave = pResources:GetResourceAmount(iResource)
        if iHave ~= iWant then
            pResources:ChangeResourceAmount(iResource, iWant - iHave)
            Log('player ' .. iPlayer .. ' places ' .. iHave .. ' -> ' .. iWant .. ' (groves ' .. iGroves .. ', rangers ' .. iRangers .. ')')
        end
    else
        Log('reconcile failed for player ' .. iPlayer .. ': ' .. tostring(iGroves))
    end
    bBusy = false
    if bOk then
        return iGroves, iRangers, iWant
    end
    return nil
end

-- ---------------------------------------------------------------- Silver Hair Overload

-- The ability count is set to 1 or 0 from the damage, so repeating a call or loading a game changes nothing.
local function SyncOverload(pUnit)
    if pUnit == nil or pUnit:GetType() ~= iUnit then
        return
    end
    local pAbility = pUnit:GetAbility()
    local bWant = pUnit:GetDamage() >= OVERLOAD_DAMAGE
    local iHave = pAbility:GetAbilityCount(ABILITY_BONUS)
    if bWant and iHave < 1 then
        pAbility:ChangeAbilityCount(ABILITY_BONUS, 1)
        Log('unit ' .. pUnit:GetID() .. ' of player ' .. pUnit:GetOwner() .. ' is below 40 percent health: +5 strength')
    elseif (not bWant) and iHave > 0 then
        pAbility:ChangeAbilityCount(ABILITY_BONUS, -iHave)
        Log('unit ' .. pUnit:GetID() .. ' of player ' .. pUnit:GetOwner() .. ' is above 40 percent health again')
    end
end

local function OnUnitDamageChanged(iPlayer, iUnitID)
    local pPlayer = Players[iPlayer]
    if pPlayer ~= nil and IsSilver(iPlayer) then
        SyncOverload(pPlayer:GetUnits():FindID(iUnitID))
    end
end

local function SyncAllOverload(iPlayer)
    for _, pUnit in Players[iPlayer]:GetUnits():Members() do
        SyncOverload(pUnit)
    end
end

local function OnPlayerTurn(iPlayer)
    Ranger.Reconcile(iPlayer)
    if IsSilver(iPlayer) and iUnit >= 0 then
        SyncAllOverload(iPlayer)
    end
end

-- Unit and district events carry the owner first.
local function OnOwnerEvent(iPlayer)
    if iPlayer ~= nil and iPlayer >= 0 then
        Ranger.Reconcile(iPlayer)
    end
end

local function OnCityTransfered()
    for _, pPlayer in ipairs(PlayerManager.GetAliveMajors()) do
        Ranger.Reconcile(pPlayer:GetID())
    end
end

local function Subscribe(sName, fnAdd)
    local bOk, sErr = pcall(fnAdd)
    if not bOk then
        Log(sName .. ' not available: ' .. tostring(sErr))
    end
end

local function Initialize()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            tSilverCivs[tRow.CivilizationType] = true
        end
    end
    local tUnit, tDistrict, tResource = GameInfo.Units[UNIT_TYPE], GameInfo.Districts[DISTRICT_TYPE], GameInfo.Resources[RESOURCE_TYPE]
    if tUnit == nil or tDistrict == nil or tResource == nil then
        Log('unit, district or resource row missing, module disabled')
        return
    end
    iUnit, iDistrict, iResource = tUnit.Index, tDistrict.Index, tResource.Index

    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurn) end)
    Subscribe('PlayerTurnActivated', function() Events.PlayerTurnActivated.Add(OnPlayerTurn) end)
    Subscribe('UnitAddedToMap', function() Events.UnitAddedToMap.Add(OnOwnerEvent) end)
    Subscribe('UnitDamageChanged', function() Events.UnitDamageChanged.Add(OnUnitDamageChanged) end)
    Subscribe('UnitRemovedFromMap', function() Events.UnitRemovedFromMap.Add(OnOwnerEvent) end)
    Subscribe('DistrictAddedToMap', function() Events.DistrictAddedToMap.Add(OnOwnerEvent) end)
    Subscribe('DistrictRemovedFromMap', function() Events.DistrictRemovedFromMap.Add(OnOwnerEvent) end)
    Subscribe('DistrictPillaged', function() Events.DistrictPillaged.Add(OnOwnerEvent) end)
    Subscribe('CityTransfered', function() Events.CityTransfered.Add(OnCityTransfered) end)

    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Ranger = Ranger
    Log('module initialized')
end

Initialize()
