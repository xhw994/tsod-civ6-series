-- X10 / P7 Gameplay side, apostle conversion and the Discipline policy card against each monster faction (#74, impl-plan 4.4 X10, T37). State: GameCore_Tuner.
-- Status: run in game 2026-12-16.
-- Precondition: rite_x9_setup.lua ran in this game (the four groups and the Game properties TSODTL_RITE_*); the harness mod is enabled; the human stand-in is slot 0.
-- Run: bash mods/talronde-empire/tests/rite_harness/drive/x10_drive.sh does the whole sequence; one step by hand: set the command, then run the file
--   $T run GameCore_Tuner -e 'Game:SetProperty("TSODTL_RITE_X10_CMD", "prepare")' ; $T run GameCore_Tuner mods/talronde-empire/tests/probes/rite_x10_gp.lua --timeout 60
-- Commands (Game property TSODTL_RITE_X10_CMD):
--   prepare   gives the human CIVIC_CODE_OF_LAWS and POLICY_DISCIPLINE (SetCivic, UnlockPolicy, SetCivicCompletedThisTurn), builds one apostle per group next to the group unit,
--             gives it the promotion PROMOTION_HEATHEN_CONVERSION (UnitExperience:SetPromotion; falls back to UnitReligion:SetConvertsBarbarians), makes sure it has a charge,
--             registers listeners on Events.UnitCaptured / UnitAddedToMap / UnitRemovedFromMap (their rows say which event a conversion raises), and reads sim label=before.
--   sim       reads the preview of the human sentinel attacking each group unit, label=after (run it after rite_x10_ui.lua policy), and prints the Discipline delta per group.
--   result    reads what the conversion did (rite_x10_ui.lua convert ran before): owner of the unit on the group plot, the apostle's charges, deltas.
-- Judge (per group): dAttEff = aEff(after) - aEff(before) with aEff = COMBAT_STRENGTH + STRENGTH_MODIFIER of the attacking human sentinel. Discipline is +5 against barbarians
--   (MODIFIER_PLAYER_UNITS_ADJUST_BARBARIAN_COMBAT): dAttEff 5 = the bonus reaches this faction; 0 = it does not. netAfter is aEff - dEff with the card: plain barbarians read 5; the
--   group with the stand-in ability (a flat +5 on the defender) reads 0, the value of a unit the card does not touch. Conversion: ownerAfter = the human and charges one lower = the faction can be
--   converted; ownerAfter = the original owner = it cannot. A faction with dAttEff 0 (or dNet 0) and not converted is immune to both; whether the engine treats the exclusive
--   faction as barbarian is what the part=flags rows of rite_x9_ui.lua say. No data row is known that blocks the conversion of a barbarian owner: a converted barbarian group
--   needs a Lua answer (the part=ev rows say which event to listen to).
-- Output: TSODTL_PROBE rx10 part=prep / part=apostle / part=sim / part=delta / part=result / part=ev
--   part=apostle group=.. placed=.. promo=index|hash|none|err convertsBarb=.. charges=.. unit=.. x=.. y=.. adjacent=.. cleanSpot=.. (no other faction's unit next to the apostle)
--   Game property TSODTL_RITE_X10_ONLY (comma list of group names) limits prepare, sim and result to those groups.
--   part=sim label=before|after group=.. aCS=.. aMod=.. dCS=.. dMod=.. dmgToD=.. dmgToA=.. aEff=.. dEff=..
--   part=delta group=.. dAttEff=.. dDefEff=.. netBefore=.. netAfter=.. dmgToDChange=..   (net = attacker minus defender effective strength, before and after the card)
--   part=result group=.. ownerBefore=.. ownerAfter=.. unitsOnPlot=.. charges=.. apostleAlive=.. converted=..
--   part=ev event=UnitCaptured|UnitAddedToMap|UnitRemovedFromMap turn=.. args=..   (written by the listeners of prepare when the conversion fires them; the events of a conversion)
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
local ID = "rx10"
local cmd = prop("TSODTL_RITE_X10_CMD") or "prepare"
local function role(key) local v = prop(key) if type(v) ~= "number" or v < 0 or Players[v] == nil then return nil end return v end
local H = role("TSODTL_RITE_H")
local groupsProp = prop("TSODTL_RITE_GROUPS")
if H == nil or type(groupsProp) ~= "string" or groupsProp == "" then emit(ID, "part", "prep", "cmd", cmd, "err", "run_rite_x9_setup_first") return end

local onlyProp = prop("TSODTL_RITE_X10_ONLY")
local function groupNames()
    local out = {}
    for name in string.gmatch(groupsProp, "[^,]+") do
        if type(onlyProp) ~= "string" or onlyProp == "" or string.find("," .. onlyProp .. ",", "," .. name .. ",", 1, true) then out[#out + 1] = name end
    end
    return out
end
-- true when a unit other than the group unit and the human's own units stands on the plot or next to it (the conversion takes every adjacent barbarian)
local function foreignNear(q, gu)
    local plots = ring1(q)
    plots[#plots + 1] = q
    for _, r in ipairs(plots) do
        local okL, list = pcall(Units.GetUnitsInPlot, r)
        if okL and type(list) == "table" then
            for _, u in ipairs(list) do
                if u:GetOwner() ~= H and not (u:GetOwner() == gu:GetOwner() and u:GetID() == gu:GetID()) then return true end
            end
        end
    end
    return false
end
local function groupRec(name) return decode(prop("TSODTL_RITE_G_" .. name))[1] end
local function humanSentinel(name)
    for _, s in ipairs(decode(prop("TSODTL_RITE_S_" .. name))) do
        if s[1] == H then return unitOf(H, s[2]) end
    end
end
local function simRead(a, d)
    local ok, r = pcall(CombatManager.SimulateAttackVersus, a:GetComponentID(), d:GetComponentID())
    if not ok or type(r) ~= "table" then return nil end
    local att, def = r[CombatResultParameters.ATTACKER], r[CombatResultParameters.DEFENDER]
    local t = {
        aCS = att and att[CombatResultParameters.COMBAT_STRENGTH], aMod = att and att[CombatResultParameters.STRENGTH_MODIFIER],
        dCS = def and def[CombatResultParameters.COMBAT_STRENGTH], dMod = def and def[CombatResultParameters.STRENGTH_MODIFIER],
        dmgToD = def and def[CombatResultParameters.DAMAGE_TO], dmgToA = att and att[CombatResultParameters.DAMAGE_TO],
    }
    t.aEff = (t.aCS or 0) + (t.aMod or 0)
    t.dEff = (t.dCS or 0) + (t.dMod or 0)
    return t
end
local function readSim(label)
    for _, name in ipairs(groupNames()) do
        local rec = groupRec(name)
        local gu = rec and unitOf(rec[1], rec[2])
        local su = humanSentinel(name)
        if gu == nil or su == nil then
            emit(ID, "part", "sim", "label", label, "group", name, "err", gu == nil and "group_unit_gone" or "no_human_sentinel")
        else
            local t = simRead(su, gu)
            if t == nil then
                emit(ID, "part", "sim", "label", label, "group", name, "err", "simulate_failed")
            else
                emit(ID, "part", "sim", "label", label, "group", name, "aCS", t.aCS, "aMod", t.aMod, "dCS", t.dCS, "dMod", t.dMod, "dmgToD", t.dmgToD, "dmgToA", t.dmgToA,
                    "aEff", t.aEff, "dEff", t.dEff)
                setProp("TSODTL_RITE_SIM_" .. label .. "_" .. name, table.concat({ t.aEff, t.dEff, t.dmgToD or -1 }, ","))
            end
        end
    end
end

if cmd == "prepare" then
    local cul = Players[H]:GetCulture()
    local civicIdx = GameInfo.Civics["CIVIC_CODE_OF_LAWS"] and GameInfo.Civics["CIVIC_CODE_OF_LAWS"].Index
    local polRow = GameInfo.Policies["POLICY_DISCIPLINE"]
    local okC = civicIdx ~= nil and fcall(function() cul:SetCivic(civicIdx, true) end)
    local okU = polRow ~= nil and fcall(function() cul:UnlockPolicy(polRow.Index) end)
    local okT = fcall(function() cul:SetCivicCompletedThisTurn(true) end)
    emit(ID, "part", "prep", "cmd", cmd, "human", H, "civicIdx", civicIdx, "setCivic", okC, "policyIdx", polRow and polRow.Index, "unlock", okU, "completedThisTurn", okT,
        "hasCivic", civicIdx ~= nil and call(cul, "HasCivic", civicIdx), "unlocked", polRow ~= nil and call(cul, "IsPolicyUnlocked", polRow.Index), "slots", call(cul, "GetNumPolicySlots"))
    -- listeners: which event a conversion raises
    for _, spec in ipairs({ { "UnitCaptured", Events }, { "UnitAddedToMap", Events }, { "UnitRemovedFromMap", Events } }) do
        local name, tbl = spec[1], spec[2]
        local ev = tbl and tbl[name]
        if ev ~= nil and type(ev.Add) == "function" then
            local okA = pcall(function() ev.Add(function(...) emit(ID, "part", "ev", "event", name, "turn", Game.GetCurrentGameTurn(), "args", table.concat({ ... }, ",")) end) end)
            emit(ID, "part", "prep", "listener", name, "added", okA)
        else
            emit(ID, "part", "prep", "listener", name, "added", "missing")
        end
    end
    local promoRow = GameInfo.UnitPromotions["PROMOTION_HEATHEN_CONVERSION"]
    for _, name in ipairs(groupNames()) do
        local rec = groupRec(name)
        local gu = rec and unitOf(rec[1], rec[2])
        if gu == nil then
            emit(ID, "part", "apostle", "group", name, "placed", false, "err", "group_unit_gone")
        else
            local spot
            local clean = false
            for _, q in ipairs(freeRing(Map.GetPlot(gu:GetX(), gu:GetY()))) do
                if spot == nil then spot = q end
                if not foreignNear(q, gu) then spot = q clean = true break end
            end
            setProp("TSODTL_RITE_P_" .. name, gu:GetX() .. "," .. gu:GetY())
            local ap, err
            if spot ~= nil then ap, err = makeUnit(H, "UNIT_APOSTLE", spot) else err = "no_free_ring_plot" end
            if ap == nil then
                emit(ID, "part", "apostle", "group", name, "placed", false, "err", err)
            else
                local promo = "none"
                if promoRow ~= nil then
                    local exp = ap:GetExperience()
                    if fcall(function() exp:SetPromotion(promoRow.Index) end) then promo = "index"
                    elseif fcall(function() exp:SetPromotion(promoRow.Hash) end) then promo = "hash"
                    else promo = "err" end
                end
                local rel = ap:GetReligion()
                local conv = call(rel, "IsConvertsBarbarians")
                if conv ~= true then
                    fcall(function() rel:SetConvertsBarbarians(true) end)
                    promo = promo .. "+direct"
                    conv = call(rel, "IsConvertsBarbarians")
                end
                local charges = call(rel, "GetSpreadCharges")
                if type(charges) == "number" and charges < 1 then
                    fcall(function() rel:ChangeSpreadCharges(1) end)
                    charges = call(rel, "GetSpreadCharges")
                end
                setProp("TSODTL_RITE_A_" .. name, encode({ { H, ap:GetID(), ap:GetX(), ap:GetY() } }))
                emit(ID, "part", "apostle", "group", name, "placed", true, "promo", promo, "convertsBarb", conv, "charges", charges, "religion", call(rel, "GetReligionType"),
                    "unit", ap:GetID(), "x", ap:GetX(), "y", ap:GetY(), "adjacent", Map.GetPlotDistance(ap:GetX(), ap:GetY(), gu:GetX(), gu:GetY()) == 1, "cleanSpot", clean, "groupX", gu:GetX(), "groupY", gu:GetY())
            end
        end
    end
    readSim("before")
elseif cmd == "sim" then
    readSim("after")
    for _, name in ipairs(groupNames()) do
        local b, a = prop("TSODTL_RITE_SIM_before_" .. name), prop("TSODTL_RITE_SIM_after_" .. name)
        if type(b) == "string" and type(a) == "string" then
            local bA, bD, bDmg = string.match(b, "^(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)$")
            local aA, aD, aDmg = string.match(a, "^(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)$")
            if bA and aA then
                emit(ID, "part", "delta", "group", name, "dAttEff", tonumber(aA) - tonumber(bA), "dDefEff", tonumber(aD) - tonumber(bD),
                    "netBefore", tonumber(bA) - tonumber(bD), "netAfter", tonumber(aA) - tonumber(aD), "dmgToDChange", tonumber(aDmg) - tonumber(bDmg))
            end
        else
            emit(ID, "part", "delta", "group", name, "err", "missing_before_or_after")
        end
    end
elseif cmd == "result" then
    for _, name in ipairs(groupNames()) do
        local rec = groupRec(name)
        local ap = decode(prop("TSODTL_RITE_A_" .. name))[1]
        if rec ~= nil then
            local px, py = string.match(tostring(prop("TSODTL_RITE_P_" .. name)), "^(-?%d+),(-?%d+)$")
            local plot = px and Map.GetPlot(tonumber(px), tonumber(py)) or Map.GetPlot(rec[3], rec[4])
            local owners, n = {}, 0
            local okL, list = pcall(Units.GetUnitsInPlot, plot)
            if okL and type(list) == "table" then
                for _, u in ipairs(list) do owners[#owners + 1] = u:GetOwner() n = n + 1 end
            end
            local apu = ap and unitOf(ap[1], ap[2])
            local rel = apu and apu:GetReligion()
            local origAlive = unitOf(rec[1], rec[2]) ~= nil
            local ownerNow = owners[1]
            emit(ID, "part", "result", "group", name, "ownerBefore", rec[1], "ownerAfter", table.concat(owners, ","), "unitsOnPlot", n, "originalStillThere", origAlive,
                "apostleAlive", apu ~= nil, "charges", rel and call(rel, "GetSpreadCharges"), "converted", ownerNow ~= nil and ownerNow ~= rec[1] and ownerNow == H)
        end
    end
else
    emit(ID, "part", "prep", "cmd", cmd, "err", "unknown_command")
end
