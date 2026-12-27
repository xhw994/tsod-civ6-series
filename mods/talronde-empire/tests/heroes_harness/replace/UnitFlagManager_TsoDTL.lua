-- Probe only (#79), Heroes mode: hides the flag of Melita's hero while it rests under her body; ReplaceUIScript on UnitFlagManager above Silver.
-- Includes Silver's wrapper when that mod is on, else Silver's base chain (Better Builder Charges, Barbarian Clans, official).
pcall(function() include("UnitFlagManager_TsoDSE") end)
if Initialize == nil then include("UnitFlagManager_BuilderCharges") end
if Initialize == nil then
    if GameConfiguration.GetValue("GAMEMODE_BARBARIAN_CLANS") then include("UnitFlagManager_BarbarianClansMode") else include("UnitFlagManager") end
end

local KEY_HERO, KEY_BODY = "TSOD_TALRONDE_MELITA_HERO", "TSOD_TALRONDE_MELITA_BODY"   -- Player properties of Compat/TsoDTL_Compat_Heroes.lua

local function IsRestingMelita(pUnit)
    local pPlayer = Players[pUnit:GetOwner()]
    local iHero = pPlayer ~= nil and pPlayer:GetProperty(KEY_HERO) or nil
    return iHero ~= nil and iHero == pUnit:GetID() and pPlayer:GetProperty(KEY_BODY) ~= iHero
end

local BASE_TsoDTL_ShouldHideFlag = ShouldHideFlag
function ShouldHideFlag(pUnit)
    return IsRestingMelita(pUnit) or BASE_TsoDTL_ShouldHideFlag(pUnit)
end

local BASE_TsoDTL_UpdateVisibility = UnitFlag.UpdateVisibility
function UnitFlag.UpdateVisibility(self)
    BASE_TsoDTL_UpdateVisibility(self)
    local pUnit = self:GetUnit()
    if pUnit ~= nil and IsRestingMelita(pUnit) then self.m_Instance.Anchor:SetHide(true) end
end
