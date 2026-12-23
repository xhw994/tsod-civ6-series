-- X9 dragon and stimulant strength by era (#73, impl-plan 2.7, T10 dragon side; named x9_cs_* here, not the monster faction probe X9 of #74).
-- State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: TSODTalrondeDragonProbe enabled, two or more major players alive (the probe makes them meet and go to war), land beside a free plot pair near
--   the first major's capital (the same search as p6_combat.lua). Needs no other probe; running it twice is harmless (every unit is removed again).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x9_cs_eras.lua --timeout 180
-- What it does: for each era step k = 0..6 it makes a dragon-type test unit (warrior row, Combat 20), attaches the era abilities ERA_1..ERA_k (their amounts are the
--   differences of the official baselines WARRIOR 20, SWORDSMAN 35, MAN_AT_ARMS 45, MUSKETMAN 55, LINE_INFANTRY 65, INFANTRY 75, MECHANIZED_INFANTRY 85) and one of
--   five strength modes, then reads CombatManager.SimulateAttackVersus against a fresh official baseline unit of the same step. Modes:
--   anchor (no delta), base (DELTA_BASE: MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH +8, shows in GetCombat), mod (DELTA_MOD: MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH +8,
--   shows only as STRENGTH_MODIFIER), stim (base + STIM +7) and stimmove (STIM alone: GetMaxMoves + 1).
-- Judge: every part=case row has csOk=true (effective attacker strength = baseline Combat + expected delta, defender base = its official Combat), dmgDiffD <= 1 and dmgDiffA <= 1 (F7 of balance-analysis.md:
--   damage = floor(30 exp(0.04 delta)), delta = attacker effective - defender effective, both effective = COMBAT_STRENGTH + STRENGTH_MODIFIER); part=summary bad=0.
--   part=era shows the two readings of the era (game era and player era; the drive prints both for the report); Game property TSODTL_X9_SETERA=n also moves the
--   attacker's player era to n for the run (part=era_set shows both eras apart, the old era comes back at the end). part=moves moveGain=1.
-- Output rows: TSODTL_PROBE x9cs part=era ... / part=case era=.. step=.. mode=.. aBase=.. aCS=.. aMod=.. dCS=.. dMod=.. delta=.. dmgToD=.. expD=.. dmgDiffD=..
--   dmgToA=.. expA=.. dmgDiffA=.. csOk=.. / part=moves ... / part=summary cases=.. bad=..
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

local ID = "x9cs"
local DRAGON = "UNIT_TSOD_TALRONDE_DRAGON_PROBE_DRAGON"
local AB = "ABILITY_TSOD_TALRONDE_DRAGON_PROBE_"
local BASELINES = { "UNIT_WARRIOR", "UNIT_SWORDSMAN", "UNIT_MAN_AT_ARMS", "UNIT_MUSKETMAN", "UNIT_LINE_INFANTRY", "UNIT_INFANTRY", "UNIT_MECHANIZED_INFANTRY" }
local DELTA, STIM = 8, 7   -- CS_DRAGON_DELTA and STIM_CS of balance-analysis 6

local majors = {}
for i = 0, 61 do
    local p = Players[i]
    if p ~= nil and p:IsAlive() and p:IsMajor() then majors[#majors + 1] = i end
end
if #majors < 2 then emit(ID, "part", "setup", "err", "need_two_majors") return end
local A, D = majors[1], majors[2]
local attackerPlayer, defenderPlayer = Players[A], Players[D]
pcall(function()
    attackerPlayer:GetDiplomacy():SetHasMet(D)
    defenderPlayer:GetDiplomacy():SetHasMet(A)
    attackerPlayer:GetDiplomacy():DeclareWarOn(D, WarTypes.SURPRISE_WAR, true)
end)
emit(ID, "part", "setup", "attacker", A, "defender", D, "atWar", call(attackerPlayer:GetDiplomacy(), "IsAtWarWith", D))

-- the two readings of the era (impl-plan 2.7): game era and the era of each player
local function eraName(i)
    local row = i ~= nil and GameInfo.Eras[i] or nil
    return row and row.EraType or "nil"
end
local gameEra = call(Game.GetEras(), "GetCurrentEra")
local eraA, eraD = call(attackerPlayer:GetEras(), "GetEra"), call(defenderPlayer:GetEras(), "GetEra")
emit(ID, "part", "era", "turn", Game.GetCurrentGameTurn(), "gameEra", gameEra, "gameEraType", eraName(gameEra), "playerEraA", eraA, "playerEraAType", eraName(eraA),
    "playerEraD", eraD, "playerEraDType", eraName(eraD), "same", gameEra == eraA)
for row in GameInfo.Eras() do
    emit(ID, "part", "eras", "index", row.Index, "type", row.EraType)
end
-- optional: Game property TSODTL_X9_SETERA = n moves the attacker's own era to n (PlayerEras:SetEra, Gameplay) and reads both eras again, to show the player
-- era and the game era come apart; the previous era is restored at the end of the run
local okE, setEra = pcall(function() return Game:GetProperty("TSODTL_X9_SETERA") end)
if not okE then setEra = nil end
if type(setEra) == "number" and type(eraA) == "number" then
    local ok, err = pcall(function() attackerPlayer:GetEras():SetEra(setEra) end)
    emit(ID, "part", "era_set", "call", ok and "ok" or "ERR", "err", ok and "none" or tostring(err):sub(1, 60), "gameEra", call(Game.GetEras(), "GetCurrentEra"),
        "playerEraA", call(attackerPlayer:GetEras(), "GetEra"), "wanted", setEra)
end

local function landPair()
    local cap = attackerPlayer:GetCities():GetCapitalCity()
    local x0, y0 = 0, 0
    if cap ~= nil then x0, y0 = cap:GetX(), cap:GetY() end
    for r = 2, 5 do
        for _, p in ipairs(Map.GetNeighborPlots(x0, y0, r)) do
            if not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and p:GetOwner() == -1 and not p:IsCity() and p:GetUnitCount() == 0 then
                for _, q in ipairs(Map.GetNeighborPlots(p:GetX(), p:GetY(), 1)) do
                    if not q:IsWater() and not q:IsMountain() and not q:IsImpassable() and q:GetOwner() == -1 and q:GetUnitCount() == 0 then return p, q end
                end
            end
        end
    end
end
local pa, pd = landPair()
if pa == nil then emit(ID, "part", "setup", "err", "no_land_pair") return end

local function make(player, unitType, plot)
    local u = UnitManager.InitUnit(player, unitType, plot:GetX(), plot:GetY())
    if u ~= nil and u:GetX() == plot:GetX() and u:GetY() == plot:GetY() then return u end
    if u ~= nil then UnitManager.Kill(u) end
end
local function setAbility(u, name, n)
    local ab = u:GetAbility()
    local have = ab:GetAbilityCount(name)
    if have ~= n then ab:ChangeAbilityCount(name, n - have) end
end
local function read(a, d)
    local ok, r = pcall(CombatManager.SimulateAttackVersus, a:GetComponentID(), d:GetComponentID())
    if not ok or type(r) ~= "table" then return nil end
    local att, def = r[CombatResultParameters.ATTACKER], r[CombatResultParameters.DEFENDER]
    if att == nil or def == nil then return nil end
    return { aCS = att[CombatResultParameters.COMBAT_STRENGTH], aMod = att[CombatResultParameters.STRENGTH_MODIFIER] or 0,
        dCS = def[CombatResultParameters.COMBAT_STRENGTH], dMod = def[CombatResultParameters.STRENGTH_MODIFIER] or 0,
        dmgToD = def[CombatResultParameters.DAMAGE_TO], dmgToA = att[CombatResultParameters.DAMAGE_TO] }
end

local MODES = {
    { "anchor", {}, 0, 0 },
    { "base", { "DELTA_BASE" }, DELTA, 0 },
    { "mod", { "DELTA_MOD" }, 0, DELTA },
    { "stim", { "DELTA_BASE", "STIM" }, DELTA, STIM },
}
local cases, bad = 0, 0
local bg = 0  -- leader-side modifier already present in the anchor read (for example Roosevelt on his home continent), not part of the dragon delta
for step = 0, #BASELINES - 1 do
    local baseRow = GameInfo.Units[BASELINES[step + 1]]
    for _, m in ipairs(MODES) do
        local a, d = make(A, DRAGON, pa), make(D, BASELINES[step + 1], pd)
        if a == nil or d == nil then
            emit(ID, "part", "case", "step", step, "mode", m[1], "err", "unit_not_placed")
            bad = bad + 1
            if a ~= nil then UnitManager.Kill(a) end
            if d ~= nil then UnitManager.Kill(d) end
        else
            for k = 1, step do setAbility(a, AB .. "ERA_" .. k, 1) end
            for _, name in ipairs(m[2]) do setAbility(a, AB .. name, 1) end
            local r = read(a, d)
            if r == nil then
                emit(ID, "part", "case", "step", step, "mode", m[1], "err", "simulate_failed")
                bad = bad + 1
            else
                local aEff, dEff = r.aCS + r.aMod, r.dCS + r.dMod  -- terrain shows in dMod; F7 uses both
                local delta = aEff - dEff
                local expD, expA = math.floor(30 * math.exp(0.04 * delta)), math.floor(30 * math.exp(-0.04 * delta))
                if m[1] == "anchor" then bg = r.aMod end
                local wantEff = baseRow.Combat + bg + DELTA * (m[1] == "anchor" and 0 or 1) + (m[1] == "stim" and STIM or 0)
                local csOk = aEff == wantEff and r.dCS == baseRow.Combat
                local diffD, diffA = math.abs((r.dmgToD or -99) - expD), math.abs((r.dmgToA or -99) - expA)
                local good = csOk and diffD <= 1 and diffA <= 1
                if not good then bad = bad + 1 end
                cases = cases + 1
                emit(ID, "part", "case", "step", step, "era", baseRow.UnitType:gsub("^UNIT_", ""), "mode", m[1], "aBase", a:GetCombat(), "aCS", r.aCS, "aMod", r.aMod, "bg", bg,
                    "dCS", r.dCS, "dMod", r.dMod, "want", wantEff, "delta", delta, "dmgToD", r.dmgToD, "expD", expD, "dmgDiffD", diffD, "dmgToA", r.dmgToA,
                    "expA", expA, "dmgDiffA", diffA, "csOk", csOk, "good", good)
            end
            UnitManager.Kill(a)
            UnitManager.Kill(d)
        end
    end
end

-- the stimulant move: one more movement point than the unit without it
local u = make(A, DRAGON, pa)
if u ~= nil then
    local before = u:GetMaxMoves()
    setAbility(u, AB .. "STIM", 1)
    local after = u:GetMaxMoves()
    emit(ID, "part", "moves", "before", before, "after", after, "moveGain", after - before, "good", after - before == 1)
    if after - before ~= 1 then bad = bad + 1 end
    UnitManager.Kill(u)
end
if type(setEra) == "number" and type(eraA) == "number" then pcall(function() attackerPlayer:GetEras():SetEra(eraA) end) end
emit(ID, "part", "summary", "cases", cases, "bad", bad)
