-- X6 read: amenities of A, B (inside the range) and C (outside) with the entertainment part, the number of arena copies each city holds, and the change
-- against the reading labelled "base". Two files from one body: x6_read.lua (GameCore_Tuner) and x6_read_ui.lua (InGame; the UI also reads GetAmenitiesNeeded).
-- Status: probe, not yet run in game. Label: Game property TSODTL_X6_LABEL (base, r0, r6, r6_turn, cover, ...); "base" stores the reference (the Gameplay run stores it; the UI run reads that value, so run the Gameplay file first).
-- Run: tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X6_LABEL", "r6")'
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x6_read.lua --timeout 30
--      (and the same with run InGame ... x6_read_ui.lua; the drive script does both)
-- Judge (T6, X6): after label r6, dAmenities of B is above 0 and C stays 0 -> RegionalRange acts on amenities inside R_ARENA. After label r0 B and C stay 0
--   (the range-0 control only raises A). dEntertainment shows which part moved. B at 0 after r6 (also after r6_turn, one turn later): use the fallback
--   (x6_cover.lua, label cover): B must rise by 2 and C stay 0. Readings right after CreateBuilding can lag one turn: compare r6 with r6_turn.
-- Output: TSODTL_PROBE x6 part=read state=gp|ui label=.. city=A|B|C id=.. dist=.. amenities=.. entertainment=.. needed=.. arenas=.. dAmenities=.. dEntertainment=..
local STATE = "ui"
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
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local label = prop("TSODTL_X6_LABEL") or "unlabelled"
local P = "TSODTL_X6_BASE_"
local a = Players[pid]:GetCities():FindID(prop("TSODTL_X6_A") or -1)
local arenaNames = { "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_CC", "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_R0_CC", "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_EC" }
for _, which in ipairs({ { "A", "TSODTL_X6_A" }, { "B", "TSODTL_X6_B" }, { "C", "TSODTL_X6_C" } }) do
    local id = prop(which[2])
    local city = id and Players[pid]:GetCities():FindID(id)
    if city == nil then
        emit("x6", "part", "read", "state", STATE, "label", label, "city", which[1], "err", "city_missing")
    else
        local g = city:GetGrowth()
        local amenities, ent = call(g, "GetAmenities"), call(g, "GetAmenitiesFromEntertainment")
        local arenas = 0
        for _, n in ipairs(arenaNames) do
            local row = GameInfo.Buildings[n]
            if row ~= nil and city:GetBuildings():HasBuilding(row.Index) then arenas = arenas + 1 end
        end
        local keyA, keyE = P .. which[1] .. "_A", P .. which[1] .. "_E"   -- the UI cannot set properties: it reads what the Gameplay run stored
        if label == "base" then
            setProp(keyA, type(amenities) == "number" and amenities or nil)
            setProp(keyE, type(ent) == "number" and ent or nil)
        end
        local baseA, baseE = prop(keyA), prop(keyE)
        emit("x6", "part", "read", "state", STATE, "label", label, "city", which[1], "id", id,
            "dist", a and Map.GetPlotDistance(a:GetX(), a:GetY(), city:GetX(), city:GetY()), "amenities", amenities, "entertainment", ent,
            "needed", call(g, "GetAmenitiesNeeded"), "arenas", arenas,
            "dAmenities", (type(amenities) == "number" and baseA ~= nil) and amenities - baseA or nil,
            "dEntertainment", (type(ent) == "number" and baseE ~= nil) and ent - baseE or nil)
    end
end
