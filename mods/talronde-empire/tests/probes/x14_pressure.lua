-- X14 read (#78, impl-plan 4.3 WP8, 4.4 X14, T16): the outward pressure of the source city and the religion pressures of every city within 10 plots. State: InGame.
-- Status: run in game, readings in docs/test-log.md.
-- Precondition: a running game with a religion holding the Sacred Festival; Game properties TSODTL_X14_P / TSODTL_X14_CITY name the source city (default: player 0's
--   capital), TSODTL_X14_LABEL tags the reading (set them from GameCore_Tuner, e.g. Game:SetProperty("TSODTL_X14_LABEL","base1")).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x14_pressure.lua --timeout 60
-- Judge (RUN.txt section "X14"):
--   pressure modifier: source outward ("out") before and after the source turns Ecstatic, read after the marker is 1 and one more turn: after about 2 x before
--     (ECSTATIC_PRESSURE_PCT = 100); a neighbour's religion pressure then grows per turn by about F more, F being the source's own contribution before.
--     No change = the modifier does not reach a follower city (report it; b and c of D4 are only measured if this fails).
--   pulse (T16): GetReligionsInCity is cached, so read after one more turn. Over the turn with the festival each city with dist <= 6 gains 200 of the religion
--     on top of its usual gain per turn (measured over the turn before), each city with dist >= 7 only the usual gain.
-- Output: TSODTL_PROBE x14 part=source label=.. player=.. city=.. majority=.. out=..  |  part=target label=.. player=.. city=.. dist=.. r<n>_<key>=..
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

local label = prop("TSODTL_X14_LABEL") or "read"
local pid = prop("TSODTL_X14_P") or 0
local player = Players[pid]
local cid = prop("TSODTL_X14_CITY")
local source = player ~= nil and (cid ~= nil and player:GetCities():FindID(cid) or player:GetCities():GetCapitalCity()) or nil
if source == nil then
    emit("x14", "part", "source", "label", label, "err", "no_city")
    return
end
emit("x14", "part", "source", "label", label, "turn", Game.GetCurrentGameTurn(), "player", pid, "city", source:GetID(),
    "majority", call(source:GetReligion(), "GetMajorityReligion"), "out", call(source:GetReligion(), "GetPressureFromCity"))
for i = 0, 63 do
    local p = Players[i]
    if p ~= nil and p:IsAlive() then
        for _, c in p:GetCities():Members() do
            local dist = Map.GetPlotDistance(source:GetX(), source:GetY(), c:GetX(), c:GetY())
            if dist <= 10 then
                local out = { "part", "target", "label", label, "player", i, "city", c:GetID(), "dist", dist }
                local entries = call(c:GetReligion(), "GetReligionsInCity")
                if type(entries) == "table" then
                    for n, e in ipairs(entries) do
                        local keys = {}
                        for k in pairs(e) do keys[#keys + 1] = tostring(k) end
                        table.sort(keys)
                        for _, k in ipairs(keys) do
                            out[#out + 1] = "r" .. n .. "_" .. k
                            out[#out + 1] = e[k]
                        end
                    end
                else
                    out[#out + 1] = "religions"
                    out[#out + 1] = entries
                end
                emitList("x14", out, #out)
            end
        end
    end
end
