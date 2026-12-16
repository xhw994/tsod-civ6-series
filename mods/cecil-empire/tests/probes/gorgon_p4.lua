-- P4 switch: flips the City Center property of one resource and reads amounts, amenities and happiness before and in the same call. State: GameCore_Tuner.
-- Resource (game property TSODCE_P4_KEY, default SILK): SILK or WINE = import 1 copy (EFFECT_ADJUST_PLAYER_FREE_RESOURCE_IMPORT), IRON = extraction 2 per turn.
--   python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODCE_P4_KEY","WINE")'
-- Precondition: gorgon_p4_setup.lua ran. First run switches ON, the next run for the same key switches OFF.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p4.lua --timeout 30
-- Sequence per key: this file -> gorgon_p4_read.lua (next call) -> gorgon_p4_ui.lua -> gorgon_turn.lua -> gorgon_p4_read.lua + gorgon_p4_ui.lua (next turn)
-- -> this file again (OFF) -> gorgon_p4_read.lua. For IRON keep it ON for two turns and read the amount each turn, then OFF and read two more turns.
-- Output: [TsoDCE-P4] step=before|immediate|switch ... amounts=SILK=..,WINE=..,IRON=..,COFFEE=.. amenities=.. fromLuxuries=.. happiness=..
-- Pass: amounts and amenities follow ON and OFF in both directions with no residue (IRON: +2 per turn while ON, stops when OFF, stock stays).

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P4]"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
end
local function emit(...)
    local a, parts = { ... }, {}
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = tostring(a[i]) .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end
-- a missing object, a missing method or an error comes back as a marker string, never as a Lua error
local function call(obj, name, ...)
    if type(obj) ~= "table" and type(obj) ~= "userdata" then return "noobj" end
    local okf, f = pcall(function() return obj[name] end)
    if not okf or type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR:" .. tostring(r):sub(1, 50) end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local RES = { SILK = "RESOURCE_SILK", WINE = "RESOURCE_WINE", IRON = "RESOURCE_IRON", COFFEE = "RESOURCE_COFFEE" }
local ORDER = { "SILK", "WINE", "IRON", "COFFEE" }
local function amounts(player)
    local r, out = player:GetResources(), {}
    for _, k in ipairs(ORDER) do
        out[#out + 1] = k .. "=" .. fmt(call(r, "GetResourceAmount", GameInfo.Resources[RES[k]].Index))
    end
    return table.concat(out, ",")
end
-- one line per city of the player: amenity total, amenities from luxuries, happiness, and the four amounts
local function readAll(label, pids)
    for _, pid in ipairs(pids or { 0, 1 }) do
        local player = Players[pid]
        if player ~= nil then
            for _, c in player:GetCities():Members() do
                local g = c:GetGrowth()
                emit("step", label, "player", pid, "city", c:GetID(), "turn", Game.GetCurrentGameTurn(), "pop", c:GetPopulation(),
                    "amenities", call(g, "GetAmenities"), "fromLuxuries", call(g, "GetAmenitiesFromLuxuries"),
                    "happiness", call(g, "GetHappiness"), "amounts", amounts(player))
            end
        end
    end
end

local KEY = prop("TSODCE_P4_KEY") or "SILK"
if KEY ~= "SILK" and KEY ~= "WINE" and KEY ~= "IRON" then emit("step", "p4", "err", "bad_key", "key", KEY) return end
local cap = Players[0]:GetCities():GetCapitalCity()
if cap == nil then emit("step", "p4", "err", "no_capital") return end
local center = Map.GetPlot(cap:GetX(), cap:GetY())
local propKey = "TSOD_CE_GORGON_PROBE_IMP_" .. KEY
readAll("before", { 0 })
local want = (center:GetProperty(propKey) or 0) >= 1 and 0 or 1
local ok, err = pcall(function() center:SetProperty(propKey, want) end)
emit("step", "switch", "key", KEY, "op", want == 1 and "ON" or "OFF", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60),
    "plot", center:GetX() .. "," .. center:GetY())
readAll("immediate", { 0 })
