-- WP7 actions (UI): the Build Watchtower and Twilight of the Stars buttons and the crash confirmation. Display and requests only.
-- The rules are checked again in TsoDSE_Commands and TsoDSE_Watchtower; a click sends the official EXECUTE_SCRIPT unit command.
include("PopupDialog")

local TRAIT_CIV = "TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE"
local TEMPLE_UNIT = "UNIT_TSOD_SILVER_STAR_TEMPLE"
local TOWER_IMPROVEMENT = "IMPROVEMENT_TSOD_SILVER_WATCHTOWER"
local LUMBER_MILL_IMPROVEMENT = "IMPROVEMENT_LUMBER_MILL"
local FABRICATOR_IMPROVEMENT = "IMPROVEMENT_TSOD_SILVER_LUMBER_MILL"
local BUILDER_UNIT = "UNIT_BUILDER"
local RANGER_UNIT = "UNIT_TSOD_SILVER_RANGER"   -- the only unit that builds Watchtowers
local EVENT_BUILD = "TSOD_SILVER_BUILD_WATCHTOWER"
local EVENT_CRASH = "TSOD_SILVER_CRASH_TEMPLE"
local HERO_UNITS = { "UNIT_TSOD_SILVER_HERO_SOLDRIN", "UNIT_TSOD_SILVER_SOLDRINA", "UNIT_TSOD_SILVER_DELIN" }   -- exist only with the Heroes & Legends mode; the form is the index
local EVENT_SWITCH_TO = { "TSOD_SILVER_SOLDRIN_SWITCH_TO_1", "TSOD_SILVER_SOLDRIN_SWITCH_TO_2", "TSOD_SILVER_SOLDRIN_SWITCH_TO_3" }
local EVENT_CAST = "TSOD_SILVER_SOLDRIN_CAST_SKILL"
local KEY_HERO_FORM = "TSOD_SOLDRIN_FORM"             -- Player properties: the hero record kept by Compat/TsoDSE_Compat_Heroes.lua
local KEY_HERO_CAST_TURN = "TSOD_SOLDRIN_CAST_TURN"
local KEY_HERO_LIFESPAN = "TSOD_SOLDRIN_LIFESPAN"
local LAST_LIFESPAN = 1   -- as in Compat/TsoDSE_Compat_Heroes.lua: the last turn allows only form 1
local KEY_HERO_CHARGES = "TSOD_SOLDRIN_CHARGES"
local KEY_HERO_BODY = "TSOD_SOLDRIN_BODY"
local KEY_HERO_SELECT = "TSOD_SOLDRIN_SELECT"
local KEY_HERO_UNIT = "TSOD_SOLDRIN_HERO"
local KEY_HERO_SPOT_X, KEY_HERO_SPOT_Y = "TSOD_SOLDRIN_SPOT_X", "TSOD_SOLDRIN_SPOT_Y"
local SPOT_LINES = { "LOC_TSOD_SOLDRIN_SPOT_1", "LOC_TSOD_SOLDRIN_SPOT_2", "LOC_TSOD_SOLDRIN_SPOT_3" }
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
local HERO_SWITCH_ICONS = {
    { "ICON_UNITOPERATION_TSOD_SOLDRIN_TO_1", "ICON_UNITCOMMAND_FORM_CORPS", "ICON_UNITOPERATION_REST_REPAIR" },
    { "ICON_UNITOPERATION_TSOD_SOLDRIN_TO_2", "ICON_UNITCOMMAND_FORM_CORPS", "ICON_UNITOPERATION_REST_REPAIR" },
    { "ICON_UNITOPERATION_TSOD_SOLDRIN_TO_3", "ICON_UNITCOMMAND_FORM_ARMY",  "ICON_UNITCOMMAND_FORM_CORPS" },
}
local HERO_SKILL_ICONS = {
    { "ICON_UNITOPERATION_TSOD_SOLDRIN_SKILL_1", "ICON_UNITOPERATION_RESOURCE_INSPIRE", "ICON_UNITOPERATION_WMD_STRIKE" },
    { "ICON_UNITOPERATION_TSOD_SOLDRIN_SKILL_2", "ICON_UNITOPERATION_RESOURCE_INSPIRE", "ICON_UNITOPERATION_WMD_STRIKE" },
    { "ICON_UNITOPERATION_TSOD_SOLDRIN_SKILL_3", "ICON_UNITOPERATION_RESOURCE_INSPIRE", "ICON_UNITOPERATION_WMD_STRIKE" },
}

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
local m_BuilderType = -1
local m_LumberMillHash = nil
local m_FabricatorHash = nil
local m_HeroTypes = {}   -- unit type index -> true, for the three bodies
local m_iSelectedFx = 0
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

