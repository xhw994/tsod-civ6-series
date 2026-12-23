-- X3 fallback, step 2 of 2: found a city with the first settler of the local player. State: InGame.
-- Precondition: x3_settlers.lua ran. One call founds one city; the request is applied a moment later, so wait a second between calls.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x3_settle.lua --timeout 30
-- Output: TSODTL_PROBE x3 part=settle unit=.. x=.. y=.. left=<settlers still waiting>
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
local settlers = {}
for _, u in Players[pid]:GetUnits():Members() do
    local ok, t = pcall(function() return GameInfo.Units[u:GetType()].UnitType end)
    if ok and t == "UNIT_SETTLER" then settlers[#settlers + 1] = u end
end
table.sort(settlers, function(a, b) return a:GetID() < b:GetID() end)
local u = settlers[1]
if u == nil then
    emit("x3", "part", "settle", "err", "no_settler")
    return
end
local ok, err = pcall(function() UnitManager.RequestOperation(u, UnitOperationTypes.FOUND_CITY, {}) end)
emit("x3", "part", "settle", "unit", u:GetID(), "x", u:GetX(), "y", u:GetY(), "ok", ok, "err", ok and "none" or err, "left", #settlers)
