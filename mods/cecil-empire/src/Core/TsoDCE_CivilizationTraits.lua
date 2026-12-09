include('GameCapabilities')

local CecilPlayersNum = nil
local CecilPlayersMap = nil

local TraitCecilEmpire = 'TRAIT_CIVILIZATION_TSOD_CECIL_EMPIRE'
local GreatPeopleTypePrefix = 'GREAT_PERSON_INDIVIDUAL_TSOD_CE_'
local GreatPeopleClassPrefix = 'GREAT_PERSON_CLASS_TSOD_CE_'
local GreatPeopleOfCecilAvailability = 'TSOD_GreatPeopleOfCecilAvailability'

local IsHettiCecilActivated = GreatPeopleTypePrefix .. 'HETTIE_CECIL_ACTIVATED'

local AllClasses = { 'GENERAL', 'ADMIRAL', 'ENGINEER', 'MERCHANT', 'PROPHET', 'SCIENTIST', 'WRITER', 'ARTIST', 'MUSICIAN' }
local GawainGreatPeopleActivated = 'TSOD_GawainGreatPeopleActivated'

-- EXPERIENCE_ACTIVATE_GOODY_HUT (5) * 3
local AmberGoodyHutExpReward = 15
-- EXPERIENCE_REVEAL_NATURAL_WONDER (10) * 3
-- The engine only grants this to PROMOTION_CLASS_RECON units, so Amber is
-- rewarded from script instead.
local AmberNaturalWonderExpReward = 30

-- Each Selena activation grants this many turns of every Great Person point type.
local SelenaPointTurns = 3

-- Retirement: with a Diplomatic Quarter, Amber retires to head the Intelligence Bureau.
local AmberUnitType = 'UNIT_TSOD_SCOUT_AMBER'
local DiplomaticQuarterType = 'DISTRICT_DIPLOMATIC_QUARTER'
local AmberBureauModifier = 'MODIFIER_TSOD_CE_AMBER_BUREAU_DIPLO_VISIBILITY'
local AmberShadowAuthorityModifier = 'MODIFIER_TSOD_CE_AMBER_RETIRED_SHADOW_AUTHORITY'
local ShadowAuthorityPromotion = 'PROMOTION_TSOD_CE_SHADOW_AUTHORITY'
local AmberRetiredProperty = 'TSOD_CE_AmberRetired'
-- Defined further down, used by OnTurnBegin above it.
local RetireAiAmber

-- [featureId] = { { x, y }, ... } for every natural wonder on the map
local NaturalWonderPlots = nil
-- [playerId] = { [featureId] = true } snapshot of the wonders a player has revealed
local RevealedNaturalWonders = {}

local function startsWith(String, Start)
    return string.sub(String, 1, string.len(Start)) == Start
end

