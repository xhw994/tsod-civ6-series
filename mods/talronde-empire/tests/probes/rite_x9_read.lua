-- X9 read, monster faction (#74, impl-plan 4.4 X9, T37): hostility table of every test group against every other player. State: GameCore_Tuner.
-- Status: probe, run in game 2026-12-16.
-- Precondition: rite_x9_setup.lua ran in this game (Game properties TSODTL_RITE_*). Run it again after some turns to see whether the picture is stable; the label
--   (Game property TSODTL_RITE_LABEL, default t0) tells the readings apart.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/rite_x9_read.lua --timeout 60
-- For every group and every other player t (human, other major, exclusive stand-in, first city-state) it reads, in Gameplay:
--   war      IsAtWarWith in both directions                       peace    CanMakePeaceWith in both directions (false = peace is not possible)
--   met      HasMet in both directions                            canWar   t:CanDeclareWarOn(group owner)
--   change   count of CombatManager.IsAttackChangeWarState for t's sentinel against the group unit (0 = the attack needs no declaration of war)
--   canAtk   CombatManager.CanAttackTarget(sentinel, group unit, combat type of the simulated attack)         sim  CombatManager.SimulateAttackVersus works
-- Judge (T37, per group, part=verdict): hostileAll=true (war both ways with every player), noPeaceAll=true (no CanMakePeaceWith), attackableAll=true (every
--   sentinel can attack: change=0, or change>0 with canWar=true), and the same three flags unchanged at a later label. unknown>0 means a call was not available.
--   The faction that holds all three flags for human, other major, exclusive stand-in and city-state, and still holds them after several turns, qualifies.
-- Output: TSODTL_PROBE rx9 part=unit / part=pair / part=verdict / part=read
--   part=unit label=.. group=.. who=group|sentinel owner=.. alive=.. x=.. y=.. dmg=.. moved=..
--   part=pair label=.. group=.. owner=.. target=.. role=human|other|exclusive|minor war=a/b peace=a/b met=a/b canWar=.. change=.. canAtk=.. sim=.. dmgToGroup=.. dmgToSentinel=..
--   part=verdict label=.. group=.. hostileAll=.. noPeaceAll=.. attackableAll=.. attackNowAll=.. unknown=.. pairs=..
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
local ID = "rx9"
local label = prop("TSODTL_RITE_LABEL") or "t0"
local function role(key) local v = prop(key) if type(v) ~= "number" or v < 0 or Players[v] == nil then return nil end return v end
local H, O, E, M = role("TSODTL_RITE_H"), role("TSODTL_RITE_O"), role("TSODTL_RITE_E"), role("TSODTL_RITE_M")
local groupsProp = prop("TSODTL_RITE_GROUPS")
if H == nil or type(groupsProp) ~= "string" or groupsProp == "" then emit(ID, "part", "read", "label", label, "err", "run_rite_x9_setup_first") return end

local targets = {}
for _, t in ipairs({ { H, "human" }, { O, "other" }, { E, "exclusive" }, { M, "minor" } }) do
    if t[1] ~= nil then targets[#targets + 1] = t end
end

local function count(r)
    if type(r) ~= "table" then return nil end
    local n = 0
    for _ in pairs(r) do n = n + 1 end
    return n
end
local function boolOf(v) if v == true or v == false then return v end return nil end

local unknownAll = 0
for name in string.gmatch(groupsProp, "[^,]+") do
    local rec = decode(prop("TSODTL_RITE_G_" .. name))[1]
    local sentinels = decode(prop("TSODTL_RITE_S_" .. name))
    if rec ~= nil then
        local owner = rec[1]
        local gu = unitOf(owner, rec[2])
        emit(ID, "part", "unit", "label", label, "group", name, "who", "group", "owner", owner, "alive", gu ~= nil,
            "x", gu and gu:GetX(), "y", gu and gu:GetY(), "dmg", gu and gu:GetDamage(), "moved", gu ~= nil and (gu:GetX() ~= rec[3] or gu:GetY() ~= rec[4]))
        local sentByOwner = {}
        for _, s in ipairs(sentinels) do
            local su = unitOf(s[1], s[2])
            sentByOwner[s[1]] = su
            emit(ID, "part", "unit", "label", label, "group", name, "who", "sentinel", "owner", s[1], "alive", su ~= nil,
                "x", su and su:GetX(), "y", su and su:GetY(), "dmg", su and su:GetDamage(), "moved", su ~= nil and (su:GetX() ~= s[3] or su:GetY() ~= s[4]))
        end
        local pairsN, unknown = 0, 0
        local hostile, noPeace, attackable, attackNow = true, true, true, true
        for _, t in ipairs(targets) do
            local tid = t[1]
            if tid ~= owner and Players[owner] ~= nil then
                local d1, d2 = Players[owner]:GetDiplomacy(), Players[tid]:GetDiplomacy()
                local war1, war2 = boolOf(call(d1, "IsAtWarWith", tid)), boolOf(call(d2, "IsAtWarWith", owner))
                local peace1, peace2 = boolOf(call(d1, "CanMakePeaceWith", tid)), boolOf(call(d2, "CanMakePeaceWith", owner))
                local met1, met2 = boolOf(call(d1, "HasMet", tid)), boolOf(call(d2, "HasMet", owner))
                local canWar = boolOf(call(d2, "CanDeclareWarOn", owner))
                local change, canAtk, sim, dmgG, dmgS
                local su = sentByOwner[tid]
                if gu ~= nil and su ~= nil then
                    local okC, res = fcall(CombatManager.IsAttackChangeWarState, su:GetComponentID(), gu:GetX(), gu:GetY())
                    if okC then change = count(res) or 0 end
                    local okS, sr = fcall(CombatManager.SimulateAttackVersus, su:GetComponentID(), gu:GetComponentID())
                    sim = okS and type(sr) == "table"
                    if sim then
                        local att, def = sr[CombatResultParameters.ATTACKER], sr[CombatResultParameters.DEFENDER]
                        dmgG = def and def[CombatResultParameters.DAMAGE_TO]
                        dmgS = att and att[CombatResultParameters.DAMAGE_TO]
                        local okA, can = fcall(CombatManager.CanAttackTarget, su:GetComponentID(), gu:GetComponentID(), sr[CombatResultParameters.COMBAT_TYPE])
                        if okA then canAtk = boolOf(can) end
                    end
                end
                emit(ID, "part", "pair", "label", label, "group", name, "owner", owner, "target", tid, "role", t[2], "war", tostring(war1) .. "/" .. tostring(war2),
                    "peace", tostring(peace1) .. "/" .. tostring(peace2), "met", tostring(met1) .. "/" .. tostring(met2), "canWar", canWar, "change", change,
                    "canAtk", canAtk, "sim", sim, "dmgToGroup", dmgG, "dmgToSentinel", dmgS)
                pairsN = pairsN + 1
                if war1 == nil or war2 == nil or peace1 == nil or peace2 == nil or change == nil then unknown = unknown + 1 end
                if war1 == false or war2 == false then hostile = false end
                if peace1 == true or peace2 == true then noPeace = false end
                if change ~= nil then
                    if change > 0 then attackNow = false end
                    if change > 0 and canWar ~= true then attackable = false end
                end
            end
        end
        unknownAll = unknownAll + unknown
        emit(ID, "part", "verdict", "label", label, "group", name, "hostileAll", hostile, "noPeaceAll", noPeace, "attackableAll", attackable, "attackNowAll", attackNow,
            "unknown", unknown, "pairs", pairsN)
    else
        emit(ID, "part", "verdict", "label", label, "group", name, "err", "no_group_record")
    end
end
emit(ID, "part", "read", "label", label, "turn", Game.GetCurrentGameTurn(), "unknown", unknownAll)
