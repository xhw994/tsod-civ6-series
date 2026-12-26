-- Retest popup scan. State: InGame. Prints which popup, talk or menu contexts are visible: they hold the event queue (turns and saves stall).
-- Output: TSODTL_PROBE rtpop visible=<name,name,...|none>
local names = { "NaturalWonderPopup", "NaturalDisasterPopup", "WonderBuiltPopup", "BoostUnlockedPopup", "TechCivicCompletedPopup", "HistoricMoments", "EventPopup",
    "HistoricMomentsPopup", "EraCompletePopup", "NaturalWonderMoment", "ProjectBuiltPopup", "GreatWorkShowcase", "AdvisorPopup", "InGamePopup",
    "ScreenshotPopup", "TopOptionsMenu", "DiplomacyActionView", "DiplomacyDealView" }
local out = {}
for _, n in ipairs(names) do
    local c = ContextPtr:LookUpControl("/InGame/" .. n) or ContextPtr:LookUpControl("/InGame/AdditionalUserInterfaces/" .. n)
    if c ~= nil and not c:IsHidden() then out[#out + 1] = n end
end
print("TSODTL_PROBE rtpop visible=" .. (#out > 0 and table.concat(out, ",") or "none"))
