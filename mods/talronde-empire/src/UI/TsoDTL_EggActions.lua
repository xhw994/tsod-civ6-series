-- Talronde Egg actions (UI): the Claim Dragon Egg button and the automatic assignment switch in the City Panel's action row.
-- Display and requests only: the stock, the rules and the result are in Scripts/TsoDTL_Eggs.lua, reached by PlayerOperations.EXECUTE_SCRIPT.
include('TsoDTL_UI')

local U, GetNum = TsoDTL.UI, TsoDTL.GetNum
local KEY_EGGS, KEY_HATCH, KEY_HATCH_NEED = 'TSOD_TALRONDE_EGGS', 'TSOD_TALRONDE_HATCH', 'TSOD_TALRONDE_HATCH_NEED'
local KEY_AUTO_CLAIM, KEY_RITE_STATE = 'TSOD_TALRONDE_AUTO_CLAIM', 'TSOD_TALRONDE_RITE_STATE'

local function IsAuto(player)
    return GetNum(player, KEY_AUTO_CLAIM) == 1
end

U.ActionRow({
    name = 'EggActions',
    panel = U.CITY_PANEL,
    Watch = function(player)
        return GetNum(player, KEY_EGGS), GetNum(player, KEY_HATCH), GetNum(player, KEY_AUTO_CLAIM), GetNum(player, KEY_RITE_STATE)
    end,
    buttons = { {
        id = 'ClaimEgg',
        icons = { 'ICON_TSOD_TALRONDE_EGG_CLAIM', 'ICON_UNITOPERATION_FOUND_CITY' },
        Refusal = function(player)
            if GetNum(player, KEY_EGGS) < 1 then return 'LOC_TSOD_TALRONDE_EGG_FAIL_EMPTY' end
        end,
        Tip = function(player)
            local tip = U.Paragraphs(Locale.Lookup('LOC_TSOD_TALRONDE_EGG_CLAIM_NAME'), Locale.Lookup('LOC_TSOD_TALRONDE_EGG_CLAIM_DESCRIPTION'),
                Locale.Lookup('LOC_TSOD_TALRONDE_EGG_STOCK', GetNum(player, KEY_EGGS)))
            local need = GetNum(player, KEY_HATCH_NEED)
            if need > 0 then tip = tip .. '[NEWLINE]' .. Locale.Lookup('LOC_TSOD_TALRONDE_EGG_HATCH', GetNum(player, KEY_HATCH), need) end
            if GetNum(player, KEY_RITE_STATE) == 1 then tip = tip .. '[NEWLINE]' .. Locale.Lookup('LOC_TSOD_TALRONDE_EGG_PAUSED') end
            return tip
        end,
        Send = function(_, city) U.RequestPlayer('TSOD_TALRONDE_CLAIM_EGG', { CityID = city:GetID() }) end,
    }, {
        id = 'AutoClaim',
        icons = { 'ICON_TSOD_TALRONDE_EGG_AUTO', 'ICON_UNITCOMMAND_AUTOMATE' },
        Alpha = function(player) return IsAuto(player) and 1 or 0.55 end,
        Tip = function(player)
            return U.Paragraphs(Locale.Lookup('LOC_TSOD_TALRONDE_EGG_AUTO_NAME'),
                Locale.Lookup(IsAuto(player) and 'LOC_TSOD_TALRONDE_EGG_AUTO_ON_DESCRIPTION' or 'LOC_TSOD_TALRONDE_EGG_AUTO_OFF_DESCRIPTION'))
        end,
        Send = function(player) U.RequestPlayer('TSOD_TALRONDE_SET_AUTO_CLAIM', { Value = IsAuto(player) and 0 or 1 }) end,
    } },
})
