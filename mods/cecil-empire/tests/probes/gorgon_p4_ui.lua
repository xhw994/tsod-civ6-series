-- P4 UI reading: the tradeable resources the local player could offer the AI, per-turn extraction and import figures, and amenities with the needed count.
-- State: InGame. Needs the two players to have met (gorgon_p4_setup.lua does it).
-- Precondition: gorgon_p4_setup.lua ran, the local player is player 0.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p4_ui.lua --timeout 30
-- Output: [TsoDCE-P4] step=deal_items count=.. silk=<max amount offered or 0> wine=.. iron=.. coffee=.. valid=.. ; step=ui_res key=.. amount=.. perTurn=.. import=.. ;
--         step=ui_city amenities=.. needed=.. fromLuxuries=..
-- Reading: silk > 0 in deal_items while the import switch is ON means the imported copy can be offered to the AI. Record it, then test the sale with the real
-- mouse (RUN.txt, step P4 sale) and read this file again after the property is switched back to 0.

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

local pid = Game.GetLocalPlayer()
local ai = prop("TSODCE_P4_AI") or 1
local player = Players[pid]
local r = player:GetResources()
local deal
if DealManager ~= nil and DealDirection ~= nil then
    local okd, d = pcall(DealManager.GetWorkingDeal, DealDirection.OUTGOING, pid, ai)
    if okd then deal = d end
end
local ok, items = pcall(DealManager.GetPossibleDealItems, pid, ai, DealItemTypes.RESOURCES, deal)
local found, valid, count = { SILK = 0, WINE = 0, IRON = 0, COFFEE = 0 }, {}, 0
if ok and type(items) == "table" then
    for _, e in ipairs(items) do
        count = count + 1
        local row = GameInfo.Resources[e.ForType]
        for k, name in pairs(RES) do
            if row ~= nil and row.ResourceType == name then
                found[k] = e.MaxAmount or 0
                valid[#valid + 1] = k .. ":" .. tostring(e.IsValid)
            end
        end
    end
end
emit("step", "deal_items", "turn", Game.GetCurrentGameTurn(), "call", ok, "err", ok and "none" or tostring(items):sub(1, 60), "count", count,
    "silk", found.SILK, "wine", found.WINE, "iron", found.IRON, "coffee", found.COFFEE, "valid", #valid > 0 and table.concat(valid, ",") or "none")
for _, k in ipairs(ORDER) do
    local idx = GameInfo.Resources[RES[k]].Index
    emit("step", "ui_res", "key", k, "amount", call(r, "GetResourceAmount", idx), "perTurn", call(r, "GetResourceAccumulationPerTurn", idx),
        "import", call(r, "GetResourceImportPerTurn", idx), "exported", call(r, "GetExportedResourceAmount", idx),
        "hasResource", call(r, "HasResource", idx))
end
for _, c in player:GetCities():Members() do
    local g = c:GetGrowth()
    emit("step", "ui_city", "city", c:GetID(), "pop", c:GetPopulation(), "amenities", call(g, "GetAmenities"),
        "needed", call(g, "GetAmenitiesNeeded"), "fromLuxuries", call(g, "GetAmenitiesFromLuxuries"), "happiness", call(g, "GetHappiness"))
end
