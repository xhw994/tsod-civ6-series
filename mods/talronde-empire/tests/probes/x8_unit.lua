-- X8 unit steps (#73, impl-plan 4.4 X8, T35; the gate of T33). State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: x8_world.lua ran (TSODTL_X8_* plot properties), TSODTalrondeDragonProbe enabled. One command per run, set in Game property TSODTL_X8_CMD:
--   make   spawns the dragon-type test unit on plot A, sets state (damage, moves, XP, one promotion, two FORM_* unit properties) and makes it the current unit
--          (Game property TSODTL_X8_CUR). TSODTL_X8_ROUTE "A" (default, plain unit) or "B" (also gets the dragon-form ability). TSODTL_X8_DMG (default 40) and
--          TSODTL_X8_MOVES (default 1) set damage and moves left.
--   swap   route A, change of unit type: makes a unit of type TSODTL_X8_TARGET ("ENVOY" or "DRAGON") on the same plot, copies state, kills the old one, and
--          prints the comparison. TSODTL_X8_STASH 1: the XP and the promotion list also ride in unit properties FORM_XP / FORM_PROMO across the envoy leg.
--   form   route B, one unit and two mutually exclusive abilities: switches the current unit to TSODTL_X8_TARGET ("ENVOY" or "DRAGON") with ChangeAbilityCount.
--   goto   puts the current unit on the plot named in TSODTL_X8_GOTO (a world label: A, E, I1, O1, NEUTRAL, MINOR) with UnitManager.PlaceUnit; T33 uses it to
--          stand a unit on foreign land before asking for a form switch.
--   snap   prints the current unit only.   war   declares war on the opponent and puts a Warrior of the opponent on plot E (TSODTL_X8_ENEMY).
--   kill   removes the current unit and the enemy.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X8_CMD", "swap")' --timeout 30, then
--   python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x8_unit.lua --timeout 60
--   (drive/x8_drive.sh and t33_drive.sh do both for every step).
-- Judge (rows below; the drive script prints them as a table):
--   part=spawn          which of InitUnit / InitUnitValidAdjacentHex placed the unit (placed=true), the type, the plot.
--   part=step           each state-setting call with call=ok|ERR and the value read back: damage, moves, xp, promo (the SetPromotion argument forms index, then hash),
--                       place_on_old_tile; promo_result form=none means Gameplay has no working promotion setter: x8_ui.lua promote is the fallback.
--   part=snap           the unit's state: dmg, moves/maxMoves, attacks, combat, xp/xpNext/canPromote, promo list, FORM_* props, ability counts.
--   part=swap / form    the gate decision (forbid=true refuses a dragon form on non-war foreign land), then the copy steps.
--   part=cmp            old against new: dmgOk movesOk xpOk promoOk propsOk (all true = inherited), attacksOld/attacksNew (attacks left has no setter),
--                       idNew (a type swap gives a new unit id). Route B adds simCSOld/simCSNew and simDmgToEnemyOld/New (the preview against the enemy on plot E)
--                       so the two forms can be compared; combatOld/New and maxMovesOld/New are in every cmp row.
-- Output: TSODTL_PROBE x8 part=...  (key=value pairs, see above)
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
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end
local function num(v) return type(v) == "number" and v or 0 end

local PREFIX = "UNIT_TSOD_TALRONDE_DRAGON_PROBE_"
local ABILITY = "ABILITY_TSOD_TALRONDE_DRAGON_PROBE_FORM_"
local FORM_KEY = "TSOD_TALRONDE_FORM_"
local PROMO = "PROMOTION_BATTLECRY"          -- level 1 of PROMOTION_CLASS_MELEE, no prerequisite
local cmd = prop("TSODTL_X8_CMD")
local pid = prop("TSODTL_X8_PID")
local opp = prop("TSODTL_X8_OPP")
if pid == nil or opp == nil then
    emit("x8", "part", "unit", "cmd", cmd, "err", "run_x8_world_first")
    return
end
local player = Players[pid]

local function plotOf(label)
    local x, y = prop("TSODTL_X8_" .. label .. "_X"), prop("TSODTL_X8_" .. label .. "_Y")
    if x == nil or y == nil then return nil end
    return Map.GetPlot(x, y)
end
local function findUnit(id)
    if id == nil then return nil end
    return player:GetUnits():FindID(id)
end
local function typeName(u) return GameInfo.Units[u:GetType()].UnitType end
local function promoRow() return GameInfo.UnitPromotions[PROMO] end

-- Gate of T33: a dragon form is refused on foreign land when the owner is not at war with the player. Everything read here is Gameplay-readable;
-- open borders (TeamDiplomacy:HasOpenBordersFrom) and Player:IsMinor are UI-only, so the rule cannot use them.
local function gate(plot)
    local owner = plot:GetOwner()
    if owner == nil or owner < 0 or owner == pid then return false, "none", owner, false end
    local o = Players[owner]
    local kind = (o ~= nil and o:IsBarbarian()) and "barbarian" or ((o ~= nil and o:IsMajor()) and "major" or "minor")
    local atWar = call(player:GetDiplomacy(), "IsAtWarWith", owner) == true
    return (not atWar) and kind ~= "barbarian", kind, owner, atWar
end

-- state of one unit as a table (also printed by part=snap)
local function snapshot(u)
    local exp = u:GetExperience()
    local s = { id = u:GetID(), type = typeName(u), x = u:GetX(), y = u:GetY(), dmg = u:GetDamage(), maxDmg = u:GetMaxDamage(),
        moves = u:GetMovesRemaining(), maxMoves = u:GetMaxMoves(), attacks = call(u, "GetAttacksRemaining"),
        combat = u:GetCombat(), ranged = u:GetRangedCombat(), xp = call(exp, "GetExperiencePoints"), xpNext = call(exp, "GetExperienceForNextLevel"),
        canPromote = call(exp, "CanPromote"), promos = {}, props = {} }
    for row in GameInfo.UnitPromotions() do
        if call(exp, "HasPromotion", row.Index) == true then s.promos[#s.promos + 1] = row.UnitPromotionType:gsub("^PROMOTION_", "") end
    end
    local ok, all = pcall(function() return u:GetProperties() end)
    if ok and type(all) == "table" then
        for k, v in pairs(all) do
            if type(k) == "string" and k:sub(1, #FORM_KEY) == FORM_KEY then s.props[k:sub(#FORM_KEY + 1)] = v end
        end
    end
    local ab = u:GetAbility()
    s.envoy = call(ab, "GetAbilityCount", ABILITY .. "ENVOY")
    s.dragon = call(ab, "GetAbilityCount", ABILITY .. "DRAGON")
    return s
end
local function propString(t)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = k .. ":" .. tostring(t[k]) end
    return #out == 0 and "none" or table.concat(out, ";")
end
local function printSnap(label, s)
    emit("x8", "part", "snap", "label", label, "id", s.id, "type", s.type:gsub("^" .. PREFIX, ""), "x", s.x, "y", s.y, "dmg", s.dmg, "moves", s.moves,
        "maxMoves", s.maxMoves, "attacks", s.attacks, "combat", s.combat, "ranged", s.ranged, "xp", s.xp, "xpNext", s.xpNext, "canPromote", s.canPromote,
        "promo", #s.promos == 0 and "none" or table.concat(s.promos, ";"), "props", propString(s.props), "formEnvoy", s.envoy, "formDragon", s.dragon)
end

local function setAbility(u, name, want)
    local ab = u:GetAbility()
    local have = ab:GetAbilityCount(name)
    if have ~= want then ab:ChangeAbilityCount(name, want - have) end
    return ab:GetAbilityCount(name)
end

-- New unit of a type on a plot. Order: InitUnit; when the plot does not take it (the unit sits at -9999) InitUnitValidAdjacentHex.
local function spawn(sType, plot, label)
    local u = UnitManager.InitUnit(pid, sType, plot:GetX(), plot:GetY())
    local placed = u ~= nil and u:GetX() == plot:GetX() and u:GetY() == plot:GetY()
    emit("x8", "part", "spawn", "label", label, "call", "InitUnit", "type", sType:gsub("^" .. PREFIX, ""), "x", plot:GetX(), "y", plot:GetY(), "placed", placed,
        "gotX", u and u:GetX(), "gotY", u and u:GetY())
    if placed then return u end
    if u ~= nil then UnitManager.Kill(u) end
    local before = {}
    for _, o in player:GetUnits():Members() do before[o:GetID()] = true end
    local ok, err = pcall(UnitManager.InitUnitValidAdjacentHex, pid, sType, plot:GetX(), plot:GetY(), 1)
    local newest
    for _, o in player:GetUnits():Members() do
        if not before[o:GetID()] and typeName(o) == sType then newest = o end
    end
    emit("x8", "part", "spawn", "label", label, "call", "InitUnitValidAdjacentHex", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60),
        "placed", newest ~= nil, "gotX", newest and newest:GetX(), "gotY", newest and newest:GetY())
    return newest
end

-- Experience and promotion. SetPromotion has no precedent in the game files; try the index form (the UI command passes the index), then the hash.
local function giveExperience(u, points)
    local exp = u:GetExperience()
    pcall(exp.SetExperienceLocked, exp, false)
    local before = call(exp, "GetExperiencePoints")
    local ok, err = pcall(exp.ChangeExperience, exp, points)
    return ok, err, before, call(exp, "GetExperiencePoints")
end
local function givePromotion(u, row)
    local exp = u:GetExperience()
    local forms = { { "index", row.Index }, { "hash", row.Hash } }
    for _, f in ipairs(forms) do
        local ok, err = pcall(exp.SetPromotion, exp, f[2])
        local has = call(exp, "HasPromotion", row.Index) == true
        emit("x8", "part", "step", "what", "promo", "form", f[1], "call", ok and "ok" or "ERR", "err", ok and "none" or tostring(err):sub(1, 60), "has", has)
        if has then return f[1] end
    end
    return nil
end

-- Copies damage, moves left, XP, promotions and FORM_* properties from the snapshot of the old unit to the new one. src (stash mode) replaces the
-- XP and promotion source with the values carried in the properties.
local function copyState(old, new, src)
    local from = src or old
    pcall(new.SetDamage, new, old.dmg)
    pcall(new.ChangeMovesRemaining, new, old.moves - new:GetMovesRemaining())
    if num(from.xp) > 0 then
        local ok, err, b, a = giveExperience(new, from.xp - num(call(new:GetExperience(), "GetExperiencePoints")))
        emit("x8", "part", "step", "what", "xp", "call", ok and "ok" or "ERR", "err", ok and "none" or tostring(err):sub(1, 60), "before", b, "after", a, "want", from.xp)
    end
    for _, name in ipairs(from.promos) do
        local row = GameInfo.UnitPromotions["PROMOTION_" .. name]
        if row ~= nil and call(new:GetExperience(), "HasPromotion", row.Index) ~= true then givePromotion(new, row) end
    end
    for k, v in pairs(old.props) do
        if k ~= "XP" and k ~= "PROMO" then new:SetProperty(FORM_KEY .. k, v) end
    end
end

local function plainProps(t)
    local out = {}
    for k, v in pairs(t) do if k ~= "XP" and k ~= "PROMO" then out[k] = v end end
    return out
end
local function compare(label, o, n, extra)
    local sameProps = propString(plainProps(o.props)) == propString(plainProps(n.props))
    local samePromo = table.concat(o.promos, ";") == table.concat(n.promos, ";")
    local fields = { "part", "cmp", "label", label, "dmgOk", o.dmg == n.dmg, "movesOk", o.moves == n.moves, "xpOk", o.xp == n.xp,
        "promoOk", samePromo, "propsOk", sameProps, "attacksOld", o.attacks, "attacksNew", n.attacks, "idNew", o.id ~= n.id,
        "xpOld", o.xp, "xpNew", n.xp, "promoOld", #o.promos == 0 and "none" or table.concat(o.promos, ";"),
        "promoNew", #n.promos == 0 and "none" or table.concat(n.promos, ";"), "movesOld", o.moves, "movesNew", n.moves,
        "combatOld", o.combat, "combatNew", n.combat, "maxMovesOld", o.maxMoves, "maxMovesNew", n.maxMoves }
    for _, kv in ipairs(extra or {}) do fields[#fields + 1] = kv end
    emitList("x8", fields, #fields)
end

-- the preview strength of u against the enemy on plot E, if the enemy exists (route B: does the envoy state change the attack?)
local function simulate(u)
    local enemyId = prop("TSODTL_X8_ENEMY")
    local enemy = enemyId and Players[opp]:GetUnits():FindID(enemyId)
    if enemy == nil then return "noenemy", "noenemy" end
    local ok, r = pcall(CombatManager.SimulateAttackVersus, u:GetComponentID(), enemy:GetComponentID())
    if not ok or type(r) ~= "table" then return "ERR", "ERR" end
    local att = r[CombatResultParameters.ATTACKER]
    local def = r[CombatResultParameters.DEFENDER]
    return att and ((att[CombatResultParameters.COMBAT_STRENGTH] or 0) + (att[CombatResultParameters.STRENGTH_MODIFIER] or 0)),
        def and def[CombatResultParameters.DAMAGE_TO]
end

local current = findUnit(prop("TSODTL_X8_CUR"))

if cmd == "make" then
    local plot = plotOf("A")
    if plot == nil then emit("x8", "part", "make", "err", "no_plot_a") return end
    local route = prop("TSODTL_X8_ROUTE") or "A"
    local u = spawn(PREFIX .. "DRAGON", plot, "make")
    if u == nil then emit("x8", "part", "make", "ok", false, "err", "no_unit") return end
    local dmg, moves = prop("TSODTL_X8_DMG") or 40, prop("TSODTL_X8_MOVES") or 1
    local ok = pcall(u.SetDamage, u, dmg)
    emit("x8", "part", "step", "what", "damage", "call", ok and "ok" or "ERR", "want", dmg, "got", u:GetDamage())
    ok = pcall(u.ChangeMovesRemaining, u, moves - u:GetMovesRemaining())
    emit("x8", "part", "step", "what", "moves", "call", ok and "ok" or "ERR", "want", moves, "got", u:GetMovesRemaining(), "max", u:GetMaxMoves())
    local exp = u:GetExperience()
    local need = num(call(exp, "GetExperienceForNextLevel")) - num(call(exp, "GetExperiencePoints"))
    local xok, xerr, b, a = giveExperience(u, need)
    emit("x8", "part", "step", "what", "xp", "call", xok and "ok" or "ERR", "err", xok and "none" or tostring(xerr):sub(1, 60), "before", b, "after", a,
        "canPromote", call(exp, "CanPromote"))
    local row = promoRow()
    local form = row and givePromotion(u, row) or nil
    emit("x8", "part", "step", "what", "promo_result", "form", form or "none", "note", form and "gameplay_setter_works" or "use_x8_ui_promote")
    u:SetProperty(FORM_KEY .. "NUM", 7)
    u:SetProperty(FORM_KEY .. "STR", "abc")
    if route == "B" then setAbility(u, ABILITY .. "DRAGON", 1) end
    setProp("TSODTL_X8_CUR", u:GetID())
    printSnap("made_" .. route, snapshot(u))
    emit("x8", "part", "make", "ok", true, "route", route, "id", u:GetID())

elseif cmd == "snap" then
    if current == nil then emit("x8", "part", "snap", "err", "no_current_unit") return end
    printSnap("now", snapshot(current))

elseif cmd == "swap" then
    if current == nil then emit("x8", "part", "swap", "err", "no_current_unit") return end
    local target = prop("TSODTL_X8_TARGET") or "ENVOY"
    local stash = prop("TSODTL_X8_STASH") == 1
    local plot = Map.GetPlot(current:GetX(), current:GetY())
    local forbid, kind, owner, atWar = gate(plot)
    emit("x8", "part", "swap", "target", target, "stash", stash, "forbid", forbid and target == "DRAGON", "ownerKind", kind, "owner", owner, "atWar", atWar)
    if forbid and target == "DRAGON" then return end
    local old = snapshot(current)
    local src
    if stash and old.props.XP ~= nil then
        src = { xp = tonumber(old.props.XP) or 0, promos = {} }
        for name in tostring(old.props.PROMO or ""):gmatch("[^;]+") do src.promos[#src.promos + 1] = name end
        emit("x8", "part", "step", "what", "restore_from_props", "xp", src.xp, "promo", #src.promos == 0 and "none" or table.concat(src.promos, ";"))
    end
    -- same order a real switch would use: new unit first, old one removed, the new one moved onto the old tile if it was put elsewhere
    local new = spawn(PREFIX .. target, plot, "swap")
    if new == nil then emit("x8", "part", "swap", "ok", false, "err", "no_unit") return end
    UnitManager.Kill(current)
    if new:GetX() ~= old.x or new:GetY() ~= old.y then
        local ok, err = pcall(UnitManager.PlaceUnit, new, old.x, old.y)
        emit("x8", "part", "step", "what", "place_on_old_tile", "call", ok and "ok" or "ERR", "err", ok and "none" or tostring(err):sub(1, 60),
            "x", new:GetX(), "y", new:GetY())
    end
    copyState(old, new, src)
    if stash and target == "ENVOY" then
        new:SetProperty(FORM_KEY .. "XP", old.xp)
        new:SetProperty(FORM_KEY .. "PROMO", table.concat(old.promos, ";"))
    end
    setProp("TSODTL_X8_CUR", new:GetID())
    local n = snapshot(new)
    printSnap("after_swap_" .. target, n)
    local ref = src or old
    compare("swap_" .. target .. (stash and "_stash" or ""), { id = old.id, dmg = old.dmg, moves = old.moves, xp = ref.xp, promos = ref.promos,
        props = old.props, attacks = old.attacks, combat = old.combat, maxMoves = old.maxMoves }, n, { "ok", true })

elseif cmd == "form" then
    if current == nil then emit("x8", "part", "form", "err", "no_current_unit") return end
    local target = prop("TSODTL_X8_TARGET") or "ENVOY"
    local plot = Map.GetPlot(current:GetX(), current:GetY())
    local forbid, kind, owner, atWar = gate(plot)
    emit("x8", "part", "form", "target", target, "forbid", forbid and target == "DRAGON", "ownerKind", kind, "owner", owner, "atWar", atWar)
    if forbid and target == "DRAGON" then return end
    local old = snapshot(current)
    local csOld, dmgOld = simulate(current)
    local other = target == "ENVOY" and "DRAGON" or "ENVOY"
    setAbility(current, ABILITY .. other, 0)
    setAbility(current, ABILITY .. target, 1)
    local n = snapshot(current)
    printSnap("after_form_" .. target, n)
    local csNew, dmgNew = simulate(current)
    compare("form_" .. target, old, n, { "simCSOld", csOld, "simCSNew", csNew, "simDmgToEnemyOld", dmgOld, "simDmgToEnemyNew", dmgNew })

elseif cmd == "goto" then
    if current == nil then emit("x8", "part", "goto", "err", "no_current_unit") return end
    local label = prop("TSODTL_X8_GOTO") or "A"
    local plot = plotOf(label)
    if plot == nil then emit("x8", "part", "goto", "label", label, "err", "no_such_plot") return end
    local ok, err = pcall(UnitManager.PlaceUnit, current, plot:GetX(), plot:GetY())
    emit("x8", "part", "goto", "label", label, "call", ok and "ok" or "ERR", "err", ok and "none" or tostring(err):sub(1, 60), "x", current:GetX(), "y", current:GetY(),
        "onTarget", current:GetX() == plot:GetX() and current:GetY() == plot:GetY(), "owner", plot:GetOwner())

elseif cmd == "war" then
    local ok, err = pcall(function() player:GetDiplomacy():DeclareWarOn(opp, WarTypes.SURPRISE_WAR, true) end)
    local atWar = call(player:GetDiplomacy(), "IsAtWarWith", opp)
    local plot = plotOf("E")
    local enemy = plot and UnitManager.InitUnit(opp, "UNIT_WARRIOR", plot:GetX(), plot:GetY())
    if enemy ~= nil and (enemy:GetX() ~= plot:GetX() or enemy:GetY() ~= plot:GetY()) then UnitManager.Kill(enemy) enemy = nil end
    if enemy ~= nil then setProp("TSODTL_X8_ENEMY", enemy:GetID()) end
    emit("x8", "part", "war", "declare", ok and "ok" or "ERR", "err", ok and "none" or tostring(err):sub(1, 60), "atWar", atWar, "enemy", enemy and enemy:GetID(),
        "x", plot and plot:GetX(), "y", plot and plot:GetY())

elseif cmd == "kill" then
    if current ~= nil then UnitManager.Kill(current) setProp("TSODTL_X8_CUR", nil) end
    local enemyId = prop("TSODTL_X8_ENEMY")
    local enemy = enemyId and Players[opp]:GetUnits():FindID(enemyId)
    if enemy ~= nil then UnitManager.Kill(enemy) setProp("TSODTL_X8_ENEMY", nil) end
    emit("x8", "part", "kill", "ok", true)

else
    emit("x8", "part", "unit", "err", "unknown_cmd", "cmd", cmd)
end
