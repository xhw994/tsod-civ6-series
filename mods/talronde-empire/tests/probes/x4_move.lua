-- X4 stage: move one great work (or, with TSODTL_X4_MOVE_RELIC = 1, one relic) from city A to a free matching slot of city B with
-- PlayerOperations.MOVE_GREAT_WORK, the request the Great Works screen sends. State: InGame. Status: probe, not yet run in game.
-- Precondition: city A holds the item (x4_relic.lua or x4_activate.lua ran and the listener sent it); Game properties TSODTL_X4_A and TSODTL_X4_B (x4_setup.lua).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x4_move.lua --timeout 30
-- Judge: part=move requested=true; the listener prints ui_event GreatWorkMoved and its recount sends both cities (gw or relic down in A, up in B).
--   A silent move without ui_event means GreatWorkMoved does not cover the case: the turn-start recount is the fallback; record it.
-- Output: TSODTL_PROBE x4 part=move wantRelic=.. srcBuilding=.. srcSlot=.. greatWork=.. dstBuilding=.. dstSlot=.. requested=.. err=..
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
local idA, idB = prop("TSODTL_X4_A"), prop("TSODTL_X4_B")
local wantRelic = (prop("TSODTL_X4_MOVE_RELIC") or 0) == 1
local cityA = idA and Players[pid]:GetCities():FindID(idA)
local cityB = idB and Players[pid]:GetCities():FindID(idB)
if cityA == nil or cityB == nil then
    emit("x4", "part", "move", "err", "cities_missing", "a", idA, "b", idB)
else
    local bA, bB = cityA:GetBuildings(), cityB:GetBuildings()
    local src, dst
    -- every candidate great work of the wanted kind is tried until city B has a free slot of the same slot type
    -- (a relic can sit in the palace slot, which city B does not have)
    local function freeSlotInB(slotType)
        for info in GameInfo.Buildings() do
            if bB:HasBuilding(info.Index) then
                local n = bB:GetNumGreatWorkSlots(info.Index) or 0
                for s = 0, n - 1 do
                    if bB:GetGreatWorkSlotType(info.Index, s) == slotType and bB:GetGreatWorkInSlot(info.Index, s) == -1 then
                        return { building = info.Index, slot = s }
                    end
                end
            end
        end
    end
    local seenAny = false
    for info in GameInfo.Buildings() do
        if dst == nil and bA:HasBuilding(info.Index) then
            local n = bA:GetNumGreatWorkSlots(info.Index) or 0
            for s = 0, n - 1 do
                local index = bA:GetGreatWorkInSlot(info.Index, s)
                if dst == nil and index ~= nil and index >= 0 then
                    local row = GameInfo.GreatWorks[bA:GetGreatWorkTypeFromIndex(index)]
                    local isRelic = row ~= nil and row.GreatWorkObjectType == "GREATWORKOBJECT_RELIC"
                    if isRelic == wantRelic then
                        seenAny = true
                        local slotType = bA:GetGreatWorkSlotType(info.Index, s)
                        local free = freeSlotInB(slotType)
                        if free ~= nil then
                            src = { building = info.Index, slot = s, index = index, slotType = slotType }
                            dst = free
                        end
                    end
                end
            end
        end
    end
    if not seenAny then src = nil end
    if src == nil or dst == nil then
        emit("x4", "part", "move", "wantRelic", wantRelic, "err", src == nil and "nothing_in_a" or "no_free_slot_in_b")
    else
        local p = {}
        p[PlayerOperations.PARAM_PLAYER_ONE] = pid
        p[PlayerOperations.PARAM_CITY_SRC] = cityA:GetID()
        p[PlayerOperations.PARAM_CITY_DEST] = cityB:GetID()
        p[PlayerOperations.PARAM_BUILDING_SRC] = src.building
        p[PlayerOperations.PARAM_BUILDING_DEST] = dst.building
        p[PlayerOperations.PARAM_GREAT_WORK_INDEX] = src.index
        p[PlayerOperations.PARAM_SLOT] = dst.slot
        local ok, err = pcall(UI.RequestPlayerOperation, pid, PlayerOperations.MOVE_GREAT_WORK, p)
        emit("x4", "part", "move", "wantRelic", wantRelic, "srcBuilding", src.building, "srcSlot", src.slot, "greatWork", src.index,
            "dstBuilding", dst.building, "dstSlot", dst.slot, "requested", ok, "err", ok and "none" or tostring(err):sub(1, 60))
    end
end
