-- Gorgon Platform (Gameplay): module switching, aura marks, the farming / signal-station / air-lift ledger, engineering charges and the AI switcher.
-- The modifiers read plot-property bits written here; the UI sends TsoDCE_GorgonSwitch / TsoDCE_GorgonEngineer / TsoDCE_GorgonBorders and reads unit properties.
-- Modules: 1 combat (default), 2 support, 3 farm. Property keys, bit widths and commands follow the frozen contract in docs/gorgon-impl-plan.md section 4.
--
-- Unit property TSOD_CE_GORGON_PREVIEW is a ';'-joined KEY=VALUE string read by UI/TsoDCE_GorgonModal.lua (lists use ','):
--   X, Y (the plot it was written for), COOLDOWN (cooldown turns outside own land), M1_UNITS / M2_UNITS (own units inside the aura),
--   M2_CITIES / M2_FAVOR / M2_GOLD (foreign cities the station covers and what they pay), ENG / ENG_MAX / ENG_KINDS (charges, and the kinds buildable on this plot),
--   M3_BOOST (worked plots +50%), M3_PROXY (unworked plots credited), M3_RATE (percent credited), M3_<YIELD> (extra yield per turn, both parts),
--   M3_STRAT / M3_LUX (RESOURCE_* air-lifted, an empty value means none), M3_LUXGOLD (gold for luxuries already owned).
-- The preview is what this plot offers on its own; it is not de-duplicated against other platforms.
--
-- Reach: the combat and support module auras two plots; logistics one plot (two after Project 115); the signal station two plots.
-- Module 1 receivers: a combat strength modifier reads the plot of the defender only, so the attacker's own aura plot cannot switch it.
-- The script switches ABILITY_TSOD_CE_GORGON_AURA_M1 (land classes), ABILITY_TSOD_CE_GORGON_AURA_M1_AIR (aircraft) and the siege +5 ability on each
-- unit of a platform owner inside a module 1 aura and off outside it; the unit property TSOD_CE_GORGON_M1_BUFF (1 on, 0 off) records the state.
-- Siege +1 range: TsoDCE_Units.sql switches the official observer bonus off for Cecil, so ABILITY_TSOD_CE_GORGON_AURA_RANGE is held on each Cecil siege
-- unit inside a module 1 or 2 aura or within one plot of an own observation unit (unit property TSOD_CE_GORGON_RANGE_BUFF). TypeTags pick the receivers.
-- Aircraft inside a module 1 aura that are damaged also regain 10 damage at the start of their owner's turn.

local UNIT_TYPE = 'UNIT_TSOD_GORGON_PLATFORM'
local KEY = 'TSOD_CE_GORGON_'

-- ---------------------------------------------------------------- constants (one place)
local AURA_RADIUS = 2                        -- combat and support module auras, with or without Project 115
local FARM_RADIUS = { [0] = 1, [1] = 2 }     -- logistics reach by DAWN (0 default, 1 after Project 115)
local OBSERVER_REACH = 1                     -- siege +1 range this close to an own observation unit, as the official bonus it replaces
local FARM_PERCENT = { [0] = 75, [1] = 100 } -- share of an unworked plot's yield credited to its city, by DAWN
local WORKED_PERCENT = 50                    -- bonus on a worked plot, percent of the snapshot base
local COOLDOWN_TURNS = 3                     -- switch cooldown outside own land
local ENG_CHARGES_START = 2                  -- engineering charges per unit
local ENG_RANGE = 1                          -- engineering reaches the own plot and its neighbours
local STATION_RANGE = 2                      -- a foreign city within this distance counts as covered
local STATION_FAVOR = 2                      -- per covered foreign city per turn
local STATION_GOLD = 8
local LUX_FOLD_GOLD = 6                      -- per luxury the empire already owns
local STRAT_PER_PLOT = 2                     -- strategic extraction per air-lifted plot per turn
local FLEET_MAX = 12                         -- DAWN fleet size written for the Project 115 modifiers
local DAWN_PROJECT = 'PROJECT_TSOD_CE_DAWN_115'
local DAWN_ERA_SCORE = 4                     -- era score granted once when Project 115 completes
local AIR_HEAL = 10                          -- damage an aircraft inside a module 1 aura regains at the start of its owner's turn
local AI_SWITCH_MARGIN = 2                   -- an AI platform switches only when the best module leads by this much
local AI_FRIEND, AI_STATION, AI_PY, AI_CC, AI_RES = 3, 6, 2, 2, 3

local YIELDS = { 'FOOD', 'PRODUCTION', 'GOLD', 'SCIENCE', 'CULTURE', 'FAITH' }
local YIELD_SET = { FOOD = true, PRODUCTION = true, GOLD = true, SCIENCE = true, CULTURE = true, FAITH = true }
local BITS = { PY = 4, CC = 7, STRAT = 4, GOLD = 8, FAVOR = 7, FLEET = 4 }

local MODULE_ABILITY = {
    'ABILITY_TSOD_CE_GORGON_MOD_COMBAT',
    'ABILITY_TSOD_CE_GORGON_MOD_SUPPORT',
    'ABILITY_TSOD_CE_GORGON_MOD_FARM',
}
local DAWN_ABILITY = 'ABILITY_TSOD_CE_GORGON_DAWN_LINKED'
-- Receiver abilities switched per unit: the first three follow the module 1 aura, the range one the module 1 and 2 auras.
local RECEIVERS = {
    'ABILITY_TSOD_CE_GORGON_AURA_M1',                    -- land classes, +5
    'ABILITY_TSOD_CE_GORGON_AURA_M1_AIR',                -- aircraft, +5
    'ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS',  -- siege units, +5
    'ABILITY_TSOD_CE_GORGON_AURA_RANGE',                 -- siege units, +1 range
}
local R_AIR, R_RANGE = 2, 4
local OBSERVER_TAG = 'CLASS_OBSERVATION'             -- what the official range requirement looks for
local CECIL_CIV = 'CIVILIZATION_TSOD_CECIL_EMPIRE'   -- TsoDCE_Units.sql takes this civilization out of the official range bonus; keep both in step
local FLEET_STR_ABILITY = { 'ABILITY_TSOD_CE_GORGON_FLEET_STR_0', 'ABILITY_TSOD_CE_GORGON_FLEET_STR_1', 'ABILITY_TSOD_CE_GORGON_FLEET_STR_2' } -- +1/+2/+4 for Air & Siege
local ENGINEER_KINDS = { RAILROAD = 'ROUTE_RAILROAD', FORT = 'IMPROVEMENT_FORT', AIRSTRIP = 'IMPROVEMENT_AIRSTRIP' }

local K_MOD, K_COOLDOWN, K_CHARGES, K_PREVIEW = KEY .. 'MOD', KEY .. 'COOLDOWN_UNTIL', KEY .. 'ENG_CHARGES', KEY .. 'PREVIEW'
local K_MARKS, K_DAWN, K_ACTIVE, K_FLEET_LIST = KEY .. 'MARKS', KEY .. 'DAWN', KEY .. 'ACTIVE_COUNT', KEY .. 'FLEET_LIST'
local K_AURA = { KEY .. 'AURA_M1', KEY .. 'AURA_M2' }
local K_BUFF, K_RANGE = KEY .. 'M1_BUFF', KEY .. 'RANGE_BUFF'

local NO_TEAM = -1

local Gorgon = {}
local iGorgonType = nil
local iDawnProject = nil
local tResByIndex = {}      -- [resource index] = { index, type, key, kind = 'STRAT' | 'LUX', tech }
local tImpBase = {}         -- [ImprovementType] = { [yield] = YieldChange } (key presence marks a base row, even 0)
local tImpBonus = {}        -- [ImprovementType] = { { yield, amount, tech, civic, valid }, ... }
local tImpAdj = {}          -- [ImprovementType] = { { yield, amount, tiles, tech, civic, ... }, ... }
local tKeysPy, tKeysLedger = {}, {}
local tKnownProps = nil     -- property names some requirement reads; nil means every carrier is assumed to exist
local tOwners = {}          -- [playerID] = true once the player has had a Gorgon
local tDirty = {}
local tBuffDirty = {}       -- [playerID] = true: only the receiver abilities need a look (a unit moved or appeared)
local tBuffTags = {}        -- [index in RECEIVERS] = set of tags the receiver ability is attached to
local tFleetTags = {}       -- set of tags FLEET_STR_ABILITY is attached to (CLASS_AIRCRAFT, CLASS_SIEGE)
local tUnitTags = {}        -- [UnitType] = set of those tags and OBSERVER_TAG the unit carries
local tBuffKinds = {}       -- [unit type index] = { [index in RECEIVERS] = receiver applies }
local tFleetEligible = {}   -- [unit type index] = true when the fleet combat strength bonus applies
local bAnyDirty = false
local bBusy = false
local tInvalidPlots = {}    -- [plot index] = true: base yield may have changed, re-snapshot
local tInvalidAll = {}      -- [playerID] = true: a tech or civic changed, re-snapshot every worked plot
local tBreakdown = {}       -- [playerID] = result of the last pass

local function Log(sText)
    print('[TsoDCE] Gorgon: ' .. sText)
end

-- ---------------------------------------------------------------- small helpers

local function PercentOf(iValue, iPercent)
    return math.floor((iValue * iPercent + 50) / 100)
end

local function IsNumber(vValue)
    return type(vValue) == 'number' and vValue == vValue
end

local function ResName(sType)
    return (sType:gsub('^RESOURCE_', ''))
end

local function YieldIndex(sYield)
    if YieldTypes ~= nil and YieldTypes[sYield] ~= nil then
        return YieldTypes[sYield]
    end
    local tRow = GameInfo.Yields['YIELD_' .. sYield]
    return tRow ~= nil and tRow.Index or nil
end

local function ClampValue(sFamily, iValue, sWho)
    local iMax = 2 ^ BITS[sFamily] - 1
    iValue = math.max(0, math.floor(iValue or 0))
    if iValue > iMax then
        Log('value ' .. iValue .. ' of ' .. sFamily .. ' for ' .. sWho .. ' exceeds ' .. iMax .. ', clamped')
        iValue = iMax
    end
    return iValue
end

local function SetNumber(pPlot, sKey, iValue)
    if (pPlot:GetProperty(sKey) or 0) ~= iValue then
        pPlot:SetProperty(sKey, iValue)
        return 1
    end
    return 0
end

local function SetBits(pPlot, sPrefix, iBits, iValue)
    local iChanges = 0
    for iBit = 0, iBits - 1 do
        iChanges = iChanges + SetNumber(pPlot, sPrefix .. iBit, math.floor(iValue / 2 ^ iBit) % 2)
    end
    return iChanges
end

local function ReadBits(pPlot, sPrefix, iBits)
    local iValue = 0
    for iBit = 0, iBits - 1 do
        if (pPlot:GetProperty(sPrefix .. iBit) or 0) >= 1 then
            iValue = iValue + 2 ^ iBit
        end
    end
    return iValue
end

local function PyPrefix(sYield) return KEY .. 'PY_' .. sYield .. '_' end
local function CcPrefix(sYield) return KEY .. 'CC_' .. sYield .. '_' end
local function StratPrefix(sRes) return KEY .. 'STRAT_' .. sRes .. '_' end
local function BaseKey(sYield) return KEY .. 'BASE_' .. sYield end

