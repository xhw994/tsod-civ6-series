-- WP8 Serene Garden (Gameplay, v2.0): opens the garden wonder in every Silver city after the temple has ended, and settles the temple state once the wonder stands.
-- The temple state lives in TsoDSE_StarTemple; this module only reads it and moves it from TERMINATED to GARDEN_SETTLED.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local WONDER_TYPE = 'BUILDING_TSOD_SILVER_SERENE_GARDEN'
local RIGHT_TYPE = 'BUILDING_TSOD_SILVER_GARDEN_RIGHT'
local EVENT_SETTLED = 'TSOD_SILVER_GARDEN_SETTLED'          -- fallback hook handled by TsoDSE_StarTemple
local NOTIFY_SLOT = 'USER_DEFINED_7'

local Garden = {}
local tSilverCivs = {}
local iWonder, iRight = -1, -1
local hNotify = nil

local function Log(sText)
    print('[TsoDSE] SereneGarden: ' .. sText)
end

local function IsSilver(iPlayer)
    local pPlayer = Players[iPlayer]
    local pConfig = PlayerConfigurations[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

local function TempleModule()
    return ExposedMembers ~= nil and ExposedMembers.TsoDSE_StarTemple or nil
end

-- Through the StarTemple module when reachable, else straight from its saved property (numbers 0..4 in the same order).
local STATE_NAMES = { [0] = 'LOCKED', 'AVAILABLE', 'ALIVE', 'TERMINATED', 'GARDEN_SETTLED' }
local function TempleState(iPlayer)
    local tTemple = TempleModule()
    if tTemple ~= nil and tTemple.GetState ~= nil then
        local bOk, sState = pcall(tTemple.GetState, iPlayer)
        if bOk and sState ~= nil then
            return sState
        end
    end
    local pPlayer = Players[iPlayer]
    return pPlayer ~= nil and STATE_NAMES[pPlayer:GetProperty('TSOD_SILVER_TEMPLE_STATE') or 0] or nil
end

-- True when any city of the player holds the finished wonder.
local function WonderStands(iPlayer)
    if iWonder < 0 then
        return false
    end
    for _, pCity in Players[iPlayer]:GetCities():Members() do
        if pCity:GetBuildings():HasBuilding(iWonder) then
            return true
        end
    end
    return false
end

-- The record in every city when wanted, none when not: it is the wonder's only prerequisite, so the wonder can be built in any Silver city while it is there.
local function EnsureRecords(iPlayer, bWant)
    if iRight < 0 then
        return
    end
    for _, pCity in Players[iPlayer]:GetCities():Members() do
        local bHas = pCity:GetBuildings():HasBuilding(iRight)
        if bWant and not bHas then
            pCity:GetBuildQueue():CreateBuilding(iRight)
        elseif (not bWant) and bHas then
            pCity:GetBuildings():RemoveBuilding(iRight)
        end
    end
end

local function Notify(iPlayer, iX, iY)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not pPlayer:IsHuman() or hNotify == nil then
        return
    end
    local bOk, sErr = pcall(function()
        NotificationManager.SendNotification(iPlayer, hNotify, Locale.Lookup('LOC_TSOD_SILVER_GARDEN_SETTLED_MESSAGE'), Locale.Lookup('LOC_TSOD_SILVER_GARDEN_SETTLED_SUMMARY'), iX, iY)
    end)
    if not bOk then
        Log('notification failed: ' .. tostring(sErr))
    end
end

local function SettleTemple(iPlayer)
    local tTemple = TempleModule()
    if tTemple ~= nil and tTemple.MarkGardenSettled ~= nil then
        local bOk = pcall(tTemple.MarkGardenSettled, iPlayer)
        if bOk then
            return
        end
    end
    Log('StarTemple not reachable, raising GameEvents.' .. EVENT_SETTLED)
    pcall(function() GameEvents[EVENT_SETTLED].Call(iPlayer) end)
end

-- The whole state is read from the temple state and the map: records while the temple has ended and the wonder is not there yet; once it stands,
-- the temple state moves to GARDEN_SETTLED and the records go. Safe to repeat after a load.
function Garden.Sync(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not IsSilver(iPlayer) then
        return
    end
    local sState = TempleState(iPlayer)
    local bStands = WonderStands(iPlayer)
    if bStands and sState == 'TERMINATED' then
        SettleTemple(iPlayer)
        sState = TempleState(iPlayer)
    end
    EnsureRecords(iPlayer, sState == 'TERMINATED' and not bStands)
end

-- Events.WonderCompleted(x, y, buildingIndex, playerIndex, cityID, percent, pillaged): the wonder is on the map, the garden is settled.
local function OnWonderCompleted(iX, iY, iBuilding, iPlayer)
    if iBuilding ~= iWonder or iPlayer == nil or not IsSilver(iPlayer) then
        return
    end
    Garden.Sync(iPlayer)
    Notify(iPlayer, iX, iY)
    Log('player ' .. iPlayer .. ' built the garden at (' .. tostring(iX) .. ',' .. tostring(iY) .. ')')
end

-- A captured city keeps its buildings and a record's effect follows the city's owner, so a civilization that is not Silver gives the record up.
local function StripForeign(iPlayer)
    if Players[iPlayer] ~= nil and not IsSilver(iPlayer) then
        EnsureRecords(iPlayer, false)
    end
end

local function OnPlayerTurn(iPlayer)
    if IsSilver(iPlayer) then
        Garden.Sync(iPlayer)
    else
        StripForeign(iPlayer)
    end
end

local function OnCityTransfered()
    for _, pPlayer in ipairs(PlayerManager.GetAlive()) do
        if IsSilver(pPlayer:GetID()) then
            Garden.Sync(pPlayer:GetID())
        else
            StripForeign(pPlayer:GetID())
        end
    end
end

function Garden.IsClaimed(iPlayer)
    return Players[iPlayer] ~= nil and WonderStands(iPlayer)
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
    local function IndexOf(tInfo, sType)
        local tRow = tInfo ~= nil and tInfo[sType] or nil
        return tRow ~= nil and tRow.Index or -1
    end
    iWonder = IndexOf(GameInfo.Buildings, WONDER_TYPE)
    iRight = IndexOf(GameInfo.Buildings, RIGHT_TYPE)
    if iWonder < 0 then
        Log('wonder row missing, module disabled')
        return
    end
    if NotificationTypes ~= nil then
        hNotify = NotificationTypes[NOTIFY_SLOT]
    end

    Subscribe('WonderCompleted', function() Events.WonderCompleted.Add(OnWonderCompleted) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurn) end)
    -- Second entry point after a load; Sync is safe to repeat.
    Subscribe('PlayerTurnActivated', function() Events.PlayerTurnActivated.Add(OnPlayerTurn) end)
    Subscribe('CityTransfered', function() Events.CityTransfered.Add(OnCityTransfered) end)
    Subscribe('CityAddedToMap', function() Events.CityAddedToMap.Add(function(iPlayer) if iPlayer ~= nil and IsSilver(iPlayer) then Garden.Sync(iPlayer) end end) end)

    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_SereneGarden = Garden
    Log('module initialized')
end

Initialize()
