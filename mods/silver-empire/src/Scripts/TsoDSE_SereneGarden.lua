-- WP8 Serene Garden (Gameplay): the one-time claim of the garden project, its display building, and the carriers that open the project and hold the national Grove bonus.
-- The temple state lives in TsoDSE_StarTemple; this module only reads it and moves it from TERMINATED to GARDEN_SETTLED.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local PROJECT_TYPE = 'PROJECT_TSOD_SILVER_SETTLE_GARDEN'
local DISPLAY_TYPE = 'BUILDING_TSOD_SILVER_SERENE_GARDEN'
local RIGHT_TYPE = 'BUILDING_TSOD_SILVER_GARDEN_RIGHT'
local LEGACY_TYPE = 'BUILDING_TSOD_SILVER_GARDEN_LEGACY'
local ATTACHED_MODIFIER = 'TSOD_SILVER_GARDEN_PROJECT_ALLOW_ATTACHED'
local EVENT_SETTLED = 'TSOD_SILVER_GARDEN_SETTLED'          -- fallback hook handled by TsoDSE_StarTemple

local KEY_CLAIMED = 'TSOD_SILVER_GARDEN_CLAIMED'
local KEY_CITY = 'TSOD_SILVER_GARDEN_CITY_ID'
local KEY_X = 'TSOD_SILVER_GARDEN_X'         -- the garden's city by plot: a captured city gets a new ID
local KEY_Y = 'TSOD_SILVER_GARDEN_Y'
local NOTIFY_SLOT = 'USER_DEFINED_7'

-- Second unlock route beside the RIGHT carrier; set false to test the carrier route alone. Both are closed by the project's one-per-player limit once it is done.
local ATTACH_UNLOCK = true

local Garden = {}
local tSilverCivs = {}
local tAttached = {}            -- [playerID] = true, this session only: a load may drop attached modifiers, so each session attaches once
local iProject, iDisplay, iRight, iLegacy = -1, -1, -1, -1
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

local function CapitalOrFirstCity(iPlayer)
    local pCities = Players[iPlayer]:GetCities()
    local pCapital = pCities:GetCapitalCity()
    if pCapital ~= nil then
        return pCapital
    end
    for _, pCity in pCities:Members() do
        return pCity
    end
    return nil
end

-- Keeps exactly one copy of a carrier building in the player's cities when wanted, none when not.
local function EnsureCarrier(iPlayer, iIndex, bWant)
    if iIndex < 0 then
        return
    end
    local iHave = 0
    for _, pCity in Players[iPlayer]:GetCities():Members() do
        if pCity:GetBuildings():HasBuilding(iIndex) then
            iHave = iHave + 1
            if (not bWant) or iHave > 1 then
                pCity:GetBuildings():RemoveBuilding(iIndex)
                iHave = iHave - 1
            end
        end
    end
    if bWant and iHave == 0 then
        local pCity = CapitalOrFirstCity(iPlayer)
        if pCity ~= nil then
            pCity:GetBuildQueue():CreateBuilding(iIndex)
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

local function CityAt(iX, iY)
    for _, pPlayer in ipairs(PlayerManager.GetAlive()) do
        for _, pCity in pPlayer:GetCities():Members() do
            if pCity:GetX() == iX and pCity:GetY() == iY then
                return pCity
            end
        end
    end
    return nil
end

-- The display building moves with its city to a new owner. It carries the civilization trait, so the engine removes it on capture; it is put back on the same plot.
local function RestoreDisplays()
    if iDisplay < 0 then
        return
    end
    for iPlayer = 0, 62 do
        local pPlayer = Players[iPlayer]
        if pPlayer ~= nil and IsSilver(iPlayer) and pPlayer:GetProperty(KEY_CLAIMED) ~= nil then
            local iX, iY = pPlayer:GetProperty(KEY_X), pPlayer:GetProperty(KEY_Y)
            local pCity = iX ~= nil and iY ~= nil and CityAt(iX, iY) or nil
            if pCity ~= nil and not pCity:GetBuildings():HasBuilding(iDisplay) then
                pCity:GetBuildQueue():CreateBuilding(iDisplay)
                Log('garden display restored at ' .. iX .. ',' .. iY .. ' for player ' .. pCity:GetOwner())
            end
        end
    end
end

local function DisplayExistsAnywhere(iPlayer)
    for _, pCity in Players[iPlayer]:GetCities():Members() do
        if pCity:GetBuildings():HasBuilding(iDisplay) then
            return true
        end
    end
    return false
end