local function HasPyBits(pPlot)
    for _, sYield in ipairs(YIELDS) do
        if ReadBits(pPlot, PyPrefix(sYield), BITS.PY) > 0 then
            return true
        end
    end
    return false
end

local function ClearKeys(pPlot, tKeys)
    local iChanges = 0
    for _, sKey in ipairs(tKeys) do
        iChanges = iChanges + SetNumber(pPlot, sKey, 0)
    end
    return iChanges
end

local function ClearPlot(pPlot)
    return ClearKeys(pPlot, K_AURA) + ClearKeys(pPlot, tKeysPy) + ClearKeys(pPlot, tKeysLedger)
end

local function PlotOf(pUnit)
    return Map.GetPlot(pUnit:GetX(), pUnit:GetY())
end

local function Disk(pPlot, iRadius)
    local tList = {}
    local iX, iY = pPlot:GetX(), pPlot:GetY()
    for iDX = -iRadius, iRadius do
        for iDY = -iRadius, iRadius do
            local pNear = Map.GetPlotXYWithRangeCheck(iX, iY, iDX, iDY, iRadius)
            if pNear ~= nil then
                table.insert(tList, pNear)
            end
        end
    end
    return tList
end

local function Distance(pA, pB)
    return Map.GetPlotDistance(pA:GetX(), pA:GetY(), pB:GetX(), pB:GetY())
end

local function IsDawn(pPlayer)
    return (pPlayer:GetProperty(K_DAWN) or 0) >= 1
end

local function DawnIndex(pPlayer)
    return IsDawn(pPlayer) and 1 or 0
end

local function GetModule(pUnit)
    local iModule = pUnit:GetProperty(K_MOD)
    if iModule == 2 or iModule == 3 then
        return iModule
    end
    return 1
end

local function GetCharges(pUnit)
    local iCharges = pUnit:GetProperty(K_CHARGES)
    if iCharges == nil then
        return ENG_CHARGES_START
    end
    return iCharges
end

local function IsGorgon(pUnit)
    return pUnit ~= nil and iGorgonType ~= nil and pUnit:GetType() == iGorgonType
end

