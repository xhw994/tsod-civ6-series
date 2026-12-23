-- X10 / P7 InGame side, Discipline policy slot and apostle conversion requests (#74, impl-plan 4.4 X10, T37). State: InGame. Status: probe, run in game 2026-12-16.
-- Precondition: rite_x10_gp.lua prepare ran in this game (apostles next to the group units, Discipline unlocked); the local player is the human stand-in (slot 0).
-- Run: bash mods/talronde-empire/tests/rite_harness/drive/x10_drive.sh does the whole sequence; one step by hand: set the command in the Gameplay state, then run the file in InGame
--   $T run GameCore_Tuner -e 'Game:SetProperty("TSODTL_RITE_X10_CMD", "policy")' ; $T run InGame mods/talronde-empire/tests/probes/rite_x10_ui.lua --timeout 30
-- Commands (Game property TSODTL_RITE_X10_CMD, read through Game.GetProperty):
--   policy    reads the policy slots of the human (GetNumPolicySlots, GetSlotType through GameInfo.GovernmentSlots, GetSlotPolicy, CanSlotPolicy), then puts POLICY_DISCIPLINE into
--             the first SLOT_MILITARY slot with PlayerCulture:RequestPolicyChanges(clearList, addList) and, when that leaves it inactive, RequestEnactPolicy;
--             reads IsPolicyActive afterwards (Gameplay applies the request a moment later: run rite_x10_gp.lua sim a few seconds after).
--   convert   for every group: CanStartOperation(apostle, UNITOPERATION_CONVERT_BARBARIANS) and, when it can start, RequestOperation. The operation has no target parameter
--             (it converts the barbarians next to the apostle). Also prints the apostle's operation list when the call is available.
-- Judge: policy active=true after the request (slot filled); convert canStart=true for the barbarian groups and false for the free-city and exclusive groups = the
--   operation only sees barbarian owners. canStart=false for a barbarian group with a charge and the promotion means the conversion needs something else (a religion,
--   a camp); the row carries reason when the engine gives one. Whether the unit changed hands is read by rite_x10_gp.lua result.
-- Output: TSODTL_PROBE rx10ui part=slots / part=policy / part=convert
--   part=slots slot=.. type=.. policy=..
--   part=policy slotUsed=.. canSlot=.. request=.. active=..
--   part=convert group=.. apostle=.. canStart=.. request=.. reason=..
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
local ID = "rx10ui"
local cmd = prop("TSODTL_RITE_X10_CMD") or "policy"
local function role(key) local v = prop(key) if type(v) ~= "number" or v < 0 or Players[v] == nil then return nil end return v end
local H = role("TSODTL_RITE_H")
if H == nil then emit(ID, "part", "policy", "cmd", cmd, "err", "run_rite_x9_setup_first") return end

if cmd == "policy" then
    local cul = Players[H]:GetCulture()
    local polRow = GameInfo.Policies["POLICY_DISCIPLINE"]
    if polRow == nil then emit(ID, "part", "policy", "err", "no_policy_row") return end
    local hash = polRow.Hash
    local nSlots = call(cul, "GetNumPolicySlots")
    local militarySlot
    if type(nSlots) == "number" then
        for i = 0, nSlots - 1 do
            local st = call(cul, "GetSlotType", i)
            local row = type(st) == "number" and GameInfo.GovernmentSlots[st]
            local typeName = row and row.GovernmentSlotType or tostring(st)
            local cur = call(cul, "GetSlotPolicy", i)
            emit(ID, "part", "slots", "slot", i, "type", typeName, "policy", cur)
            if militarySlot == nil and typeName == "SLOT_MILITARY" then militarySlot = i end
        end
    end
    if militarySlot == nil then emit(ID, "part", "policy", "err", "no_military_slot", "slots", nSlots) return end
    local canSlot = call(cul, "CanSlotPolicy", hash, militarySlot)
    local clearList, addList = {}, {}
    addList[militarySlot] = hash
    local okReq = fcall(function() cul:RequestPolicyChanges(clearList, addList) end)
    local active = call(cul, "IsPolicyActive", polRow.Index)
    local okEnact = "not_needed"
    if active ~= true then
        okEnact = fcall(function() cul:RequestEnactPolicy(hash, militarySlot) end)
        active = call(cul, "IsPolicyActive", polRow.Index)
    end
    emit(ID, "part", "policy", "slotUsed", militarySlot, "canSlot", canSlot, "request", okReq, "enact", okEnact, "active", active,
        "slotNow", call(cul, "GetSlotPolicy", militarySlot), "wantedHash", hash)
elseif cmd == "convert" then
    local groupsProp = prop("TSODTL_RITE_GROUPS")
    if type(groupsProp) ~= "string" then emit(ID, "part", "convert", "err", "no_groups") return end
    local opRow = GameInfo.UnitOperations["UNITOPERATION_CONVERT_BARBARIANS"]
    local opHash = opRow and opRow.Hash
    if opHash == nil then emit(ID, "part", "convert", "err", "no_operation_row") return end
    local only = prop("TSODTL_RITE_X10_ONLY")
    for name in string.gmatch(groupsProp, "[^,]+") do
      if type(only) ~= "string" or only == "" or string.find("," .. only .. ",", "," .. name .. ",", 1, true) then
        local ap = decode(prop("TSODTL_RITE_A_" .. name))[1]
        local apu = ap and unitOf(ap[1], ap[2])
        if apu == nil then
            emit(ID, "part", "convert", "group", name, "err", "no_apostle")
        else
            local okC, can, reason = pcall(UnitManager.CanStartOperation, apu, opHash, nil, {})
            local canStart = okC and can == true
            local req = "skipped"
            if canStart then req = fcall(UnitManager.RequestOperation, apu, opHash, {}) end
            local why = tostring(reason)
            if type(reason) == "table" then
                local keys = {}
                for k, v in pairs(reason) do keys[#keys + 1] = tostring(k) .. "=" .. (type(v) == "table" and "#" .. #v or tostring(v)) end
                why = table.concat(keys, "/")
            end
            emit(ID, "part", "convert", "group", name, "apostle", apu:GetID(), "x", apu:GetX(), "y", apu:GetY(), "callOk", okC, "canStart", okC and tostring(can) or "ERR",
                "reason", okC and why or "ERR", "request", req, "moves", apu:GetMovesRemaining())
        end
      end
    end
else
    emit(ID, "part", "policy", "cmd", cmd, "err", "unknown_command")
end
