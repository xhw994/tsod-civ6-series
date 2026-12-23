-- T11 engine mode, attack request (#74, impl-plan 5.2 T11). State: InGame. Status: probe, run in game 2026-12-16.
-- Precondition: rite_t11_step.lua next wrote the order into the Game property TSODTL_RITE_T11_ORDER ("owner,unit,x,y") and switched the local player to the attacker's owner
--   (PlayerManager.SetLocalPlayerAndObserver in the Gameplay state); wait about 3 seconds so the UI state follows.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/rite_t11_attack.lua --timeout 30
-- It requests the melee attack as the official UI does (Civ6Common.lua RequestMoveOperation): UnitManager.RequestOperation(unit, MOVE_TO, {PARAM_X, PARAM_Y,
--   PARAM_MODIFIERS = ATTACK + MOVE_IGNORE_UNEXPLORED_DESTINATION}) after CanStartOperation said yes.
-- Judge: part=attack request=true. canStart=false with the local player different from the owner = the UI had not switched yet (run again); with the local player equal =
--   the engine refuses this attack (reason follows) and the run counts the attack as an error. The result is read by rite_t11_step.lua resolve.
-- Output: TSODTL_PROBE rt11ui part=attack owner=.. unit=.. tx=.. ty=.. local=.. canStart=.. request=.. reason=..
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
local ID = "rt11ui"
local order = prop("TSODTL_RITE_T11_ORDER")
if type(order) ~= "string" then emit(ID, "part", "attack", "err", "no_order") return end
local o, i, x, y = string.match(order, "^(-?%d+),(-?%d+),(-?%d+),(-?%d+)$")
if o == nil then emit(ID, "part", "attack", "err", "bad_order", "order", order) return end
o, i, x, y = tonumber(o), tonumber(i), tonumber(x), tonumber(y)
local u = unitOf(o, i)
if u == nil then emit(ID, "part", "attack", "owner", o, "unit", i, "err", "unit_not_found") return end
local params = {}
params[UnitOperationTypes.PARAM_X] = x
params[UnitOperationTypes.PARAM_Y] = y
if UnitOperationMoveModifiers ~= nil then
    params[UnitOperationTypes.PARAM_MODIFIERS] = UnitOperationMoveModifiers.ATTACK + UnitOperationMoveModifiers.MOVE_IGNORE_UNEXPLORED_DESTINATION
end
local okC, can, reason = pcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, params)
local canStart = okC and can == true
local req = "skipped"
if canStart then req = fcall(UnitManager.RequestOperation, u, UnitOperationTypes.MOVE_TO, params) end
local why = tostring(reason)
if type(reason) == "table" then
    local keys = {}
    for k, v in pairs(reason) do keys[#keys + 1] = tostring(k) .. "=" .. (type(v) == "table" and "#" .. #v or tostring(v)) end
    why = table.concat(keys, "/")
end
emit(ID, "part", "attack", "owner", o, "unit", i, "tx", x, "ty", y, "local", Game.GetLocalPlayer(), "moves", u:GetMovesRemaining(), "callOk", okC,
    "canStart", okC and tostring(can) or "ERR", "request", req, "reason", okC and why or "ERR")
