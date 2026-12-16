-- P4 control group: the official owner-mounted import type with no requirement (one Coffee), attached to the AI player 1 so player 0's readings stay clean.
-- State: GameCore_Tuner. A modifier cannot be detached again: run this once, after the property tests, or accept that player 1 keeps the coffee.
-- Precondition: gorgon_p4_setup.lua ran.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p4_ctrl.lua --timeout 30
-- Output: [TsoDCE-P4] step=ctrl_before|ctrl_attach|ctrl_immediate player=1 ... ; then gorgon_p4_read.lua for the next call.
-- Pass: COFFEE rises 0 -> 1 and fromLuxuries of the AI capital rises with it. If the control also gives no amenity, the property route is not the cause:
-- switch to the area-amenity plan of the plan file (section 3, P4 fallback).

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

if Players[1] == nil then emit("step", "ctrl", "err", "no_player_1") return end
readAll("ctrl_before", { 1 })
local ok, err = pcall(function() Players[1]:AttachModifierByID("TSOD_CE_GORGON_PROBE_IMPORT_CTRL_COFFEE") end)
emit("step", "ctrl_attach", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
readAll("ctrl_immediate", { 1 })
