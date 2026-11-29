-- WP2 starting heritage (Gameplay): each Silver player draws one whole knowledge package once, saves it, and receives it item by item.
-- Package = 2 Ancient techs + 1 Classical tech (base cost sum 220-300) and Code of Laws + 1 Ancient civic + 1 Classical civic (sum 180-250, no Political Philosophy). Prerequisites are not filled in.

local TRAIT_CIV = 'TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE'
local CIVIC_FIXED = 'CIVIC_CODE_OF_LAWS'
local CIVIC_EXCLUDED = 'CIVIC_POLITICAL_PHILOSOPHY'
local TECH_BAND = { 220, 300 }
local CIVIC_BAND = { 180, 250 }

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

-- Types of one era, sorted by name so that the combination list is the same on every machine. Types of the other series mods (TSOD_) are not drawn.
local function EraTypes(sTable, sTypeColumn, sEra, sSkip)
    local tList = {}
    for tRow in GameInfo[sTable]() do
        local sType = tRow[sTypeColumn]
        if tRow.EraType == sEra and sType ~= sSkip and not string.find(sType, 'TSOD', 1, true) then
            table.insert(tList, { type = sType, cost = tRow.Cost, index = tRow.Index })
        end
    end
    table.sort(tList, function(a, b) return a.type < b.type end)
    return tList
end

-- Every valid package: { techs = {a, b, c}, civics = {fixed, d, e}, tech cost, civic cost } built from the live tables.
local function BuildTechCombos()
    local tAncient = EraTypes('Technologies', 'TechnologyType', 'ERA_ANCIENT')
    local tClassical = EraTypes('Technologies', 'TechnologyType', 'ERA_CLASSICAL')
    local tCombos = {}
    for i = 1, #tAncient do
        for j = i + 1, #tAncient do
            for _, tC in ipairs(tClassical) do
                local iCost = tAncient[i].cost + tAncient[j].cost + tC.cost
                if iCost >= TECH_BAND[1] and iCost <= TECH_BAND[2] then
                    table.insert(tCombos, { tAncient[i], tAncient[j], tC })
                end
            end
        end
    end
    return tCombos
end

local function BuildCivicCombos()
    local tFixed = GameInfo.Civics[CIVIC_FIXED]
    if tFixed == nil then
        return {}
    end
    local tAncient = EraTypes('Civics', 'CivicType', 'ERA_ANCIENT', CIVIC_FIXED)
    local tClassical = EraTypes('Civics', 'CivicType', 'ERA_CLASSICAL', CIVIC_EXCLUDED)
    local tFixedEntry = { type = CIVIC_FIXED, cost = tFixed.Cost, index = tFixed.Index }
    local tCombos = {}
    for _, tA in ipairs(tAncient) do
        for _, tC in ipairs(tClassical) do
            local iCost = tFixedEntry.cost + tA.cost + tC.cost
            if iCost >= CIVIC_BAND[1] and iCost <= CIVIC_BAND[2] then
                table.insert(tCombos, { tFixedEntry, tA, tC })
            end
        end
    end
    return tCombos
end

-- Synced random draw; the whole package is saved before anything is granted.
local function DrawPackage(pPlayer)
    local tTechCombos = BuildTechCombos()
    local tCivicCombos = BuildCivicCombos()
    if #tTechCombos == 0 or #tCivicCombos == 0 then
        Log('no valid package (' .. #tTechCombos .. ' tech, ' .. #tCivicCombos .. ' civic combinations)')
        return false
    end
    local tTech = tTechCombos[Game.GetRandNum(#tTechCombos, 'TSOD_SILVER heritage techs') + 1]
    local tCivic = tCivicCombos[Game.GetRandNum(#tCivicCombos, 'TSOD_SILVER heritage civics') + 1]
    for i = 1, 3 do
        pPlayer:SetProperty(KEY_TECH .. i, tTech[i].index + 1)
        pPlayer:SetProperty(KEY_CIVIC .. i, tCivic[i].index + 1)
    end
    pPlayer:SetProperty(KEY_GRANTED, 0)
    pPlayer:SetProperty(KEY_PACKAGE, 1)
    Log('player ' .. pPlayer:GetID() .. ' drew from ' .. #tTechCombos .. ' tech and ' .. #tCivicCombos .. ' civic combinations: '
        .. tTech[1].type .. ', ' .. tTech[2].type .. ', ' .. tTech[3].type .. ' / ' .. tCivic[1].type .. ', ' .. tCivic[2].type .. ', ' .. tCivic[3].type)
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
    if iSaved == nil or iSaved < 1 then
        return false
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

-- The cheapest civic still missing whose prerequisites are all owned.
local function NextOpenCivic(pCulture)
    local tBlocked = {}
    for tRow in GameInfo.CivicPrereqs() do
        local tPrereq = GameInfo.Civics[tRow.PrereqCivic]
        local tCivic = GameInfo.Civics[tRow.Civic]
        if tCivic ~= nil and tPrereq ~= nil and not pCulture:HasCivic(tPrereq.Index) then
            tBlocked[tCivic.Index] = true
        end
    end
    local tBest = nil
    for tRow in GameInfo.Civics() do
        if not tBlocked[tRow.Index] and not pCulture:HasCivic(tRow.Index) and (tBest == nil or tRow.Cost < tBest.Cost) then
            tBest = tRow
        end
    end
    return tBest
end

-- The game starts on Code of Laws, which the package grants. The engine never leaves an owned civic by itself: an AI then completes no civic at all,
-- so move the choice to an open one (a human can change it as usual).
local function LeaveOwnedCivic(pPlayer)
    local pCulture = pPlayer:GetCulture()
    local iNow = pCulture:GetProgressingCivic()
    if iNow == nil or iNow < 0 or not pCulture:HasCivic(iNow) then
        return
    end
    local tNext = NextOpenCivic(pCulture)
    if tNext ~= nil then
        pCulture:SetProgressingCivic(tNext.Index)
        Log('player ' .. pPlayer:GetID() .. ' moved from an owned civic to ' .. tNext.CivicType)
    end
end

function Heritage.Process(iPlayer)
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
    LeaveOwnedCivic(pPlayer)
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
    Log('module initialized')
end

Initialize()
