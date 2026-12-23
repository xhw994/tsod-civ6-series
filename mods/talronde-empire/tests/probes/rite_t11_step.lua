-- T11 engine mode, wave pacing and army size (#74, impl-plan 5.2 T11): the encounter of D dragons against the waves and the Boss with real engine attacks, repeated RUNS times.
-- State: GameCore_Tuner (this file, the state machine) and InGame (rite_t11_attack.lua, the attack request). Status: probe, run in game 2026-12-16.
-- Precondition: a running game with the harness mod enabled, capitals founded, two major players alive (slot 0 owns the dragons; the next major, or TSODTL_RITE_E from
--   rite_x9_setup.lua, owns the monsters and the Boss; the two are put at war). The state lives in the globals TSODTL_RITE_T11_S and TSODTL_RITE_T11_AGG of this game session.
-- Run: drive/t11_drive.sh MODE=engine does the loop; by hand one step is: set TSODTL_RITE_T11_CMD, then run this file (GameCore_Tuner):
--   start    new run with TSODTL_RITE_T11_D dragons (default 6): builds the dragons on an arena of free land near the capital.
--   next     plays the encounter until the next attack is due, relocates the attacker next to its target (UnitManager.PlaceUnit), restores its moves, writes the order
--            "owner,unit,x,y" into the Game property TSODTL_RITE_T11_ORDER and switches the local player to the owner (PlayerManager.SetLocalPlayerAndObserver);
--            the InGame file rite_t11_attack.lua then requests the attack. Ends the run (part=run) when the Boss falls, the army is dead or MAX_TURNS passed.
--   resolve  reads the finished attack (damage on both sides, deaths) and updates the encounter; pending=true means the engine has not applied it yet (poll again).
--   report   aggregates the finished runs per army size against the balance-analysis targets.   abort  removes the units and clears the state.
-- The encounter follows tools/balance_model.py fight(): a wave of WAVE_SIZE monsters every WAVE_INTERVAL turns (WAVE_COUNT waves), the Boss when the waves are spawned
--   and cleared, BOSS_PHASES phases of one 100 HP unit each, dragons with at least READY_HP attack the weakest monster (the Boss when none is left), monsters and the Boss
--   attack the weakest dragon, dragons that did not fight heal REST_HEAL (SetDamage), the Boss heals BOSS_HEAL, the stimulant ability (STIM_CS, STIM_TURNS on, STIM_COOLDOWN
--   period) is switched with ChangeAbilityCount from the turn the Boss appears (STIM "boss", default), from turn 0 ("start") or never ("none"). One encounter turn is not a
--   game turn: no game turn passes, so the engine does not heal or move anything by itself.
-- Parameters (Game properties, same names as rite_t11_model.lua): TSODTL_RITE_T11_D, _STIM, _WAVE_INTERVAL, _WAVE_COUNT, _WAVE_SIZE, _BOSS_PHASES, _BOSS_HEAL, _STIM_TURNS,
--   _STIM_COOLDOWN, _READY_HP, _REST_HEAL, _MAX_TURNS.
-- Judge: part=run won/turns/lost per run and part=report: winRate for D_min dragons (default 6) >= 0.9 over 20 runs = T11 passes in engine mode. part=attack rows carry
--   inRange (the observed damage lies in the F7 band of the preview strengths): all true = the formula matches the engine; skipped > 0 or errors > 0 mark an invalid run.
-- Time per run: one attack is about 4 to 8 s of wall time (combat animation, the tuner round trips of the drive script), an encounter has 40 to 80 attacks: about 5 to 10 min
--   per run, 2 to 3 hours for 20 runs.
-- Output: TSODTL_PROBE rt11 part=start / part=plan / part=order / part=attack / part=run / part=report
--   part=order kind=dragon|enemy owner=.. unit=.. target=.. tx=.. ty=.. aEff=.. dEff=.. minF7=.. maxF7=..
--   part=attack kind=.. dmgToTarget=.. dmgToAttacker=.. targetDead=.. attackerDead=.. inRange=..
--   part=run run=.. dragons=.. won=.. turns=.. lost=.. attacks=.. errors=..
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
local cmd = prop(P .. "CMD") or "next"
local function num(key, default) local v = prop(P .. key) if type(v) == "number" then return v end return default end
local STIM = prop(P .. "STIM") or "boss"
local WI, WC, WS = num("WAVE_INTERVAL", 2), num("WAVE_COUNT", 4), num("WAVE_SIZE", 2)
local PHASES, BOSS_HEAL = num("BOSS_PHASES", 2), num("BOSS_HEAL", 10)
local STIM_TURNS, STIM_COOL = num("STIM_TURNS", 3), num("STIM_COOLDOWN", 10)
local READY_HP, REST_HEAL, MAX_TURNS = num("READY_HP", 35), num("REST_HEAL", 15), num("MAX_TURNS", 80)
local DRAGON, MONSTER, BOSS = "UNIT_TSOD_TALRONDE_RITE_PROBE_DRAGON", "UNIT_TSOD_TALRONDE_RITE_PROBE_MONSTER", "UNIT_TSOD_TALRONDE_RITE_PROBE_BOSS"
local STIM_AB = "ABILITY_TSOD_TALRONDE_RITE_PROBE_STIM"
local TARGET = { [4] = { 0.0, nil, 4.0 }, [5] = { 0.85, 10, 3.7417 }, [6] = { 1.0, 9, 1.375 }, [7] = { 1.0, 9, 1.1667 }, [8] = { 1.0, 8, 0.5167 }, [9] = { 1.0, 8, 0.05 } }
local function gpar(name, default)
    local ok, row = pcall(function() return GameInfo.GlobalParameters[name] end)
    if ok and row ~= nil and row.Value ~= nil then return tonumber(row.Value) end
    return default
end
local BASE, SCALE, EXTRA = gpar("COMBAT_BASE_DAMAGE", 24), gpar("COMBAT_POWER_SCALING", 0.04), gpar("COMBAT_MAX_EXTRA_DAMAGE", 12)
local LO, HI = gpar("COMBAT_MINIMUM_DAMAGE", 1), gpar("COMBAT_MAX_HIT_POINTS", 100)

local S = TSODTL_RITE_T11_S
local AGG = TSODTL_RITE_T11_AGG
if AGG == nil then AGG = {} TSODTL_RITE_T11_AGG = AGG end

local function setAbility(u, name, n)
    local ab = u:GetAbility()
    local have = ab:GetAbilityCount(name) or 0
    if have ~= n then ab:ChangeAbilityCount(name, n - have) end
end
local function hp(u) return HI - u:GetDamage() end
local function clampDmg(v) return math.min(HI, math.max(LO, v)) end
local function setLocal(pid) return fcall(function() PlayerManager.SetLocalPlayerAndObserver(pid) end) end
local function restore(u)
    fcall(UnitManager.RestoreMovement, u)
    fcall(UnitManager.RestoreUnitAttacks, u)
end

local function majorsList()
    local out = {}
    local ok, ids = pcall(PlayerManager.GetAliveMajorIDs)
    if ok and type(ids) == "table" then for _, i in ipairs(ids) do out[#out + 1] = i end end
    return out
end
local function role(key) local v = prop(key) if type(v) ~= "number" or v < 0 or Players[v] == nil then return nil end return v end

local function finishRun(won)
    S.done, S.won = true, won
    local a = AGG[S.dragonsN]
    if a == nil then a = { runs = 0, wins = 0, turns = {}, lost = 0, invalid = 0, attacks = 0 } AGG[S.dragonsN] = a end
    a.runs = a.runs + 1
    if won then a.wins = a.wins + 1 a.turns[#a.turns + 1] = S.turnsUsed end
    a.lost = a.lost + S.lost
    a.attacks = a.attacks + S.attacks
    if S.errors > 0 then a.invalid = a.invalid + 1 end
    emit(ID, "part", "run", "run", S.run, "dragons", S.dragonsN, "won", won, "turns", S.turnsUsed, "lost", S.lost, "attacks", S.attacks, "errors", S.errors)
    cleanup()
    setLocal(S.H)
end

local function spawn(owner, unitType)
    for _, idx in ipairs(S.arena) do
        local p = Map.GetPlotByIndex(idx)
        if p ~= nil and landOK(p) then
            local u = makeUnit(owner, unitType, p)
            if u ~= nil then return u end
        end
    end
    S.errors = S.errors + 1
    emit(ID, "part", "plan", "err", "no_free_arena_plot", "unitType", unitType)
end

local function liveDragons()
    local out = {}
    for _, r in ipairs(S.dragons) do
        if not r.dead then out[#out + 1] = r end
    end
    return out
end
local function weakestMonster()
    local best, bu
    for _, id in ipairs(S.monsters) do
        local u = unitOf(S.E, id)
        if u ~= nil and (bu == nil or hp(u) < hp(bu)) then best, bu = id, u end
    end
    return bu
end
local function weakestDragon()
    local bestR, bu
    for _, r in ipairs(liveDragons()) do
        local u = unitOf(S.H, r.id)
        if u ~= nil and (bu == nil or hp(u) < hp(bu)) then bestR, bu = r, u end
    end
    return bestR, bu
end
local function removeMonster(id)
    for i, v in ipairs(S.monsters) do if v == id then table.remove(S.monsters, i) return end end
end

local function planTurn()
    local turn = S.turn
    if S.spawned < WC and turn % WI == 0 then
        for _ = 1, WS do
            local u = spawn(S.E, MONSTER)
            if u ~= nil then S.monsters[#S.monsters + 1] = u:GetID() end
        end
        S.spawned = S.spawned + 1
    end
    if S.boss == nil and #S.monsters == 0 and S.spawned >= WC then
        local u = spawn(S.E, BOSS)
        if u ~= nil then S.boss = u:GetID() end
        if STIM == "boss" then S.stimStart = turn end
    end
    local on = S.stimStart ~= nil and (turn - S.stimStart) % STIM_COOL < STIM_TURNS
    for _, r in ipairs(liveDragons()) do
        r.fought = false
        local u = unitOf(S.H, r.id)
        if u ~= nil then
            fcall(setAbility, u, STIM_AB, on and 1 or 0)
            restore(u)
        end
    end
    for _, id in ipairs(S.monsters) do local u = unitOf(S.E, id) if u ~= nil then restore(u) end end
    if S.boss ~= nil then local u = unitOf(S.E, S.boss) if u ~= nil then restore(u) end end
    S.di, S.stage, S.bossKilledInEnemyPhase = 1, "dragons", false
    local bossUnit = S.boss ~= nil and unitOf(S.E, S.boss) or nil
    emit(ID, "part", "plan", "run", S.run, "turn", turn, "dragons", #liveDragons(), "monsters", #S.monsters, "boss", bossUnit ~= nil and hp(bossUnit) or "none",
        "stim", on, "spawned", S.spawned, "phase", S.phase)
end

local function endOfTurn()
    if S.bossKilledInEnemyPhase then
        S.bossKilledInEnemyPhase = false
        S.phase = S.phase + 1
        if S.phase >= PHASES then S.turnsUsed = S.turn + 1 finishRun(true) return end
        local u = spawn(S.E, BOSS)
        S.boss = u ~= nil and u:GetID() or nil
    end
    for _, r in ipairs(liveDragons()) do
        local u = unitOf(S.H, r.id)
        if u ~= nil and not r.fought then fcall(function() u:SetDamage(math.max(0, u:GetDamage() - REST_HEAL)) end) end
    end
    if S.boss ~= nil then
        local u = unitOf(S.E, S.boss)
        if u ~= nil then fcall(function() u:SetDamage(math.max(0, u:GetDamage() - BOSS_HEAL)) end) end
    end
    if #liveDragons() == 0 then S.turnsUsed = S.turn + 1 finishRun(false) return end
    S.turn = S.turn + 1
    if S.turn >= MAX_TURNS then S.turnsUsed = MAX_TURNS finishRun(false) return end
    S.stage = "plan"
end

local function previewRow(a, d)
    local ok, r = pcall(CombatManager.SimulateAttackVersus, a:GetComponentID(), d:GetComponentID())
    if not ok or type(r) ~= "table" then return nil end
    local att, def = r[CombatResultParameters.ATTACKER], r[CombatResultParameters.DEFENDER]
    local aEff = (att[CombatResultParameters.COMBAT_STRENGTH] or 0) + (att[CombatResultParameters.STRENGTH_MODIFIER] or 0)
    local dEff = (def[CombatResultParameters.COMBAT_STRENGTH] or 0) + (def[CombatResultParameters.STRENGTH_MODIFIER] or 0)
    local dlt = aEff - dEff
    return { aEff = aEff, dEff = dEff, lo = clampDmg(math.floor(BASE * math.exp(SCALE * dlt))), hi = clampDmg(math.floor((BASE + EXTRA) * math.exp(SCALE * dlt))),
        loBack = clampDmg(math.floor(BASE * math.exp(-SCALE * dlt))), hiBack = clampDmg(math.floor((BASE + EXTRA) * math.exp(-SCALE * dlt))) }
end

-- relocates the attacker next to the target, restores its moves and writes the order; false when no plot is free
local function issue(kind, att, tgt)
    local tp = Map.GetPlot(tgt:GetX(), tgt:GetY())
    -- the attacker is always placed again, also when it already stands next to the target: the UI state only follows a unit that a script moved (an
    -- attacker left where it stood is not seen by the UI as able to attack again, its request is dropped without an error)
    local adjacent = Map.GetPlotDistance(att:GetX(), att:GetY(), tgt:GetX(), tgt:GetY()) == 1
    local moved = false
    for _, q in ipairs(ring1(tp)) do
        if landOK(q) then
            local ok = pcall(UnitManager.PlaceUnit, att, q:GetX(), q:GetY())
            if ok and att:GetX() == q:GetX() and att:GetY() == q:GetY() then moved = true break end
        end
    end
    if not moved and adjacent then
        moved = pcall(UnitManager.PlaceUnit, att, att:GetX(), att:GetY())
    end
    if not moved then
        S.errors = S.errors + 1
        emit(ID, "part", "order", "kind", kind, "owner", att:GetOwner(), "unit", att:GetID(), "err", "no_free_neighbor")
        return false
    end
    -- the target is placed again on its own plot for the same reason (a unit a script created is not always known to the UI)
    pcall(UnitManager.PlaceUnit, tgt, tgt:GetX(), tgt:GetY())
    restore(att)
    local pv = previewRow(att, tgt)
    S.pending = { kind = kind, attOwner = att:GetOwner(), attId = att:GetID(), tgtOwner = tgt:GetOwner(), tgtId = tgt:GetID(), attDmg0 = att:GetDamage(), tgtDmg0 = tgt:GetDamage(),
        pv = pv, polls = 0 }
    setProp(P .. "ORDER", table.concat({ att:GetOwner(), att:GetID(), tgt:GetX(), tgt:GetY() }, ","))
    setLocal(att:GetOwner())
    S.attacks = S.attacks + 1
    emit(ID, "part", "order", "kind", kind, "owner", att:GetOwner(), "unit", att:GetID(), "target", tgt:GetID(), "tx", tgt:GetX(), "ty", tgt:GetY(), "ax", att:GetX(), "ay", att:GetY(),
        "aEff", pv and pv.aEff, "dEff", pv and pv.dEff, "minF7", pv and pv.lo, "maxF7", pv and pv.hi, "attackerHp", hp(att), "targetHp", hp(tgt), "turn", S.turn)
    return true
end

-- sends a unit that has attacked back to a free arena plot, so the plots around a target stay free for the next attackers
local function retreat(owner, id)
    local u = unitOf(owner, id)
    if u == nil then return end
    for _, idx in ipairs(S.arena) do
        local p = Map.GetPlotByIndex(idx)
        if p ~= nil and landOK(p) then
            local near = false
            for _, q in ipairs(ring1(p)) do
                if q:GetUnitCount() > 0 then
                    local o = (Units.GetUnitsInPlot(q) or {})[1]
                    if o ~= nil and o:GetOwner() ~= owner then near = true break end
                end
            end
            if not near and pcall(UnitManager.PlaceUnit, u, p:GetX(), p:GetY()) then return end
        end
    end
end

local function nextOrder()
    while true do
        if S.done then return end
        if S.stage == "plan" then planTurn() end
        if S.stage == "dragons" then
            while S.di <= #S.dragons do
                local rec = S.dragons[S.di]
                S.di = S.di + 1
                local u = (not rec.dead) and unitOf(S.H, rec.id) or nil
                if u ~= nil and hp(u) >= READY_HP then
                    local tu = weakestMonster() or (S.boss ~= nil and unitOf(S.E, S.boss)) or nil
                    if tu ~= nil and issue("dragon", u, tu) then return end
                end
            end
            S.enemies = {}
            for _, id in ipairs(S.monsters) do S.enemies[#S.enemies + 1] = { id = id, boss = false } end
            if S.boss ~= nil then S.enemies[#S.enemies + 1] = { id = S.boss, boss = true } end
            S.ei, S.stage = 1, "enemy"
        end
        if S.stage == "enemy" then
            while S.ei <= #S.enemies do
                local en = S.enemies[S.ei]
                S.ei = S.ei + 1
                local eu = unitOf(S.E, en.id)
                if eu ~= nil then
                    local _, du = weakestDragon()
                    if du ~= nil then
                        if issue("enemy", eu, du) then S.pending.enemyIsBoss = en.boss return end
                    end
                end
            end
            endOfTurn()
        end
    end
end

if cmd == "start" then
    local majors = majorsList()
    local H, E = role("TSODTL_RITE_H") or majors[1], role("TSODTL_RITE_E") or majors[2]
    if E == H then E = nil end
    if H == nil or E == nil then emit(ID, "part", "start", "ok", false, "err", "need_two_majors") return end
    local cap = Players[H]:GetCities():GetCapitalCity()
    if cap == nil then emit(ID, "part", "start", "ok", false, "err", "no_capital_run_start_game") return end
    cleanup()
    local nD = math.floor(num("D", 6))
    -- war between the two sides (the groups of rite_x9_setup.lua already have it)
    fcall(function() Players[H]:GetDiplomacy():SetHasMet(E) end)
    fcall(function() Players[E]:GetDiplomacy():SetHasMet(H) end)
    local atWar = call(Players[H]:GetDiplomacy(), "IsAtWarWith", E)
    if atWar ~= true then fcall(function() Players[E]:GetDiplomacy():DeclareWarOn(H, WarTypes.FORMAL_WAR, true) end) end
    atWar = call(Players[H]:GetDiplomacy(), "IsAtWarWith", E)
    -- arena: the free land disc of radius 4 around a free plot 4 to 10 tiles from the capital with the most free plots
    local bestCenter, bestN, bestPlots
    for r = 4, 10 do
        for _, c in ipairs(Map.GetNeighborPlots(cap:GetX(), cap:GetY(), r)) do
            if landOK(c) then
                local plots = {}
                for _, q in ipairs(Map.GetNeighborPlots(c:GetX(), c:GetY(), 4)) do
                    local o = q:GetOwner()
                    if landOK(q) and (o == nil or o < 0 or o == H or o == E) then plots[#plots + 1] = q end
                end
                if bestN == nil or #plots > bestN then bestCenter, bestN, bestPlots = c, #plots, plots end
            end
        end
        if bestN ~= nil and bestN >= 50 then break end
    end
    if bestPlots == nil or #bestPlots < nD + 12 then emit(ID, "part", "start", "ok", false, "err", "no_open_land_for_the_arena", "plots", bestN) return end
    local function reveal(pid)
        local vis = PlayersVisibility ~= nil and PlayersVisibility[pid] or nil
        if vis == nil then return "no_visibility" end
        if fcall(function() vis:RevealAllPlots() end) then return "all" end
        local n = 0
        for _, q in ipairs(bestPlots) do
            if fcall(function() vis:ChangeVisibilityCount(q:GetIndex(), 1) end) then n = n + 1 end
        end
        return n
    end
    local revH, revE = reveal(H), reveal(E)
    local run = ((AGG.runCounter or 0) + 1)
    AGG.runCounter = run
    local arenaIdx = {}
    for _, q in ipairs(bestPlots) do arenaIdx[#arenaIdx + 1] = q:GetIndex() end
    S = { run = run, H = H, E = E, dragonsN = nD, arena = arenaIdx, dragons = {}, monsters = {}, boss = nil, phase = 0, spawned = 0, turn = 0, stage = "plan", lost = 0, attacks = 0,
        errors = 0, done = false, stimStart = (STIM == "start") and 0 or nil, pending = nil, di = 1, ei = 1 }
    if S.stimStart == nil and STIM == "start" then S.stimStart = 0 end
    TSODTL_RITE_T11_S = S
    for _ = 1, nD do
        local u = spawn(H, DRAGON)
        if u ~= nil then S.dragons[#S.dragons + 1] = { id = u:GetID(), fought = false, dead = false } end
    end
    setLocal(H)
    emit(ID, "part", "start", "ok", #S.dragons == nD, "run", run, "dragons", #S.dragons, "human", H, "enemy", E, "atWar", atWar, "arenaPlots", #bestPlots, "center", bestCenter:GetX() .. "_" .. bestCenter:GetY(),
        "stim", STIM, "revealH", revH, "revealE", revE, "turn", Game.GetCurrentGameTurn())
elseif cmd == "next" then
    if S == nil then emit(ID, "part", "order", "err", "no_state_run_start") return end
    if S.pending ~= nil then emit(ID, "part", "order", "err", "attack_pending_run_resolve") return end
    nextOrder()
    if S.done then emit(ID, "part", "order", "done", true, "won", S.won, "turns", S.turnsUsed) end
elseif cmd == "resolve" then
    if S == nil or S.pending == nil then emit(ID, "part", "attack", "err", "nothing_pending") return end
    local pnd = S.pending
    local a, t = unitOf(pnd.attOwner, pnd.attId), unitOf(pnd.tgtOwner, pnd.tgtId)
    local changed = (a == nil) or (t == nil) or a:GetDamage() ~= pnd.attDmg0 or t:GetDamage() ~= pnd.tgtDmg0
    if not changed then
        pnd.polls = pnd.polls + 1
        if a ~= nil and a:GetMovesRemaining() == 0 and pnd.polls >= 4 then changed = true
        else
            emit(ID, "part", "attack", "pending", true, "polls", pnd.polls, "moves", a and a:GetMovesRemaining())
            return
        end
    end
    -- a unit killed in combat can stay in the unit list for a moment with 0 HP left: count it dead and remove it
    local attackerDead, targetDead = a == nil or hp(a) <= 0, t == nil or hp(t) <= 0
    if a ~= nil and attackerDead then pcall(UnitManager.Kill, a) end
    if t ~= nil and targetDead then pcall(UnitManager.Kill, t) end
    local dmgT = (t and not targetDead) and (t:GetDamage() - pnd.tgtDmg0) or (HI - pnd.tgtDmg0)
    local dmgA = (a and not attackerDead) and (a:GetDamage() - pnd.attDmg0) or (HI - pnd.attDmg0)
    local pv = pnd.pv
    local inRange
    if pv ~= nil and not targetDead and not attackerDead then
        inRange = dmgT >= pv.lo and dmgT <= pv.hi and dmgA >= pv.loBack and dmgA <= pv.hiBack
    end
    emit(ID, "part", "attack", "kind", pnd.kind, "run", S.run, "turn", S.turn, "dmgToTarget", dmgT, "dmgToAttacker", dmgA, "targetDead", targetDead, "attackerDead", attackerDead, "inRange", inRange,
        "polls", pnd.polls)
    S.pending = nil
    if pnd.kind == "dragon" then
        local rec
        for _, r in ipairs(S.dragons) do if r.id == pnd.attId then rec = r end end
        if rec ~= nil then
            rec.fought = true
            if attackerDead then rec.dead = true S.lost = S.lost + 1 end
        end
        if targetDead then
            if S.boss == pnd.tgtId then
                S.phase = S.phase + 1
                S.boss = nil
                if S.phase >= PHASES then S.turnsUsed = S.turn + 1 finishRun(true) return end
                local u = spawn(S.E, BOSS)
                if u ~= nil then S.boss = u:GetID() end
            else
                removeMonster(pnd.tgtId)
            end
        end
    else
        -- an enemy attack: the dragon is the target, the monster or the Boss the attacker
        local r
        for _, rec in ipairs(S.dragons) do if rec.id == pnd.tgtId then r = rec end end
        if r ~= nil then
            r.fought = true
            if targetDead then r.dead = true S.lost = S.lost + 1 end
        end
        if attackerDead then
            if pnd.enemyIsBoss then S.bossKilledInEnemyPhase = true S.boss = nil else removeMonster(pnd.attId) end
        end
    end
    if not attackerDead then retreat(pnd.attOwner, pnd.attId) end
    setLocal(S.H)
elseif cmd == "report" then
    local sizes = {}
    for k in pairs(AGG) do if type(k) == "number" and k ~= 0 then sizes[#sizes + 1] = k end end
    table.sort(sizes)
    for _, n in ipairs(sizes) do
        local a = AGG[n]
        table.sort(a.turns)
        local tg = TARGET[n]
        local rate = a.runs > 0 and a.wins / a.runs or 0
        local band, inBand
        if tg ~= nil and a.runs > 0 then
            band = 2 * math.sqrt(tg[1] * (1 - tg[1]) * (1 / a.runs + 1 / 120))
            if tg[1] <= 0.0 or tg[1] >= 1.0 then band = 0.1 end
            inBand = math.abs(rate - tg[1]) <= band
        end
        emit(ID, "part", "report", "dragons", n, "runs", a.runs, "wins", a.wins, "winRate", rate, "medianTurns", a.turns[math.floor(#a.turns / 2) + 1], "meanLost", a.runs > 0 and a.lost / a.runs,
            "meanAttacks", a.runs > 0 and a.attacks / a.runs, "invalidRuns", a.invalid, "target", tg and tg[1], "targetMedian", tg and tg[2], "targetLost", tg and tg[3], "band", band, "inBand", inBand)
    end
    emit(ID, "part", "report", "sizes", #sizes, "passDmin6", AGG[6] ~= nil and AGG[6].runs > 0 and AGG[6].wins / AGG[6].runs >= 0.9)
elseif cmd == "abort" then
    local n = cleanup()
    if S ~= nil then setLocal(S.H) end
    TSODTL_RITE_T11_S = nil
    emit(ID, "part", "start", "aborted", true, "removed", n)
else
    emit(ID, "part", "order", "err", "unknown_command", "cmd", cmd)
end
