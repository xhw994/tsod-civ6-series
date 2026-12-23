-- X6 fallback ARENA_COVER (only when the regional range did not raise B): writes the plot property TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER = 1 on the city
-- center of every own city within 6 tiles of A (A excluded) and 0 on the others, and attaches TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER_AMENITY (a per-city +2
-- amenity row, subject set REQUIREMENT_PLOT_PROPERTY_MATCHES) to the player. State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: x6_setup.lua ran and the label "base" was read before any arena copy (the fallback is judged against that base, so a fresh game is simplest).
-- Run: tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X6_LABEL", "cover")'
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x6_cover.lua --timeout 30
--      then x6_read.lua / x6_read_ui.lua (also one turn later, label cover_turn)
-- Judge: B rises by 2 and C stays 0 -> the property marker works as the substitute for the regional range (the shipped form would write the marker in the
--   arena's turn script). B stays 0 -> a city-subject modifier does not read the city center plot property here; record it (suite card city-center-property).
-- Output: TSODTL_PROBE x6 part=cover city=A|B|C marked=.. read=.. attach=..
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
local KEY = "TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER"
local cities = Players[pid]:GetCities()
local a = cities:FindID(prop("TSODTL_X6_A") or -1)
if a == nil then
    emit("x6", "part", "cover", "err", "run_x6_setup_first")
else
    for _, which in ipairs({ { "B", "TSODTL_X6_B" }, { "C", "TSODTL_X6_C" } }) do
        local city = cities:FindID(prop(which[2]) or -1)
        if city ~= nil then
            local plot = Map.GetPlot(city:GetX(), city:GetY())
            local inside = Map.GetPlotDistance(a:GetX(), a:GetY(), city:GetX(), city:GetY()) <= 6
            plot:SetProperty(KEY, inside and 1 or 0)
            emit("x6", "part", "cover", "city", which[1], "marked", inside and 1 or 0, "read", plot:GetProperty(KEY))
        end
    end
    local ok, err = pcall(function() Players[pid]:AttachModifierByID("TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER_AMENITY") end)
    emit("x6", "part", "cover", "attach", ok, "err", ok and "none" or tostring(err):sub(1, 60))
end