-- ---------------------------------------------------------------- Soldrin buttons

local SKILL_NAME = { "LOC_TSOD_SOLDRIN_SKILL_1_NAME", "LOC_TSOD_SOLDRIN_SKILL_2_NAME", "LOC_TSOD_SOLDRIN_SKILL_3_NAME" }
local SKILL_DESCRIPTION = { "LOC_TSOD_SOLDRIN_SKILL_1_DESCRIPTION", "LOC_TSOD_SOLDRIN_SKILL_2_DESCRIPTION", "LOC_TSOD_SOLDRIN_SKILL_3_DESCRIPTION" }

local function HeroForm(pUnit)
    local iForm = Players[pUnit:GetOwner()]:GetProperty(KEY_HERO_FORM)
    if iForm == nil or iForm < 1 or iForm > 3 then
        return 1
    end
    return iForm
end

local FORM_NAME = { "LOC_ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN_NAME", "LOC_ABILITY_TSOD_SOLDRIN_FORM_SOLDRINA_NAME", "LOC_ABILITY_TSOD_SOLDRIN_FORM_DELIN_NAME" }

-- The two switch buttons lead to the next form and the one after it.
local function SwitchTargets(iForm)
    return iForm % 3 + 1, (iForm + 1) % 3 + 1
end

-- The reason text key when a switch to iTarget is refused now, or nil; the Gameplay side checks the same rules.
local function SwitchBlockText(pUnit, iTarget)
    local pPlayer = Players[pUnit:GetOwner()]
    if pUnit:GetMovesRemaining() <= 0 then
        return "LOC_TSOD_SOLDRIN_FAIL_NO_MOVES"
    end
    local bOk, iAttacks = pcall(function() return pUnit:GetAttacksRemaining() end)
    if bOk and iAttacks ~= nil and iAttacks <= 0 then
        return "LOC_TSOD_SOLDRIN_FAIL_ATTACKED"
    end
    if pPlayer:GetProperty(KEY_HERO_CAST_TURN) == Game.GetCurrentGameTurn() then
        return "LOC_TSOD_SOLDRIN_FAIL_CAST"
    end
    local iLife = pPlayer:GetProperty(KEY_HERO_LIFESPAN)
    if iTarget ~= 1 and iLife ~= nil and iLife <= LAST_LIFESPAN then
        return "LOC_TSOD_SOLDRIN_FAIL_LAST_TURN"
    end
    return nil
end

local function LifespanLine(pUnit)
    local iLife = Players[pUnit:GetOwner()]:GetProperty(KEY_HERO_LIFESPAN)
    if iLife == nil then
        return ""
    end
    return "[NEWLINE][NEWLINE]" .. Locale.Lookup("LOC_TSOD_SOLDRIN_LIFESPAN_LEFT", iLife)
end