local function endsWith(str, ending)
    return ending == '' or str:sub(- #ending) == ending
end

local function CollectNaturalWonderPlots()
    local tWonders = {}
    for iPlot = 0, Map.GetPlotCount() - 1 do
        local pPlot = Map.GetPlotByIndex(iPlot)
        local featureId = pPlot:GetFeatureType()
        if featureId ~= nil and featureId ~= -1 then
            local tFeature = GameInfo.Features[featureId]
            if tFeature and tFeature.NaturalWonder then
                local tPlots = tWonders[featureId]
                if not tPlots then
                    tPlots = {}
                    tWonders[featureId] = tPlots
                end
                table.insert(tPlots, { pPlot:GetX(), pPlot:GetY() })
            end
        end
    end
    return tWonders
end

local function IsNaturalWonderRevealed(pVisibility, tPlots)
    for _, tPlot in ipairs(tPlots) do
        if pVisibility:IsRevealed(tPlot[1], tPlot[2]) then
            return true
        end
    end
    return false
end

-- Refresh the player's snapshot and return the wonders revealed since last call.
local function SyncRevealedNaturalWonders(playerId)
    if NaturalWonderPlots == nil then
        return {}
    end

    -- Without visibility data every wonder would look undiscovered, so leave the
    -- snapshot untouched and retry on the next call.
    local pVisibility = PlayersVisibility[playerId]
    if not pVisibility then
        return {}
    end

    local tKnown = RevealedNaturalWonders[playerId]
    if not tKnown then
        tKnown = {}
        RevealedNaturalWonders[playerId] = tKnown
    end

    local tNewlyRevealed = {}
    for featureId, tPlots in pairs(NaturalWonderPlots) do
        if (not tKnown[featureId]) and IsNaturalWonderRevealed(pVisibility, tPlots) then
            tKnown[featureId] = true
            table.insert(tNewlyRevealed, featureId)
        end
    end
    return tNewlyRevealed
end

function GetPlayersWithTrait(sTrait)
    local tValid = {}
    local iLength = 0

    for _, iPlayer in pairs(PlayerManager.GetWasEverAliveIDs()) do
        local leaderType = PlayerConfigurations[iPlayer]:GetLeaderTypeName()
        for trait in GameInfo.LeaderTraits() do
            if trait.LeaderType == leaderType and trait.TraitType == sTrait then
                tValid[iPlayer] = Players[iPlayer]
                iLength = iLength + 1
            end
        end
        if not tValid[iPlayer] then
            local civType = PlayerConfigurations[iPlayer]:GetCivilizationTypeName()
            for trait in GameInfo.CivilizationTraits() do
                if trait.CivilizationType == civType and trait.TraitType == sTrait then
                    tValid[iPlayer] = Players[iPlayer]
                    iLength = iLength + 1
                end
            end
        end
    end
    return tValid, iLength
end

function GrantGreatPeopleOfCecil(playerId, sType, sClass, sEra)
    local pPlayer = Players[playerId]
    local tList = pPlayer:GetProperty(GreatPeopleOfCecilAvailability)
    if not tList or #tList < 1 then
        return
    end

    local sFullType = GreatPeopleTypePrefix .. sType

    if tList[sFullType] == false then
        return
    end

    -- Always grant under the individual's own class: a mismatched class is the
    -- only lead for the report of the AI recruiting Cecil's great people.
    local tIndividual = GameInfo.GreatPersonIndividuals[sFullType]
    local sFullClass = tIndividual and tIndividual.GreatPersonClassType
    if not tIndividual or not GameInfo.GreatPersonClasses[sFullClass] or not GameInfo.Eras[sEra] then
        print(string.format('Error: Invalid Great Person - Type: %s, Class: %s, Era: %s', sType, sClass, sEra))
        return
    end

    local hIndividual = GameInfo.GreatPersonIndividuals[sFullType].Hash
    local hClass = GameInfo.GreatPersonClasses[sFullClass].Hash
    local hEra = GameInfo.Eras[sEra].Hash

    Game.GetGreatPeople():GrantPerson(hIndividual, hClass, hEra, 0, playerId, false)

    tList[sFullType] = false
    pPlayer:SetProperty(GreatPeopleOfCecilAvailability, tList)
end

function OnDistrictFirstConstructedGrantGreatPerson(playerId, districtId, _, _)
    if CecilPlayersMap == nil then
        return
    end

    local pPlayer = CecilPlayersMap[playerId]
    if not pPlayer then
        return
    end

    local sDistrict = GameInfo.Districts[districtId].DistrictType
    if sDistrict == 'DISTRICT_CAMPUS' then
        GrantGreatPeopleOfCecil(playerId, 'REBECCA_CECIL', 'SCIENTIST', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_GOVERNMENT' then
        GrantGreatPeopleOfCecil(playerId, 'HETTIE_CECIL', 'MERCHANT', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_ENCAMPMENT' then
        GrantGreatPeopleOfCecil(playerId, 'SIR_PHILIP', 'GENERAL', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_HARBOR' then
        GrantGreatPeopleOfCecil(playerId, 'BYRON_KIRK', 'ADMIRAL', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_HOLY_SITE' then
        GrantGreatPeopleOfCecil(playerId, 'LEITE_AVIKEN', 'GENERAL', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_THEATER' then
        GrantGreatPeopleOfCecil(playerId, 'FELM', 'WRITER', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_COMMERCIAL_HUB' then
        GrantGreatPeopleOfCecil(playerId, 'PITMAN_LAUREN', 'MERCHANT', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_INDUSTRIAL_ZONE' then
        GrantGreatPeopleOfCecil(playerId, 'NICHOLAS_EGG', 'ENGINEER', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_PRESERVE' then
        GrantGreatPeopleOfCecil(playerId, 'NORRIS', 'SCIENTIST', 'ERA_ANCIENT')
    elseif sDistrict == 'DISTRICT_ENTERTAINMENT_COMPLEX' or sDistrict == 'DISTRICT_WATER_ENTERTAINMENT_COMPLEX' then
        GrantGreatPeopleOfCecil(playerId, 'SELENA_GELFIN', 'SCIENTIST', 'ERA_MEDIEVAL')
    end
end

function OnCampusBuildingFirstConstructedGrantGreatPerson(iPlayer, _, buildingID, _, _)
    if CecilPlayersMap == nil then
        return
    end

    local pPlayer = CecilPlayersMap[iPlayer]
    if not pPlayer then
        return
    end

    local sBuilding = GameInfo.Buildings[buildingID].BuildingType
    if sBuilding == 'BUILDING_LIBRARY' then
        GrantGreatPeopleOfCecil(iPlayer, 'JENNIE_PERRO', 'SCIENTIST', 'ERA_CLASSICAL')
    elseif sBuilding == 'BUILDING_UNIVERSITY' then
        GrantGreatPeopleOfCecil(iPlayer, 'SANTIS_SAIDE', 'SCIENTIST', 'ERA_MEDIEVAL')
    elseif sBuilding == 'BUILDING_RESEARCH_LAB' then
        GrantGreatPeopleOfCecil(iPlayer, 'KAMEL_SLAYEN', 'SCIENTIST', 'ERA_MODERN')
    end
end

function GrantGreatPersonPointTurns(pPlayer, iTurns)
    local pPoints = pPlayer:GetGreatPeoplePoints()
    for _, classSuffix in ipairs(AllClasses) do
        local classId = GameInfo.GreatPersonClasses['GREAT_PERSON_CLASS_' .. classSuffix].Index
        local points = pPoints:CalculatePointsPerTurn(classId) * iTurns
        if points > 0 then
            pPoints:ChangePointsTotal(classId, points)
        end
    end
end

function OnGreatPersonActivated(playerId, _, _, greatPersonIndividualId)
    if CecilPlayersMap == nil then
        return
    end

    local pPlayer = CecilPlayersMap[playerId]
    if not pPlayer then
        return
    end

    local sIndividual = GameInfo.GreatPersonIndividuals[greatPersonIndividualId].GreatPersonIndividualType
    if sIndividual == GreatPeopleTypePrefix .. 'REBECCA_CECIL' then
        local playerTech = pPlayer:GetTechs()
        local currentTechId = playerTech:GetResearchingTech()
        playerTech:SetResearchProgress(currentTechId, playerTech:GetResearchCost(currentTechId))
    elseif sIndividual == GreatPeopleTypePrefix .. 'KAMEL_SLAYEN' then
        local culturaHerritageCivicId = GameInfo.Civics['CIVIC_CULTURAL_HERITAGE'].Index
        pPlayer:GetCulture():TriggerBoost(culturaHerritageCivicId)
    elseif sIndividual == GreatPeopleTypePrefix .. 'HETTIE_CECIL' then
        pPlayer:SetProperty(IsHettiCecilActivated, true)
    elseif sIndividual == GreatPeopleTypePrefix .. 'SELENA_GELFIN' then
        GrantGreatPersonPointTurns(pPlayer, SelenaPointTurns)
    end
end

function OnUnitGreatPersonCreated(playerId, _, classId, _)
    if CecilPlayersMap == nil then
        return
    end

    local classType = GameInfo.GreatPersonClasses[classId].GreatPersonClassType
    local pPlayer = CecilPlayersMap[playerId]
    if not pPlayer then
        if startsWith(classType, GreatPeopleClassPrefix) then
            print('Warning: player ' .. playerId .. ' received a Cecil great person of ' .. classType)
        end
        return
    end

    local tGreatPeopleActivatedList = pPlayer:GetProperty(GawainGreatPeopleActivated)
    if not tGreatPeopleActivatedList then
        print('Error: Great person activated list was not intialized properly')
        return
    end

    -- Hettie (Great Governor of Cecil) has always counted as a merchant.
    if classType == GreatPeopleClassPrefix .. 'GOVERNOR' then
        classType = GreatPeopleClassPrefix .. 'MERCHANT'
    end
    for _, suffix in ipairs(AllClasses) do
        if (endsWith(classType, suffix)) then
            tGreatPeopleActivatedList[suffix] = tGreatPeopleActivatedList[suffix] + 1
            pPlayer:SetProperty(GawainGreatPeopleActivated, tGreatPeopleActivatedList)
            print('Set activation count for GREAT_PERSON_CLASS_' .. suffix .. ': ' .. tGreatPeopleActivatedList[suffix])
            return
        end
    end
end

function OnTurnBegin()
    if CecilPlayersMap == nil then
        return
    end

    for iPlayer, pPlayer in pairs(CecilPlayersMap) do
        -- Wonders revealed by borders, trade routes or other units are recorded
        -- silently so that Amber is only rewarded for her own discoveries.
        SyncRevealedNaturalWonders(iPlayer)

        RetireAiAmber(iPlayer)

        local tGreatPeopleActivatedList = pPlayer:GetProperty(GawainGreatPeopleActivated)
        if not tGreatPeopleActivatedList then
            print('Error: Great person activated list was not intialized properly')
            return
        end

        -- Calculate total Great People recruited
        local activatedCountTotal = 0
        for _, count in pairs(tGreatPeopleActivatedList) do
            activatedCountTotal = activatedCountTotal + (count or 0)
        end
        local multiplierByTotal = math.min(0.05 * activatedCountTotal, 1)

        -- Calculate and grant bonus points based on recruited Great People
        for _, classSuffix in ipairs(AllClasses) do
            local classType = 'GREAT_PERSON_CLASS_' .. classSuffix
            local classId = GameInfo.GreatPersonClasses[classType].Index
            local points = pPlayer:GetGreatPeoplePoints():CalculatePointsPerTurn(classId)
            local bonusPoint = 0

            -- Grant bonus on same great person type
            local activatedCountByType = tGreatPeopleActivatedList[classSuffix]
            if (activatedCountByType and activatedCountByType > 0) then
                local multiplierByType = math.min(0.2 + 0.1 * (activatedCountByType - 1), 1)
                local bonusPointsByType = math.ceil(points * multiplierByType)
                bonusPoint = bonusPoint + bonusPointsByType
                if (bonusPointsByType > 0) then
                    print(string.format('Granting %d points for %d activated GREAT_%s people', bonusPointsByType,
                        activatedCountByType, classSuffix))
                end
            end

            -- Grant bonus on all recruited great person individuals
            if multiplierByTotal > 0 then
                local bonusPointsByTotal = math.ceil(points * multiplierByTotal)
                bonusPoint = bonusPoint + bonusPointsByTotal
                if (bonusPointsByTotal > 0) then
                    print(string.format('Granting %d bonus GREAT_%s points for %d total activated great people',
                        bonusPointsByTotal, classSuffix,
                        activatedCountTotal))
                end
            end

            -- Apply the total bonus points
            if bonusPoint > 0 then
                pPlayer:GetGreatPeoplePoints():ChangePointsTotal(classId, bonusPoint)
            end
        end
    end
end

function OnMilitaryEngineerBuildRailroad(playerId, unitId, operationId)
    if CecilPlayersMap == nil then
        return
    end

    local pPlayer = CecilPlayersMap[playerId]
    if not pPlayer or pPlayer:GetProperty(IsHettiCecilActivated) ~= true then
        return
    end

    local pUnit = pPlayer:GetUnits():FindID(unitId)
    if (not pUnit) then
        return
    end

    local unitType = GameInfo.Units[pUnit:GetType()].UnitType
    if (unitType ~= 'UNIT_MILITARY_ENGINEER') then
        return
    end

    if operationId == UnitOperationTypes.BUILD_ROUTE then
        local coal = GameInfo.Resources['RESOURCE_COAL'].Index
        pPlayer:GetResources():ChangeResourceAmount(coal, 1)
    end
end

function OnUnitMoveCompleteRevealNaturalWonder(playerId, unitId, _, _)
    if CecilPlayersMap == nil then
        return
    end

    local pPlayer = CecilPlayersMap[playerId]
    if not pPlayer then
        return
    end

    -- Always resync: wonders uncovered by other units must not credit Amber later.
    local tNewlyRevealed = SyncRevealedNaturalWonders(playerId)
    if #tNewlyRevealed < 1 then
        return
    end

    local pUnit = pPlayer:GetUnits():FindID(unitId)
    if (not pUnit) then
        return
    end

    local unitType = GameInfo.Units[pUnit:GetType()].UnitType
    if (unitType ~= 'UNIT_TSOD_SCOUT_AMBER') then
        return
    end

    local expReward = AmberNaturalWonderExpReward * #tNewlyRevealed
    pUnit:GetExperience():ChangeExperience(expReward)
    print('Grant ' .. expReward .. ' experience to Amber for revealing ' .. #tNewlyRevealed .. ' natural wonder(s)')
end

function OnGoodyHutRewardByAmber(playerId, unitId, _, _)
    if CecilPlayersMap == nil then
        return
    end

    local pPlayer = CecilPlayersMap[playerId]
    if not pPlayer then
        return
    end

    local pUnit = pPlayer:GetUnits():FindID(unitId)
    if (not pUnit) then
        return
    end

    local unitType = GameInfo.Units[pUnit:GetType()].UnitType
    if (unitType ~= 'UNIT_TSOD_SCOUT_AMBER') then
        return
    end

    pUnit:GetExperience():ChangeExperience(AmberGoodyHutExpReward)
    print('Grant ' .. AmberGoodyHutExpReward .. ' experience to Amber on goody hut reward')
end

local function PlayerHasDiplomaticQuarter(pPlayer)
    local row = GameInfo.Districts[DiplomaticQuarterType]
    if not row then
        return false
    end
    for _, pDistrict in pPlayer:GetDistricts():Members() do
        if pDistrict:GetType() == row.Index and pDistrict:IsComplete() then
            return true
        end
    end
    return false
end

-- The bonuses are permanent player modifiers, so they outlast Amber herself.
function RetireAmber(playerId, unitId)
    local pPlayer = CecilPlayersMap and CecilPlayersMap[playerId]
    if not pPlayer or pPlayer:GetProperty(AmberRetiredProperty) == true or not PlayerHasDiplomaticQuarter(pPlayer) then
        return false
    end
    local pUnit = pPlayer:GetUnits():FindID(unitId)
    if not pUnit or GameInfo.Units[pUnit:GetType()].UnitType ~= AmberUnitType then
        return false
    end

    pPlayer:AttachModifierByID(AmberBureauModifier)
    local promotion = GameInfo.UnitPromotions[ShadowAuthorityPromotion]
    if promotion and pUnit:GetExperience():HasPromotion(promotion.Index) then
        pPlayer:AttachModifierByID(AmberShadowAuthorityModifier)
    end
    pPlayer:SetProperty(AmberRetiredProperty, true)
    UnitManager.Kill(pUnit)
    print('Amber retired for player ' .. playerId)
    return true
end

-- Sent from the unit panel button (UI.RequestPlayerOperation, EXECUTE_SCRIPT).
function OnAmberRetireRequest(playerId, params)
    if params and params.UnitID then
        RetireAmber(playerId, params.UnitID)
    end
end

-- AI players never press the button: retire as soon as the Diplomatic Quarter stands.
RetireAiAmber = function(playerId)
    local pPlayer = CecilPlayersMap and CecilPlayersMap[playerId]
    if not pPlayer or pPlayer:IsHuman() or pPlayer:GetProperty(AmberRetiredProperty) == true then
        return
    end
    for _, pUnit in pPlayer:GetUnits():Members() do
        if GameInfo.Units[pUnit:GetType()].UnitType == AmberUnitType then
            RetireAmber(playerId, pUnit:GetID())
            return
        end
    end
end

function OnDiplomaticQuarterConstructed(playerId, districtTypeId, _, _)
    if CecilPlayersMap == nil or not CecilPlayersMap[playerId] then
        return
    end

    local row = GameInfo.Districts[districtTypeId]
    if row and row.DistrictType == DiplomaticQuarterType then
        RetireAiAmber(playerId)
    end
end

-- One obelisk per city: removes sBuilding where the Magic Obelisk stands. Returns true if it removed one.
local function RemoveBesideMagicObelisk(pCity, sBuilding)
    local tOther = GameInfo.Buildings[sBuilding]
    local pBuildings = pCity:GetBuildings()
    if tOther and pBuildings:HasBuilding(GameInfo.Buildings['BUILDING_TSOD_MANA_OBELISK'].Index)
        and pBuildings:HasBuilding(tOther.Index) then
        pBuildings:RemoveBuilding(tOther.Index)
        print('Removed ' .. sBuilding .. ' beside the Magic Obelisk in city ' .. pCity:GetID())
        return true
    end
    return false
end

-- Secret Societies: a project cannot create the Magic Obelisk for a Voidsinger (the engine hands over an Old God
-- Obelisk instead), a script can. Both conversion projects have no CreateBuilding in this mode.
local function OnObeliskProjectCompleted(playerId, cityId, projectId, _, _, _, isCancelled)
    local tProject = GameInfo.Projects[projectId]
    if not GameInfo.Buildings['BUILDING_OLD_GOD_OBELISK'] or isCancelled or not tProject then
        return
    end
    local sProject = tProject.ProjectType
    if sProject ~= 'PROJECT_TSOD_CE_CONVERT_OBELISK' and sProject ~= 'PROJECT_TSOD_CE_CONVERT_MONUMENT' then
        return
    end
    local pCity = CityManager.GetCity(playerId, cityId)
    if not pCity then
        return
    end
    local iNew = GameInfo.Buildings['BUILDING_TSOD_MANA_OBELISK'].Index
    if not pCity:GetBuildings():HasBuilding(iNew) then
        pCity:GetBuildQueue():CreateBuilding(iNew)
        print('Magic Obelisk rebuilt in city ' .. pCity:GetID() .. ' by ' .. sProject)
    end
    RemoveBesideMagicObelisk(pCity, 'BUILDING_MONUMENT')
end

-- Floating notice for a withdrawn conversion, or for an Old God Obelisk kept because of its great work.
local function OnObeliskNoSlotRequest(playerId, tParameters)
    local pCity = CityManager.GetCity(playerId, tParameters.CityID)
    if pCity then
        local sText = tParameters.Text == 'LOC_TSOD_CE_OBELISK_WORK_KEPT' and tParameters.Text
            or 'LOC_TSOD_CE_OBELISK_NO_SLOT'
        Game.AddWorldViewText(playerId, Locale.Lookup(sText), pCity:GetX(), pCity:GetY(), 0)
    end
end

local function OnMagicObeliskConstructed(playerId, cityId, buildingId, _, _)
    if not CecilPlayersMap[playerId] or GameInfo.Buildings[buildingId].BuildingType ~= 'BUILDING_TSOD_MANA_OBELISK' then
        return
    end
    local pCity = CityManager.GetCity(playerId, cityId)
    if pCity then
        RemoveBesideMagicObelisk(pCity, 'BUILDING_MONUMENT')
    end
end

-- This turn, by city: an Old God Obelisk removed and not refunded, and a refund waiting for its removal.
local RemovedOldGods, RefundsDue = {}, {}

local RefundYields = {
    YIELD_GOLD = function(pPlayer, amount) pPlayer:GetTreasury():ChangeGoldBalance(amount) end,
    YIELD_FAITH = function(pPlayer, amount) pPlayer:GetReligion():ChangeFaithBalance(amount) end,
}

-- Never removes an Old God Obelisk: it may hold a great work, and only the UI can read that.
local function OnObeliskTurnBegin()
    RemovedOldGods, RefundsDue = {}, {}
    for _, pPlayer in pairs(CecilPlayersMap) do
        for _, pCity in pPlayer:GetCities():Members() do
            RemoveBesideMagicObelisk(pCity, 'BUILDING_MONUMENT')
        end
    end
end

-- From the UI script. Remove=1: it has just read every slot of the Old God Obelisk as empty. Yield and Amount: what
-- a bought one cost. The two may come in separate requests, in either order.
local function OnObeliskBlockedRequest(playerId, tParameters)
    local ownerId = tParameters.OwnerID or playerId
    local pCity = CityManager.GetCity(ownerId, tParameters.CityID)
    if not pCity then
        return
    end
    local key = ownerId .. ':' .. pCity:GetID()
    local removed = tParameters.Remove == 1 and RemoveBesideMagicObelisk(pCity, 'BUILDING_OLD_GOD_OBELISK')
    if removed then
        RemovedOldGods[key] = true
    end
    if RefundYields[tParameters.Yield] and (tonumber(tParameters.Amount) or 0) > 0 then
        RefundsDue[key] = { yield = tParameters.Yield, amount = tonumber(tParameters.Amount) }
    end
    local refund = RefundsDue[key]
    if refund and RemovedOldGods[key] then
        RefundYields[refund.yield](Players[ownerId], refund.amount)
        RemovedOldGods[key], RefundsDue[key] = nil, nil
    end
    if ownerId == playerId and (removed or tParameters.Remove ~= 1) then
        Game.AddWorldViewText(playerId, Locale.Lookup('LOC_TSOD_CE_OBELISK_BLOCKED'), pCity:GetX(), pCity:GetY(), 0)
    end
end

function InitTsoDCecilEmpireTraits()
    print('Initializing TSOD Cecil Empire civilization traits...')
    local tGreatPeopleAvailability = {}

    CecilPlayersMap, CecilPlayersNum = GetPlayersWithTrait(TraitCecilEmpire)
    if (CecilPlayersNum < 1) then
        return
    end

    -- Rebuilt on every load, so the snapshot always matches the current save.
    NaturalWonderPlots = CollectNaturalWonderPlots()
    RevealedNaturalWonders = {}
    for iPlayer in pairs(CecilPlayersMap) do
        SyncRevealedNaturalWonders(iPlayer)
    end

    for _, pPlayer in pairs(CecilPlayersMap) do
        local tAvailability = pPlayer:GetProperty(GreatPeopleOfCecilAvailability)
        if (not tAvailability) or (#tAvailability < 1) then
            print('Cecil player availability list is undefined, initializing...')
            for tRow in GameInfo.GreatPersonIndividuals() do
                if startsWith(tRow.GreatPersonIndividualType, GreatPeopleTypePrefix) then
                    tGreatPeopleAvailability[tRow.GreatPersonIndividualType] = true
                    table.insert(tGreatPeopleAvailability, tRow.GreatPersonIndividualType)
                end
            end

            pPlayer:SetProperty(GreatPeopleOfCecilAvailability, tGreatPeopleAvailability)
            pPlayer:SetProperty(IsHettiCecilActivated, false)
            print('Initialized Cecil player availability list.')
        end

        local tGreatPeopleActivatedList = pPlayer:GetProperty(GawainGreatPeopleActivated)
        if (not tGreatPeopleActivatedList) or next(tGreatPeopleActivatedList) == nil then
            print('Cecil player great people activated list is undefined, initializing...')
            tGreatPeopleActivatedList = {}
            for _, classSuffix in ipairs(AllClasses) do
                tGreatPeopleActivatedList[classSuffix] = 0
            end

            pPlayer:SetProperty(GawainGreatPeopleActivated, tGreatPeopleActivatedList)
            print('Initialized Cecil player great people activated list.')
        end
    end

    GameEvents.OnDistrictConstructed.Add(OnDistrictFirstConstructedGrantGreatPerson)
    GameEvents.BuildingConstructed.Add(OnCampusBuildingFirstConstructedGrantGreatPerson)
    GameEvents.OnDistrictConstructed.Add(OnDiplomaticQuarterConstructed)
    GameEvents.TsoDCE_AmberRetire.Add(OnAmberRetireRequest)
    Events.UnitGreatPersonActivated.Add(OnGreatPersonActivated)
    Events.UnitOperationStarted.Add(OnMilitaryEngineerBuildRailroad)
    Events.UnitGreatPersonCreated.Add(OnUnitGreatPersonCreated)
    Events.GoodyHutReward.Add(OnGoodyHutRewardByAmber)
    Events.UnitMoveComplete.Add(OnUnitMoveCompleteRevealNaturalWonder)
    Events.TurnBegin.Add(OnTurnBegin)
    Events.CityProjectCompleted.Add(OnObeliskProjectCompleted)
    GameEvents.TsoDCE_ObeliskNoSlot.Add(OnObeliskNoSlotRequest)
    GameEvents.BuildingConstructed.Add(OnMagicObeliskConstructed)
    Events.TurnBegin.Add(OnObeliskTurnBegin)
    GameEvents.TsoDCE_ObeliskBlocked.Add(OnObeliskBlockedRequest)
    print('Successfully initialized TSOD Cecil Empire civilization traits')
end

InitTsoDCecilEmpireTraits()