-- The saved claim decides everything: RIGHT while open and unclaimed, LEGACY once claimed, the display building in the claiming city.
function Garden.Sync(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not IsSilver(iPlayer) then
        return
    end
    local bClaimed = pPlayer:GetProperty(KEY_CLAIMED) ~= nil
    local bOpen = (not bClaimed) and TempleState(iPlayer) == 'TERMINATED'
    EnsureCarrier(iPlayer, iRight, bOpen)
    EnsureCarrier(iPlayer, iLegacy, bClaimed)
    if bOpen and ATTACH_UNLOCK and not tAttached[iPlayer] then
        local bOk, sErr = pcall(function() pPlayer:AttachModifierByID(ATTACHED_MODIFIER) end)
        if bOk then
            tAttached[iPlayer] = true
        else
            Log('AttachModifierByID failed: ' .. tostring(sErr))
        end
    end
    if bClaimed and iDisplay >= 0 then
        -- A claim interrupted before the building was made is finished here; a lost city is not replaced.
        local iCity = pPlayer:GetProperty(KEY_CITY)
        local pCity = iCity ~= nil and pPlayer:GetCities():FindID(iCity) or nil
        if pCity ~= nil and pPlayer:GetProperty(KEY_X) == nil then
            pPlayer:SetProperty(KEY_X, pCity:GetX())
            pPlayer:SetProperty(KEY_Y, pCity:GetY())
        end
        if pCity ~= nil and not pCity:GetBuildings():HasBuilding(iDisplay) and not DisplayExistsAnywhere(iPlayer) then
            pCity:GetBuildQueue():CreateBuilding(iDisplay)
        end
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

-- Parameters: playerID, cityID, projectIndex, buildingIndex, x, y, cancelled. The claim is saved before anything is granted, so a second city finishing the same turn gets nothing.
local function OnProjectCompleted(iPlayer, iCity, iProjectIndex, iBuilding, iX, iY, bCancelled)
    if iProjectIndex ~= iProject then
        return
    end
    if bCancelled then
        Log('garden completion event with bCancelled=true ignored')
        return
    end
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not IsSilver(iPlayer) then
        return
    end
    if pPlayer:GetProperty(KEY_CLAIMED) ~= nil then
        Log('player ' .. iPlayer .. ' completed the garden again in city ' .. tostring(iCity) .. ', no second reward')
        return
    end
    if TempleState(iPlayer) ~= 'TERMINATED' then
        Log('player ' .. iPlayer .. ' completed the garden while the temple state is ' .. tostring(TempleState(iPlayer)) .. ', ignored')
        return
    end
    pPlayer:SetProperty(KEY_CLAIMED, 1)
    pPlayer:SetProperty(KEY_CITY, iCity)
    SettleTemple(iPlayer)
    Garden.Sync(iPlayer)
    Notify(iPlayer, iX, iY)
    Log('player ' .. iPlayer .. ' settled the garden in city ' .. tostring(iCity))
end

-- A captured city keeps its buildings and a carrier's bonus follows the city's owner, so a civilization that is not Silver gives both carriers up.
local function StripForeign(iPlayer)
    if Players[iPlayer] ~= nil and not IsSilver(iPlayer) then
        EnsureCarrier(iPlayer, iRight, false)
        EnsureCarrier(iPlayer, iLegacy, false)
    end
end

local function OnPlayerTurn(iPlayer)
    if IsSilver(iPlayer) then
        Garden.Sync(iPlayer)
    else
        StripForeign(iPlayer)
    end
    RestoreDisplays()
end

local function OnCityTransfered()
    for _, pPlayer in ipairs(PlayerManager.GetAlive()) do
        StripForeign(pPlayer:GetID())
    end
    RestoreDisplays()
end

function Garden.IsClaimed(iPlayer)
    return Players[iPlayer] ~= nil and Players[iPlayer]:GetProperty(KEY_CLAIMED) ~= nil
end

function Garden.GetClaimCityID(iPlayer)
    return Players[iPlayer] ~= nil and Players[iPlayer]:GetProperty(KEY_CITY) or nil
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
    iProject = IndexOf(GameInfo.Projects, PROJECT_TYPE)
    iDisplay = IndexOf(GameInfo.Buildings, DISPLAY_TYPE)
    iRight = IndexOf(GameInfo.Buildings, RIGHT_TYPE)
    iLegacy = IndexOf(GameInfo.Buildings, LEGACY_TYPE)
    if iProject < 0 then
        Log('project row missing, module disabled')
        return
    end
    if NotificationTypes ~= nil then
        hNotify = NotificationTypes[NOTIFY_SLOT]
    end

    Subscribe('CityProjectCompleted', function() Events.CityProjectCompleted.Add(OnProjectCompleted) end)
    Subscribe('PlayerTurnStarted', function() GameEvents.PlayerTurnStarted.Add(OnPlayerTurn) end)
    -- Second entry point after a load; Sync is safe to repeat.
    Subscribe('PlayerTurnActivated', function() Events.PlayerTurnActivated.Add(OnPlayerTurn) end)
    Subscribe('CityTransfered', function() Events.CityTransfered.Add(OnCityTransfered) end)

    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_SereneGarden = Garden
    Log('module initialized')
end

Initialize()
