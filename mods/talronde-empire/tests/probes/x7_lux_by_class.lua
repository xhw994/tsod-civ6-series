-- X7 extra: which granted resource feeds the capital's amenities from luxuries. Removes the 2 granted units of each harness resource (and WINE) one at a time and
-- prints GetAmenitiesFromLuxuries after each. State: GameCore_Tuner. Precondition: x7_grant.lua ran. Destructive for the stock (run after x7_deal_items.lua).
-- Run: tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x7_lux_by_class.lua --timeout 30
-- Judge: the drop of fromLux at each removal names the resources that lift amenities (Happiness > 0 classes: luxury, artifact, bonus copies).
-- Output: TSODTL_PROBE x7b part=all|removed res=.. amt=.. fromLux=..
local pid = Game.GetLocalPlayer()
local p = Players[pid]
local cap = p:GetCities():GetCapitalCity()
local function rd() return cap:GetGrowth():GetAmenitiesFromLuxuries() end
print("TSODTL_PROBE x7b part=all fromLux=" .. rd())
local names = { "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_SHARE", "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_LUX",
 "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_ART", "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_BONUS",
 "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_STRAT", "RESOURCE_WINE" }
for _, n in ipairs(names) do
  local idx = GameInfo.Resources[n].Index
  p:GetResources():ChangeResourceAmount(idx, -2)
  print("TSODTL_PROBE x7b part=removed res=" .. n .. " amt=" .. p:GetResources():GetResourceAmount(idx) .. " fromLux=" .. rd())
end
