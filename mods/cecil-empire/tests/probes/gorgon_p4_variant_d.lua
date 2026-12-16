-- P4 variant D: change the silk stock directly with PlayerResources:ChangeResourceAmount, +1 on the first run and -1 on the next. State: GameCore_Tuner.
-- Precondition: gorgon_p4_setup.lua ran and the silk property is 0 (run it when the property variant is off).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p4_variant_d.lua --timeout 30
-- Output: [TsoDCE-P4] step=variant_d op=+1|-1 ok=.. before=.. after=.. ; step=before|after|next readings of player 0.
-- Pass: the amount follows +1 and -1; the capital's fromLuxuries follows it; the next turn still shows the same amount (no reset).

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

local row = GameInfo.Resources[RES.SILK]
local r = Players[0]:GetResources()
readAll("d_before", { 0 })
local delta = prop("TSODCE_P4_D_ON") == 1 and -1 or 1
local ok, err = pcall(function() r:ChangeResourceAmount(row.Index, delta) end)
emit("step", "variant_d", "op", delta > 0 and "+1" or "-1", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60),
    "after", call(r, "GetResourceAmount", row.Index))
if ok then setProp("TSODCE_P4_D_ON", delta > 0 and 1 or 0) end
readAll("d_after", { 0 })
