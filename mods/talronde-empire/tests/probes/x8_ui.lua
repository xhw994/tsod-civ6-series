-- X8 UI reads (#73, X8, T33). State: InGame. Status: probe, not yet run in game.
-- Precondition: x8_world.lua ran; the command is Game property TSODTL_X8_CMD (set by the drive script). The unit under test is TSODTL_X8_CUR
--   (x8_unit.lua make / swap / form) or, for reach, the three T33 units TSODTL_X8_T33_E, _M, _B (x8_t33.lua units).
--   snap     the experience level and promotion list (Unit experience GetLevel / GetPromotions are UI-only) and whether the PROMOTE command is open.
--   promote  fallback when Gameplay UnitExperience:SetPromotion does not work: UnitManager.RequestCommand(unit, PROMOTE, {PARAM_PROMOTION_TYPE = index})
--            with PROMOTION_BATTLECRY, the way UnitPanel.lua does it. Needs the XP of x8_unit.lua make (a promotion available).
--   targets  route B at war (after x8_unit.lua war): is the enemy plot among GetReachableTargets, GetOperationTargets(RANGE_ATTACK) and a MOVE_TO attack;
--            how many plots GetReachableMovement gives. Run it once per form and compare.
--   reach    T33 at peace: for each of the three units, how many plots of the opponent's territory GetReachableMovement reaches, and CanStartOperation MOVE_TO
--            onto the inside plot of its border pair.
--   enter    T33: a real MOVE_TO request of each T33 unit onto the inside plot of its border pair (CanStartOperation first); the turn then passes and
--            x8_t33.lua after shows who is still inside.
--   diplo    the UI-only diplomacy reads the Gameplay gate cannot use: open borders and the minor / free-city flags of the plot owners.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x8_ui.lua --timeout 30
-- Judge: part=snap level >= 2 and promo lists the promotion after a promotion; part=promote request=true then part=snap again shows it.
--   targets: enemyInReachableTargets and moveToEnemy (a melee attack is a MOVE_TO onto the enemy) false in the envoy form and true in the dragon form = the envoy
--   state really cannot attack; a true in the envoy form means CANNOT_ATTACK does not hide the target and route B needs another way to stay peaceful.
--   enemyInRangeTargets only means something for a ranged type (the test unit is melee: expect false in both forms).
--   reach: foreignPlots > 0 for the envoy and the route-B envoy form, 0 for the military control at peace = the unit may walk into foreign land.
-- Output: TSODTL_PROBE x8 part=snap|promote|targets|targets2|attack|reach|diplo ... (key=value)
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
-- plain function call under pcall; returns ok, result
local function fcall(f, ...)
    if type(f) ~= "function" then return false, "nofunction" end
    return pcall(f, ...)
end

local cmd = prop("TSODTL_X8_CMD")
local pid, opp = prop("TSODTL_X8_PID"), prop("TSODTL_X8_OPP")
if pid == nil or opp == nil then emit("x8", "part", "ui", "cmd", cmd, "err", "run_x8_world_first") return end
local player = Players[pid]
local function unitById(owner, id)
    if id == nil or Players[owner] == nil then return nil end
    return Players[owner]:GetUnits():FindID(id)
end
local function indexOf(x, y) local p = Map.GetPlot(x, y) return p and p:GetIndex() end
local function inList(list, idx)
    if type(list) ~= "table" then return false end
    for _, v in pairs(list) do if v == idx then return true end end
    return false
end
local function count(list)
    if type(list) ~= "table" then return 0 end
    local n = 0
    for _ in pairs(list) do n = n + 1 end
    return n
end
local PROMO = "PROMOTION_BATTLECRY"

if cmd == "snap" then
    local u = unitById(pid, prop("TSODTL_X8_CUR"))
    if u == nil then emit("x8", "part", "snap_ui", "err", "no_current_unit") return end
    local exp = u:GetExperience()
    local list = call(exp, "GetPromotions")
    local names = {}
    if type(list) == "table" then
        for _, idx in pairs(list) do local row = GameInfo.UnitPromotions[idx] names[#names + 1] = row and row.UnitPromotionType:gsub("^PROMOTION_", "") or tostring(idx) end
    end
    local ok, can, results = pcall(UnitManager.CanStartCommand, u, UnitCommandTypes.PROMOTE, true, true)
    local avail = ok and type(results) == "table" and results[UnitCommandResults.PROMOTIONS] or nil
    emit("x8", "part", "snap_ui", "id", u:GetID(), "level", call(exp, "GetLevel"), "xp", call(exp, "GetExperiencePoints"), "promoList", #names == 0 and "none" or table.concat(names, ";"),
        "promoteOpen", ok and tostring(can) or "ERR", "promoteChoices", count(avail), "combat", u:GetCombat(), "moves", u:GetMovesRemaining(), "maxMoves", u:GetMaxMoves(), "dmg", u:GetDamage())

elseif cmd == "promote" then
    local u = unitById(pid, prop("TSODTL_X8_CUR"))
    local row = GameInfo.UnitPromotions[PROMO]
    if u == nil or row == nil then emit("x8", "part", "promote", "err", "no_unit_or_row") return end
    local params = {}
    params[UnitCommandTypes.PARAM_PROMOTION_TYPE] = row.Index
    local can = fcall(UnitManager.CanStartCommand, u, UnitCommandTypes.PROMOTE, true)
    local ok, err = fcall(UnitManager.RequestCommand, u, UnitCommandTypes.PROMOTE, params)
    emit("x8", "part", "promote", "open", can, "request", ok, "err", ok and "none" or tostring(err):sub(1, 60), "promotion", PROMO, "index", row.Index)

elseif cmd == "targets" then
    local u = unitById(pid, prop("TSODTL_X8_CUR"))
    local enemy = unitById(opp, prop("TSODTL_X8_ENEMY"))
    if u == nil or enemy == nil then emit("x8", "part", "targets", "err", "need_unit_and_enemy_run_war") return end
    local ei = indexOf(enemy:GetX(), enemy:GetY())
    local okT, reach = fcall(UnitManager.GetReachableTargets, u)
    local okM, move = fcall(UnitManager.GetReachableMovement, u)
    local okO, ops = fcall(UnitManager.GetOperationTargets, u, UnitOperationTypes.RANGE_ATTACK)
    local rangeHit, rangeN = false, 0
    if okO and type(ops) == "table" and ops[UnitOperationResults.PLOTS] ~= nil then
        for i, idx in ipairs(ops[UnitOperationResults.PLOTS]) do
            if ops[UnitOperationResults.MODIFIERS] ~= nil and ops[UnitOperationResults.MODIFIERS][i] == UnitOperationResults.MODIFIER_IS_TARGET then
                rangeN = rangeN + 1
                if idx == ei then rangeHit = true end
            end
        end
    end
    local params = {}
    params[UnitOperationTypes.PARAM_X] = enemy:GetX()
    params[UnitOperationTypes.PARAM_Y] = enemy:GetY()
    local okC, canMove = fcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, params)
    local atkParams = {}
    atkParams[UnitOperationTypes.PARAM_X] = enemy:GetX()
    atkParams[UnitOperationTypes.PARAM_Y] = enemy:GetY()
    atkParams[UnitOperationTypes.PARAM_MODIFIERS] = UnitOperationMoveModifiers.ATTACK
    local okA, canAtk = fcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, atkParams)
    emit("x8", "part", "targets2", "maxMoves", call(u, "GetMaxMoves"), "enemyAdjacent", Map.GetPlotDistance(u:GetX(), u:GetY(), enemy:GetX(), enemy:GetY()) == 1, "attackOpCall", okA,
        "canAttackOp", okA and tostring(canAtk) or "ERR", "enemyDmg", call(enemy, "GetDamage"))
    emit("x8", "part", "targets", "unit", GameInfo.Units[u:GetType()].UnitType:gsub("^UNIT_TSOD_TALRONDE_DRAGON_PROBE_", ""), "combat", u:GetCombat(),
        "attacksLeft", call(u, "GetAttacksRemaining"), "enemyPlot", ei, "reachableTargetsCall", okT, "reachableTargets", count(reach),
        "enemyInReachableTargets", inList(reach, ei), "rangeOpCall", okO, "rangeTargets", rangeN, "enemyInRangeTargets", rangeHit,
        "moveToCall", okC, "moveToEnemy", okC and tostring(canMove) or "ERR", "reachableMovementCall", okM, "reachableMovement", count(move))

