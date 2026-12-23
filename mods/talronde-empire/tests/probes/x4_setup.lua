-- X4 setup: two cities of the local player and one foreign capital that hold the harness slot building (2 relic, 2 artifact, 2 writing, 2 art, 1 music
-- slots), so every later step has places for great works. State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: fresh game with TSODTalrondeMithrilProbe enabled (RUN.txt) and at least one AI major with a capital (start_game.sh founds the capitals).
--   The local player is not a Talronde player in this harness, which is the T7 condition "local player is not Talronde".
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x4_setup.lua --timeout 60
-- Judge: part=setup rows show hasSlots=true for city A, city B and the foreign city; a second own city is founded 4-6 tiles from the capital if missing.
--   The ids go to Game properties TSODTL_X4_A, TSODTL_X4_B (own), TSODTL_X4_FO, TSODTL_X4_FC (foreign owner, city) for the later steps.
-- Output: TSODTL_PROBE x4 part=setup what=own_a|own_b|foreign owner=.. city=.. hasSlots=..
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
local cities = player:GetCities()
local slotInfo = GameInfo.Buildings["BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC"]

local function addSlots(city)
    if slotInfo == nil then return false end
    local b = city:GetBuildings()
    if not b:HasBuilding(slotInfo.Index) then pcall(function() city:GetBuildQueue():CreateBuilding(slotInfo.Index) end) end
    return b:HasBuilding(slotInfo.Index)
end

if slotInfo == nil then
    emit("x4", "part", "setup", "err", "harness_not_loaded")
else
    local own = {}
    for _, c in cities:Members() do own[#own + 1] = c end
    table.sort(own, function(a, b) return a:GetID() < b:GetID() end)
    if #own == 1 then
        local cap = own[1]
        local best
        for i = 0, Map.GetPlotCount() - 1 do
            local p = Map.GetPlotByIndex(i)
            local o = p:GetOwner()
            if not p:IsWater() and (o == -1 or o == pid) then
                local d = Map.GetPlotDistance(cap:GetX(), cap:GetY(), p:GetX(), p:GetY())
                if d >= 4 and d <= 6 and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then
                    if best == nil or d < best.d then best = { plot = p, d = d } end
                end
            end
        end
        local created = best and cities:Create(best.plot:GetX(), best.plot:GetY()) or nil
        if created ~= nil then own[2] = created end
        emit("x4", "part", "setup", "what", "found_b", "ok", created ~= nil, "dist", best and best.d)
    end
    local a, b = own[1], own[2]
    if a ~= nil then
        emit("x4", "part", "setup", "what", "own_a", "owner", pid, "city", a:GetID(), "hasSlots", addSlots(a))
        setProp("TSODTL_X4_A", a:GetID())
    end
    if b ~= nil then
        emit("x4", "part", "setup", "what", "own_b", "owner", pid, "city", b:GetID(), "hasSlots", addSlots(b))
        setProp("TSODTL_X4_B", b:GetID())
    end
    local foreign
    for other = 0, 61 do
        local p = Players[other]
        if other ~= pid and p ~= nil and p:IsAlive() and p:IsMajor() then
            local cap = p:GetCities():GetCapitalCity()
            if cap ~= nil then foreign = { owner = other, city = cap } break end
        end
    end
    if foreign ~= nil then
        emit("x4", "part", "setup", "what", "foreign", "owner", foreign.owner, "city", foreign.city:GetID(), "hasSlots", addSlots(foreign.city))
        setProp("TSODTL_X4_FO", foreign.owner)
        setProp("TSODTL_X4_FC", foreign.city:GetID())
    else
        emit("x4", "part", "setup", "what", "foreign", "err", "no_foreign_capital")
    end
    setProp("TSODTL_X4_RELIC_N", 0)
    setProp("TSODTL_LABEL", "x4:setup")
end
