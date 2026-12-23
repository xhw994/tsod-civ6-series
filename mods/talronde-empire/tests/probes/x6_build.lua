-- X6 build: puts an arena copy into city A. Game property TSODTL_X6_STAGE: "r0" the control copy with RegionalRange 0, "r6" the test copy with RegionalRange 6
-- (both on the city center, so CreateBuilding works without an Entertainment Complex), "ec" the copy that needs the official placement (an Entertainment Complex
-- district first). State: GameCore_Tuner. Status: probe, not yet run in game. Precondition: x6_setup.lua ran.
-- Run: tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X6_STAGE", "r6")'
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x6_build.lua --timeout 30
-- Judge: part=build has=true. Stage "ec" first tries CreateIncompleteDistrict with the district index and then with its hash (the argument form is not
--   confirmed) on a free tile next to A; district=false means the stage could not be staged, which does not affect the result of "r6".
-- Output: TSODTL_PROBE x6 part=build stage=.. building=.. has=.. district=.. err=..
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
local stage = prop("TSODTL_X6_STAGE") or "r6"
local idA = prop("TSODTL_X6_A")
local a = idA and Players[pid]:GetCities():FindID(idA)
local names = { r0 = "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_R0_CC", r6 = "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_CC",
    ec = "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_EC" }
local info = GameInfo.Buildings[names[stage] or ""]
if a == nil or info == nil then
    emit("x6", "part", "build", "stage", stage, "has", false, "err", a == nil and "run_x6_setup_first" or "harness_or_stage_unknown")
else
    local districtOk = "n/a"
    if stage == "ec" then
        districtOk = false
        local ecd = GameInfo.Districts["DISTRICT_ENTERTAINMENT_COMPLEX"]
        local site
        for i = 0, Map.GetPlotCount() - 1 do
            local p = Map.GetPlotByIndex(i)
            if site == nil and p:GetOwner() == pid and not p:IsWater() and p:GetResourceType() == -1 and Map.GetPlotDistance(a:GetX(), a:GetY(), p:GetX(), p:GetY()) == 1 then site = p end
        end
        if ecd ~= nil and site ~= nil then
            local q = a:GetBuildQueue()
            districtOk = pcall(function() q:CreateIncompleteDistrict(ecd.Index, site:GetIndex(), 100) end)
            if not districtOk then districtOk = pcall(function() q:CreateIncompleteDistrict(ecd.Hash, site:GetIndex(), 100) end) end
        end
    end
    local b = a:GetBuildings()
    local ok, err = pcall(function() a:GetBuildQueue():CreateBuilding(info.Index) end)
    emit("x6", "part", "build", "stage", stage, "building", info.BuildingType, "has", b:HasBuilding(info.Index), "district", districtOk,
        "err", ok and "none" or tostring(err):sub(1, 60), "turn", Game.GetCurrentGameTurn())
end
