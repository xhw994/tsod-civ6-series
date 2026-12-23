-- X4 artifact stage (best effort): artifacts cannot be created from Gameplay, so the probe places an antiquity site on a land tile owned by the capital and
-- creates an archaeologist next to it; x4_activate.lua then asks the UI for the EXCAVATE operation. State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: x4_setup.lua ran. The site goes through ResourceBuilder.SetResourceType (a map-script API that may be missing in Gameplay: the row says so).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x4_artifact.lua --timeout 30
-- Judge: part=artifact siteOk=true unitOk=true; then x4_activate.lua prints part=excavate; a successful dig fires ui_event UnitArtifactChanged and an artifact
--   in a museum slot shows as artifact+1 in the listener's recount. If any step is missing the artifact category is reported as not stageable here, and
--   only the subscription (ui_listen event=UnitArtifactChanged ok=true) plus the turn-start recount cover it; a real excavation is then a manual test.
-- Output: TSODTL_PROBE x4 part=artifact siteOk=.. unitOk=.. x=.. y=.. err=..
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emitList(id, a, n)
    local parts = {}
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. id .. " " .. table.concat(parts, " "))
end
local function emit(id, ...) emitList(id, { ... }, select("#", ...)) end
local function call(obj, name, ...)
    if obj == nil then return "noobj" end
    local f = obj[name]
    if type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR" end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local player = Players[pid]
local cap = player:GetCities():GetCapitalCity()
local site = GameInfo.Resources["RESOURCE_ANTIQUITY_SITE"]
local archaeologist = GameInfo.Units["UNIT_ARCHAEOLOGIST"]
if cap == nil or site == nil or archaeologist == nil then
    emit("x4", "part", "artifact", "err", "missing", "cap", cap ~= nil, "site", site ~= nil, "unit", archaeologist ~= nil)
else
    local target
    for i = 0, Map.GetPlotCount() - 1 do
        local p = Map.GetPlotByIndex(i)
        if p:GetOwner() == pid and not p:IsWater() and p:GetResourceType() == -1 and (p:GetX() ~= cap:GetX() or p:GetY() ~= cap:GetY()) then
            if target == nil or Map.GetPlotDistance(cap:GetX(), cap:GetY(), p:GetX(), p:GetY()) < Map.GetPlotDistance(cap:GetX(), cap:GetY(), target:GetX(), target:GetY()) then
                target = p
            end
        end
    end
    if target == nil then
        emit("x4", "part", "artifact", "err", "no_free_owned_plot")
    else
        local okS, errS = pcall(function() ResourceBuilder.SetResourceType(target, site.Index, 1) end)
        local okU, errU = pcall(function() player:GetUnits():Create(archaeologist.Index, target:GetX(), target:GetY()) end)
        emit("x4", "part", "artifact", "siteOk", okS, "unitOk", okU, "x", target:GetX(), "y", target:GetY(), "resource", target:GetResourceType(),
            "err", (okS and okU) and "none" or tostring(okS and errU or errS):sub(1, 60))
    end
end
