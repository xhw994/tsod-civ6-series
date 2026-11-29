-- WP2 starting heritage (Gameplay): each Silver player draws one whole knowledge package once, saves it, and receives it item by item.
-- Package = 2 technologies and 2 civics of the starting era plus 1 of each from the next era, all random among those not owned. Prerequisites are not filled in.
-- Never the civic or technology being researched: the engine adds no progress to an owned civic, so granting Code of Laws (the target at an ancient start) stalls civics for good.
-- An ancient start also keeps the package value in a cost band; Political Philosophy is never drawn.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local CIVIC_EXCLUDED = 'CIVIC_POLITICAL_PHILOSOPHY'
local CIVIC_PLANTING = 'CIVIC_TSOD_SILVER_TREE_PLANTING'
local TECH_BAND = { 220, 300 }
local CIVIC_BAND = { 200, 290 }

-- Saved state on the player: PACKAGE = 1 once drawn, the six slots hold Index + 1 of the chosen type, GRANTED is a bit mask over the slots (bit 0-2 techs, 3-5 civics).
local KEY_PACKAGE = 'TSOD_SILVER_HERITAGE_PACKAGE'
local KEY_GRANTED = 'TSOD_SILVER_HERITAGE_GRANTED'
local KEY_TECH = 'TSOD_SILVER_HERITAGE_TECH_'
local KEY_CIVIC = 'TSOD_SILVER_HERITAGE_CIVIC_'
local ALL_GRANTED = 63

local Heritage = {}
local tSilverCivs = {}

local function Log(sText)
    print('[TsoDSE] Heritage: ' .. sText)
end

local function CollectSilverCivs()
    for tRow in GameInfo.CivilizationTraits() do
        if tRow.TraitType == TRAIT_CIV then
            tSilverCivs[tRow.CivilizationType] = true
        end
    end
end

local function IsSilverPlayer(iPlayer)
    local pPlayer = Players[iPlayer]
    local pConfig = PlayerConfigurations[iPlayer]
    return pPlayer ~= nil and pConfig ~= nil and pPlayer:IsMajor() and tSilverCivs[pConfig:GetCivilizationTypeName()] == true
end

-- Missing types of one era, sorted by name so that the combination list is the same on every machine. Types of the other series mods (TSOD_) are not drawn.
local function EraTypes(sTable, sTypeColumn, sEra, fnTaken)
    local tList = {}
    for tRow in GameInfo[sTable]() do
        local sType = tRow[sTypeColumn]
        if tRow.EraType == sEra and sType ~= CIVIC_EXCLUDED and not string.find(sType, 'TSOD', 1, true) and not fnTaken(tRow.Index) then
            table.insert(tList, { type = sType, cost = tRow.Cost, index = tRow.Index })
        end
    end
    table.sort(tList, function(a, b) return a.type < b.type end)
    return tList
end

