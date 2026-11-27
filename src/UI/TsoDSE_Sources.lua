-- WP5 ledger panel (UI): summarizes the Silver totals so that the carrier buildings never show. Display only; every number is read from properties the Gameplay ledger saves.

local PROP = 'TSOD_SILVER_LEDGER_'

local function LocalPlayer()
    local iPlayer = Game.GetLocalPlayer()
    if iPlayer == nil or iPlayer < 0 then
        return nil
    end
    return Players[iPlayer]
end

-- The ledger writes FAVOR_TOTAL on every pass for a Silver player, so its presence marks the player.
local function HasLedger(pPlayer)
    return pPlayer ~= nil and pPlayer:GetProperty(PROP .. 'FAVOR_TOTAL') ~= nil
end

local function Num(pObject, sKey)
    return pObject:GetProperty(PROP .. sKey) or 0
end

local function BuildBody(pPlayer)
    local tLines = {}
    local function Add(sText) table.insert(tLines, sText) end

    Add(Locale.Lookup('LOC_TSOD_SILVER_SOURCES_FAVOR_HEADER', Num(pPlayer, 'FAVOR_TOTAL')))
    Add('   ' .. Locale.Lookup('LOC_TSOD_SILVER_SOURCES_FAVOR_FRIENDS', Num(pPlayer, 'FAVOR_F')))
    Add('   ' .. Locale.Lookup('LOC_TSOD_SILVER_SOURCES_FAVOR_ALLIES', Num(pPlayer, 'FAVOR_A')))
    Add('   ' .. Locale.Lookup('LOC_TSOD_SILVER_SOURCES_FAVOR_TOWERS', Num(pPlayer, 'FAVOR_B')))
    Add('')

    local bConservation = false
    local tCivic = GameInfo.Civics['CIVIC_CONSERVATION']
    if tCivic ~= nil then
        bConservation = pPlayer:GetCulture():HasCivic(tCivic.Index) == true
    end

    Add(Locale.Lookup('LOC_TSOD_SILVER_SOURCES_TOWER_HEADER', Num(pPlayer, 'TOWER_COUNT'), Num(pPlayer, 'TOWER_YIELD')))
    Add('')
    Add(Locale.Lookup('LOC_TSOD_SILVER_SOURCES_GROVE_HEADER', Num(pPlayer, 'GROVE_TOTAL')))
    if not bConservation then
        Add('   ' .. Locale.Lookup('LOC_TSOD_SILVER_SOURCES_LOCKED'))
    else
        for _, pCity in pPlayer:GetCities():Members() do
            local iSum = Num(pCity, 'GROVE')
            if iSum > 0 then
                Add('   ' .. Locale.Lookup('LOC_TSOD_SILVER_SOURCES_GROVE_CITY', Locale.Lookup(pCity:GetName()), iSum, 3 * iSum))
            end
        end
    end
    return table.concat(tLines, '[NEWLINE]')
end

local function Refresh()
    local pPlayer = LocalPlayer()
    local bShow = HasLedger(pPlayer)
    Controls.LedgerButton:SetHide(not bShow)
    if not bShow then
        Controls.LedgerPanel:SetHide(true)
        return
    end
    if not Controls.LedgerPanel:IsHidden() then
        Controls.LedgerBody:SetText(BuildBody(pPlayer))
    end
end

local function OnButton()
    local pPlayer = LocalPlayer()
    if not HasLedger(pPlayer) then
        return
    end
    local bHide = not Controls.LedgerPanel:IsHidden()
    Controls.LedgerPanel:SetHide(bHide)
    if not bHide then
        Controls.LedgerBody:SetText(BuildBody(pPlayer))
    end
end

-- The game hides its HUD for diplomacy, wonder and other full-screen views, but not added contexts: the ledger moves into the HUD so it hides with it.
local function MoveIntoHud()
    local pHud = ContextPtr:LookUpControl('/InGame/HUD')
    if pHud == nil then
        print('[TsoDSE] Sources: HUD container not found, the ledger stays above full-screen views')
        return
    end
    Controls.LedgerButton:ChangeParent(pHud)
    Controls.LedgerPanel:ChangeParent(pHud)
end

local function OnInit()
    -- An added in-game context starts hidden, so its button never shows until the context is shown.
    ContextPtr:SetHide(false)
    MoveIntoHud()
    Controls.LedgerButton:RegisterCallback(Mouse.eLClick, OnButton)
    Events.LocalPlayerTurnBegin.Add(Refresh)
    Events.PlayerTurnActivated.Add(function() Refresh() end)
    Events.LocalPlayerChanged.Add(Refresh)
    Events.CityTransfered.Add(function() Refresh() end)
    Refresh()
    local bOk, sState = pcall(function()
        return 'ledger button shown ' .. tostring(not Controls.LedgerButton:IsHidden())
            .. ', context hidden ' .. tostring(ContextPtr:IsHidden()) .. ', context size ' .. tostring(ContextPtr:GetSizeX()) .. 'x' .. tostring(ContextPtr:GetSizeY())
            .. ', button size ' .. tostring(Controls.LedgerButton:GetSizeX()) .. 'x' .. tostring(Controls.LedgerButton:GetSizeY())
    end)
    print('[TsoDSE] Sources: ready, ' .. (bOk and sState or ('state unreadable: ' .. tostring(sState))))
end

print('[TsoDSE] Sources: script loaded')
Events.LoadGameViewStateDone.Add(OnInit)
