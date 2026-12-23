-- T11 model mode, wave pacing and army size (#74, impl-plan 5.2 T11, balance-analysis 5.2 and 6): the encounter of D dragons against the waves and the Boss, played RUNS times.
-- State: GameCore_Tuner. Status: probe, run in game 2026-12-16. Runs in seconds.
-- Strengths are read from the engine (CombatManager.SimulateAttackVersus on real test units of the harness: dragon, monster, Boss, dragon with the stimulant ability);
-- the encounter itself follows tools/balance_model.py fight() turn by turn with the engine damage formula (COMBAT_BASE_DAMAGE + U{0..COMBAT_MAX_EXTRA_DAMAGE}, times
-- exp(COMBAT_POWER_SCALING * strength difference), wound penalty COMBAT_WOUNDED_DAMAGE_MULTIPLIER, all read from GameInfo.GlobalParameters) and Game.GetRandNum for the
-- damage rolls. rite_t11_step.lua plays the same encounter with real engine attacks.
-- Precondition: a running game with the harness mod enabled and two major players alive (slot 0 owns the dragons, the next major owns the monsters); any turn.
-- Parameters (Game properties, set with $T run GameCore_Tuner -e 'Game:SetProperty("NAME", value)'; the defaults are the balance-analysis values):
--   TSODTL_RITE_T11_RUNS 20   runs per army size          TSODTL_RITE_T11_DRAGONS "4,5,6,7,8"   army sizes (comma separated string)
--   TSODTL_RITE_T11_STIM "boss"   stimulant: boss (injected when the Boss appears), start (at turn 0), none
--   TSODTL_RITE_T11_WAVE_INTERVAL 2, _WAVE_COUNT 4, _WAVE_SIZE 2, _BOSS_PHASES 2, _BOSS_HEAL 10, _STIM_TURNS 3, _STIM_COOLDOWN 10, _READY_HP 35, _REST_HEAL 15, _MAX_TURNS 80
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/rite_t11_model.lua --timeout 120
-- Judge (part=verdict): the D_min row (default 6) has winRate >= 0.9 = T11 passes in model mode; the engine strengths part=cs match the expected (dragon 28, stimulant 35, monster 20,
--   Boss 39 in the ancient era) and every part=duel inRange=true. part=result rows list the targets of balance-analysis (win probability 120 trials, median turns, mean dragons lost):
--   4 dragons 0.0, 5: 0.85 (10, 3.74), 6: 1.0 (9, 1.38), 7: 1.0 (9, 1.17), 8: 1.0 (8, 0.52). With 20 runs the win rate moves in steps of 0.05; compare within two standard errors (band).
-- Time per run: the loop takes some milliseconds per run; the whole command takes a few seconds (elapsedSec in part=done when os.clock exists).
-- Output: TSODTL_PROBE rt11 part=params / part=cs / part=duel / part=result / part=verdict / part=done
--   part=cs what=dragon|dragon_stim|monster|boss eff=.. expected=..
--   part=duel pair=dragon_v_monster|boss_v_dragon|... aEff=.. dEff=.. simDmgToD=.. simDmgToA=.. minF7=.. maxF7=.. inRange=..
--   part=result dragons=.. runs=.. wins=.. winRate=.. medianTurns=.. meanLost=.. target=.. targetMedian=.. targetLost=.. band=.. inBand=..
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
local ID = "rt11"
local P = "TSODTL_RITE_T11_"
local function num(key, default) local v = prop(P .. key) if type(v) == "number" then return v end return default end
local RUNS = math.floor(num("RUNS", 20))
local STIM = prop(P .. "STIM") or "boss"
local DRAGON_LIST = prop(P .. "DRAGONS") or "4,5,6,7,8"
local WI, WC, WS = num("WAVE_INTERVAL", 2), num("WAVE_COUNT", 4), num("WAVE_SIZE", 2)
local PHASES, BOSS_HEAL = num("BOSS_PHASES", 2), num("BOSS_HEAL", 10)
local STIM_TURNS, STIM_COOL = num("STIM_TURNS", 3), num("STIM_COOLDOWN", 10)
local READY_HP, REST_HEAL, MAX_TURNS = num("READY_HP", 35), num("REST_HEAL", 15), num("MAX_TURNS", 80)
local DRAGON, MONSTER, BOSS = "UNIT_TSOD_TALRONDE_RITE_PROBE_DRAGON", "UNIT_TSOD_TALRONDE_RITE_PROBE_MONSTER", "UNIT_TSOD_TALRONDE_RITE_PROBE_BOSS"
local STIM_AB = "ABILITY_TSOD_TALRONDE_RITE_PROBE_STIM"
-- balance-analysis results.by_n (stimulant at the Boss, 120 trials): dragons -> win probability, median turns, mean lost
local TARGET = { [4] = { 0.0, nil, 4.0 }, [5] = { 0.85, 10, 3.7417 }, [6] = { 1.0, 9, 1.375 }, [7] = { 1.0, 9, 1.1667 }, [8] = { 1.0, 8, 0.5167 }, [9] = { 1.0, 8, 0.05 } }
local DMIN = num("DMIN", 6)

local function gp(name, default)
    local ok, row = pcall(function() return GameInfo.GlobalParameters[name] end)
    if ok and row ~= nil and row.Value ~= nil then return tonumber(row.Value) end
    return default
end
local BASE, SCALE, EXTRA = gp("COMBAT_BASE_DAMAGE", 24), gp("COMBAT_POWER_SCALING", 0.04), gp("COMBAT_MAX_EXTRA_DAMAGE", 12)
local LO, HI, WOUND = gp("COMBAT_MINIMUM_DAMAGE", 1), gp("COMBAT_MAX_HIT_POINTS", 100), gp("COMBAT_WOUNDED_DAMAGE_MULTIPLIER", 10)
emit(ID, "part", "params", "runs", RUNS, "dragons", DRAGON_LIST, "stim", STIM, "waveInterval", WI, "waveCount", WC, "waveSize", WS, "bossPhases", PHASES, "bossHeal", BOSS_HEAL,
    "stimTurns", STIM_TURNS, "stimCooldown", STIM_COOL, "readyHp", READY_HP, "restHeal", REST_HEAL, "maxTurns", MAX_TURNS, "baseDamage", BASE, "scale", SCALE, "extra", EXTRA,
    "wound", WOUND, "maxHp", HI)

-- players
local majors = {}
local okM, ids = pcall(PlayerManager.GetAliveMajorIDs)
if okM and type(ids) == "table" then for _, i in ipairs(ids) do majors[#majors + 1] = i end end
local H = Game.GetLocalPlayer()
if H == nil or H < 0 or Players[H] == nil then H = majors[1] end
local E
for _, i in ipairs(majors) do if i ~= H then E = i break end end
if H == nil or E == nil then emit(ID, "part", "verdict", "ok", false, "err", "need_two_majors") return end
local cap = Players[H]:GetCities():GetCapitalCity()
if cap == nil then emit(ID, "part", "verdict", "ok", false, "err", "no_capital_run_start_game") return end
cleanup()

-- engine strengths from real units: two plots next to each other near the capital
local spots = {}
for r = 3, 8 do
    for _, p in ipairs(Map.GetNeighborPlots(cap:GetX(), cap:GetY(), r)) do
        if landOK(p) then
            for _, q in ipairs(ring1(p)) do
                if landOK(q) then spots = { p, q } break end
            end
        end
        if #spots == 2 then break end
    end
    if #spots == 2 then break end
end
if #spots < 2 then emit(ID, "part", "verdict", "ok", false, "err", "no_free_plots") return end
local function sim(a, d)
    local ok, r = pcall(CombatManager.SimulateAttackVersus, a:GetComponentID(), d:GetComponentID())
    if not ok or type(r) ~= "table" then return nil end
    local att, def = r[CombatResultParameters.ATTACKER], r[CombatResultParameters.DEFENDER]
    return { aEff = (att[CombatResultParameters.COMBAT_STRENGTH] or 0) + (att[CombatResultParameters.STRENGTH_MODIFIER] or 0),
        dEff = (def[CombatResultParameters.COMBAT_STRENGTH] or 0) + (def[CombatResultParameters.STRENGTH_MODIFIER] or 0),
        toD = def[CombatResultParameters.DAMAGE_TO], toA = att[CombatResultParameters.DAMAGE_TO] }
end
local function setAbility(u, name, n)
    local ab = u:GetAbility()
    local have = ab:GetAbilityCount(name) or 0
    if have ~= n then ab:ChangeAbilityCount(name, n - have) end
end
local function f7(delta, u) return math.floor((BASE + u) * math.exp(SCALE * delta)) end
local function duelRow(pair, t)
    if t == nil then emit(ID, "part", "duel", "pair", pair, "err", "simulate_failed") return end
    local d = t.aEff - t.dEff
    local lo, hi = math.max(LO, math.min(HI, f7(d, 0))), math.max(LO, math.min(HI, f7(d, EXTRA)))
    local lo2, hi2 = math.max(LO, math.min(HI, f7(-d, 0))), math.max(LO, math.min(HI, f7(-d, EXTRA)))
    emit(ID, "part", "duel", "pair", pair, "aEff", t.aEff, "dEff", t.dEff, "simDmgToD", t.toD, "simDmgToA", t.toA, "minF7", lo, "maxF7", hi,
        "inRange", t.toD ~= nil and t.toD >= lo and t.toD <= hi and t.toA ~= nil and t.toA >= lo2 and t.toA <= hi2)
end
local dragon = makeUnit(H, DRAGON, spots[1])
local monster = makeUnit(E, MONSTER, spots[2])
local csDragon, csStim, csMonster, csBoss
if dragon ~= nil and monster ~= nil then
    local t1 = sim(dragon, monster)
    local t2 = sim(monster, dragon)
    duelRow("dragon_v_monster", t1)
    duelRow("monster_v_dragon", t2)
    if t1 then csDragon, csMonster = t1.aEff, t1.dEff end
    local okAb = fcall(setAbility, dragon, STIM_AB, 1)
    local t3 = sim(dragon, monster)
    duelRow("dragon_stim_v_monster", t3)
    if t3 then csStim = t3.aEff end
    if okAb then fcall(setAbility, dragon, STIM_AB, 0) end
    emit(ID, "part", "cs", "what", "stim_ability", "changeAbilityCount", okAb)
    pcall(UnitManager.Kill, monster)
    local boss = makeUnit(E, BOSS, spots[2])
    if boss ~= nil then
        local t4 = sim(boss, dragon)
        duelRow("boss_v_dragon", t4)
        if t4 then csBoss = t4.aEff end
        -- a wounded dragon: the penalty read from the engine against the formula
        fcall(function() dragon:SetDamage(50) end)
        local t5 = sim(dragon, boss)
        if t5 and csDragon then emit(ID, "part", "cs", "what", "wound_penalty_at_50hp", "eff", t5.aEff, "expected", csDragon - WOUND * 0.5) end
        pcall(UnitManager.Kill, boss)
    end
end
cleanup()
if csDragon == nil or csStim == nil or csMonster == nil or csBoss == nil then
    emit(ID, "part", "verdict", "ok", false, "err", "engine_strengths_unreadable", "dragon", csDragon, "stim", csStim, "monster", csMonster, "boss", csBoss)
    return
end
-- TSODTL_RITE_T11_NOMINAL = 1 replaces the engine readings by the nominal ancient-era values, for a game whose human leader adds its own strength bonus
-- (Roosevelt: +5 on the home continent reads dragon 33 instead of 28)
local nominal = prop("TSODTL_RITE_T11_NOMINAL")
if nominal == 1 then
    emit(ID, "part", "cs", "what", "nominal_override", "engineDragon", csDragon, "engineStim", csStim, "engineMonster", csMonster, "engineBoss", csBoss)
    csDragon, csStim, csMonster, csBoss = 28, 35, 20, 39
end
emit(ID, "part", "cs", "what", "dragon", "eff", csDragon, "expected", 28)
emit(ID, "part", "cs", "what", "dragon_stim", "eff", csStim, "expected", 35)
emit(ID, "part", "cs", "what", "monster", "eff", csMonster, "expected", 20)
emit(ID, "part", "cs", "what", "boss", "eff", csBoss, "expected", 39)

local function roll() return Game.GetRandNum(EXTRA + 1, "TSODTL_RITE_T11") end
local function clamp(v) return math.min(HI, math.max(LO, v)) end
local function duel(aCS, aHP, dCS, dHP)
    local aEff = aCS - WOUND * (HI - aHP) / HI
    local dEff = dCS - WOUND * (HI - dHP) / HI
    local toD = clamp(math.floor((BASE + roll()) * math.exp(SCALE * (aEff - dEff))))
    local toA = clamp(math.floor((BASE + roll()) * math.exp(SCALE * (dEff - aEff))))
    return toD, toA
end
local function minIndex(list, key)
    local best
    for i, v in ipairs(list) do
        if best == nil or key(v) < key(list[best]) then best = i end
    end
    return best
end

-- one encounter: returns won, turns, lost (the same order of steps as balance_model.py fight)
local function fight(nDragons)
    local dragons = {}
    for i = 1, nDragons do dragons[i] = { hp = HI, fought = false } end
    local monsters, spawned, boss, phase, lost = {}, 0, nil, 0, 0
    local stimStart = nil
    if STIM == "start" then stimStart = 0 end
    for turn = 0, MAX_TURNS - 1 do
        if spawned < WC and turn % WI == 0 then
            for _ = 1, WS do monsters[#monsters + 1] = HI end
            spawned = spawned + 1
        end
        if boss == nil and #monsters == 0 and spawned >= WC then
            boss = HI
            if STIM == "boss" then stimStart = turn end
        end
        local on = stimStart ~= nil and (turn - stimStart) % STIM_COOL < STIM_TURNS
        local cs = on and csStim or csDragon
        for _, dr in ipairs(dragons) do dr.fought = false end
        for _, dr in ipairs(dragons) do
            if dr.hp >= READY_HP then
                local acted = false
                if #monsters > 0 then
                    local j = minIndex(monsters, function(v) return v end)
                    local toM, toD = duel(cs, dr.hp, csMonster, monsters[j])
                    monsters[j] = monsters[j] - toM
                    dr.hp = dr.hp - toD
                    if monsters[j] <= 0 then table.remove(monsters, j) end
                    acted = true
                elseif boss ~= nil then
                    local toB, toD = duel(cs, dr.hp, csBoss, boss)
                    boss = boss - toB
                    dr.hp = dr.hp - toD
                    if boss <= 0 then
                        phase = phase + 1
                        if phase >= PHASES then
                            local dead = 0
                            for _, x in ipairs(dragons) do if x.hp <= 0 then dead = dead + 1 end end
                            return true, turn + 1, lost + dead
                        end
                        boss = HI
                    end
                    acted = true
                end
                if acted then dr.fought = true end
            end
        end
        local kept = {}
        for _, x in ipairs(dragons) do
            if x.hp <= 0 then lost = lost + 1 else kept[#kept + 1] = x end
        end
        dragons = kept
        local enemies = {}
        for i = 1, #monsters do enemies[#enemies + 1] = { cs = csMonster, idx = i } end
        if boss ~= nil then enemies[#enemies + 1] = { cs = csBoss, idx = 0 } end
        for _, en in ipairs(enemies) do
            if #dragons == 0 then break end
            local k = minIndex(dragons, function(v) return v.hp end)
            local ehp = en.idx > 0 and monsters[en.idx] or boss
            local toD, toE = duel(en.cs, ehp, cs, dragons[k].hp)
            dragons[k].hp = dragons[k].hp - toD
            if en.idx > 0 then monsters[en.idx] = monsters[en.idx] - toE else boss = boss - toE end
            dragons[k].fought = true
            if dragons[k].hp <= 0 then lost = lost + 1 table.remove(dragons, k) end
        end
        local aliveM = {}
        for _, hp in ipairs(monsters) do if hp > 0 then aliveM[#aliveM + 1] = hp end end
        monsters = aliveM
        if boss ~= nil and boss <= 0 then
            phase = phase + 1
            if phase >= PHASES then return true, turn + 1, lost end
            boss = HI
        end
        for _, dr in ipairs(dragons) do
            if not dr.fought then dr.hp = math.min(HI, dr.hp + REST_HEAL) end
        end
        if boss ~= nil then boss = math.min(HI, boss + BOSS_HEAL) end
        if #dragons == 0 then return false, turn + 1, lost end
    end
    return false, MAX_TURNS, lost
end

local clock = os and os.clock and os.clock()
local verdict
for item in string.gmatch(DRAGON_LIST, "[^,]+") do
    local n = tonumber(item)
    if n ~= nil then
        local wins, turns, losses = 0, {}, 0
        for _ = 1, RUNS do
            local won, t, lost = fight(n)
            if won then wins = wins + 1 turns[#turns + 1] = t end
            losses = losses + lost
        end
        table.sort(turns)
        local rate = wins / RUNS
        local tg = TARGET[n]
        local band, inBand
        if tg ~= nil then
            -- two standard errors of this sample and of the 120 trials behind the target; 0.1 at the edges 0 and 1
            band = 2 * math.sqrt(tg[1] * (1 - tg[1]) * (1 / RUNS + 1 / 120))
            if tg[1] <= 0.0 or tg[1] >= 1.0 then band = 0.1 end
            inBand = math.abs(rate - tg[1]) <= band
        end
        emit(ID, "part", "result", "dragons", n, "runs", RUNS, "wins", wins, "winRate", rate, "medianTurns", turns[math.floor(#turns / 2) + 1], "meanLost", losses / RUNS,
            "target", tg and tg[1], "targetMedian", tg and tg[2], "targetLost", tg and tg[3], "band", band, "inBand", inBand)
        if n == DMIN then verdict = rate end
    end
end
emit(ID, "part", "verdict", "ok", verdict ~= nil and verdict >= 0.9, "dMin", DMIN, "winRate", verdict, "needed", 0.9, "stim", STIM)
emit(ID, "part", "done", "turn", Game.GetCurrentGameTurn(), "elapsedSec", clock and (os.clock() - clock))
