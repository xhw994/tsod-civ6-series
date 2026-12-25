-- Generic InGame popup scanner. State: InGame.
local names = {
    "NaturalWonderPopup", "NaturalDisasterPopup", "WonderBuiltPopup", "BoostUnlockedPopup",
    "TechCivicCompletedPopup", "HistoricMoments", "HistoricMomentsPopup", "EraCompletePopup",
    "NaturalWonderMoment", "ProjectBuiltPopup", "GreatWorkShowcase", "AdvisorPopup",
    "InGamePopup", "ScreenshotPopup", "TopOptionsMenu", "DiplomacyActionView", "DiplomacyDealView",
}
local out = {}
for _, n in ipairs(names) do
    local c = ContextPtr:LookUpControl("/InGame/" .. n) or ContextPtr:LookUpControl("/InGame/AdditionalUserInterfaces/" .. n)
    if c ~= nil and not c:IsHidden() then out[#out + 1] = n end
end
print("TSOD_HARNESS part=popups visible=" .. (#out > 0 and table.concat(out, ",") or "none"))
