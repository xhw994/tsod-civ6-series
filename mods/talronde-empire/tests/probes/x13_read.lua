-- X13 read (#78, impl-plan 4.3 WP8, 4.4 X13, T48): per city, the gate buildings, the Ecstatic marker and whether each festival project can be produced. State: InGame.
-- Status: run in game, readings in docs/test-log.md.
-- Precondition: a running game with the main mod and tests/belief_harness enabled; the situations are made by x13_setup.lua and a turn pass between.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x13_read.lua --timeout 60
-- Judge (tests/belief_harness/RUN.txt section "X13" holds the situations). Each project reads <listed>/<can>: CanProduce(hash, true) is the production
--   panel's "show it" test, CanProduce(hash, false) whether it can be queued now.
--   follower city of the founder: gate=true, ec=true/true with an Entertainment Complex; shrine=true and holy=true/true with a Holy Site building
--   follower city of a non-founder: the same: that is the foreign follower scope
--   non-follower city of a player that has a follower city: gate=false, can=false (the unlock is per player, the gate building per city)
--   player with no follower city: listed=false everywhere
--   probeAttach / probeOwner (the control belief's religion): where each is listed tells which player the two unlock shapes reach
-- Output: TSODTL_PROBE x13r part=city player=.. city=.. majority=.. pop=.. amen=.. happy=.. gate=.. shrine=.. ec=.. water=.. holy=.. probeAttach=.. probeOwner=..
--   ecstatic=<plot property> by=<plot property>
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

local PROJECTS = {
    { "ec", "PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL" }, { "water", "PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER" },
    { "holy", "PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE" }, { "probeAttach", "PROJECT_TSOD_TALRONDE_BELIEF_PROBE_ATTACH" },
    { "probeOwner", "PROJECT_TSOD_TALRONDE_BELIEF_PROBE_OWNER" },
}
local function has(c, name)
    local row = GameInfo.Buildings[name]
    if row == nil then return "no_row" end
    return fmt(call(c:GetBuildings(), "HasBuilding", row.Index))
end

for i = 0, 63 do
    local p = Players[i]
    if p ~= nil and p:IsAlive() then
        for _, c in p:GetCities():Members() do
            local plot = Map.GetPlot(c:GetX(), c:GetY())
            local growth = c:GetGrowth()
            local out = { "part", "city", "player", i, "city", c:GetID(), "majority", call(c:GetReligion(), "GetMajorityReligion"), "pop", c:GetPopulation(),
                "amen", call(growth, "GetAmenities"), "happy", call(growth, "GetHappiness"),
                "gate", has(c, "BUILDING_TSOD_TALRONDE_FESTIVAL_FOLLOWER"), "shrine", has(c, "BUILDING_TSOD_TALRONDE_FESTIVAL_SHRINE") }
            for _, entry in ipairs(PROJECTS) do
                local row = GameInfo.Projects[entry[2]]
                out[#out + 1] = entry[1]
                local q = c:GetBuildQueue()
                out[#out + 1] = row ~= nil and fmt(call(q, "CanProduce", row.Hash, true)) .. "/" .. fmt(call(q, "CanProduce", row.Hash, false)) or "no_row"
            end
            out[#out + 1] = "ecstatic"
            out[#out + 1] = fmt(plot:GetProperty("TSOD_TALRONDE_ECSTATIC"))
            out[#out + 1] = "by"
            out[#out + 1] = fmt(plot:GetProperty("TSOD_TALRONDE_ECSTATIC_BY"))
            emitList("x13r", out, #out)
        end
    end
end
