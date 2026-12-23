-- X7 listing (T28): asks the deal manager which resources each side can put into a deal, in both directions, and checks that the harness resources are
-- absent while the two controls are present. State: InGame. Status: probe, not yet run in game.
-- Precondition: x7_grant.lua ran (both players hold 2 of each resource, the two have met); TSODTL_X7_AI is set. Same call as the Cecil gorgon_p4_ui.lua probe:
-- DealManager.GetPossibleDealItems(from, to, DealItemTypes.RESOURCES, working deal).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x7_deal_items.lua --timeout 30
-- Judge: part=dir listed=false for the share resource and every copy in BOTH directions, and listed=true for WINE and IRON (otherwise the control failed and
--   the result is void: part=summary valid=false). part=summary harnessListed=0 and valid=true is the pass of T28. A class that is listed (the luxury copy is
--   expected to be) is the finding: it means that class cannot be used for the copy; the rows name the classes that stay hidden. Fallback when copies are
--   listed: no copied resource, an amenity modifier summed per copied kind (impl-plan 4.3).
-- Output: TSODTL_PROBE x7 part=dir from=.. to=.. call=.. count=..   part=item res=.. class=.. happiness=.. dir=.. listed=.. max=.. valid=..   part=stock res=.. amount=..
--   part=summary harnessListed=.. controlsListed=.. valid=..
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
local ai = prop("TSODTL_X7_AI")
local P = "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_"
local names = { P .. "SHARE", P .. "COPY_LUX", P .. "COPY_ART", P .. "COPY_BONUS", P .. "COPY_STRAT", "RESOURCE_WINE", "RESOURCE_IRON" }
if ai == nil then
    emit("x7", "part", "summary", "err", "run_x7_grant_first")
else
    local harnessListed, controlsListed = 0, 0
    for _, dir in ipairs({ { pid, ai, "out" }, { ai, pid, "in" } }) do
        local deal
        if DealManager ~= nil and DealDirection ~= nil then
            local okd, d = pcall(DealManager.GetWorkingDeal, dir[3] == "out" and DealDirection.OUTGOING or DealDirection.INCOMING, pid, ai)
            if okd then deal = d end
        end
        local ok, items = pcall(DealManager.GetPossibleDealItems, dir[1], dir[2], DealItemTypes.RESOURCES, deal)
        local listed, count = {}, 0
        if ok and type(items) == "table" then
            for _, e in ipairs(items) do
                count = count + 1
                local row = GameInfo.Resources[e.ForType]
                if row ~= nil then listed[row.ResourceType] = { max = e.MaxAmount, valid = e.IsValid } end
            end
        end
        emit("x7", "part", "dir", "from", dir[1], "to", dir[2], "call", ok, "count", count, "err", ok and "none" or tostring(items):sub(1, 60))
        for _, name in ipairs(names) do
            local row = GameInfo.Resources[name]
            local e = listed[name]
            emit("x7", "part", "item", "res", name, "class", row and row.ResourceClassType, "happiness", row and row.Happiness, "dir", dir[3],
                "listed", e ~= nil, "max", e and e.max, "valid", e and e.valid)
            if e ~= nil then
                if name:find("TALRONDE", 1, true) then harnessListed = harnessListed + 1 else controlsListed = controlsListed + 1 end
            end
        end
    end
    for _, name in ipairs(names) do
        local row = GameInfo.Resources[name]
        if row ~= nil then
            emit("x7", "part", "stock", "res", name, "amount", call(Players[pid]:GetResources(), "GetResourceAmount", row.Index),
                "hasResource", call(Players[pid]:GetResources(), "HasResource", row.Index))
        end
    end
    local cap = Players[pid]:GetCities():GetCapitalCity()
    emit("x7", "part", "summary", "harnessListed", harnessListed, "controlsListed", controlsListed, "valid", controlsListed == 4,
        "capitalFromLuxuries", cap and call(cap:GetGrowth(), "GetAmenitiesFromLuxuries"), "turn", Game.GetCurrentGameTurn())
end
