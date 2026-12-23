-- X9 UI reads, monster faction (#74, impl-plan 4.4 X9, T37): what only the InGame state can read. State: InGame. Status: probe, run in game 2026-12-16.
-- Precondition: rite_x9_setup.lua ran in this game (Game properties TSODTL_RITE_*); the local player is the human stand-in (slot 0).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/rite_x9_ui.lua --timeout 30
--   Game property TSODTL_RITE_LABEL (default t0) names the reading, as in rite_x9_read.lua.
-- Rows:
--   part=flags      the owner's Player flags that exist only in the UI state (IsFreeCities, IsMinor, IsBarbarian, IsMajor) and the diplomacy of the human
--                   toward the owner in the UI object (IsAtWarWith, CanMakePeaceWith).
--   part=attack_ui  the human sentinel's own attack on the group unit as the UI sees it: the group plot among UnitManager.GetReachableTargets, and
--                   CanStartOperation(MOVE_TO onto the group plot) (a melee attack is a MOVE_TO onto the enemy).
--   part=barb       Unit:GetBarbarianTribeIndex and GetBarbarianTargetPlayer of the group unit (only barbarian-owned units have a tribe; -1 or nomethod otherwise).
--   part=loyalty    the loyalty of every city of the human: GetLoyalty, GetLoyaltyPerTurn, GetLoyaltyLevel. Read it once before rite_x9_setup.lua and once after
--                   (and after turns): "no free-city loyalty anomaly" (T37) means the per-turn value does not move because of the groups.
-- Judge: attack_ui moveTo=true (or inReachable=true) for the group the human may attack; flags show which engine class the owner is (free / minor / barbarian /
--   major); loyalty perTurn identical at every label.
-- Output: TSODTL_PROBE rx9ui part=flags|attack_ui|barb|loyalty ...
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
local function fcall(f, ...)
    if type(f) ~= "function" then return false, "nofunction" end
    return pcall(f, ...)
end
-- test-unit helpers: free land plots, unit creation with the probe mark, and the roles of the run (written by rite_x9_setup.lua)
local function landOK(p)
    return p ~= nil and not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and not p:IsCity() and p:GetUnitCount() == 0
end
local function ring1(p)
    local out = {}
    for _, q in ipairs(Map.GetNeighborPlots(p:GetX(), p:GetY(), 1)) do
        if q:GetX() ~= p:GetX() or q:GetY() ~= p:GetY() then out[#out + 1] = q end
    end
    return out
end
local function freeRing(p)
    local out = {}
    for _, q in ipairs(ring1(p)) do if landOK(q) then out[#out + 1] = q end end
    return out
end
local function makeUnit(pid, unitType, plot)
    local ok, u = pcall(UnitManager.InitUnit, pid, unitType, plot:GetX(), plot:GetY())
    if not ok or u == nil then return nil, ok and "nil" or tostring(u):sub(1, 60) end
    if u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY() then pcall(UnitManager.Kill, u) return nil, "not_placed" end
    pcall(function() u:SetProperty("TSODTL_RITE", 1) end)
    return u
end
local function aliveIds()
    local ids, seen = {}, {}
    local ok, all = pcall(PlayerManager.GetAliveIDs)
    if ok and type(all) == "table" then for _, i in ipairs(all) do if not seen[i] then seen[i] = true ids[#ids + 1] = i end end end
    local okF, f = pcall(PlayerManager.GetFreeCitiesPlayerID)
    if okF and type(f) == "number" and f >= 0 and not seen[f] then seen[f] = true ids[#ids + 1] = f end
    local okB, b = pcall(PlayerManager.GetAliveBarbarianIDs)
    if okB and type(b) == "table" then for _, i in ipairs(b) do if not seen[i] then seen[i] = true ids[#ids + 1] = i end end end
    return ids
end
-- kills every unit that carries the probe mark (units made by makeUnit); returns the count
local function cleanup()
    local list = {}
    for _, pid in ipairs(aliveIds()) do
        local p = Players[pid]
        if p ~= nil then
            for _, u in p:GetUnits():Members() do
                if u:GetProperty("TSODTL_RITE") ~= nil then list[#list + 1] = u end
            end
        end
    end
    for _, u in ipairs(list) do pcall(UnitManager.Kill, u) end
    return #list
end
local function unitOf(owner, id)
    if owner == nil or id == nil or owner < 0 or Players[owner] == nil then return nil end
    return Players[owner]:GetUnits():FindID(id)
end
-- "owner,id,x,y;owner,id,x,y" <-> list of { owner, id, x, y }
local function encode(list)
    local parts = {}
    for _, r in ipairs(list) do parts[#parts + 1] = table.concat({ r[1], r[2], r[3], r[4] }, ",") end
    return table.concat(parts, ";")
end
local function decode(s)
    local out = {}
    if type(s) ~= "string" then return out end
    for item in string.gmatch(s, "[^;]+") do
        local o, i, x, y = string.match(item, "^(-?%d+),(-?%d+),(-?%d+),(-?%d+)$")
        if o ~= nil then out[#out + 1] = { tonumber(o), tonumber(i), tonumber(x), tonumber(y) } end
    end
    return out
end
local ID = "rx9ui"
local label = prop("TSODTL_RITE_LABEL") or "t0"
local function role(key) local v = prop(key) if type(v) ~= "number" or v < 0 or Players[v] == nil then return nil end return v end
local H = role("TSODTL_RITE_H")
if H == nil then emit(ID, "part", "flags", "label", label, "err", "run_rite_x9_setup_first") return end
emit(ID, "part", "flags", "label", label, "localPlayer", Game.GetLocalPlayer(), "human", H)

local function plotIndex(x, y) local p = Map.GetPlot(x, y) return p and p:GetIndex() end
local function inList(list, idx)
    if type(list) ~= "table" then return false end
    for _, v in pairs(list) do if v == idx then return true end end
    return false
end
local function count(r) local n = 0 if type(r) == "table" then for _ in pairs(r) do n = n + 1 end end return n end

local groupsProp = prop("TSODTL_RITE_GROUPS")
if type(groupsProp) == "string" then
    for name in string.gmatch(groupsProp, "[^,]+") do
        local rec = decode(prop("TSODTL_RITE_G_" .. name))[1]
        local sentinels = decode(prop("TSODTL_RITE_S_" .. name))
        if rec ~= nil then
            local owner = rec[1]
            local op = Players[owner]
            local hd = Players[H]:GetDiplomacy()
            emit(ID, "part", "flags", "label", label, "group", name, "owner", owner, "isFree", call(op, "IsFreeCities"), "isMinor", call(op, "IsMinor"),
                "isBarbarian", call(op, "IsBarbarian"), "isMajor", call(op, "IsMajor"), "isAlive", call(op, "IsAlive"),
                "humanWar", call(hd, "IsAtWarWith", owner), "humanCanPeace", call(hd, "CanMakePeaceWith", owner), "humanMet", call(hd, "HasMet", owner))
            local gu = unitOf(owner, rec[2])
            if gu ~= nil then
                emit(ID, "part", "barb", "label", label, "group", name, "tribe", call(gu, "GetBarbarianTribeIndex"), "target", call(gu, "GetBarbarianTargetPlayer"))
            end
            for _, s in ipairs(sentinels) do
                if s[1] == H and gu ~= nil then
                    local su = unitOf(H, s[2])
                    if su ~= nil then
                        local okT, reach = fcall(UnitManager.GetReachableTargets, su)
                        local params = {}
                        params[UnitOperationTypes.PARAM_X] = gu:GetX()
                        params[UnitOperationTypes.PARAM_Y] = gu:GetY()
                        if UnitOperationMoveModifiers ~= nil then
                            params[UnitOperationTypes.PARAM_MODIFIERS] = UnitOperationMoveModifiers.ATTACK + UnitOperationMoveModifiers.MOVE_IGNORE_UNEXPLORED_DESTINATION
                        end
                        local okM, can = fcall(UnitManager.CanStartOperation, su, UnitOperationTypes.MOVE_TO, nil, params)
                        emit(ID, "part", "attack_ui", "label", label, "group", name, "reachableCall", okT, "reachableTargets", okT and count(reach or {}) or "ERR",
                            "inReachable", okT and inList(reach or {}, plotIndex(gu:GetX(), gu:GetY())) or "ERR", "moveToCall", okM, "moveTo", okM and tostring(can) or "ERR")
                    end
                end
            end
        end
    end
end

local n = 0
for _, c in Players[H]:GetCities():Members() do
    n = n + 1
    local ci = call(c, "GetCulturalIdentity")
    emit(ID, "part", "loyalty", "label", label, "city", c:GetID(), "x", c:GetX(), "y", c:GetY(), "loyalty", call(ci, "GetLoyalty"),
        "perTurn", call(ci, "GetLoyaltyPerTurn"), "level", call(ci, "GetLoyaltyLevel"))
    if n >= 3 then break end
end
