-- WP7 actions (UI): the Build Watchtower and Twilight of the Stars buttons and the crash confirmation. Display and requests only.
-- The rules are checked again in TsoDSE_Commands and TsoDSE_Watchtower; a click sends the official EXECUTE_SCRIPT unit command.
include("PopupDialog")

local TRAIT_CIV = "TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE"
local TEMPLE_UNIT = "UNIT_TSOD_SILVER_STAR_TEMPLE"
local TOWER_IMPROVEMENT = "IMPROVEMENT_TSOD_SILVER_WATCHTOWER"
local RECON_CLASS = "PROMOTION_CLASS_RECON"
local EVENT_BUILD = "TSOD_SILVER_BUILD_WATCHTOWER"
local EVENT_CRASH = "TSOD_SILVER_CRASH_TEMPLE"
local KEY_CHARGES = "TSOD_SILVER_TOWER_CHARGES"
local INITIAL_CHARGES = 1
local CRASH_RANGE = 1
local ACTIONS_STACK_PATH = "/InGame/UnitPanel/StandardActionsStack"
local OUTER_STACK_PATH = "/InGame/UnitPanel/ActionsStack"
local BASE_PANEL_PATH = "/InGame/UnitPanel/UnitPanelBaseContainer"
local PANEL_PADDING = 18          -- the unit panel's own padding around its action row

-- Own icons first, an official action icon until the art exists.
local TOWER_ICONS = { "ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER", "ICON_IMPROVEMENT_FORT" }
local CRASH_ICONS = { "ICON_UNITOPERATION_TSOD_SILVER_CRASH", "ICON_UNITOPERATION_WMD_STRIKE" }

-- Refusal reasons and their text; the Gameplay side uses the same keys.
local FAIL_TEXT = {
    NOT_SILVER = "LOC_TSOD_SILVER_TOWER_FAIL_NOT_SILVER",
    NO_UNIT = "LOC_TSOD_SILVER_TOWER_FAIL_NO_UNIT",
    NOT_RECON = "LOC_TSOD_SILVER_TOWER_FAIL_NOT_RECON",
    NO_CHARGES = "LOC_TSOD_SILVER_TOWER_FAIL_NO_CHARGES",
    NO_MOVES = "LOC_TSOD_SILVER_TOWER_FAIL_NO_MOVES",
    STALE_PLOT = "LOC_TSOD_SILVER_TOWER_FAIL_STALE_PLOT",
    BLOCKED = "LOC_TSOD_SILVER_TOWER_FAIL_BLOCKED",
    DUPLICATE = "LOC_TSOD_SILVER_TOWER_FAIL_DUPLICATE",
    OCCUPIED = "LOC_TSOD_SILVER_TOWER_FAIL_OCCUPIED",
    INVALID_PLOT = "LOC_TSOD_SILVER_TOWER_FAIL_INVALID_PLOT",
    OWN_LAND = "LOC_TSOD_SILVER_TOWER_FAIL_OWN_LAND",
    AT_WAR = "LOC_TSOD_SILVER_TOWER_FAIL_AT_WAR",
    PLACE_FAILED = "LOC_TSOD_SILVER_TOWER_FAIL_PLACE_FAILED",
}

local m_SilverCivs = {}
local m_ReconTypes = {}
local m_ValidTerrain = {}
local m_ValidFeature = {}
local m_TempleType = -1
local m_TowerIndex = -1
local m_bDirty = true
local m_bMoved = false
local m_Dialog = nil

local function Log(sText)
    print("[TsoDSE] Actions: " .. sText)
end

