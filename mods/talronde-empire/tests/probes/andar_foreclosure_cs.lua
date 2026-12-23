-- T42 / X11 support: what the +5 strength of the Full Recovery ability does in the engine, and whether it can be tied to the debtor.
-- Puts three warriors on the map (Andar's stand-in A, the debtor D, a third player T), then for each ability variant reads the simulated attack of A on D and of A on T
-- (CombatManager.SimulateAttackVersus: COMBAT_STRENGTH + STRENGTH_MODIFIER of both sides), once with A standing on its own land and once with A standing on land of D.
-- State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: three players alive (the local player, the debtor, a third major or a city-state), capitals founded (x0_found_capitals.lua), the harness mod enabled.
--   For the shipped ability (ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE) also the shipped mod; the probe skips a variant whose ability is not in GameInfo.
-- Game properties: TSODTL_ANDAR_A (default local), TSODTL_ANDAR_D (default the first other major), TSODTL_ANDAR_T (default the next major, else the first city-state),
--   TSODTL_ANDAR_WAR 1 = A declares war on D and T first (cannot be undone; default 0: the simulation is tried at peace), TSODTL_ANDAR_CLEAN 1 = only remove the test units.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_foreclosure_cs.lua --timeout 60
-- Judge: part=cs rows for case=own: ability=none gives the base strength; ability=PROBE_CS (and FORECLOSURE) give base+5 against D and also against T - the bonus is not tied to
--   the debtor, which is the known limit of the data layer (the report names it). ability=PROBE_CS_ENEMY gives +5 only while A stands in land of a player at war with it:
--   in case=enemy it is base+5 against D (the war must be on, TSODTL_ANDAR_WAR=1), in case=own base. part=verdict: addsVsDebtor, addsVsThird (both true for the plain ability), enemyOnlyInEnemyLand.
--   simulated=false means CombatManager.SimulateAttackVersus is not available for this pair at peace: rerun with TSODTL_ANDAR_WAR=1.
-- Output: TSODTL_PROBE acs part=setup|cs|verdict ... (fields in each line)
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

local ID = "acs"
local MARK = "TSODTL_ANDAR_UNIT"
local WARRIOR = "UNIT_WARRIOR"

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
local function makeUnit(pid, plot)
    local ok, u = pcall(UnitManager.InitUnit, pid, WARRIOR, plot:GetX(), plot:GetY())
    if not ok or u == nil then return nil end
    if u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY() then pcall(UnitManager.Kill, u) return nil end
    pcall(function() u:SetProperty(MARK, 1) end)
    return u
end
local function cleanup()
    local list = {}
    local ok, all = pcall(PlayerManager.GetAliveIDs)
    local ids = (ok and type(all) == "table") and all or {}
    for _, pid in ipairs(ids) do
        local p = Players[pid]
        if p ~= nil then
            for _, u in p:GetUnits():Members() do
                if u:GetProperty(MARK) ~= nil then list[#list + 1] = u end
            end
        end
    end
    for _, u in ipairs(list) do pcall(UnitManager.Kill, u) end
    return #list
end

if prop("TSODTL_ANDAR_CLEAN") == 1 then emit(ID, "part", "setup", "removed", cleanup()) return end
cleanup()

-- players
local A = prop("TSODTL_ANDAR_A") or Game.GetLocalPlayer()
local okM, majors = pcall(PlayerManager.GetAliveMajorIDs)
majors = (okM and type(majors) == "table") and majors or {}
local D, T = prop("TSODTL_ANDAR_D"), prop("TSODTL_ANDAR_T")
if D == nil then for _, i in ipairs(majors) do if i ~= A then D = i break end end end
if T == nil then for _, i in ipairs(majors) do if i ~= A and i ~= D then T = i break end end end
if T == nil then
    local okC, minors = pcall(PlayerManager.GetAliveMinorIDs)
    if okC and type(minors) == "table" then T = minors[1] end
end
if A == nil or D == nil or T == nil then emit(ID, "part", "setup", "err", "need_three_players", "A", A, "D", D, "T", T) return end
if prop("TSODTL_ANDAR_WAR") == 1 then
    for _, other in ipairs({ D, T }) do
        local ok, err = pcall(function() Players[A]:GetDiplomacy():DeclareWarOn(other, WarTypes.FORMAL_WAR, true) end)
        emit(ID, "part", "setup", "war_on", other, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
    end
end

-- places: case own = three free plots in a row around A's capital; case enemy = the same around a plot owned by D
local function spotsAround(centerPlot, owner)
    for r = 1, 5 do
        for _, p in ipairs(Map.GetNeighborPlots(centerPlot:GetX(), centerPlot:GetY(), r)) do
            if landOK(p) and (owner == nil or p:GetOwner() == owner) then
                local free = {}
                for _, q in ipairs(ring1(p)) do if landOK(q) then free[#free + 1] = q end end
                if #free >= 2 then return { p, free[1], free[2] } end
            end
        end
    end
end
local capA = Players[A]:GetCities():GetCapitalCity()
local capD = Players[D]:GetCities():GetCapitalCity()
if capA == nil or capD == nil then emit(ID, "part", "setup", "err", "no_capital") return end
local own = spotsAround(Map.GetPlot(capA:GetX(), capA:GetY()), A)
local enemy = spotsAround(Map.GetPlot(capD:GetX(), capD:GetY()), D)
emit(ID, "part", "setup", "A", A, "D", D, "T", T, "own", own ~= nil, "enemy", enemy ~= nil, "war", Players[A]:GetDiplomacy():IsAtWarWith(D))
if own == nil and enemy == nil then return end

local VARIANTS = {
    { "none", nil },
    { "PROBE_CS", "ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS" },
    { "PROBE_CS_ENEMY", "ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY" },
    { "FORECLOSURE", "ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE" },
}
local function setAbility(u, name, n)
    local ab = u:GetAbility()
    local have = ab:GetAbilityCount(name) or 0
    if have ~= n then ab:ChangeAbilityCount(name, n - have) end
end
local function sim(a, d)
    local ok, r = pcall(CombatManager.SimulateAttackVersus, a:GetComponentID(), d:GetComponentID())
    if not ok or type(r) ~= "table" then return nil, tostring(r):sub(1, 60) end
    local att, def = r[CombatResultParameters.ATTACKER], r[CombatResultParameters.DEFENDER]
    return { aEff = (att[CombatResultParameters.COMBAT_STRENGTH] or 0) + (att[CombatResultParameters.STRENGTH_MODIFIER] or 0),
        dEff = (def[CombatResultParameters.COMBAT_STRENGTH] or 0) + (def[CombatResultParameters.STRENGTH_MODIFIER] or 0),
        toD = def[CombatResultParameters.DAMAGE_TO], toA = att[CombatResultParameters.DAMAGE_TO] }
end

local base = {}      -- base[case .. target] = aEff without ability
local plain = {}     -- plain[case .. target] = aEff with the plain probe ability
local enemyOnly = {} -- enemyOnly[case .. target] = aEff with the enemy-land ability
for _, case in ipairs({ { "own", own }, { "enemy", enemy } }) do
    local name, spots = case[1], case[2]
    if spots ~= nil then
        local a, d, t = makeUnit(A, spots[1]), makeUnit(D, spots[2]), makeUnit(T, spots[3])
        if a == nil or d == nil or t == nil then
            emit(ID, "part", "cs", "case", name, "err", "units_not_placed", "a", a ~= nil, "d", d ~= nil, "t", t ~= nil)
        else
            for _, v in ipairs(VARIANTS) do
                local label, ability = v[1], v[2]
                if ability == nil or GameInfo.UnitAbilities[ability] ~= nil then
                    local okAb = true
                    if ability ~= nil then okAb = pcall(setAbility, a, ability, 1) end
                    for _, target in ipairs({ { "debtor", d }, { "third", t } }) do
                        local r, err = sim(a, target[2])
                        if r == nil then
                            emit(ID, "part", "cs", "case", name, "ability", label, "target", target[1], "simulated", false, "setOk", okAb, "err", err)
                        else
                            emit(ID, "part", "cs", "case", name, "ability", label, "target", target[1], "simulated", true, "setOk", okAb, "aEff", r.aEff, "dEff", r.dEff,
                                "dmgToTarget", r.toD, "dmgToA", r.toA, "abilityCount", ability ~= nil and call(a:GetAbility(), "GetAbilityCount", ability) or 0)
                            local key = name .. target[1]
                            if label == "none" then base[key] = r.aEff
                            elseif label == "PROBE_CS" then plain[key] = r.aEff
                            elseif label == "PROBE_CS_ENEMY" then enemyOnly[key] = r.aEff end
                        end
                    end
                    if ability ~= nil and okAb then pcall(setAbility, a, ability, 0) end
                else
                    emit(ID, "part", "cs", "case", name, "ability", label, "skipped", "not_in_database")
                end
            end
        end
    end
end
local function adds(tbl, key) return tbl[key] ~= nil and base[key] ~= nil and tbl[key] - base[key] == 5 end
emit(ID, "part", "verdict", "addsVsDebtor", adds(plain, "owndebtor") or adds(plain, "enemydebtor"),
    "addsVsThird", adds(plain, "ownthird") or adds(plain, "enemythird"),
    "enemyOnlyInEnemyLand", (enemyOnly["owndebtor"] ~= nil and base["owndebtor"] ~= nil and enemyOnly["owndebtor"] == base["owndebtor"]) and adds(enemyOnly, "enemydebtor"),
    "note", "plain_ability_is_not_tied_to_the_debtor_when_addsVsThird_is_true")
