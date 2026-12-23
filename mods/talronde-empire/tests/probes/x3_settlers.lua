-- X3 fallback, step 1 of 2: put settlers on valid sites when cities made by PlayerCities:Create do not take names from the pool. State: GameCore_Tuner.
-- Use only for the local player (the UI founds with UnitManager.RequestOperation). Then run x3_settle.lua (InGame) once per settler, wait
-- a second between the calls, and read the names with x3_found.lua after setting TSODTL_X3_COUNT to 0.
-- Game properties: TSODTL_X3_COUNT (default 24 settlers).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x3_settlers.lua --timeout 120
-- Output: TSODTL_PROBE x3 part=settler n=.. x=.. y=.. unit=..; part=settlers_done made=..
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
local count = prop("TSODTL_X3_COUNT") or 24
local settler = GameInfo.Units["UNIT_SETTLER"].Index
local capital = cities:GetCapitalCity()

local cand = {}
for i = 0, Map.GetPlotCount() - 1 do
    local p = Map.GetPlotByIndex(i)
    local owner = p:GetOwner()
    if not p:IsWater() and (owner == -1 or owner == pid) then
        local d = capital and Map.GetPlotDistance(capital:GetX(), capital:GetY(), p:GetX(), p:GetY()) or 0
        cand[#cand + 1] = { plot = p, d = d }
    end
end
table.sort(cand, function(a, b)
    if a.d ~= b.d then return a.d < b.d end
    return a.plot:GetIndex() < b.plot:GetIndex()
end)

-- chosen sites keep four tiles from each other, because none of the cities exists yet
local chosen, made = {}, 0
for _, e in ipairs(cand) do
    if made >= count then break end
    local p = e.plot
    local owner = p:GetOwner()
    if (owner == -1 or owner == pid) and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then
        local clear = true
        for _, q in ipairs(chosen) do
            if Map.GetPlotDistance(p:GetX(), p:GetY(), q:GetX(), q:GetY()) < 4 then clear = false break end
        end
        if clear then
            local unit = player:GetUnits():Create(settler, p:GetX(), p:GetY())
            if unit ~= nil then
                made = made + 1
                chosen[#chosen + 1] = p
                emit("x3", "part", "settler", "n", made, "x", p:GetX(), "y", p:GetY(), "unit", unit:GetID())
            end
        end
    end
end
emit("x3", "part", "settlers_done", "made", made, "wanted", count)