elseif cmd == "attack" then
    -- a real melee attack request (MOVE_TO with the ATTACK modifier) on the enemy; the next targets row shows enemyDmg and attacksLeft afterwards
    local u = unitById(pid, prop("TSODTL_X8_CUR"))
    local enemy = unitById(opp, prop("TSODTL_X8_ENEMY"))
    if u == nil or enemy == nil then emit("x8", "part", "attack", "err", "need_unit_and_enemy_run_war") return end
    local params = {}
    params[UnitOperationTypes.PARAM_X] = enemy:GetX()
    params[UnitOperationTypes.PARAM_Y] = enemy:GetY()
    params[UnitOperationTypes.PARAM_MODIFIERS] = UnitOperationMoveModifiers.ATTACK
    local okC, can = fcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, params)
    local okR, err = false, "not_allowed"
    if okC and can then okR, err = fcall(UnitManager.RequestOperation, u, UnitOperationTypes.MOVE_TO, params) end
    emit("x8", "part", "attack", "canStart", okC and tostring(can) or "ERR", "request", okR, "err", okR and "none" or tostring(err):sub(1, 60),
        "enemyDmgBefore", call(enemy, "GetDamage"), "unitDmgBefore", call(u, "GetDamage"))

elseif cmd == "reach" then
    for _, which in ipairs({ { "E", "T33_E", 1 }, { "M", "T33_M", 2 }, { "B", "T33_B", 3 } }) do
        local u = unitById(pid, prop("TSODTL_X8_" .. which[2]))
        if u == nil then
            emit("x8", "part", "reach", "unit", which[1], "err", "no_unit")
        else
            local ok, move = fcall(UnitManager.GetReachableMovement, u)
            local foreign, firstForeign = 0, nil
            if ok and type(move) == "table" then
                for _, idx in pairs(move) do
                    local p = Map.GetPlotByIndex(idx)
                    if p ~= nil and p:GetOwner() == opp then foreign = foreign + 1 firstForeign = firstForeign or (p:GetX() .. "," .. p:GetY()) end
                end
            end
            local ix, iy = prop("TSODTL_X8_I" .. which[3] .. "_X"), prop("TSODTL_X8_I" .. which[3] .. "_Y")
            local canMove = "n/a"
            if ix ~= nil then
                local params = {}
                params[UnitOperationTypes.PARAM_X] = ix
                params[UnitOperationTypes.PARAM_Y] = iy
                local okC, can = fcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, params)
                canMove = okC and tostring(can) or "ERR"
            end
            emit("x8", "part", "reach", "unit", which[1], "type", GameInfo.Units[u:GetType()].UnitType:gsub("^UNIT_TSOD_TALRONDE_DRAGON_PROBE_", ""),
                "combat", u:GetCombat(), "moves", u:GetMovesRemaining(), "call", ok, "reachable", count(move), "foreignPlots", foreign, "firstForeign", firstForeign,
                "moveToInside", canMove)
        end
    end