local function FindGorgon(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pUnits = pPlayer ~= nil and pPlayer:GetUnits() or nil
    local pUnit = (pUnits ~= nil and IsNumber(iUnit)) and pUnits:FindID(iUnit) or nil
    if IsGorgon(pUnit) then
        return pUnit
    end
    return nil
end

local function ListGorgons(pPlayer)
    local tList = {}
    local pUnits = pPlayer:GetUnits()
    if pUnits == nil then
        return tList
    end
    for _, pUnit in pUnits:Members() do
        if IsGorgon(pUnit) and PlotOf(pUnit) ~= nil then
            table.insert(tList, pUnit)
        end
    end
    table.sort(tList, function(a, b) return a:GetID() < b:GetID() end)
    return tList
end

local function OwningCity(pPlayer, iPlayer, pPlot)
    local pCity = Cities.GetPlotPurchaseCity(pPlot)
    if pCity ~= nil and pCity:GetOwner() == iPlayer then
        return pCity
    end
    local pBest, iBest = nil, nil
    for _, pOwn in pPlayer:GetCities():Members() do
        local iDistance = Map.GetPlotDistance(pPlot:GetX(), pPlot:GetY(), pOwn:GetX(), pOwn:GetY())
        if iBest == nil or iDistance < iBest or (iDistance == iBest and pOwn:GetID() < pBest:GetID()) then
            pBest, iBest = pOwn, iDistance
        end
    end
    return pBest
end

local function CenterPlot(pCity)
    return Map.GetPlot(pCity:GetX(), pCity:GetY())
end

local function IsCecil(iPlayer)
    local pConfig = PlayerConfigurations[iPlayer]
    return pConfig ~= nil and pConfig:GetCivilizationTypeName() == CECIL_CIV
end

-- Players whose units can hold a receiver ability: a platform's owner, and Cecil for the observer +1 even without a platform.
local function HasReceivers(iPlayer)
    return tOwners[iPlayer] == true or IsCecil(iPlayer)
end

-- ---------------------------------------------------------------- carriers (which property bits the database reads)

local function CollectKnownProps()
    tKnownProps = nil
    local bOk, tSet = pcall(function()
        local tFound, iCount = {}, 0
        for tRow in GameInfo.RequirementArguments() do
            if tRow.Name == 'PropertyName' and type(tRow.Value) == 'string' and tRow.Value:sub(1, #KEY) == KEY then
                tFound[tRow.Value] = true
                iCount = iCount + 1
            end
        end
        return iCount > 0 and tFound or nil
    end)
    if bOk then
        tKnownProps = tSet
    else
        Log('requirement table not readable, assuming every carrier exists: ' .. tostring(tSet))
    end
end

local function HasCarrier(sKey)
    return tKnownProps == nil or tKnownProps[sKey] == true
end

local function YieldKeyOf(sYieldType)
    if type(sYieldType) ~= 'string' then
        return nil
    end
    local sKey = sYieldType:gsub('^YIELD_', '')
    return YIELD_SET[sKey] and sKey or nil
end

local function LookupIndex(sTable, sType)
    if sType == nil or sType == '' then
        return nil, true
    end
    local tTable = GameInfo[sTable]
    local tRow = tTable ~= nil and tTable[sType] or nil
    if tRow == nil then
        return nil, false
    end
    return tRow.Index, true
end

-- Gameplay pPlot:GetYield omits improvement yields (verified live, 7df2911) and plot-property modifiers (H4).
-- Cache standard DB tables so improvement base, tech/civic bonus and adjacency yields can be added on Gameplay and AI.
-- Known boundary: ImprovementModifiers, trait/policy/pantheon/belief/power/era/third-party plot-yield modifiers are not included.
local function BuildImprovementTables()
    tImpBase, tImpBonus, tImpAdj = {}, {}, {}
    local bBaseOk, sBaseErr = pcall(function()
        if GameInfo.Improvement_YieldChanges == nil then
            return
        end
        for tRow in GameInfo.Improvement_YieldChanges() do
            local sYield = YieldKeyOf(tRow.YieldType)
            if tRow.ImprovementType ~= nil and sYield ~= nil then
                local tMap = tImpBase[tRow.ImprovementType]
                if tMap == nil then
                    tMap = {}
                    tImpBase[tRow.ImprovementType] = tMap
                end
                tMap[sYield] = (tMap[sYield] or 0) + (tRow.YieldChange or 0)
            end
        end
    end)
    if not bBaseOk then
        Log('Improvement_YieldChanges not readable: ' .. tostring(sBaseErr))
    end
    local bBonusOk, sBonusErr = pcall(function()
        if GameInfo.Improvement_BonusYieldChanges == nil then
            return
        end
        for tRow in GameInfo.Improvement_BonusYieldChanges() do
            local sYield = YieldKeyOf(tRow.YieldType)
            if tRow.ImprovementType ~= nil and sYield ~= nil and (tRow.BonusYieldChange or 0) ~= 0 then
                local iTech, bTechOk = LookupIndex('Technologies', tRow.PrereqTech)
                local iCivic, bCivicOk = LookupIndex('Civics', tRow.PrereqCivic)
                if bTechOk and bCivicOk then
                    local tList = tImpBonus[tRow.ImprovementType]
                    if tList == nil then
                        tList = {}
                        tImpBonus[tRow.ImprovementType] = tList
                    end
                    table.insert(tList, { yield = sYield, amount = tRow.BonusYieldChange, tech = iTech, civic = iCivic })
                end
            end
        end
    end)
    if not bBonusOk then
        Log('Improvement_BonusYieldChanges not readable: ' .. tostring(sBonusErr))
    end
    local bAdjOk, sAdjErr = pcall(function()
        if GameInfo.Improvement_Adjacencies == nil or GameInfo.Adjacency_YieldChanges == nil then
            return
        end
        for tLink in GameInfo.Improvement_Adjacencies() do
            local tAdj = tLink.YieldChangeId ~= nil and GameInfo.Adjacency_YieldChanges[tLink.YieldChangeId] or nil
            local sYield = tAdj ~= nil and YieldKeyOf(tAdj.YieldType) or nil
            if tLink.ImprovementType ~= nil and tAdj ~= nil and sYield ~= nil and (tAdj.YieldChange or 0) ~= 0 then
                local iTech, bTechOk = LookupIndex('Technologies', tAdj.PrereqTech)
                local iCivic, bCivicOk = LookupIndex('Civics', tAdj.PrereqCivic)
                local iObsTech = LookupIndex('Technologies', tAdj.ObsoleteTech)
                local iObsCivic = LookupIndex('Civics', tAdj.ObsoleteCivic)
                local iAdjImp, bImpOk = LookupIndex('Improvements', tAdj.AdjacentImprovement)
                local iAdjDist, bDistOk = LookupIndex('Districts', tAdj.AdjacentDistrict)
                local iAdjTerrain, bTerOk = LookupIndex('Terrains', tAdj.AdjacentTerrain)
                local iAdjFeature, bFeatOk = LookupIndex('Features', tAdj.AdjacentFeature)
                local sResClass = (tAdj.AdjacentResourceClass ~= nil and tAdj.AdjacentResourceClass ~= ''
                    and tAdj.AdjacentResourceClass ~= 'NO_RESOURCECLASS') and tAdj.AdjacentResourceClass or nil
                if bTechOk and bCivicOk and bImpOk and bDistOk and bTerOk and bFeatOk then
                    local tList = tImpAdj[tLink.ImprovementType]
                    if tList == nil then
                        tList = {}
                        tImpAdj[tLink.ImprovementType] = tList
                    end
                    table.insert(tList, {
                        yield = sYield,
                        amount = tAdj.YieldChange,
                        tiles = math.max(1, math.floor(tAdj.TilesRequired or 1)),
                        tech = iTech, civic = iCivic, obsTech = iObsTech, obsCivic = iObsCivic,
                        adjImp = iAdjImp, adjDist = iAdjDist, adjTerrain = iAdjTerrain, adjFeature = iAdjFeature,
                        adjRiver = tAdj.AdjacentRiver == true or tAdj.AdjacentRiver == 1,
                        adjWonder = tAdj.AdjacentWonder == true or tAdj.AdjacentWonder == 1,
                        adjNatWonder = tAdj.AdjacentNaturalWonder == true or tAdj.AdjacentNaturalWonder == 1,
                        adjRes = tAdj.AdjacentResource == true or tAdj.AdjacentResource == 1,
                        adjResClass = sResClass,
                        adjSeaRes = tAdj.AdjacentSeaResource == true or tAdj.AdjacentSeaResource == 1,
                        otherDist = tAdj.OtherDistrictAdjacent == true or tAdj.OtherDistrictAdjacent == 1,
                        selfOnly = tAdj.Self == true or tAdj.Self == 1,
                    })
                end
            end
        end
    end)
    if not bAdjOk then
        Log('Improvement_Adjacencies not readable: ' .. tostring(sAdjErr))
    end
end

local function BuildTables()
    tResByIndex = {}
    tKeysPy, tKeysLedger = {}, {}
    for _, sYield in ipairs(YIELDS) do
        for iBit = 0, BITS.PY - 1 do
            table.insert(tKeysPy, PyPrefix(sYield) .. iBit)
        end
        table.insert(tKeysPy, BaseKey(sYield))
        for iBit = 0, BITS.CC - 1 do
            table.insert(tKeysLedger, CcPrefix(sYield) .. iBit)
        end
    end
    for _, sFamily in ipairs({ 'GOLD', 'FAVOR', 'FLEET' }) do
        for iBit = 0, BITS[sFamily] - 1 do
            table.insert(tKeysLedger, KEY .. sFamily .. '_' .. iBit)
        end
    end
    for tRow in GameInfo.Resources() do
        local sClass, sName = tRow.ResourceClassType, ResName(tRow.ResourceType)
        local sKind = nil
        if sClass == 'RESOURCECLASS_STRATEGIC' and HasCarrier(StratPrefix(sName) .. '0') then
            sKind = 'STRAT'
        elseif sClass == 'RESOURCECLASS_LUXURY' and ((tRow.Frequency or 0) > 0 or (tRow.SeaFrequency or 0) > 0)
            and HasCarrier(KEY .. 'LUX_' .. sName) then
            sKind = 'LUX'
        end
        if sKind ~= nil then
            local tTech = tRow.PrereqTech ~= nil and GameInfo.Technologies[tRow.PrereqTech] or nil
            tResByIndex[tRow.Index] = { index = tRow.Index, type = tRow.ResourceType, key = sName, kind = sKind, tech = tTech and tTech.Index or nil }
            if sKind == 'STRAT' then
                for iBit = 0, BITS.STRAT - 1 do
                    table.insert(tKeysLedger, StratPrefix(sName) .. iBit)
                end
            else
                table.insert(tKeysLedger, KEY .. 'LUX_' .. sName)
            end
        end
    end
    BuildImprovementTables()
end

-- The unit classes each receiver ability is attached to, read from its TypeTags rows, and the classes of each unit type.
local function BuildBuffTables()
    tBuffTags, tFleetTags, tUnitTags, tBuffKinds, tFleetEligible = {}, {}, {}, {}, {}
    for iKind = 1, #RECEIVERS do
        tBuffTags[iKind] = {}
    end
    local bOk, sErr = pcall(function()
        local tWanted = { [OBSERVER_TAG] = true }
        for tRow in GameInfo.TypeTags() do
            for iKind, sAbility in ipairs(RECEIVERS) do
                if tRow.Type == sAbility then
                    tBuffTags[iKind][tRow.Tag] = true
                    tWanted[tRow.Tag] = true
                end
            end
            if tRow.Type == FLEET_STR_ABILITY[1] then
                tFleetTags[tRow.Tag] = true
                tWanted[tRow.Tag] = true
            end
        end
        for tRow in GameInfo.TypeTags() do
            if tWanted[tRow.Tag] and GameInfo.Units[tRow.Type] ~= nil then
                tUnitTags[tRow.Type] = tUnitTags[tRow.Type] or {}
                tUnitTags[tRow.Type][tRow.Tag] = true
            end
        end
    end)
    if not bOk then
        Log('type tags not readable, the aura receivers stay off: ' .. tostring(sErr))
    elseif next(tBuffTags[1]) == nil and next(tBuffTags[2]) == nil then
        Log('no TypeTags rows for the aura receiver abilities, they stay off')
    end
end

-- ---------------------------------------------------------------- abilities and unit state

-- Brings the ability count of the unit to iWant (0 or 1); returns true when it had to change.
local function SetAbility(pUnit, sAbility, iWant)
    if GameInfo.UnitAbilities[sAbility] == nil then
        return false
    end
    local pAbility = pUnit:GetAbility()
    local iHave = pAbility:GetAbilityCount(sAbility)
    if iHave ~= iWant then
        pAbility:ChangeAbilityCount(sAbility, iWant - iHave)
        return true
    end
    return false
end

local function SyncAbilities(pUnit, iModule, bDawn)
    local bOk, sErr = pcall(function()
        for iIndex, sAbility in ipairs(MODULE_ABILITY) do
            SetAbility(pUnit, sAbility, iIndex == iModule and 1 or 0)
        end
        SetAbility(pUnit, DAWN_ABILITY, bDawn and 1 or 0)
    end)
    if not bOk then
        Log('ability sync failed for unit ' .. pUnit:GetID() .. ': ' .. tostring(sErr))
    end
end

-- Sets the defaults once; the charges are written only when missing, so switching modules never refills them.
local function EnsureUnitState(pUnit, bDawn)
    local iModule = GetModule(pUnit)
    if pUnit:GetProperty(K_MOD) ~= iModule then
        pUnit:SetProperty(K_MOD, iModule)
    end
    if pUnit:GetProperty(K_CHARGES) == nil then
        pUnit:SetProperty(K_CHARGES, ENG_CHARGES_START)
    end
    SyncAbilities(pUnit, iModule, bDawn)
    return iModule
end

-- ---------------------------------------------------------------- scanning one platform

local function ResourceLegal(pPlayer, iPlayer, pPlot, tInfo)
    if tInfo.kind == 'STRAT' and tInfo.tech ~= nil and not pPlayer:GetTechs():HasTech(tInfo.tech) then
        return false
    end
    local iOwner = pPlot:GetOwner()
    if iOwner == nil or iOwner < 0 then
        return true
    end
    if iOwner == iPlayer then
        local iDistrict = pPlot:GetDistrictType()
        local iImprovement = pPlot:GetImprovementType()
        return (iDistrict == nil or iDistrict < 0) and not pPlot:IsCity() and (iImprovement == nil or iImprovement < 0)
    end
    return pPlayer:GetDiplomacy():IsAtWarWith(iOwner) == true
end

-- 'PY' for a worked improved plot, 'CC' for an unworked one, nil for everything else.
local function FarmClass(iPlayer, pPlot)
    if pPlot:GetOwner() ~= iPlayer or pPlot:IsCity() then
        return nil
    end
    local iDistrict, iWonder, iImprovement = pPlot:GetDistrictType(), pPlot:GetWonderType(), pPlot:GetImprovementType()
    if (iDistrict ~= nil and iDistrict >= 0) or (iWonder ~= nil and iWonder >= 0) then
        return nil
    end
    if iImprovement == nil or iImprovement < 0 or pPlot:IsImprovementPillaged() then
        return nil
    end
    if (pPlot:GetWorkerCount() or 0) > 0 then
        return 'PY'
    end
    return 'CC'
end

-- Foreign cities the station reaches. A human player's open borders come from the UI report; an AI player has to stand inside the owner's land.
local function StationOpen(pPlayer, iPlayer, pPlot, iOwner)
    local pOther = Players[iOwner]
    if pOther == nil or not pOther:IsAlive() then
        return false
    end
    local pDiplomacy = pPlayer:GetDiplomacy()
    if pDiplomacy:IsAtWarWith(iOwner) or not pDiplomacy:HasMet(iOwner) then
        return false
    end
    if pPlot:GetOwner() == iOwner then
        return true
    end
    if not pPlayer:IsHuman() then
        return false
    end
    if not pOther:IsMajor() then
        return true
    end
    return (pPlayer:GetProperty(KEY .. 'OB_' .. iOwner) or 0) >= 1
end

-- Own units standing on the platform's plot or within iRadius of it, the platform itself excluded; bMilitary keeps the units that fight.
local function CountUnits(iPlayer, pUnit, pPlot, iRadius, bMilitary)
    local iCount = 0
    for _, pNear in ipairs(Disk(pPlot, iRadius)) do
        for _, pOther in ipairs(Units.GetUnitsInPlot(pNear) or {}) do
            if pOther:GetOwner() == iPlayer and pOther:GetID() ~= pUnit:GetID() then
                local tInfo = GameInfo.Units[pOther:GetType()]
                if not bMilitary or (tInfo ~= nil and ((tInfo.Combat or 0) > 0 or (tInfo.RangedCombat or 0) > 0 or (tInfo.Bombard or 0) > 0)) then
                    iCount = iCount + 1
                end
            end
        end
    end
    return iCount
end

local function ScanUnit(pPlayer, iPlayer, pUnit, iModule, iDawn)
    local pPlot = PlotOf(pUnit)
    local tScan = {
        unit = pUnit, id = pUnit:GetID(), plot = pPlot, module = iModule,
        aura = {}, py = {}, pyList = {}, cc = {}, ccList = {}, res = {}, cities = {}, cityList = {},
    }
    for _, pNear in ipairs(Disk(pPlot, AURA_RADIUS)) do
        tScan.aura[pNear:GetIndex()] = pNear
    end
    for _, pNear in ipairs(Disk(pPlot, FARM_RADIUS[iDawn])) do
        local sClass = FarmClass(iPlayer, pNear)
        if sClass == 'PY' then
            tScan.py[pNear:GetIndex()] = pNear
            table.insert(tScan.pyList, pNear)
        elseif sClass == 'CC' then
            tScan.cc[pNear:GetIndex()] = pNear
            table.insert(tScan.ccList, pNear)
        end
        local iResource = pNear:GetResourceType()
        local tInfo = (iResource ~= nil and iResource >= 0) and tResByIndex[iResource] or nil
        if tInfo ~= nil and ResourceLegal(pPlayer, iPlayer, pNear, tInfo) then
            table.insert(tScan.res, { plot = pNear, info = tInfo })
        end
    end
    for _, pNear in ipairs(Disk(pPlot, STATION_RANGE)) do
        local iOwner = pNear:GetOwner()
        if pNear:IsCity() and iOwner ~= nil and iOwner >= 0 and iOwner ~= iPlayer then
            local pCity = Cities.GetCityInPlot(pNear:GetX(), pNear:GetY())
            if pCity ~= nil and StationOpen(pPlayer, iPlayer, pPlot, iOwner) then
                local sKey = iOwner .. ':' .. pCity:GetID()
                if tScan.cities[sKey] == nil then
                    tScan.cities[sKey] = pCity
                    table.insert(tScan.cityList, { key = sKey, city = pCity, plot = pNear })
                end
            end
        end
    end
    tScan.friends = CountUnits(iPlayer, pUnit, pPlot, AURA_RADIUS, true)
    tScan.inAura = CountUnits(iPlayer, pUnit, pPlot, AURA_RADIUS, false)
    return tScan
end

-- ---------------------------------------------------------------- the plan: what the carriers should say

local function BuildPlan(tScans)
    local tPlan = { aura1 = {}, aura2 = {}, py = {}, cc = {}, strat = {}, lux = {}, luxOrder = {}, cities = {}, cityOrder = {} }
    for _, tScan in ipairs(tScans) do
        if tScan.module == 1 then
            for iIndex, pPlot in pairs(tScan.aura) do
                tPlan.aura1[iIndex] = pPlot
            end
        elseif tScan.module == 2 then
            for iIndex, pPlot in pairs(tScan.aura) do
                tPlan.aura2[iIndex] = pPlot
            end
            for _, tEntry in ipairs(tScan.cityList) do
                if tPlan.cities[tEntry.key] == nil then
                    tPlan.cities[tEntry.key] = { scan = tScan, entry = tEntry }
                    table.insert(tPlan.cityOrder, tEntry.key)
                end
            end
        else
            for iIndex, pPlot in pairs(tScan.py) do
                tPlan.py[iIndex] = pPlot
            end
            for iIndex, pPlot in pairs(tScan.cc) do
                tPlan.cc[iIndex] = pPlot
            end
            for _, tEntry in ipairs(tScan.res) do
                local iIndex = tEntry.plot:GetIndex()
                if tEntry.info.kind == 'STRAT' then
                    tPlan.strat[iIndex] = tEntry
                elseif tPlan.lux[tEntry.info.index] == nil then
                    tPlan.lux[tEntry.info.index] = tEntry
                    table.insert(tPlan.luxOrder, tEntry.info.index)
                end
            end
        end
    end
    return tPlan
end

local function PlayerHasTech(pPlayer, iTech)
    if iTech == nil then
        return true
    end
    local bOk, bHas = pcall(function() return pPlayer:GetTechs():HasTech(iTech) == true end)
    return bOk and bHas
end

local function PlayerHasCivic(pPlayer, iCivic)
    if iCivic == nil then
        return true
    end
    local bOk, bHas = pcall(function() return pPlayer:GetCulture():HasCivic(iCivic) == true end)
    return bOk and bHas
end

local function RulePrereqOk(pPlayer, tRule)
    return PlayerHasTech(pPlayer, tRule.tech) and PlayerHasCivic(pPlayer, tRule.civic)
        and (tRule.obsTech == nil or not PlayerHasTech(pPlayer, tRule.obsTech))
        and (tRule.obsCivic == nil or not PlayerHasCivic(pPlayer, tRule.obsCivic))
end

local function PlotCall(pPlot, sMethod)
    local fMethod = pPlot[sMethod]
    if type(fMethod) ~= 'function' then
        return nil
    end
    local bOk, vValue = pcall(fMethod, pPlot)
    return bOk and vValue or nil
end

local function VisibleResourceRow(pPlayer, pPlot)
    local iRes = pPlot:GetResourceType()
    if iRes == nil or iRes < 0 or GameInfo.Resources == nil then
        return nil
    end
    local tInfo = GameInfo.Resources[iRes]
    if tInfo == nil then
        return nil
    end
    if tInfo.PrereqTech ~= nil then
        local iTech, bOk = LookupIndex('Technologies', tInfo.PrereqTech)
        if not bOk or not PlayerHasTech(pPlayer, iTech) then
            return nil
        end
    end
    return tInfo
end

local function PlotMatchesAdjacency(pPlayer, pTarget, tRule)
    if tRule.adjImp ~= nil and (pTarget:GetImprovementType() ~= tRule.adjImp or pTarget:IsImprovementPillaged() == true) then
        return false
    end
    if tRule.adjDist ~= nil and pTarget:GetDistrictType() ~= tRule.adjDist then
        return false
    end
    if tRule.otherDist then
        local iDist = pTarget:GetDistrictType()
        if iDist == nil or iDist < 0 then
            return false
        end
    end
    if tRule.adjTerrain ~= nil and PlotCall(pTarget, 'GetTerrainType') ~= tRule.adjTerrain then
        return false
    end
    if tRule.adjFeature ~= nil and PlotCall(pTarget, 'GetFeatureType') ~= tRule.adjFeature then
        return false
    end
    if tRule.adjWonder then
        local iWonder = pTarget:GetWonderType()
        if iWonder == nil or iWonder < 0 then
            return false
        end
    end
    if tRule.adjNatWonder then
        local bNat = PlotCall(pTarget, 'IsNaturalWonder')
        if bNat == nil then
            local iFeat = PlotCall(pTarget, 'GetFeatureType')
            local tFeat = (iFeat ~= nil and iFeat >= 0 and GameInfo.Features ~= nil) and GameInfo.Features[iFeat] or nil
            bNat = tFeat ~= nil and (tFeat.NaturalWonder == true or tFeat.NaturalWonder == 1)
        end
        if not bNat then
            return false
        end
    end
    if tRule.adjRes or tRule.adjResClass ~= nil or tRule.adjSeaRes then
        local tRes = VisibleResourceRow(pPlayer, pTarget)
        if tRes == nil then
            return false
        end
        if tRule.adjResClass ~= nil and tRes.ResourceClassType ~= tRule.adjResClass then
            return false
        end
        if tRule.adjSeaRes and PlotCall(pTarget, 'IsWater') ~= true then
            return false
        end
    end
    return true
end

local function ImprovementYields(pPlayer, pPlot)
    local tExtra = {}
    local iImp = pPlot:GetImprovementType()
    if iImp == nil or iImp < 0 or pPlot:IsImprovementPillaged() == true or GameInfo.Improvements == nil then
        return tExtra
    end
    local tImpRow = GameInfo.Improvements[iImp]
    local sImp = tImpRow ~= nil and tImpRow.ImprovementType or nil
    if sImp == nil then
        return tExtra
    end
    local tBase = tImpBase[sImp]
    if tBase ~= nil then
        for sYield, iAmt in pairs(tBase) do
            tExtra[sYield] = (tExtra[sYield] or 0) + iAmt
        end
    end
    local tBonuses = tImpBonus[sImp]
    if tBonuses ~= nil and tBase ~= nil then
        for _, tRule in ipairs(tBonuses) do
            -- Engine rule: a bonus yield row applies only when a base row exists for the same improvement and yield (even 0).
            if tBase[tRule.yield] ~= nil and RulePrereqOk(pPlayer, tRule) then
                tExtra[tRule.yield] = (tExtra[tRule.yield] or 0) + tRule.amount
            end
        end
    end
    local tAdjs = tImpAdj[sImp]
    if tAdjs ~= nil then
        local tNeighbors = nil
        for _, tRule in ipairs(tAdjs) do
            if RulePrereqOk(pPlayer, tRule) then
                local iCount = 0
                if tRule.adjRiver then
                    iCount = PlotCall(pPlot, 'IsRiver') == true and 1 or 0
                elseif tRule.selfOnly then
                    iCount = PlotMatchesAdjacency(pPlayer, pPlot, tRule) and 1 or 0
                else
                    if tNeighbors == nil then
                        tNeighbors = {}
                        local iSelf = pPlot:GetIndex()
                        for _, pNear in ipairs(Disk(pPlot, 1)) do
                            if pNear:GetIndex() ~= iSelf then
                                table.insert(tNeighbors, pNear)
                            end
                        end
                    end
                    for _, pNear in ipairs(tNeighbors) do
                        if PlotMatchesAdjacency(pPlayer, pNear, tRule) then
                            iCount = iCount + 1
                        end
                    end
                end
                local iBonus = math.floor(iCount / tRule.tiles) * tRule.amount
                if iBonus ~= 0 then
                    tExtra[tRule.yield] = (tExtra[tRule.yield] or 0) + iBonus
                end
            end
        end
    end
    return tExtra
end

-- Base tile yield (from Gameplay Plot:GetYield) plus standard DB improvement yields omitted on the Gameplay side.
local function RawYields(pPlayer, pPlot)
    local tYields = {}
    local tExtra = ImprovementYields(pPlayer, pPlot)
    for _, sYield in ipairs(YIELDS) do
        local iIndex = YieldIndex(sYield)
        local iBase = iIndex ~= nil and math.floor(pPlot:GetYield(iIndex) or 0) or 0
        tYields[sYield] = iBase + (tExtra[sYield] or 0)
    end
    return tYields
end

-- Snapshot of the six base yields. They are read from the plot only while it carries none of our +50% bits; later passes reuse the stored base.
local function BaseYields(pPlayer, pPlot, bWrite)
    local tBase = {}
    if HasPyBits(pPlot) then
        local bComplete = true
        for _, sYield in ipairs(YIELDS) do
            local iStored = pPlot:GetProperty(BaseKey(sYield))
            if iStored == nil then
                bComplete = false
            end
            tBase[sYield] = iStored
        end
        if bComplete then
            return tBase
        end
        if bWrite then
            ClearKeys(pPlot, tKeysPy)
        end
    end
    return RawYields(pPlayer, pPlot)
end

local function Bonuses(tBase)
    local tBonus = {}
    for _, sYield in ipairs(YIELDS) do
        tBonus[sYield] = PercentOf(tBase[sYield] or 0, WORKED_PERCENT)
    end
    return tBonus
end

local function ParseMarks(pPlayer)
    local tList = {}
    for sIndex in string.gmatch(pPlayer:GetProperty(K_MARKS) or '', '%d+') do
        table.insert(tList, tonumber(sIndex))
    end
    return tList
end

-- Plots that left the worked set, and plots whose base may have changed, lose their +50% bits before any yield is read.
local function ClearStalePy(pPlayer, iPlayer, tPlan)
    local bAll = tInvalidAll[iPlayer] == true
    tInvalidAll[iPlayer] = nil
    for _, iIndex in ipairs(ParseMarks(pPlayer)) do
        if tPlan.py[iIndex] == nil then
            local pPlot = Map.GetPlotByIndex(iIndex)
            if pPlot ~= nil then
                ClearKeys(pPlot, tKeysPy)
            end
        end
    end
    for iIndex, pPlot in pairs(tPlan.py) do
        if bAll or tInvalidPlots[iIndex] then
            ClearKeys(pPlot, tKeysPy)
            tInvalidPlots[iIndex] = nil
        end
    end
end

local function NewWant(tWants, pPlot)
    local tWant = tWants[pPlot:GetIndex()]
    if tWant == nil then
        tWant = { plot = pPlot, cc = {}, strat = {}, lux = {} }
        tWants[pPlot:GetIndex()] = tWant
    end
    return tWant
end

-- Turns the plan into the value of every carrier, and a breakdown for logs, tests and the console.
local function BuildWants(pPlayer, iPlayer, tPlan, iDawn, iActive)
    local tWants = {}
    local tInfo = {
        aura1 = 0, aura2 = 0, py = 0, cc = 0, ccTotals = {}, strat = {}, lux = {}, fold = {}, cities = 0, favor = 0, gold = 0, fleet = 0, gorgons = iActive,
    }
    for _, pPlot in pairs(tPlan.aura1) do
        NewWant(tWants, pPlot).aura1 = true
        tInfo.aura1 = tInfo.aura1 + 1
    end
    for _, pPlot in pairs(tPlan.aura2) do
        NewWant(tWants, pPlot).aura2 = true
        tInfo.aura2 = tInfo.aura2 + 1
    end

    for iIndex, pPlot in pairs(tPlan.py) do
        local tBase = BaseYields(pPlayer, pPlot, true)
        NewWant(tWants, pPlot).py = { base = tBase, bonus = Bonuses(tBase) }
        tInfo.py = tInfo.py + 1
    end

    -- Unworked plots: the yield goes to the city that owns the plot (or the nearest city) at the farm rate.
    local tSums, tCities = {}, {}
    local tIndexes = {}
    for iIndex in pairs(tPlan.cc) do
        table.insert(tIndexes, iIndex)
    end
    table.sort(tIndexes)
    for _, iIndex in ipairs(tIndexes) do
        local pPlot = tPlan.cc[iIndex]
        local pCity = OwningCity(pPlayer, iPlayer, pPlot)
        if pCity ~= nil then
            local iCity = pCity:GetID()
            tCities[iCity] = pCity
            tSums[iCity] = tSums[iCity] or {}
            local tPlotYields = RawYields(pPlayer, pPlot)
            for _, sYield in ipairs(YIELDS) do
                tSums[iCity][sYield] = (tSums[iCity][sYield] or 0) + (tPlotYields[sYield] or 0)
            end
            tInfo.cc = tInfo.cc + 1
        end
    end
    local tGold = {}   -- [cityID] = gold carried by that city centre
    for iCity, tSum in pairs(tSums) do
        local tWant = NewWant(tWants, CenterPlot(tCities[iCity]))
        for _, sYield in ipairs(YIELDS) do
            local iAmount = ClampValue('CC', PercentOf(tSum[sYield] or 0, FARM_PERCENT[iDawn]), 'city ' .. iCity .. ' ' .. sYield)
            tWant.cc[sYield] = iAmount
            tInfo.ccTotals[sYield] = (tInfo.ccTotals[sYield] or 0) + iAmount
        end
    end

    local pCapital = pPlayer:GetCities():GetCapitalCity()
    local function Capital()
        return pCapital ~= nil and NewWant(tWants, CenterPlot(pCapital)) or nil
    end

    -- Air-lifted resources: strategic extraction per plot, luxuries as a single import copy or six gold when already owned.
    local tStrat = {}
    for _, tEntry in pairs(tPlan.strat) do
        tStrat[tEntry.info.key] = (tStrat[tEntry.info.key] or 0) + STRAT_PER_PLOT
    end
    for sKey, iAmount in pairs(tStrat) do
        local iValue = ClampValue('STRAT', iAmount, 'player ' .. iPlayer .. ' ' .. sKey)
        tInfo.strat[sKey] = iValue
        local tCapital = Capital()
        if tCapital ~= nil then
            tCapital.strat[sKey] = iValue
        end
    end
    local pResources = pPlayer:GetResources()
    for _, iResource in ipairs(tPlan.luxOrder) do
        local tEntry = tPlan.lux[iResource]
        local bOwned = pResources:HasResource(iResource) == true or (pResources:GetResourceAmount(iResource) or 0) > 0
        if bOwned then
            local pCity = OwningCity(pPlayer, iPlayer, tEntry.plot)
            if pCity ~= nil then
                tGold[pCity:GetID()] = (tGold[pCity:GetID()] or 0) + LUX_FOLD_GOLD
                tCities[pCity:GetID()] = pCity
            end
            tInfo.fold[tEntry.info.key] = LUX_FOLD_GOLD
        else
            tInfo.lux[tEntry.info.key] = 1
            local tCapital = Capital()
            if tCapital ~= nil then
                tCapital.lux[tEntry.info.key] = true
            end
        end
    end

    -- Signal station: support to the capital, gold to the city nearest the platform that reached the foreign city.
    for _, sKey in ipairs(tPlan.cityOrder) do
        local tScan = tPlan.cities[sKey].scan
        tInfo.cities = tInfo.cities + 1
        tInfo.favor = tInfo.favor + STATION_FAVOR
        local pCity = OwningCity(pPlayer, iPlayer, tScan.plot)
        if pCity ~= nil then
            tGold[pCity:GetID()] = (tGold[pCity:GetID()] or 0) + STATION_GOLD
            tCities[pCity:GetID()] = pCity
        end
    end
    for iCity, iAmount in pairs(tGold) do
        local iValue = ClampValue('GOLD', iAmount, 'city ' .. iCity)
        NewWant(tWants, CenterPlot(tCities[iCity])).gold = iValue
        tInfo.gold = tInfo.gold + iValue
    end
    if tInfo.favor > 0 then
        local tCapital = Capital()
        if tCapital ~= nil then
            tCapital.favor = ClampValue('FAVOR', tInfo.favor, 'player ' .. iPlayer)
        end
    end
    if iDawn == 1 and iActive > 0 then
        local iFleet = ClampValue('FLEET', math.min(iActive, FLEET_MAX), 'player ' .. iPlayer)
        tInfo.fleet = iFleet
        local pCities = pPlayer:GetCities()
        if pCities ~= nil then
            for _, pCity in pCities:Members() do
                local pCenter = CenterPlot(pCity)
                if pCenter ~= nil then
                    NewWant(tWants, pCenter).fleet = iFleet
                end
            end
        end
    end
    return tWants, tInfo
end

-- ---------------------------------------------------------------- writing the carriers

local function WriteAura(pPlot, tWant)
    return SetNumber(pPlot, K_AURA[1], tWant.aura1 and 1 or 0) + SetNumber(pPlot, K_AURA[2], tWant.aura2 and 1 or 0)
end

local function WritePy(pPlot, tWant)
    local iChanges = 0
    for _, sYield in ipairs(YIELDS) do
        local iBonus = tWant.py ~= nil and ClampValue('PY', tWant.py.bonus[sYield], 'plot ' .. pPlot:GetIndex() .. ' ' .. sYield) or 0
        iChanges = iChanges + SetBits(pPlot, PyPrefix(sYield), BITS.PY, iBonus)
        if tWant.py ~= nil then
            -- the snapshot is stored even when it is 0, so a missing value always means "not taken yet"
            if pPlot:GetProperty(BaseKey(sYield)) ~= tWant.py.base[sYield] then
                pPlot:SetProperty(BaseKey(sYield), tWant.py.base[sYield])
                iChanges = iChanges + 1
            end
        else
            iChanges = iChanges + SetNumber(pPlot, BaseKey(sYield), 0)
        end
    end
    return iChanges
end

local function WriteLedger(pPlot, tWant)
    local iChanges = 0
    for _, sYield in ipairs(YIELDS) do
        iChanges = iChanges + SetBits(pPlot, CcPrefix(sYield), BITS.CC, tWant.cc[sYield] or 0)
    end
    iChanges = iChanges + SetBits(pPlot, KEY .. 'GOLD_', BITS.GOLD, tWant.gold or 0)
    iChanges = iChanges + SetBits(pPlot, KEY .. 'FAVOR_', BITS.FAVOR, tWant.favor or 0)
    iChanges = iChanges + SetBits(pPlot, KEY .. 'FLEET_', BITS.FLEET, tWant.fleet or 0)
    for _, tResource in pairs(tResByIndex) do
        if tResource.kind == 'STRAT' then
            iChanges = iChanges + SetBits(pPlot, StratPrefix(tResource.key), BITS.STRAT, tWant.strat[tResource.key] or 0)
        else
            iChanges = iChanges + SetNumber(pPlot, KEY .. 'LUX_' .. tResource.key, tWant.lux[tResource.key] and 1 or 0)
        end
    end
    return iChanges
end

local function WriteWants(pPlayer, tWants)
    local iChanges = 0
    local tOld = {}
    for _, iIndex in ipairs(ParseMarks(pPlayer)) do
        tOld[iIndex] = true
    end
    local tNew = {}
    for iIndex, tWant in pairs(tWants) do
        local pPlot = tWant.plot
        iChanges = iChanges + WriteAura(pPlot, tWant)
        if tOld[iIndex] or tWant.py ~= nil then
            iChanges = iChanges + WritePy(pPlot, tWant)
        end
        if tOld[iIndex] or tWant.gold ~= nil or tWant.favor ~= nil or tWant.fleet ~= nil or next(tWant.cc) ~= nil
            or next(tWant.strat) ~= nil or next(tWant.lux) ~= nil then
            iChanges = iChanges + WriteLedger(pPlot, tWant)
        end
        table.insert(tNew, iIndex)
    end
    -- Plots that held bits before and are no longer used, such as a lost city's centre, are cleared and dropped from the list.
    for iIndex in pairs(tOld) do
        if tWants[iIndex] == nil then
            local pPlot = Map.GetPlotByIndex(iIndex)
            if pPlot ~= nil then
                iChanges = iChanges + ClearPlot(pPlot)
            end
        end
    end
    table.sort(tNew)
    local sMarks = table.concat(tNew, ',')
    if (pPlayer:GetProperty(K_MARKS) or '') ~= sMarks then
        pPlayer:SetProperty(K_MARKS, sMarks)
    end
    return iChanges
end

-- ---------------------------------------------------------------- switching

-- nil when the platform may switch now, else the reason: 'moves' or 'cooldown'.
local function SwitchBlock(iPlayer, pUnit)
    if (pUnit:GetMovesRemaining() or 0) <= 0 then
        return 'moves'
    end
    local pPlot = PlotOf(pUnit)
    local bOwnLand = pPlot ~= nil and pPlot:GetOwner() == iPlayer
    if not bOwnLand and Game.GetCurrentGameTurn() < (pUnit:GetProperty(K_COOLDOWN) or 0) then
        return 'cooldown'
    end
    return nil
end

local function FinishMoves(pUnit)
    local bOk = pcall(function() UnitManager.FinishMoves(pUnit) end)
    if not bOk or (pUnit:GetMovesRemaining() or 0) > 0 then
        pcall(function() pUnit:ChangeMovesRemaining(-pUnit:GetMovesRemaining()) end)
    end
end

local function MarkDirty(iPlayer, bEveryOwner)
    if iPlayer ~= nil and iPlayer >= 0 then
        tDirty[iPlayer] = true
    end
    if bEveryOwner then
        for iOwner in pairs(tOwners) do
            tDirty[iOwner] = true
        end
    end
    bAnyDirty = true
end

-- Only the receiver abilities of this player need a look at the next safe point.
local function MarkBuffDirty(iPlayer)
    if iPlayer ~= nil and iPlayer >= 0 then
        tBuffDirty[iPlayer] = true
        bAnyDirty = true
    end
end

local Reconcile

-- Returns true, or false and the reason. Used by the command, the AI and the test hook.
local function TrySwitch(iPlayer, pUnit, iModule)
    if iModule ~= 1 and iModule ~= 2 and iModule ~= 3 then
        return false, 'module'
    end
    if GetModule(pUnit) == iModule then
        return false, 'same'
    end
    local sBlock = SwitchBlock(iPlayer, pUnit)
    if sBlock ~= nil then
        return false, sBlock
    end
    local pPlot = PlotOf(pUnit)
    pUnit:SetProperty(K_MOD, iModule)
    if pPlot == nil or pPlot:GetOwner() ~= iPlayer then
        pUnit:SetProperty(K_COOLDOWN, Game.GetCurrentGameTurn() + COOLDOWN_TURNS)
    end
    SyncAbilities(pUnit, iModule, IsDawn(Players[iPlayer]))
    FinishMoves(pUnit)
    tOwners[iPlayer] = true
    MarkDirty(iPlayer)
    Reconcile(iPlayer)
    Log('player ' .. iPlayer .. ' unit ' .. pUnit:GetID() .. ' switched to module ' .. iModule)
    return true
end

local function ModuleScores(tScan)
    return {
        tScan.friends * AI_FRIEND,
        #tScan.cityList * AI_STATION,
        #tScan.pyList * AI_PY + #tScan.ccList * AI_CC + #tScan.res * AI_RES,
    }
end

local function AutoSwitch(pPlayer, iPlayer)
    local iDawn = DawnIndex(pPlayer)
    for _, pUnit in ipairs(ListGorgons(pPlayer)) do
        local iCurrent = GetModule(pUnit)
        local tScores = ModuleScores(ScanUnit(pPlayer, iPlayer, pUnit, iCurrent, iDawn))
        local iBest = iCurrent
        for iModule = 1, 3 do
            if tScores[iModule] > tScores[iBest] then
                iBest = iModule
            end
        end
        if iBest ~= iCurrent and tScores[iBest] - tScores[iCurrent] >= AI_SWITCH_MARGIN then
            TrySwitch(iPlayer, pUnit, iBest)
        end
    end
end

-- ---------------------------------------------------------------- engineering

local function RouteIndex(sRoute)
    local tRow = GameInfo.Routes[sRoute]
    return tRow ~= nil and tRow.Index or nil
end

local function CanBuildImprovement(pPlayer, pPlot, sImprovement)
    local tRow = GameInfo.Improvements[sImprovement]
    if tRow == nil or pPlot:IsCity() then
        return false, nil
    end
    local function Can(iTeam)
        local bOk, bCan = pcall(function() return ImprovementBuilder.CanHaveImprovement(pPlot, tRow.Index, iTeam) end)
        return bOk and bCan == true
    end
    local bTeamOk, iTeam = pcall(function() return pPlayer:GetTeam() end)
    return Can(NO_TEAM) or (bTeamOk and iTeam ~= nil and Can(iTeam)), tRow.Index
end

-- Whether the kind can be built on this plot now: own or unowned land, and the engine accepts it.
local function CanEngineer(pPlayer, iPlayer, pPlot, sKind)
    local iOwner = pPlot:GetOwner()
    if iOwner ~= nil and iOwner >= 0 and iOwner ~= iPlayer then
        return false
    end
    if sKind == 'RAILROAD' then
        local iRoute = RouteIndex(ENGINEER_KINDS[sKind])
        return iRoute ~= nil and not pPlot:IsWater() and not pPlot:IsImpassable() and pPlot:GetRouteType() ~= iRoute
    end
    return (CanBuildImprovement(pPlayer, pPlot, ENGINEER_KINDS[sKind]))
end

local function BuildRoute(pPlot, sRoute)
    local iRoute = RouteIndex(sRoute)
    local bOk, sErr = pcall(function() RouteBuilder.SetRouteType(pPlot, iRoute) end)
    if not bOk then
        Log('route placement failed at plot ' .. pPlot:GetIndex() .. ': ' .. tostring(sErr))
    end
    return bOk and pPlot:GetRouteType() == iRoute
end

local function BuildImprovement(iPlayer, pPlot, sImprovement)
    local iImprovement = GameInfo.Improvements[sImprovement].Index
    local bOk, sErr = pcall(function() ImprovementBuilder.SetImprovementType(pPlot, iImprovement, iPlayer) end)
    if not bOk then
        Log('improvement placement failed at plot ' .. pPlot:GetIndex() .. ': ' .. tostring(sErr))
    end
    return bOk and pPlot:GetImprovementType() == iImprovement
end

local function NormalizeKind(vKind)
    if type(vKind) ~= 'string' then
        return nil
    end
    local sKind = vKind:upper():gsub('^IMPROVEMENT_', ''):gsub('^ROUTE_', '')
    return ENGINEER_KINDS[sKind] ~= nil and sKind or nil
end

-- Returns true, or false and the reason. A refused or failed build keeps the charge.
local function TryEngineer(iPlayer, pUnit, iX, iY, vKind)
    local pPlayer = Players[iPlayer]
    local sKind = NormalizeKind(vKind)
    if sKind == nil then
        return false, 'kind'
    end
    if GetModule(pUnit) ~= 2 then
        return false, 'module'
    end
    if GetCharges(pUnit) < 1 then
        return false, 'charges'
    end
    local pPlot = IsNumber(iX) and IsNumber(iY) and Map.GetPlot(iX, iY) or nil
    if pPlot == nil or Distance(pPlot, PlotOf(pUnit)) > ENG_RANGE then
        return false, 'range'
    end
    if not CanEngineer(pPlayer, iPlayer, pPlot, sKind) then
        return false, 'blocked'
    end
    local bBuilt
    if sKind == 'RAILROAD' then
        bBuilt = BuildRoute(pPlot, ENGINEER_KINDS[sKind])
    else
        bBuilt = BuildImprovement(iPlayer, pPlot, ENGINEER_KINDS[sKind])
    end
    if not bBuilt then
        return false, 'failed'
    end
    pUnit:SetProperty(K_CHARGES, GetCharges(pUnit) - 1)
    tOwners[iPlayer] = true
    MarkDirty(iPlayer)
    Log('player ' .. iPlayer .. ' unit ' .. pUnit:GetID() .. ' built ' .. sKind .. ' at plot ' .. pPlot:GetIndex() .. ', charges left ' .. GetCharges(pUnit))
    return true
end

-- ---------------------------------------------------------------- preview

local function BuildPreview(pPlayer, iPlayer, tScan, iDawn)
    local pUnit, pPlot = tScan.unit, tScan.plot
    local tBoost, tProxy = {}, {}
    for _, pFarm in ipairs(tScan.pyList) do
        local tBonus = Bonuses(BaseYields(pPlayer, pFarm, false))
        for _, sYield in ipairs(YIELDS) do
            tBoost[sYield] = (tBoost[sYield] or 0) + tBonus[sYield]
        end
    end
    for _, pFarm in ipairs(tScan.ccList) do
        local tFarmYields = RawYields(pPlayer, pFarm)
        for _, sYield in ipairs(YIELDS) do
            tProxy[sYield] = (tProxy[sYield] or 0) + (tFarmYields[sYield] or 0)
        end
    end
    local tStrat, tLux, iLuxGold, tSeen = {}, {}, 0, {}
    local pResources = pPlayer:GetResources()
    for _, tEntry in ipairs(tScan.res) do
        local tInfo = tEntry.info
        if tSeen[tInfo.type] == nil then
            tSeen[tInfo.type] = true
            if tInfo.kind == 'STRAT' then
                table.insert(tStrat, tInfo.type)
            elseif pResources:HasResource(tInfo.index) == true or (pResources:GetResourceAmount(tInfo.index) or 0) > 0 then
                iLuxGold = iLuxGold + LUX_FOLD_GOLD
            else
                table.insert(tLux, tInfo.type)
            end
        end
    end
    local tKinds = {}
    for _, sKind in ipairs({ 'RAILROAD', 'FORT', 'AIRSTRIP' }) do
        if CanEngineer(pPlayer, iPlayer, pPlot, sKind) then
            table.insert(tKinds, sKind)
        end
    end
    local iCovered = #tScan.cityList
    local tParts = {
        'X=' .. pPlot:GetX(), 'Y=' .. pPlot:GetY(),
        'COOLDOWN=' .. COOLDOWN_TURNS,
        'M1_UNITS=' .. tScan.friends,
        'M2_UNITS=' .. tScan.inAura,
        'M2_CITIES=' .. iCovered, 'M2_FAVOR=' .. iCovered * STATION_FAVOR, 'M2_GOLD=' .. iCovered * STATION_GOLD,
        'ENG=' .. GetCharges(pUnit), 'ENG_MAX=' .. ENG_CHARGES_START, 'ENG_KINDS=' .. table.concat(tKinds, ','),
        'M3_BOOST=' .. #tScan.pyList, 'M3_PROXY=' .. #tScan.ccList, 'M3_RATE=' .. FARM_PERCENT[iDawn],
    }
    for _, sYield in ipairs(YIELDS) do
        table.insert(tParts, 'M3_' .. sYield .. '=' .. ((tBoost[sYield] or 0) + PercentOf(tProxy[sYield] or 0, FARM_PERCENT[iDawn])))
    end
    table.insert(tParts, 'M3_STRAT=' .. table.concat(tStrat, ','))
    table.insert(tParts, 'M3_LUX=' .. table.concat(tLux, ','))
    table.insert(tParts, 'M3_LUXGOLD=' .. iLuxGold)
    return table.concat(tParts, ';')
end

-- ---------------------------------------------------------------- aura receivers

-- The plots inside the aura of the player's combat module platforms and of its support module platforms, keyed by plot index.
local function AuraSets(pPlayer)
    local tCombat, tSupport = {}, {}
    for _, pUnit in ipairs(ListGorgons(pPlayer)) do
        local iModule = GetModule(pUnit)
        local tSet = (iModule == 1 and tCombat) or (iModule == 2 and tSupport) or nil
        if tSet ~= nil then
            for _, pNear in ipairs(Disk(PlotOf(pUnit), AURA_RADIUS)) do
                tSet[pNear:GetIndex()] = pNear
            end
        end
    end
    return tCombat, tSupport
end

local function TagsOf(pUnit)
    local tRow = GameInfo.Units[pUnit:GetType()]
    return tRow ~= nil and tUnitTags[tRow.UnitType] or nil
end

-- Which receiver abilities apply to this unit type, by index in RECEIVERS, from the tags of the abilities.
local function BuffKinds(pUnit)
    local iType = pUnit:GetType()
    local tKinds = tBuffKinds[iType]
    if tKinds == nil then
        tKinds = {}
        local tTags = TagsOf(pUnit)
        for iKind = 1, #RECEIVERS do
            tKinds[iKind] = false
            for sTag in pairs(tBuffTags[iKind]) do
                if tTags ~= nil and tTags[sTag] then
                    tKinds[iKind] = true
                    break
                end
            end
        end
        tBuffKinds[iType] = tKinds
    end
    return tKinds
end

-- Plots within reach of an own observation unit: a Cecil siege unit there gets the range receiver, with or without a platform.
local function ObservedSet(pUnits)
    local tSet = {}
    for _, pUnit in pUnits:Members() do
        local tTags = TagsOf(pUnit)
        local pPlot = (tTags ~= nil and tTags[OBSERVER_TAG]) and PlotOf(pUnit) or nil
        if pPlot ~= nil then
            for _, pNear in ipairs(Disk(pPlot, OBSERVER_REACH)) do
                tSet[pNear:GetIndex()] = true
            end
        end
    end
    return tSet
end

local function IsFleetEligible(pUnit)
    local iType = pUnit:GetType()
    local bEligible = tFleetEligible[iType]
    if bEligible == nil then
        bEligible = false
        local tRow = GameInfo.Units[iType]
        local tTags = tRow ~= nil and tUnitTags[tRow.UnitType] or nil
        if tTags ~= nil then
            for sTag in pairs(tFleetTags) do
                if tTags[sTag] then
                    bEligible = true
                    break
                end
            end
        end
        tFleetEligible[iType] = bEligible
    end
    return bEligible
end

-- Project 115 fleet combat strength bits (+1/+2/+4 for Air & Siege = floor(min(active, 12) / 2), max +6).
local function SyncFleetBuffs(pPlayer, iPlayer, iDawn, iActive)
    local pUnits = pPlayer:GetUnits()
    if pUnits == nil then
        return 0
    end
    local iBonus = (iDawn == 1 and iActive > 0) and math.floor(math.min(iActive, FLEET_MAX) / 2) or 0
    local iChanged = 0
    for _, pUnit in pUnits:Members() do
        if IsFleetEligible(pUnit) then
            local bOk, bUnitChanged = pcall(function()
                local bAny = false
                for iBit = 0, #FLEET_STR_ABILITY - 1 do
                    local iWant = math.floor(iBonus / 2 ^ iBit) % 2
                    if SetAbility(pUnit, FLEET_STR_ABILITY[iBit + 1], iWant) then
                        bAny = true
                    end
                end
                return bAny
            end)
            if not bOk then
                Log('fleet buff sync failed for unit ' .. pUnit:GetID() .. ': ' .. tostring(bUnitChanged))
            elseif bUnitChanged then
                iChanged = iChanged + 1
            end
        end
    end
    if iChanged > 0 then
        Log('player ' .. iPlayer .. ': fleet combat strength +' .. iBonus .. ' updated on ' .. iChanged .. ' units')
    end
    return iBonus
end

local function FormatFleetList(tScans)
    local tEntries = {}
    for iIndex, tScan in ipairs(tScans) do
        if iIndex > FLEET_MAX then
            break
        end
        table.insert(tEntries, 'M' .. tScan.module .. '(' .. tScan.plot:GetX() .. ',' .. tScan.plot:GetY() .. ')')
    end
    return table.concat(tEntries, ' ')
end

-- Sets the receiver abilities of every unit of the player from the aura sets, so a pass can be repeated, a game loaded or a unit lost without
-- leaving a count behind: the engine's own count is read and brought to 0 or 1.
-- Returns the number of units with a module 1 strength buff on, the number with the range buff on and the number changed.
local function SyncBuffs(pPlayer, iPlayer, tCombat, tSupport)
    local pUnits = pPlayer:GetUnits()
    if pUnits == nil then
        return 0, 0, 0
    end
    local bCecil = IsCecil(iPlayer)
    local tObserved = bCecil and ObservedSet(pUnits) or {}
    local iOn, iRanged, iChanged = 0, 0, 0
    for _, pUnit in pUnits:Members() do
        local tKinds = BuffKinds(pUnit)
        local bStrength, bSiegeRange = false, tKinds[R_RANGE]
        for iKind = 1, R_RANGE - 1 do
            bStrength = bStrength or tKinds[iKind]
        end
        local iHeld, iRangeHeld = pUnit:GetProperty(K_BUFF) or 0, pUnit:GetProperty(K_RANGE) or 0
        if bStrength or bSiegeRange or iHeld > 0 or iRangeHeld > 0 then
            local pPlot = PlotOf(pUnit)
            local iIndex = pPlot ~= nil and pPlot:GetIndex() or nil
            local bCombat = iIndex ~= nil and tCombat[iIndex] ~= nil
            -- other owners keep the official bonus, which can outlive its observer, so the script gives them no range of its own
            local bRange = bCecil and iIndex ~= nil and (bCombat or tSupport[iIndex] ~= nil or tObserved[iIndex] == true)
            local bOk, bChanged = pcall(function()
                local bAny = false
                for iKind, sAbility in ipairs(RECEIVERS) do
                    local bInside = bCombat
                    if iKind == R_RANGE then
                        bInside = bRange
                    end
                    if SetAbility(pUnit, sAbility, (bInside and tKinds[iKind]) and 1 or 0) then
                        bAny = true
                    end
                end
                return bAny
            end)
            if not bOk then
                Log('receiver sync failed for unit ' .. pUnit:GetID() .. ': ' .. tostring(bChanged))
            else
                if bChanged then
                    iChanged = iChanged + 1
                end
                local iWant = (bCombat and bStrength) and 1 or 0
                local iRangeWant = (bRange and bSiegeRange) and 1 or 0
                if iHeld ~= iWant then
                    pUnit:SetProperty(K_BUFF, iWant)
                end
                if iRangeHeld ~= iRangeWant then
                    pUnit:SetProperty(K_RANGE, iRangeWant)
                end
                iOn, iRanged = iOn + iWant, iRanged + iRangeWant
            end
        end
    end
    if iChanged > 0 then
        Log('player ' .. iPlayer .. ': aura receivers, module 1 strength on ' .. iOn .. ' units, siege range on ' .. iRanged .. ', ' .. iChanged .. ' changed')
    end
    return iOn, iRanged, iChanged
end

-- Damaged aircraft inside a module 1 aura regain AIR_HEAL damage (never below 0). Returns the number of aircraft healed.
local function HealAircraft(pPlayer, iPlayer)
    local pUnits = pPlayer:GetUnits()
    if pUnits == nil then
        return 0
    end
    local tAura = AuraSets(pPlayer)
    if next(tAura) == nil then
        return 0
    end
    local iUnits, iPoints = 0, 0
    for _, pUnit in pUnits:Members() do
        if BuffKinds(pUnit)[R_AIR] then
            local iDamage = pUnit:GetDamage() or 0
            local pPlot = PlotOf(pUnit)
            if iDamage > 0 and pPlot ~= nil and tAura[pPlot:GetIndex()] ~= nil then
                local iHeal = math.min(AIR_HEAL, iDamage)
                local bOk, sErr = pcall(function() pUnit:ChangeDamage(-iHeal) end)
                if bOk then
                    iUnits = iUnits + 1
                    iPoints = iPoints + iHeal
                else
                    Log('aircraft heal failed for unit ' .. pUnit:GetID() .. ': ' .. tostring(sErr))
                end
            end
        end
    end
    if iUnits > 0 then
        Log('player ' .. iPlayer .. ': ' .. iUnits .. ' aircraft inside a module 1 aura healed ' .. iPoints .. ' damage')
    end
    return iUnits
end

-- ---------------------------------------------------------------- reconcile

local function ReconcilePlayer(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil then
        return nil
    end
    local tGorgons = ListGorgons(pPlayer)
    local bMarked = (pPlayer:GetProperty(K_MARKS) or '') ~= ''
    if #tGorgons == 0 and not bMarked and not tOwners[iPlayer] then
        return nil
    end
    if #tGorgons > 0 then
        tOwners[iPlayer] = true
    end
    local iDawn = DawnIndex(pPlayer)
    local tScans = {}
    for _, pUnit in ipairs(tGorgons) do
        local iModule = EnsureUnitState(pUnit, iDawn == 1)
        table.insert(tScans, ScanUnit(pPlayer, iPlayer, pUnit, iModule, iDawn))
    end
    local tPlan = BuildPlan(tScans)
    ClearStalePy(pPlayer, iPlayer, tPlan)
    local tWants, tInfo = BuildWants(pPlayer, iPlayer, tPlan, iDawn, #tGorgons)
    local iChanges = WriteWants(pPlayer, tWants)
    tInfo.buffs, tInfo.rangeBuffs = SyncBuffs(pPlayer, iPlayer, tPlan.aura1, tPlan.aura2)
    tInfo.fleetStr = SyncFleetBuffs(pPlayer, iPlayer, iDawn, #tGorgons)
    if (pPlayer:GetProperty(K_ACTIVE) or 0) ~= #tGorgons then
        pPlayer:SetProperty(K_ACTIVE, #tGorgons)
    end
    local sFleetList = iDawn == 1 and FormatFleetList(tScans) or ''
    if (pPlayer:GetProperty(K_FLEET_LIST) or '') ~= sFleetList then
        pPlayer:SetProperty(K_FLEET_LIST, sFleetList)
    end
    for _, tScan in ipairs(tScans) do
        local sPreview = BuildPreview(pPlayer, iPlayer, tScan, iDawn)
        if tScan.unit:GetProperty(K_PREVIEW) ~= sPreview then
            tScan.unit:SetProperty(K_PREVIEW, sPreview)
        end
    end
    tInfo.changes = iChanges
    tBreakdown[iPlayer] = tInfo
    if #tGorgons == 0 then
        tOwners[iPlayer] = nil
    end
    if iChanges > 0 then
        Log('player ' .. iPlayer .. ': ' .. #tGorgons .. ' platforms, aura ' .. tInfo.aura1 .. '/' .. tInfo.aura2 .. ', worked ' .. tInfo.py
            .. ', unworked ' .. tInfo.cc .. ', station cities ' .. tInfo.cities .. ', gold ' .. tInfo.gold .. ', ' .. iChanges .. ' carrier changes')
    end
    return tInfo
end

Reconcile = function(iPlayer)
    if bBusy then
        tDirty[iPlayer] = true
        bAnyDirty = true
        return nil
    end
    bBusy = true
    local bOk, vResult = pcall(ReconcilePlayer, iPlayer)
    bBusy = false
    if not bOk then
        Log('reconcile failed for player ' .. tostring(iPlayer) .. ': ' .. tostring(vResult))
        return nil
    end
    return vResult
end

-- A unit moved, appeared or was lost: only the receiver abilities can have changed.
local function SyncBuffsOnly(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not HasReceivers(iPlayer) then
        return
    end
    if bBusy then
        MarkBuffDirty(iPlayer)
        return
    end
    bBusy = true
    local bOk, vResult = pcall(function()
        local iOn, iRanged = SyncBuffs(pPlayer, iPlayer, AuraSets(pPlayer))
        local iFleetStr = SyncFleetBuffs(pPlayer, iPlayer, DawnIndex(pPlayer), #ListGorgons(pPlayer))
        if tBreakdown[iPlayer] ~= nil then
            tBreakdown[iPlayer].buffs, tBreakdown[iPlayer].rangeBuffs = iOn, iRanged
            tBreakdown[iPlayer].fleetStr = iFleetStr
        end
    end)
    bBusy = false
    if not bOk then
        Log('receiver sync failed for player ' .. tostring(iPlayer) .. ': ' .. tostring(vResult))
    end
end

local function Flush()
    if not bAnyDirty or bBusy then
        return
    end
    local tPending, tBuffPending = tDirty, tBuffDirty
    tDirty, tBuffDirty = {}, {}
    bAnyDirty = false
    for iPlayer in pairs(tPending) do
        if Reconcile(iPlayer) ~= nil then
            tBuffPending[iPlayer] = nil
        end
    end
    for iPlayer in pairs(tBuffPending) do
        SyncBuffsOnly(iPlayer)
    end
    if not bAnyDirty then
        tInvalidPlots = {}
    end
end

-- ---------------------------------------------------------------- events and commands

local function ScanOwners()
    for _, iPlayer in ipairs(PlayerManager.GetWasEverAliveIDs()) do
        local pPlayer = Players[iPlayer]
        if pPlayer ~= nil and (#ListGorgons(pPlayer) > 0 or (pPlayer:GetProperty(K_MARKS) or '') ~= '' or IsDawn(pPlayer)) then
            tOwners[iPlayer] = true
        end
        if pPlayer ~= nil and IsCecil(iPlayer) then
            MarkBuffDirty(iPlayer)
        end
    end
end

local function OnPlayerTurnStarted(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or pPlayer:GetUnits() == nil then
        return
    end
    if #ListGorgons(pPlayer) > 0 then
        tOwners[iPlayer] = true
    end
    if tOwners[iPlayer] then
        tDirty[iPlayer] = nil
        tBuffDirty[iPlayer] = nil
        Reconcile(iPlayer)
        local bOk, sErr = pcall(HealAircraft, pPlayer, iPlayer)
        if not bOk then
            Log('aircraft heal failed for player ' .. iPlayer .. ': ' .. tostring(sErr))
        end
    else
        SyncBuffsOnly(iPlayer)
    end
    Flush()
end

-- Unit moves are still 0 during PlayerTurnStarted; PlayerTurnStartComplete fires once moves are restored and before AI units move.
local function OnPlayerTurnStartComplete(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or pPlayer:GetUnits() == nil or pPlayer:IsHuman() then
        return
    end
    if #ListGorgons(pPlayer) > 0 then
        tOwners[iPlayer] = true
    end
    if tOwners[iPlayer] then
        local bOk, sErr = pcall(AutoSwitch, pPlayer, iPlayer)
        if not bOk then
            Log('auto switch failed for player ' .. iPlayer .. ': ' .. tostring(sErr))
        end
    end
    Flush()
end

local function OnSwitchRequest(iPlayer, tParams)
    local pUnit = tParams ~= nil and FindGorgon(iPlayer, tParams.UnitID) or nil
    if pUnit == nil then
        Log('switch refused for player ' .. tostring(iPlayer) .. ': no such platform')
        return
    end
    local bOk, sReason = TrySwitch(iPlayer, pUnit, tParams.Module)
    if not bOk then
        Log('switch refused for unit ' .. pUnit:GetID() .. ': ' .. tostring(sReason))
    end
end

local function OnEngineerRequest(iPlayer, tParams)
    local pUnit = tParams ~= nil and FindGorgon(iPlayer, tParams.UnitID) or nil
    if pUnit == nil then
        Log('engineering refused for player ' .. tostring(iPlayer) .. ': no such platform')
        return
    end
    local bOk, sReason = TryEngineer(iPlayer, pUnit, tParams.X, tParams.Y, tParams.Kind)
    if not bOk then
        Log('engineering refused for unit ' .. pUnit:GetID() .. ': ' .. tostring(sReason))
    end
end

-- The UI reports open borders; the value kept is the turn of the report, or 0 for closed.
local function OnBordersRequest(iPlayer, tParams)
    local pPlayer = Players[iPlayer]
    local iOther = tParams ~= nil and tParams.OtherID or nil
    local pOther = IsNumber(iOther) and Players[iOther] or nil
    if pPlayer == nil or pOther == nil or iOther == iPlayer or not pPlayer:IsHuman() then
        return
    end
    local bOpen = tParams.Open == true or tParams.Open == 1
    local iValue = bOpen and Game.GetCurrentGameTurn() or 0
    if (pPlayer:GetProperty(KEY .. 'OB_' .. iOther) or 0) ~= iValue then
        pPlayer:SetProperty(KEY .. 'OB_' .. iOther, iValue)
        MarkDirty(iPlayer)
    end
end

-- A unit appeared (bought, trained, granted by a script) or was upgraded; the first platform starts counting here.
local function OnUnitAdded(iPlayer, iUnit)
    if FindGorgon(iPlayer, iUnit) ~= nil then
        tOwners[iPlayer] = true
        MarkDirty(iPlayer)
    elseif HasReceivers(iPlayer) then
        MarkBuffDirty(iPlayer)
    end
end

local function OnUnitMoved(iPlayer, iUnit)
    if not HasReceivers(iPlayer) then
        return
    end
    if FindGorgon(iPlayer, iUnit) ~= nil then
        MarkDirty(iPlayer)
    else
        MarkBuffDirty(iPlayer)
    end
end

local function OnUnitGone(iPlayer)
    if tOwners[iPlayer] then
        MarkDirty(iPlayer)
    elseif IsCecil(iPlayer) then
        MarkBuffDirty(iPlayer)
    end
end

local function OnUnitKilled(iKilledPlayer)
    OnUnitGone(iKilledPlayer)
end

local function InvalidatePlot(iX, iY)
    local pPlot = Map.GetPlot(iX, iY)
    if pPlot ~= nil then
        for _, pNear in ipairs(Disk(pPlot, 1)) do
            tInvalidPlots[pNear:GetIndex()] = true
        end
    end
    MarkDirty(nil, true)
end

local function NotifyDawnHuman(iPlayer, iX, iY)
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or not pPlayer:IsHuman() or NotificationTypes == nil then
        return
    end
    local iNotify = NotificationTypes.USER_DEFINED_5
    if iNotify == nil then
        return
    end
    local bOk, sErr = pcall(function()
        NotificationManager.SendNotification(iPlayer, iNotify,
            Locale.Lookup('LOC_NOTIFICATION_TSOD_CE_DAWN_115_MESSAGE'),
            Locale.Lookup('LOC_NOTIFICATION_TSOD_CE_DAWN_115_SUMMARY'), iX, iY)
    end)
    if not bOk then
        Log('Project 115 notification failed: ' .. tostring(sErr))
    end
end

local function OnCityProjectCompleted(iPlayer, iCity, iProject, iBuilding, iX, iY, bCancelled)
    if iDawnProject == nil or iProject ~= iDawnProject or bCancelled then
        return
    end
    local pPlayer = Players[iPlayer]
    if pPlayer == nil or IsDawn(pPlayer) then
        return
    end
    pPlayer:SetProperty(K_DAWN, 1)
    if Game ~= nil and Game.GetEras ~= nil then
        local bOk, sErr = pcall(function()
            Game.GetEras():ChangePlayerEraScore(iPlayer, DAWN_ERA_SCORE)
        end)
        if not bOk then
            Log('Project 115 era score failed for player ' .. tostring(iPlayer) .. ': ' .. tostring(sErr))
        end
    end
    NotifyDawnHuman(iPlayer, iX, iY)
    tOwners[iPlayer] = true
    MarkDirty(iPlayer)
    Reconcile(iPlayer)
    Log('player ' .. tostring(iPlayer) .. ' completed Project 115: Sky Link active (+' .. DAWN_ERA_SCORE .. ' era score)')
end

local function OnTechOrCivic(iPlayer)
    if tOwners[iPlayer] then
        tInvalidAll[iPlayer] = true
        MarkDirty(iPlayer)
    end
end

local function OnOwnerEvent(iPlayer)
    if iPlayer ~= nil and tOwners[iPlayer] then
        MarkDirty(iPlayer)
    end
end

local function OnMapEvent()
    MarkDirty(nil, true)
end

local function OnPlayerDefeat(iPlayer)
    tDirty[iPlayer] = true
    MarkDirty(nil, true)
end

local function Register(sKind, sName, fCallback)
    local bOk, sErr = pcall(function()
        local tOwner = sKind == 'game' and GameEvents or Events
        tOwner[sName].Add(fCallback)
    end)
    if not bOk then
        Log('event ' .. sName .. ' not available: ' .. tostring(sErr))
    end
end

local function Initialize()
    local tUnit = GameInfo.Units[UNIT_TYPE]
    if tUnit == nil then
        Log('unit ' .. UNIT_TYPE .. ' not in the database, script idle')
        return
    end
    iGorgonType = tUnit.Index
    local tDawnProject = GameInfo.Projects ~= nil and GameInfo.Projects[DAWN_PROJECT] or nil
    iDawnProject = tDawnProject ~= nil and tDawnProject.Index or nil
    CollectKnownProps()
    BuildTables()
    BuildBuffTables()
    pcall(ScanOwners)
    MarkDirty(nil, true)

    Register('game', 'PlayerTurnStarted', OnPlayerTurnStarted)
    Register('game', 'PlayerTurnStartComplete', OnPlayerTurnStartComplete)
    Register('game', 'TsoDCE_GorgonSwitch', OnSwitchRequest)
    Register('game', 'TsoDCE_GorgonEngineer', OnEngineerRequest)
    Register('game', 'TsoDCE_GorgonBorders', OnBordersRequest)
    Register('events', 'UnitAddedToMap', OnUnitAdded)       -- Events only: GameEvents.UnitAddedToMap never fired in game, with no error
    Register('events', 'UnitUpgraded', OnUnitAdded)
    Register('events', 'UnitMoveComplete', OnUnitMoved)
    Register('events', 'UnitTeleported', OnUnitMoved)
    Register('events', 'UnitRemovedFromMap', OnUnitGone)
    Register('events', 'UnitKilledInCombat', OnUnitKilled)
    Register('events', 'ImprovementAddedToMap', InvalidatePlot)
    Register('events', 'ImprovementRemovedFromMap', InvalidatePlot)
    Register('events', 'ImprovementChanged', InvalidatePlot)
    Register('events', 'FeatureAddedToMap', InvalidatePlot)
    Register('events', 'FeatureRemovedFromMap', InvalidatePlot)
    Register('events', 'FeatureChanged', InvalidatePlot)
    Register('events', 'CityWorkerChanged', OnOwnerEvent)
    Register('events', 'CityAddedToMap', OnMapEvent)
    Register('events', 'CityRemovedFromMap', OnMapEvent)
    Register('events', 'CityTransfered', OnMapEvent)
    Register('events', 'CityTileOwnershipChanged', OnMapEvent)
    Register('events', 'CapitalCityChanged', OnMapEvent)
    Register('events', 'ResearchCompleted', OnTechOrCivic)
    Register('events', 'CivicCompleted', OnTechOrCivic)
    Register('events', 'DiplomacyRelationshipChanged', OnMapEvent)
    Register('events', 'DiplomacyDeclareWar', OnMapEvent)
    Register('events', 'DiplomacyMakePeace', OnMapEvent)
    Register('events', 'PlayerDefeat', OnPlayerDefeat)
    Register('events', 'CityProjectCompleted', OnCityProjectCompleted)
    Register('events', 'GameCoreEventPublishComplete', Flush)

    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDCE_Gorgon = Gorgon
    Log('module initialized')
end

-- ---------------------------------------------------------------- public interface

-- Immediate pass for one player; returns the breakdown table (nil when the player has no platform and no marks).
function Gorgon.Refresh(iPlayer)
    return Reconcile(iPlayer)
end

-- Ask for a pass at the next safe point.
function Gorgon.MarkDirty(iPlayer)
    MarkDirty(iPlayer)
end

function Gorgon.GetBreakdown(iPlayer)
    return tBreakdown[iPlayer]
end

-- Console and test hook: the same rules as the command. Returns true, or false and the reason.
function Gorgon.TrySwitch(iPlayer, iUnit, iModule)
    local pUnit = FindGorgon(iPlayer, iUnit)
    if pUnit == nil then
        return false, 'unit'
    end
    return TrySwitch(iPlayer, pUnit, iModule)
end

-- What the carriers hold for one city and one yield: the +50% bits on the plots it owns plus the farming bits on its centre.
-- Compare with the change of pCity:GetYield before and after a pass to catch a base that grows on its own.
function Gorgon.CityLedger(pCity, sYield)
    local iTotal = ReadBits(CenterPlot(pCity), CcPrefix(sYield), BITS.CC)
    for _, pPlot in ipairs(pCity:GetOwnedPlots()) do
        if pPlot:GetIndex() ~= CenterPlot(pCity):GetIndex() then
            iTotal = iTotal + ReadBits(pPlot, PyPrefix(sYield), BITS.PY)
        end
    end
    return iTotal
end

Initialize()
