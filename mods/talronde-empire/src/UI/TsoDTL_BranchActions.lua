-- Talronde Branch actions (UI): the Open Mithril Vault Branch button in the Unit Panel's action row.
-- Display and requests only: the whitelist, the checks and the result are in Scripts/TsoDTL_Mithril.lua, reached by the EXECUTE_SCRIPT unit command.
include('TsoDTL_UI')

local T, U, GetNum = TsoDTL, TsoDTL.UI, TsoDTL.GetNum
local KEY_SHARES, KEY_BRANCH_COST = 'TSOD_TALRONDE_BRANCH_SHARES', 'TSOD_TALRONDE_BRANCH_COST'

-- Same order as Mithril.OpenBranch.
local function Refusal(player, unit)
    local plot = Map.GetPlot(unit:GetX(), unit:GetY())
    local city = T.Try(nil, function() return Cities.GetPlotPurchaseCity(plot:GetIndex()) end)
    local ownerID = city ~= nil and city:GetOwner() or -1
    local owner = ownerID >= 0 and Players[ownerID] or nil
    if owner == nil or ownerID == player:GetID() or plot:GetOwner() ~= ownerID or owner:IsBarbarian() or T.IsTalrondeCiv(ownerID) then
        return 'LOC_TSOD_TALRONDE_BRANCH_FAIL_NOT_FOREIGN'
    end
    if player:GetDiplomacy():IsAtWarWith(ownerID) then return 'LOC_TSOD_TALRONDE_BRANCH_FAIL_AT_WAR' end
    if city:GetProperty('TSOD_TALRONDE_BRANCH') ~= nil then return 'LOC_TSOD_TALRONDE_BRANCH_FAIL_HAS_BRANCH' end
    if GetNum(player, KEY_SHARES) < 1 then return 'LOC_TSOD_TALRONDE_BRANCH_FAIL_NO_SHARE' end
    if U.Gold(player) < GetNum(player, KEY_BRANCH_COST) then return 'LOC_TSOD_TALRONDE_BRANCH_FAIL_NO_GOLD' end
end

U.ActionRow({
    name = 'BranchActions',
    panel = U.UNIT_PANEL,
    -- The unit types on the list the Gameplay script publishes.
    Accepts = function(player, unit)
        local list, typeName = player:GetProperty('TSOD_TALRONDE_BRANCH_UNITS') or '', T.UnitTypeName(unit)
        return typeName ~= nil and list:find(';' .. typeName .. ';', 1, true) ~= nil
    end,
    Watch = function(player) return math.floor(U.Gold(player)), GetNum(player, KEY_SHARES), GetNum(player, KEY_BRANCH_COST) end,
    buttons = { {
        id = 'OpenBranch',
        icons = { 'ICON_TSOD_TALRONDE_BRANCH_OPEN', 'ICON_UNITOPERATION_MERCHANT_ACTION', 'ICON_UNITOPERATION_MAKE_TRADE_ROUTE' },
        Refusal = Refusal,
        Tip = function(player)
            return U.Paragraphs(Locale.Lookup('LOC_TSOD_TALRONDE_BRANCH_OPEN_NAME'),
                Locale.Lookup('LOC_TSOD_TALRONDE_BRANCH_OPEN_DESCRIPTION', GetNum(player, KEY_BRANCH_COST)),
                Locale.Lookup('LOC_TSOD_TALRONDE_BRANCH_SHARES', GetNum(player, KEY_SHARES)))
        end,
        Send = function(_, unit) U.RequestUnit(unit, 'TSOD_TALRONDE_OPEN_BRANCH') end,
    } },
})
