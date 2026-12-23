-- X2 step: one more population (up to 16) on the probe city, then write the ecstatic marker. State: GameCore_Tuner.
-- Precondition: x2_init.lua ran in this game session (the marker writer is a global of this state; it is gone after a reload).
-- Run, then read the UI side one second later (x2_read.lua, InGame); repeat until the population reads 16:
--   python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x2_step.lua --timeout 30
--   python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x2_read.lua --timeout 30
-- Output: TSODTL_PROBE x2 part=step pop=.. ; then the part=mark row of x2_init.lua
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

local MAXPOP = 16
local pid = prop("TSODTL_PLAYER") or Game.GetLocalPlayer()
local city = Players[pid]:GetCities():FindID(prop("TSODTL_CITY_ID") or -1)
if city == nil or type(TSODTL_X2_MARK) ~= "function" then
    emit("x2", "part", "step", "err", "run_x2_init_first")
    return
end
local pop = city:GetPopulation()
if pop < MAXPOP then
    city:ChangePopulation(1)
    pop = city:GetPopulation()
end
setProp("TSODTL_LABEL", "x2:pop" .. pop)
emit("x2", "part", "step", "pop", pop, "turn", Game.GetCurrentGameTurn())
TSODTL_X2_MARK("mark")