local function PickIcon(tNames)
    for _, sName in ipairs(tNames) do
        local bOk, sSheet = pcall(function() return (IconManager:FindIconAtlas(sName, 38)) end)
        if bOk and sSheet ~= nil then
            return sName
        end
    end
    return tNames[#tNames]
end

local function IsSilver(iPlayer)
    local pConfig = PlayerConfigurations[iPlayer]
    return pConfig ~= nil and m_SilverCivs[pConfig:GetCivilizationTypeName()] == true
end

local function SelectedLocalUnit()
    local pUnit = UI.GetHeadSelectedUnit()
    local iLocal = Game.GetLocalPlayer()
    if pUnit == nil or iLocal == nil or iLocal < 0 or pUnit:GetOwner() ~= iLocal then
        return nil
    end
    return pUnit
end

-- ---------------------------------------------------------------- requests

local function SendCommand(pUnit, sEvent, bWithPlot)
    local tParams = {}
    tParams[UnitCommandTypes.PARAM_NAME] = sEvent
    if bWithPlot then
        tParams[UnitCommandTypes.PARAM_X] = pUnit:GetX()
        tParams[UnitCommandTypes.PARAM_Y] = pUnit:GetY()
    end
    UnitManager.RequestCommand(pUnit, UnitCommandTypes.EXECUTE_SCRIPT, tParams)
    m_bDirty = true
end

-- ---------------------------------------------------------------- watchtower button

local function TowerCharges(pUnit)
    local iCharges = pUnit:GetProperty(KEY_CHARGES)
    if iCharges == nil then
        return INITIAL_CHARGES
    end
    return iCharges
end

-- A reason key for the disabled tooltip, or nil. The same keys name the Gameplay refusals.
local function TowerBlockReason(pUnit)
    if pUnit:GetMovesRemaining() <= 0 then
        return "NO_MOVES"
    end
    local pPlot = Map.GetPlot(pUnit:GetX(), pUnit:GetY())
    if pPlot == nil then
        return "STALE_PLOT"
    end
    if pPlot:IsCity() or pPlot:GetDistrictType() >= 0 then
        return "BLOCKED"
    end
    local eImprovement = pPlot:GetImprovementType()
    if eImprovement == m_TowerIndex then
        return "DUPLICATE"
    elseif eImprovement >= 0 then
        return "OCCUPIED"
    end
    local eFeature = pPlot:GetFeatureType()
    if not m_ValidTerrain[pPlot:GetTerrainType()] or (eFeature >= 0 and not m_ValidFeature[eFeature]) then
        return "INVALID_PLOT"
    end
    local iLocal = Game.GetLocalPlayer()
    local iOwner = pPlot:GetOwner()
    if iOwner == iLocal then
        return "OWN_LAND"
    elseif iOwner >= 0 and Players[iLocal]:GetDiplomacy():IsAtWarWith(iOwner) then
        return "AT_WAR"
    end
    return nil
end

local function ShowTowerButton(pUnit)
    local iCharges = TowerCharges(pUnit)
    if iCharges < 1 then
        return false
    end
    local sReason = TowerBlockReason(pUnit)
    local sTip = Locale.Lookup("LOC_TSOD_SILVER_TOWER_BUTTON_NAME") .. "[NEWLINE][NEWLINE]" .. Locale.Lookup("LOC_TSOD_SILVER_TOWER_BUTTON_DESCRIPTION")
    if sReason ~= nil then
        sTip = sTip .. "[NEWLINE][NEWLINE][COLOR:Red]" .. Locale.Lookup(FAIL_TEXT[sReason] or FAIL_TEXT.PLACE_FAILED) .. "[ENDCOLOR]"
    end
    Controls.BuildTowerButton:SetToolTipString(sTip)
    Controls.BuildTowerButton:SetDisabled(sReason ~= nil)
    Controls.BuildTowerButton:SetAlpha(sReason ~= nil and 0.7 or 1)
    return true
end

local function OnBuildTower()
    local pUnit = SelectedLocalUnit()
    if pUnit ~= nil and m_ReconTypes[pUnit:GetType()] then
        SendCommand(pUnit, EVENT_BUILD, true)
    end
end

-- ---------------------------------------------------------------- crash button and confirmation

-- Own, allied and other units that the local player can see within range; the Gameplay side removes every unit in range, seen or not.
local function CountVisibleVictims(pUnit)
    local iLocal = Game.GetLocalPlayer()
    local pVisibility = PlayersVisibility[iLocal]
    local pDiplomacy = Players[iLocal]:GetDiplomacy()
    local iOwn, iAllied, iOther = 0, 0, 0
    local iX, iY = pUnit:GetX(), pUnit:GetY()
    for dx = -CRASH_RANGE, CRASH_RANGE do
        for dy = -CRASH_RANGE, CRASH_RANGE do
            local pPlot = Map.GetPlotXYWithRangeCheck(iX, iY, dx, dy, CRASH_RANGE)
            local tUnits = pPlot ~= nil and Units.GetUnitsInPlotLayerID(pPlot:GetX(), pPlot:GetY(), MapLayers.ANY) or nil
            for _, pOther in ipairs(tUnits or {}) do
                local iOwner = pOther:GetOwner()
                if iOwner == iLocal then
                    iOwn = iOwn + 1
                elseif pVisibility ~= nil and pVisibility:IsUnitVisible(pOther) then
                    local bOk, bAlly = pcall(function() return pDiplomacy:HasAllied(iOwner) end)
                    if bOk and bAlly then
                        iAllied = iAllied + 1
                    else
                        iOther = iOther + 1
                    end
                end
            end
        end
    end
    return iOwn, iAllied, iOther
end

-- The crash is a WMD strike on the temple's own tile: the script command arms one weapon, the strike is ordered once the engine reports it usable.
local m_StrikeTries = 0
local m_StrikeUnit = nil

local function TryStrike()
    local pUnit = m_StrikeUnit ~= nil and Players[Game.GetLocalPlayer()]:GetUnits():FindID(m_StrikeUnit) or nil
    local tWeapon = GameInfo.WMDs ~= nil and GameInfo.WMDs["WMD_TSOD_SILVER_STAR_FALL"] or nil
    if pUnit == nil or tWeapon == nil or m_StrikeTries <= 0 then
        m_StrikeUnit = nil
        return
    end
    m_StrikeTries = m_StrikeTries - 1
    local tParams = {}
    tParams[UnitOperationTypes.PARAM_X] = pUnit:GetX()
    tParams[UnitOperationTypes.PARAM_Y] = pUnit:GetY()
    tParams[UnitOperationTypes.PARAM_WMD_TYPE] = tWeapon.Index
    if UnitManager.CanStartOperation(pUnit, UnitOperationTypes.WMD_STRIKE, nil, tParams) then
        UnitManager.RequestOperation(pUnit, UnitOperationTypes.WMD_STRIKE, tParams)
        Log("crash strike requested at (" .. pUnit:GetX() .. "," .. pUnit:GetY() .. ")")
        m_StrikeUnit = nil
    end
end

local function OnCrashConfirmed()
    local pUnit = SelectedLocalUnit()
    if pUnit ~= nil and pUnit:GetType() == m_TempleType then
        SendCommand(pUnit, EVENT_CRASH, false)
        m_StrikeUnit = pUnit:GetID()
        m_StrikeTries = 180
    end
end

local function OnCrashClicked()
    local pUnit = SelectedLocalUnit()
    if pUnit == nil or pUnit:GetType() ~= m_TempleType then
        return
    end
    local iOwn, iAllied, iOther = CountVisibleVictims(pUnit)
    local sText = Locale.Lookup("LOC_TSOD_SILVER_CRASH_CONFIRM") .. "[NEWLINE][NEWLINE]" .. Locale.Lookup("LOC_TSOD_SILVER_CRASH_COUNTS", iOwn, iAllied, iOther)
    m_Dialog:Close()
    m_Dialog:ShowOkCancelDialog(sText, OnCrashConfirmed, function() end)
end

local function ShowCrashButton()
    Controls.CrashButton:SetToolTipString(Locale.Lookup("LOC_TSOD_SILVER_CRASH_BUTTON_NAME") .. "[NEWLINE][NEWLINE]" .. Locale.Lookup("LOC_TSOD_SILVER_CRASH_BUTTON_DESCRIPTION"))
    Controls.CrashButton:SetDisabled(false)
    Controls.CrashButton:SetAlpha(1)
    return true
end

-- ---------------------------------------------------------------- refresh

-- The row grew or shrank after the unit panel laid itself out, so the panel is widened to fit when needed.
local function RelayoutUnitPanel()
    local pStack = ContextPtr:LookUpControl(ACTIONS_STACK_PATH)
    local pOuter = ContextPtr:LookUpControl(OUTER_STACK_PATH)
    local pBase = ContextPtr:LookUpControl(BASE_PANEL_PATH)
    if pStack == nil then
        Controls.FallbackStack:CalculateSize()
        return
    end
    pStack:CalculateSize()
    if pOuter ~= nil and pBase ~= nil then
        pOuter:CalculateSize()
        local iWanted = pOuter:GetSizeX() + PANEL_PADDING
        if iWanted > pBase:GetSizeX() then
            pBase:SetSizeX(iWanted)
        end
    end
end

-- One line per change of what the selection shows, so a missing button can be traced from the log.
local m_sLastTrace = ""

local function TraceRefresh(pUnit, bTower, bCrash)
    local sLine
    if pUnit == nil then
        sLine = "no local unit selected"
    else
        local eType = pUnit:GetType()
        sLine = "unit type " .. tostring(eType) .. ", owner " .. tostring(pUnit:GetOwner()) .. ", silver " .. tostring(IsSilver(pUnit:GetOwner()))
            .. ", recon " .. tostring(m_ReconTypes[eType] == true) .. ", temple " .. tostring(eType == m_TempleType)
            .. ", tower button " .. tostring(bTower) .. ", crash button " .. tostring(bCrash)
    end
    if sLine ~= m_sLastTrace then
        m_sLastTrace = sLine
        Log("refresh: " .. sLine)
    end
end

local function Refresh()
    m_bDirty = false
    local bTower, bCrash = false, false
    local pUnit = SelectedLocalUnit()
    if pUnit ~= nil then
        local eType = pUnit:GetType()
        if eType == m_TempleType and IsSilver(pUnit:GetOwner()) then
            bCrash = ShowCrashButton()
        elseif m_ReconTypes[eType] and IsSilver(pUnit:GetOwner()) then
            bTower = ShowTowerButton(pUnit)
        end
    end
    Controls.BuildTowerButton:SetHide(not bTower)
    Controls.CrashButton:SetHide(not bCrash)
    RelayoutUnitPanel()
    TraceRefresh(pUnit, bTower, bCrash)
end

-- The crash effect: Gameplay writes the crash tile and a counter to ExposedMembers.TsoDSE_CrashFx; every client plays the one-off WMD blast when the counter moves.
-- The effect name is registered in ArtDefs/VFX.artdef (NormalVFX). It is shown only where the local player can see the tile.
local CRASH_EFFECT = "TSOD_SILVER_TEMPLE_CRASH"
local m_iLastCrashFx = 0

local function CrashFxCounter()
    local tFx = ExposedMembers ~= nil and ExposedMembers.TsoDSE_CrashFx or nil
    return tFx ~= nil and tFx.seq or 0, tFx
end

local function PlayCrashEffect()
    local iSeq, tFx = CrashFxCounter()
    if iSeq == m_iLastCrashFx then
        return
    end
    m_iLastCrashFx = iSeq
    if tFx == nil then
        return
    end
    local iLocal = Game.GetLocalPlayer()
    local bVisible = true
    if iLocal ~= nil and iLocal >= 0 then
        local bOk, bResult = pcall(function() return Players[iLocal]:GetVisibility():IsVisible(tFx.x, tFx.y) end)
        if bOk then
            bVisible = bResult == true
        end
    end
    if bVisible then
        local bOk, sErr = pcall(function() WorldView.PlayEffectAtXY(CRASH_EFFECT, tFx.x, tFx.y, true) end)
        Log("crash effect at (" .. tFx.x .. "," .. tFx.y .. ") " .. (bOk and "played" or ("failed: " .. tostring(sErr))))
    end
end

local function OnUpdate()
    if m_StrikeUnit ~= nil then
        TryStrike()
    end
    PlayCrashEffect()
    if m_bDirty then
        Refresh()
    end
end

local function MarkDirty()
    m_bDirty = true
end

-- Moves both buttons into the unit panel's action row once the game view exists; they stay in the fallback stack if the row is not found.
local function MoveIntoUnitPanel()
    if m_bMoved then
        return
    end
    local pStack = ContextPtr:LookUpControl(ACTIONS_STACK_PATH)
    if pStack == nil then
        Log("unit panel action row not found, buttons stay in the fallback stack")
        return
    end
    Controls.BuildTowerButton:ChangeParent(pStack)
    Controls.CrashButton:ChangeParent(pStack)
    m_bMoved = true
    MarkDirty()
end

-- ---------------------------------------------------------------- start-up

local function CollectData()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            m_SilverCivs[tRow.CivilizationType] = true
        end
    end
    local tTemple = GameInfo.Units[TEMPLE_UNIT]
    if tTemple ~= nil then
        m_TempleType = tTemple.Index
    end
    local tTower = GameInfo.Improvements[TOWER_IMPROVEMENT]
    if tTower ~= nil then
        m_TowerIndex = tTower.Index
    end
    for tRow in GameInfo.Units() do
        if tRow.PromotionClass == RECON_CLASS and tRow.Domain == "DOMAIN_LAND" then
            m_ReconTypes[tRow.Index] = true
        end
    end
    for tRow in GameInfo.Improvement_ValidTerrains() do
        if tRow.ImprovementType == TOWER_IMPROVEMENT and GameInfo.Terrains[tRow.TerrainType] ~= nil then
            m_ValidTerrain[GameInfo.Terrains[tRow.TerrainType].Index] = true
        end
    end
    for tRow in GameInfo.Improvement_ValidFeatures() do
        if tRow.ImprovementType == TOWER_IMPROVEMENT and GameInfo.Features[tRow.FeatureType] ~= nil then
            m_ValidFeature[GameInfo.Features[tRow.FeatureType].Index] = true
        end
    end
end

-- The per-frame update may not run for a context nobody shows, so a selection change also refreshes at once.
local function OnSelectionChanged()
    Log("selection changed")
    Refresh()
end

local function OnInit()
    -- An added in-game context starts hidden, and a hidden context gets no per-frame update.
    ContextPtr:SetHide(false)
    CollectData()
    m_Dialog = PopupDialog:new("TsoDSE_CrashDialog")
    Controls.BuildTowerIcon:SetIcon(PickIcon(TOWER_ICONS))
    Controls.CrashIcon:SetIcon(PickIcon(CRASH_ICONS))
    Controls.BuildTowerButton:RegisterCallback(Mouse.eLClick, OnBuildTower)
    Controls.CrashButton:RegisterCallback(Mouse.eLClick, OnCrashClicked)
    m_iLastCrashFx = CrashFxCounter()
    ContextPtr:SetUpdate(OnUpdate)

    Events.UnitSelectionChanged.Add(OnSelectionChanged)
    Events.UnitMoveComplete.Add(MarkDirty)
    Events.UnitMovementPointsChanged.Add(MarkDirty)
    Events.UnitMovementPointsCleared.Add(MarkDirty)
    Events.UnitMovementPointsRestored.Add(MarkDirty)
    Events.UnitRemovedFromMap.Add(MarkDirty)
    Events.UnitUpgraded.Add(MarkDirty)
    Events.ImprovementAddedToMap.Add(MarkDirty)
    Events.ImprovementChanged.Add(MarkDirty)
    Events.PlayerTurnActivated.Add(MarkDirty)
    Events.LocalPlayerChanged.Add(MarkDirty)
    MoveIntoUnitPanel()
    local iCivs, iRecon = 0, 0
    for _ in pairs(m_SilverCivs) do iCivs = iCivs + 1 end
    for _ in pairs(m_ReconTypes) do iRecon = iRecon + 1 end
    Log("ready: silver civs " .. iCivs .. ", recon unit types " .. iRecon .. ", temple type " .. m_TempleType .. ", tower index " .. m_TowerIndex .. ", buttons in unit panel " .. tostring(m_bMoved))
    local bOk, sState = pcall(function()
        return "context hidden " .. tostring(ContextPtr:IsHidden()) .. ", size " .. tostring(ContextPtr:GetSizeX()) .. "x" .. tostring(ContextPtr:GetSizeY())
    end)
    Log(bOk and sState or ("context state unreadable: " .. tostring(sState)))
end

Log("script loaded")
Events.LoadGameViewStateDone.Add(OnInit)
