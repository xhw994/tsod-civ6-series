-- X7 grant: makes the local player and the first AI major meet and gives both of them 2 of each harness resource (the share resource and four copies that
-- differ in class: luxury, artifact, bonus, strategic) plus two controls the deal screen is known to list (RESOURCE_WINE luxury, RESOURCE_IRON strategic).
-- State: GameCore_Tuner. Status: probe, not yet run in game. This stands in for "the copy and the share resource created at branch founding": the resources
-- exist in the player's stock through PlayerResources:ChangeResourceAmount, as the branch script would do.
-- Precondition: fresh game with TSODTalrondeMithrilProbe enabled and at least one AI major. Sets TSODTL_X7_AI (the AI player id).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x7_grant.lua --timeout 30
-- Judge: every part=grant row has ok=true and stock=2 for both players (a failed grant makes the following listing meaningless). meet=true for both directions.
--   fromLuxuries before and after for the capital show which class feeds amenities (an extra fact for the fallback "add amenities per copied kind").
-- Output: TSODTL_PROBE x7 part=meet|grant|amenity player=.. res=.. ok=.. stock=.. fromLuxuries=..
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
local ai
for other = 0, 61 do
    local p = Players[other]
    if other ~= pid and p ~= nil and p:IsAlive() and p:IsMajor() then ai = other break end
end
if ai == nil then
    emit("x7", "part", "meet", "err", "no_ai_major")
else
    setProp("TSODTL_X7_AI", ai)
    local m1 = pcall(function() Players[pid]:GetDiplomacy():SetHasMet(ai) end)
    local m2 = pcall(function() Players[ai]:GetDiplomacy():SetHasMet(pid) end)
    emit("x7", "part", "meet", "player", pid, "ai", ai, "meetLocal", m1, "meetAi", m2,
        "hasMet", call(Players[pid]:GetDiplomacy(), "HasMet", ai))
    local names = { "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_SHARE", "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_LUX",
        "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_ART", "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_BONUS",
        "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_STRAT", "RESOURCE_WINE", "RESOURCE_IRON" }
    local cap = Players[pid]:GetCities():GetCapitalCity()
    local before = cap and call(cap:GetGrowth(), "GetAmenitiesFromLuxuries")
    for _, name in ipairs(names) do
        local row = GameInfo.Resources[name]
        for _, who in ipairs({ pid, ai }) do
            if row == nil then
                emit("x7", "part", "grant", "player", who, "res", name, "ok", false, "err", "resource_missing")
            else
                local r = Players[who]:GetResources()
                local ok, err = pcall(function() r:ChangeResourceAmount(row.Index, 2) end)
                emit("x7", "part", "grant", "player", who, "res", name, "class", row.ResourceClassType, "ok", ok, "stock", call(r, "GetResourceAmount", row.Index),
                    "err", ok and "none" or tostring(err):sub(1, 60))
            end
        end
    end
    emit("x7", "part", "amenity", "player", pid, "city", cap and cap:GetID(), "fromLuxuriesBefore", before,
        "fromLuxuriesAfter", cap and call(cap:GetGrowth(), "GetAmenitiesFromLuxuries"), "amenities", cap and call(cap:GetGrowth(), "GetAmenities"))
    setProp("TSODTL_LABEL", "x7:grant")
end
