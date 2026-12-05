-- Heroes mode only (ReplaceUIScript on UnitFlagManager): the official flag script, or the Barbarian Clans one when that mode is on,
-- plus one rule: the parked Soldrin hero (the record names another unit as its body) shows no flag.
if GameConfiguration.GetValue("GAMEMODE_BARBARIAN_CLANS") then
    include("UnitFlagManager_BarbarianClansMode")
else
    include("UnitFlagManager")
end

local KEY_HERO = "TSOD_SOLDRIN_HERO"     -- Player properties kept by Compat/TsoDSE_Compat_Heroes.lua
local KEY_BODY = "TSOD_SOLDRIN_BODY"

local function IsParkedSoldrin(pUnit)
    local pPlayer = Players[pUnit:GetOwner()]
    if pPlayer == nil then
        return false
    end
    local iHero = pPlayer:GetProperty(KEY_HERO)
    return iHero ~= nil and iHero == pUnit:GetID() and pPlayer:GetProperty(KEY_BODY) ~= iHero
end

local BASE_TsoDSE_ShouldHideFlag = ShouldHideFlag
function ShouldHideFlag(pUnit)
    if IsParkedSoldrin(pUnit) then
        return true
    end
    return BASE_TsoDSE_ShouldHideFlag(pUnit)
end

local BASE_TsoDSE_UpdateVisibility = UnitFlag.UpdateVisibility
function UnitFlag.UpdateVisibility(self)
    BASE_TsoDSE_UpdateVisibility(self)
    local pUnit = self:GetUnit()
    if pUnit ~= nil and IsParkedSoldrin(pUnit) then
        self.m_Instance.Anchor:SetHide(true)
    end
end