elseif cmd == "enter" then
    for _, which in ipairs({ { "E", "T33_E", 1 }, { "M", "T33_M", 2 }, { "B", "T33_B", 3 } }) do
        local u = unitById(pid, prop("TSODTL_X8_" .. which[2]))
        local ix, iy = prop("TSODTL_X8_I" .. which[3] .. "_X"), prop("TSODTL_X8_I" .. which[3] .. "_Y")
        if u == nil or ix == nil then
            emit("x8", "part", "enter", "unit", which[1], "err", "no_unit_or_plot")
        else
            local params = {}
            params[UnitOperationTypes.PARAM_X] = ix
            params[UnitOperationTypes.PARAM_Y] = iy
            local okC, can = fcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, params)
            local okR, err = false, "not_allowed"
            if okC and can then okR, err = fcall(UnitManager.RequestOperation, u, UnitOperationTypes.MOVE_TO, params) end
            emit("x8", "part", "enter", "unit", which[1], "canMove", okC and tostring(can) or "ERR", "request", okR, "err", okR and "none" or tostring(err):sub(1, 60),
                "targetX", ix, "targetY", iy)
        end
    end

elseif cmd == "diplo" then
    local d = player:GetDiplomacy()
    emit("x8", "part", "diplo", "what", "opponent", "player", opp, "hasMet", call(d, "HasMet", opp), "atWar", call(d, "IsAtWarWith", opp),
        "openBordersFromOpp", call(d, "HasOpenBordersFrom", opp), "isMinor", call(Players[opp], "IsMinor"), "isFreeCities", call(Players[opp], "IsFreeCities"))
    local minor = prop("TSODTL_X8_MINOR_PID")
    if minor ~= nil and Players[minor] ~= nil then
        emit("x8", "part", "diplo", "what", "minor", "player", minor, "hasMet", call(d, "HasMet", minor), "atWar", call(d, "IsAtWarWith", minor),
            "openBordersFromMinor", call(d, "HasOpenBordersFrom", minor), "isMajor", call(Players[minor], "IsMajor"), "isMinor", call(Players[minor], "IsMinor"),
            "isFreeCities", call(Players[minor], "IsFreeCities"))
    else
        emit("x8", "part", "diplo", "what", "minor", "note", "no_minor_territory_in_this_game")
    end

else
    emit("x8", "part", "ui", "err", "unknown_cmd", "cmd", cmd)
end