local function ShowSwitchButton(pButton, pUnit, iTarget)
    local sBlock = SwitchBlockText(pUnit, iTarget)
    local sTip = Locale.Lookup("LOC_TSOD_SOLDRIN_SWITCH_TO", Locale.Lookup(FORM_NAME[iTarget])) .. "[NEWLINE][NEWLINE]"
        .. Locale.Lookup("LOC_TSOD_SOLDRIN_SWITCH_DESCRIPTION") .. LifespanLine(pUnit)
    if sBlock ~= nil then
        sTip = sTip .. "[NEWLINE][NEWLINE][COLOR:Red]" .. Locale.Lookup(sBlock) .. "[ENDCOLOR]"
    end
    pButton:SetToolTipString(sTip)
    pButton:SetDisabled(sBlock ~= nil)
    pButton:SetAlpha(sBlock ~= nil and 0.7 or 1)
end

local function SkillBlockText(pUnit, iForm)
    local iOwner = pUnit:GetOwner()
    local pPlayer = Players[iOwner]
    local iCharges = pPlayer ~= nil and pPlayer:GetProperty(KEY_HERO_CHARGES) or nil
    if iCharges ~= nil and iCharges < 1 then
        return "LOC_TSOD_SOLDRIN_FAIL_NO_CHARGES"
    end
    if pUnit:GetMovesRemaining() <= 0 then
        return "LOC_TSOD_SOLDRIN_FAIL_NO_MOVES"
    end
    local iX, iY = pUnit:GetX(), pUnit:GetY()
    if iForm == 1 then
        -- Wind's Blessing: requires at least one adjacent friendly ranged or siege unit (excluding self).
        if Units ~= nil and Map ~= nil and Map.GetPlotXYWithRangeCheck ~= nil then
            for dx = -1, 1 do
                for dy = -1, 1 do
                    local pPlot = Map.GetPlotXYWithRangeCheck(iX, iY, dx, dy, 1)
                    if pPlot ~= nil then
                        for _, pOther in ipairs(Units.GetUnitsInPlotLayerID(pPlot:GetX(), pPlot:GetY(), MapLayers.ANY) or {}) do
                            if pOther ~= pUnit and pOther:GetID() ~= pUnit:GetID() and pOther:GetOwner() == iOwner then
                                local tInfo = GameInfo.Units[pOther:GetType()]
                                if tInfo ~= nil and ((tInfo.RangedCombat or 0) > 0 or (tInfo.Bombard or 0) > 0) then
                                    return nil
                                end
                            end
                        end
                    end
                end
            end
            return "LOC_TSOD_SOLDRIN_FAIL_NO_TARGET"
        end
    elseif iForm == 2 then
        -- Tavern Gossip: requires an unvisited foreign city within 2 tiles.
        if Map ~= nil and Map.GetPlotDistance ~= nil and Players ~= nil then
            local bOnlyGossiped = false
            local iSlots = PlayerManager ~= nil and PlayerManager.GetWasEverAliveCount ~= nil and 64 or 64
            for iOther = 0, iSlots - 1 do
                local pOther = Players[iOther]
                if iOther ~= iOwner and pOther ~= nil and (pOther.IsAlive == nil or pOther:IsAlive()) and pOther.GetCities ~= nil then
                    local bValidCiv = (pOther.IsMajor ~= nil and pOther:IsMajor()) or (pOther.GetInfluence ~= nil and pOther:GetInfluence() ~= nil)
                    if bValidCiv then
                        for _, pCity in pOther:GetCities():Members() do
                            if Map.GetPlotDistance(iX, iY, pCity:GetX(), pCity:GetY()) <= 2 then
                                if pCity:GetProperty("TSOD_SOLDRIN_GOSSIP_" .. iOwner) == 1 then
                                    bOnlyGossiped = true
                                else
                                    return nil
                                end
                            end
                        end
                    end
                end
            end
            return bOnlyGossiped and "LOC_TSOD_SOLDRIN_FAIL_GOSSIPED" or "LOC_TSOD_SOLDRIN_FAIL_NO_CITY"
        end
    elseif iForm == 3 then
        -- Winter Wind: requires an adjacent enemy military unit.
        if Units ~= nil and Map ~= nil and Map.GetPlotXYWithRangeCheck ~= nil and pPlayer ~= nil and pPlayer.GetDiplomacy ~= nil then
            local pDiplo = pPlayer:GetDiplomacy()
            for dx = -1, 1 do
                for dy = -1, 1 do
                    local pPlot = Map.GetPlotXYWithRangeCheck(iX, iY, dx, dy, 1)
                    if pPlot ~= nil then
                        for _, pOther in ipairs(Units.GetUnitsInPlotLayerID(pPlot:GetX(), pPlot:GetY(), MapLayers.ANY) or {}) do
                            local iOther = pOther:GetOwner()
                            if iOther ~= iOwner and pDiplo:IsAtWarWith(iOther) then
                                local tInfo = GameInfo.Units[pOther:GetType()]
                                if tInfo ~= nil and ((tInfo.Combat or 0) > 0 or (tInfo.RangedCombat or 0) > 0 or (tInfo.Bombard or 0) > 0) then
                                    return nil
                                end
                            end
                        end
                    end
                end
            end
            return "LOC_TSOD_SOLDRIN_FAIL_NO_TARGET"
        end
    end
    return nil