-- Every choice of two from the starting era (all of it when it holds fewer) with one from the next era. The band applies when something fits it.
local function BuildCombos(tCurrent, tNext, tBand)
    local tPairs = {}
    for i = 1, #tCurrent do
        for j = i + 1, #tCurrent do
            table.insert(tPairs, { tCurrent[i], tCurrent[j] })
        end
    end
    if #tPairs == 0 then
        tPairs = { { tCurrent[1] } }
    end
    local tAll, tInBand = {}, {}
    for _, tPair in ipairs(tPairs) do
        for k = 1, math.max(#tNext, 1) do
            local tCombo = {}
            for _, tEntry in ipairs(tPair) do table.insert(tCombo, tEntry) end
            if tNext[k] ~= nil then table.insert(tCombo, tNext[k]) end
            local iCost = 0
            for _, tEntry in ipairs(tCombo) do iCost = iCost + tEntry.cost end
            if #tCombo > 0 then
                table.insert(tAll, tCombo)
                if tBand ~= nil and iCost >= tBand[1] and iCost <= tBand[2] then
                    table.insert(tInBand, tCombo)
                end
            end
        end
    end
    return #tInBand > 0 and tInBand or tAll
end

local function Draw(tCombos, sReason)
    if #tCombos == 0 then
        return {}
    end
    return tCombos[Game.GetRandNum(#tCombos, sReason) + 1]
end

local function Names(tPicked)
    local tNames = {}
    for _, tEntry in ipairs(tPicked) do table.insert(tNames, tEntry.type) end
    return table.concat(tNames, ', ')
end

-- Synced random draw; the whole package is saved before anything is granted.
local function DrawPackage(pPlayer)
    local pTechs, pCulture = pPlayer:GetTechs(), pPlayer:GetCulture()
    local iEra = Game.GetEras():GetCurrentEra()
    local tEra, tNextEra = GameInfo.Eras[iEra], GameInfo.Eras[iEra + 1]
    local sEra, sNext = tEra and tEra.EraType, tNextEra and tNextEra.EraType
    local bAncient = sEra == 'ERA_ANCIENT'
    local function TechTaken(i) return pTechs:HasTech(i) or pTechs:GetResearchingTech() == i end
    local function CivicTaken(i) return pCulture:HasCivic(i) or pCulture:GetProgressingCivic() == i end
    local tTechCombos = BuildCombos(EraTypes('Technologies', 'TechnologyType', sEra, TechTaken),
        EraTypes('Technologies', 'TechnologyType', sNext, TechTaken), bAncient and TECH_BAND or nil)
    local tCivicCombos = BuildCombos(EraTypes('Civics', 'CivicType', sEra, CivicTaken),
        EraTypes('Civics', 'CivicType', sNext, CivicTaken), bAncient and CIVIC_BAND or nil)
    if #tTechCombos == 0 and #tCivicCombos == 0 then
        Log('nothing to draw in ' .. tostring(sEra))
        return false
    end
    local tTech = Draw(tTechCombos, 'TSOD_SILVER heritage techs')
    local tCivic = Draw(tCivicCombos, 'TSOD_SILVER heritage civics')
    for i = 1, 3 do
        pPlayer:SetProperty(KEY_TECH .. i, tTech[i] and tTech[i].index + 1 or 0)
        pPlayer:SetProperty(KEY_CIVIC .. i, tCivic[i] and tCivic[i].index + 1 or 0)
    end
    pPlayer:SetProperty(KEY_GRANTED, 0)
    pPlayer:SetProperty(KEY_PACKAGE, 1)
    Log('player ' .. pPlayer:GetID() .. ' drew from ' .. #tTechCombos .. ' tech and ' .. #tCivicCombos .. ' civic combinations: '
        .. Names(tTech) .. ' / ' .. Names(tCivic))
    return true
end

-- Governments of a civic are unlocked by hand because the civic is set without being researched.
local function UnlockGovernments(pCulture, sCivicType)
    for tRow in GameInfo.Governments() do
        if tRow.PrereqCivic == sCivicType then
            local bOk, sErr = pcall(function() pCulture:UnlockGovernment(tRow.Index) end)
            Log('government ' .. tRow.GovernmentType .. (bOk and ' unlocked' or (' unlock failed: ' .. tostring(sErr))))
        end
    end
end

local function GrantSlot(pPlayer, bTech, iSlot)
    local iSaved = pPlayer:GetProperty((bTech and KEY_TECH or KEY_CIVIC) .. iSlot)
    if iSaved == nil or iSaved < 0 then
        return false
    end
    if iSaved == 0 then
        return true   -- the eras held fewer items than slots
    end
    local iIndex = iSaved - 1
    if bTech then
        local pTechs = pPlayer:GetTechs()
        if not pTechs:HasTech(iIndex) then
            pTechs:SetTech(iIndex, true)
        end
    else
        local pCulture = pPlayer:GetCulture()
        if not pCulture:HasCivic(iIndex) then
            pCulture:SetCivic(iIndex, true)
            local tRow = GameInfo.Civics[iIndex]
            if tRow ~= nil then
                UnlockGovernments(pCulture, tRow.CivicType)
            end
        end
    end
    return true
end

-- Grants whatever the receipt still lacks. A slot whose type is already owned counts as received, so a crash between the grant and the receipt repairs itself.
local function GrantPending(pPlayer)
    local iGranted = pPlayer:GetProperty(KEY_GRANTED) or 0
    if iGranted >= ALL_GRANTED then
        return
    end
    for iBit = 0, 5 do
        local iMask = 2 ^ iBit
        if math.floor(iGranted / iMask) % 2 == 0 then
            local bTech = iBit < 3
            local bOk, bDone = pcall(GrantSlot, pPlayer, bTech, (iBit % 3) + 1)
            if bOk and bDone then
                iGranted = iGranted + iMask
                pPlayer:SetProperty(KEY_GRANTED, iGranted)
                Log('player ' .. pPlayer:GetID() .. ' received ' .. (bTech and 'tech' or 'civic') .. ' slot ' .. ((iBit % 3) + 1))
            else
                Log('player ' .. pPlayer:GetID() .. ' slot ' .. iBit .. ' failed: ' .. tostring(bDone))
            end
        end
    end
end

-- The civic behind early Woods planting is set for every player so that nobody researches it (see Core/TsoDSE_CivTrait.sql).
local function GrantPlanting(pPlayer)
    local tRow = GameInfo.Civics[CIVIC_PLANTING]
    if tRow == nil or pPlayer == nil then
        return
    end
    local pCulture = pPlayer:GetCulture()
    if not pCulture:HasCivic(tRow.Index) then
        pCulture:SetCivic(tRow.Index, true)
        Log('player ' .. pPlayer:GetID() .. ' received ' .. CIVIC_PLANTING)
    end
end

function Heritage.Process(iPlayer)
    GrantPlanting(Players[iPlayer])
    if not IsSilverPlayer(iPlayer) then
        return
    end
    local pPlayer = Players[iPlayer]
    if pPlayer:GetProperty(KEY_PACKAGE) == nil then
        if not DrawPackage(pPlayer) then
            return
        end
    end
    GrantPending(pPlayer)
end

local function Initialize()
    CollectSilverCivs()
    local bOk, sErr = pcall(function() GameEvents.PlayerTurnStarted.Add(Heritage.Process) end)
    if not bOk then
        Log('PlayerTurnStarted not available: ' .. tostring(sErr))
    end
    -- Second entry point; the receipt makes a repeated call harmless.
    pcall(function() Events.PlayerTurnActivated.Add(Heritage.Process) end)
    ExposedMembers = ExposedMembers or {}
    ExposedMembers.TsoDSE_Heritage = Heritage
    -- Also on script load, before anyone picks a civic and so the first Builder can plant.
    for _, pPlayer in ipairs(PlayerManager.GetAlive()) do
        GrantPlanting(pPlayer)
    end
    Log('module initialized')
end

Initialize()
