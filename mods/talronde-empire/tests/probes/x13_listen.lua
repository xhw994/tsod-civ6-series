-- X13 event check (#78, impl-plan 4.3 WP8, 4.4 X13): which of the events Scripts/TsoDTL_Belief.lua listens to fire in the Gameplay state. State: GameCore_Tuner.
-- Status: run in game, readings in docs/test-log.md.
-- Precondition: a running game with the main mod. Run it once, before x13_setup.lua, in the same game: it adds listeners that print on every event.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x13_listen.lua --timeout 30
-- Judge: after x13_setup found / convert and a finished festival (x14_pulse.lua), Lua.log should hold a line for BeliefAdded or ReligionFounded, CityReligionChanged
--   or CityReligionFollowersChanged, OnDistrictConstructed (a district the city finishes in production; a = player, b = district, c = x) and CityProjectCompleted.
--   A name with no line never fired in Gameplay; the script then relies on the turn start (GameEvents.PlayerTurnStarted), which resyncs every city.
-- Output: TSODTL_PROBE x13ev part=bind event=.. ok=..  |  part=fired event=.. a=.. b=.. c=..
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
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local BELIEF = "BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL"
local PROBE_BELIEF = "BELIEF_TSOD_TALRONDE_BELIEF_PROBE"

if TSODTL_X13_LISTENING then
    emit("x13ev", "part", "bind", "event", "already", "ok", true)
    return
end
TSODTL_X13_LISTENING = true
local EVENTS = {
    { "Events", "BeliefAdded" }, { "Events", "ReligionFounded" }, { "Events", "CityReligionChanged" }, { "Events", "CityReligionFollowersChanged" },
    { "Events", "CityTransfered" }, { "Events", "CityProjectCompleted" }, { "GameEvents", "OnDistrictConstructed" }, { "GameEvents", "CityBuilt" },
    { "GameEvents", "CityConquered" },
}
for _, entry in ipairs(EVENTS) do
    local owner, name = entry[1], entry[2]
    local ok = pcall(function()
        local bus = owner == "Events" and Events or GameEvents
        bus[name].Add(function(a, b, c) emit("x13ev", "part", "fired", "event", name, "a", a, "b", b, "c", c) end)
    end)
    emit("x13ev", "part", "bind", "event", name, "ok", ok)
end