end

local function ShowHeroButtons(pUnit)
    local iForm = HeroForm(pUnit)
    local iNext, iOther = SwitchTargets(iForm)
    Controls.SoldrinSwitchIcon:SetIcon(PickIcon(HERO_SWITCH_ICONS[iNext]))
    Controls.SoldrinSwitchAltIcon:SetIcon(PickIcon(HERO_SWITCH_ICONS[iOther]))
    Controls.SoldrinSkillIcon:SetIcon(PickIcon(HERO_SKILL_ICONS[iForm]))
    ShowSwitchButton(Controls.SoldrinSwitchButton, pUnit, iNext)
    ShowSwitchButton(Controls.SoldrinSwitchAltButton, pUnit, iOther)
    local sBlock = SkillBlockText(pUnit, iForm)
    local sSkillTip = Locale.Lookup(SKILL_NAME[iForm]) .. "[NEWLINE][NEWLINE]" .. Locale.Lookup(SKILL_DESCRIPTION[iForm]) .. LifespanLine(pUnit)
    if sBlock ~= nil then
        sSkillTip = sSkillTip .. "[NEWLINE][NEWLINE][COLOR:Red]" .. Locale.Lookup(sBlock) .. "[ENDCOLOR]"
    end
    Controls.SoldrinSkillButton:SetToolTipString(sSkillTip)
    Controls.SoldrinSkillButton:SetDisabled(sBlock ~= nil)
    Controls.SoldrinSkillButton:SetAlpha(sBlock ~= nil and 0.7 or 1)
    return true
end

-- After a form switch the new body is selected for the player: the script writes the new body's id to the record, and this runs every frame
-- until the UI knows that unit (it can lag a moment behind the Gameplay side), then selects it once.
local function SelectNewHeroBody()
    local iLocal = Game.GetLocalPlayer()
    if iLocal == nil or iLocal < 0 then
        return
    end
    local iWanted = Players[iLocal]:GetProperty(KEY_HERO_SELECT)
    if iWanted == nil or iWanted == m_iSelectedFx then
        return
    end
    local pUnit = Players[iLocal]:GetUnits():FindID(iWanted)
    if pUnit ~= nil then
        m_iSelectedFx = iWanted
        UI.SelectUnit(pUnit)
        UI.LookAtPlot(pUnit:GetX(), pUnit:GetY())
        m_bDirty = true
    end
end

local function OnHeroSwitch(iSlot)
    local pUnit = SelectedLocalUnit()
    if pUnit ~= nil and m_HeroTypes[pUnit:GetType()] == true then
        local iNext, iOther = SwitchTargets(HeroForm(pUnit))
        SendCommand(pUnit, EVENT_SWITCH_TO[iSlot == 1 and iNext or iOther], false)
    end
end

local function OnHeroSkill()
    local pUnit = SelectedLocalUnit()
    if pUnit ~= nil and m_HeroTypes[pUnit:GetType()] == true then
        SendCommand(pUnit, EVENT_CAST, false)
    end
end

-- ---------------------------------------------------------------- the resting hero (#53) and the last changing spot

local m_iSpotLine = 0
local m_iDownX, m_iDownY = nil, nil

-- The local player's hero unit while another unit is its body, and that body.
local function RestingHero()
    local iLocal = Game.GetLocalPlayer()
    local pPlayer = iLocal ~= nil and iLocal >= 0 and Players[iLocal] or nil
    if pPlayer == nil then
        return nil
    end
    local iHero, iBody = pPlayer:GetProperty(KEY_HERO_UNIT), pPlayer:GetProperty(KEY_HERO_BODY)
    local pHero = iHero ~= nil and pPlayer:GetUnits():FindID(iHero) or nil
    if pHero == nil then
        return nil
    end
    return pHero, iBody ~= iHero, iBody ~= nil and pPlayer:GetUnits():FindID(iBody) or nil
end

-- The model is tipped over into the ground and tipped back when the hero plays again. A damage kill would hide it too, but
-- nothing brings a one-member unit back; a move resets the tilt, so this runs every frame.
local function HideRestingHero()
    local pHero, bResting = RestingHero()
    if pHero == nil or SimUnitSystem == nil then
        return
    end
    local tState = SimUnitSystem.GetVisMemberState(pHero, 0)
    if tState == nil or tState.Pitch == nil then
        return
    end
    local bTipped = math.abs(tState.Pitch) > 1
    if bResting ~= bTipped then
        SimUnitSystem.SetVisMemberPitchRoll(pHero, 0, bResting and math.pi or 0, 0)
    end
end

-- A click that lands on the resting hero passes to its body.
local function RedirectFromRestingHero()
    local pSelected = SelectedLocalUnit()
    local pHero, bResting, pBody = RestingHero()
    if pSelected ~= nil and bResting and pBody ~= nil and pSelected:GetID() == pHero:GetID() then
        UI.DeselectAllUnits()
        UI.SelectUnit(pBody)
        return true
    end
    return false
end

local function ShowSpotJoke(iPlot)
    local iLocal = Game.GetLocalPlayer()
    local pPlayer = iLocal ~= nil and iLocal >= 0 and Players[iLocal] or nil
    local iX = pPlayer ~= nil and pPlayer:GetProperty(KEY_HERO_SPOT_X) or nil
    local iY = pPlayer ~= nil and pPlayer:GetProperty(KEY_HERO_SPOT_Y) or nil
    local pPlot = iX ~= nil and Map.GetPlot(iX, iY) or nil
    if pPlot == nil or pPlot:GetIndex() ~= iPlot then
        return false
    end
    local _, _, pBody = RestingHero()
    if pBody ~= nil and pBody:GetX() == iX and pBody:GetY() == iY then
        return false      -- still standing on it: the click is for the unit
    end
    m_iSpotLine = m_iSpotLine % #SPOT_LINES + 1
    UI.AddWorldViewText(EventSubTypes.PLOT, Locale.Lookup(SPOT_LINES[m_iSpotLine]), iX, iY, 0)
    Log("changing spot clicked at " .. iX .. "," .. iY)
    return true
end

-- Watches left clicks on the map without taking them: a press and release in place on the spot tells the joke.
local function OnInput(pInput)
    local iMessage = pInput:GetMessageType()
    if iMessage == MouseEvents.LButtonDown then
        m_iDownX, m_iDownY = pInput:GetX(), pInput:GetY()
    elseif iMessage == MouseEvents.LButtonUp and m_iDownX ~= nil then
        if math.abs(pInput:GetX() - m_iDownX) + math.abs(pInput:GetY() - m_iDownY) < 8 then
            ShowSpotJoke(UI.GetCursorPlotID())
        end
        m_iDownX = nil
    end
    return false
end

local function OnCrashConfirmed()
    local pUnit = SelectedLocalUnit()
    if pUnit ~= nil and pUnit:GetType() == m_TempleType then
        SendCommand(pUnit, EVENT_CRASH, false)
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
    local bTower, bCrash, bHero = false, false, false
    local pUnit = SelectedLocalUnit()
    if pUnit ~= nil then
        local eType = pUnit:GetType()
        if m_HeroTypes[eType] == true and Players[pUnit:GetOwner()]:GetProperty(KEY_HERO_BODY) == pUnit:GetID() then
            bHero = ShowHeroButtons(pUnit)
        elseif eType == m_TempleType and IsSilver(pUnit:GetOwner()) then
            bCrash = ShowCrashButton()
        elseif m_ReconTypes[eType] and IsSilver(pUnit:GetOwner()) then
            bTower = ShowTowerButton(pUnit)
        end
    end
    Controls.BuildTowerButton:SetHide(not bTower)
    Controls.CrashButton:SetHide(not bCrash)
    Controls.SoldrinSwitchButton:SetHide(not bHero)
    Controls.SoldrinSwitchAltButton:SetHide(not bHero)
    Controls.SoldrinSkillButton:SetHide(not bHero)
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

-- Ancient Fabricator replaces the vanilla Lumber Mill for Silver Empire in the Builder panel without overwriting UnitPanel.lua.
-- Copies the Fabricator action onto Lumber Mill's slot, hides the duplicate button, and redirects the Recommended button if needed.
local function ReplaceBuilderLumberMill()
    if m_LumberMillHash == nil or m_FabricatorHash == nil or m_BuilderType < 0 then
        return
    end
    local pUnit = SelectedLocalUnit()
    if pUnit == nil or pUnit:GetType() ~= m_BuilderType or not IsSilver(pUnit:GetOwner()) then
        return
    end
    local pPanel = ContextPtr:LookUpControl("/InGame/UnitPanel/BuildActionsPanel")
    local pStack = ContextPtr:LookUpControl("/InGame/UnitPanel/BuildActionsStack")
    if pPanel == nil or pStack == nil or (pPanel.IsHidden ~= nil and pPanel:IsHidden()) or pStack.GetChildren == nil then
        return
    end
    local pLumberBtn, pLumberIcon = nil, nil
    local pFabBtn = nil
    for _, pCol in ipairs(pStack:GetChildren() or {}) do
        if pCol.GetChildren ~= nil then
            for _, pRow in ipairs(pCol:GetChildren() or {}) do
                if pRow.GetChildren ~= nil then
                    for _, pBtn in ipairs(pRow:GetChildren() or {}) do
                        if pBtn.GetVoid1 ~= nil and (pBtn.IsHidden == nil or not pBtn:IsHidden()) then
                            local iVoid = pBtn:GetVoid1()
                            if iVoid == m_LumberMillHash then
                                pLumberBtn = pBtn
                                if pBtn.GetChildren ~= nil then
                                    for _, pChild in ipairs(pBtn:GetChildren() or {}) do
                                        if pChild.GetID ~= nil and pChild:GetID() == "UnitActionIcon" then
                                            pLumberIcon = pChild
                                            break
                                        end
                                    end
                                end
                            elseif iVoid == m_FabricatorHash then
                                pFabBtn = pBtn
                            end
                        end
                    end
                end
            end
        end
    end
    if pLumberBtn ~= nil then
        if pFabBtn ~= nil then
            pLumberBtn:SetVoid1(m_FabricatorHash)
            pLumberBtn:SetDisabled(pFabBtn:IsDisabled())
            pLumberBtn:SetAlpha(pFabBtn:GetAlpha())
            pLumberBtn:SetToolTipString(pFabBtn:GetToolTipString())
            if pLumberIcon ~= nil and IconManager ~= nil then
                local iX, iY, sSheet = IconManager:FindIconAtlas("ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL", 38)
                if sSheet ~= nil then
                    pLumberIcon:SetTexture(iX, iY, sSheet)
                end
            end
            pFabBtn:SetHide(true)
        else
            pLumberBtn:SetHide(true)
        end
    end
    local pRecBtn = ContextPtr:LookUpControl("/InGame/UnitPanel/RecommendedActionButton")
    local pRecIcon = ContextPtr:LookUpControl("/InGame/UnitPanel/RecommendedActionIcon")
    if pRecBtn ~= nil and pRecBtn.GetVoid1 ~= nil and (pRecBtn.IsHidden == nil or not pRecBtn:IsHidden())
        and pRecBtn:GetVoid1() == m_LumberMillHash then
        pRecBtn:SetVoid1(m_FabricatorHash)
        if pFabBtn ~= nil then
            local bDis = pFabBtn:IsDisabled()
            pRecBtn:SetDisabled(bDis)
            if pRecIcon ~= nil then
                pRecIcon:SetAlpha(bDis and 0.4 or 1)
            end
            pRecBtn:SetToolTipString(Locale.Lookup("LOC_HUD_UNIT_PANEL_RECOMMENDED") .. ":[NEWLINE]" .. pFabBtn:GetToolTipString())
        end
        if pRecIcon ~= nil and IconManager ~= nil then
            local iX, iY, sSheet = IconManager:FindIconAtlas("ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL", 38)
            if sSheet ~= nil then
                pRecIcon:SetTexture(iX, iY, sSheet)
            end
        end
    end
end

local function OnUpdate()
    PlayCrashEffect()
    if next(m_HeroTypes) ~= nil then
        SelectNewHeroBody()
        HideRestingHero()
    end
    if m_bDirty then
        Refresh()
    end
    ReplaceBuilderLumberMill()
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
    Controls.SoldrinSwitchButton:ChangeParent(pStack)
    Controls.SoldrinSwitchAltButton:ChangeParent(pStack)
    Controls.SoldrinSkillButton:ChangeParent(pStack)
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
    local tBuilder = GameInfo.Units[BUILDER_UNIT]
    if tBuilder ~= nil then
        m_BuilderType = tBuilder.Index
    end
    local tLumber = GameInfo.Improvements[LUMBER_MILL_IMPROVEMENT]
    if tLumber ~= nil then
        m_LumberMillHash = tLumber.Hash
    end
    local tFab = GameInfo.Improvements[FABRICATOR_IMPROVEMENT]
    if tFab ~= nil then
        m_FabricatorHash = tFab.Hash
    end
    for _, sType in ipairs(HERO_UNITS) do
        local tHero = GameInfo.Units[sType]
        if tHero ~= nil then
            m_HeroTypes[tHero.Index] = true
        end
    end
    local tTower = GameInfo.Improvements[TOWER_IMPROVEMENT]
    if tTower ~= nil then
        m_TowerIndex = tTower.Index
    end
    local tRanger = GameInfo.Units[RANGER_UNIT]
    if tRanger ~= nil then
        m_ReconTypes[tRanger.Index] = true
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
    if not RedirectFromRestingHero() then
        Refresh()
    end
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
    if next(m_HeroTypes) ~= nil then
        m_iSelectedFx = Players[Game.GetLocalPlayer()] ~= nil and Players[Game.GetLocalPlayer()]:GetProperty(KEY_HERO_SELECT) or 0
        Controls.SoldrinSwitchIcon:SetIcon(PickIcon(HERO_SWITCH_ICONS[2]))
        Controls.SoldrinSkillIcon:SetIcon(PickIcon(HERO_SKILL_ICONS[1]))
        Controls.SoldrinSwitchAltIcon:SetIcon(PickIcon(HERO_SWITCH_ICONS[3]))
        Controls.SoldrinSwitchButton:RegisterCallback(Mouse.eLClick, function() OnHeroSwitch(1) end)
        Controls.SoldrinSwitchAltButton:RegisterCallback(Mouse.eLClick, function() OnHeroSwitch(2) end)
        Controls.SoldrinSkillButton:RegisterCallback(Mouse.eLClick, OnHeroSkill)
        ContextPtr:SetInputHandler(OnInput, true)
    end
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
